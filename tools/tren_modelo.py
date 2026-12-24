#!/usr/bin/env python3
"""Tren E231 bajado de Sketchfab (creditos en LICENCIAS.md) -> un coche de punta y uno del medio, livianos, con una sola textura cada uno.
Uso: python3 tools/tren_modelo.py CARPETA    (CARPETA/e231/m.glb; necesita bpy)
Sale assets/anime/tren/{cabecera,vagon}.glb y .webp. Alfa de la textura: 0 vidrio. El amarillo de la franja lo cambia el shader por el de cada linea."""
import sys, os
import numpy as np
from PIL import Image, ImageFilter
C = sys.argv[1]; sys.argv = [sys.argv[0], C]
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pueblito_modelos import leer, simplificar, normales, guardar
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + '/assets/anime/tren/'
P, imgs, _, j = leer(C + '/e231/m.glb')
IMG = [j['textures'][m['extensions']['KHR_materials_pbrSpecularGlossiness']['diffuseTexture']['index']]['source'] for m in j['materials']]
SX, SY, SZ = 20.0 / 16.36, 1.24, 2.95 / 1.94      # al tamaño de un coche de verdad: 20 m de largo y 2,95 de ancho


def textura(im):
    h = np.asarray(im.convert('RGB').resize((2048, 1024), Image.LANCZOS), float)
    r, g, b = h[..., 0], h[..., 1], h[..., 2]; am = (np.minimum(r, g) - b > 60)
    # el logotipo y los numeros sobre la franja se tapan con el color de la franja
    franja = np.asarray(Image.fromarray(np.uint8(am * 255)).filter(ImageFilter.MaxFilter(25)).filter(ImageFilter.MinFilter(25))) > 127
    franja &= (np.arange(2048) > 330)[None, :]; h[franja & ~am & (h.min(-1) > 150)] = (240, 210, 60)
    vid = (b - r > 8) & (h.max(-1) < 135) & (h.max(-1) > 28); vid = np.asarray(Image.fromarray(np.uint8(vid * 255)).filter(ImageFilter.MedianFilter(5)).filter(ImageFilter.MaxFilter(3)))
    l = h.max(-1, keepdims=True) / 255; h = np.clip(h * (1 + .10 * (l > .55)), 0, 255)
    return Image.fromarray(np.uint8(np.dstack([h, 255 - vid])), 'RGBA')


for nom, x0, x1, chapa, nt in (('cabecera', -41.2, -24.775, 5, 2600), ('vagon', -24.775, -8.42, 1, 2300)):
    V, U, K, T = [], [], [], []; n = 0; T2 = []; base = 0; pal = np.asarray(imgs[0].convert('RGB'), float) / 255
    for _, m, v, _, u, t in P:
        cx = v[t].mean(1)[:, 0]; t = t[(cx > x0) & (cx < x1)]
        if not len(t): continue
        s, inv = np.unique(t, return_inverse=True); v = v[s]; u = u[s]; t = inv.reshape(-1, 3)
        if m == chapa: c = np.ones((len(v), 4))
        elif IMG[m] == 0:      # colores lisos: van en el vertice y la textura queda en su parte blanca
            q = pal[np.clip((u[:, 1] % 1 * 32).astype(int), 0, 31), np.clip((u[:, 0] % 1 * 64).astype(int), 0, 63)]; c = np.concatenate([q, np.ones((len(v), 1))], 1); u = np.full((len(v), 2), (.02, .02))
        else: continue
        V.append(v); U.append(u); K.append(c); (T if m == chapa else T2).append(t + base); base += len(v)
    V, U, K = map(np.concatenate, (V, U, K)); V = np.stack([-V[:, 2] * SZ, (V[:, 1] - .34) * SY - .39, (V[:, 0] - (x0 + x1) / 2) * SX], 1)
    a = np.concatenate(T); b = np.concatenate(T2); vb, ub, kb = simplificar(V, U, K, b, nt)
    v = np.concatenate([V[a].reshape(-1, 3), vb.reshape(-1, 3)]); u = np.concatenate([U[a].reshape(-1, 2), ub.reshape(-1, 2)]); k = np.concatenate([K[a].reshape(-1, 4), kb.reshape(-1, 4)])
    guardar(R + nom + '.glb', [('t0', v, normales(v), u, k)]); textura(imgs[IMG[chapa]]).save(R + nom + '.webp', quality=92, exact=True)
    print(nom, 'tri', len(v) // 3, 'chapa', len(a), 'caja', v.min(0).round(2), v.max(0).round(2))

# Interior: colores lisos en el vertice, sin vidrios (se ve la calle de verdad). Al centro, largo sobre Z y piso en 0.54.
P, imgs, _, j = leer(C + '/subint/m.glb'); V, K, T = [], [], []; base = 0
PAL = {'color-body': (.93, .90, .82), 'color-floor': (.62, .57, .47), 'color-fabric': (.33, .58, .27), 'metal-grey': (.78, .80, .84), 'metal-darkGrey': (.55, .57, .62), 'color-white': (.93, .93, .92), 'material': (.95, .95, .95),
       'color-blk': (.16, .20, .24), 'Emissive': (1, .98, .93), 'color-grey': (.72, .74, .77)}
for _, m, v, _, u, t in P:
    n = j['materials'][m]['name']
    if n == 'glass': continue
    if n == 'color-body':      # lo que mira hacia afuera ya lo pone el otro modelo
        c = v[t].mean(1); t = t[(np.abs(c[:, 2] + 9.08) < 1.69) & (c[:, 1] < 2.4)]
    V.append(v); K.append(np.tile([*PAL[n], 0. if n == 'Emissive' else 1.], (len(v), 1))); T.append(t + base); base += len(v)
V, K, T = map(np.concatenate, (V, K, T)); V = np.stack([(V[:, 2] + 9.08) * .81, (V[:, 1] + .66) * .92 + .59, (V[:, 0] - 5.5) * 1.137], 1)
V[:, 1] = np.minimum(V[:, 1], 3.16)
v, u, k = simplificar(V, np.full((len(V), 2), .5), K, T, 13000); v = v.reshape(-1, 3); k = k.reshape(-1, 4)
guardar(R + 'interior.glb', [('c', v, normales(v), u.reshape(-1, 2), k)]); print('interior tri', len(v) // 3, v.min(0).round(2), v.max(0).round(2))
