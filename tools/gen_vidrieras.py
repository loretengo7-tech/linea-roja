#!/usr/bin/env python3
"""Fondos de local para las vidrieras de los edificios: 16 rubros dibujados por codigo en una grilla de 4 x 4 (assets/textures/vidrieras.webp).
Cada casilla representa 3,4 x 3,0 m de pared del fondo; el sombreador la coloca adentro del local con profundidad real.
Uso: python3 tools/gen_vidrieras.py [salida]"""
import math, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen_signs as G
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); N = 1024; W, H = 3.4, 3.0; KX, KY = N / W, N / H
mix = lambda a, b, k: tuple(int(x + (y - x) * k) for x, y in zip(a, b)); INK = (24, 22, 26); WH = (250, 248, 242)
WOOD, DARK, CREAM = (150, 104, 66), (62, 44, 34), (232, 220, 198)


class C:
    def __init__(s, wall, floor=(120, 110, 100), seed=0):
        t = np.linspace(1.0, .74, N)[:, None, None]; s.im = Image.fromarray((np.array(wall) * t).repeat(N, 1).astype(np.uint8)); s.d = ImageDraw.Draw(s.im); s.r = np.random.default_rng(seed); s.floor = floor
    def p(s, x, y): return x * KX, N - y * KY
    def b(s, x0, y0, x1, y1, c, r=0, o=None, w=2):
        a = s.p(x0, y1); e = s.p(x1, y0); a, e = (min(a[0], e[0]), min(a[1], e[1])), (max(a[0], e[0]), max(a[1], e[1]))
        s.d.rounded_rectangle(a + e, r * KX, fill=c, outline=o, width=w) if r else s.d.rectangle(a + e, fill=c, outline=o, width=w)
    def e(s, x, y, rx, ry, c): q = s.p(x, y); s.d.ellipse((q[0] - rx * KX, q[1] - ry * KY, q[0] + rx * KX, q[1] + ry * KY), fill=c)
    def g(s, pts, c): s.d.polygon([s.p(*q) for q in pts], fill=c)
    def l(s, pts, c, w=.012): s.d.line([s.p(*q) for q in pts], fill=c, width=max(2, int(w * KX)))
    def t(s, x, y, h, txt, c, serif=False, vert=False): f = G.jp(int(h * KY), serif); s.d.text(s.p(x, y), txt, font=f, fill=c, anchor='mm', **({'direction': 'ttb'} if vert else {}))
    def pick(s, L): return L[int(s.r.integers(len(L)))]
    def lamp(s, x, y, c=(255, 226, 170), k=.10, cord=True):
        if cord: s.l([(x, y), (x, H)], INK, .008)
        L = Image.new('L', (N, N), 0); q = s.p(x, y); ImageDraw.Draw(L).ellipse((q[0] - .55 * KX, q[1] - .5 * KY, q[0] + .55 * KX, q[1] + .5 * KY), fill=90); L = L.filter(ImageFilter.GaussianBlur(60)); s.im.paste(Image.new('RGB', (N, N), c), (0, 0), L); s.d = ImageDraw.Draw(s.im); s.e(x, y, k, k * .8, mix(c, WH, .5))
    def shelf(s, x0, x1, y0, y1, rows, fn, back=(90, 84, 78), board=(214, 206, 194), th=.022):
        s.b(x0, y0, x1, y1, back); h = (y1 - y0) / rows
        for k in range(rows):
            y = y0 + k * h; x = x0 + .03
            while x < x1 - .06: x += fn(s, x, y + th, h - th - .03, k, x1 - .02 - x)
            s.b(x0, y, x1, y + th, board); s.b(x0, y - .012, x1, y, mix(board, INK, .4))
        for x in (x0, x1): s.b(x - .015, y0 - .01, x + .015, y1 + .02, mix(board, INK, .15))
    def person(s, x, h, c, hair=(40, 30, 30), skin=(236, 200, 172), apron=None):
        s.b(x - .13, 0, x + .13, h * .5, (44, 46, 58), .04); s.b(x - .20, h * .42, x + .20, h * .83, c, .09); s.e(x, h * .92, .085, .115, skin); s.g([(x - .10, h * .92), (x - .09, h * 1.0), (x, h * 1.02), (x + .09, h), (x + .10, h * .92), (x + .06, h * .965), (x - .06, h * .965)], hair)
        if apron: s.b(x - .15, h * .38, x + .15, h * .72, apron, .03)
    def done(s):
        a = np.asarray(s.im.filter(ImageFilter.GaussianBlur(1.1))).astype(float); y = np.linspace(0, 1, N)[:, None, None]; x = np.linspace(-1, 1, N)[None, :, None]; a *= (.80 + .30 * np.clip(1 - y * 1.1, 0, 1)) * (1 - .16 * x ** 4); fl = np.clip((y - .955) / .045, 0, 1); a = a * (1 - fl * .55) + np.array(s.floor) * fl * .30
        return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).resize((512, 512), Image.LANCZOS)


def boxes(P, w=(.07, .16), hh=(.55, .95), face=1):
    def f(s, x, y, h, k, left):
        c = P[(k * 3 + int(x * 2.3)) % len(P)]; ww = min(s.r.uniform(*w), left); t = h * s.r.uniform(*hh); n = int(s.r.integers(1, face + 2))
        for i in range(n):
            if (i + 1) * ww > left: break
            s.b(x + i * ww + .003, y, x + (i + 1) * ww - .003, y + t, c, .006); s.b(x + i * ww + .012, y + t * .45, x + (i + 1) * ww - .012, y + t * .75, mix(c, WH, .75)); s.b(x + i * ww + .02, y + t * .15, x + (i + 1) * ww - .03, y + t * .22, mix(c, INK, .4))
        return ww * n + .006
    return f
def bottles(P):
    def f(s, x, y, h, k, left):
        c = P[(k * 2 + int(x * 3.1)) % len(P)]; w = .062; s.b(x + .004, y, x + w - .004, y + h * .68, c, .012); s.b(x + .018, y + h * .66, x + w - .018, y + h * .86, c, .006); s.b(x + .016, y + h * .84, x + w - .016, y + h * .92, WH); s.b(x + .004, y + h * .22, x + w - .004, y + h * .46, mix(c, WH, .7)); return w
    return f
def books(s, x, y, h, k, left):
    c = s.pick([(188, 60, 58), (232, 224, 208), (54, 84, 128), (66, 118, 96), (226, 178, 72), (92, 62, 92), (240, 240, 236), (38, 40, 50), (206, 120, 84)]); w = min(s.r.uniform(.02, .042), left); t = h * s.r.uniform(.72, .96); s.b(x, y, x + w - .002, y + t, c); s.b(x + .004, y + t * .7, x + w - .006, y + t * .8, mix(c, WH, .6)); return w
def shoes(s, x, y, h, k, left):
    c = s.pick([(244, 244, 240), (36, 38, 44), (196, 58, 52), (54, 92, 156), (210, 190, 160), (120, 176, 140)]); w = .27
    s.g([(x, y + .02), (x, y + .13), (x + .07, y + .14), (x + .13, y + .085), (x + .23, y + .06), (x + .25, y + .02)], c); s.b(x, y, x + .255, y + .026, WH, .01); s.l([(x + .09, y + .11), (x + .15, y + .07)], mix(c, INK, .5), .008); return w + .02
def bread(s, x, y, h, k, left):
    c = s.pick([(206, 142, 72), (222, 168, 98), (180, 112, 56), (236, 200, 140)]); w = s.r.uniform(.12, .2); s.e(x + w / 2, y + .045, w / 2, .05, c); s.e(x + w / 2, y + .062, w * .34, .022, mix(c, WH, .35))
    return w + .015
def bags(s, x, y, h, k, left):
    c = s.pick([(150, 74, 52), (30, 32, 38), (206, 186, 156), (120, 40, 52), (88, 104, 84)]); w = .26; s.b(x + .02, y, x + w, y + .19, c, .03); s.d.arc((*s.p(x + .07, y + .31), *s.p(x + w - .05, y + .09)), 180, 360, fill=mix(c, INK, .4), width=6); s.b(x + .11, y + .09, x + .16, y + .13, (230, 196, 110)); return w + .09
def figures(s, x, y, h, k, left):
    c = s.pick([(232, 90, 120), (80, 150, 220), (250, 200, 80), (120, 200, 160), (170, 120, 220), (240, 240, 240)]); hc = s.pick([(250, 220, 120), (240, 130, 170), (90, 140, 220), (50, 40, 50), (150, 220, 220)]); m = x + .07; t = h * .8
    s.b(m - .045, y, m + .045, y + .02, INK); s.b(m - .025, y + .02, m + .025, y + t * .4, WH); s.g([(m - .055, y + t * .3), (m + .055, y + t * .3), (m + .025, y + t * .65), (m - .025, y + t * .65)], c); s.e(m, y + t * .78, .042, .05, hc); s.e(m, y + t * .75, .028, .032, (255, 226, 204)); return .14


def cell(i):
    if i == 0:      # tienda de conveniencia: heladeras y gondola
        s = C((236, 240, 238), (190, 192, 190), 1); s.b(0, 2.35, 3.4, 2.62, (240, 246, 244)); s.b(0, 2.40, 3.4, 2.47, (232, 92, 50)); s.b(0, 2.49, 3.4, 2.56, (40, 150, 96)); s.shelf(.05, 2.05, .12, 2.28, 6, bottles([(46, 140, 82), (222, 60, 52), (240, 190, 60), (70, 120, 200), (120, 78, 52), (236, 236, 232)]), (222, 236, 240), WH)
        for x in (.05, .72, 1.38, 2.05): s.b(x - .02, .08, x + .02, 2.32, (170, 176, 180))
        s.shelf(2.16, 3.36, .1, 2.0, 5, boxes([(224, 70, 60), (244, 196, 70), (66, 140, 200), (90, 170, 96), (240, 238, 230)], (.10, .18)), (120, 124, 128), WH)
    elif i == 1:    # cafe
        s = C((96, 70, 54), (110, 84, 62), 2); s.b(.25, 1.55, 2.2, 2.55, (34, 38, 36), .02, (170, 126, 84), 8); s.t(1.2, 2.36, .18, '珈琲', WH, True)
        for k in range(4): s.l([(.42, 2.14 - k * .14), (1.35, 2.14 - k * .14)], (214, 206, 190), .012); s.l([(1.65, 2.14 - k * .14), (1.95, 2.14 - k * .14)], (236, 196, 110), .012)
        s.shelf(2.38, 3.3, 1.2, 2.5, 3, bottles([(236, 230, 214), (170, 118, 74), (70, 54, 44)]), (74, 52, 40), WOOD); s.person(2.0, 1.66, (240, 238, 230), apron=(62, 82, 70)); s.b(.1, 0, 3.3, 1.02, WOOD); s.b(.05, 1.0, 3.35, 1.08, (206, 168, 120))
        for k in range(12): s.l([(.2 + k * .27, .05), (.2 + k * .27, .98)], mix(WOOD, INK, .3), .008)
        s.b(.4, 1.08, .95, 1.46, (190, 194, 198), .03); s.b(.5, 1.12, .85, 1.24, INK); s.b(2.55, 1.08, 3.2, 1.38, (214, 230, 234), .02); [s.e(2.68 + k * .13, 1.16, .05, .045, (206, 142, 72)) for k in range(4)]; [s.lamp(x, 2.62) for x in (.7, 1.7, 2.7)]
    elif i in (2, 11):    # ropa: percheros y mesa
        s = C((226, 222, 214) if i == 2 else (52, 50, 56), (180, 172, 160), i); P = [(210, 200, 184), (70, 78, 92), (170, 84, 72), (120, 136, 118), (238, 236, 230), (44, 44, 50)] if i == 2 else [(236, 80, 140), (90, 220, 220), (250, 220, 80), (30, 30, 36), (240, 240, 244), (150, 100, 230)]
        for y0 in (1.55, .35):
            s.l([(.15, y0 + 1.02), (2.3, y0 + 1.02)], (60, 60, 64), .02); x = .22
            while x < 2.2:
                c = s.pick(P); w = s.r.uniform(.09, .15); h = s.r.uniform(.55, .85); s.g([(x, y0 + .92), (x + w * .5, y0 + 1.0), (x + w, y0 + .92), (x + w * 1.06, y0 + .92 - h), (x - w * .06, y0 + .92 - h)], c); s.l([(x + w * .5, y0 + .95), (x + w * .5, y0 + .95 - h)], mix(c, INK, .25), .006); x += w + .012
        s.b(2.45, .1, 3.3, 2.5, mix((226, 222, 214), INK, .1 if i == 2 else .6)); s.person(2.88, 1.76, P[0], skin=(222, 214, 204), hair=(222, 214, 204)); s.g([(2.62, .75), (3.14, .75), (3.2, .35), (2.56, .35)], P[2]); s.lamp(2.88, 2.62, (255, 244, 220), .06); s.lamp(1.2, 2.75, (255, 244, 220), .06)
    elif i == 3:    # zapatillas
        s = C((44, 46, 52), (150, 150, 152), 4); s.shelf(.15, 3.25, .25, 2.5, 7, shoes, (60, 63, 70), (220, 222, 226)); s.b(0, 2.6, 3.4, 2.68, (120, 220, 240))
    elif i == 4:    # libros y manga
        s = C((206, 190, 164), (140, 110, 80), 5); s.shelf(.06, 1.7, .1, 2.5, 7, books, (84, 62, 46), WOOD); s.shelf(1.76, 3.34, .85, 2.5, 5, books, (84, 62, 46), WOOD); s.b(1.72, 0, 3.4, .72, WOOD); [s.b(1.82 + k * .3, .72, 2.06 + k * .3, .80 + (k % 3) * .03, s.pick([(230, 90, 90), (90, 140, 210), (250, 210, 90)])) for k in range(5)]; s.b(0, 2.62, 3.4, 2.86, (178, 48, 44)); s.t(1.7, 2.74, .17, '新刊コミック', WH)
    elif i == 5:    # farmacia
        s = C((244, 248, 250), (210, 216, 218), 6); P = [(66, 168, 196), (238, 120, 150), (250, 214, 90), (110, 190, 130), (240, 244, 246), (96, 110, 190)]; s.shelf(.06, 3.34, .1, 2.25, 7, boxes(P, (.06, .13), (.5, .9), 2), (226, 234, 238), WH); s.b(0, 2.35, 3.4, 2.72, (238, 206, 40)); s.t(1.7, 2.54, .24, '薬 化粧品 日用品', (200, 36, 40))
    elif i == 6:    # barra de ramen
        s = C((92, 52, 38), (80, 62, 50), 7); s.b(0, 1.98, 3.4, 2.1, DARK)
        for k, q in enumerate(('醤油', '味噌', '豚骨', '塩', '餃子', '炒飯', '替玉', '叉焼', '海苔', '味玉')): s.b(.12 + k * .325, 1.42, .36 + k * .325, 1.94, (246, 234, 206)); s.t(.24 + k * .325, 1.68, .15, q, (180, 40, 30) if k < 4 else INK, True, True)
        s.person(1.1, 1.64, WH, hair=(230, 230, 230), apron=(170, 40, 34)); s.person(2.35, 1.68, (40, 42, 50), hair=(196, 44, 38), apron=INK); s.b(0, 0, 3.4, 1.0, (124, 38, 30)); s.b(0, .98, 3.4, 1.07, (214, 170, 116))
        for x in (.5, 1.2, 1.9, 2.6): s.b(x - .025, 0, x + .025, .56, (150, 150, 154)); s.b(x - .17, .55, x + .17, .66, (190, 40, 36), .03); s.g([(x + .1, 1.07), (x + .34, 1.07), (x + .38, 1.18), (x + .06, 1.18)], WH)
        for k in range(5): s.g([(.1 + k * .64, 2.95), (.70 + k * .64, 2.95), (.68 + k * .64, 2.3), (.12 + k * .64, 2.3)], (188, 34, 32)); s.t(.40 + k * .64, 2.62, .40, 'らーめん屋'[k], WH, True)
        s.lamp(.75, 2.18, (255, 180, 90), .1, False); s.lamp(2.65, 2.18, (255, 180, 90), .1, False)
    elif i == 7:    # electronica
        s = C((30, 34, 44), (90, 94, 100), 8)
        for k in range(9):
            x, y = .1 + k % 3 * 1.1, 1.75 - k // 3 * .68; s.b(x, y, x + 1.02, y + .60, (10, 10, 14), .01); c = [(40, 120, 220), (230, 110, 60), (60, 180, 130), (200, 60, 120), (240, 200, 90), (90, 80, 200), (30, 160, 190), (220, 80, 70), (120, 190, 70)][k]; s.b(x + .03, y + .03, x + .99, y + .57, c); s.g([(x + .03, y + .03), (x + .5, y + .36), (x + .99, y + .10), (x + .99, y + .03)], mix(c, INK, .5)); s.e(x + .72, y + .40, .08, .09, mix(c, WH, .7))
        s.b(0, 2.5, 3.4, 2.8, (232, 40, 48)); s.t(1.7, 2.65, .22, '大特価 テレビ', (255, 236, 80)); s.b(0, 0, 3.4, .32, (200, 204, 208)); [s.b(.12 + k * .33, .32, .36 + k * .33, .50, INK, .01) for k in range(10)]
    elif i == 8:    # panaderia
        s = C((236, 214, 176), (170, 130, 90), 9); s.b(0, 2.5, 3.4, 2.95, (112, 70, 44)); s.t(1.7, 2.72, .30, '焼きたてパン', (250, 232, 196), True); s.shelf(.1, 3.3, .75, 2.4, 5, bread, (150, 108, 72), (196, 152, 104)); s.b(0, 0, 3.4, .68, (206, 164, 116)); [s.b(.08 + k * .68, .1, .68 + k * .68, .58, mix((206, 164, 116), WH, .25)) for k in range(5)]; s.lamp(.9, 2.42, k=.08); s.lamp(2.5, 2.42, k=.08)
    elif i == 9:    # flores
        s = C((214, 224, 206), (130, 126, 110), 10)
        for row in range(4):
            for k in range(9):
                x = .2 + k * .38 + (row % 2) * .1; y = .12 + row * .50; s.g([(x - .11, y + .26), (x + .11, y + .26), (x + .08, y), (x - .08, y)], s.pick([(110, 116, 120), (190, 190, 186), (90, 74, 60)])); c = s.pick([(236, 80, 110), (252, 210, 80), (250, 250, 246), (170, 110, 210), (250, 150, 90), (240, 150, 190)])
                for q in range(16): a, r = s.r.uniform(0, 6.3), s.r.uniform(0, .15); s.e(x + r * math.cos(a), y + .37 + r * .8 * math.sin(a), .045, .05, (70, 120, 64) if q < 6 else mix(c, WH, s.r.uniform(0, .3)))
        s.b(0, 2.5, 3.4, 2.56, WOOD); [s.lamp(x, 2.72, k=.07) for x in (.8, 2.6)]
    elif i == 10:   # peluqueria
        s = C((222, 226, 226), (196, 190, 180), 11)
        for k in range(3): x = .6 + k * 1.1; s.b(x - .36, .95, x + .36, 2.35, WH, .05); s.b(x - .32, .99, x + .32, 2.31, (168, 192, 204), .04); s.g([(x - .32, 1.3), (x + .2, 2.31), (x + .32, 2.31), (x + .32, 2.1), (x - .2, .99), (x - .32, .99)], (196, 214, 222)); s.b(x - .4, .82, x + .4, .90, WOOD); s.b(x - .22, .42, x + .22, .55, (34, 34, 38), .03); s.b(x - .20, .55, x + .20, 1.12, (44, 44, 50), .06); s.b(x - .03, .05, x + .03, .42, (180, 184, 188)); [s.b(x - .3 + q * .09, .90, x - .25 + q * .09, 1.06, s.pick([(230, 120, 150), (90, 170, 190), WH, INK])) for q in range(3)]
        s.person(1.15, 1.66, (40, 42, 48), hair=(196, 130, 80)); s.b(0, 2.6, 3.4, 2.66, (240, 180, 190))
    elif i == 12:   # figuras y juguetes
        s = C((250, 236, 240), (200, 190, 196), 13); s.shelf(.06, 1.66, .5, 2.4, 6, figures, (60, 54, 84), (190, 186, 210)); s.shelf(1.74, 3.34, .5, 2.4, 6, boxes([(240, 90, 130), (90, 170, 230), (250, 206, 80), (130, 90, 210), (100, 200, 160)], (.13, .2), (.7, .98)), (60, 54, 84), (190, 186, 210)); s.b(0, 0, 3.4, .42, (230, 70, 120)); s.b(0, 2.5, 3.4, 2.9, (92, 60, 170)); s.t(1.7, 2.70, .27, 'フィギュア ホビー', (255, 236, 110))
    elif i == 13:   # carteras y joyas
        s = C((72, 66, 62), (150, 140, 128), 14); s.shelf(.3, 3.1, .95, 2.45, 3, bags, (110, 98, 86), (226, 206, 170), .03); s.b(.1, 0, 3.3, .72, (40, 36, 34)); s.b(.1, .72, 3.3, .90, (210, 224, 226)); [s.e(.3 + k * .28, .78, .03, .03, (250, 226, 150)) for k in range(11)]; [s.lamp(x, 2.66, (255, 238, 206), .05) for x in (.7, 1.7, 2.7)]
    elif i == 14:   # comedor
        s = C((176, 132, 94), (110, 84, 62), 15); [s.l([(x * .2, 1.0), (x * .2, 3.0)], (150, 108, 74), .01) for x in range(18)]; s.b(0, 0, 3.4, 1.0, (104, 70, 48))
        for k, c in enumerate(((60, 110, 90), (190, 60, 50), (50, 70, 110))): s.b(.3 + k * 1.05, 1.5, .9 + k * 1.05, 2.2, WH, 0, DARK, 6); s.b(.36 + k * 1.05, 1.56, .84 + k * 1.05, 2.14, mix(c, WH, .3)); s.e(.6 + k * 1.05, 1.85, .15, .16, mix(c, WH, .75))
        for x in (.62, 1.72, 2.82): s.b(x - .40, .70, x + .40, .76, (214, 176, 124)); s.b(x - .03, 0, x + .03, .7, INK); s.b(x - .52, .42, x - .30, .98, (140, 44, 40), .03); s.b(x + .30, .42, x + .52, .98, (140, 44, 40), .03); s.e(x - .14, .79, .09, .03, WH); s.e(x + .14, .79, .09, .03, WH)
        s.person(2.25, 1.62, WH, apron=INK); [s.lamp(x, 1.7 + .62, (255, 190, 110), .13) for x in (.62, 1.72, 2.82)]
    else:           # inmobiliaria u oficina: hojas pegadas y mostrador
        s = C((238, 240, 240), (170, 176, 182), 16)
        for y in range(3):
            for k in range(8): x = .12 + k * .40; s.b(x, 1.12 + y * .48, x + .35, 1.54 + y * .48, WH, 0, (200, 204, 208)); s.b(x + .02, 1.36 + y * .48, x + .20, 1.50 + y * .48, s.pick([(120, 170, 210), (200, 180, 140), (150, 190, 150)])); s.b(x + .22, 1.44 + y * .48, x + .33, 1.50 + y * .48, (220, 60, 50)); [s.l([(x + .03, 1.31 - q * .05 + y * .48), (x + .31, 1.31 - q * .05 + y * .48)], (120, 124, 130), .007) for q in range(3)]
        s.b(0, 2.6, 3.4, 2.9, (34, 110, 80)); s.t(1.7, 2.75, .21, '賃貸 マンション', WH); s.person(1.0, 1.58, (50, 60, 90)); s.b(.3, 0, 3.1, .92, (214, 218, 222)); s.b(.25, .9, 3.15, .97, (120, 86, 60)); s.b(1.9, .97, 2.4, 1.30, INK, .02)
    return s.done()


o = Image.new('RGB', (2048, 2048))
for i in range(16): o.paste(cell(i), (i % 4 * 512, i // 4 * 512))
o.save(sys.argv[1] if len(sys.argv) > 1 else R + '/assets/textures/vidrieras.webp', quality=90, method=6); print('vidrieras OK')
