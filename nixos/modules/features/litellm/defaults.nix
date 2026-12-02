{self, ...}: {
  flake.modules.nixos.litellm = {
    lib,
    pkgs,
    ...
  }: let
    # Add a provider here and in cloudModels/autoModels below; its key is
    # declared in the credentials feature (credentials.names).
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
      "OPENCODE_API_KEY"
    ];

    # Routing tiers inside every alias group:
    #   order 1 = provisioned cloud (Groq, the only working key right now)
    #   order 2 = other cloud/subscription providers (tried when order 1 fails)
    #   fallback chain = Ollama first, then every cloud group
    # Local models are the first fallback, so a request goes to Ollama before
    # any cloud provider. The free-tier aggregators (:4100 Free-LLM Router and
    # :3001 FreeLLMAPI) were dropped on 2026-12-01: :4100 has no service at all
    # and :3001 kept rejecting LiteLLM's key, and the user asked for local to
    # be preferred instead.

    #
    # https://docs.litellm.ai/docs/routing (Deployment Ordering / Cooldowns)
    # https://docs.litellm.ai/docs/proxy/reliability (Fallbacks)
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
      # OpenCode Go subscription models (paid tier).
      {
        name = "cloud-opencode-go-haiku";
        model = "openai/claude-haiku-5-5";
        key = "OPENCODE_API_KEY";
        apiBase = "https://opencode.ai/inference/openai/v1";
      }
      {
        name = "cloud-opencode-go-deepseek";
        model = "openai/deepseek-v4-pro";
        key = "OPENCODE_API_KEY";
        apiBase = "https://opencode.ai/inference/openai/v1";
      }
      {
        name = "cloud-opencode-go-gemini";
        model = "openai/gemini-4-argon";
        key = "OPENCODE_API_KEY";
        apiBase = "https://opencode.ai/inference/openai/v1";
      }
    ];

    # Long-prompt target used by context_window_fallbacks. Groq is order 1
    # because it is the only
    # large-context provider currently provisioned; the others are order 2 so
    # they cannot win the shuffle while their keys are empty.
    largeContextModels = [
      {
        name = "large-context";
        model = "groq/openai/gpt-oss-120b";
        key = "GROQ_API_KEY";
        order = 1;
      }
      {
        name = "large-context";
        model = "openai/gpt-4o-mini";
        key = "OPENAI_API_KEY";
        order = 2;
      }
      {
        name = "large-context";
        model = "deepseek/deepseek-chat";
        key = "DEEPSEEK_API_KEY";
        order = 2;
      }
    ];

    # Harness-facing aliases. Each alias is a real LiteLLM model group with
    # multiple deployments, so simple-shuffle rotates/fails over them before
    # the group fallback is used. Groq is order 1 and the other provisioned
    # cloud providers are order 2. Ollama is not in the group at all -- it is
    # reached through the fallback chain, which now puts it first.
    #
    # Only providers whose key is actually populated in ~/.env belong in these
    # groups. Keyless providers stay available as their own cloud-* grouping
    # and in the fallback chain, but cannot poison the first-pick shuffle with
    # guaranteed auth failures.
    autoModels = [
      # auto: balanced general pool.
      {
        name = "auto";
        model = "groq/openai/gpt-oss-20b";
        key = "GROQ_API_KEY";
      }
      {
        name = "auto";
        model = "groq/openai/gpt-oss-120b";
        key = "GROQ_API_KEY";
      }
      {
        name = "auto";
        model = "mistral/mistral-small-latest";
        key = "MISTRAL_API_KEY";
        order = 2;
      }
      {
        name = "auto";
        model = "openrouter/liquid/lfm-3-1.7b:free";
        key = "OPENROUTER_API_KEY";
        order = 2;
      }
      {
        name = "auto";
        model = "openai/claude-haiku-5-5";
        key = "OPENCODE_API_KEY";
        apiBase = "https://opencode.ai/inference/openai/v1";
        order = 2;
      }
      {
        name = "auto";
        model = "openai/deepseek-v4-pro";
        key = "OPENCODE_API_KEY";
        apiBase = "https://opencode.ai/inference/openai/v1";
        order = 2;
      }

      # auto-fast: low-latency pool.
      {
        name = "auto-fast";
        model = "groq/openai/gpt-oss-20b";
        key = "GROQ_API_KEY";
      }
      {
        name = "auto-fast";
        model = "groq/openai/gpt-oss-120b";
        key = "GROQ_API_KEY";
      }
      {
        name = "auto-fast";
        model = "mistral/ministral-8b-latest";
        key = "MISTRAL_API_KEY";
        order = 2;
      }

      # auto-code: coding pool.
      {
        name = "auto-code";
        model = "groq/openai/gpt-oss-120b";
        key = "GROQ_API_KEY";
      }
      {
        name = "auto-code";
        model = "mistral/codestral-latest";
        key = "MISTRAL_API_KEY";
        order = 2;
      }
      {
        name = "auto-code";
        model = "openai/deepseek-v4-pro";
        key = "OPENCODE_API_KEY";
        apiBase = "https://opencode.ai/inference/openai/v1";
        order = 2;
      }

      # auto-reasoning: stronger pool.
      {
        name = "auto-reasoning";
        model = "groq/openai/gpt-oss-120b";
        key = "GROQ_API_KEY";
      }
      {
        name = "auto-reasoning";
        model = "mistral/mistral-small-latest";
        key = "MISTRAL_API_KEY";
        order = 2;
      }
      {
        name = "auto-reasoning";
        model = "openai/deepseek-v4-pro";
        key = "OPENCODE_API_KEY";
        apiBase = "https://opencode.ai/inference/openai/v1";
        order = 2;
      }
      {
        name = "auto-reasoning";
        model = "openai/gemini-4-argon";
        key = "OPENCODE_API_KEY";
        apiBase = "https://opencode.ai/inference/openai/v1";
        order = 2;
      }
    ];

    # Explicit degradation chain used by every harness alias.
    #
    # Capacity comes first. Groq's free tier allows 8k tokens/minute, which a
    # real harness prompt (~7k tokens) exhausts in a single request, so Groq
    # returns 413 and is benched for the cooldown. The free gateways below
    # accept those prompts, so they must be tried before Groq and long before
    # Ollama (CPU prompt processing needs minutes for a full harness prompt).
    #
    # It is deliberately a flat list: LiteLLM walks it in order and only then
    # returns an error, so no named cloud group points back at `auto` (that
    # would create a fallback loop).
    cloudFallbackChain = [
      "cloud-free"
      "cloud-kilo-nemotron"
      "cloud-nemotron"
      "cloud-openrouter"
      "cloud-gemma"
      "cloud-groq"
      "cloud-groq-big"
      "cloud-mistral"
      "cloud-mistral-mini"
      "cloud-code"
      "cloud-openai"
      "cloud-anthropic"
      "cloud-deepseek"
      "cloud-cohere"
      "cloud-together"
      "cloud-xai"
      "cloud-cerebras"
      "cloud-fireworks"
      "cloud-zai"
      "cloud-inception"
      "cloud-opencode-go-haiku"
      "cloud-opencode-go-deepseek"
      "cloud-opencode-go-gemini"
      "cloud-pollinations"
      "cloud-ovh-gpt-oss"
      "cloud-ovh-gpt-oss-small"
    ];

    localFallbackChain = ["auto-local" "local-code"];

    # Local models are the last resort: on CPU they need minutes for a full
    # harness prompt, so putting them before working cloud gateways turns a
    # recoverable 413 into a client timeout. `auto-code` and `auto-reasoning`
    # keep their preferred local model as the first local step.
    aliasFallbacks = {
      auto = cloudFallbackChain ++ localFallbackChain;
      auto-fast = cloudFallbackChain ++ localFallbackChain;
      auto-code = cloudFallbackChain ++ ["local-code" "auto-local"];
      auto-reasoning = cloudFallbackChain ++ ["local-medium" "auto-local"];
    };

    renderFallback = alias: chain:
      "    - ${alias}: ["
      + lib.concatStringsSep ", " (map (name: "\"${name}\"") chain)
      + "]\n";

    # Alias fallbacks already carry the full local-first cloud chain. Keep
    # cloud groups terminal with no per-cloud-group fallback so LiteLLM does
    # not recursively walk a cloud-group fallback graph on top of the alias
    # chain (duplication/loop risk on v1.82.3). Explicit empty lists also
    # block default_fallbacks for these groups.
    renderCloudFallbacks =
      map (
        name: renderFallback name []
      )
      cloudFallbackChain;

    # Plain strings keep their exact indentation; an indented Nix string would
    # strip it and only indent the first interpolated line.
    renderDeployment = {
      name,
      model,
      key,
      apiBase ? null,
      timeout ? 30,
      order ? null,
      allowedFails ? null,
      cooldown ? null,
    }:
      "  - model_name: ${name}\n    litellm_params:\n      model: ${model}\n      api_key: os.environ/${key}\n"
      + (
        if apiBase != null
        then "      api_base: ${apiBase}\n"
        else ""
      )
      + (
        if order != null
        then "      order: ${toString order}\n"
        else ""
      )
      + "      timeout: ${toString timeout}\n"
      + (
        if allowedFails != null
        then
          "    model_info:\n"
          + "      allowed_fails: ${toString allowedFails}\n"
          + (
            if cooldown != null
            then "      cooldown_time: ${toString cooldown}\n"
            else ""
          )
        else ""
      );

    # Alias deployments get an explicit order level. Cloud/subscription
    # providers are tier 1; the free routers override this to tier 2 via their
    # own `order` attribute. Within a tier simple-shuffle distributes traffic.
    renderAutoDeployment = args:
      renderDeployment (
        args
        // {
          order = args.order or 1;
        }
      );

    configFile = pkgs.writeText "litellm-config.yaml" ''
      model_list:
        # Names used by the OpenBot LiteLLM provider (auto / auto-local).
        - model_name: auto-local
          litellm_params:
            model: ollama_chat/qwen2.5:1.5b
            api_base: http://127.0.0.1:11434
            num_ctx: 16384
            timeout: 300
        - model_name: local-general
          litellm_params:
            model: ollama_chat/qwen2.5:1.5b
            api_base: http://127.0.0.1:11434
            num_ctx: 16384
            timeout: 300
        - model_name: local-code
          litellm_params:
            model: ollama_chat/qwen2.5-coder:1.5b
            api_base: http://127.0.0.1:11434
            num_ctx: 16384
            timeout: 300
        - model_name: local-medium
          litellm_params:
            model: ollama_chat/qwen3:8b
            api_base: http://127.0.0.1:11434
            num_ctx: 8192
            think: false
            timeout: 300
        - model_name: local-uncensored
          litellm_params:
            model: ollama_chat/hf.co/mradermacher/Qwen2.5-3B-Instruct-abliterated-GGUF:Q4_K_M
            api_base: http://127.0.0.1:11434
            num_ctx: 8192
            timeout: 300
        - model_name: local-dolphin
          litellm_params:
            model: ollama_chat/hf.co/bartowski/Dolphin3.0-Llama3.2-3B-GGUF:Q4_K_M
            api_base: http://127.0.0.1:11434
            num_ctx: 8192
            timeout: 300

        # Keyless providers (no API key required). Tested 2026-12-01:
        # Pollinations 100% success, LLM7 works with dummy key,
        # Kilo works with empty Bearer. Order 3 (free tier).
        - model_name: cloud-pollinations
          litellm_params:
            model: openai/openai-fast
            api_base: https://text.pollinations.ai/openai
            api_key: sk-no-key
            timeout: 30
        - model_name: cloud-ovh-gpt-oss
          litellm_params:
            model: openai/gpt-oss-120b
            api_base: https://oai.endpoints.kepler.ai.cloud.ovh.net/v1
            api_key: sk-no-key
            timeout: 30
        - model_name: cloud-ovh-gpt-oss-small
          litellm_params:
            model: openai/gpt-oss-20b
            api_base: https://oai.endpoints.kepler.ai.cloud.ovh.net/v1
            api_key: sk-no-key
            timeout: 30
        - model_name: cloud-kilo-nemotron
          litellm_params:
            model: openai/nvidia/nemotron-3-nano-omni-30b-a3b-reasoning:free
            api_base: https://api.kilo.ai/api/gateway/v1
            api_key: ""
            timeout: 30

        # Cloud deployments with user-owned keys. Missing keys fail once and
        # are cooled down by router_settings instead of blocking the next call.
      ${lib.concatStringsSep "" (map renderDeployment cloudModels)}

        # Harness-facing auto groups. Adding an entry here automatically adds
        # another cloud fallback for every alias.
      ${lib.concatStringsSep "" (map renderAutoDeployment autoModels)}

        # Used only by context_window_fallbacks; no free tier here.
      ${lib.concatStringsSep "" (map renderDeployment largeContextModels)}

      general_settings:
        master_key: os.environ/LITELLM_MASTER_KEY

      router_settings:
        routing_strategy: simple-shuffle
        # Retries with exponential backoff for transient failures; non-transient
        # errors stay at 0 retries via retry_policy. Fallback hops still run.
        num_retries: 3
        retry_after: 5
        # The alias fallback chain has 23 cloud groups plus two local models.
        # Allow the whole chain; the old value of 4 truncated it.
        max_fallbacks: 30
        timeout: 60
        stream_timeout: 120
        cooldown_time: 60
        retry_policy:
          AuthenticationErrorRetries: 0
          BadRequestErrorRetries: 0
          RateLimitErrorRetries: 3
          TimeoutErrorRetries: 3
          InternalServerErrorRetries: 3
          ContentPolicyViolationErrorRetries: 0

      litellm_settings:
        drop_params: true
        modify_params: true
        json_logs: true
        # Pi/OpenCode replay reasoning fields in assistant messages; providers
        # such as Groq and Mistral reject them. See the mounted hook below.
        callbacks: ["litellm_sanitize.strip_reasoning_content"]
        num_retries: 3
        request_timeout: 90
        retry_after: 5
        default_fallbacks: ["auto"]
        fallbacks:
          # Harness aliases: every cloud provider first, then the free routers,
          # then Ollama. Generated from aliasFallbacks so the lists cannot drift.
      ${lib.concatStringsSep "" (lib.mapAttrsToList renderFallback aliasFallbacks)}
          # Cloud groups are terminal: alias fallbacks already hold the full
          # degradation chain; explicit empty lists prevent recursive fallback
          # walks and block default_fallbacks for these groups.
      ${lib.concatStringsSep "" renderCloudFallbacks}
          # Local groups stay terminal.
          - large-context: ["local-medium"]
          - auto-local: ["local-code"]
          - local-general: ["local-code"]
          - local-code: []
          - local-medium: ["local-general", "local-code"]
          - local-uncensored: ["local-dolphin", "local-general"]
          - local-dolphin: ["local-general", "local-code"]
        # Blocked content is not retried on the same free provider; go local.
        content_policy_fallbacks:
          - auto: ["local-dolphin"]
          - auto-fast: ["local-dolphin"]
          - auto-code: ["local-dolphin"]
          - auto-reasoning: ["local-dolphin"]
          - local-dolphin: ["local-general"]
        # Context errors skip the free tier and use paid large-context models
        # first; the local model is only a terminal attempt.
        context_window_fallbacks:
          - cloud-groq: ["cloud-mistral", "cloud-free", "large-context", "local-medium"]
          - cloud-groq-big: ["cloud-groq", "cloud-mistral", "cloud-free", "large-context", "local-medium"]
          - cloud-mistral: ["cloud-groq", "cloud-free", "large-context", "local-medium"]
          - cloud-mistral-mini: ["cloud-mistral", "cloud-free", "large-context", "local-medium"]
          - cloud-code: ["cloud-mistral", "large-context", "local-code"]
          - cloud-openrouter: ["cloud-free", "large-context", "local-medium"]
          - cloud-nemotron: ["cloud-gemma", "cloud-free", "large-context", "local-medium"]
          - cloud-gemma: ["cloud-nemotron", "cloud-free", "large-context", "local-medium"]
          - cloud-free: ["cloud-groq", "large-context", "local-medium"]
          - auto: ["large-context", "local-medium"]
          - auto-fast: ["large-context", "local-medium"]
          - auto-code: ["large-context", "local-medium"]
          - auto-reasoning: ["large-context", "local-medium"]
          - large-context: ["local-medium"]
    '';

    # Credentials are TPM2-encrypted blobs in /var/lib/credentials, decrypted by
    # systemd into $CREDENTIALS_DIRECTORY (memory only). No env files.
    credDir = "/var/lib/credentials";
    credentialNames = cloudCredentials ++ ["LITELLM_MASTER_KEY"];

    # Version the routing config was last tested against. If nixpkgs moves to
    # another LiteLLM release the build fails, so a bump is a deliberate step:
    # re-test the fallback chain, then update this value.
    validatedLitellmVersion = "1.108.0";

    hooksDir = pkgs.runCommand "litellm-hooks" {} ''
      mkdir -p $out
      cp ${sanitizer} $out/litellm_sanitize.py
    '';

    # Loads every credential into the process environment, fails closed if one
    # is missing, then execs LiteLLM. Nothing is written to disk.
    # Exit 78 (EX_CONFIG) on any credential problem. systemd is told not to
    # restart on that code (RestartPreventExitStatus below), so a bad key stops
    # the service instead of looping and hammering providers.
    startScript = pkgs.writeShellScript "litellm-start" ''
      set -eu
      for name in ${lib.escapeShellArgs credentialNames}; do
        file="$CREDENTIALS_DIRECTORY/$name"
        if [ ! -r "$file" ]; then
          echo "litellm: missing credential $name" >&2
          exit 78
        fi
        value="$(cat "$file")"
        # Reject empty values and values with whitespace/control characters
        # (newlines, quotes, stray spaces from a bad paste). Never print the value.
        case "$value" in
          "") echo "litellm: credential $name is empty" >&2; exit 78 ;;
          *[[:space:]]*|*[[:cntrl:]]*) echo "litellm: credential $name contains whitespace or control characters" >&2; exit 78 ;;
        esac
        export "$name=$value"
      done
      # Fail closed on an empty master key: an empty key would not protect the proxy.
      case "''${LITELLM_MASTER_KEY:-}" in
        sk-?*) ;;
        *) echo "litellm: LITELLM_MASTER_KEY is empty or not an sk- key" >&2; exit 78 ;;
      esac
      exec ${lib.getExe pkgs.litellm} --host 127.0.0.1 --port 4000 --config ${configFile}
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

    knownModelNames = lib.unique (
      [
        "auto-local"
        "local-general"
        "local-code"
        "local-medium"
        "local-uncensored"
        "local-dolphin"
        "cloud-pollinations"
        "cloud-ovh-gpt-oss"
        "cloud-ovh-gpt-oss-small"
        "cloud-kilo-nemotron"
        "large-context"
      ]
      ++ map (m: m.name) cloudModels
      ++ map (m: m.name) autoModels
      ++ map (m: m.name) largeContextModels
    );

    fallbackGraph =
      aliasFallbacks
      // lib.genAttrs cloudFallbackChain (_: [])
      // {
        large-context = ["local-medium"];
        auto-local = ["local-code"];
        local-general = ["local-code"];
        local-code = [];
        local-medium = ["local-general" "local-code"];
        local-uncensored = ["local-dolphin" "local-general"];
        local-dolphin = ["local-general" "local-code"];
      };

    contentPolicyFallbacks = {
      auto = ["local-dolphin"];
      auto-fast = ["local-dolphin"];
      auto-code = ["local-dolphin"];
      auto-reasoning = ["local-dolphin"];
      local-dolphin = ["local-general"];
    };

    contextWindowFallbacks = {
      cloud-groq = ["cloud-mistral" "cloud-free" "large-context" "local-medium"];
      cloud-groq-big = ["cloud-groq" "cloud-mistral" "cloud-free" "large-context" "local-medium"];
      cloud-mistral = ["cloud-groq" "cloud-free" "large-context" "local-medium"];
      cloud-mistral-mini = ["cloud-mistral" "cloud-free" "large-context" "local-medium"];
      cloud-code = ["cloud-mistral" "large-context" "local-code"];
      cloud-openrouter = ["cloud-free" "large-context" "local-medium"];
      cloud-nemotron = ["cloud-gemma" "cloud-free" "large-context" "local-medium"];
      cloud-gemma = ["cloud-nemotron" "cloud-free" "large-context" "local-medium"];
      cloud-free = ["cloud-groq" "large-context" "local-medium"];
      auto = ["large-context" "local-medium"];
      auto-fast = ["large-context" "local-medium"];
      auto-code = ["large-context" "local-medium"];
      auto-reasoning = ["large-context" "local-medium"];
      large-context = ["local-medium"];
    };

    allFallbackTargets =
      lib.flatten (lib.attrValues fallbackGraph)
      ++ lib.flatten (lib.attrValues contentPolicyFallbacks)
      ++ lib.flatten (lib.attrValues contextWindowFallbacks);

    allFallbackSources =
      lib.attrNames fallbackGraph
      ++ lib.attrNames contentPolicyFallbacks
      ++ lib.attrNames contextWindowFallbacks;

    missingTargets = lib.filter (name: !(lib.elem name knownModelNames)) (lib.unique allFallbackTargets);
    missingSources = lib.filter (name: !(lib.elem name knownModelNames)) (lib.unique allFallbackSources);
    duplicateCloudFallbacks =
      cloudFallbackChain != lib.unique cloudFallbackChain;

    hasFallbackCycle = let
      step = visited: name:
        if lib.elem name visited
        then true
        else let
          targets = fallbackGraph.${name} or [];
          visited' = visited ++ [name];
        in
          lib.any (step visited') targets;
    in
      lib.any (step []) (lib.attrNames fallbackGraph);

    unknownCredentialRefs = lib.filter (m: !(lib.elem m.key cloudCredentials)) (cloudModels ++ autoModels ++ largeContextModels);
  in {
    assertions = [
      {
        assertion = pkgs.litellm.version == validatedLitellmVersion;
        message = "litellm: nixpkgs ships ${pkgs.litellm.version}, config validated against ${validatedLitellmVersion}; re-test and bump validatedLitellmVersion";
      }
      {
        assertion = !duplicateCloudFallbacks;
        message = "litellm: cloudFallbackChain contains duplicate model names";
      }
      {
        assertion = missingTargets == [];
        message = "litellm: fallback targets reference unknown model names: ${lib.concatStringsSep ", " missingTargets}";
      }
      {
        assertion = missingSources == [];
        message = "litellm: fallback sources reference unknown model names: ${lib.concatStringsSep ", " missingSources}";
      }
      {
        assertion = !hasFallbackCycle;
        message = "litellm: fallback graph contains a cycle";
      }
      {
        assertion = unknownCredentialRefs == [];
        message = "litellm: model entries reference keys not declared in cloudCredentials: ${lib.concatStringsSep ", " (lib.unique (map (m: m.key) unknownCredentialRefs))}";
      }
    ];

    # free-llm was dropped (see routing notes above); it held provider keys in
    # SQLite and ran a third-party container, so it is no longer imported.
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
        # Keep two small models hot to reduce reload latency while staying
        # within the 4 CPU / 7.5 GiB host budget.
        OLLAMA_MAX_LOADED_MODELS = "2";
        OLLAMA_NUM_PARALLEL = "1";
        OLLAMA_KEEP_ALIVE = "60m";
        OLLAMA_CONTEXT_LENGTH = "8192";
      };
    };

    credentials.names = credentialNames;

    services.litellm = {
      enable = true;
      host = "127.0.0.1";
      port = 4000;
    };

    systemd.services.litellm = {
      after = ["ollama.service"];
      requires = ["ollama.service"];
      # Give up after 3 failed starts in 5 minutes. Covers failures before the
      # script runs, such as a missing or undecryptable .cred file (status 243).
      startLimitIntervalSec = 300;
      startLimitBurst = 3;
      environment.PYTHONPATH = "${hooksDir}";
      serviceConfig = {
        LoadCredentialEncrypted = map (n: "${n}:${credDir}/${n}.cred") credentialNames;
        ExecStart = lib.mkForce startScript;
        # Restart only on unexpected crashes. Credential problems (exit 78) stop
        # the unit for good until someone fixes the credentials.
        Restart = "on-failure";
        RestartSec = 10;
        RestartPreventExitStatus = "78";
        # Extra hardening on top of the upstream module's DynamicUser/PrivateTmp.
        NoNewPrivileges = true;
        ProtectSystem = "strict";
        CapabilityBoundingSet = "";
        AmbientCapabilities = "";
        RestrictSUIDSGID = true;
        PrivateDevices = true;
        ProtectKernelLogs = true;
        KeyringMode = "private";
        RemoveIPC = true;
        SystemCallArchitectures = "native";
        SystemCallFilter = ["@system-service" "~@privileged @resources"];
        SystemCallErrorNumber = "EPERM";
      };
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
      after = ["ollama.service" "litellm.service"];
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

  };
}
