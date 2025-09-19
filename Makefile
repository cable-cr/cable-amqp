.PHONY: help test spec spec-amqp format lint clean ci-validate
.PHONY: lavinmq-start lavinmq-stop lavinmq-check lavinmq-clean lavinmq-logs

# Colors for output
YELLOW := \033[1;33m
GREEN := \033[0;32m
RED := \033[0;31m
NC := \033[0m

# Default target
help: ## Show this help message
	@echo "$(YELLOW)Cable AMQP Makefile$(NC)"
	@echo ""
	@echo "Usage: make [target]"
	@echo ""
	@echo "Targets:"
	@awk 'BEGIN {FS = ":.*?## "} /^[a-zA-Z_-]+:.*?## / {printf "  $(GREEN)%-15s$(NC) %s\n", $$1, $$2}' $(MAKEFILE_LIST)

# Development commands
test: lavinmq-ready spec ## Start LavinMQ and run all specs
spec: ## Run all Crystal specs
	@echo "$(YELLOW)Running Crystal specs...$(NC)"
	crystal spec --verbose

spec-amqp: ## Run AMQP backend specs only
	@echo "$(YELLOW)Running AMQP backend specs...$(NC)"
	crystal spec spec/amqp_backend_spec.cr --verbose

format: ## Format Crystal code
	@echo "$(YELLOW)Formatting Crystal code...$(NC)"
	crystal tool format src/ spec/

lint: ## Run code linting with Ameba
	@echo "$(YELLOW)Running Ameba linter...$(NC)"
	./bin/ameba

clean: lavinmq-clean ## Clean up everything

ci-validate: ## Validate GitHub Actions workflow locally
	@echo "$(YELLOW)Validating GitHub Actions workflow locally...$(NC)"
	./.github/workflows/validate.sh

# LavinMQ management
lavinmq-start: ## Start LavinMQ service
	@echo "$(YELLOW)Starting LavinMQ with Docker Compose...$(NC)"
	docker compose up -d lavinmq

lavinmq-stop: ## Stop LavinMQ service
	@echo "$(YELLOW)Stopping LavinMQ...$(NC)"
	docker compose stop lavinmq

lavinmq-check: ## Check if LavinMQ is ready
	@echo "$(YELLOW)Checking LavinMQ connection...$(NC)"
	@timeout=30; counter=0; \
	while [ $$counter -lt $$timeout ]; do \
		if curl -s -f -u guest:guest http://localhost:16783/api/overview > /dev/null 2>&1; then \
			echo "$(GREEN)✅ LavinMQ is running and accessible$(NC)"; \
			exit 0; \
		fi; \
		printf "."; \
		sleep 1; \
		counter=$$((counter + 1)); \
	done; \
	echo "$(RED)❌ LavinMQ is not accessible after $$timeout seconds$(NC)"; \
	exit 1

lavinmq-ready: lavinmq-start lavinmq-check ## Start LavinMQ and wait until ready

lavinmq-clean: ## Stop and remove LavinMQ containers and volumes
	@echo "$(YELLOW)Cleaning up LavinMQ...$(NC)"
	docker compose down -v
	docker compose rm -f

lavinmq-logs: ## Show LavinMQ logs
	@echo "$(YELLOW)LavinMQ logs:$(NC)"
	docker compose logs -f lavinmq

# Development setup
install: ## Install Crystal dependencies
	@echo "$(YELLOW)Installing Crystal dependencies...$(NC)"
	shards install

build: ## Build the project
	@echo "$(YELLOW)Building project...$(NC)"
	crystal build src/cable-amqp.cr --no-codegen

# Docker shortcuts
up: lavinmq-start ## Alias for lavinmq-start
down: lavinmq-stop ## Alias for lavinmq-stop
logs: lavinmq-logs ## Alias for lavinmq-logs