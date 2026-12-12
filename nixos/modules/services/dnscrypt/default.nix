{...}: {
  flake.modules.nixos.dnscrypt = {pkgs, ...}: let
    # HaGeZi Multi PRO, wildcard format, pinned to a commit so builds are reproducible.
    # To update: pick a new commit of hagezi/dns-blocklists, change url and hash.
    blocklist = pkgs.fetchurl {
      url = "https://raw.githubusercontent.com/hagezi/dns-blocklists/dd1c48a64b9f97e7523fc5622bab051a243302ce/wildcard/pro.txt";
      sha256 = "1mmv3h6b6in1ihmy0b7zq3iygd1rmf6npfq11m8sgfh7s297lrdw";
    };
  in {
    # Encrypted DNS on loopback only. NetworkManager keeps managing the connection,
    # but stops writing DNS servers, so DHCP cannot override 127.0.0.1.
    services.dnscrypt-proxy = {
      enable = true;
      settings = {
        listen_addresses = ["127.0.0.1:53" "[::1]:53"];
        block_ipv6 = true; # no IPv6 internet here: answer AAAA locally, avoid timeouts
        server_names = [
          "quad9-dnscrypt-ip4-nofilter-pri" # DNSSEC, no filtering, no client IP logs (vendor claim)
          "dnsforge.de-nofilter" # DNSSEC, non-logging (operator claim)
        ];
        require_dnssec = true;
        require_nolog = true;
        require_nofilter = true; # blocking is done locally by the blocklist below
        # Bootstrap only: used to resolve the resolver-list URLs at startup,
        # never answers client queries (ignore_system_dns = true above).
        # Quad9 only — no Google (8.8.8.8) fallback in the generated config.
        bootstrap_resolvers = ["9.9.9.11:53" "149.112.112.11:53"];
        ignore_system_dns = true;
        blocked_names.blocked_names_file = "${blocklist}";
        allowed_names.allowed_names_file = "${./allowlist.txt}";
      };
    };

    networking.networkmanager.dns = "none";
    networking.nameservers = ["127.0.0.1" "::1"];
    services.resolved.enable = false;
  };
}
