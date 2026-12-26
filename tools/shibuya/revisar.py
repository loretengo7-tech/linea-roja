"""Ultima etapa. Revisa que nada este mal puesto en la vereda: faroles, postes, barandas, arboles y objetos sueltos.
Reglas: fuera de la calzada y de los edificios, lejos de semaforos, sendas y esquinas, y con el paso libre a cada puerta y a cada puesto.
Lo que no cumple se corre lo minimo posible; si no hay lugar, se saca (los postes no se sacan: llevan los cables).
Uso: ZONA=<zona> python3 -I revisar.py <trabajo> <plano.json> [--ver]"""
import json, math, os, pickle, sys
import numpy as np, shapely
from shapely.geometry import LineString, Point, Polygon, box
from shapely.ops import unary_union
W, OUT = sys.argv[1:3]; VER = '--ver' in sys.argv


class B: pass


sys.modules['__main__'].B = B
d = pickle.load(open(f'{W}/calle.pkl', 'rb')); E = pickle.load(open(f'{W}/edif.pkl', 'rb')); J = json.load(open(OUT))
foot = unary_union([o.f for o in E['all_b'] if o.faces]).buffer(0)
main = unary_union([LineString([(q[0], -q[1]) for q in e['p']]).buffer(e['w'] / 2, cap_style='flat') for e in J['edges']])
road = d['asphalt'].intersection(main.buffer(.3)); alley = d['asphalt'].difference(main.buffer(.3)); walk = d['walk']
def rect(x, y, a, w, dd, off=0.0):
    c, s = math.cos(a), math.sin(a); f = (c, s); r = (-s, c); o = (x + f[0] * off, y + f[1] * off)
    return Polygon([(o[0] + r[0] * i * w / 2 + f[0] * j * dd / 2, o[1] + r[1] * i * w / 2 + f[1] * j * dd / 2) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
doors = unary_union([rect(v['x'] + v['ox'] * 1.3, -(v['z'] + v['oz'] * 1.3), math.atan2(-v['oz'], v['ox']), min(v['w'], 4.4), 2.8) for v in J['venues']]
                    + [rect(v['x'] + v['ox'] * 1.3, -(v['z'] + v['oz'] * 1.3), math.atan2(-v['oz'], v['ox']), 2.4, 2.8) for k in ('homes', 'houses') for v in J[k] if 'ox' in v])
cross = unary_union([LineString([(c[0], -c[1]), (c[2], -c[3])]).buffer(c[4] / 2 + .3, cap_style='flat') for c in J['cross']]
                    + [Point(x, -y).buffer(1.7) for c in J['cross'] for x, y in ((c[0], c[1]), (c[2], c[3]))])
sig = np.array([(s[0], -s[1]) for s in J['signals']])
fijos = [rect(v[0], -v[1], -v[2], 1.15, .85) for v in J['vend']] + [rect(v[0], -v[1], -v[2], 3.0, 1.9, .3) for v in J['yatai']] + [Point(v[1], -v[2]).buffer(1.0) for v in J['extra']]
fijos += [rect(v[1], -v[2], -v[3], {'aire': 1.8, 'macetas': 2.2}.get(v[0], 2.4), .6, .25) for v in J.get('roji', []) if v[0] not in ('farol', 'ropa')]
fijo = unary_union(fijos)
SIZE = {'lamp': .22, 'pole': .22, 'tree': .35, 'bikes': .9, 'bin': .55, 'hydrant': .3, 'planter': .7, 'sign_post': .2}
SIG = {'lamp': 6.0, 'pole': 3.0, 'tree': 4.5, 'bikes': 2.5, 'bin': 2.0, 'hydrant': 1.2, 'planter': 2.0, 'sign_post': 3.5}
P = J['props']; tot = {}
walkb = walk.buffer(.1)
for g in (foot, road, walkb, walk, alley, doors, cross, fijo): shapely.prepare(g)
done = []        # lo ya puesto: (x, y, radio)
grid = {}
def near(x, y, r):
    i, j = int(x // 4), int(y // 4)
    return any(math.dist((x, y), q[:2]) < r + q[2] for a in (-1, 0, 1) for b in (-1, 0, 1) for q in grid.get((i + a, j + b), ()))
def add(x, y, r): grid.setdefault((int(x // 4), int(y // 4)), []).append((x, y, r))
def why(k, x, y):
    r = SIZE[k]; c = Point(x, y); g = c.buffer(r)
    if foot.intersects(g): return 'edificio'
    if k == 'lamp' and (road.intersects(g) or alley.intersects(g)): return 'fuera de la vereda'
    if k not in ('pole', 'lamp') and not walkb.contains(c): return 'fuera de la vereda'
    if k not in ('pole', 'lamp') and road.intersects(c.buffer(r * .7)): return 'fuera de la vereda'
    if k == 'pole' and road.intersects(g): return 'calzada'
    if doors.intersects(g): return 'puerta'
    if cross.intersects(g): return 'senda'
    if fijo.intersects(c.buffer(r + .15)): return 'puesto'
    if len(sig) and np.hypot(*(sig - (x, y)).T).min() < SIG[k]: return 'semaforo'
    if near(x, y, r + .25): return 'otro objeto'
    return ''
movido = {}
for k in ('pole', 'lamp', 'tree', 'planter', 'bikes', 'bin', 'sign_post', 'hydrant'):
    l = P.get(k, []); out = []; t = tot.setdefault(k, {})
    for i in range(0, len(l), 4):
        x, y, a, s = l[i], -l[i + 1], -l[i + 2], l[i + 3]
        w = why(k, x, y)
        if w:
            t[w] = t.get(w, 0) + 1
            u = np.array([math.cos(a), math.sin(a)]); best = None
            for R in ((.3, .6, .9, 1.3, 1.8, 2.4, 3.0) if k == 'pole' else (.25, .5, 1, 1.5, 2, 3, 4, 5, 6.5, 8)):
                for q in sorted(range(24), key=lambda q: abs(math.cos(q * math.pi / 12 - a))):      # primero a lo largo de la vereda
                    nx, ny = x + R * math.cos(q * math.pi / 12), y + R * math.sin(q * math.pi / 12)
                    if not why(k, nx, ny) and (k == 'pole' or road.distance(Point(nx, ny)) < 1.8): best = (nx, ny); break
                if best: break
            if best: x, y = best; t['corridos'] = t.get('corridos', 0) + 1
            elif k == 'pole': t['quedan'] = t.get('quedan', 0) + 1
            else: t['sacados'] = t.get('sacados', 0) + 1; continue
            if k == 'lamp':      # el brazo siempre mira a la calzada
                q = shapely.ops.nearest_points(road, Point(x, y))[0]; a = math.atan2(q.y - y, q.x - x)
        if k == 'pole': movido[(l[i], l[i + 1])] = (round(x, 2), round(-y, 2))
        add(x, y, SIZE[k]); out += [round(x, 2), round(-y, 2), round(-a, 3), s]
    P[k] = out
# Barandas: tramos de dos metros a lo largo del cordon, seguidos. Se cortan solo donde hace falta pasar.
def libre(x, y, a):
    g = rect(x, y, a, 1.95, .1); c = Point(x, y)
    if foot.intersects(g) or cross.intersects(g) or doors.intersects(g) or fijo.intersects(g.buffer(.1)): return False
    if road.intersection(g).area > .06 or alley.intersection(g.buffer(.3)).area > .1 or not walkb.contains(c): return False
    if foot.distance(c) < 1.5: return False                          # vereda angosta: con baranda no se pasa
    if len(sig) and np.hypot(*(sig - (x, y)).T).min() < 1.6: return False
    return not any(math.dist((x, y), q[:2]) < q[2] + .12 or abs((x - q[0]) * -math.sin(a) + (y - q[1]) * math.cos(a)) < .98 + q[2] and abs((x - q[0]) * math.cos(a) + (y - q[1]) * math.sin(a)) < .05 + q[2]
                   for u in (-1, 0, 1) for v in (-1, 0, 1) for q in grid.get((int(x // 4) + u, int(y // 4) + v), ()))
out = []; antes = len(P.get('rail', [])) // 4; todo = []
for e in d['edges']:
    if e['w'] <= 8: continue
    p = np.asarray(e['p'], float); l = LineString(p)
    for sg, wd in ((1, e['l']), (-1, e['r'])):
        run = []
        def cierra():
            if len(run) >= 3: out.extend(run)
            run.clear()
        for k in range(3, len(p) - 3):
            t = p[k + 1] - p[k - 1]; t = t / max(np.linalg.norm(t), 1e-6); o = np.array([-t[1], t[0]]) * sg
            if abs(wd[k] - wd[k - 1]) > .5 or wd[k] < 1.5 or abs(wd[k] - e['w'] / 2) > e['w'] * .3: cierra(); continue
            c = p[k] + o * (wd[k] + .32); a = math.atan2(-o[1], -o[0])
            if (run and math.dist(run[-1][:2], c) > 2.3) : cierra()
            if run and math.dist(run[-1][:2], c) < 1.85: continue
            if libre(c[0], c[1], a) and not any(math.dist(c, q[:2]) < 1.8 for q in out[-400:]): run.append((c[0], c[1], a))
            else: cierra()
        cierra()
P['rail'] = [v for x, y, a in out for v in (round(x, 2), round(-y, 2), round(-a, 3), 1.0)]
for v in J.get('roji', []):      # el farol va con su poste
    if v[0] == 'farol' and (v[1], v[2]) in movido: v[1:3] = movido[(v[1], v[2])]
J['roji'] = [v for v in J.get('roji', []) if v[0] != 'farol' or (v[1], v[2]) in movido.values()]
print('barandas', antes, '->', len(out))
for k, v in tot.items(): print(k, v)
for k, r in (('tree', 4.2), ('arbol', 5.4)):      # la copa tampoco entra en una pared: el arbol se achica, y si no le queda lugar se saca
    l = P.get(k, []); out = []; n0 = n1 = 0
    for i in range(0, len(l), 4):
        D = (foot.distance(Point(l[i], -l[i + 1])) + .5) / r; e = min(l[i + 3], D)
        if e < .42: n1 += 1; continue
        n0 += e < l[i + 3]; out += [l[i], l[i + 1], l[i + 2], round(e, 3)]
    if l: P[k] = out; print('copas', k, 'achicadas', n0, 'sacadas', n1)
if not VER: json.dump(J, open(OUT, 'w'), ensure_ascii=False, separators=(',', ':'))
