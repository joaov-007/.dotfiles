# Hardening de Raspberry Pi com Ansible

Playbook idempotente para endurecer um Raspberry Pi (Raspberry Pi OS Bookworm/Trixie,
Debian-based) via SSH. Tudo é configurável em `inventory/group_vars/all/hardening.yml`.

Faz parte do monorepo `~/.dotfiles/ansible` como a role `hardening`, aplicada por
`playbooks/hardening.yml` (opt-in: não entra no `site.yml`).

## O que ele faz

| Área (tag) | O que aplica |
|---|---|
| `common` | sysctl de kernel/rede, core dumps off, política de senha (pwquality), umask 027, `/tmp` com `nosuid,nodev`, NTP, remoção opcional de pacotes e serviços |
| `apparmor` | Confere suporte no kernel, adiciona `lsm=apparmor` ao `cmdline.txt` quando necessário, habilita o serviço e coloca perfis em enforce (opcional) |
| `ssh` | Chave somente (opcional), sem root, sem X11, timeouts, `MaxAuthTries`, validação com `sshd -t` antes de aplicar |
| `firewall` | ufw: nega entrada e roteado, permite saída, libera a porta SSH com rate limit, regras extras, logging e rotação de `/var/log/ufw.log` |
| `fail2ban` | Jail do SSH usando `ufw` (ou nftables), ban de 1h |
| `auditd` | Regras de auditoria para identidade, sudo, SSH, execução como root e módulos de kernel |
| `updates` | `unattended-upgrades` para segurança (Debian + repositório do Raspberry Pi) |
| `aide` | Instala o AIDE; a base de integridade é opcional (`pi_aide_init`) |

As áreas `ssh`, `firewall` e `fail2ban` delegam para as roles `sshd`, `ufw` e
`fail2ban` do monorepo; o perfil só mapeia as variáveis `pi_*`.

Seccomp não está incluído, conforme pedido. (O OpenSSH já usa seccomp internamente; se
quiser depois, dá para aplicar `SystemCallFilter=` via drop-in do systemd.)

## Requisitos

- Raspberry Pi com Raspberry Pi OS Bookworm ou Trixie (64-bit recomendado)
- Acesso SSH ao Pi e um usuário com `sudo`
- Ansible instalado na máquina de controle:

```bash
python3 -m venv .venv && . .venv/bin/activate
pip install ansible
ansible-galaxy collection install ansible.posix community.general
```

## Uso

```bash
cp inventory.example.ini inventory.ini
# ajuste o IP e o usuário em inventory.ini

# 1) primeiro, só simule (não altera nada no Pi)
ansible-playbook playbooks/hardening.yml --check --diff

# 2) aplique por partes, começando pelas partes sem risco de lockout
ansible-playbook playbooks/hardening.yml --tags common,updates
ansible-playbook playbooks/hardening.yml --tags apparmor
ansible-playbook playbooks/hardening.yml --tags ssh,firewall,fail2ban,auditd

# 3) ou tudo de uma vez
ansible-playbook playbooks/hardening.yml

# 4) confira o estado real
ansible-playbook playbooks/hardening_verify.yml
# com Lynis (mais completo, ~1 min):
ansible-playbook playbooks/hardening_verify.yml -e pi_verify_lynis=true
```

Tags disponíveis: `common`, `updates`, `apparmor`, `ssh`, `firewall`, `fail2ban`,
`auditd`, `aide`.

## Testes

A suíte não precisa de Raspberry Pi: ela roda no controlador e não toca no sistema alvo.

```bash
make test          # lint + sintaxe + contratos + templates
make test-fast     # sem lint
./tests/run.sh --no-lint
```

O que é verificado:

- `yamllint` e `ansible-lint` (perfil production);
- `--syntax-check` do `playbooks/hardening.yml` e do `playbooks/hardening_verify.yml`;
- `tests/test_specs.yml`: toda variável pública tem `meta/argument_specs.yml`, toda spec
  aponta para uma variável real, e as specs **rejeitam** tipo errado, escolha inválida e
  regra de firewall desconhecida;
- `tests/test_contract.yml`: tipos, faixas, prefixo `pi_`, listas sem duplicatas e a
  coerência entre `banaction`, firewall e portas;
- `tests/test_templates.yml`: renderiza cada template em cenários diferentes (senha
  ligada/desligada, `noexec` on/off, `aarch64`/`armv7l`, ufw/nftables, logrotate do ufw)
  e confere o conteúdo.

As roles também validam os próprios parâmetros em runtime via `meta/argument_specs.yml`,
com mensagens de erro claras antes de qualquer alteração.

## Antes de rodar (importante)

1. **Tenha acesso físico / teclado e HDMI ao Pi.** Um erro de SSH ou firewall pode
   te trancar fora.
2. **Deixe uma segunda sessão SSH aberta** enquanto roda `ssh`/`firewall`.
3. **Teste no modo `--check` primeiro.**
4. Se for desligar senha no SSH, instale sua chave antes:
   ```bash
   ssh-copy-id pi@192.168.1.50
   # depois: pi_ssh_password_auth: false
   ```
   O playbook se recusa a desligar senha sem chave em `authorized_keys`.

## AppArmor no Raspberry Pi

O kernel do Raspberry Pi nem sempre vem com AppArmor habilitado por padrão. A role:

- verifica `/sys/module/apparmor/parameters/enabled`;
- se o kernel suportar mas estiver desligado no boot, acrescenta
  `lsm=apparmor apparmor=1 security=apparmor` ao `cmdline.txt` (com backup);
- **não** mexe se já existir um `lsm=` com outros LSMs (ordem importa e pode quebrar o boot);
- exige reboot para valer. Depois do reboot, rode o playbook de novo.

O reboot só é automático com `pi_reboot_allowed=true`; por padrão o playbook só avisa.

## Personalização

Edite `inventory/group_vars/all/hardening.yml`:

- `pi_ssh_port`, `pi_ssh_password_auth`, `pi_ssh_permit_root_login`, `pi_ssh_allow_users`
- `pi_firewall_extra_rules` (ex.: 80/443, WireGuard 51820/udp)
- `pi_firewall_reset` / `pi_firewall_reset_on_change` (redefinir regras antigas do ufw)
- `pi_firewall_allow_tailscale` (só ligue se realmente usa Tailscale)
- `pi_disable_services` (ex.: `bluetooth`, `avahi-daemon`) — cuidado com Wi-Fi
- `pi_purge_packages`
- `pi_apparmor_enforce_profiles`
- `pi_unattended_upgrades_reboot`

## Rollback

Playbook dedicado (por padrão desfaz o SSH/OTP e os arquivos de sistema):

```bash
ansible-playbook playbooks/rollback.yml --check --diff
ansible-playbook playbooks/rollback.yml
# só o SSH:
ansible-playbook playbooks/rollback.yml --tags ssh
# desativar também firewall/fail2ban (podem cortar o acesso):
ansible-playbook playbooks/rollback.yml -e rb_firewall_disable=true -e rb_fail2ban_disable=true
```

O que ele faz:

- **SSH** (padrão): remove os drop-ins `00-hardening.conf` e `99-hardening.conf`,
  escreve `00-rollback.conf` com `KbdInteractiveAuthentication no`,
  `AuthenticationMethods any` e a porta atual (`ansible_port`), e remove a linha
  do `pam_google_authenticator.so` do `/etc/pam.d/sshd`. Assim o OTP deixa de ser
  exigido sem derrubar a conexão.
- **Sistema** (padrão): remove `99-hardening.conf` de sysctl, limites, needrestart,
  o bloco de pwquality e o drop-in do `tmp.mount` (e remonta `/tmp` sem `noexec`).
- **Firewall/fail2ban** (opt-in): `ufw --force disable` (as regras ficam salvas) e
  `fail2ban` parado/desabilitado.
- **Serviços** (opt-in, `rb_reenable_services=true`): desmascara e inicia os serviços
  de `pi_disable_services`.

O que **não** é desfeito automaticamente: pacotes removidos (`pi_purge_packages`),
a base do AIDE, as atualizações automáticas e o AppArmor no `cmdline.txt` (veja
abaixo). Backups pontuais (`.backup`/`~`) continuam no host.

Rollback manual de outras áreas:

- Firewall: `sudo ufw disable` (e `sudo ufw --force reset` para apagar as regras).
- AppArmor: remova os tokens do `cmdline.txt` e reinicie.
- fail2ban: `sudo systemctl disable --now fail2ban`.
- O projeto faz parte do monorepo do dotfiles; o histórico é o git de `~/.dotfiles`.

## Observações

- O AIDE no Pi é lento para criar a base. Rode à mão quando quiser:
  `sudo aideinit -y`.
- `updates` com reboot automático desligado é o padrão. Se ligar, os kernels
  atualizam sozinhos de madrugada.
- O repositório do Raspberry Pi é identificado por `origin`/`label`; se um dia
  mudar, ajuste `pi_unattended_upgrades_origins`.
- Para uma base pronta e muito testada, existe a coleção `devsec.hardening`
  (`devsec.hardening.os_hardening` etc.). Este projeto é enxuto e específico para Pi.
