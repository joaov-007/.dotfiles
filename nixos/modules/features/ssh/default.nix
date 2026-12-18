{...}: {
  flake.modules.nixos.ssh = {pkgs, ...}: {
    # Requires each SSH user to have an enrolled TOTP secret (~/.google_authenticator).
    services.openssh = {
      enable = true;
      openFirewall = false;
      settings = {
        LoginGraceTime = "30s";
        MaxAuthTries = 3;
        MaxStartups = "10:30:60";
        PasswordAuthentication = false;
        KbdInteractiveAuthentication = true;
        PermitRootLogin = "no";
        X11Forwarding = false;
        PermitTunnel = "no";
        ClientAliveInterval = 300;
        ClientAliveCountMax = 2;
        LogLevel = "VERBOSE";
        UsePAM = true;
        AuthenticationMethods = "publickey,keyboard-interactive:pam";
      };
    };

    security.pam.services.sshd = {
      unixAuth = false;
      googleAuthenticator.enable = true;
    };

    # Expose SSH only on Tailscale, not on public interfaces.
    networking.firewall.interfaces.tailscale0.allowedTCPPorts = [22];

    environment.systemPackages = [
      pkgs.google-authenticator
      pkgs.openssh
    ];
  };
}
