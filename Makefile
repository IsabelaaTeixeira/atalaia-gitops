.PHONY: check policies-test

check: ## Render everything and check it against the Kubernetes schemas
	scripts/validate.sh

policies-test: ## Test the admission policies against good and bad pods
	docker run --rm -v $(CURDIR)/policies:/policies:ro ghcr.io/kyverno/kyverno-cli:v1.20.0 test /policies/tests
