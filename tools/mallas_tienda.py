"""Frutas, panes y herramientas de Poly Haven (CC0) simplificadas para las tiendas: tools/models/fuente/tienda.npz con mallas de pocos
triangulos y su textura chica. Uso: python3 -I tools/mallas_tienda.py <carpeta con ph/ y ph2/>   (necesita bpy)"""
import bpy, bmesh, glob, io, math, os, sys
import numpy as np
from PIL import Image
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); L = os.path.abspath(sys.argv[1])
# nombre: modelo, triangulos, lado de la textura, giro (x, y, z) en grados, objeto suelto
M = dict(manzana=('food_apple_01', 52, 128, (0, 0, 0)), palta=('food_avocado_01', 44, 128, (90, 0, 0)), limon=('lemon', 40, 128, (90, 0, 0)), lima=('food_lime_01', 34, 128, (0, 90, 0)), kiwi=('food_kiwi_01', 32, 128, (0, 90, 0)), granada=('food_pomegranate_01', 56, 128, (0, 0, 0)), lichi=('food_lychee_01', 26, 128, (0, 0, 0)),
         cebolla=('yellow_onion', 50, 128, (0, 0, 0)), batata=('sweet_potato', 44, 128, (0, 0, 0)), jengibre=('food_ginger_01', 130, 128, (0, 0, 0)), banana=('bananas', 260, 256, (0, 0, 0)), croissant=('croissant', 96, 128, (0, 0, 0)), torta_z=('carrot_cake', 260, 256, (0, 0, 0)), torta_c=('strawberry_chocolate_cake', 320, 256, (0, 0, 0)), pancitos=('hamburger_buns', 100, 128, (0, 0, 0)),
         taladro=('Drill_01', 420, 256, None), serrucho=('handsaw_wood', 150, 256, None), martillo=('cross_pein_hammer', 170, 128, None), martillo_m=('wooden_hammer_01', 150, 128, None), llave_c=('pipe_wrench', 260, 128, None), llave=('combination_wrench', 140, 128, None), llave_a=('adjustable_wrench', 220, 128, None), destor=('screwdriver', 110, 128, None), pinza=('pliers', 240, 128, None), metro=('measuring_tape_01', 160, 128, None), hacha=('wooden_axe', 170, 128, None), caja_h=('metal_toolbox', 420, 256, (0, 0, 0)), aceitera=('small_oil_can_01', 220, 128, (0, 0, 0)))
out = {}
for name, (src, target, px, rot) in M.items():
    bpy.ops.wm.read_factory_settings(use_empty=True); p = [q for q in (f'{L}/ph/{src}/{src}.gltf', f'{L}/ph2/{src}/{src}.gltf') if os.path.exists(q)][0]; bpy.ops.import_scene.gltf(filepath=p); obs = sorted([o for o in bpy.data.objects if o.type == 'MESH'], key=lambda o: -len(o.data.polygons)); bpy.context.view_layer.update()
    if name in ('banana', 'lichi', 'llave', 'destor', 'pinza', 'pancitos') and len(obs) > 1: obs = obs[:1]
    tot = sum(len(o.data.polygons) for o in obs); P, N, U = [], [], []; img = None
    for o in obs:
        me = o.data; b = bmesh.new(); b.from_mesh(me); bmesh.ops.remove_doubles(b, verts=b.verts, dist=2e-5 * max(o.dimensions) / max(max(o.scale), 1e-9)); b.to_mesh(me); b.free(); me.calc_loop_triangles(); n = len(me.loop_triangles); d = o.modifiers.new('d', 'DECIMATE'); d.ratio = min(1, max(12, target * n / max(tot, 1) / max(1, n / len(me.polygons))) / n); me = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); me.calc_loop_triangles(); W = np.array(o.matrix_world)
        for t in me.loop_triangles:
            for l in t.loops: v = me.vertices[me.loops[l].vertex_index].co; P.append(W[:3, :3] @ np.array(v) + W[:3, 3]); q = np.linalg.inv(W[:3, :3]).T @ np.array(me.corner_normals[l].vector); N.append(q / max(np.linalg.norm(q), 1e-9)); U.append(me.uv_layers[0].data[l].uv[:] if me.uv_layers else (0, 0))
        if img is None:
            for m in o.data.materials:
                for nd in m.node_tree.nodes:
                    if nd.type == 'TEX_IMAGE' and nd.image and 'diff' in nd.image.filepath: img = bpy.path.abspath(nd.image.filepath)
    P, N, U = np.array(P), np.array(N), np.array(U) % 1.00001; P = P[:, [0, 2, 1]] * (1, 1, -1); N = N[:, [0, 2, 1]] * (1, 1, -1)      # al sistema del juego: y arriba, +z al frente
    if rot is None:      # herramienta: lo mas fino hacia el frente y lo mas largo en vertical
        e = np.argsort(np.ptp(P, axis=0)); A = np.zeros((3, 3)); A[0, e[1]] = 1; A[1, e[2]] = 1; A[2, e[0]] = 1
        if np.linalg.det(A) < 0: A[0] *= -1
    else:
        rx, ry, rz = [math.radians(v) for v in rot]; A = np.array([[math.cos(rz), -math.sin(rz), 0], [math.sin(rz), math.cos(rz), 0], [0, 0, 1]]) @ np.array([[math.cos(ry), 0, math.sin(ry)], [0, 1, 0], [-math.sin(ry), 0, math.cos(ry)]]) @ np.array([[1, 0, 0], [0, math.cos(rx), -math.sin(rx)], [0, math.sin(rx), math.cos(rx)]])
    P, N = P @ A.T, N @ A.T; lo, hi = P.min(0), P.max(0); P -= [(lo[0] + hi[0]) / 2, lo[1], (lo[2] + hi[2]) / 2]; im = Image.open(img).convert('RGB').resize((px, px), Image.LANCZOS); f = io.BytesIO(); im.save(f, 'WEBP', quality=90)
    out[name + '_v'] = np.hstack([P, N, U]).astype('f4'); out[name + '_t'] = np.frombuffer(f.getvalue(), 'u1'); print(name, len(P) // 3, 'tri', np.round(hi - lo, 3), flush=True)
np.savez_compressed(R + '/tools/models/fuente/tienda.npz', **out)
