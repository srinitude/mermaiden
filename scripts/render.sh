#!/usr/bin/env bash
set -euo pipefail
JSON="${1:?usage: render.sh <input.json> [output-dir]}"
OUT="${2:-$(jq -r '.output_dir // "./mermaiden-out"' "$JSON")}"
mkdir -p "$OUT"
N=$(jq '.diagrams | length' "$JSON")
fail=0
for i in $(seq 0 $((N - 1))); do
  id=$(jq -r ".diagrams[$i].id" "$JSON")
  src=$(jq -r ".diagrams[$i].source" "$JSON")
  printf '%s\n' "$src" > "$OUT/$id.mmd"
  if ! npx -y -p @mermaid-js/mermaid-cli mmdc -q -i "$OUT/$id.mmd" -o "$OUT/$id.svg" 2>&1; then
    echo "render failed: $id" >&2
    fail=1
  fi
done
ls "$OUT"
exit $fail
