"""Rubros de los carteles: que se escribe segun lo que hay de verdad en cada edificio (OpenStreetMap dice el rubro; los nombres de los comercios no se usan).
rubro: (color, estilo, [(japones, español), ...]). El primer texto siempre entra en el atlas; los demas, por orden de uso en el barrio."""
R = {
    'ramen': ('ffd21c', 'chillon', [('ラーメン', 'ramen'), ('つけ麺', 'tsukemen'), ('中華そば', 'ramen clásico'), ('味噌らーめん', 'ramen de miso')]),
    'chuka': ('c01818', '', [('中華料理', 'comida china'), ('餃子', 'gyoza'), ('四川麻婆', 'cocina de Sichuan')]),
    'soba': ('5a3a22', 'madera', [('そば', 'soba'), ('うどん', 'udon'), ('立食いそば', 'soba al paso')]),
    'sushi': ('1c4a9a', 'papel', [('寿司', 'sushi'), ('回転寿司', 'sushi en cinta'), ('海鮮丼', 'bol de mariscos')]),
    'parrilla': ('ff6a2a', 'negro', [('焼肉', 'parrilla'), ('ステーキ', 'bifes'), ('ホルモン', 'achuras'), ('しゃぶしゃぶ', 'shabu shabu')]),
    'brochetas': ('b02818', 'madera', [('焼鳥', 'brochetas'), ('串カツ', 'frituras'), ('唐揚げ', 'pollo frito')]),
    'bol': ('e8781c', '', [('牛丼', 'bol de carne'), ('とんかつ', 'milanesa'), ('天ぷら', 'tempura')]),
    'curry': ('e0a020', '', [('カレー', 'curry'), ('インドカレー', 'curry indio')]),
    'pasta': ('2a7a3a', '', [('パスタ', 'pastas'), ('ピザ窯', 'pizzería'), ('洋食', 'cocina occidental')]),
    'hamburguesa': ('d82828', '', [('バーガー', 'hamburguesas'), ('ケバブ', 'kebab')]),
    'coreana': ('d83a6a', '', [('韓国料理', 'comida coreana'), ('タイ料理', 'comida tailandesa')]),
    'comida': ('8a4a24', 'madera', [('定食屋', 'menú del día'), ('和食', 'cocina japonesa'), ('食堂', 'comedor'), ('お好み焼き', 'okonomiyaki')]),
    'taberna': ('b8201c', 'madera', [('居酒屋', 'taberna'), ('大衆酒場', 'taberna popular'), ('立飲み', 'bar de parado'), ('炉端焼き', 'robata')]),
    'bar': ('9a7aff', 'neon', [('バー', 'bar'), ('スナック', 'snack bar'), ('ワイン酒場', 'vinos'), ('ダーツ', 'dardos')]),
    'cafe': ('6a4428', 'blanco', [('珈琲', 'café'), ('喫茶店', 'cafetería'), ('カフェ', 'café'), ('コーヒー豆', 'café en grano')]),
    'dulces': ('f07aa8', 'pop', [('ケーキ', 'pastelería'), ('クレープ', 'crepes'), ('和菓子', 'dulces japoneses'), ('アイス', 'helados')]),
    'pan': ('c88a48', 'papel', [('パン工房', 'panadería'), ('弁当', 'viandas')]),
    'maid': ('e84a98', 'pop', [('めいど喫茶', 'café meido'), ('コンカフェ', 'café temático')]),
    'karaoke': ('e02060', 'neon', [('カラオケ', 'karaoke')]),
    'juegos': ('e01030', 'neon', [('ゲーム', 'juegos'), ('レトロゲーム', 'juegos retro'), ('麻雀', 'mahjong')]),
    'pachinko': ('ffcf00', 'chillon', [('パチンコ', 'pachinko')]),
    'anime': ('2060ff', '', [('アニメ', 'animé'), ('まんが', 'manga'), ('同人誌', 'doujin')]),
    'figuras': ('ff8a1c', '', [('フィギュア', 'figuras'), ('おもちゃ', 'juguetes'), ('模型店', 'maquetas'), ('ガチャ', 'cápsulas')]),
    'cartas': ('7a4dff', 'neon', [('トレカ', 'cartas'), ('カード買取', 'compra de cartas')]),
    'electronica': ('ffcf1c', 'chillon', [('電気店', 'electrónica'), ('電子部品', 'componentes'), ('無線機', 'radio'), ('免税店', 'libre de impuestos')]),
    'pc': ('00a878', '', [('パソコン', 'computadoras'), ('中古パソコン', 'pc usadas')]),
    'camara': ('e01020', '', [('カメラ', 'cámaras'), ('オーディオ', 'audio')]),
    'celular': ('2a90e0', 'blanco', [('スマホ修理', 'arreglo de celulares'), ('携帯', 'celulares')]),
    'ropa': ('303038', 'blanco', [('洋服', 'ropa'), ('古着', 'ropa usada'), ('ファッション', 'moda'), ('靴店', 'zapatería')]),
    'joyas': ('b89040', 'negro', [('時計', 'relojes'), ('宝石', 'joyería'), ('質屋', 'empeños'), ('かばん', 'bolsos')]),
    'konbini': ('108040', '', [('コンビニ', '24 horas'), ('スーパー', 'supermercado')]),
    'farmacia': ('e8b010', 'chillon', [('薬局', 'farmacia'), ('ドラッグ', 'perfumería')]),
    'pelo': ('d83a8a', 'blanco', [('美容室', 'peluquería'), ('ネイル', 'uñas'), ('脱毛サロン', 'estética')]),
    'huesos': ('2a9a6a', 'blanco', [('整体院', 'quiropraxia'), ('鍼灸院', 'acupuntura'), ('接骨院', 'traumatología')]),
    'medico': ('2a78c0', 'blanco', [('歯科', 'dentista'), ('内科', 'clínica'), ('眼科', 'oftalmólogo'), ('皮膚科', 'dermatólogo')]),
    'banco': ('1a5a4a', '', [('銀行', 'banco'), ('両替', 'cambio')]),
    'hotel': ('6a94ff', 'negro', [('ホテル', 'hotel'), ('カプセル宿', 'cápsulas')]),
    'academia': ('2848b0', '', [('学習塾', 'academia'), ('英会話', 'clases de inglés'), ('音楽教室', 'escuela de música')]),
    'oficina': ('46505c', 'blanco', [('法律事務所', 'estudio jurídico'), ('貸会議室', 'salas de reunión'), ('不動産', 'inmobiliaria'), ('旅行代理店', 'viajes')]),
    'libros': ('7a5a3a', 'papel', [('古本', 'libros usados'), ('文房具', 'librería'), ('画廊', 'galería')]),
    'musica': ('ff5a8a', 'negro', [('楽器', 'instrumentos'), ('レコード', 'discos'), ('ライブハウス', 'música en vivo')]),
    'cine': ('ff5060', 'negro', [('映画館', 'cine'), ('劇場', 'teatro')]),
    'gimnasio': ('e84a1c', '', [('ジム', 'gimnasio'), ('ヨガ', 'yoga'), ('スポーツ', 'deportes')]),
    'regalos': ('e8588a', 'pop', [('雑貨', 'bazar'), ('お土産', 'recuerdos'), ('百円均一', 'todo a 100')]),
    'servicios': ('3a7a9a', '', [('クリーニング', 'tintorería'), ('コインランドリー', 'lavandería'), ('印刷所', 'imprenta'), ('合鍵', 'cerrajería')]),
    'flores': ('4aa84a', 'blanco', [('花屋', 'florería'), ('自転車', 'bicicletería')]),
    'sake': ('4a2a1a', 'madera', [('酒店', 'licorería'), ('茶葉', 'té en hebras')]),
    'templo': ('a02818', 'papel', [('お守り', 'amuletos'), ('仏具店', 'artículos budistas')]),
}
IDS = list(R)
# Lo que se sortea donde OpenStreetMap no tiene datos (los pisos altos japoneses son consultorios, academias, oficinas y bares)
RELLENO = ['medico', 'medico', 'academia', 'oficina', 'oficina', 'pelo', 'huesos', 'taberna', 'bar', 'cafe', 'comida', 'servicios', 'brochetas', 'karaoke']


def repartir(uso, n):
    """Reparte n casillas del atlas entre los textos: uno por rubro y despues segun el uso. Devuelve [(rubro, variante)]."""
    o = [(k, 0) for k in IDS]; q = {k: 1 for k in IDS}
    while len(o) < n:
        k = max(IDS, key=lambda k: (uso.get(k, 0) + .5) / (q[k] + 1.) ** 1.3 * (1 if q[k] < len(R[k][2]) else .35)); o.append((k, q[k] % len(R[k][2]))); q[k] += 1
    return o[:n]
