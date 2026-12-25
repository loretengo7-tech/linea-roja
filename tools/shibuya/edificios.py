"""Etapa 5. Edificios de PLATEAU -> mallas por celda, con la vidriera de cada local recortada en el frente que le toca.
Tambien elige los terrenos de las casas y las torres con departamentos, y arma el suelo definitivo.
Uso: python3 -I edificios.py <trabajo>   (lee datos.pkl y calle.pkl, escribe edif.pkl)"""
import math, os, pickle, sys
import numpy as np, shapely, mapbox_earcut
from shapely.geometry import LineString, MultiPolygon, Point, Polygon, box
from shapely.ops import polygonize, unary_union
from scipy.spatial import cKDTree
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import suelo
from zona import Z, catalogo
W = sys.argv[1]
V, BASE, CH = suelo.V, suelo.BASE, suelo.CH
P = Z.P
bld, road, bridge, far = pickle.load(open(f'{W}/datos.pkl', 'rb'))
d = pickle.load(open(f'{W}/calle.pkl', 'rb'))
H = d['H']; ht = lambda x, y: suelo.height(H, x, y)
rng = np.random.default_rng(11)
A = np.array(Z.FOCO[0], float); pedN = d['pedN']; pt = cKDTree(pedN)
asphalt, walk, alley, island = d['asphalt'], d['walk'], d['alley'], d['island']
for g in (asphalt, walk, alley, island): shapely.prepare(g)
big = box(V[0] - 25, V[1] - 25, V[2] + 25, V[3] + 25)


class B: pass


sys.modules["__main__"].B = B


def newell(r):
    q = np.roll(r, -1, 0)
    n = np.array([((r[:, 1] - q[:, 1]) * (r[:, 2] + q[:, 2])).sum(), ((r[:, 2] - q[:, 2]) * (r[:, 0] + q[:, 0])).sum(), ((r[:, 0] - q[:, 0]) * (r[:, 1] + q[:, 1])).sum()])
    l = np.linalg.norm(n); return n / l if l > 1e-9 else None


ring = lambda r: r[:-1] if len(r) > 1 and np.allclose(r[0], r[-1]) else r
all_b, fuera = [], set()
for i, x in enumerate(bld):
    f = suelo.poly(*x['foot'][0])
    if any(Point(q).within(f) for q in Z.QUITAR): fuera.add(i); continue          # se modela aparte; el suelo se rellena
    if f.is_empty or not big.contains(f.centroid) or f.area < 6: continue
    o = B(); o.est = x.get('est'); o.i = i; o.f = f; o.use = x['use'] or '000'; o.c = np.array(f.centroid.coords[0]); o.area = f.area
    raw = x['wall'] + x['roof'] + (x['under'] if x.get('est') is not None else []) if x['wall'] else x['lod1']      # la cara de abajo del alero: sin ella el techo desaparece visto desde la vereda
    faces = []; vol = 0.0
    c0 = np.array([*o.c, 20.0])
    for r, hs in raw:
        r = ring(np.asarray(r, float)); n = newell(r) if len(r) > 2 else None
        if n is None: continue
        vol += (r.mean(0) - c0) @ n * 0.5 * np.linalg.norm(np.cross(r[1:-1] - r[0], r[2:] - r[0]).sum(0))
        faces.append([r, [ring(np.asarray(h, float)) for h in hs if len(h) > 2], n])
    s = 1 if vol >= 0 else -1
    o.faces = [(r, h, n * s) for r, h, n in faces]
    if not o.faces: continue
    ex = np.array(f.exterior.coords if f.geom_type == 'Polygon' else max(f.geoms, key=lambda q: q.area).exterior.coords)
    g = ht(ex[:, 0], ex[:, 1]); o.g0, o.g1 = float(g.min()), float(g.max())
    o.z0 = min(r[:, 2].min() for r, _, _ in o.faces) - BASE; o.top = max(r[:, 2].max() for r, _, _ in o.faces) - BASE
    o.h = o.top - o.g0
    all_b.append(o)
if hasattr(Z, 'AUTO'):      # una casa pisada por una calle con autos sale; si es un edificio, la calle pasa por abajo (malla.py)
    cor = unary_union([LineString(e['p']).buffer(max(1.5, e['w'] / 2 - 1.2), cap_style='flat') for e in d['edges']]); n_ = len(all_b)
    sac = {o.i for o in all_b if o.h < 15 and o.f.intersects(cor) and o.f.intersection(cor).area > 3}; fuera |= sac; all_b = [o for o in all_b if o.i not in sac]; print('pisadas por la calle', n_ - len(all_b))
print('edificios', len(all_b))
tree = shapely.STRtree([o.f for o in all_b])

# ------------------------------------------------ terrenos para las casas
main_walk = unary_union([walk, alley, asphalt]).buffer(0.2); shapely.prepare(main_walk)
HOUSE = [(nm, w, dd, tuple(c)) for nm, w, dd, *c in Z.CASAS]
gone, lotsH = set(fuera), []
taken = []; MOJADO = pickle.load(open(f'{W}/plano.pkl', 'rb')).get('rio', Polygon()).buffer(1.5) if hasattr(Z, 'AUTO') and os.path.exists(f'{W}/plano.pkl') else Polygon()
for nm, w, dd, c in HOUSE:
    best = None
    for o in sorted(all_b, key=lambda o: np.hypot(*(o.c - c)))[:260]:
        if o.i in gone or o.h > 15 or o.area > 330 or not box(*P).buffer(-12).contains(o.f): continue
        ex = np.array(o.f.minimum_rotated_rectangle.exterior.coords)
        for k in range(4):
            a, b = ex[k], ex[k + 1]; L = np.linalg.norm(b - a)
            if L < 4: continue
            u = (b - a) / L; m = (a + b) / 2; nn = np.array([u[1], -u[0]])
            if o.f.contains(Point(m + nn * 0.6)): nn = -nn
            s = 0.3
            while s < 3.4 and not main_walk.contains(Point(m + nn * s)): s += 0.3
            if s >= 3.4: continue
            fr = m + nn * (s - 0.35)
            for sh in (0, -3, 3):
                q = fr + u * sh; R = Polygon([q - u * w / 2, q + u * w / 2, q + u * w / 2 - nn * dd, q - u * w / 2 - nn * dd])
                if R.intersection(main_walk).area > 1.0 or any(R.intersects(t) for t in taken): continue
                hit = [all_b[j] for j in tree.query(R.buffer(-0.3), 'intersects')]
                if any(h.h > 15 or h.area > 340 for h in hit) or len(hit) > 5: continue
                cx = np.array(R.exterior.coords); gg = ht(cx[:, 0], cx[:, 1])
                e0 = ht(*(q + nn * 0.6)); sl = np.ptp(gg)
                if sl > 1.5 or abs(ht(*(q - u * w / 2 + nn * .5)) - ht(*(q + u * w / 2 + nn * .5))) > 0.7: continue
                sc = np.hypot(*(q - c)) + len(hit) * 14 + sl * 25
                if best is None or sc < best[0]: best = (sc, nm, R, q, nn, u, float(e0), float(gg.max()), hit, w, dd)
    if best is None and nm == 'terreno' and hasattr(Z, 'AUTO'):      # baldio sobre la calle, sin tirar nada
        for e in d['edges']:
            l_ = LineString(e['p'])
            for s in np.arange(8, l_.length - 8, 4.0):
                p0, p1 = (np.array(l_.interpolate(s + k).coords[0]) for k in (-2, 2)); u = (p1 - p0) / max(np.linalg.norm(p1 - p0), 1e-6)
                for sg in (1, -1):
                    nn = np.array([-u[1], u[0]]) * sg; q = (p0 + p1) / 2; k = 0.0
                    if max(abs(q[0]) / 400, abs(q[1]) / 340) > 1: continue
                    while k < 12 and main_walk.contains(Point(q - nn * k)): k += .3
                    q = q - nn * (k + .1); R = Polygon([q - u * w / 2, q + u * w / 2, q + u * w / 2 - nn * dd, q - u * w / 2 - nn * dd])
                    if k >= 12 or R.intersection(main_walk).area > 1.5 or any(R.intersects(t) for t in taken) or len(tree.query(R.buffer(1), 'intersects')) or MOJADO.intersects(R): continue
                    cx = np.array(R.exterior.coords); gg = ht(cx[:, 0], cx[:, 1]); e0 = ht(*(q + nn * .6)); sl = np.ptp(gg)
                    if sl > 1.8 or abs(ht(*(q - u * w / 2 + nn * .5)) - ht(*(q + u * w / 2 + nn * .5))) > .8: continue
                    sc = np.hypot(*(q - c)) + sl * 25
                    if best is None or sc < best[0]: best = (sc, nm, R, q, nn, u, float(e0), float(gg.max()), [], w, dd)
    if best is None: print('sin lugar', nm, c); continue
    _, nm, R, q, nn, u, e0, gmax, hit, w, dd = best
    taken.append(R.buffer(0.6)); gone |= {h.i for h in hit}
    y = max(e0 + 0.05, gmax - 0.5) if gmax - e0 < 1.0 else e0 + 0.35
    out = q + nn * 1.3
    lotsH.append(dict(kind=nm, w=w, d=dd, x=float(q[0]), n=float(q[1]), nx=float(nn[0]), nn=float(nn[1]), y=float(y), street=float(e0), out=[float(out[0]), float(out[1])], poly=R))
print('terrenos', [(l['kind'], round(l['x']), round(l['n']), round(l['y'], 1)) for l in lotsH], 'demolidos', len(gone))
all_b = [o for o in all_b if o.i not in gone]
foot = unary_union([o.f for o in all_b]); shapely.prepare(foot)
tree = shapely.STRtree([o.f for o in all_b])
fB = foot.buffer(-0.05); shapely.prepare(fB)

# ------------------------------------------------ frentes candidatos
fronts = []
for bi, o in enumerate(all_b):
    if not box(*P).buffer(-3).contains(Point(o.c)) and not box(*P).intersects(o.f): continue
    shapely.prepare(o.f)
    for wi, (r, hs, n) in enumerate(o.faces):
        if abs(n[2]) > 0.05 or hs: continue
        z = r[:, 2] - BASE
        if z.min() > o.g1 + 0.6 or np.ptp(z) < 4.2: continue
        t = np.array([-n[1], n[0]]); t /= np.linalg.norm(t); uu = r[:, :2] @ t
        lo = r[z < z.min() + 0.4]; ul = lo[:, :2] @ t; L = np.ptp(ul)
        if L < 4.8: continue
        a = lo[ul.argmin()][:2]; fronts.append((bi, wi, a, t, n[:2] / np.linalg.norm(n[:2]), L, float(ul.min())))
print('frentes', len(fronts))
Fm = np.array([f[2] + f[3] * f[5] / 2 for f in fronts])
clear = unary_union([walk, alley, d['tact'], d['lots']]).buffer(0.1); shapely.prepare(clear)
busyroad = asphalt.difference(alley).buffer(-0.4); shapely.prepare(busyroad)
slots, used = [], {}
PASO, CAIDA = (45, 0.9) if os.environ.get('ZONA') == 'shirakawa' else (5.5, 0.5)      # en la aldea las casas estan entre los arrozales, lejos del camino


def try_slot(f, s, w, dd, paso=None):
    bi, wi, a, t, n, L, u0 = f; o = all_b[bi]
    c = a + t * s; R = Polygon([c - t * w / 2 - n * .08, c + t * w / 2 - n * .08, c + t * w / 2 - n * dd, c - t * w / 2 - n * dd])
    if not o.f.buffer(0.12).covers(R): return None
    if any(R.intersects(q) for q in used.get(bi, [])): return None
    e = np.array([c + t * k * w / 2 + n * 0.9 for k in (-.9, -.45, 0, .45, .9)])
    if not shapely.contains_xy(clear, e[:, 0], e[:, 1]).all(): return None
    e2 = c + n * 1.9
    if busyroad.contains(Point(e2)) or foot.contains(Point(e2)): return None
    g = ht(e[:, 0], e[:, 1])
    if np.ptp(g) > CAIDA: return None
    q = pt.query(e2)[0]
    if q > (paso or PASO): return None
    k = 0.14 if walk.contains(Point(c + n * 0.9)) else 0.04
    y = float(max(g[1:4]) + k)
    wall = o.faces[wi][0]; z = wall[:, 2] - BASE
    if z.max() < y + 4.6 or z.min() > y + 0.6: return None
    return dict(b=bi, wi=wi, x=float(c[0]), n=float(c[1]), nx=float(n[0]), nn=float(n[1]), w=w, d=dd, y=y, u=float(u0 + s), out=(c + n * 1.7).tolist(), R=R)


def find(x, n, w, dd, reach=70, hh=0.0, justo=False):
    best = None
    D = np.hypot(Fm[:, 0] - x, Fm[:, 1] - n)
    for i in np.argsort(D):
        if D[i] > reach + 30 or (best and D[i] - fronts[i][5] / 2 > best[0]): break
        f = fronts[i]
        if all_b[f[0]].h < hh: continue
        for kw, kd in ((1, 1),) if justo else ((1, 1), (.9, .9), (.82, .8), (.72, .7)):
            ww, d2 = max(w * kw, 4.2), max(dd * kd, 5.5)
            if f[5] < ww + .3: continue
            hit = False
            for s in np.arange(ww / 2 + .15, f[5] - ww / 2 - .14, 0.6):
                c = f[2] + f[3] * s; sc = math.hypot(c[0] - x, c[1] - n) + (1 - kw) * 70
                if best and sc >= best[0]: continue
                q = try_slot(f, s, round(ww, 2), round(d2, 2), 90 if justo else None)      # el patio de la escuela da a la calle aunque ahi no haya vereda
                if q: best = (sc, q); hit = True
            if hit: break
    return best


order = sorted(catalogo.V, key=lambda v: (0 if v['tema'] in getattr(catalogo, 'PRIMERO', ()) else 1, -v['w'] * v['d']))
if PASO > 9:      # pocas casas: primero lo que un pueblo necesita
    q = 'ryokan sento konbini recuerdos soba kissa mangacafe koban sake te wagashi taiyaki barra inmobiliaria manga farmacia flores izakaya sushi gacha manos dagashi'.split(); vistos = set()
    rango = lambda v: (v['tema'] in vistos, q.index(v['tema']) if v['tema'] in q else 99)
    L = []
    for v in sorted(order, key=lambda v: q.index(v['tema']) if v['tema'] in q else 99): L.append((rango(v), len(L), v)); vistos.add(v['tema'])
    order = [v for _, _, v in sorted(L, key=lambda l: l[:2])]
order.sort(key=lambda v: v['tema'] != 'escuela')      # la escuela va en su edificio, antes de que otro local lo ocupe
for v in order:
    r = (find(v['x'], v['n'], v['w'], v['d'], 900, justo=True) if v['tema'] == 'escuela' else None) or find(v['x'], v['n'], v['w'], v['d'])
    if r is None: r = find(v['x'], v['n'], v['w'] * .8, v['d'] * .8, 160 if PASO < 9 else 900)
    if r is None: print('SIN FRENTE', v['nombre']); continue
    q = r[1]; used.setdefault(q['b'], []).append(q['R'].buffer(0.25)); q.update(v={k: z for k, z in v.items() if k not in ('x', 'n', 'w', 'd')}, lejos=round(r[0], 1)); slots.append(q)
print('locales', len(slots), 'corrimiento medio', np.mean([s['lejos'] for s in slots]).round(1), 'peor', sorted([(s['lejos'], s['v']['nombre']) for s in slots])[-6:])


# ------------------------------------------------ torres con departamentos
def section(o, y):
    """Planta del edificio a la altura y."""
    L = []
    for r, hs, n in o.faces:
        z = r[:, 2] - BASE - y
        if abs(n[2]) > .3 or z.min() > 0 or z.max() < 0: continue
        q = np.roll(r, -1, 0); zq = np.roll(z, -1); k = np.nonzero((z > 0) != (zq > 0))[0]
        p = r[k, :2] + (q[k, :2] - r[k, :2]) * (z[k] / (z[k] - zq[k]))[:, None]
        t = np.array([-n[1], n[0]]); p = p[np.argsort(p @ t)]
        L += [LineString([p[j], p[j + 1]]) for j in range(0, len(p) - 1, 2) if np.linalg.norm(p[j] - p[j + 1]) > .01]
    g = [q for q in polygonize(unary_union([shapely.set_precision(l, .02) for l in L])) if q.area > 20]
    return max(g, key=lambda q: q.area) if g else None


def face_at(o, y, w, dd, tall, toward=None):
    """Mejor pared recta para apoyar una vivienda de w x dd con el piso a la altura y."""
    s0, s1 = section(o, y + .4), section(o, y + tall - .3)
    if s0 is None or s1 is None: return None
    S = s0.intersection(s1).buffer(.06); best = None
    S = max(S.geoms, key=lambda q: q.area) if S.geom_type == 'MultiPolygon' else S
    if S.is_empty: return None
    c = np.array(S.simplify(.15).exterior.coords)
    if not S.exterior.is_ccw: c = c[::-1]
    for a, b in zip(c[:-1], c[1:]):
        L = np.linalg.norm(b - a)
        if L < w + .4: continue
        u = (b - a) / L; n = np.array([u[1], -u[0]])
        for s in np.linspace(w / 2 + .2, L - w / 2 - .2, max(2, int((L - w) / 2) + 1)):
            q = a + u * s; R = Polygon([q - u * w / 2 - n * .1, q + u * w / 2 - n * .1, q + u * w / 2 - n * dd, q - u * w / 2 - n * dd])
            if not S.covers(R): continue
            # vista: cuanto hay libre delante
            free = 0
            for k in (-.35, 0, .35):
                ray = LineString([q + n * 1 + u * k * w, q + n * 140 + u * k * w])
                hit = [all_b[j] for j in tree.query(ray, 'intersects')]
                free += min([140] + [ray.project(Point(ray.intersection(h.f).centroid)) for h in hit if h is not o and h.top > y + 2])
            sc = free / 420 + (float(n @ (A - q)) / max(np.linalg.norm(A - q), 1) * .35)
            if best is None or sc > best[0]: best = (sc, q - n * .0, n, S)
    return best


T = {'studio': (7, 8.4, 3.4), 'capsule': (6, 7.4, 3.4), 'flat': (9, 9.4, 3.4), 'family': (12, 9.4, 3.4), 'loft': (10, 9.4, 6.8), 'modern': (13, 9.4, 3.4), 'duplex': (14, 10.4, 6.8), 'penthouse': (17, 10, 3.6), 'tatami': (9, 9.4, 3.4), 'otaku': (8, 8.4, 3.4), 'cielo': (15, 11.4, 6.8), 'galeria': (12, 9.4, 3.4)}
TOWERS = Z.TORRES
homes, tw = [], []
seenb = set()
for name, x, n in TOWERS:
    cand = sorted([o for o in all_b if o.i not in seenb and o.h > (26 if len(tw) >= Z.TORRES_ALTAS else 60) and np.hypot(*(o.c - (x, n))) < (95 if len(tw) >= Z.TORRES_ALTAS else 60)], key=lambda o: np.hypot(*(o.c - (x, n))) - o.h * .15)
    ok = None
    for o in cand[:14]:
        lob = None
        ex = o.f.exterior if o.f.geom_type == 'Polygon' else o.f.convex_hull.exterior
        for s in np.arange(0, ex.length, max(8, ex.length / 12)):
            p = ex.interpolate(s); r = find(p.x, p.y, 6, 7, 6, o.h - 1)
            if r and all_b[r[1]['b']] is o: lob = r[1]; break
        if lob is None and o.h > 150:      # rodeada de darsenas: se entra por la galeria de al lado
            r = find(*o.c, 6, 7, 110, 8); lob = r[1] if r else None
        if lob is None: continue
        lvl = []
        base = lob['y'] + 5.2; nf = int((o.top - base - 4.2) / 3.4)
        fl = [2, max(3, nf // 3), max(4, nf // 2), max(5, nf * 3 // 4), nf - 1]
        for k in sorted(set(q for q in fl if 1 < q < nf)):
            y = base + 3.4 * (k - 1); lvl.append((k, y))
        lvl.append((-1, None))
        # Ultimo piso: la vivienda mas alta que entra, con preferencia por las grandes
        top = None
        for tp, bonus in (('cielo', 9), ('penthouse', 8), ('duplex', 7), ('galeria', 5), ('modern', 5), ('loft', 4), ('family', 3), ('flat', 0)):
            w, dd, tall = T[tp]
            for back in (.7, 1.5, 2.6, 4, 6, 9, 13, 18, 25):
                yy = base + 3.4 * math.floor((o.top - tall - back - base) / 3.4)
                if yy < base + 3.4: break
                r = face_at(o, yy, w, dd, tall)
                if r:
                    if top is None or yy + bonus > top[0]: top = (yy + bonus, tp, yy, r)
                    break
        if top is None: continue
        mk = lambda tp, yy, r, u: dict(tipo=tp, piso=int(round((yy - base) / 3.4)) + 1, ultimo=u, x=float(r[1][0]), n=float(r[1][1]), nx=float(r[2][0]), nn=float(r[2][1]), y=float(yy))
        got = []; roof = base
        pref = [['tatami', 'flat', 'studio', 'capsule'], ['otaku', 'studio', 'capsule'], ['modern', 'family', 'flat'], ['loft', 'duplex', 'flat'], ['family', 'tatami', 'flat', 'studio'], ['galeria', 'modern', 'flat']]
        for li, (k, y) in enumerate(lvl[:-1]):
            if y < roof or y + 3.3 > top[2]: continue
            for tp in pref[(li + len(tw)) % 6]:
                w, dd, tall = T[tp]
                if y + tall > top[2] + .1: continue
                r = face_at(o, y, w, dd, tall)
                if r: got.append(mk(tp, y, r, False)); roof = y + tall; break
        got.append(mk(top[1], top[2], top[3], True))
        if len(got) >= 2: ok = (o, lob, got); break
    if ok is None: print('sin torre', name); continue
    o, lob, got = ok; seenb.add(o.i)
    used.setdefault(lob['b'], []).append(lob['R'].buffer(.25))
    lob.update(v=dict(tipo='lobby', tema='lobby', nombre=name, jp='', color='ffb060'), lejos=0); slots.append(lob)
    tw.append(name); homes.append(dict(torre=name, slot=len(slots) - 1, h=o.h, pisos=got)); print(name, 'alto', round(o.h), [(g['tipo'], g['piso'], 'ULTIMO' if g['ultimo'] else '') for g in got])
pickle.dump(dict(all_b=all_b, slots=slots, homes=homes, lotsH=lotsH, gone=gone), open(f'{W}/edif.pkl', 'wb'))
