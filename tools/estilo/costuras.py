#!/usr/bin/env python3
"""Borra las rayitas de otro color (piel, casi siempre) que quedan en las costuras del dibujo de una prenda.
Una costura es un borde de la lamina que en la malla esta pegado a otro: si de los dos lados, unos pixeles adentro, el color es el mismo y en el borde no, el borde toma el color de adentro.

    python3 tools/estilo/costuras.py f_colegio f_capa [--ver]
"""
import json, struct, sys
from pathlib import Path
import numpy as np
from PIL import Image
R = Path(__file__).resolve().parents[2] / 'assets/anime'; ADENTRO, ANCHO, IGUAL, OTRO = 9., 6, 34, 60


def malla(p):
    d = p.read_bytes(); n = struct.unpack('<I', d[12:16])[0]; g = json.loads(d[20:20 + n]); B = d[28 + n:]; q = next(m for m in g['meshes'] if m['name'].startswith('Body_LOD0'))['primitives'][0]
    def ver(i):
        a = g['accessors'][i]; c = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}[a['type']]; v = g['bufferViews'][a['bufferView']]; return np.frombuffer(B, {5126: '<f4', 5123: '<u2', 5125: '<u4'}[a['componentType']], a['count'] * c, v.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, c)
    return ver(q['attributes']['POSITION']), ver(q['attributes']['TEXCOORD_0']).astype(float), ver(q['indices']).reshape(-1, 3).astype(int)


for n in [a for a in sys.argv[1:] if not a.startswith('-')]:
    P, U, T = malla(R / f'{n}.glb'); im = np.asarray(Image.open(R / f'{n}.png').convert('RGBA')).copy(); L = im.shape[0]; ori = im.copy(); px = U * L
    iu = np.unique(U.round(5), axis=0, return_inverse=True)[1].ravel(); ip = np.unique(P.round(4), axis=0, return_inverse=True)[1].ravel(); borde = {}
    for t in T:
        for k in range(3):
            a, b, c = t[k], t[(k + 1) % 3], t[(k + 2) % 3]; borde.setdefault(tuple(sorted((iu[a], iu[b]))), []).append((a, b, c))
    sueltos = {}
    for l in borde.values():
        if len(l) == 1: sueltos.setdefault(tuple(sorted((ip[l[0][0]], ip[l[0][1]]))), []).append(l[0])
    lee = lambda q: ori[np.clip(q[:, 1].astype(int), 0, L - 1), np.clip(q[:, 0].astype(int), 0, L - 1), :3].astype(float); total = 0
    for par in sueltos.values():
        if len(par) != 2: continue
        lados = []
        for a, b, c in par:
            if ip[a] > ip[b]: a, b = b, a
            e = px[b] - px[a]; m = int(np.linalg.norm(e) * 2) + 2; s = np.linspace(0, 1, m)[:, None]; nn = np.array([-e[1], e[0]]) / (np.linalg.norm(e) + 1e-9); nn = nn if nn @ (px[c] - px[a]) > 0 else -nn
            lados.append((px[a], e, nn, m, np.median(lee(px[a] + e * s + nn * ADENTRO), 0)))
        if np.abs(lados[0][4] - lados[1][4]).max() > IGUAL or any(c[0] > 120 and c[0] - c[2] > 15 for *_, c in lados): continue      # lo de adentro ya es piel
        for a, e, nn, m, col in lados:
            s = np.linspace(0, 1, m)[:, None]
            for h in np.arange(-3, ANCHO, .5):
                q = a + e * s + nn * h; x = np.clip(q[:, 0].astype(int), 0, L - 1); y = np.clip(q[:, 1].astype(int), 0, L - 1); z = np.abs(ori[y, x, :3] - col).max(1) > OTRO; z &= (ori[y, x, 0].astype(int) - ori[y, x, 2] > 25) & (ori[y, x, 0] > 130)      # solo piel que se cuela
                im[y[z], x[z], :3] = col; total += int(z.sum())
    d = int((im != ori).any(2).sum()); print(n, d, 'pixeles de', L * L, 'en', len(sueltos), 'costuras')
    if d and '--ver' not in sys.argv: Image.fromarray(im).save(R / f'{n}.png', optimize=True)
