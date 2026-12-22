#!/usr/bin/env python3
"""Genera las texturas procedurales del juego y adapta las CC0. Uso: gen_textures.py <carpeta_fuentes>"""
import sys, os, math, glob
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from scipy import ndimage as ndi
A = sys.argv[1]
O = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'assets', 'textures')
rng = np.random.default_rng(7)


def noise(n, beta, seed=0, lo=1, hi=None):
    """Ruido fractal que se repite sin costuras (espectro 1/f^beta)."""
    r = np.random.default_rng(seed)
    f = np.hypot(*np.meshgrid(np.fft.fftfreq(n) * n, np.fft.fftfreq(n) * n))
    f[0, 0] = 1
    a = f ** (-beta)
    a[f < lo] = 0
    if hi:
        a[f > hi] = 0
    x = np.fft.ifft2(np.fft.fft2(r.standard_normal((n, n))) * a).real
    return (x - x.mean()) / x.std()


def normal(h, k):
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * k
    gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * k
    n = np.dstack([-gx, gy, np.ones_like(h)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    return n * .5 + .5


def save(name, a, mode=None):
    a = np.clip(a, 0, 1)
    Image.fromarray((a * 255 + .5).astype(np.uint8), mode).save(os.path.join(O, name))


def asphalt():
    n = 1024
    # Aridos: celdas de Voronoi periodicas -> piedritas de distinta altura y tono
    pts = rng.random((26000, 2)) * n
    lab = np.zeros((n, n), np.int32)
    ij = pts.astype(int) % n
    lab[ij[:, 0], ij[:, 1]] = np.arange(1, len(pts) + 1)
    t = np.tile(lab, (3, 3))[n - 32:2 * n + 32, n - 32:2 * n + 32]
    d, idx = ndi.distance_transform_edt(t == 0, return_indices=True)
    cell = t[idx[0], idx[1]][32:-32, 32:-32]
    d = d[32:-32, 32:-32]
    tone = rng.random(len(pts) + 1)
    h = np.clip(1 - d / 4.2, 0, 1) ** .6 * (.35 + .65 * tone[cell])
    big = noise(n, 1.6, 3)
    alb = .40 + .16 * (tone[cell] - .5) * (h > .25) - .11 * (h < .22) + .016 * big + .02 * noise(n, .2, 4)
    crack = np.abs(noise(n, 1.9, 9))
    alb *= 1 - .22 * np.clip(1 - crack / .02, 0, 1) * (noise(n, 2, 12) > .9)
    save('asphalt_albedo.png', np.dstack([alb * 1.0, alb * .99, alb * .975, ]))
    nr = normal(ndi.gaussian_filter(h, .7, mode='wrap'), 1.5)
    # B guarda la altura: se usa para que los charcos llenen primero los huecos
    save('asphalt_nh.png', np.dstack([nr[..., 0], nr[..., 1], np.clip(h * .7 + .15 + .1 * big, 0, 1)]))


def ground(name, alb, nrm, rgh=None, size=1024, flip=False, gain=1.):
    a = Image.open(alb).convert('RGB').resize((size, size), Image.LANCZOS)
    m = Image.open(nrm)
    im = np.asarray(m.convert('RGBA' if m.mode == 'RGBA' else 'RGB').resize((size, size), Image.LANCZOS), np.float32) / 255
    a = np.asarray(a, np.float32) / 255 * gain
    r = im[..., 3] if im.shape[2] == 4 else (np.asarray(Image.open(rgh).convert('L').resize((size, size)), np.float32) / 255 if rgh else np.full(a.shape[:2], .85))
    save(f'{name}_albedo.png', a)
    save(f'{name}_nr.png', np.dstack([im[..., 0], 1 - im[..., 1] if flip else im[..., 1], r]))


def macro():
    n = 512
    save('noise.png', np.dstack([noise(n, 1.5, 1) * .16 + .5, noise(n, 1.2, 2) * .16 + .5, noise(n, .7, 3) * .16 + .5]))
    # Nubes: cumulus con bordes definidos (R densidad, G detalle, B cirros)
    c = noise(1024, 1.55, 21)
    det = noise(1024, .95, 22)
    cir = noise(1024, 1.35, 23)
    x = np.linspace(0, 1, 1024)
    cir = np.stack([np.roll(ndi.zoom(cir, (1, 1))[i], int(90 * math.sin(6.283 * i / 1024))) for i in range(1024)])
    cir = ndi.uniform_filter1d(cir, 60, axis=1, mode='wrap')
    cir = (cir - cir.mean()) / cir.std()
    save('clouds.png', np.dstack([c * .17 + .5, det * .17 + .5, cir * .17 + .5]))


def concrete():
    n = 512
    h = noise(n, 1.1, 31)
    pits = noise(n, .3, 32) > 2.3
    st = ndi.gaussian_filter1d(noise(n, .4, 33), 40, axis=0, mode='wrap')
    a = .56 + .035 * h + .10 * st / (st.std() * 6) - .15 * ndi.gaussian_filter(pits * 1., .8)
    save('concrete_albedo.png', np.dstack([a, a * .985, a * .95]))
    nr = normal(.4 * h - 2 * ndi.gaussian_filter(pits * 1., 1), .35)
    save('concrete_nr.png', np.dstack([nr[..., 0], nr[..., 1], .82 + .05 * h]))


def leafcard(name, n, fn):
    """Dibuja a 2x y expande el color bajo la transparencia para que no aparezcan halos."""
    im = Image.new('RGBA', (n * 2, n * 2), (0, 0, 0, 0))
    fn(ImageDraw.Draw(im), n * 2)
    im = im.resize((n, n), Image.LANCZOS)
    a = np.asarray(im, np.float32) / 255
    al = a[..., 3]
    _, idx = ndi.distance_transform_edt(al < .6, return_indices=True)
    a[..., :3] = a[..., :3][idx[0], idx[1]]
    save(name, a, 'RGBA')


def pine(d, n):
    r = np.random.default_rng(5)

    def twig(x, y, ang, ln, w):
        ex, ey = x + math.cos(ang) * ln, y + math.sin(ang) * ln
        d.line([x, y, ex, ey], fill=(74, 56, 40, 255), width=int(max(2, w)))
        k = int(ln / 2.6)
        for i in range(k):
            t = i / k
            px, py = x + (ex - x) * t, y + (ey - y) * t
            for s in (-1, 1):
                a = ang + s * (.75 + r.normal() * .22)
                l = n * .032 * (1.1 - .5 * t) * (1 + r.normal() * .2)
                g = r.uniform(.55, 1.15)
                c = (int(52 * g), int(78 * g), int(40 * g), 255)
                d.line([px, py, px + math.cos(a) * l, py + math.sin(a) * l], fill=c, width=3)
    # Rama principal hacia arriba con ramitas laterales
    base = (n * .5, n * .99)
    twig(*base, -math.pi / 2, n * .93, n * .012)
    for i in range(26):
        t = .04 + .9 * i / 26
        y = n * .99 - n * .93 * t
        for s in (-1, 1):
            ln = n * .47 * (1 - t) ** .75 * r.uniform(.8, 1.05) + n * .03
            twig(n * .5, y, -math.pi / 2 + s * r.uniform(.75, 1.0), ln, 4)


def broad(d, n):
    r = np.random.default_rng(6)
    for i in range(16):
        a = r.uniform(0, 6.28)
        d.line([n / 2, n / 2, n / 2 + math.cos(a) * n * .4, n / 2 + math.sin(a) * n * .4], fill=(70, 58, 42, 255), width=6)
    for i in range(1500):
        rad = n * .46 * math.sqrt(r.random())
        a = r.uniform(0, 6.28)
        x, y = n / 2 + rad * math.cos(a), n / 2 + rad * math.sin(a)
        l, w, t = n * r.uniform(.018, .032), n * r.uniform(.008, .013), r.uniform(0, 6.28)
        g = r.uniform(.5, 1.2) * (.75 + .25 * i / 1500)
        c = (int(82 * g), int(104 * g), int(44 * g), 255)
        q = [(x + math.cos(t) * l * u - math.sin(t) * w * v, y + math.sin(t) * l * u + math.cos(t) * w * v) for u, v in [(-1, 0), (-.4, .9), (.3, .8), (1, 0), (.3, -.8), (-.4, -.9)]]
        d.polygon(q, fill=c)
        d.line([q[0], q[3]], fill=(int(110 * g), int(130 * g), int(70 * g), 255), width=1)


def palm(d, n):
    r = np.random.default_rng(8)
    d.line([n * .5, n, n * .5, n * .02], fill=(120, 116, 66, 255), width=int(n * .012))
    for i in range(110):
        t = i / 110
        y = n * (1 - .97 * t) - n * .01
        for s in (-1, 1):
            l = n * .46 * math.sin(math.pi * min(1, .16 + t * .86)) ** .6 * r.uniform(.88, 1.03)
            a = -math.pi / 2 + s * (1.15 - .75 * t + r.normal() * .05)
            g = r.uniform(.6, 1.15)
            ex, ey = n * .5 + math.cos(a) * l, y + math.sin(a) * l * .8
            w = n * .0052
            d.polygon([(n * .5, y - w), (n * .5, y + w), ((n * .5 + ex) / 2, (y + ey) / 2 + w), (ex, ey), ((n * .5 + ex) / 2, (y + ey) / 2 - w)], fill=(int(80 * g), int(104 * g), int(46 * g), 255))


def grass(d, n, dry=False):
    r = np.random.default_rng(9)
    for i in range(520):
        x = n * (.5 + r.normal() * .19)
        h = n * r.uniform(.3, .95)
        b = r.normal() * n * .13
        g = r.uniform(.5, 1.2)
        c = (int(150 * g), int(124 * g), int(72 * g), 255) if dry else (int(92 * g), int(110 * g), int(46 * g), 255)
        w = n * .005
        d.polygon([(x - w, n), (x + w, n), (x + b * .4 + w * .7, n - h * .6), (x + b, n - h), (x + b * .4 - w * .7, n - h * .6)], fill=c)


def bark():
    n = 512
    h = ndi.gaussian_filter1d(noise(n, .7, 41), 14, axis=0, mode='wrap')
    h = h / h.std()
    a = .27 + .07 * h + .02 * noise(n, .4, 42)
    save('bark_albedo.png', np.dstack([a * 1.05, a * .9, a * .76]))


def fx():
    n = 256
    y, x = np.mgrid[-1:1:n * 1j, -1:1:n * 1j]
    r = np.hypot(x, y)
    # 4 bocanadas de humo en una hoja 2x2
    sheet = np.zeros((n * 2, n * 2, 4), np.float32)
    for i in range(4):
        nz = noise(n, 1.4, 60 + i)
        a = np.clip(1 - r, 0, 1) ** 1.1 * np.clip(.62 + .34 * nz, 0, 1.3)
        lit = np.clip(.78 + .1 * nz - .16 * y, 0, 1)
        sheet[(i // 2) * n:(i // 2 + 1) * n, (i % 2) * n:(i % 2 + 1) * n] = np.dstack([lit, lit, lit, np.clip(a, 0, 1)])
    save('smoke.png', sheet, 'RGBA')
    g = np.clip(1 - r, 0, 1)
    save('glow.png', np.dstack([np.ones_like(g)] * 3 + [g ** 2.6]), 'RGBA')
    fl = g ** 3 + .5 * np.exp(-np.abs(y) * 42) * np.clip(1 - np.abs(x), 0, 1) ** 2 + .15 * np.exp(-np.abs(x) * 60) * np.clip(1 - np.abs(y), 0, 1) ** 2
    save('flare.png', np.dstack([np.ones_like(g)] * 3 + [np.clip(fl, 0, 1)]), 'RGBA')
    # Sombra de contacto del auto
    q = np.maximum(np.abs(x) - .52, 0) ** 2 + np.maximum(np.abs(y) - .68, 0) ** 2
    sh = np.exp(-q * 26)
    save('contact_shadow.png', np.dstack([np.zeros_like(sh)] * 3 + [sh * .92 * np.clip((1 - np.maximum(np.abs(x), np.abs(y))) * 8, 0, 1)]), 'RGBA')
    # Huella de neumatico
    m = np.clip(1 - np.abs(x) ** 6, 0, 1) * (.72 + .2 * np.cos(x * 26)) * np.clip(.9 + .12 * noise(n, .8, 70), 0, 1)
    save('skid.png', np.dstack([np.zeros_like(m)] * 3 + [m]), 'RGBA')


def uni_font(ch, size, cache={}):
    from fontTools.ttLib import TTFont
    if not cache:
        for f in glob.glob(A + '/dela/package/files/*400-normal.woff2'):
            t = TTFont(f)
            p = f + '.ttf'
            if not os.path.exists(p):
                t.flavor = None
                t.save(p)
            for c in t.getBestCmap():
                cache.setdefault(chr(c), p)
    return ImageFont.truetype(cache[ch], size) if ch in cache else None


def text(d, s, box, vert, fill):
    x0, y0, x1, y1 = box
    n = len(s)
    size = int(min((y1 - y0) / n * .92, (x1 - x0) * .86) if vert else min((x1 - x0) / n * .98, (y1 - y0) * .8))
    for i, ch in enumerate(s):
        f = uni_font(ch, size)
        if not f:
            continue
        cx, cy = ((x0 + x1) / 2, y0 + (y1 - y0) * (i + .5) / n) if vert else (x0 + (x1 - x0) * (i + .5) / n, (y0 + y1) / 2)
        d.text((cx, cy), ch, font=f, fill=fill, anchor='mm')


def signs():
    """Atlas de carteles: 8 verticales (fila superior) y 8 horizontales. Textos inventados y genericos."""
    n = 2048
    im = Image.new('RGB', (n, n), (0, 0, 0))
    glow = Image.new('RGB', (n, n), (0, 0, 0))
    pal = [(255, 60, 90), (60, 220, 255), (255, 190, 60), (120, 255, 170), (255, 90, 220), (255, 255, 245), (90, 130, 255), (255, 120, 40)]
    V = ['夜の街', '高速', '居酒屋', '未来都市', 'ラーメン', '薬局', '純喫茶', 'カラオケ']
    H = ['ネオン横丁', '東京夜景', '寿司', '電気街', '営業中', 'ゲーム', '首都高速', '赤線']
    d, g = ImageDraw.Draw(im), ImageDraw.Draw(glow)
    for i, s in enumerate(V):
        b = (i * 256 + 12, 12, i * 256 + 244, 1012)
        c = pal[i]
        solid = i in (2, 5)
        d.rounded_rectangle(b, 18, fill=tuple(int(v * .82) for v in c) if solid else tuple(int(v * .06) for v in c), outline=c, width=9)
        text(d, s, (b[0] + 18, b[1] + 26, b[2] - 18, b[3] - 26), True, (20, 14, 12) if solid else tuple(min(255, int(v * .5 + 140)) for v in c))
        text(g, s, (b[0] + 18, b[1] + 26, b[2] - 18, b[3] - 26), True, (0, 0, 0) if solid else c)
    for i, s in enumerate(H):
        x, y = (i % 2) * 1024, 1024 + (i // 2) * 256
        b = (x + 12, y + 12, x + 1012, y + 244)
        c = pal[(i * 3 + 1) % 8]
        solid = i in (1, 4, 6)
        d.rounded_rectangle(b, 18, fill=tuple(int(v * .82) for v in c) if solid else tuple(int(v * .06) for v in c), outline=c, width=9)
        text(d, s, (b[0] + 24, b[1] + 14, b[2] - 24, b[3] - 14), False, (20, 14, 12) if solid else tuple(min(255, int(v * .5 + 140)) for v in c))
        text(g, s, (b[0] + 24, b[1] + 14, b[2] - 24, b[3] - 14), False, (0, 0, 0) if solid else c)
    gl = np.asarray(glow.filter(ImageFilter.GaussianBlur(14)), np.float32) / 255
    save('signs.png', np.asarray(im, np.float32) / 255 + gl * .8)


def boards():
    """Publicidad ficticia y senales de pista: 8 filas x 2 columnas."""
    im = Image.new('RGB', (1024, 1024))
    d = ImageDraw.Draw(im)
    from fontTools.ttLib import TTFont
    src = os.path.join(O, '..', 'fonts', 'barlow-condensed-latin-700-italic.woff2')
    t = TTFont(src); t.flavor = None; t.save('/tmp/_bc.ttf')
    items = [('LINEA ROJA', (196, 34, 18), (250, 246, 240)), ('ANDES OIL', (18, 40, 74), (255, 196, 40)), ('KURO TIRES', (16, 16, 18), (240, 240, 240)), ('PAMPA RACING', (236, 236, 230), (20, 60, 120)),
             ('VOLT', (246, 206, 20), (20, 20, 20)), ('NORTE BRAKES', (240, 240, 240), (190, 24, 20)), ('SOL FUEL', (232, 98, 18), (255, 255, 255)), ('AXIS', (22, 88, 70), (240, 240, 230)),
             ('LINEA ROJA', (240, 240, 236), (196, 34, 18)), ('MAR AZUL', (14, 92, 140), (255, 255, 255)), ('RUTA 9', (30, 30, 34), (255, 120, 30)), ('CONDOR', (120, 20, 34), (240, 224, 200))]
    f = ImageFont.truetype('/tmp/_bc.ttf', 100)
    for i, (s, bg, fg) in enumerate(items):
        x, y = (i % 2) * 512, (i // 2) * 128
        d.rectangle([x, y, x + 511, y + 127], fill=bg)
        d.text((x + 256, y + 62), s, font=f, fill=fg, anchor='mm')
        d.rectangle([x, y + 118, x + 511, y + 127], fill=fg)
    # Fila 6: flechas de curva; fila 7: bandera a cuadros y distancias
    for k in range(2):
        d.rectangle([k * 512, 768, k * 512 + 511, 895], fill=(235, 235, 230) if k else (190, 24, 20))
        for j in range(4):
            x = k * 512 + 20 + j * 124
            d.polygon([(x, 780), (x + 46, 780), (x + 100, 831), (x + 46, 884), (x, 884), (x + 52, 831)], fill=(190, 24, 20) if k else (240, 240, 236))
    for i in range(16):
        for j in range(4):
            d.rectangle([i * 32, 896 + j * 32, i * 32 + 31, 896 + j * 32 + 31], fill=(240, 240, 240) if (i + j) % 2 else (14, 14, 16))
    for j, s in enumerate(['150', '100', '50', 'P']):
        x = 512 + j * 128
        d.rectangle([x, 896, x + 127, 1023], fill=(238, 238, 234) if s != 'P' else (20, 70, 160))
        d.text((x + 64, 958), s, font=ImageFont.truetype('/tmp/_bc.ttf', 72), fill=(16, 16, 18) if s != 'P' else (255, 255, 255), anchor='mm')
    im.save(os.path.join(O, 'boards.png'))


asphalt(); macro(); concrete(); bark(); fx()
H = A + '/godot_hterrain_demo-master/addons/zylann.hterrain_demo/textures/ground/src'
T = A + '/Terrain3D-main/project/demo/assets/textures'
ground('grass', H + '/grass/grass_albedo.png', H + '/grass/grass_normal.png', H + '/grass/grass_roughness.png')
ground('sand', H + '/sand/sand_albedo.png', H + '/sand/sand_normal.png', H + '/sand/sand_roughness.png')
ground('forest', H + '/leaves/leaves_albedo.png', H + '/leaves/leaves_normal.png', H + '/leaves/leaves_roughness.png')
ground('rock', T + '/rock023_alb_ht.png', T + '/rock023_nrm_rgh.png')
ground('meadow', T + '/ground037_alb_ht.png', T + '/ground037_nrm_rgh.png')
ground('gravel', H + '/rocks07/Rocks07_col.png', H + '/rocks07/Rocks07_nrm.jpg', H + '/rocks07/Rocks07_rgh.jpg')
Image.open(A + '/three/examples/textures/waternormals.jpg').resize((512, 512), Image.LANCZOS).save(O + '/water_normal.png')
leafcard('leaf_pine.png', 1024, pine); leafcard('leaf_broad.png', 1024, broad); leafcard('leaf_palm.png', 512, palm)
leafcard('leaf_grass.png', 512, grass); leafcard('leaf_dry.png', 512, lambda d, n: grass(d, n, True))
signs(); boards()
