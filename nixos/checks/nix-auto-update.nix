{self, ...}: {
  perSystem = {
    pkgs,
    system,
    lib,
    ...
  }: let
    bacon = self.nixosConfigurations.bacon.config;
    home = bacon.home-manager.users.joaov;
    svc = bacon.systemd.services.nix-auto-update or null;
    timer = bacon.systemd.timers.nix-auto-update or null;
    autoUpgrade = bacon.system.autoUpgrade or {};
  in {
    # Pure config assertions: no NixOS closure build, so they can run on any
    # system supported by the pinned nixpkgs (x86_64-darwin was dropped in 26.11).
    # Guards the "one correct auto system update" rule: exactly one owner
    # (the system nix-auto-update timer), no competing autoUpgrade, no
    # leftover user flake-update timer. Flatpak app updates stay separate.
    checks = lib.optionalAttrs (system != "x86_64-darwin") {
      nix-auto-update = assert lib.asserts.assertMsg (svc != null)
      "nix-auto-update system service must exist (the single auto system update)";
      assert lib.asserts.assertMsg (timer != null)
      "nix-auto-update timer must exist";
      assert lib.asserts.assertMsg (timer.timerConfig.OnCalendar == "Mon *-*-* 04:30:00")
      "nix-auto-update timer must run Mondays 04:30";
      assert lib.asserts.assertMsg (timer.timerConfig.Persistent == true)
      "nix-auto-update timer must be persistent (catch up after sleep/downtime)";
      assert lib.asserts.assertMsg (!(autoUpgrade.enable or false))
      "system.autoUpgrade must stay disabled; nix-auto-update is the one owner";
      assert lib.asserts.assertMsg (!(home.systemd.user.timers ? "nix-flake-auto-update"))
      "legacy user nix-flake-auto-update timer must not exist; the system service owns lock updates";
      assert lib.asserts.assertMsg bacon.services.flatpak.update.auto.enable
      "System-wide Flatpak updates must run on a timer";
      assert lib.asserts.assertMsg home.services.flatpak.update.auto.enable
      "User Flatpak updates must run on a timer";
        pkgs.runCommand "nix-auto-update-check" {} "touch $out";
    };
  };
}
