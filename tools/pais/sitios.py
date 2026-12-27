"""Lugares famosos sueltos por el pais, al costado de una ruta y lo mas cerca posible de donde quedan de verdad.
Cada uno tiene su marco: el origen al borde de la ruta, `v` hacia adentro y `u` hacia la derecha. `perfil` da la altura del suelo respecto de la ruta; lo que se construye
(torii, templos, castillos, escaleras) sale en `hitos` y `caminos` y lo dibuja src/pais/pais_sitio.gd.
hito: [pieza, u, v, mirando_u, mirando_v, radio de terreno parejo, linea]"""
import math
import numpy as np
from scipy.ndimage import map_coordinates
from scipy.spatial import cKDTree
import japon as J
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((np.asarray(x, float) - a) / (b - a), 0, 1))
VOLVER = (0, -1); FUJI = (108., -5226.)
# puntos por donde se obliga a pasar a las rutas, y las vueltas que arman
PASOS = {'nachi': (33.70, 135.80), 'meoto': (34.50, 136.62), 'kumamoto': (32.85, 130.90), 'takachiho': (32.72, 131.25), 'beppu': (33.30, 131.30), 'imabari': (34.02, 132.98), 'shimonada': (33.62, 132.72), 'kochi': (33.60, 133.55), 'naruto': (34.15, 134.40), 'harima': (34.90, 134.62),
         'tottori': (35.47, 134.10), 'matsue': (35.38, 133.05), 'nagato': (34.37, 131.15), 'biei': (43.45, 142.40), 'obihiro': (42.95, 143.10), 'hitachi': (36.42, 140.42), 'nagano': (36.76, 138.35), 'niigata': (37.75, 139.05), 'shonai': (38.68, 139.93)}
LAZOS = [('osaka', 'nachi'), ('nachi', 'meoto'), ('meoto', 'nagoya'), ('fukuoka', 'kumamoto'), ('kumamoto', 'takachiho'), ('takachiho', 'beppu'), ('beppu', 'fukuoka'), ('onomichi', 'imabari'), ('imabari', 'shimonada'), ('shimonada', 'kochi'), ('kochi', 'naruto'), ('naruto', 'harima'), ('harima', 'onomichi'),
         ('kinosaki', 'tottori'), ('tottori', 'matsue'), ('matsue', 'hiroshima'), ('matsue', 'nagato'), ('nagato', 'fukuoka'), ('sapporo', 'biei'), ('biei', 'obihiro'), ('obihiro', 'sapporo'), ('akihabara', 'hitachi'), ('hitachi', 'ouchi'), ('oze', 'nagano'), ('nagano', 'niigata'), ('niigata', 'shonai'), ('shonai', 'ginzan'), ('suwa', 'nagano')]
NOMBRES = {'nachi': 'Ruta de Kumano', 'meoto': 'Ruta de Ise', 'kumamoto': 'Ruta de Aso', 'takachiho': 'Ruta de Aso', 'beppu': 'Ruta de los Baños', 'imabari': 'Ruta de las Islas', 'shimonada': 'Ruta del Atardecer', 'kochi': 'Ruta de los Peregrinos', 'naruto': 'Ruta de los Peregrinos', 'tottori': "San'indō", 'matsue': "San'indō", 'nagato': "San'indō",
           'biei': 'Ruta de los Parches', 'obihiro': 'Ruta de los Parches', 'hitachi': 'Ruta de la Costa de Jōban', 'nagano': 'Ruta de los Alpes', 'niigata': 'Ruta del Mar de Japón', 'shonai': 'Ruta del Mar de Japón'}


def S(n, jp, la, lo, tipo, L, A, texto, **k): return dict(n=n, jp=jp, ll=(la, lo), tipo=tipo, L=L, A=A, texto=texto, **k)


SITIOS = {
    'inari': S('Fushimi Inari', '伏見稲荷大社', 34.967, 135.777, 'monte', 250, 80, 'Miles de torii rojos que suben el monte, uno pegado al otro. Los zorros llevan los mensajes.'),
    'nara': S('Parque de Nara', '奈良公園', 34.685, 135.843, 'llano', 205, 105, 'Los ciervos hacen reverencia para pedir galletas, y adentro del salón está el Buda gigante.'),
    'nachi': S('Cascada de Nachi', '那智の滝', 33.669, 135.890, 'monte', 235, 85, 'La cascada más alta de Japón, con la pagoda roja enfrente.'),
    'meoto': S('Rocas casadas de Meoto Iwa', '夫婦岩', 34.509, 136.788, 'mar', 150, 70, 'Dos rocas unidas por una soga sagrada. Dicen que cuidan a las parejas.'),
    'himeji': S('Castillo de Himeji', '姫路城', 34.839, 134.694, 'llano', 275, 112, 'El castillo de la garza blanca, con su foso y sus cerezos.', foso=(150, 66, 100), loma=9),
    'osakajo': S('Castillo de Osaka', '大阪城', 34.687, 135.526, 'llano', 275, 112, 'Techos verdes, tigres dorados y un foso ancho como un río.', foso=(150, 66, 100), loma=8),
    'takeda': S('Ruinas de Takeda', '竹田城跡', 35.300, 134.829, 'monte', 265, 95, 'El castillo del cielo: al amanecer, las nubes quedan abajo.'),
    'tottori': S('Dunas de Tottori', '鳥取砂丘', 35.541, 134.229, 'mar', 230, 120, 'Un desierto pegado al mar.'),
    'motonosumi': S('Santuario Motonosumi', '元乃隅神社', 34.425, 131.063, 'mar', 190, 75, 'Ciento veintitrés torii bajan hasta el acantilado.'),
    'takachiho': S('Garganta de Takachiho', '高千穂峡', 32.702, 131.300, 'llano', 210, 110, 'Paredes de piedra negra, agua verde y una cascada en el medio.'),
    'fujien': S('Túnel de glicinas', '河内藤園', 33.832, 130.792, 'llano', 150, 60, 'Un techo entero de flores violetas que cuelgan.'),
    'shimonada': S('Estación Shimonada', '下灘駅', 33.655, 132.589, 'mar', 150, 80, 'Un andén, un banco y el mar. Nada más.'),
    'jigokudani': S('Monos de Jigokudani', '地獄谷野猿公苑', 36.733, 138.462, 'monte', 165, 65, 'Los monos de la nieve se bañan en agua termal todo el invierno.', nieve=1),
    'hitachi': S('Colina azul de Hitachi', '国営ひたち海浜公園', 36.401, 140.591, 'llano', 235, 110, 'Millones de florcitas celestes: no se sabe dónde termina la colina y empieza el cielo.'),
    'yamadera': S('Yamadera', '山寺（立石寺）', 38.312, 140.437, 'monte', 255, 80, 'Mil escalones entre cedros hasta el balcón que cuelga de la roca.'),
    'haguro': S('Escalera del monte Haguro', '羽黒山', 38.702, 139.983, 'monte', 300, 75, 'La escalera de piedra más larga de Japón: 2.446 escalones entre cedros gigantes, y una pagoda sola en el bosque.'),
    'biei': S('Estanque azul de Biei', '青い池', 43.493, 142.614, 'llano', 215, 115, 'Agua celeste con árboles blancos adentro, y al lado los campos de lavanda.'),
    'gotokuji': S('Templo de los gatos', '豪徳寺', 35.649, 139.560, 'llano', 105, 45, 'De acá salió el gato que saluda. Hay cientos, uno por cada deseo cumplido.'),
    'matsuri': S('Festival de verano de Akai', '赤い夏祭り', 35.42, 139.30, 'llano', 200, 78, 'Puestos de comida, faroles de papel y tambores. A las ocho de la noche empiezan los fuegos artificiales.'),
    # aeropuertos: terreno llano, la terminal contra la ruta y la pista al fondo (src/pais/aeropuerto.gd)
    'haneda': S('Aeropuerto de Haneda', '羽田空港', 35.55, 139.78, 'llano', 330, 330, 'La puerta de Tokio: desde la terraza se ven salir los aviones.', aire='tokyo'),
    'kansai': S('Aeropuerto de Kansai', '関西国際空港', 34.43, 135.23, 'llano', 330, 330, 'El aeropuerto de Osaka, Kioto y Nara.', aire='osaka'),
    'chitose': S('Aeropuerto Shin-Chitose', '新千歳空港', 42.78, 141.68, 'llano', 330, 330, 'La puerta de Hokkaidō, casi siempre con nieve.', aire='sapporo', nieve=1),
    'fukuokaap': S('Aeropuerto de Fukuoka', '福岡空港', 33.58, 130.45, 'llano', 330, 330, 'El aeropuerto de Kyūshū, a un paso de la ciudad.', aire='fukuoka'),
    'sendai': S('Aeropuerto de Sendai', '仙台空港', 38.14, 140.92, 'llano', 330, 330, 'El aeropuerto del norte: de acá salen las rutas a Ouchi y a Yamadera.', aire='tohoku'),
    # los lugares de las fotos que mando el usuario (26/12)
    'enoden': S('Paso a nivel del Enoden', '江ノ電 鎌倉高校前', 35.3067, 139.5006, 'mar', 175, 92, 'El trencito verde pasa pegado al mar y la barrera amarilla baja despacio. El cruce más fotografiado de Japón.'),
    'oyama': S('Templo de Ōyama', '大山寺', 35.440, 139.230, 'monte', 215, 78, 'Una escalera con faroles de piedra en el medio, entre arces rojos y niebla. Los niñitos de piedra llevan baberos.'),
    'hirosaki': S('Parque de Hirosaki', '弘前公園', 40.608, 140.464, 'llano', 235, 100, 'Dos mil seiscientos cerezos se reflejan en el foso. Cuando caen, el agua se vuelve rosa.', foso=(130, 46, 82), loma=6),
    'kumanoimasu': S('Santuario Kamishikimi', '上色見熊野座神社', 32.840, 131.156, 'monte', 235, 72, 'Faroles cubiertos de musgo, cedros altísimos y una escalera que parece llevar a otro mundo.'),
    'saiko': S('Saiko Iyashi no Sato', '西湖いやしの里', 35.501, 138.665, 'llano', 210, 100, 'Casas de paja alrededor de un estanque, y el Fuji justo detrás.', mira='fuji'),
    'matsumoto': S('Castillo de Matsumoto', '松本城', 36.239, 137.969, 'llano', 275, 112, 'El castillo cuervo: negro, de seis pisos, reflejado en el foso. De noche lo iluminan.', foso=(150, 62, 98), loma=5),
    'sado': S('Puente rojo de Yajima', '矢島・経島', 37.811, 138.241, 'mar', 170, 84, 'Un puente rojo hasta un islote con pinos, agua turquesa y botes redondos como un barril.', isla=(8, 56, 23, 4.2)),
}


def perfil(k, s, u, v, D):
    """altura del suelo respecto de la ruta y cuanto manda (0 a 1)"""
    L, A = s['L'] if s['tipo'] != 'mar' else D, s['A']; w = ss(A + 55, A, abs(u)) * ss(L + 60, L, v) * ss(0, 14, v); y = np.zeros_like(u); r = np.hypot
    sub = lambda a, b, m: np.clip(v - a, 0, b - a) * m
    if k == 'inari': y = sub(74, 222, .29)
    elif k == 'nachi': y = sub(46, 150, .19) + 56 * ss(196, 216, v + .0010 * u * u)
    elif k == 'yamadera': y = sub(40, 216, .40) + 14 * ss(26, 60, abs(u)) * ss(120, 200, v)
    elif k == 'haguro': y = sub(78, 258, .37)
    elif k == 'oyama': y = sub(46, 156, .37)
    elif k == 'kumanoimasu': y = sub(34, 188, .33)
    elif k == 'saiko': y = -3.4 * ss(33, 20, r((u + 26) / 1.35, v - 92))
    elif k == 'takeda': y = sub(26, 196, .33) * ss(110, 60, abs(u)) ** .6
    elif k == 'jigokudani': y = sub(20, 130, .10) + 26 * ss(24, 62, abs(u)) * ss(20, 80, v)
    elif k == 'hitachi': y = 27 * np.exp(-(u ** 2 + (v - 135) ** 2) / (2 * 47 ** 2))
    elif s.get('foso'): c, a, b = s['foso']; m = np.maximum(abs(u), abs(v - c)); y = s['loma'] * ss(a - 10, a - 32, r(u, v - c))
    elif k == 'takachiho': c = 112 + 9 * np.sin(u / 38); y = -27 * ss(25, 9, abs(v - c))
    elif k == 'tottori': y = 1.5 + 17 * np.exp(-((v - .56 * D + 12 * np.sin(u / 45)) / 27) ** 2) + 6 * np.exp(-((v - .24 * D - 9 * np.sin(u / 33 + 1)) / 17) ** 2)
    elif k == 'motonosumi': y = None
    elif k == 'biei': y = -4.5 * ss(40, 22, r((u + 48) / 1.25, v - 112))
    return y, w


def agua(k, s, u, v):
    """donde hay agua y a que altura respecto de la ruta"""
    if s.get('foso'): c, a, b = s['foso']; m = np.maximum(abs(u), abs(v - c)); return (m > a + 3) & (m < b - 3), -2.6
    if k == 'takachiho': return (abs(v - 112 - 9 * np.sin(u / 38)) < 13) & (abs(u) < s['A'] + 20), -25.
    if k == 'biei': return np.hypot((u + 48) / 1.25, v - 112) < 31, -1.7
    if k == 'saiko': return np.hypot((u + 26) / 1.35, v - 92) < 24, -1.2
    return None, 0


def armar(k, s, D):
    """hitos y caminos en el marco del sitio"""
    H, C = [], []; h = lambda p, u, v, f=VOLVER, r=0, l=(): H.append([p, u, v, *f, r, [list(q) for q in l]]); c = lambda p, w=2.6, t='piedra': C.append(dict(p=[list(q) for q in p], w=w, t=t))
    if s.get('aire'): c([(0, 2), (0, 40)], 9., 'blanco'); h('aeropuerto', 0, 0); h('cartel_sitio', -9, 7, (0, -1)); return H, C
    h('cartel_sitio', -9, 9, (0, -1)); h('estacionar', 0, 6)
    if k == 'inari':
        sen = [(26, 66), (18, 84), (-14, 108), (-20, 130), (12, 158), (16, 182), (-4, 206), (0, 224)]
        c([(0, 2), (0, 46)], 6.); c([(0, 46), (26, 50), (26, 66)], 3.4); c(sen, 3.); h('torii', 0, 13); h('puerta_chica', 0, 32, r=12); h('myojin', 0, 62, r=20); h('toriis_senda', 0, 0, l=sen); h('zorros', 0, 20); h('zorros', 26, 60); h('santuario', 0, 236, r=13)
    elif k == 'nara':
        c([(0, 2), (0, 126)], 8.); h('puerta', 0, 44, r=20); h('daibutsuden', 0, 158, r=36); h('ciervos', -46, 84, l=[(70, 0)]); h('ciervos', 48, 96, l=[(70, 0)]); h('faroles_fila', 0, 64, l=[(0, 64), (0, 124)]); h('galletas', 14, 24, (-1, 0)); h('pagoda_oscura', -78, 150, r=12)
    elif k == 'nachi':
        c([(0, 2), (0, 40), (16, 64), (10, 92), (-14, 110), (-8, 134), (4, 160)], 3.); h('torii', 0, 14); h('pagoda', -44, 106, (.3, -.95), 13); h('santuario', 36, 84, (-1, 0), 11); h('cascada_grande', 4, 190, l=[(56, 9)]); h('altar_agua', 4, 164); h('torii_piedra', 4, 156); h('pabellon', -11, 158, (1, 0)); h('pabellon', 19, 158, (-1, 0)); h('plaza_losas', 4, 158, l=[(12, 7)])
    elif k == 'meoto':
        c([(0, 2), (0, D - 34), (10, D - 15)], 3.6); h('torii', 0, D - 40); h('santuario', -26, D - 40, (.6, .8), 11); h('rocas_casadas', 10, D + 24, (0, -1)); h('ranas', 14, D - 22)
    elif k in ('himeji', 'osakajo'):
        q = s['foso'][0]; c([(0, 2), (0, 44)], 6.); c([(0, 44), (0, 90)], 6., 'puente'); c([(0, 90), (0, q - 24)], 6.); h('castillo' if k == 'himeji' else 'castillo_verde', 0, q, r=30); h('muralla', 0, q, l=[(60, 0)], f=VOLVER); h('puerta_castillo', 0, q - 60); h('cerezos', 0, q, l=[(s['foso'][2] + 7, 0)])
    elif k == 'takeda':
        c([(0, 2), (0, 26), (38, 66), (-34, 104), (30, 144), (0, 184), (0, 246)], 2.6); h('ruinas', 0, 222, r=40); h('torii', 0, 14); h('nubes', 0, 130); h('banco', 26, 236, (1, 0))
    elif k == 'tottori': c([(0, 2), (0, 26)], 4., 'tablas'); h('banco', 8, 24, (0, 1)); h('sombrillas', -12, 30); h('banderines', 0, .56 * D)
    elif k == 'motonosumi':
        sen = [(0, 24), (16, .30 * D), (2, .44 * D), (-16, .56 * D), (-6, .70 * D), (12, .82 * D), (4, D - 16)]
        c([(0, 2), (0, 24)], 4.); c(sen, 2.8); h('torii_buzon', 0, 16); h('toriis_senda', 0, 0, l=sen); h('zorros', 0, 21); h('santuario', -22, 26, (1, 0), 11); h('banco', 12, D - 14, (0, 1))
    elif k == 'takachiho':
        c([(0, 2), (0, 30), (34, 52), (38, 78)], 3.); c([(38, 78), (38, 146)], 3.4, 'puente'); c([(38, 146), (0, 168), (-40, 160)], 3.); h('basalto', 0, 112, l=[(100, 0)]); h('cascada', -26, 140, l=[(25, 4)]); h('botes_garganta', 0, 112); h('torii', 0, 14); h('santuario', -44, 176, r=11); h('banco', 26, 72, (0, 1))
    elif k == 'fujien': t = [(0, 28), (6, 60), (-6, 96), (0, 128)]; c([(0, 2), (0, 28)], 4.); c(t, 5.); h('glicinas', 0, 0, l=t); h('banco', 10, 24, (0, 1)); h('glicina_domo', 0, 142)
    elif k == 'shimonada': c([(0, 2), (0, D - 30)], 3.); h('estacion_mar', 0, D - 20, (0, 1), 26)
    elif k == 'jigokudani': c([(0, 2), (0, 24), (8, 60), (-4, 96), (0, 116)], 2.8, 'tablas'); h('onsen_monos', 0, 134, r=17); h('monos', 0, 100, l=[(26, 0)])
    elif k == 'hitachi':
        sen = [(0, 2), (0, 40), (44, 78), (54, 122), (30, 164), (-14, 172), (-42, 142), (-30, 112), (0, 104), (18, 126), (0, 137)]; c(sen, 3.4, 'blanco'); h('campana', 0, 146, r=10); h('banco', 10, 132, (.7, -.7)); h('flores_azules', 0, 135, l=[(88, 0)])
    elif k == 'yamadera':
        c([(0, 2), (0, 40), (18, 66), (-16, 92), (16, 120), (-14, 148), (14, 176), (0, 206), (0, 222)], 2.8); h('puerta_chica', 0, 28, r=11); h('templo_chico', -34, 98, (1, 0), 13); h('salon_colgado', 34, 184, (0, -1), 0); h('templo_chico', 0, 236, r=14); h('campana', 34, 116, (-1, 0), 8); h('jizos', 0, 0, l=[(18, 66), (-16, 92), (16, 120)])
    elif k == 'haguro':
        c([(0, 2), (0, 78)], 3.4); c([(0, 78), (0, 262)], 5.); h('torii', 0, 16); h('pagoda_vieja', -26, 58, (1, 0), 12); h('puente_rojo', 0, 0, l=[(0, 28), (0, 40)]); h('salon_paja', 0, 284, r=20); h('faroles_fila', 0, 78, l=[(0, 84), (0, 256)]); h('cedros', 0, 0, l=[(0, 78), (0, 262)])
    elif k == 'biei': c([(0, 2), (0, 60), (2, 120), (-4, 168)], 3., 'tablas'); h('estanque_azul', -48, 112, l=[(46, 34)]); h('banco', -4, 104, (-1, 0)); h('lavanda', 58, 118, l=[(48, 0)]); h('puesto_helado', 12, 30, (-1, 0), 5)
    elif k == 'gotokuji': c([(0, 2), (0, 74)], 4.); h('puerta_chica', 0, 26, r=11); h('templo_chico', 0, 88, r=15); h('gatos', 24, 62, (-1, 0), 9); h('pagoda_chica', -28, 60, (1, 0), 9); h('campana', -24, 34, (1, 0), 7)
    elif k == 'matsuri':
        c([(0, 2), (0, 122)], 9.); c([(-13, 134), (-9, 146), (0, 150), (9, 146), (13, 134), (9, 122), (0, 118), (-9, 122), (-13, 134)], 7.); c([(0, 152), (0, 172)], 4.4)
        h('torii', 0, 22); h('zorros', 0, 28); h('farolitos', 0, 0, l=[(0, 32), (0, 116)]); h('yagura', 0, 134, (0, -1), 22); h('santuario', 0, 186, r=13); h('fuegos', 0, 290)
        for i in range(24): h('puesto_feria', (-7.2, 7.2)[i % 2], 42.3 + i // 4 * 12.5 + 4.2 * (i // 2 % 2), ((1, 0), (-1, 0))[i % 2], 0, [((i // 2 + 6 * (i % 2)) % 12, 0)])      # de a dos entre poste y poste
        for i, (u, v) in enumerate([(-24, 126), (24, 126), (-24, 144), (24, 144)]): h('banco_jp', u, v, (1 if u < 0 else -1, 0))
        h('carro_ramen', -25, 112, (1, 0)); h('carro_ramen', 25, 112, (-1, 0)); h('toro_musgo', -5, 158); h('toro_musgo', 5, 158); h('cerezos', 0, 134, l=[(40, 0)])
    elif k == 'enoden':
        h('canal_kamakura', -54, D - 64)
        c([(0, 2), (0, D - 22)], 7., 'asfalto'); c([(-86, D - 18), (86, D - 18)], 7., 'asfalto'); h('via_enoden', 0, D - 40, l=[(-88, D - 40), (-30, D - 40), (30, D - 40), (88, D - 40)]); h('cruce', 0, D - 40, r=16); h('anden_madera', 44, D - 40, (0, 1)); h('claro', 34, D - 44, r=15); h('claro', 56, D - 44, r=15); h('postes_calle', 0, 0, l=[(0, 16), (0, D - 52)]); h('baranda_mar', 0, 0, l=[(-88, D - 12), (88, D - 12)]); h('furgoneta', 1.9, D - 52, (0, 1)); h('isla_mar', -70, D + 230); h('banco', -9, D - 30, (0, 1)); h('hortensias', 0, 0, l=[(-7, 22), (-7, D - 52)])
        for q, (u, v) in enumerate([(-14, D - 62), (14.5, D - 66), (-14.5, D - 78), (14, D - 82), (-14, D - 94), (15, D - 98), (-15, D - 112), (14, D - 114), (-14, D - 130), (14.5, D - 132), (28, D - 70), (-28, D - 74), (29, D - 92), (-29, D - 98)]): h('casita_mar', u, v, (1 if u < 0 else -1, 0), 8, [(q, 0)])
    elif k == 'oyama':
        c([(0, 2), (0, 44)], 5.); c([(-2.05, 44), (-2.05, 160)], 4.1); c([(2.05, 44), (2.05, 160)], 4.1); c([(0, 160), (0, 172)], 6.); h('torii_piedra', 0, 15); h('faroles_centro', 0, 0, l=[(0, 47), (0, 156)]); h('arces', 0, 0, l=[(0, 30), (0, 166)]); h('jizos_lado', 0, 0, l=[(0, 50), (0, 150)]); h('templo_chico', 0, 186, r=17); h('campana', 24, 172, (-1, 0), 8); h('niebla', 0, 0, l=[(0, 70), (0, 160)])
    elif k == 'hirosaki':
        q, a, b = s['foso']; c([(0, 2), (0, q - b - 2)], 6.); c([(0, q - b - 2), (0, q - a + 2)], 5., 'puente'); c([(0, q - a + 2), (0, q - 14)], 5.); h('castillito', 0, q, r=20); h('cerezos', 0, q, l=[(b + 6, 0)]); h('cerezos_foso', 0, q, l=[(a - 5, 0)]); h('botes_foso', 0, q, l=[(b - 9, 0)]); h('petalos', 0, q, l=[(b, 0)]); h('faroles_papel', 0, 0, l=[(0, 12), (0, q - b - 6)]); h('banco_jp', 12, q - b - 5, (0, 1))
    elif k == 'kumanoimasu':
        c([(0, 2), (0, 32)], 3.4); c([(0, 32), (0, 196)], 3.2, 'musgo'); h('torii_piedra', 0, 26); h('faroles_musgo', 0, 0, l=[(0, 34), (0, 190)]); h('cedros', 0, 0, l=[(0, 24), (0, 204)]); h('santuario', 0, 210, r=13); h('niebla', 0, 0, l=[(0, 60), (0, 190)])
    elif k == 'saiko':
        c([(0, 2), (0, 40), (12, 66), (16, 100), (4, 128), (-28, 134), (-60, 124)], 3.6, 'tierra'); c([(16, 100), (34, 120), (40, 150)], 3., 'tierra'); h('molino_chico', 18, 129, (-1, 0)); h('kimono_rojo', 5, 62, (0, -1)); h('juncos', -26, 92, l=[(37, 27)]); h('cerezos_sueltos', 0, 0, l=[(-12, 40), (32, 52), (-62, 70), (54, 100)]); h('banco', 8.6, 84, (-1, 0))
        for q, (u, v, a, b) in enumerate([(-24, 40, .5, .9), (30, 62, -1, .2), (36, 92, -1, 0), (-14, 152, .2, -1), (-46, 150, .4, -1), (-78, 112, 1, -.3), (22, 160, -.4, -1), (60, 142, -1, -.2)]): h('casa_paja', u, v, (a, b), 11, [(q, 0)])
    elif k == 'matsumoto':
        q, a, b = s['foso']; c([(0, 2), (0, q - b - 2)], 6.); c([(0, q - b - 2), (0, q - a + 2)], 5., 'puente'); c([(0, q - a + 2), (0, q - 20)], 6.); h('castillo_negro', 0, q, r=28); h('muralla', 0, q, l=[(a - 8, 0)]); h('puerta_castillo', 0, q - a + 8); h('cajas_luz', 0, 0, l=[(0, 10), (0, q - b - 5)]); h('pinos_foso', 0, q, l=[(b + 7, 0)])
    elif k == 'sado':
        c([(0, 2), (0, 30), (8, D - 26), (8, D - 6)], 3.6); c([(8, D - 6), (8, D + 36)], 3.4, 'arco'); h('torii', 0, 16); h('islote', 8, D + 56, l=[(21, 0)]); h('tinas', 8, D + 14); h('casita_mar', -26, D - 40, (0, 1), 9, [(1, 0)]); h('banco', 18, D - 16, (0, 1)); h('rocas_mar', 8, D + 40)
    return H, C


def elegir(P, Y, TR, puente, H, T, X, Z, dmin):
    """para cada sitio: el punto de ruta y el lado que mejor le quedan"""
    ar = cKDTree(P); x0, z0, p0 = X[0, 0], Z[0, 0], X[0, 1] - X[0, 0]; en = lambda M, x, z: map_coordinates(M, [(np.asarray(z) - z0) / p0, (np.asarray(x) - x0) / p0], order=1, mode='nearest'); Tf = T.astype(float); o = {}; ocup = []
    cand = []
    for t, (ids, _, _) in enumerate(TR):
        for j in range(12, len(ids) - 12, 3):
            i = ids[j]; q = ids[j - 10:j + 11]
            if puente[q].any() or max(abs(np.diff(Y[q]))) > .42: continue
            d = P[ids[j + 4]] - P[ids[j - 4]]; d /= np.hypot(*d); d2 = P[ids[j + 11]] - P[ids[j - 11]]; d2 /= np.hypot(*d2)
            if abs(d @ d2) < .985: continue
            cand += [(i, -d[1], d[0]), (i, d[1], -d[0])]
    I = np.array([c[0] for c in cand]); F = np.array([c[1:] for c in cand])
    for k, s in SITIOS.items():
        r = np.array(J.crudo(*s['ll'])); dis = np.hypot(*(P[I] - r).T); mejor = None
        for q in np.argsort(dis)[:900]:
            if mejor and dis[q] > mejor[0] + 160: break
            i, f = I[q], F[q]; O = P[i] + f * 9.; g = np.array([-f[1], f[0]]); L, A = s['L'], s['A']; D = 0
            if s['tipo'] == 'mar':
                vv = np.arange(40, 420, 8.); a = en(Tf, *(O[:, None] + f[:, None] * vv)) > .5; n = np.argmin(a)
                if a.all() or not a[:n].all() or a[n:n + 8].any() or vv[n] < 88 or vv[n] > 330: continue
                D = float(vv[n]) - 4; L = D
                if (en(Tf, *(O[:, None] + g[:, None] * np.array([-40., 40.]) + f[:, None] * (D + 34))) > .5).any(): continue
            uu, vv = np.meshgrid(np.linspace(-A, A, 7 if A < 200 else 17), np.linspace(18, L, 9)); xx, zz = O[0] + g[0] * uu + f[0] * vv, O[1] + g[1] * uu + f[1] * vv
            if en(dmin, xx, zz).min() < 45: continue
            tie = en(Tf, xx, zz)
            if s['tipo'] != 'mar' and tie.min() < .5 or s['tipo'] == 'mar' and tie[:-1].mean() < .85: continue
            m = vv > 34; dd, _ = ar.query(np.column_stack((xx[m], zz[m])))
            if dd.min() < 27 or any(math.hypot(O[0] + f[0] * L / 2 - a, O[1] + f[1] * L / 2 - b) < (L + c_) / 2 + 120 for a, b, c_ in ocup): continue
            h = en(H, xx, zz) - Y[i]; costo = dis[q] + ((-2.6 * np.clip(h[-1].mean(), -20, 55) + 60) if s['tipo'] == 'monte' else 3.2 * abs(h).mean() if s['tipo'] == 'llano' else 1.2 * abs(h[:-2]).mean() + .4 * abs(D - 170))
            if s['tipo'] == 'mar': an = np.radians(np.linspace(-50, 50, 9))[:, None]; ra = np.linspace(D + 60, D + 1200, 16)[None]; fx, fz = f[0] * np.cos(an) - f[1] * np.sin(an), f[0] * np.sin(an) + f[1] * np.cos(an); costo += 1500 * float((en(Tf, O[0] + fx * ra, O[1] + fz * ra) > .5).mean())      # mar abierto adelante
            if s.get('mira') == 'fuji': w_ = np.array(FUJI) - O; costo += 5000 * (1 - float(w_ @ f) / np.hypot(*w_)) + 1.5 * abs(np.hypot(*w_) - 1750)      # de frente a la montaña
            if mejor is None or costo < mejor[0]: mejor = (costo, dis[q], int(i), O, f, g, D)
        if mejor is None: print('SITIO SIN LUGAR', k); continue
        _, dd, i, O, f, g, D = mejor; O = O - f * 3.; L = D or s['L']; ocup.append((O[0] + f[0] * L / 2, O[1] + f[1] * L / 2, max(L, 1.6 * s['A']) if s.get('aire') else L)); o[k] = dict(O=O, f=f, g=g, D=D, y=float(Y[i]), i=i, lejos=round(dd))
    return o


def moldear(E, H, T, NIV, X, Z, dr):
    """cambia el relieve; devuelve las alturas de cada hito parejo"""
    for k, e in E.items():
        s = SITIOS[k]; O, f, g, D, y0 = e['O'], e['f'], e['g'], e['D'], e['y']; R = (D or s['L']) + s['A'] + 90; m = (abs(X - O[0]) < R) & (abs(Z - O[1]) < R); x, z = X[m] - O[0], Z[m] - O[1]; u, v = x * g[0] + z * g[1], x * f[0] + z * f[1]; w_r = ss(9, 24, dr[m]); h = H[m]; t = T[m]
        y, w = perfil(k, s, u, v, D)
        if k == 'motonosumi': y = np.interp(v, [0, 30, D - 12, D + 4], [0, 1.5, min(6.5 - y0, 0) if y0 > 6.5 else 0, min(5. - y0, 0)])
        elif s['tipo'] == 'mar' and k != 'tottori': y = np.interp(v, [0, 24, D - 34, D - 8, D + 6], [0, 0, 3.2 - y0, 2.6 - y0, .6 - y0])
        elif k == 'tottori': y = y + np.interp(v, [0, 30, D - 20, D], [0, 0, 1.2 - y0, .1 - y0])
        w = w * w_r
        if s['tipo'] == 'mar':      # la costa, derecha
            t = np.where((abs(u) < s['A']) & (v > 0), v < D, t); w = np.where(v > D + 4, 0, w * ss(D + 24, D, v) if k != 'motonosumi' else w); h = np.where((abs(u) < s['A']) & (v > D + 6), np.minimum(h, J_MAR - ss(D + 4, D + 60, v) * 5 - .8), h)
        h = h * (1 - w) + (y0 + y) * w
        if s.get('isla'): iu, iv, ir, ih = s['isla']; d = np.hypot(u - iu, v - D - iv); t = np.where(d < ir, True, t); h = np.where(d < ir + 10, np.maximum(h, J_MAR + (ih - J_MAR) * ss(ir + 6, ir - 12, d)), h)
        ag, na = agua(k, s, u, v); H_, C_ = armar(k, s, D)
        for q in H_:      # terreno parejo bajo los edificios
            if q[5]: d = np.hypot(u - q[1], v - q[2]); c = np.exp(-(d / 6.) ** 2) * w_r; e.setdefault('pisos', []); yc = float((h * c).sum() / max(c.sum(), 1e-9)); b = ss(q[5] + 20, q[5] + 3, d) * w_r; h = h * (1 - b) + yc * b
        if ag is not None:
            nl = y0 + na; ag = ag & (dr[m] > 26); h = np.where(ag, np.minimum(h, nl - 1.8), h); t = t & ~ag; dd = cKDTree(np.column_stack((x[ag], z[ag]))).query(np.column_stack((x, z)))[0]; n_ = NIV[m]; NIV[m] = np.where(dd < 75, nl, n_); h = np.where(~ag & (dd < 22) & t, np.maximum(h, nl + .9), h)
        H[m] = h; T[m] = t; e['hitos'], e['caminos'] = H_, C_
J_MAR = -1.6


def cambia_bioma(E, B, X, Z):      # B: bosque, cultivo, edificado, nieve cada 32 m
    for k, e in E.items():
        s = SITIOS[k]; L = e['D'] or s['L']; x, z = X - e['O'][0], Z - e['O'][1]; u, v = x * e['g'][0] + z * e['g'][1], x * e['f'][0] + z * e['f'][1]; w = ss(s['A'] + 80, s['A'], abs(u)) * ss(L + 90, L + 10, v) * ss(-60, -10, v)
        B[..., 1] *= 1 - w; B[..., 2] *= 1 - w
        if k in ('biei', 'hirosaki', 'matsumoto', 'saiko', 'oyama', 'sado'): B[..., 3] *= 1 - w      # sin nieve: la lavanda, los cerezos y los arces
        if s.get('nieve'): B[..., 3] = np.maximum(B[..., 3], w)
        q = {'inari': .85, 'haguro': .95, 'yamadera': .8, 'nachi': .85, 'jigokudani': .55, 'takachiho': .8, 'takeda': .3, 'fujien': .45, 'gotokuji': .35, 'matsuri': .25, 'oyama': .8, 'kumanoimasu': .95, 'hirosaki': .25, 'saiko': .2, 'matsumoto': .2, 'sado': .4, 'enoden': .1}.get(k, 0.); B[..., 0] = B[..., 0] * (1 - w) + q * w


def salida(E):
    o = []
    for k, e in E.items():
        s = SITIOS[k]; g, f = e['g'], e['f']; W = lambda u, v: [round(float(u * g[0] + v * f[0]), 2), round(float(u * g[1] + v * f[1]), 2)]
        ht = []
        for p, u, v, a, b, r, l in e['hitos']:
            lin = [] if not l else ([W(*q) for q in l] if len(l) > 1 else l[0]); ht.append([p, *W(u, v), *W(a, b), 0, r, lin])
        o.append(dict(id=k, n=s['n'], jp=s['jp'], t=s['texto'], o=[round(float(e['O'][0]), 2), round(e['y'], 2), round(float(e['O'][1]), 2)], f=[round(float(q), 4) for q in f], l=round(float(e['D'] or s['L'])), a=s['A'], d=round(e['D']), hitos=ht, caminos=[dict(p=[c for q in q_['p'] for c in W(*q)], w=q_['w'], t=q_['t']) for q_ in e['caminos']]))
    return o
