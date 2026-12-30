#!/usr/bin/env python3
"""Mete adentro de la carroceria las cabinas que asomaban (paneles claros en la cola y los zocalos).
Toca solo la posicion de los vertices de la cabina en assets/models/cabinas.glb y assets/models/traffic_cars.glb. Se puede correr mas de una vez.
Uso: python3 tools/ajustar_cabinas.py [--ver]      (--ver solo cuenta los que asoman)"""
import json, os, struct, sys
import numpy as np
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
T = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
C = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}
AIRE = 0.035

def abrir(p):
    d = bytearray(open(p, 'rb').read()); n = struct.unpack('<I', d[12:16])[0]
    return d, json.loads(d[20:20 + n].decode()), 28 + n

def lee(d, j, base, i):
    a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; o = base + v.get('byteOffset', 0) + a.get('byteOffset', 0); t = T[a['componentType']]; c = C[a['type']]
    st = v.get('byteStride', 0) or c * np.dtype(t).itemsize
    return np.stack([np.ndarray((a['count'],), t, d, o + k * np.dtype(t).itemsize, (st,)) for k in range(c)], 1), o, st

def pone(d, j, base, i, cuales, Q):
    a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; o = base + v.get('byteOffset', 0) + a.get('byteOffset', 0); st = v.get('byteStride', 0) or 12
    for k in range(3): np.ndarray((a['count'],), np.float32, d, o + k * 4, (st,))[cuales] = Q[:, k]

def ancho(tri, y, z):
    """Medio ancho de la carroceria a esa altura y largo; 0 si ahi no hay carroceria."""
    a, b, c = tri[:, 0], tri[:, 1], tri[:, 2]
    d = (b[:, 1] - a[:, 1]) * (c[:, 2] - a[:, 2]) - (c[:, 1] - a[:, 1]) * (b[:, 2] - a[:, 2]); ok = np.abs(d) > 1e-9; d = np.where(ok, d, 1.0)
    u = ((y - a[:, 1]) * (c[:, 2] - a[:, 2]) - (c[:, 1] - a[:, 1]) * (z - a[:, 2])) / d; w = ((b[:, 1] - a[:, 1]) * (z - a[:, 2]) - (y - a[:, 1]) * (b[:, 2] - a[:, 2])) / d
    m = ok & (u >= -1e-4) & (w >= -1e-4) & (u + w <= 1.0001)
    return float(np.abs(a[m, 0] + u[m] * (b[m, 0] - a[m, 0]) + w[m] * (c[m, 0] - a[m, 0])).max()) if m.any() else 0.0

def ajusta(P, tri):
    """P: vertices de la cabina -> copia metida adentro y cuantos se movieron."""
    Q = P.copy(); n = 0; memo = {}
    def med(y, z):
        k = (round(y, 2), round(z, 2))
        if k not in memo: memo[k] = min(ancho(tri, k[0] + dy, k[1] + dz) for dy in (-0.03, 0.03) for dz in (-0.03, 0.03))
        return memo[k]
    zc = float(tri[:, :, 2].mean())
    for i, p in enumerate(P):
        y, z = float(p[1]), float(p[2]); w = med(y, z); k = 0
        while w <= 0.05 and k < 30:      # fuera del perfil: hacia adentro, primero el alto y el largo
            y += (0.75 - y) * 0.06; z += (zc - z) * 0.04; w = med(y, z); k += 1
        x = float(np.clip(p[0], -max(w - AIRE, 0.05), max(w - AIRE, 0.05)))
        if abs(x - p[0]) > 0.004 or k: Q[i] = (x, y, z); n += 1
    return Q, n

ver = '--ver' in sys.argv; total = 0
fc = R + '/assets/models/cabinas.glb'; dc, jc, bc = abrir(fc)
for nd in jc['nodes']:
    ruta = R + '/vehicles/%s/model.glb' % nd.get('name', '?')
    if 'mesh' not in nd or not os.path.exists(ruta): continue
    d, j, b = abrir(ruta); cuerpo = [q for q in j['nodes'] if 'mesh' in q and q['name'].lower().startswith('body')]
    if not cuerpo: continue
    tri = []
    for q in cuerpo[:1]:
        for p in j['meshes'][q['mesh']]['primitives']:
            V = lee(d, j, b, p['attributes']['POSITION'])[0].astype(float); tri.append(V[lee(d, j, b, p['indices'])[0].ravel()].reshape(-1, 3, 3))
    tri = np.concatenate(tri)
    for p in jc['meshes'][nd['mesh']]['primitives']:
        P = lee(dc, jc, bc, p['attributes']['POSITION'])[0]; Q, n = ajusta(P.astype(float), tri); total += n; print(nd['name'], n, 'de', len(P))
        if not ver: pone(dc, jc, bc, p['attributes']['POSITION'], slice(None), Q)
ft = R + '/assets/models/traffic_cars.glb'; dt, jt, bt = abrir(ft)
for nd in jt['nodes']:
    if 'mesh' not in nd: continue
    ps = jt['meshes'][nd['mesh']]['primitives']; p = ps[0]; at = p['attributes']; con = os.path.exists(R + '/vehicles/%s/atlas.png' % nd['name'])
    U = lee(dt, jt, bt, at['TEXCOORD_1' if con else 'TEXCOORD_0'])[0]; cab = U[:, 0] > 7.5 if con else np.abs(U[:, 0] - 10.0) < 0.3
    if not cab.any(): continue
    P = lee(dt, jt, bt, at['POSITION'])[0]; I = lee(dt, jt, bt, p['indices'])[0].ravel().reshape(-1, 3).astype(int); tri = [P[I[~cab[I[:, 0]]]].astype(float)]
    for q in ps[1:]: V = lee(dt, jt, bt, q['attributes']['POSITION'])[0].astype(float); tri.append(V[lee(dt, jt, bt, q['indices'])[0].ravel().astype(int)].reshape(-1, 3, 3))
    Q, n = ajusta(P[cab].astype(float), np.concatenate(tri)); total += n; print('transito', nd['name'], n, 'de', int(cab.sum()))
    if not ver: pone(dt, jt, bt, at['POSITION'], cab, Q)
print('movidos' if not ver else 'asoman', total)
if not ver: open(fc, 'wb').write(dc); open(ft, 'wb').write(dt)
