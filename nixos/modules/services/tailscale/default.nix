{...}: {
  flake.modules.nixos.tailscale = {pkgs, ...}: {
    # Tailscale daemon + `tailscale` CLI. Login is done once with:
    #   sudo tailscale up
    services.tailscale = {
      enable = true;
      openFirewall = true; # UDP 41641 for direct connections
      useRoutingFeatures = "client";
    };

    # Tray GUI for Tailscale (talks to the tailscaled daemon above)
    environment.systemPackages = [pkgs.trayscale];
  };
}
