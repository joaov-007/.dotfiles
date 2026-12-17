# 🏠 Bacon Dotfiles

Welcome! This is my personal setup for daily Linux life: shell, editor, desktop, and a few tools, all version-controlled so any machine can look like mine.

Ansible keeps the environments in sync, and shell scripts handle the CI/CD side. Nothing here is perfect, and that's the point: I'm learning, and this repo is where I try to make things a little better each time.

## 🧭 Where things live

| Folder | What's inside |
| --- | --- |
| `config/` | Shared app configs (zsh, nvim, niri, pi, and more) |
| `nixos/` | NixOS flake for the `bacon` machine, built as small modules |
| `ansible/` | Automation for keeping machines in shape |
| `scripts/` | Helper scripts and small tools |
| `etc/` | System-level config files |
| `wiki/` | Notes, in progress |

## 🗺️ Roadmap

### RULES

1. Dont overkill the stuff
2. always serarch for others implemantations and not create nothing from scrath
3. Be nice

### 🔨 To make

- [ ] dagu crons jobs for enforce my state on other machines
- [ ] make automatic ci and cd for testing: github/ci.yaml or forgejo/ci.yaml
- [ ] systemd user/system sync and save: use a vibe script for mange my services
- [ ] nixos/archlinux vms/microvms for multiple environment developement
- [ ] Search way on archlinux gen microvm and testing environments
- [ ] make new way to organize ai/human wiki
- [ ] make new bash script for make pre vm with some defaults
- [ ] Write why chezmoi for make overkill solutions
- [ ] Import from my pi
- [ ] install ansible or use plain nixos?
- [ ] try use ansible for monkey things in my raspberry
- [ ] Create a new user for running apps
- [ ] Search and debate with my agents how make better dotfiles
- [ ] Resolve the headshake for bootsrapt and install my system

### 🚧 In progress

- [ ] Make Research how i use ai for making ansible automations

### ✅ Done

- [x] setup safe way to litellm
- [x] replace with rust alternative
