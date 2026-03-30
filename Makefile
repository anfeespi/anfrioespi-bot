.PHONY: setup dev stop logs shell restart help prod prod-setup prod-stop prod-logs prod-shell prod-restart clean rebuild

.DEFAULT_GOAL := help

help: ## Show this help
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-15s\033[0m %s\n", $$1, $$2}'

# ============================================================================
# Development Environment
# ============================================================================

setup: ## Check for .env, copy from .env.example if missing, build container
	@if [ ! -f .env ]; then \
		echo "Creating .env from .env.example..."; \
		cp .env.example .env; \
		echo "Please edit .env with your credentials before running 'make dev'"; \
		exit 1; \
	fi
	@docker compose --profile dev build

dev: setup ## Start the development environment
	@docker compose --profile dev up -d
	@echo ""
	@echo "Anfrioespi Bot (dev) is running!"
	@echo ""
	@echo "Dashboard: http://localhost:$${OPENCLAW_PORT:-18789}/?token=dev-token-local"
	@echo ""
	@echo "Commands:"
	@echo "  make logs    - View logs"
	@echo "  make shell   - Access container shell"
	@echo "  make stop    - Stop the container"

stop: ## Stop the development environment
	@docker compose --profile dev down

logs: ## Follow dev container logs
	@docker compose --profile dev logs -f

shell: ## Access dev container shell
	@docker compose --profile dev exec openclaw-dev bash

restart: stop dev ## Restart the development environment

clean: ## Remove dev containers, volumes, .env and openclaw.json
	@docker compose --profile dev down -v
	@rm -f .env openclaw.json
	@echo "Cleaned up. Run 'make dev' to start fresh."

rebuild: stop ## Rebuild dev image from scratch and start
	@docker compose --profile dev build --no-cache --pull
	@docker compose --profile dev up -d
	@echo ""
	@echo "Anfrioespi Bot (dev) rebuilt and running!"

# ============================================================================
# Production Environment
# ============================================================================

prod-setup: ## Check for .env.prod, build prod container
	@if [ ! -f .env.prod ]; then \
		echo "Creating .env.prod from .env.example..."; \
		cp .env.example .env.prod; \
		echo "Please edit .env.prod with your production credentials before running 'make prod'"; \
		exit 1; \
	fi
	@docker compose --profile prod --env-file .env.prod build

prod: prod-setup ## Start the production environment
	@docker compose --profile prod --env-file .env.prod up -d
	@echo ""
	@echo "Anfrioespi Bot (prod) is running!"

prod-stop: ## Stop the production environment
	@docker compose --profile prod down

prod-logs: ## Follow prod container logs
	@docker compose --profile prod logs -f

prod-shell: ## Access prod container shell
	@docker compose --profile prod exec openclaw-prod bash

prod-restart: prod-stop prod ## Restart the production environment
