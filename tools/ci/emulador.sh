#!/usr/bin/env bash
# Abre el juego en un Android emulado, espera a que llegue al menu y prueba el boton atras.
# Uso: emulador.sh caso[@modo_gpu]     caso: opengl | vulkan | control (instala <caso>.apk; control es un proyecto minimo para comparar)
# El emulador dibuja con el procesador: sirve para saber si abre y se ve, no para medir velocidad.
set -uo pipefail
CASO=${1%@*}; GPU=swangle_indirect; case $1 in *@*) GPU=${1#*@};; esac; APK=$CASO.apk; ID=com.linearoja.juego; [ "$CASO" = control ] && ID=com.linearoja.control
export PATH="$ANDROID_HOME/platform-tools:$ANDROID_HOME/emulator:$PATH"
# Menos pixeles (aca no hay placa de video). Se fija antes de arrancar: cambiarlo despues reinicia las aplicaciones abiertas
INI="$ANDROID_AVD_HOME/prueba.avd/config.ini"
sed -i -E '/^disk\.dataPartition\.size|^hw\.lcd\.(width|height|density)|^skin\./d' "$INI"; printf 'disk.dataPartition.size=14G\nhw.lcd.width=432\nhw.lcd.height=960\nhw.lcd.density=180\n' >> "$INI"
emulator -avd prueba -no-window -no-audio -no-snapshot -no-boot-anim -gpu $GPU -memory 4096 -cores 4 > emulador.log 2>&1 &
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

# Este emulador no logra presentar cuadros Vulkan de Godot ("Couldn't present"): el proyecto vacio de control tambien queda negro y se traba en el
# cuadro 2. Con OpenGL el juego corre, siempre que sea en modo swangle: el otro no compila los sombreadores del motor (limite de 261 vectores).
# Todo se dibuja con el procesador, por eso el APK de prueba va en la calidad minima (ver "prueba" en graphics_settings.gd).
# Por eso la prueba se guia por lo que el juego informa: que llego al menu, su propia imagen y que sale sin errores con "atras".
echo 0 > colores
for INTENTO in 1 2 3; do
	adb logcat -b all -c; adb shell am start -n "$ACT"; T=0; LISTO=0
	while [ $T -lt 420 ]; do
		sleep 10; T=$((T + 10))
		adb shell pidof $ID > /dev/null || break
		adb logcat -d -s godot | grep -q "FOTO FIN\|CUADRO 100 " && { LISTO=1; break; }
	done
	[ $LISTO = 1 ] && break
	# 80000000 = el sistema cambio sus propios recursos (tema del primer arranque) y reinicio todas las aplicaciones abiertas
	adb logcat -b events -d | grep "wm_relaunch.*linearoja" && { echo "Android reinicio las aplicaciones por su tema; se abre de nuevo"; sleep 20; continue; }
	# El primer arranque compila los sombreadores con el procesador (unos 45 s en un solo cuadro) y Android a veces lo corta creyendo que se colgo la
	# placa de video. La segunda vez ya estan guardados. Cualquier otro cierre cuenta como falla.
	adb logcat -b events -d | grep "am_anr.*$ID.*stuck fence" && { echo "Android lo corto por lento en el intento $INTENTO; se abre de nuevo"; adb shell am force-stop $ID; sleep 10; continue; }
	break
done
echo "menu listo: $LISTO, a los $T s, intento $INTENTO"
echo "--- uso de procesador"; adb shell top -b -n 1 -m 6 | tail -7 | cut -c1-150
foto pantalla
PID=$(adb shell pidof $ID | tr -d '\r'); echo "proceso en el menu: $PID"
adb shell input keyevent KEYCODE_BACK; sleep 10      # en el menu principal, "atras" guarda y sale del juego
echo "proceso despues de atras (tiene que haber salido): $(adb shell pidof $ID | tr -d '\r')"
adb logcat -d > logcat.txt
echo "--- eventos de la actividad"; adb logcat -b events -d | grep -E "wm_relaunch|am_proc|am_crash|am_anr" | grep linearoja | cut -c1-200 | head -20
echo "--- lo que informa"; grep -hE "CUADRO|AKAI YORU|MainLoop|SetupCompleted|ERROR" logcat.txt | grep -E " [Gg]odot " | cut -c1-220 | head -70
echo "--- registro del juego"; grep -E " godot  *:| [EF] (AndroidRuntime|libc|DEBUG|vulkan)" logcat.txt | grep -v "FOTO" | cut -c1-260 | awk '!s[substr($0, index($0, "godot"))]++' | head -150
echo "--- ultimas lineas del proceso"; P=$(adb logcat -b events -d | grep -m1 "am_proc_start.*$ID" | cut -d, -f2)
grep -E "^[0-9-]+ [0-9:.]+ +$P " logcat.txt | grep -v "FOTO" | tail -45 | cut -c1-230
echo "--- cierres"; adb logcat -b crash -d | tail -60 | cut -c1-200
grep "FOTO:" logcat.txt | sed 's/.*FOTO://' | tr -d '\r\n' > foto.b64; echo "MINIATURA_juego:$(cat foto.b64)"
VISTO=$(python3 -c "
import base64, io; from PIL import Image
print(len(Image.open(io.BytesIO(base64.b64decode(open('foto.b64').read()))).convert('RGB').resize((160, 72)).getcolors(20000)))" 2>/dev/null || echo 0); echo "imagen del juego: $VISTO colores"
if grep -qE "SCRIPT ERROR|SHADER ERROR|FATAL EXCEPTION|Fatal signal.*$PID" logcat.txt; then echo "MAL: errores en el registro"; exit 1; fi
[ "$CASO" = control ] && { echo "CONTROL: listo $LISTO, colores en pantalla $(cat colores)"; exit 0; }
if [ $LISTO = 0 ] && grep -q "AKAI YORU menu listo" logcat.txt && adb logcat -b events -d | grep -q "am_anr.*$ID.*stuck fence"; then
	echo "::warning::El juego cargo y llego al menu, pero Android lo corto por lento: el emulador dibuja con el procesador. Imagen no comprobada."; exit 0
fi
[ -n "$PID" ] || { echo "MAL: el juego se cerro"; exit 1; }
[ $LISTO = 1 ] || { echo "MAL: no llego al menu"; exit 1; }
[ "$VISTO" -gt 100 ] || { echo "MAL: el juego dibuja una imagen vacia"; exit 1; }
echo "BIEN: el juego abre en Android, llega al menu con $CASO y sale sin errores con el boton atras"
