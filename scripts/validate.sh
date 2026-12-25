#!/usr/bin/env bash
# Renders everything Argo CD would apply and checks it against the Kubernetes schemas.
# Needs git, helm and docker. Run it with `make check`.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

kubeconform() {
  docker run --rm -i ghcr.io/yannh/kubeconform:v0.8.0 -strict -summary -kubernetes-version 1.36.0 \
    -schema-location default \
    -schema-location 'https://raw.githubusercontent.com/datreeio/CRDs-catalog/main/{{.Group}}/{{.ResourceKind}}_{{.ResourceAPIVersion}}.json' \
    "$@"
}

field() { docker run --rm -i mikefarah/yq:4.55.1 -er "$2" < "$1"; }

echo "== Plain manifests"
find clusters teams services/*/*/resources -name '*.yaml' -print0 |
  while IFS= read -r -d '' file; do
    printf -- '---\n'
    cat "$file"
  done | kubeconform

for file in services/*/*/service.yaml; do
  folder=$(dirname "$file")
  service=$(basename "$(dirname "$folder")")
  revision=$(field "$file" .chartRevision)
  echo "== $folder with chart ${revision:0:7}"
  if [[ ! -d "$tmp/$revision" ]]; then
    git init -q "$tmp/$revision"
    git -C "$tmp/$revision" fetch -q --depth 1 https://github.com/IsabelaaTeixeira/atalaia.git "$revision"
    git -C "$tmp/$revision" checkout -q FETCH_HEAD
  fi
  helm template "$service" "$tmp/$revision/charts/service" --namespace "$(field "$file" .namespace)" \
    --values "$folder/values.yaml" | kubeconform
done

for file in platform/*/app.yaml; do
  folder=$(dirname "$file")
  echo "== $folder"
  # CustomResourceDefinitions have no schema of their own in the catalog.
  helm template "$(basename "$folder")" "$(field "$file" .chart.name)" --repo "$(field "$file" .chart.repository)" \
    --version "$(field "$file" .chart.version)" --namespace "$(field "$file" .namespace)" \
    --values "$folder/values.yaml" | kubeconform -skip CustomResourceDefinition
done
