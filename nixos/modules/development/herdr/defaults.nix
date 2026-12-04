{moduleWithSystem, ...}: {
  flake.modules.homeManager.herdr = moduleWithSystem ({inputs', ...}: {
    programs.herdr = {
      enable = true;
      package = inputs'.herdr-nix.packages.default;
    };

    # Config is linked by the dotfiles module from config/shared/.config/herdr.
  });
}
