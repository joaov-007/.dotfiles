#!/usr/bin/env bash
# Suíte do perfil de hardening: lint, specs, contrato e renderização.
#
#   ./tests/run.sh             # tudo
#   ./tests/run.sh --no-lint    # pula yamllint/ansible-lint
#
# Não precisa de Raspberry Pi: nada aqui toca no sistema alvo.
set -uo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."

# Isola os testes do ansible.cfg do projeto (inventário, vault etc.).
export ANSIBLE_CONFIG="$PWD/tests/ansible.cfg"

run_lint=1
[[ "${1:-}" == "--no-lint" ]] && run_lint=0

if [[ -t 1 ]]; then
	bold=$'\e[1m' cyan=$'\e[36m' green=$'\e[32m' red=$'\e[31m' reset=$'\e[0m'
else
	bold='' cyan='' green='' red='' reset=''
fi

failures=0
passed=0
log="$(mktemp -t pi-hardening-tests.XXXXXX.log)"

step() { printf '\n%s▶ %s%s\n' "$cyan" "$*" "$reset"; }
ok() {
	passed=$((passed + 1))
	printf '  %s✔%s %s\n' "$green" "$reset" "$*"
}
bad() {
	failures=$((failures + 1))
	printf '  %s✘%s %s\n' "$red" "$reset" "$*"
	sed 's/^/      /' "$log" | tail -n 40
}

run() {
	local label=$1
	shift
	printf '  … %s\r' "$label"
	if "$@" >"$log" 2>&1; then
		ok "$label"
	else
		bad "$label"
	fi
}

playbook() {
	local file=$1
	shift
	ansible-playbook -i tests/inventory.ini "$file" "$@"
}

printf '%sHardening · suíte de testes%s\n' "$bold" "$reset"

hardening_paths=(
	roles/hardening
	roles/rollback
	tests
	playbooks/hardening.yml
	playbooks/hardening_verify.yml
	playbooks/rollback.yml
	inventory/group_vars/all/hardening.yml
)

if [[ $run_lint -eq 1 ]]; then
	step "Lint"
	run "yamllint" yamllint -c .yamllint "${hardening_paths[@]}"
	run "ansible-lint" ansible-lint "${hardening_paths[@]}"
fi

step "Sintaxe"
run "hardening.yml" ansible-playbook -i tests/inventory.ini playbooks/hardening.yml --syntax-check
run "hardening_verify.yml" ansible-playbook -i tests/inventory.ini playbooks/hardening_verify.yml --syntax-check
run "rollback.yml" ansible-playbook -i tests/inventory.ini playbooks/rollback.yml --syntax-check

step "Contratos"
run "argument specs" playbook tests/test_specs.yml
run "variáveis" playbook tests/test_contract.yml
run "rollback" playbook tests/test_rollback.yml

step "Templates"
run "renderização" playbook tests/test_templates.yml

printf '\n%sResultado:%s %d passaram, %d falharam\n' "$bold" "$reset" "$passed" "$failures"
rm -f "$log"
[[ $failures -eq 0 ]]
