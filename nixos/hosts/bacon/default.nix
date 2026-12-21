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
      llmOptions
      # litellm  # Disabled
      agentgateway
      ollama
      tor
      dnscrypt
      doas
      tailscale
      ({lib, ...}: {
        config.dev.services.ollama = {
          enable = true;
          cpuOnly = true;
          port = 11434;
          contextLength = 16384;
        };
        config.dev.services = {
          litellm.enable = false;
          agentgateway = {
            enable = true;
            # Credentials (rbw -> credentials-sync -> /var/lib/credentials/*.cred) are
            # not provisioned on this host yet; missing .cred files make systemd fail at
            # CREDENTIALS (243/CREDENTIALS) before the service starts. Run local-only
            # until credentials are synced, then set withCredentials.enable = true.
            withCredentials.enable = false;
            port = lib.mkDefault 8080;
            # Ollama runs with OLLAMA_NUM_PARALLEL=1, so concurrency >1 only
            # queues inside Ollama and burns the request timeout; shed excess fast (503).
            maxConcurrent = 1;
            queueDepth = 8;
            # CPU prefill of a ~6k-token prompt takes >100s (journal: 44 tok/s);
            # 30s guaranteed a 504 on every long prompt. 300s matches LiteLLM's local timeout.
            requestTimeout = "300s";
          };
        };
      })
    ];
  };
}
