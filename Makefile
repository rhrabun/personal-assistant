# Run `make` to see commands

.PHONY: help up down restart stop start status logs hermes-setup hermes hermes-shell hermes-logs hermes-webapp-status executor-logs backup-snapshots backup-check backup-stats backup-now backup-log
.DEFAULT_GOAL := help

COMPOSE := docker compose

help: ## Show help message
	@awk 'BEGIN {FS = ":.*##"; printf "\nUsage:\n  make\033[0m\n"} /^[$$()% a-zA-Z_-]+:.*?##/ { printf "  \033[36m%-15s\033[0m %s\n", $$1, $$2 } /^##@/ { printf "\n\033[1m%s\033[0m\n", substr($$0, 5) } ' $(MAKEFILE_LIST)

##@ Stack
up: ## Start stack (pull + up)
	$(COMPOSE) pull
	$(COMPOSE) up -d
down: ## Stop and remove containers (data kept)
	$(COMPOSE) down
restart: ## Restart whole stack
	$(COMPOSE) restart
stop: ## Stop containers (keep them)
	$(COMPOSE) stop
start: ## Start containers (no pull)
	$(COMPOSE) start
status: ## Container status
	$(COMPOSE) ps
logs: ## Follow all logs
	$(COMPOSE) logs -f --tail 100

##@ Hermes
hermes: ## Run any hermes command: make hermes cmd="vault add --kind login"
	$(COMPOSE) exec -it hermes hermes $(cmd)
hermes-setup: ## Configure hermes agent
	$(COMPOSE) exec -it hermes hermes setup
hermes-shell: ## Shell into hermes container
	$(COMPOSE) exec -it hermes bash
hermes-logs: ## Follow hermes logs
	$(COMPOSE) logs -f --tail 100 hermes
hermes-webapp-status: ## Show hermes webapp listener status
	$(COMPOSE) exec -T hermes hermes webapp --status

##@ Executor
executor-logs: ## Follow executor logs
	$(COMPOSE) logs -f --tail 100 executor

##@ Backup
backup-snapshots: ## List restic snapshots
	set -a; . ~/.config/restic/env; set +a; restic snapshots
backup-check: ## Verify restic repo integrity
	set -a; . ~/.config/restic/env; set +a; restic check
backup-stats: ## Restic repo stats
	set -a; . ~/.config/restic/env; set +a; restic stats --mode raw-data
backup-now: ## Run backup script now
	bash ~/.local/bin/vps-backup.sh
backup-log: ## Tail backup log
	tail -n 50 ~/.config/restic/vps-backup.log
