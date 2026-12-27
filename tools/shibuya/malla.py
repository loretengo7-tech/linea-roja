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
import suelo, union
from zona import Z, ID
W, OUT = sys.argv[1], sys.argv[2]
V, BASE, CH = suelo.V, suelo.BASE, suelo.CH


class B: pass


sys.modules['__main__'].B = B
bld, road, bridge, far = pickle.load(open(f'{W}/datos.pkl', 'rb'))
d = pickle.load(open(f'{W}/calle.pkl', 'rb')); E = pickle.load(open(f'{W}/edif.pkl', 'rb'))
H = d['H']; ht = lambda x, y: suelo.height(H, x, y)
all_b, slots = E['all_b'], E['slots']
rng = np.random.default_rng(5); AUTO = getattr(Z, 'AUTO', None); PUEBLO = AUTO is not None and AUTO['clase'] == 'pueblo'; VIEJA = AUTO is not None and AUTO['casa'] in ('machiya', 'ryokan', 'gassho', 'kaya', 'funaya')      # lugares de lugares.py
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
BAJO = Polygon()
if AUTO is not None:
    BAJO, bridge = d['bajo'], []; sal_ = [(e['p'][0] if e['a'].startswith('e_') else e['p'][-1], e['w']) for e in d['edges'] if 'e_' in (e['a'][:2], e['b'][:2])]
    cruza = unary_union([LineString([q[:2] for q in e['p']]).buffer(e['w'] / 2 + .2) for e in d['edges']] + [Point(q[:2]).buffer(w_ / 2 + 5.) for q, w_ in sal_]).intersection(d['rio'])      # ninguna calle pisa el agua: el canal pasa por abajo
    if cruza.area > .5: asphalt = asphalt.union(cruza); print('alcantarillas m2', round(cruza.area))
    AGUA = unary_union([q for q in suelo.parts(d['rio'].difference(cruza.buffer(.05))) if q.area > 25])
def hondo(q): return float(np.clip(q.area / q.length * .32, .75, 2.8))      # cuanto baja el agua: un canal, poco; un rio, mas
C = {}          # (capa, i, j) -> listas


def out(layer, at, **a):
    k = (layer, int((at[0] - V[0] + 480) // CH), int((at[1] - V[1] + 480) // CH))
    C.setdefault(k, []).append(a)


def tri(poly2, holes=()):
    r = [poly2] + list(holes); v = np.vstack(r)
    return mapbox_earcut.triangulate_float64(v[:, :2].astype(float), np.cumsum([len(q) for q in r]).astype(np.uint32)).reshape(-1, 3)


def face(layer, c, P3, ix, n, uv, uv2, col, cus, foto=None):
    """Cara plana. P3 en este/norte/altura. El frente de Godot es horario."""
    k = len(P3)
    a = P3[ix]; g = np.cross(a[:, 1] - a[:, 0], a[:, 2] - a[:, 0]) @ n
    ix = np.where(g[:, None] > 0, ix[:, ::-1], ix)
    pos = np.column_stack((P3[:, 0], P3[:, 2], -P3[:, 1])); nor = np.tile([n[0], n[2], -n[1]], (k, 1))
    out(layer, c, p=pos, n=nor, u=np.asarray(uv, float), v=np.tile(uv2, (k, 1)) if uv2 is not None else None, c=np.tile(col, (k, 1)), q=np.tile(cus, (k, 1)) if cus is not None else None, f=foto if foto is not None else np.full((k, 2), -1.), i=ix)


# ------------------------------------------------ edificios
FACH = pickle.load(open(f'{W}/fachadas.pkl', 'rb')) if os.path.exists(f'{W}/fachadas.pkl') else dict(mapa={}, tablas=[], at=1)      # dibujo de la fachada real (fachadas.py)
VID = None
if FACH['mapa']:
    from PIL import Image
    Image.MAX_IMAGE_PIXELS = None; VID = np.asarray(Image.open(f'{OUT}/fachadas.webp').getchannel('A'))[::2, ::2] > 127
def ciega(fm, L, H):
    """La foto de esa pared casi no muestra ventanas."""
    x, y = int(fm[0] / 2), int(fm[1] / 2); q = VID[y:y + max(1, int(H * fm[5] / 2)), x:x + max(1, int(L * abs(fm[4]) / 2))]; return q.size > 0 and q.mean() < .035
SHOP_USE = {'402', '403', '413', '401', '412'}
PAL = np.array([(1, .72, .42), (1, .86, .66), (.75, .88, 1), (1, .95, .86), (1, .5, .3), (.5, .8, 1), (1, .6, .8), (.7, 1, .8)])
by_wall = {}
for si, s in enumerate(slots): by_wall.setdefault((s['b'], s['wi']), []).append(s)
glow, signs = [], []        # luz al mapa: (x, n, color, fuerza, radio)
stat = dict(tri=0)
lisas = []; CON_LOCAL = set()
for _, x, y, *_p in json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'osm', ID + '.json')))['locales']: CON_LOCAL.update(int(q) for q in tree.query(Point(x, y).buffer(5), 'intersects'))
walls_street = []; PARED = {}      # PARED: la forma de verdad de cada fachada (a lo largo, alto). Muchas son una L: anchas abajo y angostas arriba


def style_of(o):
    if getattr(o, 'est', None) is not None: rng.random(); return {'gassho': 13}.get(o.est, o.est)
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
CORR, passages = [], {}; EJES = [LineString([q[:2] for q in e['p']]) for e in d['edges']]
for e in d['edges']:
    c = LineString([q[:2] for q in e['p']]); CORR.append((c.buffer(max(1.5, min(e['w'] / 2 - 1, e.get('lanes', 1) * e.get('lw', 3.0) + .2)), cap_style='flat'), c.buffer(e['w'] / 2), c.buffer(e['w'] / 2 + 2.6)))
road_in, walk_in, lote_in = [], [], []; LADO, SACA = {}, set()      # LADO: la calle le come una franja del costado; se recorta de arriba a abajo, sin dejar un tunel sobre la vereda
def altura(o, x, y):
    """Cota del techo del edificio en un punto (None si ahi no hay techo)."""
    m = None
    for r, hs, n in o.faces:
        if n[2] < .35: continue
        if not Polygon(r[:, :2]).buffer(.05).contains(Point(x, y)): continue
        z = r[0, 2] - ((x - r[0, 0]) * n[0] + (y - r[0, 1]) * n[1]) / n[2] - BASE; m = z if m is None else max(m, z)
    return m
for bi, o in enumerate(all_b):
    hit = [c for c in CORR if c[0].intersects(o.f) and c[0].intersection(o.f).area > 2]
    if not hit: continue
    way = unary_union([c[2] for c in hit]).simplify(.3)
    if all(q.intersection(o.f).length < 1 for q in EJES if q.intersects(o.f.envelope)):      # la calle pasa por el costado, no por abajo
        con = any(s['b'] == bi for s in slots) or any(o.f.buffer(2).contains(Point(q['x'], q['n'])) for h in E['homes'] for q in h['pisos'][:1]); q = o.f.intersection(way)
        if not con and q.area > .45 * o.f.area or not con and o.f.area - q.area < 40: SACA.add(bi); road_in.append(unary_union([c[1] for c in hit]).intersection(q)); walk_in.append(q.difference(road_in[-1])); lote_in.append(o.f.difference(q)); print('se saca por pisar la calle', o.i, round(o.f.centroid.x), round(-o.f.centroid.y)); continue
        if not con: LADO[bi] = way; road_in.append(unary_union([c[1] for c in hit]).intersection(q)); walk_in.append(q.difference(road_in[-1])); print('se recorta el costado', o.i, 'm2', round(q.area)); continue
    full = o.f.union(o.f.buffer(6.5).buffer(-6.5)).buffer(0)      # incluye los puentes entre dos bloques, que no figuran en la planta
    K = way.intersection(full); K = max(suelo.parts(K), key=lambda q: q.area)
    xy = np.array(K.exterior.segmentize(3).coords); passages[bi] = (K, float(ht(xy[:, 0], xy[:, 1]).max()) + 5.0, way, full)
    r = unary_union([c[1] for c in hit]).intersection(K); road_in.append(r); walk_in.append(K.difference(r))
    print('pasaje bajo', o.i, 'm2', round(K.area), 'techo', round(passages[bi][1], 1), 'edificio hasta', round(o.top, 1))


import replicas
REP = replicas.Replicas(ID, ht)      # edificios copiados a mano: sus paredes no llevan carteles sorteados
for bi, o in enumerate(all_b):
    st = style_of(o); seed, seed2, hue = rng.random(), rng.random(), rng.random()
    if AUTO is not None: hue = float(np.interp(hue, (0, .62, .72, .9, 1), (0, .35, .6, .8, 1)))      # casas claras y tejas oscuras, sobre todo
    acc = PAL[rng.integers(len(PAL))]; near = foco.distance(Point(o.c)); shopz = (o.use in SHOP_USE or AUTO is not None and bi in CON_LOCAL) and near < Z.COMERCIO; casa_ = getattr(o, 'est', None); TAPA = [(np.array([s['x'], s['n']]), np.array([s['nx'], s['nn']]), s['w'], s['y']) for s in slots if s['b'] == bi] if casa_ is not None else []
    c0 = o.c; ref = float(ht(*o.c)); H_ = o.top - ref
    if bi in SACA: continue
    lots_ = len(o.faces)
    for wi, (r, hs, n) in enumerate(o.faces):
        P3 = np.column_stack((r[:, 0], r[:, 1], r[:, 2] - BASE))
        if n[2] < -.5 and P3[:, 2].mean() < o.g1 + 1: continue
        if TAPA and P3[:, 2].max() < o.g0 + 4.6 and P3[:, 2].min() > o.g0 + 1.8 and any(-.3 < (P3[:, :2].mean(0) - a_) @ b_ < 1.4 for a_, b_, _, y_ in TAPA): continue      # el alerito dejaria tapado el local
        if abs(n[2]) > .35:      # techo
            ix = tri(P3 if n[2] > 0 else P3, [np.column_stack((h[:, 0], h[:, 1], h[:, 2])) for h in hs]); Q = np.vstack([P3] + [np.column_stack((h[:, 0], h[:, 1], h[:, 2] - BASE)) for h in hs])
            tile = 12 if (n[2] < .985 and st == 8) else 7
            if casa_ is not None: tile = 15 if casa_ == 'gassho' else 12
            if bi in LADO and Polygon(P3[:, :2]).intersects(LADO[bi]):
                for q in suelo.parts(Polygon(P3[:, :2], [h[:, :2] for h in hs]).buffer(0).difference(LADO[bi])):
                    if q.area < .05: continue
                    ex = np.array(q.exterior.coords)[:-1]; hh = [np.array(h.coords)[:-1] for h in q.interiors]; ix = tri(ex, hh); a = np.vstack([ex] + hh); Q = np.column_stack((a, P3[0, 2] - ((a[:, 0] - P3[0, 0]) * n[0] + (a[:, 1] - P3[0, 1]) * n[1]) / n[2]))
                    face('edif', c0, Q, ix, n, Q[:, :2], (30, H_), (*acc, .5), (seed, tile / 32, seed2, hue)); stat['tri'] += len(ix)
                continue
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
            nb = [all_b[j] for j in tree.query(Point(pr[1]), 'intersects') if j != bi and (casa_ is None or all_b[j].top > P3[:, 2].max() - 2)]      # el retiro sobre el propio basamento sigue siendo fachada
            if nb and max(q.top for q in nb) > P3[:, 2].max() - 6: st_w = 7
        elif L < 1.6 and casa_ is None: st_w = 7
        elif ground and shopz and st != 8 and sum(shapely.contains_xy(street, *(cen + nn * 1.6 + t * k * L * .5)) for k in (-.6, 0, .6)) >= 2: flag = 1
        # callejon tranquilo sin negocio conocido: planta baja de vivienda, con su muro o sus macetas (puestos.py)
        if flag and bi not in CON_LOCAL and not by_wall.get((bi, wi)) and np.hypot(*cen) > 130 and foot.intersects(LineString([cen + nn * 1.2, cen + nn * 10])) and (bi * 7 + 3) % 10 < 7: flag = 0
        if ground and not flag and not by_wall.get((bi, wi)) and inn < 2 and L > 2.8 and z.min() < g + .9 and foot.intersects(Point(cen - nn * .4)): lisas.append((cen, t, nn, float(L), g, float(z.max())))
        elif not ground and st_w in (2, 4) and L < 3: st_w = 7
        goff = np.clip((g - ref + 8) / 16, 0, 1); fm = FACH['mapa'].get((bi, wi))
        if fm and st_w == 7: st_w = st
        if fm and L > 5 and inn < 2 and st_w in (1, 2, 3, 4, 6) and np.ptp(P3[:, 2]) > 6 and foot.distance(Point(cen + nn * 2.5)) > 1 and ciega(fm, L, np.ptp(P3[:, 2])): fm = None; stat['ciegas'] = stat.get('ciegas', 0) + 1      # pared ciega sobre una calle: va con ventanas y balcones dibujados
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
        entera = pg
        for s in cut:
            top = s['y'] + (3.62 if s['w'] < 5 else 4.32)
            pg = pg.difference(box(s['u'] - s['w'] / 2, s['y'] - 3, s['u'] + s['w'] / 2, top))
        for a0, a1 in open_: pg = pg.difference(box(a0, -99, a1, passages[bi][1])); entera = entera.difference(box(a0, -99, a1, passages[bi][1]))
        if bi in LADO:
            x = LineString(m2).intersection(LADO[bi].buffer(.05))
            for q in getattr(x, 'geoms', [x]):
                if q.length > .05: v = np.array(q.coords) @ t; pg = pg.difference(box(v.min(), -99, v.max(), 999)); entera = entera.difference(box(v.min(), -99, v.max(), 999))
        org = P3[0]; hz = org[:2] @ t; k0 = org[:2] - t * hz
        for q in suelo.parts(pg):
            if q.area < .01: continue
            ex = np.array(q.exterior.coords)[:-1]; hh = [np.array(h.coords)[:-1] for h in q.interiors]
            ix = tri(ex, hh); a = np.vstack([ex] + hh)
            # la pared puede no ser vertical exacta: la distancia al plano se recupera con la normal
            xy = k0 + a[:, :1] * t
            if abs(n[2]) > 1e-3: xy = xy - nn * ((a[:, 1:2] - org[2]) * n[2] / max(np.linalg.norm(n[:2]), 1e-6))
            Q = np.column_stack((xy, a[:, 1]))
            fo = None
            if fm: v = Q[:, :2] @ np.array(fm[6:8]); fo = np.column_stack((fm[0] + (v - fm[2]) * fm[4], fm[1] + (fm[3] - Q[:, 2]) * fm[5])) / FACH['at']
            face('edif', c0, Q, ix, n, np.column_stack((a[:, 0] - u0, a[:, 1] - ref)), (L, H_), (*acc, goff), (seed, (st_w + 16 * flag) / 32, seed2, hue), fo); stat['tri'] += len(ix)
        PARED[(bi, wi)] = (entera.buffer(.15), nn, t, float(cen @ nn))
        if flag or cut: walls_street.append((bi, wi, cen, t, nn, L, g, float(P3[:, 2].max()), st, u0, near, cut))
        if flag:
            k = max(1, int(L / 3))
            for j in range(k): p = m2[0] + (m2[1] - m2[0]) * (j + .5) / k + nn * 1.2; glow.append((*p, acc * .9 + .1, .55 * min(L / k / 3, 1), 3.2))
    if bi in LADO:      # la fachada nueva, sobre la linea del recorte y hasta donde llegue el techo en cada tramo
        for q in suelo.parts(o.f.difference(LADO[bi])):
            rg = np.array(q.exterior.coords); ccw = q.exterior.is_ccw
            for a, b in zip(rg[:-1], rg[1:]):
                m = (a + b) / 2; ln = np.hypot(*(b - a))
                if ln < .3 or o.f.boundary.distance(Point(m)) < .1: continue
                nn = np.array([(b - a)[1], -(b - a)[0]]) / ln * (1 if ccw else -1); zz = altura(o, *(m - nn * .25))
                if zz is None: continue
                nb, ne = float(ht(*a)) - .7, float(ht(*b)) - .7; q4 = np.array([(*a, nb), (*b, ne), (*b, zz), (*a, zz)]); face('edif', c0, q4, np.array([[0, 1, 2], [0, 2, 3]]), np.array([*nn, 0.]), [(0, nb - ref), (ln, ne - ref), (ln, zz - ref), (0, zz - ref)], (ln, H_), (*acc, .5), (seed, st / 32, seed2, hue)); stat['tri'] += 2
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
NH, NG, NV, NP = 144, 60, 105, 12      # rotulos propios, por rubro, verticales, afiches
DARK = (4090 / AT, 4090 / AT)


AR = np.random.default_rng(19)
from replicas import recorte, vel
def mueve(Q, n, w, h, cell, e):
    """Parte de los carteles sorteados se mueve: afiches que son un bucle de anime y rotulos de letras que corren. True si ya lo dibujo."""
    if isinstance(cell, str): return False
    u, v = cell[0], cell[1]
    if u >= .5 and 2399 / AT < v < 3900 / AT:      # afiche
        if AR.random() > .5: return False
        a, b, x, y = recorte(w / h); face('anim', Q[:, :2].mean(0), Q, np.array([[0, 1, 2], [0, 2, 3]]), np.array([*n, 0.]), [(a, y), (x, y), (x, b), (a, b)], None, (int(AR.integers(16)) / 255, 0, 0, e), None); return True
    if u < .5 and round(v * AT / 80) * 4 + round(u * 8) >= NH and w > 2.4 and AR.random() < .30:      # rotulo apaisado sin local propio
        l = w / (32 * h); o = AR.random() * .5; face('anim', Q[:, :2].mean(0), Q, np.array([[0, 1, 2], [0, 2, 3]]), np.array([*n, 0.]), [(o, 1), (o + l, 1), (o + l, 0), (o, 0)], None, (int(AR.integers(24)) / 255, 1 / 255, vel(AR.uniform(.7, 1.6), h) / 255, e), None); return True
    return False


SUELTOS = {'movidos': 0, 'sin pared': 0}; PUESTOS = []      # PUESTOS: todo lo colgado, para la cuenta del final
def cabe(k, p, z, w, h):
    """True si detras del cartel hay pared en todo su ancho y su alto."""
    g_, _, t_, _ = PARED[k]; u = float(p @ t_); return g_.covers(box(u - w / 2, z - h / 2, u + w / 2, z + h / 2))


def acomoda(k, p, z, w, h):
    """Corre el cartel a lo largo de la fachada hasta donde haya pared detras. None si a esa altura no entra."""
    if cabe(k, p, z, w, h): return p
    g_, _, t_, _ = PARED[k]
    if g_.is_empty: SUELTOS['sin pared'] += 1; return None
    a, _, b, _ = g_.bounds; u = float(p @ t_)
    for v in sorted(np.arange(a + w / 2, b - w / 2 + .01, .3), key=lambda v: abs(v - u)):
        q = p + t_ * (v - u)
        if cabe(k, q, z, w, h): SUELTOS['movidos'] += 1; return q
    SUELTOS['sin pared'] += 1; return None


def sign(c, p, t, n, z, w, h, cell, e=1.0):
    """Placa mirando a n, centrada en p (este, norte) y z."""
    PUESTOS.append((p, t, n, z, w, h))
    a = [p - t * w / 2, p + t * w / 2]; Q = np.array([(*a[0], z - h / 2), (*a[1], z - h / 2), (*a[1], z + h / 2), (*a[0], z + h / 2)])
    if mueve(Q, n, w, h, cell, e): return
    if isinstance(cell, str): REP.cara(Q, (*n, 0.), cell, e=e * .9); return      # cartel de una cadena: esta en el atlas de las replicas
    u, v, du, dv = cell
    face('cartel', c, Q, np.array([[0, 1, 2], [0, 2, 3]]), np.array([*n, 0.]), [(u + .0004, v + dv - .0004), (u + du - .0004, v + dv - .0004), (u + du - .0004, v + .0004), (u + .0004, v + .0004)], None, (1, 1, 1, e), None)


def side(c, a, b, n, z0, z1):
    Q = np.array([(*a, z0), (*b, z0), (*b, z1), (*a, z1)]); face('cartel', c, Q, np.array([[0, 1, 2], [0, 2, 3]]), n, [DARK] * 4, None, (.5, .5, .5, 0), None)


def flag_sign(c, p, t, n, z, w, h, cell):
    """Cartel perpendicular a la fachada: dos caras y canto."""
    q = p + n * (w / 2 + .22); th = .11; PUESTOS.append((p, t, n, z, .2, h))
    if not isinstance(cell, str) and AR.random() < .22:      # columna de letras que sube
        i = int(AR.integers(24, 32)); l = h / (32 * w); b = vel(AR.uniform(.35, .8), w) / 255
        for s in (1, -1): m, tt = q + t * s * th, n * -s; a_ = [m - tt * w / 2, m + tt * w / 2]; face('anim', m, np.array([(*a_[0], z - h / 2), (*a_[1], z - h / 2), (*a_[1], z + h / 2), (*a_[0], z + h / 2)]), np.array([[0, 1, 2], [0, 2, 3]]), np.array([*(t * s), 0.]), [(l, 1), (l, 0), (0, 0), (0, 1)], None, (i / 255, 1 / 255, b, 1.), None)
    else:
      for s in (1, -1): sign(c, q + t * s * th, n * -s, t * s, z, w, h, cell); PUESTOS.pop()
    e = q + n * w / 2; side(c, e - t * th, e + t * th, np.array([*n, 0.]), z - h / 2, z + h / 2)
    a, b = q - n * w / 2, q + n * w / 2
    for s, zz in ((1, z + h / 2), (-1, z - h / 2)):
        Q = np.array([(*(a - t * th), zz), (*(b - t * th), zz), (*(b + t * th), zz), (*(a + t * th), zz)]); face('cartel', c, Q, np.array([[0, 1, 2], [0, 2, 3]]), np.array([0, 0, float(s)]), [DARK] * 4, None, (.5, .5, .5, 0), None)


FACH['tablas'] = [q for q in FACH['tablas'] if not REP.tapa(np.array(q['t']) * q['u'] + np.array(q['n']) * q['o'], q['n'])]; walls_street = [q for q in walls_street if not REP.tapa(q[2], q[4])]
VCOL = json.load(open(f'{OUT}/carteles.json'))
# Que hay en cada edificio, segun OpenStreetMap: rubro y piso
import rubros
OSM = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'osm', ID + '.json'))); LOCALES = {}
for rb, x, y, pi, mk in OSM['locales']:
    p = Point(x, y); q = [j for j in tree.query(p.buffer(5), 'intersects')]
    if q: j = min(q, key=lambda j: all_b[j].f.distance(p)); LOCALES.setdefault(int(j), []).append((rb, x, y, pi, mk))
sr = np.random.default_rng(41)      # sorteo propio: cambiar carteles no mueve lo demas
casilla = lambda t, rb: int(sr.choice(VCOL[t][rb]))
nsig = 0; real = 0; nmar = 0; mejor = {}
for i, (bi, wi, cen, *_r) in enumerate(walls_street):      # cada local va en la fachada que le queda mas cerca
    for k, l in enumerate(LOCALES.get(bi, [])):
        a = _r[0] * _r[2] / 2; dd = LineString([cen - a, cen + a]).distance(Point(l[1], l[2]))
        if _r[2] > 3 and dd < mejor.get((bi, k), (1e9,))[0]: mejor[(bi, k)] = (dd, i)
con_tabla = {q['b'] for q in FACH['tablas'] if q['calle']}
suyos = {}
for (bi, k), (_, i) in mejor.items(): suyos.setdefault(i, []).append(LOCALES[bi][k])
for iw, (bi, wi, cen, t, n, L, g, top, st, u0, near, cut) in enumerate(walls_street):
    o = all_b[bi]; c = o.c; kw = (bi, wi); hay = suyos.get(iw, []); sabe = bi in LOCALES; todos = LOCALES.get(bi, [])
    if o.use == '412' and sr.random() < .7 and not cut and not sabe: continue
    dens = 1.0 if near < 170 else (.75 if near < 300 else .4)
    if PUEBLO or VIEJA: dens *= .45
    centro = near < 190 and ID != 'tokio' and not PUEBLO and not VIEJA and st not in (0, 5)      # el corazon del barrio va cargado, como en la calle de verdad
    if not sabe: dens *= .85 if centro else .55
    if st in (0, 5) and o.h > 60: dens *= .25
    pisos = max(1, int((top - g - 1.2) / 3.4)); bajo = [q for q in hay if q[3] is not None and q[3] <= 0]; sin = [q for q in hay if q[3] is None]
    if sin and not bajo: bajo = sin[:max(1, int(L / 5))]; sin = sin[len(bajo):]
    alto = {q[3]: (q[0], q[4]) for q in hay if q[3] is not None and 0 < q[3] < pisos}
    for q in sin:      # sin piso anotado: al primero libre
        fl = next((f for f in range(1, pisos) if f not in alto), None)
        if fl: alto[fl] = (q[0], q[4])
    # pilas verticales en las puntas de la fachada: una tablita por negocio del edificio
    pila = [alto[f] for f in sorted(alto)] + [(q[0], q[4]) for q in bajo]
    if sabe and not pila: pila = [(q[0], q[4]) for q in todos][:4]
    ends = [1, -1] if L > (6.5 if centro else 9) and near < 260 else [1 if sr.random() < .5 else -1]
    for e_, s in enumerate(ends):
        if L < 3.2 or top - g < 8.5 or (not pila and sr.random() > dens) or (e_ and len(pila) < 4 and sr.random() > dens * (.85 if centro else .5)): continue
        p = cen + t * s * (L / 2 - .5)
        if foot.contains(Point(p + n * 1.2)): continue
        cual = pila or [(str(sr.choice(rubros.RELLENO)), None) for _ in range(int(sr.integers(2, 6)))]
        lugar = top - g - 5.6; k = float(np.clip(lugar / (len(cual) * 3.1), 1.0, float(sr.choice([1.0, 1.35, 1.7])) if near < 300 else 1.0)); w, h = .60 * k, 3.0 * k; y = g + 5.4
        if not cabe(kw, p, y + h / 2, .3, h): p = acomoda(kw, p, y + h / 2, .3, h)
        if p is None: continue
        for c0 in range(min(int(lugar / (h + .1)), len(cual), 9)):
            i = casilla('vi', cual[c0][0]); mk = cual[c0][1]
            if not cabe(kw, p, y + h / 2, .3, h): SUELTOS['sin pared'] += 1; break      # la pared termina: la pila tambien
            flag_sign(c, p, t, n, y + h / 2, w, h, cell_v(i) if mk is None else REP.marca(mk, True)); nmar += mk is not None; nsig += 1; real += bool(pila); y += h + .1
            if c0 < 3: glow.append((*(p + n * 1.6), np.array(VCOL['v'][i]), .35 * k, 6.0))
    # carteles apaisados: cada piso anuncia lo suyo
    if L > 4 and top - g > 8 and (alto or (near < 300 and top - g > 11 and st != 3)):
        for fl in range(1, min(9, int((top - g - 5) / 3.4) + 1)):
            rb, mk = alto.get(fl, (None, None))
            if rb is None and sr.random() > ((.38 if sabe else .5) if centro else (.10 if sabe else .30)) * dens: continue
            w = min(L * .8, float(sr.uniform(3, 6.5))); i = casilla('gi', rb or str(sr.choice(rubros.RELLENO))); u = sr.uniform(-.5, .5) * (L - w - .3)
            z_, h_ = g + 5.35 + 3.4 * (fl - .12), w * (80 / 512 if mk is None else 56 / 288); q_ = acomoda(kw, cen + n * .2 + t * u, z_, w, h_)
            if q_ is None: continue
            sign(c, q_, t, n, z_, w, h_, cell_h(NH + i) if mk is None else REP.marca(mk, False), .95); nsig += 1; real += rb is not None
    # marquesinas: los locales de planta baja, repartidos en el orden en que estan en la calle
    if not cut and L > 3.4:
        k = min(len(bajo), max(1, int(L / 4.0))) if bajo else ((max(1, int(L / 6)) if centro else 1) if sr.random() < (.95 if centro else dens * .9) else 0)
        fila = sorted(bajo, key=lambda q: float((np.array(q[1:3]) - cen) @ t))[:k]
        for m in range(k):
            w = min(L / k - .4, 5.4); i = casilla('gi', fila[m][0] if fila else str(sr.choice(rubros.RELLENO + ['konbini', 'ramen', 'cafe', 'comida', 'dulces']))); pc = cen + n * .16 + t * ((m + .5) / k - .5) * L
            if not cabe(kw, pc, g + 4.72, w, w * 80 / 512): SUELTOS['sin pared'] += 1; continue
            mk = fila[m][4] if fila else None; sign(c, pc, t, n, g + 4.72, w, w * 80 / 512, cell_h(NH + i) if mk is None else REP.marca(mk, False)); nmar += mk is not None; nsig += 1; real += bool(fila); glow.append((*(pc + n * 1.7), np.array(VCOL['g'][i]), .6, 3.5))
    # afiche grande en paredes altas
    if bi not in con_tabla and not PUEBLO and not VIEJA and near < 340 and L > 7 and top - g > 17 and sr.random() < .6:
        w = min(L * .68, 11); q_ = cen + n * .25 + t * sr.uniform(-.12, .12) * L; z_ = g + 9.5 + w * .47 + sr.uniform(0, max(0, top - g - 13 - w)); ce_ = cell_p(int(sr.integers(NP))); q2 = acomoda(kw, q_, z_, w, w * 480 / 512)
        if q2 is None: z_ = g + 9.5 + w * .47; q2 = acomoda(kw, q_, z_, w, w * 480 / 512)      # arriba no entra: a su altura mas baja
        if q2 is not None: sign(c, q2, t, n, z_, w, w * 480 / 512, ce_, .8); nsig += 1; glow.append((*(cen + n * 3), np.array([.8, .8, 1.]), .8, 9))
    # avenida de los carteles: fachadas forradas de afiches y tablas de colores de punta a punta (Z.FORRO: hasta que distancia del eje)
    if near < Z.FORRO and L > 7 and top - g > 14 and not (st in (0, 5) and o.h > 70):
        nc = max(1, int(L / 7.4)); nr = min(5, int((top - g - 7) / 6.6)); sw = min(6.7, L / nc - .5); lit = 0
        for q in range(nc):
            for r in range(nr):
                if sr.random() > .80 - .10 * r: continue
                pc = cen + n * .27 + t * ((q + .5) / nc - .5) * L; yy = g + 6.1 + 6.6 * r + 3.0
                if not cabe(kw, pc, yy, sw * .92, 5.8): SUELTOS['sin pared'] += 1; continue
                if sr.random() < .58: sign(c, pc, t, n, yy, sw * .92, min(sw * .92 * 480 / 512, 6.1), cell_p(int(sr.integers(NP))), .95); nsig += 1
                else:
                    hh = sw * 80 / 512
                    for m in range(int(6.0 / (hh + .06))): i = int(sr.integers(NG)); sign(c, pc, t, n, yy - 2.95 + (hh + .06) * (m + .5), sw, hh, cell_h(NH + i), 1.0); nsig += 1
                if r < 2: glow.append((*(cen + n * 3.0 + t * ((q + .5) / nc - .5) * L), PAL[sr.integers(len(PAL))] * .7 + .3, .85, 7.5))
# Azoteas con cartelera sobre bastidor y telones verticales de varios pisos: lo que termina de armar el perfil de estas calles
az = set(); naz = ntel = 0; ar = np.random.default_rng(77)
def tubo(c, a, b, z0, z1, n): side(c, np.array(a), np.array(b), np.array([*n, 0.]), z0, z1); side(c, np.array(b), np.array(a), np.array([*-n, 0.]), z0, z1)
for bi, wi, cen, t, n, L, g, top, st, u0, near, cut in sorted(walls_street, key=lambda q: -q[5]):
    o = all_b[bi]; c = o.c; alto = top - g; hay = [l[0] for l in LOCALES.get(bi, [])] or rubros.RELLENO
    if near > 330 or L < 6.5 or cut or PUEBLO or VIEJA: continue
    if bi not in az and 10 < alto < 48 and top > o.top - 5 and ar.random() < (.62 if ID != 'tokio' else .25):
        ancho = min(L * .86, float(ar.uniform(7, 13))); pan = ar.random() < .45; h = min(ancho * 480 / 512 * .6, 6.2) if pan else ancho * 80 / 512 * 1.35; p = cen - n * .7; z = top + 1.3 + h / 2; e = t * ancho / 2
        p = acomoda((bi, wi), p, top - .6, ancho * .96, .8)      # el bastidor se apoya donde la pared llega hasta arriba
        if p is None: continue
        if not o.f.buffer(.1).contains(LineString([p - e, p + e])): continue
        if pan: u, v, du, dv = cell_p(int(ar.integers(NP))); cel = (u, v + dv * .06, du, dv * min(1, h / ancho * 512 / 480))
        else: cel = cell_h(NH + int(ar.choice(VCOL['gi'][str(ar.choice(hay))]))); mks = [l[4] for l in LOCALES.get(bi, []) if l[4] is not None]; cel = REP.marca(int(ar.choice(mks)), False) if mks else cel
        sign(c, p, t, n, z, ancho, h, cel, 1.05); PUESTOS.pop(); side(c, p + e, p - e, np.array([*-n, 0.]), z - h / 2, z + h / 2); az.add(bi); naz += 1
        for q in np.linspace(-.46, .46, max(3, int(ancho / 2.6))): x = p + t * q * ancho; tubo(c, x - t * .06 - n * .05, x + t * .06 - n * .05, top - .05, z - h / 2 + .05, n); tubo(c, x - n * .1, x - n * 1.5, top + .9, top + 1.0, t)
        for zz in (top + .55, z + h / 2 + .10): tubo(c, p - e - n * .05, p + e - n * .05, zz, zz + .1, n)
        if near < 200: glow.append((*(p + n * 6), np.array([.8, .8, 1.]), .35, 9))
    if alto > 19 and L > 9 and near < 260 and ar.random() < (.5 if ID != 'tokio' else .2):
        h = min(alto - 9, float(ar.uniform(9, 15))); w = h * 96 / 480; s = 1 if ar.random() < .5 else -1; p = cen + t * s * (L / 2 - w / 2 - 1.3) + n * .34; z = top - 1.6 - h / 2
        p = acomoda((bi, wi), p, z, w, h)
        if p is None or foot.contains(Point(p + n * .8)): continue
        sign(c, p, t, n, z, w, h, cell_v(int(ar.choice(VCOL['vi'][str(ar.choice(hay))]))), 1.0); ntel += 1
        for q in (-1, 1): x = p + t * q * w / 2; side(c, x - n * .3, x, np.array([*(t * q), 0.]), z - h / 2, z + h / 2)
glow += REP.glow
for k, (p, t, n, z, w, h) in enumerate(union.murales(ID, H, V)):      # el muro entre barrios, forrado de afiches
    sign(p, p, t, n, z, w, h, cell_p((k * 5 + 3) % NP), .9); glow.append((*(p + n * 3), np.array([.9, .85, 1.]), .8, 8))
print('carteleras de azotea', naz, 'telones', ntel)
# carteles donde estan de verdad: su lugar y su tamano salen de la foto; el dibujo es inventado
ntab = 0
for q in FACH['tablas']:
    n = np.array(q['n']); t = np.array(q['t']); w, h = min(q['w'], 16), min(q['h'], 16); p = t * q['u'] + n * (q['o'] + .28); g = float(ht(*(p + n)))
    if q['z'] - h / 2 < g + 5.2 or foot.contains(Point(p + n * .6)): continue
    w_ = [k_ for (b_, _), k_ in PARED.items() if b_ == q['b'] and k_[1] @ n > .97 and abs(k_[3] - q['o']) < 1.2]; u_ = float(p @ t); r_ = box(u_ - w / 2, q['z'] - h / 2, u_ + w / 2, q['z'] + h / 2)
    if w_ and unary_union([k_[0] for k_ in w_]).intersection(r_).area < .8 * r_.area: SUELTOS['sin pared'] += 1; continue
    k = w / h; hay = [l[0] for l in LOCALES.get(q['b'], [])]; rb = str(sr.choice(hay or rubros.RELLENO))
    mks = [l[4] for l in LOCALES.get(q['b'], []) if l[4] is not None]; mk = int(sr.choice(mks)) if mks else None
    if mk is not None and k > 2.2: cel = REP.marca(mk, False); h = min(h, w * 56 / 288 * 1.5); nmar += 1
    elif mk is not None and k < .55: cel = REP.marca(mk, True); w = max(w, h / 4 * .8); nmar += 1
    elif k > 2.6: cel = cell_h(NH + casilla('gi', rb)); h = min(h, w * 80 / 512 * 1.6)
    elif k < .5: cel = cell_v(casilla('vi', rb)); w = max(w, h * 96 / 480 * .8)
    else:
        u, v, du, dv = cell_p(int(sr.integers(NP))); a = k / (512 / 480)      # se recorta el afiche a la forma del cartel
        cel = (u + du * (1 - min(a, 1)) / 2, v + dv * (1 - min(1 / a, 1)) * .75, du * min(a, 1), dv * min(1 / a, 1))
    sign(all_b[q['b']].c, p, t, n, q['z'], w, h, cel, .9); ntab += 1
    if q['z'] < g + 22: glow.append((*(p + n * 3), np.array(q['c']) * .6 + .3, .8, 7.5))
print('carteles en su lugar real', ntab, '| acomodados', SUELTOS)
# la cuenta: detras de cada cartel tiene que haber edificio hasta esa altura (se mide con los techos, no con las paredes de arriba)
mal = []
for p, t, n, z, w, h in PUESTOS:
    f_ = 0
    for a_, b_ in ((-.42, -.4), (.42, -.4), (-.42, .4), (.42, .4), (0, 0)):
        x = p - n * 1.1 + t * a_ * w; zz = z + b_ * h; hh = [altura(all_b[j], *x) for j in tree.query(Point(x), 'intersects')]; f_ += not any(v is None or v > zz - .4 for v in hh)
    if f_ >= 2: mal.append((round(float(p[0])), round(float(p[1])), round(z), round(w, 1), round(h, 1), f_))
print('carteles', len(PUESTOS), 'sin edificio detras', len(mal), mal[:12])
pickle.dump(lisas, open(f'{W}/lisas.pkl', 'wb'))      # paredes sin local: ahi puestos.py arma los pasillos
hexc = lambda s: np.array([int(s[i:i + 2], 16) / 255 for i in (0, 2, 4)]) ** 2.2
for si, s in enumerate(slots):
    v = s['v']; c = all_b[s['b']].c; n = np.array([s['nx'], s['nn']]); t = np.array([-n[1], n[0]]); p = np.array([s['x'], s['n']]); w = s['w']
    top = 3.62 if w < 5 else 4.32; hh = min(1.15, (w - .3) * 80 / 512); ww = hh * 512 / 80
    if v['tipo'] != 'lobby' or True: sign(c, p + n * .22, t, n, s['y'] + top + .12 + hh / 2, ww, hh, cell_h(si), 1.15)
    col = hexc(v['color'])
    for k in range(max(1, int(w / 2.5))): glow.append((*(p + n * 1.4 + t * (k + .5 - max(1, int(w / 2.5)) / 2) * 2.5), col * .35 + np.array([1, .86, .66]) * .65, 1.5, 3.4))
    glow.append((*(p + n * 2.5), col, .9, 6))
nre = 0
for f, u0, u1 in REP.libres([(s['x'], s['n'], (min(1.15, (s['w'] - .3) * 80 / 512) * 512 / 80) / 2 + .2) for s in slots]):      # la planta baja de los edificios copiados tambien lleva el rotulo de cada local
    k = max(1, round((u1 - u0) / 7))
    for m in range(k):
        u = u0 + (u1 - u0) * (m + .5) / k; w = min((u1 - u0) / k - .4, 5.6); p, n = f.p(u, f.d + .16), f.nor(u); t = np.array([-n[1], n[0]])
        q = sorted((np.hypot(x - p[0], y - p[1]), rb) for rb, x, y, *_ in OSM['locales'] if abs(x - p[0]) + abs(y - p[1]) < 12); rb = q[0][1] if q else str(AR.choice(rubros.RELLENO + ['konbini', 'ramen', 'cafe', 'comida', 'dulces']))
        i = int(AR.choice(VCOL['gi'][rb if rb in VCOL['gi'] else 'cafe'])); sign(p, p, t, n, f.g + 4.12, w, w * 80 / 512, cell_h(NH + i)); glow.append((*(p + n * 1.7), np.array([1, .84, .62]), .8, 4)); nsig += 1; nre += 1
print('rotulos de planta baja en edificios copiados', nre)
REP.emitir(face, f'{OUT}/replicas.webp')
print('carteles de cadena', nmar)
print('carteles', nsig + len(slots), 'con dato real', real, 'edificios con dato', len(LOCALES))

# ------------------------------------------------ pantallas gigantes del cruce
SCR = list(REP.pantallas)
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
CO_ = union.corredor(ID)
for bq, q in enumerate(bridge):
    pq = np.vstack([np.asarray(r, float)[:, :2] for r, hs in q]); hq = shapely.convex_hull(shapely.multipoints(pq))
    if not box(*V).contains(hq.centroid) and hq.area < 5000 and hq.intersection(CO_).area > 2: print('se saca el puente', bq, pq.mean(0).round()); continue      # quedaria atravesado en la avenida que une los barrios
    for r, hs in q:
        r = np.asarray(r, float); r = r[:-1] if np.allclose(r[0], r[-1]) else r
        if not V[1] < r[:, 1].mean() < V[3] and CO_.distance(Point(r[:, :2].mean(0))) < 26 and bq not in Z.VIADUCTOS[:1]: continue      # puentes peatonales a la altura de esa avenida: sus rampas la cerraban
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
if lote_in: lots = unary_union([lots, unary_union(lote_in).difference(unary_union([asphalt, walk, d['island'], plots]))])      # donde estaba un edificio que se saco
near_c = Polygon(Z.EMPEDRADO).buffer(8)
pave = alley.intersection(near_c)
cut_ = unary_union([BOCA, AGUA])
if not cut_.is_empty:
    asphalt, walk, alley, lots, pave = (g.difference(BOCA) for g in (asphalt, walk, alley, lots.difference(AGUA), pave))
    for k in ('tact', 'mark', 'markY', 'island'): d[k] = d[k].difference(BOCA)
green = d['verde'].difference(unary_union([foot.buffer(.2), plots.buffer(.3)])) if AUTO is not None else unary_union([Polygon(q).buffer(0) for q in Z.VERDE]) if Z.VERDE else Polygon(); patio = unary_union([Polygon(q).buffer(0) for q in Z.PATIO]) if Z.PATIO else Polygon()
if AUTO is not None:
    d['props'].update({k: [q[:4] for q in d['arboles'] if q[4] == j and not plots.buffer(1.2).contains(Point(q[:2]))] for j, k in ((1, 'pino'), (2, 'arbol'), (3, 'bambu'))}); pickle.dump({k: d['props'][k] for k in ('arbol', 'pino', 'bambu')}, open(f'{W}/arboles.pkl', 'wb'))
    pts_ = np.array([q[:2] for q in d['arboles']]).reshape(-1, 2); print('arboles', {k: len(d['props'][k]) for k in ('pino', 'arbol', 'bambu')})
elif not green.is_empty or not patio.is_empty:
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
ip_ = Point(0, 0).buffer(getattr(Z, 'ISLA_PISO', 0)) if getattr(Z, 'ISLA_PISO', 0) else Polygon()
layers = [(asphalt.difference(alley), 0, 0.0), (alley.difference(pave), 1, 0.0), (pave, 10, 0.0), (walk.difference(d['tact']), 2, .14), (d['tact'], 9, .145), (lots, 3, .10), (d['island'].difference(ip_), 4, .20), (d['island'].intersection(ip_), 2, .20), (green, 14, .10), (d['mark'], 7, .012), (d['markY'], 8, .012)]
if ID == 'shibuya':
    from cordon import aproximaciones
    layers.append((aproximaciones(d['edges']).intersection(layers[0][0]), 29, .006))
if AUTO is not None:
    cp = d['capas']; ar_ = cp[17].difference(plots.buffer(.3)); alley = alley.difference(unary_union([cp[10], cp[18], cp[19]])); layers = [(asphalt.difference(unary_union([alley, cp[10], cp[18], cp[19]])), 0, 0.0), (alley, 1, 0.0), (cp[10], 10, 0.0), (cp[18], 16, 0.02), (cp[19], 17, 0.02), (ar_, 15, .06)] + layers[3:]; bq_ = d.get('bosque', Polygon()); layers = [y for (g, k, dy) in layers for y in ([(g.difference(bq_), 14, dy), (g.intersection(bq_), 23, dy)] if k == 14 else [(g, 22 if k == 3 and PUEBLO else k, dy)])]
# Nada sin piso: lo que no es calle, vereda, agua ni edificio (por ejemplo donde se saco una construccion) lleva el suelo de los lotes
def abierto(i):
    """Metros de borde sin pared en la planta baja: techos sobre columnas, plantas bajas libres."""
    o = all_b[i]; tot = 0.
    for q in suelo.parts(o.f):
        s_ = np.array(q.exterior.coords); sg = 1 if q.exterior.is_ccw else -1
        for a, b in zip(s_[:-1], s_[1:]):
            ln = np.hypot(*(b - a)); m = (a + b) / 2
            if ln < .4 or not (V[0] < m[0] < V[2] and V[1] < m[1] < V[3]): continue
            n = np.array([(b - a)[1], -(b - a)[0]]) / ln * sg
            if any(j != i for j in tree.query(Point(m + n * .4), 'intersects')): continue
            if not any(k[1] @ n > .7 and abs(m @ k[1] - k[3]) < 1. and k[0].covers(Point(m @ k[2], o.g0 + 1.5)) for j in {i, *tree.query(Point(m), 'intersects').tolist()} for k in POR_.get(j, ())): tot += ln
    return tot
POR_ = {}
for (b_, _), k_ in PARED.items(): POR_.setdefault(b_, []).append(k_)
LIBRE = {i for i in range(len(all_b)) if i not in SACA and i not in LADO and i not in passages and abierto(i) > 1.5}; print('con la planta baja abierta: llevan piso', len(LIBRE))
ocup = unary_union([o.f.difference(LADO[i]) if i in LADO else o.f for i, o in enumerate(all_b) if i not in SACA and i not in LIBRE] + [plots, AGUA, BOCA] + ([BAJO, d['puentes']] if AUTO is not None else []) + [q[0] for q in passages.values()])
def resta(a, b):
    """Resta que no se cae con contornos que casi se tocan."""
    try: return a.difference(b)
    except shapely.errors.GEOSException: return shapely.difference(shapely.make_valid(a), shapely.make_valid(b), grid_size=.002)
hueco = resta(resta(box(*V), unary_union([g for g, k, _ in layers if k not in (7, 8, 29)])), ocup).buffer(-.06).buffer(.06, join_style='mitre'); hq = sorted(suelo.parts(hueco), key=lambda q: -q.area)
print('huecos sin piso', len(hq), 'm2', round(hueco.area), [(round(q.area), round(q.centroid.x), round(-q.centroid.y)) for q in hq[:6]])
layers.append((hueco, 22 if PUEBLO else 3, .10))
# Rendijas entre dos pisos que no llegan a tocarse: abajo va una tira del mismo suelo, asi nunca se ve el cielo por el medio
TODO = unary_union([g.buffer(0) for g, k, _ in layers if k not in (7, 8, 29)]); shapely.prepare(TODO); shapely.prepare(ocup)
rendija = resta(resta(box(*V), TODO), ocup.buffer(-.25)); rendija = unary_union([q.buffer(.07, join_style='mitre') for q in suelo.parts(rendija) if q.area > .0006]).intersection(box(*V)) if not rendija.is_empty else rendija
print('rendijas', len(suelo.parts(rendija)), 'm2', round(rendija.area, 1)); layers.append((rendija, 22 if PUEBLO else 3, -.05))
ALT_ = sorted({dy for g, k, dy in layers if k not in (7, 8, 29)}); BAJO_ = {h: unary_union([g.buffer(0) for g, k, dy in layers if k not in (7, 8, 29) and -.04 < dy < h - .015] or [Polygon()]) for h in ALT_}
for g_ in BAJO_.values(): shapely.prepare(g_)
def cantos(m, g, dy, cell):
    """Cara vertical donde este piso termina y al lado hay uno mas bajo, o nada. Se parte igual que el relieve: el canto sigue al piso en la pendiente."""
    for q in suelo.parts(g.intersection(cell)):
        if q.area < .002: continue
        for ex_, rg in enumerate([q.exterior, *q.interiors]):      # ex_ == 0: el borde de afuera (shapely arma un objeto nuevo cada vez: 'is' nunca da verdadero)
            s = np.array(rg.simplify(.012).coords); a1, b1 = s[:-1], s[1:]; e = b1 - a1; ln = np.linalg.norm(e, axis=1); ok = ln > .004; a1, b1, e, ln = a1[ok], b1[ok], e[ok], ln[ok]
            if not len(a1): continue
            nr = np.column_stack((e[:, 1], -e[:, 0])) / ln[:, None] * (1 if rg.is_ccw else -1) * (-1 if ex_ else 1)
            for A, B, N1, L_ in zip(a1, b1, nr, ln):
                fa, fb = (A - V[:2]) / suelo.G, (B - V[:2]) / suelo.G; t = [0., 1.]
                for u, w in ((fa[0], fb[0]), (fa[1], fb[1]), (fa[0] - fa[1], fb[0] - fb[1])):
                    if abs(w - u) > 1e-9: t += [(i - u) / (w - u) for i in range(math.floor(min(u, w)) + 1, math.ceil(max(u, w)))]
                t += list(np.arange(1, int(L_ / 4) + 1) / (int(L_ / 4) + 1)); t = np.unique(np.round([x for x in t if 0 <= x <= 1], 6)); P_ = A + (B - A) * t[:, None]; M_ = (P_[:-1] + P_[1:]) / 2 + N1 * .05
                abajo = shapely.contains_xy(BAJO_[dy], M_[:, 0], M_[:, 1]); nada = ~abajo & ~shapely.contains_xy(TODO, M_[:, 0], M_[:, 1]) & ~shapely.contains_xy(ocup, M_[:, 0], M_[:, 1])
                va = np.where(abajo, 1, np.where(nada, 2, 0))
                if not va.any(): continue
                z = ht(P_[:, 0], P_[:, 1]); i = 0
                while i < len(va):      # tramos iguales y casi derechos van en una sola cara
                    j = i + 1
                    while j < len(va) and va[j] == va[i] and np.abs(np.interp(t[i:j + 2], [t[i], t[j + 1]], [z[i], z[j + 1]]) - z[i:j + 2]).max() < .012: j += 1
                    if va[i]:
                        d_ = .07 if va[i] == 1 else .5; q4 = np.array([(*P_[i], z[i] - d_), (*P_[j], z[j] - d_), (*P_[j], z[j] + dy), (*P_[i], z[i] + dy)])
                        if ((q4[1] - q4[0])[:2] @ np.array([-N1[1], N1[0]])) < 0: q4 = q4[[1, 0, 3, 2]]
                        m.v.append(q4[[0, 1, 2, 0, 2, 3]]); m.c.append(np.full(6, 6)); m.n.append(np.tile([*N1, 0], (6, 1)))
                    i = j
gt = 0
ncx, ncy = int((V[2] - V[0]) / CH + .999), int((V[3] - V[1]) / CH + .999)
RIOS = suelo.parts(AGUA) if AUTO is not None else []; BV = box(*V).boundary; PU = d['puentes'] if AUTO is not None else Polygon(); shapely.prepare(PU)
GC, EXTRA = {}, {}      # EXTRA: paredes invisibles sobre los parapetos
for cx in range(ncx):
    for cy in range(ncy):
        a, b = V[0] + cx * CH, V[1] + cy * CH; cell = box(a, b, min(a + CH, V[2]), min(b + CH, V[3]))
        m = suelo.Mesh()
        for g, k, dy in layers:
            q = g.intersection(cell)
            for part in suelo.parts(q):
                if part.area > .001: suelo.drape(H, m, part, k, dy, a, b)
        # cordones y faldones
        for g, k, dy in layers:
            if k not in (7, 8, 9, 29) and dy > -.04: cantos(m, g, dy, cell)
        if AUTO is not None:      # rios y canales siguen la pendiente del terreno
            for q in RIOS:
                dp = hondo(q)
                for g in (q, BAJO.intersection(q.buffer(3)) if not BAJO.is_empty else BAJO):
                    for part in suelo.parts(g.intersection(cell)):
                        if part.area > .02: suelo.drape(H, m, part, 12, -dp, a, b)
                if AUTO.get('natural'):      # barranca de pasto que baja al agua, sin cemento
                    ring = q.difference(q.buffer(-min(1.8, 1.1 + dp * .5))).segmentize(5.0)
                    for part in suelo.parts(ring.intersection(cell)):
                        if part.geom_type != 'Polygon' or part.area < .02: continue
                        ex = np.array(part.exterior.coords)[:-1]; hh = [np.array(h.coords)[:-1] for h in part.interiors]; a2 = np.vstack([ex] + hh); d2 = shapely.distance(q.boundary, shapely.points(a2)); z2 = np.array([float(ht(*p_)) for p_ in a2]) + .03 - (dp + .28) * np.clip(d2 / 1.1, 0, 1) ** .8
                        w3 = np.column_stack((a2, z2))[tri(ex, hh)]; nn = np.cross(w3[:, 1] - w3[:, 0], w3[:, 2] - w3[:, 0]); fl = nn[:, 2] < 0; w3[fl] = w3[fl][:, ::-1]; nn[fl] *= -1; nn = nn / np.maximum(np.linalg.norm(nn, axis=1, keepdims=True), 1e-9); nn = nn * .4 + [0, 0, .6]; nn /= np.linalg.norm(nn, axis=1, keepdims=True)
                        m.v.append(w3.reshape(-1, 3)); m.c.append(np.full(len(w3) * 3, 4)); m.n.append(np.repeat(nn, 3, axis=0))
                for ex_, rg in enumerate([q.exterior, *q.interiors]):      # ex_ == 0: el borde de afuera (shapely arma un objeto nuevo cada vez: 'is' nunca da verdadero)
                    s = np.array(rg.segmentize(6.0).coords)
                    for A1, B1 in zip(s[:-1], s[1:]):
                        if AUTO.get('natural'):
                            mi = (A1 + B1) / 2; ha, hb = float(ht(*A1)), float(ht(*B1))
                            if np.linalg.norm(B1 - A1) > .05 and cell.contains(Point(mi)) and BV.distance(Point(mi)) > .3: EXTRA.setdefault((cx, cy), []).append(np.array([(*A1, ha - .2), (*B1, hb - .2), (*B1, hb + 1.4), (*A1, ha - .2), (*B1, hb + 1.4), (*A1, ha + 1.4)]))
                            continue
                        mi = (A1 + B1) / 2; ln = np.linalg.norm(B1 - A1)
                        if ln < .05 or not cell.contains(Point(mi)) or BV.distance(Point(mi)) < .3: continue
                        N1 = np.array([B1[1] - A1[1], A1[0] - B1[0]]) / ln * (-1 if rg.is_ccw else 1) * (-1 if ex_ else 1); pu = PU.contains(Point(mi - N1 * .5)); ha, hb = float(ht(*A1)), float(ht(*B1)); al = (.95 if pu else .30) if PUEBLO or VIEJA else 1.05
                        for off, n1, za, zb in ((0.0, N1, ha - (.75 if pu else dp + .5), hb - (.75 if pu else dp + .5)), (-.28, -N1, ha - .3, hb - .3)):
                            a3, b3 = A1 + N1 * off, B1 + N1 * off; q4 = np.array([(*a3, za), (*b3, zb), (*b3, hb + al), (*a3, ha + al)])
                            if ((q4[1] - q4[0])[:2] @ np.array([-n1[1], n1[0]])) < 0: q4 = q4[[1, 0, 3, 2]]
                            m.v.append(q4[[0, 1, 2, 0, 2, 3]]); m.c.append(np.full(6, 13)); m.n.append(np.tile([*n1, 0], (6, 1)))
                        a3, b3 = A1 - N1 * .28, B1 - N1 * .28; q4 = np.array([(*A1, ha + al), (*B1, hb + al), (*b3, hb + al), (*a3, ha + al)]); ar = np.cross(q4[1] - q4[0], q4[2] - q4[0])[2]; q4 = q4 if ar > 0 else q4[::-1]
                        m.v.append(q4[[0, 1, 2, 0, 2, 3]]); m.c.append(np.full(6, 13)); m.n.append(np.tile([0, 0, 1.], (6, 1)))
                        EXTRA.setdefault((cx, cy), []).append(np.array([(*A1, ha - .2), (*B1, hb - .2), (*B1, hb + 2.2), (*A1, ha - .2), (*B1, hb + 2.2), (*A1, ha + 2.2)]))
        for q in suelo.parts(AGUA.intersection(cell)) if AUTO is None else ():          # agua del canal, a pico entre muelles con parapeto
            ex = np.array(q.exterior.coords)[:-1]; hh = [np.array(h.coords)[:-1] for h in q.interiors]; ix = tri(ex, hh); a2 = np.vstack([ex] + hh)
            w3 = np.column_stack((a2, np.full(len(a2), Z.AGUA_Y)))[ix]; fl = np.cross(w3[:, 1] - w3[:, 0], w3[:, 2] - w3[:, 0])[:, 2] < 0; w3[fl] = w3[fl][:, ::-1]
            m.v.append(w3.reshape(-1, 3)); m.c.append(np.full(w3.shape[0] * 3, 12)); m.n.append(np.tile([0, 0, 1.], (w3.shape[0] * 3, 1)))
            for ex_, rg in enumerate([q.exterior, *q.interiors]):      # ex_ == 0: el borde de afuera (shapely arma un objeto nuevo cada vez: 'is' nunca da verdadero)
                s = np.array(rg.segmentize(6.0).coords)
                for A1, B1 in zip(s[:-1], s[1:]):
                    ln = np.linalg.norm(B1 - A1)
                    if ln < .05 or (cell.boundary.distance(Point((A1 + B1) / 2)) < .02): continue
                    N1 = np.array([B1[1] - A1[1], A1[0] - B1[0]]) / ln * (-1 if rg.is_ccw else 1) * (-1 if ex_ else 1)      # hacia el agua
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
GC.update(union.piso(ID, suelo, H, V))
print('suelo triangulos', gt)

# Lo edificado mas alla del borde: lo que da a la avenida que une los barrios va con fachada completa; el resto, al horizonte
inner = box(V[0] - 25, V[1] - 25, V[2] + 25, V[3] + 25)
FARB = [(np.asarray(f), h, z) for f, h, z in far] + [(np.asarray(b['foot'][0][0]), b['h'], b['h'] and min(r[:, 2].min() for r, _ in (b['wall'] or b['lod1'] or b['foot']))) for b in bld if not inner.contains(suelo.poly(*b['foot'][0]).centroid) and b['h']]
CERCA = union.cerca(ID, V, FARB, BASE, ht, face, glow, PAL)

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
    bajito = (k.reshape(-1, 3)[:, 0] == 6) & (np.abs(n.reshape(-1, 3, 3)[:, 0, 2]) < .5) & (np.ptp(v.reshape(-1, 3, 3)[:, :, 2], axis=1) < .9)      # los escaloncitos se ven pero no chocan: un auto no se traba
    keep = np.repeat(~np.isin(k.reshape(-1, 3)[:, 0], (7, 8, 29)) & ~bajito, 3); w = v[keep]
    solid.setdefault((cx, cy), []).append(np.column_stack((w[:, 0], w[:, 2], -w[:, 1])))
    if (cx, cy) in EXTRA: w = np.vstack(EXTRA[(cx, cy)]); solid[(cx, cy)].append(np.column_stack((w[:, 0], w[:, 2], -w[:, 1])))
nv = 0
for (layer, i, j), L in sorted(C.items()):
    base = np.cumsum([0] + [len(q['p']) for q in L[:-1]]); pos = np.vstack([q['p'] for q in L]).astype('<f4'); nv += len(pos)
    idx = np.concatenate([q['i'] + b for q, b in zip(L, base)]).astype('<i4')
    arr = [pos, np.vstack([q['n'] for q in L]).astype('<f4'), np.vstack([q['u'] for q in L]).astype('<f4'), np.vstack([q['c'] for q in L]).astype('<f4')]
    if layer == 'edif':
        arr += [np.vstack([q['v'] for q in L]).astype('<f4'), np.round(np.vstack([q['q'] for q in L]) * 255).astype('u1'), np.vstack([q['f'] for q in L]).astype('<f4')]
        T3 = pos[idx].reshape(-1, 3, 3); g = ht(T3[:, 0, 0], -T3[:, 0, 2]); lowy = T3[:, :, 1].min(1)
        q = T3[lowy < g + 14]; ci = np.clip(((q[:, :, 0].mean(1) - V[0]) // CH).astype(int), 0, ncx - 1); cj = np.clip(((-q[:, :, 2].mean(1) - V[1]) // CH).astype(int), 0, ncy - 1)
        for a in range(ncx):
            for b in range(ncy):
                m = (ci == a) & (cj == b)
                if m.any(): solid.setdefault((a, b), []).append(q[m].reshape(-1, 3)[:, :])
    put(f'{layer}_{i}_{j}', arr + [idx], dict(t=layer, v=len(pos), i=int(idx.size), **(dict(f=1) if layer == 'edif' else {})))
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


nf = 0; claro = unary_union([BOCA.buffer(14), union.corredor(ID).buffer(1)])
for i_, (f, h, z) in enumerate(FARB):
    if i_ in CERCA or h <= 7: continue
    mr = np.array(Polygon(f[:, :2]).minimum_rotated_rectangle.exterior.coords); u = mr[1] - mr[0]; w = np.linalg.norm(u); dd = np.linalg.norm(mr[2] - mr[1])
    if w < 3 or dd < 3 or claro.intersects(Polygon(f[:, :2]).buffer(0)): continue
    c = mr[:4].mean(0); fbox(c, u / w, w * .97, dd * .97, float(z) - BASE - 6, float(h) + 6, [0, 1, 3, 4, 2][rng.integers(5)]); nf += 1
# anillo de ciudad que sigue hasta el horizonte
CIU = 900 if AUTO is None else (0 if PUEBLO or VIEJA else 420)
for k in range(CIU):
    a, r = rng.uniform(0, 6.283), 1050 + 2300 * rng.random() ** 1.3; c = np.array([math.cos(a), math.sin(a)]) * r; th = rng.uniform(0, 3.14); clump = 1 + 2.2 * max(0, math.sin(a * 3 + 1)) ** 6
    fbox(c, np.array([math.cos(th), math.sin(th)]), rng.uniform(18, 46), rng.uniform(18, 46), -30, 34 + rng.exponential(22) * clump + (110 * rng.random() if rng.random() < .05 * clump else 0), [0, 1, 3, 4][rng.integers(4)])
# Por gajos (lo que queda a la espalda no se dibuja) y sin las paredes que miran para el otro lado: desde el barrio nadie las ve
L_ = [q[2] for q in union.bandas(ID)]; nb, na = V[1] - 105 * (-1 in L_), V[3] + 105 * (1 in L_); rim = np.array([(V[0], -nb), (V[2], -nb), (V[2], -na), (V[0], -na)], float); SEC = {}
for k in range(len(FP)):
    m = FP[k].mean(0); n = FN[k][0]
    if n[1] < .5 and ((rim - m[[0, 2]]) @ n[[0, 2]]).max() <= 0: continue
    SEC.setdefault(f'lejos{union.ajeno(ID, m[0], -m[2])}_{int((math.atan2(m[2], m[0]) / (2 * math.pi) % 1) * 12)}', []).append(k)
nt = 0
for g, L in sorted(SEC.items()):
    c4 = lambda Q, t='<f4': np.vstack([Q[k] for k in L]).astype(t); m = len(L)
    idx = (np.tile([0, 2, 1, 0, 3, 2], m) + np.repeat(np.arange(m) * 4, 6)).astype('<i4'); nt += 2 * m
    put(g, [c4(FP), c4(FN), c4(FU), c4(FC), c4(FV), np.round(np.vstack([FQ[k] for k in L]) * 255).astype('u1'), idx], dict(t='edif', v=4 * m, i=int(idx.size)))
print('horizonte', nf, 'edificios', nt, 'triangulos')
gp, gi = [], {}
if AUTO is not None:
    pass  # las montanas de alrededor las dibuja el pais (tools/pais); antes: horizonte.armar(W, V, ht, put, float(AUTO.get('nieve', 0)), PUEBLO)
st = 60.; xs = np.arange(-3600, 3601, st); big = box(V[0] + .5, V[1] + .5, V[2] - .5, V[3] - .5)
xs = np.unique(np.concatenate((np.array([-4000, -2600, -1700, -1100, -800, -620]), np.linspace(V[0], V[2], 9), np.array([560, 760, 1100, 1700, 2600, 4000])))); ys = np.unique(np.concatenate((np.array([-4000, -2600, -1700, -1100, -800, -600]), np.linspace(V[1], V[3], 9), np.array([V[1] - 105, V[3] + 105] + [600, 780, 1100, 1700, 2600, 4000]))))
XX, YY = np.meshgrid(xs, ys); ZZ = ht(XX, YY); r = np.maximum(np.maximum(V[0] - XX, XX - V[2]), np.maximum(V[1] - YY, YY - V[3])); ZZ = ZZ * np.exp(-np.maximum(r, 0) / 900) - .12 - np.clip(r, 0, 60) * .02
gp = np.column_stack((XX.ravel(), ZZ.ravel(), -YY.ravel())).astype('<f4'); nx = len(xs); gx_ = []
for j in range(len(ys) - 1):
    for i in range(nx - 1):
        if big.contains(Point((xs[i] + xs[i + 1]) / 2, (ys[j] + ys[j + 1]) / 2)): continue
        q_ = box(xs[i], ys[j], xs[i + 1], ys[j + 1]); lado = union.campo(ID, V, (xs[i] + xs[i + 1]) / 2, (ys[j] + ys[j + 1]) / 2)
        if lado is None: continue
        if BOCA.intersects(q_):
            for q in suelo.parts(q_.difference(BOCA)):
                ex = np.array(q.exterior.coords)[:-1]; ix = tri(ex, [np.array(h.coords)[:-1] for h in q.interiors]); a2 = np.vstack([ex] + [np.array(h.coords)[:-1] for h in q.interiors])
                u, v = (a2[:, 0] - xs[i]) / (xs[i + 1] - xs[i]), (a2[:, 1] - ys[j]) / (ys[j + 1] - ys[j]); z = ZZ[j, i] * (1 - u) * (1 - v) + ZZ[j, i + 1] * u * (1 - v) + ZZ[j + 1, i] * (1 - u) * v + ZZ[j + 1, i + 1] * u * v
                w3 = np.column_stack((a2, z)); a = w3[ix]; fl = np.cross(a[:, 1] - a[:, 0], a[:, 2] - a[:, 0])[:, 2] < 0; ix = np.where(fl[:, None], ix[:, ::-1], ix); k0 = len(gp) + sum(len(e) for e in gx_)
                gx_.append(np.column_stack((w3[:, 0], w3[:, 2], -w3[:, 1]))); gi.setdefault(lado, []).extend([(k0 + t[0], k0 + t[2], k0 + t[1]) for t in ix])
            continue
        a = j * nx + i; gi.setdefault(lado, []).extend([(a, a + nx + 1, a + 1), (a, a + nx, a + nx + 1)])
gp = np.vstack([gp] + gx_).astype('<f4')
for lado, t_ in gi.items() if AUTO is None else (): put('campo' + lado, [gp, np.tile(np.array([0, 1, 0], '<f4'), (len(gp), 1)), np.full(len(gp), 11, '<f4'), np.array(t_, '<i4')], dict(t='suelo', v=len(gp), i=len(t_) * 3))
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
gx, gy = np.meshgrid(X0 + np.arange(N) + .5, Y1 - np.arange(N) - .5); ALTO = getattr(Z, 'alto', [-24., 64.]); al = np.clip((ht(gx, gy) - ALTO[0]) / ALTO[1], 0, 1)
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
     rails=rails, agua=[[R((x, -y), 1) for x, y in q.exterior.simplify(.6 if AUTO else .3).coords] for q in suelo.parts(AGUA)], relief=dict(x=V[0], n=V[1], g=suelo.G, nx=H.shape[1], ny=H.shape[0], h=[round(float(q), 2) for q in H.ravel()]), alto=ALTO, play=list(Z.JUEGO), cells=[ncx, ncy, V[0], V[1], CH]), open(f'{OUT}/plano.json', 'w'), separators=(',', ':'))
print('plano.json KB', os.path.getsize(f'{OUT}/plano.json') // 1024)
