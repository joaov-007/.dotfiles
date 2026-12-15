{ pkgs, ... }: {
  flake.modules.nixos.aide = { pkgs, ... }: {
    # AIDE (Advanced Intrusion Detection Environment) — file integrity monitoring.
    # No NixOS module exists upstream; package + own systemd timer (Discourse consensus).
    # Monitor the mutable attack surface only: /nix/store is content-addressed and
    # root-owned — nix-store --verify is the real check there, AIDE would be noise.
    # on PATH for init/update commands (doas aide -c /etc/aide.conf --init)
    environment.systemPackages = [ pkgs.aide ];

    # aide.conf writes reports to /var/log/aide/aide.log and keeps its
    # baseline database in /var/lib/aide — ensure both dirs exist.
    systemd.tmpfiles.rules = [
      "d /var/log/aide 0755 root root -"
      "d /var/lib/aide 0700 root root -"
    ];

    environment.etc."aide.conf" = {
      mode = "0600";
      text = ''
        database_in = file:/var/lib/aide/aide.db
        database_out = file:/var/lib/aide/aide.db.new
        report_url = file:/var/log/aide/aide.log
        report_url = stdout

        # p=perms i=inode n=name u=uid g=gid s=size m=mtime c=ctime + sha512
        # no 'a' (atime): reading a file must not trigger alerts
        R = p+i+n+u+g+s+m+c+acl+xattrs+sha512
        # symlink rule: checks link target only — /etc is mostly store symlinks
        # regenerated on every rebuild, so content hashing it = daily alert noise
        L = p+i+n+u+g+acl+xattrs

        /etc            L
        /root           R
        /boot           R
        /var/lib/aide   R
        /home/joaov/.ssh    R
        /home/joaov/.gnupg  R

        # volatile / pointless on NixOS
        !/proc
        !/sys
        !/dev
        !/run
        !/tmp
        !/var/tmp
        !/var/log
        !/nix/store
        !/nix/var
        !/home/joaov/.cache
      '';
    };

    # First boot needs a baseline; create it once so daily checks have a
    # database to compare against.
    systemd.services.aide-init = {
      description = "Initialize AIDE database";
      serviceConfig = {
        Type = "oneshot";
        Nice = 10;
        IOSchedulingPriority = 7;
        StandardOutput = "journal";
        StandardError = "journal";
      };
      path = [ pkgs.aide ];
      script = ''
        set -eu
        if [ ! -f /var/lib/aide/aide.db ]; then
          ${pkgs.aide}/bin/aide -c /etc/aide.conf --init
          ${pkgs.coreutils}/bin/mv -f /var/lib/aide/aide.db.new /var/lib/aide/aide.db
          ${pkgs.util-linux}/bin/logger -t aide-init -- "AIDE database initialized"
        fi
      '';
    };

    systemd.services.aide-check = {
      description = "AIDE integrity check";
      requires = [ "aide-init.service" ];
      after = [ "aide-init.service" ];
      serviceConfig = {
        Type = "oneshot";
        # don't fight the desktop
        Nice = 10;
        IOSchedulingPriority = 7;
        StandardOutput = "journal";
        StandardError = "journal";
      };
      path = [ pkgs.aide ];
      script = ''
        set -u
        if [ ! -f /var/lib/aide/aide.db ]; then
          ${pkgs.aide}/bin/aide -c /etc/aide.conf --init
          ${pkgs.coreutils}/bin/mv -f /var/lib/aide/aide.db.new /var/lib/aide/aide.db
          ${pkgs.util-linux}/bin/logger -t aide-check -- "AIDE database initialized"
          exit 0
        fi
        ${pkgs.aide}/bin/aide -c /etc/aide.conf --check
        rc=$?
        if [ $rc -ne 0 ]; then
          echo "AIDE: integrity check FAILED (rc=$rc) — changes detected"
        fi
        exit $rc
      '';
    };

    systemd.timers.aide-check = {
      description = "Daily AIDE integrity check";
      wantedBy = [ "timers.target" ];
      timerConfig = {
        OnCalendar = "*-*-* 04:30:00";
        Persistent = true; # run after boot if the machine was off at 04:30
        RandomizedDelaySec = "15m";
        Unit = "aide-check.service";
      };
    };

    # Alert on changes: aide-check exits non-zero when files changed — surface
    # it as a desktop notification (same pattern as the ClamAV alert).
    systemd.services.aide-notify = {
      serviceConfig = {
        Type = "oneshot";
        User = "joaov";
      };
      script = ''
        set -u

        uid="$(${pkgs.coreutils}/bin/id -u joaov)"
        export DBUS_SESSION_BUS_ADDRESS="''${DBUS_SESSION_BUS_ADDRESS:-unix:path=/run/user/$uid/bus}"
        export XDG_RUNTIME_DIR="''${XDG_RUNTIME_DIR:-/run/user/$uid}"

        ${pkgs.libnotify}/bin/notify-send -u critical "AIDE: integrity check FAILED" "Files changed — check: journalctl -u aide-check" || true
        ${pkgs.util-linux}/bin/logger -t aide-notify -- "AIDE integrity check failed; see journalctl -u aide-check" || true
      '';
    };
    systemd.services.aide-check.onFailure = [ "aide-notify.service" ];
  };
}
