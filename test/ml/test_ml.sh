#!/bin/sh
# test_ml.sh — behavior tests for config/shared/.local/bin/ml (POSIX sh)
# Run from the repository root: sh test/ml/test_ml.sh

set -eu

SCRIPT_DIR=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd -P)
ROOT=$(CDPATH='' cd -- "$SCRIPT_DIR/../.." && pwd -P)
ML="$ROOT/config/shared/.local/bin/ml"
[ -x "$ML" ] || {
	printf 'missing ml: %s\n' "$ML" >&2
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

tmp_root=$(mktemp -d "${TMPDIR:-/tmp}/ml-test.XXXXXX")

make_vault() {
	dir=$1
	mkdir -p "$dir/.obsidian/plugins/periodic-notes" "$dir/Daily" "$dir/Meta/Templates"
	printf '%s\n' '{"folder":"Daily","template":"Meta/Templates/Daily Note Template.md","format":"YYYY-MM-DD"}' \
		>"$dir/.obsidian/daily-notes.json"
	printf '%s\n' '{"folder":"Meta/Templates"}' >"$dir/.obsidian/templates.json"
	printf '%s\n' '{"daily":{"enabled":true,"folder":"Daily","format":"YYYY-MM-DD","template":"Meta/Templates/Daily Note Template.md"},"monthly":{"enabled":true,"folder":"Daily","format":"YYYY-MM","template":"Meta/Templates/Monthly Note Template.md"}}' \
		>"$dir/.obsidian/plugins/periodic-notes/data.json"
	printf -- '---\ncreated: {{date:YYYY-MM-DD}}\ntags:\n  - daily\n---\n' \
		>"$dir/Meta/Templates/Daily Note Template.md"
	printf -- '---\naliases:\n  - "{{date:MMMM YYYY}}"\ntags:\n  - monthly\n---\n![[Monthly Nav.base]]\n# {{title}}\n' \
		>"$dir/Meta/Templates/Monthly Note Template.md"
}

# --- 1. path creates the monthly note from the configured template ----------
v1="$tmp_root/vault-one"
make_vault "$v1"
p1=$(OBSIDIAN_VAULT="$v1" "$ML" path 2026-01)
assert_file "$p1" "path: note created"
assert_eq "$v1/Daily/2026-01.md" "$p1" "path: configured folder and format"
assert_contains "$p1" '  - "January 2026"' "path: template month expanded from target month"
assert_contains "$p1" "# 2026-01" "path: template title expanded"

# --- 2. bare month creates and prints the path -------------------------------
v2="$tmp_root/vault-two"
make_vault "$v2"
p2=$(OBSIDIAN_VAULT="$v2" "$ML" 2026-02)
assert_file "$p2" "create: note exists"
assert_eq "$v2/Daily/2026-02.md" "$p2" "create: default format YYYY-MM"
assert_contains "$p2" '  - "February 2026"' "create: February template expansion"

# --- 3. full date maps to its month, existing notes are not overwritten ------
p3=$(OBSIDIAN_VAULT="$v1" "$ML" path 2026-03-15)
assert_eq "$v1/Daily/2026-03.md" "$p3" "path: YYYY-MM-DD maps to month"
printf 'keep me\n' >"$p3"
p3b=$(OBSIDIAN_VAULT="$v1" "$ML" path 2026-03)
assert_eq "$v1/Daily/2026-03.md" "$p3b" "path: existing note path returned"
assert_eq "keep me" "$(cat "$p3")" "path: existing note untouched"

# --- 4. fallback to daily folder + Templates plugin when periodic-notes is absent
v4="$tmp_root/vault-four"
mkdir -p "$v4/.obsidian" "$v4/Daily" "$v4/Meta/Templates"
printf '%s\n' '{"folder":"Daily"}' >"$v4/.obsidian/daily-notes.json"
printf '%s\n' '{"folder":"Meta/Templates"}' >"$v4/.obsidian/templates.json"
printf -- 'month: {{date:MMMM YYYY}}\n' >"$v4/Meta/Templates/Monthly Note Template.md"
p4=$(OBSIDIAN_VAULT="$v4" "$ML" path 2026-05)
assert_eq "$v4/Daily/2026-05.md" "$p4" "fallback: daily folder used"
assert_eq "month: May 2026" "$(cat "$p4")" "fallback: monthly template expanded"

# --- 5. custom periodic-notes folder, format and template --------------------
v5="$tmp_root/vault-five"
make_vault "$v5"
printf 'custom {{date:YYYY}} {{date:MMMM}}\n' >"$v5/Meta/Templates/Custom Monthly.md"
printf '%s\n' '{"monthly":{"folder":"Monthly","format":"YYYY-MM_MMMM","template":"Meta/Templates/Custom Monthly.md"}}' \
	>"$v5/.obsidian/plugins/periodic-notes/data.json"
p5=$(OBSIDIAN_VAULT="$v5" "$ML" path 2026-04)
assert_eq "$v5/Monthly/2026-04_April.md" "$p5" "custom: folder and moment format honored"
assert_eq "custom 2026 April" "$(cat "$p5")" "custom: custom template expanded"

# --- 6. explicit empty folder means vault root, not the daily folder ---------
v6="$tmp_root/vault-six"
make_vault "$v6"
printf '%s\n' '{"monthly":{"folder":"","format":"YYYY-MM","template":"Meta/Templates/Monthly Note Template.md"}}' \
	>"$v6/.obsidian/plugins/periodic-notes/data.json"
p6=$(OBSIDIAN_VAULT="$v6" "$ML" path 2026-06)
assert_eq "$v6/2026-06.md" "$p6" "root folder: periodic-notes empty folder"

# --- 7. fresh vault without settings uses defaults ---------------------------
v7="$tmp_root/vault-seven"
mkdir -p "$v7/.obsidian"
p7=$(OBSIDIAN_VAULT="$v7" "$ML" path 2026-07)
assert_eq "$v7/2026-07.md" "$p7" "fresh: default root and YYYY-MM"
assert_file "$p7" "fresh: note exists"
assert_contains "$p7" "  - monthly" "fresh: fallback frontmatter tag"
assert_contains "$p7" "created: 2026-07" "fresh: fallback created month"

# --- 8. invalid months fail without creating anything ------------------------
v8="$tmp_root/vault-eight"
make_vault "$v8"
for bad in 2026-13 2026-00 2026-1 26-01 foo ../escape; do
	if (cd "$tmp_root" && OBSIDIAN_VAULT="$v8" "$ML" path "$bad") \
		>/dev/null 2>"$tmp_root/err8"; then
		fail "invalid month: should fail" "$bad"
	else
		assert_contains "$tmp_root/err8" "invalid" "invalid month: $bad refused"
	fi
done
if find "$v8/Daily" -type f -newer "$v8/.obsidian/daily-notes.json" | grep -q .; then
	fail "invalid month: no note written"
else
	pass "invalid month: no note written"
fi

# --- 9. __grep helper backs the live fzf search ------------------------------
v9="$tmp_root/vault-nine"
make_vault "$v9"
printf 'one\nTwo NEEDLE here\nthree\n' >"$v9/Daily/2026-01.md"
printf 'a.b\naxb\n' >"$v9/Daily/2026-02.md"
printf 'plain needle\n' >"$v9/Daily/2026-01-02.md"
printf 'needle elsewhere\n' >"$v9/other.md"
tab=$(printf '\t')

g9=$(cd "$v9/Daily" && OBSIDIAN_VAULT="$v9" "$ML" __grep needle)
assert_eq "1" "$(printf '%s\n' "$g9" | wc -l | tr -d ' ')" "grep: only monthly notes"
assert_eq "./2026-01.md${tab}2${tab}Two NEEDLE here" "$g9" "grep: file, line and text"

g10=$(cd "$v9/Daily" && OBSIDIAN_VAULT="$v9" "$ML" __grep 'a.b')
assert_eq "./2026-02.md${tab}1${tab}a.b" "$g10" "grep: query is a literal string"

g11=$(cd "$v9/Daily" && OBSIDIAN_VAULT="$v9" "$ML" __grep "")
assert_eq "./2026-01.md${tab}1${tab}
./2026-02.md${tab}1${tab}" "$g11" "grep: empty query lists monthly notes only"

g12=$(cd "$v9" && OBSIDIAN_VAULT="$v9" "$ML" __grep "")
case "$g12" in
*2026-01-02.md* | *other.md*) fail "grep: empty query skips non-monthly files" "$g12" ;;
*) pass "grep: empty query skips non-monthly files from vault root" ;;
esac

# --- 10. grep and search require fzf -----------------------------------------
nobin="$tmp_root/no-fzf-bin"
mkdir -p "$nobin"
for c in dirname basename sed head cat awk cut sort find rg; do
	ln -s "$(command -v "$c")" "$nobin/$c"
done
if (cd "$v9/Daily" && OBSIDIAN_VAULT="$v9" PATH="$nobin" /bin/sh "$ML" grep x) \
	>/dev/null 2>"$tmp_root/err-fzf-grep"; then
	fail "grep: missing fzf should fail"
else
	assert_contains "$tmp_root/err-fzf-grep" "fzf not found" "grep: missing fzf message"
fi
if (cd "$v9/Daily" && OBSIDIAN_VAULT="$v9" PATH="$nobin" /bin/sh "$ML" search x) \
	>/dev/null 2>"$tmp_root/err-fzf-search"; then
	fail "search: missing fzf should fail"
else
	assert_contains "$tmp_root/err-fzf-search" "fzf not found" "search: missing fzf message"
fi

# --- 11. grep requires rg -----------------------------------------------------
norg="$tmp_root/no-rg-bin"
mkdir -p "$norg"
for c in dirname basename sed head cat awk sort; do
	ln -s "$(command -v "$c")" "$norg/$c"
done
if (cd "$v9/Daily" && PATH="$norg" /bin/sh "$ML" __grep x) \
	>/dev/null 2>"$tmp_root/err-rg"; then
	fail "grep: missing rg should fail"
else
	assert_contains "$tmp_root/err-rg" "rg not found" "grep: missing rg message"
fi

# --- 12. search lists only monthly notes and opens the pick ------------------
v12="$tmp_root/vault-twelve"
make_vault "$v12"
printf 'january\n' >"$v12/Daily/2026-01.md"
printf 'february\n' >"$v12/Daily/2026-02.md"
printf 'daily\n' >"$v12/Daily/2026-01-05.md"
stub="$tmp_root/fzf-stub"
mkdir -p "$stub"
printf '#!/bin/sh\ncat >/dev/null\nprintf "%%s\\n" "%s/Daily/2026-02.md"\n' "$v12" >"$stub/fzf"
chmod +x "$stub/fzf"
out12=$(cd "$v12/Daily" && OBSIDIAN_VAULT="$v12" PATH="$stub:$PATH" "$ML" search 2026-02)
assert_eq "$v12/Daily/2026-02.md" "$out12" "search: opens selected monthly note"

# --- 12b. live grep picker args, cancel, and selection -----------------------
fzf_stub="$tmp_root/fzf-stub-grep"
mkdir -p "$fzf_stub"
cat >"$fzf_stub/fzf" <<'EOF'
#!/bin/sh
printf '%s\n' "$@" >"$FZF_ARGS"
[ "${FZF_RC:-0}" = 0 ] || exit "$FZF_RC"
printf './2026-02.md\t1\tfebruary\n'
EOF
chmod +x "$fzf_stub/fzf"
if (cd "$v12/Daily" && FZF_ARGS="$tmp_root/fzf-args-ml" FZF_RC=130 \
	OBSIDIAN_VAULT="$v12" PATH="$fzf_stub:$PATH" "$ML" grep x) \
	>/dev/null 2>"$tmp_root/err-grep-cancel"; then
	pass "grep: cancel exits 0"
else
	fail "grep: cancel exits 0" "rc=$?"
fi
assert_contains "$tmp_root/fzf-args-ml" "--disabled" "grep: fzf --disabled passed"
selected12=$(cd "$v12/Daily" && FZF_ARGS="$tmp_root/fzf-args-ml" FZF_RC=0 \
	OBSIDIAN_VAULT="$v12" PATH="$fzf_stub:$PATH" "$ML" grep x)
assert_eq "$v12/Daily/./2026-02.md:1" "$selected12" "grep: selected line opens cleanly"

# --- 12c. custom and nested monthly formats are searchable -------------------
v_custom="$tmp_root/vault-custom-format"
make_vault "$v_custom"
printf '{"monthly":{"folder":"Monthly","format":"YYYY-MM_MMMM","template":"Meta/Templates/Monthly Note Template.md"}}' \
	>"$v_custom/.obsidian/plugins/periodic-notes/data.json"
p_custom=$(OBSIDIAN_VAULT="$v_custom" "$ML" path 2026-04)
printf 'first\nTwo NEEDLE custom\n' >"$p_custom"
printf 'daily note\n' >"$v_custom/Monthly/2026-04-02.md"
g_custom=$(cd "$v_custom/Monthly" && OBSIDIAN_VAULT="$v_custom" "$ML" __grep needle)
assert_eq "./2026-04_April.md${tab}2${tab}Two NEEDLE custom" "$g_custom" \
	"custom format: grep finds formatted note"
g_custom_empty=$(cd "$v_custom/Monthly" && OBSIDIAN_VAULT="$v_custom" "$ML" __grep "")
assert_eq "./2026-04_April.md${tab}1${tab}" "$g_custom_empty" \
	"custom format: empty grep lists formatted note only"

v_nested="$tmp_root/vault-nested-format"
make_vault "$v_nested"
printf '%s\n' '{"monthly":{"folder":"Monthly","format":"YYYY/MM","template":"Meta/Templates/Monthly Note Template.md"}}' \
	>"$v_nested/.obsidian/plugins/periodic-notes/data.json"
p_nested=$(OBSIDIAN_VAULT="$v_nested" "$ML" path 2026-05)
assert_eq "$v_nested/Monthly/2026/05.md" "$p_nested" "nested format: path uses folders"
printf 'first\nTwo NEEDLE nested\n' >"$p_nested"
g_nested=$(cd "$v_nested/Monthly" && OBSIDIAN_VAULT="$v_nested" "$ML" __grep needle)
assert_eq "./2026/05.md${tab}2${tab}Two NEEDLE nested" "$g_nested" \
	"nested format: grep finds nested note"

cat >"$fzf_stub/fzf" <<'EOF'
#!/bin/sh
cat >"$FZF_STDIN"
head -n 1 "$FZF_STDIN"
EOF
chmod +x "$fzf_stub/fzf"
out_nested=$(cd "$v_nested/Monthly" && FZF_STDIN="$tmp_root/fzf-stdin-ml" \
	OBSIDIAN_VAULT="$v_nested" PATH="$fzf_stub:$PATH" "$ML" search x)
assert_eq "$v_nested/Monthly/2026/05.md" "$out_nested" "nested format: search opens nested note"

# --- 12d. missing monthly folder gives a clear error -------------------------
v_missing="$tmp_root/vault-missing-folder"
make_vault "$v_missing"
printf '%s\n' '{"monthly":{"folder":"Missing","format":"YYYY-MM"}}' \
	>"$v_missing/.obsidian/plugins/periodic-notes/data.json"
if (cd "$v_missing" && OBSIDIAN_VAULT="$v_missing" "$ML" grep x) \
	>/dev/null 2>"$tmp_root/err-missing"; then
	fail "missing folder: grep should fail"
else
	assert_contains "$tmp_root/err-missing" "monthly folder not found" "missing folder: clear message"
fi

# --- 12e. EDITOR with flags works in a pty -----------------------------------
if command -v script >/dev/null 2>&1; then
	fake_editor="$tmp_root/fake-editor"
	cat >"$fake_editor" <<'EOF'
#!/bin/sh
printf '%s\n' "$@" >"$EDITOR_ARGS"
EOF
	chmod +x "$fake_editor"
	if EDITOR="$fake_editor --flag" EDITOR_ARGS="$tmp_root/editor-args" \
		OBSIDIAN_VAULT="$v12" script -qec "\"$ML\" 2026-03" /dev/null \
		>"$tmp_root/script-out" 2>&1; then
		pass "editor: EDITOR with flags exits 0"
	else
		fail "editor: EDITOR with flags exits 0" "$(cat "$tmp_root/script-out")"
	fi
	assert_contains "$tmp_root/editor-args" "--flag" "editor: flag passed"
	assert_contains "$tmp_root/editor-args" "$v12/Daily/2026-03.md" "editor: note path passed"
fi

# --- 13. help works without touching the vault -------------------------------
out13=$(OBSIDIAN_VAULT="$tmp_root/does-not-exist" "$ML" help)
assert_match '^ml - monthly-note wrapper' "$out13" "help: usage without a vault"

printf '\n%d passed, %d failed\n' "$pass_count" "$fail_count"
[ "$fail_count" -eq 0 ]
