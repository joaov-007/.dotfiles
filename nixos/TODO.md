# TODO — bacon simplification (see ORGANIZE.md for why)

Decided 2026-12-12: simplicity = steps 2-4 only (user answer "2-4"); step 1 dead-code deletion and step 5 optional cuts are OUT. Safety rule confirmed: only (d) no plaintext secrets, both secret systems stay — rules (a)-(c) NOT confirmed, do not enforce.

- [x] Step 2: replaced global `allowUnfree=true` in fonts module with per-package predicate (corefonts/vista-fonts/openbot in modules/default.nix); removed self-asserting assertion. Verified: assertions failing = 0, corefonts+vista-fonts present, allowUnfree unset. NOT committed, NOT switched — awaiting review.
- [ ] Step 3 (as ranked in ORGANIZE.md): pick ONE weekly updater and disable the other — home `nix flake update` vs system `system.autoUpgrade`; no default chosen, user decides at execution
- [ ] Step 4: add generated module map to README (grep command in ORGANIZE.md)
- [ ] After each step: `just check`, assertions == 0, one commit

Out (user chose steps 2-4): Step 1 dead-code/input deletion, Step 5 cuts (aide/clamav/pentest/litellm split). Safety: only rule (d) confirmed — no plaintext secrets, both secret systems stay.
Out of scope: existing uncommitted ../config, ansible deletions, pi/litellm edits — do not stage with these commits.
