"""Etapa 7. Puestos callejeros (yatai), expendedoras y objetos sueltos en las veredas anchas -> los suma a plano.json.
Quita de la red peatonal los pasos que quedarian debajo. Uso: python3 -I puestos.py <trabajo> <plano.json>"""
import sys, pickle, json, math
import numpy as np, shapely
from shapely.geometry import Point, Polygon, LineString, box
from shapely.ops import unary_union
W, OUT = sys.argv[1:3]
d = pickle.load(open(f'{W}/calle.pkl', 'rb')); J = json.load(open(OUT))
rng = np.random.default_rng(23)
walk, asphalt, foot = d['walk'], d['asphalt'], d['foot']
free = unary_union([walk, d['alley']]).buffer(.05).difference(foot.buffer(.25)).difference(d['island'].buffer(.3))
road = asphalt.difference(d['alley'])
main = unary_union([LineString([(q[0], -q[1]) for q in e['p']]).buffer(e['w'] / 2 + .2) for e in J['edges'] if e['main']])
free = free.difference(main)
doors = unary_union([Polygon([(v['x'] + v['oz'] * s * (v['w'] / 2 + .3) + v['ox'] * o, -(v['z'] - v['ox'] * s * (v['w'] / 2 + .3) + v['oz'] * o)) for s, o in ((-1, -.2), (1, -.2), (1, 3.2), (-1, 3.2))]) for v in J['venues']] +
                    [Point(h['out'][0], -h['out'][1]).buffer(3.5) for h in J['houses']])
curb = unary_union([Point(c[i], -c[i + 1]).buffer(4.5) for c in J['cross'] for i in (0, 2)])
free = free.difference(doors).difference(curb)
used = []


def rect(x, y, a, w, dd):
    """a = rumbo del frente (dato: x este, y norte)."""
    f = np.array([math.cos(a), math.sin(a)]); r = np.array([-f[1], f[0]]); c = np.array([x, y])
    return Polygon([c + f * dd / 2 + r * w / 2, c - f * dd / 2 + r * w / 2, c - f * dd / 2 - r * w / 2, c + f * dd / 2 - r * w / 2])


def fits(g, gap=.35):
    b = g.buffer(gap); return free.contains(b) and not any(b.intersects(u) for u in used)


ground = foot.boundary
def face(x, y):
    """Da la espalda al edificio mas cercano."""
    p = Point(x, y); q = ground.interpolate(ground.project(p)); return math.atan2(y - q.y, x - q.x), p.distance(q)


yatai, vend, extra = [], [], []
# Lugares preferidos: la plaza de la estacion, la salida oeste, Center-gai, Miyashita, Dogenzaka arriba, Koen-dori
spots = [(44, -14, 34, 7), (-46, -30, 40, 4), (150, 60, 60, 5), (100, -60, 50, 4), (150, 130, 60, 4), (-120, 40, 50, 3), (22, 190, 55, 3), (-240, 105, 70, 4), (-100, 300, 70, 3), (165, 230, 70, 4), (-190, 60, 60, 3), (60, 100, 50, 3), (-330, 90, 70, 2), (-60, -260, 80, 4), (240, 60, 60, 2)]
for sx, sy, r, n in spots:
    got = 0
    for t in range(900):
        if got >= n: break
        x, y = np.array([sx, sy]) + rng.normal(0, r / 2, 2)
        if not (-440 < x < 370 and -385 < y < 385): continue
        a, dist = face(x, y)
        if dist > 14: a = rng.uniform(0, 2 * math.pi)
        g = rect(x + math.cos(a) * .7, y + math.sin(a) * .7, a, 3.3, 4.4)          # el puesto y la gente sentada adelante
        if not fits(g, .2): continue
        used.append(g); yatai.append([round(x, 2), round(-y, 2), round(-a, 3), len(yatai) % 3]); got += 1
# Expendedoras: pegadas a las paredes, de a una a tres
L = [g for g in getattr(ground, 'geoms', [ground])]
near = unary_union([Point(q[0], -q[1]).buffer(1) for q in []]) if False else None
segs = []
for g in L:
    c = np.array(g.coords)
    for p, q in zip(c[:-1], c[1:]):
        if np.linalg.norm(q - p) > 3.2: segs.append((p, q))
rng.shuffle(segs)
for p, q in segs:
    if len(vend) >= 150: break
    m = p + (q - p) * rng.uniform(.3, .7); t = (q - p) / np.linalg.norm(q - p); nr = np.array([-t[1], t[0]])
    if not (-440 < m[0] < 370 and -385 < m[1] < 385): continue
    if foot.contains(Point(*(m + nr * .5))): nr = -nr
    a = math.atan2(nr[1], nr[0]); k = int(rng.integers(1, 4)); r = np.array([-nr[1], nr[0]])
    cs = [m + nr * .72 + r * (i - (k - 1) / 2) * 1.12 for i in range(k)]
    g = rect(*(m + nr * .8), a, k * 1.12, .8)
    if not unary_union([walk, d['alley']]).buffer(.05).difference(foot.buffer(.12)).difference(doors).difference(main).contains(g) or any(g.buffer(1.0).intersects(u) for u in used) or min([1e9] + [math.dist(m, (v[0], -v[1])) for v in vend]) < 16: continue
    used.append(g)
    for c in cs: vend.append([round(float(c[0]), 2), round(float(-c[1]), 2), round(-a, 3), int(rng.integers(3))])
# Objetos con lugar propio: santuarios de esquina, buzones, estatua del perro
for kind, w, dd, n, r in (('jp_santuario', 2.8, 2.6, 6, 0), ('jp_buzon', .7, .7, 14, 0), ('jp_perro', 2.2, 2.2, 1, 1), ('jp_piedras', 1.6, 1.4, 10, 0), ('jp_reciclaje', 1.2, .8, 16, 0)):
    got = 0
    for t in range(6000):
        if got >= n: break
        x, y = (rng.normal(38, 5), rng.normal(-9, 5)) if r else (rng.uniform(-430, 360), rng.uniform(-370, 370))
        a, dist = face(x, y)
        if not r and dist > dd / 2 + 1.0: continue
        g = rect(x, y, a, w, dd)
        if fits(g, .1) and min([1e9] + [math.dist((x, y), (e[1], -e[2])) for e in extra if e[0] == kind]) > 45: used.append(g); extra.append([kind, round(x, 2), round(-y, 2), round(-a, 3)]); got += 1
# Red peatonal: se apagan los tramos que pasan por encima
B = unary_union([u.buffer(.3) for u in used]); P = np.array(d['pedN']); keep = []
for i, j, c in d['pedE']:
    if not LineString([P[i], P[j]]).intersects(B): keep += [int(i), int(j), int(c)]
pr = {}
for k, l in d['props'].items():
    q = [p for p in l if not B.contains(Point(p[0], p[1]))] if k != 'pole' else l       # los postes llevan los cables: no se mueven
    pr[k] = [v for p in q for v in (round(p[0], 2), round(-p[1], 2), round(-p[2], 3), round(p[3], 2))]
J.update(yatai=yatai, vend=vend, extra=extra, pede=keep, props=pr, pedw=''.join('1' if q else '0' for q in shapely.contains_xy(walk.buffer(.05), P[:, 0], P[:, 1])))
json.dump(J, open(OUT, 'w'), ensure_ascii=False, separators=(',', ':'))
print('puestos', len(yatai), 'expendedoras', len(vend), 'otros', len(extra), 'tramos', len(d['pedE']), '->', len(keep) // 3)
