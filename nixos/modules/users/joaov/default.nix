{self, ...}: {
  flake.modules.homeManager.joaov = {...}: {
    imports = with self.modules.homeManager; [
      common
      dotfiles
      desktop
      development
      syncthing
    ];
  };
}
