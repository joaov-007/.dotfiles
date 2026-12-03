{
  inputs,
  moduleWithSystem,
  ...
}: {
  perSystem = moduleWithSystem (
    {
      pkgs,
      self',
      ...
    }: {
      packages.noctalia =
        (inputs.wrappers-modules.lib.wrapModule {
          imports = [inputs.wrappers-modules.wrapperModules.noctalia-shell];
          inherit pkgs;
          package = inputs.noctalia.packages.${pkgs.stdenv.hostPlatform.system}.default;
          settings = inputs.self.noctaliaSettings;
        }).wrapper;

      packages.niri = inputs.wrappers-modules.wrappers.niri.wrap {
        inherit pkgs;
        settings = inputs.self.niriSettings {
          inherit pkgs;
          colors = inputs.self.desktopPalette;
          noctalia = self'.packages.noctalia;
        };
      };

      # Same config as packages.niri, but with bare KDL node names (binds {,
      # Mod+Key ...). The keybind-cheatsheet plugin only recognises bare words;
      # the wrapper quotes every name. niri reads both forms.
      packages.niri-config-plain =
        pkgs.runCommand "niri-config.kdl" {} ''
          sed -E \
            -e 's/^([[:space:]]*)"([A-Za-z0-9+_-]+)"([[:space:]{]|$)/\1\2\3/' \
            -e 's/"([A-Za-z0-9_-]+)"=/\1=/g' \
            ${self'.packages.niri}/niri-config.kdl > $out
        '';
    }
  );
}
