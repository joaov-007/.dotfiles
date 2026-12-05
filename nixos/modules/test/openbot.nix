{self, ...}: {
  perSystem = {
    pkgs,
    system,
    lib,
    ...
  }: let
    bacon = self.nixosConfigurations.bacon.config;
    openbotInstalled = builtins.any (package:
      (package.pname or "") == "openbot")
    bacon.environment.systemPackages;
  in {
    # Pure config assertion: verify the feature module exposes the package
    # without building the AppImage or the NixOS closure.
    checks = lib.optionalAttrs (system != "x86_64-darwin") {
      openbot-feature = assert lib.asserts.assertMsg openbotInstalled
      "The OpenBot NixOS feature must install OpenBot in the system profile";
        pkgs.runCommand "openbot-check" {} "touch $out";
    };
  };
}
