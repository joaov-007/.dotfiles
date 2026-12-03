{...}: {
  flake.modules.nixos.network-files = {pkgs, ...}: {
    # Nautilus "Network" browsing (SMB/WebDAV/SFTP hosts via mDNS/DNS-SD)
    services.avahi = {
      enable = true;
      nssmdns4 = true; # resolve *.local names
      openFirewall = true; # UDP 5353
    };

    # Optional: wireless Android integration (KDE Connect protocol)
    programs.kdeconnect.enable = true; # opens TCP/UDP 1714-1764

    # Optional: iPhone (AFC) via gvfs
    services.usbmuxd.enable = true;

    environment.systemPackages = with pkgs; [
      # Android over MTP (gvfs already provides the libmtp udev rules)
      libmtp
      mtpfs # mount MTP as a plain FUSE directory
      android-tools # adb, for debugging/transfers

      # iPhone
      ifuse
      libimobiledevice
    ];
  };
}
