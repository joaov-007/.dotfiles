{
  self,
  inputs,
  ...
}: {
  flake.modules.nixos.doas = {
    pkgs,
    lib,
    config,
    ...
  }: {
    security.doas.enable = true;

    security.doas.extraRules = [
      {
        groups = ["wheel"];
        keepEnv = true;
        persist = true;
      }
    ];

    security.sudo.enable = false;

    systemd.tmpfiles.rules = [
      "d /usr/local/bin 0755 root root -"
      "L+ /usr/local/bin/sudo - - - - /run/wrappers/bin/doas"
    ];

    environment = {
      systemPackages = [pkgs.doas];
      localBinInPath = true;
    };
  };
}
