"""Piedras de rio de verdad para arroyos, bosque y playa: assets/anime/bosque/rocas.glb y su hoja (color y relieve).
Fuente: «Lowpoly Rocks - Free Download», de norgeotloic (Sketchfab c5da5675001f4bec9ecfbc8343453417, CC BY 4.0).
Uso: PYTHONPATH=<donde esta bpy> python3 tools/rocas.py <lowpoly_rocks.glb>
Cada piedra toma el tamaño de la que reemplaza, asi nada de lo que ya estaba puesto cambia de lugar. UV.x + 2 = va en la hoja de piedras."""
import os, sys, bpy, bmesh
import numpy as np
from mathutils import Matrix, Vector
A = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "anime", "bosque")
# nombre: (piedra del paquete, medio ancho x, alto, medio ancho z, triangulos; 0 = suavizada)
SON = {"roca": ("rock020", .50, .64, .48, 130), "roca_b": ("rock046", .80, 1.62, .78, 0), "roca_c": ("rock013", .40, .48, .38, 90), "roca_d": ("rock080", .60, 1.02, .54, 0),
       "canto": ("rock073", .28, .30, .25, 56), "canto_b": ("rock017", .38, .31, .35, 60), "canto_c": ("rock088", .38, .52, .45, 60)}
HONDO = 0.16      # cuanto se hunde en el piso, de su alto
L = 256
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=sys.argv[-1])
hojas = [np.zeros((L * 2, L * 4, 4), np.float32) for _ in range(2)]; hojas[1][:] = (.5, .5, 1, 1)
sale = []
for i, (n, (de, mx, al, mz, tri)) in enumerate(SON.items()):
    o = next(q for q in bpy.data.objects if q.type == "MESH" and q.name.startswith(de))
    mt = o.data.materials[0]; nt = mt.node_tree; col = nor = None
    for l in nt.links:
        if l.to_socket.name == "Base Color" and l.from_node.type == "TEX_IMAGE": col = l.from_node.image
        if l.to_node.type == "NORMAL_MAP" and l.from_node.type == "TEX_IMAGE": nor = l.from_node.image
    for h, im in zip(hojas, (col, nor)):
        if im is None: print("sin foto", n); continue
        w, k = im.size; p = np.array(im.pixels[:], np.float32).reshape(k, w, 4); assert w == L and k == L
        h[(i // 4) * L:(i // 4 + 1) * L, (i % 4) * L:(i % 4 + 1) * L] = p
    me = o.data.copy(); q = bpy.data.objects.new(n, me); bpy.context.scene.collection.objects.link(q)
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
    bm.to_mesh(me); bm.free()
    m = q.modifiers.new("m", "SUBSURF" if tri == 0 else "DECIMATE")
    if tri == 0: m.levels = m.render_levels = 1
    else: m.ratio = tri / len(me.polygons)
    dg = bpy.context.evaluated_depsgraph_get(); me = bpy.data.meshes.new_from_object(q.evaluated_get(dg)); q.modifiers.clear(); q.data = me
    v = np.array([list(p.co) for p in me.vertices]); a, b = v.min(0), v.max(0)
    ejes = np.argsort(-(b - a))       # la parte mas larga acostada; en las altas, parada
    alto = al / (2 * mx) > 0.8
    ex, ez, ey = (ejes[1], ejes[2], ejes[0]) if alto else (ejes[0], ejes[1], ejes[2])
    c = (a + b) / 2; R = np.zeros((3, 3)); R[0, ex] = 1; R[1, ez] = 1; R[2, ey] = 1
    if np.linalg.det(R) < 0: R[1] *= -1
    w = (v - c) @ R.T; t = np.abs(w).max(0); h = al / (1 - HONDO)
    w = w / t * np.array([mx, mz, h / 2]); w[:, 2] += h / 2 - h * HONDO
    for p, x in zip(me.vertices, w): p.co = Vector(x)
    uv = me.uv_layers.active.data
    for u in uv: x, y = u.uv; u.uv = ((np.clip(x, .004, .996) + i % 4) / 4 + 2, (np.clip(y, .004, .996) + i // 4) / 2)
    for f in me.polygons: f.use_smooth = True
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.triangulate(bm, faces=bm.faces); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    for k in list(me.color_attributes): me.color_attributes.remove(k)
    mat = bpy.data.materials.new(n); me.materials.clear(); me.materials.append(mat); print(n, de, len(me.polygons)); sale.append(q)
for n, h, cs in (("rocas", hojas[0], "sRGB"), ("rocas_n", hojas[1], "Non-Color")):
    im = bpy.data.images.new(n, L * 4, L * 2); im.colorspace_settings.name = cs; im.pixels.foreach_set(h.ravel()); im.file_format = "PNG"; im.filepath_raw = "/tmp/%s.png" % n; im.save()
bpy.ops.object.select_all(action="DESELECT")
for q in sale: q.select_set(True)
bpy.ops.export_scene.gltf(filepath=os.path.join(A, "rocas.glb"), use_selection=True, export_yup=True, export_materials="EXPORT", export_image_format="NONE", export_vertex_color="NONE")
from PIL import Image
for n in ("rocas", "rocas_n"): Image.open("/tmp/%s.png" % n).convert("RGB").save(os.path.join(A, n + ".webp"), quality=90, method=6)
