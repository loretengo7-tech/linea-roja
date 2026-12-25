#!/usr/bin/env bash
# Exporta con los shaders ya compilados (shader_baker), para que el telefono no los tenga que compilar al abrir ni a mitad de una calle.
# El horneado necesita una placa de video de verdad o emulada, asi que no puede ir con --headless: en Linux dibuja el procesador (lavapipe)
# dentro de una pantalla virtual, en macOS usa Metal. Si eso falla o tarda demasiado, exporta igual sin hornear.
# Con ESTRICTO=1 no exporta sin hornear: falla.
#   GODOT=<ejecutable> bash tools/ci/exportar.sh <argumentos de exportacion>     ej: --export-release "Android" build/juego.apk
set -uo pipefail
GODOT="${GODOT:-godot}"; LIMITE="${LIMITE:-1500}"; LOG="${LOG:-build/exportar.log}"; mkdir -p "$(dirname "$LOG")"
cp project.godot "$LOG.proyecto"; cp export_presets.cfg "$LOG.presets"
hornear() {
  sed -i.bak 's#^shader_baker/enabled=.*#shader_baker/enabled=true#' export_presets.cfg && rm -f export_presets.cfg.bak
  local cmd=("$GODOT" --path . --rendering-method mobile --audio-driver Dummy --resolution 320x180 "$@")
  [ "$(uname)" = Linux ] && cmd=(xvfb-run -a -s "-screen 0 1280x720x24" "${cmd[@]}")
  "${cmd[@]}" > "$LOG" 2>&1 & local p=$!
  local quieta=0 libre
  for ((i = 0; i < LIMITE; i += 5)); do
    sleep 5; kill -0 $p 2>/dev/null || break
    # En la Mac el motor a veces se traba con todos los hilos esperandose: procesador libre varios minutos seguidos
    if [ "$(uname)" = Darwin ] && ((i % 30 == 0)); then
      libre=$(top -l 2 -n 0 -s 1 | awk '/CPU usage/ {v = $(NF - 1)} END {printf "%d", v}')
      if [ "${libre:-0}" -ge 85 ]; then quieta=$((quieta + 1)); else quieta=0; fi
      ((i % 300 == 0)) && echo "  $((i / 60)) min, procesador libre ${libre} %, $(tail -1 "$LOG" | cut -c1-110)"
      if [ $quieta -ge 10 ]; then echo "horneado: trabado a los $((i / 60)) min"; tail -4 "$LOG" | cut -c1-160; pkill -9 -P $p 2>/dev/null; kill -9 $p 2>/dev/null; wait $p 2>/dev/null; return 3; fi
    fi
  done
  if kill -0 $p 2>/dev/null; then echo "horneado: se paso de $LIMITE s"; pkill -P $p 2>/dev/null; kill $p 2>/dev/null; wait $p 2>/dev/null; return 1; fi
  wait $p || return 1
  # En iPhone cada shader pasa por el compilador de Metal. Si uno falla, el paquete lleva su codigo armado para el iOS minimo y ese material se
  # veria mal en el telefono: mejor sin hornear nada. (Con minimo iOS 15 fallaban 440 por el limite de 16 samplers; desde iOS 16 no existe.)
  local mal; mal=$(grep -cE "Metal compiler (exited with|returned) error code|created empty library|Unable to create temporary" "$LOG")
  if [ "$mal" != 0 ]; then echo "horneado: $mal fallas del compilador de Metal"; grep -E "\.metal:[0-9]+:[0-9]+: (fatal )?error" "$LOG" | sed 's/.*error: //' | sort | uniq -c | sort -rn | head -8; return 1; fi
}
T0=$SECONDS; OK=1
hornear_insistiendo() { local n r; for n in 1 2 3 4; do hornear "$@"; r=$?; [ $r = 3 ] || return $r; echo "intento $n trabado, va de nuevo"; cp "$LOG.proyecto" project.godot; cp "$LOG.presets" export_presets.cfg; done; return 1; }
if hornear_insistiendo "$@"; then echo "Exportado con shaders compilados en $((SECONDS - T0)) s"; else OK=0; echo "::warning::No se pudieron hornear los shaders; se exporta sin ellos"; tail -25 "$LOG"; fi
cp "$LOG.proyecto" project.godot; cp "$LOG.presets" export_presets.cfg      # abrir el editor con ventana reescribe estos archivos
if [ $OK = 0 ] && [ -n "${ESTRICTO:-}" ]; then echo "::error::No se hornearon los shaders"; exit 1; fi
if [ $OK = 0 ]; then "$GODOT" --headless --path . "$@" 2>&1 | tail -40; exit "${PIPESTATUS[0]}"; fi
grep -E "ERROR|WARNING" "$LOG" | sort | uniq -c | sort -rn | head -12 || true
