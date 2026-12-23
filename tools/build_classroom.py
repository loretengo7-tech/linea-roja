#!/usr/bin/env python3
"""Aula anime: OBJ con luz horneada -> una sola malla con atlas (assets/models/classroom.glb + classroom_c.jpg).
Uso: python3 -I tools/build_classroom.py <carpeta con 'anime school.obj'> assets/models"""
import bpy, sys, os, re
from PIL import Image, ImageOps
src, out = sys.argv[1], sys.argv[2]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.wm.obj_import(filepath=os.path.join(src, 'anime school.obj'))
S = 0.36
tex, cur = {}, None
for l in open(os.path.join(src, 'anime school.mtl'), encoding='utf-8', errors='replace'):
    if l.startswith('newmtl '): cur = l[7:].strip()
    elif l.startswith('map_Kd '): tex[cur] = l[7:].strip()
SIZE = {'sten.png': 1024, 'St1.png': 1024, 'Floare.png': 512, 'Sky Anime Landscape [Scenery - Background] 53.jpg': 512}
TARGET = {'Material.055': 15000, 'Material.054': 9000, 'Material.015': 5000, 'Material.008': 2500}
slots, x, y, rowh = {}, 0, 0, 0
names = sorted({t for t in tex.values() if os.path.exists(os.path.join(src, t))}, key=lambda n: -SIZE.get(n, 256))
W, H = 2048, 5120
atlas = Image.new('RGB', (W, H), (60, 58, 40))
for n in names:
    s = SIZE.get(n, 256 if n not in ('Stor.png', 'St3.png', 'Gak.png', 'Books.png', 'st2.png') else 512)
    if x + s > W: x, y, rowh = 0, y + rowh, 0
    im = Image.open(os.path.join(src, n)).convert('RGBA')
    base = Image.new('RGBA', im.size, (62, 60, 42, 255)); base.alpha_composite(im)
    atlas.paste(base.convert('RGB').resize((s, s), Image.LANCZOS), (x, y))
    slots[n] = (x, y, s); x += s; rowh = max(rowh, s)
H2 = 1 << (y + rowh - 1).bit_length(); assert y + rowh <= H, (y, rowh)
atlas = atlas.crop((0, 0, W, y + rowh)); H = y + rowh
print('atlas', atlas.size)
keep = []
for o in list(bpy.data.objects):
    if o.type != 'MESH': continue
    m = o.data.materials[0].name if o.data.materials else ''
    if m not in tex or tex[m] not in slots:       # regatones y tornillos: negro liso, sin aporte
        bpy.data.objects.remove(o); continue
    bpy.context.view_layer.objects.active = o
    n = len(o.data.polygons)
    o.data.materials.clear()
    if m in TARGET:
        d = o.modifiers.new('d', 'DECIMATE'); tris = sum(len(p.vertices) - 2 for p in o.data.polygons)
        d.ratio = TARGET[m] / tris
        bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
        bpy.ops.object.modifier_apply(modifier='d')
    X, Y, s = slots[tex[m]]
    uv = o.data.uv_layers.active.data
    e = 1.5 / s
    for l in uv:
        u, v = min(max(l.uv[0], e), 1 - e), min(max(l.uv[1], e), 1 - e)
        l.uv = ((X + u * s) / W, 1 - (Y + (1 - v) * s) / H)
    if m == 'Material.004':                      # paisaje: mas cerca de las ventanas y del tamano justo
        me = o.data
        for v in me.vertices:
            p = o.matrix_world @ v.co
            p.x = 10.2; p.y = -6.4 + (p.y + 7.3) * 0.62; p.z = 3.4 + (p.z - 14) * 0.62
            v.co = o.matrix_world.inverted() @ p
    keep.append(o)
bpy.ops.object.select_all(action='DESELECT')
for o in keep: o.select_set(True)
bpy.context.view_layer.objects.active = keep[0]
bpy.ops.object.join()
o = bpy.context.object; o.name = 'classroom'
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
import bmesh
bm = bmesh.new(); bm.from_mesh(o.data)
for co, no in (((-13.1, 0, 0), (-1, 0, 0)), ((0, -19.3, 0), (0, -1, 0)), ((0, 6.2, 0), (0, 1, 0))):
    bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=co, plane_no=no, clear_outer=True)
for v in bm.verts:
    v.co = ((v.co.x + 12.93) * S, (v.co.y + 18.8) * S, (v.co.z + 0.95) * S)      # origen: esquina del pizarron, junto a la puerta
bm.to_mesh(o.data)
m = bpy.data.materials.new('LR_classroom'); o.data.materials.clear(); o.data.materials.append(m)
c = [v.co for v in o.data.vertices]
print('OK', sum(len(p.vertices) - 2 for p in o.data.polygons), [round(min(v[i] for v in c), 2) for i in range(3)], [round(max(v[i] for v in c), 2) for i in range(3)])
for a in list(o.data.color_attributes): o.data.color_attributes.remove(a)
atlas.save(os.path.join(out, 'classroom_c.jpg'), quality=92)
bpy.ops.export_scene.gltf(filepath=os.path.join(out, 'classroom.glb'), export_format='GLB', export_materials='EXPORT', export_normals=False, export_yup=True, use_selection=True)
