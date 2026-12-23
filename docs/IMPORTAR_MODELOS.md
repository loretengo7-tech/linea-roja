# Cambiar o agregar modelos

Para autos, ver [IMPORTAR_AUTOS.md](IMPORTAR_AUTOS.md). Las herramientas usan Blender como módulo:

```bash
pip install bpy numpy pillow
```

Después de cualquier cambio, importá y revisá:

```bash
godot --headless --path . --import
```

```bash
godot --headless --path . res://tests/check_scripts.tscn
```

## Personajes

Acepta GLB, FBX u OBJ de una persona en pose T o A.

1. Agregá una entrada en `HEROES`, dentro de `tools/build_hero.py`: altura, articulaciones (fracción de la altura) y qué material es torso, pantalón, calzado, pelo o piel.
2. Convertilo:

```bash
python3 -I tools/build_hero.py mi_personaje modelo.glb assets/heroes
```

3. Sumalo a la lista `HEROES` de `src/people/look.gd`.

El personaje usa las animaciones del juego. La ropa pintada sobre el cuerpo solo cambia de color; no se puede sacar ni reemplazar por otra prenda.

Si el modelo trae la ropa en objetos separados, se puede poner y sacar por piezas: `parts` las reparte en mallas (`Cape`, `Extra`, `Dress`, `Home`) y `cape`, `extra` y `home` en `look.gd` les ponen nombre en el armario. Frieren es el ejemplo. Si las manos se meten en una pollera o en ropa suelta, `open` separa los brazos los grados que indiques.

## Muebles, objetos y calle

Para reemplazar una pieza, dejá tu modelo en `assets/models/custom/<nombre>.glb`: tiene prioridad sobre el original. Conservá **el mismo nombre, el origen en el piso y las medidas en metros**. Los nombres de los muebles son las claves de `data/life/furniture.json`.

Los muebles originales están empaquetados en `assets/models/furniture.bin`; los objetos y la calle, en `items.glb`, `street.glb` y `props.glb`. Se generan con `tools/models/*.py`.

Un mueble nuevo necesita además su ficha (nombre, precio, categoría) en `data/life/furniture.json`, con el mismo nombre que la pieza.

## Aula

```bash
python3 -I tools/build_classroom.py carpeta_del_modelo assets/models
```

## Peso recomendado

| Cosa | Triángulos |
|---|---|
| Personaje principal | 12.000 a 26.000 |
| Mueble | hasta 3.000 |
| Objeto chico | hasta 800 |

Anotá autor, enlace y licencia en `LICENCIAS.md`.
