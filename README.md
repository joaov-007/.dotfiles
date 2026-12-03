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

## 🚀 Setting up another machine

On a non-NixOS machine (Arch, Debian/Ubuntu, Fedora, macOS, FreeBSD, OpenBSD):

```sh
git clone <this-repo> ~/.dotfiles
~/.dotfiles/bin/bootstrap -n      # dry run: see what would happen
~/.dotfiles/bin/bootstrap         # install common packages and link configs
```

- `bin/bootstrap` installs `config/packages/common` with the local package manager (pacman, apt, dnf, zypper, apk, brew, pkg, pkg_add), then runs `bin/dot`.
- `--with-os-packages` also installs the OS list. The Linux list is sway-based, so only use it if that's what you run.
- `--no-packages` only links the files.
- Test links into a scratch folder first with `DOTFILES_TARGET=/tmp/try bin/bootstrap`.
- On NixOS, packages come from `nixos/` (the flake), so the script only links files.

Undo the links with `bin/dot remove`.

## 🗺️ Roadmap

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

### 🚧 In progress

- [ ] Make Research how i use ai for making ansible automations
- [ ] Restarting the work on yamllinter for sync-apps deploy
- [ ] setup safe way to litellm

### ✅ Done

- [x] Try modernize and sync my actual archlinux environment
- [x] Move every apps configs to config folder
