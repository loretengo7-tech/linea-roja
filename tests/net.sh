#!/usr/bin/env bash
# Prueba de dos jugadores en la misma maquina: uno abre la ciudad y el otro entra. Uso: bash tests/net.sh [salidas]
cd "$(dirname "$0")/.."
D=$(mktemp -d)
for r in host guest; do
  XDG_DATA_HOME="$D/$r" timeout 110 godot --headless --path . res://tests/net_test.tscn -- $r ${1:-} > "$D/$r.log" 2>&1 &
done
wait
grep -hE "FALLA|^RED|SCRIPT ERROR|^\[|   at: .*res://" "$D"/host.log "$D"/guest.log | awk '!s[$0]++' | head -40
rm -rf "$D"
