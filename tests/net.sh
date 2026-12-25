#!/usr/bin/env bash
# Prueba de dos jugadores en la misma maquina: uno abre la ciudad y el otro entra. Uso: bash tests/net.sh [salidas]
cd "$(dirname "$0")/.."
D=$(mktemp -d)
export SALA="$D/sala"      # con RELE=ws://… va por el rele en lugar de la red local
for r in host guest; do
  XDG_DATA_HOME="$D/$r" timeout 110 godot --headless --path . res://tests/net_test.tscn -- $r ${1:-} > "$D/$r.log" 2>&1 &
done
wait
grep -hE "FALLA|^RED|SCRIPT ERROR|^\[|#|   at: .*res://" "$D"/host.log "$D"/guest.log | awk '!s[$0]++' | head -40
for r in host guest; do grep -q "^RED" "$D/$r.log" || { echo "FALLA [$r] no llego al final; lo ultimo:"; tail -3 "$D/$r.log"; }; done
# Un error de programa cuenta como falla aunque las comprobaciones pasen
E=0; grep -qE "SCRIPT ERROR" "$D"/host.log "$D"/guest.log && { echo "FALLA errores de programa"; E=1; }
rm -rf "$D"; exit $E
