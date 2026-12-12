V ?= v
BIN ?= build/vaws
V_MIN_VERSION ?= 0.5.3

.PHONY: check-v build test fmt

check-v:
	@$(V) version | awk -v minimum="$(V_MIN_VERSION)" 'NR == 1 { split($$2, actual, "[.]"); split(minimum, required, "[.]"); for (i = 1; i <= 3; i++) { if ((actual[i] + 0) > (required[i] + 0)) { ok = 1; break } if ((actual[i] + 0) < (required[i] + 0)) { ok = 0; break } } if (i > 3) ok = 1; found = $$2 } END { if (!ok) { printf "V %s or later is required; found %s\n", minimum, found > "/dev/stderr"; exit 1 } }'

build: check-v
	mkdir -p build
	$(V) -o $(BIN) cmd

test: check-v
	$(V) test test/unit test/integration

fmt: check-v
	$(V) fmt -w cmd internal test
