"""Etapa 4. Senales pintadas, semaforos, red peatonal y mobiliario -> calle.pkl. Uso: python3 -I calle.py <trabajo>"""
import sys, pickle, math
import numpy as np, shapely
from shapely.geometry import Polygon, LineString, Point, box, MultiLineString
from shapely.ops import unary_union, substring
from scipy.spatial import cKDTree
W = sys.argv[1]
d = pickle.load(open(f'{W}/vias.pkl', 'rb'))
V, N, edges = d['V'], d['nodes'], d['edges']
P = (-455, -405, 385, 400)            # zona jugable
asphalt, walk = d['asphalt'], d['walk']
rng = np.random.default_rng(7)
white, yellow, tact = [], [], []
cross = []         # [a, b, ancho, nodo, grupo]: sendas con su semaforo
signals = []       # postes [x, y, yaw, nodo, grupo]
SIGNAL = [n for n in N if not n.startswith('e_') and n not in ('Q2', 'Z', 'Q', 'U')]


def frame(p):
    t = np.gradient(p, axis=0); t /= np.linalg.norm(t, axis=1)[:, None]
    return t, np.column_stack((-t[:, 1], t[:, 0]))


def rect(c, u, a, b):
    """Rectangulo centrado, `a` a lo largo de u y `b` de traves."""
    v = np.array([-u[1], u[0]])
    return Polygon([c + u * a / 2 + v * b / 2, c - u * a / 2 + v * b / 2, c - u * a / 2 - v * b / 2, c + u * a / 2 - v * b / 2])


def zebra(a, b, w, node, grp, end=True):
    a, b = np.array(a, float), np.array(b, float)
    L = np.linalg.norm(b - a); u = (b - a) / L
    for k in range(int((L - 0.6) / 0.9) + 1):
        white.append(rect(a + u * (0.55 + k * 0.9), u, 0.45, w))
    for q, s in ((a, -1), (b, 1)):
        tact.append(rect(q + u * s * 0.75, u, 0.6, w))
    cross.append([tuple(a), tuple(b), w, node, grp])


# El cruce de Shibuya: cuatro lados y dos diagonales, todo en la misma fase
for a, b, w in (((-25, 11.6), (-25.5, -5.8), 5.0), ((4.0, 21.5), (19.6, 24), 5.0), ((25.5, 2.7), (24, -12.6), 5.0), ((-19.6, -15), (10.5, -18.0), 6.0), ((-7, 11.6), (13.6, -13.6), 7.0), ((-20.0, -8.6), (19.6, 8.5), 7.0)):
    zebra(a, b, w, 'A', 9)
arms = {n: [] for n in N}
for i, e in enumerate(edges):
    p = e['p']; t, nr = frame(p); e['ini'], e['fin'] = 0.0, 0.0
    for end in (0, 1):
        n = e['a'] if end == 0 else e['b']
        q, l, r = (p, e['l'], e['r']) if end == 0 else (p[::-1], e['r'][::-1], e['l'][::-1])
        tt, nn = frame(q)
        deg = sum((x['a'] == n) + (x['b'] == n) for x in edges)
        s = 4
        while s < len(q) - 6 and ((l + r)[s] > 1.25 * e['w'] or (l + r)[s] < 0.75 * e['w']) or s < 4: s += 1
        s = min(s, 24)
        arms[n].append((i, end, s, math.atan2(tt[s][1], tt[s][0])))
        if deg > 2 or n in SIGNAL:
            k = s + 2
            if n == 'A': k = {'B': 15, 'C': 17, 'G': 19}[e['b'] if e['a'] == 'A' else e['a']]
            else:
                zebra(q[k] + nn[k] * (l[k] - 0.05), q[k] - nn[k] * (r[k] - 0.05), 4.0 if e['w'] > 9 else 3.0, n, i * 2 + end)
            stop = k + 2
            # linea de detencion sobre la mano que llega (izquierda del que viene)
            lane = r[stop] if True else 0
            white.append(rect(q[stop] - nn[stop] * (lane / 2 + 0.05), tt[stop], 0.45, max(lane - 0.6, 1.0)))
            e['ini' if end == 0 else 'fin'] = stop * 2.0
            if n in SIGNAL and e['main']:
                sp = q[stop] - nn[stop] * (r[stop] + 0.7)
                signals.append([sp[0], sp[1], math.atan2(tt[stop][1], tt[stop][0]), n, i * 2 + end, float(r[stop])])
        else:
            e['ini' if end == 0 else 'fin'] = 0.0
# Lineas de carril
for e in edges:
    p = e['p']; t, nr = frame(p); a, b = int(e['ini'] / 2) + 1, len(p) - 1 - int(e['fin'] / 2) - 1
    if b - a < 4 or not e['main']: continue
    half = e['w'] / 2
    nl = max(1, min(3, int((half - 0.3) / 3.1))); lw = min(3.4, (half - 0.4) / nl)
    e['lanes'], e['lw'] = nl, lw
    line = LineString(p[a:b])
    isl = d['island'].buffer(0.4)
    def paint(off, dash, to, wid):
        g = line.offset_curve(off) if abs(off) > 0.01 else line
        if g.is_empty or g.geom_type != 'LineString': return
        s = 0.0
        while s < g.length - 0.5:
            f = min(s + (dash or 6.0), g.length)
            seg = substring(g, s, f).buffer(wid / 2, cap_style='flat')
            to.append(seg.difference(isl)); s = f + (dash or 0)
    if e['w'] > 9.0:
        paint(0, 0, yellow if e['w'] < 20 and e['w'] > 11.5 else white, 0.15)
    for k in range(1, nl):
        for sg in (1, -1): paint(sg * k * lw, 5.0, white, 0.13)
    for sg in (1, -1): paint(sg * (half - 0.45), 0, white, 0.13)
    # Flechas de avance antes de la detencion
    for end in (0, 1):
        if (e['ini'], e['fin'])[end] <= 0: continue
        q, tt, nn = (p, t, nr) if end == 0 else (p[::-1], -t[::-1], -nr[::-1])
        k = int((e['ini'], e['fin'])[end] / 2) + 5
        if k > len(q) - 8: continue
        for ln in range(nl):
            c = q[k] - nn[k] * (ln + 0.5) * lw; u = -tt[k]; v = np.array([-u[1], u[0]])
            white.append(rect(c - u * 0.9, u, 2.6, 0.18)); white.append(Polygon([c + u * 1.7, c + u * 0.3 + v * 0.42, c + u * 0.3 - v * 0.42]))
clip = lambda L: [g for g in shapely.intersection(np.array(L, object), asphalt) if not g.is_empty]
d['mark'] = unary_union(clip(white)); d['markY'] = unary_union(clip(yellow)).difference(d['mark'])
d['tact'] = unary_union([g for g in shapely.intersection(np.array(tact, object), walk) if not g.is_empty])
d['cross_list'], d['signals'], d['P'] = cross, signals, P

# ------------------------------------------------ red peatonal
main = unary_union([LineString(e['p']).buffer(e['w'] / 2 + 0.15, cap_style='flat') for e in edges if e['main']] + [Point(N[n]).buffer(9) for n in N if not n.startswith('e_')])
alley = asphalt.difference(main).buffer(-0.5).buffer(0.5)
d['alley'] = alley
area = box(*P)
foot = d['foot'].buffer(0.45)
ok = unary_union([walk, d['tact'], alley]).buffer(0.05).buffer(-0.5).difference(foot).difference(d['island'].buffer(0.4)).intersection(area)
ok = unary_union([g for g in getattr(ok, 'geoms', [ok]) if g.area > 12])
x0, y0, x1, y1 = P
C = np.column_stack((rng.uniform(x0, x1, 260000), rng.uniform(y0, y1, 260000)))
C = C[shapely.contains_xy(ok, C[:, 0], C[:, 1])]
R = 4.6
tree = cKDTree(C); dead = np.zeros(len(C), bool); keep = []
for i in range(len(C)):
    if not dead[i]:
        keep.append(i); dead[tree.query_ball_point(C[i], R)] = True
Q = C[keep].tolist(); flag = []
base = len(Q)
link = []
for ci, (a, b, w, n, g) in enumerate(cross):
    a, b = np.array(a), np.array(b); u = (b - a) / np.linalg.norm(b - a); v = np.array([-u[1], u[0]])
    m = 5 if n == 'A' else 2
    for k in range(m):
        o = v * ((k + 0.5) / m - 0.5) * (w - 0.8)
        A_, B_ = a - u * 1.2 + o, b + u * 1.2 + o
        link.append((len(Q), len(Q) + 1, ci)); Q += [A_.tolist(), B_.tolist()]
Q = np.array(Q)
t2 = cKDTree(Q); pairs = t2.query_pairs(9.2, output_type='ndarray')
seg = shapely.linestrings(np.stack((Q[pairs[:, 0]], Q[pairs[:, 1]]), 1))
okb = ok.buffer(0.75); shapely.prepare(okb)
good = shapely.covers(okb, seg)
pairs = pairs[good]
ed = [(int(a), int(b), -1) for a, b in pairs] + link
# se descartan los pedacitos sueltos
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
ij = np.array([(a, b) for a, b, c in ed])
nc, lab = connected_components(coo_matrix((np.ones(len(ij)), (ij[:, 0], ij[:, 1])), shape=(len(Q), len(Q))), directed=False)
big = np.bincount(lab) >= 20
idx = {k: i for i, k in enumerate(np.nonzero(big[lab])[0])}
d['pedN'] = Q[list(idx)]; d['pedE'] = [(idx[a], idx[b], c) for a, b, c in ed if a in idx and b in idx]
print('componentes', nc, 'mayores', np.sort(np.bincount(lab))[::-1][:6])
print('peatones: nodos', len(d['pedN']), 'de', len(Q), 'tramos', len(d['pedE']), 'sendas', len(cross), 'semaforos', len(signals))

# ------------------------------------------------ mobiliario
props = {}
busy = [Point(c).buffer(1.6) for a, b, w, n, g in cross for c in (a, b)] + [LineString([a, b]).buffer(w / 2 + 0.6) for a, b, w, n, g in cross]
busy = unary_union(busy + [Point(s[0], s[1]).buffer(1.2) for s in signals]); shapely.prepare(busy)
walkin = walk.buffer(-0.15); shapely.prepare(walkin); Aok = box(*V).buffer(-4)
def put(k, x, y, yaw, s=1.0): props.setdefault(k, []).append((x, y, yaw, s))
GREEN = {('A', 'C'), ('D', 'E'), ('F', 'H'), ('H', 'G'), ('F', 'e_mn'), ('C', 'D'), ('D', 'X'), ('B', 'O'), ('E', 'e_kn'), ('G', 'e_my'), ('J', 'e_ms'), ('X', 'e_xn'), ('M', 'U')}
for e in edges:
    p = e['p']; t, nr = frame(p)
    for sg, wd in ((1, e['l']), (-1, e['r'])):
        since = {'lamp': 99.0, 'tree': 9.0, 'rail': 0, 'misc': 0.0}
        for k in range(3, len(p) - 3):
            if abs(wd[k] - wd[k - 1]) > 1.0 or wd[k] < 1.5 or abs(wd[k] - e['w'] / 2) > e['w'] * 0.3: continue
            o = nr[k] * sg; yaw = math.atan2(-o[1], -o[0])        # mira a la calzada
            c = p[k] + o * (wd[k] + 0.55)
            for q in since: since[q] += 2.0
            if not walkin.contains(Point(c)) or busy.contains(Point(c)): continue
            if since['lamp'] >= 26: put('lamp', *c, yaw); since['lamp'] = 0.0; continue
            wide = walkin.contains(Point(p[k] + o * (wd[k] + 2.4)))
            if (e['a'], e['b']) in GREEN and since['tree'] >= 11 and wide: put('tree', *(p[k] + o * (wd[k] + 1.0)), rng.uniform(0, 6.28), rng.uniform(.5, .72)); since['tree'] = 0; continue
            if since['misc'] > 34 and wide and rng.random() < .3:
                put(['hydrant', 'bin', 'planter', 'bikes', 'sign_post'][rng.integers(5)], *(p[k] + o * (wd[k] + 0.8)), yaw); since['misc'] = 0; continue
            if e['w'] > 8 and rng.random() < 0.86: put('rail', *(p[k] + o * (wd[k] + 0.32)), yaw)
# Postes de luz con cables en los callejones
poles = []
for g in getattr(alley, 'geoms', [alley]):
    if g.area < 90: continue
    ring = g.exterior.simplify(0.8)
    s = 6.0 + rng.uniform(0, 8)
    while s < ring.length:
        q = np.array(ring.interpolate(s).coords[0]); q2 = np.array(ring.interpolate(s + 0.5).coords[0]); u = q2 - q; u /= max(np.linalg.norm(u), 1e-6)
        inn = np.array([-u[1], u[0]]) if ring.is_ccw else np.array([u[1], -u[0]])
        c = q + inn * 0.35
        if not main.contains(Point(c)) and all(np.linalg.norm(c - z[:2]) > 21 for z in poles) and Aok.contains(Point(c)) and not asphalt.contains(Point(q - inn * 0.9)) and not (-45 < c[0] < 60 and -75 < c[1] < 30): poles.append((*c, math.atan2(inn[1], inn[0])))
        s += 7.0
for c in poles: put('pole', *c)
wires = []
PT = np.array([c[:2] for c in poles]); tk = cKDTree(PT)
fb = d['foot'].buffer(-0.8); shapely.prepare(fb)
for i, j in tk.query_pairs(36):
    if not fb.intersects(LineString([PT[i], PT[j]])) and sum(1 for w in wires if i in w or j in w) < 3: wires.append((i, j))
d['props'], d['wires'] = props, wires
print({k: len(v) for k, v in props.items()}, 'cables', len(wires))
pickle.dump(d, open(f'{W}/calle.pkl', 'wb'))
