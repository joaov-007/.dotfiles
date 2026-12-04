{...}: {
  # User layer: weekly `nix flake update` for the dotfiles flake. It builds the
  # bacon system and Joaov's home-manager closures, then keeps the new lock only
  # if both build. It never switches and never commits.
  flake.modules.homeManager.nixAutoUpdate = {
    config,
    lib,
    pkgs,
    ...
  }: let
    flakeDir = "${config.home.homeDirectory}/.dotfiles/nixos";
    stateDir = "${config.xdg.stateHome}/nix-auto-update";

    script = pkgs.writeShellApplication {
      name = "nix-flake-auto-update";
      runtimeInputs = with pkgs; [nix coreutils libnotify];
      text = ''
        flake=${lib.escapeShellArg flakeDir}
        state=${lib.escapeShellArg stateDir}
        log="$state/last.log"
        mkdir -p "$state"
        cd "$flake"

        backup=$(mktemp)
        trap 'rm -f "$backup"' EXIT
        cp flake.lock "$backup"

        notify() {
          notify-send "Nix auto-update" "$1" || true
        }

        if ! nix flake update >"$log" 2>&1; then
          cp "$backup" flake.lock
          notify "flake update failed; lock restored. See $log"
          exit 1
        fi

        if ! nix build --no-link \
          ".#checks.x86_64-linux.nixos-bacon" \
          ".#checks.x86_64-linux.home-manager-joaov" >>"$log" 2>&1; then
          cp "$backup" flake.lock
          notify "build failed after update; lock restored. See $log"
          exit 1
        fi

        if cmp -s "$backup" flake.lock; then
          echo "No input updates." >>"$log"
          notify "No flake input updates; builds OK."
        else
          echo "Lock updated and builds OK. Not switched or committed." >>"$log"
          notify "Flake lock updated; builds OK. Review with git diff, then switch yourself."
        fi
      '';
    };
  in {
    systemd.user.services.nix-flake-auto-update = {
      Unit.Description = "Update dotfiles flake lock and check builds";
      Service = {
        Type = "oneshot";
        ExecStart = lib.getExe script;
        Nice = 19;
        IOSchedulingClass = "idle";
      };
    };

    systemd.user.timers.nix-flake-auto-update = {
      Unit.Description = "Weekly dotfiles flake lock update";
      Timer = {
        OnCalendar = "weekly";
        Persistent = true;
        RandomizedDelaySec = "1h";
      };
      Install.WantedBy = ["timers.target"];
    };
  };
}
