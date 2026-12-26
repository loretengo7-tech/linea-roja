"""Iconos del mapa: siluetas blancas con borde oscuro, en un atlas de 8 columnas de celdas de 64 px.
Uso: python3 tools/ui/map_icons.py   -> assets/ui/map_icons.png  (el orden de NAMES es el de CityMap.ICONS)"""
import math, os
from PIL import Image, ImageDraw, ImageFilter, ImageFont
C, S = 64, 8
TAU = math.tau
N = C * S                       # se dibuja a 512 y se reduce
W, K = 255, 0
NAMES = ["garage", "home", "forsale", "car", "luxcar", "tag", "moto", "truck",
         "bank", "cart", "bag", "fork", "burger", "cup", "cross", "pill",
         "fuel", "wrench", "case", "paw", "vet", "shirt", "sofa", "gym",
         "plane", "anchor", "bed", "note", "glass", "box", "bus", "scissors",
         "joystick", "bolt", "hammer", "hall", "office", "flag", "heart", "person",
         "pin", "cap", "heli", "drop", "star", "taxi", "boat", "baby",
         "tree", "key", "bowl", "sushi", "lantern", "sweet", "robot", "mic",
         "film", "book", "onsen", "disc", "gift", "flower", "badge", "train",
         "torii", "pagoda", "castillo", "mirador", "noria", "puente", "cascada", "campo"]


class P:
    def __init__(s):
        s.im = Image.new("L", (N, N), 0); s.d = ImageDraw.Draw(s.im)
    def v(s, p): return [(x / 100 * N, y / 100 * N) for x, y in p]
    def poly(s, p, f=W): s.d.polygon(s.v(p), fill=f)
    def rect(s, x, y, w, h, f=W, r=0): s.d.rounded_rectangle([x / 100 * N, y / 100 * N, (x + w) / 100 * N, (y + h) / 100 * N], r / 100 * N, fill=f)
    def circ(s, x, y, r, f=W): s.d.ellipse([(x - r) / 100 * N, (y - r) / 100 * N, (x + r) / 100 * N, (y + r) / 100 * N], fill=f)
    def ell(s, x, y, a, b, f=W): s.d.ellipse([(x - a) / 100 * N, (y - b) / 100 * N, (x + a) / 100 * N, (y + b) / 100 * N], fill=f)
    def line(s, p, w, f=W):
        q = s.v(p); s.d.line(q, fill=f, width=int(w / 100 * N), joint="curve")
        for x, y in q: r = w / 200 * N; s.d.ellipse([x - r, y - r, x + r, y + r], fill=f)
    def arc(s, x, y, r, a, b, w, f=W): s.line([(x + r * math.cos(math.radians(a + (b - a) * i / 24)), y + r * math.sin(math.radians(a + (b - a) * i / 24))) for i in range(25)], w, f)


def car(p, y=0, top=True):
    p.poly([(22, 52 + y), (31, 30 + y), (69, 30 + y), (78, 52 + y)]); p.rect(14, 48 + y, 72, 24, r=7)
    p.poly([(31, 49 + y), (37, 36 + y), (63, 36 + y), (69, 49 + y)], K)
    p.rect(19, 68 + y, 14, 14, r=4); p.rect(67, 68 + y, 14, 14, r=4)
    p.circ(26, 60 + y, 5, K); p.circ(74, 60 + y, 5, K)


def draw(n, p):
    if n == "garage":
        p.poly([(8, 40), (50, 14), (92, 40), (92, 86), (8, 86)]); p.rect(20, 44, 60, 42, K)
        p.poly([(33, 64), (39, 51), (61, 51), (67, 64)]); p.rect(27, 62, 46, 15, r=4); p.rect(30, 74, 10, 9, r=2); p.rect(60, 74, 10, 9, r=2)
        p.poly([(39, 62), (42, 55), (58, 55), (61, 62)], K)
    elif n == "home":
        p.poly([(6, 52), (50, 12), (94, 52), (84, 60), (50, 28), (16, 60)]); p.poly([(22, 56), (50, 31), (78, 56), (78, 88), (22, 88)]); p.rect(42, 62, 16, 26, K)
    elif n == "forsale":
        p.poly([(6, 52), (50, 12), (94, 52), (84, 60), (50, 28), (16, 60)]); p.poly([(22, 56), (50, 31), (78, 56), (78, 88), (22, 88)])
        p.arc(50, 55, 8, 30, -200, 6, K); p.arc(50, 70, 8, -150, 80, 6, K); p.line([(50, 42), (50, 83)], 4, K)
    elif n == "car": car(p)
    elif n == "luxcar":
        p.poly([(24, 56), (36, 42), (64, 42), (76, 56)]); p.rect(10, 54, 80, 20, r=8); p.poly([(33, 55), (40, 47), (60, 47), (67, 55)], K); p.rect(17, 70, 15, 13, r=4); p.rect(68, 70, 15, 13, r=4); p.circ(22, 63, 4, K); p.circ(78, 63, 4, K)
        star(p, 50, 24, 17)
    elif n == "tag":
        p.poly([(12, 20), (52, 12), (90, 52), (54, 90), (14, 50)]); p.circ(30, 32, 7, K); p.line([(46, 62), (64, 44)], 5, K); p.circ(47, 46, 4.5, K); p.circ(62, 61, 4.5, K)
    elif n == "moto":
        for x in (24, 77): p.circ(x, 66, 18); p.circ(x, 66, 10, K)
        p.line([(24, 66), (42, 50), (62, 52), (77, 66)], 9); p.line([(77, 66), (66, 34), (54, 32)], 7); p.poly([(28, 40), (54, 42), (64, 50), (40, 56)])
    elif n == "truck":
        p.rect(8, 28, 50, 42, r=3); p.poly([(61, 40), (78, 40), (92, 56), (92, 70), (61, 70)]); p.poly([(67, 46), (76, 46), (84, 56), (67, 56)], K)
        for x in (26, 76): p.circ(x, 73, 12, K); p.circ(x, 73, 9)
    elif n == "bank":
        f = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", int(N * .98)); p.d.text((N * .5, N * .5), "$", font=f, fill=W, anchor="mm")
    elif n == "cart":
        p.line([(8, 20), (22, 20), (34, 62), (78, 62)], 7); p.poly([(26, 28), (90, 28), (80, 54), (34, 54)]); p.circ(40, 78, 8); p.circ(72, 78, 8)
    elif n == "bag":
        p.poly([(18, 34), (82, 34), (88, 90), (12, 90)]); p.arc(50, 34, 17, 180, 360, 7); p.line([(34, 46), (34, 50)], 6, K); p.line([(66, 46), (66, 50)], 6, K)
        p.arc(50, 50, 16, 0, 180, 5, K)
    elif n == "fork":
        for x in (20, 30, 40): p.line([(x, 12), (x, 34)], 5.5)
        p.rect(17.5, 32, 25, 12, r=6); p.line([(30, 40), (30, 88)], 9); p.poly([(64, 10), (76, 14), (82, 34), (80, 54), (64, 56)]); p.line([(69, 50), (69, 88)], 9)
    elif n == "burger":
        p.d.pieslice([.12 * N, .16 * N, .88 * N, .76 * N], 180, 360, fill=W); p.rect(10, 51, 80, 10, r=5); p.poly([(14, 60), (86, 60), (76, 70), (66, 62), (54, 71), (42, 62), (30, 71)]) if False else None
        p.rect(12, 66, 76, 18, r=8); p.circ(36, 33, 3, K); p.circ(52, 28, 3, K); p.circ(66, 35, 3, K)
    elif n == "cup":
        p.poly([(16, 38), (72, 38), (66, 84), (22, 84)]); p.arc(72, 54, 13, -80, 90, 7)
        for x in (32, 46, 60): p.line([(x, 28), (x - 4, 21), (x + 3, 14)], 5)
    elif n == "cross": p.rect(36, 10, 28, 80, r=5); p.rect(10, 36, 80, 28, r=5)
    elif n == "pill":
        t = P(); t.rect(10, 34, 80, 32, r=16); t.rect(47, 34, 6, 32, K); t.rect(58, 41, 20, 5, K, r=2); p.im.paste(t.im.rotate(40, resample=Image.BICUBIC), (0, 0)); p.d = ImageDraw.Draw(p.im)
    elif n == "fuel":
        p.rect(16, 12, 42, 74, r=5); p.rect(24, 21, 26, 20, K, r=2); p.rect(10, 82, 54, 9, r=2); p.line([(58, 50), (68, 50), (68, 74), (80, 74), (80, 36), (68, 22)], 6); p.rect(75, 32, 11, 14, r=2)
    elif n == "wrench":
        p.line([(30, 72), (66, 34)], 15); p.circ(70, 30, 20); p.poly([(70, 30), (76, 4), (98, 24)], K); p.circ(72, 28, 8, K); p.circ(28, 74, 13); p.circ(28, 74, 5, K)
    elif n == "case":
        p.rect(8, 32, 84, 52, r=7); p.rect(34, 16, 32, 22, r=5); p.rect(41, 23, 18, 12, K); p.rect(8, 54, 84, 5, K); p.rect(43, 49, 14, 14, r=2); p.rect(43, 49, 14, 14, K, r=2); p.rect(46, 51, 8, 10, r=2)
    elif n == "paw": paw(p, 50, 50, 1)
    elif n == "vet": paw(p, 38, 40, .74); p.rect(62, 52, 12, 38, r=2); p.rect(49, 65, 38, 12, r=2)
    elif n == "shirt": p.poly([(34, 14), (42, 22), (58, 22), (66, 14), (94, 30), (84, 50), (74, 45), (74, 88), (26, 88), (26, 45), (16, 50), (6, 30)])
    elif n == "sofa": p.rect(20, 24, 60, 34, r=9); p.rect(6, 42, 20, 34, r=8); p.rect(74, 42, 20, 34, r=8); p.rect(24, 58, 52, 18); p.rect(24, 55, 52, 4, K); p.rect(14, 74, 9, 10); p.rect(77, 74, 9, 10)
    elif n == "gym":
        p.rect(24, 45, 52, 10)
        for x in (14, 72): p.rect(x, 24, 14, 52, r=4)
        for x in (4, 87): p.rect(x, 35, 9, 30, r=3)
    elif n == "plane": p.poly([(50, 6), (57, 18), (57, 38), (94, 60), (94, 69), (57, 58), (56, 77), (67, 86), (67, 92), (50, 88), (33, 92), (33, 86), (44, 77), (43, 58), (6, 69), (6, 60), (43, 38), (43, 18)])
    elif n == "anchor": p.circ(50, 18, 11); p.circ(50, 18, 5, K); p.line([(50, 28), (50, 86)], 9); p.line([(32, 40), (68, 40)], 8); p.arc(50, 52, 34, 15, 165, 9); p.poly([(8, 58), (28, 58), (12, 76)]); p.poly([(92, 58), (72, 58), (88, 76)])
    elif n == "bed": p.rect(6, 22, 9, 60, r=3); p.rect(6, 54, 88, 16, r=4); p.rect(85, 54, 9, 28, r=3); p.circ(27, 43, 9); p.rect(40, 34, 52, 18, r=8)
    elif n == "note": p.line([(36, 74), (36, 22), (78, 14), (78, 64)], 8); p.poly([(36, 20), (80, 11), (80, 28), (36, 37)]); p.ell(27, 76, 14, 11); p.ell(69, 67, 14, 11)
    elif n == "glass": p.poly([(10, 16), (90, 16), (54, 56), (54, 80), (72, 88), (28, 88), (46, 80), (46, 56)]); p.poly([(28, 24), (72, 24), (65, 32), (35, 32)], K); p.line([(56, 28), (74, 6)], 4); p.circ(56, 30, 5)
    elif n == "box": p.poly([(50, 8), (90, 26), (90, 72), (50, 92), (10, 72), (10, 26)]); p.line([(12, 28), (50, 46), (88, 28)], 5, K); p.line([(50, 46), (50, 90)], 5, K); p.line([(30, 18), (70, 37)], 5, K)
    elif n == "bus":
        p.rect(16, 10, 68, 72, r=10); p.rect(23, 24, 54, 26, K, r=3); p.rect(34, 14, 32, 6, K, r=2); p.circ(29, 65, 5.5, K); p.circ(71, 65, 5.5, K); p.rect(22, 80, 14, 11, r=3); p.rect(64, 80, 14, 11, r=3); p.rect(8, 30, 6, 18, r=3); p.rect(86, 30, 6, 18, r=3)
    elif n == "scissors":
        p.line([(32, 66), (72, 12)], 8); p.line([(68, 66), (28, 12)], 8)
        for x in (26, 74): p.circ(x, 76, 14); p.circ(x, 76, 7, K)
        p.circ(50, 41, 3, K)
    elif n == "joystick": p.circ(50, 22, 15); p.line([(50, 30), (50, 64)], 9); p.poly([(16, 62), (84, 62), (92, 88), (8, 88)]); p.circ(72, 74, 5, K); p.rect(20, 71, 18, 6, K, r=2)
    elif n == "bolt": p.poly([(58, 6), (18, 56), (46, 56), (38, 94), (82, 40), (54, 40)])
    elif n == "hammer": p.line([(30, 86), (54, 42)], 12); p.poly([(28, 28), (44, 12), (84, 30), (92, 48), (80, 52), (70, 42), (52, 48)])
    elif n == "hall":
        p.poly([(50, 8), (92, 32), (92, 38), (8, 38), (8, 32)])
        for x in (16, 35, 54, 73): p.rect(x, 43, 11, 30)
        p.rect(10, 74, 80, 7); p.rect(5, 83, 90, 8)
    elif n == "office":
        p.rect(14, 10, 42, 80, r=2); p.rect(59, 38, 28, 52, r=2)
        for y in (20, 34, 48, 62): p.rect(22, y, 10, 8, K); p.rect(38, y, 10, 8, K)
        for y in (48, 62): p.rect(66, y, 14, 7, K)
        p.rect(30, 76, 10, 14, K)
    elif n == "flag":
        p.line([(18, 10), (18, 92)], 8); p.rect(22, 12, 66, 44)
        for i in range(6):
            for j in range(4):
                if (i + j) % 2: p.rect(22 + i * 11, 12 + j * 11, 11, 11, K)
    elif n == "heart": p.circ(30, 36, 21); p.circ(70, 36, 21); p.poly([(12.5, 47), (87.5, 47), (50, 90)]); p.poly([(30, 30), (70, 30), (74, 56), (26, 56)])
    elif n == "person": p.circ(50, 26, 18); p.d.pieslice([.14 * N, .50 * N, .86 * N, 1.30 * N], 180, 360, fill=W)
    elif n == "pin": p.circ(50, 36, 27); p.poly([(25, 47), (75, 47), (50, 94)]); p.circ(50, 36, 11, K)
    elif n == "cap": p.poly([(50, 14), (96, 36), (50, 58), (4, 36)]); p.poly([(24, 50), (50, 63), (76, 50), (76, 70), (50, 82), (24, 70)]); p.line([(90, 38), (90, 68)], 5); p.circ(90, 72, 5)
    elif n == "heli": p.rect(10, 14, 78, 7, r=3); p.rect(45, 18, 8, 14); p.ell(42, 50, 29, 20); p.poly([(60, 42), (96, 36), (96, 48), (62, 58)]); p.rect(90, 26, 7, 26, r=3); p.ell(29, 47, 12, 9, K); p.line([(22, 82), (66, 82)], 6); p.line([(34, 66), (34, 82)], 5); p.line([(54, 66), (54, 82)], 5)
    elif n == "drop": p.circ(50, 62, 27); p.poly([(50, 6), (74, 50), (26, 50)]); p.arc(50, 62, 16, 90, 170, 5, K)
    elif n == "star": star(p, 50, 52, 44)
    elif n == "taxi": car(p, 8); p.rect(38, 20, 24, 13, r=3)
    elif n == "boat": p.poly([(6, 62), (94, 62), (80, 86), (20, 86)]); p.poly([(46, 8), (46, 56), (14, 56)]); p.poly([(54, 18), (54, 56), (84, 56)])
    elif n == "baby": p.circ(50, 44, 30); p.circ(39, 42, 4, K); p.circ(61, 42, 4, K); p.arc(50, 48, 11, 20, 160, 4, K); p.d.pieslice([.18 * N, .68 * N, .82 * N, 1.2 * N], 180, 360, fill=W); p.arc(50, 14, 7, 90, 330, 5)
    elif n == "tree": p.circ(50, 32, 24); p.circ(32, 48, 19); p.circ(68, 48, 19); p.rect(44, 56, 12, 36)
    elif n == "key": p.circ(30, 34, 22); p.circ(30, 34, 9, K); p.line([(45, 49), (84, 88)], 10); p.line([(70, 74), (80, 64)], 9); p.line([(58, 62), (67, 53)], 9)
    elif n == "bowl":
        p.d.pieslice([.08 * N, .10 * N, .92 * N, .94 * N], 0, 180, fill=W); p.rect(34, 86, 32, 8, r=2); p.rect(6, 47, 88, 8, r=3); p.rect(8, 57, 84, 4, K)
        p.line([(56, 46), (88, 8)], 5); p.line([(68, 46), (96, 14)], 5)
        for x in (24, 36, 48): p.arc(x, 40, 6, 180, 360, 5)
    elif n == "sushi":
        p.rect(10, 52, 80, 32, r=15); p.poly([(8, 50), (24, 26), (78, 22), (94, 46), (84, 56), (14, 58)]); p.line([(12, 57), (88, 55)], 4, K)
        for x in (34, 50, 66): p.line([(x - 5, 48), (x + 5, 30)], 4.5, K)
    elif n == "lantern":
        p.rect(34, 8, 32, 9, r=2); p.ell(50, 48, 31, 33); p.rect(34, 79, 32, 9, r=2); p.line([(50, 86), (50, 97)], 4)
        for y in (32, 48, 64): p.line([(18, y), (82, y)], 3.5, K)
    elif n == "sweet":
        p.line([(50, 8), (50, 96)], 5)
        for y in (24, 47, 70): p.circ(50, y, 15); p.arc(50, y, 15.5, 0, 360, 2.5, K)
    elif n == "robot":
        p.rect(20, 30, 60, 48, r=9); p.poly([(50, 32), (14, 8), (22, 22)]); p.poly([(50, 32), (86, 8), (78, 22)]); p.poly([(28, 46), (46, 52), (44, 60), (28, 56)], K); p.poly([(72, 46), (54, 52), (56, 60), (72, 56)], K); p.rect(38, 68, 24, 5, K); p.rect(8, 46, 9, 20, r=3); p.rect(83, 46, 9, 20, r=3); p.poly([(34, 80), (66, 80), (58, 92), (42, 92)])
    elif n == "mic": p.circ(66, 30, 22); p.poly([(48, 40), (58, 52), (22, 90), (10, 78)]); p.line([(50, 30), (68, 50)], 4, K); p.line([(58, 18), (82, 42)], 3, K)
    elif n == "film":
        p.rect(8, 34, 84, 52, r=5); p.poly([(8, 30), (88, 10), (91, 24), (11, 44)])
        for x in (22, 44, 66): p.poly([(x, 28 - x * .25), (x + 10, 25.5 - x * .25), (x + 14, 38 - x * .25), (x + 4, 40.5 - x * .25)], K)
        p.poly([(42, 50), (42, 76), (64, 63)], K)
    elif n == "book": p.poly([(6, 20), (30, 16), (50, 26), (70, 16), (94, 20), (94, 82), (70, 78), (50, 88), (30, 78), (6, 82)]); p.line([(50, 28), (50, 84)], 4, K); [p.line([(a, y), (a + 22, y + b)], 3.5, K) for y in (36, 48, 60) for a, b in ((16, 2), (62, -2))]
    elif n == "onsen":
        p.arc(50, 58, 36, -20, 200, 10)
        for x in (30, 50, 70): p.line([(x, 62), (x - 6, 50), (x + 5, 36), (x - 4, 22), (x + 2, 12)], 7.5)
    elif n == "disc": p.circ(50, 50, 42); p.arc(50, 50, 32, -70, -20, 3, K); p.arc(50, 50, 32, 110, 160, 3, K); p.arc(50, 50, 24, -70, -20, 3, K); p.arc(50, 50, 24, 110, 160, 3, K); p.circ(50, 50, 13, K); p.circ(50, 50, 9); p.circ(50, 50, 3, K)
    elif n == "gift": p.rect(14, 46, 72, 44, r=3); p.rect(8, 30, 84, 18, r=3); p.rect(45, 30, 10, 60, K); p.rect(8, 47, 84, 4, K); p.arc(36, 20, 11, 0, 360, 6); p.arc(64, 20, 11, 0, 360, 6)
    elif n == "flower":
        p.line([(50, 50), (50, 94)], 6); p.poly([(50, 86), (72, 66), (78, 78)])
        for i in range(5): p.circ(50 + 19 * math.sin(i * TAU / 5), 34 - 19 * math.cos(i * TAU / 5), 13.5)
        p.circ(50, 34, 8, K)
    elif n == "badge": p.poly([(50, 6), (88, 18), (86, 56), (50, 94), (14, 56), (12, 18)]); p.poly([(50 + (20 if i % 2 == 0 else 8.5) * math.sin(i * math.pi / 5), 44 - (20 if i % 2 == 0 else 8.5) * math.cos(i * math.pi / 5)) for i in range(10)], K)
    elif n == "train": p.rect(20, 8, 60, 66, r=14); p.rect(27, 24, 46, 24, K, r=3); p.rect(38, 13, 24, 6, K, r=2); p.circ(33, 60, 5, K); p.circ(67, 60, 5, K); p.line([(30, 76), (16, 94)], 6); p.line([(70, 76), (84, 94)], 6); p.line([(24, 86), (76, 86)], 5)

    elif n == "torii": p.poly([(4, 14), (50, 20), (96, 14), (92, 30), (8, 30)]); p.rect(14, 42, 72, 9); p.poly([(26, 30), (36, 30), (33, 92), (21, 92)]); p.poly([(64, 30), (74, 30), (79, 92), (67, 92)]); p.rect(45, 30, 10, 14)
    elif n == "pagoda":
        p.rect(48, 2, 4, 16)
        for y, a in ((26, 24), (48, 32), (70, 40)): p.poly([(50 - a, y), (50 - a * .5, y - 12), (50 + a * .5, y - 12), (50 + a, y)]); p.rect(50 - a * .5, y, a, 11)
        p.rect(24, 82, 52, 8)
    elif n == "castillo":
        for y, a in ((26, 24), (50, 36)): p.poly([(50 - a, y), (50 - a * .55, y - 15), (50 + a * .55, y - 15), (50 + a, y)]); p.rect(50 - a * .7, y, a * 1.4, 12)
        p.poly([(20, 64), (80, 64), (92, 94), (8, 94)]); p.rect(44, 74, 12, 20, K)
    elif n == "mirador": p.poly([(2, 88), (34, 30), (48, 54), (62, 38), (98, 88)]); p.poly([(34, 30), (25, 47), (34, 43), (42, 48)], K); p.circ(76, 20, 11)
    elif n == "noria":
        p.arc(50, 42, 34, 0, 360, 6); p.circ(50, 42, 7)
        for i in range(8): p.line([(50, 42), (50 + 34 * math.cos(i * TAU / 8), 42 + 34 * math.sin(i * TAU / 8))], 3); p.circ(50 + 36 * math.cos(i * TAU / 8), 42 + 36 * math.sin(i * TAU / 8), 7)
        p.line([(50, 42), (28, 94)], 6); p.line([(50, 42), (72, 94)], 6)
    elif n == "puente":
        p.arc(50, 108, 62, 222, 318, 9); p.arc(50, 90, 62, 222, 318, 5)
        for x in (18, 34, 50, 66, 82): p.line([(x, 60 - 30 * (1 - ((x - 50) / 50) ** 2)), (x, 78 - 30 * (1 - ((x - 50) / 50) ** 2))], 5)
        p.line([(4, 88), (96, 88)], 5)
    elif n == "cascada": p.poly([(4, 10), (34, 10), (34, 72), (4, 84)]); p.poly([(66, 10), (96, 10), (96, 84), (66, 72)]); [p.line([(x, 8), (x, 74)], 6) for x in (42, 50, 58)]; p.ell(50, 88, 40, 8)
    elif n == "campo": p.poly([(50, 14), (96, 88), (4, 88)]); p.poly([(50, 44), (68, 88), (32, 88)], K)

def star(p, x, y, r): p.poly([(x + (r if i % 2 == 0 else r * .42) * math.sin(i * math.pi / 5), y - (r if i % 2 == 0 else r * .42) * math.cos(i * math.pi / 5)) for i in range(10)])


def paw(p, x, y, k):
    p.ell(x, y + 18 * k, 24 * k, 20 * k)
    for dx, dy, a, b in ((-31, -4, 9, 13), (-12, -24, 10, 14), (12, -24, 10, 14), (31, -4, 9, 13)): p.ell(x + dx * k, y + dy * k, a * k, b * k)


out = Image.new("RGBA", (C * 8, C * ((len(NAMES) + 7) // 8)), (0, 0, 0, 0))
for i, n in enumerate(NAMES):
    p = P(); draw(n, p)
    g = Image.new("L", (N, N), 0); q = int(N * 0.80); g.paste(p.im.resize((q, q), Image.LANCZOS), ((N - q) // 2, (N - q) // 2))
    small = g.resize((C, C), Image.LANCZOS)
    big = g.resize((C * 2, C * 2), Image.LANCZOS).filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(1.6)).resize((C, C), Image.LANCZOS)
    a = big.point(lambda v: min(255, int(v * 0.92)))
    rgb = Image.merge("RGBA", (small, small, small, a))
    out.paste(rgb, (i % 8 * C, i // 8 * C))
os.makedirs("assets/ui", exist_ok=True); out.save("assets/ui/map_icons.png"); print(len(NAMES))
