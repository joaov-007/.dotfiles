{
  # The one automatic system update for bacon.
  #
  # A single system-level timer owns the whole sequence, atomically:
  #   1. `nix flake update` the dotfiles lock (backup taken first);
  #   2. build the bacon system + joaov home-manager closures;
  #   3. keep the new lock only if both build -- otherwise restore the
  #      backup and stop (nothing is switched);
  #   4. `nixos-rebuild switch` from the newly locked flake.
  #
  # This replaces the old two-piece setup (user `nix-flake-auto-update`
  # timer that updated the lock but never switched, plus
  # `system.autoUpgrade` that switched with `--no-write-lock-file` and so
  # discarded the update). Flatpak app updates are separate (nix-flatpak
  # timers) and are not part of this system update.
  flake.modules.nixos.nixAutoUpdate =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      flakeDir = "/home/joaov/.dotfiles/nixos";
      # Git toplevel containing flakeDir. safe.directory must name the repo
      # path itself, not the flake subdir inside it.
      gitTopDir = "/home/joaov/.dotfiles";
      # Writable state even when the user's cache has root-owned files (the
      # 2026-12-09 failure mode: nix could not create its tarball cache).
      stateDir = "/var/lib/nix-auto-update";
      # A root-run `nixos-rebuild --upgrade-all` keeps the caller's HOME and
      # writes root-owned files here, which then blocks later builds as joaov.
      userCache = "/home/joaov/.cache/nix";

      script = pkgs.writeShellApplication {
        name = "nix-auto-update";
        runtimeInputs = with pkgs; [
          nix
          coreutils
          gnugrep
          libnotify
          # nixos-rebuild is not in systemPackages nor the service PATH;
          # the old autoUpgrade unit called it by absolute store path.
          config.system.build.nixos-rebuild
        ];
        text = ''
          flake=${lib.escapeShellArg flakeDir}
          state=${lib.escapeShellArg stateDir}
          log="$state/last.log"
          mkdir -p "$state"

          # Deterministic, writable caches: never depend on the interactive
          # user's ~/.cache (a root-owned tarball cache broke the old timer).
          export HOME="$state/home"
          export XDG_CACHE_HOME="$state/cache"
          mkdir -p "$HOME" "$XDG_CACHE_HOME"

          # The updater runs as root, but the checkout belongs to joaov.
          # Git (and Nix's libgit2 fetcher) refuse a repo owned by another
          # user unless the repo path is in safe.directory in protected
          # (global/system) config. The unit's GIT_CONFIG_* env alone did
          # not satisfy libgit2, and it pointed at the flake subdir rather
          # than the Git toplevel, so every run died in ~100ms at
          # `nix flake update`. Write a real gitconfig in the service HOME
          # (root-only dir) and point Git at it explicitly.
          printf '[safe]\n\tdirectory = %s\n' ${lib.escapeShellArg gitTopDir} >"$HOME/.gitconfig"
          chmod 600 "$HOME/.gitconfig"
          export GIT_CONFIG_GLOBAL="$HOME/.gitconfig"

          cd "$flake"

          backup=$(mktemp)
          trap 'rm -f "$backup"' EXIT
          cp flake.lock "$backup"

          notify() {
            # Root has no session bus; notify-send no-ops there, but the shim
            # still forwards the message to Gotify and journald.
            ${config.services.securityNotify.notifySend}/bin/notify-send "Nix auto-update" "$1" 2>/dev/null ||
              echo "nix-auto-update: $1"
          }

          # 1. Update inputs. On failure, restore the previous lock.
          if ! nix flake update >"$log" 2>&1; then
            cp "$backup" flake.lock
            notify "flake update failed; lock restored. See $log"
            exit 1
          fi

          # 2. Build-check before anything is applied. `--no-link` keeps
          #    `nixos-rebuild build` from dropping a `./result` symlink into
          #    the flake dir on every run.
          if ! nixos-rebuild build --no-link --flake "$flake#bacon" >>"$log" 2>&1; then
            cp "$backup" flake.lock
            notify "system build failed after update; lock restored. See $log"
            exit 1
          fi
          if ! nix build --no-link ".#checks.x86_64-linux.nixos-bacon" ".#checks.x86_64-linux.home-manager-joaov" >>"$log" 2>&1; then
            cp "$backup" flake.lock
            notify "check build failed after update; lock restored. See $log"
            exit 1
          fi

          # 3. Switch from the flake that now includes the new lock.
          changed=no
          cmp -s "$backup" flake.lock || changed=yes
          if ! nixos-rebuild switch --flake "$flake#bacon" >>"$log" 2>&1; then
            notify "switch failed; see $log (previous generation still active)"
            exit 1
          fi

          if [ "$changed" = yes ]; then
            echo "Lock updated, builds OK, switched. Review with git diff flake.lock." >>"$log"
            notify "System updated and switched. Review with git diff flake.lock."
          else
            echo "No input updates; switched (idempotent)." >>"$log"
            notify "No input updates; system re-switched."
          fi
        '';
      };
    in
    {
      # Needed by the script's notify-send (runs as root; libnotify will just
      # no-op without a session, guarded by `|| true`).
      # The shim is not put in systemPackages: libnotify already provides
      # bin/notify-send there and two packages cannot own the same file.
      environment.systemPackages = [ pkgs.libnotify ];

      systemd.services.nix-auto-update = {
        description = "Automatic NixOS system update (flake lock + build-check + switch)";
        after = [ "network-online.target" ];
        wants = [ "network-online.target" ];
        wantedBy = [ "multi-user.target" ];
        serviceConfig = {
          Type = "oneshot";
          ExecStart = lib.getExe script;
          # Belt-and-braces for the git CLI: trust only this checkout's
          # Git toplevel. The authoritative entry is the $HOME/.gitconfig
          # the script writes above (libgit2 ignores GIT_CONFIG_* env).
          Environment = [
            "GIT_CONFIG_COUNT=1"
            "GIT_CONFIG_KEY_0=safe.directory"
            "GIT_CONFIG_VALUE_0=${gitTopDir}"
          ];
          Nice = 19;
          IOSchedulingClass = "idle";
          # A full input update + build can take a long time; do not let the
          # default 90s TimeoutStartSec kill it.
          TimeoutStartSec = "2h";
        };
      };

      systemd.timers.nix-auto-update = {
        description = "Weekly automatic NixOS system update";
        wantedBy = [ "timers.target" ];
        timerConfig = {
          OnCalendar = "Mon *-*-* 04:30:00";
          Persistent = true;
          RandomizedDelaySec = "30min";
          Unit = "nix-auto-update.service";
        };
      };

      # State dir owned by root (service runs as root); home/cache live under it.
      systemd.tmpfiles.rules = [
        "d ${stateDir} 0700 root root -"
        "d ${stateDir}/home 0700 root root -"
        "d ${stateDir}/cache 0700 root root -"
        # Keep the interactive user's Nix cache usable after a root-run
        # upgrade wrote into it. This service never writes here itself.
        "Z ${userCache} 0755 joaov users - -"
      ];
    };
}
