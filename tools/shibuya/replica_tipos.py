"""Fachadas comerciales de las ciudades, armadas por tipo a partir de fotos libres a nivel de calle (lista en LEEME.md): edificio de bares con
una placa por piso, frente forrado de lonas, karaoke, izakaya de madera, tienda grande con telones, hotel, sala de juegos y casa de comidas china.
Cada ciudad trae sus rubros y colores en replicas_<ciudad>.py. Los nombres son inventados o genericos."""
import __main__ as mundo
from shapely.geometry import Point
import shapely
from replica_dibujos import *

RO, AZ, AM, BL, NE, VE, NA = 'd8202c', '1a4ab0', 'ffd21c', 'ffffff', '16181f', '1f8a4a', 'f07a14'
PAR = ((RO, BL), (AZ, BL), (AM, RO), (NE, AM), (BL, RO), (VE, BL), (NA, BL), (NE, BL), (BL, AZ), ('6a1f7a', BL), ('12304a', AM), ('f4e6c8', '3a1c10'))
MURO = ('c9c4ba', 'a9a39a', 'd8d2c6', '8f97a5', 'b98d78', '7d8794', 'e2dccf', 'a8bcc4', 'c7a78c', '6c6f7c')
FU = ('gorda', 'dela', 'reggae', 'gorda', 'pincel', 'redonda', 'gorda')
GENTE = (0, 1, 3, 4, 6, 7, 9, 11)
cl = lambda t, *q: f'{t}_' + '_'.join(str(x) for x in q)


def farol(w, h, t, c=RO):
    """Farol de papel colgado, con sus varillas y la palabra."""
    L = Lienzo(w, h, c, .95); [L.linea([(0, k / 9), (1, k / 9)], mez(c, '1a0a10', .35), .015) for k in range(1, 9)]
    L.caja(.12, 0, .88, .07, NE, .1); L.caja(.12, .93, .88, 1, NE, .1); return L.col(t, .5, .14, .86, .62, 'fff4d8' if c != 'f6ead2' else '2a1810', 'pincel')


def lona(w, h, i, t, fo, sub):
    """Lona alta: personaje arriba, palabra grande y una linea chica."""
    L = Lienzo(w, h, fo, .85); r = w / h; f = 'reggae' if i % 2 else 'dela'
    if r > 1.25:
        k = min(.5, 1. / r); L.pega(cara(GENTE[i % 8]), 1 - k, 0, 1, 1); x = (1 - k) / 2
        return L.txt(t, x, .40, .36, 'ffffff', f, ancho=(1 - k) * .9, borde=INK, g=.05).txt(sub, x, .78, .15, 'fff0a0', 'gorda', ancho=(1 - k) * .86)
    L.pega(poster(GENTE[i % 8]) if r > .72 else cara(GENTE[i % 8], .16, 0, .68, .8), 0, 0, 1, .74)
    return L.txt(t, .5, .83, .12, 'ffffff', f, ancho=.92, borde=INK, g=.06).txt(sub, .5, .95, .05, 'fff0a0', 'gorda', ancho=.9)


def plato(w, h, k, t, fo):
    """Lona de comida: un bol o una fuente dibujados y la palabra al lado."""
    L = Lienzo(w, h, fo, .9); r = w / h; x, y, q = (.5, .36, .30 if r < 1 else .30) if r < 1.2 else (.20, .5, .40); ey = 1. if r < 1.2 else 1.
    L.disco(x, y, q, '1c1a22', ey=ey).disco(x, y, q * .92, ('c8602a', 'e8b048', 'd84a2a', 'f0e0b8')[k % 4], ey=ey)
    s = np.random.default_rng(k)
    for j in range(16):
        a, d = s.uniform(0, 6.28), s.uniform(0, q * .66); L.disco(x + math.cos(a) * d / max(r, 1), y + math.sin(a) * d * (1 if r >= 1 else r), q * .17, ('ffe9a8', '4aa84a', 'f4f0e6', 'b04a22', 'ffcf5a')[j % 5])
    if r < 1.2: return L.txt(t, .5, .82, .17, 'ffffff', 'pincel', ancho=.9, borde=INK, g=.05)
    return L.txt(t, .66, .5, .55, 'ffffff', 'pincel', ancho=.6, borde=INK, g=.05)


class Ciudad:
    def __init__(s, R, bares, comida, grandes, verticales, lonas, sem=5, chino=False, cuantos=80, lejos=165, ejes=()):
        s.R, s.bares, s.comida, s.grandes, s.vert, s.lonas, s.chino = R, bares, comida, grandes, verticales, lonas, chino; s.r = np.random.default_rng(sem); s.k = sem; R.at.tope = 2048; s.n = {}; s.usado = []
        s.pared = s.paredes(lejos, ejes); s.cuantos = cuantos

    def sig(s, c, q): s.n[c] = s.n.get(c, s.k) + 1; return s.n[c] % len(q)

    def paredes(s, lejos, ejes):
        """Paredes a la calle cerca de los focos: (distancia, a, b, largo, alto, edificio)."""
        o_ = []; asf = shapely.union_all([mundo.street]).buffer(.3); shapely.prepare(asf); hit = [Point(q[1], -q[2]) for q in mundo.AUTO.get('HITOS', []) if q[0] in ('corredor', 'cangrejo', 'noria_oval', 'pulpo', 'fugu', 'neon', 'noria')]
        con = {}
        for q in mundo.slots: con.setdefault(q['b'], []).append(Point(q['x'], q['n']))
        for bi, o in enumerate(mundo.all_b):
            if mundo.foco.distance(Point(o.c)) > lejos + 60 and all(e.distance(o.f) > 60 for e in ejes) or o.h < 7 or bi in mundo.LADO or bi in mundo.SACA or bi in mundo.passages: continue
            for F, hs, n in o.faces:
                if abs(n[2]) > .1: continue
                nn = n[:2] / np.linalg.norm(n[:2]); t = np.array([-nn[1], nn[0]]); u = F[:, :2] @ t; L = float(np.ptp(u))
                if L < 4 or L > 60: continue
                a, b = F[u.argmin()][:2], F[u.argmax()][:2]; m = (a + b) / 2; d = min([mundo.foco.distance(Point(m))] + [e.distance(Point(m)) for e in ejes])
                if d > lejos: continue
                z = F[:, 2] - mundo.BASE; g = float(s.R.ht(*(m + nn * 1.5))); H = float(z.max()) - g
                if H < 8 or z.min() > g + 1.5 or np.sort(z)[-2] < z.max() - 1: continue
                if sum(asf.contains(Point(m + nn * 2.6 + t * k * L)) for k in (-.4, 0, .4)) < 2 or any(mundo.foot.contains(Point(m + nn * 1.0 + t * k * L)) for k in (-.4, 0, .4)): continue
                if abs(float(s.R.ht(*(a + nn))) - float(s.R.ht(*(b + nn)))) > 1.6 or any(q.distance(shapely.LineString([a, b])) < 7.5 for q in hit): continue
                o_.append((d, a, b, L, H, bi))
        return sorted(o_, key=lambda q: q[0])

    # ---- tipos
    def base(s, f, z0, z1, mat, tam, col): f.piel(z0, z1, mat, tam, col=col); f.caja(0, f.L, z1 - .5, z1, 0, .25, col=mez(col, '3a3440', .25))

    def pila(s, f, u, z0, z1, w=1.5):
        """Banderas apiladas en la punta: una por negocio."""
        z = z0; i = s.sig('pi', PAR)
        while z + 2.6 < z1:
            k = s.sig('ba', s.bares); fo, c = PAR[(k + i) % len(PAR)]; h = 2.5; f.bandera(u, z + h / 2, w * .62, h, cl('pv', k, (k + i) % len(PAR)), P(verti, t=s.bares[k], fondo=fo, c=c, f=FU[k % 7]), px=52, luz='ffd8a0' if z < 9 else None); z += h + .12

    def bares_(s, f, H):
        """Edificio angosto de bares: ventanas chicas y una placa de color por piso."""
        L = f.L; col = MURO[s.sig('mu', MURO)]; s.base(f, 5.2, H - .1, ('ventanas2', 'panel', 'azulejo', 'ventanas')[s.sig('ma', range(4))], (4.6, 3.5), col); w = min(3.4, L * .5); lado = s.r.random() < .5; uu = L - w / 2 - .35 if lado else w / 2 + .35; z = 6.2
        while z + 1.9 < H - .8 and z < 34:
            k = s.sig('ba', s.bares); fo, c = PAR[(k * 5 + 3) % len(PAR)]; f.cartel(uu, z + .75, w, 1.45, cl('pi', k), P(placa, t=s.bares[k], fondo=fo, c=c, f=FU[k % 7], alto=.62), px=46, d=.3, luz='ffe0b0' if z < 8 else None); z += 1.62 if s.r.random() < .5 else 3.5
        s.pila(f, .3 if lado else L - .3, 5.6, min(H - 1, 26))
        if L > 6.5 and H < 40: s.techo(f, H)

    def techo(s, f, H):
        w = min(f.L * .9, 11.); k = s.sig('lo', s.lonas); t, sub, fo = s.lonas[k]
        if s.r.random() < .55: f.valla(f.L / 2, H + 1.4, w, w * .55, cl('lt', k), P(lona, i=k, t=t, fo=fo, sub=sub), px=44, d=-.6, luz='ffe8c0')
        else: k = s.sig('gr', s.grandes); fo, c = PAR[(k * 3) % len(PAR)]; f.valla(f.L / 2, H + 1.2, w, 2.6, cl('gr', k), P(placa, t=s.grandes[k], fondo=fo, c=c, f=FU[(k + 1) % 7], alto=.68), px=48, d=-.5, luz='ffe0b0')

    def lonas_(s, f, H):
        """Frente forrado de lonas, como el que mira al canal de Osaka."""
        L = f.L; col = MURO[s.sig('mu', MURO)]; s.base(f, 5.2, H - .1, 'panel', (4, 4), col); n = max(1, round(L / 6.8)); w = L / n - .35
        for i in range(n):
            u = (i + .5) * L / n; z = 5.7
            while z + 2.2 < H - .7:
                q = s.r.random(); falta = H - .7 - z
                if q < .46 and falta > w * .8: k = s.sig('lo', s.lonas); t, sub, fo = s.lonas[k]; h = min(falta, w * (1.25 if s.r.random() < .5 and falta > w * 1.3 else .8)); f.cartel(u, z + h / 2, w, h, cl('lo', k, round(h / w * 4)), P(lona, i=k, t=t, fo=fo, sub=sub), px=44, d=.3, luz='ffe8d0')
                elif q < .66 and falta > 3: k = s.sig('co', s.comida); h = min(3.2, falta); f.cartel(u, z + h / 2, w, h, cl('co', k), P(plato, k=k, t=s.comida[k], fo=(RO, NE, NA, AZ, '6a2a1a', VE)[k % 6]), px=44, d=.34, luz='ffc890')
                elif q < .74 and falta > 4: h = min(falta, w * .56); f.pantalla(u, z + h / 2, w - .5, h)
                else: k = s.sig('gr', s.grandes); h = min(1.9, falta); fo, c = PAR[(k * 3) % len(PAR)]; f.cartel(u, z + h / 2, w, h, cl('gh', k), P(placa, t=s.grandes[k], fondo=fo, c=c, f=FU[(k + 1) % 7], alto=.66), px=46, d=.4, luz='ffd8a0')
                z += h + .22
        s.pila(f, .25, 5.8, min(H, 20))
        if H < 32 and L > 6: s.techo(f, H)

    def karaoke(s, f, H):
        L = f.L; c = ('e0243a', '1a62c8', 'f08a12', '7a2aa0', '1a9a6a')[s.sig('ka', range(5))]; s.base(f, 5.2, H - .1, 'panel', (3.6, 3.6), c); z = 7.4
        while z < H - 1.5: f.piel(z, z + 1.3, 'tira', (6, 1.3), u0=.5, u1=L - .5, d=.05); f.caja(.3, L - .3, z + 1.5, z + 1.66, 0, .18, 'luz', col='fff2d0', e=1.2); z += 3.5
        t = ('カラオケ館', 'うた広場', 'ビッグエコー', 'カラオケの鉄人', '歌うんだ村')[s.k % 5]; h = min(H - 8, 15.); wv = h / len(t) * .95; f.cartel(L * .5, 6.6 + h / 2, wv, h, cl('kv', c, len(t)), P(verti, t=t, fondo=BL, c=c, f='gorda', borde=c), px=42, d=.55, luz=c)
        f.valla(L / 2, H + 1, min(L * .9, 10), 3, cl('kh', c), P(placa, t='カラオケ', fondo=c, c=BL, f='dela', alto=.78, borde='ffe04a'), px=50, d=-.4, luz=c); s.pila(f, L - .25, 5.8, min(H, 22))

    def izakaya(s, f, H):
        """Frente de tablas oscuras, letra de pincel y una hilera de faroles."""
        L = f.L; m = ('6a4630', '4a3226', '7a5236')[s.sig('iz', range(3))]; s.base(f, 5.2, H - .1, 'celosia', (4, 4), m); k = s.sig('co', s.comida); w = min(L - .6, 8.5)
        f.cartel(L / 2, 7.6, w, 2.3, cl('ip', k), P(placa, t=s.comida[k], fondo=('20130c', 'f2e6cc')[k % 2], c=('ffd890', '20130c')[k % 2], f='pincel', alto=.8, borde='8a5a2a'), px=46, d=.35, luz='ffb060')
        n = max(3, int(L / 1.15)); q = s.k % 3; t = ('居酒屋', '名物', s.comida[(k + 1) % len(s.comida)][:4])[q]; fc = (RO, 'f6ead2', RO)[q]; R = [L * (i + .5) / n for i in range(n)]
        s.R.arte(cl('fa', t, q), 46, 70, P(farol, t=t, c=fc))
        for u in R: f.caja(u - .30, u + .30, 5.25, 6.15, .15, .62, cl('fa', t, q), e=.95, canto=fc)
        if H > 13: k = s.sig('co', s.comida); h = min(4.2, H - 10.2); f.cartel(L / 2, 9.2 + h / 2, min(L - .8, h * 1.9), h, cl('co', k), P(plato, k=k, t=s.comida[k], fo=(RO, NE, NA, AZ, '6a2a1a', VE)[k % 6]), px=44, d=.3, luz='ffc890')
        z = 14.6
        while z + 1.6 < H - .8: f.piel(z, z + 1.6, 'ventanas2', (4, 1.6), u0=.5, u1=L - .5, d=.05); z += 3.5
        k = s.sig('ve', s.vert); h = min(H - 6.4, 8); f.bandera(L - .3, 6.2 + h / 2, 1.25, h, cl('iv', k), P(verti, t=s.vert[k], fondo='20130c', c='ffd890', f='pincel', borde='c89040'), px=44, luz='ffb060')

    def tienda(s, f, H):
        """Tienda grande: vidrio, corona con el nombre y telones colgados."""
        L = f.L; v = ('vidrio', 'vidrio_azul', 'panel')[s.sig('ti', range(3))]; s.base(f, 5.2, H - .1, v, (7.6, 6.4), ('ffffff', 'ffffff', 'e6e0d4')[(s.n['ti']) % 3]); k = s.sig('gr', s.grandes); c = (RO, AZ, VE, '6a1f7a', NE)[k % 5]
        f.cartel(L / 2, H - 2.4, min(L * .72, 17), 2.8, cl('tc', k), P(placa, t=s.grandes[k], fondo=c, c=BL, f='gorda', alto=.72), px=40, d=.5, luz='ffe8d8'); n = max(1, int(L / 8.5)); h = min(H - 12.5, 15.)
        if h > 5:
            for i in range(n): u = (i + .5) * L / n; w = min(4.6, L / n - 2, h * .6); k = s.sig('lo', s.lonas); t, sub, fo = s.lonas[k]; f.cartel(u, H - 4.9 - h / 2, w, h, cl('tl', k, round(h / w * 2)), P(lona, i=k, t=t, fo=fo, sub=sub), px=40, d=.35, luz='ffe8d0')
        if L > 13 and H > 13: f.letras(L / 2, 6.4, min(L * .8, 16), .95, int(s.r.integers(24)))

    def hotel(s, f, H):
        L = f.L; col = ('d8cbb4', '9a8f86', 'e6e2da', '7a8494')[s.sig('ho', range(4))]; s.base(f, 5.2, H - .1, 'ventanita', (3.0, 3.1), col); k = s.sig('hn', range(4)); t = ('ホテル赤い夜', 'カプセルホテル', 'ホテル月見', '旅の宿ホテル')[k]; h = min(H - 8, 13)
        f.bandera(.35, 7 + h / 2, 1.6, h, cl('hv', k), P(verti, t=t, fondo=(AZ, NE, '6a1f2a', '1f5a4a')[k], c=BL, f='gorda'), px=42, luz='c0d8ff'); f.cartel(L / 2, H - 1.8, min(L * .8, 9), 1.7, cl('hh', k), P(placa, t=t, fondo=(AZ, NE, '6a1f2a', '1f5a4a')[k], c=BL, f='gorda', alto=.62), px=46, d=.4, luz='c0d8ff')
        k = s.sig('ba', s.bares); fo, c = PAR[(k * 5 + 3) % len(PAR)]; f.cartel(L / 2, 6.3, min(L - .8, 6), 1.5, cl('pi', k), P(placa, t=s.bares[k], fondo=fo, c=c, f=FU[k % 7], alto=.62), px=46, d=.35, luz='ffe0b0')

    def juegos(s, f, H):
        L = f.L; q = s.sig('ju', range(3)); c, t = ((RO, 'ゲームランド'), ('c8901a', 'パーラー満月'), ('1a2a7a', 'アミューズ星'))[q]; s.base(f, 5.2, H - .1, 'chapa', (3, 4), c); w = min(L - .8, 11.)
        f.cartel(L / 2, 7.3, w, 3, cl('jn', q), P(placa, t=t, fondo=c, c='ffe84a', f='dela', alto=.74, borde='ffffff'), px=48, d=.7, luz='ffd060'); z = 9.3
        if H > 15: h = min(H - 10.6, w * .56); f.pantalla(L / 2, 9.4 + h / 2, w - .4, h); z = 9.8 + h
        while z < H - 1: f.caja(.2, L - .2, z, z + .22, 0, .3, 'luz', col=('ffe04a', 'ff5a8a', '6ae0ff')[int(z) % 3], e=1.3); z += 1.2
        f.letras(L / 2, 5.45, w, .55, int(s.r.integers(24))); s.pila(f, .25, 6, min(H, 18))

    def chino_(s, f, H):
        """Restaurante de barrio chino: rojo y dorado, balcon con baranda, faroles y placa grande."""
        L = f.L; q = s.sig('ch', range(4)); m = ('c0282a', 'f0e4c8', '1f6a4a', 'a8322a')[q]; s.base(f, 5.2, H - .1, ('panel', 'ventanas2', 'panel', 'azulejo')[q], (4, 3.8), m); k = s.sig('gr', s.grandes); w = min(L - .5, 9.)
        f.cartel(L / 2, 7.5, w, 2.6, cl('cg', k), P(placa, t=s.grandes[k], fondo=(RO, '143a2a', '20130c')[k % 3], c='ffd860', f='kaisei', alto=.8, borde='ffd860'), px=48, d=.5, luz='ffb060'); f.caja(0, L, 9.0, 9.3, 0, .8, col='1f7a4a'); f.caja(0, L, 9.3, 9.42, 0, .9, col='ffcf4a', e=.3)
        n = max(2, int(L / 1.7)); s.R.arte('fa_福', 60, 62, P(farol, t='福', c=RO))
        for i in range(n): u = L * (i + .5) / n; f.caja(u - .32, u + .32, 5.3, 6.05, .2, .75, 'fa_福', e=.95, canto=RO)
        z = 10.2
        while z + 1.9 < H - .9: f.piel(z, z + 1.8, 'ventanas2', (4, 1.8), u0=.4, u1=L - .4, d=.05); f.caja(.2, L - .2, z + 2.1, z + 2.3, 0, .35, col=RO); z += 3.4
        k = s.sig('ve', s.vert); h = min(H - 6, 7.5); f.bandera(.3, 5.9 + h / 2, 1.35, h, cl('cv', k), P(verti, t=s.vert[k], fondo=(RO, 'ffd860')[k % 2], c=('ffe890', 'b01818')[k % 2], f='kaisei', borde='ffd860'), px=46, luz='ffb060')
        if H < 16: f.caja(-.0, L, H - .1, H + .5, -.2, .7, col='2a8a5a'); f.caja(0, L, H + .5, H + .7, -.2, .4, col='ffcf4a')

    def vestir(s):
        """Reparte los tipos: los angostos son de bares, los medianos de lonas, karaoke o izakaya y los largos, tiendas."""
        c = {}; hechas = 0
        for d, a, b, L, H, bi in s.pared:
            if hechas >= s.cuantos: break
            f = s.R.frente(tuple(a), tuple(b)); q = s.r.random(); hechas += 1
            if s.chino and H < 24 and L < 30 and q < .92: t = 'chino_'
            elif L > 17: t = 'tienda' if q < .6 or H > 34 else 'lonas_'
            elif H > 30: t = 'hotel' if q < .3 else 'tienda' if q < .5 and L > 9 else 'bares_'
            elif L < 7: t = 'bares_' if q < .5 else 'izakaya' if q < .8 else 'karaoke'
            else: t = 'lonas_' if q < .34 else 'izakaya' if q < .52 else 'karaoke' if q < .64 else 'juegos' if q < .74 else 'bares_' if q < .92 else 'hotel'
            getattr(s, t)(f, H); c[t] = c.get(t, 0) + 1
        print('fachadas vestidas', hechas, 'de', len(s.pared), c)
