# Tráiler

Las tomas salen del juego, cuadro por cuadro (24 por segundo), y se montan con ffmpeg. Hace falta `xvfb-run`, `ffmpeg`, numpy y Pillow. De a dos filmaciones por vez como mucho: cada mundo ocupa varios GB.

1. **Planos de la apertura** (`escenario/plano:desde:segundos`):

   ```bash
   YO=prota_f xvfb-run -a godot --path . --resolution 1280x720 --fixed-fps 24 res://tests/dev/trailer.tscn -- /tmp/tomas "escalera/abajo:0.5:2.6,escalera/muneca:0.6:2.4,torii/vuela:0.4:2.6,nieve/vuela:0.6:2.2,neon/vuela:0.5:2.0,muelle/lejos:0.6:2.0,muelle/mano:0.5:2.8,muelle/luna:3.0:3.4,muelle/cara:0.6:2.8,muelle/se_va:0.3:2.2,alba/lejos:0.6:2.2,alba/muneca:0.8:2.4,alba/cara:0.0:3.0"
   ```

2. **Tomas en los lugares** (`tomas/<lugar>.json`; los campos están explicados arriba de `tests/dev/filmador.gd`). Con `PRUEBA=1` saca solo tres cuadros por toma, para mirar el encuadre antes de filmar entero:

   ```bash
   ZONA=kamakura PRUEBA=1 xvfb-run -a godot --path . --resolution 1280x720 --fixed-fps 24 res://tests/dev/filmador.tscn -- /tmp/tomas tests/dev/montaje/tomas/kamakura.json
   ```

3. **Mirar las tomas:** `python3 tests/dev/montaje/hoja.py /tmp/tomas /tmp/hoja.png ka_moto ka_auto`
4. **Montar:** `python3 tests/dev/montaje/montar.py /tmp/tomas /tmp/trailer.mp4` (menos de un minuto). Orden de tomas, voces con su subtítulo y músicas: `guion.py`.

Las voces son las de la apertura, ya grabadas: su texto no se cambia.

## A medio hacer (sin probar)

El tráiler largo se canceló antes de filmar. `carrera_video` (carreras), `vida_video` (teléfono, ropero, radio), los agregados de `filmador.gd` (`en`, `playa`, `ropa`, `PARADO`) y las tomas `t_*.json` y `carrera_*.json` están escritos pero nunca se corrieron.
