"""Tanda japonesa: casa tradicional, cuarto de animé y decoracion. Frente = +Z, origen en el piso (o en la pared para lo colgado).
Los dibujos salen de assets/textures/art_jp.webp (tools/gen_art_jp.py). Salida: assets/models/furniture_japan.bin
Uso: python3 tools/models/furniture_japan.py   (necesita bpy)"""
import json, math, os, random, subprocess, sys, tempfile
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(os.path.dirname(HERE)); sys.path[:0] = [HERE, os.path.dirname(HERE)]
from kit import *
import kit
from gen_art_jp import RECT
TAU = math.tau; D, WHT, OAK, WAL, STL, RED, GLD, CRM, HIN, TAT = '#1c1e23', '#efece6', '#b98a58', '#5b3a24', '#b9bdc3', '#b3201c', '#c9a24a', '#e8dfcf', '#c9a070', '#a9a468'
PINK, CY, LAC = '#ff5fa2', '#3fd6ff', '#3a1210'
DO, LI, CO, BA, ES, IL, DE, OC, EX = 'Dormitorio', 'Living', 'Cocina y comedor', 'Baño', 'Estudio', 'Iluminación', 'Decoración', 'Ocio', 'Exterior'
INFO = {}


def new(id, cat, name, price, comfort=0):
    INFO[id] = [cat, name, price, comfort]; return M(id)


def jp(m, k, w, h, x=0, y=0, z=0, r=(0, 0, 0), lit=False, crop=None, col='#ffffff', bow=0):
    """Recorte `k` del atlas, centrado en (x, y, z) y mirando a +Z. crop = (u0, u1, v0, v1) dentro del recorte; bow curva el paño."""
    X, Y, W, H = RECT[k]; u0, u1, v0, v1 = crop or (0, 1, 0, 1); e = 1.5; U = lambda u: (X + e + u * (W - 2 * e)) / 2048; V = lambda v: 1 - (Y + H - e - v * (H - 2 * e)) / 2048
    n = 8 if bow else 1; vs, fs, uv = [], [], []
    for i in range(n + 1): t = i / n; zz = bow * math.sin(t * math.pi * 3) if bow else 0; vs += [((t - .5) * w, -h / 2, zz), ((t - .5) * w, h / 2, zz)]
    for i in range(n): a, b = u0 + (u1 - u0) * i / n, u0 + (u1 - u0) * (i + 1) / n; fs.append([i * 2, i * 2 + 2, i * 2 + 3, i * 2 + 1]); uv.append([(U(a), V(v0)), (U(b), V(v0)), (U(b), V(v1)), (U(a), V(v1))])
    with m.at(x, y, z, r): m.add(vs, fs, col, 'japanlit' if lit else 'japan', bool(bow), uv)


def legs(m, w, d, h, r=.018, col=D, role='metal', inset=.05, y=0):
    for sx in (-1, 1):
        for sz in (-1, 1): m.cyl(r, h, sx * (w / 2 - inset), y, sz * (d / 2 - inset), col, role, 8)


def shade(c, k): return tuple(min(q * k, 1) for q in (lin(c) if isinstance(c, str) else c))


def fig(m, x, y, z, s, hair, cloth, st=0, base=True, face=None, yaw=0):
    """Figura de coleccion con proporciones de animé. s = altura total."""
    sk = '#f6d2ba'
    with m.at(x, y, z, (0, yaw, 0), s):
        if base: m.cyl(.24, .03, 0, 0, 0, D, 'gloss', 12)
        for k in (-1, 1): m.tube([(.055 * k, .03, .02 * k), (.05 * k, .22, 0), (.045 * k, .36, 0)], [.036, .034, .044], WHT if st != 1 else D, 'gloss', 6); m.sph(.045, .055 * k, .05, .02 * k + .015, D, 'gloss', 6, (1, .7, 1.5))
        if st == 1: m.lathe([(.05, .32), (.085, .36), (.075, .50), (.10, .58), (.03, .64)], cloth, 'gloss', 8)
        else: m.lathe([(.16, .29), (.14, .32), (.065, .47), (.095, .57), (.03, .64)], cloth, 'gloss', 10)
        a = (.20, .16) if st != 2 else (.17, .60)
        m.tube([(-.09, .57, 0), (-.16, .47, .03), (-.15, .37, .09)], .024, cloth, 'gloss', 6); m.tube([(.09, .57, 0), (a[0] - .02, .5 if st == 2 else .47, .04), (a[0], .66 if st == 2 else .38, .07)], .024, cloth, 'gloss', 6); m.sph(.028, -.15, .36, .1, sk, 'gloss', 6); m.sph(.028, a[0], .68 if st == 2 else .37, .08, sk, 'gloss', 6)
        m.sph(.125, 0, .77, .012, sk, 'gloss', 12, (1, 1.02, .95))
        for k in (-1, 1): m.sph(.026, .047 * k, .765, .115, face or '#2a4a8a', 'gloss', 6, (.8, 1.4, .5)); m.sph(.009, .053 * k, .782, .129, '#ffffff', 'gloss', 4)
        m.lathe([(0, .93), (.075, .915), (.13, .86), (.147, .78), (.135, .70), (.10, .66)][::-1], hair, 'gloss', 12, 236, z=-.004) if 0 else None
        with m.at(0, 0, 0, (0, 62, 0)): m.lathe([(.11, .64), (.142, .70), (.150, .79), (.128, .87), (.075, .92), (0, .935)], hair, 'gloss', 12, 236)
        for i in range(5): q = -.09 + i * .045; m.add([(q - .032, .895, .085), (q + .032, .895, .085), (q + .006 * (i - 2), .795 + .012 * (i % 2), .132)], [[0, 1, 2], [2, 1, 0]], hair, 'gloss', False)
        m.sph(.1, 0, .865, .03, hair, 'gloss', 10, (1.25, .62, 1.05))
        if st == 0: [m.tube([(.12 * k, .86, -.03), (.22 * k, .80, -.04), (.24 * k, .58, -.03), (.21 * k, .40, 0)], [.03, .05, .045, .008], hair, 'gloss', 6) for k in (-1, 1)]
        elif st == 1: [m.tube([(.10 * math.sin(a), .87, .08 * math.cos(a) - .02), (.21 * math.sin(a), .98 + .03 * math.cos(a * 2), .16 * math.cos(a) - .03)], [.05, .002], hair, 'gloss', 5) for a in (-2.2, -1.3, -.4, .5, 1.4, 2.3, 3.1)]
        else: m.loft([[(q * math.cos(b), h, -.07 + q * .5 * math.sin(b)) for b in [-TAU * i / 8 for i in range(8)]] for h, q in ((.36, .02), (.46, .11), (.66, .13), (.82, .13))], hair, 'gloss')


def mecha(m, x, y, z, s, c='#3450a8'):
    with m.at(x, y, z, (0, 0, 0), s):
        for k in (-1, 1): m.box(.10, .06, .16, .09 * k, 0, .02, c, 'gloss', .01); m.box(.09, .20, .10, .09 * k, .06, 0, WHT, 'gloss', .015); m.box(.08, .16, .09, .08 * k, .27, 0, WHT, 'gloss', .012); m.box(.13, .12, .15, .21 * k, .60, 0, c, 'gloss', .02); m.box(.08, .30, .09, .22 * k, .32, .01, WHT, 'gloss', .015); m.box(.02, .12, .02, .05 * k, .86, .05, GLD, 'gloss', .002, r=(0, 0, -34 * k)); m.box(.05, .34, .03, .13 * k, .46, -.12, c, 'gloss', .008, r=(0, 0, -28 * k))
        m.box(.20, .10, .12, 0, .42, 0, c, 'gloss', .015); m.box(.27, .20, .17, 0, .52, 0, WHT, 'gloss', .02); m.box(.10, .08, .02, 0, .60, .09, RED, 'gloss', .005); m.box(.12, .13, .12, 0, .73, .01, WHT, 'gloss', .02); m.box(.09, .025, .01, 0, .80, .072, '#50ffd0', 'emit', 0)


def plush(m, x, y, z, s, c, belly=WHT, kind=0, yaw=0):
    with m.at(x, y, z, (0, yaw, 0), s):
        m.sph(.40, 0, .42, 0, c, 'fabric', 14, (1, .98, .88)); m.sph(.27, 0, .34, .17, belly, 'fabric', 10, (1, .9, .72))
        for k in (-1, 1):
            m.sph(.12, .22 * k, .09, .14, c, 'fabric', 8, (1, .75, 1.3)); m.sph(.10, .39 * k, .40, .10, c, 'fabric', 8, (.8, 1.3, .8)); m.sph(.055, .15 * k, .55, .31, D, 'gloss', 8, (.8, 1.2, .5)); m.sph(.018, .165 * k, .58, .345, '#ffffff', 'gloss', 5); m.sph(.05, .25 * k, .46, .28, '#ff9aa8', 'fabric', 6, (1, .6, .5))
            if kind == 0: m.lathe([(.12, 0), (0, .24)], c, 'fabric', 6, x=.22 * k, y=.72)
            elif kind == 1: m.sph(.09, .14 * k, .98, -.02, c, 'fabric', 8, (.9, 2.6, .7))
            elif kind == 3: m.sph(.13, .28 * k, .76, 0, c, 'fabric', 8, (1, 1, .5))
        if kind == 2: m.lathe([(.07, 0), (0, .22)], GLD, 'gloss', 6, y=.80)
        m.sph(.025, 0, .485, .35, D, 'gloss', 6)


def pot(m, r=.2, h=.36, col='#d9d4c8', role='matte', x=0, y=0, z=0):
    m.lathe([(0, 0), (r * .75, 0), (r, h), (r * .86, h), (r * .82, h - .04), (0, h - .04)], col, role, 18, x=x, y=y, z=z)


def lantern(m, x, y, z, r, h, c=RED, k=None, tag=WHT):
    """Farol de papel colgado: y = centro."""
    n = 7; m.lathe([(r * .45, y - h / 2)] + [(r * (.55 + .45 * math.sin(math.pi * (.08 + .84 * i / n))) * (1 if i % 2 else .965), y - h / 2 + h * i / n) for i in range(n + 1)] + [(r * .45, y + h / 2)], c, 'emit', 16, x=x, z=z)
    for s in (-1, 1): m.cyl(r * .5, .03, x, y + s * h / 2 - .015, z, D, 'gloss', 14)
    if k is not None: jp(m, k, r * 1.05, h * .62, x, y, z + r * 1.005, lit=True)


def bowl(m, x, y, z, r=.10, c=RED, fill='#d98f3c', top=True):
    m.lathe([(0, 0), (r * .45, 0), (r * .5, r * .12), (r, r * .75), (r * .95, r * .75), (r * .86, r * .55), (0, r * .55)], c, 'gloss', 14, x=x, y=y, z=z); m.cyl(r * .88, .004, x, y + r * .58, z, fill, 'gloss', 14)
    if top: m.box(r * .5, r * .55, .005, x + r * .45, y + r * .5, z - r * .2, '#16301e', 'matte', 0, r=(10, 20, 0)); m.sph(r * .2, x - r * .25, y + r * .62, z + r * .2, WHT, 'gloss', 8, (1, .5, 1)); m.sph(r * .11, x - r * .25, y + r * .68, z + r * .2, '#ff9a2a', 'gloss', 6, (1, .5, 1)); m.cyl(r * .3, .012, x - r * .2, y + r * .6, z - r * .3, '#b5705a', 'matte', 10); [m.cyl(r * .06, .01, x + r * .3 * math.cos(q * 2), y + r * .62, z + r * .4 * math.sin(q * 2), '#6fbf4a', 'matte', 5) for q in range(5)]


# ================================================================ casa tradicional
m = new('jp_kotatsu', LI, 'Kotatsu con acolchado', 420, 11)
m.loft([[(q * w, y, q2 * dd) for q, q2 in [(math.copysign(abs(math.cos(b)) ** .5, math.cos(b)), -math.copysign(abs(math.sin(b)) ** .5, math.sin(b))) for b in [TAU * i / 28 for i in range(28)]]] for y, w, dd in ((.015, 1.02, .88), (.05, .98, .84), (.14, .70, .58), (.33, .60, .48), (.36, .58, .46))], '#a8443a', 'fabric')
m.box(1.12, .035, .84, 0, .365, 0, WAL, 'wood', .008); m.box(1.04, .004, .76, 0, .40, 0, '#7a4a2c', 'wood', 0); m.lathe([(0, 0), (.10, 0), (.16, .07), (.15, .07), (0, .02)], '#8a5a38', 'wood', 16, x=.22, y=.403, z=-.05); [m.sph(.042, .22 + .06 * math.cos(a), .455, -.05 + .06 * math.sin(a), '#f08a1c', 'gloss', 8, (1, .82, 1)) for a in (0, 2.1, 4.2)]; m.sph(.042, .22, .505, -.05, '#f08a1c', 'gloss', 8, (1, .82, 1)); [m.lathe([(0, 0), (.03, 0), (.036, .07), (.03, .07), (0, .06)], '#5f7a6a', 'gloss', 10, x=x, y=.403, z=z) for x, z in ((-.3, .16), (-.05, .24))]; jp(m, 'manga3', .13, .19, -.3, .407, -.12, (-90, 20, 0))
for k in (-1, 1): m.cushion(.56, .09, .56, k * 1.2, 0, 0, '#3c5a7a', 'fabric', .7)
m = new('jp_chabudai', LI, 'Mesa baja redonda chabudai', 210, 5); m.cyl(.48, .03, 0, .30, 0, '#7a4526', 'wood', 32, b=.008); [m.box(.05, .29, .05, .3 * math.cos(a), .01, .3 * math.sin(a), '#6a3a20', 'wood', .008) for a in (.785, 2.356, 3.927, 5.498)]; m.lathe([(0, 0), (.05, 0), (.085, .05), (.075, .10), (.03, .12), (0, .125)], '#2c2a2a', 'metal', 14, x=-.1, y=.33); m.tube([(-.17, .43, 0), (-.1, .53, 0), (-.03, .43, 0)], .006, D, 'metal', 5); m.tube([(-.03, .38, 0), (.02, .42, 0)], .010, '#2c2a2a', 'metal', 6); [m.lathe([(0, 0), (.026, 0), (.034, .055), (.028, .055), (0, .045)], '#8a9a7a', 'gloss', 10, x=x, y=.33, z=z) for x, z in ((.15, .12), (.2, -.14))]
m = new('jp_zabuton', LI, 'Almohadón zabuton', 40, 2); m.cushion(.58, .10, .58, 0, 0, 0, '#8a2f3a', 'fabric', .75); m.sph(.02, 0, .10, 0, GLD, 'fabric', 6)
m = new('jp_zaisu', LI, 'Silla sin patas zaisu', 130, 4); m.box(.46, .025, .46, 0, .0, 0, WAL, 'wood', .008); m.cushion(.46, .10, .46, 0, .02, 0, '#c8b48a', 'fabric', .7); m.box(.44, .46, .022, 0, .10, -.24, WAL, 'wood', .02, r=(-14, 0, 0)); m.cushion(.38, .34, .05, 0, .18, -.225, '#c8b48a', 'fabric', .6, (-14, 0, 0))
m = new('jp_tansu', DO, 'Cómoda tansu con herrajes', 720, 5); m.box(1.1, 1.0, .46, 0, .04, 0, '#6a321c', 'wood', .008); m.box(1.14, .03, .50, 0, 1.04, 0, '#4a2214', 'wood', .006)
for i in range(4):
    for j in range(2 if i in (0, 3) else 1): w = .52 if i in (0, 3) else 1.05; x = (-.265 + j * .53) if i in (0, 3) else 0; m.box(w, .225, .02, x, .06 + i * .243, .232, '#7d3d22', 'wood', .005); m.cyl(.045, .008, x, .175 + i * .243, .243, D, 'metal', 14, rot=(90, 0, 0), base=False); m.tube([(x - .06, .18 + i * .243, .25), (x - .05, .135 + i * .243, .275), (x + .05, .135 + i * .243, .275), (x + .06, .18 + i * .243, .25)], .006, D, 'metal', 5); [m.box(.05, .05, .006, x + a * (w / 2 - .03), .07 + b * .16 + i * .243, .243, D, 'metal', 0) for a in (-1, 1) for b in (0, 1)]
m = new('jp_tokonoma', DE, 'Nicho tokonoma con rollo', 980, 9); m.box(1.8, .14, .7, 0, 0, 0, '#2c1a12', 'wood', .008); m.box(1.72, .012, .62, 0, .14, .02, TAT, 'fabric', 0); m.box(1.8, 2.3, .03, 0, .14, -.335, '#a89a74', 'matte', 0); m.box(1.8, .10, .10, 0, 2.2, .28, '#6a4228', 'wood', .008); m.cyl(.055, 2.3, .86, .14, .28, '#8a5a36', 'wood', 10); m.box(.08, 2.3, .08, -.86, .14, .28, '#6a4228', 'wood', .006); jp(m, 'kake2', .42, 1.55, -.15, 1.36, -.312); m.cyl(.018, .5, -.15, .58, -.30, WAL, 'wood', 8, rot=(0, 0, 90), base=False)
m.lathe([(0, 0), (.10, 0), (.13, .05), (.12, .07), (0, .03)], '#2f3a3c', 'gloss', 16, x=.45, y=.152, z=.05); [m.tube([(.45, .2, .05), (.45 + a, .2 + h * .6, .05 + a * .3), (.45 + a * 1.9, .2 + h, .08)], [.008, .006, .003], '#5a4030', 'wood', 5) for a, h in ((-.12, .55), (.10, .38), (.18, .2))]; r_ = random.Random(3); [m.sph(.022, .45 + a * t * 1.9 + r_.uniform(-.03, .03), .2 + h * t + r_.uniform(-.02, .03), .07 + r_.uniform(-.02, .03), '#f2a0b8', 'matte', 5) for a, h in ((-.12, .55), (.10, .38), (.18, .2)) for t in (.55, .75, .9, 1)]
m = new('jp_ikebana', DE, 'Ikebana', 90, 4); m.lathe([(0, 0), (.13, 0), (.17, .045), (.16, .06), (0, .025)], '#23282c', 'gloss', 18); [m.tube([(0, .03, 0), (a * .5, h * .55, a * .2), (a, h, .04)], [.007, .006, .003], '#6a4a34', 'wood', 5) for a, h in ((-.18, .5), (.10, .34), (.20, .17))]; [m.sph(.03, a, h, .04, c, 'matte', 6, (1, .7, 1)) for a, h, c in ((-.18, .5, '#e0405a'), (-.13, .4, '#f0a0b0'), (.10, .34, '#f4f0ea'), (.20, .17, '#e0405a'), (.05, .24, '#f0a0b0'))]
m = new('jp_shoji', LI, 'Panel shoji', 260, 5)
for k in (-1, 1):
    x = k * .455; z = .02 * k; m.box(.86, 1.98, .008, x, .05, z, '#f6ecd4', 'emit' if 0 else 'fabric', 0)
    for a in (-1, 1): m.box(.045, 2.08, .03, x + a * .43, 0, z, HIN, 'wood', .003); m.box(.9, .05, .03, x, (0 if a < 0 else 2.03), z, HIN, 'wood', .003)
    [m.box(.86, .014, .022, x, .42 + i * .27, z, HIN, 'wood', 0) for i in range(6)]; [m.box(.014, 1.62, .022, x - .215 + i * .215, .42, z, HIN, 'wood', 0) for i in range(3)]; m.box(.84, .36, .016, x, .05, z, '#b0845a', 'wood', 0)
for i, (nm, k) in enumerate((('Puerta fusuma de pinos', 'pan0'), ('Puerta fusuma de olas', 'pan1'), ('Puerta fusuma de cerezos', 'pan2'))):
    m = new('jp_fusuma%d' % i, LI, nm, 340, 6)
    for a in (-1, 1): m.box(.9, 1.95, .03, a * .45, .04, a * .017, '#d8c69a', 'fabric', 0); jp(m, k, .88, 1.93, a * .45, 1.015, a * .017 + .016, crop=((0, .23) if a < 0 else (.23, .46)) + (0, 1)); m.cyl(.035, .008, a * .1, .95, a * .017 + .018, D, 'metal', 12, rot=(90, 0, 0), base=False); [m.box(.025, 2.0, .04, a * .45 + b * .445, .02, a * .017, LAC, 'gloss', .003) for b in (-1, 1)]
    [m.box(1.82, .04, .09, 0, y, 0, LAC, 'gloss', .004) for y in (0, 1.98)]
m = new('jp_irori', LI, 'Fogón irori', 540, 9); [m.box(1.2, .10, .16, 0, 0, s * .52, WAL, 'wood', .01) for s in (-1, 1)]; [m.box(.16, .10, .88, s * .52, 0, 0, WAL, 'wood', .01) for s in (-1, 1)]; m.box(.9, .05, .9, 0, 0, 0, '#a39c90', 'matte', 0); [m.box(.05, .05, .2, .07 * math.cos(a), .05, .07 * math.sin(a), '#2a1a14' if i % 2 else '#ff5a1c', 'matte' if i % 2 else 'emit', .01, r=(0, math.degrees(a), 0)) for i, a in enumerate((0, 1, 2, 3, 4, 5))]; m.cyl(.012, 1.9, 0, .5, 0, D, 'metal', 8); m.lathe([(0, 0), (.13, .02), (.17, .10), (.15, .19), (.05, .22), (0, .22)], '#23242a', 'metal', 16, y=.24); m.tube([(-.15, .43, 0), (0, .56, 0), (.15, .43, 0)], .008, D, 'metal', 6); [m.tube([(.2 * math.cos(a), .05, .2 * math.sin(a)), (.15 * math.cos(a), .30, .15 * math.sin(a))], .006, OAK, 'wood', 5) for a in (.6, 1.1, 1.6)]; [m.sph(.035, .16 * math.cos(a), .27, .16 * math.sin(a), '#c9803a', 'matte', 6, (.6, 1.6, .4)) for a in (.6, 1.1, 1.6)]
m = new('jp_armadura', DE, 'Armadura de samurái', 3200, 12); m.box(.62, .40, .5, 0, 0, 0, LAC, 'gloss', .01); [m.box(.05, .05, .06, a * .3, b * .35, .24, GLD, 'metal', .003) for a in (-1, 1) for b in (0, 1)]
for i in range(5): m.lathe([(.25 - i * .012, 0), (.245 - i * .012, .055)], ('#8a1c1c', '#1c1e23')[i % 2], 'gloss', 14, y=.46 + i * .052)
m.lathe([(.17, .72), (.21, .80), (.23, 1.02), (.15, 1.12), (.08, 1.14)], '#1c1e23', 'gloss', 14); m.box(.24, .16, .02, 0, .86, .215, GLD, 'metal', .02)
for k in (-1, 1): [m.box(.17, .06, .03, k * (.29 + i * .010), 1.02 - i * .063, .02, ('#8a1c1c', '#1c1e23')[i % 2], 'gloss', .006, r=(0, k * 18, -k * 12)) for i in range(5)]; m.cyl(.05, .3, k * .30, .52, .06, '#8a1c1c', 'fabric', 8, r2=.06); m.box(.15, .28, .04, k * .11, .42, .16, '#23262c', 'gloss', .01); m.box(.012, .34, .03, k * .11, 1.46, .11, GLD, 'chrome', .003, r=(0, 0, -k * 30))
m.sph(.12, 0, 1.24, .01, '#3a2f2a', 'matte', 12, (1, 1.2, 1)); m.box(.15, .09, .03, 0, 1.16, .11, '#6a1414', 'gloss', .02); m.lathe([(.22, 1.26), (.19, 1.32), (.155, 1.34), (.13, 1.44), (0, 1.5)], '#1c1e23', 'gloss', 16); m.lathe([(.27, 1.18), (.20, 1.30)], '#8a1c1c', 'gloss', 16, 230, z=0)
m = new('jp_katanas', DE, 'Soporte con tres katanas', 890, 6); [m.box(.05, .5, .12, a * .33, .03, 0, LAC, 'gloss', .008) for a in (-1, 1)]; m.box(.8, .03, .2, 0, 0, 0, LAC, 'gloss', .006)
for i, c in enumerate(('#1c1e23', '#7a1a1a', '#22384a')): y = .14 + i * .15; m.tube([(-.52 + t * .1, y + .035 * math.sin(math.pi * t / 7), .05) for t in range(8)], .014, c, 'gloss', 8); m.cyl(.034, .008, .2, y + .03, .05, GLD, 'metal', 12, rot=(0, 0, 90), base=False); m.tube([(.2, y + .03, .05), (.46, y + .012, .05)], .013, '#e8e0d0', 'fabric', 8)
m = new('jp_abanico', DE, 'Abanico de pared', 85, 3); n = 14; pts = lambda q: [(q * math.sin(-1.15 + 2.3 * i / n), 1.35 + q * math.cos(-1.15 + 2.3 * i / n), .02 + .012 * (i % 2)) for i in range(n + 1)]; a, b = pts(.16), pts(.52); X, Y, W, H = RECT['pan2']; uv = lambda i, v: ((X + 4 + (W - 8) * i / n) / 2048, 1 - (Y + H - 3 - v * (H - 6)) / 2048); m.add(a + b, [[i, i + 1, n + 2 + i, n + 1 + i] for i in range(n)], '#ffffff', 'japan', False, [[uv(i, 0), uv(i + 1, 0), uv(i + 1, 1), uv(i, 1)] for i in range(n)]); [m.tube([(0, 1.33, .02), a[i]], .004, WAL, 'wood', 4) for i in range(0, n + 1, 2)]
m = new('jp_taiko', OC, 'Tambor taiko', 680, 7); m.lathe([(.27, -.31), (.33, -.15), (.345, 0), (.33, .15), (.27, .31)], '#7a3018', 'gloss', 20, y=0) if 0 else None
with m.at(0, .72, 0, (90, 0, 0)): m.lathe([(0, -.33), (.28, -.33), (.33, -.16), (.345, 0), (.33, .16), (.28, .33)], '#7a3018', 'gloss', 22); m.cyl(.285, .012, 0, .325, 0, '#efe4cc', 'fabric', 22); [m.sph(.014, .30 * math.cos(q * TAU / 18), .29, .30 * math.sin(q * TAU / 18), GLD, 'metal', 5) for q in range(18)]
[m.box(.07, .5, .5, a * .3, 0, 0, WAL, 'wood', .01) for a in (-1, 1)]; m.box(.6, .06, .07, 0, .12, 0, WAL, 'wood', .01); [m.cyl(.014, .4, -.12 + q * .24, 1.09, 0, OAK, 'wood', 8, rot=(0, 0, 90 + q * 12), base=False) for q in (0, 1)]
m = new('jp_getabako', LI, 'Zapatero de entrada', 260, 4); m.box(1.2, .9, .36, 0, .05, 0, HIN, 'wood', .006); [m.box(.56, .4, .015, -.29 + i * .58, .09 + j * .43, .18, '#b98d5c', 'wood', .004) for i in range(2) for j in range(2)]; [m.box(.10, .012, .02, -.29 + i * .58, .42 + j * .43, .195, D, 'metal', .002) for i in range(2) for j in range(2)]; m.box(1.24, .025, .4, 0, .95, 0, '#a67a48', 'wood', .005); m.sph(.05, -.4, 1.02, 0, RED, 'gloss', 10); m.lathe([(0, 0), (.04, 0), (.05, .10), (.02, .16), (.02, .2)], '#3a5a6a', 'gloss', 12, x=.38, y=.975); [m.box(.09, .05, .26, -.3 + i * .12, 0, .32, c, 'leather', .02) for i, c in enumerate((WHT, WHT, D, D))]
m = new('jp_paraguero', LI, 'Paragüero con paraguas de papel', 75, 2); m.cyl(.14, .5, 0, 0, 0, '#3c4a50', 'gloss', 16, cap=False); m.cyl(.13, .02, 0, .02, 0, '#3c4a50', 'gloss', 16); [m.lathe([(.006, 0), (.045, .12), (.05, .5), (.012, .58), (.012, .74)], c, 'fabric', 8, x=x, y=.06, z=z) for x, z, c in ((-.05, .02, RED), (.05, .04, '#2a3f7a'), (.01, -.06, '#e8e0cc'))]
m = new('jp_furin', DE, 'Campanita de viento', 25, 2); m.tube([(0, 0, 0), (0, -.18, 0)], .003, D, 'metal', 4); m.sph(.055, 0, -.23, 0, '#bfe4ee', 'glass', 12, (1, .9, 1)); m.sph(.02, .02, -.23, .045, '#e0405a', 'gloss', 6); m.tube([(0, -.24, 0), (0, -.34, 0)], .002, D, 'metal', 4); jp(m, 'pan2', .05, .17, 0, -.42, 0, crop=(.2, .24, 0, 1)); jp(m, 'pan2', .05, .17, 0, -.42, -.001, (0, 180, 0), crop=(.2, .24, 0, 1))
m = new('jp_maneki', DE, 'Gato de la fortuna', 45, 4); c = '#f4efe4'; m.sph(.13, 0, .13, 0, c, 'gloss', 14, (1, 1.05, .9)); m.sph(.11, 0, .32, .01, c, 'gloss', 14); [m.lathe([(.042, 0), (0, .075)], c, 'gloss', 5, x=k * .065, y=.395) for k in (-1, 1)]; m.tube([(.10, .20, .03), (.15, .30, .05), (.135, .42, .06)], [.035, .035, .042], c, 'gloss', 8); m.tube([(-.1, .2, .04), (-.09, .12, .11)], .034, c, 'gloss', 8); m.lathe([(.085, .235), (.095, .25), (.085, .265)], RED, 'gloss', 14); m.sph(.022, 0, .232, .09, GLD, 'chrome', 8); m.cyl(.05, .012, -.02, .10, .118, GLD, 'chrome', 12, rot=(80, 0, 0), base=False); [m.sph(.014, k * .042, .335, .102, D, 'gloss', 6, (1.2, .6, .5)) for k in (-1, 1)]; m.sph(.010, 0, .31, .117, '#e0708a', 'gloss', 5); m.box(.26, .02, .22, 0, 0, 0, RED, 'fabric', .01)
m = new('jp_darumas', DE, 'Familia de darumas', 55, 3)
for x, s, c in ((-.13, 1, RED), (.06, .72, GLD), (.19, .5, WHT)): m.sph(.085 * s, x, .08 * s, 0, c, 'gloss', 12, (1, 1, .92)); m.sph(.055 * s, x, .10 * s, .040 * s, '#f0dcc0', 'gloss', 10, (1, .8, .75)); [m.sph(.014 * s, x + k * .022 * s, .11 * s, .078 * s, D, 'gloss', 5) for k in (-1, 1)]; [m.tube([(x + k * .012 * s, .128 * s, .08 * s), (x + k * .04 * s, .138 * s, .068 * s)], .005 * s, D, 'gloss', 4) for k in (-1, 1)]
m = new('jp_kokeshi', DE, 'Muñecas kokeshi', 40, 3)
for x, s, c in ((-.07, 1, RED), (.05, .8, '#3a5a8a'), (.14, .62, '#4a7a4a')): m.lathe([(0, 0), (.036 * s, 0), (.028 * s, .10 * s), (.022 * s, .15 * s)], c, 'gloss', 12, x=x); m.sph(.036 * s, x, .175 * s, 0, '#f0d8b8', 'gloss', 10); m.sph(.037 * s, x, .186 * s, -.004 * s, D, 'gloss', 10, (1.02, .8, 1)); [m.sph(.004 * s, x + k * .012 * s, .172 * s, .034 * s, D, 'gloss', 4) for k in (-1, 1)]
m = new('jp_futon_doblado', DO, 'Futón doblado', 150, 3); m.cushion(1.0, .15, .68, 0, 0, 0, '#e8e4da', 'fabric', .5); m.cushion(.98, .14, .66, 0, .13, 0, '#5a7a9a', 'fabric', .5); m.cushion(.98, .13, .66, 0, .25, 0, '#e8e4da', 'fabric', .5); m.cushion(.5, .13, .3, 0, .36, -.08, '#d8c8b0', 'fabric', .9)
m = new('jp_tatami', LI, 'Tatami de 4 paneles', 280, 6)
for i in range(2):
    for j in range(2): x, z = -.455 + i * .91, -.455 * 2 + .455 * 0 + (-.91 + j * 1.82) * 0 + (j - .5) * 1.82; m.box(.90, .02, 1.81, x, 0, z, TAT, 'fabric', 0); [m.box(.05, .003, 1.81, x + k * .425, .0195, z, '#23402c', 'fabric', 0) for k in (-1, 1)]
m = new('jp_piedras', EX, 'Jardín seco de piedras', 460, 8); m.box(2.0, .10, 1.4, 0, 0, 0, WAL, 'wood', .01); m.box(1.88, .012, 1.28, 0, .095, 0, '#d8d4c8', 'matte', 0); r_ = random.Random(2); [m.sph(q, x, .11, z, shade('#6a6c68', r_.uniform(.7, 1.2)), 'matte', 8, (1.2, .8, .9)) for x, z, q in ((-.5, -.2, .2), (-.28, -.05, .11), (.5, .25, .15), (.62, .08, .08))]; [m.tube([(-.92, .107, -.6 + i * .11), (-.2, .107, -.6 + i * .11 + .05 * math.sin(i)), (.3, .107, -.6 + i * .11 - .04), (.92, .107, -.6 + i * .11)], .007, '#c4bfb0', 'matte', 4) for i in range(12)]; m.sph(.22, -.5, .10, -.2, '#4a6a34', 'matte', 8, (1.3, .15, 1))
m = new('jp_shishiodoshi', EX, 'Fuente de bambú', 320, 6); r_ = random.Random(8); m.lathe([(0, 0), (.32, 0), (.34, .16), (.26, .20), (.22, .14), (0, .13)], '#7a7a74', 'matte', 12); m.cyl(.22, .004, 0, .165, 0, '#2a6a78', 'water', 14); m.cyl(.035, .62, -.42, 0, -.1, '#7a9a4a', 'gloss', 8); m.tube([(-.42, .58, -.1), (-.12, .50, -.03)], .022, '#7a9a4a', 'gloss', 8); [m.cyl(.018, .42, .2, 0, k * .09 - .1, '#6a8a40', 'gloss', 6) for k in (-1, 1)]; m.tube([(-.10, .28, -.1), (.42, .46, -.1)], .034, '#8aa856', 'gloss', 8); [m.sph(r_.uniform(.07, .15), .5 * math.cos(a), .03, .45 * math.sin(a), shade('#6a6c68', r_.uniform(.7, 1.2)), 'matte', 7, (1.2, .7, 1)) for a in [k * .9 for k in range(7)]]
m = new('jp_torii', EX, 'Portal torii', 1500, 10); [m.cyl(.13, 3.0, a * 1.25, 0, 0, '#c8321e', 'gloss', 14, r2=.11) for a in (-1, 1)]; [m.cyl(.16, .3, a * 1.25, 0, 0, D, 'gloss', 14) for a in (-1, 1)]; m.box(3.1, .16, .15, 0, 2.35, 0, '#c8321e', 'gloss', .01); m.loft([[(x, 2.98 + .16 * abs(x / 1.9) ** 2.4 + dy, dz) for dy, dz in ((0, .12), (.20, .15), (.20, -.15), (0, -.12))] for x in [-1.9 + .38 * i for i in range(11)]], '#c8321e', 'gloss'); m.loft([[(x, 3.18 + .16 * abs(x / 2.0) ** 2.4 + dy, dz) for dy, dz in ((0, .19), (.09, .20), (.09, -.20), (0, -.19))] for x in [-2.0 + .4 * i for i in range(11)]], D, 'gloss'); m.box(.36, .5, .05, 0, 2.5, .06, GLD, 'metal', .01); m.box(.26, .4, .02, 0, 2.55, .08, D, 'gloss', 0); [m.box(.05, .4, .003, -.8 + i * .4, 1.98, .0, WHT, 'fabric', 0, r=(0, 0, 12 * (-1) ** i)) for i in range(5)]; m.tube([(-1.25, 2.3, .02), (-.6, 2.14, .02), (0, 2.1, .02), (.6, 2.14, .02), (1.25, 2.3, .02)], .035, '#c9b27a', 'fabric', 7)
# ---------------------------------------------------------------- faroles, noren, rollos
for i, (nm, c, k) in enumerate((('Farol de papel rojo', '#ff3a20', 'q1'), ('Farol de papel blanco', '#ffe6b8', None), ('Farol de papel rosa', '#ff8fb8', None))): m = new('jp_farol%d' % i, IL, nm, 45, 3); m.tube([(0, 0, 0), (0, -.14, 0)], .004, D, 'metal', 4); lantern(m, 0, -.42, 0, .19, .5, c, k)
m = new('jp_faroles_fila', IL, 'Guirnalda de faroles', 160, 5); m.tube([(-1.5 + .3 * i, -.10 - .14 * math.sin(math.pi * i / 10), 0) for i in range(11)], .006, D, 'metal', 4); [lantern(m, -1.2 + i * .6, -.42 - .06 * (i in (1, 2, 3)), 0, .13, .32, ('#ff3a20', '#ffe6b8')[i % 2]) for i in range(5)]
NR = ['ramen', 'sushi', 'taberna', 'baño', 'soba', 'matcha', 'gyoza', 'sake']
for i in range(8):
    m = new('jp_noren%d' % i, DE, 'Cortina noren de ' + NR[i], 60, 2); m.cyl(.016, 1.5, 0, 2.12, .04, OAK, 'wood', 8, rot=(0, 0, 90), base=False); g = 1.36
    for q in range(4): w = g / 4; jp(m, 'noren%d' % i, w - .012, .66, -g / 2 + (q + .5) * w, 1.77, .05 + .008 * (q % 2), crop=(q / 4 + .004, (q + 1) / 4 - .004, 0, 1), bow=.010); jp(m, 'noren%d' % i, w - .012, .66, -g / 2 + (q + .5) * w, 1.77, .045 + .008 * (q % 2), (0, 180, 0), crop=((3 - q) / 4 + .004, (4 - q) / 4 - .004, 0, 1), bow=-.010)
KN = ['«Un encuentro, una vida»', 'del bambú', 'del monte rojo', '«Siete caídas, ocho de pie»', 'de las carpas', 'del ciruelo', '«Cerezos de noche»', 'del gato']
for i in range(8): m = new('jp_rollo%d' % i, DE, 'Rollo colgante ' + KN[i], 95, 3); jp(m, 'kake%d' % i, .40, 1.5, 0, 1.45, .012); [m.cyl(.014, .46, 0, y, .014, D, 'gloss', 8, rot=(0, 0, 90), base=False) for y in (.695, 2.205)]; m.tube([(-.12, 2.21, .012), (0, 2.31, .006), (.12, 2.21, .012)], .003, D, 'fabric', 4)
m = new('jp_koinobori', DE, 'Banderines de carpas', 70, 3); jp(m, 'pan3', 2.4, .6, 0, 2.0, .02); m.cyl(.012, 2.5, 0, 2.31, .015, OAK, 'wood', 8, rot=(0, 0, 90), base=False)
m = new('jp_mural_fuji', DE, 'Mural del monte Fuji', 420, 7); jp(m, 'fuji', 3.0, 1.5, 0, 1.55, .02); [m.box(3.08, .05, .035, 0, y, .012, WAL, 'wood', .004) for y in (.77, 2.29)]; [m.box(.05, 1.56, .035, a * 1.52, .78, .012, WAL, 'wood', .004) for a in (-1, 1)]
m = new('jp_lampara_shoji', IL, 'Lámpara de pie de papel', 140, 5); m.box(.3, 1.15, .3, 0, .08, 0, '#ffe2ae', 'emit', 0); [m.box(.022, 1.25, .022, a * .15, 0, b * .15, D, 'wood', .002) for a in (-1, 1) for b in (-1, 1)]; [[m.box(.32, .014, .012, 0, y, b * .155, D, 'wood', 0) for b in (-1, 1)] + [m.box(.012, .014, .32, b * .155, y, 0, D, 'wood', 0) for b in (-1, 1)] for y in (.08, .36, .64, .92, 1.22)]
# ================================================================ animé
PN = ['Hoshino', 'Noche Roja', 'Mirai', 'los cerezos', 'Raiden Cero', 'el café de gatos', 'Cazadores de sombras', 'el club de ramen']
for i in range(8): m = new('jp_afiche%d' % i, DE, 'Póster de ' + PN[i], 25, 2); jp(m, 'p%d' % i, .60, .90, 0, 1.55, .008); m.box(.61, .91, .004, 0, 1.095, .003, WHT, 'matte', 0)
m = new('jp_afiches', DE, 'Pared de pósters de animé', 140, 6)
for i, (x, y, w, a) in enumerate(((-1.0, 1.55, .58, 0), (-.36, 1.68, .56, 1), (.28, 1.52, .60, 2), (.94, 1.64, .58, 5))): jp(m, 'p%d' % (i * 2 % 8 if a != 5 else 5), w, w * 1.5, x, y, .006 + i * .001, (0, 0, (-1.5, 1, 0, 2)[i]))
for i, (x, y) in enumerate(((-.66, 1.02), (.62, .98), (-.02, .92), (-1.28, .98))): jp(m, 'q%d' % (0, 3, 2, 1)[i], .30, .30, x, y, .012 + i * .001, (0, 0, (3, -4, 2, -3)[i]))
m = new('jp_tapiz', DE, 'Tapiz enrollable de Mirai', 60, 3); jp(m, 'p2', .8, 1.5, 0, 1.45, .012, crop=(.1, .9, 0, 1)); [m.cyl(.016, .86, 0, y, .012, WHT, 'gloss', 8, rot=(0, 0, 90), base=False) for y in (.69, 2.21)]
HC = [('#f2cf5a', '#e8407a'), ('#d8382c', '#2a2f44'), ('#5fd0dc', '#34344a'), ('#4a3a44', '#a82848'), ('#b87a4a', '#3a8a6a'), ('#e8e8f0', '#5a4a8a'), ('#8a52b8', '#f0f0f4'), ('#f08ab0', '#f4d060')]
FN = ['Hoshino, la ídola', 'el Corredor Rojo', 'Mirai', 'Sakura', 'Nya', 'el Cazador blanco']
for i in range(6): m = new('jp_figura%d' % i, DE, 'Figura de ' + FN[i], 95, 4); fig(m, 0, 0, 0, .30, *HC[i], (0, 1, 2, 2, 0, 1)[i], face=('#2a62c8', '#c87a1c', '#d8409a', '#6a3a2a', '#3a8a3a', '#b82840')[i])
m = new('jp_mecha', DE, 'Robot Raiden Cero armado', 160, 5); m.cyl(.13, .02, 0, 0, 0, D, 'gloss', 16); mecha(m, 0, .02, 0, .36)
m = new('jp_mecha_grande', DE, 'Raiden Cero de un metro', 1900, 11); m.box(.7, .16, .5, 0, 0, 0, D, 'gloss', .01); m.box(.6, .02, .01, 0, .07, .252, CY, 'emit', 0); mecha(m, 0, .16, 0, 1.15)
for i, (nm, c, b, k) in enumerate((('verde', '#5fc8a8', WHT, 2), ('naranja', '#f0a04a', '#fff0d8', 0), ('rosa', '#f078a0', '#ffe0ea', 1), ('osito', '#a87850', '#e8d0b0', 3))): m = new('jp_peluche%d' % i, DO, 'Peluche ' + nm, 35, 3); plush(m, 0, 0, 0, .46, c, b, k)
m = new('jp_peluche_gigante', DO, 'Peluche gigante', 280, 7); plush(m, 0, 0, 0, 1.25, '#5fc8a8', WHT, 2)
m = new('jp_peluches', DO, 'Montaña de peluches', 190, 6)
for x, y, z, s, c, k, a in ((-.42, 0, 0, .46, '#5fc8a8', 2, 15), (0, 0, .08, .50, '#f078a0', 1, 0), (.43, 0, 0, .46, '#f0a04a', 0, -15), (-.2, .30, -.12, .40, '#8a9ae0', 0, 8), (.23, .32, -.12, .40, '#a87850', 3, -8), (0, .58, -.16, .34, '#f0d050', 1, 0)): plush(m, x, y, z, s, c, WHT, k, a)


def case(m, w, h, d, rows, fill, y0=.0, col=WHT, lit='#fff4e0'):
    """Vitrina de vidrio con luces: fill(m, fila, y)."""
    m.box(w, .10, d, 0, y0, 0, col, 'gloss', .006); m.box(w, .06, d, 0, y0 + h - .06, 0, col, 'gloss', .006); m.box(w - .02, h - .16, .01, 0, y0 + .10, -d / 2 + .008, '#d8dce4', 'gloss', 0); [m.box(.02, h - .16, .02, a * (w / 2 - .01), y0 + .10, b * (d / 2 - .01), STL, 'metal', 0) for a in (-1, 1) for b in (-1, 1)]; m.box(w - .06, .008, .03, 0, y0 + h - .068, d / 2 - .05, lit, 'emit', 0)
    s = (h - .16) / rows
    for i in range(rows):
        y = y0 + .10 + i * s
        if i: m.box(w - .03, .008, d - .03, 0, y - .008, 0, '#cfe4ea', 'glass', 0)
        fill(m, i, y)
    m.box(w - .04, h - .16, .004, 0, y0 + .10, d / 2 - .004, '#dff0f4', 'glass', 0)


m = new('jp_vitrina_figuras', DE, 'Vitrina con figuras de colección', 980, 10); case(m, .9, 1.9, .42, 4, lambda m, i, y: [fig(m, -.28 + j * .28, y, .02 * (j % 2), .32, *HC[(i * 3 + j) % 8], (i + j) % 3) if (i * 3 + j) % 5 != 4 else mecha(m, -.28 + j * .28, y, 0, .34, ('#3450a8', '#a83434')[i % 2]) for j in range(3)])
m = new('jp_estante_manga', DE, 'Biblioteca de manga', 320, 6); m.box(1.2, 1.9, .02, 0, 0, -.14, '#d8c4a4', 'wood', 0); [m.box(.025, 1.9, .30, a * .6, 0, 0, OAK, 'wood', .003) for a in (-1, 0, 1)]; [m.box(1.2, .022, .30, 0, .04 + i * .305, 0, OAK, 'wood', .003) for i in range(7)]; r_ = random.Random(4)
for i in range(6):
    for a in (-1, 1):
        x = a * .3 - .27; c = r_.choice(['#c8382c', '#f0ece0', '#2f5a9a', '#e8b030', '#3a3a44', '#d86a9a', '#4a9a6a', '#7a4aa0']); y = .062 + i * .305
        if (i * 2 + (a > 0)) % 5 == 2: [jp(m, 'manga%d' % ((i * 3 + j) % 16), .15, .225, x + .09 + j * .17, y + .115, .06, (-8, 0, 0)) for j in range(3)]; continue
        while x < a * .3 + .25: w = r_.choice((.022, .026, .03)); m.box(w - .002, .21, .15, x + w / 2, y, -.02, c, 'gloss', 0); m.box(w * .6, .05, .001, x + w / 2, y + .12, .056, WHT, 'matte', 0) if r_.random() < .6 else None; x += w; c = r_.choice(['#c8382c', '#f0ece0', '#2f5a9a', '#e8b030', '#3a3a44', '#d86a9a', '#4a9a6a', '#7a4aa0']) if r_.random() < .12 else c
m = new('jp_estante_cubos', DE, 'Estante de cubos con luz y figuras', 460, 8)
for i in range(3):
    for j in range(3):
        x, y = -.42 + j * .42, .04 + i * .42; m.box(.40, .40, .01, x, y, -.15, '#2a2438', 'matte', 0); m.box(.34, .012, .012, x, y + .375, -.13, (PINK, CY, '#b080ff')[(i + j) % 3], 'emit', 0); q = (i * 3 + j) % 6
        if q in (0, 3): fig(m, x, y, 0, .33, *HC[(i * 3 + j) % 8], j % 3)
        elif q == 1: [jp(m, 'box%d' % (i * 4 + k), .17, .17, x - .09 + k * .18, y + .085 + .0, .02) or m.box(.17, .17, .1, x - .09 + k * .18, y, -.035, WHT, 'matte', 0) for k in (0, 1)]
        elif q == 2: plush(m, x, y, 0, .32, HC[(i + j) % 8][0], WHT, j % 4)
        elif q == 4: [m.box(.024, .22, .15, x - .15 + k * .026, y, -.03, HC[(k // 3 + i) % 8][k % 2], 'gloss', 0) for k in range(12)]
        else: mecha(m, x, y, 0, .33)
[m.box(.02, 1.28, .32, -.63 + i * .42, .02, 0, WHT, 'gloss', .002) for i in range(4)]; [m.box(1.28, .02, .32, 0, .02 + i * .42, 0, WHT, 'gloss', .002) for i in range(4)]
m = new('jp_cama_otaku', DO, 'Cama con acolchado de animé', 520, 9); m.box(1.12, .30, 2.05, 0, 0, 0, WHT, 'gloss', .012); m.box(1.12, .7, .05, 0, .25, -1.02, WHT, 'gloss', .012); m.cushion(1.08, .22, 1.96, 0, .28, 0, '#f4f0f4', 'fabric', .3); m.loft([[(x, y + .016 * math.sin(z * 9 + x * 4), z) for x, y in ((-.60, .30), (-.585, .46), (-.4, .525), (0, .54), (.4, .525), (.585, .46), (.60, .30))] for z in (-.42, 0, .42, .84, 1.03)], '#8a6ae0', 'fabric', closed=False, caps=False); jp(m, 'p2', .94, 1.36, 0, .555, .30, (-90, 0, 0)); m.cushion(.62, .15, .36, 0, .46, -.76, '#ffd0e4', 'fabric', .9); jp(m, 'q3', .30, .30, 0, .61, -.76, (-90, 0, 0)); plush(m, -.36, .50, -.42, .30, '#5fc8a8', WHT, 2, 20); plush(m, .38, .50, -.44, .26, '#f0a04a', WHT, 0, -20); [m.box(.5, .24, .02, -.28 + i * .56, .03, 1.03, '#e6e2ea', 'gloss', .004) for i in range(2)]
m = new('jp_escritorio_otaku', ES, 'Escritorio de animé con tres pantallas', 1700, 14); m.box(1.7, .035, .72, 0, .72, 0, WHT, 'gloss', .006); legs(m, 1.7, .72, .72, .022, WHT, 'gloss', .06); m.box(1.66, .014, .014, 0, .715, .36, PINK, 'emit', 0); m.box(1.5, .012, .3, 0, .755, .15, '#2a2438', 'fabric', .004); m.box(.44, .022, .14, -.05, .767, .17, '#f4d0e0', 'gloss', .005); m.box(.42, .004, .12, -.05, .789, .17, PINK, 'emit', 0); m.sph(.034, .32, .775, .18, WHT, 'gloss', 8, (.8, .6, 1.3))
for a, k in ((-1, 'q3'), (0, 'pan2'), (1, 'q0')):
    with m.at(a * .60, 1.10, -.16 + abs(a) * .10, (0, -a * 24, 0)): m.box(.60, .37, .022, 0, -.185, -.014, D, 'gloss', .005); jp(m, k, .58, .345, 0, 0, 0, lit=True, crop=(0, 1, .2, .8) if k != 'pan2' else (.1, .52, 0, 1)); m.box(.05, .20, .03, 0, -.36, -.04, WHT, 'gloss', .004)
m.box(.2, .42, .42, .70, .755, -.10, WHT, 'gloss', .01); m.box(.16, .36, .004, .70, .785, .113, '#b080ff', 'emit', 0); fig(m, -.76, .757, .10, .24, *HC[2], 2); fig(m, .56, 1.175 if 0 else .757, .22, .2, *HC[0], 0); plush(m, -.62, .757, .24, .15, '#f078a0', WHT, 1); m.tube([(-.80, .757, -.26), (-.80, 1.3, -.26), (-.55, 1.42, -.1)], .010, WHT, 'metal', 6); m.sph(.04, -.55, 1.40, -.1, '#fff0d0', 'emit', 8)
m = new('jp_silla_rosa', ES, 'Silla gamer rosa', 360, 7); [m.tube([(0, .10, 0), (.30 * math.cos(a), .06, .30 * math.sin(a))], .022, D, 'gloss', 6) for a in [TAU * k / 5 for k in range(5)]]; [m.sph(.032, .30 * math.cos(a), .032, .30 * math.sin(a), D, 'rubber', 6) for a in [TAU * k / 5 for k in range(5)]]; m.cyl(.028, .34, 0, .10, 0, STL, 'chrome', 10); m.cushion(.52, .12, .52, 0, .42, .02, PINK, 'leather', .6); m.cushion(.50, .78, .11, 0, .52, -.24, PINK, 'leather', .55, (-9, 0, 0)); m.cushion(.24, .60, .05, 0, .60, -.18, WHT, 'leather', .5, (-9, 0, 0)); [m.box(.07, .03, .28, k * .30, .66, .0, D, 'rubber', .012) for k in (-1, 1)]; [m.box(.03, .24, .05, k * .30, .44, .0, D, 'gloss', .005) for k in (-1, 1)]; [m.lathe([(.06, 0), (0, .11)], PINK, 'leather', 5, x=k * .13, y=1.26, z=-.33) for k in (-1, 1)]
for i, k in enumerate(('q0', 'q3', 'q1')): m = new('jp_alfombra%d' % i, LI, ('Alfombra de la isla Monstruito', 'Alfombra de cápsulas', 'Alfombra ramen')[i], 95, 4); m.box(1.5, .014, 1.5, 0, 0, 0, WHT, 'fabric', .004); jp(m, k, 1.44, 1.44, 0, .0155, 0, (-90, 0, 0))


def neon(id, name, strokes, price=120):
    m = new(id, IL, name, price, 4); m.box(1.0, .62, .02, 0, 1.6, .01, '#14141a', 'glassdark', .01)
    for pts, c, closed in strokes: m.tube([(x, 1.91 + y, .05) for x, y in pts], .011, c, 'emit', 6, closed=closed)


arc = lambda x, y, r, a0, a1, n=12, ry=None: [(x + r * math.cos(math.radians(a0 + (a1 - a0) * i / n)), y + (ry or r) * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]
neon('jp_neon_gato', 'Neón de gatito', [([(-.20, .02), (-.22, .20), (-.10, .13), (.10, .13), (.22, .20), (.20, .02)] + arc(0, -.02, .20, 0, -180, 12, .17), PINK, True), (arc(-.08, .0, .02, 0, 330, 8), CY, False), (arc(.08, .0, .02, 0, 330, 8), CY, False), (arc(-.03, -.07, .03, 180, 360, 6), WHT, False), (arc(.03, -.07, .03, 180, 360, 6), WHT, False), ([(-.34, -.02), (-.24, -.04)], WHT, False), ([(.34, -.02), (.24, -.04)], WHT, False)])
neon('jp_neon_ramen', 'Neón de tazón de ramen', [([(-.26, .02), (.26, .02)] + arc(0, .02, .22, 0, -180, 12, .22), '#ff5a2a', True), ([(-.10, -.23), (.10, -.23)], '#ff5a2a', False), ([(-.16, .08), (-.12, .13), (-.18, .18), (-.14, .23)], WHT, False), ([(0, .08), (.04, .13), (-.02, .18), (.02, .23)], WHT, False), ([(.10, .05), (.32, .25)], '#ffd060', False), ([(.14, .04), (.36, .22)], '#ffd060', False)])
neon('jp_neon_estrella', 'Neón de estrella fugaz', [([(.12 + (.17 if k % 2 == 0 else .07) * math.sin(k * math.pi / 5), .02 + (.17 if k % 2 == 0 else .07) * math.cos(k * math.pi / 5)) for k in range(10)], '#ffe05a', True), ([(-.06, .04), (-.40, .10)], CY, False), ([(-.04, -.03), (-.36, -.03)], PINK, False), ([(.0, -.10), (-.28, -.16)], CY, False)])
neon('jp_neon_torii', 'Neón de torii y luna', [([(-.30, .17), (-.15, .14), (.15, .14), (.30, .17)], '#ff3a28', False), ([(-.24, .06), (.24, .06)], '#ff3a28', False), ([(-.18, .14), (-.20, -.24)], '#ff3a28', False), ([(.18, .14), (.20, -.24)], '#ff3a28', False), (arc(.33, .16, .08, 60, 300, 10), '#ffe8a0', False)])
m = new('jp_karaoke', OC, 'Equipo de karaoke', 1100, 12); m.box(1.3, .5, .42, 0, 0, 0, D, 'gloss', .01); m.box(1.2, .70, .05, 0, .56, -.10, D, 'gloss', .008); jp(m, 'q2', 1.14, .64, 0, .91, -.07, lit=True, crop=(0, 1, .25, .81)); [m.box(.26, .9, .3, a * .85, 0, -.04, D, 'gloss', .012) for a in (-1, 1)]; [m.cyl(.095, .01, a * .85, y, .115, '#3a3a44', 'rubber', 16, rot=(90, 0, 0), base=False) for a in (-1, 1) for y in (.25, .52)]; [m.cyl(.045, .01, a * .85, .74, .115, STL, 'metal', 12, rot=(90, 0, 0), base=False) for a in (-1, 1)]; m.box(1.24, .012, .012, 0, .44, .212, PINK, 'emit', 0); [m.tube([(x, .51, .12), (x + .02, .52, .30)], [.014, .017], c, 'gloss', 8) for x, c in ((-.2, PINK), (.1, CY))]; [m.sph(.032, x + .02, .525, .32, STL, 'metal', 8) for x in (-.2, .1)]
exec(open(HERE + '/japan_shops.py').read())
g = os.path.join(tempfile.mkdtemp(), 'japan.glb'); kit.export(g); subprocess.run([sys.executable, '-I', ROOT + '/tools/bake_furniture.py', g, ROOT + '/assets/models/furniture_japan.bin'], check=True)
P = ROOT + '/data/life/furniture.json'; cat = json.load(open(P))
for k in [k for k in cat if k.startswith('jp_') and k not in INFO]: del cat[k]
cat.pop('ph_joystick', None)
for k, (c, n, p, q) in INFO.items(): cat[k] = {'price': p, 'cat': c, 'name': n, 'comfort': q}
open(P, 'w').write('{\n' + ',\n'.join('  %s: %s' % (json.dumps(k), json.dumps(v, ensure_ascii=False)) for k, v in cat.items()) + '\n}\n'); print('catalogo', len(cat), 'japonesas', len(INFO))
