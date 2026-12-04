{...}: {
  flake.modules.homeManager.syncthing = {
    services.syncthing = {
      enable = true;

      # Home Manager manages Syncthing state under XDG dirs by default
      # (Linux: $XDG_STATE_HOME/syncthing or ~/.config/syncthing fallback).
      # dataDir/configDir are NixOS services.syncthing options, not HM options.
      guiAddress = "127.0.0.1:8384";
    };
  };
}
