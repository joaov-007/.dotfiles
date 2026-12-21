{
  self,
  moduleWithSystem,
  ...
}: {
  flake.modules.nixos.devTools = moduleWithSystem ({pkgs, ...}: {
    programs.nh = {
      enable = true;
      flake = "/home/joaov/.dotfiles/nixos"; # sets NH_OS_FLAKE
    };

    environment.systemPackages = with pkgs; [
      devenv

      # Ansible (nixpkgs exposes ansible-core as `ansible`)
      ansible
      ansible-lint
      ansible-navigator
      ansible-language-server
      molecule
      python3Packages.molecule-plugins
      sshpass
      wget

      # Python helpers used by Ansible/Jinja and modules
      python3Packages.jmespath
      python3Packages.netaddr
      python3Packages.passlib

      # Git extras (LFS filters come from the home-manager git module)
      git-lfs
      git-crypt
      git-absorb
      git-filter-repo

      # Neovim / terminal tooling
      tree-sitter # CLI used by nvim-treesitter to build parsers
      gcc # C compiler for treesitter parser builds
      fzf # faster picker
      yazi # file manager
      tmux
      delta # nicer git diff pager

      # Search & data
      ripgrep
      fd
      jq
      yq-go

      # Docs
      pandoc
      tealdeer # Rust implementation of tldr

      # Formatters
      nixfmt
      shfmt
      prettier
      ruff
      taplo

      # Linters
      shellcheck
      statix
      deadnix
      markdownlint-cli
      yamllint
      codespell
      actionlint
      treefmt

      # Secrets / passwords
      bitwarden-cli
      rbw
    ];
  });

  flake.modules.homeManager.devTools = moduleWithSystem ({pkgs, ...}: {
    imports = with self.modules.homeManager; [
      git
      nvim
      pi
      herdr
    ];

    programs.fzf = {
      enable = true;
      enableBashIntegration = true;
      # Atuin owns Ctrl-R in bash (history search); fzf keeps every other
      # widget/keybinding. Without this, HM warns both claim Ctrl-R.
      historyWidget.bash.command = "";
    };
    programs.lazygit = {
      enable = true;
      enableBashIntegration = true;
    };
    programs.devenv = {
      enable = true;
      enableBashIntegration = true;
    };
  });
}
