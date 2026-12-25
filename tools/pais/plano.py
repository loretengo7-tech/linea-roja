"""Dibujo del pais para mostrar: python3 plano.py <carpeta dem> <salida.png> <cache.npz>"""
import math, os, pickle, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy.ndimage import distance_transform_edt, gaussian_filter, zoom
import japon as J, costa, rutas
if not os.path.exists(sys.argv[3]): X, Z, T, H = costa.base(16, sys.argv[1]); pickle.dump((X, Z, T, H, rutas.red(X, Z, T, H, 48, False)), open(sys.argv[3], 'wb'))
X, Z, T, H, R = pickle.load(open(sys.argv[3], 'rb')); K = 1 / 8.; LET = '/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf'; JAP = '/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc'
t = zoom(T.astype(np.float32), 2, order=1); g = zoom(H.astype(np.float32), 2, order=1); h, w = t.shape; YY, XX = np.mgrid[0:h, 0:w].astype(np.float32); px = lambda x, z: ((x - J.X[0]) * K, (z - J.Z[0]) * K)
def isla(x, z, rx, rz):
    cx, cz = px(x, z); an = np.arctan2(YY - cz, XX - cx); d = (abs((XX - cx) / (rx * K)) ** 4 + abs((YY - cz) / (rz * K)) ** 4) ** .25 + .022 * np.sin(an * 7 + 1) + .014 * np.sin(an * 17) + .01 * np.sin(an * 31 + 2); t[d < 1] = 1; g[d < 1] = 4
isla(0, -60, 1800, 1720); isla(1900, 670, 330, 230)
tb = gaussian_filter(t, 1.2) > .5; dz, dx = np.gradient(gaussian_filter(g, .8), 1 / K); luz = np.clip(1 - .8 * dx - 1.0 * dz, .62, 1.25); d_o = distance_transform_edt(~tb)
def mez(v, ps): xs = [p[0] for p in ps]; return np.dstack([np.interp(v, xs, [p[1][i] for p in ps]) for i in range(3)])
tierra = mez(g, [(0, (196, 220, 146)), (12, (168, 208, 126)), (45, (116, 178, 100)), (95, (78, 142, 90)), (170, (112, 126, 100)), (260, (150, 142, 132)), (380, (200, 200, 208)), (460, (250, 251, 255))]) * luz[..., None]
mar = mez(d_o, [(0, (182, 230, 230)), (10, (120, 200, 218)), (38, (74, 158, 200)), (120, (46, 112, 168)), (380, (34, 86, 142))]); im = np.where(tb[..., None], tierra, mar); im[(d_o > 0) & (d_o < 2.2)] = (248, 248, 238)
im = Image.fromarray(np.clip(im, 0, 255).astype('u1')); D = ImageDraw.Draw(im); P = lambda q: px(*q); fo = lambda n: ImageFont.truetype(LET, n); fj = lambda n: ImageFont.truetype(JAP, n)
def linea(q, c, an): D.line([P(p) for p in q], fill=c, width=an, joint='curve')
def suave(q):
    q = np.array(q, float)
    for _ in range(4): q = np.vstack([q[:1], (q[:-2] + 2 * q[1:-1] + q[2:]) / 4, q[-1:]])
    return q
for r in R: linea(suave(r[4]), '#6a3a20', 10)
for r in R: linea(suave(r[4]), '#ffd45a', 6)
BY = J.POS['yokohama']
for q in ([(1900, 670), (1750, -900), (900, -3000), J.FIJOS['boca']], [(1900, 670), (2300, -1500), (BY[0], BY[1] + 420)]):
    n = 34; q = np.array([[np.interp(v, np.linspace(0, 1, len(q)), [p[k] for p in q]) for k in (0, 1)] for v in np.linspace(0, 1, n * 2)]); q = suave(q)
    for i in range(0, n * 2 - 1, 2): linea(q[i:i + 2], '#ffffff', 7)
def texto(x, y, a, b, tam=26, nuevo=False, c='#fff'):
    D.text((x, y), a, font=fo(tam), fill=c, anchor='mt', stroke_width=4, stroke_fill='#16202e'); y += tam + 3
    if b: f = (fj if any(ord(q) > 0x2e80 for q in b) else fo)(tam - 6); D.text((x, y + (tam - 6) // 2 + 2), b, font=f, fill='#fff', anchor='mm', stroke_width=3, stroke_fill='#16202e'); y += tam - 1
    if nuevo: D.rounded_rectangle([x - 33, y + 1, x + 33, y + 20], 8, fill='#ff5a7a'); D.text((x, y + 11), 'NUEVO', font=fo(14), fill='#fff', anchor='mm')
def caja(q, c, rx=480, rz=420): x, y = P(q); u, v = rx * K, rz * K; c_ = Image.new('RGBA', im.size) if False else None; D.rounded_rectangle([x - u, y - v, x + u, y + v], 12, outline='#16202e', width=8); D.rounded_rectangle([x - u + 2, y - v + 2, x + u - 2, y + v - 2], 10, outline=c, width=4); return x, y
LUEGO = {'Hakodate': (41.78, 140.6), 'Aomori': (40.75, 140.75), 'Sendai': (38.35, 140.75), 'Niigata': (37.75, 139.05), 'Matsuyama': (33.75, 132.8), 'Kōchi': (33.55, 133.6), 'Nagasaki': (32.85, 129.95), 'Kagoshima': (31.6, 130.6), 'Kumamoto': (32.75, 130.85), 'Asahikawa': (43.75, 142.4), 'Kushiro': (43.1, 144.3), 'Ise': (34.4, 136.6), 'Matsue': (35.35, 133.0), 'Tokushima': (33.95, 134.4)}
for n, q in LUEGO.items(): x, y = P(J.crudo(*q)); D.ellipse([x - 9, y - 9, x + 9, y + 9], fill='#ffffff', outline='#16202e', width=3); D.text((x + 15, y), n, font=fo(20), fill='#f4f4f4', anchor='lm', stroke_width=3, stroke_fill='#4a5a6a')
NUEVO = {'oze', 'miyajima', 'arashiyama', 'kamikochi', 'ine', 'magome', 'ouchi', 'miyama'}; NAT = {'oze', 'kamikochi', 'arashiyama', 'miyajima'}
for k, q in J.POS.items():
    c = '#ff5a3d' if J.L[k]['clase'] == 'ciudad' or k in ('kioto', 'kanazawa') else '#1fae5b' if k in NAT else '#ffab1a'; x, y = caja(q, c); n = J.L[k]['nombre'].replace(' Onsen', ''); texto(x, y - 36, n, J.L[k]['jp'], 19 if len(n) > 9 else 25, k in NUEVO)
for k, n, j in (('akihabara', 'Akihabara', '秋葉原'), ('shibuya', 'Shibuya', '渋谷'), ('tokio', 'Tokio', '東京')): x, y = caja(J.BARRIOS[k], '#ff5a3d', 480, 460); texto(x, y - 32, n, j, 24)
x, y = P(np.array(J.POS['fuji']) + J.CONO); texto(x, y + 4, 'Monte Fuji', '富士山', 27)
x, y = P((0, -60)); D.rounded_rectangle([x - 190, y - 180, x + 190, y + 180], 30, outline='#ff4fa3', width=6); texto(x, y - 50, 'Ciudad Neón', 'isla', 48, c='#ffd0ea')
for q, a in (((-1750, -2500), 'Túnel al Fuji'), ((4150, -2300), 'Puente a Yokohama y Tokio')): x, y = P(q); D.text((x, y), a, font=fo(27), fill='#fff', anchor='mm', stroke_width=4, stroke_fill='#16202e')
for q, a in (((-9200, -15500), '日本海'), ((9200, -7500), '太平洋')): x, y = P(q); D.text((x, y), a, font=fj(64), fill='#8fc4e6', anchor='mm')
x, y = 90, 90; D.rounded_rectangle([x - 40, y - 40, x + 960, y + 640], 30, fill='#1c2433'); D.text((x, y), 'Akai Yoru 2.0 · Japón', font=fo(76), fill='#fff')
for i, (c, q) in enumerate((('#ff5a3d', 'Ciudades'), ('#ffab1a', 'Pueblos'), ('#1fae5b', 'Naturaleza y lugares famosos'), ('#ffd45a', 'Rutas para manejar'), ('#ff4fa3', 'Ciudad Neón, en su isla'), ('#ffffff', 'Lugar libre para sumar después'))): yy = y + 128 + i * 68; D.rounded_rectangle([x, yy + 6, x + 46, yy + 40], 8, fill=c); D.text((x + 70, yy), q, font=fo(42), fill='#fff')
yy = y + 560; D.line([x, yy + 20, x + 5000 * K, yy + 20], fill='#fff', width=6); D.text((x + 5000 * K + 20, yy), '5 km', font=fo(36), fill='#fff')
im.save(sys.argv[2]); a, b = P((-7300, -12300)); c, d = P((5200, 1900)); im.crop((int(a), int(b), int(c), int(d))).save(sys.argv[2].replace('.png', '_centro.png')); print(im.size, len(R), 'rutas', round(sum(math.dist(p, q) for r in R for p, q in zip(r[4], r[4][1:])) / 1000), 'km')
