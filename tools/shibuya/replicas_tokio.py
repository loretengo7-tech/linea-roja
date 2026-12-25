"""Tokio (Daimon, parque Shiba y pie de la torre): edificios copiados a mano mirando fotos libres (lista en LEEME.md). Nombres inventados o parodias.
Coordenadas locales: este, norte respecto de 139.7484 E, 35.6572 N. Los puntos van de izquierda a derecha vistos desde la calle."""
from replica_dibujos import *
from replicas_akihabara import H, V, A, AZ, RO, AM, BL, NE


def faroles(f, u0, u1, z, d=.7):
    """Hilera de farolitos rojos y blancos colgados delante de la fachada."""
    n = max(3, round((u1 - u0) / .85))
    f.R.arte('farol', 64, 80, lambda w, h: Lienzo(w, h, 'f0301c', .95).caja(0, 0, 1, .10, '1a1214', luz=.1).caja(0, .90, 1, 1, '1a1214', luz=.1).caja(.30, .10, .42, .90, 'fff4e0').caja(.60, .10, .72, .90, 'fff4e0'))
    for i in range(n): u = u0 + (u1 - u0) * (i + .5) / n; f.caja(max(.01, u - .24), min(f.L - .01, u + .24), z - .3 - .10 * math.sin(math.pi * (i + .5) / n), z + .3 - .10 * math.sin(math.pi * (i + .5) / n), d - .4, d, 'farol', e=.95)
    f.R.viga((*f.p(u0, d), f.g + z + .36), (*f.p(u1, d), f.g + z + .36), .05, '2a2a30'); f.R.luz(f.p((u0 + u1) / 2, 2.), 'ff7040', .8, 7)


def bandas(f, z0, z1, paso, tex='ventanas', alto=2.0, u0=.5, u1=None, col='ffffff'):
    for j in range(int((z1 - z0) / paso)): f.piel(z0 + j * paso, z0 + j * paso + alto, tex, (7, alto), u0=u0, u1=f.L - .5 if u1 is None else u1, d=.05, col=col)


def daimon(R):
    """El cruce de Daimon y la avenida que va al templo."""
    f = R.frente((365.4, -7.6), (386.2, -10.1), (389.7, -7.2), (391.9, 10.7)); a, b = f.c[1:3]; f.piel(4.6, 39, 'vidrio_azul', (6.4, 7), col='d8e4ec'); [f.caja(max(0, float(u) - .25), min(f.L, float(u) + .25), 4.6, 39, 0, .6, col='2a2c34') for u in np.arange(0, f.L + .1, 5.2)]
    f.cartel(a - 7, 5.0, 12, 1.5, 'fm_n', lambda w, h: Lienzo(w, h, 'fafafa', .95).caja(0, 0, 1, .28, '1a9a5a').caja(0, .72, 1, 1, '1a6ac8').txt('Familymarc', .5, .5, .40, '1a6ac8', 'negra'), d=.8, luz='d0ffe0'); H(R, f, b + 5, 5.0, 8.6, 1.5, 'sb_n', 'SUBWAYO', '0c6a3a', 'ffe21c', 'negra', .7, d=.8, luz='a0ffb0'); H(R, f, (a + b) / 2, 34, 4.2, 3, 'dm_f', '大門', '2a2c34', BL, 'serif', luz='ffffff')
    f = R.frente((413.6, 19.5), (411.9, 4.5), (412.4, .8), (415.7, -9.5), (448.2, -13.4)); f.piel(4.6, 50, 'panel', (5, 5), col='f2f3f5'); bandas(f, 9, 49, 4.4, 'tira', 1.9); f.cartel(f.c[3] + 9, 46.6, 14, 3, 'sd_n', lambda w, h: lets(w, h, '昭和電光', 'f2f3f5', '1a3a8a', 'gorda', .7), d=.1, canto='f2f3f5', luz='c0d0ff')
    f = R.frente((437.8, -55.1), (439.1, -42.5), (430.9, -41.7)); a = f.c[1]; f.piel(4.6, 22.6, 'panel', (4, 4), col='b8623a'); bandas(f, 8, 22, 3.8, 'ventanas2', 1.8); H(R, f, a + 4, 5.4, 7.6, 2, 'yn_n', '吉田家', 'f07a14', BL, 'pincel', .75, d=.8, luz='ffb060'); H(R, f, 6, 5.4, 11, 2, 'yn_m', '吉田家　牛丼', 'f07a14', BL, 'pincel', .75, d=.8, luz='ffb060'); H(R, f, 6, 16, 8, 3, 'gk_n', '炭火焼肉 牛各', '1a1214', 'ffc040', 'serif', luz='ffb060')
    f = R.frente((430.3, -41.3), (422.6, -40.4)); f.piel(4.6, 33.6, 'panel', (3.8, 4), col='7a4a34'); bandas(f, 9, 33, 4, 'ventanas2', 1.9, u1=5); H(R, f, 3.8, 5.4, 7.4, 2, 'mt_n', '松野家', AM, '1a3a9a', d=.8, luz='ffe060')
    V(R, f, 6.9, 25.5, 2.0, 9, 'dv_1', '生350円', '1a2a9a', AM, 'gorda', borde='ffd21c', luz='a0a0ff'); V(R, f, 6.9, 16.6, 2.0, 8, 'dv_2', 'かんてき屋', 'f0a03c', '1a1214', 'pincel', luz='ffc070'); V(R, f, 6.9, 9.6, 1.9, 5.4, 'dv_3', '富士山そば', 'fbe8f0', '1a1214', 'pincel', luz='ffe0f0'); H(R, f, 3, 29, 5, 3, 'dv_4', 'カラオケ', RO, BL, 'pop', luz='ff7070')
    f = R.frente((421.7, -40.4), (417.7, -40.1)); f.piel(4.6, 14.6, 'azulejo', (3.4, 3.4), col='e8dcc8'); H(R, f, 2, 5.5, 3.8, 2, 'fk_n', '福来', RO, AM, 'pincel', luz='ff8050'); faroles(f, .2, 3.8, 7.2); V(R, f, 3.6, 11, 1.1, 6, 'fk_v', 'ら〜めん', AM, RO, luz='ffd860')
    f = R.frente((417.2, -39.6), (413.4, -39.3), (410.5, -42.1), (409.9, -50.5)); f.piel(4.4, 8, 'celosia', (3, 3), col='8a5a34'); H(R, f, f.c[2] + 4, 6.4, 7, 1.7, 'so_n', 'ギンダコ・ハイボール', '2a1a14', 'fff0d0', luz='ffd0a0'); faroles(f, .3, f.L - .3, 8.4); H(R, f, 2, 6.4, 3.4, 1.7, 'so_k', '銀だこ', 'c8202a', BL, 'pincel', luz='ff8070')
    f = R.frente((411.1, -50.7), (410.4, -61.9)); f.piel(4.6, 29.6, 'panel', (4, 4), col='dcd4c4'); bandas(f, 8.6, 29, 4, 'ventanas', 1.9); faroles(f, .4, f.L - .4, 7); V(R, f, 1, 13, 1.2, 9, 'iz_v', '居酒屋一軒め', BL, RO, 'pincel', luz='ffc0b0')
    f = R.frente((394.2, -53.2), (394.9, -43.8)); f.piel(4.6, 18.6, 'panel', (3.6, 3.6), col='e8c02c'); bandas(f, 9, 18, 3.8, 'ventanas2', 1.8); H(R, f, 6.6, 5.6, 5.4, 2, 'ik_n', '一角家', '1a1214', RO, 'pincel', luz='ff6050'); H(R, f, 2, 5.6, 3.6, 2, 'ik_m', '羊', 'f07a14', NE, 'pincel', luz='ffb060'); faroles(f, 4, f.L - .2, 7.4)
    f = R.frente((395.1, -43.3), (395.4, -38.7), (393.2, -36.4), (389.2, -34.8)); f.piel(4.6, 13.6, 'azulejo', (3.4, 3.4), col='c8b098'); H(R, f, f.L - 3, 5.8, 5.4, 1.9, 'ms_n', 'ます家', '3a2418', 'fff0d0', 'pincel', luz='ffd0a0'); V(R, f, f.c[1], 10, 1.2, 6, 'ms_v', '海鮮丼', '1a3a7a', BL, 'pincel', luz='a0c0ff')
    f = R.frente((387.8, -34.1), (376.7, -33.2)); f.piel(4.6, 43.6, 'panel', (4.4, 4.4), col='e4e2dc'); bandas(f, 9, 43, 4.2, 'ventanas', 2.1); V(R, f, .8, 15, 1.6, 12, 'dn_v', 'クリニック・整体', BL, '1a6a9a', luz='ffffff'); H(R, f, 6, 8, 9, 3, 'dn_n', '肩こり・整体 3F', 'd8ecf8', '2a5a9a')
    f = R.frente((349.8, -10.5), (357.9, -11.6)); f.piel(4.6, 12, 'azulejo', (3.4, 3.4), col='a8603c'); H(R, f, 4, 5.6, 6.6, 1.8, 'kf_n', '久緒里珈琲', '3a2014', 'ffe0b0', 'serif', luz='ffd090'); f = R.frente((359.5, -11.6), (363.9, -12.2)); f.piel(4.4, 7, 'celosia', (3, 3), col='6a4a30'); H(R, f, 2.2, 5.8, 3.8, 1.5, 'su_n', '武寿司', '14284a', BL, 'pincel', luz='a0b0ff'); faroles(f, .3, 4, 7.4)


def parque(R):
    """La avenida del parque: correo, oficinas, la municipalidad y el hotel."""
    f = R.frente((291.6, 1.2), (316.4, -1.7), (319.1, 20.9)); a = f.c[1]; f.piel(4.6, 39, 'panel', (5, 5), col='f0f0ee'); bandas(f, 9, 38, 4.2, 'ventanas', 2.1); H(R, f, 9, 6, 15, 2, 'po_n', '〒 芝公園郵便局', 'e02a1c', BL, luz='ff8070'); V(R, f, a - .4, 10, 1.4, 6, 'po_v', '〒ゆうびん', 'e02a1c', BL, luz='ff8070')
    f = R.frente((315.5, -22.7), (309.8, -22.2)); f.piel(4.6, 31.6, 'panel', (3.6, 4), col='c0a890'); bandas(f, 9, 31, 4, 'ventanas2', 2); H(R, f, 2.9, 6, 5.2, 2, 'mo_n', '洋食もん', '6a1a1a', 'ffe8c0', 'serif', luz='ffc090')
    f = R.frente((305.4, -21.6), (299.6, -20.8), (293.8, -40.1)); f.piel(4.6, 27.6, 'vidrio', (6, 6), col='d8dce0'); H(R, f, 2.9, 6, 5.4, 2, 'pk_n', 'PIKO PLACE', '1a2a1a', 'ff5a3a', 'righteous', luz='ff8060'); V(R, f, f.c[1], 13, 1.5, 9, 'pk_v', 'ビアバー', '1a2a1a', AM, luz='ffd060')
    f = R.frente((227.3, -12.2), (218.7, -11.1), (216.2, -29.2)); f.piel(4.6, 33.6, 'panel', (4.4, 4.4), col='d8dade'); bandas(f, 9, 33, 4, 'tira', 1.9); f.cartel(4.3, 5.4, 8, 1.5, 'fm_n', d=.8, luz='d0ffe0'); f.cartel(f.c[1] + 9, 5.4, 12, 1.5, 'fm_n', d=.8)
    f = R.frente((239.5, -13.8), (230.4, -12.6)); f.piel(4.6, 38.6, 'balcon', (4.6, 7), col='e8e4dc')
    f = R.frente((245.9, 73.8), (267.5, 71.0)); f.piel(4.6, 10, 'ventanas', (6, 4.4), col='c89078'); H(R, f, 10.8, 7.6, 12, 2, 'mi_n', '港区役場', '8a4a34', BL, 'serif', luz='ffe0d0')
    f = R.frente((271.2, 70.5), (315.9, 64.6), (322.1, 112.1)); f.piel(4.6, 10, 'ventanas', (6, 4.4), col='c89078'); H(R, f, 22, 7.6, 16, 2, 'mi_n', '港区役場', '8a4a34', BL, 'serif', luz='ffe0d0')
    f = R.frente((274.6, -77.2), (291.1, -28.0)); f.piel(4.6, 27, 'panel', (6, 6), col='eceef0'); bandas(f, 9, 27, 4.4, 'tira', 1.8); H(R, f, f.L - 9, 24, 14, 3, 'te_n', '東京電気 銀座支社', 'eceef0', 'd8202c', luz='ffd0d0')
    f = R.frente((242.2, -128.3), (240.8, -161.2)); f.piel(4.6, 10.6, 'celosia', (6, 6), col='b8a088'); f = R.frente((287.9, -127.6), (244.4, -125.7)); f.piel(4.6, 10.6, 'celosia', (6, 6), col='b8a088'); H(R, f, 21, 8.4, 22, 2.4, 'ho_n', '東京プリンセス パークタワー', '4a3a2a', 'ffe8b0', 'serif', luz='ffe0a0')


def torre(R):
    """Alrededor de la torre: el salon de autos, el supermercado y la esquina del telefono."""
    f = R.frente((-347.4, -45.6), (-342.1, -55.5)); f.piel(4.6, 30, 'vidrio', (6, 6.4), col='e8f0f4'); f.cartel(f.L / 2, 24, 6, 6, 'bm_n', lambda w, h: Lienzo(w, h, 'f0f2f4', .8).disco(.5, .5, .46, '1a1c22').disco(.5, .5, .30, 'ffffff').poli([(.5, .5), (.5, .2), (.72, .28), (.8, .5)], '2a8ad8').poli([(.5, .5), (.5, .8), (.28, .72), (.2, .5)], '2a8ad8').txt('BNW', .5, .13, .12, 'ffffff', 'negra'), d=.4, luz='c0e0ff')
    f = R.frente((-341.7, -56.4), (-333.1, -72.7), (-315.1, -62.9)); a = f.c[1]; f.piel(4.6, 28, 'panel', (4.6, 4.6), col='e0dcd4'); bandas(f, 9, 28, 4, 'ventanas', 2); H(R, f, a + 6, 6, 9, 2, 'au_n', 'auu ショップ', 'f06a14', BL, 'pop', luz='ffa060'); H(R, f, a - 6, 6, 9, 2, 'au_n', 'auu ショップ', 'f06a14', BL, 'pop')
    f = R.frente((-398.2, 62.2), (-381.5, 24.3)); f.piel(4.6, 35, 'balcon', (4.6, 7), col='e4dccc'); H(R, f, 12, 6, 14, 2, 'ma_n', 'マルエトス プチ', '1a8a4a', BL, luz='a0ffb0')
    f = R.frente((-363.8, 34.4), (-379.6, 70.4)); f.piel(4.6, 31, 'balcon', (4.6, 7), col='e4dccc'); H(R, f, 12, 6, 14, 2, 'ma_n', 'マルエトス プチ', '1a8a4a', BL, luz='a0ffb0'); H(R, f, 28, 6, 9, 2, 'mm_n', 'マミークリーニング', 'f08ab0', BL, 'pop', luz='ffb0d0')


def armar(R):
    for f in (daimon, parque, torre): f(R)
