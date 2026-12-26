#!/usr/bin/env python3
"""Todos los carteles del juego: texto grande en japones y la traduccion chica al español. Marcas inventadas.
Genera neon_signs.png y ads.png (ciudad), signs.png y boards.png (circuitos) y la fuente recortada para los rotulos de los locales.
Uso: python3 tools/gen_signs.py   (necesita Pillow con raqm, numpy, fonttools y las fuentes Noto CJK del sistema, licencia OFL)"""
import io, json, math, os, subprocess
import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); O = R + '/assets/textures/'
N = '/usr/share/fonts/opentype/noto/'
COL = [(255, 60, 170), (0, 214, 255), (255, 96, 36), (255, 204, 60), (90, 255, 140), (160, 104, 255), (255, 48, 60), (244, 246, 255)]
_c = {}

# Letras que se usan fuera de los rotulos: el arco de la carrera de Shibuya y la atribucion de PLATEAU
EXTRA = '渋谷ナイトループゴールスタート「」3D都市モデル（Project PLATEAU）渋谷区（2025年度）国土交通省（https://www.mlit.go.jp/plateau/）を加工して作成赤い夜素手鉄拳釘バット刀拳銃短機関銃散弾狙撃異能警察学校千刃乱舞星降ル夜紅蓮天墜刻止大海嘯炎氷華領域雷神招来光百槍影ノ庭'


def jp(s, serif=False):
    k = ('j', s, serif)
    if k not in _c: _c[k] = ImageFont.truetype(N + ('NotoSerifCJK-Bold.ttc' if serif else 'NotoSansCJK-Bold.ttc'), s, index=0)
    return _c[k]


def es(s, italic=False):
    k = ('e', s, italic)
    if k not in _c:
        from fontTools.ttLib import TTFont
        t = TTFont(R + '/assets/fonts/barlow-condensed-latin-%s.woff2' % ('700-italic' if italic else '600-normal')); t.flavor = None
        o = io.BytesIO(); t.save(o); o.seek(0); _c[k] = ImageFont.truetype(o, s)
    return _c[k]


def glow(im, r=9, k=1.3):
    return ImageChops.screen(im, im.filter(ImageFilter.GaussianBlur(r)).point(lambda v: min(255, int(v * k))))


def fit(font, t, w, s, lo=10, **kw):
    while s > lo and font(s, **kw).getlength(t) > w: s -= 2
    return s


def row(d, box, a, b, fg, fg2, serif=False, share=0.70):
    """Renglon japones arriba y español chico abajo, centrados en la caja."""
    x0, y0, x1, y1 = box; h = y1 - y0; cx = (x0 + x1) / 2
    s = fit(jp, a, x1 - x0, int(h * share * 0.98), serif=serif)
    e = fit(es, b, x1 - x0, int(h * 0.27))
    d.text((cx, y0 + h * share * 0.52), a, font=jp(s, serif), fill=fg, anchor='mm')
    d.text((cx, y0 + h * (share + 0.15)), b, font=es(e), fill=fg2, anchor='mm')


def column(d, box, a, b, fg, fg2, serif=False):
    """Columna de caracteres con el texto vertical bien compuesto (la raya de vocal larga gira) y el español al pie."""
    x0, y0, x1, y1 = box; w = x1 - x0; foot = w * 0.30; cx = (x0 + x1) / 2
    s = int(min(w * 0.94, (y1 - y0 - foot) / len(a) * 0.98))
    d.text((cx, (y0 + y1 - foot) / 2), a, font=jp(s, serif), fill=fg, anchor='mm', direction='ttb')
    e = fit(es, b, w, int(foot * 0.92))
    d.text((cx, y1 - foot * 0.42), b, font=es(e), fill=fg2, anchor='mm')


H = [('黒ラーメン', 'RAMEN KURO'), ('居酒屋', 'TABERNA'), ('電気街', 'ELECTRÓNICA'), ('カプセルホテル', 'HOTEL CÁPSULA'), ('薬', 'FARMACIA'), ('純喫茶', 'CAFETERÍA CLÁSICA'), ('24時間営業', 'ABIERTO LAS 24 HORAS'), ('眼鏡', 'ÓPTICA'),
     ('日本酒バー', 'BAR DE SAKE'), ('刺青', 'TATUAJES'), ('カラオケ', 'KARAOKE'), ('洗濯屋', 'LAVANDERÍA'), ('義体診療所', 'CLÍNICA CIBERNÉTICA'), ('ピザ・ルナ', 'PIZZA LUNA'), ('ゲームセンター', 'SALÓN DE JUEGOS'), ('拳闘', 'BOXEO'),
     ('花屋', 'FLORERÍA'), ('寿司', 'SUSHI'), ('焼肉', 'PARRILLA'), ('餃子', 'EMPANADITAS CHINAS'), ('レコード', 'DISCOS'), ('両替', 'CAMBIO'), ('本屋', 'LIBRERÍA'), ('按摩', 'MASAJES'),
     ('抹茶', 'TÉ VERDE'), ('営業中', 'ABIERTO'), ('古着', 'ROPA USADA'), ('宝石', 'JOYAS'), ('ビリヤード', 'BILLAR'), ('たこ焼き', 'BOLITAS DE PULPO'), ('出前', 'ENVÍOS A DOMICILIO'), ('ネオン横丁', 'CALLEJÓN NEÓN')]
V = [('居酒屋', 'taberna'), ('ラーメン', 'ramen'), ('未来都市', 'ciudad futura'), ('麻雀', 'mahjong'), ('薬局', 'farmacia'), ('カラオケ', 'karaoke'), ('夜の街', 'calle nocturna'), ('寿司', 'sushi'),
     ('喫茶店', 'cafetería'), ('占い', 'adivinación'), ('質屋', 'empeños'), ('焼き鳥', 'pollo asado'), ('銭湯', 'baños'), ('ホテル', 'hotel'), ('美容室', 'peluquería'), ('歯科', 'dentista'),
     ('赤い夜', 'noche roja'), ('スナック', 'copetín'), ('天ぷら', 'tempura'), ('そば', 'fideos'), ('電脳', 'cibernética'), ('酒場', 'bar'), ('写真館', 'fotos'), ('うどん', 'fideos udón'),
     ('占星術', 'astrología'), ('時計', 'relojes'), ('ゲーム', 'juegos'), ('中華料理', 'comida china'), ('楽器', 'instrumentos'), ('花火', 'fuegos artif.'), ('漫画', 'historietas'), ('東京夜景', 'noche de tokio')]


def style(im, box, i, c):
    """Cuatro clases de cartel: tubo de neon, caja de luz de color, caja blanca y marquesina. Devuelve colores de texto."""
    d = ImageDraw.Draw(im); x0, y0, x1, y1 = box; k = i % 4; rd = 14
    if k == 0:
        d.rounded_rectangle(box, rd, fill=tuple(v // 18 for v in c), outline=c, width=5); return d, tuple(min(255, int(v * .55 + 118)) for v in c), (235, 238, 245), True
    if k == 1:
        d.rounded_rectangle(box, rd, fill=tuple(int(v * .78) for v in c)); d.rounded_rectangle((x0 + 5, y0 + 5, x1 - 5, y1 - 5), rd - 4, outline=(255, 255, 255), width=2)
        dark = sum(c) > 470; return d, (18, 12, 16) if dark else (255, 255, 255), (30, 20, 24) if dark else (255, 240, 225), False
    if k == 2:
        d.rounded_rectangle(box, rd, fill=(226, 224, 214)); d.rectangle((x0, y1 - 6, x1, y1), fill=c); r = tuple(int(v * .72) for v in COL[6 if i % 8 < 4 else 5]); return d, r, (40, 36, 40), False
    d.rectangle(box, fill=(14, 12, 18))
    n = max(int((x1 - x0) / 17), 2); m = max(int((y1 - y0) / 17), 2)          # lamparitas perimetrales
    for a in range(n + 1): [d.ellipse((x0 + (x1 - x0) * a / n - 3, y - 3, x0 + (x1 - x0) * a / n + 3, y + 3), fill=(255, 226, 150)) for y in (y0 + 5, y1 - 5)]
    for a in range(m + 1): [d.ellipse((x - 3, y0 + (y1 - y0) * a / m - 3, x + 3, y0 + (y1 - y0) * a / m + 3), fill=(255, 226, 150)) for x in (x0 + 5, x1 - 5)]
    return d, c, (240, 236, 226), True


def city():
    W = Image.new('RGB', (2048, 2048))
    for i, (a, b) in enumerate(H):
        im = Image.new('RGB', (512, 128)); d, f, g, tube = style(im, (6, 6, 505, 121), i, COL[(i * 5) % 8])
        row(d, (26, 13, 486, 114), a, b, f, g, serif=i % 5 == 1); W.paste(glow(im, 9, 1.1 if tube else .5), ((i % 4) * 512, (i // 4) * 128))
    for i, (a, b) in enumerate(V):
        im = Image.new('RGB', (128, 512)); d, f, g, tube = style(im, (5, 5, 122, 506), i, COL[(i * 3 + 1) % 8])
        column(d, (15, 16, 113, 496), a, b, f, g, serif=i % 5 == 2); W.paste(glow(im, 9, 1.1 if tube else .5), ((i % 16) * 128, 1024 + (i // 16) * 512))
    W.save(O + 'neon_signs.png')


def car(d, x, y, s, body, line):
    P = lambda *q: [(x + a * s, y + b * s) for a, b in q]
    d.polygon(P((-210, 40), (-205, 8), (-160, -18), (-92, -26), (-38, -62), (62, -64), (128, -28), (196, -16), (214, 6), (214, 40)), fill=body)
    d.line(P((-205, 8), (-160, -18), (-92, -26), (-38, -62), (62, -64), (128, -28), (196, -16), (214, 6)), fill=line, width=max(int(5 * s), 2), joint='curve')
    d.polygon(P((-78, -26), (-32, -54), (8, -55), (8, -26)), fill=line); d.polygon(P((20, -26), (20, -55), (58, -56), (104, -28)), fill=line)
    for w in (-132, 132):
        for r, c in ((40, (4, 4, 8)), (31, line), (25, (4, 4, 8)), (9, line)): d.ellipse([x + (w - r) * s, y + (40 - r) * s, x + (w + r) * s, y + (40 + r) * s], fill=c)


AD = [('未来へ', 'NEXO — conectá tu mente'), ('夜を走れ', 'AURORA — manejá la noche'), ('電光石火', 'VOLTA E — 0 emisiones, 340 kW'), ('宇宙珈琲', 'CAFÉ ÓRBITA — café de altura'),
      ('今夜開演', 'CLUB PRISMA — esta noche'), ('赤い夜', 'AKAI YORU — corré hoy'), ('黒ラーメン', 'RAMEN KURO — abierto 24 h'), ('子午線銀行', 'BANCO MERIDIANO — tu banco, tu ritmo')]


def ads():
    A = Image.new('RGB', (2048, 1024)); yy, xx = np.mgrid[0:512, 0:512] / 512.0
    pal = [((40, 6, 90), (0, 200, 255)), ((255, 90, 40), (60, 8, 80)), ((4, 40, 70), (40, 255, 190)), ((20, 10, 60), (255, 150, 60)), ((120, 0, 110), (255, 60, 170)), ((150, 10, 10), (255, 70, 30)), ((20, 8, 8), (255, 170, 40)), ((6, 20, 90), (90, 130, 255))]
    for i, (a, b) in enumerate(AD):
        c1, c2 = [np.array(c) / 255 for c in pal[i]]; t = np.clip([np.hypot(xx - .5, yy - .4) * 1.5, yy * 1.2, (xx + yy) / 2, np.hypot(xx - .7, yy - .25) * 1.2, np.abs(np.sin(xx * 9 + yy * 5)), np.abs(np.sin((xx - yy) * 7)), yy, (1 - xx + yy) / 2][i], 0, 1)[..., None]
        im = Image.fromarray((np.clip(c1 * (1 - t) + c2 * t * .62, 0, 1) * 255).astype(np.uint8)); d = ImageDraw.Draw(im); hi = tuple(int(v * 255) for v in c2); wt = (250, 248, 244)
        if i == 0:
            for r in range(30, 190, 20): d.arc([256 - r, 176 - r, 256 + r, 176 + r], r * 3, r * 3 + 250, fill=hi, width=5)
            d.ellipse([226, 146, 286, 206], fill=wt)
        if i in (1, 2, 5):
            if i == 1:
                d.ellipse([146, 40, 366, 260], fill=(255, 210, 90)); [d.rectangle([140, 150 + k * 24, 372, 154 + k * 24 + k * 2], fill=(150, 40, 60)) for k in range(5)]
            if i == 2: d.polygon([(290, 30), (190, 170), (250, 170), (216, 290), (340, 130), (272, 130)], fill=hi)
            if i == 5: [d.line([(0, 90 + k * 42), (512, 60 + k * 42)], fill=(255, 120, 70), width=3 + k) for k in range(5)]
            car(d, 256, 236, 1.0, (10, 10, 18), wt if i != 2 else hi)
        if i in (3, 6):
            d.polygon([(150, 150), (362, 150), (322, 286), (190, 286)], fill=wt); d.polygon([(158, 176), (354, 176), (348, 198), (164, 198)], fill=(200, 30, 30) if i == 6 else hi)
            if i == 3: d.arc([330, 160, 408, 248], -90, 110, fill=wt, width=16)
            else: d.line([(210, 150), (330, 40)], fill=(190, 120, 60), width=9); d.line([(236, 150), (352, 50)], fill=(190, 120, 60), width=9)
            [d.line([(210 + k * 46 + 11 * math.sin(y / 11), y) for y in range(56, 140, 4)], fill=(255, 235, 220), width=5) for k in range(3)] if i == 3 else None
        if i == 4: [d.polygon([(256, 160), (256 + 400 * math.cos(q), 160 + 400 * math.sin(q)), (256 + 400 * math.cos(q + .11), 160 + 400 * math.sin(q + .11))], fill=(255, 150, 220)) for q in np.arange(0, 6.28, .45)]; d.ellipse([176, 80, 336, 240], fill=(250, 240, 250)); [d.line([(176 + k * 20, 84), (176 + k * 20, 236)], fill=(150, 60, 150), width=2) for k in range(9)]; [d.line([(180, 80 + k * 20), (332, 80 + k * 20)], fill=(150, 60, 150), width=2) for k in range(9)]
        if i == 7: [d.rectangle([116 + k * 60, 290 - h, 158 + k * 60, 290], fill=wt if k == 4 else hi) for k, h in enumerate((60, 104, 88, 160, 226))]; d.line([(120, 190), (200, 140), (260, 158), (330, 90), (392, 46)], fill=(255, 210, 80), width=8)
        sh = Image.new('L', (512, 512)); ImageDraw.Draw(sh).rectangle([0, 318, 512, 512], fill=150); im.paste((6, 4, 14), (0, 0), sh.filter(ImageFilter.GaussianBlur(26))); d = ImageDraw.Draw(im)
        s = fit(jp, a, 452, 124, serif=i in (3, 7)); d.text((256, 388), a, font=jp(s, i in (3, 7)), fill=wt, anchor='mm'); d.text((256, 474), b, font=es(fit(es, b, 456, 38)), fill=(255, 236, 214), anchor='mm')
        A.paste(glow(im, 12, .45), ((i % 4) * 512, (i // 4) * 512))
    A.save(O + 'ads.png')


def track_signs():
    """Carteles de los circuitos urbanos: 8 verticales arriba y 8 horizontales abajo."""
    n = 2048; im = Image.new('RGB', (n, n)); pal = [(255, 60, 90), (60, 220, 255), (255, 190, 60), (120, 255, 170), (255, 90, 220), (255, 255, 245), (90, 130, 255), (255, 120, 40)]
    A = [('夜の街', 'calle nocturna'), ('高速', 'autopista'), ('居酒屋', 'taberna'), ('未来都市', 'ciudad futura'), ('ラーメン', 'ramen'), ('薬局', 'farmacia'), ('純喫茶', 'cafetería'), ('カラオケ', 'karaoke')]
    B = [('ネオン横丁', 'callejón neón'), ('東京夜景', 'noche de Tokio'), ('寿司', 'sushi'), ('電気街', 'barrio de la electrónica'), ('営業中', 'abierto'), ('ゲーム', 'videojuegos'), ('首都高速', 'autopista metropolitana'), ('赤い夜', 'noche roja')]
    for i in range(16):
        up = i < 8; j = i % 8; c = pal[j] if up else pal[(j * 3 + 1) % 8]; solid = j in ((2, 5) if up else (1, 4, 6))
        w, h = (256, 1024) if up else (1024, 256); t = Image.new('RGB', (w, h)); d = ImageDraw.Draw(t); b = (12, 12, w - 12, h - 12)
        d.rounded_rectangle(b, 18, fill=tuple(int(v * (.82 if solid else .06)) for v in c), outline=c, width=9); f = (20, 14, 12) if solid else tuple(min(255, int(v * .5 + 140)) for v in c)
        (column if up else row)(d, (34, 34, w - 34, h - 34) if up else (44, 24, w - 44, h - 24), *(A if up else B)[j], f, f)
        im.paste(glow(t, 14, .35 if solid else .9), (j * 256, 0) if up else ((j % 2) * 1024, 1024 + (j // 2) * 256))
    im.save(O + 'signs.png')


def boards():
    """Publicidad y señales de pista. Solo cambian las seis filas de marcas: flechas, cuadros y distancias quedan como estaban."""
    im = Image.open(O + 'boards.png').convert('RGB'); d = ImageDraw.Draw(im)
    it = [('赤い夜', 'AKAI YORU', (196, 34, 18), (250, 246, 240)), ('アンデス石油', 'PETRÓLEOS ANDES', (18, 40, 74), (255, 196, 40)), ('黒タイヤ', 'NEUMÁTICOS KURO', (16, 16, 18), (240, 240, 240)), ('大草原レーシング', 'EQUIPO PAMPA', (236, 236, 230), (20, 60, 120)),
          ('電圧', 'VOLTIO', (246, 206, 20), (20, 20, 20)), ('北ブレーキ', 'FRENOS NORTE', (240, 240, 240), (190, 24, 20)), ('太陽燃料', 'COMBUSTIBLES SOL', (232, 98, 18), (255, 255, 255)), ('軸', 'EJE', (22, 88, 70), (240, 240, 230)),
          ('赤い夜', 'AKAI YORU', (240, 240, 236), (196, 34, 18)), ('青い海', 'MAR AZUL', (14, 92, 140), (255, 255, 255)), ('国道九号', 'RUTA 9', (30, 30, 34), (255, 120, 30)), ('コンドル', 'CÓNDOR', (120, 20, 34), (240, 224, 200))]
    for i, (a, b, bg, fg) in enumerate(it):
        x, y = (i % 2) * 512, (i // 2) * 128; d.rectangle([x, y, x + 511, y + 127], fill=bg)
        row(d, (x + 20, y + 4, x + 492, y + 116), a, b, fg, fg); d.rectangle([x, y + 118, x + 511, y + 127], fill=fg)
    im.save(O + 'boards.png')


def font():
    """Recorta Noto Sans CJK JP a los caracteres japoneses que aparecen en cualquier texto del juego."""
    import glob, re
    t = set(''.join(json.load(open(R + '/data/life/signs.json')).values()) + 'バス停ー')
    for g in ('src/**/*.gd', 'data/**/*.json', 'assets/**/plano.json', 'assets/lugares/**/*.json', 'scenes/*.tscn'):
        for p in glob.glob(R + '/' + g, recursive=True):
            t |= set(re.findall(r'[\u3000-\u30ff\u4e00-\u9fff\uff00-\uffef々]', open(p, encoding='utf8').read()))
    t = ''.join(sorted(t))
    subprocess.run(['pyftsubset', N + 'NotoSansCJK-Bold.ttc', '--font-number=0', '--text=' + t + EXTRA, '--output-file=' + R + '/assets/fonts/noto-sans-jp-rotulos.otf', '--no-hinting', '--desubroutinize'], check=True)


if __name__ == '__main__':
    city(); ads(); track_signs(); boards(); font()
