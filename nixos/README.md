# NixOS configuration

Declarative NixOS and Home Manager configuration for the `bacon` host. The
flake uses `flake-parts` for outputs and `import-tree` for automatic module
discovery.

## Layout

```text
nixos/
├── flake.nix          # Inputs and flake composition
├── flake.lock         # Reproducible input revisions
├── justfile           # Daily maintenance commands
├── hosts/             # Host-specific configuration and hardware
│   └── bacon/
├── modules/           # Reusable NixOS, Home Manager, and package modules
│   ├── desktop/
│   ├── development/
│   ├── packages/
│   ├── security/
│   ├── services/
│   ├── system/
│   └── users/
└── checks/            # Evaluation and build checks
```

Keep reusable features under `modules/`, machine-specific settings under
`hosts/`, and tests under `checks/`. A feature that supports both system and
user configuration may export both `flake.modules.nixos.<name>` and
`flake.modules.homeManager.<name>`.

## Daily commands

Run commands from this directory. `just` lists all available recipes.

```sh
just check      # Evaluate the flake and run checks without building
just fmt        # Format Nix files with the flake formatter
just rebuild    # Apply the configuration to the selected host
just update     # Update flake inputs
```

Select another host when needed:

```sh
HOST=<hostname> just rebuild
```

The equivalent direct Nix commands are:

```sh
nix flake check --no-build .
nix fmt .
doas nixos-rebuild switch --flake '.#bacon'
```

## Working with modules

Nix files below `modules/`, `hosts/`, and `checks/` are discovered recursively;
there is no central list of files to update. Use `default.nix` for a directory's
primary module and descriptive names for standalone modules.

Prefix supporting files with an underscore when they must not be imported as
flake-parts modules, for example:

- `_hardware-configuration.nix`, imported explicitly by its host.
- `_package.nix`, loaded with `pkgs.callPackage` by a package module.

Compose profiles through module imports rather than duplicating configuration.
Host definitions select reusable profiles, while `configuration.nix` contains
only host-specific options, overlays, and hardware imports.

## Adding a host

1. Create `hosts/<hostname>/` with `default.nix`, `configuration.nix`, and the
   generated `_hardware-configuration.nix`.
2. Define `flake.nixosConfigurations.<hostname>` in `default.nix` and select the
   required modules from `self.modules.nixos`.
3. Define `flake.modules.nixos.<hostname>` in `configuration.nix`, set
   `networking.hostName`, and import the hardware file.
4. Run `just check`, then build with `HOST=<hostname> just rebuild`.

Do not commit plaintext credentials. Keep secret handling in the existing SOPS
and credential modules, and review generated changes before applying them.
