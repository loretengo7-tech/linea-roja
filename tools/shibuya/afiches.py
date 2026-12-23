"""Afiches con personajes propios, dibujados por codigo (12). Ningun personaje ni marca existente. `poster(i)` devuelve una imagen de 1024 x 960."""
import math, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import gen_signs as G
W, H = 1024, 960
INK, WHITE = (26, 20, 34), (252, 250, 248)
mix = lambda a, b, k: tuple(int(x + (y - x) * k) for x, y in zip(a, b))


def back(a, b, kind, c, seed):
    t = np.linspace(0, 1, H)[:, None, None]; im = Image.fromarray((np.array(a) * (1 - t) + np.array(b) * t).repeat(W, 1).astype(np.uint8)); d = ImageDraw.Draw(im); r = np.random.default_rng(seed)
    if kind == 'rayos':
        for k in range(20): t0 = k * math.pi / 10; d.polygon([(W * .5, H * .5)] + [(W * .5 + 1500 * math.cos(q), H * .5 + 1500 * math.sin(q)) for q in (t0, t0 + .16)], fill=c)
    elif kind == 'puntos':
        for y in range(0, H, 34):
            for x in range((y // 34 % 2) * 17, W, 34): s = 12 * y / H; d.ellipse((x - s, y - s, x + s, y + s), fill=c)
    elif kind == 'ciudad':
        for k in range(26):
            x = int(r.integers(-40, W)); w = int(r.integers(50, 130)); h = int(r.integers(180, 640)); d.rectangle((x, H - h, x + w, H), fill=mix(c, INK, r.random() * .5))
            for yy in range(H - h + 12, H, 26):
                for xx in range(x + 8, x + w - 10, 20):
                    if r.random() < .45: d.rectangle((xx, yy, xx + 9, yy + 12), fill=(255, 220, 150))
    elif kind == 'estrellas':
        for k in range(60): star(d, r.integers(0, W), r.integers(0, H), int(r.integers(5, 24)), c)
    elif kind == 'petalos':
        for k in range(70): x, y, s = r.integers(0, W), r.integers(0, H), r.integers(8, 22); d.ellipse((x, y, x + s * 1.7, y + s), fill=c)
    elif kind == 'velocidad':
        for k in range(70): y = int(r.integers(0, H)); x = int(r.integers(-200, W)); d.rectangle((x, y, x + int(r.integers(120, 600)), y + int(r.integers(2, 9))), fill=c)
    return im


def star(d, x, y, r, c, n=5, inner=.42):
    d.polygon([(x + (r if k % 2 == 0 else r * inner) * math.sin(k * math.pi / n), y - (r if k % 2 == 0 else r * inner) * math.cos(k * math.pi / n)) for k in range(n * 2)], fill=c)


def chara(im, cx, cy, s, hair, eye, cloth, style='largo', extra='', skin=(255, 226, 204), wink=False, mouth='sonrisa'):
    """Busto de personaje de animé. (cx, cy) centro de la cara y s el alto de la cara."""
    L = Image.new('RGBA', im.size, (0, 0, 0, 0)); d = ImageDraw.Draw(L); P = lambda *q: [(cx + x * s, cy + y * s) for x, y in q]; O = max(3, int(s * .018)); sh = mix(hair, INK, .28); hi = mix(hair, WHITE, .45)
    E = lambda x0, y0, x1, y1, **k: d.ellipse((cx + x0 * s, cy + y0 * s, cx + x1 * s, cy + y1 * s), **k)
    # pelo de atras
    if style == 'largo': d.polygon(P((-.52, -.2), (-.66, .5), (-.74, 1.15), (-.5, 1.32), (-.2, 1.1), (.2, 1.1), (.5, 1.32), (.74, 1.15), (.66, .5), (.52, -.2)), fill=sh, outline=INK, width=O)
    elif style == 'colitas':
        for k in (-1, 1): d.polygon(P((.42 * k, -.34), (.8 * k, -.42), (1.02 * k, .1), (.98 * k, .72), (.82 * k, 1.05), (.74 * k, .6), (.62 * k, .1)), fill=hair, outline=INK, width=O); E(.36 * k - .1, -.44, .36 * k + .1, -.24, fill=mix(cloth, WHITE, .25), outline=INK, width=O)
        E(-.55, -.62, .55, .5, fill=sh, outline=INK, width=O)
    elif style == 'corto': E(-.58, -.64, .58, .52, fill=sh, outline=INK, width=O)
    elif style == 'puas': d.polygon(P((-.5, .2), (-.86, .02), (-.66, -.16), (-.98, -.46), (-.6, -.46), (-.66, -.9), (-.3, -.72), (-.08, -1.08), (.16, -.76), (.52, -.98), (.5, -.6), (.94, -.6), (.66, -.26), (.92, -.04), (.52, .2)), fill=hair, outline=INK, width=O)
    # cuello y ropa
    d.polygon(P((-.13, .38), (.13, .38), (.15, .72), (-.15, .72)), fill=mix(skin, (214, 130, 110), .35), outline=INK, width=O)
    d.polygon(P((-.2, .64), (-.62, .8), (-.84, 1.6), (.84, 1.6), (.62, .8), (.2, .64), (0, .84)), fill=cloth, outline=INK, width=O)
    d.polygon(P((-.2, .64), (0, .98), (.2, .64), (.3, .72), (.02, 1.16), (-.02, 1.16), (-.3, .72)), fill=WHITE, outline=INK, width=O)
    if extra == 'campera': d.line(P((0, 1.1), (0, 1.6)), fill=INK, width=O * 2); [d.line(P((.5 * k, .82), (.66 * k, 1.6)), fill=mix(cloth, WHITE, .6), width=O * 4) for k in (-1, 1)]
    elif extra == 'delantal': d.polygon(P((-.3, .98), (.3, .98), (.44, 1.6), (-.44, 1.6)), fill=WHITE, outline=INK, width=O)
    elif extra == 'mono': d.polygon(P((0, 1.02), (-.26, .9), (-.26, 1.18)), fill=(230, 50, 80), outline=INK, width=O); d.polygon(P((0, 1.02), (.26, .9), (.26, 1.18)), fill=(230, 50, 80), outline=INK, width=O)
    # cara
    d.polygon(P(*[(.44 * math.sin(a), -.08 - .44 * math.cos(a)) for a in np.linspace(-1.75, 1.75, 24)], (.37, .22), (.2, .42), (0, .53), (-.2, .42), (-.37, .22)), fill=skin, outline=INK, width=O)
    for k in (-1, 1):
        x = .2 * k; E(x - .07 + .06 * k, .2, x + .07 + .06 * k, .27, fill=mix(skin, (255, 110, 110), .45))
        if wink and k == 1: d.arc((cx + (x - .11) * s, cy - .02 * s, cx + (x + .11) * s, cy + .16 * s), 195, 345, fill=INK, width=O * 2)
        else:
            E(x - .105, -.12, x + .105, .17, fill=WHITE); E(x - .085, -.11, x + .085, .165, fill=mix(eye, INK, .45)); E(x - .07, .0, x + .07, .16, fill=eye); E(x - .035, -.03, x + .035, .08, fill=INK); E(x - .062, -.085, x - .008, -.015, fill=WHITE); E(x + .015, .07, x + .05, .115, fill=WHITE)
            d.arc((cx + (x - .12) * s, cy - .14 * s, cx + (x + .12) * s, cy + .2 * s), 196, 344, fill=INK, width=O * 2)
        d.line(P((x - .09, -.2 + .02 * k), (x + .09, -.2 - .02 * k)), fill=sh, width=O)
    if mouth == 'grito': d.pieslice((cx - .11 * s, cy + .22 * s, cx + .11 * s, cy + .42 * s), 0, 180, fill=(170, 40, 50), outline=INK, width=O)
    elif mouth == 'serio': d.line(P((-.06, .33), (.06, .33)), fill=INK, width=O)
    else: d.arc((cx - .09 * s, cy + .2 * s, cx + .09 * s, cy + .35 * s), 20, 160, fill=INK, width=O)
    d.line(P((.0, .16), (.015, .2)), fill=mix(skin, INK, .4), width=O)
    # flequillo
    top = [(.5 * math.sin(a), -.1 - .52 * math.cos(a)) for a in np.linspace(-1.7, 1.7, 26)]
    fr = [(.46, .16), (.4, -.06), (.3, -.2), (.24, .0), (.12, -.2), (.02, -.02), (-.1, -.22), (-.2, .0), (-.3, -.2), (-.4, -.04), (-.46, .18)]
    if style == 'puas': fr = [(.44, .08), (.34, -.16), (.24, -.02), (.1, -.22), (-.02, .02), (-.16, -.22), (-.3, -.02), (-.36, -.18), (-.44, .1)]
    d.polygon(P(*top, *fr), fill=hair, outline=INK, width=O)
    d.arc((cx - .36 * s, cy - .5 * s, cx + .36 * s, cy + .22 * s), 215, 320, fill=hi, width=O * 3)
    if style in ('largo', 'colitas'):
        for k in (-1, 1): d.polygon(P((.42 * k, -.2), (.52 * k, .1), (.48 * k, .62), (.4 * k, .3)), fill=hair, outline=INK, width=O)
    if extra == 'orejas':
        for k in (-1, 1): d.polygon(P((.12 * k, -.56), (.42 * k, -.92), (.48 * k, -.38)), fill=hair, outline=INK, width=O); d.polygon(P((.22 * k, -.56), (.38 * k, -.78), (.41 * k, -.48)), fill=(255, 170, 190))
    elif extra == 'auris':
        d.arc((cx - .56 * s, cy - .72 * s, cx + .56 * s, cy + .4 * s), 180, 360, fill=(40, 40, 52), width=O * 4)
        for k in (-1, 1): E(.52 * k - .1, -.18, .52 * k + .1, .14, fill=cloth, outline=INK, width=O)
    elif extra == 'casco': d.pieslice((cx - .62 * s, cy - .78 * s, cx + .62 * s, cy + .4 * s), 180, 360, fill=cloth, outline=INK, width=O * 2); d.rectangle((cx - .62 * s, cy - .24 * s, cx + .62 * s, cy - .14 * s), fill=mix(cloth, INK, .3), outline=INK, width=O)
    elif extra == 'vincha': d.line(P((-.5, -.3), (.5, -.3)), fill=(230, 40, 50), width=O * 6); E(-.07, -.38, .07, -.24, fill=WHITE)
    elif extra == 'monyo': E(-.24, -.96, .24, -.5, fill=hair, outline=INK, width=O); d.line(P((-.4, -.92), (.34, -.6)), fill=(220, 170, 60), width=O * 2)
    b = L.getchannel('A').filter(ImageFilter.MaxFilter(9)); im.paste(WHITE, (0, 0), b); im.paste(L, (0, 0), L)


def beast(im, cx, cy, s, c, belly, horn=(255, 230, 150), kind=0):
    """Mascota redonda propia."""
    d = ImageDraw.Draw(im); O = max(3, int(s * .02)); E = lambda x0, y0, x1, y1, f, w=O: d.ellipse((cx + x0 * s, cy + y0 * s, cx + x1 * s, cy + y1 * s), fill=f, outline=INK, width=w)
    for k in (-1, 1): E(.5 * k - .16, .3, .5 * k + .16, .66, c); E(.26 * k - .18, .52, .26 * k + .18, .78, c)
    if kind == 0:
        for k in (-1, 1): d.polygon([(cx + x * s, cy + y * s) for x, y in ((.16 * k, -.5), (.46 * k, -.9), (.5 * k, -.3))], fill=c, outline=INK, width=O)
    elif kind == 1:
        for k in (-1, 1): E(.28 * k - .11, -1.0, .28 * k + .11, -.3, c); 
    else: d.polygon([(cx - .1 * s, cy - .52 * s), (cx, cy - .92 * s), (cx + .1 * s, cy - .52 * s)], fill=horn, outline=INK, width=O)
    E(-.6, -.58, .6, .7, c); E(-.38, .05, .38, .66, belly, 0)
    for k in (-1, 1): E(.24 * k - .1, -.2, .24 * k + .1, .06, INK); E(.24 * k - .06, -.16, .24 * k + .01, -.06, WHITE, 0); E(.4 * k - .08, .03, .4 * k + .08, .13, (255, 150, 150), 0)
    d.arc((cx - .12 * s, cy - .06 * s, cx + .12 * s, cy + .14 * s), 10, 170, fill=INK, width=O)


def title(im, a, b, c, y=780, h=150, band=None, serif=False):
    d = ImageDraw.Draw(im)
    if band: d.rectangle((0, y - 14, W, y + h + 10), fill=band)
    s = G.fit(G.jp, a, W - 80, int(h * .7), serif=serif); f = G.jp(s, serif)
    d.text((W / 2, y + h * .36), a, font=f, fill=c, anchor='mm', stroke_width=max(4, s // 12), stroke_fill=INK if not band else band); e = G.es(G.fit(G.es, b, W - 90, int(h * .3))); d.text((W / 2, y + h * .84), b, font=e, fill=WHITE, anchor='mm', stroke_width=4, stroke_fill=INK if not band else band)


def poster(i):
    if i == 0: im = back((255, 120, 180), (120, 60, 220), 'rayos', (255, 150, 200), 1); chara(im, 512, 330, 430, (255, 214, 110), (60, 130, 255), (255, 70, 140), 'colitas', 'mono', wink=True); title(im, '流星アイドル ホシノ', 'HOSHINO, LA ÍDOLA DE LAS ESTRELLAS · NUEVO DISCO', (255, 240, 120))
    elif i == 1: im = back((30, 20, 60), (220, 60, 50), 'velocidad', (255, 120, 60), 2); chara(im, 512, 380, 420, (230, 50, 40), (255, 180, 30), (30, 34, 50), 'puas', 'campera', mouth='grito'); title(im, '赤い夜の疾走者', 'EL CORREDOR DE LA NOCHE ROJA · TEMPORADA 2', (255, 210, 60))
    elif i == 2: im = back((140, 220, 255), (240, 250, 255), 'puntos', (190, 235, 255), 3); beast(im, 330, 420, 330, (110, 210, 190), (230, 255, 240), kind=2); beast(im, 720, 440, 300, (255, 176, 90), (255, 240, 210), kind=0); title(im, 'もんすたあ島の大冒険', 'LA GRAN AVENTURA DE LA ISLA MONSTRUITO', (255, 226, 60))
    elif i == 3: im = back((14, 18, 44), (60, 40, 110), 'ciudad', (60, 60, 120), 4); chara(im, 512, 350, 420, (90, 220, 230), (240, 90, 200), (40, 40, 70), 'corto', 'auris', mouth='serio'); title(im, '電脳少女ミライ', 'MIRAI, LA CHICA DE LA RED', (120, 255, 240))
    elif i == 4: im = back((255, 236, 214), (255, 190, 170), 'petalos', (255, 160, 180), 5); chara(im, 512, 360, 410, (60, 44, 60), (150, 80, 60), (190, 40, 70), 'largo', 'monyo'); title(im, '桜の下で会いましょう', 'NOS VEMOS BAJO LOS CEREZOS · LA PELÍCULA', (255, 246, 240), band=(150, 30, 60), serif=True)
    elif i == 5: im = back((255, 206, 60), (255, 120, 30), 'rayos', (255, 226, 110), 6); d = ImageDraw.Draw(im); ramen(d, 512, 470, 330); title(im, '一番らーめん', 'EL TAZÓN MÁS CALIENTE DE SHIBUYA', (255, 250, 230), band=(180, 20, 20))
    elif i == 6: im = back((60, 80, 110), (180, 200, 220), 'velocidad', (210, 226, 240), 7); robot(im, 512, 420, 360); title(im, '機甲戦士ライデン零', 'RAIDEN CERO, GUERRERO DE ACERO', (255, 80, 60))
    elif i == 7: im = back((255, 210, 236), (255, 246, 250), 'estrellas', (255, 150, 200), 8); chara(im, 512, 350, 410, (190, 130, 90), (90, 170, 90), (60, 40, 60), 'corto', 'orejas', wink=True); title(im, '猫喫茶にゃ 開店', 'CAFÉ DE GATOS NYA · YA ABRIÓ', (255, 100, 170))
    elif i == 8: im = back((16, 60, 90), (30, 160, 180), 'puntos', (40, 110, 140), 9); d = ImageDraw.Draw(im); drink(d, 512, 420, 1.0); title(im, '青い雷ソーダ', 'GASEOSA RAYO AZUL · BIEN FRÍA', (255, 250, 120))
    elif i == 9: im = back((24, 24, 30), (70, 20, 30), 'estrellas', (120, 40, 50), 10); chara(im, 330, 380, 360, (236, 236, 246), (200, 40, 60), (40, 40, 50), 'puas', mouth='serio'); chara(im, 720, 400, 340, (120, 70, 170), (90, 200, 120), (70, 60, 90), 'largo'); title(im, '影狩りの二人', 'LOS DOS CAZADORES DE SOMBRAS · MANGA TOMO 12', (230, 60, 70))
    elif i == 10: im = back((120, 200, 90), (230, 250, 180), 'rayos', (150, 220, 110), 11); beast(im, 512, 440, 400, (255, 130, 160), (255, 226, 230), kind=1); title(im, 'カプセルの森', 'MIL CÁPSULAS, MIL SORPRESAS', (255, 240, 80))
    else: im = back((250, 90, 60), (255, 180, 80), 'puntos', (255, 130, 80), 12); chara(im, 512, 360, 410, (50, 60, 110), (60, 120, 200), (250, 250, 250), 'corto', 'vincha', mouth='grito'); title(im, '熱血ラーメン部', 'EL CLUB DE RAMEN DE SANGRE CALIENTE', (255, 250, 220))
    return im


def ramen(d, x, y, r):
    d.ellipse((x - r, y - r * .42, x + r, y + r * .42), fill=(250, 246, 238), outline=INK, width=8); d.polygon([(x - r * .98, y + r * .05), (x + r * .98, y + r * .05), (x + r * .5, y + r * .86), (x - r * .5, y + r * .86)], fill=(200, 30, 34), outline=INK, width=8); d.ellipse((x - r, y - r * .42, x + r, y + r * .42), fill=(250, 246, 238), outline=INK, width=8)
    d.ellipse((x - r * .88, y - r * .34, x + r * .88, y + r * .34), fill=(222, 150, 60))
    for k in range(16): a = k * .7; d.arc((x - r * .7 + k * 9, y - r * .2 + (k % 5) * 14, x + r * .1 + k * 16, y + r * .2 + (k % 4) * 8), a * 40 % 360, a * 40 % 360 + 170, fill=(255, 226, 140), width=9)
    for dx, dy in ((-.45, -.05), (-.2, .08)): d.ellipse((x + dx * r - 74, y + dy * r - 44, x + dx * r + 74, y + dy * r + 44), fill=(198, 110, 80), outline=(120, 50, 34), width=6); d.ellipse((x + dx * r - 34, y + dy * r - 18, x + dx * r + 40, y + dy * r + 18), fill=(236, 190, 160))
    d.ellipse((x + r * .18, y - r * .2, x + r * .56, y + r * .1), fill=WHITE, outline=INK, width=5); d.ellipse((x + r * .27, y - r * .13, x + r * .47, y + r * .04), fill=(255, 160, 40))
    d.polygon([(x + r * .5, y - r * .1), (x + r * .62, y - r * .75), (x + r * .92, y - r * .7), (x + r * .82, y)], fill=(24, 50, 34), outline=INK, width=5)
    for k in range(18): a = k * 2.4; d.ellipse((x + r * .25 * math.cos(a) - 9, y + 60 + r * .1 * math.sin(a) - 6, x + r * .25 * math.cos(a) + 9, y + 60 + r * .1 * math.sin(a) + 6), fill=(110, 190, 70))


def robot(im, x, y, s):
    d = ImageDraw.Draw(im); P = lambda *q: [(x + a * s, y + b * s) for a, b in q]; A, B, C = (240, 242, 246), (40, 70, 180), (220, 40, 50)
    for k in (-1, 1): d.polygon(P((.3 * k, -.1), (.95 * k, -.3), (1.1 * k, .2), (.9 * k, .6), (.4 * k, .5)), fill=B, outline=INK, width=8); d.polygon(P((.62 * k, .45), (.98 * k, .4), (.94 * k, 1.1), (.68 * k, 1.1)), fill=A, outline=INK, width=8)
    d.polygon(P((-.45, .1), (.45, .1), (.55, .7), (.3, 1.1), (-.3, 1.1), (-.55, .7)), fill=A, outline=INK, width=8); d.polygon(P((-.2, .3), (.2, .3), (0, .72)), fill=C, outline=INK, width=6)
    d.polygon(P((-.3, -.5), (.3, -.5), (.38, -.1), (.2, .16), (-.2, .16), (-.38, -.1)), fill=A, outline=INK, width=8); d.polygon(P((-.3, -.3), (.3, -.3), (.22, -.12), (-.22, -.12)), fill=INK)
    for k in (-1, 1): d.polygon(P((.06 * k, -.27), (.24 * k, -.29), (.2 * k, -.17), (.08 * k, -.17)), fill=(90, 255, 200)); d.polygon(P((.04 * k, -.46), (.5 * k, -.95), (.2 * k, -.42)), fill=(255, 210, 60), outline=INK, width=6)
    d.polygon(P((-.1, .0), (.1, .0), (.06, .14), (-.06, .14)), fill=C)


def drink(d, x, y, k):
    d.rounded_rectangle((x - 130 * k, y - 310 * k, x + 130 * k, y + 310 * k), 40, fill=(30, 90, 220), outline=INK, width=9); d.ellipse((x - 118 * k, y - 330 * k, x + 118 * k, y - 270 * k), fill=(214, 220, 230), outline=INK, width=8)
    d.polygon([(x + 30 * k, y - 210 * k), (x - 90 * k, y + 40 * k), (x - 8 * k, y + 20 * k), (x - 40 * k, y + 230 * k), (x + 96 * k, y - 50 * k), (x + 14 * k, y - 30 * k)], fill=(255, 230, 60), outline=INK, width=7)


if __name__ == '__main__':
    S = Image.new('RGB', (4 * 340, 3 * 320))
    for i in range(12): S.paste(poster(i).resize((336, 315), Image.LANCZOS), ((i % 4) * 340, (i // 4) * 320))
    S.save(sys.argv[1])
