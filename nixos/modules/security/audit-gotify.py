#!/usr/bin/env python3
"""Forward auditd events to Gotify with filtering, deduplication and rate limiting.

Reads /var/log/audit/audit.log (following rotations), groups the multi-line
records of one audit event, and calls gotify-send for events worth a human's
attention. Configuration comes from the environment; nothing secret is read
here (gotify-send owns the token).
"""

import os
import re
import signal
import socket
import subprocess
import sys
import time

HOST = os.environ.get("HOST_LABEL") or socket.gethostname()
AUDIT_LOG = os.environ.get("AUDIT_LOG", "/var/log/audit/audit.log")
GOTIFY_SEND = os.environ.get("GOTIFY_SEND", "gotify-send")
KEYS = {k.strip() for k in os.environ.get("AUDIT_KEYS", "").split(",") if k.strip()}
USER_EVENTS = os.environ.get("AUDIT_USER_EVENTS", "1") == "1"
RATE = int(os.environ.get("AUDIT_RATE", "30") or 30)
WINDOW = 60
FLUSH_IDLE = 0.6
FROM_START = os.environ.get("AUDIT_FROM_START", "0") == "1"

LINE_RE = re.compile(
    r"^type=(?P<type>\S+) msg=audit\((?P<ts>\d+\.\d+):(?P<id>\d+)\): (?P<rest>.*)$"
)
FIELD_RE = re.compile(r"(\w+)=(\"(?:[^\"\\]|\\.)*\"|\S+)")
MSG_RE = re.compile(r"msg='([^']*)'")

HIGH_KEYS = {
    "identity_passwd",
    "identity_group",
    "identity_shadow",
    "sudoers",
    "sshd_config",
    "ssh_keys",
    "kernel_modules",
    "execpriv",
    "time_change",
    "auditconfig",
    "pam",
    "nixos_config",
    "su_binary",
    "passwd_binary",
    "doas_binary",
}
MID_KEYS = {
    "mounts",
    "delete",
    "mount_binary",
    "umount_binary",
    "etc_systemd",
    "system_locale",
    "audit_log_dir",
    "ptrace",
    "access",
}

UID_UNSET = 4294967295
STOP = False


def log(message):
    print(f"audit-gotify: {message}", file=sys.stderr, flush=True)


def parse_fields(rest):
    fields = {}
    msg = MSG_RE.search(rest)
    if msg:
        # The nested message carries res=, acct=, addr=... for PAM events;
        # pull it out whole so its spaces do not break the outer tokenizing.
        fields["msg"] = msg.group(1)
        rest = rest[: msg.start()] + rest[msg.end():]
    for match in FIELD_RE.finditer(rest):
        name, value = match.group(1), match.group(2)
        if value.startswith('"') and value.endswith('"') and len(value) >= 2:
            value = value[1:-1].replace('\\"', '"')
        fields[name] = value
    if "msg" in fields:
        for match in FIELD_RE.finditer(fields["msg"]):
            name, value = match.group(1), match.group(2)
            if value.startswith('"') and value.endswith('"') and len(value) >= 2:
                value = value[1:-1]
            fields.setdefault(name, value)
    return fields


def decode_proctitle(value):
    try:
        raw = bytes.fromhex(value)
    except ValueError:
        return value
    return raw.replace(b"\x00", b" ").decode("utf-8", "replace").strip()


class Event:
    def __init__(self, serial):
        self.serial = serial
        self.types = []
        self.lines = []
        self.fields = {}  # merged, first value wins per type priority
        self.syscall = {}
        self.user = {}
        self.keys = set()
        self.failed = False

    def add(self, record_type, fields):
        self.types.append(record_type)
        if record_type == "SYSCALL":
            self.syscall = fields
        elif record_type in (
            "USER_AUTH",
            "USER_ACCT",
            "USER_LOGIN",
            "USER_START",
            "USER_END",
            "USER_CMDS",
            "USER_ERR",
            "USER_CHAUTHTOK",
        ):
            self.user = fields
        for name in (
            "key",
            "res",
            "msg",
            "acct",
            "addr",
            "terminal",
            "exe",
            "name",
            "op",
        ):
            if name in fields and name not in self.fields:
                self.fields[name] = fields[name]
        if "key" in fields and fields["key"] not in ("(null)", "", "?"):
            self.keys.update(k for k in fields["key"].split(",") if k)
        if fields.get("res") in ("failed", "no"):
            self.failed = True
        if self.syscall.get("success") == "no":
            self.failed = True

    @property
    def kind(self):
        for record_type in (
            "SYSCALL",
            "AVC",
            "USER_AUTH",
            "USER_ACCT",
            "USER_LOGIN",
            "USER_ERR",
            "CONFIG_CHANGE",
            "EXECVE",
        ):
            if record_type in self.types:
                return record_type
        return self.types[0] if self.types else "UNKNOWN"

    def wanted(self):
        if self.keys:
            return "all" in KEYS or bool(self.keys & KEYS)
        if USER_EVENTS and self.kind.startswith("USER_"):
            # Auth noise is huge; only failures are interesting.
            return self.failed
        return False

    def priority(self):
        if self.kind.startswith("USER_") and self.failed:
            return 8
        if self.keys & HIGH_KEYS:
            return 8
        if self.keys & MID_KEYS:
            return 5
        return 3 if self.failed else 2

    def title(self):
        if self.keys:
            return "audit: " + ",".join(sorted(self.keys))
        return f"audit: {self.kind}"

    def body(self):
        parts = [f"host: {HOST}", f"event: {self.serial} ({self.kind})"]
        source = self.syscall or self.user
        exe = source.get("exe") or self.fields.get("exe")
        comm = source.get("comm")
        pid = source.get("pid")
        ppid = source.get("ppid")
        if exe:
            parts.append(f"exe: {exe}")
        proc = " ".join(
            f"{name}: {value}"
            for name, value in (("comm", comm), ("pid", pid), ("ppid", ppid))
            if value and value != "?"
        )
        if proc:
            parts.append(proc)
        ids = []
        for name in ("uid", "euid", "auid", "ses", "tty"):
            value = source.get(name)
            if value and value not in ("?", "(none)") and value != str(UID_UNSET):
                ids.append(f"{name}={value}")
        if ids:
            parts.append(" ".join(ids))
        if self.syscall:
            parts.append(
                f"syscall={self.syscall.get('syscall', '?')} success={self.syscall.get('success', '?')}"
            )
        if self.user:
            for name in ("op", "acct", "res", "addr", "terminal", "grantors"):
                value = self.user.get(name) or (
                    self.fields.get(name)
                    if name in ("acct", "addr", "terminal")
                    else None
                )
                if value and value != "?":
                    parts.append(f"{name}: {value}")
            message = self.user.get("msg")
            if message:
                parts.append(message)
        path = self.fields.get("name")
        if path and path not in ("?", "(null)"):
            parts.append(f"path: {path}")
        proctitle = self.fields.get("proctitle")
        if proctitle:
            parts.append("cmd: " + decode_proctitle(proctitle))
        if self.keys:
            parts.append("keys: " + ",".join(sorted(self.keys)))
        return "\n".join(parts)


class Limiter:
    def __init__(self, rate, window=WINDOW):
        self.rate = max(rate, 1)
        self.window = window
        self.start = time.monotonic()
        self.count = 0
        self.dropped = 0

    def allow(self):
        self.count += 1
        return self.count <= self.rate

    def drop(self):
        self.dropped += 1

    def rollover(self):
        """Return a suppressed-count summary when a window ends, else None."""
        now = time.monotonic()
        if now - self.start < self.window:
            return None
        dropped = self.dropped
        self.start = now
        self.count = 0
        self.dropped = 0
        if dropped:
            return f"{dropped} evento(s) de auditoria suprimido(s) pelo limite de {self.rate}/min"
        return None


def send(title, body, priority):
    try:
        result = subprocess.run(
            [GOTIFY_SEND, "--priority", str(priority), "--title", title, "--", body],
            timeout=30,
            check=False,
            capture_output=True,
            text=True,
        )
        if result.returncode != 0:
            log(f"gotify-send exited {result.returncode}: {result.stderr.strip()}")
    except (subprocess.SubprocessError, OSError) as error:
        log(f"could not run gotify-send: {error}")


def handle(event, limiter):
    if not event.wanted():
        return
    if not limiter.allow():
        limiter.drop()
        return
    send(event.title(), event.body(), event.priority())


def follow(path):
    """Yield lines forever, reopening the file on rotation or truncation."""
    while not STOP:
        try:
            handle = open(path, "r", encoding="utf-8", errors="replace")
        except FileNotFoundError:
            time.sleep(2)
            continue
        break
    else:
        return
    handle.seek(0, os.SEEK_END if not FROM_START else os.SEEK_SET)
    inode = os.fstat(handle.fileno()).st_ino
    while not STOP:
        line = handle.readline()
        if line:
            yield line
            continue
        time.sleep(0.2)
        if STOP:
            return
        yield ""  # let the main loop flush timed-out events while idle
        try:
            stat = os.stat(path)
        except FileNotFoundError:
            continue
        if stat.st_ino != inode or stat.st_size < handle.tell():
            handle.close()
            while not STOP:
                try:
                    handle = open(path, "r", encoding="utf-8", errors="replace")
                    break
                except FileNotFoundError:
                    time.sleep(1)
            if STOP:
                return
            inode = os.fstat(handle.fileno()).st_ino


def main():
    limiter = Limiter(RATE)
    pending = {}
    stopping = False

    global STOP

    def stop(_signum, _frame):
        nonlocal stopping
        stopping = True
        STOP = True

    signal.signal(signal.SIGTERM, stop)
    signal.signal(signal.SIGINT, stop)

    log(
        f"following {AUDIT_LOG}; keys={','.join(sorted(KEYS)) or 'none'}; rate={RATE}/min"
    )
    events = follow(AUDIT_LOG)
    while not stopping:
        try:
            line = next(events)
        except StopIteration:
            break
        now = time.monotonic()
        match = LINE_RE.match(line) if line else None
        if match:
            serial = match.group("id")
            record = pending.get(serial)
            if record is None:
                record = {"event": Event(serial), "last": now}
                pending[serial] = record
            record["event"].add(match.group("type"), parse_fields(match.group("rest")))
            record["last"] = now
        for serial in [
            s for s, record in pending.items() if now - record["last"] > FLUSH_IDLE
        ]:
            handle(pending.pop(serial)["event"], limiter)
        summary = limiter.rollover()
        if summary:
            send("audit: rate limit", summary, 4)

    for record in pending.values():
        handle(record["event"], limiter)
    log("stopped")


if __name__ == "__main__":
    main()
