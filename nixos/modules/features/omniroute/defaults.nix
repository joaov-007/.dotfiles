{self, ...}: {
  flake.modules.nixos.omniroute = {pkgs, ...}: {
    imports = [self.modules.nixos.podman];

    virtualisation.oci-containers.containers.omniroute = {
      image = "ghcr.io/diegosouzapw/omniroute:latest";
      ports = ["127.0.0.1:20128:20128/tcp"];
      environment = {
        PORT = "20128";
      };
      extraOptions = [
        "--cap-drop=ALL"
        "--security-opt=no-new-privileges:true"
      ];
    };
  };
}
