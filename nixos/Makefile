# Daily commands for the bacon host. No passwords here: sudo/doas and
# Bitwarden prompt you themselves (pinentry / terminal).
#
#   make help        list targets
#   make rotate      after changing a key in Bitwarden: sync + restart + check

HOST    ?= bacon
FLAKE   ?= $(CURDIR)

.DEFAULT_GOAL := help
.PHONY: help rebuild check sync restart status health logs lock rotate

help: ## show this list
	@grep -E '^[a-z]+:.*## ' $(MAKEFILE_LIST) | awk -F':.*## ' '{printf "  %-10s %s\n", $$1, $$2}'

rebuild: ## apply the NixOS config (sudo prompt)
	sudo nixos-rebuild switch --flake '$(FLAKE)#$(HOST)'

check: ## evaluate the flake without building (fast sanity check)
	nix flake check --no-build '$(FLAKE)'

sync: ## copy Bitwarden items into encrypted /var/lib/credentials (rbw prompt)
	credentials-sync

restart: ## restart LiteLLM so it loads the new credentials (sudo prompt)
	sudo systemctl restart litellm

status: ## show LiteLLM service state
	systemctl status litellm --no-pager

health: ## check Ollama and LiteLLM are answering
	litellm-health-check

logs: ## last 100 LiteLLM log lines
	journalctl -u litellm -n 100 --no-pager

lock: ## lock the Bitwarden vault cache
	rbw lock

rotate: sync restart health lock ## full flow after changing a key in Bitwarden
