# AdGuard Home no eggs

Este diretório só define o container. A configuração fica nos volumes
`adguard-conf` e `adguard-work`, gerenciados pela UI.

## Setup inicial (uma vez)

1. Abra http://adguard.dev.bacon.sh (ou `http://100.111.238.122:3000` não
   publicado; use o hostname via Caddy).
2. Complete o wizard. Mantenha a interface de administração na porta **3000**
   (o Caddy encaminha para `adguard:3000`).
3. Em **Settings > Upstream DNS**, use o resolver que preferir (ex.: `1.1.1.1`
   ou o DNS do seu roteador).
4. Em **Filters > DNS rewrites**, adicione:
   - `*.dev.bacon.sh` -> `100.111.238.122`
   - `dev.bacon.sh` -> `100.111.238.122`
5. No admin do Tailscale: **DNS > Nameservers**, adicione
   `100.111.238.122` com **Restrict to domain** = `dev.bacon.sh` (split DNS).

## Registros do stack

O wildcard cobre todos os nomes servidos pelo Caddy:

| Host | Serviço |
|---|---|
| flame.dev.bacon.sh | Flame |
| dagu.dev.bacon.sh | Dagu |
| gotify.dev.bacon.sh | Gotify |
| dozzle.dev.bacon.sh | Dozzle |
| adguard.dev.bacon.sh | AdGuard Home |

Novo app: adicione a rota no `caddy/Caddyfile`; o DNS já resolve pelo wildcard.

## Nota

O IP tailnet `100.111.238.122` aparece no JSON (porta 53) e aqui. Se o IP do
eggs mudar, atualize os dois lugares.
