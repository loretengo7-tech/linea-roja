#!/usr/bin/env python3
"""Pasa los materiales de interiores a fotografia: toma las matrices procedurales y cambia las capas que tienen una textura libre (CC0) de
Poly Haven. Las capas que el juego tine conservan su brillo medio y solo aportan la trama.
Uso: OUT=<base> python3 tools/gen_interior_textures.py && python3 -I tools/photo_interiors.py <base> <texturas de Poly Haven, una carpeta por id con diff/nor/rough.jpg>"""
import os, sys
import numpy as np
from PIL import Image
from scipy import ndimage as ndi
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); B, T = sys.argv[1], sys.argv[2]
C, N = 1024, 512
base_c = Image.open(B + '/interior_c.png').convert('RGB'); base_n = Image.open(B + '/interior_n.png').convert('RGB')
lin = lambda a: np.where(a <= .04045, a / 12.92, ((a + .055) / 1.055) ** 2.4)
srgb = lambda a: np.where(a <= .0031308, a * 12.92, 1.055 * np.maximum(a, 1e-6) ** (1 / 2.4) - .055)
# capa: textura, giro (0/90), color medio buscado o None = tenible, contraste, relieve, desaturar, mosaico (x, y), aspereza (min, max)
P = {0: ('painted_plaster_wall', 0, None, .22, .5, 1, (1, 1), (.72, .92)), 1: ('laminate_floor_02', 0, 'b8946a', 1.15, .8, 0, (1, 1), (.34, .62)), 2: ('wood_floor', 1, '6b4630', 1.2, .8, 0, (1, 1), (.32, .6)),
     3: ('herringbone_parquet', 0, 'a27a50', 1.1, .8, 0, (1, 1), (.3, .58)), 6: ('granite_tile_04', 0, 'a9a6a1', .75, .7, .85, (1, 1), (.3, .6)), 9: ('brushed_concrete', 0, '908e8a', .8, .7, .8, (1, 1), (.42, .8)),
     10: ('red_brick', 0, '8a5a4a', 1.05, 1.1, .38, (1, 1), (.7, .95)), 11: ('curly_teddy_natural', 0, None, .85, 1.1, 1, (1, 1), (.88, 1.)), 15: ('floral_jacquard', 0, None, 1.5, .8, 1, (3, 2), (.5, .85)),
     16: ('castle_wall_slates', 0, '7f776b', 1., 1.1, .35, (1, 1), (.6, .95)), 17: ('oak_veneer_01', 1, None, 1.25, .5, .35, (1, 1), (.34, .62)), 18: ('rough_linen', 0, None, 1.1, 1.1, 1, (1, 1), (.82, 1.)),
     19: ('brown_leather', 0, None, .8, 1.2, .6, (1, 1), (.3, .55)), 20: ('hinoki_planks', 0, None, .75, 1., .5, (1, 1), (.45, .75)), 21: ('white_stucco_02', 0, None, .6, 1., 1, (1, 1), (.75, .98)), 22: ('roof_slates_02', 0, None, .9, 1.1, .7, (1, 1), (.65, .95))}
hexc = lambda h: np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])
out_c = np.zeros((6 * C, 4 * C, 3)); out_n = np.zeros((6 * N, 4 * N, 3))
def img(i, f, m='RGB'): return np.asarray(Image.open(f'{T}/{i}/{f}.jpg').convert(m)).astype(float) / 255
def fit(a, s, tile): a = np.tile(a, (tile[1], tile[0], 1)); return np.dstack([np.asarray(Image.fromarray(a[..., k].astype('f4'), 'F').resize((s, s), Image.LANCZOS)) for k in range(a.shape[2])])
def vein(seed, scale, width, bend):
    """Vetas largas y diagonales de ancho variable, sin costuras."""
    r = np.random.default_rng(seed); fy, fx = np.meshgrid(np.fft.fftfreq(C) * C, np.fft.fftfreq(C) * C, indexing='ij'); f = np.hypot(fx, fy); f[0, 0] = 1
    n = []
    for b in (1.9, 1.5, 1.2): v = np.fft.ifft2(np.fft.fft2(r.standard_normal((C, C))) * f ** -b * (f > .5)).real; n.append(v / v.std())
    y, x = np.mgrid[0:C, 0:C] / C; p = scale * (x + 2 * y) + bend * n[0] + .12 * n[1]; d = np.abs(p - np.round(p)); w = width * np.clip(.35 + .6 * (n[2] * .5 + .5), .08, 1.6); return np.exp(-(d / w) ** 1.1) * np.clip(.35 + .55 * n[1], .0, 1), n
def marble(dark):
    v, n = vein(5 + dark, 1, .020 if not dark else .010, .55); u, _ = vein(25 + dark, 3, .012 if not dark else .006, .7); soft = np.clip(.5 + .33 * ndi.gaussian_filter(n[1], 6, mode='wrap') + .15 * n[0], 0, 1); halo = np.clip(ndi.gaussian_filter(v, 16, mode='wrap') * 1.6, 0, 1)
    a, b, c, g = [hexc(q) for q in (('f2f0ec', 'd6d4d1', '8d8a88', 'b7a27c') if not dark else ('101114', '1d1f24', 'cfcbc4', '9a8660'))]
    m = a + (b - a) * (soft * (.75 if dark else .85))[..., None]; m = m + (b * (.92 if not dark else 1.4) - m) * (halo * .6)[..., None]; m = m + (c - m) * np.clip(v * .85, 0, 1)[..., None]; m = m + (g - m) * np.clip(u * .28, 0, 1)[..., None]
    y, x = np.mgrid[0:C, 0:C]; h = C // 2; j = np.minimum(np.minimum(x % h, h - x % h), np.minimum(y % h, h - y % h)) < 1.3      # placas de 1 m, cada una con otro corte de la piedra
    q = np.empty_like(m)
    for k, (dy, dx, f) in enumerate(((0, 0, 1), (333, 610, -1), (710, 150, -1), (480, 900, 1))): s = np.roll(m, (dy, dx), (0, 1))[:, ::f]; yy, xx = k // 2 * h, k % 2 * h; q[yy:yy + h, xx:xx + h] = s[yy:yy + h, xx:xx + h]
    q[j] = q[j] * (.62 if not dark else .5) + (.05 if dark else 0); return q
for k in range(24):
    y, x = divmod(k, 4); c0 = np.asarray(base_c.crop((x * N, y * N, x * N + N, y * N + N))).astype(float) / 255; n0 = np.asarray(base_n.crop((x * N, y * N, x * N + N, y * N + N))).astype(float) / 255
    if k in P:
        i, rot, to, con, rel, des, tile, ro = P[k]; d, n, r = fit(lin(img(i, 'diff')), C, tile), fit(img(i, 'nor') * 2 - 1, N, tile), fit(img(i, 'rough', 'L')[..., None], N, tile)[..., 0]
        if rot: d, n, r = np.rot90(d), np.rot90(n), np.rot90(r); n = np.dstack([-n[..., 1], n[..., 0], n[..., 2]])
        l = d @ (.2126, .7152, .0722); d = d + (l[..., None] - d) * des; q = d / d.reshape(-1, 3).mean(0)
        low = np.dstack([ndi.gaussian_filter(q[..., j], C / 7, mode='wrap') for j in range(3)]); q = q / (low * .6 + .4)      # manchas grandes: se notaria la repeticion
        q = np.clip(1 + (q - 1) * con, .02, None); q /= q.reshape(-1, 3).mean(0); m = lin(hexc(to)) if to else lin(c0).reshape(-1, 3).mean(0)
        c = srgb(np.clip(q * m, 0, 1)); n[..., :2] *= rel; n /= np.linalg.norm(n, axis=2, keepdims=True)
        lo, hi = np.percentile(r, (3, 97)); r = ro[0] + (ro[1] - ro[0]) * np.clip((r - lo) / max(hi - lo, .02), 0, 1); nn = np.dstack([n[..., 0] * .5 + .5, n[..., 1] * .5 + .5, r])
    elif k in (4, 5): c = marble(k - 4); nn = n0
    else:
        c = np.asarray(Image.fromarray((c0 * 255).astype('u1')).resize((C, C), Image.LANCZOS)).astype(float) / 255; nn = n0
        if k == 13:      # listones: el dibujo propio con veta de roble de verdad
            g = lin(img('oak_veneer_01', 'diff')); g = np.asarray(Image.fromarray((srgb(np.clip(g / g.reshape(-1, 3).mean(0) * .42, 0, 1)) * 255).astype('u1')).resize((C, C), Image.LANCZOS)) / 255.; w = 16
            for s in range(w): a, b = s * C // w, (s + 1) * C // w; g[:, a:b] = np.roll(g[:, (a * 5) % (C - 64):(a * 5) % (C - 64) + b - a], s * 197, 0) * (.88 + .24 * ((s * 7) % 5) / 4)
            l = lin(c0) @ (.2126, .7152, .0722); keep = np.asarray(Image.fromarray(((l > .03) * 255).astype('u1')).resize((C, C), Image.LANCZOS)) / 255.; keep = ndi.gaussian_filter(keep, 1.2, mode='wrap'); c = srgb(lin(g) * lin(hexc('b98a5c')) / .42 * (keep * .97 + .03)[..., None])
        elif k in (12, 23, 14, 7, 8):      # desgaste y fibra fotografiados sobre el dibujo
            i, s = ('rough_linen', .55) if k == 12 else ('brushed_concrete', .35 if k == 23 else .14); g = lin(img(i, 'diff')) @ (.2126, .7152, .0722); g = np.asarray(Image.fromarray((g / g.mean()).astype('f4'), 'F').resize((C, C), Image.LANCZOS)); c = srgb(np.clip(lin(c) * (1 + (g - 1) * s)[..., None], 0, 1))
    out_c[y * C:y * C + C, x * C:x * C + C] = c; out_n[y * N:y * N + N, x * N:x * N + N] = nn
Image.fromarray((np.clip(out_c, 0, 1) * 255 + .5).astype('u1')).save(R + '/assets/textures/interior_c.webp', quality=90, method=6)
Image.fromarray((np.clip(out_n, 0, 1) * 255 + .5).astype('u1')).save(R + '/assets/textures/interior_n.webp', quality=95, method=6)
print([os.path.getsize(R + f'/assets/textures/interior_{q}.webp') // 1024 for q in 'cn'], 'KB')
