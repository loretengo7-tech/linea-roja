# Guía para quien trabaje en el código (personas o asistentes)

**Akai Yoru (赤い夜)**: mundo abierto de vida y carreras en Japón, estilo animé. Godot **4.7.2**, GDScript, renderizador Mobile. iPhone 12, Android y Windows.
Proyecto personal, no comercial. Se habla y se escribe en español.

Leer primero: `docs/ESTADO.md` (qué está hecho, qué no y qué no se midió), `docs/ARQUITECTURA.md` y `tools/shibuya/LEEME.md` (cómo se arman los barrios).

## Ramas: así no nos pisamos

- **`main` publica.** Cada push a `main` arma la actualización, el IPA, el APK y la versión de PC, y le llega a la gente. No subir nada ahí sin permiso del dueño.
- **`version-2`** es la base de trabajo y está más adelantada que `main`. Salir siempre de ahí.
- **Una rama por tarea**: `astra/<tarea>`, por ejemplo `astra/tunel`. Commits chicos, con `[skip ci]` al final del título, y al terminar un pull request hacia `version-2`.
- No reescribir historia ajena ni forzar push. Antes de empezar: `git fetch` y `git log origin/version-2 -5`.
- Al terminar, anotar en `docs/ESTADO.md` qué cambió, cómo se comprobó y qué queda sin comprobar.

## Reglas que no se rompen

- No sacar nada que ya funcione: carreras, física, mapas, autos, controles táctiles, ajustes, flujos de GitHub Actions. No cambiar de motor.
- **Partidas guardadas:** no cambiar cantidad ni orden de `venues`, `homes` y `houses` de cada barrio.
- **Lo decorativo se queda** (carteles, macetas, bicis, máquinas, puestos). Se mejora alrededor, no se borra.
- Nada pago, sin cuentas ni servidores obligatorios: el juego anda sin internet. iOS: 1,5 GB como máximo.
- El repositorio es **público**: ni claves, ni contraseñas, ni certificados, ni datos personales.
- Recursos de terceros: solo CC0, CC BY, OGA-BY o MIT, anotados en `LICENCIAS.md`. Nada sacado de Google Maps o Google Earth, ni de otros juegos o series, ni música con derechos. Las tiendas llevan nombres inventados.
- Calles y edificios: datos de OpenStreetMap y PLATEAU, más generación propia.
- Voces solo en japonés, con subtítulos en español. **No cambiar el texto de un diálogo que ya tiene voz**: no se puede volver a grabar.
- Sin contenido sexual ni sangre. Los menores no son blanco de nada. Hiroshima, con respeto.
- No decir "compila", "anda" o "va a 60 FPS" sin haberlo corrido. Los FPS solo cuentan medidos en un teléfono.
- Una pantalla dibujada no es una función terminada.

## Correr y probar

```bash
godot --headless --path . --import                       # la primera vez y después de tocar recursos
godot --headless --path . res://tests/check_scripts.tscn # guiones y sombreadores
bash tests/run.sh                                        # casos generales
python3 tools/estilo/variantes.py                        # SIEMPRE después de tocar un sombreador que tenga versión animé (--ver solo comprueba)
```

El resto de las pruebas, con sus partes, está en `.github/workflows/pruebas.yml`. Cada una imprime `RESULTADO … N bien, 0 mal`. Por ejemplo:

```bash
godot --headless --path . --fixed-fps 60 res://tests/shibuya_test.tscn -- via0
```

Capturas: `tests/dev/world.tscn` (el juego entero), `shib.tscn` (barrios), `pais.tscn` (sitios del país), `mapa_ver.tscn` (mapa). Necesitan pantalla o `xvfb-run`.
El mundo dibujado ocupa unos 10 GB de memoria: de a uno por vez.
Hay tres estilos de mundo (`ESTILO=anime`, `ESTILO=mixto`, realista): lo que se toca en uno se mira también en los otros.

## Tareas libres, por orden

Cada una es independiente: se pueden tomar en cualquier orden y en ramas separadas.

### 1. Túnel de Shibuya — `astra/tunel`
En la 2.1.5 la prueba `shibuya_test via0` falló en `boca_out: sigue al volante` (9 bien, 1 mal): al salir del túnel el juego deja de tener a la persona manejando.
No se sabe si es un error real o algo intermitente. Correrla varias veces, encontrar la causa y arreglarla en el juego, no en la prueba.
Mirar: `tests/shibuya_test.gd` (cerca de `["boca", "muelle"]`), `src/open/fleet.gd`, `src/pais/pais_mundo.gd`.

### 2. Tirones y memoria en teléfonos — `astra/rendimiento`
Es lo más importante para quien juega. En iPhone 12 se informaron 30-54 FPS con picos de procesador de 30-36 ms, y en Android el sistema cierra el juego (causa sin confirmar).
Buscar picos al cambiar de barrio, picos de memoria con dos barrios cargados y llamadas de dibujo de más en Shibuya.
Mirar: `tests/tirones_test.tscn`, `tests/dev/cpu.tscn`, `tests/dev/tuberias.tscn`, `src/core/centinela.gd`, `src/graphics/graphics_settings.gd`.
Todo sombreador que se cargue en otro hilo tiene que esperar con `Warm.esperar`: si no, se cuelga. Dar números de antes y después medidos en la misma máquina.

### 3. Lo mejor de `jeantimex/tokyo`, adaptado al juego — `astra/tokyo-calles` y `astra/tokyo-fachadas`
Pedido expreso del dueño: aprovechar https://github.com/jeantimex/tokyo **dejando todo lo decorativo que ya tenemos**.
Es una Tokio en three.js hecha con PLATEAU, OpenStreetMap y alturas del GSI, los mismos datos que usa este juego. Licencia MIT (Yong Su): sumar el aviso a `LICENCIAS.md`.
No se copia el programa: está en JavaScript para la web. Se pasan las ideas a nuestras herramientas de Python y sombreadores de Godot.

**a) Calles** (rama `astra/tokyo-calles`)

| Idea | Dónde está allá | Dónde va acá |
|---|---|---|
| Separar vereda y calzada cuando el mapa trae solo el contorno | `tools/pipeline/roadsplit.mjs`, `roadprofile.mjs` | `tools/shibuya/calle.py`, `malla.py` |
| Líneas, flechas y pasos de peatones medidos desde el cordón | `tools/pipeline/markings.mjs`, `src/world/decals.js` | `tools/shibuya/barrio.py`, `suelo.py` |
| Paradas, bancos, buzones y entradas de subte donde están de verdad | `tools/pipeline/furniture.mjs`, `osm.mjs`, `src/world/props.js` | `tools/shibuya/osm.py`, `barrio.py` |

Probar primero en un solo barrio (Shibuya), mostrar antes y después, y recién entonces pasar a los demás. Puestos, locales y casas no se mueven.

**b) Fachadas y techos** (rama `astra/tokyo-fachadas`, saliendo de `fachadas-nitidas`)
- La rama `fachadas-nitidas` ya tiene un comienzo en `shaders/shib_facade.gdshaderinc`: la foto da solo el color de la pared y las ventanas se dibujan, así no salen borrosas. **Nunca se vio dibujado**: comprobarlo con `tests/dev/shib.tscn`, corregir lo que haga falta y correr `variantes.py`.
- Luces de cuartos más suaves y variadas de noche (`src/world/materials.js`, `lamplight.js`).
- Fotos reales en los techos donde PLATEAU las tenga, midiendo cuánto pesan (`tools/pipeline/photos.mjs`).

**Qué no traer:** los nombres reales de tiendas y marcas (acá son inventados), nada que obligue a bajar mapas mientras se juega, y ningún efecto que un iPhone 12 no aguante: aquello corre en computadoras.

### 4. Lo que se ve plano en «Mundo real» — `astra/materiales`
Machiya de Kioto, enredaderas y máquinas expendedoras; después plantas de vereda, rocas y agua. Mirar `shaders/pueblo.gdshader` (parte `real_`) y `src/world/world_sky.gd`.

### 5. Carteles sin pared — `astra/carteles`
Quedan candidatos a cartel flotando, sobre todo en Shibuya y Akihabara. Muchos son carteles finos vistos de canto: revisar uno por uno antes de sacar. Mirar `tools/shibuya/miradas.py` y `carteles.py`.

### 6. Canal de Kamakura — `astra/kamakura`
Falta el canal con muros de piedra, puente arqueado y el mar al fondo. Mirar `tools/pais/arroyos.py` y `sitios.py`.

### 7. Historia: dos detalles — `astra/historia`
- Episodio a01, paso 7: en 2 de 10 frases la cámara deja a Kiku fuera de cuadro (`_plano` en `src/open/escena.gd`; se ve con `tests/story_test.tscn -- a01`).
- Final de a31: el pulóver crema de la chica se confunde con la piel al atardecer. Darle otro color.

### 8. Escuelas donde no hay — `astra/escuelas`
Hay escuela en 5 lugares y academia en 9. Llevarlas a más lugares sin cambiar el orden de lo que ya existe.

### 9. Fachadas con foto real de PLATEAU nivel 3 — `astra/plateau3`
Existen para Nakamise (Asakusa) y partes de Kioto. Sin empezar. Primero medir cuánto pesan en memoria y descarga. Crédito a PLATEAU obligatorio.

## Reservado (no tocar sin avisar)

- Mapa del país sin contorno: `tools/pais/mapa.py`, `src/ui/life/city_map.gd`, `assets/pais/mapa.png`. En `version-2`, en revisión.
- Veneno: `vehicles/veneno`, `src/vehicle/vehicle_visual.gd`.
- Números de versión, `docs/NOVEDADES.txt` y todo lo que se publica.
