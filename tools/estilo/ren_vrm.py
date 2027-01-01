#!/usr/bin/env python3
"""El pelo de Ren (el prota hombre, modelo del dueño): su malla reducida, el rapado de los costados, el aro y 14 cadenas cortas.

    PYTHONPATH=CARPETA_CON_BPY python3 tools/build_vroid.py CARPETA_VRM assets/anime cuerpo m_ren cara m_ren      # CARPETA_VRM/ren/m.glb es el VRM
    PYTHONPATH=CARPETA_CON_BPY python3 tools/estilo/ren_vrm.py CARPETA_VRM/ren/m.glb      # -> assets/anime/pelo_ren.{glb,png,json}

El VRM no se guarda en el repositorio. Trae los huesos del pelo pero la malla va toda a la cabeza: aca cada mechon se reparte entre la raiz y la cadena mas cercana.
"""
import io, json
import numpy as np
from akari_vrm import Glb, R, VRM, lin, srg
import bpy
from PIL import Image
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from scipy.spatial import cKDTree

v = Glb(VRM); g = v.g; N = g['nodes']; par = {c: i for i, n in enumerate(N) for c in n.get('children', [])}; pos = lambda i: np.array(N[i].get('translation', (0, 0, 0)), float) + (pos(par[i]) if i in par else 0)
G = np.array([-1, 1, -1.]); H = pos(next(i for i, n in enumerate(N) if n['name'] == 'J_Bip_C_Head')) * G; cad = []
for i, n in enumerate(N):
    if not n['name'].startswith('HairJoint') or N[par[i]]['name'].startswith('HairJoint'): continue
    l = [i]
    while N[l[-1]].get('children'): l.append(N[l[-1]]['children'][0])
    cad.append([(pos(h) * G - H).round(4).tolist() for h in l])
b0 = np.cumsum([1] + [len(c) - 1 for c in cad])
LUGAR = {'Pelo': (0, 0, .5, 1), 'Rapado': (.5, .5, .5, .5)}; X, NN, U, J, W, T, K = [], [], [], [], [], [], []; o = 0; im = {}
for nd in N:
    if 'mesh' not in nd: continue
    for q in g['meshes'][nd['mesh']]['primitives']:
        mt = g['materials'][q['material']]; nom = mt['name']
        if nom not in (*LUGAR, 'Metal'): continue
        A = q['attributes']; us, inv = np.unique(v.ver(q['indices']).astype(int), return_inverse=True); inv = inv.reshape(-1, 3); u = v.ver(A['TEXCOORD_0'])[us].astype(float); x = v.ver(A['POSITION'])[us] * G - H; jj = np.zeros((len(x), 4), int); w = np.tile([1., 0, 0, 0], (len(x), 1))
        if nom == 'Metal': u = np.full_like(u, .5) * 0 + [.5 + 12 / 1024, 12 / 1024]
        else: a, b, c, h = LUGAR[nom]; u = np.stack([a + (.004 + .992 * u[:, 0].clip(0, 1)) * c, b + (.004 + .992 * u[:, 1].clip(0, 1)) * h], 1); im[nom] = g['images'][g['textures'][mt['pbrMetallicRoughness']['baseColorTexture']['index']]['source']]['bufferView']
        if nom == 'Pelo':
            s = np.unique(x.round(5), axis=0, return_inverse=True)[1].ravel(); e = s[inv]; n, l = connected_components(coo_matrix((np.ones(len(e) * 2), (e[:, [0, 1]].ravel(), e[:, [1, 2]].ravel())), (s.max() + 1,) * 2), directed=False); l = l[s]; cen = np.array([0, .09, 0]); largos = []
            for m in range(n):
                z = np.flatnonzero(l == m); d = np.linalg.norm(x[z] - cen, axis=1); p = x[z[d.argmax()]]; r = x[z[d.argmin()]]; L = np.linalg.norm(x[z] - r, axis=1); largos.append(L.max())
                if L.max() < .045: continue
                k = int(np.argmin([min(np.linalg.norm(p - c[-1]), np.linalg.norm(p - c[-2])) for c in cad])); t = np.clip((L / L.max() - .35) / .65, 0, 1); t = t * t * (3 - 2 * t) * .75; u2 = np.clip(L / L.max() * 2 - 1, 0, 1) if len(cad[k]) > 2 else np.zeros(len(z))
                jj[z, 1] = b0[k]; jj[z, 2] = b0[k] + min(1, len(cad[k]) - 2); w[z, 0] = 1 - t; w[z, 1] = t * (1 - u2); w[z, 2] = t * u2
            print(n, 'mechones, largos', np.percentile(largos, [5, 50, 95]).round(3))
        X.append(x); NN.append(v.ver(A['NORMAL'])[us] * G); U.append(u); J.append(jj); W.append(w); T.append(inv + o); K.append(np.full(len(inv), nom == 'Pelo')); o += len(us)
X, NN, U, J, W, T, K = map(np.concatenate, (X, NN, U, J, W, T, K)); print('pelo', len(T), 'triangulos')


def menos(n):
    """La misma, reducida a n triangulos (el rapado queda entero); los pesos salen de la entera."""
    bpy.ops.wm.read_factory_settings(use_empty=True); S = T[K]; me = bpy.data.meshes.new('p'); me.from_pydata(X.tolist(), [], S.tolist()); me.uv_layers.new(name='u').data.foreach_set('uv', U[S].reshape(-1)); ob = bpy.data.objects.new('p', me); bpy.context.scene.collection.objects.link(ob); bpy.context.view_layer.objects.active = ob; ob.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.remove_doubles(threshold=2e-5); bpy.ops.object.mode_set(mode='OBJECT')
    md = ob.modifiers.new('d', 'DECIMATE'); md.ratio = n / len(me.polygons); e = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).data; e.calc_loop_triangles(); F = np.array([t.loops[:] for t in e.loop_triangles]); P = np.array([e.vertices[l.vertex_index].co[:] for l in e.loops]); UU = np.array([d.uv[:] for d in e.uv_layers[0].data])
    R_ = T[~K]; ix = np.unique(R_); P = np.concatenate([P, X[ix]]); UU = np.concatenate([UU, U[ix]]); F = np.concatenate([F, np.searchsorted(ix, R_) + len(e.loops)])
    C, inv = np.unique(np.c_[P, UU].round(5), axis=0, return_inverse=True); i = cKDTree(X).query(C[:, :3])[1]; return C[:, :3], NN[i], C[:, 3:], inv.ravel()[F], J[i], W[i]


mallas = [menos(11000), menos(1700)]
foto = lambda n: Image.open(io.BytesIO(bytes(v.B[g['bufferViews'][im[n]]['byteOffset']:g['bufferViews'][im[n]]['byteOffset'] + g['bufferViews'][im[n]]['byteLength']]))).convert('RGB')
L = np.zeros((1024, 1024, 3))
for n, (a, b, w, h) in LUGAR.items(): L[int(b * 1024):int((b + h) * 1024), int(a * 1024):int((a + w) * 1024)] = lin(np.asarray(foto(n).resize((int(w * 1024), int(h * 1024)), Image.LANCZOS)) / 255.)
L[:24, 512:536] = lin(np.array([213, 208, 201]) / 255.)
Image.fromarray((srg(L).clip(0, 1) * 255).round().astype(np.uint8)).convert('RGBA').save(R / 'pelo_ren.png', optimize=True)
s = Glb.__new__(Glb); s.B = bytearray(); s.g = {'asset': {'version': '2.0', 'generator': 'ren_vrm.py'}, 'scene': 0, 'scenes': [{'nodes': [0, 1]}], 'nodes': [], 'meshes': [], 'materials': [{'name': 'P_hero', 'doubleSided': True, 'pbrMetallicRoughness': {'metallicFactor': 0, 'roughnessFactor': .5}}], 'accessors': [], 'bufferViews': []}
for i, (x, n, u, f, jj, w) in enumerate(mallas):
    x = x.astype('<f4'); n = n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-9); w = w / w.sum(1, keepdims=True)
    at = {'POSITION': s.mete(x, 'VEC3', 5126, min=x.min(0).tolist(), max=x.max(0).tolist()), 'NORMAL': s.mete(n.astype('<f4'), 'VEC3', 5126), 'TEXCOORD_0': s.mete(u.astype('<f4'), 'VEC2', 5126), 'COLOR_0': s.mete(np.tile(np.array([32768, 0, 0, 65535], '<u2'), (len(x), 1)), 'VEC4', 5123, normalized=True), 'JOINTS_0': s.mete(jj.astype('<u2'), 'VEC4', 5123), 'WEIGHTS_0': s.mete(w.astype('<f4'), 'VEC4', 5126)}
    s.g['meshes'].append({'name': f'Hair_LOD{i}', 'primitives': [{'attributes': at, 'indices': s.mete(f.reshape(-1).astype('<u4'), 'SCALAR', 5125), 'material': 0}]}); s.g['nodes'].append({'mesh': i, 'name': f'Hair_LOD{i}'})
s.guarda(R / 'pelo_ren.glb'); (R / 'pelo_ren.json').write_text(json.dumps({'propio': True, 'ref': L[:, :512].reshape(-1, 3).mean(0).round(4).tolist(), 'top': float(X[:, 1].max()), 'cortas': 1.0, 'cadenas': cad})); print('OK pelo_ren', [len(m[3]) for m in mallas])
