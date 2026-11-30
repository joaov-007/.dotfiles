{
  inputs,
  ...
}: {
  flake.overlays.stable = final: prev: {
    stable = import "${inputs.nixos-stable}" {
      system = prev.stdenv.hostPlatform.system;
      config = {
        allowUnfree = prev.config.allowUnfree or false;
        allowUnfreePredicate =
          if prev.config ? allowUnfreePredicate && prev.config.allowUnfreePredicate != null
          then prev.config.allowUnfreePredicate
          else _: false;
      };
    };

    latest = final;
  };
}
