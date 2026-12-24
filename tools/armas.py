#!/usr/bin/env python3
"""Armas de estilo dibujo bajadas de Sketchfab (autores en LICENCIAS.md) -> assets/models/armas.glb: una malla por arma, colores por vertice (lineales),
caño hacia -Z, arriba +Y y el origen en la empuñadura. Uso: python3 -I tools/armas.py CARPETA   (CARPETA/arma/m.glb y CARPETA/kata/m.glb)"""
import sys, os, json, struct, io, math
import numpy as np
from PIL import Image
C = sys.argv[1]; R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + '/'
CT = {5121: 'u1', 5123: '<u2', 5125: '<u4', 5126: '<f4'}; NC = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}
LIN = lambda c: np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)


def leer(p, local=False):
    b = open(p, 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20 + n]); B = b[28 + n:]
    def acc(i):
        a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; c = NC[a['type']]; dt = np.dtype(CT[a['componentType']]); st = v.get('byteStride', 0) or dt.itemsize * c; o = v.get('byteOffset', 0) + a.get('byteOffset', 0)
        return np.stack([np.frombuffer(B, dt, a['count'], o + k * dt.itemsize) if st == dt.itemsize * c and c == 1 else np.ndarray(a['count'], dt, B, o + k * dt.itemsize, st) for k in range(c)], 1).astype(float if dt.kind == 'f' else int)
    im = []
    for q in j.get('images', []): v = j['bufferViews'][q['bufferView']]; o = v.get('byteOffset', 0); im.append(np.asarray(Image.open(io.BytesIO(B[o:o + v['byteLength']])).convert('RGB'), float) / 255)
    out = {}
    def baja(i, M):
        nd = j['nodes'][i]; L = np.eye(4)
        if 'matrix' in nd: L = np.array(nd['matrix'], float).reshape(4, 4).T
        else:
            x, y, z, w = nd.get('rotation', (0, 0, 0, 1)); L[:3, :3] = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]) * np.array(nd.get('scale', (1, 1, 1))); L[:3, 3] = nd.get('translation', (0, 0, 0))
        M = M @ L
        if local and 'mesh' in nd: M = np.eye(4)
        if 'mesh' in nd:
            for k, q in enumerate(j['meshes'][nd['mesh']]['primitives']):
                V = acc(q['attributes']['POSITION']) @ M[:3, :3].T + M[:3, 3]; T = acc(q['indices']).reshape(-1, 3); m = j['materials'][q['material']]; pb = m.get('pbrMetallicRoughness', {})
                if np.linalg.det(M[:3, :3]) < 0: T = T[:, ::-1]
                if 'baseColorTexture' in pb: U = acc(q['attributes']['TEXCOORD_0'])[T].mean(1) % 1; t = im[j['textures'][pb['baseColorTexture']['index']]['source']]; col = LIN(t[(U[:, 1] * (t.shape[0] - 1)).astype(int), (U[:, 0] * (t.shape[1] - 1)).astype(int)])
                else: col = np.tile(np.array(pb.get('baseColorFactor', (1, 1, 1, 1))[:3], float), (len(T), 1))
                out.setdefault(nd.get('name', '') if len(j['meshes'][nd['mesh']]['primitives']) == 1 else nd.get('name', '') + '_%d' % k, []).append((V, T, col, m.get('name', '')))
        for h in nd.get('children', []): baja(h, M)
    for i in j['scenes'][j.get('scene', 0)]['nodes']: baja(i, np.eye(4))
    return out


def normales(V, T, corte=.55):      # suaves entre caras parecidas, duras en los cantos
    P, inv = np.unique(np.round(V * 1e4).astype(np.int64), axis=0, return_inverse=True); inv = inv.ravel(); f = np.cross(V[T[:, 1]] - V[T[:, 0]], V[T[:, 2]] - V[T[:, 0]]); a = np.linalg.norm(f, axis=1, keepdims=True); u = f / np.maximum(a, 1e-12)
    caras = [[] for _ in P]
    for i, t in enumerate(T):
        for c in t: caras[inv[c]].append(i)
    N = np.zeros((len(T), 3, 3))
    for i, t in enumerate(T):
        for k, c in enumerate(t): q = np.array(caras[inv[c]]); q = q[u[q] @ u[i] > corte]; n = f[q].sum(0); N[i, k] = n / max(np.linalg.norm(n), 1e-12)
    return N


# arma: nodos, largo real (m), grados que viene inclinada (None: sin caño en X), empuñadura (fraccion del largo desde atras, fraccion del alto desde abajo)
D = {'pistola': (['Object_12'], .24, 20, .24, .34), 'sub': (['Object_80'], .36, 0, .29, .28), 'escopeta': (['Object_16'], .86, 20, .30, .46), 'rifle': (['Object_78'], 1.08, 20, .27, .34), 'nudillos': (['Object_140'], .11, None, .5, .5), 'bate': (['Object_142'], .84, -1, .10, .5)}
A = leer(C + '/arma/m.glb', True); K = leer(C + '/kata/m.glb'); piezas = {}
for n, (nd, largo, vuelta, gx, gy) in D.items():
    L = [q for k in nd for q in A[k]]; o = 0; V, T, Q = [], [], []
    for v, t, c, _ in L: V.append(v); T.append(t + o); Q.append(c); o += len(v)
    piezas[n] = (np.concatenate(V), np.concatenate(T), np.concatenate(Q), largo, vuelta, gx, gy)
for n, pre in (('katana', 'Corp_'), ('vaina', 'Cube_')):
    V, T, Q, o = [], [], [], 0
    for k in sorted(K):
        if k.startswith(pre) and '.001' not in k:
            for v, t, c, m in K[k]:
                if m == 'Lame': c = c * 0 + (.62, .66, .74)
                if m == 'Light': c = c * 0 + (.55, .03, .06)      # rojo del juego en lugar del violeta
                if m == 'Dtails': c = c * 0 + (.62, .42, .12)
                V.append(v); T.append(t + o); Q.append(c); o += len(v)
    piezas[n] = (np.concatenate(V), np.concatenate(T), np.concatenate(Q), 1.0 if n == 'katana' else .76, -1, .12, .5)
B = bytearray(); j = dict(asset=dict(version='2.0'), scene=0, scenes=[dict(nodes=[])], nodes=[], meshes=[], materials=[dict(name='W_matte')], accessors=[], bufferViews=[])
def put(a, kind, ct, target):
    a = np.ascontiguousarray(a, CT[ct])
    while len(B) % 4: B.append(0)
    j['bufferViews'].append(dict(buffer=0, byteOffset=len(B), byteLength=a.nbytes, target=target)); B.extend(a.tobytes()); d = dict(bufferView=len(j['bufferViews']) - 1, componentType=ct, count=a.size // NC[kind], type=kind)
    if kind == 'VEC3' and target == 34962: d['min'] = a.min(0).tolist(); d['max'] = a.max(0).tolist()
    j['accessors'].append(d); return len(j['accessors']) - 1
for n, (V, T, Q, largo, vuelta, gx, gy) in piezas.items():
    u = np.unique(T); s = np.ptp(V[u], 0); e = int(np.argmax(s)); X = V.copy()      # el eje largo pasa a Z
    if vuelta is not None and vuelta >= 0: g = -math.radians(vuelta); X = np.stack([V[:, 2], V[:, 0] * math.sin(g) + V[:, 1] * math.cos(g), -(V[:, 0] * math.cos(g) - V[:, 1] * math.sin(g))], 1)
    elif e == 0: X = np.stack([-V[:, 2], V[:, 1], V[:, 0]], 1)
    elif e == 1: X = np.stack([V[:, 0], -V[:, 2], V[:, 1]], 1)
    if vuelta == -1: X = X * (-1, 1, -1)
    if n == 'bate': X = X * (.5, .5, 1)
    k = largo / np.ptp(X[u][:, 2]); lo, hi = X[u].min(0), X[u].max(0); X = (X - ((lo[0] + hi[0]) / 2, lo[1] + (hi[1] - lo[1]) * gy, hi[2] - (hi[2] - lo[2]) * gx)) * k
    N = normales(X, T); P = X[T].reshape(-1, 3); N = N.reshape(-1, 3); Cc = np.repeat(Q, 3, 0); q = np.concatenate([np.round(P * 2e4), np.round(N * 60), np.round(Cc * 250)], 1).astype(np.int64); _, f, inv = np.unique(q, axis=0, return_index=True, return_inverse=True)
    at = dict(POSITION=put(P[f], 'VEC3', 5126, 34962), NORMAL=put(N[f], 'VEC3', 5126, 34962), COLOR_0=put(np.c_[Cc[f], np.ones(len(f))], 'VEC4', 5126, 34962)); j['meshes'].append(dict(name=n, primitives=[dict(attributes=at, indices=put(inv.ravel(), 'SCALAR', 5125, 34963), material=0, mode=4)])); j['nodes'].append(dict(name=n, mesh=len(j['meshes']) - 1)); j['scenes'][0]['nodes'].append(len(j['nodes']) - 1)
    print('%-11s %5d caras  caja %s' % (n, len(T), np.round(np.ptp(P, 0), 3)), 'z %.2f..%.2f y %.2f..%.2f' % (P[:, 2].min(), P[:, 2].max(), P[:, 1].min(), P[:, 1].max()))
while len(B) % 4: B.append(0)
j['buffers'] = [dict(byteLength=len(B))]; h = json.dumps(j, separators=(',', ':')).encode(); h += b' ' * (-len(h) % 4); open(R + 'assets/models/armas.glb', 'wb').write(b'glTF' + struct.pack('<II', 2, 28 + len(h) + len(B)) + struct.pack('<I', len(h)) + b'JSON' + h + struct.pack('<I', len(B)) + b'BIN\0' + bytes(B))


# Iconos para la rueda: vista de costado de cada arma sobre fondo transparente (assets/ui/armas.png, 256x128 cada una, en columna)
from PIL import ImageDraw
hoja = Image.new('RGBA', (256, 128 * len(piezas)))
for fila, (n, (V, T, Q, largo, vuelta, gx, gy)) in enumerate(piezas.items()):
    a = j['meshes'][fila]['primitives'][0]['attributes']; m = j['accessors'][a['POSITION']]; v = j['bufferViews'][m['bufferView']]; X = np.frombuffer(bytes(B), '<f4', m['count'] * 3, v['byteOffset']).reshape(-1, 3)
    m = j['accessors'][a['COLOR_0']]; v = j['bufferViews'][m['bufferView']]; K_ = np.frombuffer(bytes(B), '<f4', m['count'] * 4, v['byteOffset']).reshape(-1, 4)[:, :3]
    m = j['accessors'][j['meshes'][fila]['primitives'][0]['indices']]; v = j['bufferViews'][m['bufferView']]; I = np.frombuffer(bytes(B), '<u4', m['count'], v['byteOffset']).reshape(-1, 3)
    k = min(960 / np.ptp(X[:, 2]), 440 / np.ptp(X[:, 1])); im = Image.new('RGBA', (1024, 512)); d = ImageDraw.Draw(im); c0 = (X.max(0) + X.min(0)) / 2; P = np.stack([512 + (X[:, 2] - c0[2]) * k, 256 - (X[:, 1] - c0[1]) * k], 1); F = X[I]; N = np.cross(F[:, 1] - F[:, 0], F[:, 2] - F[:, 0]); N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
    for grosor in (14, 0):      # contorno oscuro y encima el dibujo
        for i in np.argsort(F[:, :, 0].mean(1)):
            q = [tuple(P[t]) for t in I[i]]
            if grosor: d.line(q + [q[0]], fill=(16, 18, 26, 255), width=grosor, joint='curve'); continue
            if N[i, 0] < 0: continue
            c = np.clip(K_[I[i]].mean(0), 0, 1) ** (1 / 2.2) * (.75 + .5 * max(N[i] @ np.array([.6, .75, -.2]), 0)) + .06; d.polygon(q, fill=tuple(int(x * 255) for x in np.clip(c, 0, 1)) + (255,))
    hoja.alpha_composite(im.resize((256, 128), Image.LANCZOS), (0, 128 * fila))
os.makedirs(R + 'assets/ui', exist_ok=True); hoja.save(R + 'assets/ui/armas.png'); print('iconos', list(piezas))
