{self, ...}: {
  perSystem = {
    pkgs,
    system,
    lib,
    ...
  }: let
    bacon = self.nixosConfigurations.bacon.config;
    powertopService = bacon.systemd.services.powertop or null;
    execStart = lib.optionalString (powertopService != null) (toString powertopService.serviceConfig.ExecStart);
  in {
    # Pure config assertions: only the settings that change battery life or
    # protect the laptop from overheating. Keep this list short on purpose.
    checks = lib.optionalAttrs (system != "x86_64-darwin") {
      power = assert lib.asserts.assertMsg (powertopService != null && lib.hasInfix "--auto-tune" execStart)
      "powertop must run `--auto-tune` at boot, otherwise USB/PCI/SATA power saving is never applied";
      assert lib.asserts.assertMsg (bacon.fileSystems ? "/sys/kernel/debug" && bacon.fileSystems."/sys/kernel/debug".fsType == "debugfs")
      "debugfs must be mounted at /sys/kernel/debug, otherwise powertop skips Intel tunings";
      assert lib.asserts.assertMsg bacon.services.thermald.enable
      "thermald must be enabled on this Intel CPU to prevent thermal throttling and overheating";
      assert lib.asserts.assertMsg
      (!(bacon.services.tlp.enable && bacon.services.power-profiles-daemon.enable))
      "TLP and power-profiles-daemon must not both run; they fight over the same CPU power knobs";
        pkgs.runCommand "power-check" {} "touch $out";
    };
  };
}
