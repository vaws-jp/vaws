V ?= v
BIN ?= build/vaws

.PHONY: build test fmt

build:
	mkdir -p build
	$(V) -o $(BIN) cmd

test:
	@$(V) test -h >/dev/null 2>&1 || true
	$(V) -path "$(CURDIR)\\|@vlib\\|@vmodules" test test/unit test/integration

fmt:
	$(V) fmt -w cmd internal test
