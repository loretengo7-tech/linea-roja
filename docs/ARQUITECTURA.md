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

La red es directa entre teléfonos (ENet, puertos UDP 24570 y 24571), sin servidores. Para encontrar partidas se pregunta dirección por dirección, porque iOS exige un permiso especial para difundir a toda la red.

La física corre a paso fijo y no depende de la parte visual: la IA maneja el mismo `Vehicle` que el jugador, con acelerador, freno y volante.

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
| Antialiasing | MSAA; cambia a SMAA cuando un efecto necesita la profundidad |
| Resolución | Dinámica según el tiempo de cuadro |

Godot no expone el trazado de rayos de Metal, así que no se usa.

## Sonidos

Todos están en `assets/audio`. Para cambiar uno, reemplazalo por otro **con el mismo nombre y formato**. Los motores son bucles `engine_<voz>_<rpm>_<on|off>.wav`, uno por régimen, con y sin acelerador. `tools/gen_audio.py` y `tools/gen_audio_world.py` regeneran los originales.
