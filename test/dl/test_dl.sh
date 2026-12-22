#!/bin/sh
# test_dl.sh — behavior tests for config/shared/.local/bin/dl (POSIX sh)
# Run from the repository root: sh test/dl/test_dl.sh

set -eu

SCRIPT_DIR=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd -P)
ROOT=$(CDPATH='' cd -- "$SCRIPT_DIR/../.." && pwd -P)
DL="$ROOT/config/shared/.local/bin/dl"
[ -x "$DL" ] || {
	printf 'missing dl: %s\n' "$DL" >&2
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

tmp_root=$(mktemp -d "${TMPDIR:-/tmp}/dl-test.XXXXXX")

make_vault() {
	dir=$1
	mkdir -p "$dir/.obsidian" "$dir/Daily"
	printf '%s\n' '{"folder":"Daily","template":"Meta/Daily Template.md","format":"YYYY-MM-DD"}' \
		>"$dir/.obsidian/daily-notes.json"
	mkdir -p "$dir/Meta"
	printf -- '---\ncreated: {{date:YYYY-MM-DD}}\ntags:\n  - daily\n---\n' \
		>"$dir/Meta/Daily Template.md"
}

# --- 1. path creates the daily note from the template ------------------------
v1="$tmp_root/vault-one"
make_vault "$v1"
p1=$(OBSIDIAN_VAULT="$v1" "$DL" path 2026-01-02)
assert_file "$p1" "path: note created"
assert_eq "$v1/Daily/2026-01-02.md" "$p1" "path: configured folder and format"
assert_contains "$p1" "created: 2026-01-02" "path: template date expanded"

# --- 2. __grep helper backs the live fzf search ------------------------------
v2="$tmp_root/vault-two"
make_vault "$v2"
printf 'one\nTwo NEEDLE here\nthree\n' >"$v2/Daily/2026-01-02.md"
printf 'plain needle\n' >"$v2/Daily/other.md"
printf 'needle in wrong folder\n' >"$v2/2026-01-03.md"
tab=$(printf '\t')

g2=$(cd "$v2/Daily" && OBSIDIAN_VAULT="$v2" "$DL" __grep needle)
assert_eq "1" "$(printf '%s\n' "$g2" | wc -l | tr -d ' ')" "grep: only date-named daily notes"
assert_eq "./2026-01-02.md${tab}2${tab}Two NEEDLE here" "$g2" "grep: file, line and text"

g3=$(cd "$v2" && OBSIDIAN_VAULT="$v2" "$DL" __grep "")
case "$g3" in
*other.md*) fail "grep: empty query skips non-daily files" "$g3" ;;
*) pass "grep: empty query skips non-daily files" ;;
esac

g4=$(cd "$v2/Daily" && OBSIDIAN_VAULT="$v2" "$DL" __grep "")
assert_eq "./2026-01-02.md${tab}1${tab}" "$g4" "grep: empty query lists daily notes"

# --- 3. grep requires fzf -----------------------------------------------------
nobin="$tmp_root/no-fzf-bin"
mkdir -p "$nobin"
for c in dirname basename sed head cat; do
	ln -s "$(command -v "$c")" "$nobin/$c"
done
if (cd "$v2/Daily" && OBSIDIAN_VAULT="$v2" PATH="$nobin" /bin/sh "$DL" grep x) \
	>/dev/null 2>"$tmp_root/err-fzf"; then
	fail "grep: missing fzf should fail"
else
	assert_contains "$tmp_root/err-fzf" "fzf not found" "grep: missing fzf message"
fi

# --- 3b. picker cancel and selection ------------------------------------------
fzf_stub="$tmp_root/fzf-stub"
mkdir -p "$fzf_stub"
cat >"$fzf_stub/fzf" <<'EOF'
#!/bin/sh
printf '%s\n' "$@" >"$FZF_ARGS"
[ "${FZF_RC:-0}" = 0 ] || exit "$FZF_RC"
printf './2026-01-02.md\t2\tTwo NEEDLE here\n'
EOF
chmod +x "$fzf_stub/fzf"

if (cd "$v2/Daily" && FZF_ARGS="$tmp_root/fzf-args" FZF_RC=130 \
	OBSIDIAN_VAULT="$v2" PATH="$fzf_stub:$PATH" "$DL" grep needle) \
	>/dev/null 2>"$tmp_root/err-fzf-cancel"; then
	pass "grep: cancel exits 0"
else
	fail "grep: cancel exits 0" "rc=$?"
fi
assert_contains "$tmp_root/fzf-args" "--disabled" "grep: fzf --disabled passed"

selected=$(cd "$v2/Daily" && FZF_ARGS="$tmp_root/fzf-args" FZF_RC=0 \
	OBSIDIAN_VAULT="$v2" PATH="$fzf_stub:$PATH" "$DL" grep needle)
assert_eq "$v2/Daily/./2026-01-02.md:2" "$selected" "grep: selected line opens cleanly"

# --- 4. EDITOR with flags works in a pty -------------------------------------
if command -v script >/dev/null 2>&1; then
	fake_editor="$tmp_root/fake-editor"
	cat >"$fake_editor" <<'EOF'
#!/bin/sh
printf '%s\n' "$@" >"$EDITOR_ARGS"
EOF
	chmod +x "$fake_editor"
	if EDITOR="$fake_editor --flag" EDITOR_ARGS="$tmp_root/editor-args" \
		OBSIDIAN_VAULT="$v1" script -qec "\"$DL\" 2026-01-03" /dev/null \
		>"$tmp_root/script-out" 2>&1; then
		pass "editor: EDITOR with flags exits 0"
	else
		fail "editor: EDITOR with flags exits 0" "$(cat "$tmp_root/script-out")"
	fi
	assert_contains "$tmp_root/editor-args" "--flag" "editor: flag passed"
	assert_contains "$tmp_root/editor-args" "$v1/Daily/2026-01-03.md" "editor: note path passed"
fi

printf '\n%d passed, %d failed\n' "$pass_count" "$fail_count"
[ "$fail_count" -eq 0 ]
