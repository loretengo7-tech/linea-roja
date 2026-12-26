"""Llena los terrenos vacios entre edificios: estacionamientos por hora y placitas con arboles, bancos y expendedoras -> claves "autos" y "plaza" de plano.json.
No pisa edificios, calles, agua, parques, caminos de la gente, puertas ni nada ya puesto. Uso: ZONA=<id> python3 baldios.py <trabajo> <plano.json> [otro plano.json igual]"""
import sys, os, pickle, json, math, re
import numpy as np, shapely
from shapely.geometry import Point, Polygon, LineString
from shapely.ops import unary_union
from scipy import ndimage
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from zona import Z, ID
W, SAL = sys.argv[1], sys.argv[2:]
J = json.load(open(SAL[0])); d = pickle.load(open(f'{W}/calle.pkl', 'rb')); rng = np.random.default_rng(sum(map(ord, ID)) * 7)
IDX = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/lugares/indice.json'); HITOS = next((l['hitos'] for l in json.load(open(IDX)) if l['id'] == ID), [])
U = lambda g: g if hasattr(g, 'geom_type') else unary_union([q for q in g if hasattr(q, 'geom_type')]) if isinstance(g, (list, tuple)) else Polygon()
R = J['relief']; H = np.array(R['h']).reshape(R['ny'], R['nx'])
def alto(x, z):
    i, j = (x - R['x']) / R['g'], (z - R['n']) / R['g']; a, b = int(np.clip(i, 0, R['nx'] - 2)), int(np.clip(j, 0, R['ny'] - 2)); u, v = i - a, j - b
    return (H[b, a] * (1 - u) + H[b, a + 1] * u) * (1 - v) + (H[b + 1, a] * (1 - u) + H[b + 1, a + 1] * u) * v
G = 1.0; X0, Y0, X1, Y1 = Z.P[0] + 14, Z.P[1] + 14, Z.P[2] - 14, Z.P[3] - 14
xs, ys = np.arange(X0, X1, G), np.arange(Y0, Y1, G); X, Y = np.meshgrid(xs, ys); libre = np.ones(X.shape, bool)
def saca(g, b=0.):
    global libre
    g = U(g)
    if g.is_empty: return
    if b: g = g.buffer(b)
    shapely.prepare(g); libre &= ~shapely.contains_xy(g, X, Y)
def puntos(P, r):      # circulos alrededor de cosas ya puestas
    for x, y in P:
        i0, i1 = int((x - r - X0) / G), int((x + r - X0) / G) + 2; j0, j1 = int((y - r - Y0) / G), int((y + r - Y0) / G) + 2
        i0, j0 = max(i0, 0), max(j0, 0)
        if i0 < i1 and j0 < j1: libre[j0:j1, i0:i1] &= np.hypot(X[j0:j1, i0:i1] - x, Y[j0:j1, i0:i1] - y) > r
saca(d['foot'], .9); saca(d['asphalt'], .6); saca(d['alley'], .2); saca(d.get('verde', []), .3); saca(d.get('bosque', []), .3); saca(d.get('rio', []), 3.); saca(d.get('puentes', []), 1.)
for a in J.get('agua', []):
    if len(a) > 2: saca(Polygon([(q[0], -q[1]) for q in a]).buffer(0), 2.5)
walk = U(d['walk']); cal = U(d.get('calzada', d['asphalt'])); saca(walk.intersection(cal.buffer(4.5)))      # la vereda pegada a la calle queda para caminar
puntos([(c[i], -c[i + 1]) for c in J['cross'] for i in (0, 2)], 5); puntos([(v['x'] + v['ox'] * 2, -v['z'] - v['oz'] * 2) for v in J['venues']], 6)
puntos([(h['out'][0], -h['out'][1]) for h in J['houses'] + J['homes'] if 'out' in h], 7)
puntos([(v[0], -v[1]) for v in J['vend']], 1.5); puntos([(v[0], -v[1]) for v in J['yatai']], 3.5)
for k in ('extra', 'roji', 'japon'): puntos([(v[1], -v[2]) for v in J[k]], 2.0 if k != 'japon' else 2.6)
for k, l in J['props'].items(): puntos([(l[i], -l[i + 1]) for i in range(0, len(l), 4)], {'tree': 1.8, 'arbol': 2.2, 'pino': 1.8, 'bikes': 2.0}.get(k, 1.0))
puntos([(h[1], -h[2]) for h in HITOS if len(h) > 2 and isinstance(h[1], (int, float))], 26)
P = np.array(J['ped']).reshape(-1, 2) * [1, -1]; e = np.array(J['pede']).reshape(-1, 3)[:, :2].astype(int); T = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../data/life/story.json')).read()
sen = np.concatenate([P[e[:, 0]] + (P[e[:, 1]] - P[e[:, 0]]) * k for k in np.linspace(0, 1, 9)]); m = np.zeros(X.shape, bool)
i, j = ((sen[:, 0] - X0) / G).round().astype(int), ((sen[:, 1] - Y0) / G).round().astype(int); ok = (i >= 0) & (j >= 0) & (i < X.shape[1]) & (j < X.shape[0]); m[j[ok], i[ok]] = 1
libre &= ndimage.distance_transform_edt(~m) * G > 1.2
puntos([(float(x), -float(z)) for x, z in re.findall(r'[pw]:%s:(-?[\d.]+):(-?[\d.]+)' % ID, T)], 15)      # donde pasan las escenas no se agrega nada
edge = np.array([[*p, *q] for g in getattr(U(d['foot']).boundary, 'geoms', [U(d['foot']).boundary]) for p, q in zip(list(g.coords)[:-1], list(g.coords)[1:]) if math.dist(p[:2], q[:2]) > 5])[:, :4] if not U(d['foot']).is_empty else np.zeros((0, 4))
def cabe(x, y, a, w, l):      # w a lo ancho, l a lo largo del rumbo a
    u, v = np.meshgrid(np.linspace(-l / 2, l / 2, max(3, int(l / .7))), np.linspace(-w / 2, w / 2, max(3, int(w / .7)))); c, s = math.cos(a), math.sin(a)
    i, j = ((x + u * c - v * s - X0) / G).round().astype(int), ((y + u * s + v * c - Y0) / G).round().astype(int)
    return i.min() >= 0 and j.min() >= 0 and i.max() < X.shape[1] and j.max() < X.shape[0] and libre[j, i].all()
def ocupa(x, y, a, w, l):
    dx, dy = X - x, Y - y; c, s = math.cos(a), math.sin(a); libre[(abs(dx * c + dy * s) < l / 2) & (abs(-dx * s + dy * c) < w / 2)] = False
def plano(x, y, r=4.): q = [alto(x + a * r, -y + b * r) for a in (-1, 0, 1) for b in (-1, 0, 1)]; return max(q) - min(q) < .35
autos, plaza = [], []
# 1. estacionamientos: filas de lugares de 2,6 x 5,2 con pasillo de 5 m adelante, paralelas a la pared mas cercana
for _ in range(60):
    D = ndimage.distance_transform_edt(libre) * G; cand = np.argwhere(D > 5.2)
    if not len(cand) or len(autos) >= 40: break
    q = cand[rng.integers(len(cand), size=min(260, len(cand)))]; mejor = None
    for j, i in q:
        x, y = X[j, i], Y[j, i]
        if any(math.hypot(x - g[0], y + g[1]) < 15 for g in autos): continue
        k = np.argmin(np.hypot((edge[:, 0] + edge[:, 2]) / 2 - x, (edge[:, 1] + edge[:, 3]) / 2 - y)) if len(edge) else None; b = math.atan2(edge[k, 3] - edge[k, 1], edge[k, 2] - edge[k, 0]) if k is not None else 0.
        for a in (b + math.pi / 2, b - math.pi / 2):
            for n in ((7, 5, 4, 3), (5, 4, 3), (4, 3))[len(autos) % 3]:
                if mejor and n <= mejor[0]: break
                if cabe(x + math.cos(a) * 2.4, y + math.sin(a) * 2.4, a, n * 2.6, 10.2) and plano(x, y): mejor = (n, x, y, a); break
    if not mejor: break
    n, x, y, a = mejor; autos.append([round(float(x), 2), round(float(-y), 2), round(-a, 3), n, int(rng.integers(1 << 16))]); ocupa(x + math.cos(a) * 2.4, y + math.sin(a) * 2.4, a, n * 2.6 + 1.5, 11.6)
# 2. placitas: arbol cada 9 m, banco debajo, canteros y expendedoras contra la pared
D = ndimage.distance_transform_edt(libre) * G; cand = np.argwhere(D > 2.6); rng.shuffle(cand); pu = []
for j, i in cand:
    if len(pu) >= 300: break
    x, y = X[j, i], Y[j, i]
    if any(math.hypot(x - g[0], y - g[1]) < 6.6 for g in pu) or not libre[j, i]: continue
    pu.append((x, y)); r = D[j, i]; t = rng.uniform(0, 6.28)
    plaza.append(['tree' if rng.random() < .72 else 'planter', round(float(x), 2), round(float(-y), 2), round(t, 3), round(float(np.clip(.42 + r * .05, .5, .95)), 2)])
    if r > 4.5:
        for _ in range(2):
            t += rng.uniform(1.5, 3.); bx, by = x + math.cos(t) * 2.1, y + math.sin(t) * 2.1
            plaza.append([['bench', 'bench', 'bikes', 'planter'][rng.integers(4)], round(float(bx), 2), round(float(-by), 2), round(-t, 3), 1.0])
for s in SAL: json.dump({**json.load(open(s)), 'autos': autos, 'plaza': plaza}, open(s, 'w'), ensure_ascii=False, separators=(',', ':'))
print(ID, 'estacionamientos', len(autos), 'lugares', sum(a[3] for a in autos), 'placitas', len(plaza), 'libre m2', int(libre.sum()))
