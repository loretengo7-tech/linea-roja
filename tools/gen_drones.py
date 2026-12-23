"""Figuras del show de drones: puntos repartidos parejo dentro de cada dibujo. Salida: data/life/drones.json"""
import json, math, random
from PIL import Image, ImageDraw, ImageFont
N = 420
CJK = "/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc"
random.seed(8)

def sample(im):
    w, h = im.size
    px = [(x, y) for y in range(h) for x in range(w) if im.getpixel((x, y)) > 128]
    random.shuffle(px)
    lo, hi = 0.5, 60.0
    best = []
    for _ in range(16):                       # distancia minima que deja justo N puntos
        d = (lo + hi) / 2; cell = {}; out = []
        for p in px:
            k = (int(p[0] / d), int(p[1] / d))
            if all((p[0] - q[0]) ** 2 + (p[1] - q[1]) ** 2 >= d * d for i in (-1, 0, 1) for j in (-1, 0, 1) for q in cell.get((k[0] + i, k[1] + j), ())):
                cell.setdefault(k, []).append(p); out.append(p)
                if len(out) >= N: break
        if len(out) >= N: best = out; lo = d
        else: hi = d
    s = 2.0 / w
    return [[round((x - w / 2) * s * 1000), round(-(y - h / 2) * s * 1000)] for x, y in sorted(best, key=lambda p: (p[0] // 8, p[1]))]

def text(t, size, w=600, h=300):
    im = Image.new("L", (w, h)); d = ImageDraw.Draw(im)
    d.text((w / 2, h / 2), t, font=ImageFont.truetype(CJK, size, index=0), fill=255, anchor="mm")
    return im

def heart():
    im = Image.new("L", (400, 400)); d = ImageDraw.Draw(im)
    d.polygon([(200 + 11.4 * 16 * math.sin(a) ** 3, 190 - 11.4 * (13 * math.cos(a) - 5 * math.cos(2 * a) - 2 * math.cos(3 * a) - math.cos(4 * a))) for a in [i * math.tau / 200 for i in range(200)]], fill=255)
    return im

def car():
    im = Image.new("L", (600, 260)); d = ImageDraw.Draw(im)
    d.polygon([(30, 180), (40, 130), (150, 115), (230, 60), (370, 58), (450, 112), (565, 130), (575, 180)], fill=255)
    d.polygon([(185, 112), (240, 74), (290, 72), (290, 112)], fill=0); d.polygon([(306, 112), (306, 72), (362, 72), (420, 112)], fill=0)
    for x in (150, 455):
        d.ellipse((x - 52, 130, x + 52, 234), fill=0); d.ellipse((x - 40, 142, x + 40, 222), fill=255); d.ellipse((x - 20, 162, x + 20, 202), fill=0)
    return im

def fuji():
    im = Image.new("L", (600, 320)); d = ImageDraw.Draw(im)
    d.ellipse((330, 10, 470, 150), fill=255); d.polygon([(20, 300), (190, 120), (230, 90), (300, 92), (345, 125), (560, 300)], fill=255)
    d.line([(190, 150), (215, 172), (240, 148), (268, 175), (295, 150), (325, 172), (350, 148)], fill=0, width=12)
    return im

F = [["heart", heart(), "ff2a6d"], ["car", car(), "ff4a1c"], ["name_jp", text("赤線", 230), "ff3a30"], ["name", text("LÍNEA ROJA", 104), "ffb040"], ["fuji", fuji(), "3fc8ff"], ["love", text("大好き", 180), "ff5fb0"], ["love_es", text("TE QUIERO", 112), "ff9ad0"]]
json.dump([{"id": i, "color": c, "p": sample(im)} for i, im, c in F], open("data/life/drones.json", "w"), separators=(",", ":"))
print([len(sample(im)) for _, im, _ in F])
