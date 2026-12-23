.DEFAULT_GOAL := help
.PHONY: help install colors rex-pull rex-push supacode-pull supacode-push

help: ## List the targets
	@awk -F ':.*## ' '/^[a-z-]+:.*## /{printf "  %-15s %s\n", $$1, $$2}' $(MAKEFILE_LIST)

install: ## Run the dotbot installer
	./install

colors: ## Regenerate every baked color config from colors.sh
	bin/bake-colors

rex-pull: ## Copy Rex.app settings from this machine into the repo
	bin/_rex-sync pull

rex-push: ## Write the repo Rex.app settings to this machine
	bin/_rex-sync push

supacode-pull: ## Copy Supacode global settings from this machine into the repo
	bin/_supacode-sync pull

supacode-push: ## Merge the repo Supacode global settings into this machine
	bin/_supacode-sync push
