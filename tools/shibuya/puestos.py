"""Etapa 7. Puestos callejeros (yatai), expendedoras y objetos sueltos en las veredas anchas -> los suma a plano.json.
Quita de la red peatonal los pasos que quedarian debajo. Uso: python3 -I puestos.py <trabajo> <plano.json>"""
import sys, os, pickle, json, math
import numpy as np, shapely
from shapely.geometry import Point, Polygon, LineString, box
from shapely.ops import unary_union
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from zona import Z, ID
W, OUT = sys.argv[1:3]
d = pickle.load(open(f'{W}/calle.pkl', 'rb')); d['props'].update({k: v for k, v in pickle.load(open(f'{W}/arboles.pkl', 'rb')).items() if k in ('arbol', 'lamp', 'pino', 'bambu')} if os.path.exists(f'{W}/arboles.pkl') else {}); J = json.load(open(OUT))
rng = np.random.default_rng(23)
X0, Y0, X1, Y1 = Z.P[0] + 15, Z.P[1] + 20, Z.P[2] - 15, Z.P[3] - 15
walk, asphalt, foot = d['walk'], d['asphalt'], d['foot']
free = unary_union([walk, d['alley']]).buffer(.05).difference(foot.buffer(.25)).difference(d['island'].buffer(.3))
road = asphalt.difference(d['alley'])
main = unary_union([LineString([(q[0], -q[1]) for q in e['p']]).buffer(e['w'] / 2 + .2) for e in J['edges'] if e['main']])
free = free.difference(main)
doors = unary_union([Polygon([(v['x'] + v['oz'] * s * (v['w'] / 2 + .3) + v['ox'] * o, -(v['z'] - v['ox'] * s * (v['w'] / 2 + .3) + v['oz'] * o)) for s, o in ((-1, -.2), (1, -.2), (1, 3.2), (-1, 3.2))]) for v in J['venues']] +
                    [Point(h['out'][0], -h['out'][1]).buffer(3.5) for h in J['houses']])
curb = unary_union([Point(c[i], -c[i + 1]).buffer(4.5) for c in J['cross'] for i in (0, 2)])
if hasattr(Z, 'AUTO'):      # ni en la plataforma ni en la escalera de un templo
    import hitos
    doors = unary_union([doors, hitos.despeja(ID).buffer(2.5)] + [Point(h[1], -h[2]).buffer(4.0) for h in hitos.H.get(ID, []) if h[6] == '' and not h[5]])
free = free.difference(doors).difference(curb)
wall = unary_union([walk, d['alley']]).buffer(.05).difference(foot.buffer(.12)).difference(doors).difference(main)      # contra las paredes
used = []
[shapely.prepare(g) for g in (free, wall, foot)]


def rect(x, y, a, w, dd):
    """a = rumbo del frente (dato: x este, y norte)."""
    f = np.array([math.cos(a), math.sin(a)]); r = np.array([-f[1], f[0]]); c = np.array([x, y])
    return Polygon([c + f * dd / 2 + r * w / 2, c - f * dd / 2 + r * w / 2, c - f * dd / 2 - r * w / 2, c + f * dd / 2 - r * w / 2])


def fits(g, gap=.35):
    b = g.buffer(gap); return not any(b.intersects(u) for u in used) and free.contains(b)


ground = foot.boundary
_seg = np.array([LineString([p, q]) for g in getattr(ground, 'geoms', [ground]) for p, q in zip(list(g.coords)[:-1], list(g.coords)[1:]) if p != q]); _tree = shapely.STRtree(_seg)
def face(x, y):
    """Da la espalda al edificio mas cercano."""
    p = Point(x, y); l = _seg[_tree.nearest(p)]; q = l.interpolate(l.project(p)); return math.atan2(y - q.y, x - q.x), p.distance(q)


# Red peatonal: nada puede partirla. Un objeto se acepta solo si lo que queda separado son, como mucho, 3 nodos sueltos
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
P = np.array(d['pedN']); E = np.array([(int(i), int(j)) for i, j, _ in d['pedE']]); EL = np.array([LineString([P[i], P[j]]) for i, j in E]); ET = shapely.STRtree(EL); on = np.ones(len(E), bool)
def comps(m): return connected_components(coo_matrix((np.ones(m.sum()), (E[m, 0], E[m, 1])), shape=(len(P), len(P))), directed=False)[1]
lab = comps(on)
def place(g):
    """Ocupa el lugar y apaga los tramos que pasan por debajo; False si cortaria el paso."""
    global lab
    hit = ET.query(g.buffer(.3), 'intersects'); hit = hit[on[hit]]
    if len(hit):
        m = on.copy(); m[hit] = False; l = comps(m)
        for c in np.unique(lab[E[hit, 0]]):
            n = np.bincount(l[lab == c])
            if n.sum() - n.max() > 3: return False
        on[:] = m; lab = l
    used.append(g); return True


yatai, vend, extra = [], [], []
# Lugares preferidos: la plaza de la estacion, la salida oeste, Center-gai, Miyashita, Dogenzaka arriba, Koen-dori
spots = Z.PUESTOS
for sx, sy, r, n in spots:
    got = 0
    for t in range(900):
        if got >= n: break
        x, y = np.array([sx, sy]) + rng.normal(0, r / 2, 2)
        if not (X0 < x < X1 and Y0 < y < Y1): continue
        a, dist = face(x, y)
        if dist > 14: a = rng.uniform(0, 2 * math.pi)
        g = rect(x + math.cos(a) * .7, y + math.sin(a) * .7, a, 3.3, 4.4)          # el puesto y la gente sentada adelante
        if not fits(g, .2) or not place(g): continue
        yatai.append([round(x, 2), round(-y, 2), round(-a, 3), len(yatai) % 3]); got += 1
# Expendedoras: pegadas a las paredes, de a una a tres
L = [g for g in getattr(ground, 'geoms', [ground])]
segs = []
for g in L:
    c = np.array(g.coords)
    for p, q in zip(c[:-1], c[1:]):
        if np.linalg.norm(q - p) > 3.2: segs.append((p, q))
rng.shuffle(segs)
# Primero las de verdad: donde las marca OpenStreetMap, arrimadas a la pared que tienen al lado
OSM = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'osm', ID + '.json')))['cosas']
LS = [LineString(q) for q in segs]; LT = shapely.STRtree(LS); reales = 0
def en_pared(x, y, k, w, dd, tope=7.0):
    """(centro, rumbo) de algo de ancho w pegado a la pared mas cercana a ese punto, corriendolo a los lados si no entra."""
    for j in sorted(LT.query(Point(x, y).buffer(tope)), key=lambda j: LS[j].distance(Point(x, y)))[:4]:
        p, q = segs[j]; L = np.linalg.norm(q - p); t = (q - p) / L; nr = np.array([-t[1], t[0]]); u0 = float(np.clip((np.array([x, y]) - p) @ t, w * k / 2, max(w * k / 2, L - w * k / 2)))
        for du in (0, .8, -.8, 1.7, -1.7, 2.8, -2.8, 4.2, -4.2):
            u = u0 + du
            if not w * k / 2 <= u <= L - w * k / 2 + .01: continue
            m = p + t * u; n2 = -nr if foot.contains(Point(*(m + nr * .5))) else nr; a = math.atan2(n2[1], n2[0]); g = rect(*(m + n2 * (dd / 2 + .32)), a, k * w, dd)
            if any(g.buffer(.25).intersects(v) for v in used) or not wall.contains(g) or not place(g): continue
            return m + n2 * (dd / 2 + .32), a
    return None
grupos = []
for x, y in OSM.get('maquina', []):
    g = next((g for g in grupos if math.dist(g[0], (x, y)) < 4.5), None)
    if g: g[1] += 1
    else: grupos.append([(x, y), 1])
for (x, y), k in grupos:
    if not (X0 - 8 < x < X1 + 8 and Y0 - 8 < y < Y1 + 8): continue
    for k in (min(k, 4), 1):
        e = en_pared(x, y, k, 1.12, .8)
        if e: break
    if not e: continue
    c, a = e; r = np.array([-math.sin(a), math.cos(a)]); reales += k
    for i in range(k): m = c + r * (i - (k - 1) / 2) * 1.12; vend.append([round(float(m[0]), 2), round(float(-m[1]), 2), round(-a, 3), int(rng.integers(3))])
for k, w, dd in (('buzon', .7, .7), ('reciclaje', 1.2, .8)):
    for x, y in OSM.get(k, []):
        if not (X0 < x < X1 and Y0 < y < Y1): continue
        e = en_pared(x, y, 1, w, dd, 10.0)
        if e: extra.append(['jp_' + k, round(float(e[0][0]), 2), round(float(-e[0][1]), 2), round(-e[1], 3)])
print('con lugar real: expendedoras', reales, 'buzones y reciclaje', len(extra))
for p, q in segs:
    if len(vend) >= 170 or reales > 90 and len(vend) > reales + 12: break
    m = p + (q - p) * rng.uniform(.3, .7); t = (q - p) / np.linalg.norm(q - p); nr = np.array([-t[1], t[0]])
    if not (X0 < m[0] < X1 and Y0 < m[1] < Y1): continue
    if foot.contains(Point(*(m + nr * .5))): nr = -nr
    if min([1e9] + [math.dist(m, (v[0], -v[1])) for v in vend]) < 16: continue
    a = math.atan2(nr[1], nr[0]); k = int(rng.integers(1, 4)); r = np.array([-nr[1], nr[0]])
    cs = [m + nr * .72 + r * (i - (k - 1) / 2) * 1.12 for i in range(k)]
    g = rect(*(m + nr * .8), a, k * 1.12, .8)
    if any(g.buffer(1.0).intersects(u) for u in used) or not wall.contains(g) or not place(g): continue
    for c in cs: vend.append([round(float(c[0]), 2), round(float(-c[1]), 2), round(-a, 3), int(rng.integers(3))])
# Objetos con lugar propio: santuarios de esquina, buzones, estatua del perro
for kind, w, dd, n, r in Z.OBJETOS:
    got = sum(e[0] == kind for e in extra)      # los reales ya estan
    for t in range(6000):
        if got >= n: break
        x, y = (rng.normal(Z.ESTATUA[0], 5), rng.normal(Z.ESTATUA[1], 5)) if r else (rng.uniform(X0 + 10, X1 - 10), rng.uniform(Y0 + 15, Y1 - 15))
        a, dist = face(x, y)
        if not r and dist > dd / 2 + 1.0: continue
        g = rect(x, y, a, w, dd)
        if fits(g, .1) and min([1e9] + [math.dist((x, y), (e[1], -e[2])) for e in extra if e[0] == kind]) > 45 and place(g): extra.append([kind, round(x, 2), round(-y, 2), round(-a, 3)]); got += 1
# Pasillos (roji): en las calles angostas, contra las paredes sin local, van muros de bloques o con reja, macetas y aires; arriba, ropa tendida; en los postes, faroles
cerca = unary_union([walk, d['alley'], asphalt]).buffer(2.5); no = [foot.buffer(.03), doors, main]; [shapely.prepare(g) for g in (cerca, *no)]
junto = foot.boundary.buffer(1.0); shapely.prepare(junto)
def cabe(r): return junto.covers(r) and cerca.contains(r) and not any(g.intersects(r) for g in no)      # tambien en el terreno propio de cada casa, que es donde van los muros
roji = []; ang = lambda n: round(-math.atan2(n[1], n[0]), 3); FA = {}
def angosta(p, n, tope=8.5): return LineString([p + n * 1.2, p + n * tope]).intersects(foot) or main.distance(Point(p + n * 3)) > 14
for cen, t, n, L, g, top in sorted(pickle.load(open(f'{W}/lisas.pkl', 'rb')), key=lambda q: -q[3]) if os.path.exists(f'{W}/lisas.pkl') else []:
    if not (X0 < cen[0] < X1 and Y0 < cen[1] < Y1) or L < 2.8 or len(roji) > 620 or not angosta(cen, n): continue
    muro = rng.random() < .55; tipo = 'reja' if rng.random() < .45 else 'bloques'; k = min(6, int((L - .5) / 2.42)); u = -k * 2.42 / 2 + 1.21; j = 0
    while muro and j < k:
        c = cen + t * (u + j * 2.42) + n * .24; r = rect(*(c + n * .10), math.atan2(n[1], n[0]), 2.42, .30); j += 1
        if cabe(r) and not any(r.intersects(v) for v in used) and place(r): roji.append([tipo, *np.round([c[0], -c[1]], 2).tolist(), ang(n), 0])
    u = -L / 2 + 1.4
    while not muro and u < L / 2 - 1.2:
        que = 'macetas' if rng.random() < .6 else 'aire'; w, dd = (2.3, .7) if que == 'macetas' else (1.9, .55); c = cen + t * u + n * .2; r = rect(*(c + n * (dd / 2 + .02)), math.atan2(n[1], n[0]), w, dd); u += rng.uniform(2.6, 5.5)
        if cabe(r) and not any(r.buffer(.15).intersects(v) for v in used) and place(r): roji.append([que, *np.round([c[0], -c[1]], 2).tolist(), ang(n), 0])
    if 6.5 < top - g < 26:
        for f in range(1, min(4, int((top - g - 1) / 3.3))):
            if rng.random() < .13: c = cen + t * rng.uniform(-.5, .5) * max(0, L - 2.6) + n * .06; roji.append(['ropa', *np.round([c[0], -c[1]], 2).tolist(), ang(n), round(3.3 * f + 2.3, 2)])
for q in d['props'].get('pole', []):
    p = np.array(q[:2]); l = _seg[_tree.nearest(Point(p))]; w_ = l.interpolate(l.project(Point(p))); n = p - (w_.x, w_.y); D_ = np.linalg.norm(n)
    if .05 < D_ < 3 and angosta(p, n / D_, 7.5): roji.append(['farol', *np.round([p[0], -p[1]], 2).tolist(), ang(n / D_), 4.3])
# arboles de la avenida (Z.AVENIDA): alineados con el cordon cada 13 m, lejos de esquinas, puertas, faroles y del puente
arb = d['props'].setdefault('tree', []); otros = [Point(q[0], q[1]) for k in ('lamp', 'pole', 'sign_post', 'bikes', 'hydrant', 'planter', 'bin') for q in d['props'].get(k, [])] + [Point(c[0], c[1]) for c in d['signals']]
otros = unary_union([q.buffer(2.6) for q in otros]); vias_ = unary_union([LineString([(q[1], -q[0]) for q in r['p']]).buffer(9) for r in J['rails']]) if J['rails'] else Polygon(); nav = 0
for e in d['edges']:
    if (e['a'], e['b']) not in getattr(Z, 'AVENIDA', ()): continue
    p = np.array(e['p']); t_ = np.gradient(p, axis=0); t_ /= np.linalg.norm(t_, axis=1)[:, None]; nr = np.column_stack((-t_[:, 1], t_[:, 0]))
    for sg, wd in ((1, e['l']), (-1, e['r'])):
        s = 99.
        for k in range(3, len(p) - 3):
            s += np.linalg.norm(p[k] - p[k - 1]); c = Point(p[k] + nr[k] * sg * (wd[k] + 1.0))
            if s < 11 or not walk.buffer(-.2).contains(c) or curb.contains(c) or doors.contains(c) or otros.contains(c) or vias_.contains(c) or any(c.buffer(1.2).intersects(u) for u in used): continue
            arb.append((c.x, c.y, float(rng.uniform(0, 6.28)), float(rng.uniform(.5, .64)))); used.append(c.buffer(.35)); s = 0.; nav += 1
print('arboles de la avenida', nav)
import collections; print('paredes', len(FA), 'pasillos', dict(collections.Counter(r[0] for r in roji)))
B = unary_union([u.buffer(.3) for u in used]); keep = [int(v) for k, e in enumerate(d['pedE']) if on[k] for v in e]
pr = {}
wide = unary_union([LineString([(q[0], -q[1]) for q in e['p']]).buffer(e['w'] / 2 + 3.2) for e in J['edges'] if e['main'] and e['w'] >= 11])      # farol alto en las avenidas, bajo en el resto
for k, l in d['props'].items():
    q = [p for p in l if not B.contains(Point(p[0], p[1]))] if k != 'pole' else l       # los postes llevan los cables: no se mueven
    pr[k] = [v for p in q for v in (round(p[0], 2), round(-p[1], 2), round(-p[2], 3), round(p[3], 2) if k != 'lamp' else (1 if wide.contains(Point(p[0], p[1])) else 2))]
J.update(yatai=yatai, vend=vend, extra=extra, roji=roji, pede=keep, props=pr, pedw=''.join('1' if q else '0' for q in shapely.contains_xy(walk.buffer(.05), P[:, 0], P[:, 1])))
json.dump(J, open(OUT, 'w'), ensure_ascii=False, separators=(',', ':'))
print('puestos', len(yatai), 'expendedoras', len(vend), 'otros', len(extra), 'tramos', len(d['pedE']), '->', len(keep) // 3)
