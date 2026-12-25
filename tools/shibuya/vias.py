"""Etapa 3. Ejes de las calles principales (grafo del trafico), tramos cubiertos y senales pintadas -> vias.pkl
Uso: python3 -I vias.py <trabajo>"""
import sys, os, pickle, math
import numpy as np, shapely
from shapely.geometry import Polygon, LineString, Point, box
from shapely.ops import unary_union, substring
from skimage.graph import route_through_array
from skimage.draw import polygon as fillp
from scipy.ndimage import distance_transform_edt, gaussian_filter1d
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from zona import Z
W = sys.argv[1]
d = pickle.load(open(f'{W}/plano.pkl', 'rb'))
V = d['V']
# Nodos: nombre -> (este, norte). Los tramos listan puntos de paso aproximados; el eje exacto sale del poligono de calzada (ver zona_<id>.py)
N, E, WIDTH = Z.N, Z.E, Z.WIDTH
S = 1.0
nx, ny = int((V[2] - V[0]) / S), int((V[3] - V[1]) / S)


def raster(g):
    m = np.zeros((ny, nx), bool)
    for p in getattr(g, 'geoms', [g]):
        if p.geom_type != 'Polygon': continue
        c = np.array(p.exterior.coords); r, q = fillp((c[:, 1] - V[1]) / S - .5, (c[:, 0] - V[0]) / S - .5, m.shape); m[r, q] = True
    for p in getattr(g, 'geoms', [g]):
        for i in p.interiors:
            c = np.array(i.coords); r, q = fillp((c[:, 1] - V[1]) / S - .5, (c[:, 0] - V[0]) / S - .5, m.shape); m[r, q] = False
    return m


def track(mask, pts):
    dt = distance_transform_edt(mask) * S
    cost = np.where(mask, 1.0 / (np.minimum(dt, 9.0) + 0.3) ** 1.5 + 0.02, 6.0)
    out = []
    for a, b in zip(pts[:-1], pts[1:]):
        ij = lambda p: (int(np.clip((p[1] - V[1]) / S, 0, ny - 1)), int(np.clip((p[0] - V[0]) / S, 0, nx - 1)))
        r, _ = route_through_array(cost, ij(a), ij(b), fully_connected=True, geometric=True)
        out += r if not out else r[1:]
    p = np.array(out, float)[:, ::-1] * S + [V[0] + S / 2, V[1] + S / 2]
    return p


def smooth(p, sg):
    l = LineString(p); n = max(4, int(l.length / 2.0))
    q = np.array([l.interpolate(t, normalized=True).coords[0] for t in np.linspace(0, 1, n + 1)])
    f = np.column_stack([gaussian_filter1d(np.concatenate([2 * q[0, k] - q[1:40, k][::-1], q[:, k], 2 * q[-1, k] - q[-40:-1, k][::-1]]), sg)[len(q[1:40]):][:len(q)] for k in (0, 1)])
    f[0], f[-1] = q[0], q[-1]
    return f


# Tramos que la foto aerea no ve (bajo la estacion, las vias y el parque elevado)
asphalt = d['asphalt']
patch = []
for path, hw in Z.PARCHES:
    patch.append(LineString(path).buffer(hw, cap_style='flat', join_style='round'))
patch = unary_union(patch) if patch else Polygon()
asphalt = asphalt.union(patch).buffer(0.3, join_style='mitre').buffer(-0.3, join_style='mitre')
walkp = patch.buffer(2.6, cap_style='flat').difference(asphalt)
d['asphalt'] = asphalt
d['walk'] = d['walk'].difference(asphalt).union(walkp.difference(d['island'])).difference(asphalt)
d['lots'] = d['lots'].difference(asphalt).difference(d['walk'])
m = raster(unary_union([asphalt, d['island'].buffer(0.5)]))
edges = []
for a, b, via in E:
    p = smooth(track(m, [N[a]] + via + [N[b]]), 5.0)
    edges.append({'a': a, 'b': b, 'p': p})
A = raster(unary_union([asphalt, d['island'].buffer(0.3)]))


def widths(p):
    t = np.gradient(p, axis=0); t /= np.linalg.norm(t, axis=1)[:, None]; nr = np.column_stack((-t[:, 1], t[:, 0]))
    w = []
    for s in (1, -1):
        r = np.zeros(len(p)); on = np.ones(len(p), bool)
        for q in np.arange(0.25, 27, 0.25):
            x = p + nr * s * q
            j = np.clip(((x[:, 1] - V[1]) / S).astype(int), 0, ny - 1); i = np.clip(((x[:, 0] - V[0]) / S).astype(int), 0, nx - 1)
            on &= A[j, i]; r[on] = q
        w.append(r)
    return w[0], w[1], nr


for e in edges:
    p = e['p']
    for it in range(3):          # corre el eje al medio de la calzada, sin seguir las bocacalles
        l, r, nr = widths(p)
        tot = np.median(l + r)
        off = np.where(np.abs(l + r - tot) < 0.22 * tot, (l - r) / 2, np.nan)
        k = np.arange(len(p)); ok = ~np.isnan(off)
        off = np.interp(k, k[ok], off[ok]) if ok.sum() > 3 else np.zeros(len(p))
        ramp = np.clip(np.minimum(k, k[::-1]) / 8.0, 0, 1)
        off = gaussian_filter1d(off, 6) * ramp
        q = p + nr * off[:, None]
        q = np.column_stack([gaussian_filter1d(q[:, c], 3.0, mode='nearest') for c in (0, 1)]); q[0], q[-1] = p[0], p[-1]
        p = q
    L = LineString(p); n = max(4, int(L.length / 2)); p = np.array([L.interpolate(t, normalized=True).coords[0] for t in np.linspace(0, 1, n + 1)])
    e['p'] = p; e['l'], e['r'], _ = widths(p)
    e['w'] = float(np.median(e['l'] + e['r'])); e['w'] = WIDTH.get((e['a'], e['b']), e['w']); e['main'] = e['w'] >= 7.0
d['edges'], d['nodes'] = edges, N
pickle.dump(d, open(f'{W}/vias.pkl', 'wb'))
for e in edges: print(e['a'], e['b'], 'largo', int(LineString(e['p']).length), 'ancho', round(e['w'], 1), 'min', round(float(min((e['l'] + e['r'])[3:-3], default=0)), 1), 'desvio', round(float(np.median(e['l'] - e['r'])), 1))
