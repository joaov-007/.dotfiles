{inputs, ...}: {
  flake.modules.nixos.bifrost = {
    config,
    lib,
    pkgs,
    ...
  }: let
    cfg = config.dev.services.llm.bifrost;
    names = [ "OPENAI_API_KEY" "ANTHROPIC_API_KEY" "GROQ_API_KEY" "MISTRAL_API_KEY" ];
    dir = "/var/lib/credentials";
    start = pkgs.writeShellScript "bifrost-start" ''
      set -eu
      for name in ${lib.escapeShellArgs names}; do
        f="$CREDENTIALS_DIRECTORY/$name"
        [ -r "$f" ] || { echo "bifrost: missing credential $name" >&2; exit 78; }
        v="$(cat "$f")"
        [ -n "$v" ] || { echo "bifrost: empty credential $name" >&2; exit 78; }
        export "$name=$v"
      done
      exec ${lib.getExe config.services.bifrost.package} -host ${lib.escapeShellArg cfg.host} -port ${toString cfg.port} -app-dir /var/lib/bifrost -log-level ${lib.escapeShellArg cfg.logLevel} -log-style ${lib.escapeShellArg cfg.logStyle}
    '';
  in {
    config = lib.mkIf cfg.enable {
      services.bifrost = { enable = true; package = inputs.bifrost.packages.${pkgs.system}.bifrost-http; host = cfg.host; port = cfg.port; logLevel = cfg.logLevel; logStyle = cfg.logStyle; };
      credentials.names = lib.mkIf cfg.withCredentials.enable names;
      systemd.services.bifrost = lib.mkIf cfg.withCredentials.enable {
        serviceConfig.LoadCredentialEncrypted = map (n: "${n}:${dir}/${n}.cred") names;
        serviceConfig.ExecStart = lib.mkForce start;
        serviceConfig.RestartPreventExitStatus = "78";
      };
    };
  };
}
