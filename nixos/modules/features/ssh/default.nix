{ ... }: {
  flake.modules.nixos.ssh =
    {
      config,
      pkgs,
      ...
    }:
    {
      services.openssh = {
        enable = true;
        openFirewall = false;
        ports = [ 9999 ];
        settings = {
          # Total budget for publickey + OTP typing; 30s timed out on
          # Termux (switching to the authenticator app takes longer).
          LoginGraceTime = "120s";
          MaxAuthTries = 3;
          MaxSessions = 5;
          MaxStartups = "10:30:60";
	  ChannelTimeout = "session=900";
	  UnusedConnectionTimeout = 900;
          PasswordAuthentication = false;
          PermitEmptyPasswords = false;
          # Keyboard-interactive drives the PAM stack (Google Authenticator OTP).
          KbdInteractiveAuthentication = true;
          PermitRootLogin = "no";
          X11Forwarding = false;
          AllowAgentForwarding = false;
          AllowTcpForwarding = false;
          AllowStreamLocalForwarding = false;
          PermitTunnel = "no";
          PermitUserEnvironment = false;
          ClientAliveInterval = 300;
          ClientAliveCountMax = 2;
          LogLevel = "VERBOSE";
          UsePAM = true;
          # 2FA: a valid publickey AND the PAM keyboard-interactive step (OTP).
          AuthenticationMethods = "publickey,keyboard-interactive";
          # Only the owner account can SSH in.
          AllowUsers = [ "joaov" ];
          # Bind only on the tailnet IP: defence in depth on top of the
          # tailscale0-only firewall rule, so a firewall mistake cannot
          # expose SSH on LAN/public interfaces.
          ListenAddress = "100.94.95.73";
        };
      };

      # Publickey + Google Authenticator TOTP only; no PAM password prompt.
      # The declarative googleAuthenticator option lives in a block gated on
      # unixAuth, which sshd ships as false, so enable=true alone emits no
      # rule; forcing unixAuth on adds a password prompt whose failure sinks
      # the whole stack even when the OTP is accepted (seen in journal:
      # pam_unix failure + pam_google_auth accepted -> PAM failure). Emit the
      # rule directly instead: sufficient = a correct OTP skips pam_deny,
      # no nullok = accounts without ~/.google_authenticator are denied.
      security.pam.services.sshd.rules.auth.google-authenticator = {
        order = config.security.pam.services.sshd.rules.auth.unix.order - 100;
        control = "sufficient";
        modulePath = "${pkgs.google-authenticator}/lib/security/pam_google_authenticator.so";
        settings.no_increment_hotp = true;
      };

      # Ban IPs that fail SSH auth repeatedly. The sshd jail is created
      # automatically (port follows services.openssh.ports); its settings
      # merge with these. VERBOSE logging above feeds it via systemd journal.
      services.fail2ban = {
        enable = true;
        maxretry = 5;
        bantime = "1h";
        bantime-increment.enable = true;
        # Never ban loopback. Do not ignore the Tailscale CGNAT range here:
        # a lost/compromised tailnet peer should still hit the ban path.
        # If you need a trusted admin exception, add that exact IP only.
        ignoreIP = [
          "127.0.0.1/8"
          "::1"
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
      networking.firewall.interfaces.tailscale0.allowedTCPPorts = [ 9999 ];

      environment.systemPackages = [
        pkgs.openssh
        pkgs.google-authenticator
      ];
    };
}
