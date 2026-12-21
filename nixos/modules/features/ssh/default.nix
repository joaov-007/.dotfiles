{...}: {
  flake.modules.nixos.ssh = {
    pkgs,
    lib,
    ...
  }: {
    services.openssh = {
      enable = true;
      openFirewall = false;
      ports = [9999];
      settings = {
        LoginGraceTime = "30s";
        MaxAuthTries = 3;
        MaxStartups = "10:30:60";
        PasswordAuthentication = false;
        # Keyboard-interactive drives the PAM stack (Google Authenticator OTP).
        KbdInteractiveAuthentication = true;
        PermitRootLogin = "no";
        X11Forwarding = false;
        PermitTunnel = "no";
        ClientAliveInterval = 300;
        ClientAliveCountMax = 2;
        LogLevel = "VERBOSE";
        UsePAM = true;
        # 2FA: a valid publickey AND the PAM keyboard-interactive step (OTP).
        AuthenticationMethods = "publickey,keyboard-interactive";
      };
    };

    # Publickey + Google Authenticator TOTP via PAM.
    # NOTE: the sshd PAM service ships unixAuth=false, which gates off the
    # google_authenticator rule entirely, so force it back on or the OTP
    # prompt never appears. allowNullOTP stays false (default): accounts
    # without ~/.google_authenticator are denied, so enrol with the
    # `google-authenticator` command (in systemPackages) BEFORE activating.
    security.pam.services.sshd.googleAuthenticator.enable = true;
    security.pam.services.sshd.unixAuth = lib.mkForce true;

    # Ban IPs that fail SSH auth repeatedly. The sshd jail is created
    # automatically (port follows services.openssh.ports); its settings
    # merge with these. VERBOSE logging above feeds it via systemd journal.
    services.fail2ban = {
      enable = true;
      maxretry = 5;
      bantime = "1h";
      bantime-increment.enable = true;
      # Never ban yourself: loopback is implicit; this covers LAN + tailnet.
      ignoreIP = [
        "10.0.0.0/8"
        "192.168.0.0/16"
        "100.64.0.0/10"
      ];
      jails.sshd.settings = {
        enabled = true;
        # Explicit: the module default concatenates openssh.ports onto
        # itself ("9999,9999") once this jail is also declared here.
        port = 9999;
        backend = "systemd";
        maxretry = 5;
        bantime = "1h";
        findtime = "10m";
      };
    };

    # Expose SSH only on Tailscale, not on public interfaces.
    networking.firewall.interfaces.tailscale0.allowedTCPPorts = [9999];

    environment.systemPackages = [
      pkgs.openssh
      pkgs.google-authenticator
    ];
  };
}
