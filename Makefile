# The model is checked with the released framework tools: reasonr (the
# compiler) and reasonrd (the standard engine) from PATH; make tools
# installs them into $(go env GOPATH)/bin.
# reasonr from reasonr-compiler at COMPILER, reasonrd from reasonr-dist at REASONR.
COMPILER ?= v0.4.0
REASONR ?= v0.4.0

.PHONY: check modules tools

check: modules
	reasonr fmt --check src
	reasonr check
	reasonrd test src

# The modules of reasonr.yaml (auth) into the module cache.
modules:
	reasonr mod download

tools:
	go install github.com/tycheg/reasonr-compiler/cmd/reasonr@$(COMPILER)
	go install github.com/tycheg/reasonr-dist/cmd/reasonrd@$(REASONR)
