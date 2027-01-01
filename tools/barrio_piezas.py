#!/usr/bin/env python3
"""Piezas de la calle de barrio: cercos de azalea, setos, enredaderas, canteros, espejo de esquina, cartelera, red de basura, transformador y señal de alto.
Uso: python3 tools/barrio_piezas.py  ->  assets/anime/roji/barrio.glb (color por vertice, shaders/pueblo.gdshader) y verde.glb y verde.webp (shaders/bosque.gdshader)
Todas miran a +Z con la espalda en z = 0. Los tramos largos miden 2,4 m para ponerlos en fila. Letras: Noto Sans CJK (OFL)."""
import sys, os, json, struct
import numpy as np, shapely, mapbox_earcut
from shapely.geometry import Polygon
from shapely.affinity import affine_transform
A = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [A]
from pueblito import M, guardar, col
OUT = os.path.dirname(A) + '/assets/anime/roji/'
_F = {}


def letra(ch):
    """Contorno de una letra como poligono, en una caja de 1 x 1."""
    if ch in _F: return _F[ch]
    from fontTools.ttLib import TTCollection
    from fontTools.pens.recordingPen import DecomposingRecordingPen
    if 'f' not in _F: _F['f'] = TTCollection('/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc').fonts[0]; _F['g'] = _F['f'].getGlyphSet(); _F['c'] = _F['f'].getBestCmap()
    p = DecomposingRecordingPen(_F['g']); _F['g'][_F['c'][ord(ch)]].draw(p); R, c = [], []
    for o, a in p.value:
        if o == 'moveTo': c = [a[0]]
        elif o == 'lineTo': c.append(a[0])
        elif o == 'curveTo': q0 = np.array(c[-1]); q = np.array(a); c += [tuple((1 - t) ** 3 * q0 + 3 * t * (1 - t) ** 2 * q[0] + 3 * t * t * (1 - t) * q[1] + t ** 3 * q[2]) for t in (.33, .67, 1.)]
        elif o in ('closePath', 'endPath') and len(c) > 2: R.append(Polygon(c).buffer(0)); c = []
    g = Polygon()
    for r in sorted(R, key=lambda r: -r.area): g = g.difference(r) if g.contains(r.representative_point()) else g.union(r)
    x0, y0, x1, y1 = g.bounds; e = 1 / 1000; g = affine_transform(g, (e, 0, 0, e, 0, .12)).simplify(.008).buffer(0); _F[ch] = g; return g


def tri(g):
    for q in (g.geoms if hasattr(g, 'geoms') else [g]):
        if q.is_empty or q.geom_type != 'Polygon': continue
        r = [np.array(c.coords)[:-1] for c in (shapely.geometry.polygon.orient(q).exterior, *q.interiors)]; v = np.vstack(r)
        for t in mapbox_earcut.triangulate_float64(v.astype(float), np.cumsum([len(c) for c in r]).astype(np.uint32)).reshape(-1, 3):
            p = v[t]; a, b = p[1] - p[0], p[2] - p[0]; yield p if a[0] * b[1] - a[1] * b[0] > 0 else p[::-1]


def escribir(m, txt, x, y, z, s, c):
    """Texto parado, de arriba hacia abajo, en el plano z."""
    for i, ch in enumerate(txt):
        for p in tri(letra(ch)): m.cara([(x + (q[0] - .5) * s, y - i * s * 1.02 + (q[1] - 1) * s, z) for q in p], c)


def disco(m, o, r, c, n=14, eje=(0, 0, 1), sq=1.):
    o = np.array(o, float); e = np.array(eje, float); e /= np.linalg.norm(e); u = np.cross([0, 1., 0], e); u /= np.linalg.norm(u); w = np.cross(e, u)
    m.cara([o + r * (u * np.cos(t) + w * np.sin(t) * sq) for t in np.linspace(0, 2 * np.pi, n, endpoint=False)], c)


def duras():
    P = {}
    # espejo de esquina: poste y marco naranja, visera, el reflejo de la calle pintado y la calcomania 注意
    m = P['espejo'] = M(); N = 'e8642a'; m.cil((0, 0, .12), (0, 3.0, .12), .045, N, 8); m.cil((0, 0, .12), (0, .14, .12), .10, 'b9b4ad', 8); o = np.array((0, 2.72, .24)); e = np.array((0, -.16, 1.)); e /= np.linalg.norm(e)
    u = np.array((1., 0, 0)); w = np.cross(e, u); m.cil(o - e * .10, o + e * .010, .40, N, 18); disco(m, o - e * .10, .40, 'c9501c', 18, -e); m.cil((0, 2.72, .12), o - e * .08, .05, N, 6); T = np.linspace(0, 2 * np.pi, 18, endpoint=False)
    k = o + e * .012; an = lambda r, t: k + r * (u * np.cos(t) + w * np.sin(t)); R = .355
    def franja(a, b, c, z):      # tajada horizontal del disco entre dos alturas
        xa, xb = [np.sqrt(max(R * R - q * q, 0)) for q in (a, b)]; q = k + e * z; m.cara([q + u * x + w * y for x, y in ((-xa, a), (xa, a), (xb, b), (-xb, b))], c)
    for a, b, c in ((-.354, -.25, '4c515c'), (-.25, -.12, '5a606b'), (-.12, -.02, '6b717b'), (-.02, .10, 'a9c8dd'), (.10, .22, 'c3dcea'), (.22, .30, 'd8e9f1'), (.30, .354, 'e6f1f5')): franja(a, b, c, 0)
    q = k + e * .004; pl = lambda L, c, z=.004: m.cara([k + e * z + u * x + w * y for x, y in L], c)
    pl([(-.33, -.10), (-.12, -.04), (-.10, .10), (-.24, .20), (-.33, .10)], 'd9c8ac'); pl([(.33, -.10), (.33, .10), (.20, .24), (.09, .08), (.11, -.04)], 'c98f72'); pl([(-.34, -.08), (-.22, -.06), (-.20, .05), (-.33, .06)], '4f8a3a', .006); pl([(-.02, -.30), (.02, -.30), (.008, -.06), (-.008, -.06)], 'e9e9e4')
    pl([(-.20, .16), (-.12, .28), (-.07, .28), (-.15, .16)], 'ffffff', .008)
    for i in range(18):      # aro y visera
        a, b = T[i], T[(i + 1) % 18]; m.cara([an(.355, a) + e * .015, an(.40, a), an(.40, b), an(.355, b) + e * .015], 'f07a3a')
        if 0 <= i < 9: sal = e * .16; m.cara([an(.40, a), an(.42, a) + sal, an(.42, b) + sal, an(.40, b)], N); m.cara([an(.40, b), an(.42, b) + sal, an(.42, a) + sal, an(.40, a)], 'c9501c')
    m.cil((0, .85, .12), (0, 1.62, .12), .050, 'f4f2ec', 8); escribir(m, '注意', 0, 1.46, .172, .13, '2356b4'); m.cara([(-.04, 1.50, .172), (.04, 1.50, .172), (.0, 1.60, .172)], 'd3263c')
    # señal 止まれ: triangulo rojo con borde blanco
    m = P['alto'] = M(); m.cil((0, 0, .10), (0, 2.75, .10), .032, 'e3e4e4', 8); t3 = lambda s, z: [(0, 1.95 + .42 - s * .56, z), (s * .485, 1.95 + .42 + s * .28, z), (-s * .485, 1.95 + .42 + s * .28, z)]
    m.cara(t3(1.0, .15), 'f3f3f0'); m.cara(t3(1.0, .145)[::-1], '9aa0a5'); m.cara(t3(.88, .154), 'd3202c')
    for i, ch in enumerate('止まれ'):
        for p in tri(letra(ch)): m.cara([((i - 1) * .16 + (q[0] - .5) * .155, 2.42 + (q[1] - .5) * .155, .158) for q in p], 'f6f6f2')
    # cartelera del barrio: techito, vidrio y papeles
    m = P['tablero'] = M(); G = '7d868d'; [m.caja((x, 0, .16), (.07, 1.95, .07), G) for x in (-.80, .80)]; m.caja((0, .72, .16), (1.60, 1.05, .09), '9aa2a8'); m.caja((0, .77, .205), (1.50, .95, .01), 'e9ead9'); m.caja((0, 1.90, .16), (1.86, .06, .34), '5d666d'); r = np.random.default_rng(4)
    for x, y, a, b, c, d in ((-.58, 1.32, .30, .36, 'f7f4ea', 'd2413a'), (-.20, 1.30, .36, .38, 'fff3b8', '3a7f4a'), (.22, 1.34, .30, .34, 'cfe6f7', '2f61b0'), (.58, 1.30, .28, .38, 'fbd9e2', 'b8386e'), (-.52, .84, .42, .36, 'd9f0cf', '3f6f38'), (.0, .84, .38, .38, 'ffffff', '444a55'), (.48, .84, .44, .36, 'fde2b8', 'c56a1c')):
        m.cara([(x - a / 2, y, .212), (x + a / 2, y, .212), (x + a / 2, y + b, .212), (x - a / 2, y + b, .212)], c); m.cara([(x - a * .42, y + b * .74, .214), (x + a * .42, y + b * .74, .214), (x + a * .42, y + b * .92, .214), (x - a * .42, y + b * .92, .214)], d)
        for i in range(3): L = a * r.uniform(.4, .8); m.cara([(x - a * .4, y + b * (.12 + .17 * i), .214), (x - a * .4 + L, y + b * (.12 + .17 * i), .214), (x - a * .4 + L, y + b * (.17 + .17 * i), .214), (x - a * .4, y + b * (.17 + .17 * i), .214)], '6d727c')
    for x in (-.02,): m.caja((x, .77, .216), (.03, .95, .01), G)
    # bolsas de basura bajo la red celeste, al pie del poste
    m = P['basura'] = M()
    def bulto(o, s, c, sem):
        q = np.random.default_rng(sem); n, h = 9, 4; g = [[np.array(o) + np.array((np.cos(t) * np.sin(f), np.cos(f), np.sin(t) * np.sin(f))) * s * q.uniform(.9, 1.1) for t in np.linspace(0, 2 * np.pi, n, endpoint=False)] for f in np.linspace(.12, 1.75, h + 1)]
        for a in range(h):
            for b in range(n): L = [g[a + 1][b], g[a][b], g[a][(b + 1) % n], g[a + 1][(b + 1) % n]]; L = [np.maximum(v, (-9, 0, -9)) for v in L]; f = np.array(col(c)); f[:3] *= q.uniform(.90, 1.06); m.cara(L[:3], tuple(np.clip(f, 0, 1))); m.cara([L[0], L[2], L[3]], tuple(np.clip(f, 0, 1)))
        m.cara([v for v in g[0]][::-1], c)
    bulto((-.38, .16, .36), (.32, .30, .28), 'eceff0', 1); bulto((.22, .15, .42), (.34, .27, .30), 'f6f3e4', 2); bulto((-.05, .30, .30), (.30, .28, .24), 'dfe9ee', 3)
    q = np.random.default_rng(8); X, Z = np.linspace(-.82, .72, 9), np.linspace(.03, .86, 6); al = lambda x, z: .02 + .60 * np.exp(-((x + .05) / .48) ** 2 - ((z - .36) / .33) ** 2)
    for i in range(9):      # la red: hilos cruzados, no una tela
        for j in range(5): a, b = [np.array((X[i] + q.normal(0, .004), al(X[i], Z[j + e]), Z[j + e])) for e in (0, 1)]; d = np.array((.011, 0, 0)); m.cara([a - d, b - d, b + d, a + d], '3f8fd0')
    for j in range(6):
        for i in range(8): a, b = [np.array((X[i + e], al(X[i + e], Z[j]) + .004, Z[j])) for e in (0, 1)]; d = np.array((0, 0, .011)); m.cara([a + d, b + d, b - d, a - d], '3f8fd0')
    # transformador del poste, crucetas con aisladores y el rollo de cable
    m = P['trafo'] = M(); K = '8d949a'
    for x in (-.36, .36): m.cil((x, 6.55, .34), (x, 7.35, .34), .20, 'a3aaaf', 10); m.cil((x, 7.35, .34), (x, 7.42, .34), .215, K, 10); m.cil((x, 7.42, .34), (x, 7.62, .34), .035, 'f0eee8', 5)
    m.caja((0, 6.50, .30), (1.25, .07, .10), K); m.caja((0, 7.0, .16), (1.1, .06, .08), K)
    for y, L in ((8.05, 1.5), (8.55, 1.8)): m.caja((0, y, .0), (L, .08, .08), K); [m.cil((x * L, y + .08, 0), (x * L, y + .25, 0), .04, 'f0eee8', 5) for x in (-.46, -.2, .2, .46)]
    for t in np.linspace(0, 2 * np.pi, 11)[:-1]: a, b = [(.30 * np.cos(s) + .02, 5.7 + .30 * np.sin(s), .17) for s in (t, t + .63)]; m.cil(a, b, .028, '33363c', 4)
    m.caja((0, 5.0, .19), (.34, .46, .16), 'c3c8ca'); m.caja((0, 4.35, .17), (.24, .30, .14), 'aab1b5')
    return P


# ---------------------------------------------------------------- lo verde (hoja propia: verde.webp, cuadros de 256)
def pintar_hoja(p):
    """Pinta la hoja: ramilletes de hojas y de flores de azalea con silueta redonda, nucleos sin transparencia, pasto y piedra."""
    from PIL import Image, ImageDraw, ImageFilter
    K = 3; N = 256 * K; hoja = Image.new('RGBA', (1024, 1024)); r = np.random.default_rng(12); bos = Image.open(os.path.dirname(A) + '/assets/anime/bosque/bosque.webp').convert('RGBA')
    def rgb(h, f=1., m=0.): c = np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float) * f; c = c * (1 - m) + 255 * m; return tuple(int(v) for v in np.clip(c, 0, 255)) + (255,)
    def hojita(d, x, y, a, l, g, c, luz):
        u = np.array((np.cos(a), np.sin(a))); w = np.array((-u[1], u[0])); t = np.linspace(0, 1, 7); q = np.array((x, y)); P_ = [q + u * l * k + w * g * np.sin(np.pi * k ** .8) for k in t] + [q + u * l * k - w * g * np.sin(np.pi * k ** .8) for k in t[::-1]]
        d.polygon([tuple(v) for v in P_], c); d.polygon([tuple(v) for v in P_[:7]], luz)
    def flor(d, x, y, s, c, luz, cen, giro):
        for k in range(5):
            a = giro + k * 2 * np.pi / 5; u = np.array((np.cos(a), np.sin(a))); o = np.array((x, y)) + u * s * .52; d.ellipse([*(o - s * .46), *(o + s * .46)], c); o2 = o + u * s * .10 - s * .06; d.ellipse([*(o2 - s * .28), *(o2 + s * .28)], luz)
        d.ellipse([x - s * .22, y - s * .22, x + s * .22, y + s * .22], cen)
    def ramo(cel, verdes, flores=None, cuanta=0., grande=1., lleno=False):
        im = Image.new('RGBA', (N, N), rgb(verdes[0], .55) if lleno else (0, 0, 0, 0)); d = ImageDraw.Draw(im); L = 30 * K * grande; n = int(300 / grande ** 1.6) + (160 if lleno else 0); R = N * .5 - L * 1.25
        q = []
        for i in range(n):
            if lleno: x, y = r.uniform(-.05, 1.05, 2) * N; f = 1 - i / n
            else: a = r.uniform(0, 6.283); f = np.sqrt(r.uniform(0, 1)); rr = R * (.86 + .10 * np.sin(3 * a + cel[0]) + .06 * np.sin(7 * a + cel[1])); x, y = N / 2 + rr * f * np.cos(a), N / 2 + rr * f * np.sin(a)
            q.append((f, x, y))
        fl = []
        for f, x, y in sorted(q, reverse=True):      # de afuera hacia el centro: las de arriba quedan claras
            alto = 1 - y / N; v = np.clip(.52 + .42 * (1 - f) + .30 * (alto - .5) + r.normal(0, .07), .35, 1.15); a = np.arctan2(y - N / 2, x - N / 2) + r.normal(0, .7) if not lleno else r.uniform(0, 6.283); c = verdes[int(r.integers(len(verdes)))]
            hojita(d, x, y, a, L * r.uniform(.8, 1.15), L * r.uniform(.20, .27), rgb(c, v), rgb(c, v * 1.16, .04))
            if flores and r.random() < cuanta: g = flores[int(r.integers(len(flores)))]; fl.append((d, x + r.normal(0, 5 * K), y + r.normal(0, 5 * K), 15 * K * r.uniform(.8, 1.1), rgb(g, .72 + .30 * v), rgb(g, .86 + .18 * v, .20), rgb(g, .55), r.uniform(0, 6)))
        [flor(*q) for i, q in enumerate(fl) if lleno or i % 5]
        hoja.paste(im.resize((256, 256), Image.LANCZOS), (cel[0] * 256, cel[1] * 256))
    VE = ['5d9b34', '6eae3c', '4c8a36', '84ba48']; OS = ['3f7d38', '4f9040', '5fa046', '35703a']; FU = ['f02fa6', 'ff4bb6', 'd81f94']; CL = ['ffd7ea', 'fff3f7', 'ffb6da']
    ramo((0, 0), VE); ramo((1, 0), OS); ramo((2, 0), VE, FU, .62); ramo((3, 0), VE, FU, .38); ramo((0, 1), VE, CL, .50); ramo((1, 1), ['4e9238', '69ab40', '3f8038'], None, 0, 1.75); ramo((2, 1), OS, lleno=True); ramo((3, 1), VE, FU, .75, lleno=True)
    ramo((0, 2), VE, CL, .55, lleno=True); hoja.paste(bos.crop((1800, 1030, 2040, 1270)).resize((256, 256), Image.LANCZOS), (256, 512)); hoja.paste(Image.new('RGBA', (256, 256), rgb('ffffff')), (768, 768))
    for k, (x, y, a, b) in enumerate([(4, 1150, 152, 62), (166, 1256, 164, 88), (170, 1358, 156, 116), (340, 1256, 166, 88)]): hoja.paste(bos.crop((x, y, x + a, y + b)).transpose(Image.FLIP_TOP_BOTTOM).resize((248, 124), Image.LANCZOS), (512 + 256 * (k % 2) + 4, 512 + 128 * (k // 2) + 2))
    for cx, G in ((0, ['ffffff', 'fff7d8', 'ffffff']), (1, ['ff7fc0', 'b98cff', 'ffd84a', 'ff9a5c'])):      # florcitas con tallo
        im = Image.new('RGBA', (N, N)); d = ImageDraw.Draw(im)
        for i in range(22): x, y = r.uniform(.12, .88) * N, r.uniform(.08, .62) * N; d.line([(x, y), (N / 2 + (x - N / 2) * .7, N)], rgb('6ea544', r.uniform(.8, 1.05)), 2 * K); g = G[i % len(G)]; flor(d, x, y, 13 * K * r.uniform(.8, 1.2), rgb(g, .93), rgb(g, 1.), rgb('f2b632'), r.uniform(0, 6))
        hoja.paste(im.resize((256, 256), Image.LANCZOS), (cx * 256, 768))
    # el color del borde se corre hacia lo transparente, para que de lejos no quede un halo negro
    a = np.array(hoja).astype(float); rg = np.array(Image.fromarray((a[..., :3] * (a[..., 3:] / 255)).astype('uint8')).filter(ImageFilter.GaussianBlur(9)), float); w = np.array(Image.fromarray(a[..., 3].astype('uint8')).filter(ImageFilter.GaussianBlur(9)), float) / 255
    fo = rg / np.maximum(w, .02)[..., None]; m = a[..., 3:] / 255; a[..., :3] = np.where(m > .02, a[..., :3], np.clip(fo, 0, 255)); Image.fromarray(a.astype('uint8')).save(p, quality=92, exact=True)


class V:
    """Tarjetas y piedra con la hoja verde.webp: COLOR.rgb tiñe, COLOR.a = viento."""
    def __init__(s): s.v, s.n, s.t, s.c, s.f = [], [], [], [], []
    def carta(s, o, u, w, n, r, c):
        o, u, w, n = [np.array(q, float) for q in (o, u, w, n)]; n /= np.linalg.norm(n); i = len(s.v); x, y, a, b = r
        for p, q in ((-1, -1), (1, -1), (1, 1), (-1, 1)): s.v.append(o + u * p + w * q); s.n.append(n); s.t.append((x + a * (p + 1) / 2, y + b * (1 - q) / 2)); s.c.append(c)
        s.f += [(i, i + 1, i + 2), (i, i + 2, i + 3)]
    def quad(s, p, r, c, n=None):
        p = np.array(p, float); f = np.cross(p[1] - p[0], p[2] - p[0]); f /= np.linalg.norm(f); i = len(s.v); x, y, W, H = r; a = min(1, np.linalg.norm(p[1] - p[0]) / .7); b = min(1, np.linalg.norm(p[3] - p[0]) / .7)
        for q, (g, h) in zip(p, ((0, b), (a, b), (a, 0), (0, 0))): s.v.append(q); s.n.append(f if n is None else n); s.t.append((x + W * g, y + H * h)); s.c.append(c)
        s.f += [(i, i + 1, i + 2), (i, i + 2, i + 3)]
    def piedra(s, x0, x1, y0, y1, z0, z1, c, paso=.6):
        n = max(1, round((x1 - x0) / paso)); X = np.linspace(x0, x1, n + 1); R = cel(1, 2)
        for a, b in zip(X[:-1], X[1:]):
            s.quad([(a, y0, z1), (b, y0, z1), (b, y1, z1), (a, y1, z1)], R, c); s.quad([(a, y1, z1), (b, y1, z1), (b, y1, z0), (a, y1, z0)], R, c)
        for x, g in ((x0, -1), (x1, 1)): q = [(x, y0, z0), (x, y0, z1), (x, y1, z1), (x, y1, z0)]; s.quad(q if g < 0 else q[::-1], R, c)


def cel(x, y, m=.012): return x / 4 + m / 4, y / 4 + m / 4, (1 - 2 * m) / 4, (1 - 2 * m) / 4
def gris(r, a=.92, b=1.06): v = min(1, r.uniform(a, b)); return v, v, v


def cerco(sem, y0, y1, prof, nucleo, ramos, base=None, largo=2.4, dens=1.):
    """Cerco redondeado: nucleo opaco de hojas y ramilletes redondos encima. ramos = [(cuadro, peso)]."""
    m = V(); r = np.random.default_rng(sem); z0 = .06; zc = z0 + prof / 2; L = largo / 2; alto = y1 - y0
    if base: m.piedra(-L, L, 0, y0, .02, .02 + min(prof, .34), (*base, 0))
    def forma(t, x):      # contorno del cerco, un poco ondulado a lo largo
        k = 1 + .05 * np.sin(x * 4.1 + sem) + .04 * np.sin(x * 9.3 + sem * 2); return (zc + np.sign(np.cos(t)) * abs(np.cos(t)) ** .55 * prof * .43 * k, y0 + max(0., np.sin(t)) ** .55 * alto * .90 * k)
    T = np.linspace(0, np.pi, 7); X = np.linspace(-L, L, max(2, round(largo / .5)) + 1); G = [[(x * (1 - .06 * (abs(x) > L - .01)), *forma(t, x)[::-1]) for t in T] for x in X]; Rn = cel(*nucleo)
    for a in range(len(X) - 1):
        for b in range(6):
            p = [G[a + 1][b], G[a][b], G[a][b + 1], G[a + 1][b + 1]]; p = [np.array(q) for q in p]; p = [p[1], p[0], p[3], p[2]]; c = np.mean(p, 0); n = c - (c[0], y0 + alto * .35, zc); n = n / np.linalg.norm(n); f = np.cross(p[1] - p[0], p[2] - p[0]); q = p if f @ n > 0 else p[::-1]
            v = .62 + .34 * np.clip((c[1] - y0) / alto, 0, 1); m.quad(q, Rn, (v, v, v * 1.02 if v < .98 else 1, 0), n + (0, .25, 0))
    for sg, a in ((-1, 0), (1, -1)):      # tapas de las puntas
        g = [np.array(q) for q in G[a]]; c = np.mean(g, 0)
        for u, w in zip(g[:-1], g[1:]):
            f = np.cross(u - c, w - c); q = [c, u, w] if f[0] * sg > 0 else [c, w, u]; i = len(m.v)
            for v in q: m.v.append(v); m.n.append((sg, .3, 0)); m.t.append((Rn[0] + Rn[2] * np.clip((v[2] - z0) / .8, 0, 1), Rn[1] + Rn[3] * (1 - np.clip((v[1] - y0) / 1.3, 0, 1)))); m.c.append((.72, .72, .74, 0))
            m.f.append((i, i + 1, i + 2))
    k = int(largo * 15 * (.55 + alto * .5) * dens); pe = np.array([q[1] for q in ramos], float); pe /= pe.sum()
    for j in range(k):
        x = -L * .97 + (j + r.uniform(0, 1)) / k * largo * .97; t = r.choice([r.uniform(.10, 1.0), r.uniform(1.0, 2.1), r.uniform(2.1, 2.9)], p=(.52, .38, .10)); z, y = forma(t, x); n = np.array((r.uniform(-.35, .35), (y - y0 - alto * .35) / alto * 1.5 + r.uniform(-.1, .3), (z - zc) / prof * 2.2)); n /= np.linalg.norm(n)
        u = np.cross(n, (r.uniform(-1, 1), r.uniform(-1, 1), r.uniform(-.3, .3))); u /= np.linalg.norm(u); w = np.cross(n, u); s = r.uniform(.19, .29); c = ramos[r.choice(len(ramos), p=pe)][0]; v = .80 + .24 * np.clip((y - y0) / alto, 0, 1) + r.uniform(-.05, .05); v = min(1, v)
        m.carta(np.array((x, max(y, y0 + s * .75), z)) + n * r.uniform(.0, .05), u * s, w * s, n + (0, .45, 0), cel(*c, .03), (v, v, v, .5))
    return m


def verdes():
    P = {}; PI = (.90, .86, .80); PJ = (.80, .80, .82)
    P['azalea'] = cerco(1, .32, 1.30, .62, (3, 1), [((2, 0), .72), ((3, 0), .28)], PI); P['azalea_b'] = cerco(2, .0, .92, .70, (3, 1), [((2, 0), .35), ((3, 0), .45), ((0, 0), .2)]); P['azalea_c'] = cerco(7, .30, 1.15, .62, (0, 2), [((0, 1), .8), ((0, 0), .2)], PI)
    P['seto'] = cerco(3, .0, 1.35, .60, (2, 1), [((0, 0), .55), ((1, 0), .45)]); P['seto_b'] = cerco(4, .38, 1.60, .56, (2, 1), [((1, 0), .75), ((0, 0), .25)], PJ)
    m = P['hiedra'] = V(); r = np.random.default_rng(5)      # enredadera sobre la pared, de borde irregular
    for j in range(54):
        x = r.uniform(-1.02, 1.02); te = 2.10 + .35 * np.sin(x * 2.6 + 1) + .15 * np.sin(x * 7); y = te * np.sqrt(r.uniform(.01, 1)) * .97; n = np.array((r.uniform(-.35, .35), r.uniform(-.1, .5), 1.)); n /= np.linalg.norm(n); u = np.cross(n, (0, r.uniform(.2, 1), r.uniform(-.5, .5))); u /= np.linalg.norm(u); w = np.cross(n, u); s = r.uniform(.24, .36); v = min(1, .70 + .13 * y + r.uniform(-.06, .06))
        m.carta((x, max(y, s * .8), r.uniform(.05, .20)), u * s, w * s, n + (0, .5, 0), cel(*((1, 1) if j % 4 else (0, 0)), .03), (v, v, v, .4))
    for id, sem, fl in (('cantero', 6, 0), ('cantero_b', 9, 1)):
        m = P[id] = V(); r = np.random.default_rng(sem); m.piedra(-1.2, 1.2, 0, .20, .02, .56, (*PI, 0))
        for j in range(13):
            a = r.uniform(-.7, .7); u = np.array((np.cos(a), 0, np.sin(a))); s = r.uniform(.24, .36); h = r.uniform(.13, .24); k = int(r.integers(4)); x, z = -1.0 + 2.0 * (j + r.uniform(0, 1)) / 13, r.uniform(.14, .44); m.carta((x, .19 + h, z), u * s, (0, h, 0), (0, 1, .3), (.5 + .25 * (k % 2) + .004, .5 + .125 * (k // 2) + .002, .242, .121), (*gris(r), 1))
        for j in range(8): a = r.uniform(-.7, .7); u = np.array((np.cos(a), 0, np.sin(a))); s = r.uniform(.22, .32); m.carta((-1.0 + 2.0 * (j + r.uniform(0, 1)) / 8, .16 + s, r.uniform(.16, .44)), u * s, (0, s, 0), (0, 1, .4), cel(fl, 3, .02), (*gris(r, .96), 1))
        for j in range(3): s = r.uniform(.20, .28); m.carta((r.uniform(-1, 1), .24 + s * .5, r.uniform(.2, .4)), (s, 0, 0), (0, s, -.05), (0, 1, .5), cel(0, 0, .03), (*gris(r, .85, 1), .6))
    for id, sem, nu, ra in (('bola', 11, (2, 1), [((1, 0), .6), ((0, 0), .4)]), ('bola_f', 12, (3, 1), [((2, 0), .7), ((3, 0), .3)])): P[id] = cerco(sem, .0, .80, .84, nu, ra, largo=.90, dens=1.2)
    return P


def guardar_v(p, P):
    """Mismo formato que bosque.glb pero una malla por pieza."""
    B = bytearray(); j = dict(asset=dict(version='2.0'), scene=0, scenes=[dict(nodes=list(range(len(P))))], nodes=[], meshes=[], materials=[dict(name='verde')], accessors=[], bufferViews=[])
    def put(a, kind, ct, tg):
        while len(B) % 4: B.append(0)
        j['bufferViews'].append(dict(buffer=0, byteOffset=len(B), byteLength=a.nbytes, target=tg)); B.extend(a.tobytes()); d = dict(bufferView=len(j['bufferViews']) - 1, componentType=ct, count=len(a), type=kind)
        if kind == 'VEC3': d['min'] = a.min(0).tolist(); d['max'] = a.max(0).tolist()
        j['accessors'].append(d); return len(j['accessors']) - 1
    f = lambda a: np.ascontiguousarray(a, '<f4')
    for id, m in P.items():
        at = dict(POSITION=put(f(m.v), 'VEC3', 5126, 34962), NORMAL=put(f(m.n), 'VEC3', 5126, 34962), TEXCOORD_0=put(f(m.t), 'VEC2', 5126, 34962), COLOR_0=put(f(m.c), 'VEC4', 5126, 34962))
        j['meshes'].append(dict(name=id, primitives=[dict(attributes=at, indices=put(np.array(m.f, '<u4').ravel(), 'SCALAR', 5125, 34963), material=0)])); j['nodes'].append(dict(name=id, mesh=len(j['meshes']) - 1)); print('%-11s %5d tri' % (id, len(m.f)))
    while len(B) % 4: B.append(0)
    j['buffers'] = [dict(byteLength=len(B))]; h = json.dumps(j, separators=(',', ':')).encode(); h += b' ' * (-len(h) % 4)
    open(p, 'wb').write(b'glTF' + struct.pack('<II', 2, 28 + len(h) + len(B)) + struct.pack('<I', len(h)) + b'JSON' + h + struct.pack('<I', len(B)) + b'BIN\0' + bytes(B))


if __name__ == '__main__': guardar(OUT + 'barrio.glb', duras()); pintar_hoja(OUT + 'verde.webp'); guardar_v(OUT + 'verde.glb', verdes())
