.PHONY: test test-fast lint syntax hardening verify rollback help

help: ## Mostra os alvos
	@grep -E '^[a-zA-Z_-]+:.*?## ' $(MAKEFILE_LIST) | awk 'BEGIN{FS=":.*?## "}{printf "  %-12s %s\n", $$1, $$2}'

test: ## Suíte do hardening (lint + contratos + templates)
	./tests/run.sh

test-fast: ## Suíte do hardening sem lint
	./tests/run.sh --no-lint

lint: ## Lint só dos arquivos do hardening
	yamllint -c .yamllint roles/hardening tests playbooks/hardening.yml playbooks/hardening_verify.yml inventory/group_vars/all/hardening.yml
	ansible-lint roles/hardening tests playbooks/hardening.yml playbooks/hardening_verify.yml

syntax: ## Checagem de sintaxe dos playbooks de hardening
	ansible-playbook -i tests/inventory.ini playbooks/hardening.yml --syntax-check
	ansible-playbook -i tests/inventory.ini playbooks/hardening_verify.yml --syntax-check

hardening: ## Aplica o hardening no Raspberry Pi
	ansible-playbook playbooks/hardening.yml

verify: ## Confere o estado real do Raspberry Pi
	ansible-playbook playbooks/hardening_verify.yml

rollback: ## Desfaz o SSH/OTP e o hardening do sistema
	ansible-playbook playbooks/rollback.yml
