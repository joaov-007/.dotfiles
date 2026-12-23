# HTTPS válido no tailnet, sem abrir portas e sem sair do FetchIt

Baseado no fluxo do DevOps Toolbox ("The Perfect Home DNS Flow" / Pangolin):
domínio público próprio (`bacon.sh`, na Cloudflare) resolvendo para o IP
privado do tailnet, com certificado real do Let's Encrypt via **DNS-01** e
descoberta automática dos containers pelo socket do Podman. Nenhuma porta de
entrada precisa ser aberta no roteador; o acesso é só pela VPN (Tailscale).

FetchIt continua gerenciando **todos** os containers (inclusive o Traefik),
pelo método Raw. Não é preciso label nem editar config por app: qualquer
container novo na rede `eggs` ganha `https://<nome>.bacon.sh` automaticamente.

## Peças

| Peça | Papel |
|---|---|
| Cloudflare DNS | `*.bacon.sh` e `bacon.sh` → `100.111.238.122` (A, **DNS only**, sem proxy laranja) + TXT temporário de DNS-01 |
| Traefik v3 (`traefik.json`) | proxy em `:80`/`:443`, descobre containers via `/run/user/1000/podman/podman.sock`, emite e renova `*.bacon.sh` |
| AdGuard Home | DNS local/filtros; `*.bacon.sh` → `100.111.238.122` |
| Tailscale | split DNS `bacon.sh` → `100.111.238.122` para dispositivos remotos na tailnet |
| FetchIt | aplica e rollback dos JSONs Raw deste diretório |

## Setup único (no Pi `eggs`)

1. **Cloudflare → My Profile → API Tokens → Create Token** (modelo *Edit zone DNS*),
   escopo apenas `bacon.sh`, permissões `Zone:Read` + `DNS:Edit`. Salve o token
   **fora do git**, no Pi:

   ```bash
   sudo -u app install -d -m 700 /home/app/.config/traefik
   sudo -u app bash -c 'umask 077; cat > /home/app/.config/traefik/cf_dns_api_token'
   sudo -u app chmod 600 /home/app/.config/traefik/cf_dns_api_token
   ```

   Traefik lê `CF_DNS_API_TOKEN_FILE=/run/secrets/cf_dns_api_token` (bind
   somente-leitura); o segredo nunca entra no repositório nem no chat.
   No mesmo diretório, crie o arquivo do certificado (o Traefik não o cria):

   ```bash
   sudo -u app bash -c 'umask 077; touch /home/app/.config/traefik/acme.json'
   ```

2. **Cloudflare → DNS → Records**, adicione (sem proxy, nuvem cinza):

   | Type | Name | Content | Proxy |
   |---|---|---|---|
   | A | `bacon.sh` | `100.111.238.122` | DNS only |
   | A | `*.bacon.sh` | `100.111.238.122` | DNS only |

   Isso é seguro: `100.111.238.122` só roteia dentro do tailnet. Além disso, o
   Traefik exige que o domínio resolva para um IP presente no próprio host
   antes de emitir o certificado DNS-01.

3. **Tailscale admin → DNS → Nameservers**: `100.111.238.122` com
   **Restrict to domain** = `bacon.sh` (split DNS). No AdGuard, manter o
   rewrite `*.bacon.sh` → `100.111.238.122`.

4. Edite `traefik.json` e troque `admin@bacon.sh` pelo seu e-mail real (pedido
   pelo Let's Encrypt para avisos de renovação).

5. Garanta a porta 53 rootless no Pi (`net.ipv4.ip_unprivileged_port_start=53`
   em `/etc/sysctl.d/`, já no role Ansible `rootless_podman`).

6. `git push origin dev` e aguarde o FetchIt aplicar (≤ 1 min).

## Verificação

```bash
dig @100.111.238.122 flame.bacon.sh +short          # 100.111.238.122
curl -I https://flame.bacon.sh                       # 200, certificado válido
curl -I https://adguard.bacon.sh                     # UI do AdGuard
podman logs traefik 2>&1 | grep -i 'certificate obtained\|error'
```

O dashboard fica em `http://127.0.0.1:8081/dashboard/` no Pi (não exposto).
O certificado wildcard fica em `/home/app/.config/traefik/acme.json` (fora do
git, modo 600) e é renovado automaticamente antes de expirar.

## Adicionar um app novo

Crie `app/eggs/.fetchit/<app>/<app>.json` com `"Networks": ["eggs"]` e **um**
porta publicada, adicione o target em `config.yaml`, commite e push. O Traefik
cria `https://<app>.bacon.sh` sozinho. Para apps com mais de uma porta ou porta
não-HTTP, adicione uma rota em `dynamic.yml` com `priority: 100`.

## Não usar Pangolin aqui

O fluxo Pangolin do canal exige um **VPS público** (Gerbil/Newt/Traefik na
borda, com autenticação e MFA na frente de cada recurso). Para o eggs, que já
está atrás do Tailscale e tem `bacon.sh` na Cloudflare, DNS-01 + Traefik dá
HTTPS válido e descoberta automática sem VPS extra e sem mudar o gerenciamento
via FetchIt. Se depois quiser acesso sem VPN, aí sim faz sentido adicionar um
VPS com Pangolin apontando os recursos para o Pi via Newt.
