"""Etapa 6. Mallas por celda (edificios, carteles, suelo, colisiones, horizonte), mapa de luz nocturna y datos del barrio.
Uso: python3 -I malla.py <trabajo> <salida>   -> <salida>/mallas.bin, luz.png y plano.json (hornear.gd los pasa a recursos de Godot)
Ejes de salida: x = este, y = arriba, z = -norte, todo relativo al origen de la zona."""
import json, math, os, pickle, struct, sys, zlib
import numpy as np, shapely, mapbox_earcut
from PIL import Image
from shapely.geometry import LineString, Point, Polygon, box
from shapely.ops import unary_union
from scipy.ndimage import gaussian_filter, gaussian_filter1d
from scipy.spatial import cKDTree
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import suelo
from zona import Z
W, OUT = sys.argv[1], sys.argv[2]
V, BASE, CH = suelo.V, suelo.BASE, suelo.CH


class B: pass


sys.modules['__main__'].B = B
bld, road, bridge, far = pickle.load(open(f'{W}/datos.pkl', 'rb'))
d = pickle.load(open(f'{W}/calle.pkl', 'rb')); E = pickle.load(open(f'{W}/edif.pkl', 'rb'))
H = d['H']; ht = lambda x, y: suelo.height(H, x, y)
all_b, slots = E['all_b'], E['slots']
rng = np.random.default_rng(5)
walk, asphalt, alley = d['walk'], d['asphalt'], d['alley']
open_ = unary_union([walk, asphalt, alley, d['lots'], d['island']]).buffer(.1); shapely.prepare(open_)
street = unary_union([walk, alley, asphalt]).buffer(.3); shapely.prepare(street)
foot = unary_union([o.f for o in all_b]); shapely.prepare(foot)
tree = shapely.STRtree([o.f for o in all_b])
A = np.array(Z.FOCO[0], float)
foco = LineString(Z.FOCO) if len(Z.FOCO) > 1 else Point(Z.FOCO[0])       # donde se amontonan los carteles y las luces
# Boca del tunel de la autopista: afuera de la zona jugable se saca el suelo y lo edificado que lo taparia
def boca():
    for e in d['edges']:
        if Z.BOCA and Z.BOCA[0] in (e['a'], e['b']):
            l = LineString(e['p'] if e['b'] == Z.BOCA[0] else e['p'][::-1]); u = l.length - Z.BOCA[1]
            p, q = np.array(l.interpolate(u).coords[0]), np.array(l.interpolate(u - 8).coords[0]); f = (p - q) / np.linalg.norm(p - q)
            return LineString([p, p + f * 100]).buffer(11.0, cap_style='flat')
    return Polygon()
BOCA = boca()
if not BOCA.is_empty:
    fuera = [o for i, o in enumerate(all_b) if o.f.intersects(BOCA)]; con = {s['b'] for s in slots}
    for i, o in enumerate(all_b):
        if o in fuera:
            assert i not in con, 'un local quedo sobre la boca del tunel'
            o.faces = []; print('se saca un edificio de la boca', o.c.round())
AGUA = Polygon(Z.AGUA).buffer(0) if Z.AGUA is not None else Polygon()
if not AGUA.is_empty: AGUA = AGUA.intersection(box(*V)).difference(unary_union([walk, asphalt]).buffer(.6)).difference(unary_union([o.f for o in all_b]).buffer(.4)).buffer(-.8).buffer(.8); AGUA = unary_union([q for q in suelo.parts(AGUA) if q.area > 60])
C = {}          # (capa, i, j) -> listas


def out(layer, at, **a):
    k = (layer, int((at[0] - V[0] + 480) // CH), int((at[1] - V[1] + 480) // CH))
    C.setdefault(k, []).append(a)


def tri(poly2, holes=()):
    r = [poly2] + list(holes); v = np.vstack(r)
    return mapbox_earcut.triangulate_float64(v[:, :2].astype(float), np.cumsum([len(q) for q in r]).astype(np.uint32)).reshape(-1, 3)


def face(layer, c, P3, ix, n, uv, uv2, col, cus):
    """Cara plana. P3 en este/norte/altura. El frente de Godot es horario."""
    k = len(P3)
    a = P3[ix]; g = np.cross(a[:, 1] - a[:, 0], a[:, 2] - a[:, 0]) @ n
    ix = np.where(g[:, None] > 0, ix[:, ::-1], ix)
    pos = np.column_stack((P3[:, 0], P3[:, 2], -P3[:, 1])); nor = np.tile([n[0], n[2], -n[1]], (k, 1))
    out(layer, c, p=pos, n=nor, u=np.asarray(uv, float), v=np.tile(uv2, (k, 1)) if uv2 is not None else None, c=np.tile(col, (k, 1)), q=np.tile(cus, (k, 1)) if cus is not None else None, i=ix)


# ------------------------------------------------ edificios
SHOP_USE = {'402', '403', '413', '401', '412'}
PAL = np.array([(1, .72, .42), (1, .86, .66), (.75, .88, 1), (1, .95, .86), (1, .5, .3), (.5, .8, 1), (1, .6, .8), (.7, 1, .8)])
by_wall = {}
for si, s in enumerate(slots): by_wall.setdefault((s['b'], s['wi']), []).append(s)
glow, signs = [], []        # luz al mapa: (x, n, color, fuerza, radio)
stat = dict(tri=0)
walls_street = []


def style_of(o):
    r = rng.random(); u = o.use
    if u in ('411',) or (u == '413' and o.h < 9): return 8
    if u == '412': return 3
    if u == '403': return 9
    if u in ('421', '422'): return 4
    if u == '402' and o.area > 1100: return 5
    if o.h > 62: return 0 if r < .62 else 1
    if o.area < 260 and o.h < 48: return 2 if r < .6 else (4 if r < .8 else 0)
    return 1 if r < .42 else (0 if r < .62 else (2 if r < .82 else 4))


# Edificios que cruzan la calle por arriba: se les abre un pasaje de cinco metros de alto en lugar de taparla
from shapely.geometry import LineString
CORR, passages = [], {}
for e in d['edges']:
    c = LineString([q[:2] for q in e['p']]); CORR.append((c.buffer(max(1.5, min(e['w'] / 2 - 1, e.get('lanes', 1) * e.get('lw', 3.0) + .2)), cap_style='flat'), c.buffer(e['w'] / 2), c.buffer(e['w'] / 2 + 2.6)))
road_in, walk_in = [], []
for bi, o in enumerate(all_b):
    hit = [c for c in CORR if c[0].intersects(o.f) and c[0].intersection(o.f).area > 2]
    if not hit: continue
    way = unary_union([c[2] for c in hit]).simplify(.3); full = o.f.union(o.f.buffer(6.5).buffer(-6.5)).buffer(0)      # incluye los puentes entre dos bloques, que no figuran en la planta
    K = way.intersection(full); K = max(suelo.parts(K), key=lambda q: q.area)
    xy = np.array(K.exterior.segmentize(3).coords); passages[bi] = (K, float(ht(xy[:, 0], xy[:, 1]).max()) + 5.0, way, full)
    r = unary_union([c[1] for c in hit]).intersection(K); road_in.append(r); walk_in.append(K.difference(r))
    print('pasaje bajo', o.i, 'm2', round(K.area), 'techo', round(passages[bi][1], 1), 'edificio hasta', round(o.top, 1))


for bi, o in enumerate(all_b):
    st = style_of(o); seed, seed2, hue = rng.random(), rng.random(), rng.random()
    acc = PAL[rng.integers(len(PAL))]; near = foco.distance(Point(o.c)); shopz = o.use in SHOP_USE and near < Z.COMERCIO
    c0 = o.c; ref = float(ht(*o.c)); H_ = o.top - ref
    lots_ = len(o.faces)
    for wi, (r, hs, n) in enumerate(o.faces):
        P3 = np.column_stack((r[:, 0], r[:, 1], r[:, 2] - BASE))
        if n[2] < -.5 and P3[:, 2].mean() < o.g1 + 1: continue
        if abs(n[2]) > .35:      # techo
            ix = tri(P3 if n[2] > 0 else P3, [np.column_stack((h[:, 0], h[:, 1], h[:, 2])) for h in hs]); Q = np.vstack([P3] + [np.column_stack((h[:, 0], h[:, 1], h[:, 2] - BASE)) for h in hs])
            tile = 12 if (n[2] < .985 and st == 8) else 7
            face('edif', c0, Q, ix, n, Q[:, :2], (30, H_), (*acc, .5), (seed, tile / 32, seed2, hue)); stat['tri'] += len(ix); continue
        z = P3[:, 2]
        t = np.array([-n[1], n[0]]); L_ = np.linalg.norm(t)
        if L_ < 1e-6: continue
        t /= L_; uu = P3[:, :2] @ t; u0 = uu.min(); L = np.ptp(uu)
        if L < .02: continue
        mid = P3[:, :2].mean(0); ground = z.min() < o.g1 + .7
        m2 = np.array([P3[uu.argmin()][:2], P3[uu.argmax()][:2]]); cen = m2.mean(0); nn = n[:2] / np.linalg.norm(n[:2])
        g = float(ht(*(cen + nn * .6)))
        if ground:
            low = z < z.min() + .35; P3[low, 2] = np.minimum(P3[low, 2], ht(P3[low, 0], P3[low, 1]) - .7)
        pr = [cen + nn * 1.3 + t * k * L * .5 for k in (-.6, 0, .6)]
        inn = sum(foot.contains(Point(q)) for q in pr); st_w = st; flag = 0
        if inn >= 2:
            nb = [all_b[j] for j in tree.query(Point(pr[1]), 'intersects') if j != bi]      # el retiro sobre el propio basamento sigue siendo fachada
            if nb and max(q.top for q in nb) > P3[:, 2].max() - 6: st_w = 7
        elif L < 1.6: st_w = 7
        elif ground and shopz and st != 8 and sum(shapely.contains_xy(street, *(cen + nn * 1.6 + t * k * L * .5)) for k in (-.6, 0, .6)) >= 2: flag = 1
        elif not ground and st_w in (2, 4) and L < 3: st_w = 7
        goff = np.clip((g - ref + 8) / 16, 0, 1)
        holes = [np.column_stack((h[:, 0], h[:, 1], h[:, 2] - BASE)) for h in hs]
        cut = by_wall.get((bi, wi), [])
        open_ = []
        if bi in passages and P3[:, 2].min() < passages[bi][1]:
            x = LineString(m2).intersection(passages[bi][2].buffer(.1))
            for q in getattr(x, 'geoms', [x]):
                if q.length > .05: v = np.array(q.coords) @ t; open_.append((v.min(), v.max()))
        f2 = lambda Q: np.column_stack((Q[:, :2] @ t, Q[:, 2]))
        pg = Polygon(f2(P3), [f2(h) for h in holes])
        if not pg.is_valid: pg = pg.buffer(0)
        for s in cut:
            top = s['y'] + (3.62 if s['w'] < 5 else 4.32)
            pg = pg.difference(box(s['u'] - s['w'] / 2, s['y'] - 3, s['u'] + s['w'] / 2, top))
        for a0, a1 in open_: pg = pg.difference(box(a0, -99, a1, passages[bi][1]))
        org = P3[0]; hz = org[:2] @ t; k0 = org[:2] - t * hz
        for q in suelo.parts(pg):
            if q.area < .01: continue
            ex = np.array(q.exterior.coords)[:-1]; hh = [np.array(h.coords)[:-1] for h in q.interiors]
            ix = tri(ex, hh); a = np.vstack([ex] + hh)
            # la pared puede no ser vertical exacta: la distancia al plano se recupera con la normal
            xy = k0 + a[:, :1] * t
            if abs(n[2]) > 1e-3: xy = xy - nn * ((a[:, 1:2] - org[2]) * n[2] / max(np.linalg.norm(n[:2]), 1e-6))
            Q = np.column_stack((xy, a[:, 1]))
            face('edif', c0, Q, ix, n, np.column_stack((a[:, 0] - u0, a[:, 1] - ref)), (L, H_), (*acc, goff), (seed, (st_w + 16 * flag) / 32, seed2, hue)); stat['tri'] += len(ix)
        if flag or cut: walls_street.append((bi, wi, cen, t, nn, L, g, float(P3[:, 2].max()), st, u0, near, cut))
        if flag:
            k = max(1, int(L / 3))
            for j in range(k): p = m2[0] + (m2[1] - m2[0]) * (j + .5) / k + nn * 1.2; glow.append((*p, acc * .9 + .1, .55 * min(L / k / 3, 1), 3.2))
    if bi in passages:       # techo y costados del pasaje
        K, zc, _, full = passages[bi]; ex = np.array(K.exterior.coords)[:-1]; ix = tri(ex, []); Q = np.column_stack((ex, np.full(len(ex), zc)))
        face('edif', c0, Q, ix, np.array([0, 0, -1.]), Q[:, :2], (30, 5), (*acc, .5), (seed, 7 / 32, seed2, hue))
        ring_ = np.array(K.exterior.coords); ccw = K.exterior.is_ccw; edge_ = full.boundary
        for a, b in zip(ring_[:-1], ring_[1:]):
            m = (a + b) / 2; ln = np.hypot(*(b - a))
            if ln < .05 or edge_.distance(Point(m)) < .25: continue          # el borde del propio edificio queda abierto a la calle
            nn = np.array([-(b - a)[1], (b - a)[0]]) / ln * (1 if ccw else -1); nb, ne = float(ht(*a)) - .7, float(ht(*b)) - .7      # normal hacia adentro del pasaje
            q4 = np.array([(*a, nb), (*b, ne), (*b, zc), (*a, zc)]); face('edif', c0, q4, np.array([[0, 1, 2], [0, 2, 3]]), np.array([*nn, 0.]), [(0, 0), (ln, 0), (ln, 5), (0, 5)], (ln, 5), (*acc, .5), (seed, 7 / 32, seed2, hue))
    # equipos en la azotea
    if o.h > 7 and o.area > 45 and st != 8:
        tops = [q for q in o.faces if q[2][2] > .98 and Polygon(q[0][:, :2]).area > 25]
        if tops:
            q = max(tops, key=lambda q: Polygon(q[0][:, :2]).area); pg = Polygon(q[0][:, :2]).buffer(-1.8); zt = q[0][:, 2].mean() - BASE
            for j in range(min(4, 1 + int(o.area / 160))):
                if pg.is_empty: break
                b = pg.bounds; p = np.array([rng.uniform(b[0], b[2]), rng.uniform(b[1], b[3])])
                if not pg.contains(Point(p)): continue
                w, dd, hh = [(1.6, 1.0, 1.5), (2.4, 1.2, 1.9), (3, 2.4, 2.4), (1.2, 1.2, 2.2)][rng.integers(4)]
                if hh > 2.2 and o.area < 90: continue
                for nx, ny in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    e = np.array([nx, ny]); s2 = np.array([-ny, nx]); wd = (dd if nx else w); dp = (w if nx else dd) / 2
                    a, b2 = p + e * dp - s2 * wd / 2, p + e * dp + s2 * wd / 2
                    Q = np.array([(*a, zt), (*b2, zt), (*b2, zt + hh), (*a, zt + hh)]); face('edif', c0, Q, np.array([[0, 1, 2], [0, 2, 3]]), np.array([nx, ny, 0.]), [(0, 0), (wd, 0), (wd, hh), (0, hh)], (wd, hh), (*acc, .5), (rng.random(), 10 / 32, seed2, hue))
                Q = np.array([(p[0] - w / 2, p[1] - dd / 2, zt + hh), (p[0] + w / 2, p[1] - dd / 2, zt + hh), (p[0] + w / 2, p[1] + dd / 2, zt + hh), (p[0] - w / 2, p[1] + dd / 2, zt + hh)])
                face('edif', c0, Q, np.array([[0, 1, 2], [0, 2, 3]]), np.array([0, 0, 1.]), Q[:, :2], (w, hh), (*acc, .5), (seed, 10 / 32, seed2, hue))
print('edificios', len(all_b), 'triangulos', stat['tri'], 'frentes comerciales', len(walls_street))

# ------------------------------------------------ carteles (todos en un atlas de 4096: ver carteles.py)
AT = 4096.
def cell_h(i): return (i % 4) * 512 / AT, (i // 4) * 80 / AT, 512 / AT, 80 / AT
def cell_v(i): return (2048 + (i % 21) * 96) / AT, (i // 21) * 480 / AT, 96 / AT, 480 / AT
def cell_p(i): return (2048 + (i % 4) * 512) / AT, (2400 + (i // 4) * 480) / AT, 512 / AT, 480 / AT
NH, NG, NV, NP, NC = 144, 48, 105, 12, 122      # rotulos propios, genericos, verticales, afiches
DARK = (4090 / AT, 4090 / AT)


def sign(c, p, t, n, z, w, h, cell, e=1.0):
    """Placa mirando a n, centrada en p (este, norte) y z."""
    a = [p - t * w / 2, p + t * w / 2]; u, v, du, dv = cell; m = .002 * dv / .02
    Q = np.array([(*a[0], z - h / 2), (*a[1], z - h / 2), (*a[1], z + h / 2), (*a[0], z + h / 2)])
    face('cartel', c, Q, np.array([[0, 1, 2], [0, 2, 3]]), np.array([*n, 0.]), [(u + .0004, v + dv - .0004), (u + du - .0004, v + dv - .0004), (u + du - .0004, v + .0004), (u + .0004, v + .0004)], None, (1, 1, 1, e), None)


def side(c, a, b, n, z0, z1):
    Q = np.array([(*a, z0), (*b, z0), (*b, z1), (*a, z1)]); face('cartel', c, Q, np.array([[0, 1, 2], [0, 2, 3]]), n, [DARK] * 4, None, (.5, .5, .5, 0), None)


def flag_sign(c, p, t, n, z, w, h, cell):
    """Cartel perpendicular a la fachada: dos caras y canto."""
    q = p + n * (w / 2 + .22); th = .11
    for s in (1, -1): sign(c, q + t * s * th, n * -s, t * s, z, w, h, cell)
    e = q + n * w / 2; side(c, e - t * th, e + t * th, np.array([*n, 0.]), z - h / 2, z + h / 2)
    a, b = q - n * w / 2, q + n * w / 2
    for s, zz in ((1, z + h / 2), (-1, z - h / 2)):
        Q = np.array([(*(a - t * th), zz), (*(b - t * th), zz), (*(b + t * th), zz), (*(a + t * th), zz)]); face('cartel', c, Q, np.array([[0, 1, 2], [0, 2, 3]]), np.array([0, 0, float(s)]), [DARK] * 4, None, (.5, .5, .5, 0), None)


VCOL = json.load(open(f'{OUT}/carteles.json')) if os.path.exists(f'{OUT}/carteles.json') else {'v': [[1, 1, 1]] * NV, 'g': [[1, 1, 1]] * NG}
nsig = 0
for bi, wi, cen, t, n, L, g, top, st, u0, near, cut in walls_street:
    o = all_b[bi]; c = o.c
    if o.use == '412' and rng.random() < .7 and not cut: continue
    dens = 1.0 if near < 170 else (.75 if near < 300 else .4)
    if st in (0, 5) and o.h > 60: dens *= .25
    # pilas verticales en las puntas de la fachada: tablitas de un piso o un cartel largo
    ends = [1, -1] if L > 9 and near < 260 else [1 if rng.random() < .5 else -1]
    for s in ends:
        if L < 3.2 or top - g < 8.5 or rng.random() > dens: continue
        p = cen + t * s * (L / 2 - .5)
        if foot.contains(Point(p + n * 1.2)): continue
        k = float(rng.choice([1.0, 1.0, 1.35, 1.7])) if near < 300 else 1.0; w, h = .60 * k, 3.0 * k; y = g + 5.4; c0 = 0; mx = min(int((top - g - 5) / (h + .1)), max(1, int(rng.integers(3, 9) / k)) if near < 260 else 3)
        while c0 < mx:
            i = int(rng.integers(NV)); flag_sign(c, p, t, n, y + h / 2, w, h, cell_v(i)); nsig += 1; y += h + .1; c0 += 1
            if c0 < 3: glow.append((*(p + n * 1.6), np.array(VCOL['v'][i]), .35 * k, 6.0))
    # carteles apaisados en los pisos bajos: en Shibuya cada piso anuncia lo suyo
    if near < 300 and L > 4 and top - g > 11 and st not in (3,):
        for fl in range(1, min(6, int((top - g - 5) / 3.4))):
            if rng.random() > .34 * dens: continue
            w = min(L * .8, float(rng.uniform(3, 6.5))); i = int(rng.integers(NG + NC)); u = rng.uniform(-.5, .5) * (L - w - .3); i = NH + i if i < NG else i - NG
            sign(c, cen + n * .2 + t * u, t, n, g + 5.35 + 3.4 * fl, w, w * 80 / 512, cell_h(i), .95); nsig += 1
    # marquesina
    if not cut and L > 3.4 and rng.random() < dens * .9:
        w = min(L - .5, 5.4); i = int(rng.integers(NG)); sign(c, cen + n * .16, t, n, g + 4.72, w, w * 80 / 512, cell_h(NH + i)); nsig += 1; glow.append((*(cen + n * 1.8), np.array(VCOL['g'][i]), .6, 3.5))
        side(c, cen + n * .15 - t * w / 2, cen + n * .15 + t * w / 2, np.array([0, 0, 1.]), g + 4.7, g + 4.7) if False else None
    # afiche grande en paredes altas
    if near < 340 and L > 7 and top - g > 17 and rng.random() < .6:
        w = min(L * .68, 11); sign(c, cen + n * .25 + t * rng.uniform(-.12, .12) * L, t, n, g + 9.5 + w * .47 + rng.uniform(0, max(0, top - g - 13 - w)), w, w * 480 / 512, cell_p(int(rng.integers(NP))), .8); nsig += 1; glow.append((*(cen + n * 3), np.array([.8, .8, 1.]), .8, 9))
    # avenida de los carteles: fachadas forradas de afiches y tablas de colores de punta a punta (Z.FORRO: hasta que distancia del eje)
    if near < Z.FORRO and L > 7 and top - g > 14 and not (st in (0, 5) and o.h > 70):
        nc = max(1, int(L / 7.4)); nr = min(5, int((top - g - 7) / 6.6)); sw = min(6.7, L / nc - .5); lit = 0
        for q in range(nc):
            for r in range(nr):
                if rng.random() > .80 - .10 * r: continue
                pc = cen + n * .27 + t * ((q + .5) / nc - .5) * L; yy = g + 6.1 + 6.6 * r + 3.0
                if rng.random() < .58: sign(c, pc, t, n, yy, sw * .92, min(sw * .92 * 480 / 512, 6.1), cell_p(int(rng.integers(NP))), .95); nsig += 1
                else:
                    hh = sw * 80 / 512
                    for m in range(int(6.0 / (hh + .06))): i = int(rng.integers(NG)); sign(c, pc, t, n, yy - 2.95 + (hh + .06) * (m + .5), sw, hh, cell_h(NH + i), 1.0); nsig += 1
                if r < 2: glow.append((*(cen + n * 3.0 + t * ((q + .5) / nc - .5) * L), PAL[rng.integers(len(PAL))] * .7 + .3, .85, 7.5))
hexc = lambda s: np.array([int(s[i:i + 2], 16) / 255 for i in (0, 2, 4)]) ** 2.2
for si, s in enumerate(slots):
    v = s['v']; c = all_b[s['b']].c; n = np.array([s['nx'], s['nn']]); t = np.array([-n[1], n[0]]); p = np.array([s['x'], s['n']]); w = s['w']
    top = 3.62 if w < 5 else 4.32; hh = min(1.15, (w - .3) * 80 / 512); ww = hh * 512 / 80
    if v['tipo'] != 'lobby' or True: sign(c, p + n * .22, t, n, s['y'] + top + .12 + hh / 2, ww, hh, cell_h(si), 1.15)
    col = hexc(v['color'])
    for k in range(max(1, int(w / 2.5))): glow.append((*(p + n * 1.4 + t * (k + .5 - max(1, int(w / 2.5)) / 2) * 2.5), col * .35 + np.array([1, .86, .66]) * .65, 1.5, 3.4))
    glow.append((*(p + n * 2.5), col, .9, 6))
print('carteles', nsig + len(slots))

# ------------------------------------------------ pantallas gigantes del cruce
SCR = []
for (x, n0), w, h, z in Z.PANTALLAS:
    best = None
    for bi, wi, cen, t, n, L, g, top, st, u0, near, cut in walls_street:
        if L < w * .7 or top - g < z + 2: continue
        D = np.hypot(*(cen - (x, n0))); face_in = n @ (np.array(Z.MIRA(x, n0), float) - cen); sc = D - 12 * (face_in > 0) + (60 if face_in < 0 else 0)
        if any(np.hypot(*(cen - q[0])) < 7 and abs(n @ q[1]) > .8 for q in [(np.array(r['p0']), np.array(r['n0'])) for r in SCR]): continue
        if best is None or sc < best[0]: best = (sc, cen, t, n, L, g, top)
    if best is None or best[0] > 45: continue
    _, cen, t, n, L, g, top = best; k = min(1, (L - .6) / w, (top - g - 6.5) / h); w2, h2 = w * k, h * k; y = min(g + max(z, 6 + h2 / 2), top - h2 / 2 - .3); p = cen + n * .55
    SCR.append(dict(p0=cen.tolist(), n0=n.tolist(), pos=[round(float(p[0]), 2), round(float(y), 2), round(float(-p[1]), 2)], yaw=round(math.atan2(n[0], -n[1]), 4), w=round(w2, 2), h=round(h2, 2)))
    glow.append((*(cen + n * 9), np.array([.55, .7, 1.]), 2.2 * w2 * h2 / 90, 17))
print('pantallas', len(SCR))

# ------------------------------------------------ puentes y viaductos
for q in bridge:
    for r, hs in q:
        r = np.asarray(r, float); r = r[:-1] if np.allclose(r[0], r[-1]) else r
        if len(r) < 3 or not (V[0] - 180 < r[:, 0].mean() < V[2] + 180 and V[1] - 180 < r[:, 1].mean() < V[3] + 80): continue
        a = np.roll(r, -1, 0); n = np.array([((r[:, 1] - a[:, 1]) * (r[:, 2] + a[:, 2])).sum(), ((r[:, 2] - a[:, 2]) * (r[:, 0] + a[:, 0])).sum(), ((r[:, 0] - a[:, 0]) * (r[:, 1] + a[:, 1])).sum()]); l = np.linalg.norm(n)
        if l < 1e-6: continue
        n /= l; P3 = np.column_stack((r[:, :2], r[:, 2] - BASE))
        ax = np.argmax(np.abs(n)); f = np.delete(P3, ax, 1)
        try: ix = tri(f)
        except Exception: continue
        if not len(ix): continue
        uv = P3[:, :2] if ax == 2 else np.column_stack((P3[:, 1 - ax], P3[:, 2]))
        face('edif', r[:, :2].mean(0), P3, ix, n, uv, (20, 20), (.7, .7, .7, .5), (.4, 11 / 32, .5, .5))
# via del tren: eje por encima de los viaductos 30 y 38
top = []
for k in Z.VIADUCTOS:
    for r, hs in bridge[k]:
        r = np.asarray(r, float)
        if np.ptp(r[:, 2]) < 1.0 and r[:, 2].mean() > 19: top += [(q[0], q[1], q[2] - BASE) for q in r]
top = np.array(top) if top else np.zeros((0, 3)); rail = []
for n0 in range(-120, 500, 20):
    m = np.abs(top[:, 1] - n0) < 16
    if m.sum() > 3: rail.append(((top[m, 0].min() + top[m, 0].max()) / 2, n0, np.median(top[m, 2])))
rail = np.array(rail).reshape(-1, 3); print('via', rail.round(1).tolist()[::4])

# ------------------------------------------------ suelo
gone = [b for i, b in enumerate(bld) if i in E['gone']]
free = unary_union([suelo.poly(*b['foot'][0]) for b in gone]).buffer(.4) if gone else Polygon()
plots = unary_union([l['poly'] for l in E['lotsH']])
lots = unary_union([d['lots'], free.difference(unary_union([asphalt, walk, foot]))]).difference(plots.buffer(.02))
x0, y0 = V[0], V[1]
if road_in:              # el piso de los pasajes
    known = unary_union([asphalt, walk, foot, d['island']]); r = unary_union(road_in); lots = lots.difference(unary_union(road_in + walk_in))
    asphalt = asphalt.union(r.difference(unary_union([asphalt, walk, d['island']]))); walk = walk.union(unary_union(walk_in).difference(unary_union([asphalt, walk, d['island']])))
near_c = Polygon(Z.EMPEDRADO).buffer(8)
pave = alley.intersection(near_c)
cut_ = unary_union([BOCA, AGUA])
if not cut_.is_empty:
    asphalt, walk, alley, lots, pave = (g.difference(BOCA) for g in (asphalt, walk, alley, lots.difference(AGUA), pave))
    for k in ('tact', 'mark', 'markY', 'island'): d[k] = d[k].difference(BOCA)
green = unary_union([Polygon(q).buffer(0) for q in Z.VERDE]) if Z.VERDE else Polygon(); patio = unary_union([Polygon(q).buffer(0) for q in Z.PATIO]) if Z.PATIO else Polygon()
if not green.is_empty or not patio.is_empty:
    keep_ = unary_union([Polygon([(s['x'] - s['nn'] * k * s['w'] * .7 + s['nx'] * j, s['n'] + s['nx'] * k * s['w'] * .7 + s['nn'] * j) for k, j in ((-1, 0), (1, 0), (1, 6), (-1, 6))]).buffer(1) for s in slots])
    patio = patio.intersection(lots); green = green.intersection(lots).difference(patio).difference(foot.buffer(1.2)).difference(keep_).buffer(-.4).buffer(.4); lots = lots.difference(green).difference(patio); pave = unary_union([pave, patio])
    pts = np.column_stack((rng.uniform(V[0], V[2], 26000), rng.uniform(V[1], V[3], 26000))); pts = pts[shapely.contains_xy(green.buffer(-1.6), pts[:, 0], pts[:, 1])]; dead = np.zeros(len(pts), bool); tk = cKDTree(pts); L_ = d['props'].setdefault('arbol', [])
    for i, q in enumerate(pts):
        if dead[i]: continue
        dead[tk.query_ball_point(q, float(rng.uniform(7.5, 13)))] = True; L_.append((q[0], q[1], rng.uniform(0, 6.28), rng.uniform(.8, 1.25)))
    gb = green.union(patio).buffer(-3.5); n0 = 0                      # farolas bajas en los parques y las explanadas
    for gx_ in np.arange(V[0] + 9, V[2], Z.FAROL_PARQUE):
        for gy_ in np.arange(V[1] + 9, V[3], Z.FAROL_PARQUE):
            q = np.array([gx_, gy_]) + rng.uniform(-4, 4, 2)
            if gb.contains(Point(q)) and (not len(pts) or tk.query(q)[0] > 0): d['props'].setdefault('lamp', []).append((q[0], q[1], rng.uniform(0, 6.28), 2.0)); n0 += 1
    print('farolas de parque', n0)
    pickle.dump({k: d['props'][k] for k in ('arbol', 'lamp')}, open(f'{W}/arboles.pkl', 'wb')); print('verde m2', int(green.area), 'patio', int(patio.area), 'arboles', len(L_))
KIND = {'asphalt': 0, 'alley': 1, 'walk': 2, 'lots': 3, 'island': 4, 'kerb': 5, 'side': 6, 'white': 7, 'yellow': 8, 'tact': 9, 'pave': 10}
layers = [(asphalt.difference(alley), 0, 0.0), (alley.difference(pave), 1, 0.0), (pave, 10, 0.0), (walk.difference(d['tact']), 2, .14), (d['tact'], 9, .145), (lots, 3, .10), (d['island'], 4, .20), (green, 14, .10), (d['mark'], 7, .012), (d['markY'], 8, .012)]
gt = 0
ncx, ncy = int((V[2] - V[0]) / CH + .999), int((V[3] - V[1]) / CH + .999)
GC, EXTRA = {}, {}      # EXTRA: paredes invisibles sobre los parapetos
for cx in range(ncx):
    for cy in range(ncy):
        a, b = V[0] + cx * CH, V[1] + cy * CH; cell = box(a, b, min(a + CH, V[2]), min(b + CH, V[3]))
        m = suelo.Mesh()
        for g, k, dy in layers:
            q = g.intersection(cell)
            for part in suelo.parts(q):
                if part.area > .02: suelo.drape(H, m, part, k, dy, a, b)
        # cordones y faldones
        for g, dy in ((walk, .14), (d['island'], .20), (lots, .10)):
            for q in suelo.parts(g.intersection(cell)):
                for rg in [q.exterior, *q.interiors]:
                    s = np.array(rg.segmentize(4.0).coords); a1, b1 = s[:-1], s[1:]
                    e = b1 - a1; ln = np.linalg.norm(e, axis=1); ok = ln > .03; a1, b1, e, ln = a1[ok], b1[ok], e[ok], ln[ok]
                    nr = np.column_stack((e[:, 1], -e[:, 0])) / ln[:, None] * (1 if rg.is_ccw else -1) * (1 if rg is q.exterior else -1)
                    mid = (a1 + b1) / 2 + nr * .12; ok = shapely.contains_xy(asphalt, mid[:, 0], mid[:, 1])
                    for A1, B1, N1 in zip(a1[ok], b1[ok], nr[ok]):
                        za, zb = ht(*A1), ht(*B1)
                        q4 = np.array([(*A1, za - .06), (*B1, zb - .06), (*B1, zb + dy), (*A1, za + dy)])
                        if ((q4[1] - q4[0])[:2] @ np.array([-N1[1], N1[0]])) < 0: q4 = q4[[1, 0, 3, 2]]
                        m.v.append(q4[[0, 1, 2, 0, 2, 3]]); m.c.append(np.full(6, 6)); m.n.append(np.tile([*N1, 0], (6, 1)))
        for q in suelo.parts(AGUA.intersection(cell)):          # agua del canal, a pico entre muelles con parapeto
            ex = np.array(q.exterior.coords)[:-1]; hh = [np.array(h.coords)[:-1] for h in q.interiors]; ix = tri(ex, hh); a2 = np.vstack([ex] + hh)
            w3 = np.column_stack((a2, np.full(len(a2), Z.AGUA_Y)))[ix]; fl = np.cross(w3[:, 1] - w3[:, 0], w3[:, 2] - w3[:, 0])[:, 2] < 0; w3[fl] = w3[fl][:, ::-1]
            m.v.append(w3.reshape(-1, 3)); m.c.append(np.full(w3.shape[0] * 3, 12)); m.n.append(np.tile([0, 0, 1.], (w3.shape[0] * 3, 1)))
            for rg in [q.exterior, *q.interiors]:
                s = np.array(rg.segmentize(6.0).coords)
                for A1, B1 in zip(s[:-1], s[1:]):
                    ln = np.linalg.norm(B1 - A1)
                    if ln < .05 or (cell.boundary.distance(Point((A1 + B1) / 2)) < .02): continue
                    N1 = np.array([B1[1] - A1[1], A1[0] - B1[0]]) / ln * (-1 if rg.is_ccw else 1) * (1 if rg is q.exterior else -1)      # hacia el agua
                    ta, tb = float(ht(*A1)) + 1.05, float(ht(*B1)) + 1.05
                    for off, n1, k1, z0 in ((0.0, N1, 13, Z.AGUA_Y - .4), (-.28, -N1, 13, None)):
                        a3, b3 = A1 + N1 * off, B1 + N1 * off; za, zb = (z0, z0) if z0 is not None else (ta - 1.3, tb - 1.3)
                        q4 = np.array([(*a3, za), (*b3, zb), (*b3, tb), (*a3, ta)])
                        if ((q4[1] - q4[0])[:2] @ np.array([-n1[1], n1[0]])) < 0: q4 = q4[[1, 0, 3, 2]]
                        m.v.append(q4[[0, 1, 2, 0, 2, 3]]); m.c.append(np.full(6, k1)); m.n.append(np.tile([*n1, 0], (6, 1)))
                    a3, b3 = A1 - N1 * .28, B1 - N1 * .28; q4 = np.array([(*A1, ta), (*B1, tb), (*b3, tb), (*a3, ta)]); ar = np.cross(q4[1] - q4[0], q4[2] - q4[0])[2]; q4 = q4 if ar > 0 else q4[::-1]
                    m.v.append(q4[[0, 1, 2, 0, 2, 3]]); m.c.append(np.full(6, 13)); m.n.append(np.tile([0, 0, 1.], (6, 1)))
                    EXTRA.setdefault((cx, cy), []).append(np.array([(*A1, ta - 1.2), (*B1, tb - 1.2), (*B1, tb + 1.7), (*A1, ta - 1.2), (*B1, tb + 1.7), (*A1, ta + 1.7)]))
        for l in E['lotsH']:
            if not cell.contains(Point(l['x'], l['n'])): continue
            c = np.array(l['poly'].exterior.coords)[:4]; q4 = np.column_stack((c, np.full(4, l['y'])))
            ar = np.cross(q4[1] - q4[0], q4[2] - q4[0])[2]; q4 = q4 if ar > 0 else q4[::-1]
            m.v.append(q4[[0, 1, 2, 0, 2, 3]]); m.c.append(np.full(6, 4)); m.n.append(np.tile([0, 0, 1.], (6, 1)))
            for i in range(4):
                p1, p2 = q4[i], q4[(i + 1) % 4]; N1 = np.array([p2[1] - p1[1], p1[0] - p2[0], 0]) / np.linalg.norm(p2 - p1)
                w4 = np.array([p1 - [0, 0, 3], p2 - [0, 0, 3], p2, p1]); m.v.append(w4[[0, 1, 2, 0, 2, 3]]); m.c.append(np.full(6, 6)); m.n.append(np.tile(N1, (6, 1)))
        if not m.v: continue
        v = np.vstack(m.v); k = np.concatenate(m.c); n = np.vstack(m.n); GC[(cx, cy)] = (v, k, n); gt += len(v) // 3
print('suelo triangulos', gt)

# ------------------------------------------------ colisiones: suelo + paredes bajas, por celda
def weld(v, k, n):
    key = np.round(np.column_stack((v * 200, k, n * 20))).astype(np.int64); _, a, inv = np.unique(key, axis=0, return_index=True, return_inverse=True)
    return a, inv.ravel()


blobs, index = [], []


def put(name, arrays, meta):
    raw = b''.join(np.ascontiguousarray(a).tobytes() for a in arrays); z = zlib.compress(raw, 9)
    index.append(dict(n=name, z=len(z), r=len(raw), **meta)); blobs.append(z)


solid = {}
for (cx, cy), (v, k, n) in GC.items():
    a, inv = weld(v, k, n); p = v[a]
    pos = np.column_stack((p[:, 0], p[:, 2], -p[:, 1])).astype('<f4'); nr = n[a]; nor = np.column_stack((nr[:, 0], nr[:, 2], -nr[:, 1])).astype('<f4')
    idx = inv.reshape(-1, 3)[:, ::-1].astype('<i4')
    put(f'suelo_{cx}_{cy}', [pos, nor, k[a].astype('<f4'), idx], dict(t='suelo', v=len(a), i=int(idx.size)))
    keep = np.repeat(~np.isin(k.reshape(-1, 3)[:, 0], (7, 8)), 3); w = v[keep]
    solid.setdefault((cx, cy), []).append(np.column_stack((w[:, 0], w[:, 2], -w[:, 1])))
    if (cx, cy) in EXTRA: w = np.vstack(EXTRA[(cx, cy)]); solid[(cx, cy)].append(np.column_stack((w[:, 0], w[:, 2], -w[:, 1])))
nv = 0
for (layer, i, j), L in sorted(C.items()):
    base = np.cumsum([0] + [len(q['p']) for q in L[:-1]]); pos = np.vstack([q['p'] for q in L]).astype('<f4'); nv += len(pos)
    idx = np.concatenate([q['i'] + b for q, b in zip(L, base)]).astype('<i4')
    arr = [pos, np.vstack([q['n'] for q in L]).astype('<f4'), np.vstack([q['u'] for q in L]).astype('<f4'), np.vstack([q['c'] for q in L]).astype('<f4')]
    if layer == 'edif':
        arr += [np.vstack([q['v'] for q in L]).astype('<f4'), np.round(np.vstack([q['q'] for q in L]) * 255).astype('u1')]
        T3 = pos[idx].reshape(-1, 3, 3); g = ht(T3[:, 0, 0], -T3[:, 0, 2]); lowy = T3[:, :, 1].min(1)
        q = T3[lowy < g + 14]; ci = np.clip(((q[:, :, 0].mean(1) - V[0]) // CH).astype(int), 0, ncx - 1); cj = np.clip(((-q[:, :, 2].mean(1) - V[1]) // CH).astype(int), 0, ncy - 1)
        for a in range(ncx):
            for b in range(ncy):
                m = (ci == a) & (cj == b)
                if m.any(): solid.setdefault((a, b), []).append(q[m].reshape(-1, 3)[:, :])
    put(f'{layer}_{i}_{j}', arr + [idx], dict(t=layer, v=len(pos), i=int(idx.size)))
for (cx, cy), L in solid.items():
    f = np.vstack(L).astype('<f4'); put(f'solido_{cx}_{cy}', [f], dict(t='solido', v=len(f), i=0))
print('vertices edificios y carteles', nv, 'triangulos solidos', sum(len(np.vstack(L)) // 3 for L in solid.values()))

# ------------------------------------------------ horizonte y terreno de alrededor
FP, FN, FU, FV, FC, FQ, FI = [], [], [], [], [], [], []
def fbox(c, u, w, dd, z0, h, sty):
    v2 = np.array([-u[1], u[0]]); sd, s2, hu = rng.random(3); ac = PAL[rng.integers(len(PAL))]
    for e, s, wd, dp in ((u, v2, dd, w / 2), (-u, -v2, dd, w / 2), (v2, -u, w, dd / 2), (-v2, u, w, dd / 2)):
        a, b = c + e * dp - s * wd / 2, c + e * dp + s * wd / 2; k = sum(len(x) for x in FP)
        FP.append(np.array([(a[0], z0, -a[1]), (b[0], z0, -b[1]), (b[0], z0 + h, -b[1]), (a[0], z0 + h, -a[1])])); FN.append(np.tile([e[0], 0, -e[1]], (4, 1))); FU.append(np.array([(0, 0), (wd, 0), (wd, h), (0, h)])); FV.append(np.tile([wd, h], (4, 1))); FC.append(np.tile([*ac, .5], (4, 1))); FQ.append(np.tile([sd, sty / 32, s2, hu], (4, 1))); FI.append(np.array([(0, 2, 1), (0, 3, 2)]) + k)
    k = sum(len(x) for x in FP); q = [c + u * a * w / 2 + v2 * b * dd / 2 for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    FP.append(np.array([(p[0], z0 + h, -p[1]) for p in q])); FN.append(np.tile([0, 1, 0], (4, 1))); FU.append(np.array(q)); FV.append(np.tile([w, h], (4, 1))); FC.append(np.tile([*ac, .5], (4, 1))); FQ.append(np.tile([sd, 7 / 32, s2, hu], (4, 1))); FI.append(np.array([(0, 2, 1), (0, 3, 2)]) + k)


inner = box(V[0] - 25, V[1] - 25, V[2] + 25, V[3] + 25); nf = 0; claro = BOCA.buffer(14)
FARB = [(np.asarray(f), h, z) for f, h, z in far] + [(np.asarray(b['foot'][0][0]), b['h'], b['h'] and min(r[:, 2].min() for r, _ in (b['wall'] or b['lod1']))) for b in bld if not inner.contains(suelo.poly(*b['foot'][0]).centroid) and b['h'] > 7]
for f, h, z in FARB:
    mr = np.array(Polygon(f[:, :2]).minimum_rotated_rectangle.exterior.coords); u = mr[1] - mr[0]; w = np.linalg.norm(u); dd = np.linalg.norm(mr[2] - mr[1])
    if w < 3 or dd < 3 or claro.intersects(Polygon(f[:, :2]).buffer(0)): continue
    c = mr[:4].mean(0); fbox(c, u / w, w * .97, dd * .97, float(z) - BASE - 6, float(h) + 6, [0, 1, 3, 4, 2][rng.integers(5)]); nf += 1
# anillo de ciudad que sigue hasta el horizonte
for k in range(900):
    a, r = rng.uniform(0, 6.283), 1050 + 2300 * rng.random() ** 1.3; c = np.array([math.cos(a), math.sin(a)]) * r; th = rng.uniform(0, 3.14); clump = 1 + 2.2 * max(0, math.sin(a * 3 + 1)) ** 6
    fbox(c, np.array([math.cos(th), math.sin(th)]), rng.uniform(18, 46), rng.uniform(18, 46), -30, 34 + rng.exponential(22) * clump + (110 * rng.random() if rng.random() < .05 * clump else 0), [0, 1, 3, 4][rng.integers(4)])
# Por gajos (lo que queda a la espalda no se dibuja) y sin las paredes que miran para el otro lado: desde el barrio nadie las ve
rim = np.array([(V[0], -V[1]), (V[2], -V[1]), (V[2], -V[3]), (V[0], -V[3])], float); SEC = {}
for k in range(len(FP)):
    m = FP[k].mean(0); n = FN[k][0]
    if n[1] < .5 and ((rim - m[[0, 2]]) @ n[[0, 2]]).max() <= 0: continue
    SEC.setdefault(int((math.atan2(m[2], m[0]) / (2 * math.pi) % 1) * 12), []).append(k)
nt = 0
for g, L in sorted(SEC.items()):
    c4 = lambda Q, t='<f4': np.vstack([Q[k] for k in L]).astype(t); m = len(L)
    idx = (np.tile([0, 2, 1, 0, 3, 2], m) + np.repeat(np.arange(m) * 4, 6)).astype('<i4'); nt += 2 * m
    put(f'lejos_{g}', [c4(FP), c4(FN), c4(FU), c4(FC), c4(FV), np.round(np.vstack([FQ[k] for k in L]) * 255).astype('u1'), idx], dict(t='edif', v=4 * m, i=int(idx.size)))
print('horizonte', nf, 'edificios', nt, 'triangulos')
gp, gi = [], []
st = 60.; xs = np.arange(-3600, 3601, st); big = box(V[0] + .5, V[1] + .5, V[2] - .5, V[3] - .5)
xs = np.unique(np.concatenate((np.array([-4000, -2600, -1700, -1100, -800, -620]), np.linspace(V[0], V[2], 9), np.array([560, 760, 1100, 1700, 2600, 4000])))); ys = np.unique(np.concatenate((np.array([-4000, -2600, -1700, -1100, -800, -600]), np.linspace(V[1], V[3], 9), np.array([600, 780, 1100, 1700, 2600, 4000]))))
XX, YY = np.meshgrid(xs, ys); ZZ = ht(XX, YY); r = np.maximum(np.maximum(V[0] - XX, XX - V[2]), np.maximum(V[1] - YY, YY - V[3])); ZZ = ZZ * np.exp(-np.maximum(r, 0) / 900) - .12 - np.clip(r, 0, 60) * .02
gp = np.column_stack((XX.ravel(), ZZ.ravel(), -YY.ravel())).astype('<f4'); nx = len(xs); gx_ = []
for j in range(len(ys) - 1):
    for i in range(nx - 1):
        if big.contains(Point((xs[i] + xs[i + 1]) / 2, (ys[j] + ys[j + 1]) / 2)): continue
        q_ = box(xs[i], ys[j], xs[i + 1], ys[j + 1])
        if BOCA.intersects(q_):
            for q in suelo.parts(q_.difference(BOCA)):
                ex = np.array(q.exterior.coords)[:-1]; ix = tri(ex, [np.array(h.coords)[:-1] for h in q.interiors]); a2 = np.vstack([ex] + [np.array(h.coords)[:-1] for h in q.interiors])
                u, v = (a2[:, 0] - xs[i]) / (xs[i + 1] - xs[i]), (a2[:, 1] - ys[j]) / (ys[j + 1] - ys[j]); z = ZZ[j, i] * (1 - u) * (1 - v) + ZZ[j, i + 1] * u * (1 - v) + ZZ[j + 1, i] * (1 - u) * v + ZZ[j + 1, i + 1] * u * v
                w3 = np.column_stack((a2, z)); a = w3[ix]; fl = np.cross(a[:, 1] - a[:, 0], a[:, 2] - a[:, 0])[:, 2] < 0; ix = np.where(fl[:, None], ix[:, ::-1], ix); k0 = len(gp) + sum(len(e) for e in gx_)
                gx_.append(np.column_stack((w3[:, 0], w3[:, 2], -w3[:, 1]))); gi += [(k0 + t[0], k0 + t[2], k0 + t[1]) for t in ix]
            continue
        a = j * nx + i; gi += [(a, a + nx + 1, a + 1), (a, a + nx, a + nx + 1)]
gp = np.vstack([gp] + gx_).astype('<f4')
put('campo', [gp, np.tile(np.array([0, 1, 0], '<f4'), (len(gp), 1)), np.full(len(gp), 11, '<f4'), np.array(gi, '<i4')], dict(t='suelo', v=len(gp), i=len(gi) * 3))
h = json.dumps(index, separators=(',', ':')).encode(); open(f'{OUT}/mallas.bin', 'wb').write(struct.pack('<I', len(h)) + h + b''.join(blobs)); print('mallas.bin MB', round(sum(map(len, blobs)) / 2 ** 20, 1), 'piezas', len(index))

# ------------------------------------------------ mapa de luz (RGB: raiz de la irradiancia / 2; A: altura del suelo)
N, X0, Y1 = 1024, -544., 512.          # un metro por punto: x de -544 a 480, norte de 512 a -512
acc = {}
def splat(x, n, col, e, r):
    k = min((3.2, 6., 9., 17.), key=lambda q: abs(q - r)); im = acc.setdefault(k, np.zeros((N, N, 3))); i, j = int(x - X0), int(Y1 - n)
    if 0 <= i < N and 0 <= j < N: im[j, i] += np.asarray(col) * e * (2 * math.pi * k * k) * .5
for g in glow: splat(*g)
lamps = [p for p in d['props'].get('lamp', [])]
yy, xx = np.mgrid[-22:23, -22:23]; ker = 6.6 / (xx ** 2 + yy ** 2 + 6.6 ** 2) ** 1.5 * 62
for p in lamps:
    q = np.array(p[:2]) + np.array([math.cos(p[2]), math.sin(p[2])]) * 1.3; i, j = int(q[0] - X0), int(Y1 - q[1]); im = acc.setdefault(0, np.zeros((N, N, 3)))
    if 22 < i < N - 23 and 22 < j < N - 23: im[j - 22:j + 23, i - 22:i + 23] += ker[..., None] * np.array([1, .84, .66])
for p in d['props'].get('pole', []):
    i, j = int(p[0] - X0), int(Y1 - p[1]); im = acc.setdefault(0, np.zeros((N, N, 3)))
    if 22 < i < N - 23 and 22 < j < N - 23: im[j - 22:j + 23, i - 22:i + 23] += ker[..., None] * np.array([.8, .92, 1]) * .45
L = sum((im if k == 0 else np.stack([gaussian_filter(im[..., c], k) for c in range(3)], -1)) for k, im in acc.items())
L += gaussian_filter(L, (28, 28, 0)) * .5 + .012
gx, gy = np.meshgrid(X0 + np.arange(N) + .5, Y1 - np.arange(N) - .5); al = np.clip((ht(gx, gy) + 24) / 64, 0, 1)
print('luz pct', np.percentile(L, [50, 90, 99, 99.9]).round(2))
Image.fromarray(np.dstack((np.round(np.sqrt(np.clip(L / 4, 0, 1)) * 255), np.round(al * 255))).astype('u1'), 'RGBA').save(f'{OUT}/luz.png', optimize=True)

# ------------------------------------------------ datos
rails = []
for q in Z.RIELES:
    if 'eje' in q: rails.append(dict(p=q['eje'], deep=q['hondo'], piers=False)); continue
    l = LineString(q['p']); s_ = np.arange(0, l.length, 20.0); c = np.array([l.interpolate(s).coords[0] for s in s_]); g = np.array([float(ht(*np.clip(a, (V[0] + 1, V[1] + 1), (V[2] - 1, V[3] - 1)))) for a in c]); y = gaussian_filter1d(g, 6, mode='nearest') + q['y']
    c = np.column_stack((gaussian_filter1d(c[:, 0], 1.6, mode='nearest'), gaussian_filter1d(c[:, 1], 1.6, mode='nearest')))
    rails.append(dict(p=[[round(-float(b), 1), round(float(a), 1), round(float(h), 2)] for (a, b), h in zip(c, y)], deep=q['hondo'], piers=True))
R = lambda v, k=2: [round(float(q), k) for q in v]
venues = [dict(s['v'], cel=i, x=round(s['x'], 3), z=round(-s['n'], 3), y=round(s['y'], 3), ox=round(s['nx'], 5), oz=round(-s['nn'], 5), w=round(s['w'], 2), d=round(s['d'], 2), out=R((s['out'][0], -s['out'][1]))) for i, s in enumerate(slots)]
homes = [dict(torre=h['torre'], slot=h['slot'], h=round(h['h'], 1), pisos=[dict(tipo=q['tipo'], piso=q['piso'], ultimo=q['ultimo'], x=round(q['x'], 3), y=round(q['y'], 3), z=round(-q['n'], 3), ox=round(q['nx'], 5), oz=round(-q['nn'], 5)) for q in h['pisos']]) for h in E['homes']]
houses = [dict(kind=l['kind'], w=l['w'], d=l['d'], x=round(l['x'], 3), z=round(-l['n'], 3), y=round(l['y'], 3), street=round(l['street'], 3), ox=round(l['nx'], 5), oz=round(-l['nn'], 5), out=R((l['out'][0], -l['out'][1]))) for l in E['lotsH']]
names = list(d['nodes']); ni = {k: i for i, k in enumerate(names)}
MED = Z.CON_CANTERO      # la 246 con la autopista por el medio: se circula por las calzadas laterales
for e in d['edges']:
    if frozenset((e['a'], e['b'])) in MED: e['med'] = Z.CANTERO; e['lanes'] = 2
edges = [dict(a=ni[e['a']], b=ni[e['b']], p=[R((q[0], -q[1])) for q in e['p']], w=round(e['w'], 1), main=bool(e['main']), ini=e['ini'], fin=e['fin'], lanes=e.get('lanes', 1), lw=round(e.get('lw', 3.0), 2), l=R(e['l'], 1), r=R(e['r'], 1), med=e.get('med', 0)) for e in d['edges']]
json.dump(dict(venues=venues, homes=homes, houses=houses, screens=[{k: v for k, v in s.items() if k not in ('p0', 'n0')} for s in SCR], names=names, nodes=[R((d['nodes'][k][0], -d['nodes'][k][1])) for k in names], edges=edges,
     cross=[[*R((a[0], -a[1])), *R((b[0], -b[1])), round(w, 1), ni[n], g] for a, b, w, n, g in d['cross_list']], signals=[[*R((s[0], -s[1])), round(-s[2], 3), ni[s[3]], s[4], round(s[5], 1)] for s in d['signals']],
     ped=[v for q in d['pedN'] for v in R((q[0], -q[1]))], pede=[v for q in d['pedE'] for v in q], pedw=''.join('1' if q else '0' for q in shapely.contains_xy(walk.buffer(.05), np.array(d['pedN'])[:, 0], np.array(d['pedN'])[:, 1])), props={k: [v for q in L for v in (*R((q[0], -q[1])), round(-q[2], 3), round(q[3], 2))] for k, L in d['props'].items()}, wires=d['wires'],
     rails=rails, agua=[[R((x, -y), 1) for x, y in q.exterior.simplify(.3).coords] for q in suelo.parts(AGUA)], relief=dict(x=V[0], n=V[1], g=suelo.G, nx=H.shape[1], ny=H.shape[0], h=[round(float(q), 2) for q in H.ravel()]), play=list(Z.JUEGO), cells=[ncx, ncy, V[0], V[1], CH]), open(f'{OUT}/plano.json', 'w'), separators=(',', ':'))
print('plano.json KB', os.path.getsize(f'{OUT}/plano.json') // 1024)
