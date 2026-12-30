#!/usr/bin/env bash
# Corre todos los casos sin pantalla. Uso: bash tests/run.sh [caso ...]
cd "$(dirname "$0")/.." || exit 1
bad=0
for c in "${@:-menu}" $([ $# -eq 0 ] && echo touch rules save flow trial free physics estilo); do
	corre() { timeout "$1" godot --headless --path . --fixed-fps 60 res://tests/suite.tscn -- "$c" > "/tmp/suite_$c.log" 2>&1; }
	corre 240 || { echo "AVISO $c: salio con $? ($(tail -1 "/tmp/suite_$c.log" | cut -c1-120)); segundo intento"; corre 400 || bad=1; }
	grep -E "FALLA|RESULTADO" "/tmp/suite_$c.log" || { echo "SIN RESULTADO: $c"; tail -20 "/tmp/suite_$c.log"; bad=1; }
	if grep -q "SCRIPT ERROR" "/tmp/suite_$c.log"; then grep -A3 "SCRIPT ERROR" "/tmp/suite_$c.log"; bad=1; fi
done
exit $bad
