# Helium browser (Chromium-based, privacy-first; replaces Brave).
# Installed through the helium-nix Home Manager module: programs.helium.
{inputs, ...}: {
  flake.modules.homeManager.helium = {
    imports = [inputs.helium-nix.homeModules.default];

    programs.helium.enable = true;
  };
}
