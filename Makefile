V ?= v
BIN ?= build/vaws

.PHONY: build test fmt

build:
	mkdir -p build
	$(V) -o $(BIN) cmd

test:
	$(V) -path "$(CURDIR)\\|@vlib\\|@vmodules" test test/unit test/integration

fmt:
	$(V) fmt -w cmd internal test
