{self, ...}: {
  flake.modules.nixos.power = {
    lib,
    # Power management configuration for laptop energy efficiency
    config,
    ...
  }: {
    powerManagement = {
      enable = true;
      powertop = {
        enable = true;
        # powertop --auto-tune also suspends USB HID devices, which drops mice
        # and keyboards every few seconds. Re-enable power for any USB device
        # that exposes a HID interface (class 03) after tuning runs.
        postStart = ''
          for dev in /sys/bus/usb/devices/*; do
            [ -w "$dev/power/control" ] || continue
            for iface in "$dev":*; do
              if [ -r "$iface/bInterfaceClass" ] && [ "$(cat "$iface/bInterfaceClass")" = 03 ]; then
                echo on > "$dev/power/control"
                break
              fi
            done
          done
        '';
      };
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
