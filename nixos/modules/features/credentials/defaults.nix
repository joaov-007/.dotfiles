{...}: {
  flake.modules.nixos.credentials = {
    lib,
    pkgs,
    config,
    ...
  }: let
    cfg = config.credentials;
    credDir = "/var/lib/credentials";
    validName = n: builtins.match "[A-Z][A-Z0-9_]*" n != null;

    # Root side: reads NUL-separated NAME, VALUE pairs on stdin and writes one
    # TPM2-bound encrypted blob per name. Values never appear in argv or on disk
    # in plaintext.
    store = pkgs.writeShellApplication {
      name = "credentials-store";
      runtimeInputs = [pkgs.systemd pkgs.coreutils];
      text = ''
        set -euo pipefail
        dir=${credDir}
        install -d -m 0700 -o root -g root "$dir"
        while IFS= read -r -d "" name && IFS= read -r -d "" value; do
          if [[ ! $name =~ ^[A-Z][A-Z0-9_]*$ ]]; then
            echo "credentials-store: refusing name '$name'" >&2
            exit 1
          fi
          tmp="$dir/$name.cred.tmp"
          printf '%s' "$value" | systemd-creds encrypt --name="$name" --with-key=host+tpm2 - "$tmp"
          chmod 0600 "$tmp"
          mv -f "$tmp" "$dir/$name.cred"
          echo "stored $name"
        done
      '';
    };

    # User side: checks every name exists in Bitwarden before anything is
    # written, then streams the values to the root store through doas.
    sync = pkgs.writeShellApplication {
      name = "credentials-sync";
      runtimeInputs = [pkgs.rbw];
      text = ''
        set -euo pipefail
        names=(${lib.escapeShellArgs cfg.names})
        vault="$(rbw list)"
        for n in "''${names[@]}"; do
          if ! printf '%s\n' "$vault" | grep -Fxq -- "$n"; then
            echo "credentials-sync: Bitwarden item missing: $n" >&2
            exit 1
          fi
        done
        {
          for n in "''${names[@]}"; do
            printf '%s\0%s\0' "$n" "$(rbw get "$n")"
          done
        } | /run/wrappers/bin/doas ${store}/bin/credentials-store
      '';
    };
  in {
    options.credentials.names = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [];
      description = ''
        Bitwarden item names (exactly the env var names) to store as
        TPM2-encrypted credentials in ${credDir}.
      '';
    };

    config = {
      assertions = [
        {
          assertion = lib.all validName cfg.names;
          message = "credentials: names must match [A-Z][A-Z0-9_]*";
        }
        {
          assertion = cfg.names == lib.unique cfg.names;
          message = "credentials: names must be unique";
        }
      ];

      environment.systemPackages = [
        pkgs.rbw
        pkgs.pinentry-curses
        sync
      ];

      systemd.tmpfiles.rules = ["d ${credDir} 0700 root root -"];
    };
  };
}
