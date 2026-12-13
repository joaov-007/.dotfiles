{
  self,
  moduleWithSystem,
  ...
}: {
  flake.modules.nixos.security = moduleWithSystem ({...}: let
    modules = with self.modules.nixos; [
      securityBase
      audit
      aide
      clamav
      securityTools
    ];
  in {
    imports = modules;
  });
}
