{ ... }: {
  flake.modules.nixos.sshLoginNotify =
    {
      config,
      pkgs,
      ...
    }:
    let
      notifyScript = pkgs.writeShellScript "ssh-login-notify" ''
        set -u
        export PATH="${pkgs.coreutils}/bin:${config.services.securityNotify.notifySend}/bin:${pkgs.util-linux}/bin"

        login_user="''${PAM_USER:-unknown}"
        remote_host="''${PAM_RHOST:-unknown}"
        remote_user="''${PAM_RUSER:-unknown}"
        tty="''${PAM_TTY:-unknown}"
        message="SSH login: $login_user from $remote_host (as $remote_user) on $tty"

        logger -t ssh-login-notify -- "$message" || true

        alert_uid="$(${pkgs.coreutils}/bin/id -u joaov 2>/dev/null || true)"
        if [ -n "$alert_uid" ] && [ -S "/run/user/$alert_uid/bus" ]; then
          ${pkgs.util-linux}/bin/runuser -u joaov -- \
            env XDG_RUNTIME_DIR="/run/user/$alert_uid" \
            DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$alert_uid/bus" \
            notify-send \
              --urgency=critical \
              --icon=network-server \
              --app-name="ssh-login" \
              "SSH login on $(${pkgs.coreutils}/bin/uname -n)" \
              "$message" || true
        fi
        exit 0
      '';
    in
    {
      # Runs after pam_systemd so the login is fully established, and fires for
      # every successful sshd session without filtering by user or source.
      security.pam.services.sshd.rules.session.ssh-login-notify = {
        order = config.security.pam.services.sshd.rules.session.systemd.order + 10;
        control = "optional";
        modulePath = "${pkgs.pam}/lib/security/pam_exec.so";
        args = [
          "quiet"
          "${notifyScript}"
        ];
      };
    };
}
