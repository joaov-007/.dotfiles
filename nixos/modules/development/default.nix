{
  self,
  moduleWithSystem,
  ...
}: {
  # Metagroup: everything a development host and user need.
  # Subgroups live next to their features: tools/, shell/, containers/.
  flake.modules.nixos.development = moduleWithSystem ({...}: {
    imports = with self.modules.nixos; [
      devTools
      devContainers
    ];
  });

  flake.modules.homeManager.development = moduleWithSystem ({...}: {
    imports = with self.modules.homeManager; [
      devTools
      devShell
    ];
  });
}
