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
      credentials
      sopsFallback
      # litellm  # Disabled
      agentgateway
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
        config.dev.services.llm = {
          litellm = {
            enable = false;
            withCredentials.enable = true;
            port = lib.mkDefault 4000;
          };
          agentgateway = {
            enable = true;
            withCredentials.enable = true;
            port = lib.mkDefault 8080;
          };
        };
      })
    ];
  };
}
