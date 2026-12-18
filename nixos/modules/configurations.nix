{ config, lib, ... }: {
  options.dev = {
    services = {
      llm = lib.mkOption {
        default = { };
        type = lib.types.attrsOf (
          lib.types.submodule (
            { ... }: {
              options = {
                # LLM gateway general options
                enable = lib.mkEnableOption "LLM gateway service";
                withCredentials.enable = lib.mkOption {
                  type = lib.types.bool;
                  default = true;
                  description = "Load service secrets from encrypted systemd credentials.";
                };
                host = lib.mkOption {
                  type = lib.types.str;
                  default = "127.0.0.1";
                  description = "LLM service bind host";
                };
                port = lib.mkOption { type = lib.types.port; };
                logLevel = lib.mkOption {
                  type = lib.types.enum [
                    "debug"
                    "info"
                    "warn"
                    "error"
                  ];
                  default = "info";
                  description = "Logging level";
                };
                logStyle = lib.mkOption {
                  type = lib.types.enum [
                    "json"
                    "pretty"
                  ];
                  default = "json";
                  description = "Logging style";
                };

                # Ollama-specific options
                ollama = lib.mkSubOptions {
                  enable = lib.mkEnableOption "Ollama server";
                  models = lib.mkOption {
                    type = lib.types.listOf lib.types.str;
                    default = [ "qwen2.5:1.5b" ];
                    description = "Ollama models to load";
                  };
                };

                # AgentGateway-specific options
                agentgateway = lib.mkSubOptions {
                  enable = lib.mkEnableOption "AgentGateway LLM router";
                  withCredentials.enable = lib.mkOption {
                    type = lib.types.bool;
                    default = true;
                    description = "Load credentials from encrypted storage";
                  };
                  host = lib.mkOption {
                    type = lib.types.str;
                    default = "127.0.0.1";
                    description = "AgentGateway bind host";
                  };
                  port = lib.mkOption {
                    type = lib.types.port;
                  };
                  logLevel = lib.mkOption {
                    type = lib.types.enum [
                      "debug"
                      "info"
                      "warn"
                      "error"
                    ];
                    default = "info";
                    description = "Logging level";
                  };
                  logStyle = lib.mkOption {
                    type = lib.types.enum [
                      "json"
                      "pretty"
                    ];
                    default = "json";
                    description = "Logging style";
                  };
                };

                # LiteLLM-specific options
                litellm = lib.mkSubOptions {
                  enable = lib.mkEnableOption "LiteLLM proxy";
                  withCredentials.enable = lib.mkOption {
                    type = lib.types.bool;
                    default = true;
                    description = "Load credentials from encrypted storage";
                  };
                  host = lib.mkOption {
                    type = lib.types.str;
                    default = "127.0.0.1";
                    description = "LiteLLM proxy bind host";
                  };
                  port = lib.mkOption {
                    type = lib.types.port;
                  };
                  logLevel = lib.mkOption {
                    type = lib.types.enum [
                      "debug"
                      "info"
                      "warn"
                      "error"
                    ];
                    default = "info";
                    description = "Logging level";
                  };
                  logStyle = lib.mkOption {
                    type = lib.types.enum [
                      "json"
                      "pretty"
                    ];
                    default = "json";
                    description = "Logging style";
                  };
                };
              };
            }
          )
        );
      };
    };
  };
}
