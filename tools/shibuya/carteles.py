"""Atlas de carteles de cada barrio (4096 x 4096): marquesina de cada local, genericos, columnas verticales y afiches con personajes propios.
Japones grande y la traduccion chica al español. Marcas y personajes inventados. Uso: python3 carteles.py <salida>"""
import json, math, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, R + '/tools'); sys.path.insert(0, R + '/tools/shibuya')
import gen_signs as G, afiches
from zona import catalogo
OUT = sys.argv[1]
rng = np.random.default_rng(3)
im = Image.new('RGB', (4096, 4096), (14, 14, 18)); rgb = lambda s: tuple(int(s[i:i + 2], 16) for i in (0, 2, 4))
lum = lambda c: c[0] * .3 + c[1] * .59 + c[2] * .11
mix = lambda a, b, k: tuple(int(x + (y - x) * k) for x, y in zip(a, b))
INK, CREAM, WHITE = (28, 20, 18), (246, 236, 212), (250, 250, 248)
torres = json.load(open(OUT + '/torres.json')) if os.path.exists(OUT + '/torres.json') else []


def wood(d, x, y, w, h, base=(92, 58, 34)):
    d.rectangle((x, y, x + w - 1, y + h - 1), fill=base)
    for k in range(9): yy = y + int(rng.random() * h); d.line((x, yy, x + w, yy + int(rng.integers(-2, 3))), fill=mix(base, (30, 18, 10), .25 + .2 * rng.random()), width=1)


def cell(X, Y, a, b, c, look):
    """Cartel horizontal de 512 x 80."""
    q = Image.new('RGB', (512, 80)); draw(q, a, b, c, look); im.paste(q, (X, Y))


def draw(im, a, b, c, look):
    x = y = 0; d = ImageDraw.Draw(im); w, h = 512, 80; bx = (x + 14, y + 3, x + w - 14, y + h - 2); bg, fg, fg2, serif = c, WHITE if lum(c) < 165 else INK, WHITE if lum(c) < 165 else INK, False
    if look == 'madera': wood(d, x, y, w, h); fg, fg2, serif = CREAM, (255, 206, 120), True
    elif look == 'papel': d.rectangle((x, y, x + w - 1, y + h - 1), fill=CREAM); d.rectangle((x, y, x + w - 1, y + 4), fill=c); d.rectangle((x, y + h - 5, x + w - 1, y + h - 1), fill=c); fg, fg2, serif = INK, mix(c, INK, .3), True
    elif look == 'negro': d.rectangle((x, y, x + w - 1, y + h - 1), fill=(16, 15, 18)); d.rectangle((x + 3, y + 3, x + w - 4, y + h - 4), outline=c, width=2); fg, fg2, serif = mix(c, WHITE, .55), c, True
    elif look == 'blanco': d.rectangle((x, y, x + w - 1, y + h - 1), fill=(244, 245, 246)); fg, fg2 = mix(c, INK, .15 if lum(c) < 170 else .75), (70, 72, 80)
    elif look == 'pop':
        d.rectangle((x, y, x + w - 1, y + h - 1), fill=c)
        for k in range(26): r = int(rng.integers(3, 9)); px, py = x + int(rng.integers(0, w)), y + int(rng.integers(0, h)); d.ellipse((max(x, px - r), max(y, py - r), min(x + w - 1, px + r), min(y + h - 1, py + r)), fill=mix(c, WHITE, .35))
        d.rounded_rectangle((x + 58, y + 5, x + w - 58, y + h - 6), 26, fill=WHITE); fg, fg2 = mix(c, INK, .12 if lum(c) < 150 else .5), (90, 60, 90); bx = (x + 74, y + 5, x + w - 74, y + h - 5)
    elif look == 'rayas': return stripes(d, x, y, a, b, c)
    elif look == 'neon': d.rectangle((x, y, x + w - 1, y + h - 1), fill=(10, 8, 20)); fg, fg2 = mix(c, WHITE, .45), c
    elif look == 'chillon':
        d.rectangle((x, y, x + w - 1, y + h - 1), fill=c)
        for k in range(18): d.polygon([(x + 256, y + 40)] + [(x + 256 + 420 * math.cos(t), y + 40 + 420 * math.sin(t)) for t in (k * math.pi / 9, k * math.pi / 9 + .17)], fill=mix(c, (255, 40, 20), .28))
        fg, fg2 = (215, 16, 24), INK
    else: d.rectangle((x, y, x + w - 1, y + h - 1), fill=c)
    G.row(d, bx, a, b, fg, fg2, serif, .71)
    if look in ('neon', 'negro'):
        p = im.crop((x, y, x + w, y + h)); im.paste(G.glow(p, 5, 1.2), (x, y))


def stripes(d, x, y, a, b, c, fr=None):
    d.rectangle((x, y, x + 511, y + 79), fill=WHITE); fr = fr or [c, WHITE, mix(c, INK, .3)]
    for i, q in enumerate(fr): d.rectangle((x, y + i * 9, x + 511, y + i * 9 + 8), fill=q)
    d.rectangle((x, y + 74, x + 511, y + 79), fill=fr[-1]); G.row(d, (x + 14, y + 27, x + 498, y + 74), a, b, mix(fr[0], INK, .25), (60, 60, 70), False, .7)


LOOK = dict(cabinas='papel', chuka='', barra='madera', llamas='negro', tsukemen='', rojo='', blanco='blanco', montana='chillon', luna='negro', cinta='', gyukatsu='madera', gyudon='', soba='madera', udon='papel', takoyaki='chillon', curry='', tempura='madera', okonomi='pop',
            yakiniku='negro', nabe='madera', hamburguesa='', karaage='chillon', omurice='pop', unagi='madera', familiar='', izakaya='negro', yokocho='madera', taberna='madera', whisky='negro', discobar='neon', club='neon', livehouse='neon', cruce='', kissa='madera', kawaii='pop', maid='pop',
            gatos='pop', matcha='papel', perlas='pop', crepes='pop', taiyaki='papel', donas='pop', helados='pop', panaderia='madera', wagashi='papel', dulces='pop', tete='madera', gal='', basico='', urbano='blanco', vintage='madera', kimono='papel', zapatillas='', cosplay='pop', lentes='blanco', joyas='negro',
            farmacia='chillon', cosmetica='pop', salon='blanco', manga='', mandala='', figuras='', shonen='chillon', robots='', monstruos='pop', consolas='', retro='chillon', cartas='neon', idols='pop', juguetes='', gacha='pop', garras='', ritmo='neon', vr='neon', purikura='pop', karaoke='', pachinko='chillon',
            mangacafe='', torre='chillon', usados='', instrumentos='negro', libros='blanco', cine='negro', donki='chillon', cienyen='pop', zakka='chillon', manos='', konbini='rayas', camara='', fruta='blanco', nordico='', depachika='negro', mascotas='pop', flores='blanco', sake='madera', capsula='blanco', ryokan='madera',
            sento='papel', gimnasio='', inmobiliaria='', banco='', koban='blanco', juku='', mall='', componentes='chillon', gamer='neon', kebab='chillon', trenes='', recuerdos='madera', dagashi='pop')
rows = [(v['jp'], v['nombre'].upper(), rgb(v['color']), LOOK.get(v['tema'], ''), v.get('franjas')) for v in catalogo.V]
rows += [(j, e.upper(), (24, 22, 26), 'negro', None) for e, j in torres]
assert len(rows) <= 144
for i, (a, b, c, l, fr) in enumerate(rows):
    x, y = (i % 4) * 512, (i // 4) * 80
    if fr: stripes(ImageDraw.Draw(im), x, y, a, b, c, [rgb(q) for q in fr])
    else: cell(x, y, a, b, (228, 168, 84) if l == 'negro' and i >= len(catalogo.V) else c, l)
GEN = [('居酒屋', 'TABERNA'), ('歯科クリニック', 'DENTISTA'), ('ネイルサロン', 'SALÓN DE UÑAS'), ('整体院', 'QUIROPRAXIA'), ('学習塾', 'ACADEMIA'), ('写真館', 'ESTUDIO DE FOTOS'), ('英会話', 'CLASES DE INGLÉS'), ('古本', 'LIBROS USADOS'), ('時計修理', 'RELOJERÍA'), ('中華料理', 'COMIDA CHINA'), ('焼鳥', 'BROCHETAS'), ('定食屋', 'MENÚ DEL DÍA'),
       ('コインランドリー', 'LAVANDERÍA'), ('貸会議室', 'SALAS DE REUNIÓN'), ('ダンススタジオ', 'ESCUELA DE BAILE'), ('印刷所', 'IMPRENTA'), ('鍼灸院', 'ACUPUNTURA'), ('法律事務所', 'ESTUDIO JURÍDICO'), ('脱毛サロン', 'ESTÉTICA'), ('旅行代理店', 'AGENCIA DE VIAJES'), ('携帯修理', 'ARREGLO DE CELULARES'), ('革製品', 'ARTÍCULOS DE CUERO'), ('雀荘', 'SALÓN DE MAHJONG'), ('韓国料理', 'COMIDA COREANA'),
       ('インドカレー', 'CURRY INDIO'), ('ピザ窯', 'PIZZERÍA'), ('買取専門', 'COMPRA DE USADOS'), ('占いの館', 'TAROT'), ('ヨガ教室', 'YOGA'), ('合鍵', 'CERRAJERÍA'), ('帽子屋', 'SOMBRERERÍA'), ('珈琲豆', 'CAFÉ EN GRANO'), ('画廊', 'GALERÍA'), ('弁当', 'VIANDAS'), ('眼科', 'OFTALMÓLOGO'), ('音楽教室', 'ESCUELA DE MÚSICA'), ('立飲み', 'BAR DE PARADO'), ('洋服直し', 'ARREGLO DE ROPA'), ('花火店', 'PIROTECNIA'), ('自転車', 'BICICLETERÍA'),
       ('ジム', 'GIMNASIO'), ('パスタ', 'PASTAS'), ('焼肉', 'PARRILLA'), ('串カツ', 'FRITURAS'), ('文房具', 'LIBRERÍA'), ('豆腐店', 'TOFU'), ('茶葉', 'TÉ EN HEBRAS'), ('駐車場', 'ESTACIONAMIENTO')]
GEN = [*getattr(catalogo, 'GEN', []), *GEN][:48]
BASEC = [(196, 32, 40), (24, 78, 168), (28, 120, 70), (236, 178, 30), (232, 96, 28), (120, 60, 160), (30, 140, 160), (210, 60, 120), (40, 40, 46), (244, 245, 246)]
gc, vc = [], []
for i, (a, b) in enumerate(GEN):
    k = 144 + i; c = BASEC[int(rng.integers(10))]; l = ['', '', '', 'blanco', 'neon', 'madera', 'papel', 'negro'][int(rng.integers(8))]
    cell((k % 4) * 512, (k // 4) * 80, a, b, c if lum(c) < 235 else (60, 90, 160), l)
VT = [('居酒屋', 'taberna'), ('カラオケ', 'karaoke'), ('ラーメン', 'ramen'), ('歯科', 'dentista'), ('焼肉', 'parrilla'), ('まんが喫茶', 'café de manga'), ('ネイル', 'uñas'), ('美容室', 'peluquería'), ('寿司', 'sushi'), ('薬局', 'farmacia'), ('マッサージ', 'masajes'), ('英会話', 'inglés'), ('ゲーム', 'juegos'), ('古着', 'ropa usada'), ('占い', 'tarot'), ('ダーツ', 'dardos'), ('ビリヤード', 'billar'), ('麻雀', 'mahjong'), ('珈琲', 'café'), ('予備校', 'academia'), ('皮膚科', 'dermatólogo'),
      ('不動産', 'inmobiliaria'), ('レコード', 'discos'), ('中古カメラ', 'cámaras'), ('ホテル', 'hotel'), ('サウナ', 'sauna'), ('焼鳥', 'brochetas'), ('しゃぶしゃぶ', 'shabu shabu'), ('質屋', 'empeños'), ('眼鏡', 'anteojos'), ('整骨院', 'huesos'), ('ヨガ', 'yoga'), ('ボウリング', 'bowling'), ('串揚げ', 'frituras'), ('旅行', 'viajes'), ('携帯', 'celulares')]
VT = [*getattr(catalogo, 'VT', []), *VT]
for i in range(105):
    a, b = VT[i % len(VT)]; x, y = 2048 + (i % 21) * 96, (i // 21) * 480; d = ImageDraw.Draw(im)
    c = BASEC[(i * 7 + i // 10) % 10]; r = rng.random()
    if r < .55: bg, fg = c, WHITE if lum(c) < 165 else INK
    elif r < .8: bg, fg = WHITE, c if lum(c) < 200 else (200, 30, 40)
    else: bg, fg = (12, 10, 20), mix(c, WHITE, .4) if lum(c) > 62 else (255, 214, 120)
    d.rectangle((x, y, x + 95, y + 479), fill=bg); 
    if rng.random() < .4: d.rectangle((x + 3, y + 3, x + 92, y + 476), outline=fg, width=2)
    f = int(rng.integers(1, 9)); fl = '%d階' % f if r < .7 else ''
    if fl: d.rectangle((x + 8, y + 8, x + 87, y + 50), fill=fg); d.text((x + 48, y + 29), fl, font=G.jp(32), fill=bg, anchor='mm')
    G.column(d, (x + 9, y + (56 if fl else 12), x + 87, y + 468), a, b, fg, fg); vc.append(bg if lum(bg) > 60 else fg)
for i in range(12): im.paste(afiches.poster(i).resize((512, 480), Image.LANCZOS), (2048 + (i % 4) * 512, 2400 + (i // 4) * 480))
ImageDraw.Draw(im).rectangle((3960, 3960, 4095, 4095), fill=(34, 34, 38))
for i in range(48):
    k = 144 + i; gc.append(tuple(np.asarray(im.crop(((k % 4) * 512, (k // 4) * 80, (k % 4) * 512 + 512, (k // 4) * 80 + 80))).reshape(-1, 3).astype(float).mean(0)))
lin = lambda c: [round((v / 255) ** 2.2 * .9 + .06, 3) for v in c]
json.dump(dict(v=[lin(c) for c in vc], g=[lin(c) for c in gc]), open(OUT + '/carteles.json', 'w'))
im.save(OUT + '/carteles.png', optimize=True); print('carteles.png', os.path.getsize(OUT + '/carteles.png') // 1024, 'KB', len(rows))
