{self, ...}: {
  flake.modules.nixos.free-llm = {
    pkgs,
    lib,
    ...
  }: {
    imports = [self.modules.nixos.podman];

    virtualisation.oci-containers.containers.free-llm = {
      # Pinned by digest so a rebuild cannot silently change router behavior.
      image = "ghcr.io/tashfeenahmed/freellmapi@sha256:0228792f7ebe9be9e6d27ea5b51372f5a23b99e0d074e1be54eb163c24dc63bd";
      ports = ["127.0.0.1:3001:3001/tcp"];
      # The SQLite database holds provider keys and settings. Without this
      # mount every container restart loses the dashboard setup.
      volumes = ["/var/lib/free-llm:/app/server/data"];
      environment = {
        PORT = "3001";
        NODE_ENV = "production";
      };
      environmentFiles = ["/etc/freellmapi.env"];
      # The image entrypoint starts as root, fixes ownership of the data
      # directory, then drops to its node user with setpriv. cap-drop=ALL
      # blocked that drop ("setpriv: setresuid failed: Operation not
      # permitted"), so grant only the capabilities the entrypoint needs.
      # They are gone after it execs the unprivileged server.
      extraOptions = [
        "--cap-drop=ALL"
        "--cap-add=CHOWN"
        "--cap-add=SETUID"
        "--cap-add=SETGID"
        "--security-opt=no-new-privileges:true"
      ];
    };

    # ENCRYPTION_KEY is required in production and must survive restarts,
    # otherwise the encrypted provider keys in SQLite cannot be decrypted.
    # Generate it once, root-owned and outside the Nix store; never print it.
    systemd.services.podman-free-llm.preStart = lib.mkBefore ''
      env=/etc/freellmapi.env
      if [ ! -e "$env" ]; then
        ${pkgs.coreutils}/bin/touch "$env"
      fi
      ${pkgs.coreutils}/bin/chmod 0600 "$env"
      if ! ${pkgs.gnugrep}/bin/grep -q '^ENCRYPTION_KEY=..' "$env"; then
        value="$(${pkgs.openssl}/bin/openssl rand -hex 32)"
        ${pkgs.coreutils}/bin/printf 'ENCRYPTION_KEY=%s\n' "$value" >> "$env"
      fi
    '';

    systemd.tmpfiles.rules = [
      "f /etc/freellmapi.env 0600 root root -"
      "d /var/lib/free-llm 0750 root root -"
    ];
  };
}
