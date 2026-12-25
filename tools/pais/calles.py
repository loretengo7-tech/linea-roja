"""Calles de todos los lugares, resumidas, para que el GPS cruce ciudades que no estan en memoria:  python3 tools/pais/calles.py  -> assets/pais/calles.json
Por lugar: p = nodos [x, y, z, ...] en coordenadas del mundo; c = calles [[nodo a, nodo b, x, y, z, ...], ...]. Los tres barrios de Tokio van juntos, con sus avenidas."""
import json, math, os
import numpy as np, shapely
import japon as J
R = J.AQUI + '/../../assets'; out = {}; PUENTES = [(l['a'], l['b'], [(x + J.BARRIOS[k][0], z + J.BARRIOS[k][1]) for x, z in l['p']]) for k in J.BARRIOS for l in json.load(open(f'{R}/{k}/plano.json')).get('puentes', [])]
PUNTAS = [(b, w) for a, c, p in PUENTES for b, w in ((a, p[0]), (c, p[-1]))]; nudo = {}
for k, (ox, oz) in {**J.POS, **J.BARRIOS}.items():
    P = json.load(open(f'{R}/{k}/plano.json')); q = P['relief']; h = np.array(q['h'], float).reshape(q['ny'], q['nx'])
    def alt(x, z):
        i = min(max((x - q['x']) / q['g'], 0), q['nx'] - 1.001); j = min(max((-z - q['n']) / q['g'], 0), q['ny'] - 1.001); u, v = i % 1, j % 1; i, j = int(i), int(j)
        return (h[j, i] * (1 - u) + h[j, i + 1] * u) * (1 - v) + (h[j + 1, i] * (1 - u) + h[j + 1, i + 1] * u) * v
    m = lambda x, z: [round(ox + x, 1), round(float(alt(x, z)), 1), round(oz + z, 1)]
    g = 'tokio' if k in J.BARRIOS else k; o = out.setdefault(g, {'p': [], 'c': []}); base = len(o['p']) // 3
    for x, z in P['nodes']: o['p'] += m(x, z)
    def calle(a, b, p):
        s = list(shapely.LineString(p).simplify(.8).coords) if len(p) > 2 else p
        if len(s) == 2: s = [s[0], [(s[0][0] + s[1][0]) / 2, (s[0][1] + s[1][1]) / 2], s[1]]
        o['c'].append([a, b] + [c for w in s[1:-1] for c in m(*w)])
    E = [(base + e['a'], base + e['b'], e['p']) for e in P['edges']]
    for i, (kk, w) in enumerate(PUNTAS):      # la avenida puede salir del medio de una calle: se parte ahi
        if kk != k: continue
        c, j = min(((c, j) for c in range(len(E)) for j in range(len(E[c][2]))), key=lambda q: math.dist((w[0] - ox, w[1] - oz), E[q[0]][2][q[1]])); a, b, p = E[c]; n = len(o['p']) // 3
        if j in (0, len(p) - 1): nudo[i] = a if j == 0 else b; continue
        o['p'] += m(*p[j]); nudo[i] = n; E[c] = (a, n, p[:j + 1]); E.append((n, b, p[j:]))
    for e in E: calle(*e)
    if k in J.BARRIOS: ALT = globals().setdefault('ALT', {}); ALT[k] = (ox, oz, alt)
for i, (a, b, p) in enumerate(PUENTES): out['tokio']['c'].append([nudo[2 * i], nudo[2 * i + 1]] + [c for x, z in p for c in (round(x, 1), round(float(ALT[a][2](x - ALT[a][0], z - ALT[a][1])), 1), round(z, 1))]); print(a, b, [round(math.dist(p[e], out['tokio']['p'][3 * nudo[2 * i - e]::2][:2])) for e in (0, -1)])
json.dump(out, open(f'{R}/pais/calles.json', 'w'), separators=(',', ':')); print(len(out), sum(len(o['c']) for o in out.values()), 'calles', os.path.getsize(f'{R}/pais/calles.json') // 1024, 'KB')
