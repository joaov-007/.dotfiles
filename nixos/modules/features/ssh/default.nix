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

    # Nixpkgs marks custom PAM rules experimental; verify the rendered PAM
    # stack after Nixpkgs updates. Use OTP as a sufficient method before the
    # deny fallback, so publickey + OTP works without enabling PAM passwords.
    security.pam.services.sshd.rules.auth.google_authenticator = {
      enable = true;
      order = 12400;
      control = "sufficient";
      modulePath = "${pkgs.google-authenticator}/lib/security/pam_google_authenticator.so";
    };

    networking.firewall.interfaces.tailscale0.allowedTCPPorts = [22];

    environment.systemPackages = [
      pkgs.google-authenticator
      pkgs.openssh
    ];
  };
}
