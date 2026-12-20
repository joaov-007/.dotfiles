{ lib, ... }: {
  flake.modules.nixos.ollama =
    { config, pkgs, ... }:
    let
      cfg = config.dev.services.ollama;
    in
    {
      options.dev.services.ollama = {
        enable = lib.mkEnableOption "Ollama local model server";
        cpuOnly = lib.mkOption {
          type = lib.types.bool;
          default = true;
        };
        host = lib.mkOption {
          type = lib.types.str;
          default = "127.0.0.1";
        };
        port = lib.mkOption {
          type = lib.types.port;
          default = 11434;
        };
        models = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [
            "qwen2.5:1.5b"
            "qwen2.5-coder:1.5b"
            "qwen3:4b"
            "hf.co/mradermacher/Qwen2.5-3B-Instruct-abliterated-GGUF:Q4_K_M"
            "hf.co/bartowski/Dolphin3.0-Llama3.2-3B-GGUF:Q4_K_M"
          ];
        };
        contextLength = lib.mkOption {
          type = lib.types.ints.positive;
          default = 16384;
        };
      };
      config = lib.mkIf cfg.enable {
        services.ollama = {
          enable = true;
          package = if cfg.cpuOnly then pkgs.ollama-cpu else pkgs.ollama;
          host = cfg.host;
          port = cfg.port;
          loadModels = cfg.models;
          home = "/var/lib/ollama";
          modelsDir = "/var/lib/ollama/models";
          environmentVariables = {
            OLLAMA_NUM_PARALLEL = "1";
            OLLAMA_KEEP_ALIVE = "60m";
            OLLAMA_CONTEXT_LENGTH = toString cfg.contextLength;
          };
        };
        systemd.services.ollama.serviceConfig = {
          TimeoutStartSec = "10min";
          RuntimeMaxSec = "7d";
          MemoryHigh = "3500M";
          MemoryMax = "4G";
          Restart = "on-failure";
          RestartSec = "10s";
          StartLimitBurst = 3;
          StartLimitIntervalSec = "5min";
        };
      };
    };
}
