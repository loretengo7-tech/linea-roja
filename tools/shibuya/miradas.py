"""Busca huecos en el piso de un lugar: miradas a la altura de los ojos, en todas direcciones, contra lo que se dibuja de verdad.
Una cara vista de atras no se dibuja, asi que la mirada sigue de largo. Hueco = la mirada pasa por debajo del piso, o no encuentra nada.
Uso: python3 miradas.py <carpeta con mallas.bin> [paso] [cuantos mostrar]   (necesita embreex)"""
import sys, json, struct, zlib, numpy as np
from embreex import rtcore_scene as rs
from embreex.mesh_construction import TriangleMesh
from scipy.spatial import cKDTree

f = open(sys.argv[1] + '/mallas.bin', 'rb'); n, = struct.unpack('<I', f.read(4)); ix = json.loads(f.read(n)); T, N, S, KK = [], [], [], []; paso = float(sys.argv[2]) if len(sys.argv) > 2 else 3.0
for e in ix:
    b = f.read(e['z'])
    if e['t'] == 'solido' or not e['i']: continue
    b = zlib.decompress(b); v = e['v']; p = np.frombuffer(b, '<f4', v * 3).reshape(-1, 3); nn = np.frombuffer(b, '<f4', v * 3, v * 12).reshape(-1, 3); i = np.frombuffer(b, '<i4', e['i'], len(b) - e['i'] * 4).reshape(-1, 3)
    T.append(p[i]); N.append(nn[i[:, 0]]); S.append(np.full(len(i), e['t'] == 'suelo')); KK.append(np.frombuffer(b, '<f4', v, v * 24)[i[:, 0]].astype(int) if e['t'] == 'suelo' else np.full(len(i), 99))
T = np.vstack(T); N = np.vstack(N); S = np.concatenate(S); KK = np.concatenate(KK); g = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); g /= np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-9)
suma = (g[S] * N[S]).sum(1); g = g * (1 if np.median(suma) > 0 else -1)      # hacia donde mira la cara segun como esta dibujada
sc = rs.EmbreeScene(); TriangleMesh(sc, T.astype(np.float32))
piso = S & (N[:, 1] > .7) & (KK < 20) & (KK != 11) & (KK != 12); c = T[piso].mean(1); sel = T[piso]; ar = np.linalg.norm(np.cross(sel[:, 1] - sel[:, 0], sel[:, 2] - sel[:, 0]), axis=1) / 2
rng = np.random.default_rng(1); q = rng.choice(len(sel), min(60000, int(ar.sum() / paso ** 2)), p=ar / ar.sum()); w = rng.dirichlet((1, 1, 1), len(q)); O = (sel[q] * w[:, :, None]).sum(1)
lo, hi = O.min(0), O.max(0); _en = np.arange(len(O)); k_ = ((O[:, [0, 2]] > lo[[0, 2]] + 25) & (O[:, [0, 2]] < hi[[0, 2]] - 25)).all(1); O, _en = O[k_], _en[k_]
# de lo que esta tapado (adentro de una casa) no se mira
up = sc.run((O + [0, .3, 0]).astype(np.float32), np.tile(np.float32([0, 1, 0]), (len(O), 1)), query='DISTANCE'); O, _en = O[up > 200], _en[up > 200]
K = 10; o = np.repeat(O + [0, 1.6, 0], K, 0); a = rng.uniform(0, 2 * np.pi, len(o)); d = np.column_stack((np.cos(a), -np.tan(rng.uniform(.10, 1.0, len(o))), np.sin(a))); d /= np.linalg.norm(d, axis=1, keepdims=True)
r0 = o.copy(); fin = np.full(len(o), -1); viva = np.arange(len(o)); 
for _ in range(12):
    r = sc.run(r0[viva].astype(np.float32), d[viva].astype(np.float32), query='INTERSECT', output=1) if len(viva) else None
    if r is None: break
    t, h = r['tfar'], r['primID']; ok = h >= 0; frente = ok & ((g[h] * d[viva]).sum(1) < 0); fin[viva[frente]] = h[frente]; sigue = ok & ~frente; r0[viva[sigue]] += d[viva[sigue]] * (t[sigue] + .002)[:, None]; viva = viva[sigue]
nada = fin < 0; tk = cKDTree(c[:, [0, 2]])
# donde cruzo el piso: bajando desde los ojos, a la altura del piso mas cercano
s = 1.6 / -d[:, 1]; x = o + d * s[:, None]; _, j = tk.query(x[:, [0, 2]]); x = o + d * ((o[:, 1] - c[j, 1]) / -d[:, 1])[:, None]
mal = nada & (np.abs(x[:, [0, 2]] - c[j][:, [0, 2]]).max(1) < 30); lejos = ((x[:, [0, 2]] > lo[[0, 2]] + 12) & (x[:, [0, 2]] < hi[[0, 2]] - 12)).all(1); mal &= lejos
try: VE = [(v['x'], v['z'], v['w']) for v in json.load(open(sys.argv[1] + '/plano.json'))['venues']]      # la puerta de un local: el interior lo pone el juego
except OSError: VE = []
m = np.nonzero(mal)[0]; A, B = o[m][:, [0, 2]], x[m][:, [0, 2]]; B = A + (B - A) * 1.6
for vx, vz, vw in VE:
    u = np.clip((([vx, vz] - A) * (B - A)).sum(1) / ((B - A) ** 2).sum(1), 0, 1); mal[m[np.linalg.norm(A + (B - A) * u[:, None] - [vx, vz], axis=1) < vw / 2 + 1.2]] = False
print(sys.argv[1].split('/')[-1], 'miradas', len(o), 'se cuelan', int(mal.sum()), 'por cien mil', round(mal.sum() / max(len(o), 1) * 1e5, 1))
KO = np.repeat(KK[piso][q][_en], K); cu = {}
for k in np.unique(KO): print('   suelo', int(k), 'miradas', int((KO == k).sum()), 'huecos', int(mal[KO == k].sum()), end=';')
print(); X = x[mal]
for p in X: cu.setdefault((round(p[0] / 6), round(p[2] / 6)), []).append(p)
for k, L in sorted(cu.items(), key=lambda q: -len(q[1]))[:int(sys.argv[3]) if len(sys.argv) > 3 else 8]: print('  ', len(L), np.mean(L, 0).round(1).tolist())
