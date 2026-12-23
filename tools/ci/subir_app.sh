#!/usr/bin/env bash
# Deja la app en la Release de su base (una sola vez: tiene que ser la misma contra la que se arman las actualizaciones).
# subir_app.sh archivo
set -euo pipefail; F=$1; B=$(sed -n 's/^base=//p' project.godot | head -1); T="base-$B"
for i in $(seq 40); do
  if gh release view "$T" --json targetCommitish,assets > r.json 2>/dev/null; then
    if grep -q "\"$(basename "$F")\"" r.json; then echo "Ya esta en $T"; exit 0; fi
    if [ "$(python3 -c "import json; print(json.load(open('r.json'))['targetCommitish'])")" != "$GITHUB_SHA" ]; then echo "$T es de otro commit: no se cambia"; exit 0; fi
    gh release upload "$T" "$F"; echo "Subido a $T"; exit 0
  fi
  sleep 30
done
echo "::warning::No aparecio la Release $T"
