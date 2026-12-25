"""Despeja los arboles que tapan la vista de un mirador y pone cerezos bajos a los costados. Va despues de malla.py.
Uso: python3 tools/shibuya/vistas.py <zona> <plano.json>..."""
import json, math, sys
z, FS = sys.argv[1], sys.argv[2:]; A = json.load(open(f'tools/shibuya/autos/{z}.json')); m = next(h for h in A['HITOS'] if h[0] == 'mirador'); pag = next((h[1:3] for h in A['HITOS'] if h[0] == 'pagoda'), None)
p = json.load(open(FS[0])); r = p['relief']; H = r['h']; ALTO = {'suwa': 4.6}.get(z, 2.9)
def alt(x, zz):
    i = min(max((x - r['x']) / r['g'], 0), r['nx'] - 1.01); j = min(max((-zz - r['n']) / r['g'], 0), r['ny'] - 1.01); a, b = int(i), int(j); u, v = i - a, j - b; g = lambda q, w: H[w * r['nx'] + q]
    return (g(a, b) * (1 - u) + g(a + 1, b) * u) * (1 - v) + (g(a, b + 1) * (1 - u) + g(a + 1, b + 1) * u) * v
ox, oz = m[1:3]; n = math.hypot(m[3], m[4]); fx, fz = m[3] / n, m[4] / n; eye = alt(ox, oz) + ALTO + 1.6; tot = 0
# postes en la mira: se van con sus cables (los cables apuntan al poste por numero)
t = p['props'].get('pole') or []; ps = [t[i:i + 4] for i in range(0, len(t) - 3, 4)]; va = []; nuevo = {}
for i, q in enumerate(ps):
    d = (q[0] - ox) * fx + (q[1] - oz) * fz; s = abs(-(q[0] - ox) * fz + (q[1] - oz) * fx)
    if not (math.hypot(q[0] - ox, q[1] - oz) < 14 or -2 < d < 75 and s < 9 + d * .6): nuevo[i] = len(va); va.append(q)
p['props']['pole'] = [round(v, 3) for q in va for v in q]; cab = [[nuevo[w[0]], nuevo[w[1]], *w[2:]] for w in p['wires'] if w[0] in nuevo and w[1] in nuevo]
for k in ('pino', 'arbol', 'bambu', 'lamp'):
    t = p['props'].get(k) or []; o = []
    for i in range(0, len(t) - 3, 4):
        x, zz = t[i], t[i + 1]; d = (x - ox) * fx + (zz - oz) * fz; s = abs(-(x - ox) * fz + (zz - oz) * fx); q = math.hypot(x - ox, zz - oz); arbol = k in ('pino', 'arbol', 'bambu')
        top = alt(x, zz) + (17 * t[i + 3] if k == 'pino' else 8)
        if q < 14 or arbol and (d > -2 and s < 9 + d * .8 and d < 320 and top > eye - 1.5 - d * .17 or pag and math.hypot(x - pag[0], zz - pag[1]) < 16): tot += 1; continue
        o += t[i:i + 4]
    p['props'][k] = o
if pag:
    for a, d, sc in ((200, 15, .60), (235, 16, .55), (300, 15, .62), (340, 17, .55), (20, 16, .6), (75, 15, .62), (120, 16, .6)): p['props']['arbol'] += [round(pag[0] + math.cos(math.radians(a)) * d, 2), round(pag[1] + math.sin(math.radians(a)) * d, 2), round(a * .1, 2), sc]
    for s, d, sc in ((-13, 7, .7), (13, 6, .75), (-19, 15, .7), (20, 14, .7)): p['props']['arbol'] += [round(ox + fx * d - fz * s, 2), round(oz + fz * d + fx * s, 2), 1., sc]
for f in FS: J = json.load(open(f)); J['props'] = p['props']; J['wires'] = cab; json.dump(J, open(f, 'w'), ensure_ascii=False, separators=(',', ':'))
print(z, 'arboles sacados', tot)
