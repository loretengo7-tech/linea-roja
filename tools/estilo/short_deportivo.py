#!/usr/bin/env python3
"""Short deportivo oscuro pintado debajo de las polleras: al saltar, rodar o caer nunca se ve otra cosa.
Uso: python3 -I tools/estilo/short_deportivo.py   (repinta assets/anime/f_{uni,verde,rosa,blanco}.png; se puede repetir)"""
import sys, os, json, struct
import numpy as np
from PIL import Image, ImageDraw
A = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))) + '/assets/anime/'
CT = {5121: 'u1', 5123: '<u2', 5125: '<u4', 5126: '<f4'}; NC = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}
def glb(p):
    b = open(p, 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20 + n]); bin_ = b[28 + n:]
    def acc(i):
        a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; o = v.get('byteOffset', 0) + a.get('byteOffset', 0); d = np.dtype(CT[a['componentType']]); c = NC[a['type']]; st = v.get('byteStride', d.itemsize * c)
        x = np.lib.stride_tricks.as_strided(np.frombuffer(bin_, 'u1', offset=o)[:], (a['count'], d.itemsize * c), (st, 1)).copy().view(d).reshape(a['count'], c).astype(float)
        return x / np.iinfo(d).max if a.get('normalized') else x
    return j, acc
for id in ['f_uni', 'f_verde', 'f_rosa', 'f_blanco']:
    j, acc = glb(A + id + '.glb'); im = Image.open(A + id + '.png').convert('RGBA'); a = np.array(im); W, H = im.size; m = Image.new('L', im.size, 0); d = ImageDraw.Draw(m)
    for ms in j['meshes']:
        for p in ms['primitives']:
            q = p['attributes']; V, U, C = acc(q['POSITION']), acc(q['TEXCOORD_0']), acc(q['COLOR_0']); T = acc(p['indices']).astype(int).reshape(-1, 3); z = np.round(C[:, 0] * 8)
            hem = V[(z == 1) | (z == 2)][:, 1].min(); top = V[:, 1].max(); hi = .62 * top; lo = max(hem + .035, .40 * top); print(id, ms['name'], 'ruedo %.2f' % hem, 'pinta %.2f-%.2f de %.2f' % (lo, hi, top))
            for t in T[(z[T] == 5).all(1)]:
                if V[t, 1].min() > hi or V[t, 1].max() < lo or np.abs(V[t, 0]).max() > .24: continue
                P = V[t]; uv = np.stack([U[t, 0] * W, U[t, 1] * H], 1); poly = [(uv[i], P[i, 1]) for i in range(3)]; out = []
                for i in range(3):      # recorta el triangulo a la altura del ruedo del short
                    (u0, h0), (u1, h1) = poly[i], poly[(i + 1) % 3]
                    if h0 >= lo: out.append(tuple(u0))
                    if (h0 >= lo) != (h1 >= lo): k = (lo - h0) / (h1 - h0); out.append(tuple(u0 + (u1 - u0) * k))
                if len(out) > 2: d.polygon(out, fill=255, outline=255)
    k = np.array(m) > 0; print(id, 'pixeles', k.sum()); a[k] = (30, 34, 52, 0); Image.fromarray(a).save(A + id + '.png', optimize=True)
