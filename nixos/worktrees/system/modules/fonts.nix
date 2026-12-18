{...}: {
  flake.modules.nixos.fonts = {pkgs, ...}: {
    # Only these unfree fonts by name; no global allowUnfree.
    # (NixOS-level predicate: nixosSystem builds its own pkgs and
    # ignores the flake-parts per-system pkgs in modules/default.nix.)
    nixpkgs.config.allowUnfreePredicate = pkg:
      builtins.elem (pkgs.lib.getName pkg) ["corefonts" "vista-fonts"];
    fonts.packages = with pkgs; [
      # Nerd Fonts
      nerd-fonts.iosevka
      nerd-fonts.meslo-lg
      nerd-fonts.fira-code
      nerd-fonts.hack
      # Microsoft
      corefonts
      vista-fonts
      carlito
      caladea
      # Essential
      noto-fonts
      noto-fonts-cjk-sans
      noto-fonts-color-emoji
      dejavu_fonts
      liberation_ttf
      # Cool / trendy
      monaspace
      maple-mono.NF
      cascadia-code
      inter
      ibm-plex
      victor-mono
    ];
  };
}
