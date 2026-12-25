"""Dibuja los dos carteles gigantes de las ciudades: la corredora de Dotonbori y el letrero de Susukino. Arte propio, sin marcas.
Uso: python3 tools/shibuya/arte_neon.py"""
import math, os
from PIL import Image, ImageDraw, ImageFilter, ImageFont
K = 3; F = 'assets/fonts/noto-sans-jp-rotulos.otf'
def lienzo(w, h, c): im = Image.new('RGB', (w * K, h * K), c); return im, ImageDraw.Draw(im)
def p(q): return [(x * K, y * K) for x, y in q]
def suave(q, n=8):      # contorno cerrado por Catmull-Rom
    o = []; m = len(q)
    for i in range(m):
        a, b, c, d = q[i - 1], q[i], q[(i + 1) % m], q[(i + 2) % m]
        for k in range(n):
            t = k / n; o.append(tuple(.5 * (2 * b[j] + (c[j] - a[j]) * t + (2 * a[j] - 5 * b[j] + 4 * c[j] - d[j]) * t * t + (3 * b[j] - a[j] - 3 * c[j] + d[j]) * t ** 3) for j in (0, 1)))
    return o
def forma(d, q, c, borde='#1a2030', g=5): q = p(suave(q)); d.polygon(q, fill=c); d.line(q + [q[0], q[1]], fill=borde, width=g * K, joint='curve')
def miembro(d, q, w, c, borde='#1a2030', g=5):
    q = p(q)
    for col, e in ((borde, w + 2 * g), (c, w)):
        d.line(q, fill=col, width=int(e * K), joint='curve')
        for x, y in q: r = e * K / 2; d.ellipse((x - r, y - r, x + r, y + r), fill=col)
def texto(d, s, x, y, t, c, b=None, bw=0): d.text((x * K, y * K), s, font=ImageFont.truetype(F, t * K), fill=c, anchor='mm', stroke_width=bw * K, stroke_fill=b)
def guarda(im, w, h, f):
    im = im.resize((w, h), Image.LANCZOS); glow = im.filter(ImageFilter.GaussianBlur(9)); im = Image.blend(im, Image.composite(im, glow, im.convert('L').point(lambda v: 255 if v > 120 else 90)), .5)
    os.makedirs('assets/lugares', exist_ok=True); im.save(f'assets/lugares/{f}.webp', quality=88); print(f, im.size)
# --- la corredora
W, H = 512, 768; im, d = lienzo(W, H, '#2f8fe0')
for i in range(24):
    a = i / 24 * 2 * math.pi
    if i % 2: d.polygon(p([(256, 330), (256 + 900 * math.cos(a), 330 + 900 * math.sin(a)), (256 + 900 * math.cos(a + .262), 330 + 900 * math.sin(a + .262))]), fill='#57aef0')
d.ellipse(p([(96, 170), (416, 490)])[0] + p([(96, 170), (416, 490)])[1], fill='#ffd84a')
d.polygon(p([(0, 600), (512, 560), (512, 768), (0, 768)]), fill='#d8452c')
for k in range(4): d.line(p([(0, 640 + k * 42), (512, 590 + k * 50)]), fill='#fff4e0', width=5 * K)
sk, wh, rd, hr = '#ffd9bd', '#ffffff', '#e8362a', '#e0485a'
forma(d, [(208, 210), (150, 250), (96, 330), (112, 350), (170, 320), (214, 280)], hr); forma(d, [(300, 212), (350, 262), (420, 330), (402, 356), (344, 322), (292, 280)], hr)      # coletas al viento
miembro(d, [(268, 470), (318, 540), (300, 640)], 40, sk); miembro(d, [(300, 640), (340, 660)], 34, wh)      # pierna de apoyo
miembro(d, [(236, 470), (176, 540), (96, 560)], 40, sk); miembro(d, [(96, 560), (74, 524)], 34, wh)
miembro(d, [(214, 340), (150, 260), (120, 150)], 28, sk); miembro(d, [(296, 340), (362, 260), (396, 150)], 28, sk)      # brazos en alto
for x, y in ((118, 132), (398, 132)): d.ellipse(((x - 20) * K, (y - 22) * K, (x + 20) * K, (y + 20) * K), fill=sk, outline='#1a2030', width=5 * K)
forma(d, [(206, 318), (256, 306), (306, 318), (300, 400), (310, 446), (202, 446), (212, 400)], wh)
forma(d, [(200, 432), (312, 432), (326, 506), (262, 498), (252, 498), (188, 506)], rd)
d.rectangle((208 * K, 372 * K, 304 * K, 404 * K), fill=rd); texto(d, '赤', 256, 388, 30, wh)
forma(d, [(196, 220), (206, 168), (256, 144), (306, 168), (316, 220), (300, 280), (256, 304), (212, 280)], sk)
for x in (230, 284):
    d.ellipse(((x - 13) * K, 212 * K, (x + 13) * K, 250 * K), fill='#1c3a78'); d.ellipse(((x - 7) * K, 216 * K, (x + 3) * K, 228 * K), fill='white'); d.ellipse(((x - 9) * K, 236 * K, (x + 7) * K, 248 * K), fill='#7ab8ff')
d.chord((238 * K, 252 * K, 276 * K, 288 * K), 0, 180, fill='#d83a3a', outline='#1a2030', width=3 * K)
for x in (212, 302): d.ellipse(((x - 11) * K, 250 * K, (x + 11) * K, 262 * K), fill='#ffb0a0')
forma(d, [(188, 226), (188, 160), (230, 122), (284, 122), (326, 160), (324, 226), (304, 196), (290, 214), (262, 178), (240, 210), (222, 188), (206, 214)], hr)
for x, y in ((190, 206), (322, 206)): d.ellipse(((x - 13) * K, (y - 13) * K, (x + 13) * K, (y + 13) * K), fill='#ffd84a', outline='#1a2030', width=4 * K)
texto(d, '赤い夜', 256, 64, 78, wh, '#e8362a', 9); texto(d, 'ゴール！', 256, 726, 58, '#ffe23a', '#1a2030', 7); guarda(im, W, H, 'corredor')
# --- Susukino
W, H = 768, 576; im, d = lienzo(W, H, '#101a3c')
for i in range(9): d.rectangle((14 * K + i * 7 * K, 14 * K + i * 7 * K, (W - 14 - i * 7) * K, (H - 14 - i * 7) * K), outline=['#ff3a5a', '#ffd23a', '#3ad0ff'][i % 3] if i < 5 else '#101a3c', width=3 * K)
d.pieslice((230 * K, 110 * K, 540 * K, 420 * K), 0, 360, fill='#23407e'); forma(d, [(300, 400), (290, 300), (320, 210), (384, 180), (448, 210), (478, 300), (468, 400)], '#f4f8ff')      # la zorra de las nieves
forma(d, [(316, 226), (292, 128), (364, 184)], '#f4f8ff'); forma(d, [(452, 226), (476, 128), (404, 184)], '#f4f8ff'); forma(d, [(318, 206), (306, 154), (346, 186)], '#ffb0c0', g=2); forma(d, [(450, 206), (462, 154), (422, 186)], '#ffb0c0', g=2)
for x in (346, 422): d.arc(((x - 24) * K, 252 * K, (x + 24) * K, 292 * K), 200, 340, fill='#1a2030', width=8 * K); d.ellipse(((x - 40) * K if x < 384 else (x + 12) * K, 292 * K, (x - 12) * K if x < 384 else (x + 40) * K, 306 * K), fill='#ff9ab0')
forma(d, [(372, 300), (396, 300), (384, 314)], '#1a2030', g=2); d.arc((360 * K, 306 * K, 384 * K, 332 * K), 0, 180, fill='#1a2030', width=5 * K); d.arc((384 * K, 306 * K, 408 * K, 332 * K), 0, 180, fill='#1a2030', width=5 * K)
forma(d, [(300, 372), (384, 392), (468, 372), (472, 412), (384, 436), (296, 412)], '#ff3a5a')
for i in range(26): x, y = (i * 173) % 640 + 64, (i * 97) % 400 + 80; r = 3 + i % 4; d.ellipse(((x - r) * K, (y - r) * K, (x + r) * K, (y + r) * K), fill='white')
texto(d, '雪', 150, 260, 150, '#8fe4ff', '#1a4a9a', 7); texto(d, '国', 618, 260, 150, '#8fe4ff', '#1a4a9a', 7); texto(d, 'すすきの', 384, 488, 96, '#ffd23a', '#c8203a', 8); guarda(im, W, H, 'susukino')
