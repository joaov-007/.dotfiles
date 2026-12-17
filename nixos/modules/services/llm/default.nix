{lib, ...}: {
  flake.modules.nixos.llmOptions = { ... }: {
    options.dev.services.llm = lib.mkOption {
      default = {};
      type = lib.types.attrsOf (lib.types.submodule ({...}: {
        options = {
          enable = lib.mkEnableOption "LLM gateway";
          withCredentials.enable = lib.mkOption { type = lib.types.bool; default = true; description = "Load service secrets from encrypted systemd credentials."; };
          host = lib.mkOption { type = lib.types.str; default = "127.0.0.1"; };
          port = lib.mkOption { type = lib.types.port; };
          logLevel = lib.mkOption { type = lib.types.enum [ "debug" "info" "warn" "error" ]; default = "info"; };
          logStyle = lib.mkOption { type = lib.types.enum [ "json" "pretty" ]; default = "json"; };
        };
      }));
    };
    config.dev.services.llm = {
      litellm.port = lib.mkDefault 4000;
      bifrost.port = lib.mkDefault 8080;
    };
  };
}
