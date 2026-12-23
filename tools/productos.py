"""Muebles de tienda con productos: gondolas, heladeras, verduleria, panaderia, ferreteria, ropa... con envases de etiqueta propia.
Salida: assets/models/furniture_tiendas.bin (mismo formato que los demas muebles) y assets/textures/productos.webp (rol `goods`: COLOR =
rugosidad, metal, oclusion, luz propia). Uso: python3 tools/productos.py   (Pillow, numpy; las fotos y mallas ya estan en tools/models/fuente)"""
import io, json, math, os, random, struct, sys, zlib
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import etiquetas as E, productos_lista as PL
R = E.R; L = PL.L; AW, AH = 4096, 2560; IM = {}; RC = {}; WH, BK = E.WH, E.BK

# ------------------------------------------------ imagenes del atlas
def ppm(p): a = p['s'][0] * p['s'][1]; return 1180 * min(1.0, (.046 / a) ** .5) * (1.7 if a < .005 else 1.25 if a < .012 else 1.)
def px(m, k): return max(12, int(round(m * k)))
for id, p in L.items():
    w, h, d = p['s']; k = ppm(p) * .95; K = p['k']
    if K in ('box', 'car'): IM[id + '.F'] = E.front(px(w, k), px(h, k), p); IM[id + '.S'] = E.side(px(d, k * .8), px(h, k * .8), p) if d > .03 else E.C(12 / E.Q * 3, 12 / E.Q * 3, p['c1']).done(); IM[id + '.T'] = E.top(px(w, k * .7), px(d, k * .7), p) if K == 'box' and d > .02 else IM[id + '.S'] if K == 'car' else E.C(12, 12, p['c1']).done()
    elif K == 'bag': IM[id + '.F'] = E.foil(E.front(px(w, k), px(h, k), p), seed=len(IM), k=.16 if p['st'] in ('pop', 'premium', 'foto') else .07)
    elif K in ('can', 'cup', 'tub'):
        c = w * math.pi / 2; hh = h if K != 'tub' else h * .74; im = E.front(px(c, k), px(hh, k), p); IM[id + '.F'] = E.rim(im, (1, 1, 1), (1, 1, 1), .035) if K == 'can' and 'cap' not in p else im
        if K == 'cup': t = E.C(px(w, k), px(w, k), p.get('lid', p['c1'])); t.e(.5, .5, .5, .5, p.get('lid', (236, 232, 226))); t.t(.5, .42, p['jp'], 'jp', .16, p['c1'], .8); t.t(.5, .60, p['es'], 'es', .09, (90, 90, 96), .7); IM[id + '.T'] = t.done()
    elif K == 'bot': q = E.bottle(px(w * math.pi, k), px(h, k), p); IM[id + '.F'] = q.crop((0, 0, q.width // 2, q.height))
    elif K == 'tray': IM[id + '.F'] = E.front(px(w, k * 1.1), px(d, k * 1.1), p)
    elif K == 'tri':
        q = dict(p); t = E.C(px(w, k), px(h, k), (252, 252, 248)); t.r(0, .42, 1, 1, (24, 38, 28)); t.g([(.36, 0), (.64, 0), (.64, 1), (.36, 1)], p['c1']); t.t(.5, .42, p['tag'], 'jp', .26, WH); t.t(.5, .66, p['jp'][-4:], 'jp', .15, WH, .27); t.t(.5, .82, 'Onigiri', 'es', .09, WH, .26); IM[id + '.F'] = t.done()
    elif K == 'book': IM[id + '.F'] = E.front(px(w, k * .8), px(h, k * .8), p)
SW = {}
def sw(c):
    """Casilla de color liso."""
    n = 'c_%d_%d_%d' % c
    if n not in IM: IM[n] = Image.new('RGB', (14, 14), c)
    return n
def tile(n, f, s=256, tint=None, k=1.):
    im = Image.open(R + '/tools/models/fuente/telas/' + f + '.webp').convert('RGB').resize((int(s * k),) * 2, Image.LANCZOS).crop((0, 0, s, s)); a = np.asarray(im).astype(float)
    if tint: g = a.mean(2, keepdims=True); g = g / g.mean(); a = np.array(tint) * (1 + (g - 1) * 1.1)
    IM[n] = Image.fromarray(np.clip(a, 0, 255).astype('u1')); return n
STEEL, GREY, DARK, WHT, CHR = sw((222, 224, 227)), sw((150, 154, 160)), sw((40, 42, 48)), sw((244, 245, 246)), sw((196, 200, 206)); LUZ = sw((255, 252, 244)); OAK = tile('roble', 'oak_veneer_01'); WAL = tile('nogal', 'walnut_veneer'); PINO = tile('pino', 'white_oak_veneer')
for n in ('manzana', 'palta', 'limon', 'lima', 'kiwi', 'granada', 'lichi', 'cebolla', 'batata', 'banana', 'croissant', 'torta_z', 'torta_c', 'pancitos', 'taladro', 'serrucho', 'martillo', 'martillo_m', 'llave_c', 'llave', 'llave_a', 'destor', 'pinza', 'metro', 'hacha', 'caja_h', 'aceitera'): pass
NZ = np.load(R + '/tools/models/fuente/tienda.npz'); MS = [k[:-2] for k in NZ.files if k.endswith('_v') and k != 'jengibre_v']
for n in MS: IM['m_' + n] = Image.open(io.BytesIO(NZ[n + '_t'].tobytes())).convert('RGB')
def strip(seed):      # precios de la gondola: rieles con cartelitos
    c = E.C(760, 26, (232, 234, 236)); r = random.Random(seed); c.r(0, 0, 1, .10, (190, 194, 198)); x = .012
    while x < .95: w = .062; hot = r.random() < .22; c.r(x, .10, x + w, .96, (255, 226, 60) if hot else WH, .001, (170, 170, 176), .0007); pr = r.choice((98, 128, 158, 198, 248, 298, 348, 398, 498, 598)); c.t(x + w * .60, .56, '¥%d' % pr, 'bl', .62, (206, 24, 30) if hot else BK, w * .72); [c.d.line(((x + .006 + i * .0022) * c.w, .26 * c.h, (x + .006 + i * .0022) * c.w, .80 * c.h), fill=(60, 60, 66), width=2) for i in range(5)]; x += w + r.choice((.012, .03, .045))
    return c.done()
for i in range(3): IM['precio%d' % i] = strip(i)
CA = dict(desayuno=('朝食・カフェ', 'Desayuno', (206, 120, 40)), almacen=('食料品', 'Almacén', (190, 50, 40)), ramen=('カップ麺', 'Fideos y ramen', (206, 34, 30)), snacks=('お菓子', 'Golosinas y snacks', (236, 120, 30)), bebidas=('飲料', 'Bebidas', (30, 100, 190)), lacteos=('乳製品', 'Lácteos', (60, 140, 200)), frescos=('お弁当・惣菜', 'Comida fresca', (40, 130, 70)), carnes=('精肉・鮮魚', 'Carnes y pescados', (190, 40, 50)), verdura=('青果', 'Frutas y verduras', (70, 140, 50)), pan=('ベーカリー', 'Panadería', (170, 100, 50)), congelados=('冷凍食品', 'Congelados', (40, 120, 190)), vinos=('酒', 'Vinos y licores', (96, 30, 44)), limpieza=('洗剤・日用品', 'Limpieza', (30, 120, 200)), perfumeria=('コスメ', 'Perfumería', (214, 90, 140)), farmacia=('医薬品', 'Farmacia', (30, 140, 110)), mascotas=('ペット', 'Mascotas', (230, 110, 60)), ferreteria=('工具', 'Herramientas', (240, 150, 20)), pinturas=('塗料', 'Pinturas', (50, 110, 190)), auto=('カー用品', 'Para el auto', (40, 44, 54)), electro=('家電', 'Electrónica', (30, 60, 150)), revistas=('雑誌・漫画', 'Revistas y manga', (120, 60, 160)), cajas=('レジ', 'Cajas', (206, 34, 30)))
for k, (a, b, c) in CA.items():
    q = E.C(392, 48, c); q.r(0, .90, 1, 1, E.mix(c, WH, .55)); q.t(.03, .46, a, 'jp', .56, WH, .56, anchor='lm'); q.t(.97, .52, b, 'es', .34, E.mix(c, WH, .85), .38, anchor='rm'); IM['cat_' + k] = q.done()
q = E.C(170, 128, (14, 18, 26)); q.r(.04, .06, .96, .20, (206, 34, 30)); q.t(.5, .13, '赤夜マート', 'jp', .11, WH, .8); [q.t(.08, .30 + i * .115, t, 'es', .075, (220, 226, 234), .6, anchor='lm') or q.t(.92, .30 + i * .115, v, 'es', .075, (120, 240, 170), .3, anchor='rm') for i, (t, v) in enumerate((('Leche entera', '198'), ('Pan de molde', '158'), ('Manzanas', '298'), ('Ramen x5', '398')))]; q.r(.04, .78, .96, .95, (30, 120, 80)); q.t(.5, .865, 'TOTAL  ¥1.052', 'bl', .11, WH, .8); IM['pos'] = q.done()
IM['pos'] = IM['pos'] if 'pos' in IM else None
FAB = [('t_lino', 'rough_linen', (206, 190, 164)), ('t_lino2', 'rough_linen', (70, 86, 110)), ('t_flor', 'floral_jacquard', (150, 50, 70)), ('t_flor2', 'floral_jacquard', (60, 90, 80)), ('t_rombo', 'quatrefoil_jacquard_fabric', (40, 44, 60)), ('t_lana', 'wool_boucle', (226, 216, 200)), ('t_lana2', 'wool_boucle', (176, 70, 50)), ('t_toalla', 'terry_cloth', (110, 130, 110)), ('t_negro', 'rough_linen', (38, 38, 44)), ('t_mostaza', 'rough_linen', (206, 150, 50)), ('t_cuero', 'brown_leather', None), ('t_cueroneg', 'fabric_leather_01', (44, 42, 44)), ('t_rosa', 'terry_cloth', (226, 160, 170)), ('t_blanco', 'rough_linen', (236, 236, 232))]
for n, f, c in FAB: tile(n, f, 112, c, 2.2)
a = np.random.default_rng(5).normal(0, 1, (112, 112)); yy, xx = np.mgrid[0:112, 0:112]; b = np.asarray(Image.fromarray(((a - a.min()) / np.ptp(a) * 255).astype('u1')).filter(ImageFilter.GaussianBlur(9))).astype(float); b = (b - b.mean()) / b.std()
for n, c in (('t_jean', (62, 84, 124)), ('t_jeanneg', (44, 48, 60))): IM[n] = Image.fromarray(np.clip(np.array(c) * (1 + .16 * (((xx + yy) % 4 < 2) - .5) + .10 * b + .05 * a)[..., None], 0, 255).astype('u1'))
for i, (bg, t, fg) in enumerate((((240, 240, 236), '赤夜', (200, 30, 40)), ((30, 30, 36), '東京', (244, 244, 240)), ((40, 90, 160), '波', (240, 246, 250)), ((236, 190, 70), '猫', (40, 30, 30)))):
    q = E.C(112, 128, bg); q.t(.5, .34, t, 'jps' if i % 2 else 'jp', .30, fg, .56); q.t(.5, .54, ('AKAI YORU', 'TOKYO', 'KANAGAWA', 'NEKO CLUB')[i], 'bl', .07, fg, .5); a = np.asarray(q.done()).astype(float); u = np.linspace(0, 1, a.shape[1])[None, :, None]; IM['rem%d' % i] = Image.fromarray(np.clip(a * (1 - .10 * np.abs(np.sin(u * 13))) , 0, 255).astype('u1'))


def pack():
    """Acomoda las imagenes por estantes, con 2 px de margen repetido."""
    names = sorted(IM, key=lambda n: (-IM[n].height, -IM[n].width)); at = Image.new('RGB', (AW, AH), (128, 128, 128)); G = 2; free = []; y = 0
    shelves = []; print('area pedida', round(sum((IM[n].width + 4) * (IM[n].height + 4) for n in names) / AW / AH, 3)); g_ = {}
    for n in names: k = L[n[:-2]]['k'] + n[-2:] if n[:-2] in L else n.split('_')[0]; g_[k] = g_.get(k, 0) + IM[n].width * IM[n].height / AW / AH
    print({k: round(v, 3) for k, v in sorted(g_.items(), key=lambda q: -q[1])[:18]})
    for n in names:
        w, h = IM[n].width + 2 * G, IM[n].height + 2 * G; best = None
        for s in shelves:
            if s[2] + w <= AW and h <= s[1] and (best is None or s[1] < best[1]): best = s
        if best is None:
            if y + h > AH: raise SystemExit('atlas lleno en %s (%d x %d)' % (n, w, h))
            best = [y, h, 0]; shelves.append(best); y += h
        x = best[2]; best[2] += w; q = IM[n]; at.paste(q.resize((w, h)), (x, best[0])); at.paste(q, (x + G, best[0] + G)); RC[n] = ((x + G + .5) / AW, (best[0] + G + .5) / AH, (x + G + q.width - .5) / AW, (best[0] + G + q.height - .5) / AH)
    print('atlas', len(IM), 'imagenes, alto usado', y); return at


# ------------------------------------------------ mallas (triangulos sueltos: x y z, nx ny nz, u v, rug metal oclusion luz)
class M:
    def __init__(s): s.p = {}
    def add(s, a, role='goods'): s.p.setdefault(role, []).append(a) if len(a) else None
    def put(s, m, t=(0, 0, 0), ry=0., rx=0., k=1., ao=None, luz=None, rol=None):
        for r, l in m.p.items():
            for a in l:
                b = a.copy(); v, n = b[:, :3] * k, b[:, 3:6]
                if rx: c, q = math.cos(rx), math.sin(rx); A = np.array([[1, 0, 0], [0, c, -q], [0, q, c]]); v, n = v @ A.T, n @ A.T
                if ry: c, q = math.cos(ry), math.sin(ry); A = np.array([[c, 0, q], [0, 1, 0], [-q, 0, c]]); v, n = v @ A.T, n @ A.T
                b[:, :3], b[:, 3:6] = v + t, n
                if r[:5] == 'goods':
                    if ao is not None: b[:, 10] *= ao
                    if luz is not None: b[:, 11] = np.maximum(b[:, 11], luz)
                s.add(b, rol or r)
    def arr(s, r='goods'): return np.vstack(s.p[r])


def quad(P, n, img, c=(.5, 0, 1, 0), flip=False, uv=None):
    """P: abajo-izq, abajo-der, arriba-der, arriba-izq vistos de frente."""
    u0, v0, u1, v1 = RC[img] if isinstance(img, str) else img
    if uv: a, b, c_, d = uv; u0, u1, v0, v1 = u0 + (u1 - u0) * a, u0 + (u1 - u0) * c_, v0 + (v1 - v0) * b, v0 + (v1 - v0) * d
    T = [(u0, v1), (u1, v1), (u1, v0), (u0, v0)]; I = (0, 1, 2, 0, 2, 3); cc = c if isinstance(c[0], (tuple, list)) else [c] * 4; return np.array([[*P[i], *n, *T[i], *cc[i]] for i in I], 'f8')
def box(m, x0, y0, z0, x1, y1, z1, F, S=None, T=None, c=(.5, 0, 1, 0), faces='FLRT', B=None, uvS=None):
    S = S or F; T = T or S; lo = tuple(c); f = lambda k: (c[0], c[1], c[2] * k, c[3])
    if 'F' in faces: m.add(quad([(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)], (0, 0, 1), F, [f(.86), f(.86), f(1), f(1)]))
    if 'R' in faces: m.add(quad([(x1, y0, z1), (x1, y0, z0), (x1, y1, z0), (x1, y1, z1)], (1, 0, 0), S, [f(.72), f(.5), f(.62), f(.86)]))
    if 'L' in faces: m.add(quad([(x0, y0, z0), (x0, y0, z1), (x0, y1, z1), (x0, y1, z0)], (-1, 0, 0), S, [f(.5), f(.72), f(.86), f(.62)]))
    if 'T' in faces: m.add(quad([(x0, y1, z1), (x1, y1, z1), (x1, y1, z0), (x0, y1, z0)], (0, 1, 0), T, [f(.95), f(.95), f(.55), f(.55)]))
    if 'K' in faces: m.add(quad([(x1, y0, z0), (x0, y0, z0), (x0, y1, z0), (x1, y1, z0)], (0, 0, -1), B or S, f(.8)))
    if 'B' in faces: m.add(quad([(x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1)], (0, -1, 0), S, f(.45)))
CUT = [0, 0]      # caras de atras que no se dibujan y anillos de detalle (segunda fila)
def lathe(m, rings, n, img, c=(.3, 0, 1, 0), sx=1., sz=1., halves=2, top=None, topc=None):
    """rings: (radio, y, v) de abajo hacia arriba; la imagen se repite `halves` veces y su centro mira al frente."""
    u0, v0, u1, v1 = RC[img]; half = n // halves; V = []
    for i in range(-(1 if CUT[0] == 1 else 0), n if not CUT[0] else half + (1 if CUT[0] == 1 else 0)):
        a0, a1 = (i / n - .25) * math.tau, ((i + 1) / n - .25) * math.tau; ua, ub = (i % half) / half, (i % half + 1) / half; k_ = 0
        for (r0, y0, w0), (r1, y1, w1) in zip(rings, rings[1:]):
            dy, dr = y1 - y0, r1 - r0; l = math.hypot(dy, dr) or 1; ny, nr = -dr / l, dy / l; q = []
            for r, y, w, a, u in ((r0, y0, w0, a0, ua), (r0, y0, w0, a1, ub), (r1, y1, w1, a1, ub), (r1, y1, w1, a0, ua)): s, k = math.sin(a), math.cos(a); nn = np.array([s * nr / sx, ny, k * nr / sz]); nn /= np.linalg.norm(nn) or 1; q.append([r * s * sx, y, r * k * sz, *nn, u0 + (u1 - u0) * u, v0 + (v1 - v0) * w, c[0], c[1], c[2] * (.66 + .34 * max(0, k)) * (.9 + .1 * (y > .02)), c[3]])
            V += [q[j] for j in ((0, 1, 2, 0, 2, 3) if r0 > 1e-5 and r1 > 1e-5 else (0, 1, 2) if r1 > 1e-5 else (0, 1, 3))] if (r0 > 1e-5 or r1 > 1e-5) else []
    m.add(np.array(V, 'f8'))
    if top: disc(m, rings[-1][0], rings[-1][1], n, top, topc or c, sx, sz)
def disc(m, r, y, n, img, c, sx=1., sz=1.):
    u0, v0, u1, v1 = RC[img]; V = []
    for i in range(n):
        for a, q in ((0, 0), (i / n, 1), ((i + 1) / n, 1)): s, k = math.sin(a * math.tau) * q, math.cos(a * math.tau) * q; V.append([r * s * sx, y, r * k * sz, 0, 1, 0, (u0 + u1) / 2 + (u1 - u0) / 2 * s, (v0 + v1) / 2 + (v1 - v0) / 2 * k, *c])
    m.add(np.array(V, 'f8'))
def bag(m, w, h, d, img, c, stand=True):
    nx, ny = 4, 6; u0, v0, u1, v1 = RC[img]
    def pt(i, j, s): x, y = i / nx * 2 - 1, j / ny; b = (1 - abs(x) ** 2.4) * min(1, (y / (.10 if stand else .16)) ** .5 if y < .16 else 1) * min(1, ((1 - y) / .30) ** .75); return np.array([x * w / 2 * (.96 + .04 * (1 - b)), y * h, s * d / 2 * b])
    for s in (1, -1):
        G = [[pt(i, j, s) for i in range(nx + 1)] for j in range(ny + 1)]; V = []
        for j in range(ny):
            for i in range(nx):
                for a, b in (((0, 0), (1, 0), (1, 1)), ((0, 0), (1, 1), (0, 1))) if False else ((((0, 0)), ((1, 0)), ((1, 1))), (((0, 0)), ((1, 1)), ((0, 1)))) if False else ():
                    pass
                for tri in (((0, 0), (1, 0), (1, 1)), ((0, 0), (1, 1), (0, 1))):
                    tr = tri if s > 0 else tri[::-1]
                    for di, dj in tr:
                        ii, jj = i + di, j + dj; e = 1e-3; p = G[jj][ii]; x, y = ii / nx, jj / ny; gx = (pt(min(nx, ii + .5), jj, s) - pt(max(0, ii - .5), jj, s)); gy = (pt(ii, min(ny, jj + .5), s) - pt(ii, max(0, jj - .5), s)); n = np.cross(gx, gy) * s; n = n / (np.linalg.norm(n) or 1); V.append([*p, *n, u0 + (u1 - u0) * (x if s > 0 else 1 - x), v1 + (v0 - v1) * y, c[0], c[1], c[2] * (1 if s > 0 else .6) * (.72 + .28 * min(1, y * 4)) * (1 - .22 * abs(x * 2 - 1) ** 3), c[3]])
        m.add(np.array(V, 'f8'))


def goods(id, lod=0, cache={}):
    """Malla de un producto apoyado en el piso, centrado. lod 1: sin la espalda; lod 2: segunda fila, apenas el frente."""
    if (id, lod) in cache: return cache[id, lod]
    CUT[0] = lod; m = goods_(id, (10 if L[id]['s'][0] > .075 else 8) if lod < 2 else 6); CUT[0] = 0; cache[id, lod] = m; return m
def goods_(id, NS):
    p = L[id]; w, h, d = p['s']; k = p['k']; m = M(); F, S, T = id + '.F', id + '.S', id + '.T'; x, z = w / 2, d / 2
    if k == 'box': box(m, -x, 0, -z, x, h, z, F, S, T, (.42 if p['st'] != 'cosm' else .3, 0, 1, 0))
    elif k == 'car': g = h * .80; box(m, -x, 0, -z, x, g, z, F, S, S, (.4, 0, 1, 0), 'FLR'); [m.add(quad([(-x * s, g, z * s), (x * s, g, z * s), (x * s, h * .94, 0), (-x * s, h * .94, 0)], (0, .6, .8 * s), sw_(p['c1']), (.4, 0, 1 if s > 0 else .7, 0))) for s in (1, -1)]; [m.add(np.array([[s * x, g, z * s, s, 0, 0, *mid(p['c1']), .4, 0, .7, 0], [s * x, g, -z * s, s, 0, 0, *mid(p['c1']), .4, 0, .6, 0], [s * x, h * .94, 0, s, 0, 0, *mid(p['c1']), .4, 0, .8, 0]], 'f8')) for s in (1, -1)]; box(m, -x, h * .93, -.003, x, h, .003, sw_(WH), c=(.5, 0, 1, 0)); lathe(m, [(.014, 0, .5), (.014, .010, .5)], 8, sw_(p['c2']), (.4, 0, 1, 0), top=sw_(p['c2'])); b = m.p['goods'][-2:]; [b_.__setitem__((slice(None), slice(0, 3)), b_[:, :3] @ np.array([[1, 0, 0], [0, .8, .6], [0, -.6, .8]]) * (1, 1, 1) + (0, h * .855, z * .52)) for b_ in b]
    elif k == 'bag': bag(m, w, h, d, F, (.26 if p['st'] in ('pop', 'premium', 'foto') else .5, 0, 1, 0))
    elif k == 'can':
        if 'cap' in p: lathe(m, [(x, 0, 1), (x, h * .80, .06), (x * .96, h * .83, 0)], NS, F, (.3, .3, 1, 0)); lathe(m, [(x * .84, h * .80, .5), (x * .84, h * .985, .5), (x * .6, h, .5)], NS, sw_(p['cap']), (.35, 0, 1, 0), top=sw_(p['cap']))
        else: lathe(m, [(x * .92, 0, 1), (x, h * .035, .965), (x, h * .955, .045), (x * .91, h, 0)], NS if w < .12 else NS + 4, F, (.24, .35, 1, 0)); disc(m, x * .89, h * .985, NS if w < .12 else NS + 4, CHR, (.3, .8, .85, 0))
    elif k == 'cup': lathe(m, [(x * .72, 0, 1), (x * .985, h * .96, 0), (x, h * .97, 0), (x, h, 0)], NS + 2, F, (.5, 0, 1, 0), top=T, topc=(.35, .1, 1, 0))
    elif k == 'tub': g = h * .74; lathe(m, [(x * .94, 0, 1), (x * .97, h * .02, .98), (x * .97, g, 0)], NS + 2, F, (.22, 0, 1, 0)); lathe(m, [(x, g, .5), (x, h * .97, .5), (x * .93, h, .5)], NS + 2, sw_(p['cap']), (.35, 0, 1, 0), top=sw_(p['cap']))
    elif k == 'bot':
        ch = 1 - p.get('caph', .075); big = p.get('caph', .075)
        if not p.get('grip', True) and big >= .185 or id == 'sake': Rg = [(.94, 0), (1, .015), (1, .60 if id != 'sake' else .66), (.80, .69), (.42, .78), (.38, ch), (.40, ch + .001), (.40, .995), (.3, 1)]
        elif id == 'whisky': Rg = [(.97, 0), (1, .02), (1, .70), (.86, .76), (.34, .80), (.34, ch), (.40, ch + .001), (.40, .99), (.34, 1)]
        elif p.get('grip', True) and id not in ('aceite_m', 'refrig', 'lavavaj'): Rg = [(.86, 0), (1, .03), (1, .30), (.94, .34), (1, .38), (1, .66), (.82, .79), (.38, .89), (.36, ch), (.42, ch + .001), (.42, .99), (.36, 1)]
        else: Rg = [(.96, 0), (1, .02), (1, .74), (.80, .81), (.36, .845 if ch > .845 else ch - .005), (.36, ch), (.44, ch + .001), (.40, .985), (.30, 1)]
        Rg = Rg if NS > 6 else [q for i, q in enumerate(Rg) if i in (0, 2 if len(Rg) < 10 else 5, 3 if len(Rg) < 10 else 6, len(Rg) - 5 + 1, len(Rg) - 1)]
        lathe(m, [(r * x, y * h, 1 - y) for r, y in Rg], NS, F, (.14 if p.get('trans', .4) > .2 else .30, 0, 1, 0), 1., z / x, top=sw_(p.get('cap', WH)))
    elif k == 'tray': box(m, -x, 0, -z, x, h * .85, z, sw_(p['c2'] if p['c2'] != (244, 244, 240) else (238, 238, 234)), T=F, c=(.16, 0, 1, 0)) if id != 'huevos' else (box(m, -x, 0, -z, x, h * .5, z, sw_((176, 160, 140)), c=(.9, 0, 1, 0)), box(m, -x * .97, h * .5, -z * .97, x * .97, h, z * .97, sw_((190, 174, 152)), T=F, c=(.7, 0, 1, 0)))
    elif k == 'tri':
        u0, v0, u1, v1 = RC[F]; uc = (u0 + u1) / 2; A = [(-x, 0), (x, 0), (0, h)]; U = [(u0, v1), (u1, v1), (uc, v0)]; m.add(np.array([[*A[i], z, 0, 0, 1, *U[i], .22, 0, 1, 0] for i in (0, 1, 2)], 'f8')); g = sw_((24, 38, 28)); nr = np.array([h, x]) / math.hypot(h, x); m.add(quad([(x, 0, z), (x, 0, -z), (0, h, -z), (0, h, z)], (nr[0], nr[1], 0), g, (.3, 0, .75, 0))); m.add(quad([(-x, 0, -z), (-x, 0, z), (0, h, z), (0, h, -z)], (-nr[0], nr[1], 0), g, (.3, 0, .75, 0)))
    elif k == 'book': box(m, -x, 0, -z, x, h, z, F, sw_((240, 238, 230)), sw_((240, 238, 230)), (.32, 0, 1, 0))
    return m
def sw_(c): n = 'c_%d_%d_%d' % tuple(c); return n if n in RC else min((k for k in RC if k.startswith('c_')), key=lambda k: sum((int(a) - b) ** 2 for a, b in zip(k.split('_')[1:], c)))
def mid(c): r = RC[sw_(c)]; return (r[0] + r[2]) / 2, (r[1] + r[3]) / 2
for p in L.values():
    for c in (p['c1'], p['c2'], p.get('cap', WH), WH): sw(tuple(c))
[sw(c) for c in ((230, 232, 234), (238, 238, 234), (176, 160, 140), (190, 174, 152), (246, 246, 240), (240, 238, 230), (24, 38, 28), (206, 34, 30), (24, 24, 28), (60, 62, 68), (120, 124, 130), (255, 240, 214), (30, 110, 170), (244, 236, 220), (90, 60, 40), (52, 110, 60), (230, 232, 234))]


def model(n, cache={}):
    if n not in cache: v = NZ[n + '_v'].astype('f8'); r = RC['m_' + n]; m = M(); C_ = {'manzana': (.28, 0), 'limon': (.4, 0), 'taladro': (.4, .1), 'llave': (.35, .8), 'llave_a': (.35, .8), 'llave_c': (.45, .5), 'pinza': (.4, .5), 'martillo': (.45, .4), 'metro': (.4, .1), 'caja_h': (.4, .3), 'serrucho': (.4, .4)}.get(n, (.6, 0)); m.add(np.column_stack([v[:, :6], r[0] + v[:, 6] * (r[2] - r[0]), r[3] - v[:, 7] * (r[3] - r[1]), np.full(len(v), C_[0]), np.full(len(v), C_[1]), .62 + .38 * np.clip(v[:, 4] * .5 + .5, 0, 1), np.zeros(len(v))])); cache[n] = m
    return cache[n]


# ------------------------------------------------ gondolas
OUT = {}
def fila(m, ids, x0, x1, y, z, depth, top_, rnd, luz=0., gap=.006, tilt=0., rows=2):
    """Llena un estante: cada producto con varias caras seguidas, apilado si entra, y una segunda fila atras."""
    W = x1 - x0; ids = list(ids); share = W / len(ids); x = x0
    for n, id in enumerate(ids):
        g, g2 = goods(id, 1), goods(id, 2); w, h, d = L[id]['s']; k = L[id]['k']; end = x0 + share * (n + 1); cnt = max(1, int((end - x + .3 * w) / (w + gap))); st = 1
        if k in ('box', 'tray') and h < .12: st = max(1, min(4, int((top_ - .02) / h)))
        elif k in ('can', 'tub', 'cup') and h < .13: st = max(1, min(2, int((top_ - .015) / h)))
        gg = gap if x + cnt * (w + gap) < x1 + .01 else 0
        for i in range(cnt):
            cx = x + w / 2
            if cx + w / 2 > x1 + .012: break
            miss = rnd.random() < .05
            for r in range(rows):
                zz = z - d / 2 - .012 - r * (d + .008)
                if zz - d / 2 < z - depth - .01: break
                if r == 0 and miss: continue
                for s in range(st if not (r == 0 and rnd.random() < .18) else max(1, st - 1)): m.put(g if r == 0 else g2, (cx + rnd.uniform(-.002, .002), y + s * h, zz + (rnd.uniform(-.006, .002) if r == 0 else 0)), rnd.uniform(-.05, .05) if k not in ('can', 'cup', 'tub', 'bot') else rnd.uniform(-.35, .35), tilt, ao=1. if r == 0 else .5, luz=luz, rol='goods2' if r else None)      # la segunda fila va aparte: en calidad baja no se dibuja
            x += w + gg
        x = max(x, end) if x < end else x


def rows_h(rows, H, y0, clear=.055):
    """Alturas de los estantes segun el producto mas alto de cada fila, repartiendo lo que sobra."""
    hs = [max((L[i]['s'][1] * (2 if L[i]['k'] in ('box', 'can', 'cup', 'tub', 'tray') and L[i]['s'][1] < .09 else 1)) for i in r) + clear for r in rows]; t = sum(hs); extra = (H - y0 - t) / len(rows); return [h + extra for h in hs]
def gondola(name, cat, rows, seed=1, w=1.8, d=.46, H=1.72, mad=None, luz=.05):
    """Estanteria de supermercado: base, fondo, estantes con precios, cartel encendido. `rows` de abajo hacia arriba."""
    m = M(); rnd = random.Random(seed); x = w / 2; F = mad or STEEL; bk = mad or WHT; z0, z1 = -.25, .25; box(m, -x, 0, z0, x, .10, z1 - .02, DARK, c=(.6, .1, .7, 0)); box(m, -x, .10, z0, x, .125, z1, F, c=(.4, .3, .9, 0))
    hs = rows_h(rows, H, .125); y = .125
    for i, (r, h) in enumerate(zip(rows, hs)):
        dd = d if i == 0 else d - .05 * min(i, 2); zf = z0 + .03 + dd
        m.add(quad([(-x + .02, y, z0 + .03), (x - .02, y, z0 + .03), (x - .02, y + h, z0 + .03), (-x + .02, y + h, z0 + .03)], (0, 0, 1), bk, [(.6, .1, .42, 0)] * 2 + [(.6, .1, .60, 0)] * 2))
        if i: box(m, -x + .02, y - .022, z0 + .03, x - .02, y, zf, F, c=(.4, .3, .9, 0), faces='FTB')
        m.add(quad([(-x + .02, y - .030, zf + .004), (x - .02, y - .030, zf + .004), (x - .02, y + .012, zf + .001), (-x + .02, y + .012, zf + .001)], (0, .1, 1), 'precio%d' % ((i + seed) % 3), (.4, 0, 1, .06)))
        fila(m, r, -x + .03, x - .03, y + .001, zf, dd - .02, h - .03, rnd, luz); y += h
    [box(m, s * (x - .012) - .018, 0, z0, s * (x - .012) + .018, H + .16, z0 + .07, F, c=(.4, .4, .9, 0), faces='FLRTK') for s in (-1, 1)]
    [box(m, s * (x - .006) - .006, .10, z0 + .03, s * (x - .006) + .006, H + .02, z1 - .07, F if mad else sw_((230, 232, 234)), c=(.45, .1, .95, 0), faces='FLRT') for s in (-1, 1)]
    [m.add(quad([(s * x, H - .16, z1 - .10), (s * x, H - .16, z0 + .06), (s * x, H - .04, z0 + .06), (s * x, H - .04, z1 - .10)][::s], (s, 0, 0), sw_(CA[cat][2]), (.4, 0, 1, .15))) for s in (-1, 1)]
    m.add(quad([(x, .1, z0), (-x, .1, z0), (-x, H, z0), (x, H, z0)], (0, 0, -1), bk, (.6, .1, .8, 0))); box(m, -x, H, z0, x, H + .19, z0 + .10, 'cat_' + cat, sw_(CA[cat][2]), sw_(CA[cat][2]), (.4, 0, 1, .55)); box(m, -x + .05, H - .012, z0 + .05, x - .05, H, z0 + .22, LUZ, c=(.5, 0, 1, 1.4), faces='FB'); OUT[name] = m


def heladera(name, cat, rows, seed=1, w=1.8, luz=.34):
    m = M(); rnd = random.Random(seed); x = w / 2; H = 2.08; z0, z1 = -.36, .36; c = (.35, .3, 1, 0)
    [box(m, s * (x - .02) - .02, 0, z0, s * (x - .02) + .02, H, z1 - .03, DARK, c=c) for s in (-1, 1)]; box(m, -x, 0, z0, x, .16, z1 - .03, DARK, c=c); box(m, -x, 1.90, z0, x, H, z1 - .01, DARK, c=c); m.add(quad([(-x + .03, 1.915, z1), (x - .03, 1.915, z1), (x - .03, 2.065, z1), (-x + .03, 2.065, z1)], (0, 0, 1), 'cat_' + cat, (.4, 0, 1, .85)))
    m.add(quad([(-x + .04, .16, z0 + .04), (x - .04, .16, z0 + .04), (x - .04, 1.9, z0 + .04), (-x + .04, 1.9, z0 + .04)], (0, 0, 1), WHT, (.5, 0, .75, .42))); [m.add(quad([(s * (x - .04), .16, z1 * s - .04 * s if s < 0 else z0 + .04), (s * (x - .04), .16, z0 + .04 if s < 0 else z1 - .04), (s * (x - .04), 1.9, z0 + .04 if s < 0 else z1 - .04), (s * (x - .04), 1.9, z1 - .04 if s < 0 else z0 + .04)][:: -1 if s > 0 else 1] if False else [(-s * 0 + s * (x - .04), .16, (z0 + .04) if s < 0 else (z1 - .04)), (s * (x - .04), .16, (z1 - .04) if s < 0 else (z0 + .04)), (s * (x - .04), 1.9, (z1 - .04) if s < 0 else (z0 + .04)), (s * (x - .04), 1.9, (z0 + .04) if s < 0 else (z1 - .04))][::-1], (-s, 0, 0), WHT, (.5, 0, .7, .35))) for s in (-1, 1)]
    hs = rows_h(rows, 1.88, .17); y = .17; zf = z1 - .10
    for i, (r, h) in enumerate(zip(rows, hs)): box(m, -x + .04, y - .012, z0 + .05, x - .04, y, zf, CHR, c=(.3, .5, .9, luz * .5), faces='FTB') ; m.add(quad([(-x + .04, y - .030, zf + .004), (x - .04, y - .030, zf + .004), (x - .04, y + .004, zf + .002), (-x + .04, y + .004, zf + .002)], (0, 0, 1), 'precio%d' % ((i + seed) % 3), (.4, 0, 1, luz))); fila(m, r, -x + .05, x - .05, y + .001, zf, .52, h - .03, rnd, luz); y += h
    n = 2; dw = (w - .04) / n
    for i in range(n):
        a = -x + .02 + i * dw; b = a + dw; [box(m, *q, DARK, c=(.3, .4, 1, 0), faces='FLRTB') for q in ((a, .16, z1 - .03, a + .035, 1.9, z1), (b - .035, .16, z1 - .03, b, 1.9, z1), (a, .16, z1 - .03, b, .195, z1), (a, 1.865, z1 - .03, b, 1.9, z1))]; hx = b - .05 if i == 0 else a + .05; box(m, hx - .010, .75, z1 + .018, hx + .010, 1.35, z1 + .036, CHR, c=(.2, .9, 1, 0), faces='FLRTB'); box(m, a + .012, .20, z1 - .06, a + .022, 1.86, z1 - .04, LUZ, c=(.5, 0, 1, 1.6), faces='FLR')
        g = np.zeros((6, 12)); g[:] = quad([(a + .03, .19, z1 - .012), (b - .03, .19, z1 - .012), (b - .03, 1.87, z1 - .012), (a + .03, 1.87, z1 - .012)], (0, 0, 1), WHT, (1, 1, 1, 1)); m.add(g, 'glass')
    m.add(quad([(x, 0, z0), (-x, 0, z0), (-x, H, z0), (x, H, z0)], (0, 0, -1), DARK, (.6, .1, .8, 0))); OUT[name] = m


def exhibidor(name, cat, rows, seed=1, w=1.8, luz=.26):
    """Heladera abierta escalonada para frescos: estantes inclinados al cliente."""
    m = M(); rnd = random.Random(seed); x = w / 2; z0, z1 = -.42, .42; H = 1.86; c = (.35, .3, 1, 0); box(m, -x, 0, z0, x, .28, z1, DARK, c=(.4, .2, .9, 0)); m.add(quad([(-x + .05, .10, z1 + .001), (x - .05, .10, z1 + .001), (x - .05, .15, z1 + .001), (-x + .05, .15, z1 + .001)], (0, 0, 1), LUZ, (.4, 0, 1, .5))); box(m, -x, .28, z1 - .05, x, .40, z1, DARK, c=c, faces='FLRTK')
    [m.add(np.vstack([quad([(s * (x - o), .28, z1), (s * (x - o), .28, z0), (s * (x - o), H, z0), (s * (x - o), H, z0 + .34)][::1 if s * k > 0 else -1], (s * k, 0, 0), WHT if k < 0 else DARK, (.4, .1, .85, .25 if k < 0 else 0))])) for s in (-1, 1) for k, o in ((1, 0), (-1, .035))]; m.add(quad([(-x + .03, .28, z0 + .04), (x - .03, .28, z0 + .04), (x - .03, H, z0 + .04), (-x + .03, H, z0 + .04)], (0, 0, 1), WHT, (.5, 0, .75, .35)))
    n = len(rows); y = .33; dep = .66
    for i, r in enumerate(rows):
        t = .30 if any(L[q]['k'] == 'tray' for q in r) else .12; zf = z1 - .06 - i * (.36 / max(1, n - 1)) if n > 1 else z1 - .06; dep = zf - (z0 + .06); a = M(); fila(a, r, -x + .05, x - .05, 0, 0, min(dep, .46), .15, rnd, luz, .010, 0., 3); box(a, -x + .04, -.02, -min(dep, .46), x - .04, 0, .012, CHR, c=(.3, .4, .95, luz * .5), faces='FTB'); a.add(quad([(-x + .04, -.036, .016), (x - .04, -.036, .016), (x - .04, .006, .016), (-x + .04, .006, .016)], (0, 0, 1), 'precio%d' % ((i + seed) % 3), (.4, 0, 1, luz))); m.put(a, (0, y, zf), 0, t); y += (H - .42) / n
    box(m, -x, H, z0, x, H + .20, z0 + .40, 'cat_' + cat, DARK, DARK, (.4, 0, 1, .7)); box(m, -x + .06, H - .02, z0 + .20, x - .06, H, z0 + .36, LUZ, c=(.5, 0, 1, 1.6), faces='FB'); m.add(quad([(x, 0, z0), (-x, 0, z0), (-x, H + .2, z0), (x, H + .2, z0)], (0, 0, -1), DARK, (.6, .1, .8, 0))); OUT[name] = m


def cajon(m, x, y, z, w, d, h, what, rnd, tilt=0., n=22, mad=OAK, k=1.):
    """Cajon de madera con frutas sueltas en loma."""
    a = M(); X, Z = w / 2, d / 2; t = .012; [box(a, *q, mad, c=(.7, 0, .95, 0), faces='FLRTKB') for q in ((-X, 0, Z - t, X, h, Z), (-X, 0, -Z, X, h, -Z + t), (-X, 0, -Z, -X + t, h, Z), (X - t, 0, -Z, X, h, Z))]; g = model(what); v = g.arr()[:, :3]; r = float(np.ptp(v, axis=0).mean()) * k; cols, rws = max(1, int((w - .03) / (r * .94))), max(1, int((d - .03) / (r * .94))); a.add(quad([(-X, h * .5, Z), (X, h * .5, Z), (X, h * .5, -Z), (-X, h * .5, -Z)], (0, 1, 0), sw_((90, 60, 40)), (.9, 0, .5, 0)))
    for i in range(cols):
        for j in range(rws):
            for q in ((0,) if i in (0, cols - 1) or j in (0, rws - 1) else (1,)): a.put(g, (-X + .015 + (i + .5 + (q * .4)) * (w - .03) / cols, h * .5 - r * .05 + q * r * .62 + rnd.uniform(0, r * .15), -Z + .015 + (j + .5 + q * .35) * (d - .03) / rws), rnd.uniform(0, 6.28), rnd.uniform(-.5, .5), k, ao=.80 if q == 0 else 1)
    m.put(a, (x, y, z), 0, tilt)
def verduleria(name, sets, seed=1, w=1.6):
    m = M(); rnd = random.Random(seed); x = w / 2
    for i, (y, z, r) in enumerate(((.42, .22, sets[0]), (.70, -.10, sets[1]), (.98, -.36, sets[2]))):
        n = len(r); cw = w / n
        for j, q in enumerate(r): cajon(m, -x + cw * (j + .5), y, z, cw - .02, .36, .11, q, rnd, .34, k={'granada': .8, 'banana': .95}.get(q, 1.)); m.add(quad([(-x + cw * (j + .5) - .07, y - .055, z + .205), (-x + cw * (j + .5) + .07, y - .055, z + .205), (-x + cw * (j + .5) + .07, y + .03, z + .19), (-x + cw * (j + .5) - .07, y + .03, z + .19)], (0, .1, 1), 'precio0', (.5, 0, 1, .05), uv=(.012 + .08 * j, 0, .075 + .08 * j, 1)))
        box(m, -x, 0 if i == 0 else y - .16, z - .17, x, y - .06, z + .15, PINO, c=(.7, 0, .85, 0))
    [box(m, s * (x + .012) - .012, 0, -.52, s * (x + .012) + .012, 1.10 if False else .52, .38, PINO, c=(.7, 0, .9, 0), faces='FLRTK') for s in (-1, 1)]; box(m, -x, 0, -.54, x, 1.42, -.50, PINO, c=(.7, 0, .85, 0), faces='FLRTK'); box(m, -x, 1.42, -.54, x, 1.61, -.48, 'cat_verdura', sw_(CA['verdura'][2]), c=(.4, 0, 1, .45), faces='FLRTK', B='cat_verdura'); OUT[name] = m


def panaderia(name, seed=1, w=1.8):
    m = M(); rnd = random.Random(seed); x = w / 2; H = 1.70; box(m, -x, 0, -.28, x, .12, .26, WAL, c=(.5, 0, .7, 0)); [box(m, s * (x - .015) - .015, 0, -.28, s * (x - .015) + .015, H + .2, .10, WAL, c=(.5, 0, 1, 0), faces='FLRTK') for s in (-1, 1)]; m.add(quad([(-x, .12, -.265), (x, .12, -.265), (x, H, -.265), (-x, H, -.265)], (0, 0, 1), OAK, [(.6, 0, .5, 0)] * 2 + [(.6, 0, .75, 0)] * 2)); m.add(quad([(x, 0, -.28), (-x, 0, -.28), (-x, H, -.28), (x, H, -.28)], (0, 0, -1), WAL, (.6, 0, .8, 0)))
    for i, y in enumerate((.14, .52, .88, 1.24)):
        zf = .24 - i * .03; box(m, -x + .03, y - .025, -.26, x - .03, y, zf, WAL, c=(.5, 0, 1, 0), faces='FTB'); m.add(quad([(-x + .03, y - .034, zf + .004), (x - .03, y - .034, zf + .004), (x - .03, y + .006, zf + .003), (-x + .03, y + .006, zf + .003)], (0, 0, 1), 'precio%d' % (i % 3), (.4, 0, 1, .05)))
        if i == 0: fila(m, ['pan', 'pan', 'pan'], -x + .05, x - .05, y, zf, .45, .3, rnd)
        elif i == 3: [m.put(model(('torta_z', 'torta_c')[j % 2]), (-x + .30 + j * .40, y + .012, -.02), j, k=1.0, luz=.05) or lathe_at(m, (-x + .30 + j * .40, y, -.02), .15, .012) for j in range(4)]
        else:
            for j in range(4):
                a = M(); X, Z, t = .20, .20, .010; [box(a, *q, OAK, c=(.8, 0, .9, 0), faces='FLRTK') for q in ((-X, 0, Z - t, X, .07, Z), (-X, 0, -Z, X, .10, -Z + t), (-X, 0, -Z, -X + t, .07, Z), (X - t, 0, -Z, X, .07, Z))]; what = 'croissant' if (i + j) % 2 else 'pancitos'; g = model(what); a.add(quad([(-X, .02, Z), (X, .02, Z), (X, .02, -Z), (-X, .02, -Z)], (0, 1, 0), sw_((244, 236, 220)), (.9, 0, .6, 0)))
                for k in range(3 if what == 'croissant' else 3):
                    for q in range(3 if what == 'pancitos' else 1): a.put(g, ((q - 1) * .118 if what == 'pancitos' else 0, .025 + (.0 if what == 'pancitos' else 0), -.12 + k * .115), rnd.uniform(-.25, .25) + (0 if what == 'croissant' else rnd.uniform(0, 6)), 0, .95 if what == 'croissant' else 1.)
                m.put(a, (-x + .24 + j * .44, y + .01, .0), 0, .16)
    box(m, -x, H, -.28, x, H + .19, -.18, 'cat_pan', sw_(CA['pan'][2]), c=(.4, 0, 1, .5)); box(m, -x + .05, H - .015, -.2, x - .05, H, -.05, sw_((255, 240, 214)), c=(.5, 0, 1, 1.3), faces='FB'); OUT[name] = m
def lathe_at(m, at, r, h): a = M(); lathe(a, [(r * .9, 0, .5), (r, h, .5)], 16, WHT, (.2, 0, 1, 0), top=WHT); m.put(a, at)


def freezer(name, seed=1, w=1.8):
    m = M(); rnd = random.Random(seed); x, z, H = w / 2, .44, .86; box(m, -x, .06, -z, x, H - .10, z, WHT, c=(.35, .1, 1, 0), faces='FLRK'); box(m, -x + .02, 0, -z + .02, x - .02, .06, z - .02, DARK, c=(.6, 0, .6, 0)); [box(m, *q, DARK, c=(.4, .2, 1, 0), faces='FLRTKB') for q in ((-x, H - .10, z - .05, x, H, z), (-x, H - .10, -z, x, H, -z + .05), (-x, H - .10, -z, -x + .05, H, z), (x - .05, H - .10, -z, x, H, z))]; m.add(quad([(-x + .06, .16, z + .001), (x - .06, .16, z + .001), (x - .06, .30, z + .001), (-x + .06, .30, z + .001)], (0, 0, 1), 'cat_congelados', (.4, 0, 1, .35)))
    m.add(quad([(-x + .05, H - .36, z - .05), (x - .05, H - .36, z - .05), (x - .05, H - .36, -z + .05), (-x + .05, H - .36, -z + .05)], (0, 1, 0), WHT, (.5, 0, .6, .2))); [m.add(quad(q, n, WHT, (.5, 0, .85, .4))) for q, n in (([(-x + .05, H - .36, -z + .05), (x - .05, H - .36, -z + .05), (x - .05, H, -z + .05), (-x + .05, H, -z + .05)], (0, 0, 1)), ([(x - .05, H - .36, z - .05), (-x + .05, H - .36, z - .05), (-x + .05, H, z - .05), (x - .05, H, z - .05)], (0, 0, -1)), ([(-x + .05, H - .36, z - .05), (-x + .05, H - .36, -z + .05), (-x + .05, H, -z + .05), (-x + .05, H, z - .05)], (1, 0, 0)), ([(x - .05, H - .36, -z + .05), (x - .05, H - .36, z - .05), (x - .05, H, z - .05), (x - .05, H, -z + .05)], (-1, 0, 0)))]
    X = -x + .07
    for id, nx, nz, up in (('pizza', 2, 2, 5), ('helado_a', 3, 5, 2), ('helado_b', 2, 5, 2), ('hambur', 1, 4, 3), ('congel', 2, 3, 2)):
        gw, gh, gd = L[id]['s']; g = goods(id); flat = id in ('pizza', 'congel', 'hambur'); sx, sz, sy = (gw, gh, gd) if flat else (gw, gd, gh)
        for i in range(nx):
            for j in range(nz):
                for k in range(up - (rnd.random() < .3)):
                    if X + sx > x - .05 or (j + 1) * (sz + .01) > 2 * z - .10: continue
                    c = (X + sx / 2, H - .35 + k * sy + (sy / 2 if flat else 0), z - .055 - (j + .5) * (sz + .01) + (sz / 2 if flat else 0)); m.put(g, c, rnd.uniform(-.03, .03), -math.pi / 2 if flat else 0, ao=.7 + .3 * (k + 1) / up, luz=.28)
            X += sx + .012
    for a, b in ((-x + .05, .02), (-.02, x - .05)): m.add(quad([(a, H - .012, z - .05), (b, H - .012, z - .05), (b, H - .012, -z + .05), (a, H - .012, -z + .05)], (0, 1, 0), WHT, (1, 1, 1, 1)), 'glass'); box(m, a, H - .02, z - .10, b, H, z - .08, CHR, c=(.3, .7, 1, 0), faces='FTK')
    OUT[name] = m


def caja(name):
    """Caja del supermercado: cinta, lector, pantalla y golosinas. El cliente va del lado +Z."""
    m = M(); rnd = random.Random(4); box(m, -1.12, 0, -.34, 1.12, .10, .30, DARK, c=(.6, .1, .7, 0)); box(m, -1.12, .10, -.36, 1.12, .84, .34, OAK, c=(.55, 0, 1, 0), faces='FLRK'); box(m, -1.14, .84, -.38, 1.14, .88, .37, STEEL, c=(.3, .6, 1, 0)); box(m, -1.12, .30, .341, 1.12, .34, .345, sw_((206, 34, 30)), c=(.4, 0, 1, .3), faces='F'); box(m, -1.05, .88, -.26, .05, .886, .24, sw_((24, 24, 28)), c=(.75, 0, 1, 0), faces='FLRT'); [box(m, -1.05, .88, s - .012, .05, .905, s + .012, CHR, c=(.25, .8, 1, 0)) for s in (-.275, .255)]
    m.add(quad([(.10, .8815, .18), (.36, .8815, .18), (.36, .8815, -.16), (.10, .8815, -.16)], (0, 1, 0), sw_((60, 62, 68)), (.12, .3, 1, 0))); m.add(quad([(.20, .882, .10), (.26, .882, .10), (.26, .882, -.08), (.20, .882, -.08)], (0, 1, 0), sw_((206, 34, 30)), (.2, 0, 1, .9))); box(m, .10, .88, -.24, .36, 1.02, -.17, DARK, c=(.3, .2, 1, 0))
    [m.put(goods(i), (a, .887, b), r, q, k=1.) for i, a, b, r, q in (('leche_a', -.86, .04, .3, 0), ('papas_a', -.66, -.02, .2, 0), ('ramen_a', -.45, .10, 0, 0), ('cereal_a', -.30, -.06, -.2, 0), ('cola', -.10, .08, 0, 0))]; box(m, .55, .88, -.22, .61, 1.12, -.18, DARK, c=(.4, .2, 1, 0)); a = M(); box(a, -.17, -.12, -.012, .17, .12, 0, DARK, c=(.35, .1, 1, 0), faces='FLRTKB'); a.add(quad([(-.16, -.112, .001), (.16, -.112, .001), (.16, .112, .001), (-.16, .112, .001)], (0, 0, 1), 'pos', (.3, 0, 1, .9))); m.put(a, (.58, 1.22, -.19), math.pi, .15); m.put(a, (.58, 1.22, -.17), 0, -.12)
    a = M(); box(a, -.04, 0, -.07, .04, .025, .07, DARK, c=(.4, .1, 1, 0)); a.add(quad([(-.03, .0255, -.01), (.03, .0255, -.01), (.03, .0255, -.06), (-.03, .0255, -.06)], (0, 1, 0), 'pos', (.3, 0, 1, .7), uv=(0, .7, 1, 1))); m.put(a, (.80, .90, .22), 0, .5); b = M(); fila(b, ['gomitas', 'premio'], -.40, .40, 0, 0, .10, .2, rnd, .05, rows=1); m.put(b, (.62, .52, .46)); b = M(); fila(b, ['choco_a', 'choco_b', 'choco_a'], -.40, .40, 0, 0, .10, .1, rnd, .05, rows=1); m.put(b, (.62, .33, .46)); [box(m, .20, y - .012, .345, 1.04, y, .465, CHR, c=(.3, .6, 1, 0), faces='FLRTB') for y in (.33, .52)]; OUT[name] = m


def cartel(k):
    m = M(); a, b, c = CA[k]; box(m, -.80, -.36, -.018, .80, -.16, .018, 'cat_' + k, sw_(c), c=(.45, 0, 1, .55), faces='FLRTKB', B='cat_' + k); [box(m, s * .7 - .004, -.16, -.004, s * .7 + .004, 0, .004, CHR, c=(.4, .5, 1, 0), faces='FLRK') for s in (-1, 1)]; OUT['gd_cartel_' + k] = m


def panel(name, seed=1, w=1.8):
    """Tablero perforado con herramientas colgadas, y cajones de tornillos abajo."""
    m = M(); rnd = random.Random(seed); x = w / 2; q = E  # noqa
    box(m, -x, 0, -.10, x, 2.0, -.06, 'perfo', DARK, c=(.7, 0, 1, 0), faces='FLRTK'); box(m, -x, 2.0, -.12, x, 2.19, -.02, 'cat_ferreteria', sw_(CA['ferreteria'][2]), c=(.4, 0, 1, .55)); box(m, -x, 0, -.10, x, .74, .22, DARK, c=(.5, .3, 1, 0), faces='FLRT')
    for i, (n, k, nx) in enumerate((('serrucho', .85, 3), ('hacha', .8, 2), ('llave_c', .95, 3), ('martillo', 1.1, 4))): 
        X0 = (-x + .16, -.28, .20, -x + .12)[i]; Y = (1.28, 1.28, 1.42, .84)[i]
        for j in range(nx): m.put(model(n), (X0 + j * (.20, .24, .17, .15)[i], Y, -.035), 0, 0, k, luz=.03); box(m, X0 + j * (.20, .24, .17, .15)[i] - .02, Y - .03, -.06, X0 + j * (.20, .24, .17, .15)[i] + .02, Y - .008, -.055, WHT, c=(.5, 0, 1, .05), faces='F')
    for j in range(5): m.put(model('llave'), (-.22 + j * .085, .86, -.04), 0, 0, 1.12 - j * .10)
    for j in range(5): m.put(model('destor'), (.26 + j * .07, .88, -.04), 0, 0, 1.2)
    for j in range(3): m.put(model('pinza'), (.66 + j * .075, .90, -.04), 0, 0, 1.2)
    [m.put(model('metro'), (.72 + j * .09 - .02, 1.52, -.03), 0, 0, .9) for j in range(2)]
    [m.put(model('taladro'), (-x + .22 + j * .30, .745, .06), -.25, 0, 1.25) for j in range(3)]; m.put(model('caja_h'), (.18, .745, .05), .1, 0, .8); fila(m, ['tornillos', 'tornillos', 'pilas'], .42, x - .03, .745, .20, .2, .14, rnd, .04)
    for i in range(3):
        for j in range(6): X = -x + .04 + j * (w - .08) / 6; Y = .06 + i * .22; box(m, X + .006, Y, .22, X + (w - .08) / 6 - .006, Y + .20, .236, sw_(((206, 34, 30), (30, 110, 170), (240, 178, 40))[(i + j) % 3]), c=(.4, 0, 1, 0)); box(m, X + .07, Y + .13, .236, X + .21, Y + .17, .238, WHT, c=(.5, 0, 1, .05), faces='F'); box(m, X + .10, Y + .05, .236, X + .18, Y + .07, .25, CHR, c=(.3, .7, 1, 0))
    OUT[name] = m
q = E.C(300, 300, (206, 202, 192))
for i in range(30):
    for j in range(30): q.e((i + .5) / 30, (j + .5) / 30, .0055, .0055, (70, 66, 60))
IM['perfo'] = q.done()


# ------------------------------------------------ ropa
def prenda(kind, tex, tex2=None):
    """Prenda en percha vista de costado: lamina con hombros y volumen. El plano de la prenda es XY."""
    m = M(); nx, ny = 6, 6; W, H, D = {'remera': (.44, .66, .035), 'campera': (.48, .74, .06), 'vestido': (.40, 1.02, .05), 'pantalon': (.34, .98, .04)}[kind]; f = tex2 or tex
    def pt(i, j, s):
        u, v = i / nx * 2 - 1, j / ny; hw = W / 2 * {'remera': 1, 'campera': 1, 'vestido': .62 + .5 * v ** 1.3 if v > .12 else .8, 'pantalon': 1}[kind]; y = -v * H - (abs(u) ** 1.6 * .085 * (1 - v) if kind != 'pantalon' else 0); fold = .010 * math.sin(u * 9 + v * 2) * v; return np.array([u * hw, y, s * (D / 2 * (1 - abs(u) ** 3 * .8)) + fold])
    for s in (1, -1):
        u0, v0, u1, v1 = RC[f if s > 0 else tex]; V = []
        for j in range(ny):
            for i in range(nx):
                for tri in (((0, 0), (0, 1), (1, 1)), ((0, 0), (1, 1), (1, 0))):
                    for di, dj in (tri if s > 0 else tri[::-1]): ii, jj = i + di, j + dj; gx = pt(min(nx, ii + .5), jj, s) - pt(max(0, ii - .5), jj, s); gy = pt(ii, max(0, jj - .5), s) - pt(ii, min(ny, jj + .5), s); n = np.cross(gx, gy) * s; n /= np.linalg.norm(n) or 1; V.append([*pt(ii, jj, s), *n, u0 + (u1 - u0) * (ii / nx if s > 0 else 1 - ii / nx), v0 + (v1 - v0) * jj / ny, .9, 0, .86 + .14 * math.cos((ii / nx * 2 - 1) * 9 + jj / ny * 2) , 0])
        m.add(np.array(V, 'f8'))
    if kind in ('remera', 'campera'):
        for s in (1, -1): L_ = .22 if kind == 'remera' else .56; a = M(); box(a, -.055, -L_, -D * .32, .055, 0, D * .32, tex, c=(.9, 0, .82, 0), faces='FLRTKB'); q = a.arr(); an = s * .30; c, z = math.cos(an), math.sin(an); q[:, :3] = q[:, :3] @ np.array([[c, z, 0], [-z, c, 0], [0, 0, 1]]) + (s * (W / 2 - .02), -.075, 0); m.add(q)
    a = M(); box(a, -.19, -.012, -.004, .19, 0, .004, sw_((90, 60, 40)), c=(.5, 0, 1, 0), faces='FLRTK'); box(a, -.004, 0, -.004, .004, .07, .004, CHR, c=(.3, .8, 1, 0), faces='FLRTK'); m.put(a, (0, .004, 0)); return m
def perchero(name, items, seed=1, w=1.5):
    m = M(); rnd = random.Random(seed); x = w / 2; Y = 1.52; [box(m, s * x - .014, 0, -.014, s * x + .014, Y, .014, DARK, c=(.35, .7, 1, 0), faces='FLRTK') for s in (-1, 1)]; [box(m, s * x - .02, 0, -.24, s * x + .02, .03, .24, DARK, c=(.35, .7, 1, 0)) for s in (-1, 1)]; box(m, -x, Y - .014, -.012, x, Y + .012, .012, DARK, c=(.35, .7, 1, 0), faces='FLRTKB'); n = 15
    for i in range(n): k, t, t2 = items[i * len(items) // n]; m.put(prenda(k, t, t2), (-x + .10 + i * (w - .20) / (n - 1), Y - .075, 0), math.pi / 2 + rnd.uniform(-.10, .10), ao=.9)
    OUT[name] = m
def pared_ropa(name, tops, seed=1, w=1.8):
    m = M(); rnd = random.Random(seed); x = w / 2; box(m, -x, 0, -.10, x, 2.3, -.05, WAL, c=(.6, 0, .9, 0), faces='FLRTK')
    for i in range(3): X = -x + .32 + i * .58; k, t, t2 = tops[i]; m.put(prenda(k, t, t2), (X, 2.05, .02)); box(m, X - .02, 2.09, -.05, X + .02, 2.11, .06, CHR, c=(.3, .8, 1, 0))
    [box(m, -x + .03, y - .03, -.05, x - .03, y, .32, OAK, c=(.5, 0, 1, 0), faces='FLRTB') for y in (.38, .84)]; box(m, -x + .03, .80, -.02, x - .03, .81, .30, sw_((255, 240, 214)), c=(.5, 0, 1, 1.0), faces='B')
    for r, y in enumerate((.38, .84)):
        for i in range(5): doblada(m, -x + .22 + i * .345, y, .13, [FAB[(i * 3 + r * 5 + j + seed) % len(FAB)][0] for j in range(4)], rnd)
    for i in range(4): zapatilla(m, -x + .28 + i * .42, .0, .14, i + seed)
    OUT[name] = m
def doblada(m, x, y, z, tex, rnd):
    for j, t in enumerate(tex):
        a = M(); h = .042; box(a, -.13, 0, -.15, .13, h * .55, .15, t, c=(.9, 0, .9, 0), faces='FLRK'); u0, v0, u1, v1 = RC[t]; a.add(quad([(-.13, h * .55, .15), (.13, h * .55, .15), (.12, h, .12), (-.12, h, .12)], (0, .6, .8), t, (.9, 0, 1, 0))); a.add(quad([(-.12, h, .12), (.12, h, .12), (.12, h, -.14), (-.12, h, -.14)], (0, 1, 0), t, (.9, 0, .95, 0))); [a.add(quad([(s * .13, h * .55, s * .15), (s * .13, h * .55, -s * .15), (s * .12, h, -s * .14), (s * .12, h, s * .12)], (s * .8, .6, 0), t, (.9, 0, .8, 0))) for s in (1, -1)]; m.put(a, (x + rnd.uniform(-.006, .006), y + j * h, z), rnd.uniform(-.05, .05))
def zapatilla(m, x, y, z, i):
    """Par de zapatillas: suela y capellada por secciones."""
    col = [(240, 240, 238), (40, 42, 48), (206, 34, 30), (30, 110, 170), (244, 206, 90)][i % 5]; for_ = sw_(col); so = WHT if i % 5 != 0 else sw_((206, 34, 30)); S = [(-.13, .030, .075), (-.10, .036, .095), (-.05, .034, .088), (0, .036, .072), (.05, .043, .055), (.10, .042, .045), (.135, .024, .034)]
    for q in (-.055, .055):
        a = M(); V = []
        for (z0, w0, h0), (z1, w1, h1) in zip(S, S[1:]):
            P = lambda w, h, zz: [(-w, .022, zz), (-w * .96, h * .62, zz), (-w * .5, h, zz), (w * .5, h, zz), (w * .96, h * .62, zz), (w, .022, zz)]; A, B = P(w0, h0, z0), P(w1, h1, z1)
            for k in range(5): n = np.cross(np.subtract(B[k], A[k]), np.subtract(A[k + 1], A[k])); n = n / np.linalg.norm(n); n = n if n[1] > -.2 else -n; a.add(quad([A[k], B[k], B[k + 1], A[k + 1]] if n[1] > 0 or True else [], tuple(n), for_, (.6, 0, .9, 0)))
            [a.add(quad([(s * w0 * 1.06, 0, z0), (s * w1 * 1.06, 0, z1), (s * w1 * 1.04, .024, z1), (s * w0 * 1.04, .024, z0)][::1 if s < 0 else -1] if s < 0 else [(s * w1 * 1.06, 0, z1), (s * w0 * 1.06, 0, z0), (s * w0 * 1.04, .024, z0), (s * w1 * 1.04, .024, z1)], (s, 0, 0), so, (.7, 0, .9, 0))) for s in (-1, 1)]
        z0, w0, h0 = S[-1]; a.add(quad([(-w0, 0, z0), (w0, 0, z0), (w0 * .5, h0, z0), (-w0 * .5, h0, z0)], (0, .3, .95), so, (.7, 0, .95, 0))); z0, w0, h0 = S[0]; a.add(quad([(w0, 0, z0), (-w0, 0, z0), (-w0 * .5, h0, z0), (w0 * .5, h0, z0)], (0, 0, -1), for_, (.7, 0, .9, 0))); m.put(a, (x + q, y, z), .06 if q > 0 else -.06)
def mesa_ropa(name, seed=1, w=1.5):
    m = M(); rnd = random.Random(seed); x = w / 2; box(m, -x, .74, -.42, x, .79, .42, OAK, c=(.5, 0, 1, 0), faces='FLRTKB'); [box(m, sx * (x - .06) - .025, 0, sz * .36 - .025, sx * (x - .06) + .025, .74, sz * .36 + .025, DARK, c=(.4, .5, 1, 0), faces='FLRK') for sx in (-1, 1) for sz in (-1, 1)]; box(m, -x + .05, .26, -.36, x - .05, .29, .36, OAK, c=(.5, 0, .8, 0), faces='FLRTK')
    for i in range(5):
        for j in range(2): doblada(m, -x + .16 + i * .295, .79, .20 - j * .40, [FAB[(i * 5 + j * 3 + k // 2 + seed) % len(FAB)][0] for k in range(5 - (i + j) % 3)], rnd)
    [zapatilla(m, -x + .22 + i * .35, .29, .10, i + seed) for i in range(4)]; OUT[name] = m
def zapatos(name, seed=1, w=1.8):
    m = M(); x = w / 2; box(m, -x, 0, -.10, x, 2.2, -.05, DARK, c=(.5, .1, .9, 0), faces='FLRTK')
    for r in range(6): y = .22 + r * .32; box(m, -x + .03, y - .018, -.05, x - .03, y, .24, OAK if r else DARK, c=(.4, 0, 1, 0), faces='FLRTB'); box(m, -x + .03, y - .022, .20, x - .03, y - .018, .235, LUZ, c=(.5, 0, 1, 1.2), faces='BF'); [zapatilla(m, -x + .18 + i * .29, y, .09, r * 3 + i + seed) for i in range(6)]
    OUT[name] = m


def mesa_tech(name, w=1.8):
    """Mesa de exhibicion con telefonos, tabletas y notebooks encendidos."""
    m = M(); x = w / 2; box(m, -x, .84, -.42, x, .90, .42, PINO, c=(.4, 0, 1, 0), faces='FLRTKB'); [box(m, sx * (x - .10) - .05, 0, sz * .30 - .05, sx * (x - .10) + .05, .84, sz * .30 + .05, PINO, c=(.5, 0, .85, 0), faces='FLRK') for sx in (-1, 1) for sz in (-1, 1)]
    def disp(X, Z, a, b, img, uv, st): q = M(); box(q, -a / 2, 0, -.004, a / 2, b, .004, DARK, c=(.2, .3, 1, 0), faces='FLRTKB'); q.add(quad([(-a / 2 + .004, .004, .0045), (a / 2 - .004, .004, .0045), (a / 2 - .004, b - .004, .0045), (-a / 2 + .004, b - .004, .0045)], (0, 0, 1), img, (.15, 0, 1, .95), uv=uv)); m.put(q, (X, .905, Z), 0, -.45); box(m, X - .02, .90, Z - .08, X + .02, .94, Z - .03, CHR, c=(.3, .7, 1, 0))
    for i in range(6): disp(-x + .20 + i * .28, .24, .075, .155, 'pant%d' % (i % 4), None, 0)
    for i in range(3): disp(-x + .30 + i * .60, -.04, .25, .18, 'pant%d' % ((i + 1) % 4), None, 0)
    for i in range(3):
        X = -x + .32 + i * .58; box(m, X - .16, .90, -.36, X + .16, .912, -.14, STEEL, c=(.3, .7, 1, 0)); q = M(); box(q, -.16, 0, -.004, .16, .21, .004, STEEL, c=(.3, .7, 1, 0), faces='FLRTK'); q.add(quad([(-.152, .008, .0045), (.152, .008, .0045), (.152, .202, .0045), (-.152, .202, .0045)], (0, 0, 1), 'pant%d' % (i % 4), (.15, 0, 1, .95))); m.put(q, (X, .912, -.36), 0, -.25); m.add(quad([(X - .14, .9125, -.16), (X + .14, .9125, -.16), (X + .14, .9125, -.32), (X - .14, .9125, -.32)], (0, 1, 0), DARK, (.5, .1, 1, 0)))
    OUT[name] = m
art = Image.open(R + '/assets/textures/art_jp.webp').convert('RGB')
for i in range(4):
    q = E.C(128, 128, ((20, 26, 60), (200, 40, 60), (20, 90, 110), (250, 170, 60))[i]); q.rays(E.mix(q.im.getpixel((5, 5)), WH, .25), .5, .6, 18, .5); x, y, w, h = ((0, 0, 256, 384), (1024, 1472, 1024, 512), (768, 0, 256, 384), (1536, 0, 256, 384))[i]; z = art.crop((x, y, x + w, y + h)); k = q.w * (.7 if i != 1 else 1) / w; z = z.resize((int(w * k), int(h * k))); q.im.paste(z, ((q.w - z.width) // 2, int(q.h * .22))); q.d = ImageDraw.Draw(q.im); q.t(.5, .11, ('赤い夜', '20:47', 'ゲーム', '写真')[i], 'jp', .14, WH, .8); IM['pant%d' % i] = q.done()


# ------------------------------------------------ murales y cartas luminosas con las fotos
MU = dict(verdura=('旬の恵み', 'De la huerta a tu mesa', (236, 244, 220), (70, 120, 40), (('manzana', .60, .56, .24), ('palta', .76, .62, .24), ('granada', .90, .46, .20), ('limon', .68, .80, .20), ('kiwi', .84, .84, .20), ('banana', .50, .80, .22))),
          pan=('焼きたて', 'Pan recién horneado', (250, 232, 204), (120, 66, 24), (('croissant', .64, .52, .40), ('torta_choco', .88, .66, .26), ('croissant', .52, .80, .24))), ramen=('本日の一杯', 'Ramen de la casa', (40, 14, 12), (255, 206, 120), (('ramen', .72, .54, .52), ('huevos', .50, .80, .18))),
          sushi=('海の幸', 'Fresco del mar', (14, 34, 60), (240, 246, 255), (('sushi', .72, .52, .52), ('salmon', .50, .78, .26))), cafe=('珈琲時間', 'La hora del café', (60, 38, 26), (250, 226, 190), (('cafe', .70, .52, .44), ('torta_zanahoria', .90, .70, .24), ('croissant', .52, .80, .22))),
          carne=('産地直送', 'Carnes y pescados del día', (250, 236, 232), (150, 26, 32), (('carne', .66, .50, .40), ('salmon', .86, .70, .32))), hambur=('がぶり！', 'Hamburguesas a la parrilla', (206, 34, 24), (255, 226, 90), (('hamburguesa', .72, .50, .50), ('papas', .52, .76, .24), ('cola', .92, .56, .24))),
          matcha=('抹茶日和', 'Matcha y dulces', (226, 238, 206), (52, 90, 40), (('matcha', .68, .52, .40), ('helado', .88, .56, .24), ('galletitas', .52, .80, .24))), belleza=('きれいを毎日', 'Cuidate todos los días', (252, 226, 236), (190, 60, 110), (('frutilla', .86, .70, .20), ('matcha', .60, .74, .22), ('leche', .74, .50, .30))))
for k, (jp, es, a, b, ph) in MU.items():
    q = E.C(640, 224, a); q.grad(a, E.mix(a, WH if E.lum(a) > .4 else BK, .5), 1, .3, 1.2); [q.ph(n, x_, y_, w_, w_ * 2.4, .4) for n, x_, y_, w_ in ph]; q.t(.045, .36, jp, 'jps', .30, b, .42, anchor='lm'); q.r(.05, .57, .16, .59, b); q.t(.05, .70, es, 'si', .105, b, .40, anchor='lm'); IM['mu_' + k] = q.done()
CARTA = dict(ramen=('らーめん', (30, 12, 10), (255, 190, 90), (('ramen', 'Tonkotsu', 890), ('ramen', 'Shoyu', 820), ('fideos', 'Tsukemen', 860), ('onigiri', 'Onigiri', 180), ('huevos', 'Ajitama', 120), ('cerveza', 'Cerveza', 450))),
             hambur=('バーガー', (170, 24, 18), (255, 226, 90), (('hamburguesa', 'Turbo Burger', 690), ('papas', 'Papas', 290), ('cola', 'Cola', 220), ('helado', 'Helado', 260), ('pizza', 'Pizza', 780), ('jugo', 'Jugo', 250))),
             cafe=('カフェ', (52, 34, 24), (250, 220, 180), (('cafe', 'Espresso', 320), ('matcha', 'Matcha latte', 420), ('croissant', 'Medialuna', 210), ('torta_choco', 'Torta frutilla', 480), ('torta_zanahoria', 'Torta zanahoria', 460), ('te_verde', 'Té verde', 280))),
             resto=('お品書き', (20, 22, 30), (236, 214, 160), (('carne', 'Bife a la brasa', 1890), ('salmon', 'Salmón', 1650), ('sushi', 'Sushi', 1480), ('pizza', 'Pizza', 1180), ('queso', 'Quesos', 890), ('ramen', 'Ramen', 980))))
for k, (jp, a, b, it) in CARTA.items():
    q = E.C(660, 200, a); q.t(.5, .10, jp, 'jp', .13, b, .5)
    for i, (n, t, pr) in enumerate(it): X = (i + .5) / 6; q.r(X - .078, .20, X + .078, .95, E.mix(a, WH, .10), .02); q.ph(n, X, .46, .135, .42, .4); q.t(X, .75, t, 'es', .070, WH, .145); q.t(X, .87, '¥%d' % pr, 'bl', .095, b, .13)
    IM['ca_' + k] = q.done()
AT = pack()
def carrito(name, n=1, lleno=True):
    m = M(); c = (.25, .9, 1, 0); red = sw_((206, 34, 30))
    for k in range(n):
        a = M(); Y0, Y1 = .42, .92; Z0, Z1 = -.40, .42; bar = lambda p, q, r=.0035, t=CHR: rod(a, p, q, r, t, c)
        P = lambda u, v, y: (u * (.20 + .08 * (y - Y0) / (Y1 - Y0)), y, (Z0 + .04 * 0) * (1 - v) + (Z1 - .10 * (1 - (y - Y0) / (Y1 - Y0))) * v)
        for y in (Y0, .54, .66, .78, Y1): r_ = .007 if y == Y1 else .0035; bar(P(-1, 0, y), P(-1, 1, y), r_); bar(P(1, 0, y), P(1, 1, y), r_); bar(P(-1, 1, y), P(1, 1, y), r_); bar(P(-1, 0, y), P(1, 0, y), r_)
        for i in range(10): v = i / 9; bar(P(-1, v, Y0), P(-1, v, Y1)); bar(P(1, v, Y0), P(1, v, Y1)); bar(P(-1, v, Y0), P(1, v, Y0))
        for i in range(6): u = i / 5 * 2 - 1; bar(P(u, 1, Y0), P(u, 1, Y1)); bar(P(u, 0, Y0), P(u, 0, Y1)); bar(P(u, 0, Y0), P(u, 1, Y0))
        for s in (-1, 1): bar((s * .22, .13, .40), (s * .24, .13, -.46), .012); bar((s * .24, .13, -.46), (s * .25, .98, -.50), .012); bar((s * .21, .42, .20), (s * .22, .13, .34), .010); [disco(a, (s * .225, .055, z_), .055) for z_ in (.38, -.42)]
        rod(a, (-.27, .99, -.51), (.27, .99, -.51), .017, red, (.35, 0, 1, 0)); box(a, -.10, .945, -.50, .10, .985, -.485, red, c=(.35, 0, 1, 0)); m.put(a, (0, 0, -k * .26))
    if lleno: rn = random.Random(3); [m.put(goods(i), (x, .43, z), r, q) for i, x, z, r, q in (('cereal_a', -.10, .20, .4, 0), ('leche_a', .08, .22, -.3, 0), ('papas_a', .02, .02, .8, 0), ('arroz_a', -.06, -.18, .1, 0), ('cola', .12, -.08, 0, 0), ('papel', .06, -.26, .2, 0))]
    OUT[name] = m
def rod(m, p, q, r, t, c):
    p, q = np.array(p, 'f8'), np.array(q, 'f8'); f = q - p; L_ = np.linalg.norm(f); f /= L_; u = np.cross(f, (0, 1, 0)) if abs(f[1]) < .9 else np.cross(f, (1, 0, 0)); u /= np.linalg.norm(u); v = np.cross(u, f)
    for a, b in ((u, v), (v, -u), (-u, -v), (-v, u)): m.add(quad([p + a * r, p + b * r, q + b * r, q + a * r], tuple((a + b) / 1.41421), t, c))
def disco(m, at, r):
    a = M(); lathe(a, [(r, -.012, .5), (r, .012, .5)], 10, DARK, (.6, 0, 1, 0), top=GREY); g = a.arr(); m.add(np.column_stack([g[:, 1] * (1 if at[0] > 0 else -1) + at[0], g[:, 0] + at[1], g[:, 2] + at[2], g[:, 4] * (1 if at[0] > 0 else -1), g[:, 3], g[:, 5:]]))
def canastos(name):
    m = M(); red = sw_((206, 34, 30))
    for k in range(7):
        y = .04 + k * .052; w0, d0 = .21, .15; f = .86; h = .055 if k < 6 else .20; c = (.42, 0, 1, 0)
        for P, n in (([(-w0 * f, y, d0 * f), (w0 * f, y, d0 * f), (w0, y + h, d0), (-w0, y + h, d0)], (0, 0, 1)), ([(w0 * f, y, -d0 * f), (-w0 * f, y, -d0 * f), (-w0, y + h, -d0), (w0, y + h, -d0)], (0, 0, -1)), ([(w0 * f, y, d0 * f), (w0 * f, y, -d0 * f), (w0, y + h, -d0), (w0, y + h, d0)], (1, 0, 0)), ([(-w0 * f, y, -d0 * f), (-w0 * f, y, d0 * f), (-w0, y + h, d0), (-w0, y + h, -d0)], (-1, 0, 0))): m.add(quad(P, n, red, [(.42, 0, .55, 0)] * 2 + [(.42, 0, 1, 0)] * 2)); (m.add(quad([P[1], P[0], P[3], P[2]], tuple(-np.array(n)), red, (.5, 0, .6, 0))) if k == 6 else None)
        [box(m, *q, red, c=c) for q in ((-w0 - .012, y + h - .012, d0, w0 + .012, y + h, d0 + .012), (-w0 - .012, y + h - .012, -d0 - .012, w0 + .012, y + h, -d0), (w0, y + h - .012, -d0, w0 + .012, y + h, d0), (-w0 - .012, y + h - .012, -d0, -w0, y + h, d0))]
    m.add(quad([(-.18, y + .002, .13), (.18, y + .002, .13), (.18, y + .002, -.13), (-.18, y + .002, -.13)], (0, 1, 0), red, (.5, 0, .5, 0))); [rod(m, (s * .20, y + .20, 0), (s * .15, y + .29, .06), .006, DARK, (.4, .3, 1, 0)) for s in (-1, 1)]; rod(m, (-.15, y + .29, .06), (.15, y + .29, .06), .008, DARK, (.4, .3, 1, 0)); box(m, -.23, 0, -.17, .23, .035, .17, DARK, c=(.5, .3, 1, 0)); OUT[name] = m
def mostrador(name, mad, col, w=2.4):
    """Mostrador de atencion: frente de madera, tapa clara, caja registradora y chucherias. El cliente va del lado +Z."""
    m = M(); rnd = random.Random(9); x = w / 2; box(m, -x + .03, 0, -.30, x - .03, .09, .29, DARK, c=(.6, .1, .7, 0)); box(m, -x, .09, -.33, x, .94, .32, mad, c=(.5, 0, 1, 0), faces='FLRK'); box(m, -x - .03, .94, -.36, x + .03, .985, .37, WHT, c=(.22, .05, 1, 0)); [box(m, -x + i * w / 8 - .004, .13, .32, -x + i * w / 8 + .004, .90, .323, DARK, c=(.7, 0, .7, 0), faces='F') for i in range(1, 8)]; box(m, -x, .74, .321, x, .80, .326, sw_(col), c=(.4, 0, 1, .25), faces='FT')
    a = M(); box(a, -.17, -.12, -.012, .17, .12, 0, DARK, c=(.35, .1, 1, 0), faces='FLRTKB'); a.add(quad([(-.16, -.112, .001), (.16, -.112, .001), (.16, .112, .001), (-.16, .112, .001)], (0, 0, 1), 'pos', (.3, 0, 1, .9))); m.put(a, (.55, 1.20, -.10), math.pi, .15); m.put(a, (.55, 1.20, -.08), 0, -.12); box(m, .52, .985, -.12, .58, 1.10, -.07, DARK, c=(.4, .2, 1, 0)); box(m, .36, .985, -.24, .74, 1.0, .02, DARK, c=(.4, .2, 1, 0))
    a = M(); box(a, -.04, 0, -.07, .04, .025, .07, DARK, c=(.4, .1, 1, 0)); a.add(quad([(-.03, .0255, -.01), (.03, .0255, -.01), (.03, .0255, -.06), (-.03, .0255, -.06)], (0, 1, 0), 'pos', (.3, 0, 1, .7), uv=(0, .7, 1, 1))); m.put(a, (.86, .99, .18), 0, .5)
    for i, (id_, X) in enumerate((('choco_a', -.80), ('pilas', -.42), ('curitas', -.06))): g, q = goods(id_), L[id_]['s']; box(m, X - .15, .985, .02, X + .15, 1.03, .22, sw_(col), c=(.5, 0, 1, .05)); [m.put(g, (X - .15 + (j + .5) * .30 / max(1, int(.29 / q[0])), 1.03, .19 - r * (q[2] + .012)), 0, -.1) for j in range(max(1, int(.29 / q[0]))) for r in range(3)]
    OUT[name] = m
mostrador('gd_mostrador', OAK, (206, 34, 30)); mostrador('gd_mostrador_b', WAL, (240, 178, 40)); mostrador('gd_mostrador_c', PINO, (30, 110, 170))
def teles(name, seed=0):
    """Pared de televisores encendidos con las fotos del juego."""
    m = M(); box(m, -1.95, .0, -.06, 1.95, 2.55, -.02, DARK, c=(.6, .1, 1, 0), faces='FLRTK'); box(m, -1.95, .42, -.02, 1.95, .46, .34, PINO, c=(.5, 0, 1, 0), faces='FLRTB'); im = ['mu_verdura', 'mu_sushi', 'mu_ramen', 'mu_hambur', 'mu_cafe', 'mu_pan']; pos = [(-1.26, 1.93, 1.20), (0, 1.93, 1.20), (1.26, 1.93, 1.20), (-.93, 1.08, 1.70), (.93, 1.08, 1.70)]
    for i, (X, Y, W) in enumerate(pos): H = W * .5625; box(m, X - W / 2 - .012, Y - H / 2 - .012, -.02, X + W / 2 + .012, Y + H / 2 + .012, .03, DARK, c=(.2, .3, 1, 0), faces='FLRTB'); m.add(quad([(X - W / 2, Y - H / 2, .031), (X + W / 2, Y - H / 2, .031), (X + W / 2, Y + H / 2, .031), (X - W / 2, Y + H / 2, .031)], (0, 0, 1), im[(i + seed) % 6], (.12, 0, 1, .95), uv=(.38, .02, 1, .98)))
    rn = random.Random(2); fila(m, ['e_parlante', 'e_consola', 'e_radio', 'e_gamepad', 'e_laptop'], -1.9, 1.9, .461, .33, .34, .4, rn, .06, rows=1); fila(m, ['e_laptop', 'e_consola', 'e_parlante'], -1.9, 1.9, .001, .30, .34, .4, rn, .04, rows=1); box(m, -1.95, 2.55, -.10, 1.95, 2.74, 0, 'cat_electro', sw_(CA['electro'][2]), c=(.4, 0, 1, .55)); OUT[name] = m
teles('gd_teles')
carrito('gd_carrito'); carrito('gd_carritos', 4, False); canastos('gd_canastos')
def mural(n, w, h, img, luz):
    m = M(); x, y = w / 2, h / 2; box(m, -x, -y, 0, x, y, .035, DARK, c=(.4, .2, 1, 0), faces='FLRTB'); m.add(quad([(-x + .02, -y + .02, .0355), (x - .02, -y + .02, .0355), (x - .02, y - .02, .0355), (-x + .02, y - .02, .0355)], (0, 0, 1), img, (.35, 0, 1, luz))); OUT[n] = m
for k in MU: mural('gd_mural_' + k, 3.2, 1.12, 'mu_' + k, .45)
for k in CARTA: mural('gd_carta_' + k, 3.3, 1.0, 'ca_' + k, .75)
gondola('gd_desayuno', 'desayuno', [['deterg', 'arroz_a'][1:] + ['harina', 'granola'], ['cereal_a', 'cereal_b', 'granola'], ['cafe_a', 'cafe_b', 'miel', 'mermelada'], ['te_a', 'te_b', 'galle_a', 'galle_b'], ['cafe_lata', 'choco_a', 'cafe_b', 'frutos']], 1)
gondola('gd_almacen', 'almacen', [['arroz_a', 'arroz_b', 'harina'], ['pasta_a', 'pasta_b', 'soja', 'aceite'], ['tomate', 'choclo', 'arvejas'], ['atun', 'curry', 'mermelada', 'miel'], ['oliva', 'soja', 'tomate', 'cafe_b']], 2)
gondola('gd_ramen', 'ramen', [['ramen_d', 'ramen_d', 'pasta_b'], ['ramen_a', 'ramen_b', 'ramen_c'], ['ramen_c', 'ramen_a', 'ramen_b'], ['ramen_b', 'ramen_c', 'ramen_a'], ['ramen_d', 'curry', 'atun']], 3)
gondola('gd_snacks', 'snacks', [['papas_a', 'papas_b', 'papas_c', 'papas_d'], ['papas_d', 'papas_a', 'papas_b'], ['gomitas', 'galle_b', 'frutos', 'premio'][:3] + ['gomitas'], ['galle_a', 'choco_b', 'choco_a', 'torta_c'], ['choco_a', 'choco_b', 'gomitas', 'frutos']], 4)
gondola('gd_bebidas', 'bebidas', [['agua', 'cola', 'isoto'], ['te_bot', 'te_neg', 'jugo_a', 'cola'], ['lata_cola', 'soda_uva', 'energia'], ['cerveza_a', 'cerveza_b', 'cafe_lata'], ['jugo_a', 'te_bot', 'agua']], 5)
gondola('gd_limpieza', 'limpieza', [['papel', 'deterg'], ['lavandina', 'lavand', 'suaviz'], ['lavavaj', 'lavand', 'deterg'], ['suaviz', 'lavavaj', 'alcohol'], ['panuelos', 'jabon', 'barbijo']], 6)
gondola('gd_perfumeria', 'perfumeria', [['shampoo', 'acondic', 'suaviz'], ['acondic', 'shampoo', 'alcohol'], ['crema', 'serum', 'jabon', 'dental'], ['perfume', 'labial', 'paleta', 'crema'], ['serum', 'perfume', 'labial', 'paleta']], 7, luz=.14)
gondola('gd_farmacia', 'farmacia', [['barbijo', 'alcohol', 'panuelos'], ['alcohol', 'vitam', 'omega'], ['remedio_a', 'remedio_b', 'remedio_c'], ['curitas', 'dental', 'remedio_b', 'remedio_a'], ['vitam', 'omega', 'crema', 'remedio_c']], 8, luz=.14)
gondola('gd_mascotas', 'mascotas', [['perro_a', 'piedritas'], ['perro_b', 'gato_a', 'perro_b'], ['gato_lata', 'premio', 'gato_lata'], ['premio', 'gato_lata', 'premio']], 9)
gondola('gd_vinos', 'vinos', [['vino_a', 'sake', 'vino_b'], ['sake', 'whisky', 'vino_a'], ['vino_b', 'vino_a', 'oliva'], ['whisky', 'vino_b', 'sake']], 10, mad=WAL)
gondola('gd_pinturas', 'pinturas', [['pintura_a', 'pintura_b'], ['pintura_b', 'pintura_a'], ['aerosol', 'pintura_a'], ['foco', 'tornillos', 'aerosol'], ['pilas', 'foco', 'tornillos']], 11)
gondola('gd_auto', 'auto', [['aceite_m', 'refrig'], ['refrig', 'aceite_m'], ['aerosol', 'bujias', 'pilas'], ['aceite_m', 'aerosol'], ['foco', 'bujias', 'pilas']], 12)
gondola('gd_electro', 'electro', [['e_consola', 'e_laptop'], ['e_parlante', 'e_consola'], ['e_camara', 'e_filma', 'e_radio'], ['e_gamepad', 'e_reloj', 'pilas'], ], 13, luz=.12)
gondola('gd_revistas', 'revistas', [['rev_0', 'rev_1', 'rev_2'], ['rev_3', 'rev_4', 'rev_5'], ['rev_5', 'rev_0', 'rev_3'], ['fig_0', 'fig_1', 'fig_2', 'fig_3'], ['fig_2', 'fig_3', 'fig_1']], 14)
gondola('gd_impulso', 'snacks', [['papas_a'], ['gomitas'], ['choco_a', 'choco_b'], ['gomitas'], ['choco_b', 'pilas']], 15, w=.72, H=1.22, luz=.08)
heladera('gd_heladera', 'bebidas', [['agua', 'cola', 'te_bot', 'isoto'], ['jugo_a', 'te_neg', 'cola', 'te_bot'], ['lata_cola', 'soda_uva', 'energia', 'cerveza_a'], ['cerveza_b', 'cerveza_a', 'cafe_lata', 'lata_cola'], ['isoto', 'agua', 'jugo_a', 'te_neg']], 1)
heladera('gd_heladera_l', 'lacteos', [['leche_a', 'leche_b', 'leche_c', 'jugo_car'], ['leche_c', 'jugo_car', 'leche_a'], ['yogur_a', 'yogur_b', 'yogur_a'], ['queso', 'manteca', 'yogur_b'], ['huevos', 'queso', 'helado_b']], 2)
exhibidor('gd_frio', 'frescos', [['bento', 'sushi', 'bento'], ['sushi', 'onigiri', 'onigiri_b'], ['onigiri', 'onigiri_b', 'onigiri'], ['yogur_a', 'yogur_b', 'torta_c']], 1)
exhibidor('gd_carnes', 'carnes', [['carne', 'salmon', 'carne'], ['salmon', 'carne', 'sushi'], ['carne', 'salmon', 'carne'], ['queso', 'huevos', 'manteca']], 2)
verduleria('gd_verdura', [['manzana', 'limon', 'palta'], ['kiwi', 'granada', 'lima'], ['cebolla', 'batata', 'lichi']], 1); verduleria('gd_verdura_b', [['banana', 'batata', 'manzana'], ['palta', 'cebolla', 'limon'], ['lichi', 'kiwi', 'granada']], 2)
panaderia('gd_pan'); freezer('gd_freezer'); caja('gd_caja'); panel('gd_herramientas'); mesa_tech('gd_mesa_tel')
for k in CA: cartel(k)
A1 = [('remera', 't_blanco', 'rem0'), ('remera', 't_negro', 'rem1'), ('remera', 't_lino2', 'rem2'), ('remera', 't_mostaza', 'rem3'), ('campera', 't_jean', None), ('campera', 't_cueroneg', None), ('pantalon', 't_jeanneg', None), ('pantalon', 't_jean', None)]; A2 = [('vestido', 't_flor', None), ('vestido', 't_flor2', None), ('vestido', 't_rosa', None), ('campera', 't_lana', None), ('campera', 't_lana2', None), ('remera', 't_blanco', 'rem2'), ('vestido', 't_mostaza', None), ('vestido', 't_rombo', None)]
perchero('gd_perchero', A1, 1); perchero('gd_perchero_b', A2, 2); pared_ropa('gd_pared_ropa', [A1[0], A1[4], A1[1]], 1); pared_ropa('gd_pared_ropa_b', [A2[0], A2[3], A2[2]], 4); mesa_ropa('gd_mesa_ropa', 1); mesa_ropa('gd_mesa_ropa_b', 6); zapatos('gd_zapatos')


# ------------------------------------------------ salida
idx, blob, at = {}, [], 0; q_ = lambda x, s: (np.round(x * s) / s).astype('<f4'); tot = 0
for n, m in OUT.items():
    parts, info, lo, hi = [], [], np.full(3, 1e9), np.full(3, -1e9)
    for role in sorted(m.p):
        a = m.arr(role); key = np.round(np.column_stack([a[:, :3] * 8192, a[:, 3:6] * 256, a[:, 6:8] * 16384, a[:, 8:12] * 256])).astype('i8'); _, f, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); t = inv.reshape(-1, 3); t = t[(t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 0] != t[:, 2])]; v = a[f]
        v[:, 3:6] /= np.maximum(np.linalg.norm(v[:, 3:6], axis=1), 1e-9)[:, None]; g = np.cross(v[t[:, 1], :3] - v[t[:, 0], :3], v[t[:, 2], :3] - v[t[:, 0], :3]); s = (g * v[t[:, 0], 3:6]).sum(1) < 0; t[s] = t[s][:, [0, 2, 1]]      # el frente siempre del lado de la normal
        ix = t[:, [0, 2, 1]].astype('<i4'); parts += [q_(v[:, :3], 8192.).tobytes(), q_(v[:, 3:6], 512.).tobytes(), q_(v[:, 8:12], 1024.).tobytes(), q_(v[:, 6:8], 16384.).tobytes(), ix.tobytes()]; info.append([role, len(v), ix.size]); lo, hi = np.minimum(lo, v[:, :3].min(0)), np.maximum(hi, v[:, :3].max(0)); tot += len(v)
    d = b''.join(parts); z = zlib.compress(d, 9); idx[n] = [at, len(z), len(d), info, [round(float(x), 5) for x in (*lo, *(hi - lo))]]; blob.append(z); at += len(z)
h = json.dumps(idx, separators=(',', ':')).encode(); open(R + '/assets/models/furniture_tiendas.bin', 'wb').write(struct.pack('<I', len(h)) + h + b''.join(blob)); AT.save(R + '/assets/textures/productos.webp', quality=90, method=5)
print('BIN', len(idx), 'muebles', at // 1024, 'KB', tot, 'vertices; atlas', os.path.getsize(R + '/assets/textures/productos.webp') // 1024, 'KB'); print({k: (sum(i[2] for i in e[3] if i[0] != 'goods2') // 3, sum(i[2] for i in e[3]) // 3) for k, e in idx.items() if k[:7] not in ('gd_cart', 'gd_mura')})
