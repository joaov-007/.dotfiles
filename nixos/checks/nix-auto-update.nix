{self, ...}: {
  perSystem = {
    pkgs,
    system,
    lib,
    ...
  }: let
    bacon = self.nixosConfigurations.bacon.config;
    home = bacon.home-manager.users.joaov;
    flakeTimer = home.systemd.user.timers.nix-flake-auto-update;
  in {
    # Pure config assertions: no NixOS closure build, so they can run on any
    # system supported by the pinned nixpkgs (x86_64-darwin was dropped in 26.11).
    checks = lib.optionalAttrs (system != "x86_64-darwin") {
      nix-auto-update = assert lib.asserts.assertMsg bacon.services.flatpak.update.auto.enable
      "System-wide Flatpak updates must run on a timer";
      assert lib.asserts.assertMsg home.services.flatpak.update.auto.enable
      "User Flatpak updates must run on a timer";
      assert lib.asserts.assertMsg (flakeTimer.Timer.OnCalendar == "weekly" && flakeTimer.Timer.Persistent)
      "The flake lock update timer must run weekly and catch up after sleep";
      assert lib.asserts.assertMsg (builtins.elem "timers.target" flakeTimer.Install.WantedBy)
      "The flake lock update timer must be wanted by timers.target";
        pkgs.runCommand "nix-auto-update-check" {} "touch $out";
    };
  };
}
