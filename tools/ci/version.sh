#!/usr/bin/env bash
# Numero de version = hora del commit: la app y las actualizaciones que salen del mismo commit coinciden.
set -euo pipefail; cd "$(dirname "$0")/../.."
N=$(git log -1 --format=%ct); V=$(python3 -c "import json; print(json.load(open('data/version.json'))['v'])")
printf '{"v": "%s", "n": %d}\n' "${1:-$V}" "$N" > data/version.json; cat data/version.json
