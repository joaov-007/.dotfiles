#!/bin/sh
# check-litellm.sh — healthy self-test: pi <-> local LiteLLM gateway <-> backends
#
# Verifies, without ever printing secrets:
#   1. required tools (pi, curl, jq, rbw) are present
#   2. pi's models.json declares the litellm provider (baseUrl, key command)
#   3. ollama + litellm systemd units are active
#   4. ollama serves the expected local models
#   5. litellm /health/readiness is healthy and /v1/models rejects anonymous calls
#   6. pi resolves credentials (pi auth check; API key shown by length only)
#   7. every model pi lists under litellm is actually served by the gateway
#   8. end-to-end: pi answers a tiny prompt through the gateway
#
# Usage:
#   scripts/pi/check-litellm.sh [--quick] [--model <id>] [--with-auto]
#                               [--strict] [--timeout <s>] [--e2e-timeout <s>]
#
#   --quick         skip the end-to-end completion probe (fast, offline-ish)
#   --model <id>    gateway model for the e2e probe (default: local-general,
#                   a small Ollama model: fast and spends no cloud quota)
#   --with-auto     also probe litellm/auto (may touch cloud providers/quota)
#   --strict        treat WARNs as failures
#
# Env overrides:
#   PI_MODELS_JSON    path to pi models.json (default: $PI_CODING_AGENT_DIR
#                     or ~/.pi/agent/models.json, then this repo's copy)
#   LITELLM_BASE_URL  gateway base URL (default: providers.litellm.baseUrl
#                     from models.json, else http://127.0.0.1:4000/v1)
#   OLLAMA_BASE_URL   ollama base URL (default: http://127.0.0.1:11434)
#
# Exit code: 0 = HEALTHY, 1 = UNHEALTHY (any FAIL, or any WARN with --strict).
# Requires: pi, curl, jq. rbw is needed only because models.json resolves the
# master key through it (`!rbw get LITELLM_MASTER_KEY`); if your vault is
# locked, unlock it first (rbw unlock) — the prompt text tells you which
# check failed, never the key itself.

set -u
export LC_ALL=C

PROVIDER="litellm"
E2E_MODEL="local-general"
QUICK=0
WITH_AUTO=0
STRICT=0
HTTP_TIMEOUT=10
E2E_TIMEOUT=180

# Keep in sync with loadModels in nixos/modules/services/litellm/default.nix.
OLLAMA_EXPECTED="qwen2.5:1.5b qwen2.5-coder:1.5b qwen3:8b
hf.co/mradermacher/Qwen2.5-3B-Instruct-abliterated-GGUF:Q4_K_M
hf.co/bartowski/Dolphin3.0-Llama3.2-3B-GGUF:Q4_K_M"

while [ $# -gt 0 ]; do
    case "$1" in
        --quick) QUICK=1 ;;
        --with-auto) WITH_AUTO=1 ;;
        --strict) STRICT=1 ;;
        --model)
            [ $# -ge 2 ] || { printf '%s\n' "FAIL: --model needs an argument" >&2; exit 2; }
            E2E_MODEL=$2; shift ;;
        --timeout)
            [ $# -ge 2 ] || { printf '%s\n' "FAIL: --timeout needs an argument" >&2; exit 2; }
            HTTP_TIMEOUT=$2; shift ;;
        --e2e-timeout)
            [ $# -ge 2 ] || { printf '%s\n' "FAIL: --e2e-timeout needs an argument" >&2; exit 2; }
            E2E_TIMEOUT=$2; shift ;;
        -h|--help)
            sed -n '2,30p' "$0" | sed 's/^# \{0,1\}//'
            exit 0 ;;
        *)
            printf 'unknown option: %s (try --help)\n' "$1" >&2
            exit 2 ;;
    esac
    shift
done

pass_count=0
fail_count=0
warn_count=0
skip_count=0

pass() { pass_count=$((pass_count + 1)); printf 'PASS: %s\n' "$1"; }
fail() { fail_count=$((fail_count + 1)); printf 'FAIL: %s%s\n' "$1" "${2:+ - $2}"; }
warn() { warn_count=$((warn_count + 1)); printf 'WARN: %s%s\n' "$1" "${2:+ - $2}"; }
skip() { skip_count=$((skip_count + 1)); printf 'SKIP: %s%s\n' "$1" "${2:+ - $2}"; }

SCRIPT_DIR=$(CDPATH='' cd -P -- "$(dirname -- "$0")" && pwd -P)
REPO_DIR=$(CDPATH='' cd -P -- "$SCRIPT_DIR/../.." && pwd -P)

tmp_root=$(mktemp -d) || { printf '%s\n' "cannot create temp dir" >&2; exit 1; }
# shellcheck disable=SC2329 # cleanup is invoked via the EXIT trap below.
cleanup() { rm -rf -- "$tmp_root"; }
trap cleanup EXIT INT TERM

have() { command -v "$1" >/dev/null 2>&1; }

# run_timeout <seconds> <cmd...> — timeout(1) when available, plain run otherwise.
run_timeout() {
    _secs=$1; shift
    if have timeout; then timeout "$_secs" "$@"; else "$@"; fi
}

# http_get <bodyfile> <url> [extra curl args...] — sets HTTP_CODE (000 on error).
http_get() {
    _out=$1; _url=$2; shift 2
    HTTP_CODE=$(curl -sS --max-time "$HTTP_TIMEOUT" -o "$_out" -w '%{http_code}' "$@" "$_url" 2>/dev/null || true)
    [ -n "$HTTP_CODE" ] || HTTP_CODE=000
}

printf '== pi <-> litellm self-test ==\n'
printf 'provider: %s | e2e model: %s%s\n' "$PROVIDER" "$E2E_MODEL" "$([ "$WITH_AUTO" -eq 1 ] && printf ' (+auto)')"
if have pi; then
    printf 'pi: %s\n' "$(pi --version 2>/dev/null | head -n 1)"
else
    printf 'pi: (not found)\n'
fi

# --- 1. tools ---------------------------------------------------------------
for cmd in pi curl jq rbw; do
    if have "$cmd"; then
        pass "tool present: $cmd"
    elif [ "$cmd" = rbw ]; then
        fail "tool present: $cmd" "models.json resolves the key via rbw; install/unlock it"
    else
        fail "tool present: $cmd"
    fi
done
HAVE_JQ=0; have jq && HAVE_JQ=1
HAVE_PI=0; have pi && HAVE_PI=1

# --- 2. pi models.json --------------------------------------------------------
MODELS_JSON=""
if [ -n "${PI_MODELS_JSON:-}" ]; then
    MODELS_JSON=$PI_MODELS_JSON
elif [ -f "${PI_CODING_AGENT_DIR:-$HOME/.pi/agent}/models.json" ]; then
    MODELS_JSON="${PI_CODING_AGENT_DIR:-$HOME/.pi/agent}/models.json"
elif [ -f "$REPO_DIR/config/shared/.pi/agent/models.json" ]; then
    MODELS_JSON="$REPO_DIR/config/shared/.pi/agent/models.json"
fi

BASE_URL=${LITELLM_BASE_URL:-"http://127.0.0.1:4000/v1"}
FIRST_MODEL=""
if [ -z "$MODELS_JSON" ]; then
    fail "pi models.json found" "looked in ~/.pi/agent and $REPO_DIR/config/shared/.pi/agent"
elif [ ! -r "$MODELS_JSON" ]; then
    fail "pi models.json readable" "$MODELS_JSON"
else
    pass "pi models.json: $MODELS_JSON"
    if [ "$HAVE_JQ" -eq 1 ]; then
        if jq -e . "$MODELS_JSON" >/dev/null 2>&1; then
            pass "models.json is valid JSON"
        else
            fail "models.json is valid JSON"
        fi
        _url=$(jq -r --arg p "$PROVIDER" '.providers[$p].baseUrl // empty' "$MODELS_JSON" 2>/dev/null)
        if [ -n "$_url" ]; then
            pass "providers.$PROVIDER.baseUrl = $_url"
            [ -n "${LITELLM_BASE_URL:-}" ] || BASE_URL=$_url
        else
            fail "providers.$PROVIDER.baseUrl set" "using default $BASE_URL"
        fi
        case "$BASE_URL" in
            *127.0.0.1*|*localhost*) pass "baseUrl is loopback (matches the 127.0.0.1 bind)" ;;
            *) warn "baseUrl is not loopback" "$BASE_URL (gateway binds 127.0.0.1 only)" ;;
        esac
        _keycmd=$(jq -r --arg p "$PROVIDER" '.providers[$p].apiKey // empty' "$MODELS_JSON" 2>/dev/null)
        case "$_keycmd" in
            '!'*rbw*'LITELLM_MASTER_KEY'*) pass "apiKey resolves via rbw (LITELLM_MASTER_KEY), no plaintext secret" ;;
            '!'*) warn "apiKey is a shell command, not the expected rbw lookup" ;;
            '') fail "providers.$PROVIDER.apiKey set" ;;
            *) warn "apiKey looks like a literal value" "make sure no real secret is committed in models.json" ;;
        esac
        FIRST_MODEL=$(jq -r --arg p "$PROVIDER" '.providers[$p].models[0].id // empty' "$MODELS_JSON" 2>/dev/null)
        _nmodels=$(jq -r --arg p "$PROVIDER" '.providers[$p].models | length // 0' "$MODELS_JSON" 2>/dev/null)
        [ -n "$_nmodels" ] && pass "pi declares $_nmodels litellm models"
    else
        skip "models.json content checks" "jq missing"
    fi
fi
# Strip trailing slashes; ORIGIN = base URL without the /v1 suffix.
while [ "${BASE_URL%/}" != "$BASE_URL" ]; do BASE_URL=${BASE_URL%/}; done
ORIGIN=$(printf '%s' "$BASE_URL" | sed 's|/v1$||')
printf 'gateway: %s\n' "$BASE_URL"

# rbw vault entry (presence by name only — never print the value).
if have rbw; then
    if run_timeout 10 rbw list </dev/null 2>/dev/null | grep -qx 'LITELLM_MASTER_KEY'; then
        pass "rbw entry present: LITELLM_MASTER_KEY"
    else
        warn "rbw entry LITELLM_MASTER_KEY not listed" "vault locked or entry missing? try: rbw unlock"
    fi
fi

# --- 3. systemd units ---------------------------------------------------------
if have systemctl; then
    for unit in litellm ollama; do
        _state=$(run_timeout 10 systemctl is-active "$unit" 2>/dev/null || true)
        case "$_state" in
            active) pass "systemd unit active: $unit" ;;
            inactive|failed|deactivating) fail "systemd unit active: $unit" "state=$_state (try: systemctl status $unit)" ;;
            *) skip "systemd unit active: $unit" "could not query (state='${_state:-empty}')" ;;
        esac
    done
else
    skip "systemd units" "systemctl not found"
fi

# --- 4. ollama ----------------------------------------------------------------
OLLAMA_URL=${OLLAMA_BASE_URL:-"http://127.0.0.1:11434"}
http_get "$tmp_root/tags.json" "$OLLAMA_URL/api/tags"
if [ "$HTTP_CODE" = 200 ]; then
    pass "ollama /api/tags reachable ($OLLAMA_URL)"
    if [ "$HAVE_JQ" -eq 1 ]; then
        jq -r '.models[].name // empty' "$tmp_root/tags.json" 2>/dev/null | sort -u > "$tmp_root/ollama-models.txt"
        for m in $OLLAMA_EXPECTED; do
            if grep -Fqx -- "$m" "$tmp_root/ollama-models.txt" 2>/dev/null; then
                pass "ollama model pulled: $m"
            else
                warn "ollama model missing: $m" "local fallbacks need it (ollama pull it)"
            fi
        done
    else
        skip "ollama model inventory" "jq missing"
    fi
else
    fail "ollama /api/tags reachable ($OLLAMA_URL)" "HTTP $HTTP_CODE (try: systemctl status ollama)"
fi

# --- 5. gateway readiness + auth enforcement ----------------------------------
READY_OK=0
http_get "$tmp_root/ready.json" "$ORIGIN/health/readiness"
if [ "$HTTP_CODE" = 200 ] && grep -q '"healthy"' "$tmp_root/ready.json" 2>/dev/null; then
    pass "litellm /health/readiness healthy"
    READY_OK=1
else
    fail "litellm /health/readiness healthy" "HTTP $HTTP_CODE (try: systemctl status litellm; journalctl -u litellm -n 50)"
fi

http_get "$tmp_root/noauth.json" "$BASE_URL/models"
case "$HTTP_CODE" in
    401|403) pass "gateway rejects anonymous /v1/models (HTTP $HTTP_CODE) — master_key enforced" ;;
    200) fail "gateway rejects anonymous /v1/models" "HTTP 200: proxy is OPEN, master_key not protecting it" ;;
    *) warn "anonymous /v1/models returned HTTP $HTTP_CODE" "expected 401/403" ;;
esac

# --- 6. pi credentials ----------------------------------------------------------
AUTH_MODEL=${FIRST_MODEL:-auto}
KEY=""
if [ "$HAVE_PI" -eq 1 ]; then
    _auth_out=$(pi auth check --provider "$PROVIDER" --model "$PROVIDER/$AUTH_MODEL" --json 2>/dev/null || true)
    _status=""
    if [ "$HAVE_JQ" -eq 1 ]; then
        _status=$(printf '%s' "$_auth_out" | jq -r '.status // empty' 2>/dev/null)
    fi
    [ -z "$_status" ] && _status=$(printf '%s' "$_auth_out" | grep -o '"status":"[a-z_]*"' | cut -d'"' -f4)
    case "$_status" in
        ready) pass "pi auth check: $PROVIDER/$AUTH_MODEL ready" ;;
        *) fail "pi auth check: $PROVIDER/$AUTH_MODEL ready" "status='${_status:-unknown}' (is rbw unlocked? does the key resolve?)" ;;
    esac
    KEY=$(pi auth print-api-key --provider "$PROVIDER" 2>/dev/null || true)
    if [ -n "$KEY" ]; then
        pass "pi resolves an API key for $PROVIDER (length ${#KEY})"
        case "$KEY" in
            sk-*) pass "resolved key is an sk-… master key" ;;
            *) warn "resolved key does not start with sk-" "unexpected format for LITELLM_MASTER_KEY" ;;
        esac
    else
        fail "pi resolves an API key for $PROVIDER" "empty — check rbw login/unlock and models.json apiKey command"
    fi
else
    skip "pi auth checks" "pi not found"
fi

# --- 7. gateway model inventory + drift vs pi -----------------------------------
GW_OK=0
if [ -n "$KEY" ]; then
    http_get "$tmp_root/gw-models.json" "$BASE_URL/models" -H "Authorization: Bearer $KEY"
    if [ "$HTTP_CODE" = 200 ]; then
        pass "authenticated GET /v1/models (HTTP 200)"
        GW_OK=1
    else
        fail "authenticated GET /v1/models" "HTTP $HTTP_CODE (key rejected? gateway still starting?)"
    fi
else
    skip "authenticated GET /v1/models" "no key resolved above"
fi

if [ "$GW_OK" -eq 1 ] && [ "$HAVE_JQ" -eq 1 ] && [ -n "$MODELS_JSON" ] && [ -r "$MODELS_JSON" ]; then
    jq -r '.data[].id // empty' "$tmp_root/gw-models.json" 2>/dev/null | sort -u > "$tmp_root/gw-ids.txt"
    jq -r --arg p "$PROVIDER" '.providers[$p].models[].id // empty' "$MODELS_JSON" 2>/dev/null | sort -u > "$tmp_root/pi-ids.txt"
    _missing=$(comm -23 "$tmp_root/pi-ids.txt" "$tmp_root/gw-ids.txt")
    _extra=$(comm -13 "$tmp_root/pi-ids.txt" "$tmp_root/gw-ids.txt")
    if [ -z "$_missing" ]; then
        pass "no drift: every pi litellm model is served by the gateway"
    else
        fail "every pi litellm model is served by the gateway" "missing: $(printf '%s' "$_missing" | tr '\n' ' ')"
    fi
    if [ -n "$_extra" ]; then
        warn "gateway serves models pi does not list (harmless)" "$(printf '%s' "$_extra" | tr '\n' ' ')"
    fi
elif [ "$GW_OK" -eq 1 ]; then
    skip "pi-vs-gateway drift check" "jq or models.json unavailable"
fi

# pi itself registers the provider + e2e model.
if [ "$HAVE_PI" -eq 1 ]; then
    _lm=$(pi --list-models 2>/dev/null || true)
    if printf '%s\n' "$_lm" | awk -v p="$PROVIDER" '$1 == p {found=1} END {exit !found}'; then
        pass "pi --list-models shows provider: $PROVIDER"
    else
        warn "pi --list-models shows provider: $PROVIDER" "not listed (models.json not loaded?)"
    fi
    if printf '%s\n' "$_lm" | awk -v p="$PROVIDER" -v m="$E2E_MODEL" '$1 == p && $2 == m {found=1} END {exit !found}'; then
        pass "pi --list-models shows model: $PROVIDER/$E2E_MODEL"
    else
        fail "pi --list-models shows model: $PROVIDER/$E2E_MODEL"
    fi
fi

# --- 8. end-to-end completion probe ----------------------------------------------
e2e_probe() {
    _model=$1
    _start=$(date +%s)
    _out=$(cd "$tmp_root" && run_timeout "$E2E_TIMEOUT" pi --provider "$PROVIDER" --model "$PROVIDER/$_model" --no-session --no-tools -p 'Reply with exactly: PONG' </dev/null 2>&1)
    _rc=$?
    _dur=$(( $(date +%s) - _start ))
    if [ "$_rc" -eq 0 ] && printf '%s' "$_out" | grep -q 'PONG'; then
        pass "e2e: pi -> litellm -> $_model answered PONG (${_dur}s)"
    else
        fail "e2e: pi -> litellm -> $_model answered PONG (${_dur}s, exit $_rc)" \
             "$(printf '%s\n' "$_out" | tail -n 3 | tr '\n' ' ' | cut -c1-300)"
    fi
}

if [ "$QUICK" -eq 1 ]; then
    skip "e2e completion probe" "--quick given"
elif [ "$READY_OK" -ne 1 ]; then
    skip "e2e completion probe" "gateway not healthy (see readiness check above)"
elif [ "$HAVE_PI" -ne 1 ]; then
    skip "e2e completion probe" "pi not found"
else
    e2e_probe "$E2E_MODEL"
    if [ "$WITH_AUTO" -eq 1 ]; then
        e2e_probe auto
    fi
fi

# --- summary ----------------------------------------------------------------------
printf '\n%d passed, %d failed, %d warnings, %d skipped\n' "$pass_count" "$fail_count" "$warn_count" "$skip_count"
if [ "$fail_count" -gt 0 ]; then
    printf 'UNHEALTHY: pi <-> litellm has %d failure(s)\n' "$fail_count"
    exit 1
fi
if [ "$STRICT" -eq 1 ] && [ "$warn_count" -gt 0 ]; then
    printf 'UNHEALTHY (--strict): %d warning(s) treated as failures\n' "$warn_count"
    exit 1
fi
printf 'HEALTHY: pi <-> litellm OK\n'
exit 0
