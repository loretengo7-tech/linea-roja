#!/usr/bin/env python3
"""El pelo de Hoshi (modelo del dueño del proyecto): su malla, su degrade, sus estrellitas y sus cadenas de huesos.

    PYTHONPATH=CARPETA_CON_BPY python3 tools/build_vroid.py CARPETA_VRM assets/anime cuerpo f_hoshi cara f_hoshi      # CARPETA_VRM/estrella/m.glb es el VRM
    PYTHONPATH=CARPETA_CON_BPY python3 tools/estilo/hoshi_vrm.py CARPETA_VRM/estrella/m.glb      # -> assets/anime/pelo_hoshi.{glb,png,json}

El VRM no se guarda en el repositorio.
"""
import io, json
import numpy as np
from akari_vrm import Glb, R, VRM, lin, srg
import bpy
from PIL import Image
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from scipy.spatial import cKDTree

def cuello():
    """La sombra rosada pintada en el cuello y los hombros se suma a la de verdad: se aclara hacia el tono de la piel."""
    p = R / 'f_hoshi.png'; o = np.asarray(Image.open(p)).copy(); z = o[1024:1536, 1024:1536, :3] / 255.; n = len(z); piel = np.array([.965, .865, .835]); k = np.clip((z[..., 0] - z[..., 1] - .10) / .14, 0, 1)[..., None] * np.clip((n * .55 - np.arange(n)) / 40, 0, 1)[:, None, None] * .7
    o[1024:1536, 1024:1536, :3] = np.round((z * (1 - k) + piel * k) * 255); Image.fromarray(o).save(p, optimize=True)


v = Glb(VRM); g = v.g; N = g['nodes']; par = {c: i for i, n in enumerate(N) for c in n.get('children', [])}; pos = lambda i: np.array(N[i].get('translation', (0, 0, 0)), float) + (pos(par[i]) if i in par else 0)
G = np.array([-1, 1, -1.]); H = pos(next(i for i, n in enumerate(N) if n['name'] == 'J_Bip_C_Head')) * G; cad, de = [], {}
for i, n in enumerate(N):
    if not n['name'].startswith('Pelo_') or N[par[i]]['name'].startswith('Pelo_'): continue
    l = [i]
    while N[l[-1]].get('children'): l.append(N[l[-1]]['children'][0])
    b0 = 1 + sum(len(c) - 1 for c in cad)
    for k, h in enumerate(l): de[h] = b0 + min(k, len(l) - 2)
    cad.append([(pos(h) * G - H).round(4).tolist() for h in l])
LUGAR = {'Pelo': (0, 0, .5, 1), 'PeloNuca': (.5, 0, .5, .5), 'Flequillo': (.5, .5, .5, .5)}      # u, v, ancho y alto en la lamina
X, NN, U, J, W, T = [], [], [], [], [], []; o = 0; im = {}
for nd in N:
    if 'mesh' not in nd: continue
    tab = np.array([de.get(h, 0) for h in g['skins'][nd['skin']]['joints']])
    for q in g['meshes'][nd['mesh']]['primitives']:
        mt = g['materials'][q['material']]; nom = mt['name']
        if nom not in (*LUGAR, 'Estrellas'): continue
        A = q['attributes']; t = v.ver(q['indices']).reshape(-1, 3).astype(int); us, inv = np.unique(t, return_inverse=True); inv = inv.reshape(-1, 3); u = v.ver(A['TEXCOORD_0'])[us].astype(float); x = v.ver(A['POSITION'])[us] * G - H
        if nom == 'Estrellas': u = np.full_like(u, .5) * 0 + [.5 + 12 / 1024, 12 / 1024]
        else:
            k, l = connected_components(coo_matrix((np.ones(len(inv) * 2), (inv[:, [0, 1]].ravel(), inv[:, [1, 2]].ravel())), (len(us), len(us))), directed=False)
            for c in range(k):      # los mechones que se pasan del borde del dibujo se corren enteros
                z = l == c; u[z] -= np.maximum(u[z].max(0) - 1, 0); u[z] -= np.minimum(u[z].min(0), 0)
            a, b, w, h = LUGAR[nom]; u = np.stack([a + (.004 + .992 * u[:, 0].clip(0, 1)) * w, b + (.004 + .992 * u[:, 1].clip(0, 1)) * h], 1); im[nom] = g['images'][g['textures'][mt['pbrMetallicRoughness']['baseColorTexture']['index']]['source']]['bufferView']
        w = v.ver(A['WEIGHTS_0'])[us].astype(float); X.append(x); NN.append(v.ver(A['NORMAL'])[us] * G); U.append(u); J.append(tab[v.ver(A['JOINTS_0'])[us].astype(int)]); W.append(w / w.sum(1, keepdims=True)); T.append(inv + o); o += len(us)
X, NN, U, J, W, T = map(np.concatenate, (X, NN, U, J, W, T)); print('pelo', len(T), 'triangulos,', len(cad), 'cadenas de', sorted({len(c) for c in cad}), 'largos', [round(float(np.linalg.norm(np.diff(c, axis=0), axis=1).sum()), 2) for c in cad])


def menos(n):
    """La misma, reducida a n triangulos; los pesos y el dibujo salen de la entera."""
    bpy.ops.wm.read_factory_settings(use_empty=True); me = bpy.data.meshes.new('p'); me.from_pydata(X.tolist(), [], T.tolist()); me.uv_layers.new(name='u').data.foreach_set('uv', U[T].reshape(-1)); ob = bpy.data.objects.new('p', me); bpy.context.scene.collection.objects.link(ob)
    md = ob.modifiers.new('d', 'DECIMATE'); md.ratio = n / len(T); e = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).data; e.calc_loop_triangles(); F = np.array([t.loops[:] for t in e.loop_triangles]); P = np.array([e.vertices[l.vertex_index].co[:] for l in e.loops]); UU = np.array([d.uv[:] for d in e.uv_layers[0].data])
    K, inv = np.unique(np.c_[P, UU].round(5), axis=0, return_inverse=True); i = cKDTree(X).query(K[:, :3])[1]; return K[:, :3], NN[i], K[:, 3:], inv.ravel()[F], J[i], W[i]


mallas = [(X, NN, U, T, J, W), menos(2200)]
foto = lambda n: Image.open(io.BytesIO(bytes(v.B[g['bufferViews'][im[n]]['byteOffset']:g['bufferViews'][im[n]]['byteOffset'] + g['bufferViews'][im[n]]['byteLength']]))).convert('RGBA')
L = np.zeros((1024, 1024, 3)); piel = np.array(json.loads((R / 'f_hoshi.json').read_text())['ref']['5'])
for n, (a, b, w, h) in LUGAR.items():
    q = np.asarray(foto(n).resize((int(w * 1024), int(h * 1024)), Image.LANCZOS)) / 255.; al = q[..., 3:] if n == 'PeloNuca' else 1; L[int(b * 1024):int((b + h) * 1024), int(a * 1024):int((a + w) * 1024)] = lin(q[..., :3]) * al + piel * (1 - al)
L[:24, 512:536] = lin(np.array([245, 232, 200]) / 255.)
Image.fromarray((srg(L).clip(0, 1) * 255).round().astype(np.uint8)).convert('RGBA').save(R / 'pelo_hoshi.png', optimize=True)
s = Glb.__new__(Glb); s.B = bytearray(); s.g = {'asset': {'version': '2.0', 'generator': 'hoshi_vrm.py'}, 'scene': 0, 'scenes': [{'nodes': [0, 1]}], 'nodes': [], 'meshes': [], 'materials': [{'name': 'P_hero', 'doubleSided': True, 'pbrMetallicRoughness': {'metallicFactor': 0, 'roughnessFactor': .5}}], 'accessors': [], 'bufferViews': []}
for i, (x, n, u, f, jj, w) in enumerate(mallas):
    x = x.astype('<f4'); n = n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-9); w = w / w.sum(1, keepdims=True)
    at = {'POSITION': s.mete(x, 'VEC3', 5126, min=x.min(0).tolist(), max=x.max(0).tolist()), 'NORMAL': s.mete(n.astype('<f4'), 'VEC3', 5126), 'TEXCOORD_0': s.mete(u.astype('<f4'), 'VEC2', 5126), 'COLOR_0': s.mete(np.tile(np.array([32768, 0, 0, 65535], '<u2'), (len(x), 1)), 'VEC4', 5123, normalized=True), 'JOINTS_0': s.mete(jj.astype('<u2'), 'VEC4', 5123), 'WEIGHTS_0': s.mete(w.astype('<f4'), 'VEC4', 5126)}
    s.g['meshes'].append({'name': f'Hair_LOD{i}', 'primitives': [{'attributes': at, 'indices': s.mete(f.reshape(-1).astype('<u4'), 'SCALAR', 5125), 'material': 0}]}); s.g['nodes'].append({'mesh': i, 'name': f'Hair_LOD{i}'})
s.guarda(R / 'pelo_hoshi.glb'); (R / 'pelo_hoshi.json').write_text(json.dumps({'propio': True, 'ref': L[:, :512].reshape(-1, 3).mean(0).round(3).tolist(), 'top': float(X[:, 1].max()), 'cortas': .17, 'cadenas': cad})); print('OK pelo_hoshi', [len(m[3]) for m in mallas])
cuello()
