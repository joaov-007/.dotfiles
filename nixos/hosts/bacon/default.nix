{
  inputs,
  self,
  ...
}: {
  flake.nixosConfigurations.bacon = inputs.nixpkgs.lib.nixosSystem {
    modules = with self.modules.nixos; [
      bacon
      intelDrivers
      desktop
      development
      home
      nixIndexDatabase
      credentials
      sopsFallback
      litellm
      tor
      dnscrypt
      doas
      tailscale
    ];
  };
}
