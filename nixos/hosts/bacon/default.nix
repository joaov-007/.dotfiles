{
  inputs,
  self,
  ...
}:
{
  flake.nixosConfigurations.bacon = inputs.nixpkgs.lib.nixosSystem {
    modules = with self.modules.nixos; [
      # Host and hardware
      bacon
      intelDrivers

      # System, desktop, and user profiles
      desktop
      development
      home
      nixIndexDatabase

      # Security and host services
      ssh
      sshLoginNotify
      credentials
      sopsFallback
      tor
      dnscrypt
      doas
      tailscale
    ];
  };
}
