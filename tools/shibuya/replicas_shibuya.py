"""Cuadras de Shibuya copiadas de fotos libres (lista en LEEME.md). Coordenadas locales: x este, y norte, z sobre la vereda. Nombres inventados."""
import functools, math
import numpy as np
from replica_dibujos import *


def frente_q(R):
    """Torre de vidrio de la esquina noroeste: cuerpo curvo oscuro con pantalla, costados claros, corona de reticulado y bar con letras blancas."""
    so = R.frente((-30.2, 42.4), (-15.6, 28.3)); n0 = np.array([-15.6, 28.3]); n1 = np.array([1.3, 30.3]); q = [tuple(n0 + (n1 - n0) * k + np.array([.12, -.99]) * 1.5 * 4 * k * (1 - k)) for k in np.linspace(0, 1, 7)]
    s = R.frente(*q); e = R.frente((1.3, 30.3), (5.3, 49.3)); top = 51.6
    def logo(w, h): return lets(w, h, 'Q-FLAT', 'dfe4ea', '30343e', 'righteous', .7)
    for f in (so, e):
        f.piel(14, 43, 'vidrio', (9.6, 14.5), col='f4f6f8'); f.piel(43.6, top, 'vidrio', (9.6, 14.5), col='c9ced6'); f.caja(0, f.L, 42.9, 43.6, 0, .5, col='d5d9df')
        for k in range(1, int(f.L / 1.6)): f.caja(k * f.L / int(f.L / 1.6) - .07, k * f.L / int(f.L / 1.6) + .07, 14, top, 0, .28, col='eef0f3')
    s.piel(14, 43, 'vidrio_negro', (9.0, 14.5)); s.caja(0, s.L, 42.9, 43.7, 0, .5, col='d5d9df')
    for k in range(13): s.caja(k * s.L / 12 - (.05 if k else 0), k * s.L / 12 + .05, 14, top + .5, 0, .24, col='c8ced6')
    s.piel(43.7, top, 'cercha', (4.4, 3.95), col='c6ccd6')
    def cola(w, h):
        L = Lienzo(w, h, 'e0121e', 1.); L.poli([(0, .8), (.35, .62), (.7, .84), (1, .66), (1, .78), (.7, .96), (.35, .74), (0, .92)], 'ffffff'); return L.txt('Cola Akai', .5, .4, .56, 'ffffff', 'lobster', giro=5)
    s.cartel(s.L * .47, 47.8, 15.2, 6.6, 'q_cola', cola, d=.5, luz='ff5040')
    s.cartel(s.L - 2.6, 43.3, 4.2, .95, 'q_nombre', logo, d=.55)
    s.pantalla(s.L * .5, 33.2, 13.4, 9.6, d=.55)
    def tele(w, h): L = Lienzo(w, h, '141826', 1.); return L.txt('赤い夜ニュース　渋谷は今夜もにぎやか　明日は晴れ、夜は星がきれいです', .5, .5, .62, 'fff2c8', 'punto', ancho=.98)
    s.cartel(s.L * .5, 25.6, 16.2, 1.5, 'q_tele', tele, d=.4, px=56)
    def panel3(w, h): L = Lienzo(w, h, ('283250', '0f1424'), 1.); L.pega(cara(7), 0, 0, .3, 1); L.pega(cara(2), .7, 0, 1, 1); return L.txt('夜空フェス', .5, .36, .3, 'ffd45a', 'reggae', ancho=.38).txt('7.7 SAT', .5, .7, .2, 'ffffff', 'righteous', ancho=.36)
    s.cartel(s.L * .5, 21.3, 11.5, 5.2, 'q_led2', panel3, d=.42, luz='9ab0ff')
    # base: balcon, bar de dos pisos y vigas inclinadas a la vista
    for f, nom in ((so, 0), (s, 1), (e, 2)):
        f.piel(13.0, 16.4, 'ventanas', (9, 2.2), d=.02); f.caja(0, f.L, 12.5, 13.1, 0, 1.0, col='d9d2c2'); f.piel(9.0, 12.5, 'vidrio', (9, 7)); f.piel(5.4, 9.0, 'cafe', (9.4, 3.5), e=1.); f.caja(0, f.L, 8.8, 9.2, 0, .45, col='c9cdd5'); f.caja(0, f.L, 4.5, 5.4, 0, .6, col='4a4e5a')
        N = max(2, round(f.L / 5))
        for k in range(N):
            a, b = f.L * k / N + .3, f.L * (k + 1) / N - .3; m = (a + b) / 2
            for x, y in ((a, m), (b, m)): R.viga((*f.p(x, .45), f.g + 9.2), (*f.p(y, .45), f.g + 12.5), .38, 'dfe3e8')
        f.cartel(f.L * (.5 if nom != 1 else .42), 10.0, min(f.L * .62, 11), 1.15, 'q_cafe', P(lets, t='HOSHI COFFEE', fondo='3a4250', c='ffffff', f='negra', alto=.74), d=.6)
    s.cartel(s.L - 4.0, 10.6, 5.6, 3.4, 'q_led3', P(anuncio, i=6, t='新曲', fondo=('ff9ac8', '7a4ae0'), c='ffffff', sub='配信中'), d=.7)
    s.cartel(s.L - 2.6, 7.9, 4.6, 1.2, 'q_libros', P(placa, t='TSUBAYA', fondo='2e333e', c='ffffff', f='righteous', alto=.6), d=.75)
    def simi(w, h):
        L = Lienzo(w, h, ('ffe23a', 'ffb81e'), .8); L.pega(cara(10), 0, .3, 1, .84); L.txt('マグロ先生', .5, .13, .12, 'ffffff', 'pop', borde='1a4ab0', g=.12).txt('TOKYO', .5, .25, .08, 'e0242a', 'bungee'); return L.caja(0, .84, 1, 1, '1a56b0').txt('渋谷で会おう！', .5, .92, .07, 'ffffff', 'pop')
    so.cartel(so.L * .5, 31, 6.4, 13.5, 'q_simi', simi, d=.3); e.cartel(e.L * .36, 31, 6.4, 13.5, 'q_simi', d=.3)
    e.piel(14, 38, 'panel', (4.8, 4.8), u0=e.L * .72, col='3c414c', d=.3); e.cartel(e.L * .86, 33, 3.6, 4.6, 'q_globo', lambda w, h: Lienzo(w, h, '3c414c', .1).disco(.5, .36, .33, 'e8e8ea', luz=.6).poli([(.4, .6), (.6, .6), (.46, .74)], 'e8e8ea').txt('TSUBAYA', .5, .86, .13, 'ffffff', 'righteous', luz=.7), d=.36)


def esquina_libros(R):
    """Manzana triangular frente a la torre: frutas (blanca y verde), monja, farmacia roja y la esquina redonda con pantalla, libreria y la cartelera azul y verde."""
    a = R.frente((-67.3, 21.4), (-53.2, 22.98)); b = R.frente((-53.2, 22.98), (-46.0, 23.79)); c = R.frente((-46.0, 23.79), (-41.2, 24.2), (-38.4, 24.9), (-36.2, 26.4), (-34.8, 28.7), (-34.9, 31.2), (-36.5, 33.4)); n = R.frente((-36.5, 33.4), (-58.6, 54.0)); top = 29.9
    # frutas y consultorios: tres pisos de ventanas con antepecho verde
    a.piel(4.6, top, 'panel', (4.8, 4.8), col='f2efe6')
    for k, z in enumerate((6.2, 10.2, 14.2)):
        a.piel(z + .9, z + 2.9, 'ventanas', (8, 2), u0=.8, u1=a.L - 2.6, d=.05); a.caja(.3, a.L - 2.2, z - .35, z + .35, 0, .5, col='2f8a66')
        a.cartel(5.2, z + .75, 7.2, .8, f'l_clin{k}', P(placa, t=['ジャスミンクリニック', '渋谷スマイル歯科', '英会話スクール'][k], fondo='f4f6f2', c=['c04a7a', '2f7a5a', '2a4a9a'][k], f='redonda', alto=.66), d=.12)
    def fruta(w, h):
        L = Lienzo(w, h, 'e9e4d6', .1); L.disco(.12, .42, .3, None, borde='2c7a58', g=.06, luz=.7).txt('村', .12, .42, .36, '2c7a58', 'serif', luz=.7).txt('東村', .36, .42, .5, '2c7a58', 'serif', luz=.7)
        for x, y, q in ((.66, .42, 'd8263a'), (.76, .46, 'e6e0a0'), (.86, .3, '6a4a9a'), (.90, .36, '6a4a9a'), (.88, .48, '6a4a9a'), (.93, .5, '6a4a9a')): L.disco(x, y, .17 if x < .8 else .1, q, borde='2c5a48', g=.02, luz=.7)
        return L.txt('FRUITS PARLOR', .36, .1, .11, '2c7a58', luz=.5).txt('高級フルーツ・フルーツパーラー', .5, .86, .15, 'b0303a', luz=.6)
    a.cartel(5.9, 20.4, 11.2, 3.6, 'l_fruta', fruta, d=.2)
    def disco(w, h):
        L = Lienzo(w, h, ('ff6aa8', 'e02a7a'), .9)
        for k in range(12): L.linea([(0, .1 + k * .09), (.4, .02 + k * .1), (1, .12 + k * .09)], 'ff8abc', .012)
        L.pega(cara(3), .56, 0, .98, 1); return L.txt('NEW SONG', .28, .3, .2, 'ffffff', 'lobster', ancho=.5).txt('夏色メロディ', .28, .62, .2, 'fff4a0', 'pop', ancho=.5)
    a.cartel(6.0, 26.4, 11.6, 6.8, 'l_disco', disco, d=.7, luz='ff80b0')
    for k in range(5): R.viga((*a.p(1.4 + k * 2.4, .1), a.g + 22.8), (*a.p(1.4 + k * 2.4, 1.6), a.g + 22.5), .12, '7a7e88')
    a.cartel(12.6, 22.2, 2.5, 12.6, 'l_monja', P(verti, t='もんじゃ', fondo='f6f3ea', c='141418', f='potta', ancho=.96, borde='3a3a40'), d=.9, luz='fff0d0')
    a.cartel(12.6, 11.2, 1.3, 6.6, 'l_okono', P(verti, t='お好み焼もんじゃ', fondo='f29ab0', c='7a1430', ancho=.8), d=.5)
    a.cartel(2.2, 5.2, 4.2, 1.2, 'l_toldo1', P(placa, t='うえ川', fondo='fbfaf4', c='1a1a1e', f='pincel', alto=.8), d=.4)
    # farmacia roja
    b.piel(4.6, top, 'celosia', (4, 4), col='5a5e6c'); b.caja(.5, b.L - .3, 6.4, 19.2, 0, .45, 'panel', 'e2452e', uv=(0, 0, 1, 1))
    def kusuri(w, h): return Lienzo(w, h, 'e2452e', .35).txt('クスリ', .5, .5, .8, 'ffffff', 'dela', luz=.95, giro=8)
    b.cartel(3.4, 12.4, 5.6, 3.6, 'l_kusuri', kusuri, d=.55, luz='ff6a50'); b.cartel(3.4, 8.2, 4.6, 1.3, 'l_kusuri2', P(placa, t='くすり・化粧品', fondo='ffe23a', c='d2202a', alto=.7), d=.6)
    def ondas(w, h):
        L = Lienzo(w, h, '2c62c8', .8)
        for k in range(26): L.linea([(0, k * .04), (.25, k * .04 + .015), (.5, k * .04), (.75, k * .04 - .015), (1, k * .04)], '7ab0f2', .012)
        return L.caja(.24, .03, .76, .97, 'd8303a').col('五千里薬品', .5, .05, .95, .46, 'ffe9b0', 'serif', borde='6a1018', g=.05)
    b.cartel(3.4, 24.6, 5.0, 9.6, 'l_ondas', ondas, d=.7, luz='7090ff')
    b.caja(0, b.L, 4.5, 5.6, 0, 1.4, col='d8382c')
    # esquina redonda
    c.piel(4.6, 13.8, 'panel', (3.2, 3.1), col='6e737f'); c.piel(23.8, top, 'chapa', (3.6, 6), col='eceef0'); c.caja(0, c.L, top - .5, top + .1, 0, .3, col='b8bcc6')
    c.caja(.2, c.L - .2, 21.2, 23.8, 0, .75, col='c8106a', e=.5); c.cartel(c.L * .46, 22.5, 7.0, 1.6, 'l_ginten', P(lets, t='Ginten', fondo='c8106a', c='ffffff', f='redonda', alto=.95, base=.6), d=.85)
    c.caja(.2, c.L - .2, 13.6, 14.6, 0, .7, col='c8106a', e=.5); c.cartel(c.L * .46, 14.1, 5.0, .8, 'l_vision', P(lets, t='Ginten Vision', fondo='c8106a', c='ffffff', f='redonda', alto=.8, base=.6), d=.78)
    R.arte('l_curva', 640, 1024, lambda w, h: cuadros(w, h, P(anuncio, i=1, t='データ無制限', fondo=('ff3a9a', 'c8106a'), c='ffffff', sub='月々 990 円から'), concierto, P(anuncio, i=5, t='最強プラン', fondo=('e8f2ff', '9ac0f0'), c='c8106a', lado=-1, sub='どこよりも安い'), P(anuncio, i=8, t='夜桜ライブ', fondo=('2a1a5a', 'e070b0'), c='fff0f8', sub='今夜 20:00')))
    c.caja(.2, c.L - .2, 14.6, 21.2, 0, .6, 'l_curva', e=2., uv=(0, 0, 1, .25), canto='1c1e28'); R.luz(c.p(c.L * .5, 7), 'ff9ad0', 1.4, 14)
    def dnn(w, h): return Lienzo(w, h, ('ffd83a', 'ffc21e'), .75).pega(cara(9, .1, 0, .8, .8), .03, .02, .97, .74).caja(0, .74, 1, 1, 'f8f8f8').txt('DNN', .5, .87, .2, '141418', 'negra')
    c.caja(2.2, 5.0, 7.4, 13.2, 0, .25, col='23252d'); c.cartel(7.6, 10.4, 5.0, 5.9, 'l_dnn', dnn, d=.45, luz='ffe080')
    c.cartel(5.4, 6.1, 8.4, 1.8, 'l_libros', P(placa, t='大星堂書店', fondo='fdfdfb', c='1c5ab8', f='sans', alto=.8, borde='1c5ab8'), d=.5, luz='c0d8ff')
    def azulverde(w, h):
        L = Lienzo(w, h, '1a5cb8', .75); L.caja(0, .5, 1, 1, '2f9e4a'); L.caja(0, .487, 1, .513, 'f4f4f4')
        for k in range(1, 9): L.linea([(k / 9, 0), (k / 9, 1)], mez('1a5cb8', '000000', .12) if 0 else '2a68be', .002)
        return L.txt('Hoshimitsu', .5, .26, .2, 'ffffff', 'righteous').txt('シップマン', .5, .75, .24, 'ffffff', 'rock')
    f = R.frente((-46.0, 24.6), (-36.0, 25.7), tapa=False); f.valla(5.2, top + 1.3, 10.4, 12.4, 'l_azulverde', azulverde, d=-1.0, luz='80c0ff')
    def ryu(w, h, i): L = Lienzo(w, h, ('3aa0d0', '3aa0d0') if i == 0 else ('e06a86', 'e06a86'), .75); return L.txt('のど、直接、うるおう', .5, .12, .07, 'ffffff').txt('龍角飴', .5, .36, .24, 'ffffff', 'rock').txt('ダイレクト', .5, .64, .2, 'ffffff', 'rock').txt('スティック ' + ('ミント' if i == 0 else 'ピーチ'), .5, .84, .08, 'ffffff')
    for k in (0, 1): f2 = R.frente((-66.5, 23.6), (-52, 25.2), tapa=False); f2.valla(3.6 + k * 6.0, top + 1.6, 5.95, 7.6, f'l_ryu{k}', P(ryu, i=k), d=-6.5)
    # costado que da a la peatonal
    n.piel(4.6, top, 'chapa', (4.8, 8), col='c4c9d2'); 
    for k in range(5): n.piel(8 + k * 4.2, 9.6 + k * 4.2, 'tira', (6, 1.6), u0=9 + (k % 2) * 3, u1=27, d=.04)
    n.bandera(1.6, 19.5, 1.7, 11, 'l_kusnar', P(verti, t='クスリのことなら五千里', fondo='d8482a', c='ffe9a0', ancho=.8), luz='ff9060'); n.bandera(4.8, 11.5, 1.5, 7.4, 'l_edif', P(verti, t='大星堂商事ビル', fondo='2a6ac0', c='ffffff', borde='ffffff'), luz='90b8ff')
    for k, (t, q, cc) in enumerate((('焼肉', 'c8202a', 'ffffff'), ('B2F', '1c6a4a', 'ffffff'), ('ダーツ', '2a2c36', 'ffd84a'), ('カラオケ', 'd81e5a', 'ffffff'), ('居酒屋', 'f2ead8', '9a1c20'), ('占い', '6a3aa0', 'ffe6ff'), ('古着', 'f0b02a', '3a2410'))): n.bandera(8.5 + k * 2.9, 8.6 + (k * 5 % 3) * 1.6, 1.25, 4.2 + (k % 3) * 1.2, f'l_n{k}', P(verti, t=t, fondo=q, c=cc, f=['dela', 'righteous', 'rock', 'dela', 'pincel', 'maru', 'pop'][k], ancho=.86), luz=q)


def torre_nc(R):
    """Torre blanca con el logo redondo, edificio de lamas oscuras adelante y la perfumeria amarilla."""
    s = R.frente((-94.4, 23.8), (-73.0, 19.95)); e = R.frente((-73.0, 19.95), (-69.6, 52.0)); top = 51.8
    s.piel(4.6, top, 'chapa', (4.8, 9.5), u1=8.4, col='f0f0ee'); s.piel(29, top, 'chapa', (4.4, 9.5), u0=8.4, col='f0f0ee'); e.piel(4.6, top, 'chapa', (4.8, 9.5), col='eeeeec')
    def logo(w, h): L = Lienzo(w, h, 'eeeeec', .1); return L.disco(.5, .5, .48, 'c8283a', luz=.6).disco(.5, .5, .46, 'f6f6f6', luz=.7).disco(.5, .5, .43, '2a2f7c', luz=.6).txt('NC', .47, .52, .42, 'ffffff', 'redonda', luz=.95).disco(.72, .4, .07, 'e0342a', luz=.9)
    for f, u in ((s, 15), (e, 6.5)): f.cartel(u, 45.6, 9.4, 9.4, 'n_logo', logo, d=.12)
    def duo(w, h): return Lienzo(w, h, 'fafafa', .6).disco(.4, .42, .3, '2f9a5a').disco(.6, .42, .3, 'f0a83a').txt('duocard', .5, .85, .16, '22242e')
    for f, u in ((s, 12), (e, 3.6)): f.cartel(u, 38.6, 4.2, 2.8, 'n_duo', duo, d=.2); f.cartel(u + 5.6, 38.6, 4.2, 2.4, 'n_vita', P(placa, t='VITA', fondo='fafafa', c='1a2f8a', f='negra', alto=.6), d=.2)
    s.caja(0, s.L, 36.4, 36.7, 0, .15, col='2a2c34'); e.caja(0, 13, 36.4, 36.7, 0, .15, col='2a2c34')
    s.cartel(6.4, 24, 2.3, 9.5, 'n_sushi', P(verti, t='くろ寿司', fondo='f4f0e6', c='1a1a1e', f='pincel', ancho=.95), d=.3); s.cartel(6.4, 17.2, 2.3, 2.6, 'n_7f', P(placa, t='7F', fondo='15161c', c='ffffff', alto=.6), d=.3)
    # edificio de lamas
    s.caja(8.6, 15.4, 4.6, 29.6, 0, 1.0, col='4a4f5c')
    for k in range(6): s.piel(6.2 + k * 4, 8.6 + k * 4, 'ventanas2', (7, 2.4), u0=8.8, u1=15.2, d=1.04); [s.caja(8.4, 15.6, z, z + .22, 1.0, 1.75, col='7e8494') for z in (5.0 + k * 4, 5.45 + k * 4, 5.9 + k * 4)]
    s.caja(15.4, s.L, 14.6, 29.6, 0, .8, 'panel', 'd8d4ca')
    def van(w, h): return Lienzo(w, h, ('f4a090', 'ee8a80'), .7).disco(.5, .16, .3, 'ffffff', ey=.7).txt('夜', .5, .16, .13, '22242e', 'reggae').txt('ビレッジ', .5, .33, .08, 'ffffff', 'rock').col('B1F-8F', .5, .42, .95, .5, 'ffffff', 'righteous')
    s.cartel(18.4, 23.4, 3.2, 10.4, 'n_village', van, d=1.0)
    def yaku(w, h): return Lienzo(w, h, 'ffd92a', .85).caja(0, 0, 1, .16, '1c3f9a').txt('Matsumori Kiko', .5, .08, .09, 'ffffff').caja(.2, .24, .8, .62, 'fff6c8').txt('薬', .5, .43, .36, 'd82230', 'sans').txt('マツモリ', .5, .8, .17, '1a1a1e', 'pincel')
    s.cartel(18.4, 9.6, 5.6, 9.6, 'n_yaku', yaku, d=1.1, luz='ffe070')
    for k in range(6): e.piel(6.0 + k * 4.4, 8.2 + k * 4.4, 'ventanas', (8, 2.2), u0=11, u1=e.L - 1, d=.04)


def esquina_pantalla(R):
    """Edificio curvo de la plaza (sudoeste): pantalla curva gigante en la azotea y un negocio distinto en cada piso."""
    e = R.frente((-45.1, -54.4), (-42.3, -40.3)); s = R.frente((-42.3, -40.3), (-38.4, -20.6), (-46.8, -10.7)); n = R.frente((-46.8, -10.7), (-62.6, -10.0)); top = 31.0; q = 20.08      # q = donde dobla la ochava
    s.piel(4.6, top, 'panel', (4.8, 4.8), col='e4e4e2')
    def rot(k, t, fondo, c, f, izq=None, **a):
        def g(w, h):
            L = Lienzo(w, h, fondo, .85)
            if izq: L.caja(0, 0, .16, 1, '1c1e26').txt(izq, .08, .5, .5, 'ffffff', 'negra', ancho=.14)
            return L.txt(t, .58 if izq else .5, .5, a.get('alto', .66), c, f, ancho=.8 if izq else .94, **{x: y for x, y in a.items() if x != 'alto'})
        return g
    tramos = ((3.4, q - .3), (q + .3, s.L - 2.9))
    pisos = ((29.9, 1.5, (('しゃぶしゃぶ食べ放題', 'fbf8ee', 'a01c24', 'serif', None),) * 2), (27.6, 2.8, (('しゃぶ蔵', 'fbf8ee', 'b8202c', 'pincel', '9F'), ('しゃぶ蔵', 'fbf8ee', 'b8202c', 'pincel', None))), (24.5, 2.8, (('プライス', '9c1822', 'ffc83a', 'rock', None), ('コンタクト', '9c1822', 'ffc83a', 'rock', None))),
             (22.0, 1.5, (('Caféレストラン ゲスト', 'd42030', 'ffffff', 'sans', None),) * 2), (19.7, 2.6, (('ゲスト', '8a1420', 'ffffff', 'dela', '7F'), ('ゲスト', '8a1420', 'ffffff', 'dela', None))), (17.8, 1.1, (('英会話エオン', '3a8ad8', 'ffffff', 'redonda', '6F'), ('英会話エオン', '3a8ad8', 'ffffff', 'redonda', None))))
    for z, h, ts in pisos:
        for k, (a, b) in enumerate(tramos): t, fo, c, f, iz = ts[k]; w = b - a; s.cartel((a + b) / 2, z, w, h, f'p_{int(z)}_{k}', rot(k, t, fo, c, f, iz), d=.32)
    s.piel(14.4, 17.0, 'ventanas', (8, 2.6), u0=3.2, u1=s.L - 2.8, d=.05); s.piel(9.4, 14.2, 'vidrio_negro', (8, 9.6), u0=3.2, u1=s.L - 2.8, d=.05); s.caja(0, s.L, 14.1, 14.6, 0, .35, col='8a8e98')
    s.piel(4.8, 9.2, 'cafe', (8, 3.6), u0=2.6, u1=s.L - 2.2, d=.08, col='ffe2a0', e=1.); s.caja(0, s.L, 8.9, 9.4, 0, .5, col='d9a62c'); s.caja(0, 2.6, 4.6, 9.4, 0, .4, 'persiana', 'f2b630'); s.caja(s.L - 2.2, s.L, 4.6, 9.4, 0, .4, 'persiana', 'f2b630')
    for u in (11, q + 5): s.cartel(u, 11.7, 5.4, 1.6, 'p_cafe', P(lets, t="CAFÉ L'OCÉANE", fondo='2a2520', c='ffe9c0', f='kaisei', alto=.6), d=.3)
    s.cartel(1.7, 24, 2.2, 13.5, 'p_vert', P(verti, t='年中無休24時間', fondo='15356a', c='ffffff', ancho=.8), d=.35)
    s.cartel(s.L - 1.4, 19.3, 2.6, 19.6, 'p_idol', lambda w, h: retratos(w, h, 1, 7, 2, ('8ad0f0', 'f0a0c8')), d=.5, luz='c0e0ff')
    # la pantalla curva de la azotea
    A, C, B = np.array([-42.9, -43.0]), np.array([-36.2, -17.2]), np.array([-49.5, -9.0]); f = R.frente(*[tuple((1 - k) ** 2 * A + 2 * k * (1 - k) * C + k * k * B) for k in np.linspace(0, 1, 13)], tapa=False, g=s.g)
    R.arte('p_ancha', 1024, 1024, PANTALLA)
    f.valla(f.L / 2, 33.0, f.L - .6, 12.6, 'p_ancha', d=.9, e=2., curva=True, uv=(0, 0, 1, .25))      # un cuarto del dibujo: el cuadro del momento
    for k in range(9): u = f.L * (k + .5) / 9; R.viga((*f.p(u, .3), f.g + 30.6), (*f.p(u, .3), f.g + 33.0), .28, '8a8e9a'); R.viga((*f.p(u, -2.6), f.g + 30.6), (*f.p(u, .4), f.g + 40), .2, '9a9eaa')
    R.luz(f.p(f.L / 2, 10), 'd8f0ff', 2.6, 24)
    # ala sur: marco rojo, telon celeste y pantalla negra arriba
    e.piel(4.6, top, 'panel', (3.6, 4.4), col='c8ccd2')
    for k in range(6): e.caja(.4, 5.4, 6.0 + k * 4.1, 9.4 + k * 4.1, 0, .22, col='d2323a'); e.piel(6.5 + k * 4.1, 8.9 + k * 4.1, 'ventanas2', (5, 2.4), u0=.8, u1=5.0, d=.26)
    def ojo(w, h): return Lienzo(w, h, ('f6f6f4', 'f6f6f4'), .8).caja(0, 0, 1, .09, 'c8303a').txt('当ビル5F', .5, .045, .05, 'ffffff').disco(.5, .2, .24, '2a9ad0', ey=.8).disco(.55, .2, .12, 'f6f6f4').txt('eyetown', .5, .34, .06, '3a4a5a', 'redonda').caja(0, .4, 1, 1, '2a9ad0').col('コンタクトの', .7, .42, .8, .3, 'ffffff').col('アイタウン', .3, .5, .97, .36, 'ffffff')
    e.cartel(9.6, 18.6, 5.6, 22, 'p_ojo', ojo, d=.4, luz='80d0ff'); e.valla(7.2, 32.4, 13.2, 11.5, 'p_flat', P(anuncio, i=9, t='感動を、もう一度', fondo=('05060c', '1a3a5a'), c='ffffff', f='kaisei', sub='Nebula+ で配信中'), d=.6, luz='90c0ff')
    n.piel(4.6, top, 'panel', (4.8, 4.8), col='dcdcda'); [n.piel(6.4 + k * 4.1, 8.8 + k * 4.1, 'ventanas', (8, 2.4), u0=3.4, u1=n.L - .6, d=.05) for k in range(6)]
    n.cartel(1.7, 18.8, 2.8, 22, 'p_rojo', lambda w, h: Lienzo(w, h, 'e02a34', .75).pega(cara(10), .06, .3, .94, .74).txt('17', .5, .08, .06, 'ffffff', 'negra').col('野球って', .5, .12, .29, .5, 'ffffff', 'dela').txt('イチナナで、', .5, .8, .03, 'ffffff').txt('叶えよう。', .5, .86, .03, 'ffffff'), d=.5, luz='ff8080')


def iman(R):
    """Tienda de la esquina nordeste: ala blanca con rajas de vidrio, torre redonda con telon, cuerpo de vidrio azul con el panel de la pantalla y la columna de financieras."""
    o = R.frente((35.5, 65.4), (26.9, 24.6)); r = R.frente((26.9, 24.6), (26.0, 21.6), (25.9, 19.6), (26.8, 17.7), (28.4, 16.1), (30.0, 14.6)); v = R.frente((30.0, 14.6), (33.6, 11.2), (41.8, 10.45)); m = R.frente((41.8, 10.45), (49.4, 9.8)); top = 41.4
    # ala blanca
    o.piel(8.6, 31, 'panel', (5.0, 5.0), col='f4f4f2'); o.piel(31.4, top, 'vidrio_azul', (10, 10)); o.caja(0, o.L, 30.8, 31.4, 0, .5, col='d8d8d6')
    for z, segs in ((27.6, ((3, 17), (22, 34))), (23.8, ((1, 12), (20, 30))), (20.0, ((5, 19), (24, 33))), (16.2, ((2, 9), (15, 28))), (12.6, ((0, 14), (18, 24)))):
        for a, b in segs: o.piel(z, z + 1.05, 'tira', (6, 1.05), u0=a, u1=b, d=.05)
    for k in range(14): a = o.L * k / 14; b = o.L * (k + 1) / 14; R.viga((*o.p(a + .1, .3), o.g + (31.5 if k % 2 else 34.8)), (*o.p(b, .3), o.g + (34.8 if k % 2 else 31.5)), .16, '6a6e7a')
    for z in (31.6, 34.8): R.viga((*o.p(.1, .3), o.g + z), (*o.p(o.L - .1, .3), o.g + z), .18, '6a6e7a')
    for u in (36.4, 38.6): o.caja(u, u + .22, 9.5, 33, 0, .8, col='b8bac2')
    for k in range(9): o.caja(36.4, 38.8, 10.5 + k * 2.5, 10.7 + k * 2.5, 0, .8, col='c6c8d0')
    def cabina(w, h):      # letras rojas de la marca
        return Lienzo(w, h, 'f4f4f2', .1).txt('JISHAKU', .5, .4, .62, 'e8402c', 'bungee', borde='3a1a20', g=.07, luz=1.).txt('渋谷の磁石', .5, .85, .2, 'e8402c', luz=.8)
    o.cartel(35.6, 10.0, 7.0, 2.5, 'i_rojo', cabina, d=.4, luz='ff6040')
    for k in range(int(o.L / 3)):
        a = k * 3.0 + .3
        for x, y in ((a, a + 1.4), (a + 2.8, a + 1.4)): R.viga((*o.p(x, .25), o.g + 8.4), (*o.p(y, .25), o.g + 5.2), .3, 'e2e4e8')
    o.caja(0, o.L, 8.2, 8.7, 0, .5, col='e6e6e4'); o.piel(4.6, 8.2, 'ventanas2', (8, 3.4), d=.03)
    # torre redonda
    r.piel(8.6, 35.5, 'panel', (3.2, 4.4), col='fafaf8'); r.caja(0, r.L, 35.2, 35.9, 0, .5, col='e2e2e0'); r.piel(31.0, 32.6, 'tira', (6, 1.6), d=.05)
    for z in (13, 18, 23.5, 28): r.piel(z, z + 1.2, 'tira', (4, 1.2), u1=1.5, d=.06)
    def telon(w, h): return Lienzo(w, h, ('9ad4f4', '5aa8e0'), .8).txt('A ｜ Y', .5, .1, .07, '1a2434', 'kaisei').txt('AKAI YORU', .5, .19, .03, '1a2434', 'kaisei').pega(cara(4, .05, 0, .9, .95), 0, .26, 1, .64).pega(cara(7, .05, 0, .9, .95), 0, .64, 1, 1.)
    r.cartel(r.L * .55, 20.4, 7.4, 18.6, 'i_telon', telon, d=.35, px=30, luz='a0d8ff')
    for k in range(7): u = r.L * k / 6; R.viga((*r.p(min(u, r.L - .01), .3), r.g + 35.9), (*r.p(min(u, r.L - .01), .3), r.g + 39.4), .16, '6a6e7a')
    for z in (37.6, 39.4): [R.viga((*r.p(r.L * k / 6 + .001, .3), r.g + z), (*r.p(r.L * (k + 1) / 6 - .001, .3), r.g + z), .16, '6a6e7a') for k in range(6)]
    # cuerpo de vidrio azul y panel gris de la pantalla
    v.piel(12.4, top, 'vidrio_azul', (9.6, 9.6)); p = v.c[1]; L = v.L - p; f = R.frente((33.0, 10.5), (42.0, 9.7), g=v.g)
    f.caja(0, f.L, 12.8, 34.6, -.6, 1.5, 'panel', '4a4d56', canto='34363e')
    def marca(w, h): return Lienzo(w, h, '3e4149', .05).poli([(.36, .06), (.44, .06), (.5, .2), (.56, .06), (.64, .06), (.54, .4), (.46, .4)], 'ff8a5a', luz=1.).txt('JISHAKU', .5, .62, .3, 'ff7a4a', 'bungee', borde='fff0e0', g=.05, luz=1.).txt('SHIBUYA', .5, .9, .1, 'ffd0a0', luz=.9)
    f.cartel(f.L * .5, 30.2, 5.6, 4.6, 'i_marca', marca, d=1.6, luz='ff9060'); f.pantalla(f.L * .5, 20.6, 7.4, 6.6, d=1.65)
    def stella(w, h): L = Lienzo(w, h, '28a8dc', .9); L.txt('STELLA', .5, .07, .1, 'ffffff', 'righteous').txt('STELLA', .5, .94, .09, 'ffffff', 'righteous'); return L.pega(concierto(400, 220).im, .06, .15, .94, .87)
    v.caja(0, v.L, 11.9, 12.5, 0, .7, col='3a3d46'); v.piel(9.2, 12.0, 'cafe', (8, 3), e=.8, col='d8c8b0'); v.caja(0, v.L, 4.6, 9.2, 0, .25, 'panel', '3a3d46')
    k = R.frente((26.4, 17.9), (33.4, 11.0), g=v.g, tapa=False); k.caja(.3, k.L - .3, 5.0, 10.6, 0, .9, col='28a8dc'); k.cartel(k.L * .52, 7.8, 8.4, 5.2, 'i_stella', stella, d=1.05, luz='70d0ff')
    r.cartel(1.3, 8.2, 1.7, 6.6, 'i_castana', P(verti, t='天津甘栗', fondo='a8202a', c='fff2d8', f='sans', borde='fff2d8', y0=.14), d=.55, luz='ff8060')
    v.cartel(p + 3.6, 11.0, 4.4, 1.3, 'i_cafe', P(lets, t='KOHI & COFFEE', fondo='22201f', c='ffe2b8', f='zen', alto=.6), d=.5); v.cartel(p + 4.2, 7.0, 6.8, 1.4, 'i_coma', P(placa, t='夜カフェ・ケーキ', fondo='e0283c', c='ffffff', f='pop', alto=.66), d=.5)
    # columna blanca de financieras
    m.piel(4.6, top, 'panel', (3.6, 3.6), col='f2f2f0'); m.piel(12, 33, 'vidrio_azul', (4, 8), u1=2.3, d=.06)
    for i, (z, h, t, fo, c, f_) in enumerate(((38.4, 5.4, 'アカム', 'd8203a', 'ffffff', 'redonda'), (32.9, 5.2, 'レイカ', '5ab82e', 'ffffff', 'rock'), (28.2, 3.8, 'アイブル', 'f6f6f6', 'c02048', 'sans'), (18.0, 2.4, 'レイカ', '5ab82e', 'ffffff', 'rock'), (14.0, 2.4, 'WEST 駅前クリニック', 'f8f8f8', '1a1c2a', 'sans'), (10.4, 2.4, 'アカム', 'd8203a', 'ffffff', 'redonda'), (7.0, 2.4, 'プロミセ', 'ffd21e', '1a4ab0', 'dela'))): m.cartel(4.9, z, 4.8, h, f'i_f{i}', P(placa, t=t, fondo=fo, c=c, f=f_, alto=.5 if h > 3 else .68), d=.35, luz=fo if i in (0, 1, 5) else None)
    m.bandera(m.L - .3, 22, 1.3, 17, 'i_fila', lambda w, h: functools.reduce(lambda L, q: L.caja(0, q[0] / 6, 1, (q[0] + 1) / 6, q[2]).col(q[1], .5, q[0] / 6 + .008, (q[0] + 1) / 6 - .008, .72, q[3]), enumerate_((('レイカ', '5ab82e', 'ffffff'), ('WEST', 'f6f6f6', '1a1c2a'), ('駅前クリニック', '1a2a5a', 'ffffff'), ('アカム', 'd8203a', 'ffffff'), ('プロミセ', 'ffd21e', '1a4ab0'), ('占い館', '7a3aa0', 'ffffff'))), Lienzo(w, h, luz=.85)), luz='ffffff')
    def gno(w, h): return Lienzo(w, h, 'fbfbf6', .85).txt('すべての人に', .5, .2, .15, '3a3c46').txt('インターネット', .5, .42, .15, '3a3c46').txt('GNO', .5, .73, .32, '1a5aa8', 'negra')
    f = R.frente((34.6, 60.0), (42.8, 58.2), tapa=False, g=o.g); f.valla(4.2, top + 2.6, 9.6, 8.2, 'i_gno', gno, d=0., luz='fff8e0')




def cilindro(R):
    """El cilindro de la bifurcacion: azulejo gris claro, aro oscuro, el numero de colores arriba y el telon de retratos."""
    cx, cy, r = -135.2, 7.25, 6.7; f = R.frente(*arco(cx, cy, r, -88, 84, 14)); top = 50.9; w = f.L
    f.piel(4.6, 37.6, 'panel', (4.4, 4.7), col='e6e7ea'); f.piel(37.6, 38.6, 'tira', (6, 1), d=-.4); f.piel(38.6, top, 'panel', (4.4, 4.7), col='eceded', d=.1); f.caja(0, w, top - .3, top + .2, 0, .3, col='d2d4d8')
    def num(w, h):
        L = Lienzo(w, h, 'eceded', .1); G = Lienzo(w, h, ('ff5ab0', '8a4ae8'), 1.); m = Lienzo(w, h, '000000', 0); m.txt('107', .5, .42, .72, 'ffffff', 'righteous', ancho=.96); k = m.im.convert('L'); L.im.paste(G.im, (0, 0), k); L.a.paste(255, (0, 0), k); return L.txt('SHIBUYA', .5, .92, .13, '6a6e7a', luz=.5)
    f.cartel(w * .5, 44.8, 9.2, 6.2, 'c_num', num, d=.14, luz='ff80d0')
    f.cartel(w * .5, 18.2, 10.6, 15.6, 'c_nueve', lambda w, h: retratos(w, h, 3, 3, 1, pie='WE ARE NOVA'), d=.3, luz='90a0ff')
    # alas: cajas que vuelan a los costados
    a = R.frente((-172.4, -14.6), (-132.3, -.8), (-133.0, 1.8)); a.piel(4.6, 32.7, 'panel', (4.6, 4.6), col='dfe1e5'); a.piel(7, 17, 'vidrio_negro', (8, 8), u0=8, u1=40, d=.05); [a.piel(20.4 + k * 3.6, 21.6 + k * 3.6, 'tira', (7, 2.2), u0=3, u1=22, d=.05) for k in range(3)]
    a.caja(25, 42, 19, 30.5, 0, 1.5, 'panel', 'eeeff1'); a.pantalla(33.5, 24.8, 14, 8, d=1.6)
    for k, (c1, c2, i, t) in enumerate((('ff7ab8', 'ffd0e4', 1, 'ガールズ祭'), ('6ad0ff', 'e0f6ff', 2, '夏コレ'), ('ffd23a', 'fff4c0', 4, '新作入荷'))): a.cartel(12 + k * 7.6, 12, 6.4, 9, f'c_moda{k}', lambda w, h, c1=c1, c2=c2, i=i, t=t: Lienzo(w, h, (c1, c2), .7).pega(cara(i, .05, 0, .9, .9), 0, 0, 1, .84).caja(0, .82, 1, 1, 'ffffff').txt(t, .5, .91, .1, '2a2a34', 'dela'), d=.3, luz='ffc0e0')
    b = R.frente((-130.8, 12.4), (-129.7, 14.2), (-135.5, 17.0), (-143.6, 10.8), (-154.8, 24.2)); b.piel(4.6, 32.7, 'panel', (4.6, 4.6), col='dfe1e5'); [b.piel(9 + k * 5, 11.6 + k * 5, 'tira', (7, 2.2), u0=20, u1=35, d=.05) for k in range(4)]
    b.valla(5.4, 37, 7.4, 7.4, 'c_hn', lambda w, h: Lienzo(w, h, 'c82a48', .8).caja(.14, .14, .86, .86, 'fbfbfb').txt('H&N', .5, .5, .3, 'd8242c', 'lobster', giro=6, ancho=.58), d=-1, luz='ff9090')


def tienda_azul(R):
    """La gran tienda de aletas blancas con el telon azul vertical."""
    for pts, nom in (((5.4, 50.9), (14.3, 93.6)), 1), (((15.4, 118.4), (15.6, 147.4)), 0), (((-20.0, 101.0 + 2.2), (-44.6, 105.6)), 0):
        f = R.frente(*pts); top = 40; f.piel(4.6, top, 'liso', col='eceae4')
        n = int(f.L / 2.7)
        for j in range(8): f.piel(6.6 + j * 4.2, 9.2 + j * 4.2, 'ventanas2', (10.8, 2.6), d=.03)
        for k in range(n + 1): u = f.L * k / n; f.caja(max(0, u - .45), min(f.L, u + .45), 5.2, top, 0, .75, col='f6f4ee')
        for j in range(9): f.caja(0, f.L, 5.2 + j * 4.2, 6.5 + j * 4.2, 0, .5, col='e4e2da')
        if nom:
            f.cartel(1.7, 24, 2.7, 27, 's_azul', lambda w, h: Lienzo(w, h, '1450c8', .8).col('SEIWA', .5, .62, .96, .62, 'ffffff', 'negra').caja(.2, .76, .8, .77, 'e0303a'), d=1.6, luz='6090ff')
            f.cartel(f.L * .62, 24, 7.5, 15, 's_rosa', lambda w, h: Lienzo(w, h, ('ffb0c8', 'f07aa0'), .75).pega(cara(8, .05, 0, .9, .9), 0, .3, 1, .92).txt('WELCOME', .5, .12, .08, 'ffffff', 'anton').txt('春の化粧品フェア', .5, .22, .05, 'ffffff', 'maru'), d=.95)
        g = R.frente(pts[0], pts[1], tapa=False); g.valla(f.L * .5, 45.2, 15, 4.2, 's_nombre', lambda w, h: Lienzo(w, h, '1a62c8', .85).txt('SEIWA', .5, .5, .66, 'ffffff', 'negra', estira=1.2), d=-3, luz='80b0ff')


def cruzando_la_via(R):
    """Lo que asoma detras del viaducto: edificio blanco de ventanas verdes con pantallas de cerezos, hotel y banco."""
    o = R.frente((107.4, 41.8), (104.7, 30.0), (104.7, 15.0)); s = R.frente((107.2, 9.1), (125.2, 11.2)); top = 30.6
    for f in (o, s):
        f.piel(4.6, top, 'panel', (4.4, 4.4), col='f6f4ec')
        for u in (3.0, 7.4, 11.6): f.piel(8, 28.5, 'vidrio', (3.4, 7), u0=u, u1=u + 3.2, col='7ac0b4', d=.05)
    def sakura(w, h):
        L = Lienzo(w, h, ('1a2a8a', '3a5ad0'), 1.); r = np.random.default_rng(8)
        for _ in range(int(w * h / 900)):
            x, y, q = r.random(), r.random() ** .7, r.uniform(.02, .05); c = ['ffd8ec', 'ffffff', 'f4a8d0'][int(r.integers(3))]
            for k in range(5): a = k * 1.2566 + r.random(); L.disco(x + q * .7 * math.cos(a) * h / w, y + q * .7 * math.sin(a), q * .55 * h / min(w, h), c)
        return L
    o.cartel(20.5, 20, 6.4, 17, 'v_sak1', sakura, d=.4, luz='90a0ff'); f = R.frente((105.6, 30), (105.6, 15), tapa=False, g=o.g); f.valla(7.5, 32.2, 15.5, 12, 'v_sak2', sakura, d=.2, luz='90a0ff')
    for i, (z, t, fo, c) in enumerate(((22, 'ダーツ＆バー 6F', 'f4f2ea', '22242e'), (17.4, '和牛・焼肉・食べ放題', 'f4f2ea', 'a02020'), (12.8, 'カラオケ 4F', '15161c', 'ffffff'), (8.4, '海鮮居酒屋', 'c02430', 'ffffff'))): s.cartel(3.0, z, 5.4, 1.7, f'v_s{i}', P(placa, t=t, fondo=fo, c=c), d=.5)
    s.bandera(.4, 17, 1.4, 21, 'v_fila', lambda w, h: functools.reduce(lambda L, q: L.caja(0, q[0] / 7, 1, (q[0] + 1) / 7 - .004, q[2]).col(q[1], .5, q[0] / 7 + .006, (q[0] + 1) / 7 - .012, .74, q[3]), enumerate_((('優結', 'f2efe4', '22242e'), ('まーじゃん', 'ffd83a', '22242e'), ('DARTS', '22242e', 'ffffff'), ('肉四天', '3a2a22', 'ffe0b0'), ('カラオケ', 'd8206a', 'ffffff'), ('座楽', 'f6f6f0', '1a1a1e'), ('鶏', 'e8a020', 'ffffff'))), Lienzo(w, h, luz=.8)), luz='ffffff')
    h = R.frente((119.2, 92.0), (117.6, 81.0), (118.7, 63.2)); h.piel(6, 54.5, 'ventanita', (3.0, 3.3), col='f4f2ee'); hs = R.frente((118.7, 63.2), (148.8, 64.6)); hs.piel(6, 54.5, 'ventanita', (3.0, 3.3), col='f4f2ee')
    for k in range(1, 9): u = h.L * k / 9; h.caja(u - .35, u + .35, 6, 54.5, 0, .1, col='8a7e78')
    m = R.frente((126.4, 11.4), (131.0, 11.9), (132.4, 14.0)); m.piel(4.6, 43.5, 'azulejo', (3.2, 3.2), col='f0dcdc'); [m.piel(8 + k * 4.4, 10 + k * 4.4, 'tira', (1.2, 2), u0=1.4, u1=2.6, d=.05) for k in range(8)]
    m.bandera(.5, 33, 2.2, 13, 'v_banco', P(verti, t='みずたま銀行', fondo='1a3a9a', c='ffffff', f='redonda'), luz='7090ff'); m.cartel(4.4, 24, 3.4, 11, 'v_onda', lambda w, h: Lienzo(w, h, 'f4b8dc', .9).disco(.5, .5, .42, '15161c', ey=2.6).col('夜咲', .5, .3, .7, .5, 'f4b8dc', 'kaisei'), d=.6)


def peatonal(R):
    """Centro-gai: el arco de caños de la entrada, el remate redondo del fondo y la cartelera azul y amarilla."""
    a, b = np.array([-33.9, 32.6]), np.array([-30.6, 40.2]); w = (b - a) / np.hypot(*(b - a)); g = float(R.ht(*((a + b) / 2)))
    for p, k in ((a, 1), (b, -1)):
        for r0, z0, z1 in ((.62, 0, 1.1), (.44, 1.1, 5.2), (.72, 4.2, 4.45), (.72, 4.6, 4.85), (.72, 5.0, 5.25)):
            for i in range(8): x, y = (p + r0 / 2 * 1.0 * np.array([math.cos(q), math.sin(q)]) for q in (i * math.pi / 4, (i + 1) * math.pi / 4)); m = (i + .5) * math.pi / 4; R.cara([(*x, g + z0), (*y, g + z0), (*y, g + z1), (*x, g + z1)], (math.cos(m), math.sin(m), 0), 'liso', col='c4cad2')
        q = [np.array([*(p + w * k * 2.2 * (1 - math.cos(t))), g + 5.2 + 2.5 * math.sin(t)]) for t in np.linspace(0, 1.45, 7)]
        for x, y in zip(q[:-1], q[1:]): R.viga(x, y + (y - x) * .06, .5, 'c4cad2')
    f = R.frente(tuple(a + w * .5), tuple(b - w * .5), g=g, tapa=False, d=0)
    def tela(w, h): return Lienzo(w, h, 'ffd91e', .6).poli([(.52, 0), (1, 0), (1, 1), (.44, 1)], '1c1e28').txt('夜のセンター街', .25, .36, .34, '1c1e28', 'rock', ancho=.42).txt('AKAI STREET', .74, .36, .36, 'ff6a2a', 'anton', ancho=.4).txt('渋谷センター街は毎晩みんなを応援しています！', .5, .83, .16, 'f4f4f4', ancho=.9, borde='1c1e28', g=.12)
    R.arte('g_tela', 768, 176, tela); L = f.L; z0, z1 = g + 5.3, g + 6.9; n = np.array([w[1], -w[0]])
    A, B = f.p(.2), f.p(L - .2)
    R.cara([(*A, z0), (*B, z0), (*B, z1), (*A, z1)], (*n, 0), 'g_tela', e=.7); R.cara([(*(B - n * .04), z0), (*(A - n * .04), z0), (*(A - n * .04), z1), (*(B - n * .04), z1)], (*-n, 0), 'g_tela', e=.7)
    R.arte('g_nom', 96, 480, P(verti, t='渋谷センター街', fondo='f6f6f2', c='1a1a1e', f='rock', borde='1a1a1e'))
    for p in (a, b): 
        c = p + n * .3; t = np.array([-n[1], n[0]]); R.cara([(*(c - t * .28), g + 1.5), (*(c + t * .28), g + 1.5), (*(c + t * .28), g + 4.1), (*(c - t * .28), g + 4.1)], (*n, 0), 'g_nom', e=.7)
    # fila norte: tres edificios angostos pegados a la torre de vidrio
    q = R.frente((-52.8, 63.6), (-41.4, 52.8)); q.piel(4.6, 29.6, 'azulejo', (3.2, 3.2), col='d8c0a8'); [q.piel(6.5 + k * 3.9, 8.9 + k * 3.9, 'ventanas', (7, 2.4), u0=1, u1=12, d=.05) for k in range(6)]
    for i, (z, t, fo, c, fn) in enumerate(((9.6, 'カラオケ ビッグ館', 'c8142c', 'ffffff', 'dela'), (13.4, '牛タン・麦とろ', '2a1c18', 'ffd89a', 'pincel'), (17.4, 'まんが喫茶 24H', 'ffd21e', '1a4ab0', 'rock'), (21.4, '個室居酒屋 月見', '1a2a4a', 'fff0c0', 'kaisei'), (25.2, 'ボルダリング', 'f4f4f4', '1a7a4a', 'dela'))): q.cartel(7.8, z, 12.6, 1.7, f'g_q{i}', P(placa, t=t, fondo=fo, c=c, f=fn, alto=.7), d=.35)
    for i, (u, t, fo, c) in enumerate(((2.2, 'カラオケ館', 'c8142c', 'ffffff'), (13.4, '山下本気うどん', 'f8f6ee', '1a1a1e'))): q.bandera(u, 16, 1.8, 12, f'g_b{i}', P(verti, t=t, fondo=fo, c=c, f='sans', ancho=.8), luz=fo)
    r = R.frente((-59.0, 76.4), (-60.0, 71.6), (-59.0, 68.4), (-55.0, 64.2)); r.piel(4.6, 19.6, 'panel', (3, 3), col='cfd4da'); [r.cartel(7.5, 6.6 + k * 3.6, 7, 2.6, f'g_r{k}', P(placa, t=t, fondo=fo, c=c, f=fn), d=.35) for k, (t, fo, c, fn) in enumerate((('ハンバーガー', 'b01c22', 'ffd21e', 'dela'), ('ゲームパーク', '1c2a8a', 'ffffff', 'dela'), ('たこ焼き', 'e8481e', 'ffffff', 'pop'), ('プリクラ天国', 'ff7ab8', 'ffffff', 'maru')))]
    # remate del fondo
    c = R.frente((-75.0, 71.8), (-71.6, 71.6), (-69.0, 72.6), (-67.6, 74.6), (-64.6, 80.6)); c.piel(4.6, 33.5, 'azulejo', (3.0, 3.0), col='d6cfc6')
    for i, (z, t, fo, co, fn) in enumerate(((7.0, 'tutu・hana', 'f8f6f0', '5a3a30', 'redonda'), (11.2, 'じぶんdeエステ', 'fafafa', '2a2a30', 'maru'), (15.6, '美人クリニック', '3a1a2a', 'ffd8e4', 'kaisei'), (19.8, 'れいわクリニック', 'e8f4f0', '1c6a5a', 'redonda'))): c.cartel(c.L * .5, z, 9.5, 2.9, f'g_c{i}', P(placa, t=t, fondo=fo, c=co, f=fn, alto=.5), d=.35)
    c.piel(22.6, 24.6, 'ventanas', (6, 2), d=.05); c.piel(26.8, 28.8, 'ventanas', (6, 2), d=.05)
    f = R.frente((-76, 71.8), (-66, 76), tapa=False, g=c.g); f.valla(5.6, 35.4, 11.5, 8.0, 'g_idea', lambda w, h: Lienzo(w, h, 'f6f6f4', .8).caja(.03, .16, .97, .84, '1a56b0').disco(.5, .5, .62, 'ffdc1e', ey=.5).txt('IDEA', .5, .5, .34, '1a56b0', 'negra', ancho=.7), d=-.5, luz='ffe890')


def disqueria(R):
    """La disqueria amarilla: esquina alta con corona, capsulas grises con ventanas redondeadas y porton en X con el disco colgado."""
    Y, G = 'f6b81c', 'c9cbd0'
    logo = lambda w, h: Lienzo(w, h, 'ffd21c', .9).txt('TOWA', .5, .28, .42, 'd8202c', 'anton', ancho=.86, estira=1.2).txt('RECORDS', .5, .74, .40, 'd8202c', 'anton', ancho=.9, estira=1.2)
    def capsula(w, h):
        L = Lienzo(w, h, 'c4c6cc', .03)
        for k in range(3): L.caja(.04 + k * .32, .14, .32 + k * .32, .66, '39424f', luz=.25, r=.10, borde='8e929c', g=.03).caja(.06 + k * .32, .72, .30 + k * .32, .90, '4a5362', r=.08, borde='8e929c', g=.03)
        return L
    o = R.frente((41.0, 278.3), (40.9, 249.8)); o.piel(4.6, 35.9, 'panel', (4.4, 4.4), col='b9bcc4')
    for j in range(7):
        for u in (4.2, 23.6): o.cartel(u, 9.6 + j * 3.95, 7.6, 3.1, 'tw_cap', capsula, d=1.3, canto='a4a7b0', e=.7)
    for u in (9.4, 18.4): o.caja(u - .55, u + .55, 0, 33.5, 0, 1.3, col=Y)
    for j in range(8): o.caja(9.4, 18.4, 4.4 + j * 4.1, 5.0 + j * 4.1, .2, 1.1, col=Y)
    for j in range(7):
        a, b = (o.p(9.9, 1.0), o.p(17.9, 1.0)); z = o.g + 5 + j * 4.1; R.viga((*a, z), (*b, z + 3.5), .5, Y); R.viga((*b, z), (*a, z + 3.5), .5, Y)
    o.cartel(13.9, 13.2, 11.5, 4.6, 'tw_logo', logo, d=1.9, luz='ffd040')
    o.cartel(13.9, 6.9, 5.0, 5.0, 'tw_disco', lambda w, h: Lienzo(w, h, Y, .0).disco(.5, .5, .49, 'd8202c', luz=.6).disco(.5, .5, .45, 'ffc81c', luz=.9).txt('NO', .5, .22, .15, 'c01c24', 'righteous').txt('MUSIC,', .5, .41, .15, 'c01c24', 'righteous').txt('NO', .5, .60, .15, 'c01c24', 'righteous').txt('NIGHT', .5, .78, .15, 'c01c24', 'righteous'), d=2.0, luz='ffc040')
    n = R.frente((56.5, 285.0), (44.3, 284.9), (44.4, 276.8)); top = 52
    n.piel(4.6, top - 8, 'panel', (4.2, 4.2), col='b9bcc4'); n.piel(5, top - 9, 'vidrio_negro', (3.6, 8), u0=6.4, u1=8.8, d=.25)
    for u in (.4, 5.9, 9.3, 12.0): n.caja(max(0, u - .4), u + .4, 0, top - 8, 0, .7, col=Y)
    for j in range(10): n.caja(.4, 12.0, 6 + j * 4, 6.6 + j * 4, .1, .55, col=Y)
    n.caja(0, n.L, top - 8, top + 1.5, 0, 1.0, 'liso', 'ffd21c', e=.35); n.cartel(6.1, top - 3.2, 11, 8.4, 'tw_corona', logo, d=1.15, luz='ffd040'); n.cartel(16.2, top - 3.2, 7.4, 8.0, 'tw_corona', d=1.15)
    n.caja(1.2, 10.8, 5.2, 16.5, 0, 1.1, col=Y); n.pantalla(6.0, 10.2, 8.4, 6.0, d=1.3); n.cartel(6.0, 15.0, 8.4, 2.6, 'tw_disco2', lambda w, h: Lienzo(w, h, '14141c', .8).txt('夜明けの夏', .5, .5, .5, 'ffffff', 'kaisei'), d=1.3)
    s = R.frente((40.9, 249.8), (59.3, 250.0)); s.piel(4.6, 35.9, 'chapa', (4, 4), col='b9bcc4'); s.bandera(.4, 21, 1.8, 20, 'tw_v', lambda w, h: (lambda L, q: (L.im.paste(q.im.rotate(-90, expand=True), (0, 0)), L)[1])(Lienzo(w, h, 'ffd21c', .9), Lienzo(h, w, 'ffd21c', .9).txt('TOWA RECORDS', .5, .5, .62, 'd8202c', 'anton', estira=1.3)), luz='ffd040')
    e = R.frente((67.1, 253.2), (67.0, 277.8)); e.piel(4.6, 35.9, 'panel', (4.4, 4.4), col='b9bcc4'); [e.piel(8 + j * 4, 10.4 + j * 4, 'tira', (7, 2.2), d=.05) for j in range(6)]; e.valla(12, 37, 16, 5.6, 'tw_logo', d=-1)


def manzana(R):
    """El local plateado: chapa lisa sin ventanas, una fruta blanca iluminada y vidriera corrida."""
    f = R.frente((-70.0, 270.1), (-61.2, 261.5)); f.piel(4.4, 17.5, 'panel', (6.2, 6.2), col='dcdfe4'); f.piel(17.5, 33, 'ventanas2', (9, 3.8), col='f2f3f5')
    def pera(w, h):
        L = Lienzo(w, h, 'd8dbe0', .06); L.disco(.5, .62, .30, 'ffffff', luz=1.).disco(.5, .36, .19, 'ffffff', luz=1.).poli([(.32, .54), (.35, .30), (.65, .30), (.68, .54)], 'ffffff', luz=1.); return L.poli([(.52, .16), (.70, .02), (.60, .17)], 'ffffff', luz=1.)
    f.cartel(f.L / 2, 11.2, 4.0, 4.0, 'mz_pera', pera, d=.1, canto='c8ccd2', luz='ffffff'); f.tira(.4, f.L - .4, 4.4, 5.2, 'luz', .25, col='ffffff', e=.8)


def pantalla_koen(R):
    """La esquina de vidrio gris con la pantalla enorme sobre la ochava y el zocalo de plantas."""
    f = R.frente((-14.5, 227.1), (-12.9, 215.9), (1.5, 201.6), (17.3, 207.2), (17.3, 258.2)); top = 35.6; a, b = f.c[1], f.c[2]
    f.piel(4.6, 9, 'ventanas', (6, 4.4), col='e8eaec'); f.piel(9, top, 'vidrio', (9.2, 8.8), u0=0, u1=b, col='c8d4dc'); f.piel(9, top, 'panel', (4.4, 4.4), u0=b, col='b4b8be')
    for j in range(6): f.piel(10.6 + j * 4.2, 13.0 + j * 4.2, 'tira', (7, 2.2), u0=b + 20, u1=f.L - 2, d=.05)
    f.pantalla((a + b) / 2, 23, 17.5, 9.8, d=.9); f.cartel((a + b) / 2, 15.6, 8, 2.6, 'mo_n', lambda w, h: lets(w, h, 'MORi', '3a424c', 'ffffff', 'righteous', .8), d=.6, luz='d0e8ff')
    f.caja(a, b, 8.4, 9.2, 0, 1.6, col='5a8a3a'); [f.caja(a + .3 + k * 1.6, a + 1.4 + k * 1.6, 9.2, 9.9 + .4 * (k % 3), .4, 1.4, col=['6aa83e', '4e8a34', '86bc4a'][k % 3]) for k in range(int((b - a) / 1.6))]
    f.cartel(b + 9, 22, 11, 14, 'mo_t', lambda w, h: Lienzo(w, h, ('8ad0f0', 'f6f0d8'), .7).pega(cara(3), 0, .12, 1, 1).txt('夏の新色', .5, .09, .10, '1a4a7a', 'kaisei'), d=.4, luz='b0e0ff')


def cuento(R):
    """La jugueteria de cuento: revoque rosa, torrecita, ventanas de arco y estrellas."""
    f = R.frente((-31.5, 199.2), (-37.6, 189.4), (-37.4, 186.1), (-21.1, 171.4), (-12.8, 179.9), (-15.2, 185.3), (-17.0, 189.7)); top = 28
    f.piel(4.6, top, 'azulejo', (3.6, 3.6), col='f6c8dc'); f.caja(0, f.L, top - .9, top, 0, .5, col='ffffff'); f.caja(0, f.L, 8.6, 9.3, 0, .4, col='7a5ac8')
    arc = lambda w, h: Lienzo(w, h, 'f6c8dc', .0).caja(.12, .42, .88, 1, 'ffffff').disco(.5, .42, .38, 'ffffff', ey=1.).caja(.2, .44, .8, .96, '6a9ae0', luz=.7).disco(.5, .44, .30, '6a9ae0', luz=.7).linea([(.5, .16), (.5, .96)], 'ffffff', .05).linea([(.2, .6), (.8, .6)], 'ffffff', .05)
    for u in np.arange(2.2, f.L - 1.5, 4.1):
        for j in range(4): f.cartel(float(u), 12.2 + j * 4.3, 1.9, 2.7, 'cu_arco', arc, d=.08, canto='ffffff')
    f.cartel(f.c[3] - 11, 7.0, 11, 2.6, 'cu_n', lambda w, h: Lienzo(w, h, ('5a3ab0', '2a1a6a'), .9).txt('おとぎの国', .5, .52, .62, 'ffe08a', 'pop', borde='2a1040', g=.06).disco(.06, .3, .10, 'fff0a0').disco(.94, .7, .10, 'fff0a0'), d=.7, luz='d0a0ff')
    c = f.P[3]; T = R.frente(*arco(c[0], c[1], 2.6, -180, 180, 12)[::1], tapa=False, g=f.g); T.piel(top - 6, top + 6, 'azulejo', (3.2, 3.2), col='ffe6f0'); T.caja(0, T.L, top + 5.6, top + 6.3, 0, .4, col='7a5ac8')
    for a, b in zip(T.P[:-1], T.P[1:]): R.cara([(*(c + (a - c) * 1.25), T.g + top + 6.3), (*(c + (b - c) * 1.25), T.g + top + 6.3), (*c, T.g + top + 13), (*c, T.g + top + 13)], (*((a + b) / 2 - c), .4 * np.linalg.norm((a + b) / 2 - c)), 'liso', col='6a4ac0')


def altillo(R):
    """La tienda del cartel amarillo y las tiendas de la cuesta."""
    f = R.frente((-54.4, 180.7), (-33.2, 204.5), (-54.4, 222.1), (-72.9, 240.5)); f.piel(4.6, 34.6, 'panel', (4.6, 4.6), col='f2f0ea')
    for j in range(6): f.piel(8.2 + j * 4.4, 10.8 + j * 4.4, 'ventanas2', (10.6, 2.6), u0=2, u1=f.L - 2, d=.04)
    f.cartel(f.c[1] - 6, 27, 10, 6, 'lo_n', lambda w, h: Lienzo(w, h, 'ffcf1c', .85).txt('LOFTY', .5, .5, .6, '1c1a18', 'negra', estira=1.1), d=.6, luz='ffd860')
    f.cartel(f.c[1] + 6, 27, 10, 6, 'lo_n', d=.6); f.bandera(f.c[1] + 26, 20, 1.9, 17, 'lo_v', P(verti, t='雑貨のロフティ', fondo='ffcf1c', c='1c1a18', f='gorda'), luz='ffd860')
    b = R.frente((-74.5, 137.4), (-63.2, 170.2)); b.piel(4.6, 9.3, 'ventanas', (6, 4.4), col='ece8e0')


def bazar(R):
    """El bazar gigante de 24 horas: fachada negra forrada de carteles amarillos y rojos y la pecera."""
    f = R.frente((-249.5, 127.3), (-257.3, 113.5), (-252.6, 111.3), (-259.0, 97.7), (-234.3, 86.2), (-220.8, 115.1)); top = 31; f.piel(4.6, top, 'chapa', (4, 4), col='2a2a30'); a, b = f.c[3], f.c[4]
    f.cartel((a + b) / 2, 24, 23, 9, 'do_n', lambda w, h: Lienzo(w, h, 'ffcf1c', .95).caja(0, 0, 1, .16, 'e0141c').caja(0, .84, 1, 1, 'e0141c').txt('MEGA', .14, .5, .4, '1c1a18', 'negra', ancho=.22).txt('ドン・サンチョ', .62, .5, .52, 'e0141c', 'dela', ancho=.72, borde='1c1a18', g=.05), d=.7, luz='ffd040')
    for i, (tx, fo, c) in enumerate((('激安の殿堂', 'e0141c', 'ffe21c'), ('驚安！酒・食品', 'ffcf1c', 'e0141c'), ('２４時間営業', '1c1a18', 'ffe21c'), ('免税 TAX FREE', 'ffffff', 'e0141c'), ('コスメ・薬', 'f05aa0', 'ffffff'))): f.cartel(a + 3 + i * 5.2, 16.8, 5.0, 3.2, f'do_{i}', P(placa, t=tx, fondo=fo, c=c, f='gorda', luz=.95), d=.6); f.cartel(f.c[4] + 3.4 + i * 5.6, 22 - (i % 2) * 5, 5.2, 4.4, f'do_{i}', d=.5)
    f.cartel(a + 13, 11.4, 22, 5.4, 'do_pez', lambda w, h: functools.reduce(lambda L, k: L.disco(.06 + k * .075, .3 + .45 * ((k * 7) % 5) / 5, .10, ['ff8a3a', 'ffe04a', '5ad0ff', 'ff6a9a'][k % 4], ey=.6).poli([(.03 + k * .075, .3 + .45 * ((k * 7) % 5) / 5), (.012 + k * .075, .22 + .45 * ((k * 7) % 5) / 5), (.012 + k * .075, .38 + .45 * ((k * 7) % 5) / 5)], ['ff8a3a', 'ffe04a', '5ad0ff', 'ff6a9a'][k % 4]), range(13), Lienzo(w, h, ('2a9ae0', '0a3a8a'), .9)), d=.4, luz='60c0ff')
    f.bandera(a - 2, 20, 2.2, 18, 'do_v', P(verti, t='ドン・サンチョ', fondo='ffcf1c', c='e0141c', f='gorda', borde='1c1a18'), luz='ffd040')


def electro(R):
    """El edificio de vidrio del fondo de la peatonal con el nombre rojo y azul arriba."""
    f = R.frente((-184.3, 39.0), (-211.1, 51.5)); top = 31.5; f.piel(4.6, top, 'vidrio_azul', (7.4, 6.6), col='c8e4e8'); f.caja(0, f.L, top - 7, top, 0, .4, col='e8ecee')
    f.valla(f.L / 2, 33.4, 21, 6.4, 'la_n', lambda w, h: Lienzo(w, h, 'fbfbfb', .9).txt('LABO', .5, .36, .56, 'd8202c', 'negra', estira=1.5).txt('SHIBUYA', .5, .82, .24, '1a4a9a', 'negra', estira=1.4), d=-1, luz='ffb0a0')
    f.cartel(f.L / 2, 28, 24, 5.4, 'la_t', P(placa, t='ヤマタデンキ', fondo='d8202c', c='ffffff', f='gorda', alto=.66), d=.6, luz='ff8080')
    for i, k in enumerate((0, 3, 10)): f.cartel(5.5 + i * 8, 17, 7, 8, f'la_p{i}', lambda w, h, k=k: Lienzo(w, h, luz=.7).pega(poster(k), 0, 0, 1, 1), d=.4)


def verde_centro(R):
    """Peatonal: el edificio de reticula verde manzana, el negro del cartel vertical, el blanco de letras negras y el amarillo de las zapatillas."""
    f = R.frente((-173.1, 91.5), (-184.6, 67.2)); top = 24; f.piel(4.6, top, 'ventanas2', (9, 3.6), col='30343c'); f.bandera(1.0, 14, 2.6, 16, 'ab_v', P(verti, t='ABD-MART', fondo='14161c', c='ffffff', f='negra'), luz='ffffff')
    g = R.frente((-182.3, 61.4), (-171.5, 56.4), (-162.8, 75.0)); g.piel(4.6, 28.5, 'vidrio', (8, 7), col='d4f0b0')
    for u in np.arange(0, g.L + .1, 2.7): g.caja(max(0, float(u) - .1), min(g.L, float(u) + .1), 4.6, 24, 0, .3, col='b4e01c', e=.25)
    for j in range(8): g.caja(0, g.L, 4.6 + j * 2.7, 4.8 + j * 2.7, 0, .3, col='b4e01c', e=.25)
    g.cartel(3.0, 14, 2.4, 15, 'be_v', lambda w, h: (lambda L, q: (L.im.paste(q.im.rotate(90, expand=True), (0, 0)), L)[1])(Lienzo(w, h, 'eef6dc', .7), Lienzo(h, w, 'eef6dc', .7).txt('Berenice', .5, .5, .7, '1c2418', 'sans', estira=1.2)), d=.5)
    g.valla(g.c[1] + 8, 29.5, 15, 8, 'be_g', lambda w, h: Lienzo(w, h, ('f8f8fa', 'd8d8e2'), .7).pega(cara(8), .28, 0, .74, 1).txt('ROCK', .13, .5, .2, 'e03a5a', 'reggae', ancho=.22).txt('夏', .87, .5, .5, 'e03a5a', 'pincel'), d=-1, luz='ffd0e0')
    h = R.frente((-95.4, 63.9), (-101.1, 65.4), (-104.2, 65.8), (-106.3, 65.0), (-108.1, 63.7), (-109.6, 61.4), (-113.0, 53.9)); h.piel(4.6, 15, 'azulejo', (3.4, 3.4), col='d8963c')
    h.cartel(h.L * .55, 10.6, 8.5, 7.2, 'bo_n', lambda w, h: Lienzo(w, h, 'ffffff', .9).caja(0, 0, 1, .3, 'f0d81c').txt('BOOK・ON', .5, .15, .2, '1a2a8a', 'negra', ancho=.9).caja(.03, .34, .42, .72, 'e0202c').txt('本', .22, .53, .32, 'ffffff', 'gorda').caja(.45, .34, .97, .72, '1a2a8a').txt('DVD', .71, .44, .15, 'ffffff', 'negra', ancho=.46).txt('ゲーム', .71, .62, .13, 'ffffff', 'gorda', ancho=.46).txt('この先すぐ', .5, .86, .15, '2a2a30', 'gorda', ancho=.8), d=.5, luz='ffe880')
    h.cartel(h.L * .5, 5.6, 9.5, 1.5, 'bo_k', P(placa, t='Star Kebab', fondo='14141a', c='f6a01c', f='negra', alto=.62), d=.9, luz='ffb050')


def cartelera(f, u0, w, z0, pisos, k, paso=3.4, **q):
    """Columna de carteles de los inquilinos, uno por piso (texto, fondo, color[, letra])."""
    for j, x in enumerate(pisos): f.cartel(u0, z0 + j * paso, w, paso * .86, f'{k}_{j}', P(placa, t=x[0], fondo=x[1], c=x[2], f=x[3] if len(x) > 3 else 'gorda', alto=.6), d=.35, luz=x[1] if j % 2 else None, **q)


def galpones_grises(R):
    """La galeria de arte y moda: bloques grises apilados y corridos, con la galeria vidriada en diagonal."""
    f = R.frente((-134.9, 255.9), (-130.5, 257.4), (-128.7, 260.8), (-116.7, 270.3), (-116.3, 271.6), (-108.4, 277.4), (-125.7, 308.5), (-198.0, 304.8)); a, b = f.c[5], f.c[6]
    for j, (z0, z1, d, c) in enumerate(((4.6, 13, .9, 'a8acb4'), (13, 24, .2, 'c4c8ce'), (24, 33, 1.2, '9a9ea8'), (33, 46, .3, 'b8bcc4'), (46, 56, .9, 'a4a8b2'))):
        f.piel(z0, z1, 'panel', (5.2, 5.2), col=c); f.caja(0, f.L, z1 - .5, z1, 0, d, col=c)
        if j in (0, 2, 4):
            for u in np.arange(4, f.L - 6, 17.0): f.caja(float(u), float(u) + 9, z0 + 1.4, z1 - 1.2, 0, d, 'vidrio_negro', 'ffffff', uv=(0, 0, 1, 1))
        else: f.piel(z0 + 3, z0 + 5.4, 'tira', (9, 2.4), u0=3, u1=f.L - 3, d=.05)
    for k in range(7): f.caja(a + 2 + k * 4.6, a + 6.2 + k * 4.6, 5 + k * 5.4, 9.4 + k * 5.4, 0, 1.7, 'vidrio', 'e4eef4', uv=(0, 0, .5, .5)); f.caja(a + 1.8 + k * 4.6, a + 6.4 + k * 4.6, 4.6 + k * 5.4, 5 + k * 5.4, 0, 1.9, col='3a3e48')
    f.cartel(a + 13, 48.5, 19, 5.6, 'pa_n', lambda w, h: lets(w, h, 'PALCO', '2a2c34', 'ffffff', 'righteous', .7, estira=1.5), d=1.1, luz='ffffff'); f.cartel(b + 30, 50, 19, 5.6, 'pa_n', d=1.1)
    f.bandera(a - .8, 20, 2.4, 22, 'pa_v', P(verti, t='パルコ・第三館', fondo='22242c', c='ffffff', f='sans'), luz='e0e8ff')
    for i, u in enumerate((f.c[2] + 7, b + 10, b + 24, b + 40, b + 56)): f.cartel(u, 18, 8, 9.2, f'pa_a{i}', lambda w, h, i=i: Lienzo(w, h, luz=.7).pega(poster((3, 9, 7, 4, 1)[i]), 0, 0, 1, 1), d=.45)
    g = R.frente((-203.6, 284.1), (-188.1, 236.3), (-151.6, 248.0)); g.piel(4.6, 40, 'panel', (5.2, 5.2), col='b4b8c0'); [g.piel(9 + j * 5.4, 11.6 + j * 5.4, 'tira', (9, 2.4), u0=3, u1=g.L - 3, d=.05) for j in range(6)]


def camaras(R):
    """Los dos edificios de electronica del este: blanco con franja roja, letras negras y pisos con rubros."""
    B = lambda w, h: Lienzo(w, h, 'ffffff', .92).caja(0, 0, 1, .12, 'e0141c').caja(0, .88, 1, 1, 'e0141c').txt('ビッコカメラ', .5, .5, .62, 'e0141c', 'negra', ancho=.94)
    f = R.frente((115.7, 60.9), (109.4, 42.5)); f.piel(4.6, 27.6, 'ventanas', (6, 4.2), col='f0eee8'); f.cartel(f.L / 2, 25, 18, 4.6, 'bk_n', B, d=.7, luz='ff9090'); f.cartel(f.L / 2, 7.2, 18, 2.6, 'bk_n', d=.9)
    cartelera(f, 4.4, 7, 11, (('カメラ・時計', '1a4ac0', 'ffffff'), ('パソコン', 'f07a1c', 'ffffff'), ('ゲーム・玩具', '1c9a4a', 'ffffff')), 'bk'); f.pantalla(13.4, 15.6, 8.4, 5.6)
    g = R.frente((133.9, 26.7), (140.8, 24.0), (145.7, 32.1), (148.1, 34.6), (149.8, 37.5), (151.1, 41.2), (151.9, 46.7), (150.9, 62.8), (115.7, 60.9)); g.piel(4.6, 31, 'ventanas', (6, 4.2), col='f0eee8'); m = (g.c[6] + g.c[7]) / 2
    for u in (g.c[2] - 1, m): g.cartel(u, 28, 13, 3.8, 'bk_n', d=.7, luz='ff9090')
    g.bandera(g.c[2] + 4, 17, 2.4, 20, 'bk_v', P(verti, t='ビッコカメラ東口店', fondo='e0141c', c='ffffff', f='gorda'), luz='ff6060'); g.cartel(g.c[7] + 17, 26, 30, 6.4, 'bk_n', d=.7); cartelera(g, g.c[7] + 8, 9, 10, (('家電・照明', 'e0141c', 'ffffff'), ('スマホ・携帯', 'ffffff', 'e0141c'), ('お酒・薬', '14141c', 'ffe21c')), 'bk2')
    h = R.frente((122.2, 92.3), (120.5, 92.3), (119.2, 81.0), (120.4, 62.9)); h.piel(4.6, 38, 'vidrio', (7, 7), col='dfe6ea'); h.cartel(h.L / 2 + 1, 35, 26, 5.4, 'bk_n', d=.8, luz='ff9090'); h.cartel(h.L / 2 + 1, 7.4, 26, 2.8, 'bk_n', d=.9)
    h.cartel(9, 20, 11, 15, 'bk_p', lambda w, h: Lienzo(w, h, luz=.75).pega(poster(11), 0, 0, 1, 1), d=.5, luz='ffe0b0'); h.cartel(22, 20, 10, 15, 'bk_q', lambda w, h: Lienzo(w, h, luz=.75).pega(poster(3), 0, 0, 1, 1), d=.5)


def cuesta(R):
    """Edificio angosto de la cuesta, forrado de carteles de inquilinos."""
    f = R.frente((-81.2, -10.9), (-92.6, -12.9)); f.piel(4.6, 32, 'azulejo', (3.4, 3.4), col='e8e2d6')
    cartelera(f, 3.0, 5.2, 7, (('居酒屋 九州', 'c01c24', 'ffffff', 'pincel'), ('麻雀 白', '1c7a3a', 'ffffff'), ('まんが喫茶', 'ffd21c', '1c1a18'), ('カラオケ', 'e01c6a', 'ffffff'), ('英会話', '1a4ac0', 'ffffff'), ('歯科 8F', 'ffffff', '1a8a6a')), 'cu')
    f.bandera(f.L - .6, 19, 1.8, 20, 'cu_v', P(verti, t='カラオケの歌の広場', fondo='e0141c', c='ffffff', f='gorda'), luz='ff5050'); f.valla(f.L / 2, 33.5, 10, 6, 'cu_t', lambda w, h: Lienzo(w, h, luz=.8).pega(cara(9), 0, 0, 1, 1), d=-1, luz='d0c0ff')
    [f.piel(7 + j * 3.6, 9.4 + j * 3.6, 'tira', (5, 2.2), u0=6.2, u1=f.L - .4, d=.05) for j in range(6)]


def jingu_este(R):
    """Vereda este de la avenida del norte: botica de esquina, azul de los prestamos, panal blanco, ladrillo y el de las bandas negras."""
    a = R.frente((38.6, 80.9), (36.7, 71.4), (45.0, 69.3)); a.piel(4.6, 30, 'panel', (4.4, 4.4), col='3a7ac0'); a.cartel(a.c[1] - 4.6, 7, 9, 3, 'je_b', P(placa, t='三千年薬局', fondo='ffe21c', c='e0141c', f='gorda', alto=.7), d=.9, luz='ffe060'); a.cartel(a.c[1] + 4.2, 7, 8, 3, 'je_b', d=.9)
    cartelera(a, 4.6, 8, 11.5, (('コンタクトのアイ', '2a9ae0', 'ffffff'), ('レイク', '1c9a4a', 'ffffff'), ('アコモ', 'e0141c', 'ffffff'), ('プロミズ', '1a3a9a', 'ffffff')), 'je'); a.cartel(a.c[1] + 4.2, 17, 7.4, 14, 'je_a', lambda w, h: Lienzo(w, h, luz=.75).pega(cara(4), 0, 0, 1, 1), d=.5); a.valla(5, 31.5, 9, 6.4, 'je_t', lambda w, h: Lienzo(w, h, luz=.8).pega(poster(8), 0, 0, 1, 1), d=-1, luz='c0ffd0')
    b = R.frente((42.2, 98.5), (38.7, 81.4)); b.piel(4.6, 35, 'vidrio', (7, 7), col='f0f2f4'); b.caja(0, b.L, 33, 35.4, 0, .6, col='ffffff'); b.bandera(b.L - 1, 20, 2.0, 22, 'je_v', P(verti, t='０１０１マルイチ', fondo='ffffff', c='e0141c', f='negra'), luz='ffc0c0'); b.cartel(6, 25, 9, 11, 'je_c', lambda w, h: Lienzo(w, h, luz=.75).pega(cara(7), 0, 0, 1, 1).txt('春コレ', .5, .92, .13, 'ffffff', 'dela', borde='e03a7a'), d=.5, luz='ffc0e0')
    c = R.frente((39.7, 119.4), (39.4, 103.5)); c.piel(4.6, 22, 'azulejo', (3.2, 3.2), col='c8683c'); [c.piel(7 + j * 3.8, 9.6 + j * 3.8, 'tira', (6, 2.4), u0=1, u1=c.L - 1, d=.05) for j in range(4)]; c.cartel(8, 20, 9, 2.6, 'je_d', P(placa, t='ブック館 本と文具', fondo='14306a', c='ffffff', f='kaisei', alto=.6), d=.5, luz='a0c0ff'); c.bandera(1, 13, 1.7, 13, 'je_w', P(verti, t='古着と喫茶', fondo='1c4a2a', c='ffe8b0', f='kaisei'), luz='ffd080')
    d = R.frente((41.4, 135.3), (41.5, 119.7)); d.piel(4.6, 30, 'ventanas', (6, 4.2), col='e8ded0'); [d.caja(0, d.L, 8.4 + j * 4.2, 9.0 + j * 4.2, 0, .5, col='4a3a34') for j in range(5)]; cartelera(d, 3.2, 5.6, 7.2, (('手打ちうどん', '3a2418', 'ffe8b0', 'pincel'), ('ヨガ・ジム', '6a3ac0', 'ffffff'), ('美容室', 'ffffff', '14141c'), ('整体', '1c9a4a', 'ffffff'), ('占い', '4a1a6a', 'ffd86a')), 'jf', paso=4.2)
    e = R.frente((41.1, 175.0), (41.3, 135.7)); e.piel(4.6, 44, 'vidrio_negro', (8, 8), col='e0e6ee')
    for j in range(9): e.caja(0, e.L, 7.6 + j * 4.2, 8.8 + j * 4.2, 0, .45, col='d8dce2')
    e.pantalla(11, 22, 15, 9, d=.8); e.cartel(29, 22, 12, 14, 'je_g', lambda w, h: Lienzo(w, h, luz=.75).pega(poster(0), 0, 0, 1, 1), d=.7, luz='ffd0f0'); e.cartel(e.L / 2, 6.2, 24, 2.4, 'je_h', P(lets, t='MODY SHIBUYA', fondo='14161c', c='ffffff', f='righteous', estira=1.3), d=.9, luz='ffffff')
    g = R.frente((41.1, 182.6), (41.1, 175.3)); g.piel(4.6, 39, 'azulejo', (3.2, 3.2), col='f0c84a'); [g.piel(7 + j * 3.6, 9.6 + j * 3.6, 'tira', (4, 2.4), u0=.6, u1=g.L - .6, d=.05) for j in range(8)]; g.bandera(.6, 22, 1.6, 22, 'je_x', P(verti, t='楽器・スタジオ', fondo='e0141c', c='ffffff', f='gorda'), luz='ff6060')
    i = R.frente((41.1, 196.6), (41.0, 182.9)); i.piel(4.6, 31, 'panel', (4.4, 4.4), col='f4f2ee'); i.cartel(6.8, 22, 10, 10, 'je_i', lambda w, h: Lienzo(w, h, 'e0141c', .85).disco(.5, .42, .34, 'ffffff').txt('靴', .5, .42, .4, 'e0141c', 'gorda').txt('スニーカー市場', .5, .88, .14, 'ffffff', 'gorda', ancho=.92), d=.5, luz='ff8080'); [i.piel(7 + j * 3.6, 9.4 + j * 3.6, 'tira', (5, 2.2), u0=1, u1=i.L - 1, d=.05) for j in range(3)]


def armar(R):
    for f in (frente_q, esquina_libros, torre_nc, esquina_pantalla, iman, cilindro, tienda_azul, cruzando_la_via, peatonal, disqueria, manzana, pantalla_koen, cuento, altillo, bazar, electro, verde_centro, galpones_grises, camaras, cuesta, jingu_este): f(R)
