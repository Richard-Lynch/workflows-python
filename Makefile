# workflows-python's own targets. Same entrypoint as every repo (D63): `make` lists them. Pure
# config, no devcontainer: the linters are pinned and fetched by uvx, here and in CI alike.
SHELL := /bin/bash
.SHELLFLAGS := -euo pipefail -c
MAKEFLAGS += --no-builtin-rules --no-print-directory
.DEFAULT_GOAL := help
.PHONY: help lint release repo-check repo-apply
# devkit-core's `dk` (behaviour: `make release`), pinned by commit with its tag in the comment;
# renovate.json5's git-tags manager bumps both.
# renovate: datasource=git-tags depName=Richard-Lynch/devkit-core packageName=https://github.com/Richard-Lynch/devkit-core version=v0.10.0
DEVKIT_CORE_REF := 3a4b2302088cc114fa1af906f147547999036052

help: ## list targets (`make` alone)
	@grep -E '^[a-z-]+:.*## ' $(MAKEFILE_LIST) | sed -E 's/:.*## /\t/' | expand -t 14

lint: ## actionlint + zizmor over the workflows and actions, the owner check and its tests (what CI runs)
	uvx --from actionlint-py==1.7.12.25 actionlint
	uvx zizmor==1.32.0 .github
	python3 tools/owner.py check
	python3 -m unittest discover -s tools -p 'test_*.py'

release: ## host: release a green main (`dk release tag`; with self-pins, two passes: their PR, then the tag): VERSION=vX.Y.Z [ARGS=--dry-run]
	$(if $(VERSION),,$(error VERSION is required, e.g. make release VERSION=v3.3.0))
	uvx --from git+https://github.com/Richard-Lynch/devkit-core@$(DEVKIT_CORE_REF) --python 3.14 dk release tag $(VERSION) $(ARGS)

repo-check: ## diff GitHub's rulesets and settings against .github/ (read-only)
	@python3 tools/repo.py check

repo-apply: ## make GitHub's rulesets and settings match .github/ (admin)
	@python3 tools/repo.py apply
