{...}: {
  flake.modules.homeManager.nvim = {pkgs, ...}: {
    # Keep language servers and formatters reproducible, with their NixOS
    # runtime dependencies supplied by Nix rather than downloaded binaries.
    home.packages = with pkgs; [
      neovim
      nixd
      alejandra
      lua-language-server
      marksman
      ansible-language-server
    ];

    # Its config is linked by the dotfiles module (editable, whole directory).
    stylix.targets.neovim.enable = false;
  };
}
