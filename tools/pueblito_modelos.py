#!/usr/bin/env python3
"""Aliviana para el celular los edificios bajados de Sketchfab (creditos en LICENCIAS.md) y les pinta la textura.
Uso: python3 -I tools/pueblito_modelos.py CARPETA id [id...]    (CARPETA/<id>/m.glb; necesita bpy)
Sale assets/anime/pueblo/<id>.glb + <id>_<n>.webp. Superficie "t<n>": usa esa textura; "c": color por vertice. COLOR.a = 0 si da luz."""
import sys, os, json, struct, re
import numpy as np
from PIL import Image, ImageFilter
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), 'estilo'))
from leer_glb import leer
import bpy
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + '/assets/anime/pueblo/'
# id: triangulos, escala, giro en planta, tamaño de textura, saturacion, cuanto se recorta el frente (calle propia del modelo)
D = {'inakaya': (15000, 1.0, 0, 2048, 1.35, None), 'panaderia': (9000, 1.0, 0, 512, 1.2, None), 'callecita': (30000, .0125, 0, 512, 1.0, None), 'expendedora': (1800, 1.0, 0, 512, 1.2, None),
     'refugio': (6500, 28.0, 0, 256, 1.15, None), 'placard': (5200, 1.0, 0, 512, 1.15, None),
     # casas y negocios del campo (src/pais); giro en cuartos de vuelta para que el frente mire a +Z
     'k_barrio1': (1700, .0100, 3, 1024, 1.30, None), 'k_barrio2': (1900, .0100, 3, 1024, 1.30, None), 'k_barrio3': (2000, .0100, 3, 1024, 1.30, None), 'k_esquina': (500, 2.0, 3, 1024, 1.25, None), 'k_miyama': (500, 1.0, 0, 1024, 1.25, None),
     'k_solar': (4400, .0100, 0, 512, 1.3, None), 'k_dojo': (5500, 1.1, 0, 1024, 1.25, None), 'k_templo': (6000, 14.0, 0, 1024, 1.25, None),
     'k_tienda': (3500, .02, 0, 1024, 1.25, None), 'k_pescador': (4500, 1.0, 0, 1024, 1.2, None), 'k_deptos': (4600, .28, 2, 512, 1.3, None)}
PESO = {('callecita', 't21'): 4.5}      # las baldosas sueltas necesitan mas triangulos
FUENTE = {'callecita': 'pueblo', 'refugio': 'nazo', 'k_barrio1': 'm14', 'k_barrio2': 'm21', 'k_barrio3': 'm29', 'k_esquina': 'm22', 'k_miyama': 'm18', 'k_solar': 'm42', 'k_dojo': 'm5', 'k_templo': 'm58', 'k_tienda': 'm13', 'k_pescador': 'm60', 'k_deptos': 'm61'}
PARTES = {'refugio': r'^(polySurface8_|Awning_Support|Seat\d_|Seat_|LongLight|Long_Bulb|Clock|Minute|Hour|String)', 'placard': r'^(?!Fabric_Blanket|Cardboard Box.00[89]|Cardboard Box.010)'}      # que nodos del original se usan


def simplificar(V, U, C, T, n):
    me = bpy.data.meshes.new('m'); ob = bpy.data.objects.new('m', me); bpy.context.scene.collection.objects.link(ob); me.from_pydata(V.tolist(), [], T.tolist()); uv = me.uv_layers.new(name='u'); ca = me.color_attributes.new('c', 'FLOAT_COLOR', 'POINT'); ca.data.foreach_set('color', C.ravel())
    lv = np.empty(len(me.loops), int); me.loops.foreach_get('vertex_index', lv); uv.data.foreach_set('uv', U[lv].ravel())
    bpy.context.view_layer.objects.active = ob; ob.select_set(True)
    w = ob.modifiers.new('w', 'WELD'); w.merge_threshold = np.ptp(V, 0).max() * 1e-5; d = ob.modifiers.new('d', 'DECIMATE'); d.ratio = min(1, n / len(T)); d.use_collapse_triangulate = True
    e = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); e.calc_loop_triangles(); k = len(e.loops); lv = np.empty(k, int); e.loops.foreach_get('vertex_index', lv); co = np.empty(len(e.vertices) * 3); e.vertices.foreach_get('co', co); uu = np.empty(k * 2); e.uv_layers[0].data.foreach_get('uv', uu); cc = np.empty(len(e.vertices) * 4); e.color_attributes[0].data.foreach_get('color', cc); tl = np.empty(len(e.loop_triangles) * 3, int); e.loop_triangles.foreach_get('loops', tl)
    V2 = co.reshape(-1, 3)[lv][tl]; U2 = uu.reshape(-1, 2)[tl]; C2 = cc.reshape(-1, 4)[lv][tl]; bpy.data.objects.remove(ob); return V2, U2, C2


def normales(V):      # por caras, suavizadas solo entre caras parecidas
    F = V.reshape(-1, 3, 3); n = np.cross(F[:, 1] - F[:, 0], F[:, 2] - F[:, 0]); a = np.linalg.norm(n, axis=1, keepdims=True); n1 = n / np.maximum(a, 1e-12); q = np.unique(np.round(V / np.ptp(V, 0).max(), 4), axis=0, return_inverse=True)[1].ravel(); N = np.repeat(n1, 3, 0); W = np.repeat(n, 3, 0); o = np.argsort(q); s = np.split(o, np.flatnonzero(np.diff(q[o])) + 1); out = N.copy()
    for g in s:
        if len(g) > 1: d = N[g] @ N[g].T > .72; v = d @ W[g]; out[g] = v / np.maximum(np.linalg.norm(v, axis=1, keepdims=True), 1e-12)
    return out


def pintada(im, t, sat):
    a = im.getchannel('A'); im = im.convert('RGB'); im.thumbnail((t, t), Image.LANCZOS); a = a.resize(im.size, Image.LANCZOS)
    for _ in range(2): im = im.filter(ImageFilter.MedianFilter(5))
    h = np.asarray(im, float) / 255; g = h.mean(-1, keepdims=True); h = np.clip(g + (h - g) * sat, 0, 1); l = h.max(-1, keepdims=True); q = np.round(l * 9) / 9; h = np.clip(h / np.maximum(l, .02) * (l * .45 + q * .55), 0, 1) ** .92
    return Image.fromarray(np.uint8(np.dstack([h * 255, np.asarray(a)])), 'RGBA')


def guardar(p, sup):
    B = bytearray(); j = dict(asset=dict(version='2.0'), scene=0, scenes=[dict(nodes=[0])], nodes=[dict(name='m', mesh=0)], meshes=[dict(name='m', primitives=[])], materials=[], accessors=[], bufferViews=[])
    def put(a, kind, ct, tg):
        while len(B) % 4: B.append(0)
        j['bufferViews'].append(dict(buffer=0, byteOffset=len(B), byteLength=a.nbytes, target=tg)); B.extend(a.tobytes()); d = dict(bufferView=len(j['bufferViews']) - 1, componentType=ct, count=a.size // {'VEC3': 3, 'VEC2': 2, 'VEC4': 4, 'SCALAR': 1}[kind], type=kind)
        if kind == 'VEC3': d['min'] = a.min(0).tolist(); d['max'] = a.max(0).tolist()
        j['accessors'].append(d); return len(j['accessors']) - 1
    for i, (nom, V, N, U, C) in enumerate(sup):
        q = np.concatenate([np.round(V * 2e3), np.round(N * 40), np.round(U * 4e3), np.round(C * 255)], 1).astype(np.int64); _, f, inv = np.unique(q, axis=0, return_index=True, return_inverse=True); g = lambda a: np.ascontiguousarray(a[f], '<f4')
        j['materials'].append(dict(name=nom)); j['meshes'][0]['primitives'].append(dict(attributes=dict(POSITION=put(g(V), 'VEC3', 5126, 34962), NORMAL=put(g(N), 'VEC3', 5126, 34962), TEXCOORD_0=put(g(U), 'VEC2', 5126, 34962), COLOR_0=put(g(C), 'VEC4', 5126, 34962)), indices=put(np.ascontiguousarray(inv.ravel(), '<u4'), 'SCALAR', 5125, 34963), material=i))
    while len(B) % 4: B.append(0)
    j['buffers'] = [dict(byteLength=len(B))]; h = json.dumps(j, separators=(',', ':')).encode(); h += b' ' * (-len(h) % 4); open(p, 'wb').write(b'glTF' + struct.pack('<II', 2, 28 + len(h) + len(B)) + struct.pack('<I', len(h)) + b'JSON' + h + struct.pack('<I', len(B)) + b'BIN\0' + bytes(B))


for id in sys.argv[2:]:
    n, esc, giro, tam, sat, _ = D[id]; P, imgs, tex, j = leer(f'{sys.argv[1]}/{FUENTE.get(id, id)}/m.glb'); P = [p for p in P if re.search(PARTES.get(id, ''), p[0]) and not (id == 'refugio' and p[2][:, 0].max() > -.09)]; by = {}; tot = sum(len(p[5]) for p in P)
    for _, m, V, N, U, T in P:
        mt = j['materials'][m]; pb = mt.get('pbrMetallicRoughness', {}); t = pb.get('baseColorTexture') or mt.get('extensions', {}).get('KHR_materials_pbrSpecularGlossiness', {}).get('diffuseTexture') or (mt.get('emissiveTexture') if id == 'k_esquina' else None); f = np.array(pb.get('baseColorFactor', [1, 1, 1, 1]), float); e = max(mt.get('emissiveFactor', [0])) > .05 and 'emissiveTexture' not in mt; vid = mt.get('alphaMode') == 'BLEND' and t is None
        rgb = np.clip(f[:3], 0, 1) ** (1 / 2.2)
        if e: rgb = np.array([1, .85, .55])
        if vid: rgb = np.array([.42, .60, .74])
        k = ('t%d' % j['textures'][t['index']]['source']) if t else 'c'; C = np.tile([*rgb, 0. if e or vid else 1.], (len(V), 1)); by.setdefault(k, []).append((V, U, C, T))
    allv = np.concatenate([x[0] for l in by.values() for x in l]); lo, hi = allv.min(0), allv.max(0); o = np.array([(lo[0] + hi[0]) / 2, lo[1], (lo[2] + hi[2]) / 2]); sup = []; ren = {}
    for k, l in sorted(by.items()):
        o_ = np.cumsum([0] + [len(x[0]) for x in l]); V, U, C = (np.concatenate([x[i] for x in l]) for i in range(3)); T = np.concatenate([x[3] + o_[i] for i, x in enumerate(l)]); V, U, C = simplificar(V, U, C, T, max(60, n * len(T) / tot * PESO.get((id, k), 1))); V = (V.reshape(-1, 3) - o) * esc
        for _ in range(giro % 4): V = np.c_[V[:, 2], V[:, 1], -V[:, 0]]
        N = normales(V); name = k
        if k != 'c': ren[k] = len(ren); name = 't%d' % ren[k]; (Image.new('RGBA', (8, 8), (122, 96, 88, 255)) if (id, k) == ('callecita', 't18') else pintada(imgs[int(k[1:])], tam, sat)).save(R + f'{id}_{ren[k]}.webp', quality=90)
        sup.append((name, V, N, U.reshape(-1, 2), C.reshape(-1, 4)))
    guardar(R + id + '.glb', sup); print(id, 'tri', sum(len(s[1]) // 3 for s in sup), 'superficies', [s[0] for s in sup], 'tamaño', np.round((hi - lo) * esc, 2))
