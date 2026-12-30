.DEFAULT_GOAL := help

PODMAN             ?= podman
GO_IMAGE           ?= docker.io/library/golang:latest
MARKSCRIBE_VERSION ?= v0.6.0

.PHONY: readme
readme: README.md.tmpl contributions.py ## Generate README.md with Markscribe in rootless Podman
	@test "$$($(PODMAN) info --format '{{.Host.Security.Rootless}}')" = true || { \
		echo "Rootless Podman is required." >&2; exit 1; \
	}
	@set -eu; \
	tmp=$$(mktemp ./README.md.XXXXXX); \
	trap 'rm -f "$$tmp"' EXIT; \
	$(PODMAN) run --pull=newer --rm -i --cap-drop=all --security-opt=no-new-privileges \
		--volume "$(CURDIR)/contributions.py:/tmp/contributions.py:ro" \
		--workdir /tmp "$(GO_IMAGE)" sh -ec '\
			cat > README.md.tmpl; \
			go run github.com/muesli/markscribe@$(MARKSCRIBE_VERSION) -write README.md README.md.tmpl >&2; \
			python3 contributions.py < README.md' < "$<" > "$$tmp"; \
	test -s "$$tmp" || { echo "Generated README is empty." >&2; exit 1; }; \
	chmod 0644 "$$tmp"; \
	mv -fT "$$tmp" README.md

.PHONY: help
help: ## Display this help screen
	@grep -E '^[a-zA-Z0-9_-]+:.*##[[:space:]].*$$' $(MAKEFILE_LIST) \
		| awk 'BEGIN {FS = ":.*##[[:space:]]"} {printf "\033[36m%-30s\033[0m %s\n", $$1, $$2}'
