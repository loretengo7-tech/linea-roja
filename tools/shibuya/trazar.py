"""Arma un lugar de lugares.py a partir de datos abiertos: calles y agua del GSI, edificios de PLATEAU o del GSI, usos del suelo y senderos de OpenStreetMap.
Reemplaza a las etapas 1 a 3 (leer, suelo, vias) y deja tools/shibuya/autos/<id>.json con lo que en los otros barrios se escribe a mano (zona_<id>.py).
Uso: ZONA=<id> PYTHONPATH=<mapbox_vector_tile> python3 trazar.py <carpeta de traer.py con gsi.pkl> <trabajo>"""
import collections, json, math, os, pickle, random, sys
import numpy as np, shapely, shapely.affinity
from lxml import etree
from PIL import Image, ImageDraw
from scipy.interpolate import griddata
from scipy.ndimage import binary_closing, binary_fill_holes, distance_transform_edt, gaussian_filter, label, median_filter
from scipy.spatial import cKDTree
from shapely.geometry import LineString, MultiLineString, Point, Polygon, box, shape
from shapely.ops import linemerge, polygonize, unary_union
AQUI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, AQUI)
from lugares import L
ID = os.environ['ZONA']; C = L[ID]; SRC, W = sys.argv[1:3]; os.makedirs(W, exist_ok=True)
LAT, LON = C['lat'], C['lon']; MY, MX = 110950.0, 111320.0 * math.cos(math.radians(LAT))
V = (-480, -420, 480, 420); P = (-462, -402, 462, 402); G = 8.0; big = box(*V); CIUDAD = C['clase'] == 'ciudad'
rng = np.random.default_rng(sum(map(ord, ID))); random.seed(ID)


def parts(g):
    if g.is_empty: return []
    if g.geom_type == 'Polygon': return [g]
    return [x for y in getattr(g, 'geoms', []) for x in parts(y)]


def lineas(g):
    if g.is_empty: return []
    if g.geom_type in ('LineString', 'LinearRing'): return [LineString(g.coords)]
    return [x for y in getattr(g, 'geoms', []) for x in lineas(y)]


def pol(r):
    p = Polygon(r[0], [h for h in r[1:] if len(h) > 3]) if len(r[0]) > 3 else Polygon()
    return p if p.is_valid else p.buffer(0)


def limpia(g, r=.25, a=1.0): g = g.buffer(r, join_style='mitre').buffer(-2 * r, join_style='mitre').buffer(r, join_style='mitre').simplify(.12); return unary_union([q for q in parts(g) if q.area > a])


# ------------------------------------------------ OpenStreetMap
osm = etree.parse(f'{SRC}/mapa.osm', etree.XMLParser(huge_tree=True, resolve_entities=False, no_network=True)).getroot()
ND = {n.get('id'): ((float(n.get('lon')) - LON) * MX, (float(n.get('lat')) - LAT) * MY) for n in osm.iter('node') if n.get('lon')}
WAY, NOD, REL = {}, [], []
for e in osm:
    t = {x.get('k'): x.get('v') for x in e.iter('tag')}
    if e.tag == 'way': WAY[e.get('id')] = ([ND[x.get('ref')] for x in e.iter('nd') if x.get('ref') in ND], t)
    elif e.tag == 'node' and t: NOD.append((ND[e.get('id')], t))
    elif e.tag == 'relation' and t.get('type') == 'multipolygon': REL.append(([(m.get('ref'), m.get('role')) for m in e.iter('member') if m.get('type') == 'way'], t))
AREAS = [(Polygon(p).buffer(0), t) for p, t in WAY.values() if len(p) > 3 and p[0] == p[-1]]
for ms, t in REL:
    o = [LineString(WAY[r][0]) for r, k in ms if r in WAY and k != 'inner' and len(WAY[r][0]) > 1]; i = [LineString(WAY[r][0]) for r, k in ms if r in WAY and k == 'inner' and len(WAY[r][0]) > 1]
    if o:
        g = unary_union(list(polygonize(unary_union(o)))); g = g.difference(unary_union(list(polygonize(unary_union(i))))) if i else g
        if not g.is_empty: AREAS.append((g, t))
def zonas(**k): return unary_union([g for g, t in AREAS if any(t.get(a.replace('_', ':')) in b for a, b in k.items())] or [Polygon()]).intersection(big.buffer(80))

# ------------------------------------------------ mapa oficial del GSI
GS = pickle.load(open(f'{SRC}/gsi.pkl', 'rb'))
def trazos(capa, cods, **f):
    o = []
    for g, c, p in GS.get(capa, []):
        if p.get('ftCode') not in cods: continue
        for l in ([c] if g == 'LineString' else c if g == 'MultiLineString' else []):
            if len(l) > 1: o.append((LineString(l), p))
    return o
def planos(capa, cods=None):
    o = []
    for g, c, p in GS.get(capa, []):
        if cods and p.get('ftCode') not in cods: continue
        for q in ([c] if g == 'Polygon' else c if g == 'MultiPolygon' else []):
            q = pol(q)
            if not q.is_empty and q.area > .5: o.append((q, p.get('ftCode')))
    return o

# ------------------------------------------------ relieve
D = np.load(f'{SRC}/dem.npy').astype(float); D = D[(abs(D[:, 0]) < V[2] + 60) & (abs(D[:, 1]) < V[3] + 60)]
agua = limpia(unary_union([q for q, _ in planos('waterarea') + planos('lake')] + [g for g, t in AREAS if t.get('natural') == 'water' or t.get('waterway') == 'riverbank']).buffer(.3), .5, 30).intersection(big.buffer(40))
ANR = C.get('rio', 0)      # arroyos y canales que el mapa trae solo como linea
for p_, t in WAY.values():
    if t.get('waterway') in ('river', 'canal', 'stream') and len(p_) > 1 and not t.get('tunnel') and t.get('intermittent') != 'yes':
        l = LineString(p_)
        if not l.intersects(big): continue
        w_ = ANR if ANR and t['waterway'] == 'river' else {'river': 6.0, 'canal': 3.5, 'stream': 2.2}[t['waterway']]
        try: w_ = float(t.get('width', w_))
        except ValueError: pass
        l = l.difference(agua.buffer(1.0))
        if l.length > 12: agua = agua.union(l.buffer(w_ / 2))
if C.get('junta_agua'): agua = agua.buffer(C['junta_agua'], join_style=2).buffer(-C['junta_agua'], join_style=2)      # el mar partido por una linea del mapa vuelve a ser uno
AGUA_PAT = agua
autop = unary_union([LineString(p_).buffer(9) for p_, t in WAY.values() if t.get('highway') in ('motorway', 'motorway_link') and len(p_) > 1] or [Polygon()]).difference(unary_union([LineString(p_).buffer(6) for p_, t in WAY.values() if t.get('highway') in ('trunk', 'primary', 'secondary', 'tertiary', 'unclassified', 'residential') and len(p_) > 1] or [Polygon()])); shapely.prepare(autop)
w9 = agua.buffer(4.0); D = D[~shapely.contains_xy(w9, D[:, 0], D[:, 1])] if not agua.is_empty else D      # el agua no hunde las orillas
nx, ny = int((V[2] - V[0]) / G) + 1, int((V[3] - V[1]) / G) + 1; X, Y = np.meshgrid(V[0] + np.arange(nx) * G, V[1] + np.arange(ny) * G)
H = griddata(D[:, :2], D[:, 2], (X, Y), 'linear'); N_ = griddata(D[:, :2], D[:, 2], (X, Y), 'nearest'); H = np.where(np.isnan(H), N_, H); H = median_filter(H, 3 if np.ptp(H) > 40 else 5, mode='nearest')
H = gaussian_filter(H, 1.0 if np.ptp(H) > 40 else 1.6, mode='nearest'); BASE = C.get('cota', round(float(np.median(H[ny // 2 - 12:ny // 2 + 12, nx // 2 - 12:nx // 2 + 12])), 1)); H -= BASE
def ht(x, y):
    x, y = np.asarray(x, float), np.asarray(y, float); fx = np.clip((x - V[0]) / G, 0, nx - 1.000001); fy = np.clip((y - V[1]) / G, 0, ny - 1.000001); i, j = fx.astype(int), fy.astype(int); u, v = fx - i, fy - j; a, b, c, d = H[j, i], H[j, i + 1], H[j + 1, i], H[j + 1, i + 1]
    return np.where(u >= v, a + (b - a) * u + (d - b) * v, a + (d - c) * u + (c - a) * v)
print(ID, 'cota', BASE, 'desnivel', H.min().round(1), H.max().round(1), 'agua m2', int(agua.intersection(big).area))

# ------------------------------------------------ calles: eje y ancho del GSI
orilla = [l for l, _ in trazos('road', (2201, 2203, 2204, 2221, 2223))]; OT = shapely.STRtree(orilla) if orilla else None
peat_osm = unary_union([LineString(p).buffer(4) for p, t in WAY.values() if t.get('highway') in ('pedestrian',) and len(p) > 1] or [Polygon()])
CLASE = collections.defaultdict(list)
for p, t in WAY.values():
    if t.get('highway') in ('trunk', 'primary', 'secondary', 'tertiary', 'unclassified', 'residential', 'trunk_link', 'primary_link', 'living_street') and len(p) > 1 and not t.get('tunnel') and int(float(t.get('layer', '0') or 0)) < 1: CLASE[t['highway']].append(LineString(p))
gran = unary_union([LineString(l.coords).buffer(7) for k in ('trunk', 'primary', 'secondary', 'tertiary', 'trunk_link', 'primary_link') for l in CLASE[k]] or [Polygon()]); shapely.prepare(gran)
media = unary_union([l.buffer(5) for l in CLASE['unclassified']] or [Polygon()]); shapely.prepare(media)
RNK = {0: 2.8, 1: 4.4, 2: 7.5, 3: 15.0, 4: 22.0, 5: 5.0, 6: 5.0}
def ancho(l, r):
    """Ancho total de la calle: distancia del eje a sus orillas."""
    base = RNK.get(r, 4.0)
    if OT is None: return base
    lo, hi = {0: (2.0, 3.4), 1: (3.0, 5.6), 2: (5.4, 13.0), 3: (12.0, 20.0), 4: (18.0, 44.0)}.get(r, (3, 8)); m = []
    for s in np.arange(.5, max(l.length, 1), 6.0):
        a, b = np.array(l.interpolate(max(s - .5, 0)).coords[0]), np.array(l.interpolate(min(s + .5, l.length)).coords[0]); u = b - a; n = np.linalg.norm(u)
        if n < 1e-6: continue
        u /= n; c = (a + b) / 2; v = np.array([-u[1], u[0]]); tot = 0
        for sg in (1, -1):
            ray = LineString([c + v * sg * .4, c + v * sg * hi * .62]); q = [ray.intersection(orilla[j]).distance(Point(c)) for j in OT.query(ray, 'intersects')]
            if q: tot += min(q)
            else: tot = 0; break
        if tot: m.append(tot)
    return float(np.clip(np.median(m), lo, hi)) if len(m) > 1 else base
CAL = []      # [linea, ancho total, tipo]
for l, p in trazos('road', (2701, 2702, 2703, 2711, 2712, 2713)):
    if not l.intersects(big.buffer(30)) or autop.contains(l.interpolate(.5, normalized=True)) and autop.intersection(l).length > .6 * l.length: continue
    r = p.get('rnkWidth', 1); k = p['ftCode']; CAL.append([l, ancho(l, r), 'privada' if k in (2711, 2712, 2713) else 'calle', r])
for a_, q_ in C.get('calles', []): CAL.append([LineString(q_), a_, 'calle', 2])      # camino de acceso que se agrega a mano (Oze: en la realidad se llega caminando)
SEND = [[l, 2.2, 'sendero', 0] for l, p in trazos('road', (2721, 2722, 2723))] + [[l, max(2.4, RNK[p.get('rnkWidth', 0)] - .6), 'escalera', 0] for l, p in trazos('road', (2731, 2732))]
gs_ = unary_union([l.buffer(4) for l, *_ in SEND if _[1] == 'escalera'] or [Polygon()]); cal_ = unary_union([l.buffer(max(a / 2, 2.0)) for l, a, *_ in CAL]); shapely.prepare(cal_)
for p, t in WAY.values():
    k = t.get('highway')
    if len(p) < 2 or t.get('tunnel') or t.get('indoor') == 'yes' or k not in ('steps', 'path', 'footway', 'track', 'pedestrian') or t.get('area') == 'yes' or t.get('footway') in ('sidewalk', 'crossing') or t.get('level', '0')[:1] == '-' or (t.get('layer') or '0')[:1] == '-': continue
    l = LineString(p)
    if not l.intersects(big) or (k != 'pedestrian' and l.intersection(cal_).length > l.length * .55): continue
    if int(float(t.get('layer', '0') or 0)) > 0 and t.get('bridge') and CIUDAD: continue
    SEND.append([l, 2.6 if k == 'steps' else 4.5 if k == 'pedestrian' else 2.0, {'steps': 'escalera', 'pedestrian': 'peatonal', 'footway': 'peatonal' if CIUDAD else 'sendero'}.get(k, 'sendero'), 0])
plazas = unary_union([g for g, t in AREAS if t.get('highway') in ('pedestrian', 'footway') and t.get('area') == 'yes' or t.get('place') == 'square'] or [Polygon()]).intersection(big)
MIN_V = 8.0 if CIUDAD else 5.0
def rueda(l, a, t, r):
    """Por aca circulan autos."""
    if t != 'calle' or l.intersection(peat_osm).length > l.length * .5: return False
    m = l.interpolate(.5, normalized=True)
    return a >= MIN_V + 1.5 or (C.get('casa') in ('gassho', 'ryokan', 'kaya') and a >= 3.7) or (a >= 4.2 and gran.contains(m)) or (not CIUDAD and (a >= 5.0 or media.contains(m) and a >= 3.4))
veh = [(l, max(a, 6.4 if not CIUDAD else 7.4)) for l, a, t, r in CAL if rueda(l, a, t, r)]
vereda = lambda a: 0. if a < 9 else float(np.clip(.17 * a, 1.6, 4.6))
calzada = unary_union([l.buffer(a / 2 - vereda(a)) for l, a in veh]).buffer(3.4).buffer(-3.4)      # las dos manos de una avenida quedan en una sola calzada
calzada = unary_union([Polygon(q.exterior, [h for h in q.interiors if Polygon(h).area > 420]) for q in parts(calzada)]); larga = calzada.intersection(big.buffer(60)); calzada = calzada.intersection(big.buffer(20))
espacio = unary_union([l.buffer(a / 2 + (1.2 if CIUDAD and a >= 9 else 0)) for l, a in veh] + [calzada.buffer(.2)])
print('calles', len(CAL), 'con autos', len(veh), 'calzada m2', int(calzada.area))

# ------------------------------------------------ grafo del transito: esqueleto de la calzada
S = 1.0; gx, gy = int(V[2] - V[0]) + 120, int(V[3] - V[1]) + 120; O = np.array([V[0] - 60., V[1] - 60.])
def raster(g):
    im = Image.new('1', (gx, gy)); d = ImageDraw.Draw(im)
    for q in sorted(parts(g), key=lambda q: -Polygon(q.exterior).area):      # de afuera hacia adentro: el hueco de una no borra la que esta en el medio
        d.polygon([tuple(p - O) for p in np.array(q.exterior.coords)[:, :2]], fill=1)
        for h in q.interiors: d.polygon([tuple(p - O) for p in np.array(h.coords)[:, :2]], fill=0)
    return np.array(im.convert('L')) > 0
from skimage.morphology import skeletonize
import networkx as nx_
MR = raster(larga); MR[:2] = MR[-2:] = 0; MR[:, :2] = MR[:, -2:] = 0; sk = skeletonize(MR)
# El eje se corta justo en el borde: si se saca de una calzada cortada ahi, la punta se dobla hacia la esquina.
sk[:61] = sk[-61:] = 0; sk[:, :61] = sk[:, -61:] = 0; sk = label(sk, np.ones((3, 3)))[0]; sk = np.isin(sk, [i for i, n in enumerate(np.bincount(sk.ravel())) if i and n > 12]); yy, xx = np.nonzero(sk); idx = {(a, b): i for i, (a, b) in enumerate(zip(yy, xx))}; g = nx_.Graph()
for (a, b), i in idx.items():
    for da, db in ((0, 1), (1, -1), (1, 0), (1, 1)):
        j = idx.get((a + da, b + db))
        if j is not None: g.add_edge(i, j, w=math.hypot(da, db))
XY = np.column_stack((xx, yy)) + O + .5; J = [n for n in g if g.degree(n) != 2]
jg = g.subgraph([n for n in g if g.degree(n) > 2]); grupo = {n: k for k, c in enumerate(nx_.connected_components(jg)) for n in c}; ng = len(set(grupo.values()))
for n in J:
    if n not in grupo: grupo[n] = ng; ng += 1
cen = {k: XY[[n for n in grupo if grupo[n] == k]].mean(0) for k in range(ng)}
M = nx_.MultiGraph(); M.add_nodes_from(range(ng)); vis = set()
for n in grupo:
    for m in list(g[n]):
        if m in grupo and grupo[m] == grupo[n] or (n, m) in vis: continue
        path = [n, m]
        while path[-1] not in grupo:
            z = [q for q in g[path[-1]] if q != path[-2]]
            if not z: break
            path.append(z[0])
        if path[-1] not in grupo: continue
        vis.add((path[-1], path[-2])); vis.add((n, m)); M.add_edge(grupo[n], grupo[path[-1]], p=XY[path])
def largo(e): return LineString(e).length if len(e) > 1 else 0
borde = lambda c: min(c[0] - V[0], V[2] - c[0], c[1] - V[1], V[3] - c[1])
for vuelta in range(6):
    for a, b, k, d in list(M.edges(keys=True, data=True)):      # puntas cortas del esqueleto y lazos
        if not M.has_edge(a, b, k): continue
        ln = largo(d['p'])
        if a == b: M.remove_edge(a, b, k); continue
        for q in (a, b):
            if M.degree(q) == 1 and borde(cen[q]) > 3 and ln < (26 if borde(cen[q]) > 25 else 60) and M.has_edge(a, b, k): M.remove_edge(a, b, k)
    for a, b, k, d in sorted(M.edges(keys=True, data=True), key=lambda e: largo(e[3]['p'])):      # cruces pegados: uno solo
        if M.has_edge(a, b, k) and a != b and largo(d['p']) < 17 and not any(M.degree(q) == 1 and borde(cen[q]) < 4 for q in (a, b)):
            cen[a] = (cen[a] + cen[b]) / 2; M.remove_edge(a, b, k)
            for x, y, k2, d2 in list(M.edges(b, keys=True, data=True)): M.remove_edge(x, y, k2); M.add_edge(a, y if x == b else x, p=d2['p'])
            M.remove_node(b)
    M.remove_nodes_from([n for n in list(M) if M.degree(n) == 0])
    for n in list(M):      # un codo no es un cruce
        if M.degree(n) == 2:
            (a, b, k1, d1), (c, e, k2, d2) = list(M.edges(n, keys=True, data=True)) if len(list(M.edges(n))) == 2 else ((None,) * 4, (None,) * 4)
            if a is None: continue
            o1, o2 = (b if a == n else a), (e if c == n else c)
            if o1 == o2 or o1 == n or o2 == n: continue
            p1, p2 = d1['p'], d2['p']
            if np.hypot(*(p1[0] - cen[n])) < np.hypot(*(p1[-1] - cen[n])): p1 = p1[::-1]
            if np.hypot(*(p2[0] - cen[n])) > np.hypot(*(p2[-1] - cen[n])): p2 = p2[::-1]
            if borde(cen[n]) < 3: continue
            M.remove_node(n); M.add_edge(o1, o2, p=np.vstack([p1, p2]))
for a, b, k, d in list(M.edges(keys=True, data=True)):      # colitas contra el borde
    if math.hypot(*(np.array(cen[a]) - cen[b])) < 12 and 1 in (M.degree(a), M.degree(b)): M.remove_edge(a, b, k)
M.remove_nodes_from([n for n in list(M) if M.degree(n) == 0])
if len(M):      # queda la red mas larga, y las que salen al campo: afuera las une el camino que rodea el lugar
    tot = lambda c: sum(largo(d['p']) for *_, d in M.subgraph(c).edges(data=True)); CC = sorted(nx_.connected_components(M), key=tot, reverse=True)
    peatonal = {'shirakawa': [(-149.5, -418.5)]}.get(os.environ.get('ZONA', ''), [])      # la calle del medio de la aldea queda para caminar: ahi dan los locales
    CC = [c for c in CC if not any(math.hypot(cen[q][0] - x, cen[q][1] - y) < 12 for q in c for x, y in peatonal)]
    M = M.subgraph(set(CC[0]).union(*[c for c in CC[1:] if tot(c) > 140 and any(M.degree(q) == 1 and borde(cen[q]) < 4 for q in c)])).copy()
N, E, WID, NOM = {}, [], {}, {}
nombre = {}
for i, n in enumerate(M): fuera = M.degree(n) == 1 and borde(cen[n]) < 4; nombre[n] = f"{'e_' if fuera else 'n'}{i}"; c = np.clip(cen[n], (V[0] + 1, V[1] + 1), (V[2] - 1, V[3] - 1)); N[nombre[n]] = [round(float(q), 1) for q in c]
VL = [(l, a) for l, a in veh]; VT = shapely.STRtree([l for l, _ in VL])
ROM = [(LineString(p), t.get('name:en') or t.get('name:ja-Latn') or t.get('name:ja_rm')) for p, t in WAY.values() if t.get('highway') and len(p) > 1 and (t.get('name:en') or t.get('name:ja-Latn') or t.get('name:ja_rm'))]
import re
def limpio(s):
    if re.search(r'Expressway|Loop|Route \d|^\d|Tunnel|Bypass', s): return ''
    s = re.sub(r'\s+(Street|Avenue|St\.?|Ave\.?|Road)$', '-dori', s.strip()); s = re.sub(r'[\s-]*(Doori|Dōri|dōri|Dori|dori|Dôri|dôri)$', '-dori', s); s = re.sub(r'(-dori)+$', '-dori', s); return re.sub(r'(?<=[a-zōū])(dori|dōri)$', '-dori', s)[:34]
pares = set()
for a, b, d in M.edges(data=True):
    p = d['p']
    if np.hypot(*(p[0] - cen[a])) > np.hypot(*(p[-1] - cen[a])): p = p[::-1]
    l = LineString(np.vstack([cen[a], p, cen[b]])); n = max(2, int(l.length / 22)); via = [[round(float(q), 1) for q in l.interpolate(k / n, normalized=True).coords[0]] for k in range(1, n)]; via = [q for q in via if borde(q) > 2]
    if frozenset((a, b)) in pares:      # dos calles entre los mismos cruces: el grafo las distingue con un nodo en el medio
        k = f'm{len(N)}'; c = l.interpolate(.5, normalized=True).coords[0]; N[k] = [round(q, 1) for q in c]; h = len(via) // 2; tramos = [(nombre[a], k, via[:h]), (k, nombre[b], via[h + 1:])]
    else: tramos = [(nombre[a], nombre[b], via)]
    pares.add(frozenset((a, b)))
    s = [np.median([VL[j][1] for j in VT.query(l.interpolate(q, normalized=True).buffer(6), 'intersects')] or [8]) for q in (.25, .5, .75)]; at = float(np.median(s)); w = max(6.0, at - 2 * vereda(at))
    m_ = [t for q, t in ROM if q.distance(l.interpolate(.5, normalized=True)) < 7]; nm = collections.Counter(m_).most_common(1)[0][0] if m_ else ''
    for x, y, v in tramos: E.append((x, y, v)); WID[(x, y)] = round(max(w, 7.0) if w > 6.6 or gran.contains(l.interpolate(.5, normalized=True)) else w, 1); NOM[f'{x}-{y}'] = limpio(nm)
print('cruces', len(N), 'tramos', len(E), 'salidas', sum(k.startswith('e_') for k in N), 'km', round(sum(largo(d['p']) for *_, d in M.edges(data=True)) / 1000, 2))

# ------------------------------------------------ edificios
import techos, hitos
TIENE = os.path.exists(f'{W}/datos.pkl') and os.path.exists(f'{W}/plateau'); bld, road, bridge, far = pickle.load(open(f'{W}/datos.pkl', 'rb')) if TIENE else ([], [], [], [])
sub_ = 0
for b in bld:      # muchas maquetas traen la base de los edificios en la cota cero y no en el terreno (Kioto, Kanazawa, Kamakura...): quedaban enterrados
    xy_ = b['foot'][0][0]; t_ = float(ht(xy_[:, 0], xy_[:, 1]).min()) + BASE; L_ = b['lod1'] or b['wall'] + b['roof'] + b['under']; z_ = min((r[:, 2].min() for r, _ in L_), default=t_); dz = t_ - z_ if abs(t_ - z_) > 2.5 else 0.
    if dz: sub_ += 1; [b.__setitem__(k, [(r + [0, 0, dz], [h + [0, 0, dz] for h in hs]) for r, hs in b[k]]) for k in ('lod1', 'wall', 'roof', 'under')]
    b['foot'] = [(np.column_stack((r[:, :2], np.full(len(r), z_ + dz))), [np.column_stack((h[:, :2], np.full(len(h), z_ + dz))) for h in hs]) for r, hs in b['foot']]
if bld: print('edificios llevados al nivel del terreno', sub_, 'de', len(bld)); far = [(r, h, float(ht(*r[:, :2].mean(0))) + BASE if abs(float(ht(*r[:, :2].mean(0))) + BASE - z) > 6 else z) for r, h, z in far]
if not TIENE:
    Q = planos('building'); U = {}
    for c in (3101, 3102, 3103, 3111):      # el mosaico repite y corta lo que cae en el borde de cada baldosa: se junta solo lo que se pisa, no las casas pegadas
        A_ = sorted([q for q, k in Q if k == c], key=lambda q: -q.area); T_ = shapely.STRtree(A_) if A_ else None; pa = list(range(len(A_)))
        def raiz(i):
            while pa[i] != i: i = pa[i]
            return i
        if T_ is not None:
            I_, J_ = T_.query(np.array(A_), 'intersects')
            for i, j in zip(I_, J_):
                if i < j and A_[i].intersection(A_[j]).area > .35 * A_[j].area: pa[raiz(int(j))] = raiz(int(i))
        gr = collections.defaultdict(list)
        for i in range(len(A_)): gr[raiz(i)].append(A_[i])
        U[c] = [g for v in gr.values() for g in parts(unary_union(v))]
    piso = {}
    for g_, t in AREAS:
        if t.get('building:levels') and t.get('building'):
            try: piso[len(piso)] = (g_, float(t['building:levels'].split(';')[0]))
            except ValueError: pass
    PT = shapely.STRtree([q[0] for q in piso.values()]) if piso else None
    for c, l in U.items():
        for q in l:
            if q.area < 9 or not q.intersects(big.buffer(20)): continue
            n = None
            if PT is not None:
                h_ = [piso[j][1] for j in PT.query(q.representative_point(), 'intersects')]; n = h_[0] if h_ else None
            if n is None: n = 1 if q.area < 34 or c == 3111 else {3101: rng.choice([2, 2, 2, 2, 1, 2, 3 if q.area > 90 else 2]), 3102: rng.choice([2, 3, 3, 4, 5]), 3103: rng.choice([6, 7, 9])}[c]
            q = q.simplify(.25); xy = np.array(q.exterior.coords); z = float(ht(xy[:, 0], xy[:, 1]).min()) + BASE
            bld.append(dict(foot=[(np.column_stack((xy, np.full(len(xy), z))), [])], h=float(3.0 * n + (.6 if c == 3101 else 1.2)), n=int(n), firme=c in (3102, 3103), use='411' if c in (3101, 3111) else '402', roof=[], wall=[], under=[], lod1=[], id=f'g{len(bld)}'))
for x_, y_, a_, b_, g_ in C.get('casitas', []):      # refugios y casas que el mapa no trae: [x, y, largo, ancho, giro]
    q_ = shapely.affinity.rotate(box(x_ - a_ / 2, y_ - b_ / 2, x_ + a_ / 2, y_ + b_ / 2), g_, 'center'); xy_ = np.array(q_.exterior.coords); z_ = float(ht(xy_[:, 0], xy_[:, 1]).min()) + BASE
    bld.append(dict(foot=[(np.column_stack((xy_, np.full(len(xy_), z_))), [])], h=6.6, n=2, firme=False, use='411', roof=[], wall=[], under=[], lod1=[], id=f'm{len(bld)}'))
des = hitos.despeja(ID); VIAS = hitos.vias(WAY, V); riel = unary_union([LineString([(a, -b) for a, b in l]).buffer(1.9) for _, l in VIAS] or [Polygon()]); saca = unary_union([des, riel.buffer(-.7)]); n_ = len(bld); bld = [b for b in bld if not (lambda q: not q.is_empty and (q.intersection(saca).area > .12 * q.area or q.intersection(des).area > 4))(pol([b['foot'][0][0][:, :2]]))] if not saca.is_empty else bld; print('despejados por monumentos y vias', n_ - len(bld), 'vias', len(VIAS))
if C.get('escuela'):      # la escuela del pueblo: un edificio largo de madera de dos pisos, con patio al frente, sobre la calle mas plana y cerca del centro
    libre_ = unary_union([agua.buffer(2), riel, des, calzada.buffer(.2)]); shapely.prepare(libre_); fb_ = [pol([b['foot'][0][0][:, :2]]) for b in bld]; TB_ = shapely.STRtree(fb_); ew, ed = 25.4, 14.2; mej = None
    for pat, des_, toc_ in ((7.0, 2.2, 3), (4.0, 3.4, 5), (2.5, 4.6, 8)):      # en la costa con montaña no hay tanto lugar plano: patio mas chico y muro de contencion
        if mej: break
        for l_, a_, t_, r_ in CAL:
            if a_ < 3.2: continue
            for s_ in np.arange(6, l_.length - 6, 5.0):
                p0, p1 = (np.array(l_.interpolate(s_ + k).coords[0]) for k in (-3, 3)); u_ = (p1 - p0) / max(np.linalg.norm(p1 - p0), 1e-6); c_ = (p0 + p1) / 2
                if abs(c_[0]) > 330 or abs(c_[1]) > 280 or calzada.distance(Point(c_)) > 1: continue      # sobre una calle, no sobre un sendero suelto
                for sg in (1, -1):
                    n_ = np.array([-u_[1], u_[0]]) * sg; f0 = c_ + n_ * (a_ / 2 + 1.0); f1 = f0 + n_ * pat; rec = lambda q, w, d: Polygon([q - u_ * w / 2, q + u_ * w / 2, q + u_ * w / 2 + n_ * d, q - u_ * w / 2 + n_ * d])
                    R_ = rec(f1, ew, ed); T_ = rec(f0, ew, pat + ed)
                    if libre_.intersects(T_): continue
                    cx = np.array(T_.exterior.coords); desn = float(np.ptp(ht(cx[:, 0], cx[:, 1]))); toca = [j for j in TB_.query(T_, 'intersects') if fb_[j].intersects(T_)]
                    if desn > des_ or len(toca) > toc_: continue
                    bo_ = np.array([f1 - n_ * .9 + u_ * k_ for k_ in np.linspace(-ew / 2, ew / 2, 9)]); fr_ = ht(bo_[:, 0], bo_[:, 1])
                    if np.ptp(fr_) > .42: continue      # la puerta y las ventanas van todas al mismo nivel
                    nota = np.hypot(*c_) + len(toca) * 45 + desn * 60
                    if mej is None or nota < mej[0]: mej = (nota, R_, rec(f0 - n_ * 1.2, ew, pat + 1.2), toca, float(fr_.max()))
    if mej:
        _, R_, PAT_, toca, zf_ = mej; bld = [b for j, b in enumerate(bld) if j not in set(toca)]; xy_ = np.array(R_.exterior.coords); z_ = zf_ + .1 + BASE; plazas = plazas.union(PAT_)
        bld.append(dict(foot=[(np.column_stack((xy_, np.full(len(xy_), z_))), [])], h=6.6, n=2, firme=False, use='422', roof=[], wall=[], under=[], lod1=[], id='escuela')); print('escuela en', R_.centroid.coords[0], 'saca', len(toca))
    else: print('SIN LUGAR para la escuela')
sitio = unary_union([espacio, calzada]).buffer(1.5); shapely.prepare(sitio)
ALTAS = set()
if C['casa'] == 'kaya':      # los techos de paja llegan casi al piso: los negocios van en casas de madera de dos plantas, en las puntas de la calle
    for LEJ in (13, 24, 38):
        q_ = [(b['id'], pol([b['foot'][0][0][:, :2]])) for b in bld]; q_ = [(i, f) for i, f in q_ if 60 < f.area < 420 and f.distance(calzada) < LEJ and max(abs(f.centroid.x) / 420, abs(f.centroid.y) / 360) < 1]
        if len(q_) > C.get('negocios', 11) + 3: break
    ALTAS = {i for i, _ in sorted(q_, key=lambda t: float(np.ptp(ht(*np.array(t[1].buffer(1.5).envelope.exterior.coords).T))) * 40 + t[1].distance(calzada) * 3 - np.hypot(t[1].centroid.x, t[1].centroid.y) * .12)[:C.get('negocios', 11)]}
    for i, f in q_:      # patio de lajas entre la casa y la calle
        if i in ALTAS: g_, h_ = shapely.ops.nearest_points(f.centroid, calzada); plazas = plazas.union(unary_union([f.buffer(2.6, join_style='mitre'), LineString([g_, h_]).buffer(3.4)]).difference(agua.buffer(.6)).difference(unary_union([k for j, k in q_ if j != i]).buffer(.1)))
    print('casas altas para negocios', len(ALTAS), 'de', len(q_))
TIENDA = [(p, t) for p, t in NOD if 'shop' in t or t.get('amenity') in ('restaurant', 'cafe', 'bar', 'fast_food', 'pub')]; tt = cKDTree([p for p, _ in TIENDA]) if TIENDA else None
CASA = C['casa']; nt = 0
for b in bld:
    f = pol([b['foot'][0][0][:, :2]]); b['est'] = None
    if f.is_empty or techos.partes(f) == [] or min(r[3] for r in techos.partes(f)[:1]) < 1.7: b['lod1'] = b['lod1'] or techos.caja(f, b['foot'][0][0][:, 2].min(), 2.4) if not f.is_empty else []; continue
    c = f.centroid; h = b['h']; bajo = h < 11.5 and f.area < 900 and not b.get('firme'); templo = any(False for _ in ()); cerca = tt is not None and tt.query([c.x, c.y])[0] < 16
    if b['wall'] and (CIUDAD or h > 13 or f.area > 700): continue      # PLATEAU ya trae su techo
    if not bajo: 
        if not b['wall'] and not b['lod1']: b['lod1'] = techos.caja(f, b['foot'][0][0][:, 2].min(), h)
        continue
    z = float(min(b['foot'][0][0][:, 2].min(), ht(*np.array(f.exterior.coords).T).min() + BASE)); casa = CASA
    if b['id'] in ALTAS or b['id'] == 'escuela': casa = 'machiya'; b['n'] = 2; cerca = True
    if casa == 'moderna': casa = 'casa'
    if casa in ('machiya', 'ryokan') and rng.random() < .22 and not cerca: casa = 'casa'
    if casa == 'machiya' and b['id'] not in ALTAS and b['id'] != 'escuela' and rng.random() < (.16 if ID != 'furukawa' else .3): casa = 'kura'
    if casa == 'puerto': casa = 'kura' if f.area > 180 and rng.random() < .7 else 'casa'
    if casa in ('gassho', 'kaya') and (f.area < 60 or f.area > 420): casa = 'cobertizo' if f.area < 60 else 'casa'
    if casa == 'funaya' and (f.area < 45 or f.distance(agua) > 14): casa = 'casa'
    b['wall'], b['roof'], b['under'], b['est'], nf = techos.casa(f, z, b.get('n', max(1, round(h / 3.0))), casa, rng, sitio); b['lod1'] = []; nt += 1
    nf = np.array(nf.exterior.coords); b['foot'] = [(np.column_stack((nf, np.full(len(nf), z))), [])]
    b['h'] = max(float(r[:, 2].max()) for r, _ in b['roof']) - z
if C.get('tapa'): bld = [b for b in bld if True]
foot = unary_union([pol([b['foot'][0][0][:, :2]]) for b in bld]).buffer(0)
print('edificios', len(bld), 'con techo japones', nt, 'mas alto', round(max([b['h'] for b in bld] or [0])))
pickle.dump((bld, [], bridge, far), open(f'{W}/datos.pkl2', 'wb'))

# ------------------------------------------------ suelo
solid = foot.buffer(-.35, join_style='mitre').simplify(.2)
calzada = limpia(calzada.intersection(big).difference(foot.buffer(.15)), .12, 6)
call = unary_union([l.buffer(a / 2) for l, a, t, r in CAL if not rueda(l, a, t, r)]); sendp = {k: unary_union([l.buffer(a / 2) for l, a, t, r in SEND if t == k] or [Polygon()]) for k in ('sendero', 'escalera', 'peatonal')}
rio = agua.intersection(big)
vered = espacio.union(plazas).intersection(big).difference(calzada).difference(foot.buffer(.05)); vered = unary_union([q for q in parts(limpia(vered, .15, 3))])
vered = vered.difference(rio.buffer(-.5).difference(unary_union([l.buffer(a / 2 + 1.5) for l, a in veh])))
resto = unary_union([call, *sendp.values(), peat_osm.buffer(-.5)]).intersection(big).difference(unary_union([calzada, vered])).difference(foot.buffer(.1)); resto = limpia(resto, .1, 3)
asphalt = unary_union([calzada, resto]).buffer(.05).buffer(-.05)
puentes = unary_union([asphalt, vered]).buffer(.6); bajo = rio.intersection(puentes); rio = rio.difference(puentes).difference(foot.buffer(.4)).buffer(-.8).buffer(.8); rio = unary_union([q for q in parts(rio) if q.area > 40]).simplify(.3)
capas = {10: unary_union([sendp['peatonal'], peat_osm.buffer(-.5)]).intersection(resto), 18: sendp['escalera'].intersection(resto), 19: sendp['sendero'].intersection(resto).difference(sendp['escalera'])}
capas[10] = capas[10].difference(unary_union([capas[18], capas[19]]))
libre = big.difference(unary_union([asphalt, vered, solid, rio]))
# que crece en lo que queda: simbolos del mapa oficial, usos de OpenStreetMap y pendiente
VEG = {6311: 'arroz', 6312: 'campo', 6313: 'campo', 6314: 'campo', 6321: 'bosque', 6322: 'bosque', 6323: 'bambu', 6327: 'pasto', 6301: 'pasto'}
sim = [(c, VEG[p['ftCode']]) for g_, c, p in GS.get('symbol', []) if g_ == 'Point' and p.get('ftCode') in VEG]
Q = 4.0; X4, Y4 = np.meshgrid(np.arange(V[0] + 2, V[2], Q), np.arange(V[1] + 2, V[3], Q)); den = np.zeros(X4.shape, 'U7'); den[:] = ''
R4 = lambda g_: shapely.contains_xy(g_, X4, Y4) if not g_.is_empty else np.zeros(X4.shape, bool)
RURAL = CASA in ('gassho', 'ryokan', 'kaya') and ID != 'kinosaki'; lejos = ~R4(foot.buffer(5 if RURAL else 15)); pend = np.hypot(*np.gradient(ht(X4, Y4), Q)); L4 = R4(libre)
if sim:
    ts = cKDTree([c for c, _ in sim]); ds, js = ts.query(np.column_stack((X4.ravel(), Y4.ravel()))); que = np.array([k for _, k in sim])[js].reshape(X4.shape); den = np.where(lejos & (ds.reshape(X4.shape) < 130), que, den)
den = np.where(lejos & (den == '') & (not CIUDAD), 'pasto', den); den = np.where((pend > .42) & ~R4(foot.buffer(5)), 'bosque', den)
for g_, k in ((zonas(landuse=('forest',), natural=('wood', 'scrub')), 'bosque'), (zonas(landuse=('farmland', 'orchard')), 'arroz' if not CIUDAD and not C.get('nieve', 0) > 2 else 'campo'), (zonas(leisure=('park', 'garden', 'pitch'), landuse=('grass', 'recreation_ground', 'religious', 'cemetery', 'flowerbed', 'village_green', 'meadow'), natural=('grassland', 'heath'), amenity=('place_of_worship',)), 'parque')):
    den = np.where(R4(g_.buffer(.5)) & (den != 'bosque' if k == 'parque' else True), k, den)
if C.get('bambu'): den = np.where(R4(Polygon(C['bambu'])) & ~R4(foot.buffer(3)), 'bambu', den)
den = np.where(L4, den, '')
def malla4(m):
    m = binary_closing(m, iterations=1) & (L4 | m); r = []
    for j in range(m.shape[0]):
        i = 0
        while i < m.shape[1]:
            if m[j, i]:
                k = i
                while k < m.shape[1] and m[j, k]: k += 1
                r.append(box(V[0] + i * Q, V[1] + j * Q, V[0] + k * Q, V[1] + (j + 1) * Q)); i = k
            i += 1
    g_ = unary_union(r).buffer(2.2).buffer(-3.2).buffer(1.6).simplify(1.0) if r else Polygon(); return unary_union([q for q in parts(g_.intersection(libre).difference(foot.buffer(.8))) if q.area > 24])
bosque = malla4((den == 'bosque') | (den == 'bambu')); arroz = malla4(den == 'arroz').difference(bosque); parque = malla4((den == 'parque') | (den == 'pasto') | (den == 'campo')).difference(unary_union([bosque, arroz]))
verde = unary_union([bosque, parque]); capas[17] = arroz
lots = libre.difference(unary_union([verde, arroz])); lots = unary_union([q for q in parts(lots.buffer(-.05).buffer(.05)) if q.area > .5])
# arboles: tupido en el monte (sobre todo cerca de donde se camina), sueltos en los parques, y los que figuran en el mapa
paso = unary_union([asphalt, vered]); shapely.prepare(paso); arb = []
def siembra(g_, d, tipo, tope, alto=(.85, 1.35)):
    n = 0; g_ = g_.buffer(-1.0); b = g_.bounds
    if g_.is_empty: return
    p = np.column_stack((rng.uniform(b[0], b[2], int((b[2] - b[0]) * (b[3] - b[1]) / d ** 2 * 3)), rng.uniform(b[1], b[3], int((b[2] - b[0]) * (b[3] - b[1]) / d ** 2 * 3)))); p = p[shapely.contains_xy(g_, p[:, 0], p[:, 1])]; dead = np.zeros(len(p), bool); tk = cKDTree(p) if len(p) else None
    dist = shapely.distance(shapely.points(p), paso) if len(p) else []
    for i in np.argsort(np.where(np.array(dist) < 28, 0, dist) + rng.uniform(0, 12, len(p))) if len(p) else []:
        if dead[i]: continue
        dead[tk.query_ball_point(p[i], d * rng.uniform(.8, 1.3) * (1 if dist[i] < 40 else 1.5))] = True; arb.append((float(p[i][0]), float(p[i][1]), float(rng.uniform(0, 6.28)), float(rng.uniform(*alto)), tipo)); n += 1
        if n >= tope: break
bambu = malla4(den == 'bambu').intersection(bosque); siembra(bambu, 3.2 if not C.get('bambu') else 2.5, 3, 400 if not C.get('bambu') else 1500); siembra(bosque.difference(bambu), 6.4, 1, 1500, (.9, 1.5)); siembra(parque, 11.0, 2, 420, (.75, 1.15))
lib2 = unary_union([lots, parque, vered]).buffer(-.3); shapely.prepare(lib2)
for p, t in NOD:
    if t.get('natural') == 'tree' and lib2.contains(Point(p)): arb.append((*p, float(rng.uniform(0, 6.28)), float(rng.uniform(.6, .9)), 2))
for p, t in WAY.values():
    if t.get('natural') == 'tree_row' and len(p) > 1:
        l = LineString(p)
        for s in np.arange(2, l.length, 8.0):
            q = l.interpolate(s)
            if lib2.contains(q): arb.append((q.x, q.y, float(rng.uniform(0, 6.28)), float(rng.uniform(.6, .85)), 2))
nada = unary_union([des, riel.buffer(1.5)]); shapely.prepare(nada); arb = [a for a in arb if not nada.contains(Point(a[:2]))]
# la copa tampoco entra en casas ni monumentos: si no hay lugar el arbol es mas chico, y si ni asi entra, no va
def poda(L):
    fp_ = [pol([b['foot'][0][0][:, :2]]) for b in bld]; t_ = shapely.STRtree(fp_); o = []; R_ = {1: 3.9, 2: 4.5, 3: 1.6}
    for a in L:
        p_ = Point(a[:2]); d_ = min([fp_[j].distance(p_) for j in t_.query(p_.buffer(R_[a[4]] * a[3] + .8), 'intersects')] + ([des.distance(p_)] if not des.is_empty else [99.])) - .7      # .7: lo que vuela el alero
        k_ = min(a[3], d_ / R_[a[4]])
        if k_ >= (.5 if a[4] != 3 else .8): o.append((*a[:3], float(k_), a[4]))
    print('arboles sin lugar para la copa', len(L) - len(o), 'de', len(L)); return o
arb = poda(arb)
print('verde m2', int(verde.area), 'arroz', int(arroz.area), 'arboles', len(arb), 'escaleras m2', int(capas[18].area))
pickle.dump(dict(H=H, asphalt=asphalt, walk=vered, island=Polygon(), lots=lots, foot=foot, cross=Polygon(), high=[], V=V, G=G, BASE=BASE, capas=capas, rio=rio, bajo=bajo, puentes=puentes, verde=verde, arboles=arb, calzada=calzada, bosque=bosque), open(f'{W}/plano.pkl', 'wb'))

# ------------------------------------------------ horizonte: las montanas de verdad
F = np.vstack([np.load(q)[:, :3] for q in (f'{SRC}/lejos.npy', f'{SRC}/lejos2.npy') if os.path.exists(q)]).astype(float); r_ = np.hypot(F[:, 0], F[:, 1]); ang = np.linspace(0, 2 * np.pi, 145)[:-1]; rad = np.array([430, 520, 640, 800, 1000, 1300, 1700, 2200, 2900, 3700, 4700, 5900, 7300, 9000, 11000, 13500, 16500, 20000.]); tf = cKDTree(F[:, :2]); PX = np.array([[(math.cos(a) * r, math.sin(a) * r) for a in ang] for r in rad]); d_, j_ = tf.query(PX.reshape(-1, 2), k=8)
Z_ = F[j_, 2].max(1).reshape(len(rad), -1) - BASE; far_ok = (d_[:, 0] < 260).reshape(len(rad), -1); Z_ = np.where(far_ok, Z_, np.nan)
pickle.dump(dict(ang=ang, rad=rad, z=Z_, base=BASE), open(f'{W}/horizonte.pkl', 'wb')); print('horizonte hasta', np.nanmax(Z_).round(), 'm')

# ------------------------------------------------ lo que en los otros barrios se escribe a mano
SEM = [p for p, t in NOD if t.get('highway') == 'traffic_signals']; ts = cKDTree(SEM) if SEM else None
sinsem = [k for k, c in N.items() if not k.startswith('e_') and (ts is None or ts.query(c)[0] > 28 or sum(k in (a, b) for a, b, _ in E) < 3)]
foc = np.array([p for p, _ in TIENDA if abs(p[0]) < 420 and abs(p[1]) < 360] or [[0, 0]]); peso = [len(q) for q in cKDTree(foc).query_ball_point(foc, 60)]; FOCO = []
for i in np.argsort(peso)[::-1]:
    if all(np.hypot(*(foc[i] - q)) > 90 for q in FOCO): FOCO.append(foc[i])
    if len(FOCO) >= (5 if CIUDAD else 3): break
FOCO = [FOCO[0]] + sorted(FOCO[1:], key=lambda q: np.hypot(*(q - FOCO[0]))) if FOCO else [np.zeros(2)]
R1 = lambda q: [round(float(x), 1) for x in q]
alt = sorted([b for b in bld if b['h'] > 29 and 180 < pol([b['foot'][0][0][:, :2]]).area < 2600 and abs(b['foot'][0][0][0, 0]) < 400 and abs(b['foot'][0][0][0, 1]) < 340], key=lambda b: -b['h'] + rng.uniform(0, 25)); TOR = []
NT = ('Torre {} Uno', 'Torre {} Este', 'Residencias {}', 'Mansión {}', 'Torre {} Sora', 'Residencias {} Park', 'Mansión {} Hills', 'Torre {} Tsuki', 'Residencias {} Kaze')
for b in alt:
    c = b['foot'][0][0][:, :2].mean(0)
    if all(np.hypot(*(c - t[1:3])) > 80 for t in TOR): TOR.append([NT[len(TOR)].format(C['palabra'][0]), *R1(c)])
    if len(TOR) >= C.get('torres', 7 if CIUDAD else 2): break
baj = [b['foot'][0][0][:, :2].mean(0) for b in bld if b['h'] < 11 and 40 < pol([b['foot'][0][0][:, :2]]).area < (620 if CASA in ('gassho', 'ryokan', 'kaya') else 330)]; baj = [c for c in baj if abs(c[0]) < 400 and abs(c[1]) < 340]; rng.shuffle(baj); TIP = [('machiya', 10, 15), ('minka', 15, 15), ('angosta', 7, 13), ('machiya', 10, 15), ('minka', 15, 15), ('terreno', 15, 17), ('angosta', 7, 13), ('dojo', 15, 15), ('machiya', 10, 15), ('minka', 15, 15)]; CAS = []; TIP = TIP if not C.get('escuela') else TIP[:3] + [('terreno', 15, 17), ('minka', 15, 15), ('terreno', 13, 15), ('terreno', 17, 19), ('machiya', 10, 15), ('terreno', 15, 17), ('angosta', 7, 13), ('terreno', 14, 16), ('minka', 15, 15)]
for c in baj:
    if len(CAS) >= (5 if CIUDAD else 12 if C.get('escuela') else 9): break
    if all(np.hypot(*(c - q[3:5])) > (45 if C.get('escuela') else 75) for q in CAS): CAS.append([*TIP[len(CAS)], *R1(c)])
est = [p for p, t in NOD if t.get('railway') == 'station' or t.get('public_transport') == 'station']; est = min(est, key=lambda p: np.hypot(*p), default=(0, 0)); est = est if max(abs(est[0]) / 430, abs(est[1]) / 370) < 1 else tuple(FOCO[0])
PAN = [[R1(np.array(q) + rng.normal(0, 30, 2)), int(rng.choice([8, 10, 12])), int(rng.choice([7, 8, 11])), int(rng.choice([13, 15, 17]))] for q in FOCO for _ in range(3)] if CIUDAD else []
HIT, ORI, KOI = hitos.resuelve(ID, WAY, [(pol([b['foot'][0][0][:, :2]]), b['h']) for b in bld if not pol([b['foot'][0][0][:, :2]]).is_empty], rio, unary_union([asphalt, vered, lots]).difference(calzada.buffer(-.2)), V); print('monumentos', len(HIT), 'orilla', len(ORI), 'carpas', len(KOI))
avn = [[a, b] for a, b, _ in E if WID[(a, b)] >= 13]
Z = dict(LON=LON, LAT=LAT, MX=MX, MY=MY, V=V, P=P, BASE=BASE, N=N, E=E, WIDTH=[[a, b, w] for (a, b), w in WID.items()], NOMBRES={k: v for k, v in NOM.items() if v}, SIN_SEMAFORO=sinsem, FOCO=[R1(q) for q in FOCO], TORRES=TOR, CASAS=CAS, PANTALLAS=PAN, ARBOLADAS=avn, estacion=R1(est), HITOS=HIT, ORILLA=ORI, KOI=KOI, VIAS=VIAS,
         PUESTOS=[[*R1(q), 45, C.get('yatai', 5 if CIUDAD else 3)] for q in FOCO], alto=[round(float(H.min()) - 2, 1), round(float(max(64., np.ptp(H) + 24)), 1)])
json.dump(Z, open(f'{AQUI}/autos/{ID}.json', 'w'), ensure_ascii=False, separators=(',', ':')); os.replace(f'{W}/datos.pkl2', f'{W}/datos.pkl')
print('torres', len(TOR), 'casas', len(CAS), 'foco', Z['FOCO'], 'estacion', Z['estacion'])
