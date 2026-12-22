#!/bin/sh
# test_nt.sh — behavior tests for config/shared/.local/bin/nt (POSIX sh)
# Run from the repository root: sh test/nt/test_nt.sh

set -eu

SCRIPT_DIR=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd -P)
ROOT=$(CDPATH='' cd -- "$SCRIPT_DIR/../.." && pwd -P)
NT="$ROOT/config/shared/.local/bin/nt"
[ -x "$NT" ] || {
	printf 'missing nt: %s\n' "$NT" >&2
	exit 1
}

pass_count=0
fail_count=0
tmp_root=

pass() {
	pass_count=$((pass_count + 1))
	printf 'PASS: %s\n' "$1"
}
fail() {
	fail_count=$((fail_count + 1))
	printf 'FAIL: %s%s\n' "$1" "${2:+ - $2}"
}

cleanup() {
	[ -z "${tmp_root:-}" ] || rm -rf -- "$tmp_root"
}
trap cleanup EXIT INT TERM

assert_eq() {
	if [ "$1" = "$2" ]; then pass "$3"; else fail "$3" "expected [$1], got [$2]"; fi
}

assert_match() {
	if printf '%s\n' "$2" | grep -Eq "$1"; then pass "$3"; else fail "$3" "[$2] !~ /$1/"; fi
}

assert_file() {
	if [ -f "$1" ]; then pass "$2"; else fail "$2" "missing $1"; fi
}

assert_contains() {
	if grep -Fq -- "$2" "$1"; then pass "$3"; else fail "$3" "$1 lacks [$2]"; fi
}

tmp_root=$(mktemp -d "${TMPDIR:-/tmp}/nt-test.XXXXXX")
today=$(date +%F)

# --- fixture: a vault with the settings shape Obsidian writes -----------------
make_vault() {
	dir=$1
	mkdir -p "$dir/.obsidian" "$dir/Meta/Templates" "$dir/00-Inbox"
	printf '%s\n' '{"file-explorer":true,"zk-prefixer":true}' >"$dir/.obsidian/core-plugins.json"
	printf '%s\n' '{"format":"YYYYMMDDHHmm_","folder":"00-Inbox","template":"Meta/Templates/Journal Template.md"}' \
		>"$dir/.obsidian/zk-prefixer.json"
	printf -- '---\ncreated: {{date:YYYY-MM-DD}}\ntags:\n  - note\n---\n\n# {{title}}\n' \
		>"$dir/Meta/Templates/Journal Template.md"
}

# --- 1. create from a nested directory ---------------------------------------
v1="$tmp_root/vault-one"
make_vault "$v1"
mkdir -p "$v1/01-Projects/alpha"
p1=$(cd "$v1/01-Projects/alpha" && "$NT" "Nota sobre Engenharia de Software")
assert_file "$p1" "create: file exists"
assert_eq "$v1/00-Inbox" "$(dirname "$p1")" "create: uses configured folder"
assert_match '^[0-9]{12}_nota-sobre-engenharia-de-software\.md$' "$(basename "$p1")" \
	"create: format prefix + slug"
assert_contains "$p1" "created: $today" "create: template date expanded"
assert_contains "$p1" "# $(basename "$p1" .md)" "create: template title expanded"
assert_eq "1" "$(cd "$v1/01-Projects/alpha" && "$NT" path "Second" | wc -l | tr -d ' ')" \
	"path: one line of output"

# --- 2. missing folder key is created in the settings ------------------------
v2="$tmp_root/vault-two"
mkdir -p "$v2/.obsidian"
printf '%s\n' '{"format":"YYYYMMDDHHmm"}' >"$v2/.obsidian/zk-prefixer.json"
p2=$(cd "$v2" && NT_FOLDER="Inbox" "$NT" "First Note")
assert_file "$p2" "init: note exists"
assert_eq "$v2/Inbox" "$(dirname "$p2")" "init: NT_FOLDER used"
assert_contains "$v2/.obsidian/zk-prefixer.json" '"folder": "Inbox"' "init: folder written to JSON"
assert_contains "$v2/.obsidian/zk-prefixer.json" '"format": "YYYYMMDDHHmm"' "init: format preserved"
assert_eq "Inbox" "$(cd "$v2" && "$NT" folder | sed "s|$v2/||")" "folder: resolves written value"

# --- 3. no settings file at all ----------------------------------------------
v3="$tmp_root/vault-three"
mkdir -p "$v3/.obsidian"
p3=$(cd "$v3" && "$NT" "Fresh")
assert_file "$p3" "bootstrap: note exists"
assert_contains "$v3/.obsidian/zk-prefixer.json" '"folder": "Unique notes"' "bootstrap: default folder"
assert_eq "$v3/Unique notes" "$(dirname "$p3")" "bootstrap: default folder on disk"

# --- 4. explicit empty folder means the vault root, not a rewrite ------------
v4="$tmp_root/vault-four"
mkdir -p "$v4/.obsidian"
printf '%s\n' '{"format":"YYYYMMDDHHmm","folder":""}' >"$v4/.obsidian/zk-prefixer.json"
p4=$(cd "$v4" && "$NT" "Root Note")
assert_eq "$v4" "$(dirname "$p4")" "root folder: note at vault root"
assert_contains "$v4/.obsidian/zk-prefixer.json" '"folder":""' "root folder: setting untouched"

# --- 5. same title twice gets a suffix ---------------------------------------
v5="$tmp_root/vault-five"
make_vault "$v5"
a=$(cd "$v5" && "$NT" "Same")
b=$(cd "$v5" && "$NT" "Same")
assert_match '^[0-9]{12}_same\.md$' "$(basename "$a")" "collision: first name"
assert_match '^[0-9]{12}_same-2\.md$' "$(basename "$b")" "collision: -2 suffix"
c=$(cd "$v5" && "$NT" "Same")
case "$c" in *-3.md) pass "collision: -3 suffix" ;; *) fail "collision: -3 suffix" "$c" ;; esac

# --- 6. empty title trims the separator --------------------------------------
v6="$tmp_root/vault-six"
make_vault "$v6"
p6=$(cd "$v6" && "$NT" "")
assert_match '^[0-9]{12}\.md$' "$(basename "$p6")" "empty title: no dangling separator"

# --- 7. ls lists relative paths ----------------------------------------------
v7="$tmp_root/vault-seven"
make_vault "$v7"
(cd "$v7" && "$NT" "Listed") >/dev/null
out7=$(cd "$v7" && "$NT" ls)
assert_match '^00-Inbox/[0-9]{12}_listed\.md$' "$out7" "ls: vault-relative path"

# --- 8. OBSIDIAN_VAULT works outside a vault ---------------------------------
v8="$tmp_root/vault-eight"
make_vault "$v8"
p8=$(cd "$tmp_root" && OBSIDIAN_VAULT="$v8" "$NT" "Override")
assert_eq "$v8/00-Inbox" "$(dirname "$p8")" "override: vault from env"

# --- 9. no vault and unsafe folder fail cleanly ------------------------------
empty="$tmp_root/not-a-vault"
mkdir -p "$empty"
if (cd "$empty" && "$NT" "x") >/dev/null 2>"$tmp_root/err9"; then
	fail "no vault: should fail"
else
	assert_contains "$tmp_root/err9" "no Obsidian vault" "no vault: clear message"
fi

v10="$tmp_root/vault-ten"
mkdir -p "$v10/.obsidian"
printf '%s\n' '{"folder":"../escape"}' >"$v10/.obsidian/zk-prefixer.json"
if (cd "$v10" && "$NT" "x") >/dev/null 2>"$tmp_root/err10"; then
	fail "unsafe folder: should fail"
else
	assert_contains "$tmp_root/err10" "unsafe folder" "unsafe folder: refused"
fi

# --- 10. custom format is honored --------------------------------------------
v11="$tmp_root/vault-eleven"
mkdir -p "$v11/.obsidian" "$v11/Notes"
printf '%s\n' '{"folder":"Notes","format":"YYYY-MM-DD"}' >"$v11/.obsidian/zk-prefixer.json"
p11=$(cd "$v11" && "$NT" "Custom Format")
assert_match "^$(date +%Y-%m-%d)_custom-format\\.md$" "$(basename "$p11")" "format: custom moment format"

# --- 11. __grep helper backs the live fzf search -----------------------------
v12="$tmp_root/vault-twelve"
make_vault "$v12"
printf 'alpha\nBeta NEEDLE here\ngamma\n' >"$v12/00-Inbox/a.md"
printf 'nothing\n' >"$v12/00-Inbox/b.md"
printf 'a.b\naxb\n' >"$v12/00-Inbox/c.md"
mkdir -p "$v12/00-Inbox/.hidden"
printf 'needle\n' >"$v12/00-Inbox/.hidden/h.md"
tab=$(printf '\t')

g12=$(cd "$v12/00-Inbox" && "$NT" __grep needle)
assert_eq "1" "$(printf '%s\n' "$g12" | wc -l | tr -d ' ')" "grep: one matching line"
assert_eq "./a.md${tab}2${tab}Beta NEEDLE here" "$g12" "grep: file, line and text"
assert_eq "./a.md${tab}2" "$(printf '%s\n' "$g12" | cut -f1,2)" "grep: tab-delimited fields"

g13=$(cd "$v12/00-Inbox" && "$NT" __grep 'a.b')
assert_eq "./c.md${tab}1${tab}a.b" "$g13" "grep: query is a literal string"

g14=$(cd "$v12/00-Inbox" && "$NT" __grep "")
assert_eq "./a.md${tab}1${tab}
./b.md${tab}1${tab}
./c.md${tab}1${tab}" "$g14" "grep: empty query lists notes only"

nobin="$tmp_root/no-rg-bin"
mkdir -p "$nobin"
for c in dirname basename sed head awk sort cat; do
	ln -s "$(command -v "$c")" "$nobin/$c"
done
if (cd "$v12/00-Inbox" && PATH="$nobin" /bin/sh "$NT" __grep x) >/dev/null 2>"$tmp_root/err-grep"; then
	fail "grep: missing rg should fail"
else
	assert_contains "$tmp_root/err-grep" "rg not found" "grep: missing rg message"
fi

# --- 12. live grep picker cancel and selection --------------------------------
fzf_stub="$tmp_root/fzf-stub"
mkdir -p "$fzf_stub"
cat >"$fzf_stub/fzf" <<'EOF'
#!/bin/sh
printf '%s\n' "$@" >"$FZF_ARGS"
[ "${FZF_RC:-0}" = 0 ] || exit "$FZF_RC"
printf './a.md\t2\tBeta NEEDLE here\n'
EOF
chmod +x "$fzf_stub/fzf"

if (cd "$v12/00-Inbox" && FZF_ARGS="$tmp_root/fzf-args" FZF_RC=130 \
	PATH="$fzf_stub:$PATH" "$NT" grep needle) >/dev/null 2>"$tmp_root/err-grep-cancel"; then
	pass "grep: cancel exits 0"
else
	fail "grep: cancel exits 0" "rc=$?"
fi
assert_contains "$tmp_root/fzf-args" "--disabled" "grep: fzf --disabled passed"

selected=$(cd "$v12/00-Inbox" && FZF_ARGS="$tmp_root/fzf-args" FZF_RC=0 \
	PATH="$fzf_stub:$PATH" "$NT" grep needle)
assert_eq "$v12/00-Inbox/./a.md:2" "$selected" "grep: selected line opens cleanly"

printf '\n%d passed, %d failed\n' "$pass_count" "$fail_count"
[ "$fail_count" -eq 0 ]
