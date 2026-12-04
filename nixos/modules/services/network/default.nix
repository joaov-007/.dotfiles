{...}: {
  flake.modules.nixos.networkFiles = {pkgs, ...}: {
    # Nautilus "Network" browsing (SMB/WebDAV/SFTP hosts via mDNS/DNS-SD)
    services.avahi = {
      enable = true;
      nssmdns4 = true; # resolve *.local names
      openFirewall = true; # UDP 5353
    };

    # Optional: wireless Android integration (KDE Connect protocol)
    programs.kdeconnect = {
      enable = true;
      openFirewall = false; # no 1714-1764 on all interfaces; open per interface if needed
    };

    # Optional: iPhone (AFC) via gvfs
    services.usbmuxd.enable = true;

    environment.systemPackages = with pkgs; [
      # Cross-platform file/text sharing on the local network (no account)
      localsend

      # Android over MTP (gvfs already provides the libmtp udev rules)
      libmtp
      android-tools # adb, for debugging/transfers

      # iPhone
      ifuse
      libimobiledevice
    ];
  };
}
