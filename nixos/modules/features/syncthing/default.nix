{...}: {
  flake.modules.homeManager.syncthing = {config, ...}: {
    programs.syncthing = {
      enable = true;

      # Store Syncthing data & config inside the user's home directory.
      dataDir = "${config.home.homeDirectory}/.local/share/syncthing";
      configDir = "${config.home.homeDirectory}/.config/syncthing";

      settings = {
        gui = {
          listenAddress = "127.0.0.1:8384";
        };
      };
    };
  };
}
