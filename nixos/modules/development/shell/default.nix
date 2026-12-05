{
  moduleWithSystem,
  inputs,
  ...
}: {
  flake.modules.homeManager.devShell = moduleWithSystem ({pkgs, ...}: {
    home.packages = with pkgs; [
      yt-dlp
      blesh
      # Rust CLI replacements
      # bat: installed via programs.bat.enable
      # delta: installed via programs.delta.enable (git.nix)
      eza
      ripgrep
      fd
      dust
      sd
      jq
      gnumake
      just
      ouch
    ];
    programs.bat = {
      enable = true;
      config.theme = "base16-stylix";
    };
    home.sessionPath = ["$HOME/.local/bin"];
    home.sessionVariables = {
      EDITOR = "nvim";
      VISUAL = "nvim";
      # GNOME Keyring's SSH agent (gcr), not the plain ssh-agent
      SSH_AUTH_SOCK = "$XDG_RUNTIME_DIR/gcr/ssh";
    };
    programs.direnv = {
      enable = true;
      nix-direnv.enable = true;
      enableBashIntegration = true;
    };
    programs.btop.enable = true;
    programs.zoxide.enable = true;
    programs.bash = {
      enable = true;
      initExtra = ''
        source ${pkgs.blesh}/share/blesh/ble.sh
        source ${inputs.pure-bash}/pure.bash
      '';
    };
    services.ssh-agent.enable = false;
    programs.atuin = {
      enable = true;
      enableBashIntegration = true;
    };
  });
}
