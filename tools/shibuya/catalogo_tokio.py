"""Locales de la zona Tokio (Shiba, Daimon y la torre): comercio tradicional, recuerdos, comidas y un centro comercial al pie de la torre.
Nombres inventados, con un guiño: no se usan marcas ni logos ajenos. Mismo formato que catalogo.py."""

V = []


def v(tipo, tema, nombre, jp, x, n, w=7, d=9, color='ff4a1c', **o):
    V.append(dict(tipo=tipo, tema=tema, nombre=nombre, jp=jp, x=x, n=n, w=w, d=d, color=color, **o))


# --- centro comercial
v('mall', 'mall', 'Shiba Terrace', '芝テラスモール', 330, -160, 26, 30, 'c0a060', foco='moda')
# --- calle Daimon: recuerdos y tradicion
v('zakka', 'recuerdos', 'Recuerdos de la Torre', '東京みやげ塔', -330, 60, 8, 11, 'ff4a1c')
v('zakka', 'recuerdos', 'Nakamise Daimon', '大門仲見世', 330, -5, 7, 9, 'd8231f')
v('zakka', 'zakka', 'Zakka Shiba', '芝の雑貨', 280, -5, 8, 11, 'ffe000')
v('clothes', 'kimono', 'Kimono Edo', '着物 江戸', 240, -20, 7, 10, 'c0304a')
v('cafe', 'wagashi', 'Wagashi Zōjō', '和菓子 増上', 215, -5, 6, 8, '6a3a4a')
v('cafe', 'matcha', 'Casa de Matcha Shiba', '抹茶 芝庵', 200, 60, 6.5, 9, '5a9a3c')
v('cafe', 'tete', 'Té del Templo', '茶房 山門', 195, -60, 7, 9, '6a8a4a')
v('cafe', 'taiyaki', 'Taiyaki Daimon', 'たい焼き大門', 300, -20, 5.2, 7, 'c0702c')
v('cienyen', 'dagashi', 'Dagashi Tanuki', '駄菓子たぬき', 260, 40, 6, 8, 'ff9a30')
v('cienyen', 'sake', 'Sakaya Hamamatsu', '酒屋 浜松', 420, -60, 6, 9, '8a5a2c')
v('flores', 'flores', 'Flores Shiba', '花屋しば', 205, -120, 5.5, 8, 'ff7ab0')
# --- comida
v('ramen', 'blanco', 'Yuzu Blanco Daimon', '柚子白 大門', 350, 20, 7, 9, 'f2e27a', caldo='yuzu')
v('ramen', 'chuka', 'Kigaku Shiba', '中華麺 喜岳 芝', -400, -30, 6, 9, 'e8b22a', caldo='shoyu')
v('ramen', 'llamas', 'Miso de la Torre', '味噌ノ塔', -420, 90, 7, 10, 'ff7a1c', caldo='miso')
v('ramen', 'barra', 'Ramen del Salaryman', '会社員らーめん', 420, -140, 5.5, 8, '30343c', caldo='gyokai')
v('sushi', 'barra', 'Sushi Shibaura', '寿司 芝浦', 340, 60, 6, 8, '1c4a78')
v('sushi', 'cinta', 'Uo-Uo Sushi Hamamatsu', '魚魚ずし 浜松町', 425, 60, 9, 12, '2f8fe0')
v('restaurant', 'unagi', 'Unagi Edogawa', 'うなぎ江戸川', 250, -35, 6.5, 9, '5a3a20')
v('restaurant', 'okonomi', 'Monja Tokio', 'もんじゃ東京', 390, 150, 8, 11, 'e8506a')
v('restaurant', 'nabe', 'Sukiyaki Shiba', 'すき焼き芝', 280, 230, 8, 11, 'b8322a')
v('fastfood', 'tempura', 'Tendon Hama', '天丼はま', 420, -200, 6, 9, 'e0a030')
v('fastfood', 'udon', 'Udon Shiba', '芝うどん', 300, 330, 8, 11, 'f0e8d0')
v('fastfood', 'gyudon', 'Gyudon Matsu Shiba', '牛めし松 芝', -370, -140, 7, 9, 'e8b22a')
v('fastfood', 'hamburguesa', 'Turbo Burger Torre', 'ターボバーガー塔', -430, 180, 9, 12, 'ffb400')
v('izakaya', 'izakaya', 'Izakaya Akabane', '赤羽橋酒場', -340, -200, 9, 12, 'ffd21c')
v('izakaya', 'taberna', 'Farol de Shiba', '芝ちょうちん', 415, -100, 4.4, 6, 'ff3020')
v('bar', 'whisky', 'Bar Vista Torre', 'バー塔影', -380, 40, 6, 9, 'c08a3c')
v('cafe', 'cruce', 'Café Hibiya', '日比谷珈琲', 210, 160, 9, 9, '2f8f5a')
v('cafe', 'panaderia', 'Pan de Mita', '三田パン', -300, -270, 7, 9, 'd89a50')
v('cafe', 'helados', '32 Sabores Torre', '三十二アイス 塔', -350, 100, 5.5, 8, 'ff70b0')
v('cafe', 'maid', 'Café Mayordomo', '執事喫茶', 420, 230, 8, 11, '3a3a5a')
# --- compras y servicios
v('anime', 'monstruos', 'Centro Monstruitos Torre', 'もんすたあ塔店', 330, 250, 10, 12, '40c0ff')
v('anime', 'manga', 'Librería Manga Mita', '三田まんが堂', -430, 20, 8, 11, '2060ff')
v('gacha', 'gacha', 'Cápsulas Daimon', 'カプセル大門', 385, 40, 6, 9, 'ffcf30')
v('arcade', 'garras', 'Giro Hamamatsu', 'ギロ浜松町', 425, 0, 10, 13, 'e01030')
v('clothes', 'basico', 'Unika Shiba', 'ユニカ 芝', 280, 100, 10, 12, 'e01020')
v('clothes', 'vintage', 'Ropa Vieja Mita', '古着三田', -390, -80, 7, 10, 'd8a040')
v('clothes', 'joyas', 'Joyería Torre', '宝石 塔', 300, 90, 6, 8, 'c0a0ff')
v('discos', 'libros', 'Librería Shiba', '芝書店', 350, 350, 9, 12, '5a7aa0')
v('convenience', 'konbini', 'Familia 24 Daimon', 'ファミリア24 大門', 395, -50, 8, 10, '20b080', franjas=['20b080', 'ffffff', '2060d0'])
v('convenience', 'konbini', 'Siete Lunas Akabane', 'セブンムーン赤羽橋', -330, -215, 8, 10, 'ff7a10', franjas=['ff7a10', '20a050', 'e01020'])
v('convenience', 'konbini', 'Leche Azul Kamiyachō', '青牛乳24 神谷町', -455, 230, 8, 10, '2f80e0', franjas=['2f80e0', 'ffffff', '2f80e0'])
v('pharmacy', 'farmacia', 'Drugstore Shiba', '芝薬局', 385, -200, 7, 10, 'ff8ab0')
v('barber', 'salon', 'Salón Hibiya', '美容室ひびや', 230, 120, 7, 10, 'a0e0d0')
v('sento', 'sento', 'Baño Shiba-yu', '芝の湯', -440, -60, 9, 13, '3a8ad0')
v('hotel', 'ryokan', 'Ryokan de la Torre', '旅館 塔の宿', -450, -130, 9, 12, '8a6a3c')
v('hotel', 'capsula', 'Cápsula Hamamatsu', '九時間カプセル浜松', 420, 120, 8, 13, 'e8f0f4')
v('gym', 'gimnasio', 'Gimnasio 24 Shiba', '鉄ジム24 芝', 260, -160, 9, 12, 'd02020')
v('realty', 'inmobiliaria', 'Inmobiliaria Minato', '港不動産', -400, 110, 7, 9, '30a050')
v('bank', 'banco', 'Banco Sakura Shiba', '桜銀行 芝', 240, 200, 11, 12, '2f8f5a')
v('koban', 'koban', 'Kōban de Shiba', '芝交番', 180, -30, 5.2, 6, 'e02020')
v('juku', 'juku', 'Academia Mita', '三田塾', -420, -110, 8, 11, '2060d0')
v('karaoke', 'karaoke', 'Karaoke Bahía', 'カラオケ湾', 425, -260, 9, 13, '3a8aff')
v('petshop', 'mascotas', 'Mascotas Shiba', 'しばペット', 250, 330, 7, 10, 'ffb060')
v('mangacafe', 'mangacafe', 'Manga Kissa Minato', 'まんが喫茶みなと', 400, 330, 9, 12, '30c060')
v('zakka', 'manos', 'Taller Edo', '江戸手しごと', 260, -230, 9, 12, '20a050')

GEN = [('お寺参り', 'AMULETOS'), ('仏具店', 'ARTÍCULOS BUDISTAS'), ('和紙', 'PAPEL JAPONÉS'), ('箸専門店', 'PALILLOS'), ('観光案内', 'INFORMACIÓN TURÍSTICA')]
