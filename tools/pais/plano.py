"""Dibujo del pais para mostrar: python3 plano.py <carpeta dem> <salida.png>"""
import math, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from scipy.ndimage import distance_transform_edt, gaussian_filter, zoom
import japon as J, costa, rutas
F = '/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc'; X, Z, T, H = costa.base(16, sys.argv[1]); R = rutas.red(X, Z, T, H); K = 1 / 6.; ALTO = 12800; w, h = int((J.X[1] - J.X[0]) * K), int(ALTO * K); px = lambda x, z: ((x - J.X[0]) * K, (z - J.Z[0]) * K)
f = 16 * K; t = np.zeros((h, w)); g = np.zeros((h, w)); a = zoom(T.astype(float), f, order=1); b = zoom(H, f, order=1); m = min(h, a.shape[0]); n = min(w, a.shape[1]); t[:m, :n] = a[:m, :n]; g[:m, :n] = b[:m, :n]
YY, XX = np.mgrid[0:h, 0:w]
def isla(x, z, rx, rz, giro=0.):      # las zonas que ya existen, al sur de la bahia
    cx, cz = px(x, z); an = np.arctan2(YY - cz, XX - cx); d = (abs((XX - cx) / (rx * K)) ** 5 + abs((YY - cz) / (rz * K)) ** 5) ** .2 + .018 * np.sin(an * 7 + 1) + .012 * np.sin(an * 17) + .008 * np.sin(an * 31 + 2); t[d < 1] = 1; g[d < 1] = np.maximum(g[d < 1], 4)
isla(0, -120, 1750, 1650); isla(1850, 670, 330, 210); isla(3400, 640, 620, 1550)
tb = gaussian_filter(t, 1.6) > .5; dz, dx = np.gradient(gaussian_filter(g, .8), 1 / K); luz = np.clip(1 - .75 * dx - .95 * dz, .66, 1.22); d_o = distance_transform_edt(~tb)
def mez(v, ps): xs = [p[0] for p in ps]; return np.dstack([np.interp(v, xs, [p[1][i] for p in ps]) for i in range(3)])
tierra = mez(g, [(0, (190, 214, 142)), (12, (163, 203, 124)), (45, (112, 172, 98)), (95, (76, 138, 88)), (170, (112, 126, 100)), (260, (150, 142, 132)), (380, (196, 196, 204)), (460, (250, 251, 255))]) * luz[..., None]
mar = mez(d_o, [(0, (178, 226, 228)), (12, (120, 200, 218)), (45, (74, 158, 200)), (130, (46, 112, 168)), (400, (34, 86, 142))]); im = np.where(tb[..., None], tierra, mar); im[(d_o > 0) & (d_o < 2.2)] = (246, 246, 236)
im = Image.fromarray(np.clip(im, 0, 255).astype('u1')); s = 2; im = im.resize((w * s, h * s), Image.LANCZOS); D = ImageDraw.Draw(im); P = lambda q: tuple(v * s for v in px(*q)); fo = lambda n: ImageFont.truetype('/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf', n * s); fj = lambda n: ImageFont.truetype(F, n * s)
def linea(q, c, an): D.line([P(p) for p in q], fill=c, width=an * s, joint='curve')
def suave(q):
    q = np.array(q, float)
    for _ in range(3): q = np.vstack([q[:1], (q[:-2] + 2 * q[1:-1] + q[2:]) / 4, q[-1:]])
    return q
for r in R:
    if r[2]: linea(suave(r[4]), '#6a3a20', 9)
for r in R:
    if r[2]: linea(suave(r[4]), '#ffd45a', 5)
tunel = [(1850, 670), (2060, -300), (2080, -1500), J.FIJOS['boca']]
for q in (tunel, [(1750, 300), (1850, 670)], [(1850, 670), (2700, 640)]):
    for i in range(0, 60, 2): a_, b_ = [np.array([np.interp(v, np.linspace(0, 1, len(q)), [p[k] for p in q]) for k in (0, 1)]) for v in (i / 60, (i + 1) / 60)]; linea([a_, b_], '#ffffff', 3)
def texto(x, y, a, b, c, tam=24, nuevo=False):
    D.text((x, y), a, font=fo(tam), fill=c, anchor='mt', stroke_width=3 * s, stroke_fill='#16202e'); y += (tam + 5) * s
    if b: D.text((x, y), b, font=(fj if any(ord(q) > 0x2e80 for q in b) else fo)(tam - 6), fill='#fff', anchor='mt', stroke_width=2 * s, stroke_fill='#16202e'); y += tam * s
    if nuevo: r = 27 * s; D.rounded_rectangle([x - r, y + 1 * s, x + r, y + 19 * s], 8 * s, fill='#ff5a7a'); D.text((x, y + 10 * s), 'NUEVO', font=fo(12), fill='#fff', anchor='mm')
NUEVO = {'oze', 'miyajima', 'arashiyama', 'kamikochi', 'ine', 'magome', 'ouchi', 'miyama'}; NAT = {'oze', 'kamikochi', 'arashiyama', 'miyajima'}
for k, (a, b) in J.POS.items():
    c = '#e4573d' if J.L[k]['clase'] == 'ciudad' or k in ('kioto', 'kanazawa') else '#2f9e5b' if k in NAT else '#e0a020'; x, y = P((a, b)); u = 480 * K * s; v = 420 * K * s
    D.rounded_rectangle([x - u, y - v, x + u, y + v], 10 * s, outline=c, width=3 * s); D.ellipse([x - 7 * s, y - 32 * s, x + 7 * s, y - 18 * s], fill=c, outline='#fff', width=2 * s); texto(x, y - 14 * s, J.L[k]['nombre'].replace(' Onsen', ''), J.L[k]['jp'], '#ffffff', 21 if len(J.L[k]['nombre']) > 9 else 24, k in NUEVO)
c = np.array(J.POS['fuji']) + J.CONO; x, y = P(c); texto(x, y + 30 * s, 'Monte Fuji', '富士山', '#ffffff', 32)
for (x_, z_, a, b) in ((0, -250, 'Ciudad Neón', 'ya está en el juego'), (1850, 760, 'Isla', ''), (3400, -420, 'Akihabara', '秋葉原'), (3400, 560, 'Shibuya', '渋谷'), (3400, 1560, 'Tokio', '東京')): x, y = P((x_, z_)); texto(x, y, a, b, '#ffffff', 40 if x_ == 0 else 26)
x, y = P((2560, -1500)); texto(x + 60 * s, y, 'Túnel nuevo', 'sale frente al Fuji', '#ffffff', 26)
x, y = 46 * s, h * s - 330 * s; D.rounded_rectangle([x - 16 * s, y - 14 * s, x + 470 * s, y + 262 * s], 14 * s, fill='#1c2433'); D.text((x, y), 'Akai Yoru 2.0 · un solo país', font=fo(24), fill='#fff')
for i, (c, q) in enumerate((('#e4573d', 'Ciudades'), ('#e0a020', 'Pueblos'), ('#2f9e5b', 'Naturaleza y lugares famosos'), ('#ffd45a', 'Rutas para manejar'), ('#ffffff', 'Túneles por abajo del mar'))): yy = y + (50 + i * 30) * s; D.rectangle([x, yy + 5 * s, x + 22 * s, yy + 17 * s], fill=c); D.text((x + 34 * s, yy), q, font=fo(16), fill='#fff')
q = 1000 * K * s; yy = y + 214 * s; D.line([x, yy + 12 * s, x + q, yy + 12 * s], fill='#fff', width=3 * s); D.text((x + q + 12 * s, yy), '1 km en el juego', font=fo(15), fill='#fff')
im.save(sys.argv[2], quality=92); lar = [sum(math.dist(p, q_) for p, q_ in zip(r[4], r[4][1:])) for r in R if r[2]]; print(im.size, len(lar), 'rutas', round(sum(lar) / 1000, 1), 'km')
