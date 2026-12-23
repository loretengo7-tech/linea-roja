#!/usr/bin/env bash
# Abre el juego en un Android emulado, espera a que se vea el menu y prueba el boton atras.
# Uso: emulador.sh prueba.apk modo_gpu
# El emulador dibuja con el procesador: sirve para saber si abre y se ve, no para medir velocidad.
set -uo pipefail
APK=$1; GPU=${2:-swiftshader_indirect}; ID=com.linearoja.juego
export PATH="$ANDROID_HOME/platform-tools:$ANDROID_HOME/emulator:$PATH"
# Menos pixeles (aca no hay placa de video). Se fija antes de arrancar: cambiarlo despues reinicia las aplicaciones abiertas
INI="$ANDROID_AVD_HOME/prueba.avd/config.ini"
sed -i -E '/^hw\.lcd\.(width|height|density)|^skin\./d' "$INI"; printf 'hw.lcd.width=576\nhw.lcd.height=1280\nhw.lcd.density=240\n' >> "$INI"
emulator -avd prueba -no-window -no-audio -no-snapshot -no-boot-anim -gpu "$GPU" -memory 4096 -cores 4 > emulador.log 2>&1 &
timeout 180 adb wait-for-device || { echo "El emulador no arranco:"; tail -60 emulador.log; exit 1; }
for i in $(seq 1 100); do [ "$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = 1 ] && break; sleep 3; done
grep -iE "gpu|vulkan|renderer" emulador.log | head -12
adb shell settings put secure immersive_mode_confirmations confirmed      # sin el aviso de pantalla completa encima
adb shell settings put global hide_error_dialogs 1
# Un Android recien creado aplica su tema y su configuracion durante el primer minuto, y eso reinicia las aplicaciones abiertas:
# se espera a que pase un rato sin cambios antes de abrir el juego.
cambios() { adb logcat -b events -d | grep -c "configuration_changed\|wm_relaunch"; }
ANTES=-1; QUIETO=0
for i in $(seq 1 18); do sleep 10; N=$(cambios); [ "$N" = "$ANTES" ] && QUIETO=$((QUIETO + 1)) || QUIETO=0; ANTES=$N; [ $QUIETO -ge 4 ] && break; done
echo "Android quieto tras $((i * 10)) s, con $N cambios de configuracion"; adb shell wm size; adb shell wm density
adb install -r "$APK" || exit 1
adb logcat -G 16M; adb logcat -b all -c
ACT=$(adb shell cmd package resolve-activity --brief $ID | tail -1 | tr -d '\r'); echo "actividad: $ACT"
adb shell am start -n "$ACT"
python3 -c "import PIL" 2>/dev/null || pip install -q pillow

foto() {      # guarda la pantalla, la deja chiquita en el registro y devuelve cuantos colores tiene
	adb exec-out screencap -p > "captura_$1.png"
	python3 - "captura_$1.png" "$1" <<'P'
import base64, io, sys
from PIL import Image
i = Image.open(sys.argv[1]).convert("RGB")
n = len(i.resize((160, 90)).getcolors(20000))
i.thumbnail((640, 640)); b = io.BytesIO(); i.save(b, "JPEG", quality=55)
print("MINIATURA_%s:%s" % (sys.argv[2], base64.b64encode(b.getvalue()).decode()))
print("pantalla %s: %d colores, medio %s" % (sys.argv[2], n, i.resize((1, 1)).getpixel((0, 0))))
open("colores", "w").write(str(n))
P
}

echo 0 > colores; T=0
while [ $T -lt 300 ]; do
	sleep 15; T=$((T + 15))
	adb shell pidof $ID > /dev/null || { echo "el juego se cerro a los $T s"; break; }
	foto $T
	[ "$(cat colores)" -gt 1500 ] && break
done
VISTO=$(cat colores)
adb shell input keyevent KEYCODE_BACK; sleep 6
PID=$(adb shell pidof $ID | tr -d '\r'); echo "proceso despues de atras: $PID"
adb logcat -d > logcat.txt
echo "--- eventos de la actividad"; adb logcat -b events -d | grep -E "configuration_changed|linearoja|am_crash|am_anr" | cut -c1-230 | head -50
echo "--- registro del juego"; grep -E " godot  *:|Godot   :| [EF] (AndroidRuntime|libc|DEBUG|vulkan)" logcat.txt | cut -c1-260 | head -120
echo "--- lo mas repetido"; grep -E " [EWF] " logcat.txt | sed -E 's/^[^:]*:[^:]*:[^ ]* +[0-9]+ +[0-9]+ //' | sort | uniq -c | sort -rn 2>/dev/null | cut -c1-200 2>/dev/null | head -15
if grep -qE "SCRIPT ERROR|FATAL EXCEPTION" logcat.txt; then echo "MAL: errores en el registro"; exit 1; fi
[ -n "$PID" ] || { echo "MAL: el juego se cerro"; exit 1; }
[ "$VISTO" -gt 1500 ] || { echo "MAL: no se llego a ver el menu ($VISTO colores)"; exit 1; }
echo "BIEN: el menu se ve y el boton atras no cierra el juego"
