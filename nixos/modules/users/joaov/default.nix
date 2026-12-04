{self, ...}: {
  flake.modules.homeManager.joaov = {...}: {
    imports = with self.modules.homeManager; [
      common
      nixAutoUpdate
      desktop
      development
      syncthing
    ];
  };
}
