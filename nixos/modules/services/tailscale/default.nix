{...}: {
  flake.modules.nixos.tailscale = {pkgs, ...}: {
    # Tailscale daemon + `tailscale` CLI. Login is done once with:
    #   sudo tailscale up
    services.tailscale = {
      enable = true;
      openFirewall = true; # UDP 41641 for direct connections
      useRoutingFeatures = "client";
      # Must stay false here: this machine uses dnscrypt-proxy on 127.0.0.1:53
      # as its only DNS. useRoutingFeatures = "client" alone still lets
      # Tailscale push its MagicDNS resolvers into /etc/resolv.conf via
      # systemd-resolved-style handling, which would bypass dnscrypt-proxy.
      # Verified 2026-12-12: `tailscale dns status` said "enabled" while
      # CorpDNS was true, until accept-dns was turned off. Fix by hand with:
      #   tailscale set --accept-dns=false
      # (extraUpFlags is not used: it only applies at `tailscale up` time
      # and would be lost on the next manual `tailscale up`.)
      extraSetFlags = ["--accept-dns=false"];
    };

    # Tray GUI for Tailscale (talks to the tailscaled daemon above)
    environment.systemPackages = [pkgs.trayscale];
  };
}
