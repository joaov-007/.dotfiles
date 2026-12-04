{
  self,
  moduleWithSystem,
  ...
}: {
  # Subgroup: container runtime for development (Podman).
  flake.modules.nixos.devContainers = moduleWithSystem ({...}: {
    imports = with self.modules.nixos; [
      podman
    ];
  });
}
