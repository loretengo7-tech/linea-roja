"""Etapa 2. Relieve, calzadas, veredas, cordones y señales pintadas -> suelo.pkl (mallas por celda) y relieve.
Uso: python3 -I suelo.py <trabajo>"""
import sys, os, pickle, math
import numpy as np, shapely, mapbox_earcut
from shapely.geometry import Polygon, LineString, MultiPolygon, box, Point
from shapely.ops import unary_union
from scipy.interpolate import griddata
from scipy.ndimage import gaussian_filter, distance_transform_edt
from scipy.spatial import cKDTree

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from zona import Z

W = sys.argv[1]
V = Z.V                                # region visible (x0, n0, x1, n1)
G, BASE, CH = 8.0, Z.BASE, 120.0       # malla del relieve, cota del cruce, celda de dibujo
KERB = 0.14


def poly(r, holes=()):
    p = Polygon(r[:, :2], [h[:, :2] for h in holes if len(h) > 2])
    return p if p.is_valid else p.buffer(0)


def parts(g):
    if g.is_empty: return []
    if g.geom_type == 'Polygon': return [g]
    return [x for y in getattr(g, 'geoms', []) for x in parts(y)]




def _under(P, raw):
    """Saca los puntos que son del tablero de la autopista: el suelo lo marcan las calzadas laterales."""
    if Z.TABLERO is None: return P
    l = LineString(Z.TABLERO)
    def at(p):
        q = shapely.points(p[:, :2]); u = shapely.line_locate_point(l, q); return u, shapely.distance(l, q)
    u, v = at(raw); side = (v > 14) & (v < 28) & (u > 1) & (u < l.length - 1); u, z = u[side], raw[side, 2]
    b = np.arange(0, l.length + 1, 8.0); g = np.array([np.percentile(z[abs(u - c) < 9], 20) if (abs(u - c) < 9).sum() > 5 else np.nan for c in b])
    ok = ~np.isnan(g); g = np.interp(b, b[ok], g[ok])
    g = np.convolve(np.pad(g, 2, 'edge'), [.1, .2, .4, .2, .1], 'valid')
    u, v = at(P); off = (v < 28) & (u > 1) & (u < l.length - 1) & (P[:, 2] > np.interp(u, b, g) + 1.1)
    return P[~off]


def _dem(low, high):
    """Relieve con los puntos del terreno de PLATEAU: en estas zonas muchas calles no traen altura."""
    P = np.load(f'{W}/dem.npy').astype(float)
    P = P[(P[:, 0] > V[0] - 60) & (P[:, 0] < V[2] + 60) & (P[:, 1] > V[1] - 60) & (P[:, 1] < V[3] + 60)]
    if Z.AGUA is not None:         # el canal no hunde las orillas: el muelle cae a pico
        w = Polygon(Z.AGUA).buffer(9.0); P = P[~shapely.contains_xy(w, P[:, 0], P[:, 1])]
    nx, ny = int((V[2] - V[0]) / G) + 1, int((V[3] - V[1]) / G) + 1
    X, Y = np.meshgrid(V[0] + np.arange(nx) * G, V[1] + np.arange(ny) * G)
    H = griddata(P[:, :2], P[:, 2], (X, Y), 'linear'); N = griddata(P[:, :2], P[:, 2], (X, Y), 'nearest'); H = np.where(np.isnan(H), N, H)
    from scipy.ndimage import median_filter
    H = median_filter(H, 5, mode='nearest')
    return gaussian_filter(H, 1.6, mode='nearest') - BASE


def relief(road):
    """Altura del terreno a partir de las calles que estan a nivel del suelo."""
    pts = np.vstack([r for lod, f, q in road if lod == 3 for r, _ in q])
    tree = cKDTree(pts[:, :2])
    keep = []
    for lod, f, q in road:
        if lod != 3: continue
        for r, h in q:
            nb = tree.query_ball_point(r[:, :2], 16)
            up = np.median([r[i, 2] - pts[n, 2].min() for i, n in enumerate(nb)])
            keep.append((f, r, h, up))
    low = [k for k in keep if k[3] < 3.2]
    if Z.DEM: return _dem(low, None), low, [k for k in keep if k[3] >= 3.2]
    P = np.vstack([k[1] for k in low])
    c = np.round(P[:, :2] / 2).astype(int)
    _, i = np.unique(c, axis=0, return_index=True)
    P = _under(P[i], P)
    nx, ny = int((V[2] - V[0]) / G) + 1, int((V[3] - V[1]) / G) + 1
    X, Y = np.meshgrid(V[0] + np.arange(nx) * G, V[1] + np.arange(ny) * G)
    for _ in range(3):           # descarta lo que quede colgado (rampas de autopista)
        H = griddata(P[:, :2], P[:, 2], (X, Y), 'linear')
        N = griddata(P[:, :2], P[:, 2], (X, Y), 'nearest')
        H = np.where(np.isnan(H), N, H)
        S = gaussian_filter(H, 2.2, mode='nearest')
        fx = np.clip((P[:, 0] - V[0]) / G, 0, nx - 1.001); fy = np.clip((P[:, 1] - V[1]) / G, 0, ny - 1.001)
        s = S[fy.round().astype(int), fx.round().astype(int)]
        P = P[P[:, 2] - s < 2.5]
    H = gaussian_filter(H, 0.75, mode='nearest') - BASE
    return H, low, [k for k in keep if k[3] >= 3.2]


def height(H, x, y):
    """Interpolacion sobre los mismos triangulos de la malla (diagonal desde la esquina inferior izquierda)."""
    x = np.asarray(x, float); y = np.asarray(y, float)
    fx = np.clip((x - V[0]) / G, 0, H.shape[1] - 1.000001); fy = np.clip((y - V[1]) / G, 0, H.shape[0] - 1.000001)
    i = fx.astype(int); j = fy.astype(int); u = fx - i; v = fy - j
    a, b, c, d = H[j, i], H[j, i + 1], H[j + 1, i], H[j + 1, i + 1]
    return np.where(u >= v, a + (b - a) * u + (d - b) * v, a + (d - c) * u + (c - a) * v)


class Mesh:
    def __init__(s): s.v = []; s.c = []; s.n = []
    def add(s, xyz, kind, nor=None):
        s.v.append(xyz); s.c.append(np.full(len(xyz), kind)); s.n.append(np.repeat(np.array([[0, 0, 1.0]]) if nor is None else nor, len(xyz) if nor is None or len(nor) == 1 else 1, 0) if nor is None or len(nor) == 1 else nor)


TRI = {}
def tris(cx0, cy0):
    k = (cx0, cy0)
    if k not in TRI:
        n = int(CH / G)
        o = []
        for j in range(n):
            for i in range(n):
                a = (cx0 + i * G, cy0 + j * G); b = (a[0] + G, a[1]); c = (a[0], a[1] + G); d = (b[0], c[1])
                o += [Polygon([a, b, d]), Polygon([a, d, c])]
        TRI[k] = np.array(o, object)
    return TRI[k]


def drape(H, m, g, kind, dy, cx0, cy0):
    """Corta el poligono con los triangulos del relieve y lo apoya."""
    if g.is_empty: return
    shapely.prepare(g)
    T = tris(cx0, cy0)
    T = T[shapely.intersects(g, T)]
    full = shapely.contains_properly(g, T)
    for t in T[full]:
        p = np.array(t.exterior.coords)[:3]
        m.add(np.column_stack((p, height(H, p[:, 0], p[:, 1]) + dy)), kind)
    for piece in shapely.intersection(g, T[~full]):
        for q in parts(piece):
            if q.area < 0.0002: continue
            rings = [np.array(q.exterior.coords)[:-1]] + [np.array(h.coords)[:-1] for h in q.interiors]
            v = np.vstack(rings)
            idx = mapbox_earcut.triangulate_float64(v, np.cumsum([len(r) for r in rings]).astype(np.uint32))
            p = v[idx].reshape(-1, 3, 2)
            ar = (p[:, 1, 0] - p[:, 0, 0]) * (p[:, 2, 1] - p[:, 0, 1]) - (p[:, 1, 1] - p[:, 0, 1]) * (p[:, 2, 0] - p[:, 0, 0])
            p = p[np.abs(ar) > 1e-5]; ar = ar[np.abs(ar) > 1e-5]
            p[ar < 0] = p[ar < 0][:, ::-1]
            p = p.reshape(-1, 2)
            if len(p):
                m.add(np.column_stack((p, height(H, p[:, 0], p[:, 1]) + dy)), kind)


if __name__ == '__main__':
    bld, road, bridge, far = pickle.load(open(f'{W}/datos.pkl', 'rb'))
    H, low, high = relief(road)
    print('relieve', H.shape, H.min().round(2), H.max().round(2), 'tramos elevados', len(high))
    big = box(*V)
    l3 = {k: unary_union([poly(r, h) for f, r, h, _ in low if f in k]) for k in (('1000', '1020'), ('1020',), ('2000',), ('3000',))}
    up = unary_union([poly(r, h) for f, r, h, _ in high]) if high else Polygon()
    known = unary_union(list(l3.values()) + [up])
    l2 = {k: unary_union([poly(r, h) for lod, f, q in road if lod == 2 and f in k for r, h in q]).difference(known.buffer(0.3)) for k in (('1000', '1020'), ('2000',))}
    tidy = lambda g: g.buffer(0.12, join_style='mitre').buffer(-0.24, join_style='mitre').buffer(0.12, join_style='mitre').simplify(0.12)
    asphalt = tidy(l3[('1000', '1020')].union(l2[('1000', '1020')]).intersection(big))
    walk = tidy(l3[('2000',)].union(l2[('2000',)]).intersection(big)).difference(asphalt)
    if os.environ.get('ZONA', 'shibuya') == 'shibuya':
        from cordon import separar
        contorno = unary_union([poly(r, h) for lod, _, q in road if lod == 1 for r, h in q])
        libre = contorno.intersection(big).difference(unary_union([known, asphalt, walk]))
        extra, margen = separar(libre, Z)
        asphalt = asphalt.union(extra)
        walk = walk.union(margen)
    island = l3[('3000',)].intersection(big).simplify(0.1).buffer(0)
    asphalt = asphalt.difference(island); walk = walk.difference(island)
    walk = walk.intersection(big)
    foot = unary_union([poly(r, h) for b in bld for r, h in b['foot']])
    solid = foot.buffer(-0.35, join_style='mitre').simplify(0.2)
    lots = big.difference(unary_union([asphalt, walk, island])).difference(solid)
    lots = unary_union([p for p in parts(lots.buffer(-0.05).buffer(0.05)) if p.area > 0.5])
    pickle.dump({'H': H, 'asphalt': asphalt, 'walk': walk, 'island': island, 'lots': lots, 'foot': foot, 'cross': l3[('1020',)], 'high': high, 'V': V, 'G': G, 'BASE': BASE}, open(f'{W}/plano.pkl', 'wb'))
    print('asfalto m2', int(asphalt.area), 'vereda', int(walk.area), 'lotes', int(lots.area), 'vertices', sum(len(p.exterior.coords) for g in (asphalt, walk, lots) for p in parts(g)))
