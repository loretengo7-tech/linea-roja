#!/usr/bin/env bash
# Deja la app en la Release de su base (una sola vez: tiene que ser la misma contra la que se arman las actualizaciones).
# subir_app.sh archivo
set -euo pipefail; F=$1; B=$(sed -n 's/^base=//p' project.godot | head -1); T="base-$B"
for i in $(seq 40); do
  if gh release view "$T" --json targetCommitish,assets > r.json 2>/dev/null; then
    if grep -q "\"$(basename "$F")\"" r.json; then echo "Ya esta en $T"; exit 0; fi
    C=$(python3 -c "import json; print(json.load(open('r.json'))['targetCommitish'])")
    if [ "$C" != "$GITHUB_SHA" ]; then
      # Otro commit sirve igual si no cambio nada de lo que va adentro del juego (lo mismo que excluye export_presets.cfg)
      git fetch -q --depth 1 origin "$C"
      igual() { diff <(git show "$C:export_presets.cfg" | grep -v min_ios_version) <(git show "$GITHUB_SHA:export_presets.cfg" | grep -v min_ios_version) > /dev/null; }
      if ! igual || ! git diff --quiet "$C" "$GITHUB_SHA" -- . ':!tests' ':!tools' ':!docs' ':!.github' ':!*.md' ':!export_presets.cfg'; then echo "$T es de otro commit y el juego cambio: no se toca"; exit 0; fi
      echo "$T es de $C, con el mismo juego adentro"
    fi
    gh release upload "$T" "$F"; echo "Subido a $T"; exit 0
  fi
  sleep 30
done
echo "::warning::No aparecio la Release $T"
