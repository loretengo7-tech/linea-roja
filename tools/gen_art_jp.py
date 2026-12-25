#!/usr/bin/env python3
"""Atlas de arte japones y de animé para la decoracion (assets/textures/art_jp.webp, 2048 x 2048). Titulos y marcas inventados; las ilustraciones de posters y tapas son cuadros de anime de licencia libre (LICENCIAS.md).
`RECT` lo usa tools/models/furniture_japan.py para ubicar cada dibujo. Uso: python3 tools/gen_art_jp.py"""
import math, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); N = 2048
RECT = {}
for i in range(8): RECT['p%d' % i] = (i * 256, 0, 256, 384); RECT['q%d' % i] = (i * 256, 384, 256, 256); RECT['noren%d' % i] = (i * 256, 1216, 256, 128); RECT['kake%d' % i] = (i * 128, 1472, 128, 512)
for i in range(4): RECT['menu%d' % i] = (i * 512, 640, 512, 256); RECT['pan%d' % i] = (i * 512, 1344, 512, 128)
for i in range(16): RECT['manga%d' % i] = (i * 128, 896, 128, 192); RECT['box%d' % i] = (i * 128, 1088, 128, 128)
for i in range(32): RECT['snack%d' % i] = (i * 64, 1984, 64, 64)
RECT['fuji'] = (1024, 1472, 1024, 512)


def main():
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)) + '/shibuya')
    import gen_signs as G, afiches as A, anime as V
    INK, WH = A.INK, A.WHITE; mix = A.mix; out = Image.new('RGB', (N, N), (120, 110, 100))
    def put(k, im): x, y, w, h = RECT[k]; out.paste(im.convert('RGB').resize((w, h), Image.LANCZOS), (x, y))
    def cv(w, h, a, b=None): t = np.linspace(0, 1, h)[:, None, None]; return Image.fromarray((np.array(a) * (1 - t) + np.array(b or a) * t).repeat(w, 1).astype('u1'))
    PO = [A.poster(i) for i in range(12)]; T0 = A.title
    def angosto(im, *a, **k):      # el mismo titulo, pero compuesto para el recorte vertical
        c = im.crop((192, 0, 832, 960)); A.W = 640; T0(c, *a, **k); A.W = 1024; im.paste(c, (192, 0))
    A.title = angosto; PV = [A.poster(i) for i in range(12)]; A.title = T0
    # posters: cuadros de anime de licencia libre (tools/shibuya/anime.py); la mitad lleva su banda de estreno
    def banda(im, s, c, n): d = ImageDraw.Draw(im); w, h = im.size; d.rectangle((0, h - n, w, h), fill=c); d.text((w / 2, h - n / 2), s, font=G.jp(int(n * .62)), fill=WH, anchor='mm'); return im
    BAN = ('放送中', '大ヒット上映中', '新刊発売中', '全国ツアー'); BC = ((214, 34, 52), (30, 60, 170), (120, 50, 160), (20, 130, 110))
    for k, i in enumerate((0, 1, 8, 13, 5, 7, 11, 14)):
        im = V.foto(i, 640 / 960).resize((640, 960), Image.LANCZOS); put('p%d' % k, banda(im, BAN[k // 2], BC[k // 2], 130) if k % 2 else im)
    for k, i in enumerate((3, None, None, 12)): put('q%d' % k, V.foto(i, 1.) if i is not None else PO[(2, 5, 8, 10)[k]].crop((32, 0, 992, 960)))
    # fotos de comida
    im = cv(960, 960, (60, 34, 24), (30, 16, 12)); d = ImageDraw.Draw(im); A.ramen(d, 480, 500, 380); put('q4', im)
    im = cv(960, 960, (30, 60, 62), (14, 34, 40)); d = ImageDraw.Draw(im); d.rounded_rectangle((90, 560, 870, 700), 20, fill=(150, 98, 58), outline=INK, width=8)
    for k, c in enumerate(((250, 130, 90), (250, 214, 90), (230, 60, 60), (250, 200, 180))): x = 130 + k * 180; d.rounded_rectangle((x, 470, x + 150, 570), 40, fill=WH, outline=INK, width=6); d.rounded_rectangle((x - 8, 420, x + 158, 510), 36, fill=c, outline=INK, width=6); [d.line((x + 20 + q * 40, 432, x + 40 + q * 40, 500), fill=mix(c, WH, .6), width=8) for q in range(3)]
    put('q5', im)
    im = cv(960, 960, (240, 180, 60), (200, 110, 30)); d = ImageDraw.Draw(im); d.ellipse((120, 330, 840, 760), fill=WH, outline=INK, width=10); d.ellipse((170, 370, 790, 700), fill=(120, 66, 30)); d.pieslice((170, 370, 790, 700), 120, 300, fill=(252, 250, 244))
    for k in range(6): d.rounded_rectangle((470 + k * 46, 450 + (k % 2) * 20, 506 + k * 46, 610), 14, fill=(214, 140, 60), outline=(120, 70, 30), width=4)
    put('q6', im)
    im = cv(960, 960, (255, 190, 214), (255, 230, 236)); d = ImageDraw.Draw(im); d.polygon([(330, 420), (630, 420), (540, 820), (420, 820)], fill=(250, 240, 246), outline=INK, width=8); d.rectangle((360, 520, 600, 560), fill=(240, 90, 120)); d.rectangle((390, 640, 570, 690), fill=(150, 90, 60))
    for x, y, c in ((400, 380, (255, 170, 190)), (560, 380, (250, 240, 210)), (480, 300, (170, 110, 80))): d.ellipse((x - 100, y - 100, x + 100, y + 100), fill=c, outline=INK, width=7)
    d.ellipse((450, 160, 530, 240), fill=(220, 40, 60), outline=INK, width=6); put('q7', im)
    # cartas
    im = cv(1024, 512, (250, 238, 208)); d = ImageDraw.Draw(im); d.rectangle((0, 0, 1024, 96), fill=(178, 30, 28)); d.text((512, 48), 'らーめん お品書き', font=G.jp(62, True), fill=WH, anchor='mm')
    for k, (a, b, p) in enumerate((('醤油らーめん', 'RAMEN DE SOJA', 880), ('味噌らーめん', 'RAMEN DE MISO', 950), ('豚骨らーめん', 'RAMEN DE CERDO', 980), ('激辛らーめん', 'RAMEN PICANTE', 1050), ('焼き餃子', 'GYOZAS', 450), ('半チャーハン', 'ARROZ SALTEADO', 400), ('味玉 のせ', 'CON HUEVO', 130), ('替え玉', 'MÁS FIDEOS', 150))):
        x, y = 40 + k // 4 * 500, 112 + k % 4 * 98; d.text((x, y), a, font=G.jp(46), fill=INK); d.text((x, y + 56), b, font=G.es(28), fill=(150, 60, 40)); d.text((x + 450, y + 34), '¥%d' % p, font=G.es(48), fill=(178, 30, 28), anchor='rm')
    put('menu0', im)
    im = cv(1024, 512, (74, 48, 32), (52, 32, 22)); d = ImageDraw.Draw(im)
    for k, (a, p) in enumerate((('焼き鳥', '二五〇'), ('枝豆', '三〇〇'), ('刺身', '九八〇'), ('唐揚げ', '五八〇'), ('冷奴', '二八〇'), ('おでん', '四五〇'), ('生ビール', '四九〇'), ('日本酒', '六〇〇'), ('梅酒', '四二〇'), ('お茶漬', '三八〇'))): x = 24 + k * 100; d.rectangle((x, 26, x + 82, 480), fill=(236, 206, 150), outline=INK, width=4); d.text((x + 41, 50), a, font=G.jp(60, True), fill=INK, anchor='mt', direction='ttb'); d.text((x + 41, 468), p, font=G.jp(30, True), fill=(180, 40, 30), anchor='mb', direction='ttb')
    put('menu1', im)
    im = cv(1024, 512, (38, 46, 42)); d = ImageDraw.Draw(im); d.rectangle((6, 6, 1017, 505), outline=(150, 110, 70), width=14); d.text((512, 66), '本日のおすすめ', font=G.jp(54), fill=(250, 226, 150), anchor='mm')
    for k, (a, b, p) in enumerate((('カフェラテ', 'café con leche', 480), ('抹茶ラテ', 'latte de matcha', 550), ('いちごパフェ', 'copa de frutillas', 780), ('ホットケーキ', 'panqueques', 690), ('オムライス', 'omelette con arroz', 890))): y = 116 + k * 76; d.text((60, y), a, font=G.jp(44), fill=WH); d.text((420, y + 14), b, font=G.es(36), fill=(190, 210, 200)); d.text((960, y + 26), '¥%d' % p, font=G.es(46), fill=(255, 190, 120), anchor='rm')
    put('menu2', im)
    im = cv(1024, 512, (255, 196, 40), (250, 150, 20)); d = ImageDraw.Draw(im); d.rectangle((0, 0, 1024, 90), fill=(200, 24, 30)); d.text((512, 45), 'セットメニュー  COMBOS', font=G.jp(52), fill=WH, anchor='mm')
    for k in range(4):
        x = 24 + k * 250; d.rounded_rectangle((x, 112, x + 226, 490), 20, fill=WH); y = 250; d.ellipse((x + 34, y - 60, x + 154, y + 20), fill=(214, 140, 60)); d.rectangle((x + 30, y - 14, x + 158, y + 8), fill=(90, 160, 60)); d.rectangle((x + 34, y + 8, x + 154, y + 34), fill=(110, 56, 34)); d.rounded_rectangle((x + 34, y + 30, x + 154, y + 62), 12, fill=(214, 140, 60)); d.polygon([(x + 164, y - 30), (x + 206, y - 30), (x + 200, y + 60), (x + 170, y + 60)], fill=(200, 30, 40)); d.text((x + 113, 372), 'ＡＢＣＤ'[k] + 'セット', font=G.jp(40), fill=INK, anchor='mm'); d.text((x + 113, 440), '¥%d' % (590 + k * 100), font=G.es(56), fill=(200, 24, 30), anchor='mm')
    put('menu3', im)
    # tapas de manga y cajas de juegos: personajes propios
    H = [(60, 50, 60), (240, 200, 90), (230, 60, 50), (110, 200, 220), (190, 120, 80), (240, 240, 246), (150, 90, 190), (240, 130, 170)]; ST = ['corto', 'puas', 'largo', 'colitas']; EX = ['', 'auris', 'mono', 'campera', 'orejas', 'vincha', 'monyo', 'delantal', 'casco']; r = np.random.default_rng(5)
    T = ['夜風', '星街', '鉄拳部', '雪の庭', '電脳記', '月狼', '海の音', '拳骨丸', '花札姫', '空賊王', '黒猫便', '剣と飴', '恋文', '零号機', '竜の弟子', '百鬼堂']
    for i in range(16):
        im = V.foto(i + 3, 640 / 960).resize((640, 960), Image.LANCZOS)      # tapa con un cuadro de anime de verdad
        d = ImageDraw.Draw(im); t = T[i]; f = G.jp(int(600 / max(len(t), 3.2)), i % 3 == 0); d.text((320, 110), t, font=f, fill=WH if i % 2 else (255, 236, 90), anchor='mm', stroke_width=12, stroke_fill=INK); d.ellipse((490, 800, 620, 930), fill=WH, outline=INK, width=8); d.text((555, 865), str(i % 9 + 1), font=G.es(100), fill=INK, anchor='mm'); put('manga%d' % i, im)
        b = im.crop((0, 160, 640, 800)).copy(); d = ImageDraw.Draw(b); d.rectangle((0, 0, 640, 90), fill=(200, 30, 40) if i % 3 == 0 else (30, 60, 170) if i % 3 == 1 else (30, 30, 36)); d.text((24, 45), ('ゲーム', 'フィギュア', 'プラモ')[i % 3], font=G.jp(60), fill=WH, anchor='lm'); d.rectangle((0, 540, 640, 640), fill=WH); d.text((320, 590), T[(i + 5) % 16], font=G.jp(78), fill=INK, anchor='mm'); put('box%d' % i, b)
    # noren
    for i, (t, c, k) in enumerate((('らーめん', (184, 28, 28), 0), ('すし', (24, 46, 100), 1), ('居酒屋', (36, 30, 30), 0), ('ゆ', (36, 74, 140), 2), ('そば', (240, 232, 214), 0), ('抹茶', (70, 104, 54), 1), ('餃子', (226, 150, 30), 0), ('酒', (90, 40, 90), 2))):
        im = cv(1024, 512, c, mix(c, INK, .18)); d = ImageDraw.Draw(im); w = 1024 / max(len(t), 3); fg = INK if sum(c) > 560 else WH
        if k == 1: [d.arc((x * 128 - 80, 380 + (x % 2) * 30, x * 128 + 100, 580), 180, 360, fill=mix(c, WH, .5), width=12) for x in range(9)]
        if k == 2: d.ellipse((312, 56, 712, 456), outline=fg, width=20)
        for q, ch in enumerate(t): d.text((1024 * (q + .5) / len(t), 256), ch, font=G.jp(min(int(w * .86), 330), True), fill=fg, anchor='mm')
        put('noren%d' % i, im)
    # paneles largos
    im = cv(2048, 512, (214, 178, 92), (190, 148, 66)); d = ImageDraw.Draw(im); [d.rectangle((x, y, x + 252, y + 252), outline=(176, 134, 58), width=4) for x in range(0, 2048, 256) for y in (0, 256)]
    d.line([(0, 420), (300, 330), (620, 360), (900, 230), (1240, 260), (1500, 150)], fill=(74, 48, 34), width=36); [d.line([(x, y), (x + 120, y - 130)], fill=(74, 48, 34), width=18) for x, y in ((260, 340), (640, 350), (920, 235), (1260, 250))]
    for x, y, s in ((180, 240, 150), (420, 180, 170), (720, 210, 160), (1000, 110, 180), (1340, 130, 170), (1560, 90, 130), (60, 340, 110)): [d.ellipse((x + dx * s - s, y + dy * s - s * .36, x + dx * s + s, y + dy * s + s * .36), fill=mix((36, 78, 52), WH, q * .08)) for q, (dx, dy) in enumerate(((-.5, .3), (.5, .25), (0, 0)))]
    put('pan0', im)
    im = cv(2048, 512, (236, 226, 200), (222, 206, 172)); d = ImageDraw.Draw(im)
    for y in range(5):
        for x in range(-1, 18):
            cx, cy = x * 128 + (y % 2) * 64, 200 + y * 74
            for q, c in enumerate(((34, 74, 130), (236, 240, 240), (60, 120, 170), (236, 240, 240), (34, 74, 130))): s = 74 - q * 15; d.ellipse((cx - s, cy - s, cx + s, cy + s), fill=c)
    put('pan1', im)
    im = cv(2048, 512, (250, 236, 226), (244, 214, 206)); d = ImageDraw.Draw(im); d.line([(0, 90), (500, 160), (1000, 110), (1500, 210), (2048, 150)], fill=(86, 58, 50), width=30)
    for k in range(260): x = float(r.uniform(0, 2048)); y = 140 + 90 * math.sin(x / 300) + float(r.normal(0, 90)); s = float(r.uniform(10, 24)); c = mix((250, 160, 184), WH, r.random() * .7); [d.ellipse((x + s * math.cos(a) - s * .7, y + s * math.sin(a) - s * .7, x + s * math.cos(a) + s * .7, y + s * math.sin(a) + s * .7), fill=c) for a in np.arange(5) * 1.257]; d.ellipse((x - 4, y - 4, x + 4, y + 4), fill=(220, 80, 110))
    put('pan2', im)
    im = cv(2048, 512, (160, 214, 240), (224, 240, 248)); d = ImageDraw.Draw(im)
    for k, c in enumerate(((30, 32, 44), (210, 40, 50), (40, 90, 180), (240, 150, 40))):
        x, y = 100 + k * 480, 100 + (k % 2) * 90; d.polygon([(x, y), (x + 360, y + 10), (x + 420, y - 40), (x + 420, y + 210), (x + 360, y + 160), (x, y + 170)], fill=c, outline=INK, width=6); d.ellipse((x - 20, y, x + 70, y + 170), fill=WH, outline=INK, width=6); d.ellipse((x + 40, y + 50, x + 90, y + 100), fill=WH, outline=INK, width=8); [d.arc((x + 110 + q * 50 - 30, y + j * 42, x + 110 + q * 50 + 30, y + j * 42 + 60), 270, 90, fill=mix(c, WH, .6), width=6) for q in range(5) for j in range(3)]
    put('pan3', im)
    # rollos colgantes
    for i in range(8):
        im = cv(256, 1024, ((70, 60, 84), (52, 74, 60), (110, 60, 40), (40, 60, 90), (120, 100, 60), (90, 40, 50), (50, 50, 54), (70, 90, 96))[i]); d = ImageDraw.Draw(im); d.rectangle((26, 110, 230, 900), fill=(244, 236, 214)); d.rectangle((26, 96, 230, 110), fill=(200, 170, 90)); d.rectangle((26, 900, 230, 914), fill=(200, 170, 90))
        if i in (0, 3, 6): d.text((128, 500), ('一期一会', '七転八起', '夜桜')[i // 3], font=G.jp((170, 170, 190)[i // 3], True), fill=INK, anchor='mm', direction='ttb')
        elif i == 1: [d.polygon([(128 + s * 6, 880), (128 + s * 6 + 10, 880), (128 + s * 34 + 10, 160), (128 + s * 34, 160)], fill=(60, 96, 66)) for s in (-1, 0, 1)]; [d.polygon([(x, y), (x + 70, y + 26), (x + 20, y + 30)], fill=(70, 120, 76)) for x, y in ((120, 200), (90, 330), (150, 420), (70, 540), (140, 640))]
        elif i == 2: d.ellipse((70, 170, 190, 290), fill=(220, 70, 50)); d.polygon([(30, 700), (128, 400), (226, 700)], fill=(90, 100, 130)); d.polygon([(96, 498), (128, 400), (160, 498), (140, 480), (128, 505), (112, 482)], fill=WH); [d.line([(30, 740 + q * 40), (226, 740 + q * 40)], fill=(150, 160, 180), width=5) for q in range(4)]
        elif i == 4: [d.ellipse((x - s, y - s * 1.4, x + s, y + s * 1.4), fill=c) for x, y, s, c in ((110, 420, 46, WH), (150, 620, 42, (230, 90, 50)))]; [d.ellipse((x - 16, y - 40, x + 16, y - 4), fill=(210, 50, 40)) for x, y in ((110, 420), (150, 620))]; [d.arc((60, 760 + q * 20, 200, 820 + q * 20), 0, 180, fill=(90, 130, 160), width=5) for q in range(4)]
        elif i == 5: d.line([(60, 160), (150, 420), (110, 860)], fill=(80, 54, 44), width=16); [d.ellipse((x - 17, y - 17, x + 17, y + 17), fill=(240, 150, 176)) for x, y in ((80, 190), (120, 250), (60, 260), (150, 330), (110, 380), (170, 420), (130, 470), (90, 520), (150, 560), (120, 640))]
        else: A.beast(im, 128, 460, 90, (90, 90, 96), WH, kind=0); d.text((128, 720), '猫福', font=G.jp(100, True), fill=INK, anchor='mm', direction='ttb')
        put('kake%d' % i, im)
    # mural del baño publico
    im = cv(2048, 1024, (120, 186, 232), (226, 240, 246)); d = ImageDraw.Draw(im); d.polygon([(420, 760), (900, 210), (1000, 180), (1090, 215), (1640, 760)], fill=(70, 104, 170)); d.polygon([(730, 405), (900, 210), (1000, 180), (1090, 215), (1270, 395), (1190, 360), (1130, 430), (1060, 350), (990, 440), (920, 350), (850, 430), (800, 370)], fill=WH)
    for x, y, s in ((200, 240, 90), (320, 270, 70), (1700, 200, 100), (1830, 240, 70), (1500, 330, 60)): d.ellipse((x - s * 1.6, y - s * .5, x + s * 1.6, y + s * .5), fill=WH)
    d.rectangle((0, 760, 2048, 1024), fill=(40, 120, 180)); [d.arc((x * 128 - 90 + (q % 2) * 64, 790 + q * 60, x * 128 + 90 + (q % 2) * 64, 880 + q * 60), 190, 350, fill=(170, 220, 240), width=9) for x in range(18) for q in range(4)]; d.polygon([(0, 700), (380, 780), (0, 840)], fill=(60, 110, 70)); d.polygon([(2048, 660), (1500, 790), (2048, 850)], fill=(50, 96, 64))
    for x, y in ((90, 690), (190, 720), (1900, 660), (1780, 700)): d.rectangle((x - 8, y - 110, x + 8, y), fill=(80, 54, 40)); [d.ellipse((x - 80 + q * 10, y - 170 + q * 40, x + 80 - q * 10, y - 110 + q * 40), fill=(44, 92, 58)) for q in range(2)]
    put('fuji', im)
    P = [(224, 60, 60), (250, 190, 50), (60, 140, 220), (90, 180, 90), (240, 130, 170), (150, 90, 200), (250, 250, 246), (60, 60, 70)]; W = 'お菓子飴茶酒水麺米塩味海苔餅豆柿梅桃苺蜜柑栗芋'
    for i in range(32):
        c = P[i % 8]; im = cv(256, 256, mix(c, WH, .12), mix(c, INK, .12)); d = ImageDraw.Draw(im); q = P[(i * 3 + 2) % 8]
        if i % 4 == 0: d.ellipse((38, 70, 218, 230), fill=q)
        elif i % 4 == 1: d.polygon([(0, 256), (0, 150), (256, 60), (256, 256)], fill=q)
        elif i % 4 == 2: d.rectangle((0, 90, 256, 180), fill=q)
        else: [d.line((x, 256, x + 90, 0), fill=q, width=22) for x in range(-80, 256, 64)]
        d.text((128, 128), W[i % len(W)], font=G.jp(130), fill=WH if sum(q) < 600 else INK, anchor='mm', stroke_width=8, stroke_fill=mix(q, INK, .6) if sum(q) < 600 else WH); put('snack%d' % i, im)
    out.save(R + '/assets/textures/art_jp.webp', quality=92, method=6); return out


if __name__ == '__main__':
    o = main(); print('art_jp OK'); o.resize((1400, 1400), Image.LANCZOS).save(sys.argv[1]) if len(sys.argv) > 1 else None
