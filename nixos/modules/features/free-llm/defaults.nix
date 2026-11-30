{self, ...}: {
  flake.modules.nixos.free-llm = {pkgs, ...}: {
    imports = [self.modules.nixos.podman];

    virtualisation.oci-containers.containers.free-llm = {
      image = "ghcr.io/tashfeenahmed/freellmapi:latest";
      ports = ["127.0.0.1:3001:3001/tcp"];
      environment = {
        PORT = "3001";
      };
      extraOptions = [
        "--cap-drop=ALL"
        "--security-opt=no-new-privileges:true"
      ];
    };
  };
}
