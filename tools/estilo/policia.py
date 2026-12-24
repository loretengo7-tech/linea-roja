#!/usr/bin/env python3
"""Uniforme de policia inventado, repintando el uniforme base (misma malla): assets/anime/{m,f}_poli.png. Uso: python3 tools/estilo/policia.py"""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFont
A = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))) + '/assets/anime/'; F = '/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc'
def lum(a): return (a[..., :3].astype(float) @ [.3, .59, .11]) / 255
for s in 'mf':
    im = Image.open(A + s + '_uni.png').convert('RGBA'); a = np.array(im); t = a[:512, 512:].copy(); L = lum(t); r, g, b = (t[..., i].astype(float) for i in range(3))
    vest = (L < .45) & (b >= r - 6); vest[:187 if s == 'm' else 0] = False
    k = np.clip(L / max(np.median(L[vest]), .01), .35, 1.7)[..., None] if vest.any() else 1
    nv = np.clip(np.array([30, 38, 66]) * k, 0, 255); sh = np.clip(np.array([150, 184, 226]) * np.clip(L / .85, .5, 1.1)[..., None], 0, 255)
    o = np.where(vest[..., None], nv, np.where((L > .3)[..., None], sh, t[..., :3])); t[..., :3] = np.uint8(o); t[..., 3] = 0
    T = Image.fromarray(t); d = ImageDraw.Draw(T); f1 = ImageFont.truetype(F, 34); f2 = ImageFont.truetype(F, 20)
    if True:
        for x in (256, 14, 498):      # pecho y espalda (la espalda esta partida en los dos bordes)
            d.rectangle((x - 62, 296, x + 62, 340), fill=(20, 26, 48, 0)); d.text((x, 317), '警 察', font=f1, fill=(236, 240, 248, 0), anchor='mm')
        d.rectangle((15, 372, 497, 386), fill=(214, 220, 228, 0)); d.rectangle((15, 377, 497, 381), fill=(250, 214, 60, 0))
        d.ellipse((182, 262, 206, 286), fill=(232, 188, 66, 0)); d.ellipse((188, 268, 200, 280), fill=(170, 126, 30, 0))
    a[:512, 512:] = np.array(T); tie = a[896:, 896:]; tl = lum(tie)[..., None]; tie[..., :3] = np.uint8(np.clip(np.array([34, 42, 74]) * (tl / .45), 0, 255)); Image.fromarray(a).save(A + s + '_poli.png', optimize=True)
