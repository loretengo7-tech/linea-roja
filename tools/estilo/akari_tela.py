#!/usr/bin/env python3
"""Repinta el conjunto f_marina con los colores del dibujo de Akari: campera negra y roja con 赤い夜, top claro, pollera negra, medias y zapatillas.

    python3 tools/estilo/akari_tela.py      # assets/anime/f_marina.png -> assets/anime/f_marina_akari.png
"""
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
R = Path(__file__).resolve().parents[2] / 'assets/anime'
im = Image.open(R / 'f_marina.png').convert('RGBA'); alfa = im.split()[3]; a = np.asarray(im.convert('RGB')).astype(float); o = a.copy(); Y, X = np.mgrid[0:1024, 0:1024]
L = a.mean(2); sat = np.ptp(a, axis=2); ROJO = np.array([172, 30, 44.]); caja = lambda x0, y0, x1, y1: (X >= x0) & (X < x1) & (Y >= y0) & (Y < y1)
def pon(m, tono, l): o[m] = (np.array(tono, float)[None] * np.asarray(l)[m][:, None]).clip(0, 255)
# top: de negro con dibujo a claro liso
logo = caja(200, 100, 314, 142) | (caja(200, 66, 314, 100) & (a[..., 2] > a[..., 1] + 14)); L2 = np.where(logo, 36, L); tela = ((L2 < 78) & (sat < 26) | logo) & caja(0, 0, 512, 184) & ~caja(222, 0, 300, 62); tela |= (caja(0, 0, 121, 66) | caja(391, 0, 512, 66)) & (sat < 30)
from scipy.ndimage import binary_closing, binary_dilation, gaussian_filter
zona = (caja(0, 0, 512, 184) & ~caja(222, 0, 300, 62)); piel = (a[..., 0] > 150) & (a[..., 0] - a[..., 2] > 38) & (a[..., 1] >= a[..., 2] - 4) & ~logo; tela = binary_closing(tela, np.ones((7, 7))) & zona & ~piel | caja(214, 86, 238, 97); tela |= binary_dilation(tela, iterations=2) & zona & (L < 165) & ~piel; L2 = gaussian_filter(np.where(L2 < 80, L2, 45.), 1.5)
pon(tela, (226, 220, 226), .80 + (np.clip(L2, 15, 75) - 15) / 60 * .24)
est = caja(264, 62, 290, 87) & (Y < 87) & ~tela; o[est] = np.stack([gaussian_filter(np.where(est, 0, a[..., k]) * 1., 7) / (gaussian_filter((~est) * 1., 7) + 1e-6) for k in range(3)], 2)[est]      # la estrellita de la piel
gar = binary_dilation((L < 95) & (sat < 30) & caja(224, 30, 292, 52), iterations=2) & (Y > 32); gar &= ~((L > 95) & (sat < 20)); o[gar] = (22, 21, 25)
# mangas: negras con una raya clara
mg = caja(512, 0, 716, 162) | caja(836, 0, 1024, 162); pon(mg, (31, 30, 36), .55 + L / 215 * .85); raya = mg & caja(536, 58, 1000, 78) & (np.abs(Y - 68) < 7.5); pon(raya, (222, 216, 224), .82 + np.clip(L, 0, 80) / 80 * .2)
pon((mg & (L > 130) & (caja(518, 0, 537, 162) | caja(1000, 0, 1018, 162))), ROJO, .75 + L / 255 * .4)
# cuerpo de la campera
cu = caja(585, 158, 760, 506) | caja(776, 158, 956, 506); pon(cu, (34, 32, 39), .55 + np.clip(L, 0, 120) / 60 * .62); b = cu & (L > 105) & (sat < 40); pon(b, ROJO, .55 + L / 255 * .6)
# pollera
po = caja(512, 512, 768, 768); pon(po, (33, 31, 37), .40 + np.clip(L - 110, 0, 130) / 130 * 1.05); pon(po & (Y < 541), (24, 23, 27), .6 + L / 255 * .7); pon(po & caja(624, 512, 656, 548) & (L > 178), (205, 205, 214), L / 215)
for y in (733, 742): pon(po & (np.abs(Y - y) < 1.8), ROJO, .55 + L / 255 * .6)
pon(po & ((np.abs(X - 640) < 2.2) | (np.abs(X - 648) < 2.2)) & (Y > 541), ROJO, .55 + L / 255 * .6)
# medias con su banda, y los pies
for x0, x1 in ((0, 122), (390, 512)):
    pon(caja(x0, 338, x1, 512), (50, 40, 43), np.where(Y < 480, .62 + np.clip(L, 120, 190) / 190 * .5, .62 + 165 / 190 * .5)); pon(caja(x0, 334, x1, 349), (24, 23, 27), np.ones_like(L))
pon(caja(120, 296, 392, 404) & (L > 165) & (sat < 34), (52, 42, 45), np.ones_like(L))
# zapatillas: rojo en vez de celeste y sin letras
za = caja(768, 512, 1024, 768); ce = za & (a[..., 2] > a[..., 0] + 14); pon(ce, ROJO, .55 + L / 255 * .75)
lis = np.asarray(im.convert('RGB').filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(1))).astype(float)
a2 = o.copy()
for c in ((822, 640, 888, 662), (922, 640, 972, 662), (806, 670, 868, 694), (916, 668, 984, 694)): m = caja(*c) & (sat < 30); o[m] = lis[m]
o[caja(903, 548, 932, 580)] = np.median(a[582:586, 905:930].reshape(-1, 3), axis=0)
f = Image.fromarray(o.clip(0, 255).astype(np.uint8)); d = ImageDraw.Draw(f)
# collar con estrella
d.line([(244, 70), (257, 112)], fill=(150, 150, 160), width=1); d.line([(270, 70), (257, 112)], fill=(150, 150, 160), width=1); d.polygon([(257, 110), (259, 116), (265, 118), (259, 120), (257, 128), (255, 120), (249, 118), (255, 116)], fill=(176, 178, 190), outline=(110, 110, 122))
# 赤い夜 a lo largo de la manga, dibujado grande y achicado
t = Image.new('L', (4 * 30, 4 * 92)); dt = ImageDraw.Draw(t); fu = ImageFont.truetype('/usr/share/fonts/opentype/ipafont-gothic/ipag.ttf', 4 * 27)
for i, ch in enumerate('赤い夜'): dt.text((60, 4 * (15 + 31 * i)), ch, font=fu, fill=255, anchor='mm', stroke_width=3)
t = t.rotate(-90, expand=True).resize((92, 30), Image.LANCZOS); f.paste((224, 218, 226), (572, 84), t)
al = np.asarray(alfa).copy(); al[tela | gar | caja(0, 334, 122, 512) | caja(390, 334, 512, 512)] = 0; al[est] = 255      # alfa = cuanto se tiñe de piel
f = f.convert('RGBA'); f.putalpha(Image.fromarray(al)); f.save(R / 'f_marina_akari.png', optimize=True)
