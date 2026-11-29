{self, ...}: {
  flake.modules.nixos.litellm = {
    lib,
    pkgs,
    ...
  }: let
    # Add a provider here and in cloudModels/autoModels below; its key is
    # declared in /etc/litellm.env by the container preStart hook.
    cloudCredentials = [
      "GROQ_API_KEY"
      "MISTRAL_API_KEY"
      "OPENROUTER_API_KEY"
      "OPENAI_API_KEY"
      "ANTHROPIC_API_KEY"
      "GEMINI_API_KEY"
      "DEEPSEEK_API_KEY"
      "COHERE_API_KEY"
      "TOGETHERAI_API_KEY"
      "XAI_API_KEY"
      "CEREBRAS_API_KEY"
      "FIREWORKS_AI_API_KEY"
      "ZAI_API_KEY"
      "INCEPTION_API_KEY"
      "FREE_LLM_API_KEY"
    ];

    cloudModels = [
      {
        name = "cloud-groq";
        model = "groq/openai/gpt-oss-20b";
        key = "GROQ_API_KEY";
      }
      {
        name = "cloud-groq-big";
        model = "groq/openai/gpt-oss-120b";
        key = "GROQ_API_KEY";
      }
      {
        name = "cloud-mistral";
        model = "mistral/mistral-small-latest";
        key = "MISTRAL_API_KEY";
      }
      {
        name = "cloud-mistral-mini";
        model = "mistral/ministral-8b-latest";
        key = "MISTRAL_API_KEY";
      }
      {
        name = "cloud-code";
        model = "mistral/codestral-latest";
        key = "MISTRAL_API_KEY";
      }
      {
        name = "cloud-openrouter";
        model = "openrouter/liquid/lfm-3-1.7b:free";
        key = "OPENROUTER_API_KEY";
      }
      {
        name = "cloud-nemotron";
        model = "openrouter/nvidia/nemotron-3.5-lightning:free";
        key = "OPENROUTER_API_KEY";
      }
      {
        name = "cloud-gemma";
        model = "openrouter/google/gemma-4-31b-it:free";
        key = "OPENROUTER_API_KEY";
      }
      {
        name = "cloud-free";
        model = "openrouter/openrouter/free";
        key = "OPENROUTER_API_KEY";
      }
      {
        name = "cloud-openai";
        model = "openai/gpt-4o-mini";
        key = "OPENAI_API_KEY";
      }
      {
        name = "cloud-anthropic";
        model = "anthropic/claude-3-5-haiku-20241022";
        key = "ANTHROPIC_API_KEY";
      }
      {
        name = "cloud-gemini";
        model = "gemini/gemini-2.0-flash";
        key = "GEMINI_API_KEY";
      }
      {
        name = "cloud-deepseek";
        model = "deepseek/deepseek-chat";
        key = "DEEPSEEK_API_KEY";
      }
      {
        name = "cloud-cohere";
        model = "cohere/command-r7b-12-2024";
        key = "COHERE_API_KEY";
      }
      {
        name = "cloud-together";
        model = "together_ai/meta-llama/Llama-3.3-70B-Instruct-Turbo";
        key = "TOGETHERAI_API_KEY";
      }
      {
        name = "cloud-xai";
        model = "xai/grok-2-1212";
        key = "XAI_API_KEY";
      }
      {
        name = "cloud-cerebras";
        model = "cerebras/llama3-70b-instruct";
        key = "CEREBRAS_API_KEY";
      }
      {
        name = "cloud-fireworks";
        model = "fireworks_ai/accounts/fireworks/models/llama-v3p1-8b-instruct";
        key = "FIREWORKS_AI_API_KEY";
      }
      # Verified via free-llm.com: permanent free Flash tier, no card.
      {
        name = "cloud-zai";
        model = "openai/glm-4.7-flash";
        key = "ZAI_API_KEY";
        apiBase = "https://api.z.ai/api/paas/v4";
      }
      # One-time 100M-token grant, no card required at signup.
      {
        name = "cloud-inception";
        model = "openai/mercury-3";
        key = "INCEPTION_API_KEY";
        apiBase = "https://api.inceptionlabs.ai/v1";
      }
      # Free-LLM Router (local, aggregates free providers).
      {
        name = "cloud-free-llm";
        model = "openai/auto";
        key = "FREE_LLM_API_KEY";
        apiBase = "http://127.0.0.1:4100/v1";
      }
    ];

    # Harness-facing aliases. Each alias is a real LiteLLM model group with
    # multiple deployments, so simple-shuffle rotates/fails over them before
    # the group fallback is used.
    autoModels = [
      # auto: balanced general pool.
      {
        name = "auto";
        model = "groq/openai/gpt-oss-20b";
        key = "GROQ_API_KEY";
      }
      {
        name = "auto";
        model = "mistral/mistral-small-latest";
        key = "MISTRAL_API_KEY";
      }
      {
        name = "auto";
        model = "openai/gpt-4o-mini";
        key = "OPENAI_API_KEY";
      }
      {
        name = "auto";
        model = "anthropic/claude-3-5-haiku-20241022";
        key = "ANTHROPIC_API_KEY";
      }
      {
        name = "auto";
        model = "cerebras/llama3-70b-instruct";
        key = "CEREBRAS_API_KEY";
      }
      {
        name = "auto";
        model = "xai/grok-2-1212";
        key = "XAI_API_KEY";
      }
      {
        name = "auto";
        model = "deepseek/deepseek-chat";
        key = "DEEPSEEK_API_KEY";
      }
      {
        name = "auto";
        model = "cohere/command-r7b-12-2024";
        key = "COHERE_API_KEY";
      }
      {
        name = "auto";
        model = "together_ai/meta-llama/Llama-3.3-70B-Instruct-Turbo";
        key = "TOGETHERAI_API_KEY";
      }
      {
        name = "auto";
        model = "fireworks_ai/accounts/fireworks/models/llama-v3p1-8b-instruct";
        key = "FIREWORKS_AI_API_KEY";
      }
      {
        name = "auto";
        model = "openai/glm-4.7-flash";
        key = "ZAI_API_KEY";
        apiBase = "https://api.z.ai/api/paas/v4";
      }
      {
        name = "auto";
        model = "openai/mercury-3";
        key = "INCEPTION_API_KEY";
        apiBase = "https://api.inceptionlabs.ai/v1";
      }
      {
        name = "auto";
        model = "openrouter/liquid/lfm-3-1.7b:free";
        key = "OPENROUTER_API_KEY";
      }
      {
        name = "auto";
        model = "openai/auto";
        key = "FREE_LLM_API_KEY";
        apiBase = "http://127.0.0.1:4100/v1";
      }

      # auto-fast: low-latency pool.
      {
        name = "auto-fast";
        model = "groq/openai/gpt-oss-20b";
        key = "GROQ_API_KEY";
      }
      {
        name = "auto-fast";
        model = "mistral/ministral-8b-latest";
        key = "MISTRAL_API_KEY";
      }
      {
        name = "auto-fast";
        model = "cerebras/llama3-70b-instruct";
        key = "CEREBRAS_API_KEY";
      }
      {
        name = "auto-fast";
        model = "openai/mercury-3";
        key = "INCEPTION_API_KEY";
        apiBase = "https://api.inceptionlabs.ai/v1";
      }
      {
        name = "auto-fast";
        model = "openai/auto";
        key = "FREE_LLM_API_KEY";
        apiBase = "http://127.0.0.1:4100/v1";
      }

      # auto-code: coding pool.
      {
        name = "auto-code";
        model = "mistral/codestral-latest";
        key = "MISTRAL_API_KEY";
      }
      {
        name = "auto-code";
        model = "groq/openai/gpt-oss-120b";
        key = "GROQ_API_KEY";
      }
      {
        name = "auto-code";
        model = "openai/gpt-4o-mini";
        key = "OPENAI_API_KEY";
      }
      {
        name = "auto-code";
        model = "together_ai/meta-llama/Llama-3.3-70B-Instruct-Turbo";
        key = "TOGETHERAI_API_KEY";
      }
      {
        name = "auto-code";
        model = "openai/glm-4.7-flash";
        key = "ZAI_API_KEY";
        apiBase = "https://api.z.ai/api/paas/v4";
      }
      {
        name = "auto-code";
        model = "openai/auto";
        key = "FREE_LLM_API_KEY";
        apiBase = "http://127.0.0.1:4100/v1";
      }

      # auto-reasoning: stronger pool.
      {
        name = "auto-reasoning";
        model = "groq/openai/gpt-oss-120b";
        key = "GROQ_API_KEY";
      }
      {
        name = "auto-reasoning";
        model = "openai/gpt-4o-mini";
        key = "OPENAI_API_KEY";
      }
      {
        name = "auto-reasoning";
        model = "xai/grok-2-1212";
        key = "XAI_API_KEY";
      }
      {
        name = "auto-reasoning";
        model = "deepseek/deepseek-chat";
        key = "DEEPSEEK_API_KEY";
      }
      {
        name = "auto-reasoning";
        model = "openai/auto";
        key = "FREE_LLM_API_KEY";
        apiBase = "http://127.0.0.1:4100/v1";
      }
    ];

    # Plain strings keep their exact indentation; an indented Nix string would
    # strip it and only indent the first interpolated line.
    renderDeployment = {
      name,
      model,
      key,
      apiBase ? null,
      timeout ? 30,
    }:
      "  - model_name: ${name}\n    litellm_params:\n      model: ${model}\n      api_key: os.environ/${key}\n"
      + (
        if apiBase != null
        then "      api_base: ${apiBase}\n"
        else ""
      )
      + "      timeout: ${toString timeout}\n";

    configFile = pkgs.writeText "litellm-config.yaml" ''
      model_list:
        # Names used by the OpenBot LiteLLM provider (auto / auto-local).
        - model_name: auto-local
          litellm_params:
            model: ollama/qwen2.5:1.5b
            api_base: http://127.0.0.1:11434
            num_ctx: 4096
            timeout: 60
        - model_name: local-general
          litellm_params:
            model: ollama/qwen2.5:1.5b
            api_base: http://127.0.0.1:11434
            num_ctx: 4096
            timeout: 60
        - model_name: local-code
          litellm_params:
            model: ollama/qwen2.5-coder:1.5b
            api_base: http://127.0.0.1:11434
            num_ctx: 4096
            timeout: 60
        - model_name: local-medium
          litellm_params:
            model: ollama/qwen3:8b
            api_base: http://127.0.0.1:11434
            num_ctx: 4096
            think: false
            timeout: 60
        - model_name: local-uncensored
          litellm_params:
            model: ollama/hf.co/mradermacher/Qwen2.5-3B-Instruct-abliterated-GGUF:Q4_K_M
            api_base: http://127.0.0.1:11434
            num_ctx: 4096
            timeout: 60
        - model_name: local-dolphin
          litellm_params:
            model: ollama/hf.co/bartowski/Dolphin3.0-Llama3.2-3B-GGUF:Q4_K_M
            api_base: http://127.0.0.1:11434
            num_ctx: 4096
            timeout: 60

        # Cloud deployments with user-owned keys. Missing keys fail once and
        # are cooled down by router_settings instead of blocking the next call.
      ${lib.concatStringsSep "" (map renderDeployment cloudModels)}

        # Harness-facing auto groups. Adding an entry here automatically adds
        # another cloud fallback for every alias.
      ${lib.concatStringsSep "" (map renderDeployment autoModels)}

      general_settings:
        master_key: os.environ/LITELLM_MASTER_KEY

      router_settings:
        routing_strategy: simple-shuffle
        num_retries: 0
        max_fallbacks: 2
        timeout: 60
        allowed_fails: 1
        cooldown_time: 300
        retry_policy:
          AuthenticationErrorRetries: 0
          BadRequestErrorRetries: 0
          RateLimitErrorRetries: 1
          TimeoutErrorRetries: 0
          InternalServerErrorRetries: 1
          ContentPolicyViolationErrorRetries: 0

      litellm_settings:
        drop_params: true
        modify_params: true
        # Pi/OpenCode replay reasoning fields in assistant messages; providers
        # such as Groq and Mistral reject them. See the mounted hook below.
        callbacks: ["litellm_sanitize.strip_reasoning_content"]
        num_retries: 0
        request_timeout: 90
        default_fallbacks: ["auto"]
        fallbacks:
          - auto: ["auto-local"]
          - auto-local: ["local-code"]
          - auto-fast: ["auto", "auto-local"]
          - auto-code: ["auto", "auto-local"]
          - auto-reasoning: ["auto", "auto-local"]
          - local-general: ["local-code"]
          - local-code: []
          - local-medium: ["local-general", "local-code"]
          - local-uncensored: ["local-dolphin", "local-general"]
          - local-dolphin: ["local-general", "local-code"]
          - cloud-groq: ["auto", "local-general"]
          - cloud-groq-big: ["auto", "local-general"]
          - cloud-mistral: ["auto", "local-general"]
          - cloud-mistral-mini: ["auto", "local-general"]
          - cloud-code: ["auto-code", "local-code"]
          - cloud-openrouter: ["auto", "local-general"]
          - cloud-nemotron: ["auto", "local-general"]
          - cloud-gemma: ["auto", "local-general"]
          - cloud-free: ["auto", "local-general"]
          - cloud-openai: ["auto", "local-general"]
          - cloud-anthropic: ["auto", "local-general"]
          - cloud-gemini: ["auto", "local-general"]
          - cloud-deepseek: ["auto", "local-general"]
          - cloud-cohere: ["auto", "local-general"]
          - cloud-together: ["auto", "local-general"]
          - cloud-xai: ["auto", "local-general"]
          - cloud-cerebras: ["auto", "local-general"]
          - cloud-fireworks: ["auto", "local-general"]
          - cloud-zai: ["auto", "local-general"]
          - cloud-inception: ["auto", "local-general"]
    '';

    # Injected as a LiteLLM proxy callback. Some clients (Pi, OpenCode) replay
    # assistant messages containing reasoning_content; Groq/Mistral reject that
    # field with a 400, so remove it before the request reaches any provider.
    sanitizer = pkgs.writeText "litellm_sanitize.py" ''
      from litellm.integrations.custom_logger import CustomLogger


      class StripReasoningContent(CustomLogger):
          async def async_pre_call_hook(
              self, user_api_key_dict, cache, data, call_type
          ):
              messages = data.get("messages")
              if isinstance(messages, list):
                  for message in messages:
                      if isinstance(message, dict):
                          message.pop("reasoning_content", None)
                          message.pop("thinking_blocks", None)
              return data

          async def async_post_call_success_hook(
              self, data, user_api_key_dict, response, **kwargs
          ):
              return response

          async def async_post_call_failure_hook(
              self, request_data, original_exception, user_api_key_dict, **kwargs
          ):
              pass

      # The config loader fetches this attribute and registers it as the
      # callback; registering the class itself makes instance hooks such as
      # async_post_call_success_hook fail with a missing 'self' argument.
      strip_reasoning_content = StripReasoningContent()
    '';
  in {
    imports = [self.modules.nixos.podman];

    services.ollama = {
      enable = true;
      host = "127.0.0.1";
      port = 11434;
      loadModels = [
        "qwen2.5:1.5b"
        "qwen2.5-coder:1.5b"
        "qwen3:8b"
        "hf.co/mradermacher/Qwen2.5-3B-Instruct-abliterated-GGUF:Q4_K_M"
        "hf.co/bartowski/Dolphin3.0-Llama3.2-3B-GGUF:Q4_K_M"
      ];
      environmentVariables = {
        OLLAMA_MAX_LOADED_MODELS = "1";
        OLLAMA_NUM_PARALLEL = "1";
        # Reloading a model per request is the main source of the 60-120s
        # timeouts on this 4 CPU / 7.5 GiB host.
        OLLAMA_KEEP_ALIVE = "30m";
        OLLAMA_CONTEXT_LENGTH = "4096";
      };
    };

    virtualisation.oci-containers = {
      backend = "podman";
      containers.litellm = {
        image = "ghcr.io/berriai/litellm:main-v1.82.3";
        cmd = [
          "--config"
          "/etc/litellm/config.yaml"
          "--host"
          "127.0.0.1"
          "--port"
          "4000"
        ];
        volumes = [
          "${configFile}:/etc/litellm/config.yaml:ro"
          "${sanitizer}:/etc/litellm/litellm_sanitize.py:ro"
        ];
        environment = {
          PYTHONPATH = "/etc/litellm/hooks";
        };
        environmentFiles = ["/etc/litellm.env"];
        extraOptions = ["--network=host"];
      };
    };

    systemd.services.podman-litellm = {
      after = ["ollama.service"];
      requires = ["ollama.service"];
      # Secrets live in /etc/litellm.env (root-owned, mode 0600, not in the Nix
      # store). This preStart only ensures the file exists, has a master key, and
      # declares every cloud key used by cloudModels/autoModels; it never
      # overwrites existing values. Fill in the keys you actually own there.
      preStart = lib.mkBefore ''
        env=/etc/litellm.env
        if [ ! -e "$env" ]; then
          ${pkgs.coreutils}/bin/touch "$env"
        fi
        ${pkgs.coreutils}/bin/chmod 0600 "$env"
        if ! ${pkgs.gnugrep}/bin/grep -q '^LITELLM_MASTER_KEY=' "$env"; then
          ${pkgs.coreutils}/bin/printf 'LITELLM_MASTER_KEY=sk-%s\n' \
            "$(${pkgs.openssl}/bin/openssl rand -hex 32)" >> "$env"
        fi
        for k in ${lib.concatStringsSep " " cloudCredentials}; do
          if ! ${pkgs.gnugrep}/bin/grep -q "^''${k}=" "$env"; then
            ${pkgs.coreutils}/bin/printf '%s=\n' "$k" >> "$env"
          fi
        done
      '';
    };

    environment.systemPackages = [
      (pkgs.writeShellScriptBin "litellm-health-check" ''
        set -euo pipefail

        ollama_ok=0
        litellm_ok=0

        if ${pkgs.curl}/bin/curl -fsS --max-time 5 http://127.0.0.1:11434/api/tags >/dev/null; then
          ollama_ok=1
          echo "ollama: ok"
        else
          echo "ollama: fail"
        fi

        litellm_code="$(${pkgs.curl}/bin/curl -sS -o /dev/null -w '%{http_code}' --max-time 5 http://127.0.0.1:4000/health/readiness || true)"
        if [ "$litellm_code" = "200" ]; then
          litellm_ok=1
          echo "litellm: ok"
        else
          echo "litellm: fail (http $litellm_code)"
        fi

        if [ "$ollama_ok" -eq 1 ] && [ "$litellm_ok" -eq 1 ]; then
          exit 0
        fi
        exit 1
      '')
    ];

    systemd.services.litellm-health-check = {
      description = "Health check for Ollama and LiteLLM";
      after = ["ollama.service" "podman-litellm.service"];
      serviceConfig = {
        Type = "oneshot";
        ExecStart = "${pkgs.writeShellScript "litellm-health-check-exec" ''
          set -euo pipefail
          ${pkgs.curl}/bin/curl -fsS --max-time 5 http://127.0.0.1:11434/api/tags >/dev/null
          code="$(${pkgs.curl}/bin/curl -sS -o /dev/null -w '%{http_code}' --max-time 5 http://127.0.0.1:4000/health/readiness || true)"
          [ "$code" = "200" ]
        ''}";
      };
    };

    systemd.timers.litellm-health-check = {
      description = "Periodic health check for Ollama and LiteLLM";
      wantedBy = ["timers.target"];
      timerConfig = {
        OnBootSec = "2min";
        OnUnitActiveSec = "5min";
        Unit = "litellm-health-check.service";
      };
    };

    systemd.tmpfiles.rules = [
      "f /etc/litellm.env 0600 root root -"
    ];
  };
}
