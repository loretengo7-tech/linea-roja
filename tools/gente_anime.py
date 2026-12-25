"""Multitud anime: una lamina 768x512 por persona, con piel, pelo y ojos ya tenidos, a partir de assets/anime.
Uso: python3 tools/gente_anime.py ; godot --headless --path . --import ; GENTE=anime godot --headless --path . tests/dev/bake_people.tscn (y bake_driver.tscn)
Alfa: 1 = tal cual, 0.6 = toma el color de la remera de cada instancia, 0 = recorte."""
import json, os
import numpy as np
from PIL import Image
D, O = 'assets/anime/', 'assets/anime/gente/'
SK = {'claro': (.95, .68, .54), 'medio': (.88, .57, .42), 'tostado': (.60, .33, .21)}
H = {'negro': (.018, .016, .026), 'castano': (.060, .026, .016), 'te': (.13, .055, .025), 'miel': (.30, .14, .055), 'rubio': (.72, .46, .17), 'plata': (.55, .57, .64), 'rosa': (.80, .26, .42), 'azul': (.06, .13, .42)}
OJ = {'marron': (.14, .063, .025), 'azul': (.17, .36, .67), 'verde': (.14, .39, .17), 'ambar': (.77, .42, .04)}
P = [('m_buzo', 'corto', 'claro', 'negro', 'marron', 'c9ced8'), ('m_uni', 'corto', 'claro', 'te', 'verde', ''), ('m_buzo', 'corto', 'medio', 'rubio', 'azul', '3f6fb5'), ('m_uni', 'corto', 'medio', 'negro', 'marron', ''), ('m_buzo', 'corto', 'claro', 'plata', 'azul', '30364a'), ('m_buzo', 'corto', 'tostado', 'castano', 'ambar', 'e8b84a'),
     ('f_uni', 'coleta', 'claro', 'castano', 'marron', ''), ('f_buzo', 'bob', 'claro', 'negro', 'verde', 'e79ab5'), ('f_blanco', 'melena', 'claro', 'azul', 'azul', 'e9ecf4'), ('f_verde', 'rodetes', 'medio', 'te', 'verde', ''), ('f_rosa', 'coleta', 'claro', 'rosa', 'azul', ''), ('f_uni', 'colitas', 'claro', 'negro', 'ambar', ''),
     ('m_colegio', 'revuelto', 'claro', 'negro', 'marron', ''), ('f_colegio', 'lacio', 'claro', 'negro', 'marron', ''), ('m_cardigan', 'lado', 'claro', 'rubio', 'azul', ''), ('f_blusa', 'capas', 'claro', 'castano', 'ambar', ''),
     ('m_yukata', 'revuelto', 'claro', 'negro', 'marron', '2b3f86'), ('f_yukata', 'alta', 'claro', 'castano', 'ambar', 'c84a5e'), ('m_yukata', 'corto', 'medio', 'te', 'verde', '3c5a4a'), ('f_yukata', 'rodetes', 'claro', 'negro', 'azul', '5a3f8a')]
lin = lambda a: np.where(a <= .04045, a / 12.92, ((a + .055) / 1.055) ** 2.4)
srgb = lambda a: np.where(a <= .0031308, a * 12.92, 1.055 * np.clip(a, 1e-9, None) ** (1 / 2.4) - .055)
L = np.array([.3, .5, .2])


def dye(c, ref, to, f):
    l = (c @ L) / max(np.dot(ref, L), .02); return np.array(to) * np.clip(1 + (l - 1) * f, .12, 2.2)[..., None]


os.makedirs(O, exist_ok=True); out = []
for i, (b, h, sk, hr, oj, top) in enumerate(P):
    r = json.load(open(D + b + '.json'))['ref']; q = np.asarray(Image.open(D + b + '.png'), float) / 255; c, a = lin(q[..., :3]), q[..., 3]; al = np.ones_like(a); hair = np.array(H[hr])
    def cell(x, y, s): return slice(y, y + s), slice(x, x + s)
    for k in (cell(0, 0, 512), cell(0, 512, 512)): c[k] += (np.clip(c[k] / np.array(r['5']), 0, 1.25) * np.array(SK[sk]) - c[k]) * a[k][..., None]
    k = cell(512, 0, 512)
    if top: c[k] += (dye(c[k], r['1'], lin(np.array([int(top[j:j + 2], 16) for j in (0, 2, 4)]) / 255.), .85) - c[k]) * a[k][..., None]
    al[k] = 1 - .4 * a[k]
    k = cell(512, 768, 128); c[k] = dye(c[k], r['7'], OJ[oj], .9); al[k] = a[k] > .45
    for k in (cell(768, 768, 128), cell(768, 896, 128)): c[k] = c[k] * .075 + hair * .245; al[k] = a[k] > .45
    for k in (cell(512, 896, 128), cell(896, 768, 128)): al[k] = a[k] > .45
    A = np.zeros((512, 768, 4)); A[..., 3] = 1
    A[:512, :512, :3] = c.reshape(512, 2, 512, 2, 3).mean((1, 3)); m = al.reshape(512, 2, 512, 2).mean((1, 3)); A[:512, :512, 3] = np.where((m < .55), 0, m)
    g = np.asarray(Image.open(D + 'pelo_' + h + '.png').convert('RGB').resize((256, 256), Image.LANCZOS), float) / 255
    A[256:, 512:, :3] = dye(lin(g), json.load(open(D + 'pelo_' + h + '.json'))['ref'], hair, .8); A[..., :3] = srgb(np.clip(A[..., :3], 0, 1))
    Image.fromarray((np.clip(A, 0, 1) * 255 + .5).astype(np.uint8)).save(f'{O}{i:02d}.png'); out.append(dict(outfit='', face='', sex=b[0], hair=h, body=b))
json.dump(out, open(O + 'gente.json', 'w'), indent=1); print(len(out))
