"""Etapa 8. Que piezas de la malla se ven desde cada baldosa de calle -> <salida>/vista.json. En el juego lo tapado ni se manda a dibujar.
Se tiran rayos (embree) desde varios puntos y alturas de cada baldosa, y se suma lo que ven las vecinas para no quedarse corto.
Uso: python3 vista.py <trabajo> <salida>"""
import base64, json, math, pickle, struct, sys, zlib
import numpy as np, shapely
from shapely.geometry import box
from shapely.ops import unary_union
from embreex import rtcore_scene as rtcs
from embreex.mesh_construction import TriangleMesh
W, OUT = sys.argv[1:3]
T, RAYS = 20.0, 9000


class B: pass


sys.modules['__main__'].B = B
f = open(f'{OUT}/mallas.bin', 'rb'); index = json.loads(f.read(struct.unpack('<I', f.read(4))[0]))
names, tri, own = [], [], []
for e in index:
    b = f.read(e['z'])
    if e['t'] == 'solido' or e['n'].startswith(('campo', 'monte')): continue
    b = zlib.decompress(b); n = e['v']
    p = np.frombuffer(b[:n * 12], '<f4').reshape(-1, 3); ix = np.frombuffer(b[len(b) - e['i'] * 4:], '<i4').reshape(-1, 3)
    names.append(e['n']); tri.append(p[ix]); own.append(np.full(len(ix), len(names) - 1))
tri = np.vstack(tri).astype('<f4'); own = np.concatenate(own)
scene = rtcs.EmbreeScene(); TriangleMesh(scene, tri)
J = json.load(open(f'{OUT}/plano.json')); R = J['relief']; HH = np.array(R['h']).reshape(R['ny'], R['nx'])
def ground(x, z):
    a = np.clip(((x - R['x']) / R['g']).round().astype(int), 0, R['nx'] - 1); b = np.clip(((-z - R['n']) / R['g']).round().astype(int), 0, R['ny'] - 1); return HH[b, a]
d = pickle.load(open(f'{W}/calle.pkl', 'rb')); foot = d['foot'].buffer(.3); shapely.prepare(foot)
q_ = np.array([J['play']] + J.get('mas', [])); x0, z0 = q_[:, :2].min(0).tolist(); x1, z1 = q_[:, 2:].max(0).tolist(); nx, nz = int(math.ceil((x1 - x0) / T)), int(math.ceil((z1 - z0) / T))
# direcciones: parejas en rumbo, juntas cerca del horizonte
k = np.arange(RAYS); az = k * 2.399963; el = np.radians(-9 + 70 * ((k + .5) / RAYS) ** 1.6); D = np.column_stack((np.cos(el) * np.cos(az), np.sin(el), np.cos(el) * np.sin(az))).astype('<f4')
rng = np.random.default_rng(3); seen = np.zeros((nz, nx, len(names)), bool); open_ = np.zeros((nz, nx), bool)
for j in range(nz):
    for i in range(nx):
        q = np.column_stack((x0 + (i + rng.random(40)) * T, z0 + (j + rng.random(40)) * T)); q = q[~shapely.contains_xy(foot, q[:, 0], -q[:, 1])][:6]
        if not len(q): continue
        open_[j, i] = True
        for a, (x, z) in enumerate(q):
            o = np.array([x, ground(x, z) + (1.7, 5.5, 3.0, 8.0, 1.2, 4.0)[a], z], '<f4'); h = scene.run(np.tile(o, (RAYS, 1)), D); h = h[h >= 0]; seen[j, i, np.unique(own[h])] = True
P = np.pad(seen, ((1, 1), (1, 1), (0, 0))); out = np.zeros_like(seen)
for a in (0, 1, 2):
    for b in (0, 1, 2): out |= P[a:a + nz, b:b + nx]
big = [i for i, n in enumerate(names) if n.startswith('suelo')]
bits = np.packbits(out.reshape(nz * nx, -1), axis=1)
json.dump(dict(t=T, nx=nx, nz=nz, x=x0, z=z0, names=names, row=bits.shape[1], bits=base64.b64encode(bits.tobytes()).decode()), open(f'{OUT}/vista.json', 'w'), separators=(',', ':'))
cnt = np.bincount(own, minlength=len(names)); m = out[open_] @ cnt
print('piezas', len(names), 'triangulos', cnt.sum(), 'a la vista en promedio', int(m.mean()), 'peor', int(m.max()), 'piezas vistas', round(out[open_].sum(1).mean(), 1))
