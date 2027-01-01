{
  self,
  inputs,
  lib,
  pkgs,
  ...
}: {
  # Central notification helper. Every security service (audit, AIDE, ClamAV,
  # login-alert, auto-update) sends through this so a single Gotify server
  # receives them, while the desktop notification keeps working.
  flake.modules.nixos.securityNotify = {
    pkgs,
    lib,
    config,
    ...
  }: let
    cfg = config.services.securityNotify;

    # The Gotify app token is a secret: it is read at runtime from a
    # root-owned file, never embedded in the Nix store.
    gotifySend = pkgs.writeShellApplication {
      name = "gotify-send";
      runtimeInputs = [pkgs.curl pkgs.jq pkgs.coreutils pkgs.util-linux];
      text = ''
        url="''${GOTIFY_URL:-${cfg.gotify.url}}"
        token_file="''${GOTIFY_TOKEN_FILE:-${cfg.gotify.tokenFile}}"
        host="''${HOST_LABEL:-${cfg.hostLabel}}"
        title=""
        app=""
        priority=5

        while [ $# -gt 0 ]; do
          case "$1" in
            --url) url="$2"; shift 2 ;;
            --url=*) url="''${1#*=}"; shift ;;
            --token-file) token_file="$2"; shift 2 ;;
            --token-file=*) token_file="''${1#*=}"; shift ;;
            --title) title="$2"; shift 2 ;;
            --title=*) title="''${1#*=}"; shift ;;
            --app) app="$2"; shift 2 ;;
            --app=*) app="''${1#*=}"; shift ;;
            --host) host="$2"; shift 2 ;;
            --host=*) host="''${1#*=}"; shift ;;
            --priority) priority="$2"; shift 2 ;;
            --priority=*) priority="''${1#*=}"; shift ;;
            --) shift; break ;;
            -*) shift ;; # ignore unknown flags (notify-send compatibility)
            *) break ;;
          esac
        done

        message="$*"
        if [ -z "$message" ] && [ ! -t 0 ]; then
          message="$(cat)"
        fi
        [ -n "$title" ] || title="$app"
        [ -n "$title" ] || title="notification"

        case "$priority" in
          ""|*[!0-9]*) priority=5 ;;
        esac
        if [ "$priority" -gt 10 ]; then priority=10; fi

        # Always keep a copy in the journal, so nothing is lost when Gotify is
        # unreachable (the VPN may be down, or the server may be restarting).
        logger -t gotify-send -- "[$host] $title: $message" || true

        token=""
        if [ -r "$token_file" ]; then
          token="$(tr -d '\r\n' < "$token_file" | head -c 4096)"
        fi
        if [ -z "$token" ]; then
          logger -t gotify-send -- "no Gotify token readable at $token_file; notification kept in journal only"
          exit 0
        fi

        payload="$(jq -n \
          --arg title "[$host] $title" \
          --arg message "$message" \
          --argjson priority "$priority" \
          '{title: $title, message: $message, priority: $priority}')"

        # The token travels in the X-Gotify-Key header, never in the URL, so
        # it does not leak into error messages or process listings.
        if ! curl --fail --silent --show-error --max-time 10 \
          -H 'Content-Type: application/json' \
          -H "X-Gotify-Key: $token" \
          --data-binary "$payload" \
          "$url/message" >/dev/null; then
          logger -t gotify-send -- "failed to deliver to Gotify at $url; notification kept in journal"
        fi
      '';
    };

    # Drop-in replacement for libnotify's notify-send: same common flags, but
    # it also forwards to Gotify. Only the flags the security scripts use are
    # interpreted; the rest are ignored.
    notifySend = pkgs.writeShellApplication {
      name = "notify-send";
      runtimeInputs = [pkgs.coreutils];
      text = ''
        urgency=normal
        app=""

        while [ $# -gt 0 ]; do
          case "$1" in
            -u|--urgency) urgency="$2"; shift 2 ;;
            --urgency=*) urgency="''${1#*=}"; shift ;;
            -a|--app-name) app="$2"; shift 2 ;;
            --app-name=*) app="''${1#*=}"; shift ;;
            -i|--icon|-t|--expire-time) shift 2 ;;
            --icon=*|--expire-time=*|--hint=*) shift ;;
            --) shift; break ;;
            -*) shift ;;
            *) break ;;
          esac
        done

        summary="''${1:-}"
        if [ $# -gt 0 ]; then shift; fi
        body="$*"

        case "$urgency" in
          critical) priority=8 ;;
          low) priority=2 ;;
          *) priority=5 ;;
        esac

        uid="$(id -u)"
        if [ -n "''${DBUS_SESSION_BUS_ADDRESS:-}" ] || [ -S "/run/user/$uid/bus" ]; then
          DBUS_SESSION_BUS_ADDRESS="''${DBUS_SESSION_BUS_ADDRESS:-unix:path=/run/user/$uid/bus}" \
          XDG_RUNTIME_DIR="''${XDG_RUNTIME_DIR:-/run/user/$uid}" \
            ${pkgs.libnotify}/bin/notify-send \
              --urgency="$urgency" \
              --app-name="''${app:-notify-send}" \
              "$summary" "$body" 2>/dev/null || true
        fi

        message="$body"
        if [ -n "$app" ]; then
          message="[$app] $body"
        fi

        ${gotifySend}/bin/gotify-send \
          --priority "$priority" \
          --title "$summary" \
          -- "$summary
$message"
      '';
    };
  in {
    options.services.securityNotify = {
      enable = lib.mkEnableOption "central Gotify notification helper";

      hostLabel = lib.mkOption {
        type = lib.types.str;
        default = config.networking.hostName;
        description = "Prefix added to every notification title, so all clients are distinguishable in Gotify.";
      };

      gotify = {
        url = lib.mkOption {
          type = lib.types.str;
          default = "http://100.111.238.122:9001";
          description = "Base URL of the Gotify server (the eggs host, over Tailscale).";
        };

        tokenFile = lib.mkOption {
          type = lib.types.str;
          default = "/etc/gotify-token";
          description = "Runtime file holding the Gotify application token. Never put the token in the Nix store.";
        };
      };

      manageTokenFile = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Create the token file with restrictive permissions when it does not exist.";
      };

      gotifySend = lib.mkOption {
        type = lib.types.package;
        readOnly = true;
        default = gotifySend;
        description = "The gotify-send command.";
      };

      notifySend = lib.mkOption {
        type = lib.types.package;
        readOnly = true;
        default = notifySend;
        description = "A notify-send compatible command that also forwards to Gotify.";
      };
    };

    config = lib.mkIf cfg.enable {
      systemd.tmpfiles.rules =
        lib.optional cfg.manageTokenFile
        "f ${cfg.gotify.tokenFile} 0640 root users -";
    };
  };
}
