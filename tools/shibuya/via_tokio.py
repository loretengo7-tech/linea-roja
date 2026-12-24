"""Agrega a Tokio (centro) una via elevada por un corredor sin edificios y saca lo alto que quedaria atravesado.
Uso: python3 via_tokio.py <camino.json> <plano.json>. `camino`: puntos [x, norte] en metros."""
import json, sys, math
import numpy as np
from shapely.geometry import LineString, Point
cam, plano = sys.argv[1:3]
J = json.load(open(plano)); P = [tuple(p) for p in json.load(open(cam))]
L = LineString(P).simplify(7)
# un punto cada 24 m, suavizado
n = int(L.length / 24); q = np.array([L.interpolate(L.length * i / n).coords[0] for i in range(n + 1)])
for _ in range(3): q[1:-1] = (q[:-2] + q[1:-1] * 2 + q[2:]) / 4
# prolonga las puntas para que el tren entre y salga lejos
def far(a, b, d): v = a - b; return a + v / np.hypot(*v) * d
q = np.vstack([far(q[0], q[1], 120), far(q[0], q[1], 60), q, far(q[-1], q[-2], 60), far(q[-1], q[-2], 120)])
R = J['relief']; H = np.array(R['h']).reshape(int(R['ny']), int(R['nx']))
def alto(x, y):
    i = min(max((x - R['x']) / R['g'], 0), R['nx'] - 1.01); j = min(max((y - R['n']) / R['g'], 0), R['ny'] - 1.01)
    return H[int(round(j)), int(round(i))]
g = np.array([alto(*p) for p in q]); y = np.array([max(g[max(0, i - 4):i + 5]) for i in range(len(g))]) + 8.6
for _ in range(12): y[1:-1] = (y[:-2] + y[1:-1] * 2 + y[2:]) / 4
J['rails'] = [dict(p=[[round(-float(b), 1), round(float(a), 1), round(float(h), 2)] for (a, b), h in zip(q, y)], deep=2.7, piers=True)]
E = LineString([tuple(p) for p in q]); W = E.buffer(6.6); st = E.buffer(11.5)
pr = J['props']; out = {}
for k in list(pr):
    if k == 'rail' or not isinstance(pr[k], list): continue
    v = pr[k]; keep = []; idx = {}
    for i in range(0, len(v), 4):
        p = Point(v[i], -v[i + 1])
        tall = k in ('pole', 'lamp', 'tree', 'arbol')
        if tall and W.contains(p): out[k] = out.get(k, 0) + 1; continue
        idx[i // 4] = len(keep) // 4; keep += v[i:i + 4]
    pr[k] = keep
    if k == 'pole': J['wires'] = [[idx[int(w[0])], idx[int(w[1])]] + list(w[2:]) for w in J['wires'] if int(w[0]) in idx and int(w[1]) in idx]
json.dump(J, open(plano, 'w'), separators=(',', ':'), ensure_ascii=False)
print('via', round(E.length), 'alto', y.min().round(1), y.max().round(1), 'sacados', out, 'cables', len(J['wires']))
