{
  self,
  moduleWithSystem,
  ...
}: {
  flake.modules.nixos.security = moduleWithSystem (
    {...}: let
      modules = with self.modules.nixos; [
        securityBase
        resourceLimits
        audit
        aide
        loginAlert
        clamav
        securityTools
      ];
    in {
      imports = modules;
    }
  );
}
