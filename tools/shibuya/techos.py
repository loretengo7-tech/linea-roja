"""Faroles, postes, arboles y cables que atravesarian una autopista elevada, un puente o un alero.   python3 techos.py <carpeta con mallas.bin> <plano.json> [solo mirar]
Anota en el plano `tapados`: por cada clase de objeto, los numeros que el juego no pone; `wires`, los cables que chocan con algo. Se puede repetir. Necesita embreex."""
import sys, json, struct, zlib, numpy as np
from embreex import rtcore_scene as rs
from embreex.mesh_construction import TriangleMesh
f = open(sys.argv[1] + '/mallas.bin', 'rb'); n, = struct.unpack('<I', f.read(4)); ix = json.loads(f.read(n)); T, S = [], []
for e in ix:
    b = f.read(e['z'])
    if e['t'] == 'solido' or not e['i']: continue
    b = zlib.decompress(b); v = e['v']; p = np.frombuffer(b, '<f4', v * 3).reshape(-1, 3); i = np.frombuffer(b, '<i4', e['i'], len(b) - e['i'] * 4).reshape(-1, 3); T.append(p[i]); S.append(np.full(len(i), e['t'] == 'suelo'))
T = np.vstack(T).astype(np.float32); S = np.concatenate(S); g = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); g /= np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-9); plano = abs(g[:, 1]) > .7
todo, piso, techo = rs.EmbreeScene(), rs.EmbreeScene(), rs.EmbreeScene(); TriangleMesh(todo, T); TriangleMesh(piso, T[S & plano]); TriangleMesh(techo, T[plano])
P = json.load(open(sys.argv[2])); arriba = lambda q: np.tile(np.float32([0, 1, 0]), (len(q), 1))
def suelo(q):
    o = np.column_stack((q[:, 0], np.full(len(q), -80.), q[:, 1])).astype(np.float32); d = piso.run(o, arriba(q), query='DISTANCE'); return np.where(d < 400, d - 80, np.nan)
ALTO = {'lamp': 6.0, 'pole': 8.6, 'tree': 5.0, 'arbol': 5.0}; R = {}; an = np.radians(np.arange(0, 360, 60))
for k, h in ALTO.items():
    l = np.array(P['props'].get(k, []), float).reshape(-1, 4)
    if not len(l): continue
    y = suelo(l[:, :2]); mal = np.zeros(len(l), bool)
    for dx, dz in [(0, 0)] + [(np.cos(a) * r, np.sin(a) * r) for a in an for r in [.22 if k == 'pole' else .6]]:
        o = np.column_stack((l[:, 0] + dx, np.nan_to_num(y) + 2.1, l[:, 1] + dz)).astype(np.float32); mal |= (techo.run(o, arriba(l), query='DISTANCE') < h - 2.1) & ~np.isnan(y)
    if mal.any(): R[k] = np.nonzero(mal)[0].tolist()
l = np.array(P['props'].get('pole', []), float).reshape(-1, 4); W = P.get('wires', []); no = set(R.get('pole', []))
if len(W):
    y = np.nan_to_num(suelo(l[:, :2])); a, b = np.array([int(w[0]) for w in W]), np.array([int(w[1]) for w in W]); mal = np.array([x in no or z in no for x, z in zip(a, b)])
    for h in (6.4, 7.8):
        A = np.column_stack((l[a, 0], y[a] + h, l[a, 1])); B = np.column_stack((l[b, 0], y[b] + h, l[b, 1])); d = B - A; L = np.linalg.norm(d, axis=1); u = d / np.maximum(L, .01)[:, None]; r = todo.run((A + u * .5).astype(np.float32), u.astype(np.float32), query='DISTANCE'); mal |= r < L - 1.0
    if mal.any(): R['wires'] = np.nonzero(mal)[0].tolist()
print(sys.argv[2].split('/')[-2], {k: '%d de %d' % (len(v), len(W) if k == 'wires' else len(P['props'][k]) // 4) for k, v in R.items()})
if len(sys.argv) < 4:
    P['tapados'] = R; json.dump(P, open(sys.argv[2], 'w'), ensure_ascii=False, separators=(',', ':'))
