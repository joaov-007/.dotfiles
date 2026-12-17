{...}: {
  flake.modules.nixos.ssh = {pkgs, ...}: {
    services.openssh = {
      enable = true;
      openFirewall = false;
      settings = {
        LoginGraceTime = "30s";
        MaxAuthTries = 3;
        PasswordAuthentication = false;
        KbdInteractiveAuthentication = true;
        PermitRootLogin = "no";
        UsePAM = true;
        AuthenticationMethods = "publickey,keyboard-interactive:pam";
      };
    };

    security.pam.services.sshd = {
      unixAuth = false;
      googleAuthenticator.enable = true;
      allowNullOTP = false;
    };

    networking.firewall.interfaces.tailscale0.allowedTCPPorts = [22];

    environment.systemPackages = [
      pkgs.google-authenticator
      pkgs.openssh
    ];
  };
}
