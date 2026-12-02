# TODO List

## Overview

This file tracks tasks and features for the NixOS configuration following the dendritic pattern.

## Short-term Tasks

- [ ] Convert home-manager configuration to features pattern
- [ ] Organize configuration into modules/attrs and modules/features structure
- [ ] Ensure all features are properly exported and can be enabled per system
- [ ] Make use of flake.modules.nixos or home for more reproducible approach
- [ ] Not use bleh for everything I want in nixos bash with nix power
- [ ] ask for ai helping for create attrs for containers

## Medium-term Tasks

- [ ] Add more feature modules following the dendritic pattern
- [ ] Improve build times and caching
- [ ] Document each feature module

## Long-term Tasks

- [ ] Refactor configuration for better maintainability
- [ ] Add CI/CD pipeline for configuration validation
- [ ] Create contribution guidelines

## Security Habits

### Secrets (no env files)

- [ ] Never use env files for secrets: no `~/.env`, no `/etc/*.env`, no `environmentFile`
- [ ] Replace `/etc/litellm.env` with `systemd-creds` encrypted credentials (`host+tpm2`)
- [x] Load secrets with `LoadCredentialEncrypted=` and read them from `$CREDENTIALS_DIRECTORY`
- [ ] Fail closed: a missing or undecryptable credential stops the service, no fallback
- [ ] Delete `/etc/litellm.env` and the `~/.env` copy after migration
- [ ] Keep secret values out of Nix files, the Nix store, unit files, and shell history
- [ ] Add a secret-scanning check (gitleaks or similar) to pre-commit
- [ ] Rotate any key that was ever stored in plaintext

### Bitwarden / rbw

- [ ] Set up `rbw` with `pinentry` (pick `pinentry-gnome3` or `pinentry-curses`)
- [ ] Set a short `lock_timeout` for `rbw` and run `rbw lock` when done
- [ ] Never export `BW_PASSWORD` or `BW_SESSION` in files or shell rc
- [ ] Use the Bitwarden API key only for automation, never for interactive unlock
- [ ] Store one Bitwarden item per key, named exactly like the env var
- [x] Write a `credentials-sync` script that pulls from `rbw` and writes encrypted blobs

### Master password

- [ ] Enable 2FA on the Bitwarden account (keep a recovery code offline)
- [ ] Use a long passphrase and never reuse it
- [ ] Never type the master password into a script, prompt-less tool, or chat

### Privilege

- [x] Remove passwordless `doas` (`noPass = true`) in `modules/system/security/doas.nix`
- [ ] Review who can run root (`wheel` group) and which env vars `doas` keeps (`keepEnv = true` is on)

### Hardening

- [ ] Review AIDE coverage for secret paths
- [ ] Restrict `/run` secret dirs to `0700` root-owned
- [ ] Add a health check that alerts if a credential fails to decrypt

## Features Status

- [x] Git feature module
- [ ] Niri feature module
- [ ] Development tools feature module
- [ ] Security features
