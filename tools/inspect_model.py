#!/usr/bin/env python3
"""Lista objeto::material de un modelo, con triangulos y tamaño: es lo que se usa en las reglas del spec.

    python3 tools/inspect_model.py modelo.glb
"""
import sys
import bpy

src = sys.argv[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
ext = src.lower().rsplit('.', 1)[-1]
if ext == 'fbx':
    bpy.ops.import_scene.fbx(filepath=src)
elif ext == 'obj':
    bpy.ops.wm.obj_import(filepath=src)
else:
    bpy.ops.import_scene.gltf(filepath=src)
rows, lo, hi = {}, [1e9] * 3, [-1e9] * 3
for o in bpy.context.scene.objects:
    if o.type != 'MESH':
        continue
    for v in o.data.vertices:
        p = o.matrix_world @ v.co
        lo = [min(a, b) for a, b in zip(lo, p)]
        hi = [max(a, b) for a, b in zip(hi, p)]
    for p in o.data.polygons:
        m = o.data.materials[p.material_index] if len(o.data.materials) else None
        k = f"{o.name}::{m.name if m else ''}"
        rows[k] = rows.get(k, 0) + len(p.vertices) - 2
for k, n in sorted(rows.items(), key=lambda r: -r[1]):
    print(f'{n:9d}  {k}')
print('Tamaño X Y Z:', [round(b - a, 3) for a, b in zip(lo, hi)], ' triangulos:', sum(rows.values()))
