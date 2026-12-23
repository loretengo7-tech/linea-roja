#!/usr/bin/env python3
"""Cuadros y alfombras propios -> assets/textures/art.png (4x4 celdas de 512). Todo dibujado por codigo."""
import math, os, random, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
N = 1024      # se dibuja al doble y se reduce


def grad(a, b, n=N, p=1.0):
    t = np.linspace(0, 1, n)[:, None, None] ** p
    return Image.fromarray((np.array(a) * (1 - t) + np.array(b) * t).repeat(n, 1).astype(np.uint8), 'RGB')


def grain(im, k=6, s=0):
    r = np.random.default_rng(s); a = np.asarray(im).astype(float); h, w = a.shape[:2]
    a += r.normal(0, k, (h, w, 1)); f = Image.fromarray((r.random((48, 48)) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)
    a *= 0.95 + 0.1 * np.asarray(f)[..., None] / 255
    return Image.fromarray(a.clip(0, 255).astype(np.uint8))


def wavy(w, y, amp, seed, n=6):
    r = random.Random(seed); ph = [(r.uniform(.5, 3.5) * (i + 1) ** .8, r.uniform(0, 6.28), amp / (i + 1) ** 1.1) for i in range(n)]
    return [(x, y + sum(a * math.sin(f * x / w * 6.28 + p) for f, p, a in ph)) for x in range(0, w + 8, 8)]


def fuji():
    im = grad((240, 214, 180), (214, 120, 84)); d = ImageDraw.Draw(im)
    d.ellipse((560, 130, 860, 430), fill=(200, 40, 28))
    for i in range(5):
        y = 420 + i * 26; d.line([(x, y + 9 * math.sin(x / 90 + i)) for x in range(-20 + i * 60, 520 + i * 110, 10)], fill=(250, 232, 206), width=16)
    d.polygon([(40, 860)] + [(x, 860 - 520 * math.exp(-abs(x - 450) / 230) + 20) for x in range(60, 860, 10)] + [(980, 860)], fill=(38, 52, 84))
    cap = [(x, 860 - 520 * math.exp(-abs(x - 450) / 230) + 20) for x in range(330, 575, 5)]
    d.polygon(cap + [(560, 520), (530, 560), (500, 510), (470, 575), (440, 515), (405, 565), (375, 510), (345, 540)], fill=(246, 242, 234))
    d.rectangle((0, 840, N, N), fill=(26, 58, 82))
    for i in range(14): d.line([(random.Random(i).randint(0, 700), 866 + i * 11), (random.Random(i).randint(500, 1000), 866 + i * 11)], fill=(214, 120, 84), width=3)
    for i in range(3): x = 120 + i * 14; d.line([(x + 6 * i * 9, 1024), (x + 30 + i * 60, 760 - i * 20)], fill=(28, 22, 20), width=10)
    return grain(im)


def wave():
    im = grad((238, 226, 200), (226, 206, 170)); d = ImageDraw.Draw(im)
    d.ellipse((640, 110, 850, 320), fill=(206, 60, 40))
    pal = [(28, 58, 104), (44, 92, 146), (92, 146, 184), (18, 40, 78)]
    for j in range(7):
        y = 430 + j * 92
        for i in range(-1, 8):
            cx = i * 190 + (95 if j % 2 else 0); r = 130
            for k in range(6): d.pieslice((cx - r + k * 20, y - r + k * 20, cx + r - k * 20, y + r - k * 20), 180, 360, fill=pal[k % 2 + (j % 2)] if k % 2 == 0 else (240, 236, 222))
    d.rectangle((0, 1010, N, N), fill=pal[0])
    return grain(im, 5, 2)


def arcs():
    im = Image.new('RGB', (N, N), (238, 228, 212)); d = ImageDraw.Draw(im)
    for r, c in ((470, (176, 82, 52)), (380, (224, 168, 104)), (290, (92, 116, 102)), (200, (46, 62, 78)), (110, (238, 228, 212))): d.pieslice((330 - r, 800 - r, 330 + r, 800 + r), 180, 360, fill=c)
    d.ellipse((640, 150, 880, 390), fill=(206, 140, 60)); d.rectangle((0, 800, N, 812), fill=(46, 62, 78))
    d.pieslice((620, 640, 980, 1000), 90, 270, fill=(200, 150, 130)); d.line([(700, 420), (700, 760)], fill=(46, 62, 78), width=8)
    return grain(im, 5, 3)


def leaf(d, x, y, a, l, w, c, vein=None):
    pts = []
    for s in (1, -1):
        for k in (range(13) if s == 1 else range(12, -1, -1)):
            t = k / 12; q = w * math.sin(math.pi * t) ** .8 * s; b = a + .35 * t
            pts.append((x + l * t * math.cos(b) - q * math.sin(b), y + l * t * math.sin(b) + q * math.cos(b)))
    d.polygon(pts, fill=c)
    if vein: d.line([(x + l * k / 12 * math.cos(a + .35 * k / 12), y + l * k / 12 * math.sin(a + .35 * k / 12)) for k in range(12)], fill=vein, width=4)


def botanic():
    im = Image.new('RGB', (N, N), (244, 240, 230)); d = ImageDraw.Draw(im)
    st = [(500 + 60 * math.sin(k / 6), 960 - k * 40) for k in range(22)]; d.line(st, fill=(70, 86, 62), width=9)
    for i, (x, y) in enumerate(st[2:]):
        leaf(d, x, y, -2.5 if i % 2 else -.65, 250 - i * 7, 46 - i * 1.4, [(76, 112, 80), (104, 138, 98), (54, 88, 66)][i % 3], (214, 222, 204))
    return grain(im, 4, 4)


def city():
    im = grad((16, 10, 38), (196, 44, 84), p=1.4); d = ImageDraw.Draw(im); r = random.Random(5)
    d.ellipse((330, 240, 700, 610), fill=(255, 96, 60))
    for i in range(7): d.rectangle((300, 470 + i * 24, 730, 470 + i * 24 + 3 + i * 2), fill=(120 + i * 8, 30, 74))
    for lay, c in ((0, (58, 22, 70)), (1, (30, 14, 48)), (2, (10, 8, 22))):
        x = -10
        while x < N:
            w = r.randint(50, 120); h = r.randint(160, 420) - lay * 60; y = 900 - h + lay * 40; d.rectangle((x, y, x + w, N), fill=c)
            for yy in range(y + 14, 900, 22):
                for xx in range(x + 8, x + w - 10, 16):
                    if r.random() < .36 and lay: d.rectangle((xx, yy, xx + 7, yy + 10), fill=r.choice([(255, 210, 120), (90, 230, 255), (255, 80, 170)]))
            x += w + r.randint(0, 14)
    d.rectangle((0, 900, N, N), fill=(8, 6, 18))
    for i in range(90): x = r.randint(0, N); y = r.randint(905, 1015); d.line((x, y, x + r.randint(10, 60), y), fill=r.choice([(255, 80, 110), (80, 200, 255), (255, 190, 90)]), width=3)
    return im.filter(ImageFilter.GaussianBlur(.8))


def field():
    r = np.random.default_rng(6); a = np.zeros((N, N, 3)); a[:] = (188, 64, 40)
    a[90:440, 80:-80] = (228, 146, 60); a[480:930, 80:-80] = (84, 24, 30)
    im = Image.fromarray(a.astype(np.uint8)).filter(ImageFilter.GaussianBlur(20)); b = np.asarray(im).astype(float)
    n = np.asarray(Image.fromarray((r.random((160, 30)) * 255).astype(np.uint8)).resize((N, N), Image.BICUBIC)) / 255
    return grain(Image.fromarray((b * (.86 + .26 * n[..., None])).clip(0, 255).astype(np.uint8)), 6, 6)


def sakura():
    im = grad((226, 230, 226), (244, 232, 224)); d = ImageDraw.Draw(im); r = random.Random(7)
    def br(x, y, a, l, w):
        if l < 34: return
        x2, y2 = x + l * math.cos(a), y + l * math.sin(a); d.line((x, y, x2, y2), fill=(52, 38, 34), width=max(int(w), 3))
        for s in (-1, 1):
            if r.random() < .85: br(x2, y2, a + s * r.uniform(.2, .6), l * r.uniform(.62, .85), w * .66)
        if w < 16:
            for _ in range(3): fl(x2 + r.uniform(-30, 30), y2 + r.uniform(-30, 30), r.uniform(13, 24))
    def fl(x, y, s):
        c = r.choice([(240, 164, 178), (248, 196, 204), (226, 120, 146)])
        for k in range(5): a = k * 1.2566 + s; d.ellipse((x + s * .7 * math.cos(a) - s * .6, y + s * .7 * math.sin(a) - s * .6, x + s * .7 * math.cos(a) + s * .6, y + s * .7 * math.sin(a) + s * .6), fill=c)
        d.ellipse((x - s * .25, y - s * .25, x + s * .25, y + s * .25), fill=(190, 60, 90))
    br(-10, 900, -.55, 250, 34)
    for _ in range(26): fl(r.randint(0, N), r.randint(500, N), r.uniform(6, 11))
    d.rectangle((900, 780, 962, 900), fill=(196, 40, 34))
    return grain(im, 4, 7)


def hills():
    im = grad((236, 206, 170), (246, 232, 210)); d = ImageDraw.Draw(im); d.ellipse((610, 150, 770, 310), fill=(252, 244, 226))
    for i in range(7):
        t = i / 6; c = tuple(int(a * (1 - t) + b * t) for a, b in zip((206, 176, 160), (22, 48, 58))); d.polygon([(0, N)] + wavy(N, 420 + i * 88, 70 - i * 4, 20 + i) + [(N, N)], fill=c)
    return grain(im.filter(ImageFilter.GaussianBlur(1)), 4, 8)


def cat():
    im = grad((26, 36, 74), (92, 70, 118)); d = ImageDraw.Draw(im); r = random.Random(9)
    for _ in range(90): x, y = r.randint(0, N), r.randint(0, 700); s = r.uniform(1.5, 4); d.ellipse((x - s, y - s, x + s, y + s), fill=(250, 240, 214))
    d.ellipse((260, 120, 780, 640), fill=(250, 232, 184)); d.ellipse((340, 230, 420, 310), fill=(236, 212, 160)); d.ellipse((560, 420, 680, 540), fill=(236, 212, 160))
    k = (16, 16, 24); d.rectangle((0, 860, N, N), fill=k); d.ellipse((410, 520, 660, 900), fill=k); d.ellipse((430, 380, 610, 550), fill=k)
    for s in (0, 1): d.polygon([(440 + s * 95, 420), (448 + s * 118, 320), (520 + s * 80, 400)], fill=k)
    d.line([(640, 850), (740, 840), (780, 760), (760, 690)], fill=k, width=34, joint='curve'); [d.ellipse((474 + s * 62, 446, 498 + s * 62, 476), fill=(255, 196, 60)) for s in (0, 1)]
    return grain(im, 3, 9)


def poster():
    from PIL import ImageFont
    im = grad((30, 8, 16), (170, 20, 24)); d = ImageDraw.Draw(im); d.ellipse((232, 170, 792, 730), fill=(255, 74, 28))
    for i in range(9): d.rectangle((200, 470 + i * 30, 830, 470 + i * 30 + 4 + i * 2), fill=(110, 14, 22))
    k = (12, 6, 10); d.polygon([(200, 700), (250, 640), (360, 620), (440, 560), (640, 560), (730, 625), (830, 645), (850, 700), (830, 720), (210, 720)], fill=k)
    for x in (320, 740): d.ellipse((x - 52, 668, x + 52, 772), fill=k); d.ellipse((x - 26, 694, x + 26, 746), fill=(170, 40, 30))
    d.polygon([(455, 572), (530, 572), (530, 618), (400, 618)], fill=(255, 150, 90)); d.polygon([(545, 572), (630, 572), (690, 618), (545, 618)], fill=(255, 150, 90)); d.rectangle((0, 770, N, 778), fill=(255, 190, 150))
    fp = next((p for p in ('/usr/share/fonts/opentype/noto/NotoSansCJK-Black.ttc', '/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc', R + '/assets/fonts/NotoSansJP.ttf') if os.path.exists(p)), None)
    if fp: d.text((512, 880), '赤い夜', font=ImageFont.truetype(fp, 150), fill=(255, 236, 220), anchor='mm')
    return grain(im, 5, 10)


def persian():
    im = Image.new('RGB', (N, N), (98, 18, 24)); d = ImageDraw.Draw(im); cr, nv, go = (226, 206, 168), (24, 34, 66), (190, 134, 62)
    for m, c in ((0, cr), (14, nv), (34, go), (44, (120, 26, 30)), (120, go), (128, nv), (150, cr), (158, (98, 18, 24))): d.rectangle((m, m, N - 1 - m, N - 1 - m), fill=c)
    for i in range(16):
        t = 82 + i * (N - 164) / 15
        for x, y in ((t, 82), (t, N - 82), (82, t), (N - 82, t)):
            for k in range(6): a = k * 1.047; d.ellipse((x + 15 * math.cos(a) - 9, y + 15 * math.sin(a) - 9, x + 15 * math.cos(a) + 9, y + 15 * math.sin(a) + 9), fill=cr if i % 2 else go)
            d.ellipse((x - 9, y - 9, x + 9, y + 9), fill=nv)
    for r, c, n in ((300, nv, 16), (262, go, 16), (250, (140, 34, 34), 16), (180, cr, 12), (168, nv, 12), (110, go, 8), (96, (120, 26, 30), 8), (42, cr, 8)): d.polygon([(512 + r * (1 + .13 * math.cos(n * a)) * math.cos(a), 512 + r * (1 + .13 * math.cos(n * a)) * math.sin(a)) for a in [6.2832 * i / 240 for i in range(240)]], fill=c)
    for sx in (-1, 1):
        for sy in (-1, 1):
            cx, cy = 512 + sx * 354, 512 + sy * 354; r = 190
            for rr, c in ((r, nv), (r - 16, go), (r - 26, (140, 34, 34)), (90, cr), (76, nv)): d.pieslice((cx - rr, cy - rr, cx + rr, cy + rr), {(-1, -1): 0, (1, -1): 90, (1, 1): 180, (-1, 1): 270}[(sx, sy)], {(-1, -1): 90, (1, -1): 180, (1, 1): 270, (-1, 1): 360}[(sx, sy)], fill=c)
    rr = random.Random(3)
    for _ in range(220):
        x, y = rr.randint(180, 844), rr.randint(180, 844)
        if im.getpixel((x, y)) == (98, 18, 24): d.ellipse((x - 7, y - 7, x + 7, y + 7), fill=rr.choice([go, cr, (60, 84, 92)])); d.ellipse((x - 3, y - 3, x + 3, y + 3), fill=nv)
    return knit(im)


def knit(im, k=.12):
    a = np.asarray(im).astype(float); y, x = np.mgrid[0:a.shape[0], 0:a.shape[1]]; w = 1 - k * (.5 + .5 * np.sin(x * .9) * np.sin(y * .9 + (x // 7 % 2) * 1.57)); return grain(Image.fromarray((a * w[..., None]).clip(0, 255).astype(np.uint8)), 7, 11)


def berber():
    im = Image.new('RGB', (N, N), (232, 224, 208)); d = ImageDraw.Draw(im); k = (52, 46, 42)
    for i in range(-5, 10):
        for s in (-1, 1): d.line([(x, i * 170 + s * x + (0 if s > 0 else N)) if 0 else (x, i * 170 + (x if s > 0 else -x) + 9 * math.sin(x / 40 + i)) for x in range(0, N + 10, 10)], fill=k, width=11)
    for i in range(7):
        for j in range(7): x, y = 85 + i * 170, j * 170 - (0 if i % 2 else 0); d.line((x - 16, y + 85, x + 16, y + 85), fill=k, width=8); d.line((x, y + 69, x, y + 101), fill=k, width=8)
    return knit(im, .2)


def geo():
    im = Image.new('RGB', (N, N), (206, 198, 184)); d = ImageDraw.Draw(im); P = [(64, 78, 90), (176, 96, 64), (222, 212, 196), (130, 146, 138), (212, 168, 104)]; r = random.Random(12)
    for i in range(6):
        for j in range(6):
            x, y, s = i * 171, j * 171, 171; a, b = r.sample(P, 2); d.rectangle((x, y, x + s, y + s), fill=a); k = r.randint(0, 3)
            if k == 0: d.pieslice((x - s, y - s, x + s, y + s), 0, 90, fill=b)
            elif k == 1: d.pieslice((x, y, x + 2 * s, y + 2 * s), 180, 270, fill=b)
            elif k == 2: d.polygon([(x, y + s), (x + s, y + s), (x + s, y)], fill=b)
            else: d.ellipse((x + 30, y + 30, x + s - 30, y + s - 30), fill=b)
    return knit(im)


def kids():
    im = Image.new('RGB', (N, N), (120, 184, 108)); d = ImageDraw.Draw(im)
    for b in ((90, 90, 934, 934), (90, 480, 934, 480), (480, 90, 480, 934)): d.rounded_rectangle((b[0] - 45, b[1] - 45, b[2] + 45, b[3] + 45), 60, outline=(72, 76, 84), width=90) if b[2] > b[0] and b[3] > b[1] else d.rectangle((b[0] - 45, b[1] - 45, b[2] + 45, b[3] + 45), fill=(72, 76, 84))
    for k in range(16):
        for b in (90, 480, 934): d.rectangle((60 + k * 60, b - 3, 90 + k * 60, b + 3), fill=(250, 246, 230)); d.rectangle((b - 3, 60 + k * 60, b + 3, 90 + k * 60), fill=(250, 246, 230))
    d.ellipse((600, 600, 850, 790), fill=(92, 172, 224)); d.ellipse((640, 630, 800, 750), fill=(128, 200, 240))
    for x, y, c in ((190, 200, (230, 90, 70)), (330, 300, (246, 190, 70)), (640, 190, (90, 130, 210)), (800, 320, (240, 130, 170)), (220, 640, (250, 160, 80)), (360, 800, (150, 110, 200))): d.rectangle((x - 50, y - 30, x + 50, y + 60), fill=c); d.polygon([(x - 66, y - 30), (x, y - 90), (x + 66, y - 30)], fill=(120, 60, 50)); d.rectangle((x - 14, y + 20, x + 14, y + 60), fill=(250, 240, 220))
    for x, y in ((200, 330), (340, 190), (640, 330), (820, 190), (210, 800), (360, 640), (600, 850), (850, 860)): d.ellipse((x - 26, y - 26, x + 26, y + 26), fill=(58, 128, 66))
    return knit(im)


def mandala():
    im = Image.new('RGB', (N, N), (236, 226, 208)); d = ImageDraw.Draw(im); P = [(44, 78, 88), (196, 104, 70), (226, 180, 104), (108, 140, 126), (150, 60, 60)]
    for j, (r, n) in enumerate(((500, 32), (430, 28), (350, 24), (270, 18), (190, 12), (110, 8))):
        d.ellipse((512 - r, 512 - r, 512 + r, 512 + r), fill=P[j % 5]); d.ellipse((512 - r + 14, 512 - r + 14, 512 + r - 14, 512 + r - 14), fill=(236, 226, 208))
        for i in range(n): a = 6.2832 * i / n; leaf(d, 512 + (r - 76) * math.cos(a), 512 + (r - 76) * math.sin(a), a - .17, 60, 170 / n * 1.6 + 8, P[(j + 1 + i % 2) % 5])
    d.ellipse((474, 474, 550, 550), fill=P[1])
    return knit(im)


def stars():
    im = Image.new('RGB', (N, N), (18, 30, 48)); d = ImageDraw.Draw(im); r = random.Random(15); g = (226, 196, 130)
    for k in (460, 456, 340, 220, 100): d.ellipse((512 - k, 512 - k, 512 + k, 512 + k), outline=g, width=3)
    for i in range(24): a = 6.2832 * i / 24; d.line((512 + 100 * math.cos(a), 512 + 100 * math.sin(a), 512 + 456 * math.cos(a), 512 + 456 * math.sin(a)), fill=(70, 80, 92), width=2)
    for _ in range(14):
        x, y = 512 + r.gauss(0, 190), 512 + r.gauss(0, 190); p = [(x, y)]
        for _ in range(r.randint(3, 6)): x += r.uniform(-90, 90); y += r.uniform(-90, 90); p.append((x, y))
        d.line(p, fill=(200, 180, 130), width=3); [d.ellipse((a - 7, b - 7, a + 7, b + 7), fill=(255, 246, 220)) for a, b in p]
    for _ in range(200): x, y = r.randint(40, 984), r.randint(40, 984); s = r.uniform(1, 3.4); d.ellipse((x - s, y - s, x + s, y + s), fill=(214, 214, 214))
    return grain(im, 3, 15)


L = [fuji, wave, arcs, botanic, city, field, sakura, hills, cat, poster, persian, berber, geo, kids, mandala, stars]
out = Image.new('RGB', (2048, 2048))
for i, f in enumerate(L):
    random.seed(i); out.paste(f().resize((512, 512), Image.LANCZOS), (i % 4 * 512, i // 4 * 512))
out.save(R + '/assets/textures/art.png', optimize=True)
if len(sys.argv) > 1: out.resize((1400, 1400)).save(sys.argv[1])
