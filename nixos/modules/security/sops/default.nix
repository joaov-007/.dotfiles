{inputs, ...}: {
  # Fallback secrets layer. Bitwarden + the credentials module stay primary.
  # The age key lives TPM-sealed in /var/lib/credentials/sops-age.cred and is
  # decrypted at boot into /run/sops-age (tmpfs). No key, no secrets: the
  # unit is skipped cleanly until the blob exists.
  flake.modules.nixos.sopsFallback = {pkgs, ...}: let
    credFile = "/var/lib/credentials/sops-age.cred";
    keyFile = "/run/sops-age/keys.txt";
  in {
    imports = [inputs.sops-nix.nixosModules.sops];

    environment.systemPackages = [pkgs.sops pkgs.age];

    sops = {
      age = {
        keyFile = keyFile;
        sshKeyPaths = [];
        generateKey = false;
      };
      useSystemdActivation = true;
    };

    systemd.services.sops-age-key = {
      description = "Unseal the sops age key with the TPM";
      wantedBy = ["sysinit.target"];
      before = ["sops-install-secrets.service"];
      unitConfig.ConditionPathExists = credFile;
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        RuntimeDirectory = "sops-age";
        RuntimeDirectoryMode = "0700";
        UMask = "0077";
        ExecStart = "${pkgs.systemd}/bin/systemd-creds decrypt --name=sops-age ${credFile} ${keyFile}";
      };
    };

    systemd.services.sops-install-secrets = {
      wants = ["sops-age-key.service"];
      after = ["sops-age-key.service"];
    };
  };
}
