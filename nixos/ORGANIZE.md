# Simplification plan for `bacon` — researched 2026-12-12, nothing changed yet

Decided (user): keep **flake-parts + import-tree**; keep **both secret systems**
(Bitwarden/TPM primary, SOPS fallback). Below: what's actually dead/risky, in
priority order, with the safest fix for each. Execute top-down; each step is
independent and reversible (git).

## Keep as-is (not complexity — it's the safety model)

- `modules/security/credentials/` (TPM2 `systemd-creds` via Bitwarden/rbw,
  litellm consumes it at `litellm/default.nix:750`) and
  `modules/security/sops/` + `secrets/passworldHAs.yaml` untouched this round.
  Note: SOPS has **no consumer today** — `sops.secrets` is never set anywhere,
  so that file is currently dead weight until something reads it. Flag only.
- `checks/` building both closures — it's what makes refactors safe.
- `modules/default.nix` allowUnfree **predicate** (openbot only) for packages
  built outside the NixOS config.

## Step 1 — Delete dead code (zero behaviour change, do first)

1. `modules/system/preservation/` + its input. Defined but **never imported**
   (not in `core`, not in host). If impermanence is wanted later, re-add then.
2. Drop unused inputs (verify each with a grep before deleting):
   - `chaotic` — already commented out in `flake.nix`; delete the line.
   - `wrappers` (Lassulus) — no reference outside `flake.nix`; only
     `wrappers-modules` is used (noctalia, niri-config). Delete input.
   - `nur` — only referenced as an overlay in `hosts/bacon/configuration.nix:43`;
     grep for `pkgs.nur` / `nur.` packages first; if none, drop overlay + input.
3. `modules/system/nix-index/` etc.: fine, they're imported. Leave.

## Step 2 — One real bug risk: fonts overrides the unfree predicate

`modules/system/fonts/default.nix:32` sets `nixpkgs.config.allowUnfree = true`
globally, which silently defeats the openbot-only predicate in
`modules/default.nix:31`. Fix: allow unfree per-package for the two fonts
(`lib.allowUnfree` / predicate listing `corefonts`, `vista-fonts`, `openbot`),
delete the global flag **and** its self-asserting assertion (lines 36–37 assert
the flag the same file sets — it can never fail). Verify: `nix eval` the
assertion count + check a known unfree package is now rejected.

## Step 3 — Two weekly auto-updaters can fight git (decide, then turn one off)

- Home: `modules/system/nix/auto-update.nix` — weekly `nix flake update`,
  builds both closures, keeps lock only if they build. Never commits/switches.
- System: same file `default.nix:55-65` — `system.autoUpgrade` switches Mon
  04:30 from the working-tree flake with `--no-write-lock-file`.
Risk: lock rewritten by the home job, then the system job switches to
last-committed state; uncommitted lock changes get silently used/skipped.
Safest simplification: **keep the home update job, drop `system.autoUpgrade`**
(you switch manually after review — matches "deliberate upgrades"). Alternative:
keep systems.autoUpgrade, drop home job. Pick one; do not run both.

## Step 4 — Make the invisible visible (no structural change)

import-tree hides the module graph. Add one generated listing to README:
every `flake.modules.nixos.*` / `homeManager.*` name → file → imported-by.
Regenerate with: `grep -rn "flake.modules" modules hosts | sort`. One command,
update when modules change. This replaces the "no central list" pain without
dropping flake-parts.

## Step 5 — Optional, only if wanted (each is a real trade-off)

- `modules/security/aide.nix` + `clamav.nix`: both enabled via `security`
  group, only matter with preservation/audit review. Keep if you actually read
  AIDE/ClamAV reports; delete the two files + 2 lines in `security/default.nix`
  if not. No restart risk either way.
- `modules/security/pentest-shell.nix`: opt-in `nix develop #pentest`, not
  installed system-wide, no boot risk. Keep unless unused for 6+ months.
- `modules/services/litellm/default.nix` (843 lines, biggest file): works;
  splitting it is cosmetic with regression risk in the sanitizer/health-check
  scripts. Leave alone unless editing it hurts.

## Safety rules for the refactor itself

1. One step per commit; run `just check` (format + `nix flake check
   --no-build`) and evaluate `.config.assertions == 0` after each.
2. `nix flake update` only in Step 3's chosen updater, never bundled with a
   refactor commit — input bumps and moves stay separate so failures bisect.
3. Switch only with `just switch` after a green build; keep the previous
   generation until the next weekly update proves out.
4. Existing uncommitted changes in the parent repo (`../config`, ansible
   deletions, pi/litellm modules) are **not** part of this plan — don't stage
   them with refactor commits.

## Effort

Steps 1+2+4: ~30 min, no switch risk beyond a normal rebuild. Step 3: 5-min
flip once decided. Step 5: optional, skip freely.
