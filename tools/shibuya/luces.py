"""Suma al mapa de luz de un barrio lo que alumbra a ras de la calle: puestos, maquinas expendedoras y puertas de locales.
Uso: python3 tools/shibuya/luces.py <zona> <luz.png recien horneada por malla.py>   -> assets/<zona>/luz.png"""
import json, math, sys
import numpy as np
from PIL import Image
Z, SRC = sys.argv[1:3]
J = json.load(open(f'assets/{Z}/plano.json')); im = np.asarray(Image.open(SRC)).astype('f4') / 255; L = im[..., :3] ** 2 * 4; N = 1024
def pool(x, z, col, e, r):
    i, j = x + 544, z + 512; a, b = int(max(i - r * 4, 0)), int(min(i + r * 4 + 1, N)); c, d = int(max(j - r * 4, 0)), int(min(j + r * 4 + 1, N))
    if a >= b or c >= d: return
    yy, xx = np.mgrid[c:d, a:b]; L[c:d, a:b] += (e / (1 + ((xx + .5 - i) ** 2 + (yy + .5 - j) ** 2) / r ** 2) ** 1.7)[..., None] * np.asarray(col, 'f4')
hx = lambda h: np.array([int(h[k:k + 2], 16) / 255 for k in (0, 2, 4)])
lu = J['props'].get('lamp', [])[-4 * J['faroles_union']:] if J.get('faroles_union') else []      # los de la avenida que une los barrios (union.py)
for k in range(0, len(lu), 4):
    i, j = lu[k] + math.cos(lu[k + 2]) * 1.3 + 544, lu[k + 1] + math.sin(lu[k + 2]) * 1.3 + 512; a, b, c, d = (int(np.clip(q, 0, N)) for q in (i - 22, i + 23, j - 22, j + 23)); yy, xx = np.mgrid[c:d, a:b]
    if a < b and c < d: L[c:d, a:b] += (409.2 / ((xx + .5 - i) ** 2 + (yy + .5 - j) ** 2 + 43.56) ** 1.5)[..., None] * np.array([1, .84, .66], 'f4')
for y in J['yatai']: pool(y[0], y[1], (1, .62, .28), 1.5, 2.6)
for v in J['vend']: pool(v[0], v[1], (.72, .90, 1), .6, 1.5)
for v in J['venues']:
    if 'out' in v: c = hx(v['color']) ** 2; c = c / max(c.max(), .05); pool(v['out'][0], v['out'][1], c * .45 + np.array([1, .86, .66]) * .55, .5, 3.0)
# Mapa de neones para los reflejos del piso: lo mismo sin difuminar (solo lo que brilla pegado a los frentes), mas puertas, pantallas y maquinas
from scipy.ndimage import gaussian_filter
F = np.asarray(Image.open(SRC)).astype('f4')[..., :3] / 255; F = F ** 2 * 4; S = np.clip(F - np.dstack([gaussian_filter(F[..., c], 7) for c in range(3)]), 0, None) * 2.2
def spot(x, z, col, e, r):
    i, j = x + 544, z + 512; a, b, c, d = (int(np.clip(q, 0, N)) for q in (i - r * 3, i + r * 3 + 1, j - r * 3, j + r * 3 + 1))
    if a < b and c < d: yy, xx = np.mgrid[c:d, a:b]; S[c:d, a:b] += (e * np.exp(-((xx + .5 - i) ** 2 + (yy + .5 - j) ** 2) / (2 * (r * .6) ** 2)))[..., None] * np.asarray(col, 'f4')
for y in J['yatai']: spot(y[0], y[1], (1, .55, .2), 2.6, 1.6)
for v in J['vend']: spot(v[0], v[1], (.7, .9, 1), 1.6, 1.2)
for v in J['venues']:
    if 'out' in v: c = hx(v['color']) ** 2; spot(v['x'] + v.get('ox', 0) * 2, v['z'] + v.get('oz', 0) * 2, c / max(c.max(), .05) * .8 + .2, 2.4, 2.4)
g = S.mean(-1, keepdims=True); S = np.clip(g + (S - g) * 1.35, 0, 4); S = S.reshape(512, 2, 512, 2, 3).mean((1, 3))
Image.fromarray(np.round(np.sqrt(S / 4) * 255).astype('u1')).save(f'assets/{Z}/neon.png', optimize=True)
o = np.dstack((np.sqrt(np.clip(L / 4, 0, 1)), im[..., 3])); Image.fromarray(np.round(o * 255).astype('u1'), 'RGBA').save(f'assets/{Z}/luz.png', optimize=True)
open(f'assets/{Z}/luz.bin', 'wb').write(Image.open(f'assets/{Z}/luz.png').convert('RGBA').resize((128, 128), Image.BOX).tobytes())      # la que consulta el procesador (CityGlow.small_light)
print(Z, 'pct', np.percentile(L, [50, 90, 99]).round(2))
