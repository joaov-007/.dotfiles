{
  inputs,
  lib,
  ...
}: let
  allowedUnfreePackages = ["openbot"];
in {
  imports = [
    inputs.flake-parts.flakeModules.modules
  ];

  config = {
    # Repo root, for modules that read tracked files from config/shared.
    # Relative to this file: nixos/modules/parts.nix -> repo root.
    _module.args.dotfilesRoot = ../..;

    systems = [
      "x86_64-linux"
      "x86_64-darwin"
      "aarch64-linux"
      "aarch64-darwin"
    ];

    perSystem = {
      pkgs,
      system,
      ...
    }: {
      _module.args.pkgs = import inputs.nixpkgs {
        inherit system;
        config.allowUnfreePredicate = pkg:
          builtins.elem (lib.getName pkg) allowedUnfreePackages;
      };

      formatter = pkgs.alejandra;
    };
  };
}
