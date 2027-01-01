# The one interface for humans, agents and CI. `make help` lists it.
# Every target an agent needs is also in project.yaml (commands), and CI
# runs these same targets, so "passes locally" and "passes in CI" agree.

COBC     ?= cobc
COBFLAGS ?= -Wall -Werror
PYTHON   ?= python3
# GnuCOBOL's default C flags repeat -D_FORTIFY_SOURCE and gcc warns about it.
export COB_CFLAGS ?= -pipe
override COB_CFLAGS := $(COB_CFLAGS) -std=gnu17
export COB_CFLAGS

BIN      := build/cobinstrument
APP_SRC  := src/app/COBINSTRUMENT.cbl
LIB_SRC  := $(wildcard src/lib/*.cbl)
COPYBOOK := $(wildcard src/copy/*.cpy)

.DEFAULT_GOAL := help
.PHONY: help setup build test test-fast unit property golden lint format \
        format-check check-architecture check-project check-specs \
        check-standard check-workflows check-tools docs mutation coverage \
        validate eval-list eval-selfcheck report clean update-cutlass \
        sync-agents

help: ## list the targets
	@grep -hE '^[a-z-]+( [a-z-]+)*:.*## ' $(MAKEFILE_LIST) | \
	  awk -F':.*## ' '{printf "  make %-22s %s\n", $$1, $$2}'

setup: ## check the toolchain, install what's missing (idempotent)
	@scripts/setup.sh

build: $(BIN) ## compile build/cobinstrument

FRONT = build/rust/release/libcifront.a
STATIC = -K CIREAD -K CIWRITE -K CIPARSE -K CICHECK

$(FRONT): adapters/front/src/lib.rs adapters/front/Cargo.toml adapters/front/Cargo.lock third_party/cobotel/OTELREC.cpy
	cargo build --lib --manifest-path adapters/front/Cargo.toml --locked --release --target-dir build/rust

build/os.o: adapters/front/os.c
	@mkdir -p build
	$(CC) -Wall -Werror -O2 -c $< -o $@

$(BIN): $(APP_SRC) $(LIB_SRC) $(COPYBOOK) $(FRONT) build/os.o
	$(COBC) -x $(COBFLAGS) $(STATIC) -I src/copy -o $@ $(APP_SRC) $(LIB_SRC) build/os.o $(FRONT) -ldl -lpthread -lm

test: ## every test suite: unit, property, golden
	@scripts/test.sh

test-fast: unit ## pure planner suites for each isolated mutation
	@scripts/test.sh planner

unit property golden: ## one suite
	@scripts/test.sh $@

lint: ## COBOL lint (layout, style, cobc -Werror) and the repo checks
	@scripts/lint.sh

format: ## rewrite sources into the house format
	@$(PYTHON) tools/cobol_fmt.py

format-check: ## fail if make format would change anything
	@$(PYTHON) tools/cobol_fmt.py --check

check-project: ## project.yaml matches its schema and the tree
	@$(PYTHON) tools/project.py

check-architecture: build ## the COPY/CALL graph obeys project.yaml
	@mkdir -p build
	@$(PYTHON) tools/check_architecture.py --binary $(BIN) --json build/architecture.json

check-specs: ## every spec test case has a test
	@$(PYTHON) tools/check_specs.py

check-standard: ## the repo meets STANDARD.md (standard.yaml)
	@$(PYTHON) tools/check_standard.py

check-workflows: ## actions pinned to SHAs, least-privilege permissions
	@$(PYTHON) tools/check_workflows.py

check-tools: ## the checks' own tests
	@$(PYTHON) -m unittest discover -s tools/tests -t . -q

docs: ## regenerate generated docs (docs/architecture.mmd)
	@$(PYTHON) tools/check_architecture.py --write-docs

sync-agents: ## regenerate .claude/skills and .claude/agents from their sources
	@$(PYTHON) tools/sync_agents.py

mutation: ## mutation testing of src/lib; fails under quality.mutation.min_score
	@$(PYTHON) tools/mutate.py

coverage: ## line coverage with cobcov (needs Rust and cobol2rust; CI has them)
	@scripts/coverage.sh

validate: ## every required check, in CI's order; run before every PR
	@scripts/validate.sh

eval-list: ## the agent evaluation tasks
	@$(PYTHON) tools/eval.py list

eval-selfcheck: ## each eval fails before its fix and passes after it
	@$(PYTHON) tools/eval.py selfcheck

report: ## write an agent run report: make report AGENT=... MODEL=... TASK=...
	@$(PYTHON) tools/agent_report.py write

update-cutlass: ## re-vendor cutlass at its newest commit
	@scripts/update-cutlass.sh

clean: ## remove build output
	rm -rf build

.PHONY: fault-tests
fault-tests: build
	@mkdir -p build/bin
	$(CC) -Wall -Werror -O2 -c tests/integration/stub.c -o build/bin/stub.o
	$(CC) -Wall -Werror -O2 -c tests/integration/faults.c -o build/bin/faults.o
	$(COBC) -x $(COBFLAGS) $(STATIC) -debug -I src/copy -o build/bin/faults \
		$(APP_SRC) $(LIB_SRC) build/os.o build/bin/faults.o $(FRONT) -ldl -lpthread -lm \
		-Q '-Wl,--wrap=ci_events,--wrap=close'

.PHONY: sdk
sdk: ## fetch and build the pinned output SDK for differential tests
	@scripts/sdk.sh

.PHONY: site site-check site-capture ranges
ranges: build sdk
	cargo build --manifest-path adapters/front/Cargo.toml --locked --release --bin ranges --target-dir build/rust

site-capture: ranges ## refresh measured synthetic fixtures after reviewing producers
	$(PYTHON) scripts/fixtures.py --capture

site: ## package reviewed public assets
	$(PYTHON) scripts/package_site.py

site-check: site ranges ## replay fixtures and compare cobgl with GnuCOBOL
	$(PYTHON) scripts/fixtures.py
	node tests/browser/verify.mjs
