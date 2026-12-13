{inputs, ...}: {
  flake.modules.nixos.bacon = {
    pkgs,
    lib,
    ...
  }: {
    imports = [
      ./_hardware-configuration.nix
      inputs.self.modules.nixos.nix
      inputs.self.modules.nixos.nixAutoUpdate
      inputs.self.modules.nixos.openbot
    ];

    networking = {
      hostName = "bacon";
      networkmanager.enable = true;
      firewall = {
        allowedTCPPorts = [];
        allowedUDPPorts = [];
      };
    };

    services = {
      libinput.enable = true;
      udisks2.enable = true;
      openssh = {
        enable = lib.mkForce false;
        package = pkgs.openssh;
      };
    };

    environment.systemPackages = [pkgs.file];

    # Programs that need SUID wrappers or user-session agents.
    programs = {
      mtr.enable = true;
      gnupg.agent = {
        enable = true;
        enableSSHSupport = true;
      };
    };

    nixpkgs.overlays = [
      inputs.nur.overlays.default
      inputs.neovim-nightly.overlays.default
    ];

    system.copySystemConfiguration = lib.mkForce false;
  };
}
