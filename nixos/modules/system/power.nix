{self, ...}: {
  flake.modules.nixos.power = {
    lib,
    # Power management configuration for laptop energy efficiency
    config,
    ...
  }: {
    powerManagement = {
      enable = true;
      powertop.enable = true;
    };
    services.thermald.enable = true;

    # powertop reads debugfs for some Intel tunings; without this mount it
    # logs "Failed to mount debugfs" and skips them.
    fileSystems."/sys/kernel/debug" = {
      device = "debugfs";
      fsType = "debugfs";
    };

    assertions = [
      {
        assertion = config.powerManagement.enable;
        message = "power management must be enabled";
      }
      {
        assertion = config.powerManagement.powertop.enable;
        message = "powertop must be enabled for power profiling";
      }
    ];
  };
}
