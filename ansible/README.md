# Ansible Starter Scaffold

A minimal Ansible setup for a Raspberry Pi (or any Debian-based host). The Pi
entry in `inventory/hosts` is commented out intentionally.

## Layout

```
.
├── ansible.cfg
├── inventory/
│   └── hosts
├── playbooks/
│   └── site.yml
└── roles/
    └── common/
        └── tasks/
            └── main.yml
```

## Quick start

1. Install Ansible:
   ```bash
   sudo apt update && sudo apt install -y ansible
   ```
2. Add your Pi to `inventory/hosts` (uncomment and set the IP).
3. Test connectivity:
   ```bash
   ansible all -m ping
   ```
4. Run the playbook:
   ```bash
   ansible-playbook playbooks/site.yml
   ```
5. Dry run (check mode):
   ```bash
   ansible-playbook --check playbooks/site.yml
   ```

## Useful commands

| Command | Purpose |
| --- | --- |
| `ansible-inventory --list` | Show parsed inventory |
| `ansible all -m setup` | Gather facts |
| `ansible-lint playbooks/site.yml` | Lint playbooks |
| `ansible-galaxy init roles/<name>` | Create a new role |

## Next steps

- Add a `handlers/main.yml` and `defaults/main.yml` inside `roles/common/`.
- Split playbooks by purpose (`playbooks/update.yml`, `playbooks/docker.yml`, ...).
- Use `group_vars/` and `host_vars/` for per-group or per-host settings.
- Keep secrets in Ansible Vault: `ansible-vault encrypt_string --name 'secret'`.
