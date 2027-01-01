"""Carteles de los locales de adorno: uno por rubro, en el mismo orden que tools/vitrinas.gd (4 x 8, assets/textures/rotulos.webp). Nombres inventados."""
import os, sys
from PIL import Image, ImageDraw
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")); import gen_signs as G
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."); W, H = 640, 128
L = [("ほしぞらマート", "24 horas", "fffdf5", "1c7a4c", "e8632a"), ("らーめん 赤月", "中華そば・餃子", "b3201c", "fff3d8", "f0b83a"), ("喫茶 こもれび", "COFFEE", "3a2418", "f2dfba", "c98a4b"), ("花 つゆくさ", "FLORES", "f3efe2", "3f6b45", "d87a98"),
 ("まんが堂 ねこの手", "新刊・中古", "f5c518", "20203a", "d8392b"), ("くすりの ひだまり", "薬・化粧品・日用品", "ffffff", "d42a3a", "2a8f5a"), ("FUKU ハル", "ROPA · MODA", "20242c", "f4f4f0", "9aa4b0"), ("居酒屋 とんぼ", "炭火・地酒", "20160f", "f6c36a", "b8261c"),
 ("パン工房 ムギ", "焼きたて", "f4e2c0", "7a431c", "c9772e"), ("ヘアサロン ミオ", "CUT & COLOR", "e9eef0", "2c4452", "d85a6a"), ("回転寿司 うしお", "一皿百二十円", "1c3f6e", "ffffff", "e24b3a"), ("フィギュア館 ゼロ", "HOBBY", "4a2a86", "ffe24a", "ff6ab0"),
 ("古書 ふくろう", "本・レコード", "34513f", "f1e6c8", "c9a24a"), ("KUTSU ラン", "スニーカー", "111318", "ff5a8a", "58d0e8"), ("和菓子 さくらや", "茶・だんご", "f6e6e6", "8a2f4a", "d98aa2"), ("おみやげ 福まる", "RECUERDOS", "c62828", "fff2d0", "f4c542"),
 ("そば処 やまぶき", "手打ち", "2b2a26", "f2e7cc", "c8a23c"), ("ガチャの森", "カプセルトイ", "22a7c8", "ffffff", "ffe04a"), ("ペット わんにゃん", "MASCOTAS", "f8f0da", "b0562a", "58a078"), ("カメラの ヒカリ", "買取・修理", "e03020", "ffffff", "ffd820"),
 ("抹茶 翠", "MATCHA", "2f5a34", "f2f0dc", "a8c460"), ("天ぷら あさひ", "定食", "f0e4cc", "7a2c18", "d89a30"), ("みどり不動産", "賃貸マンション", "ffffff", "1f7a50", "e0a020"), ("ゲーム ネオン7", "クレーン", "d81e8c", "ffffff", "50e8ff"),
 ("酒 はちまき", "地酒・焼酎", "1d2b46", "f4ead0", "c83c2c"), ("てしごと 庵", "手作り雑貨", "e6dcc6", "4a3b2c", "9a6a3a"), ("カレーの まるふく", "大盛無料", "f2b01e", "5a1c10", "d23a1e"), ("きもの 藤むら", "着付・レンタル", "4a2450", "f3dcea", "d8a8c8"),
 ("酒場 ゆうやけ", "もつ煮・串", "7a1c16", "ffe0a0", "f0902a"), ("アイス ペンギン", "HELADOS", "bfe6f2", "2a5a8a", "ff8aa8"), ("食品館 いろは", "惣菜・弁当", "f7f7f0", "b8341f", "3f8f3f"), ("お好み焼き まる", "鉄板", "2a1c16", "ffcf5a", "e0502a")]
A = Image.new("RGB", (W * 4, H * 8)); c = lambda h: tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))
for i, (n, s, f, t, a) in enumerate(L):
    im = Image.new("RGB", (W * 2, H * 2), c(f)); d = ImageDraw.Draw(im); z = i % 4
    if z == 0: d.rectangle((0, 0, W * 2, 16), fill=c(a)); d.rectangle((0, H * 2 - 16, W * 2, H * 2), fill=c(a))
    elif z == 1: d.rectangle((0, 0, 70, H * 2), fill=c(a)); d.rectangle((W * 2 - 70, 0, W * 2, H * 2), fill=c(a))
    elif z == 2: d.rectangle((14, 14, W * 2 - 15, H * 2 - 15), outline=c(a), width=8)
    else: d.polygon([(0, 0), (150, 0), (60, H * 2), (0, H * 2)], fill=c(a)); d.rectangle((0, H * 2 - 12, W * 2, H * 2), fill=c(a))
    def cabe(txt, h, w):
        while True:
            fo = G.jp(h, i % 3 == 1); b = d.textbbox((0, 0), txt, font=fo)
            if b[2] - b[0] <= w: return fo
            h -= 4
    d.text((W, H - 26), n, font=cabe(n, 150, W * 2 - 240), fill=c(t), anchor="mm"); d.text((W, H * 2 - 48), s, font=cabe(s, 46, W), fill=c(t), anchor="mm")
    A.paste(im.resize((W, H), Image.LANCZOS), (W * (i % 4), H * (i // 4)))
p = f"{R}/assets/textures/rotulos.webp"; A.save(p, quality=92, method=6); print(os.path.getsize(p) // 1024, "KB")
