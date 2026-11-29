# Shared skills

`config/shared/skills/<slug>/SKILL.md` is the single source of truth. OpenCode
and Pi read generated links; no per-tool config edits are needed.

## Add or remove a skill

1. Create `config/shared/skills/<slug>/SKILL.md` (or delete the directory).
2. Run `config/shared/bin/sync-skills`.
3. Run `config/shared/bin/sync-skills --check` in CI to verify the tree is clean.

## Frontmatter contract

- First line `---`, followed by a closing `---`.
- `name: <slug>` must equal the directory name.
- `description: "<one sentence>"` — quote it; colons inside an unquoted value
  break YAML parsing. Both tools use this text to decide when to load the skill.
- The body is Markdown instructions. No secrets, tokens, credentials, or private
  file paths.

## Adapters

| Tool | Generated link | Discovery |
| --- | --- | --- |
| OpenCode | `config/shared/.config/opencode/skills/<slug>` -> `../../../skills/<slug>` | global `~/.config/opencode/skills` |
| Pi | `config/shared/.pi/agent/skills/<slug>` -> `../../../skills/<slug>` | agent skill path plus the trusted loader that already scans `~/.dotfiles/config/shared/skills` |

`sync-skills` is idempotent: it validates frontmatter, repairs stale links, and
prunes only symlinks it created. It never overwrites a real file or directory.
Removing a skill directory and re-running removes both links.

## Git policy

Only `skill-discovery` is tracked in this directory. Other skill directories
are local-only: Git ignores them, but `sync-skills` still links them so they
remain discoverable on this machine.

## Current tracked skill

skill-discovery
