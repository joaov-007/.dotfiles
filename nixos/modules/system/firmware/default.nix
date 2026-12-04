{...}: {
  # Firmware updates for UEFI, SSDs, and peripherals via LVFS (`fwupdmgr`).
  flake.modules.nixos.firmware = {...}: {
    services.fwupd.enable = true;
  };
}
