#!/usr/bin/env python3
"""El pelo del VRM del dueño, tal cual: su malla, su dibujo, su color y sus cadenas de huesos.

    PYTHONPATH=CARPETA_CON_BPY python3 tools/build_vroid.py CARPETA_VRM assets/anime cuerpo f_akai cara f_akai      # CARPETA_VRM/akai/m.glb es el VRM
    PYTHONPATH=CARPETA_CON_BPY python3 tools/estilo/akari_vrm.py CARPETA_VRM/akai/m.glb      # -> assets/anime/pelo_akai.{glb,png,json}

El VRM no se guarda en el repositorio.
"""
import io, json, struct, sys
from pathlib import Path
import bpy, numpy as np
from PIL import Image
from scipy.spatial import cKDTree
R = Path(__file__).resolve().parents[2] / 'assets/anime'; VRM = Path(sys.argv[1]); lin = lambda c: np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4); srg = lambda c: np.where(c <= .0031308, c * 12.92, 1.055 * np.clip(c, 0, None) ** (1 / 2.4) - .055)


class Glb:
    def __init__(s, p): b = p.read_bytes(); k = struct.unpack('<I', b[12:16])[0]; s.g = json.loads(b[20:20 + k]); s.B = bytearray(b[28 + k:])
    def ver(s, i): a = s.g['accessors'][i]; v = s.g['bufferViews'][a['bufferView']]; t = np.dtype({5121: 'u1', 5123: '<u2', 5125: '<u4', 5126: '<f4'}[a['componentType']]); c = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}[a['type']]; return np.frombuffer(bytes(s.B), t, a['count'] * c, v.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, c)
    def mete(s, a, tipo, comp, **x):
        while len(s.B) % 4: s.B.append(0)
        s.g['bufferViews'].append({'buffer': 0, 'byteOffset': len(s.B), 'byteLength': a.nbytes}); s.B.extend(a.tobytes()); s.g['accessors'].append({'bufferView': len(s.g['bufferViews']) - 1, 'componentType': comp, 'count': len(a), 'type': tipo, **x}); return len(s.g['accessors']) - 1
    def malla(s, m): q = m['primitives'][0]; A = q['attributes']; return {k: s.ver(A[k]) for k in ('POSITION', 'NORMAL', 'TEXCOORD_0', 'COLOR_0', 'JOINTS_0', 'WEIGHTS_0') if k in A}, s.ver(q['indices']).reshape(-1, 3).astype(int)
    def huesos(s): k = s.g['skins'][0]; M = s.ver(k['inverseBindMatrices']).reshape(-1, 4, 4).transpose(0, 2, 1); return [s.g['nodes'][i]['name'] for i in k['joints']], np.linalg.inv(M)[:, :3, 3]
    def compacta(s, mallas):
        """Vuelve a escribir solo lo que se usa."""
        V = s.g['bufferViews']; vie = bytes(s.B); s.B = bytearray(); us = sorted({i for m in s.g['meshes'] for q in m['primitives'] for i in [*q['attributes'].values(), q['indices']]} | {k['inverseBindMatrices'] for k in s.g.get('skins', [])}); ac = []; nv = []
        for i in us:
            a = dict(s.g['accessors'][i]); v = V[a['bufferView']]; c = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}[a['type']] * {5121: 1, 5123: 2, 5125: 4, 5126: 4}[a['componentType']] * a['count']; o = v.get('byteOffset', 0) + a.pop('byteOffset', 0)
            while len(s.B) % 4: s.B.append(0)
            nv.append({'buffer': 0, 'byteOffset': len(s.B), 'byteLength': c}); s.B.extend(vie[o:o + c]); a['bufferView'] = len(nv) - 1; ac.append(a)
        n = {v: k for k, v in enumerate(us)}; s.g['accessors'], s.g['bufferViews'] = ac, nv
        for m in s.g['meshes']:
            for q in m['primitives']: q['attributes'] = {k: n[v] for k, v in q['attributes'].items()}; q['indices'] = n[q['indices']]
        for k in s.g.get('skins', []): k['inverseBindMatrices'] = n[k['inverseBindMatrices']]
    def guarda(s, p):
        while len(s.B) % 4: s.B.append(0)
        s.g['buffers'] = [{'byteLength': len(s.B)}]; j = json.dumps(s.g).encode(); j += b' ' * (-len(j) % 4); p.write_bytes(struct.pack('<III', 0x46546C67, 2, 28 + len(j) + len(s.B)) + struct.pack('<II', len(j), 0x4E4F534A) + j + struct.pack('<II', len(s.B), 0x004E4942) + bytes(s.B))


def cuello():
    """VRoid pinta una sombra naranja en el cuello que en el juego se suma a la de verdad: se aclara a la mitad. El top y el short oscuros quedan opacos: con transparencia, Godot les cambia el color por el de la piel de al lado."""
    p = R / 'f_akai.png'; o = np.asarray(Image.open(p)).copy(); z = o[:82, 122:391, :3] / 255.; k = ((z[..., 0] > .75) & (z[..., 2] < z[..., 0] - .06))[..., None] * np.clip((82 - np.arange(82)) / 16, 0, 1)[:, None, None] * .62; o[:82, 122:391, :3] = np.round((z * (1 - k) + np.array([.965, .880, .815]) * k) * 255); 
    for x0, x1, da in ((350, 392, 1), (120, 162, -1)):      # los dedos arrancan con el color del dorso: se notaba el corte en los nudillos
        q = o[370:512, x0:x1, :3] / 255.; k = np.linspace(.15, .72, x1 - x0)[::da][None, :, None]; o[370:512, x0:x1, :3] = np.round((q * (1 - k) + np.array([.958, .838, .768]) * k) * 255)
    o[:768, :, 3] = 255; o[:, :512, 3] = 255; o[495:508, 48:80, :3] = o[501, 30, :3]; o[495:508, 435:465, :3] = o[501, 415, :3];      # sin el logo de las medias
    Image.fromarray(o).save(p, optimize=True)


def calza(hasta=.742):
    """El short pintado se alarga hasta medio muslo: se pinta la textura segun la altura de cada punto del cuerpo."""
    import cuerpo_akari as c
    p = R / 'f_akai.png'; o = np.asarray(Image.open(p)).copy(); m = c.leer('f_akai')[0][0]; v, u = m['v'], m['u'] * 1024; T = m['f']; T = T[((m['z'][T] == 5) & (u[T] < 512).all(2) & (v[T][..., 1] < .95) & (m['br'][T] < .3)).all(1) & (v[T][..., 1].max(1) > hasta)]
    for t in T:
        a, b, d = u[t] - .5; lo = np.floor(np.minimum(np.minimum(a, b), d)).astype(int) - 1; hi = np.ceil(np.maximum(np.maximum(a, b), d)).astype(int) + 1; X, Y = np.meshgrid(np.arange(max(lo[0], 0), min(hi[0], 511) + 1), np.arange(max(lo[1], 0), min(hi[1], 511) + 1)); M = np.array([b - a, d - a]).T; dt = np.linalg.det(M)
        if abs(dt) < 1e-9: continue
        w = np.linalg.solve(M, np.stack([X.ravel() - a[0], Y.ravel() - a[1]])); y = v[t[0], 1] + w[0] * (v[t[1], 1] - v[t[0], 1]) + w[1] * (v[t[2], 1] - v[t[0], 1]); e = 1.2 / max(np.sqrt(abs(dt)), 1.2); k = (w[0] > -e) & (w[1] > -e) & (w.sum(0) < 1 + e) & (y > hasta) & (y < .93); o[Y.ravel()[k], X.ravel()[k]] = (24, 23, 23, 255)
    Image.fromarray(o).save(p, optimize=True)


def pelo():
    """El pelo tal como lo dibujo el dueño, en negro, con sus cadenas de huesos."""
    v = Glb(VRM); g = v.g; N = g['nodes']; par = {c: i for i, n in enumerate(N) for c in n.get('children', [])}; pos = lambda i: np.array(N[i].get('translation', (0, 0, 0)), float) + (pos(par[i]) if i in par else 0); G = np.array([-1, 1, -1.]); cz = next(i for i, n in enumerate(N) if n['name'] == 'J_Bip_C_Head'); H = pos(cz) * G; cad, de = [], {}
    for i in N[cz]['children']:
        if 'HairJoint' not in N[i]['name']: continue
        l = [i]
        while N[l[-1]].get('children'): l.append(N[l[-1]]['children'][0])
        b0 = 1 + sum(len(c) - 1 for c in cad)
        for k, h in enumerate(l): de[h] = b0 + min(k, len(l) - 2)
        cad.append([(pos(h) * G - H).round(4).tolist() for h in l])
    X, NN, U, J, W, T = [], [], [], [], [], []; o = 0; im = {}
    for nd in N:
        if 'mesh' not in nd: continue
        sk = g['skins'][nd['skin']]['joints'] if 'skin' in nd else []; tab = np.array([de.get(h, 0) for h in sk])
        for q in g['meshes'][nd['mesh']]['primitives']:
            mt = g['materials'][q['material']]
            if '_HAIR' not in mt['name']: continue
            A = q['attributes']; t = v.ver(q['indices']).reshape(-1, 3).astype(int); us, inv = np.unique(t, return_inverse=True); cas = 'HairBack' in mt['name']; u = v.ver(A['TEXCOORD_0'])[us].astype(float); im[cas] = g['images'][g['textures'][mt['pbrMetallicRoughness']['baseColorTexture']['index']]['source']]['bufferView']
            u -= np.floor(u.min(0) + 1e-6); u = u.clip(0, 1); u = np.stack([(.5 if cas else 0) + (.004 + .992 * u[:, 0]) * .5, (.004 + .992 * u[:, 1]) * (.5 if cas else 1)], 1); w = v.ver(A['WEIGHTS_0'])[us].astype(float); X.append(v.ver(A['POSITION'])[us] * G - H); NN.append(v.ver(A['NORMAL'])[us] * G); U.append(u); J.append(tab[v.ver(A['JOINTS_0'])[us].astype(int)]); W.append(w / w.sum(1, keepdims=True)); T.append(inv.reshape(-1, 3) + o); o += len(us)
    X, NN, U, J, W, T = map(np.concatenate, (X, NN, U, J, W, T)); mallas = [(X, NN, U, T, J, W)]; print('pelo', len(T), 'triangulos,', len(cad), 'cadenas, con hueso', round(float((W * (J > 0)).sum() / len(X)), 2))
    # de lejos: la misma, reducida
    bpy.ops.wm.read_factory_settings(use_empty=True); me = bpy.data.meshes.new('p'); me.from_pydata(X.tolist(), [], T.tolist()); me.uv_layers.new(name='u').data.foreach_set('uv', U[T].reshape(-1)); ob = bpy.data.objects.new('p', me); bpy.context.scene.collection.objects.link(ob); md = ob.modifiers.new('d', 'DECIMATE'); md.ratio = 1700 / len(T); e = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).data; e.calc_loop_triangles(); F = np.array([t.loops[:] for t in e.loop_triangles]); P = np.array([e.vertices[l.vertex_index].co[:] for l in e.loops]); UU = np.array([d.uv[:] for d in e.uv_layers[0].data]); i = cKDTree(X).query(P)[1]; mallas.append((P, NN[i], UU, F, J[i], W[i]))
    def foto(k): w = g['bufferViews'][im[k]]; return Image.open(io.BytesIO(bytes(v.B[w['byteOffset']:w['byteOffset'] + w['byteLength']]))).convert('RGBA')
    t = Image.new('RGB', (1024, 1024), (128, 128, 128)); t.paste(foto(False).convert('RGB').resize((512, 1024), Image.LANCZOS), (0, 0)); nuca = foto(True).resize((512, 512), Image.LANCZOS); t.paste(nuca, (512, 0)); tinte = np.array(next(m for m in g['materials'] if '_HAIR' in m['name'])['pbrMetallicRoughness']['baseColorFactor'][:3]); L = lin(np.asarray(t) / 255.) * tinte; al = (np.asarray(nuca)[..., 3:] / 255.); piel = np.array([.84, .60, .48]); L[:512, 512:] = L[:512, 512:] * al + piel * (1 - al); Image.fromarray((srg(L).clip(0, 1) * 255).round().astype(np.uint8)).convert('RGBA').save(R / 'pelo_akai.png', optimize=True)
    s = Glb.__new__(Glb); s.g = {'asset': {'version': '2.0', 'generator': 'akari_vrm.py'}, 'scene': 0, 'scenes': [{'nodes': [0, 1]}], 'nodes': [], 'meshes': [], 'materials': [{'name': 'P_hero', 'doubleSided': True, 'pbrMetallicRoughness': {'metallicFactor': 0, 'roughnessFactor': .5}}], 'accessors': [], 'bufferViews': []}; s.B = bytearray()
    for i, (x, n, u, f, jj, w) in enumerate(mallas):
        x = x.astype('<f4'); n = n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-9); at = {'POSITION': s.mete(x, 'VEC3', 5126, min=x.min(0).tolist(), max=x.max(0).tolist()), 'NORMAL': s.mete(n.astype('<f4'), 'VEC3', 5126), 'TEXCOORD_0': s.mete(u.astype('<f4'), 'VEC2', 5126), 'COLOR_0': s.mete(np.tile(np.array([32768, 0, 0, 65535], '<u2'), (len(x), 1)), 'VEC4', 5123, normalized=True), 'JOINTS_0': s.mete(jj.astype('<u2'), 'VEC4', 5123), 'WEIGHTS_0': s.mete(w.astype('<f4'), 'VEC4', 5126)}
        s.g['meshes'].append({'name': f'Hair_LOD{i}', 'primitives': [{'attributes': at, 'indices': s.mete(f.reshape(-1).astype('<u4'), 'SCALAR', 5125), 'material': 0}]}); s.g['nodes'].append({'mesh': i, 'name': f'Hair_LOD{i}'})
    s.guarda(R / 'pelo_akai.glb'); ref = L[:, :512].reshape(-1, 3).mean(0); (R / 'pelo_akai.json').write_text(json.dumps({'propio': True, 'ref': ref.round(3).tolist(), 'top': float(X[:, 1].max()), 'cadenas': cad}))


if __name__ == '__main__': cuello(); calza(); pelo()
