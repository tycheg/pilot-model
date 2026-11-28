# The model is checked with the released framework tools: reasonr (the
# compiler) and reasonrd (the standard engine) from PATH; make tools
# installs them into $(go env GOPATH)/bin.
REASONR ?= v0.2.0

.PHONY: check modules tools

check: modules
	reasonr fmt --check src
	reasonr check
	reasonrd test src

# The modules of reasonr.yaml (auth) into the module cache.
modules:
	reasonr mod download

tools:
	go install github.com/tycheg/reasonr-compiler/cmd/reasonr@$(REASONR)
	go install github.com/tycheg/reasonr-dist/cmd/reasonrd@$(REASONR)
