{
  self,
  inputs,
  lib,
  pkgs,
  ...
}:
{
  # Ships auditd events to Gotify. Reads the audit log (rotation aware) and
  # calls gotify-send, so it never blocks auditd itself: if Gotify is down or
  # the VPN is off, auditd keeps logging and the notification stays in journald.
  flake.modules.nixos.auditGotify =
    {
      pkgs,
      lib,
      config,
      ...
    }:
    let
      cfg = config.services.auditGotify;
      notify = config.services.securityNotify;

      auditGotify = pkgs.writers.writePython3Bin "audit-gotify" {
        # The parser is unit-tested separately; keep the build free of style gates.
        doCheck = false;
      } (builtins.readFile ./audit-gotify.py);
    in
    {
      options.services.auditGotify = {
        enable = lib.mkEnableOption "forwarding auditd events to Gotify";

        keys = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [
            "identity_passwd"
            "identity_group"
            "identity_shadow"
            "sudoers"
            "sshd_config"
            "ssh_keys"
            "kernel_modules"
            "execpriv"
            "time_change"
            "auditconfig"
            "pam"
            "nixos_config"
            "su_binary"
            "passwd_binary"
            "doas_binary"
            "mounts"
            "delete"
          ];
          description = ''
            Audit keys that produce a Gotify notification. Use ["all"] to send
            every event (loud; the rate limit still applies), and add "access"
            or "ptrace" only if you accept their volume.
          '';
        };

        userEvents = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Notify failed USER_AUTH/USER_LOGIN/USER_ACCT events even without an audit key.";
        };

        rateLimit = lib.mkOption {
          type = lib.types.ints.positive;
          default = 30;
          description = "Maximum notifications per minute; the rest are counted and summarized.";
        };

        logFile = lib.mkOption {
          type = lib.types.str;
          default = "/var/log/audit/audit.log";
          description = "auditd log file to follow.";
        };

        fromStart = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Replay the existing log on start instead of following only new events.";
        };
      };

      config = lib.mkIf (cfg.enable && notify.enable) {
        systemd.services.audit-gotify = {
          description = "Forward auditd events to Gotify";
          wantedBy = [ "multi-user.target" ];
          after = [
            "auditd.service"
            "network-online.target"
          ];
          wants = [ "network-online.target" ];

          serviceConfig = {
            Type = "simple";
            Restart = "on-failure";
            RestartSec = 10;
            Nice = 10;
            IOSchedulingPriority = 7;

            # Hardening: the only thing it needs is read access to the audit log.
            NoNewPrivileges = true;
            PrivateTmp = true;
            ProtectSystem = "strict";
            ProtectHome = true;
            ProtectKernelTunables = true;
            ProtectKernelModules = true;
            ProtectControlGroups = true;
            ProtectClock = true;
            RestrictAddressFamilies = [
              "AF_UNIX"
              "AF_INET"
              "AF_INET6"
            ];
            RestrictNamespaces = true;
            LockPersonality = true;
            MemoryDenyWriteExecute = true;
            SystemCallFilter = [ "@system-service" ];
            ReadOnlyPaths = [ cfg.logFile ];
            ReadWritePaths = [ "/var/log/audit" ];
          };

          script = ''
            export GOTIFY_URL=${lib.escapeShellArg notify.gotify.url}
            export GOTIFY_TOKEN_FILE=${lib.escapeShellArg notify.gotify.tokenFile}
            export HOST_LABEL=${lib.escapeShellArg notify.hostLabel}
            export GOTIFY_SEND=${lib.escapeShellArg "${notify.gotifySend}/bin/gotify-send"}
            export AUDIT_LOG=${lib.escapeShellArg cfg.logFile}
            export AUDIT_KEYS=${lib.escapeShellArg (lib.concatStringsSep "," cfg.keys)}
            export AUDIT_USER_EVENTS=${if cfg.userEvents then "1" else "0"}
            export AUDIT_RATE=${toString cfg.rateLimit}
            export AUDIT_FROM_START=${if cfg.fromStart then "1" else "0"}
            exec ${auditGotify}/bin/audit-gotify
          '';
        };
      };
    };
}
