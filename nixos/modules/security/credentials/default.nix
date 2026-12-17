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
        trap 'rm -f -- "$dir"/*.cred.tmp' EXIT
        complete=0
        while IFS= read -r -d "" name; do
          # "." is the end marker the sync sends after the last value. It is
          # not a valid credential name, so it cannot clash with one.
          if [[ $name == "." ]]; then
            complete=1
            break
          fi
          if [[ ! $name =~ ^[A-Z][A-Z0-9_]*$ ]]; then
            echo "credentials-store: refusing name '$name'" >&2
            exit 1
          fi
          if ! IFS= read -r -d "" value; then
            echo "credentials-store: input ended in the middle of $name" >&2
            exit 1
          fi
          tmp="$dir/$name.cred.tmp"
          printf '%s' "$value" | systemd-creds encrypt --name="$name" --with-key=host+tpm2 - "$tmp"
          chmod 0600 "$tmp"
          mv -f "$tmp" "$dir/$name.cred"
          echo "stored $name"
        done
        if [[ $complete -ne 1 ]]; then
          echo "credentials-store: input ended before the end marker" >&2
          exit 1
        fi
      '';
    };

    # User side: checks every name exists in Bitwarden before anything is
    # written, then streams the values to the root store through doas.
    sync = pkgs.writeShellApplication {
      name = "credentials-sync";
      runtimeInputs = [pkgs.rbw pkgs.jq];
      text = ''
        set -euo pipefail
        names=(${lib.escapeShellArgs cfg.names})

        # Display only: prints folder, URLs and custom field names per item.
        # Every field value is masked, since any field may hold a secret.
        # Never affects what gets stored.
        show_meta() {
          if ! rbw get --raw "$1" | jq -r '
            "  folder: " + (.folder // "-"),
            "  urls:   " + (([.data.uris[]?.uri | sub("://[^@/]*@"; "://") | sub("[?#].*$"; "")] | join(", ")) | if . == "" then "-" else . end),
            (if (.fields | length) == 0 then "  fields: -"
             else .fields[] | "  field:  " + (.name // "?") + " = ********"
             end)
          '; then
            echo "  (metadata unavailable)"
          fi
        }
        vault="$(rbw list)"
        for n in "''${names[@]}"; do
          if ! printf '%s\n' "$vault" | grep -Fxq -- "$n"; then
            echo "credentials-sync: Bitwarden item missing: $n" >&2
            exit 1
          fi
        done
        # Fetch every value before sending anything, so a failed lookup
        # stops the sync with nothing written. The trailing "x" keeps
        # trailing newlines in a value, and the status check catches errors.
        declare -A values=()
        for n in "''${names[@]}"; do
          if ! raw="$(rbw get "$n" && printf x)"; then
            echo "credentials-sync: could not read $n from Bitwarden" >&2
            exit 1
          fi
          val="''${raw%x}"
          if [[ -z $val ]]; then
            echo "credentials-sync: Bitwarden value is empty: $n" >&2
            exit 1
          fi
          values["$n"]="$val"
          echo "$n"
          show_meta "$n"
        done
        {
          for n in "''${names[@]}"; do
            printf '%s\0%s\0' "$n" "''${values["$n"]}"
          done
          printf '%s\0%s\0' "." ""
        } | /run/wrappers/bin/doas ${store}/bin/credentials-store
      '';
    };
  in {
    options.credentials.names = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [];
      apply = lib.unique;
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
