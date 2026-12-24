"""Mapa del barrio visto de arriba -> assets/<zona>/mapa.png  (norte arriba, 1.6 px por metro; cubre Z.MAPA en metros del juego)
Uso: ZONA=<zona> python3 tools/shibuya/mapa.py <trabajo>"""
import json, pickle, sys
from PIL import Image, ImageDraw
from shapely.geometry import LineString
sys.path.insert(0, 'tools/shibuya')
from zona import Z, ID
class B: pass
class U(pickle.Unpickler):
    def find_class(self, m, n):
        return B if n == 'B' else super().find_class(m, n)
W = sys.argv[1]
RECT = (Z.MAPA[0], Z.MAPA[1], Z.MAPA[0] + Z.MAPA[2], Z.MAPA[1] + Z.MAPA[3])       # x0, z0, x1, z1
K, SS = 1.6, 2                      # px por metro y sobremuestreo
C = U(open(W + '/calle.pkl', 'rb')).load(); E = U(open(W + '/edif.pkl', 'rb')).load(); J = json.load(open(f'assets/{ID}/plano.json'))
w, h = int((RECT[2] - RECT[0]) * K * SS), int((RECT[3] - RECT[1]) * K * SS)
im = Image.new('RGB', (w, h), '#20242b'); d = ImageDraw.Draw(im)
def px(x, n): return ((x - RECT[0]) * K * SS, (-n - RECT[1]) * K * SS)     # n: metros al norte
def fill(g, c):
    for p in getattr(g, 'geoms', [g]):
        if p.geom_type != 'Polygon' or p.is_empty: continue
        d.polygon([px(*q[:2]) for q in p.exterior.coords], fill=c)
        for r in p.interiors: d.polygon([px(*q[:2]) for q in r.coords], fill=HOLE)
HOLE = '#2b3038'
def alto(o): v = float(getattr(o, 'h', 10) or 10); return v if v > 0 else 10.0      # sin medir o NaN
fill(C['foot'], '#2b3038'); fill(C['lots'], '#31363f'); fill(C['alley'], '#4b505a'); fill(C['walk'], '#545a65')
HOLE = '#31363f'
from shapely.geometry import Polygon
for q in Z.VERDE: d.polygon([px(*p) for p in q], fill='#2f4a38')
for q in J['agua']: d.polygon([px(x, -z) for x, z in q], fill='#24506e')
for e in J['edges']:                # calzadas: por el eje, sin agujeros
    p = [px(q[0], -q[2] if len(q) > 2 else -q[1]) for q in e['p']]
    d.line(p, fill='#737a87', width=int(e['w'] * K * SS), joint='curve')
    for q in p: r = e['w'] * K * SS / 2; d.ellipse([q[0] - r, q[1] - r, q[0] + r, q[1] + r], fill='#737a87')
for x1, z1, x2, z2, ww, *_ in J['cross']:   # cebras
    L = LineString([(x1, z1), (x2, z2)]); n = max(1, int(L.length / 1.6))
    for i in range(n):
        a, b = L.interpolate(i * 1.6), L.interpolate(i * 1.6 + .8); d.line([px(a.x, -a.y), px(b.x, -b.y)], fill='#c8ccd2', width=int(ww * K * SS))
for o in sorted(E['all_b'], key=alto):
    f = min(1, alto(o) / 160); c = tuple(int(a + (b - a) * f ** .6) for a, b in zip((62, 68, 80), (118, 132, 156)))
    for p in getattr(o.f, 'geoms', [o.f]):
        q = [px(*v[:2]) for v in p.exterior.coords]; d.polygon(q, fill=c); d.line(q, fill=(30, 34, 41), width=2)
for l in E['lotsH']:
    q = [px(*v[:2]) for v in l['poly'].exterior.coords]; d.polygon(q, fill='#5b4a38'); d.line(q, fill='#c79a5a', width=3)
import numpy as np
for R_ in J['rails']:               # las vias por donde pasan los trenes: [z, x, y]
    T = np.array(R_['p']); r = [px(x, -z) for z, x, _ in T]
    d.line(r, fill='#1b1e24', width=int(9 * K * SS), joint='curve'); d.line(r, fill='#c9d2dc', width=int(1.6 * K * SS), joint='curve')
im.resize((w // SS, h // SS), Image.LANCZOS).quantize(64, dither=Image.Dither.NONE).save(f'assets/{ID}/mapa.png', optimize=True)
print(im.size, w // SS, h // SS)
