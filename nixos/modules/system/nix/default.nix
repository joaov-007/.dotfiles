{...}: {
  flake.modules.nixos.nix = {config, ...}: {
    config = {
      nix = {
        settings = {
          experimental-features = [
            "nix-command"
            "flakes"
          ];

          allowed-users = ["@wheel"];
          # trusted-users = ["root"];

          substituters = [
            "https://cache.nixos.org"
            "https://nix-community.cachix.org"
            "https://herdr.cachix.org"
          ];

          trusted-public-keys = [
            "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
            "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
            "herdr.cachix.org-1:3nH7IStRsS0ASfdonA0DCRR2ZrSCeWitZ7Kwew0cR4I="
          ];

          auto-optimise-store = true;

          max-jobs = "auto";
          fallback = true;
        };

        gc = {
          automatic = true;
          dates = "weekly";
          options = "--delete-older-than 14d";
        };

        optimise = {
          automatic = true;
          dates = ["weekly"];
        };
      };

      # Weekly switch from the dotfiles flake, after the user's weekly lock
      # update (Mon 00:00 + up to 1h). Never reboots, never rewrites flake.lock.
      system.autoUpgrade = {
        enable = true;
        flake = "/home/joaov/.dotfiles/nixos";
        flags = ["--no-write-lock-file"];
        operation = "switch";
        dates = "Mon *-*-* 04:30:00";
        randomizedDelaySec = "30min";
        persistent = true;
        allowReboot = false;
      };
    };
  };
}
