.PHONY: help
help:  ## Show this help (usage: make help)
	@echo "Usage: make [recipe]"
	@echo "Recipes:"
	@awk '/^[a-zA-Z0-9_.-]+:.*?##/ { \
		helpMessage = match($$0, /## (.*)/); \
		if (helpMessage) { \
			recipe = $$1; \
			sub(/:/, "", recipe); \
			printf "  \033[36m%-20s\033[0m %s\n", recipe, substr($$0, RSTART + 3, RLENGTH); \
		} \
	}' $(MAKEFILE_LIST)

.PHONY: devc-up
devc-up:  ## Spin up dev container
	npx @devcontainers/cli up --workspace-folder .

.PHONY: devc-attach
devc-attach:  ## Attach to running dev container
	npx @devcontainers/cli exec --workspace-folder . bash -l

.PHONY: devc-down
devc-down:  ## Kill and remove dev container
	@id=$$(docker ps -q --filter "label=devcontainer.local_folder=$(CURDIR)"); \
	if [ -n "$$id" ]; then \
		docker rm -f $$id; \
	else \
		echo "No running dev container found"; \
	fi

CRAM := cram --shell=/bin/bash

PASSING_TESTS := \
	tests/cram/basic.t \
	tests/cram/exit-codes.t \
	tests/cram/accepting.t \
	tests/cram/no-color.t

PENDING_TESTS := \
	tests/cram/pretty-printer.t \
	tests/cram/exit-codes-v2.t \
	tests/cram/verbose.t \
	tests/cram/color-flags.t \
	tests/cram/interactive.t \
	tests/cram/cli-filters.t

.PHONY: test
test:  ## Run passing (regression) tests
	$(CRAM) $(PASSING_TESTS)

.PHONY: test-pending
test-pending:  ## Run pending (phase 2-4) tests to track progress
	-$(CRAM) $(PENDING_TESTS)

.PHONY: test-all
test-all:  ## Run all tests (passing + pending)
	-$(CRAM) $(PASSING_TESTS) $(PENDING_TESTS)

.PHONY: cram-clean
cram-clean:  ## Clean cram err files
	rm tests/cram/*.err
