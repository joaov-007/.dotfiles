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

## Desktop Completeness (niri/Noctalia)

### System services

- [ ] Enable Bluetooth (`hardware.bluetooth.enable`) and a manager (blueman); `/var/lib/bluetooth` is already persisted
- [ ] Add a polkit authentication agent autostarted in niri (verify whether Noctalia ships one first)
- [ ] Unlock GNOME Keyring at login: `security.pam.services.ly.enableGnomeKeyring = true`
- [ ] Screen sharing: add `xdg-desktop-portal-gnome` and route it in `xdg.portal.config` for niri
- [ ] Enable UPower (`services.upower.enable`) for Noctalia battery/power widgets (verify)
- [ ] Printing and scanning: `services.printing` (CUPS) and SANE
- [ ] Firmware updates: `services.fwupd.enable`
- [ ] Location and night light: enable `services.geoclue2`, install gammastep or pick one with Noctalia's `Mod+N` nightlight
- [ ] Lid and idle behaviour: declare `services.logind` lid/idle actions and an idle auto-lock

### Binaries called by niri binds but not installed

- [ ] `grim`, `slurp`, `wl-mirror` (screenshot and TV mirror binds in `config/shared/.config/niri/binds/system.kdl`)
- [ ] `yazi` (`Mod+e`)
- [ ] `brightnessctl` for brightness binds (verify whether Noctalia needs it)
- [ ] A Chromium-based browser for `webapp` (Brave/Chromium): none installed, so `Mod+Alt+<letter>` web apps fail silently

### Flatpaks referenced in KDL but missing from `modules/features/flatpak/default.nix`

- [ ] `io.freetubeapp.FreeTube`
- [ ] `io.github.flattool.Warehouse`
- [ ] `net.mkiol.SpeechNote`

### Everyday apps

- [ ] Video player: `mpv`
- [ ] Image viewer: `loupe`
- [ ] PDF viewer: `papers` or `zathura`
- [ ] Archives: `file-roller` (Nautilus extract/compress)
- [ ] Thumbnails: `ffmpegthumbnailer` (video previews in Nautilus)

### Config conflicts

- [ ] `Mod+Alt+m` is bound twice: wl-mirror (`binds/system.kdl`) and Google Mail web app (`binds/webapps.kdl`)
- [ ] Two bind sources disagree: Nix `niriSettings` (`modules/config/niri/defaults.nix`) vs `config/shared/.config/niri/binds/*.kdl`. Confirm which one the session loads (`niri msg config`), then delete the dead one. Known diffs: `Mod+N`, `Mod+Shift+Space`, `Mod+Shift+B`, `Mod+Shift+E`
- [ ] `Mod+Alt+B` focus-browser bind is a no-op (`jq`/`niri msg` pipeline); replace with a real `focus-window` action or remove it
