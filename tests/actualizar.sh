#!/usr/bin/env bash
# Actualizacion completa con un juego de mentira y un servidor local: bajar, firmar, instalar, volver atras y pasar por Wi-Fi.
# bash tests/actualizar.sh
set -u; R=$(cd "$(dirname "$0")/.." && pwd); G=${GODOT:-godot}; T=$(mktemp -d); P=$((20000 + RANDOM % 9000)); W=$((P + 1)); ok=0; bad=0
trap 'kill $SRV 2>/dev/null; rm -rf "$T"' EXIT
t() { if [ "$2" = "$3" ]; then ok=$((ok + 1)); echo "  ok    $1"; else bad=$((bad + 1)); echo "FALLA  $1: esperaba [$3], fue [$2]"; fi; }
openssl genrsa -out "$T/priv.pem" 2048 2>/dev/null; openssl rsa -in "$T/priv.pem" -pubout -out "$T/pub.pem" 2>/dev/null; openssl genrsa -out "$T/otra.pem" 2048 2>/dev/null
J="$T/juego"; mkdir -p "$J/src/core" "$J/data" "$T/srv/release"; cp "$R/src/core/boot.gd" "$R/src/core/updater.gd" "$J/src/core/"; cp "$R/tests/actualizacion/prueba.gd" "$J/"; cp "$T/pub.pem" "$J/data/firma_publica.pem"
cat > "$J/project.godot" <<FIN
config_version=5
[akai]
base=5
[application]
config/name="PruebaActualizar"
run/main_scene="res://prueba.tscn"
[autoload]
Boot="*res://src/core/boot.gd"
Cosa="*res://cosa.gd"
Updater="*res://src/core/updater.gd"
FIN
cat > "$J/prueba.tscn" <<FIN
[gd_scene format=3]
[ext_resource type="Script" path="res://prueba.gd" id="1"]
[node name="P" type="Node"]
script = ExtResource("1")
FIN
cat > "$J/export_presets.cfg" <<FIN
[preset.0]
name="X"
platform="Linux"
runnable=true
export_filter="all_resources"
include_filter="*.json, *.pem"
exclude_filter=""
export_path=""
script_export_mode=2
[preset.0.options]
FIN
gd() { timeout 60 "$G" --headless --path "$J" "$@" > "$T/export.log" 2>&1; }
ver() { echo "{\"v\": \"$1\", \"n\": $2}" > "$J/data/version.json"; }
firmar() { # paquete version n base [clave]
  rm -f "$T/srv/release/"*; cp "$1" "$T/srv/release/akai.pck"
  printf '{"v": "%s", "n": %d, "base": %d, "motor": "%s", "pck": "akai.pck", "bytes": %d, "sha": "%s", "notas": "algo"}' "$2" "$3" "$4" "$MOTOR" "$(stat -c %s "$1")" "$(sha256sum "$1" | cut -d' ' -f1)" > "$T/srv/release/manifiesto.json"
  openssl dgst -sha256 -sign "${5:-$T/priv.pem}" -out "$T/srv/release/manifiesto.firma" "$T/srv/release/manifiesto.json"; }
app() { u=$1; shift; mkdir -p "$T/$u"; (cd "$T" && HOME="$T/$u" XDG_DATA_HOME="$T/$u" timeout ${LIM:-25} "$G" --headless --main-pack "$T/base.pck" -- puerto=$P "$@") > "$T/$u.log" 2>&1; }
d() { grep "^DATO $2=" "$T/$1.log" | tail -1 | cut -d= -f2-; }
MOTOR=$("$G" --version | cut -d. -f1-3)
printf 'extends Node\nfunc text() -> String: return "vieja"\n' > "$J/cosa.gd"; ver 1.2 100; gd --import; gd --export-pack X "$T/base.pck"
# version 1.2.1: clase nueva, autoload cambiado y 9 MB de relleno para que baje en varias partes
printf 'class_name Nueva\nextends RefCounted\nstatic func hola() -> String: return "nueva"\n' > "$J/nueva.gd"; printf 'extends Node\nfunc text() -> String: return Nueva.hola()\n' > "$J/cosa.gd"; ver 1.2.1 200
{ printf '{"x": "'; head -c 6800000 /dev/urandom | base64 -w0; printf '"}'; } > "$J/data/relleno.json"; gd --import; gd --export-patch X "$T/p1.pck" --patches "$T/base.pck"
# version 1.2.2: el autoload no compila (nunca llega a confirmar)
printf 'extends Node\nfunc text() -> String: return Rota.nada(\n' > "$J/cosa.gd"; ver 1.2.2 300; gd --export-patch X "$T/p2.pck" --patches "$T/base.pck"
t "se arman los paquetes" "$(ls "$T"/*.pck 2>/dev/null | wc -l)" 3
python3 -I "$R/tests/actualizacion/servidor.py" $P "$T/srv" & SRV=$!; sleep 0.5
K=clave=github_pat_prueba_1234567890
firmar "$T/p1.pck" 1.2.1 200 5
app a; t "la app recien instalada" "$(d a version) $(d a cosa)" "1.2 vieja"
app a bajar=1; t "sin clave avisa" "$(d a error)" "Falta la clave de lectura"
touch "$T/srv/publico"; app p bajar=1; t "con el GitHub publico baja sin clave" "$(d p paso) $(d p error)" "5 "; app p; t "y arranca con ella" "$(d p version)" "1.2.1"; rm "$T/srv/publico"
app a clave=github_pat_equivocada_00000 bajar=1; t "con una clave mala avisa" "$(d a error)" "La clave venció o no es correcta"
firmar "$T/p1.pck" 1.2.1 200 5 "$T/otra.pem"; app a $K bajar=1; t "rechaza otra firma" "$(d a error)" "La actualización no tiene la firma del juego: no se instala"
firmar "$T/p1.pck" 1.2.1 200 6; app a bajar=1; t "otra base pide instalar la app" "$(d a error | grep -c 'instalar la app nueva')" 1
firmar "$T/p1.pck" 1.2.1 200 5; echo 5000000 > "$T/srv/corte"; app a bajar=1; t "si se corta guarda lo bajado" "$(d a paso) $(d a avance | cut -c1-3)" "7 0.4"
rm "$T/srv/corte"; app a bajar=1; t "sigue desde ahi y termina" "$(d a paso) $(d a error)" "5 "
app a; t "al reabrir es la version nueva, con su clase nueva" "$(d a version) $(d a cosa)" "1.2.1 nueva"
app a bajar=1; t "ya esta al dia" "$(d a paso1)" 6
t "la clave no salio hacia otro servidor" "$(ls "$T/srv/clave_filtrada" 2>/dev/null)" ""
t "la clave no queda legible en el telefono" "$(grep -rla prueba_1234567890 "$T/a" | grep -c clave)" 0
# por Wi-Fi
cp -r "$T/a" "$T/h"; app h servir=$W s=10 & HOST=$!; sleep 1.5; app c pedir=$W; t "el otro telefono la ofrece y la pasa" "$(d c ofrece) $(d c paso)" "1.2.1 5"; wait $HOST
app c; t "el segundo telefono queda igual" "$(d c version) $(d c cosa)" "1.2.1 nueva"
# una que no arranca
firmar "$T/p2.pck" 1.2.2 300 5; app a bajar=1; t "baja la 1.2.2" "$(d a paso)" 5
LIM=5 app a; LIM=5 app a; app a; t "falla dos veces y vuelve sola a la anterior" "$(d a version) $(d a cosa) $(d a fallo)" "1.2.1 nueva 1.2.2"
# app nueva encima
sed -i 's/^base=5/base=6/' "$J/project.godot"; printf 'extends Node\nfunc text() -> String: return "app nueva"\n' > "$J/cosa.gd"; ver 1.3 900; gd --export-pack X "$T/base.pck"
app a; t "al instalar otra app se olvida de lo bajado" "$(d a version) $(d a cosa) $(find "$T/a" -name '*.pck' | wc -l)" "1.3 app nueva 0"
echo "RESULTADO actualizar: $ok bien, $bad mal"; [ $bad = 0 ] || { tail -15 "$T/export.log" "$T/a.log" "$T/c.log"; exit 1; }
