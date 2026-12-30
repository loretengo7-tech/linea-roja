#!/usr/bin/env python3
"""Pinta las tiras colgantes del sauce lloron en la esquina libre de assets/real/arboles.webp (4 tiras de 128 x 512). Dibujo propio.
Uso: python3 tools/estilo/sauce.py ; despues tools/estilo/fractal.gd."""
import math, os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
P = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))) + '/assets/real/arboles.webp'
r = np.random.RandomState(4); E = 4; O = Image.new('RGBA', (512, 512), (0, 0, 0, 0))
for t in range(4):
    g = Image.new('RGBA', (128 * E, 512 * E), (0, 0, 0, 0)); d = ImageDraw.Draw(g)
    for h in range(5):      # cinco hilos por tira, los de atras mas oscuros
        x0 = r.uniform(26, 102); fase = r.uniform(0, 6); fin = r.uniform(400, 505); luz = .52 + .12 * h
        xs = lambda y: (x0 + 7 * math.sin(y / 120 + fase) + (x0 - 64) * -.12 * y / 512) * E
        for y in range(0, int(fin), 3): d.line([xs(y), y * E, xs(y + 3), (y + 3) * E], fill=(int(120 * luz), int(112 * luz), int(52 * luz), 255), width=int(1.3 * E))
        y = r.uniform(0, 8); s = 1
        while y < fin:      # hojas finas, de a dos lados, cayendo
            for s in (-1, 1):
                a = math.radians(r.uniform(12, 42)) * s; l = r.uniform(20, 33) * (1 - .35 * y / 512) * E; w = l * r.uniform(.09, .13); x = xs(y); Y = (y + r.uniform(-3, 3)) * E; k = luz * r.uniform(.82, 1.18)
                ux, uy = math.sin(a), math.cos(a); m = (x + ux * l * .45, Y + uy * l * .45); c = tuple(int(min(v * k, 255)) for v in ((126, 158, 62) if r.rand() < .7 else (152, 176, 84)))
                d.polygon([(x, Y), (m[0] - uy * w, m[1] + ux * w), (x + ux * l, Y + uy * l), (m[0] + uy * w, m[1] - ux * w)], fill=c + (255,)); d.line([(x, Y), (x + ux * l * .9, Y + uy * l * .9)], fill=tuple(int(v * 1.12) if v * 1.12 < 255 else 255 for v in c) + (255,), width=E // 2)
            y += r.uniform(6.5, 10)
    g = g.resize((128, 512), Image.LANCZOS); O.paste(g, (t * 128, 0))
a = np.asarray(O).astype(float); rgb, al = a[..., :3], a[..., 3:]      # el color se corre hacia lo transparente: sin borde oscuro
b = np.asarray(Image.fromarray(np.concatenate([rgb * (al / 255), al], -1).astype('uint8')).filter(ImageFilter.GaussianBlur(5))).astype(float); f = b[..., :3] / np.maximum(b[..., 3:] / 255, .02)
f = np.where(b[..., 3:] > 6, f, (92, 112, 44)); q = np.clip(np.where(al > 200, rgb, f), 0, 255)
im = Image.open(P).convert('RGBA'); im.paste(Image.fromarray(np.concatenate([q, al], -1).astype('uint8')), (1536, 1024)); im.save(P, quality=93, exact=True); print(os.path.getsize(P) // 1024, 'KB')
