{lib, pkgs, ...}: {
  flake.modules.nixos.llmOptions = {...}: {
    options.dev.services = {
      litellm = lib.mkOption {
        default = {};
        type = lib.types.submodule ({...}: {
          options = {
            enable = lib.mkEnableOption "LLM gateway";
            withCredentials.enable = lib.mkOption {
              type = lib.types.bool;
              default = true;
              description = "Load service secrets from encrypted systemd credentials.";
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
        });
      };
      agentgateway = lib.mkOption {
        default = {};
        type = lib.types.submodule ({...}: {
          options = {
            enable = lib.mkEnableOption "AgentGateway LLM router";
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
        });
      };
          maxConcurrent = lib.mkOption {
            type = lib.types.ints.positive;
            default = 4;
          };
          queueDepth = lib.mkOption {
            type = lib.types.ints.nonnegative;
            default = 8;
            description = "Reserved for a future agentgateway queue; agentgateway currently sheds excess requests with HTTP 503 instead of queuing.";
          };
          requestTimeout = lib.mkOption {
            type = lib.types.str;
            default = "30s";
            description = "Agentgateway backend request timeout (systemd duration).";
          };
        };
      });
      config.dev.services.agentgateway = {
        port = lib.mkDefault 8080;
        maxConcurrent = lib.mkDefault 4;
        queueDepth = lib.mkDefault 8;
        requestTimeout = lib.mkDefault "30s";
      };
    };
    config.dev.services.litellm.port = lib.mkDefault 4000;
    config.dev.services.agentgateway.port = lib.mkDefault 8080;
  };

  flake.modules.nixos.agentgateway = {
    config,
    lib,
    pkgs,
    ...
  }: let
    cfg = config.dev.services.agentgateway;
    credentialNames = [
      "OPENAI_API_KEY"
      "ANTHROPIC_API_KEY"
      "MISTRAL_API_KEY"
      "OPENROUTER_API_KEY"
      "ZAI_API_KEY"
      "OPENCODE_API_KEY"
      "AGENTGATEWAY_SESSION_KEY"
    ];
    credentialDir = "/var/lib/credentials";
    version = "1.8.1";
    agentgateway = pkgs.stdenvNoCC.mkDerivation {
      pname = "agentgateway";
      inherit version;
      src = pkgs.fetchurl {
        url = "https://github.com/agentgateway/agentgateway/releases/download/v${version}/agentgateway-linux-amd64";
        hash = "sha256-ae0RnXlLdy6uq4TnOEBDqFV8OzNsehmIKErWglSbsZE=";
      };
      dontUnpack = true;
      installPhase = ''
        install -Dm755 "$src" "$out/bin/agentgateway"
      '';
      meta = {
        description = "Rust-based LLM and agent gateway";
        homepage = "https://github.com/agentgateway/agentgateway";
        license = lib.licenses.asl20;
        mainProgram = "agentgateway";
        platforms = ["x86_64-linux"];
      };
    };
    fullConfigFile = pkgs.writeText "agentgateway.yaml" ''
      frontendPolicies:
        http:
          maxConcurrentRequests: ${toString cfg.maxConcurrent}
      config:
        adminAddr: "127.0.0.1:15000"
        backend:
          h2KeepaliveInterval: 30s
          h2KeepaliveTimeout: 5s
        logging:
          level: ${cfg.logLevel}
          format: ${
        if cfg.logStyle == "pretty"
        then "text"
        else "json"
      }
      gateways:
        default:
          bindAddress: ${cfg.host}
          port: ${toString cfg.port}
      llm:
        policies:
          timeout:
            requestTimeout: ${cfg.requestTimeout}
          retry:
            attempts: 2
            codes: [429, 500, 502, 503, 504]
            backoff: 1s
        models:
          - name: local-general
            visibility: internal
            provider: ollama
            params:
              model: qwen2.5:1.5b
          - name: cloud-mistral
            visibility: internal
            provider: mistral
            params:
              model: mistral-small-latest
              apiKey: {file: "$CREDENTIALS_DIRECTORY/MISTRAL_API_KEY"}
          - name: cloud-openrouter
            visibility: internal
            provider: openrouter
            params:
              model: openrouter/free
              apiKey: {file: "$CREDENTIALS_DIRECTORY/OPENROUTER_API_KEY"}
          - name: "auto-local"
            provider: ollama
            params:
              model: qwen2.5:1.5b
          - name: "mistral/mistral-small-latest"
            provider: mistral
            params:
              model: mistral-small-latest
              apiKey: {file: "$CREDENTIALS_DIRECTORY/MISTRAL_API_KEY"}
          - name: "mistral/codestral-latest"
            provider: mistral
            params:
              model: codestral-latest
              apiKey: {file: "$CREDENTIALS_DIRECTORY/MISTRAL_API_KEY"}
          - name: "openrouter/openrouter/free"
            provider: openrouter
            params:
              model: openrouter/free
              apiKey: {file: "$CREDENTIALS_DIRECTORY/OPENROUTER_API_KEY"}
          - name: "openai/*"
            provider: openAI
            params:
              apiKey: {file: "$CREDENTIALS_DIRECTORY/OPENAI_API_KEY"}
            transformation:
              model: llmRequest.model.stripPrefix("openai/")
          - name: "anthropic/*"
            provider: anthropic
            params:
              apiKey: {file: "$CREDENTIALS_DIRECTORY/ANTHROPIC_API_KEY"}
            transformation:
              model: llmRequest.model.stripPrefix("anthropic/")
          - name: "mistral/*"
            provider: mistral
            params:
              apiKey: {file: "$CREDENTIALS_DIRECTORY/MISTRAL_API_KEY"}
            transformation:
              model: llmRequest.model.stripPrefix("mistral/")
          - name: "zai/*"
            provider:
              custom:
                formats:
                  - type: completions
            params:
              apiKey: {file: "$CREDENTIALS_DIRECTORY/ZAI_API_KEY"}
              baseUrl: "https://api.z.ai/api/paas/v4"
            transformation:
              model: llmRequest.model.stripPrefix("zai/")
          - name: "opencode/*"
            provider:
              custom:
                formats:
                  - type: completions
            params:
              apiKey: {file: "$CREDENTIALS_DIRECTORY/OPENCODE_API_KEY"}
              baseUrl: "https://opencode.ai/inference/openai/v1"
            transformation:
              model: llmRequest.model.stripPrefix("opencode/")
        virtualModels:
          - name: auto
            routing:
              failover:
                targets:
                  - model: local-general
                    priority: 0
                  - model: cloud-mistral
                    priority: 1
                  - model: cloud-openrouter
                    priority: 2
    '';
    localConfigFile = pkgs.writeText "agentgateway-local.yaml" ''
      frontendPolicies:
        http:
          maxConcurrentRequests: ${toString cfg.maxConcurrent}
      config:
        adminAddr: "127.0.0.1:15000"
        backend:
          h2KeepaliveInterval: 30s
          h2KeepaliveTimeout: 5s
        logging:
          level: ${cfg.logLevel}
          format: ${
        if cfg.logStyle == "pretty"
        then "text"
        else "json"
      }
      gateways:
        default:
          bindAddress: ${cfg.host}
          port: ${toString cfg.port}
      llm:
        policies:
          timeout:
            requestTimeout: ${cfg.requestTimeout}
          retry:
            attempts: 2
            codes: [429, 500, 502, 503, 504]
            backoff: 1s
        models:
          - name: local-general
            visibility: internal
            provider: ollama
            params:
              model: qwen2.5:1.5b
          - name: auto-local
            provider: ollama
            params:
              model: qwen2.5:1.5b
        virtualModels:
          - name: auto
            routing:
              failover:
                targets:
                  - model: local-general
                    priority: 0
    '';
    configFile =
      if cfg.withCredentials.enable
      then fullConfigFile
      else localConfigFile;
  in {
    config = lib.mkIf cfg.enable {
      credentials.names = lib.mkIf cfg.withCredentials.enable credentialNames;

      systemd.services.agentgateway = let
        startAgentgateway = pkgs.writeShellApplication {
          name = "start-agentgateway";
          runtimeInputs = [agentgateway pkgs.coreutils];
          text = ''
            set -eu
            config_file=${lib.escapeShellArg "${configFile}"}
            ${
              if cfg.withCredentials.enable
              then ''
                missing=0
                for name in ${lib.escapeShellArgs credentialNames}; do
                  if [ ! -r "''${CREDENTIALS_DIRECTORY:?}/$name" ]; then
                    echo "agentgateway: missing credential $name; falling back to local-only config" >&2
                    missing=1
                  fi
                done
                if [ "$missing" -ne 0 ]; then
                  config_file=${lib.escapeShellArg "${localConfigFile}"}
                  unset SESSION_KEY || true
                fi
              ''
              else ""
            }
            exec agentgateway -f "$config_file"
          '';
        };
      in {
        description = "Agentgateway local LLM router";
        wantedBy = ["multi-user.target"];
        after = ["network-online.target"];
        wants = ["network-online.target"];
        serviceConfig =
          {
            Type = "simple";
            DynamicUser = true;
            StateDirectory = "agentgateway";
            StateDirectoryMode = "0700";
            UMask = "0077";
            ExecStart = "${startAgentgateway}/bin/start-agentgateway";
            Restart = "on-failure";
            RestartPreventExitStatus = 78;
            NoNewPrivileges = true;
            CPUQuota = "50%";
            MemoryMax = "512M";
            MemoryHigh = "384M";
            MemorySwapMax = "512M";
            LimitCPU = 120;
            LimitRTPRIO = 0;
            LimitMEMLOCK = 0;
            PrivateTmp = true;
            ProtectSystem = "strict";
            ProtectHome = true;
          }
          // lib.optionalAttrs cfg.withCredentials.enable {
            LoadCredentialEncrypted = map (name: "${name}:${credentialDir}/${name}.cred") credentialNames;
            Environment = "SESSION_KEY=%d/AGENTGATEWAY_SESSION_KEY";
          };
      };
      systemd.services.ollama.serviceConfig = {
        CPUQuota = "200%";
        MemoryMax = "4G";
        MemoryHigh = "3G";
        MemorySwapMax = "4G";
        LimitRTPRIO = 0;
        LimitMEMLOCK = 0;
      };
      services.ollama = {
        enable = true;
        package = pkgs.ollama-cpu;
        host = "127.0.0.1";
        port = 11434;
        environmentVariables = {
          OLLAMA_MAX_LOADED_MODELS = "1";
          OLLAMA_NUM_PARALLEL = "1";
          OLLAMA_KEEP_ALIVE = "60m";
          OLLAMA_CONTEXT_LENGTH = "4096";
        };
      };
    };
  };
}
