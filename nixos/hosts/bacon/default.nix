{
  inputs,
  self,
  ...
}: {
  flake.nixosConfigurations.bacon = inputs.nixpkgs.lib.nixosSystem {
    modules = with self.modules.nixos; [
      # Host and hardware
      bacon
      intelDrivers

      # System, desktop, and user profiles
      desktop
      development
      home
      nixIndexDatabase

      # Security and host services
      ssh
      sshLoginNotify
      credentials
      sopsFallback
      # litellm  # Disabled
      agentgateway
      ollama
      tor
      dnscrypt
      doas
      tailscale
      ({lib, ...}: {
        options.dev.services.llm = lib.mkOption {
          default = {};
          type = lib.types.attrsOf (lib.types.submodule ({...}: {
            options = {
              enable = lib.mkEnableOption "LLM gateway";
              withCredentials.enable = lib.mkOption {
                type = lib.types.bool;
                default = true;
              };
              host = lib.mkOption {
                type = lib.types.str;
                default = "127.0.0.1";
              };
              port = lib.mkOption {type = lib.types.port;};
              logLevel = lib.mkOption {
                type = lib.types.enum ["debug" "info" "warn" "error"];
                default = "info";
              };
              logStyle = lib.mkOption {
                type = lib.types.enum ["json" "pretty"];
                default = "json";
              };
            };
          }));
        };
        config.dev.services.ollama = {
          enable = true;
          cpuOnly = true;
          port = 11434;
          contextLength = 16384;
        };
        config.dev.services.llm = {
          litellm = {
            enable = false;
            withCredentials.enable = true;
            port = lib.mkDefault 4000;
          };
          agentgateway = {
            enable = true;
            # Credentials (rbw -> credentials-sync -> /var/lib/credentials/*.cred) are
            # not provisioned on this host yet; missing .cred files make systemd fail at
            # CREDENTIALS (243/CREDENTIALS) before the service starts. Run local-only
            # until credentials are synced, then set withCredentials.enable = true.
            withCredentials.enable = false;
            port = lib.mkDefault 8080;
          };
        };
      })
    ];
  };
}
