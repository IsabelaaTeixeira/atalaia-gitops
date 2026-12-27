#!/usr/bin/env bash
# Renders everything Argo CD would apply and checks it against the Kubernetes schemas.
# Needs git, helm and docker. Run it with `make check`.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/admission"
KYVERNO=ghcr.io/kyverno/kyverno-cli:v1.20.0

kubeconform() {
  docker run --rm -i ghcr.io/yannh/kubeconform:v0.8.0 -strict -summary -kubernetes-version 1.36.0 \
    -schema-location default \
    -schema-location 'https://raw.githubusercontent.com/datreeio/CRDs-catalog/main/{{.Group}}/{{.ResourceKind}}_{{.ResourceAPIVersion}}.json' \
    "$@"
}

field() { docker run --rm -i mikefarah/yq:4.55.1 -er "$2" < "$1"; }

echo "== Plain manifests"
find clusters teams policies/*.yaml services/*/*/resources -name '*.yaml' -print0 |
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
  namespace=$(field "$file" .namespace)
  helm template "$service" "$tmp/$revision/charts/service" --namespace "$namespace" \
    --values "$folder/values.yaml" > "$tmp/$service.yaml"
  kubeconform < "$tmp/$service.yaml"
  # Argo CD fills in the namespace. The policies need it to know which team is asking.
  { cat "$tmp/$service.yaml"; for extra in "$folder"/resources/*.yaml; do [[ -f $extra ]] && printf -- '---\n' && cat "$extra"; done; true; } |
    docker run --rm -i -e NAMESPACE="$namespace" mikefarah/yq:4.55.1 '.metadata.namespace = strenv(NAMESPACE)' > "$tmp/admission/$service.yaml"
done

echo "== Services against the policies"
result=$(docker run --rm -v "$PWD/policies:/policies:ro" -v "$tmp/admission:/services:ro" "$KYVERNO" \
  apply /policies/allowed-images.yaml /policies/pod-requirements.yaml --resource /services -f /policies/tests/values.yaml) ||
  { echo "$result"; exit 1; }
echo "$result" | tail -1
# A selector that matches nothing also ends without failures.
[[ $result =~ pass:\ [1-9] ]] || { echo "No service was evaluated"; exit 1; }

for file in platform/*/app.yaml; do
  folder=$(dirname "$file")
  echo "== $folder"
  # CustomResourceDefinitions have no schema of their own in the catalog.
  helm template "$(basename "$folder")" "$(field "$file" .chart.name)" --repo "$(field "$file" .chart.repository)" \
    --version "$(field "$file" .chart.version)" --namespace "$(field "$file" .namespace)" \
    --values "$folder/values.yaml" | kubeconform -skip CustomResourceDefinition
done
