"""Etapa 8. Vida de calle de barrio, como en las fotos de Tokio: pinta el asfalto de los pasajes (lineas de borde, 止まれ, canaletas, tapas, franja rosa)
y ubica cercos de azalea, setos, canteros, enredaderas, espejos de esquina, carteleras, basura con red, transformadores y bajadas de cable.
Uso: ZONA=<id> python3 barrio.py <trabajo> <mallas.bin> <salida.bin> <plano.json> <historia.json>
Suma la pintura a las piezas de suelo (mismas mallas, sin dibujos nuevos) y la clave `barrio` al plano; no toca ninguna clave existente."""
import sys, os, json, math, pickle, re, struct, zlib
import numpy as np, shapely, mapbox_earcut
from shapely.geometry import Point, Polygon, LineString, MultiPolygon, box
from shapely.ops import unary_union
from shapely.affinity import affine_transform
sys.path[:0] = [os.path.dirname(os.path.abspath(__file__)), os.path.dirname(os.path.dirname(os.path.abspath(__file__)))]
from zona import Z, ID
W, BIN, SAL, OUT, HIS = sys.argv[1:6]
d = pickle.load(open(f'{W}/calle.pkl', 'rb')); J = json.load(open(OUT)); rng = np.random.default_rng(71); PUEBLO = 'capas' in d and any(not g.is_empty for g in d['capas'].values())
R0 = J['relief']; HR = np.array(R0['h']).reshape(R0['ny'], R0['nx'])
def alt(x, y):
    u, v = (x - R0['x']) / R0['g'], (y - R0['n']) / R0['g']; i, j = min(max(int(u), 0), R0['nx'] - 2), min(max(int(v), 0), R0['ny'] - 2); u -= i; v -= j; h = HR[j:j + 2, i:i + 2]; return h[0, 0] * (1 - u) * (1 - v) + h[0, 1] * u * (1 - v) + h[1, 0] * (1 - u) * v + h[1, 1] * u * v
B = json.loads(json.dumps(J['play'])); X0, Y0, X1, Y1 = B[0] + 6, -B[3] + 6, B[2] - 6, -B[1] - 6
foot, walk, asf, alley = d['foot'], d['walk'], d['asphalt'], d['alley']
if PUEBLO: alley = alley.difference(unary_union([d['capas'][k] for k in (10, 18, 19) if k in d['capas']]))
alley = alley.buffer(0); calle = unary_union([asf, walk, d['island'], d['alley']]).buffer(.02); P2 = lambda q: (q[0], -q[1])
main = unary_union([LineString([P2(q) for q in e['p']]).buffer(e['w'] / 2 + .4) for e in J['edges'] if e['main'] and len(e['p']) > 1] + [Polygon()])

# ---------------------------------------------------------------- pintura
f = open(BIN, 'rb'); n_, = struct.unpack('<I', f.read(4)); ix = json.loads(f.read(n_)); blo = [f.read(e['z']) for e in ix]; T, K, C = [], [], []
for c, (e, b) in enumerate(zip(ix, blo)):
    if e['t'] != 'suelo' or not e['i']: continue
    b = zlib.decompress(b); v = e['v']; p = np.frombuffer(b, '<f4', v * 3).reshape(-1, 3); nn = np.frombuffer(b, '<f4', v * 3, v * 12).reshape(-1, 3); k = np.frombuffer(b, '<f4', v, v * 24); i = np.frombuffer(b, '<i4', e['i'], len(b) - e['i'] * 4).reshape(-1, 3); q = np.isin(k[i[:, 0]].astype(int), (0, 1)) & (nn[i[:, 0], 1] > .6)
    T.append(p[i[q]]); C.append(np.full(q.sum(), c)); 
T = np.vstack(T).astype(float); C = np.concatenate(C); TP = shapely.polygons(np.stack([T[..., 0], -T[..., 2]], -1)); arb = shapely.STRtree(TP); nuevo = {}
cu = {}
def pinta(g, kind, dy=.012):
    """Calca la forma sobre los triangulos reales del piso: sigue la pendiente sin flotar ni hundirse."""
    for g in (g.geoms if hasattr(g, 'geoms') else [g]):
        if g.is_empty or g.geom_type != 'Polygon': continue
        for t in arb.query(g, 'intersects'):
            q = g.intersection(TP[t])
            if q.is_empty or q.area < 1e-5: continue
            a, b, c = T[t]; m = np.array([[b[0] - a[0], c[0] - a[0]], [b[2] - a[2], c[2] - a[2]]])
            if abs(np.linalg.det(m)) < 1e-7: continue
            m = np.linalg.inv(m)
            for r in (q.geoms if hasattr(q, 'geoms') else [q]):
                if r.geom_type != 'Polygon' or r.area < 1e-5: continue
                an = [np.array(s.coords)[:-1] for s in (r.exterior, *r.interiors)]; v = np.vstack(an); tr = mapbox_earcut.triangulate_float64(v.astype(float), np.cumsum([len(s) for s in an]).astype(np.uint32)).reshape(-1, 3)
                if not len(tr): continue
                w = np.column_stack((v[:, 0] - a[0], -v[:, 1] - a[2])) @ m.T; y = a[1] + w[:, 0] * (b[1] - a[1]) + w[:, 1] * (c[1] - a[1]) + dy; no = np.cross(b - a, c - a); no /= np.linalg.norm(no); no = no if no[1] > 0 else -no
                D = nuevo.setdefault(int(C[t]), [[], [], [], [], 0]);
                D[0].append(np.column_stack((v[:, 0], y, -v[:, 1]))); D[1].append(np.tile(no, (len(v), 1))); D[2].append(np.full(len(v), kind)); cu[kind] = cu.get(kind, 0) + len(tr); D[3].append(tr + D[4]); D[4] += len(v)


import barrio_piezas as bp
def letras(txt, c, u, s, largo=1.75):
    """Texto de calzada: se lee avanzando hacia u, la primera letra es la mas lejana."""
    r = np.array([u[1], -u[0]]); o = []; n = len(txt)
    for i, ch in enumerate(txt): k = c + u * ((n / 2 - i - 1) * s * largo * 1.08); o.append(affine_transform(bp.letra(ch), (r[0] * s, u[0] * s * largo, r[1] * s, u[1] * s * largo, k[0] - r[0] * s / 2, k[1] - r[1] * s / 2)))
    return unary_union(o)
def numero(txt, c, u, s, largo=2.2): r = np.array([u[1], -u[0]]); n = len(txt); return unary_union([affine_transform(bp.letra(ch), (r[0] * s, u[0] * s * largo, r[1] * s, u[1] * s * largo, *(c + r * ((i - n / 2) * s * .62 - s * .06) - u * s * largo / 2))) for i, ch in enumerate(txt)])


zona = box(X0, Y0, X1, Y1); al = alley.intersection(zona); todo = unary_union([asf, alley]).buffer(.05).buffer(-.05); no_pinta = unary_union([d['mark'], d['markY'], d['cross'], main]).buffer(.5); shapely.prepare(no_pinta)
sua = todo.buffer(-1.55, join_style='round').buffer(1.10, 3, join_style='round')      # borde de la calzada, redondeado en las esquinas y sin meterse donde no entra
sua = unary_union([g for g in getattr(sua, 'geoms', [sua]) if g.geom_type == 'Polygon' and g.area > 90])      # un pedacito suelto en un cruce daria un circulo blanco pintado
lin = sua.boundary.simplify(.12).intersection(al.buffer(-.18)).difference(no_pinta); L = [g for g in getattr(lin, 'geoms', [lin]) if g.length > (26 if getattr(g, 'is_ring', False) else 2.5)]
bordes = unary_union([g.buffer(.065, cap_style='flat', join_style='mitre') for g in L]); 
orilla = al.difference(todo.simplify(.14).buffer(-.30, join_style='mitre')).difference(no_pinta).simplify(.10)      # canaleta de hormigon contra el borde
orilla = unary_union([g for g in getattr(orilla, 'geoms', [orilla]) if g.geom_type == 'Polygon' and g.area > .4])
textos, rosas, tapas = [], [], []; puesto = []      # (centro, radio) de lo ya pintado
lej = lambda c, r: all(math.hypot(c[0] - q[0], c[1] - q[1]) > r + s for q, s in puesto); dentro = al.buffer(-.35); shapely.prepare(dentro); shapely.prepare(al)
hist = [P2((float(a), float(b))) for a, b in re.findall(r'"[wp]:%s:(-?[\d.]+):(-?[\d.]+)' % ID, open(HIS).read())]
tr = []
for g in getattr(todo, 'geoms', [todo]):
    for r in (g.exterior, *g.interiors):
        q = np.array(LineString(r.coords).simplify(.25).coords); tr += [(a, b) for a, b in zip(q[:-1], q[1:]) if np.hypot(*(b - a)) > 7]
rng.shuffle(tr); capas_ = [] 
def ancho(p, n, tope=14.): s = LineString([p + n * .15, p + n * tope]).difference(todo); return tope if s.is_empty else .15 + min(Point(p + n * .15).distance(q) for q in getattr(s, 'geoms', [s]))
for a, b in tr:
    t = (b - a) / np.hypot(*(b - a)); n = np.array([-t[1], t[0]]); m = (a + b) / 2; n = n if todo.contains(Point(m + n * .3)) else -n
    if not al.contains(Point(m + n * .8)): continue
    for sg in (1, -1):
        u = t * sg; e = b if sg > 0 else a; w = ancho(e - u * 5 + n * 0, n)
        if not 2.9 < w < 8.5: continue
        # cruce: mas alla de la punta del tramo, la calle se abre
        if ancho(e + u * 1.6 - n * 0, n) < w + 2 and todo.contains(Point(e + u * 1.2 - n * .8)) is False: continue
        izq = np.array([-u[1], u[0]]); c0 = e - u * 1.0 + n * w / 2; s = 1.05 if w < 4.2 else 1.35; ca = c0 + izq * (w * .23 if w > 5.4 else 0); c = ca - u * (s * 1.75 * 1.62 + .7); g = letras('止まれ', c, u, s)
        if lej(c, 24) and dentro.contains(g) and not no_pinta.intersects(g):
            h = (w * .40 if w > 5.4 else w * .80) / 2; ba = Polygon([ca + u * .15 + izq * h, ca + u * .15 - izq * h, ca - u * .22 - izq * h, ca - u * .22 + izq * h]).intersection(dentro); textos += [g, ba]; puesto.append((c, 3.5)); capas_.append((e, u, n, w)); break
    lar = np.hypot(*(b - a)); w = ancho(m, n)
    if 3.2 < w < 9 and lar > 16 and lej(m + n * w / 2, 34):
        u = t if rng.random() < .5 else -t; izq = np.array([-u[1], u[0]]); c = m + n * w / 2 + izq * (w * .22 if w > 5.4 else 0); q = rng.random(); s = 1.1 if w < 4.5 else 1.4; g = numero('30' if q < .55 else '20', c, u, s * 1.35) if q < .7 else letras('徐行' if q < .9 else 'スクールゾーン', c, u, s * .95)
        if dentro.contains(g) and not no_pinta.intersects(g): textos.append(g); puesto.append((c, 4))
    if lar > 11 and w > 4.6 and rng.random() < .30 and lej(m + n * .9, 30):      # franja rosa con borde blanco, pegada a un lado
        k = min(lar * .42, 6.5); g = Polygon([m - t * k + n * .42, m + t * k + n * .42, m + t * (k - 1.3) + n * 1.62, m - t * (k - 1.3) + n * 1.62])
        if al.contains(g) and not no_pinta.intersects(g): rosas.append(g); puesto.append((m + n * .9, 5))
    for v in np.arange(6, lar - 4, 19.):
        c = a + t * (v + rng.uniform(-3, 3)) + n * min(w * rng.choice([.35, .5, .65]), 3.2); g = Point(c).buffer(.33, 5)
        if rng.random() < .7 and dentro.contains(g) and lej(c, 2.2) and not no_pinta.intersects(g): tapas.append(g); puesto.append((c, 1.5))
txt = unary_union([g.simplify(.018) for g in textos] + [Polygon()]); ros = unary_union(rosas + [Polygon()]); marco = ros.difference(ros.buffer(-.13, join_style='mitre')); tap = unary_union(tapas + [Polygon()])
pinta(orilla, 28, .008); pinta(bordes.difference(unary_union([ros.buffer(.05), txt])), 7); pinta(ros.buffer(-.13, join_style='mitre').difference(tap), 25); pinta(marco, 7); pinta(txt, 7); pinta(tap, 26)
with open(SAL, 'wb') as o:
    ntri = 0
    for c, D in nuevo.items():
        b = zlib.decompress(blo[c]); e = ix[c]; v = e['v']; p, nn, k, i = b[:v * 12], b[v * 12:v * 24], b[v * 24:v * 28], np.frombuffer(b, '<i4', e['i'], len(b) - e['i'] * 4); assert len(b) == v * 28 + e['i'] * 4
        # cada pieza usa su propio orden de giro: se copia el de las que ya estan
        a = np.frombuffer(p, '<f4').reshape(-1, 3)[i.reshape(-1, 3)[:400]]; g = np.cross(a[:, 1] - a[:, 0], a[:, 2] - a[:, 0]); na = np.frombuffer(nn, '<f4').reshape(-1, 3)[i.reshape(-1, 3)[:400, 0]]; pos = np.median((g * na).sum(1)) > 0; tn = np.vstack(D[3]); q = np.vstack(D[0]); g = np.cross(q[tn[:, 1]] - q[tn[:, 0]], q[tn[:, 2]] - q[tn[:, 0]])[:, 1] > 0; tn = np.where((g != pos)[:, None], tn[:, ::-1], tn); ntri += len(tn)
        b = p + q.astype('<f4').tobytes() + nn + np.vstack(D[1]).astype('<f4').tobytes() + k + np.concatenate(D[2]).astype('<f4').tobytes() + i.tobytes() + (tn + v).astype('<i4').tobytes(); e['v'] = v + len(q); e['i'] += tn.size; e['r'] = len(b); blo[c] = zlib.compress(b, 9); e['z'] = len(blo[c])
    h = json.dumps(ix, separators=(',', ':')).encode(); o.write(struct.pack('<I', len(h)) + h); [o.write(b) for b in blo]
print(ID, 'pintura:', ntri, cu, 'triangulos; bordes', round(sum(g.length for g in L)), 'm; textos', len(textos), 'franjas', len(rosas), 'tapas', len(tapas), flush=True)

# ---------------------------------------------------------------- objetos
def rect(c, n, w, a, b):
    """De a hasta b metros en la direccion n, ancho w."""
    t = np.array([-n[1], n[0]]); c = np.array(c); return Polygon([c + n * a + t * w / 2, c + n * b + t * w / 2, c + n * b - t * w / 2, c + n * a - t * w / 2])
ang = lambda n: round(-math.atan2(n[1], n[0]), 3); de = lambda q: np.array([math.cos(-q), math.sin(-q)])      # rumbo del plano -> frente en (x, y norte)
used = [rect(P2(v[1:3]), de(v[3]), {'bloques': 2.42, 'reja': 2.42, 'macetas': 2.1, 'aire': 1.7}[v[0]], -.05, .55) for v in J['roji'] if v[0] in ('bloques', 'reja', 'macetas', 'aire')]
used += [Point(P2(v)).buffer(.8) for v in J['vend']] + [Point(P2(v)).buffer(2.6) for v in J['yatai']] + [Point(P2(v[1:3])).buffer(1.2) for v in J['extra'] + J.get('japon', []) + J.get('plaza', []) if isinstance(v[0], str)] + [Point(P2(v)).buffer(9) for v in J.get('autos', [])]
for k, l in J['props'].items(): used += [Point(l[i], -l[i + 1]).buffer({'tree': .7, 'arbol': .7, 'pole': .25, 'lamp': .3, 'rail': 1.0, 'bikes': 1.3, 'planter': .9}.get(k, .6)) for i in range(0, len(l), 4)]
used += [Point(q).buffer(6.5) for q in hist]
doors = [Polygon([(v['x'] + v['oz'] * s * (v['w'] / 2 + .4) + v['ox'] * o, -(v['z'] - v['ox'] * s * (v['w'] / 2 + .4) + v['oz'] * o)) for s, o in ((-1, -.2), (1, -.2), (1, 4.0), (-1, 4.0))]) for v in J['venues']] + [Point(h['out'][0], -h['out'][1]).buffer(4.5) for h in J['houses']] + [Point(p['x'], -p['z']).buffer(4) for h in J['homes'] for p in h['pisos'][:1]]
for h in J['homes']: 
    if 'out' in h: doors.append(Point(h['out'][0], -h['out'][1]).buffer(4.5))
if hasattr(Z, 'AUTO'):
    import hitos
    doors += [hitos.despeja(ID).buffer(2.5)] + [Point(h[1], -h[2]).buffer(5.0) for h in hitos.H.get(ID, [])]
pn = np.array(J['ped']).reshape(-1, 2); pe = np.array(J['pede']).reshape(-1, 3)[:, :2]; pasos = unary_union(shapely.buffer(shapely.linestrings(np.stack([pn[pe[:, 0]], pn[pe[:, 1]]], 1) * [1, -1]), .42)) if len(pe) else Polygon()
agua = [Polygon([P2(q) for q in a]).buffer(1.5) for a in J.get('agua', []) if len(a) > 3]; vias = [LineString([(q[1], -q[0]) for q in r['p']]).buffer(7) for r in J['rails'] if len(r['p']) > 1]
veto = unary_union(doors + agua + vias + [main, pasos, d['island'].buffer(.1)]); ocupa = unary_union(used + [Polygon()]); fo = foot.buffer(.06); [shapely.prepare(g) for g in (veto, ocupa, fo, calle)]
mio, bar = [], []; cuenta = {}
def libre(g, m=.05): return zona.contains(g) and not fo.intersects(g) and not veto.intersects(g) and not ocupa.intersects(g) and not any(g.intersects(q) for q in mio)
def llano(c, n, w): t = np.array([-n[1], n[0]]) * w / 2; return abs(alt(*(c + t)) - alt(*(c - t))) < .20 * w and abs(alt(*(c + n * .6)) - alt(*c)) < .25
def pon(k, c, n, dy=0., x=None):
    bar.append([k, round(float(c[0]), 2), round(float(-c[1]), 2), ang(n) if x is None else x, round(dy, 2)]); cuenta[k] = cuenta.get(k, 0) + 1
nieve = float(getattr(Z, 'NIEVE', 0) or 0) > 0
al3 = al.buffer(.3); [shapely.prepare(g) for g in (al3, todo, zona, foot)]
# esquinas: espejo o señal, donde dos pasajes se juntan
esq = []
for g in getattr(todo, 'geoms', [todo]):
    for r in (g.exterior, *g.interiors):
        q = np.array(LineString(r.coords).simplify(.35).coords)[:-1]; N = len(q)
        for i in range(N):
            a, b, c = q[i - 1], q[i], q[(i + 1) % N]; u, v = a - b, c - b; lu, lv = np.hypot(*u), np.hypot(*v)
            if min(lu, lv) < 3.5: continue
            u, v = u / lu, v / lv; bi = u + v
            if np.hypot(*bi) < .7 or np.hypot(*bi) > 1.85: continue
            bi /= np.hypot(*bi)
            if todo.contains(Point(b + bi * .5)) or not al3.contains(Point(b - bi * .5)): continue      # la manzana queda del lado de adentro
            esq.append((b, bi))
rng.shuffle(esq); ult = []
for b, bi in esq:
    if any(math.dist(b, q) < (22 if len(ult) % 2 else 30) for q in ult) or len(ult) > 110: continue
    for o in (.35, .15, -.32):
        c = b + bi * o; g = Point(c).buffer(.2)
        if fo.intersects(g) or veto.intersects(g) or ocupa.intersects(g): continue
        pon('espejo' if len(ult) % 5 < 3 else 'alto', c - bi * -.12, -bi, 0 if o < 0 else .1); mio.append(g.buffer(.3)); ult.append(b); break
# cercos, canteros y carteleras en el borde de cada terreno, mirando a la calle
bo = todo.union(walk).boundary; TIPOS = [('azalea', .24), ('azalea_b', .13), ('azalea_c', .11), ('seto', .15), ('seto_b', .15), ('cantero', .12), ('cantero_b', .10)]
if PUEBLO: TIPOS = [('azalea', .12), ('azalea_b', .14), ('azalea_c', .10), ('seto', .18), ('seto_b', .10), ('cantero', .20), ('cantero_b', .16)]
nom = [q[0] for q in TIPOS]; pes = np.array([q[1] for q in TIPOS]); pes /= pes.sum(); ALTO = {'cantero': .60, 'cantero_b': .60}; seg = []
for g in getattr(bo, 'geoms', [bo]):
    q = np.array(g.simplify(.12).coords); seg += [(a, b) for a, b in zip(q[:-1], q[1:]) if np.hypot(*(b - a)) > 2.5]
rng.shuffle(seg); tabl = []; TOPE = 760
al2 = alley.buffer(.4); shapely.prepare(al2)
for a, b in seg:
    if len(bar) > TOPE: break
    l = np.hypot(*(b - a)); t = (b - a) / l; n = np.array([-t[1], t[0]]); m = (a + b) / 2
    if not al2.contains(Point(m)): continue
    if calle.contains(Point(m + n * .4)): n = -n
    if calle.contains(Point(m + n * .4)): continue      # n va hacia el terreno
    k = int((l - .1) // 2.42); s0 = (l - k * 2.42) / 2; que = nom[rng.choice(len(nom), p=pes)]; hueco = int(rng.integers(2, 5))
    for i in range(k):
        c = a + t * (s0 + (i + .5) * 2.42)
        if i % (hueco + 1) == hueco: que = nom[rng.choice(len(nom), p=pes)]; continue      # la entrada de cada casa
        if rng.random() < .10 and min([1e9] + [math.dist(c, v) for v in tabl]) > 75:
            g = rect(c, n, 2.0, .02, .50)
            if libre(g) and not calle.intersects(g) and llano(c, n, 2): pon('tablero', c + n * .42, -n, .1); mio.append(g); tabl.append(c); continue
        g = rect(c, n, 2.40, .03, ALTO.get(que, .78))
        if libre(g) and not calle.intersects(g) and llano(c, n, 2.4): pon(que, c + n * (ALTO.get(que, .78) - .02), -n, .1); mio.append(g)
# contra las paredes ciegas de los pasajes: enredaderas, canteros y matas, siempre que quede paso
lis = pickle.load(open(f'{W}/lisas.pkl', 'rb')) if os.path.exists(f'{W}/lisas.pkl') else []; lis = [q for q in lis if q[3] > 2.6 and zona.contains(Point(q[0]))]; rng.shuffle(lis); ce = al.buffer(1.6); shapely.prepare(ce); nh = 0
for cen, t, n, l, g0, top in lis:
    if len(bar) > TOPE + 260: break
    if not ce.contains(Point(cen + n * .3)) or abs(g0 - alt(*cen)) > .8: continue
    k = int((l - .2) // 2.42)
    if rng.random() < (.16 if top - g0 < 12 else .07) and top - g0 > 2.7 and nh < 130:
        for i in range(min(k, 3)):
            c = cen + t * ((i - (min(k, 3) - 1) / 2) * 2.3); g = rect(c, n, 2.2, .13, .40)
            if zona.contains(g) and not veto.intersects(g) and not ocupa.intersects(g) and not any(g.intersects(q) for q in mio): pon('hiedra', c + n * .02, n, 0); mio.append(g); nh += 1
        continue
    if rng.random() > .34: continue
    que = rng.choice(['cantero', 'cantero_b', 'bola', 'bola_f'], p=(.30, .30, .22, .18)); w = 2.4 if 'cantero' in que else .95; c = cen + n * .10 + t * rng.uniform(-.5, .5) * max(0, l - w - .3); g = rect(c, n, w, 0, .60 if w > 1 else .90)
    if not libre(g) or not llano(c, n, w) or LineString([c + n * 1.0, c + n * 3.6]).intersects(fo): continue
    pon(que, c, n, 0 if al.contains(Point(c + n * .3)) else .1); mio.append(g)
# postes: transformador, basura con red y bajadas de cable a las casas
po = J['props'].get('pole', []); E_ = [LineString([p, q]) for g in getattr(foot.boundary, 'geoms', [foot.boundary]) for p, q in zip(list(g.coords)[:-1], list(g.coords)[1:]) if p != q]; tr_ = shapely.STRtree(E_); LC = np.array([q[0] for q in lis]) if lis else np.zeros((0, 2)); baj = []; bas = []
for i in range(0, len(po), 4):
    p = np.array([po[i], -po[i + 1]]); e = E_[tr_.nearest(Point(p))]; w = e.interpolate(e.project(Point(p))); n = p - (w.x, w.y); D = np.hypot(*n)
    if D < .02: continue
    n /= D; j = i // 4
    if j % 3 == 1: pon('trafo', p, n if rng.random() < .5 else -n, 0)
    if zona.contains(Point(p)) and min([1e9] + [math.dist(p, q) for q in bas]) > 34 and al.buffer(.5).contains(Point(p)):
        for sg in (1, -1):
            c = p + np.array([-n[1], n[0]]) * sg * 1.08 - n * .12; g = rect(c, n, 1.55, 0, .88)
            if libre(g) and not LineString([c + n * 1.0, c + n * 3.2]).intersects(fo): pon('basura', c, n, 0 if al.contains(Point(c + n * .3)) else .1); mio.append(g); bas.append(p); break
    if len(LC):
        r = np.hypot(*(LC - p).T); q = [k for k in np.argsort(r)[:14] if 2.0 < r[k] < 13 and (p - LC[k]) @ lis[k][2] > .4 * r[k]]; ya = []
        for k in q:
            cen, t, nn, l, g0, top = lis[k]
            if len(ya) >= 3 or any(abs(nn @ v[0]) > .9 and math.dist(cen, v[1]) < 4 for v in ya) or top - g0 < 3: continue
            c = cen + t * rng.uniform(-.35, .35) * l; baj.append([j, round(float(c[0]), 2), round(float(-c[1]), 2), round(float(min(top - .5, g0 + rng.uniform(4.6, 6.2))), 2)]); ya.append((nn, cen))
# copas: arboles de jardin asomando por encima del cerco
te = zona.difference(unary_union([foot.buffer(1.35, quad_segs=2), calle.buffer(.55, quad_segs=2)])).intersection(al.buffer(5, quad_segs=2)); shapely.prepare(te); cop = []; oc = [Point(q).buffer(2.2) for q in hist]
for _ in range(9000):
    if len(cop) > (60 if PUEBLO else 130): break
    q = np.array([rng.uniform(X0, X1), rng.uniform(Y0, Y1)])
    if te.contains(Point(q)) and min([1e9] + [math.dist(q, c) for c in cop]) > 9 and not veto.intersects(Point(q).buffer(.6)) and not ocupa.intersects(Point(q).buffer(.6)) and not any(g.contains(Point(q)) for g in oc): cop.append(q); pon('copa', q, None, round(float(rng.uniform(.42, .72)), 2), round(float(rng.uniform(0, 6.28)), 2))
J['barrio'] = bar; J['bajadas'] = baj; json.dump(J, open(OUT, 'w'), ensure_ascii=False, separators=(',', ':')); print(ID, 'objetos', len(bar), cuenta, 'bajadas', len(baj))
