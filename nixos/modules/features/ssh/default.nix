{...}: {
  flake.modules.nixos.ssh = {pkgs, ...}: {
    # Keep disabled until the account has enrolled a TOTP secret.
    services.openssh = {
      enable = false;
      settings = {
        PasswordAuthentication = false;
        KbdInteractiveAuthentication = true;
        UsePAM = true;
        AuthenticationMethods = "publickey,keyboard-interactive:pam";
      };
    };

    security.pam.services.sshd.googleAuthenticator.enable = true;

    environment.systemPackages = [
      pkgs.google-authenticator
      pkgs.openssh
    ];
  };
}
