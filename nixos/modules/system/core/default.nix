{self, ...}: {
  flake.modules.nixos.core = {pkgs, ...}: {
    imports = with self.modules.nixos; [
      boot
      locale
      audio
      user
      nix
      nixLd
      security
      fonts
      power
      firmware
    ];
    environment.systemPackages = with pkgs; [
      gzip
      util-linux
      unzip
      p7zip
      usbutils
      lsof
      gvfs
      libnotify
      wl-clipboard
      xclip
      trash-cli
    ];
    services.gvfs.enable = true;

    environment.variables = {
      EDITOR = "nvim";
      VISUAL = "nvim";
    };
    system.stateVersion = "26.05";
  };
}
