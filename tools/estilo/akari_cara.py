#!/usr/bin/env python3
"""La cara de Akari: piel pareja y clara con rubor suave, pestañas negras, iris pintado con profundidad y el lunar del dibujo. Parte de f_marina_akari.png.

    python3 tools/estilo/akari_tela.py && python3 tools/estilo/akari_cara.py      # -> f_akari_piel.png
"""
import json
from pathlib import Path
import numpy as np
from PIL import Image, ImageFilter
R = Path(__file__).resolve().parents[2] / 'assets/anime'; im = Image.open(R / 'f_marina_akari.png').convert('RGBA'); o = np.asarray(im).astype(float) / 255; n = o.shape[0]; yy, xx = np.mgrid[0:n, 0:n] / n
lin = lambda c: np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4); srg = lambda c: np.where(c <= .0031308, c * 12.92, 1.055 * np.clip(c, 0, None) ** (1 / 2.4) - .055)
ref = np.array(json.loads((R / 'f_marina.json').read_text())['ref']['5']); l = lin(o[..., :3]); borron = lambda m, r: np.asarray(Image.fromarray((m.clip(0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r))).astype(float) / 255
# --- piel: se le saca la mancha y la sombra pintada del cuello; queda pareja y clara, con el dibujo fino (parpado, nariz, boca) intacto
r, g, b = l[..., 0], l[..., 1], l[..., 2]; piel = (r > g * 1.22) & (g > b * 1.04) & (r < g * 3.4) & (r > .16) & (xx < .5) & (o[..., 3] > .5); m = borron(piel.astype(float), 1.2)[..., None] * piel[..., None]
ra = l / ref; suave = np.stack([borron(np.where(piel, ra[..., k], np.median(ra[..., k][piel])) / 2, 14) * 2 for k in range(3)], 2); fino = np.clip(ra / np.maximum(suave, .05), .3, 1.25); nueva = ref * np.array([1.17, 1.22, 1.24]) * (suave / np.median(suave[piel], axis=0)) ** .12 * fino ** .9; l = l * (1 - m) + nueva * m
def mancha(cx, cy, sx, sy, k, col):
    global l
    w = np.exp(-((xx - cx) / sx) ** 2 - ((yy - cy) / sy) ** 2)[..., None] * k * piel[..., None]; l = l * (1 - w) + l * np.array(col) * w
for cx in (.175, .325): mancha(cx, .842, .040, .020, .6, (1.0, .66, .66))      # rubor
mancha(.25, .835, .010, .006, .5, (1.0, .74, .70)); mancha(.25, .885, .022, .005, .35, (1., .70, .68))      # punta de la nariz y sombra bajo el labio
for cx in (.17, .33): mancha(cx, .757, .040, .010, .55, (.96, .62, .62))      # sombra del parpado
lx, ly = .345, .826; d = np.hypot(xx - lx, yy - ly); w = np.clip((.0032 - d) / .0012, 0, 1)[..., None]; l = l * (1 - w) + np.array([.035, .015, .015]) * w      # lunar
# --- escote: sin el dibujo ni los pedazos de cadena que traia; piel lisa y la cadena de nuevo
zo = (slice(50, 86), slice(218, 291)); q = l[zo]; no = (q.max(2) > .035); q[no] = ref * [1.17, 1.22, 1.24]; l[zo] = q; oa = o[..., 3][zo]; oa[no] = 1
for (ax_, ay_), (bx_, by_) in (((242, 60), (257, 112)), ((272, 60), (257, 112))):
    for t in np.linspace(0, .52, 60): l[int(ay_ + (by_ - ay_) * t), int(round(ax_ + (bx_ - ax_) * t))] = [.30, .30, .34]
# --- iris: solo cuenta la luz (el color lo pone el juego)
ir = json.loads((R / 'f_marina.json').read_text())['ref']['7']; base = float(np.dot(ir, [.3, .5, .2]))
for x0, x1 in ((.5, .5625), (.5625, .625)):
    z = (xx >= x0) & (xx < x1) & (yy >= .75) & (yy < .875) & (o[..., :3].max(2) > .06); ys, xs = np.where(z); cx, cy, ax, ay = (xs.min() + xs.max()) / 2, (ys.min() + ys.max()) / 2, np.ptp(xs) / 2 + 1, np.ptp(ys) / 2 + 1; X, Y = np.meshgrid(np.arange(n), np.arange(n)); u, v = (X - cx) / ax, (Y - cy) / ay; rr = np.hypot(u, v); an = np.arctan2(v, u)
    L = np.interp(v, [-1, -.35, .15, .7, 1], [.10, .30, .85, 1.75, 1.5]); L *= 1 + .16 * np.sin(an * 22) * np.clip((rr - .35) * 2.5, 0, 1) * (v > -.2); L = np.where(rr < .37, .07 + .20 * np.clip(rr / .37, 0, 1) ** 6, L); L *= np.interp(rr, [.80, .90, 1.0], [1, .42, .16]); L += .9 * np.exp(-((rr - .62) / .10) ** 2) * np.clip(v * 1.6 - .1, 0, 1); L += 1.4 * (np.hypot(u + .28, (v + .42) * .9) < .20)
    q = borron((L / 3), 0.8)[..., None] * 3 * base; l = np.where(z[..., None], q * np.array([1.0, .98, 1.04]), l)
# --- pestañas, delineado y cejas: negras con un dejo de vino
z = (xx > .85) & (yy > .75) & (yy < .87); L = (l @ [.3, .5, .2])[..., None]; l = np.where(z[..., None], np.array([.020, .010, .014]) + L * np.array([.10, .035, .045]), l); z = (xx > .74) & (yy > .90) & (o[..., 2] > o[..., 1]); l = np.where(z[..., None], L * .35, l)
o[..., :3] = srg(l).clip(0, 1); Image.fromarray((o * 255).round().astype(np.uint8)).save(R / 'f_akari_piel.png', optimize=True); print('piel', piel.mean().round(3))
