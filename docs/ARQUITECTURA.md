# Arquitectura

## Motor

| Opción | Decisión |
|---|---|
| **Godot 4.7.2** | Elegido: MIT, sin cuenta ni licencia en CI, exporta Xcode nativo con Metal |
| Unity | Exige activar una licencia en cada máquina de CI |
| Unreal | Decenas de GB; inviable en un runner estándar de GitHub |

## Módulos (`src/`)

| Carpeta | Responsabilidad |
|---|---|
| `life` | Reglas y datos de la vida: banco, necesidades, empleos, propiedades, negocios, mascotas, pareja y guardado (`Life`). No dibuja nada |
| `open` | Mundo abierto en marcha: caminar, vehículos, tráfico, peatones, interiores, trabajos, red (`OpenWorld` conecta todo) |
| `world` | Construcción de la ciudad: plano, sectores que se cargan por cercanía, interiores, cielo y afueras |
| `people` | Personajes, ropa y animación |
| `core` | `Game` (navegación y opciones de carrera), `SaveSystem` (JSON local), vibración |
| `vehicle` | Ficha, registro, física (`vehicle`, `wheel`, `drivetrain`) y aspecto (`vehicle_visual`) |
| `track` | Datos y carga de pistas; `bake/` las construye fuera del juego |
| `race` | Parrilla, reglas, tiempos, grabación, fantasma, repetición y escena de carrera |
| `ai` | Piloto: línea, frenada, esquive, sobrepaso y recuperación |
| `input`, `camera` | Táctil/teclado/inclinación y cámaras |
| `weather`, `graphics`, `audio` | Clima, calidad, efectos y sonido |
| `ui` | Menús, HUD y controles en pantalla |

`data/life/*.json` tiene los precios, empleos, misiones, muebles y demás datos: se editan sin tocar código.

La ciudad sale siempre igual: `CityPlan` la genera con semillas fijas y el guardado solo anota lo que cambió. El teléfono y las tiendas son páginas de `LifeUI`; los eventos pasan por señales de `Life`.

Las viviendas se arman sobre una grilla de 1 m: `HomePlans` tiene los planos, `HomeFurnish` los amuebla, `HomeStyles` da los materiales y `HomeShell` levanta muros, escaleras y techo. La casa construida por el jugador (`HomeDesign`) usa el mismo camino, así que todo lo que funciona en una funciona en la otra.

La red es directa entre teléfonos (ENet, puertos UDP 24570 y 24571), sin servidores. Para encontrar partidas se pregunta dirección por dirección, porque iOS exige un permiso especial para difundir a toda la red.

La física corre a paso fijo y no depende de la parte visual: la IA maneja el mismo `Vehicle` que el jugador, con acelerador, freno y volante.

## Carga de la ciudad

`InstanceField` reparte el mobiliario en celdas de 50 m y dibuja solo las que la cámara puede ver: cerca con sombra y lejos sin ella. Lo que aparece en el borde del alcance crece de a poco (`grow.gdshaderinc`). Los conjuntos que cambian de contenido **no usan interpolación física**: al mezclar dos zonas, los objetos se deslizaban por la pantalla. Las colisiones y los interiores se arman de a uno por cuadro.

Para ver cuánto cuesta cada parte: `tests/dev/cpu.tscn` (tiempo de guiones al manejar) y el paso `prims` de `tests/dev/world.gd` (triángulos por grupo).

## Física

Cada rueda es un rayo con resorte, amortiguador y barra estabilizadora. El neumático combina deslizamiento lateral y longitudinal dentro de un círculo de agarre que depende de la carga, la superficie y el agua. El resto: curva de par, caja automática, reparto por tracción, aerodinámica y rodadura. Las ayudas (dirección, tracción, freno) se ajustan en el menú.

## Pistas

`tracks/<id>/layout.json` describe el trazado (puntos, ancho, peralte, túneles, puentes, entorno). El horneado genera `data.res` y `track.scn`. Después de tocar un trazado o `src/track/bake/`:

```bash
xvfb-run -a godot --path . --rendering-method mobile -s tools/bake_tracks.gd -- coastal_highway
```

Necesita un renderizador real: con `--headless` se pierden árboles y edificios, y el script se niega a correr. Con pantalla no hace falta `xvfb-run`.

## Gráficos

| Efecto | Cómo |
|---|---|
| Reflejos en asfalto mojado | SSR propio en `road_ssr.gdshader`; el renderizador Mobile no trae uno |
| Reflejos en autos | Sondas de reflexión; en Ultra, una en vivo |
| Oclusión ambiental | Horneada por vértice más sombra de contacto |
| Desenfoque de fondo | `dof.gdshader`, en menú y repetición |
| Desenfoque de movimiento, calor, lluvia en cámara | `post_fx` |
| Nitidez, aberración de lente, viñeta, grano y rayos de sol | `post.gdshader`, desde calidad Medio (rayos y lente desde Alto) |
| Corrección de color | Tabla 3D por hora del día, `color_grade.gd` |
| Fachadas de LED | 8 programas en `city_led.gdshaderinc`; cada torre elige el suyo en `CityGlow.led_of` |
| Luz y reflejos nocturnos de la calle | `CityGlow` hornea al cargar dos mapas chicos (brillo y color de fachada) que leen piso, personas, autos, árboles y agua. No usa luces reales |
| Farolas | Halo y haz en `lamp_halo.gdshader`; la luz sobre el piso se calcula en `city.gdshaderinc` |
| Semáforos | `signal_kit.gd`: la fase la calcula el shader con la misma fórmula que obedecen los autos |
| Drones y reflectores | `night_show.gd`; figuras en `data/life/drones.json` (`tools/gen_drones.py`) |
| Antialiasing | MSAA; cambia a SMAA cuando un efecto necesita la profundidad |
| Resolución | Dinámica según el tiempo de cuadro |
| Calidad Automática | `GraphicsSettings.level_for`: modelo de iPhone, o GPU y memoria en Android. Si no llega, baja un escalón y lo recuerda para la próxima vez; en el último, fija 30 FPS. En Android hay además un tope de píxeles por nivel (`BUDGET`), según la pantalla |

Godot no expone el trazado de rayos de Metal, así que no se usa.

## Estilo animé

- `Estilo` (`src/graphics/estilo.gd`, autoload) reemplaza cada `shaders/x.gdshader` por `shaders/anime/x.gdshader` antes de que algo lo cargue. Los materiales no se enteran: cambiar en Ajustes reescribe el código de los mismos sombreadores.
- La fuente es una sola: lo propio del estilo va en `#ifdef ANIME` dentro del sombreador normal. **Después de tocar uno, correr `python3 tools/estilo/variantes.py`**; la prueba automática avisa si quedó viejo.
- `toon.gdshaderinc`: luz de dos tonos, pinceladas (`pintar`), fotos aplanadas en pocas bandas (`plano`) y techo para los blancos (`tope`).
- Gente: `tools/build_vroid.py` y `tools/gente_anime.py`. Autos: `tools/autos_anime.py`. Árboles: `tools/estilo/arboles.py`. Hoshimi-chō: `tools/pueblito*.py` (mapa en `pueblito_plano.py`) y `src/open/via_town.gd`.
- Cuadros del menú y la carga: `tests/dev/figuras.tscn` + `tools/cine.py <fondos> <figuras> anime`.
- Al agregar sombreadores: `tests/dev/materiales.tscn` y `tests/dev/precarga.tscn`, para que el teléfono no compile ni cargue nada a mitad de una calle.

## Carteles

Todos salen de `tools/gen_signs.py`: texto grande en japonés y traducción chica al español. Los nombres de los locales están en `data/life/signs.json`; si agregás uno, corré el script para que la fuente recortada incluya sus caracteres.

## Android

El mismo proyecto se exporta con los perfiles `Android` (arm64) y `Android prueba` (x86_64, para el emulador). El botón atrás lo maneja `Game.go_back`. `.github/workflows/android.yml` compila, firma, verifica el APK y lo abre en un emulador.

## Sonidos

Todos están en `assets/audio`. Para cambiar uno, reemplazalo por otro **con el mismo nombre y formato**. Los motores son bucles `engine_<voz>_<rpm>_<on|off>.wav`, uno por régimen, con y sin acelerador. `tools/gen_audio.py` y `tools/gen_audio_world.py` regeneran los originales.

## Barrios reales

Cómo se generan Shibuya, Akihabara y Tokio, qué es real y qué es inventado: [`tools/shibuya/LEEME.md`](../tools/shibuya/LEEME.md). Las piezas de los pasillos salen de `tools/roji.py`.
