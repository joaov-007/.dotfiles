{
  self,
  moduleWithSystem,
  ...
}:
{
  flake.modules.nixos.security = moduleWithSystem (
    { ... }:
    let
      modules = with self.modules.nixos; [
        securityBase
        resourceLimits
        audit
        auditGotify
        securityNotify
        aide
        loginAlert
        clamav
        securityTools
      ];
    in
    {
      imports = modules;
    }
  );
}
