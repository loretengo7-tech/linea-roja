"""Ultima etapa. Reparte los objetos de la cultura japonesa (tools/objetos_japon.py) por veredas, paredes, templos y plazas -> clave "japon" de plano.json.
No toca nada de lo ya puesto ni pisa por donde camina la gente. Uso: ZONA=<id> python3 cultura.py <trabajo> <plano.json> [otro plano.json igual]"""
import sys, os, pickle, json, math, collections
import numpy as np, shapely
from shapely.geometry import Point, Polygon, LineString
from shapely.ops import unary_union
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from zona import Z, ID
import lugares
W, SAL = sys.argv[1], sys.argv[2:]
J = json.load(open(SAL[0])); d = pickle.load(open(f'{W}/calle.pkl', 'rb')); C = lugares.L.get(ID, {'clase': 'ciudad'}); PUEBLO = C['clase'] != 'ciudad'; rng = np.random.default_rng(sum(map(ord, ID)))
IDX = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/lugares/indice.json'); HITOS = next((l['hitos'] for l in json.load(open(IDX)) if l['id'] == ID), [])
walk, asphalt, foot, alley = d['walk'], d['asphalt'], d['foot'], d['alley']
puertas = unary_union([Polygon([(v['x'] + v['oz'] * s * (v['w'] / 2 + .2) + v['ox'] * o, -(v['z'] - v['ox'] * s * (v['w'] / 2 + .2) + v['oz'] * o)) for s, o in ((-1, -.2), (1, -.2), (1, 3), (-1, 3))]) for v in J['venues']] + [Point(h['out'][0], -h['out'][1]).buffer(3.5) for h in J['houses'] + J['homes'] if 'out' in h])
cruces = unary_union([Point(c[i], -c[i + 1]).buffer(4) for c in J['cross'] for i in (0, 2)])
ocup = [Point(v[0], -v[1]).buffer(1.0) for v in J['vend']] + [Point(v[0], -v[1]).buffer(2.8) for v in J['yatai']] + [Point(v[1], -v[2]).buffer(1.8 if v[0] in ('jp_santuario', 'jp_piedras') else .9) for v in J['extra']] + [Point(v[1], -v[2]).buffer(1.4) for v in J['roji'] if v[4] < 1]
for k, l in J['props'].items(): ocup += [Point(l[i], -l[i + 1]).buffer({'planter': 1.0, 'bikes': 1.6, 'tree': .8, 'arbol': .9, 'pino': .9, 'bambu': 1.4}.get(k, .5)) for i in range(0, len(l), 4)]
for h in HITOS: ocup.append(Point(h[1], -h[2]).buffer({'santuario': 8, 'templo': 23, 'myojin': 17, 'templo_chico': 10.5, 'templo_chino': 9, 'pagoda': 8, 'pagoda_oscura': 8, 'pagoda_chica': 8, 'torre_tv': 17, 'torre_faro': 14, 'domo': 18, 'locomotora': 12, 'campana': 5, 'torii': 4.5, 'toriis': 6, 'paifang': 7, 'arco': 8, 'puerta_chica': 8}.get(h[0], 3)))
P = np.array(J['ped']).reshape(-1, 2) * [1, -1]; e = np.array(J['pede']).reshape(-1, 3)[:, :2].astype(int) if len(J['pede']) % 3 == 0 else np.array(J['pede']).reshape(-1, 2); ocup += list(shapely.linestrings(np.stack([P[e[:, 0]], P[e[:, 1]]], 1)).tolist()) if len(e) else []
OT = shapely.STRtree(ocup); usados = []
suelo = unary_union([walk, alley]).buffer(.05).difference(foot.buffer(.10)).difference(puertas).difference(cruces); abierto = unary_union([walk, alley, asphalt, foot, d['island']]).buffer(.4)
[shapely.prepare(g) for g in (suelo, abierto, foot)]
X0, Y0, X1, Y1 = Z.P[0] + 12, Z.P[1] + 14, Z.P[2] - 12, Z.P[3] - 12; o = []


def rect(x, y, a, w, dd):
    f = np.array([math.cos(a), math.sin(a)]); r = np.array([-f[1], f[0]]); c = np.array([x, y]); return Polygon([c + f * dd / 2 + r * w / 2, c - f * dd / 2 + r * w / 2, c - f * dd / 2 - r * w / 2, c + f * dd / 2 - r * w / 2])


def poner(k, x, y, a, w, dd, en=suelo, gap=.2):
    if not (X0 < x < X1 and Y0 < y < Y1): return False
    g = rect(x, y, a, w, dd)
    if not en.contains(g) or len(OT.query(g.buffer(gap), 'intersects')) or any(g.buffer(gap).intersects(u) for u in usados): return False
    usados.append(g); o.append([k, round(float(x), 2), round(float(-y), 2), round(-a, 3)]); return True


def cuantos(k): return sum(q[0] == k for q in o)
# 1. Al lado de las puertas: capsulas en los locales de animé y juegos; gatos, darumas y tanukis en los de comida y recuerdos
ANIME = {'manga', 'mandala', 'shonen', 'idols', 'figuras', 'robots', 'monstruos', 'juguetes', 'consolas', 'retro', 'gacha', 'garras', 'cartas', 'kawaii', 'arcade', 'ritmo', 'cosplay', 'purikura', 'konbini', 'cienyen', 'camara', 'componentes', 'gamer', 'mangacafe', 'libros', 'electro', 'game', 'anime'}
TOPE = {'gacha': 40 if ID == 'akihabara' else 24 if not PUEBLO else 6, 'neko': 9, 'daruma': 8 if ID not in ('fuji',) else 12, 'tanuki': 7 if PUEBLO or ID in ('kioto', 'nagoya') else 4}
vs = list(J['venues']); rng.shuffle(vs)
for v in vs:
    c = np.array([v['x'], -v['z']]); n = np.array([v['ox'], -v['oz']]); t = np.array([-n[1], n[0]]); a = math.atan2(n[1], n[0]); an = any(q in ANIME for q in (v['tema'], v['tipo']))
    for s in rng.permutation([-1, 1]):
        lado = c + t * s * (v['w'] / 2 + .75)
        if an and cuantos('gacha') < TOPE['gacha']:
            k = 0
            while k < 4 and poner('gacha', *(lado + t * s * .72 * k + n * .78), a, .62, 1.12, gap=.02): k += 1
            if k: break
        else:
            que = [q for q in ('neko', 'daruma', 'tanuki') if cuantos(q) < TOPE[q]]
            if que:
                q = que[int(rng.integers(len(que)))]; w = {'neko': 1.5, 'daruma': 1.15, 'tanuki': 1.0}[q]
                if any(poner(q, *(c + t * s * (v['w'] / 2 + .25 + w / 2 + u) + n * (w / 2 + .15 + b)), a, w, w, gap=.02) for u in (0, .5, 1.2, 2.) for b in (0, .35)): break
# 2. Contra las paredes de la calle: buzones, bicis y cabinas
segs = [(np.array(p), np.array(q)) for g in getattr(foot.boundary, 'geoms', [foot.boundary]) for p, q in zip(list(g.coords)[:-1], list(g.coords)[1:]) if math.dist(p, q) > 3]; rng.shuffle(segs)
def pared(k, w, dd, n, lejos, girado=False):
    for p, q in segs:
        if cuantos(k) >= n: return
        m = p + (q - p) * rng.uniform(.25, .75); t = (q - p) / np.linalg.norm(q - p); nr = np.array([-t[1], t[0]]); nr = -nr if foot.contains(Point(*(m + nr * .5))) else nr
        if any(r[0] == k and math.dist(m, (r[1], -r[2])) < lejos for r in o): continue
        a = math.atan2(nr[1], nr[0]); poner(k, *(m + nr * (dd / 2 + .18)), a, w, dd)
pared('buzon', .75, .75, 9 if PUEBLO else 7, 90); pared('cabina', 1.2, 1.2, 4, 160); pared('bici', 1.9, .7, 26 if not PUEBLO else 16, 26)
if PUEBLO or ID in ('kioto', 'kanazawa', 'kamakura', 'yotsuya'): pared('jizo', 1.3, .6, 8, 70); pared('bonsai', .8, .8, 10, 40)
# 3. Alrededor de los templos: faroles de piedra, zorros, barriles de sake, tambor y puestos de feria
def cerca(k, x, y, r0, r1, n, w, dd, mira=True, en=None, sep=4.):
    got = 0
    for _ in range(500):
        if got >= n: return
        an, r = rng.uniform(0, 2 * math.pi), rng.uniform(r0, r1); p = np.array([x + math.cos(an) * r, y + math.sin(an) * r]); a = math.atan2(y - p[1], x - p[0]) if mira else rng.uniform(0, 6.28)
        if any(q[0] == k and math.dist(p, (q[1], -q[2])) < sep for q in o): continue
        for z in ([en] if en is not None else [verde, suelo]):
            if poner(k, *p, a, w, dd, z): got += 1; break
agua = unary_union([Polygon([(q[0], -q[1]) for q in (g['p'] if isinstance(g, dict) else g)]).buffer(1.0) for g in J.get('agua', []) if len(g['p'] if isinstance(g, dict) else g) > 2 and not isinstance((g['p'] if isinstance(g, dict) else g)[0], (int, float))]) if J.get('agua') else Polygon()
verde = Polygon([(X0, Y0), (X1, Y0), (X1, Y1), (X0, Y1)]).difference(abierto).difference(foot.buffer(.6)).difference(puertas).difference(agua); shapely.prepare(verde)
FERIA = [('kakigori', 2.5, 2.4), ('oden', 2.9, 2.7), ('carrito', 2.8, 2.3)]; fe = 0
for h in HITOS:
    x, y = h[1], -h[2]
    if h[0] in ('santuario', 'myojin', 'templo_chico', 'templo', 'pagoda', 'pagoda_oscura', 'pagoda_chica', 'toriis'):
        cerca('toro', x, y, 9, 24, 6, .9, .9); cerca('sake', x, y, 9, 20, 1, 1.9, 1.6); cerca('taiko', x, y, 9, 20, 1, 1.1, 1.1)
        if h[0] in ('santuario', 'toriis', 'myojin'): cerca('kitsune', x, y, 8.5, 20, 2, 1.0, 1.0)
        for i in range(3): k, w, dd = FERIA[(fe + i) % 3]; cerca(k, x, y, 12, 48, 1, w, dd, True, None, 6.)
        fe += 1
    elif h[0] in ('torii', 'puerta_chica', 'campana'): cerca('toro', x, y, 5, 14, 2, .9, .9)
# 4. Feria en la calle, donde la vereda da lugar; banco rojo con sombrilla; y las carpas al viento
xy = np.array([(q[0], q[1]) for e_ in d['edges'] for q in e_['p']]); xy = xy[(abs(xy[:, 0]) < 440) & (abs(xy[:, 1]) < 380)]
def suelto(k, w, dd, n, sep, zonas=None, da=9.):
    for i in rng.permutation(len(xy))[:2600]:
        if cuantos(k) >= n: return
        p = xy[i] + rng.normal(0, da, 2); q = xy[i]
        if any(r[0] == k and math.dist(p, (r[1], -r[2])) < sep for r in o): continue
        a = math.atan2(q[1] - p[1], q[0] - p[0])
        for z in (zonas or [suelo, verde]):
            if poner(k, *p, a, w, dd, z, .3): break
for k, w, dd in FERIA: suelto(k, w, dd, 5, 60)
suelto('sombrilla', 3.0, 3.0, 9 if PUEBLO or ID in ('kioto', 'kanazawa', 'kamakura') else 2, 45); suelto('toro', .9, .9, cuantos('toro') + (10 if PUEBLO else 5), 30)
import re      # los banderines de carpas, lejos de donde pasan las escenas de la historia: si no, quedan flotando detras de las caras
ESC = [(float(x), -float(z)) for x, z in re.findall(r'p:%s:(-?[\d.]+):(-?[\d.]+)' % ID, open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../data/life/story.json')).read())]
if ESC: verde = shapely.make_valid(verde).difference(unary_union([Point(q).buffer(38) for q in ESC])); shapely.prepare(verde)
if PUEBLO or ID in ('kioto', 'kamakura', 'kanazawa', 'hiroshima'): suelto('koinobori', 1.6, 9.2, 6, 70, [verde], 16.)
def en_calle(q):      # nada sobre el asfalto por donde pasan los autos
    for e in d['edges']:
        hw = (e.get('w') or 5) / 2 - .2
        for a, b in zip(e['p'], e['p'][1:]):
            dx, dy = b[0] - a[0], b[1] - a[1]; k = min(max(((q[1] - a[0]) * dx + (-q[2] - a[1]) * dy) / (dx * dx + dy * dy or 1), 0), 1)
            if math.hypot(q[1] - a[0] - k * dx, -q[2] - a[1] - k * dy) < hw: return True
    return False
o = [q for q in o if not en_calle(q)]
J['japon'] = o
for s in SAL: json.dump({**json.load(open(s)), 'japon': o}, open(s, 'w'), ensure_ascii=False, separators=(',', ':'))
print(ID, 'objetos', len(o), dict(collections.Counter(q[0] for q in o)))
