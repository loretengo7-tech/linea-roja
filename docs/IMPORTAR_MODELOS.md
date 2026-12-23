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

## Muebles, objetos y calle

Son piezas con nombre dentro de `assets/models/furniture.glb`, `items.glb`, `street.glb` y `props.glb`. Para reemplazar una, abrí el GLB en Blender y conservá **el mismo nombre, el origen en el piso y las medidas en metros**. Las originales se generan con `tools/models/*.py`.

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
