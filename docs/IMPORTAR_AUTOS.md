# Agregar un auto

Un auto es una carpeta `vehicles/<id>/` con `model.glb` y `vehicle.tres`. El juego la detecta sola: no hay que tocar código.

Hay un camino automático que acepta **GLB, GLTF, FBX y OBJ**, separa ruedas y materiales, reduce triángulos en tres niveles y calcula la oclusión.

## 1. Preparar

```bash
pip install bpy numpy
```

`bpy` es Blender como módulo de Python; pide la versión de Python que indique su página en PyPI. Conviene una carpeta con el modelo y sus texturas.

## 2. Ver qué contiene el modelo

```bash
python3 tools/inspect_model.py mi_auto.glb
```

Muestra cada `objeto::material` con sus triángulos, y el tamaño total por eje.

## 3. Escribir las reglas

Copiá `tools/car_specs/laferrari.json` como `tools/car_specs/<id>.json` y adaptalo:

| Campo | Significado |
|---|---|
| `id` | Nombre de la carpeta, sin espacios |
| `forward` | Eje hacia donde apunta la trompa en Blender: `+Y`, `-Y`, `+X` o `-X` |
| `length` | Largo real en metros. Fija la escala |
| `rules` | Lista de reglas. Gana la primera cuyo `match` (expresión regular) coincide con `objeto::material` |
| `ratios` | Fracción de triángulos que se conserva por material |

Cada regla tiene `part` (`body`, `wheel` gira, `hub` acompaña sin girar) y `role`:

| Rol | Uso |
|---|---|
| `paint` | Carrocería, toma el color elegido en el garaje |
| `paint2` | Segundo color fijo |
| `rim` | Llantas, color elegible |
| `carbon`, `metal`, `trim`, `rubber` | Fibra, metal, plásticos e interior, goma |
| `glass`, `lightglass` | Vidrios, cristal de faros |
| `headlight`, `taillight` | Se encienden con las luces y el freno |
| `tex_*` | Material con textura, declarado en `textures` |
| `drop` | No se exporta |

La última regla debería ser `{"match": ".", "role": "trim", "part": "body"}` para lo que quede.

## 4. Convertir

```bash
python3 tools/import_car.py tools/car_specs/mi_auto.json mi_auto.glb
```

Crea `model.glb` y `geometry.json` (ejes, radios y tamaño medidos del modelo).

## 5. Crear la ficha

```bash
python3 tools/new_car.py mi_auto "Marca" "Modelo" 400 1550 rwd
```

Los números son potencia en kW y peso en kg; la tracción es `rwd`, `awd` o `fwd`. Después abrí `vehicles/mi_auto/vehicle.tres` en Godot y ajustá en el inspector marcha, frenos, agarre, voz del motor (`v8`, `v12`, `i6`, `gt3`) y cámaras. Cada campo está explicado en `src/vehicle/vehicle_config.gd`.

## 6. Comprobar

```bash
godot --headless --path . --import
```

```bash
godot --headless --path . res://tests/ai_race.tscn -- pro_raceway 1 clear mi_auto 1
```

El segundo comando corre una vuelta con el auto nuevo e informa si todos terminan.

## Problemas comunes

- **Auto de costado o al revés:** cambiá `forward`.
- **Ruedas fijas o que orbitan:** alguna pieza de rueda quedó como `body`, o una de carrocería como `wheel`.
- **La cámara de capó corta la carrocería:** subí o adelantá `hood_camera`.
- **Interior sin detalle:** poné `has_interior = false` y la cámara interior pasa al capó.
- **Demasiados triángulos:** el objetivo del nivel cercano es 60.000 a 90.000. Bajá `ratios`.
- Respetá la licencia del modelo y anotala en `LICENCIAS.md`.
