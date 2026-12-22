#!/usr/bin/env python3
"""Carteles de neon, publicidad y texturas urbanas de Ciudad Neon (todo original, marcas inventadas)."""
import os, math, random
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageChops
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); O = R + '/assets/textures/'
F = R + '/assets/fonts/barlow-condensed-latin-700-normal.woff2'


def ft(s, _c={}):
    if s not in _c:
        try: _c[s] = ImageFont.truetype(F, s)
        except OSError:   # Pillow sin brotli: convierte en memoria (pip install fonttools brotli)
            import io; from fontTools.ttLib import TTFont
            t = TTFont(F); t.flavor = None; o = io.BytesIO(); t.save(o); o.seek(0); _c[s] = ImageFont.truetype(o, s)
    return _c[s]


random.seed(11)
COL = [(255, 60, 200), (0, 229, 255), (255, 90, 40), (255, 210, 60), (90, 255, 140), (150, 100, 255), (255, 50, 70), (240, 245, 255)]


def glow(im, r=9, k=1.3):
    b = im.filter(ImageFilter.GaussianBlur(r)).point(lambda v: min(255, int(v * k)))
    return ImageChops.screen(im, b)


def glyph(d, x, y, s, c, w):
    """Ideograma inventado: trazos sobre una reticula (no es ningun idioma real)."""
    pts = [(x + s * (.12 + .38 * i), y + s * (.12 + .38 * j)) for j in range(3) for i in range(3)]
    for _ in range(random.randint(4, 6)):
        a, b = random.sample(range(9), 2)
        if a % 3 == b % 3 or a // 3 == b // 3 or random.random() < .3: d.line([pts[a], pts[b]], fill=c, width=w)
    d.line([pts[0], pts[2]], fill=c, width=w)
    if random.random() < .5: d.rectangle([pts[3][0], pts[3][1], pts[8][0], pts[8][1]], outline=c, width=w)


W = Image.new('RGB', (2048, 2048))
NAMES = ['KURO RAMEN', 'PRISMA', 'VOLTAJE', 'HOTEL CÁPSULA', 'NEXO', 'ÓRBITA CAFÉ', '24 HORAS', 'ÓPTICA LUX', 'SAKE BAR', 'TATUAJES', 'KARAOKE', 'LAVANDERÍA', 'CIBER-CLÍNICA', 'PIZZA LUNA', 'ARCADE', 'BOXEO', 'FARMACIA', 'LIBROS', 'SUSHI', 'FLORES',
         'DISCOS', 'CAMBIO', 'IMPLANTES', 'MASAJES', 'TÉ VERDE', 'ABIERTO', 'DATOS', 'JOYAS', 'BILLAR', 'MEMORIA', 'DELIVERY', 'NEÓN']
for i, n in enumerate(NAMES):
    c = COL[(i * 5) % 8]; im = Image.new('RGB', (512, 128)); d = ImageDraw.Draw(im); st = i % 4
    if st == 0: d.rounded_rectangle([8, 8, 503, 119], 20, outline=c, width=6)
    if st == 1: d.rectangle([0, 0, 511, 127], fill=tuple(v // 3 for v in c)); c = (255, 255, 255)
    if st == 2: d.line([(20, 116), (492, 116)], fill=COL[(i * 3) % 8], width=6)
    s = 80
    while ft(s).getlength(n) > 440: s -= 3
    x = (512 - ft(s).getlength(n)) / 2
    if len(n) < 7:
        for k in (0, 1): glyph(d, 26 + k * 378, 28, 72, COL[(i + 3) % 8], 5)
    d.text((x, 64), n, font=ft(s), fill=c, anchor='lm'); W.paste(glow(im), ((i % 4) * 512, (i // 4) * 128))
for i in range(32):
    c = COL[(i * 3 + 1) % 8]; im = Image.new('RGB', (128, 512)); d = ImageDraw.Draw(im)
    if i % 3 == 0: d.rounded_rectangle([6, 6, 121, 505], 16, outline=COL[(i + 4) % 8], width=5)
    elif i % 3 == 1: d.rectangle([0, 0, 127, 511], fill=tuple(v // 4 for v in c))
    if i % 2:
        n = NAMES[(i * 7) % 32].split()[0][:7]; s = min(76, 470 // len(n))
        for k, ch in enumerate(n): d.text((64, 26 + s * .5 + k * (460 / len(n))), ch, font=ft(s), fill=c, anchor='mm')
    else:
        for k in range(4): glyph(d, 20, 24 + k * 118, 90, c, 8)
    W.paste(glow(im), ((i % 16) * 128, 1024 + (i // 16) * 512))
W.save(O + 'neon_signs.png')
A = Image.new('RGB', (2048, 1024))
AD = [('NEXO', 'conectá tu mente'), ('AURORA', 'manejá el mañana'), ('VOLTA E', '0 emisiones · 340 kW'), ('ÓRBITA', 'café de altura'), ('PRISMA', 'esta noche'), ('LÍNEA ROJA', 'corré hoy'), ('KURO', 'ramen 24 h'), ('MERIDIANO', 'tu banco, tu ritmo')]
yy, xx = np.mgrid[0:512, 0:512] / 512.0
for i, (a, b) in enumerate(AD):
    c1, c2, c3 = [np.array(COL[(i * k + o) % 8]) / 255 for k, o in ((3, 0), (5, 2), (7, 5))]
    t = [np.clip(np.hypot(xx - .5, yy - .42) * 1.6, 0, 1), yy, np.abs(np.sin(xx * 9 + yy * 5)), (xx + yy) / 2, np.clip(np.abs(xx - .5) * 2, 0, 1), np.abs(np.sin(yy * 14)) * xx, np.hypot(xx - .3, yy - .3), np.mod(xx * 4 + yy * 2, 1)][i][..., None]
    bg = c1 * (1 - t) * .8 + c2 * t * .38
    im = Image.fromarray((np.clip(bg, 0, 1) * 255).astype(np.uint8)); d = ImageDraw.Draw(im); c3 = tuple(int(v * 255) for v in c3)
    if i in (0, 4): [d.ellipse([256 - r, 200 - r, 256 + r, 200 + r], outline=c3, width=7) for r in range(30, 170, 26)]
    if i in (1, 2, 5):   # silueta de auto
        d.polygon([(40, 300), (60, 250), (150, 235), (215, 185), (330, 185), (400, 240), (465, 255), (475, 300)], fill=(12, 12, 18)); [d.ellipse([x - 36, 262, x + 36, 334], fill=(12, 12, 18), outline=c3, width=6) for x in (130, 390)]; d.line([(60, 262), (470, 262)], fill=c3, width=4)
    if i in (3, 6): d.polygon([(170, 150), (342, 150), (316, 310), (196, 310)], fill=(245, 240, 230)); d.arc([320, 175, 380, 255], -90, 90, fill=(245, 240, 230), width=14); [d.line([(205 + k * 34 + 10 * math.sin(y / 9), y) for y in range(60, 140, 4)], fill=(255, 255, 255), width=6) for k in range(3)]
    if i == 7: [d.rectangle([110 + k * 62, 300 - h, 150 + k * 62, 300], fill=c3) for k, h in enumerate((60, 110, 90, 170, 210))]
    s = 110
    while ft(s).getlength(a) > 440: s -= 4
    d.text((256, 400), a, font=ft(s), fill=(255, 255, 255), anchor='mm'); d.text((256, 470), b, font=ft(34), fill=(255, 255, 255), anchor='mm'); A.paste(glow(im, 12, .7), ((i % 4) * 512, (i // 4) * 512))
A.save(O + 'ads.png')
# Placas de megaestructura: R = altura, G = suciedad, B = luces
n = 1024; h = np.full((n, n), .5, np.float32); lt = np.zeros((n, n), np.float32); rng = np.random.default_rng(5)
for _ in range(900):
    w_, h_ = rng.integers(10, 150), rng.integers(8, 90); x, y = rng.integers(0, n), rng.integers(0, n); v = rng.uniform(.25, .95); ix = np.arange(x, x + w_) % n; iy = np.arange(y, y + h_) % n; h[np.ix_(iy, ix)] = v
    if rng.random() < .22: h[np.ix_(iy[::6], ix)] = v * .6
    if rng.random() < .16: lt[np.ix_(iy[h_ // 2:h_ // 2 + 3], ix[4:-4:9])] = 1
for _ in range(60): y = rng.integers(0, n); h[y:y + 5, :] = .9
for _ in range(40): x = rng.integers(0, n); h[:, x:x + 6] = .95
f = np.hypot(*np.meshgrid(np.fft.fftfreq(n) * n, np.fft.fftfreq(n) * n)); f[0, 0] = 1; g = np.fft.ifft2(np.fft.fft2(rng.standard_normal((n, n))) * f ** -1.3).real; g = (g - g.min()) / np.ptp(g)
Image.fromarray((np.dstack([h, g, lt]) * 255).astype(np.uint8)).save(O + 'greeble.png')
