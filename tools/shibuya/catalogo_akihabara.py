"""Locales de la zona Akihabara: electronica, animé, juegos, cafes tematicos, comida al paso y dos centros comerciales.
Nombres inventados, con un guiño: no se usan marcas ni logos ajenos. Mismo formato que catalogo.py."""

V = []


def v(tipo, tema, nombre, jp, x, n, w=7, d=9, color='ff4a1c', **o):
    V.append(dict(tipo=tipo, tema=tema, nombre=nombre, jp=jp, x=x, n=n, w=w, d=d, color=color, **o))


# --- centros comerciales
v('mall', 'mall', 'Densha Mega Mall', '電車メガモール', 300, 10, 26, 30, 'e01020', foco='tecno')
v('mall', 'mall', 'Akiba Cross', 'アキバクロス', 100, 180, 22, 26, '2f80ff', foco='anime')
# --- electronica
v('electronics', 'componentes', 'Radio Kaikan de Bolsillo', 'ラジオ小会館', 20, -30, 8, 12, 'ffcf1c')
v('electronics', 'componentes', 'Callejón de los Chips', '電子部品横丁', -15, -90, 6.5, 11, '30c060')
v('electronics', 'camara', 'Bikkuri Cámara Akiba', 'ビックリカメラ秋葉', 25, 30, 11, 13, 'e01020')
v('electronics', 'gamer', 'PC Dōjō', 'PC道場', -40, 120, 9, 12, '00e0a0')
v('electronics', 'gamer', 'Tsukumo Bits', 'ツクモビット', -35, 170, 8, 11, 'ff8a1c')
v('electronics', 'fruta', 'Usados Sobre Ruedas', '中古スマホ市', -80, 60, 6.5, 9, 'f4f6ff')
v('electronics', 'camara', 'Audio Trío', 'オーディオ三昧', -60, 20, 8, 11, '4a7aff')
# --- animé, figuras y coleccion
v('anime', 'manga', 'Animanía Akiba', 'アニマニア秋葉原', 20, 255, 11, 13, '2060ff')
v('anime', 'mandala', 'Gran Mandala', 'まんだら塔', -60, 215, 10, 13, 'e02020')
v('anime', 'figuras', 'Vitrinas Kaiju', 'レンタルショーケース怪獣', 18, 120, 8, 11, 'ff8a1c')
v('anime', 'figuras', 'Figuras Tora', 'とらフィギュア', -25, 250, 8, 11, 'ffcf30')
v('anime', 'robots', 'Hangar de Robots', 'ロボット格納庫', 95, 40, 11, 13, '3a6ae0')
v('anime', 'retro', 'Súper Papa Akiba', 'スーパーポテ郎', -30, 40, 8, 11, 'ffb020')
v('anime', 'consolas', 'Zona Consola', 'ゲームゾーン', 20, 200, 9, 12, 'e60012')
v('anime', 'cartas', 'Duelo Q', 'カード決闘場Q', -30, 300, 9, 12, '7a4dff')
v('anime', 'idols', 'Kira Kira Idols', 'アイドルきらきら', 18, 90, 7, 10, 'ff70d0')
v('anime', 'trenes', 'Mini Densha', '鉄道模型ミニ電車', -95, 105, 8, 11, '20a0c0')
v('anime', 'shonen', 'Novelas y Doujin Torii', '同人鳥居', -28, 345, 8, 11, 'ff3a8a')
v('anime', 'juguetes', 'Juguetes de Lata', 'ブリキ堂', -110, 160, 7, 10, 'd8a040')
v('clothes', 'cosplay', 'Cosplay Akari Honten', 'コスプレ灯 本店', 18, 150, 9, 12, 'b060ff')
v('gacha', 'gacha', 'Mil Cápsulas Akiba', 'カプセル千本', 16, 10, 7, 11, 'ffcf30')
v('gacha', 'gacha', 'Gacha Shuku', 'ガチャ宿', -120, 60, 6, 9, 'ff6a30')
# --- juegos y ocio
v('arcade', 'garras', 'Giro Akiba 1', 'ギロ秋葉原1号館', 18, 60, 11, 13, 'e01030')
v('arcade', 'ritmo', 'Invasor Akiba 3', 'インベーダー3号館', -30, 90, 11, 13, '40ff80')
v('arcade', 'retro', 'Heu Arcade', 'ヘイ・レトロ', -28, 200, 9, 12, 'ffcf00')
v('arcade', 'vr', 'Nave VR', 'VRシップ', 60, 325, 9, 12, '00e5ff')
v('purikura', 'purikura', 'Foto Meido', 'メイドプリクラ', 60, 60, 7, 10, 'ff6ac0')
v('karaoke', 'karaoke', 'Karaoke Animé', 'アニソンカラオケ', -110, 120, 9, 13, 'ff3a8a')
v('pachinko', 'pachinko', 'Pachinko Isla', 'パチンコアイランド', -45, -60, 11, 14, 'ffcf00')
v('mangacafe', 'mangacafe', 'Manga Kissa Nube 9', 'まんが喫茶9号', 45, 330, 9, 13, '30c060')
v('club', 'livehouse', 'Teatro AKB Hoshi', '星屑シアター', -30, 130, 12, 14, 'ff70b0')
# --- cafes
v('cafe', 'maid', 'Café Meido @Hogar', 'めいど喫茶 おうち', -75, 130, 9, 12, 'ff9ad5')
v('cafe', 'maid', 'Meido Akari', 'めいどカフェ灯', 35, 295, 8, 11, 'ff8ac8')
v('cafe', 'gatos', 'Café de Búhos y Gatos', 'ふくろう猫カフェ', -130, 210, 8, 11, 'ffb98a')
v('cafe', 'kissa', 'Kissaten Engranaje', '歯車喫茶', -165, 60, 7, 10, '8a5a2c')
v('cafe', 'kawaii', 'Café Slime', 'スライム喫茶', -160, 330, 8, 11, '40d0ff')
v('cafe', 'taiyaki', 'Taiyaki Kanda', 'たいやき神田', -150, 80, 5.2, 7, 'c0702c')
v('cafe', 'donas', 'Rosquillas del Andén', 'ホームドーナツ', 110, -160, 6, 8, 'ffcf5a')
v('cafe', 'helados', 'Vagón de Helados', '電車アイス', 130, 45, 5.5, 8, 'ff70b0')
v('cafe', 'wagashi', 'Dulces del Myojin', '明神甘味', -300, 215, 6, 8, '6a3a4a')
# --- comida
v('ramen', 'cabinas', 'Ichiban Ramen Akiba', '一番らーめん 秋葉原', -120, -30, 6.5, 11, 'd8231f', caldo='tonkotsu')
v('ramen', 'montana', 'Montaña Taro Akiba', '山盛太郎 秋葉原', -200, 130, 5.5, 8, 'ffd21c', caldo='jiro')
v('ramen', 'barra', 'Kyūshū Janga', '九州ジャンガら', -110, 85, 6, 9, 'e01020', caldo='tonkotsu')
v('ramen', 'luna', 'Sal de Medianoche', '夜の塩そば', 60, -150, 6, 8, '7fd8ff', caldo='shio')
v('fastfood', 'kebab', 'Kebab Estrella', 'スターケバブ', 35, 75, 5.2, 7, 'ff3a1c')
v('fastfood', 'gyudon', 'Gyudon Yoshi Akiba', '牛丼よし 秋葉原', -28, 5, 7, 9, 'ff7a10')
v('fastfood', 'soba', 'Soba del Andén', '駅そば', 90, -75, 5.5, 7, '3a5a8a')
v('fastfood', 'curry', 'Curry del Hacker', 'カレーのハッカー', -85, 90, 6, 9, 'ffc21c')
v('restaurant', 'gyukatsu', 'Gyukatsu Ichi Ni San', '牛かつ壱弐参', -175, 40, 6, 9, 'b03a1c')
v('restaurant', 'yakiniku', 'Yakiniku Robot', '焼肉ロボ', -60, -120, 8, 12, 'ff3a10')
v('restaurant', 'familiar', 'Diner Pixel', 'ドット食堂', 200, 310, 11, 13, '40c0ff')
v('sushi', 'cinta', 'Sushi Bajo la Vía', 'ガード下寿司', 180, -160, 9, 12, '2f8fe0')
v('izakaya', 'izakaya', 'Izakaya Manseibashi', '万世橋酒場', -80, -290, 9, 12, 'ffd21c')
v('izakaya', 'yokocho', 'Yokocho del Viaducto', '高架下横丁', 60, -180, 14, 13, 'ff4a1c')
v('izakaya', 'taberna', 'Mamá Denki', '電気ママ', 130, -290, 4.4, 6, 'ffb060')
# --- todos los dias
v('donki', 'donki', 'Mega Dondon Akiba', 'メガ・ドンドン秋葉原', -28, 150, 13, 14, 'ffd800')
v('convenience', 'konbini', 'Familia 24 Akiba', 'ファミリア24 秋葉', 22, -120, 8, 10, '20b080', franjas=['20b080', 'ffffff', '2060d0'])
v('convenience', 'konbini', 'Siete Lunas Kanda', 'セブンムーン神田', -215, -140, 8, 10, 'ff7a10', franjas=['ff7a10', '20a050', 'e01020'])
v('convenience', 'konbini', 'Leche Azul Suehiro', '青牛乳24 末広', 30, 400, 8, 10, '2f80e0', franjas=['2f80e0', 'ffffff', '2f80e0'])
v('cienyen', 'dagashi', 'Dagashi Yū', '駄菓子ゆう', -250, 230, 6, 8, 'ff9a30')
v('cienyen', 'cienyen', 'Todo a ¥100 Akiba', '百円堂 秋葉原', 200, 45, 9, 12, 'ff4a90')
v('zakka', 'recuerdos', 'Recuerdos Akihabara', '秋葉原みやげ', 75, -30, 8, 11, 'ff4a1c')
v('zakka', 'manos', 'Taller Hazlo Vos', '自作工房', -150, 250, 10, 12, '20a050')
v('discos', 'instrumentos', 'Sintes y Cuerdas', '電子楽器館', -190, 260, 8, 11, 'ff6a20')
v('discos', 'libros', 'Libros Técnicos Shosen', '書泉ブック館', -20, 380, 9, 12, '5a7aa0')
v('pharmacy', 'farmacia', 'Matsu Drugs Akiba', '薬のマツ 秋葉原', 22, 330, 8, 11, 'ffd21c')
v('barber', 'salon', 'Salón Byte', '美容室バイト', -170, 200, 7, 10, 'a0e0d0')
v('hotel', 'capsula', 'Cápsula Nueve Horas Akiba', '九時間カプセル秋葉', 110, -300, 8, 13, 'e8f0f4')
v('sento', 'sento', 'Sento Kanda', '神田の湯', -300, -200, 9, 13, '3a8ad0')
v('realty', 'inmobiliaria', 'Inmobiliaria Akiba', '秋葉原不動産', -200, 180, 7, 9, '30a050')
v('bank', 'banco', 'Banco Sakura Akiba', '桜銀行 秋葉原', 100, -160, 11, 12, '2f8f5a')
v('koban', 'koban', 'Kōban de Manseibashi', '万世橋交番', -55, -170, 5.2, 6, 'e02020')
v('gym', 'gimnasio', 'Gimnasio 24 Akiba', '鉄ジム24 秋葉原', 340, 200, 9, 12, 'd02020')
v('cafe', 'panaderia', 'Panadería del Canal', '運河パン', 40, -270, 6.5, 9, 'd89a50')

# Rotulos genericos propios del barrio: reemplazan a los primeros de carteles.py
GEN = [('電子部品', 'COMPONENTES'), ('無線機', 'RADIO'), ('同人誌', 'DOUJIN'), ('中古パソコン', 'PC USADAS'), ('フィギュア', 'FIGURAS'), ('トレカ', 'CARTAS'), ('免税店', 'LIBRE DE IMPUESTOS'), ('めいど喫茶', 'CAFÉ MEIDO'), ('ゲーム買取', 'COMPRA DE JUEGOS'), ('秋葉原電気街', 'BARRIO ELÉCTRICO'), ('模型店', 'MAQUETAS'), ('アニメ専門', 'TODO ANIMÉ'), ('防犯カメラ', 'CÁMARAS'), ('電線', 'CABLES')]
VT = [('電気街', 'electrónica'), ('アニメ', 'animé'), ('ゲーム', 'juegos'), ('無線', 'radio'), ('めいど', 'meido'), ('模型', 'maquetas'), ('同人誌', 'doujin'), ('免税', 'sin impuestos'), ('トレカ', 'cartas'), ('フィギュア', 'figuras')]
