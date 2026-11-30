{self, ...}: {
  flake.modules.nixos.omniroute = {pkgs, ...}: {
    imports = [self.modules.nixos.podman];

    virtualisation.oci-containers.containers.omniroute = {
      image = "ghcr.io/diegosouzapw/omniroute:latest";
      ports = ["127.0.0.1:3000:3000/tcp"];
      environment = {
        PORT = "3000";
      };
      extraOptions = [
        "--cap-drop=ALL"
        "--security-opt=no-new-privileges:true"
      ];
    };
  };
}
