{...}: {
  flake.modules.nixos.ssh = {pkgs, ...}: {
    services.openssh = {
      enable = true;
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
