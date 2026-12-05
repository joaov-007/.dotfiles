{
  lib,
  moduleWithSystem,
  ...
}: {
  perSystem = {pkgs, ...}: {
    packages = lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
      openbot = pkgs.callPackage ./_package.nix {};
    };
  };

  flake.modules.nixos.openbot = moduleWithSystem ({self', ...}: {...}: {
    environment.systemPackages = [self'.packages.openbot];
  });
}
