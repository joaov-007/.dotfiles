{inputs, ...}: let
  # Snapshot from `noctalia config export merged --credentials omit`.
  # Machine-specific plugin paths are added below instead of being exported.
  exportedSettings = builtins.fromTOML (builtins.readFile ../../../../config/shared/.config/noctalia/config.toml);
  settings =
    exportedSettings
    // {
      plugins =
        exportedSettings.plugins
        // {
          # "all" is the upstream default. Note it only has an effect on
          # "git" sources; the paths below are Nix store inputs, so plugin
          # updates come from `nix flake update` on those inputs instead.
          auto_update = "all";
          source = [
            {
              name = "official";
              kind = "path";
              location = "${inputs.noctalia-plugins-official}";
              enabled = true;
            }
            {
              name = "community";
              kind = "path";
              location = "${inputs.noctalia-plugins-community}";
              enabled = true;
            }
          ];
        };
    };
in {
  perSystem = {pkgs, ...}: {
    packages.noctalia =
      (inputs.wrappers-modules.lib.wrapModule {
        imports = [inputs.wrappers-modules.wrapperModules.noctalia-shell];
        inherit pkgs settings;
        package = inputs.noctalia.packages.${pkgs.stdenv.hostPlatform.system}.default;
      }).wrapper;
  };

  flake.modules.homeManager.noctalia = {
    pkgs,
    lib,
    ...
  }: {
    imports = [
      inputs.noctalia.homeModules.default
    ];

    programs.noctalia = {
      enable = true;
      # The captured settings win over Stylix's generic Noctalia defaults.
      # Stylix still generates the custom palette selected in the snapshot.
      settings = lib.mkForce (
        settings
        // {
          # The plugin defaults to ~/.config/niri/config.kdl, which is not
          # deployed. Point it at the config the niri session actually loads.
          plugin_settings."kenn/keybind-cheatsheet".niri_config = "${inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.niri-config-plain}";
        }
      );
    };
  };
}
