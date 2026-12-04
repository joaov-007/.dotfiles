{inputs, ...}: let
  settings = {
    shell.niri_overview_type_to_launch_enabled = true;
    shell.launch_apps_as_systemd_services = true;
    # Fully-qualified plugin ids ("<author>/<plugin>"). Noctalia 5 reads this
    # list; the bind Mod+Slash in config/shared/.config/niri/binds/shell.kdl
    # needs kenn/keybind-cheatsheet enabled to open.
    plugins.enabled = ["kenn/keybind-cheatsheet"];
    theme.templates = {
      enable_builtin_templates = true;
      enable_community_templates = true;
      community_ids = ["obsidian"];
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

  flake.modules.homeManager.noctalia = {pkgs, ...}: {
    imports = [
      inputs.noctalia.homeModules.default
    ];

    programs.noctalia = {
      enable = true;
      settings =
        settings
        // {
          # The plugin defaults to ~/.config/niri/config.kdl, which is not
          # deployed. Point it at the config the niri session actually loads.
          plugin_settings."kenn/keybind-cheatsheet".niri_config = "${inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.niri-config-plain}";
        };
    };
  };
}
