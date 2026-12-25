"""Locales de las ciudades y los pueblos de lugares.py. El lugar y el rubro salen de lo que OpenStreetMap marca en cada calle; los nombres son inventados.
Mismo formato que catalogo.py."""
import collections, json, math, os, random
import lugares
AQUI = os.path.dirname(os.path.abspath(__file__)); ID = os.environ['ZONA']; C = lugares.L[ID]; CIUDAD = C['clase'] == 'ciudad'; R = random.Random('locales ' + ID)
ALDEA = ID in ('oze', 'kamikochi', 'ine', 'magome', 'ouchi', 'miyama')      # pueblitos de verdad: pocos negocios
GEN = [('お土産', 'RECUERDOS'), ('地酒', 'SAKE LOCAL'), ('観光案内', 'INFORMACIÓN'), ('温泉', 'TERMAS'), ('民宿', 'HOSPEDAJE'), ('名物', 'ESPECIALIDAD')]
PAL = [('Sakura', '桜'), ('Matsu', '松'), ('Tsuru', '鶴'), ('Kame', '亀'), ('Yama', '山'), ('Hana', '花'), ('Tsuki', '月'), ('Hoshi', '星'), ('Mori', '森'), ('Fuku', '福'), ('Kiku', '菊'), ('Ume', '梅'), ('Take', '竹'), ('Kaze', '風'), ('Yuki', '雪'), ('Sora', '空'), ('Kitsune', '狐'), ('Tanuki', '狸'), ('Usagi', '兎'), ('Koi', '鯉'), ('Asahi', '朝日'), ('Midori', '緑'), ('Aoi', '葵'), ('Kaede', '楓')]
# tema: (tipo, ancho, fondo, color, nombre, japones). {p} = palabra
T = {
    'cabinas': ('ramen', 6.5, 11, 'd8231f', 'Ramen {p} de Cabinas', '{j}ラーメン'), 'chuka': ('ramen', 6, 9, 'e8b22a', 'Fideos {p}', '中華そば{j}'), 'barra': ('ramen', 5.5, 8, '30343c', 'Ramen {p}', 'らーめん{j}'), 'llamas': ('ramen', 7, 10, 'ff7a1c', 'Miso {p}', '味噌{j}'), 'luna': ('ramen', 6, 8, 'f0e8d0', 'Sal de {p}', '塩{j}'),
    'cinta': ('sushi', 9, 12, '2f8fe0', 'Sushi en Cinta {p}', '回転寿司{j}'), 'sushi': ('sushi', 6, 8, '1c4a78', 'Sushi {p}', '寿司{j}'), 'gyukatsu': ('restaurant', 6, 9, '8a2a1c', 'Gyukatsu {p}', '牛かつ{j}'), 'gyudon': ('fastfood', 7, 9, 'e8b22a', 'Gyudon {p}', '牛丼{j}'), 'soba': ('fastfood', 5.5, 7, '5a3a22', 'Soba {p}', '{j}そば'), 'udon': ('fastfood', 8, 11, 'f0e8d0', 'Udon {p}', '{j}うどん'),
    'takoyaki': ('fastfood', 5.2, 7, 'ff5a2a', 'Takoyaki {p}', 'たこ焼き{j}'), 'curry': ('fastfood', 6.5, 9, 'e0a020', 'Curry {p}', 'カレー{j}'), 'tempura': ('fastfood', 6, 9, 'e0a030', 'Tempura {p}', '天ぷら{j}'), 'okonomi': ('restaurant', 8, 11, 'e8506a', 'Okonomiyaki {p}', 'お好み焼き{j}'), 'yakiniku': ('restaurant', 8, 12, 'ff6a2a', 'Parrilla {p}', '焼肉{j}'),
    'nabe': ('restaurant', 8, 11, 'b8322a', 'Nabe {p}', '鍋{j}'), 'hamburguesa': ('fastfood', 9, 12, 'ffb400', 'Hamburguesas {p}', '{j}バーガー'), 'karaage': ('fastfood', 5.5, 7, 'f0a020', 'Karaage {p}', 'から揚げ{j}'), 'omurice': ('restaurant', 7, 10, 'ffd040', 'Omurice {p}', 'オムライス{j}'), 'unagi': ('restaurant', 6.5, 9, '5a3a20', 'Unagi {p}', 'うなぎ{j}'), 'familiar': ('restaurant', 12, 13, 'e04020', 'Comedor Familiar {p}', '食堂{j}'),
    'izakaya': ('izakaya', 9, 12, 'ffd21c', 'Izakaya {p}', '居酒屋{j}'), 'yokocho': ('izakaya', 14, 13, 'ff4a1c', 'Yokocho {p}', '{j}横丁'), 'taberna': ('izakaya', 4.4, 6, 'ff3020', 'Farol {p}', '酒場{j}'), 'whisky': ('bar', 6, 9, 'c08a3c', 'Bar {p}', 'バー{j}'), 'livehouse': ('club', 12, 14, 'ff3a80', 'Live House {p}', 'ライブ{j}'),
    'kissa': ('cafe', 7, 10, '6a4428', 'Kissaten {p}', '喫茶{j}'), 'kawaii': ('cafe', 9, 11, 'ff70b0', 'Café Kawaii {p}', 'かわいい{j}'), 'maid': ('cafe', 8, 11, 'e84a98', 'Café Meido {p}', 'めいど喫茶{j}'), 'gatos': ('cafe', 8, 11, 'ffa040', 'Café de Gatos {p}', '猫カフェ{j}'), 'matcha': ('cafe', 6.5, 9, '5a9a3c', 'Matcha {p}', '抹茶{j}'), 'perlas': ('cafe', 5.2, 7, 'c0a080', 'Perlas {p}', 'タピオカ{j}'), 'crepes': ('cafe', 5.2, 7, 'ff8ab0', 'Crêpes {p}', 'クレープ{j}'),
    'taiyaki': ('cafe', 5.2, 7, 'c0702c', 'Taiyaki {p}', 'たい焼き{j}'), 'donas': ('cafe', 6.5, 8, 'f0b040', 'Donas {p}', 'ドーナツ{j}'), 'helados': ('cafe', 5.5, 8, 'a0d8ff', 'Helados {p}', 'アイス{j}'), 'panaderia': ('cafe', 7, 9, 'd89a50', 'Panadería {p}', '{j}パン'), 'wagashi': ('cafe', 6, 8, '6a3a4a', 'Wagashi {p}', '和菓子{j}'), 'tete': ('cafe', 7, 9, '6a8a4a', 'Casa de Té {p}', '茶房{j}'),
    'basico': ('clothes', 11, 13, 'e01020', 'Moda {p}', '洋服{j}'), 'vintage': ('clothes', 8, 11, 'd8a040', 'Ropa Vieja {p}', '古着{j}'), 'kimono': ('clothes', 7, 10, 'c0304a', 'Kimono {p}', '着物{j}'), 'zapatillas': ('clothes', 8, 11, '40c0a0', 'Zapatillas {p}', '靴{j}'), 'lentes': ('clothes', 6, 8, '4090e0', 'Lentes {p}', 'メガネ{j}'), 'joyas': ('clothes', 6, 8, 'c0a0ff', 'Joyería {p}', '宝石{j}'), 'cosplay': ('clothes', 7, 10, 'd040ff', 'Cosplay {p}', 'コスプレ{j}'),
    'farmacia': ('pharmacy', 8, 11, 'ff8ab0', 'Farmacia {p}', '薬局{j}'), 'cosmetica': ('pharmacy', 7, 10, 'ff90c0', 'Cosmética {p}', 'コスメ{j}'), 'salon': ('barber', 7, 10, 'a0e0d0', 'Peluquería {p}', '美容室{j}'),
    'manga': ('anime', 9, 12, '2060ff', 'Librería Manga {p}', 'まんが{j}'), 'mandala': ('anime', 10, 13, 'ff4030', 'Manga Usado {p}', '中古まんが{j}'), 'figuras': ('anime', 8, 11, 'ff8a1c', 'Figuras {p}', 'フィギュア{j}'), 'shonen': ('anime', 8, 11, 'ffd000', 'Tienda Shonen {p}', '少年{j}'), 'robots': ('anime', 9, 12, '4060e0', 'Base de Robots {p}', 'ロボ{j}'), 'monstruos': ('anime', 10, 12, '40c0ff', 'Monstruitos {p}', 'もんすたあ{j}'), 'cartas': ('anime', 7, 10, '7a4dff', 'Cartas {p}', 'トレカ{j}'), 'retro': ('anime', 7, 10, 'e02040', 'Juegos Retro {p}', 'レトロ{j}'), 'consolas': ('anime', 9, 12, '3050d0', 'Consolas {p}', 'ゲーム{j}'),
    'gacha': ('gacha', 6.5, 10, 'ffcf30', 'Cápsulas {p}', 'ガチャ{j}'), 'garras': ('arcade', 10, 13, 'e01030', 'Juegos {p}', 'ゲーセン{j}'), 'ritmo': ('arcade', 10, 13, 'ff30a0', 'Ritmo {p}', '音ゲー{j}'), 'purikura': ('purikura', 7, 10, 'ff80c0', 'Fotos {p}', 'プリクラ{j}'), 'karaoke': ('karaoke', 9, 13, 'e02060', 'Karaoke {p}', 'カラオケ{j}'), 'pachinko': ('pachinko', 11, 14, 'ffcf00', 'Pachinko {p}', 'パチンコ{j}'), 'mangacafe': ('mangacafe', 9, 13, '3a7ae0', 'Manga Kissa {p}', '漫画喫茶{j}'),
    'usados': ('discos', 7, 11, 'e0a040', 'Discos {p}', 'レコード{j}'), 'instrumentos': ('discos', 8, 11, 'e04a2a', 'Instrumentos {p}', '楽器{j}'), 'libros': ('discos', 9, 12, '5a7aa0', 'Librería {p}', '{j}書店'), 'cine': ('cine', 12, 14, 'ff5060', 'Cine {p}', '映画館{j}'), 'donki': ('donki', 14, 14, 'ffe000', 'Mega Bazar {p}', '激安{j}'), 'cienyen': ('cienyen', 9, 12, 'ff70a0', 'Todo a ¥100 {p}', '百円{j}'), 'zakka': ('zakka', 8, 11, 'ffe000', 'Bazar {p}', '雑貨{j}'), 'manos': ('zakka', 9, 12, '20a050', 'Artesanías {p}', '工芸{j}'), 'recuerdos': ('zakka', 8, 11, 'ff4a1c', 'Recuerdos {p}', 'みやげ{j}'),
    'konbini': ('convenience', 8, 10, '20b080', 'Konbini {p}', 'コンビニ{j}'), 'camara': ('electronics', 11, 13, 'e01020', 'Electrónica {p}', '電気{j}'), 'fruta': ('electronics', 9, 11, 'e8f0f4', 'Celulares {p}', 'スマホ{j}'), 'nordico': ('furniture', 12, 14, 'ffd040', 'Muebles {p}', '家具{j}'), 'depachika': ('supermarket', 14, 14, '40a060', 'Mercado {p}', '市場{j}'), 'mascotas': ('petshop', 7, 10, 'ffb060', 'Mascotas {p}', 'ペット{j}'), 'flores': ('flores', 5.5, 8, 'ff7ab0', 'Flores {p}', '花屋{j}'), 'sake': ('cienyen', 6, 9, '8a5a2c', 'Sakería {p}', '酒蔵{j}'), 'dagashi': ('cienyen', 6, 8, 'ff9a30', 'Dagashi {p}', '駄菓子{j}'),
    'capsula': ('hotel', 8, 13, 'e8f0f4', 'Cápsula {p}', 'カプセル{j}'), 'ryokan': ('hotel', 9, 12, '8a6a3c', 'Ryokan {p}', '旅館{j}'), 'sento': ('sento', 9, 13, '3a8ad0', 'Baño {p}', '{j}の湯'), 'gimnasio': ('gym', 9, 12, 'd02020', 'Gimnasio {p}', 'ジム{j}'), 'inmobiliaria': ('realty', 7, 9, '30a050', 'Inmobiliaria {p}', '不動産{j}'), 'banco': ('bank', 11, 12, '2f8f5a', 'Banco {p}', '{j}銀行'), 'koban': ('koban', 5.2, 6, 'e02020', 'Kōban de {p}', '{j}交番'), 'juku': ('juku', 8, 11, '2060d0', 'Academia {p}', '{j}塾'), 'componentes': ('electronics', 8, 12, 'ffcf1c', 'Componentes {p}', '部品{j}'),
    'escuela': ('school', 24, 12.6, 'e8d8b0', 'Escuela', '学校'),
}
CALDO = dict(cabinas='tonkotsu', chuka='shoyu', barra='gyokai', llamas='miso', luna='shio')
RUB = {'ramen': 'barra chuka cabinas llamas luna', 'chuka': 'chuka nabe', 'soba': 'soba udon', 'sushi': 'sushi cinta', 'parrilla': 'yakiniku nabe', 'brochetas': 'taberna izakaya karaage', 'bol': 'gyudon tempura gyukatsu unagi', 'curry': 'curry', 'pasta': 'omurice familiar', 'hamburguesa': 'hamburguesa', 'coreana': 'yakiniku', 'comida': 'familiar okonomi soba tempura nabe unagi', 'taberna': 'izakaya taberna yokocho', 'bar': 'whisky taberna', 'cafe': 'kissa tete kawaii matcha gatos', 'dulces': 'wagashi crepes taiyaki helados donas',
       'pan': 'panaderia', 'maid': 'maid', 'karaoke': 'karaoke', 'juegos': 'garras ritmo retro', 'pachinko': 'pachinko', 'anime': 'manga mandala shonen', 'figuras': 'figuras robots gacha', 'cartas': 'cartas', 'electronica': 'camara', 'pc': 'componentes', 'camara': 'camara', 'celular': 'fruta', 'ropa': 'basico vintage kimono zapatillas', 'joyas': 'joyas lentes', 'konbini': 'konbini', 'farmacia': 'farmacia cosmetica', 'pelo': 'salon', 'huesos': 'gimnasio', 'banco': 'banco', 'hotel': 'ryokan capsula', 'academia': 'juku', 'oficina': 'inmobiliaria', 'libros': 'libros manos',
       'musica': 'instrumentos usados livehouse', 'cine': 'cine', 'gimnasio': 'gimnasio', 'regalos': 'recuerdos zakka manos cienyen', 'flores': 'flores', 'sake': 'sake', 'templo': 'recuerdos'}
SIEMPRE = 'konbini konbini koban manga mangacafe gacha garras karaoke ryokan sento inmobiliaria farmacia salon banco recuerdos libros flores basico izakaya barra sushi kissa wagashi gimnasio mascotas'.split() + (['konbini', 'capsula', 'donki', 'depachika', 'figuras', 'shonen', 'cartas', 'ritmo', 'maid', 'gatos', 'camara', 'cine', 'livehouse', 'mandala', 'purikura', 'monstruos', 'zapatillas', 'juku', 'yokocho'] if CIUDAD else ['dagashi', 'sake', 'manos', 'taiyaki', 'tete', 'soba'])
if ALDEA: SIEMPRE = 'konbini koban manga recuerdos sento inmobiliaria farmacia dagashi soba kissa flores libros'.split()[:9 if ID in ('oze', 'kamikochi') else 12]
PRIMERO = ('escuela', 'koban', 'farmacia', 'konbini', 'manga') if ALDEA else ()      # lo que no puede faltar en un pueblito
ESP = {'takoyaki': 'takoyaki takoyaki takoyaki okonomi okonomi karaage', 'matcha': 'matcha matcha matcha wagashi wagashi kimono kimono tete ryokan', 'miso': 'llamas llamas llamas luna sushi', 'chuka': 'chuka chuka chuka nabe', 'unagi': 'unagi unagi unagi udon', 'tonkotsu': 'cabinas cabinas cabinas taberna taberna', 'okonomi': 'okonomi okonomi okonomi okonomi', 'oro': 'manos manos wagashi tete sushi kimono', 'sake': 'sake sake manos soba', 'soba': 'soba soba manos ryokan ryokan', 'udon': 'udon udon udon recuerdos', 'hida': 'yakiniku yakiniku sake sake manos',
       'onsen': 'ryokan ryokan ryokan sento sento soba', 'cangrejo': 'sento sento sento sento ryokan ryokan sushi nabe', 'gatos': 'gatos gatos barra barra', 'sushi': 'sushi sushi sushi cinta manos', 'mar': 'curry helados sushi recuerdos', 'escalera': 'kissa kissa manga taiyaki', 'lago': 'unagi soba sento sake', 'humedal': 'soba ryokan', 'torii': 'recuerdos recuerdos okonomi okonomi wagashi taiyaki manos sushi ryokan', 'bambu': 'matcha matcha matcha kimono kimono tete wagashi manos recuerdos soba', 'alpes': 'ryokan ryokan curry kissa', 'pesca': 'sushi sushi sake', 'gohei': 'soba manos taiyaki ryokan', 'negi': 'soba soba manos ryokan', 'leche': 'helados kissa manos ryokan'}[C['especial']].split()
KON = [('Familia 24', 'ファミリア24', '20b080', ['20b080', 'ffffff', '2060d0']), ('Siete Lunas', 'セブンムーン', 'ff7a10', ['ff7a10', '20a050', 'e01020']), ('Leche Azul 24', '青牛乳24', '2f80e0', ['2f80e0', 'ffffff', '2f80e0'])]
V = []
try: O = json.load(open(f'{AQUI}/osm/{ID}.json'))['locales']; Z = json.load(open(f'{AQUI}/autos/{ID}.json'))
except FileNotFoundError: O, Z = [], dict(FOCO=[(0, 0)])
FO = Z['FOCO']; TOPE = 54 if CIUDAD else 17 if ALDEA else 32
usado, cuenta, nombres = [], collections.Counter(), set()


def pone(tema, x, n):
    tipo, w, d, col, nom, jp = T[tema]; k = cuenta[tema]; cuenta[tema] += 1; o = {}
    for _ in range(60):
        p, j = C['palabra'] if k == 0 else R.choice(PAL)
        if nom.format(p=p) not in nombres: break
    no, ja = nom.format(p=p), jp.format(j=j); nombres.add(no)
    if tema == 'konbini': a, b, col, fr = KON[k % 3]; no, ja, o = f'{a} {C["nombre"]}' + ('' if k < 3 else f' {k // 3 + 1}'), b, dict(franjas=fr)
    if tema == 'koban': no, ja = f'Kōban de {C["nombre"]}', C['jp'] + '交番'
    if tema == 'escuela': no, ja = f'Escuela de {C["nombre"]}', C['jp'] + '学校'
    if tema in CALDO and tipo == 'ramen': o['caldo'] = CALDO[tema]
    V.append(dict(tipo=tipo, tema='barra' if tema == 'sushi' else tema, nombre=no, jp=ja[:9], x=round(x, 1), n=round(n, 1), w=w if CIUDAD or tema == 'escuela' else min(w, 9), d=d if CIUDAD or tema == 'escuela' else min(d, 11), color=col, **o)); usado.append((x, n))


libres = [l for l in O if abs(l[1]) < 440 and abs(l[2]) < 380 and l[0] in RUB and (l[3] is None or l[3] <= 0)]; R.shuffle(libres)
def lugar(tema):
    q = [l for l in libres if tema in RUB[l[0]].split() and all(math.dist(l[1:3], u) > 9 for u in usado)]
    if q: l = q[0]; libres.remove(l); return l[1], l[2]
    q = [l for l in libres if all(math.dist(l[1:3], u) > 12 for u in usado)]
    if q and R.random() < .6: return q[0][1] + R.uniform(-9, 9), q[0][2] + R.uniform(-9, 9)
    f = R.choice(FO); return f[0] + R.gauss(0, 65), f[1] + R.gauss(0, 65)
for t in (['escuela'] if C.get('escuela') else []) + ESP + SIEMPRE:
    if t in T: pone(t, *lugar(t))
while len(V) < TOPE and libres:
    l = libres.pop(0)
    if any(math.dist(l[1:3], u) < 9 for u in usado): continue
    c = RUB[l[0]].split(); t = min(c, key=lambda t: cuenta[t] + R.random())
    if cuenta[t] < 5: pone(t, l[1], l[2])
