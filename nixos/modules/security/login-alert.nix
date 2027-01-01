{pkgs, ...}: {
  flake.modules.nixos.loginAlert = {
    pkgs,
    config,
    ...
  }: {
    # Login/auth events are already in journald via auditd and logind. This
    # only surfaces them: sessions opened by another user, or failed auth.
    systemd.services.login-alert = {
      description = "Login and authentication alert check";
      serviceConfig = {
        Type = "oneshot";
        User = "joaov";
        Nice = 10;
        IOSchedulingPriority = 7;
      };
      path = [
        pkgs.coreutils
        pkgs.gnugrep
        pkgs.systemd
        pkgs.util-linux
      ];
      script = ''
        set -u

        uid="$(${pkgs.coreutils}/bin/id -u joaov)"
        export DBUS_SESSION_BUS_ADDRESS="''${DBUS_SESSION_BUS_ADDRESS:-unix:path=/run/user/$uid/bus}"
        export XDG_RUNTIME_DIR="''${XDG_RUNTIME_DIR:-/run/user/$uid}"

        ${pkgs.coreutils}/bin/mkdir -p "''${XDG_RUNTIME_DIR}"
        state="''${XDG_RUNTIME_DIR}/login-alert-last"
        now="$(${pkgs.coreutils}/bin/date +%s)"

        if [ -r "$state" ]; then
          last="$(${pkgs.coreutils}/bin/cat "$state")"
          if [ -z "$last" ]; then
            last=$((now - 600))
          else
            case "$last" in
              *[!0-9]*) last=$((now - 600)) ;;
            esac
          fi
        else
          last=$((now - 600))
        fi
        printf '%s\n' "$now" > "$state"

        sessions="$(${pkgs.systemd}/bin/journalctl --no-pager --since "@$last" -u systemd-logind 2>/dev/null \
          | ${pkgs.gnugrep}/bin/grep -E "New session '[0-9]+' of user '" \
          | ${pkgs.gnugrep}/bin/grep -v "user 'joaov'" || true)"

        auditfails="$(${pkgs.systemd}/bin/journalctl --no-pager --since "@$last" -t audit 2>/dev/null \
          | ${pkgs.gnugrep}/bin/grep -E "USER_(AUTH|ACCT|LOGIN|START).*res=failed" \
          | ${pkgs.coreutils}/bin/tail -n 5 || true)"

        pamfails="$(${pkgs.systemd}/bin/journalctl --no-pager --since "@$last" 2>/dev/null \
          | ${pkgs.gnugrep}/bin/grep -Ei "authentication failure|failed password|invalid user|illegal user|failed login" \
          | ${pkgs.coreutils}/bin/tail -n 5 || true)"

        if [ -z "$sessions$auditfails$pamfails" ]; then
          exit 0
        fi

        body=""
        if [ -n "$sessions" ]; then
          body="Another user opened a session:
        $sessions

        "
        fi
        if [ -n "$auditfails" ]; then
          body="$body
        Failed audit auth events:
        $auditfails

        "
        fi
        if [ -n "$pamfails" ]; then
          body="$body
        Failed PAM events:
        $pamfails

        "
        fi

        ${config.services.securityNotify.notifySend}/bin/notify-send \
          --urgency=critical \
          --icon=security-high \
          --app-name="login-alert" \
          "Login or auth alert" \
          "$body" || true

        ${pkgs.util-linux}/bin/logger -t login-alert -- "Login/auth alert: another-user session, audit auth failure, or PAM failure detected" || true
      '';
    };

    systemd.timers.login-alert = {
      description = "Check login and auth events every 5 minutes";
      wantedBy = ["timers.target"];
      timerConfig = {
        OnCalendar = "*:0/5";
        Persistent = true;
        Unit = "login-alert.service";
      };
    };
  };
}
