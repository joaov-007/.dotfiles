---
name: "skill-discovery"
description: "Find and use local skills without committing them to Git; use when adding or locating a skill for OpenCode, Pi or OpenBot."
---

# Skill Discovery

Use this when you need to find an available skill or add a local-only skill.

## Git policy

- Only `skill-discovery` is tracked in `config/shared/skills/`.
- Other skill directories there are local-only. They are ignored by Git but
  still linked and discovered on this machine.
- Generated OpenCode links are always ignored; the Pi link for this skill is
  tracked so a fresh clone can discover it.

## Workflow

1. Add or remove a skill directory under `config/shared/skills/`.
2. Run `config/shared/bin/sync-skills`.
3. Check with `config/shared/bin/sync-skills --check`.
4. OpenCode and Pi discover skills from their generated `skills` directories.
   OpenBot needs a workspace copy and `create_skill` or `revise_skill`.

## Constraints

- No secrets, `.env` files, credentials, or private paths in skill content.
- `name` must equal the directory name; `description` must be quoted.
- Do not edit installed copies in `.agents/skills` to publish a change.

## Verify

- `config/shared/bin/sync-skills --check` exits 0.
- The new skill has valid frontmatter and appears in both generated trees.
