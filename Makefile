.PHONY: check

check: ## Render everything and check it against the Kubernetes schemas
	scripts/validate.sh
