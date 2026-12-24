#!/usr/bin/env bash
# Exporta con los shaders ya compilados (shader_baker), para que el telefono no los tenga que compilar al abrir ni a mitad de una calle.
# El horneado necesita una placa de video de verdad o emulada, asi que no puede ir con --headless: en Linux dibuja el procesador (lavapipe)
# dentro de una pantalla virtual, en macOS usa Metal. Si eso falla o tarda demasiado, exporta igual sin hornear.
#   GODOT=<ejecutable> bash tools/ci/exportar.sh <argumentos de exportacion>     ej: --export-release "Android" build/juego.apk
set -uo pipefail
GODOT="${GODOT:-godot}"; LIMITE="${LIMITE:-1500}"; LOG="${LOG:-build/exportar.log}"; mkdir -p "$(dirname "$LOG")"
cp project.godot "$LOG.proyecto"; cp export_presets.cfg "$LOG.presets"
hornear() {
  sed -i.bak 's#^shader_baker/enabled=.*#shader_baker/enabled=true#' export_presets.cfg && rm -f export_presets.cfg.bak
  local cmd=("$GODOT" --path . --rendering-method mobile --audio-driver Dummy --resolution 320x180 "$@")
  [ "$(uname)" = Linux ] && cmd=(xvfb-run -a -s "-screen 0 1280x720x24" "${cmd[@]}")
  "${cmd[@]}" > "$LOG" 2>&1 & local p=$!
  for ((i = 0; i < LIMITE; i += 5)); do sleep 5; kill -0 $p 2>/dev/null || break; done
  if kill -0 $p 2>/dev/null; then echo "horneado: se paso de $LIMITE s"; pkill -P $p 2>/dev/null; kill $p 2>/dev/null; wait $p 2>/dev/null; return 1; fi
  wait $p
}
T0=$SECONDS; OK=1
if hornear "$@"; then echo "Exportado con shaders compilados en $((SECONDS - T0)) s"; else OK=0; echo "::warning::No se pudieron hornear los shaders; se exporta sin ellos"; tail -25 "$LOG"; fi
cp "$LOG.proyecto" project.godot; cp "$LOG.presets" export_presets.cfg      # abrir el editor con ventana reescribe estos archivos
if [ $OK = 0 ]; then "$GODOT" --headless --path . "$@" 2>&1 | tail -40; exit "${PIPESTATUS[0]}"; fi
grep -E "ERROR|WARNING" "$LOG" | sort | uniq -c | sort -rn | head -12 || true
