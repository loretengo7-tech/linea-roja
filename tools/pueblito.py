#!/usr/bin/env python3
"""Piezas de Hoshimi-cho (src/open/via_town.gd): casas, local en hilera, santuario, paso a nivel y tren. Todo propio, por codigo.
Uso: python3 tools/pueblito.py  ->  assets/anime/pueblo/pueblo.glb (tren y barrera); las casas las arma tools/pueblito_plano.py
COLOR = color (sRGB); COLOR.a: 1 opaco comun, 0,5 pared que toma el tono de la casa, 0 luz de noche. UV en metros, UV2.x = acabado (0 liso, 1 revoque, 2 ladrillo, 3 chapa, 4 teja)."""
import json, math, os, struct
import numpy as np
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + '/assets/anime/pueblo/'
MAD, MAD2, CREMA, HORM, NEGRO = '6b4431', 'a8744c', 'f3e7cf', 'b9b4ad', '2c2f3a'


def col(h, a=1.): return (*[int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)], a)


class M:
    def __init__(s): s.v, s.n, s.t, s.k, s.c, s.f, s.solid = [], [], [], [], [], [], []
    def cara(s, p, c, k=0, uv=None):
        """Poligono convexo (antihorario visto de afuera)."""
        p = np.array(p, float); n = np.cross(p[1] - p[0], p[2] - p[0]); n /= max(np.linalg.norm(n), 1e-9); a = p[1] - p[0]; a = a / max(np.linalg.norm(a), 1e-9); b = np.cross(n, a); i = len(s.v)
        if abs(n[1]) < .3: a = np.array([n[2], 0, -n[0]]); a /= np.linalg.norm(a); b = np.array([0, 1., 0])      # paredes: v hacia arriba
        for q in p: s.v.append(q); s.n.append(n); s.t.append((q @ a, -(q @ b)) if uv is None else uv); s.k.append(k); s.c.append(c if isinstance(c, tuple) else col(c))
        s.f += [(i, i + j, i + j + 1) for j in range(1, len(p) - 1)]
    def caja(s, o, t, c, k=0, sin='', techo=None):
        """o = centro de la base; t = tamaño."""
        x, y, z = o; a, h, b = t[0] / 2, t[1], t[2] / 2; q = lambda i, j, l: (x + i * a, y + j * h, z + l * b); c = c if isinstance(c, tuple) else col(c)
        L = dict(f=[q(-1, 0, 1), q(1, 0, 1), q(1, 1, 1), q(-1, 1, 1)], b=[q(1, 0, -1), q(-1, 0, -1), q(-1, 1, -1), q(1, 1, -1)], r=[q(1, 0, 1), q(1, 0, -1), q(1, 1, -1), q(1, 1, 1)], l=[q(-1, 0, -1), q(-1, 0, 1), q(-1, 1, 1), q(-1, 1, -1)], t=[q(-1, 1, 1), q(1, 1, 1), q(1, 1, -1), q(-1, 1, -1)], d=[q(-1, 0, -1), q(1, 0, -1), q(1, 0, 1), q(-1, 0, 1)])
        for e, p in L.items():
            if e not in sin: s.cara(p, techo if e == 't' and techo else c, k)
    def choque(s, o, t): s.solid.append([*map(float, o), *map(float, t)])
    def giro(s, i0, ang, o):
        """Gira en planta lo agregado desde el vertice i0 alrededor de o (para poner aberturas en otras caras)."""
        c, d = math.cos(ang), math.sin(ang)
        for i in range(i0, len(s.v)): p = s.v[i] - o; s.v[i] = o + np.array([p[0] * c + p[2] * d, p[1], -p[0] * d + p[2] * c]); n = s.n[i]; s.n[i] = np.array([n[0] * c + n[2] * d, n[1], -n[0] * d + n[2] * c])
    def cil(s, a, b, r, c, l=6, r2=None):
        a, b = np.array(a, float), np.array(b, float); d = (b - a) / np.linalg.norm(b - a); u = np.cross(d, [0, 0, 1.] if abs(d[2]) < .9 else [1., 0, 0]); u /= np.linalg.norm(u); w = np.cross(d, u); r2 = r if r2 is None else r2
        for i in range(l):
            t, t2 = math.tau * i / l, math.tau * (i + 1) / l; e, e2 = u * math.cos(t) + w * math.sin(t), u * math.cos(t2) + w * math.sin(t2); s.cara([a + e * r, a + e2 * r, b + e2 * r2, b + e * r2], c)
        s.cara([b + (u * math.cos(math.tau * i / l) + w * math.sin(math.tau * i / l)) * r2 for i in range(l)], c)


def tejado(m, x0, x1, z0, z1, y, alto, vuelo, c, borde=MAD, pared=None, k=4):
    """Dos aguas con la cumbrera a lo largo de x; tapas de los costados con el color de la pared."""
    zm = (z0 + z1) / 2; X0, X1 = x0 - vuelo * .7, x1 + vuelo * .7; m_ = alto / ((z1 - z0) / 2); yb = y - vuelo * m_; g = .13
    for s, zb in ((1, z1 + vuelo), (-1, z0 - vuelo)):
        p = [(X0, yb, zb), (X1, yb, zb), (X1, y + alto, zm), (X0, y + alto, zm)]; q = [(a, b + g, d) for a, b, d in p]
        m.cara(q if s > 0 else q[::-1], c, k); m.cara(p[::-1] if s > 0 else p, '8a6a52')
        m.caja(((X0 + X1) / 2, yb - .03, zb), (X1 - X0, g + .05, .07), borde)
        m.cil((X0, yb - .02, zb + s * .09), (X1, yb - .02, zb + s * .09), .06, '8f8a88', 4)
        for X in (X0, X1): a = [(X, yb, zb), (X, yb + g, zb), (X, y + alto + g, zm), (X, y + alto, zm)]; m.cara(a, borde); m.cara(a[::-1], borde)
    m.caja(((X0 + X1) / 2, y + alto + .05, zm), (X1 - X0 + .1, .22, .28), c, 0)
    for X in (X0, X1): m.caja((X, y + alto + .02, zm), (.16, .38, .36), c)
    if pared:
        m.cara([(x1, y, z1), (x1, y, z0), (x1, y + alto, zm)], pared, 1); m.cara([(x0, y, z0), (x0, y, z1), (x0, y + alto, zm)], pared, 1)


def alero(m, x0, x1, y, z, sale, c, cae=.45):
    m.cara([(x0, y - cae, z + sale), (x1, y - cae, z + sale), (x1, y, z), (x0, y, z)], c, 4); m.cara([(x0, y - .06, z), (x1, y - .06, z), (x1, y - cae - .06, z + sale), (x0, y - cae - .06, z + sale)], '8a6a52'); m.caja(((x0 + x1) / 2, y - cae - .10, z + sale), (x1 - x0, .13, .06), MAD)
    for x in (x0, x1): p = [(x, y, z), (x, y - cae, z + sale), (x, y - cae - .1, z + sale), (x, y - .1, z)]; m.cara(p, MAD); m.cara(p[::-1], MAD)


def ventana(m, x, y, z, w, h, marco='e9e4da', luz=True, alero_=False, reja=False, hojas=2):
    """Abertura sobre una pared que mira a +Z."""
    g = .07; vid = col('6fa0c8', 0. if luz else 1.)
    m.cara([(x - w / 2, y, z + .02), (x + w / 2, y, z + .02), (x + w / 2, y + h, z + .02), (x - w / 2, y + h, z + .02)], vid)
    m.cara([(x - w * .32, y + .05, z + .026), (x - w * .12, y + .05, z + .026), (x + w * .10, y + h - .05, z + .026), (x - w * .10, y + h - .05, z + .026)], col('b4d8ee', 0. if luz else 1.))      # reflejo pintado
    for a, b, t in ((0, -g, (w + 2 * g, g)), (0, h, (w + 2 * g, g))): m.caja((x + a, y + b, z + .035), (t[0], t[1], .10), marco, sin='b')
    for i in range(hojas + 1): m.caja((x - w / 2 + w * i / hojas, y, z + .035), (g if 0 < i < hojas else g * 1.3, h, .08), marco, sin='bdt')
    if alero_: m.caja((x, y + h + .12, z + .22), (w + .5, .07, .5), '8b5a44')
    if reja:
        for i in range(int(w / .16)): m.caja((x - w / 2 + .08 + i * .16, y + .02, z + .16), (.03, h * .5, .03), '4a4038', sin='bd')
        for q in (0, h * .5): m.caja((x, y + q, z + .16), (w + .1, .05, .05), '4a4038')


def puerta(m, x, z, y=.18, c=MAD2):
    m.caja((x, 0, z + .55), (2.0, .18, 1.1), 'c9c2b8'); m.caja((x, y, z + .03), (1.95, 2.25, .10), MAD, sin='bd')
    for i in (-1, 1):
        m.caja((x + i * .46, y + .04, z + .07), (.86, 2.1, .06), c, sin='bd')
        for j in range(3): m.cara([(x + i * .46 - .32, y + .75 + j * .44, z + .105), (x + i * .46 + .32, y + .75 + j * .44, z + .105), (x + i * .46 + .32, y + 1.13 + j * .44, z + .105), (x + i * .46 - .32, y + 1.13 + j * .44, z + .105)], col('f6e6c0', 0.))
    m.caja((x + 1.18, y + 1.45, z + .02), (.22, .34, .12), col('ffe9b0', 0.)); m.caja((x + 1.18, y + 1.0, z + .02), (.34, .16, .04), 'f5efe0'); m.caja((x - 1.2, y + .85, z + .06), (.34, .26, .16), 'c4473a')


def aire(m, x, y, z):
    m.caja((x, y, z + .20), (.80, .56, .30), 'ece9e2'); m.cara([(x - .30 + .24 * math.cos(a) + .12, y + .28 + .22 * math.sin(a), z + .356) for a in np.arange(8) * math.tau / 8], '8d9094'); m.caja((x, y - .06, z + .2), (.7, .06, .3), '77787c')


def ropa(m, x0, x1, y, z, rng):
    m.cil((x0, y, z), (x1, y, z), .025, 'd9d9d4', 4); x = x0 + .25
    while x < x1 - .5:
        w = rng.uniform(.4, .75); h = rng.uniform(.5, .95); c = rng.choice(['f4f1ea', '7fb2d8', 'f0a7b4', 'f3d27a', 'a7cfa0', 'e8e4f4', 'd9604c']); p = [(x, y - h, z + .03), (x + w, y - h + .03, z + .05), (x + w, y, z), (x, y, z)]; m.cara(p, c); m.cara(p[::-1], c); x += w + rng.uniform(.08, .3)


def casa(w, d, teja, zoc, n, balcon=True, entra=0., negocio=None):
    """Casa de dos pisos. Origen: medio del frente, a nivel del piso; frente hacia +Z."""
    m = M(); rng = np.random.RandomState(n); pared = col('ffffff', .5); h1, h2 = 2.9, 2.6; xp = -w * .22 if n % 2 else w * .22; wu = w - entra; xu = -entra / 2 if n % 2 else entra / 2; du = d - .5
    m.caja((0, 0, -d / 2), (w, .35, d), HORM, 1, 'd'); m.caja((0, .35, -d / 2), (w - .06, h1 - .35, d - .06), zoc if zoc else pared, 2 if n % 3 == 1 else 1, 'd'); m.caja((xu, h1, -d / 2 - .1), (wu, h2, du - .2), pared, 1, 'd'); m.choque((0, 0, -d / 2), (w, h1 + h2, d))
    for x in (-w / 2, w / 2): m.caja((x, .35, -.03), (.14, h1 - .35, .14), MAD, sin='d')
    m.caja((xu, h1 + h2 - .12, -d / 2 - .1), (wu + .06, .14, du - .1), MAD, sin='td'); m.caja((0, h1 - .1, -d / 2), (w + .06, .16, d + .04), MAD, sin='d')
    z = -.03; zu = -.1 - du / 2 + (du - .2) / 2 - (d - du) / 2 + .0; zu = -d / 2 - .1 + (du - .2) / 2
    if negocio is None:
        puerta(m, xp, z); alero(m, xp - 1.5, xp + 1.5, h1 - .05, z, 1.15, teja); ventana(m, -xp * 1.05, 1.0, z, min(2.2, w * .3), 1.25, reja=n % 2 == 0, alero_=n % 2 == 1)
        for i in range(3): m.caja((-xp * 1.05 - .7 + i * .7, .0, .45), (.42, .30, .34), rng.choice(['b5653f', '8f9aa0', 'd98f5a'])); m.caja((-xp * 1.05 - .7 + i * .7, .30, .45), (.46, rng.uniform(.25, .5), .38), rng.choice(['4f9a4a', '6cb04e', '3e8a55']))
    else: negocio(m, w, z, h1, teja)
    # planta alta
    if balcon:
        bw = wu * .62; bx = xu + (wu - bw) / 2 * (1 if n % 2 else -1); m.caja((bx, h1 + .02, zu + .55), (bw, .14, 1.1), 'd9d2c4')
        for q in np.arange(-bw / 2 + .06, bw / 2, .17): m.caja((bx + q, h1 + .16, zu + 1.06), (.05, .85, .04), 'efe9dc' if n % 3 else '7a5138', sin='bdt')
        m.caja((bx, h1 + 1.0, zu + 1.06), (bw + .06, .07, .09), 'efe9dc' if n % 3 else '7a5138')
        for q in (-1, 1): m.caja((bx + q * bw / 2, h1 + .16, zu + .55), (.05, .9, 1.06), 'efe9dc' if n % 3 else '7a5138')
        ventana(m, bx, h1 + .2, zu, 1.8, 1.95, marco='d8d4cc'); ropa(m, bx - bw / 2 + .1, bx + bw / 2 - .1, h1 + 2.0, zu + .75, rng); aire(m, bx + bw * .36, h1 + .22, zu)
        if n % 2 == 0: x = bx - bw * .30; m.caja((x, h1 + .55, zu + 1.10), (1.0, .56, .16), rng.choice(['f4a9b8', 'f1e3a8', 'a9cbe8']))      # futon al sol
        ventana(m, xu - (wu - 1.6) / 2 * (1 if n % 2 else -1), h1 + .9, zu, 1.0, 1.0)
    else:
        for x in (-.27, .27): ventana(m, xu + wu * x, h1 + .75, zu, 1.5, 1.2, alero_=True)
        aire(m, xu, h1 + .35, zu)
    i0 = len(m.v); xs = (-wu * .26, wu * .24)
    for x in xs: ventana(m, x, h1 + .8, 0, 1.3, 1.0, luz=n % 3 > 0, reja=n % 2 == 1)
    m.giro(i0, math.pi, np.zeros(3))
    for i in range(i0, len(m.v)): m.v[i] = m.v[i] + np.array([xu, 0, zu - (du - .2)])
    i0 = len(m.v); ventana(m, -w * .22, 1.1, 0, 1.5, .9, luz=True, reja=True); m.caja((w * .2, .35, .05), (.95, 2.05, .08), MAD2); m.caja((w * .2, 2.5, .35), (1.4, .07, .8), '8b5a44'); m.caja((w * .38, 0, .3), (.45, 1.3, .4), 'dfe3e6'); m.giro(i0, math.pi, np.zeros(3))
    for i in range(i0, len(m.v)): m.v[i] = m.v[i] + np.array([0, 0, -d + .03])
    # costados: una ventana arriba, un caño y el medidor
    for q in (1, -1):
        i0 = len(m.v); ventana(m, 0, h1 + .9, 0, 1.1, .9, luz=rng.rand() < .6); m.cil((1.9, .1, .08), (1.9, h1 + h2, .08), .045, '9a9690', 4); m.giro(i0, q * math.pi / 2, np.zeros(3)); o = np.array([xu + q * wu / 2, 0, -d * .45])
        for i in range(i0, len(m.v)): m.v[i] = m.v[i] + o
    m.caja((w / 2 + .10, .9, -1.4), (.2, .5, .34), 'c9ccd0')
    tejado(m, xu - wu / 2, xu + wu / 2, -d / 2 - .1 - (du - .2) / 2, zu, h1 + h2, 1.35 if w > 7 else 1.15, .62, teja, pared=pared)
    if entra: alero(m, (xu + wu / 2) if n % 2 else -w / 2, w / 2 if n % 2 else (xu - wu / 2), h1 + .30, -d * .5, d * .5 + .3, teja, .55); 
    m.cil((xu + wu * .3, h1 + h2 + .9, -d / 2), (xu + wu * .3, h1 + h2 + 3.0, -d / 2), .025, '8a8d92', 4)
    for i in range(4): m.caja((xu + wu * .3, h1 + h2 + 2.3 + i * .16, -d / 2), (.9 - i * .14, .025, .025), '8a8d92')
    return m


def tienda(toldo, noren, letrero):
    def f(m, w, z, h1, teja):
        m.caja((0, .1, z + .02), (w - .5, h1 - .55, .08), MAD, sin='bd')
        for i in range(4): x = (-1.5 + i) * (w - .8) / 4; m.caja((x, .15, z + .07), ((w - .8) / 4 - .06, 2.15, .05), MAD2, sin='bd'); m.cara([(x - .5, .75, z + .101), (x + .5, .75, z + .101), (x + .5, 2.15, z + .101), (x - .5, 2.15, z + .101)], col('ffe2a8', 0.))
        for i in range(5): x = (-2 + i) * .52; p = [(x - .24, 1.55, z + .45), (x + .24, 1.55, z + .47), (x + .24, 2.15, z + .40), (x - .24, 2.15, z + .40)]; m.cara(p, noren); m.cara(p[::-1], noren)
        m.cil((-1.45, 2.17, z + .40), (1.45, 2.17, z + .40), .025, MAD, 4); n = 10
        for i in range(n): a, b = -w / 2 + .1 + (w - .2) * i / n, -w / 2 + .1 + (w - .2) * (i + 1) / n; p = [(a, 2.35, z + 1.35), (b, 2.35, z + 1.35), (b, 2.8, z + .05), (a, 2.8, z + .05)]; c = toldo if i % 2 else 'f6f1e6'; m.cara(p, c); m.cara(p[::-1], c); m.cara([(a, 2.17, z + 1.36), (b, 2.17, z + 1.36), (b, 2.35, z + 1.35), (a, 2.35, z + 1.35)], c)
        m.caja((0, h1 + .1, z + .10), (w * .8, .8, .14), letrero)
        for x in (-w / 2 + .5, w / 2 - .5): m.cil((x, 1.5, z + .8), (x, 2.0, z + .8), .17, col('e2422e', 0.), 8); m.caja((x, 2.0, z + .8), (.2, .06, .2), NEGRO)
        m.caja((-w / 2 + .9, 0, .75), (.9, .42, .5), MAD2); m.caja((-w / 2 + .9, .42, .75), (.8, .16, .42), 'e8913a')
    return f


def hilera(n=4, paso=11., W=9., D=11.):
    """Hilera de locales con vivienda arriba: el hueco de cada uno lo cierra la vidriera del juego (ViaTown)."""
    m = M(); L = n * paso; T = ['3d5a80', 'a4493d', '4a6b57', '7a4e3a']; U = ['f2dfc4', 'e9c7bd', 'cfdcd6', 'f4ecd8']
    for i in range(n + 1): x = -L / 2 + i * paso; w = 2. if 0 < i < n else 1.; x += .5 if i == 0 else -.5 if i == n else 0; m.caja((x, 0, -D / 2), (w, 4.6, D), 'c9b8a4', 1, 'd'); m.choque((x, 0, -D / 2), (w, 4.6, D))
    m.caja((0, 4.5, -D / 2), (L, .5, D), 'c9b8a4', 1); m.choque((0, 4.5, -D / 2), (L, 5.4, D)); m.caja((0, 0, -D - .15), (L, 8, .3), 'c9b8a4', 1, 'd'); m.choque((0, 0, -D - .15), (L, 8, .3))
    for i in range(n):
        x = (i - (n - 1) / 2) * paso; m.caja((x, 5.0, -D / 2 - .4), (paso - .05, 2.7, D - 1.2), U[i], 1, 'd'); z = -1.0; alero(m, x - paso / 2, x + paso / 2, 5.45, z + .6, 1.5, T[i], .55)
        for q in (-3.2, 0, 3.2): ventana(m, x + q, 5.75, z, 1.9, 1.35, marco=MAD if i % 2 else 'e9e4da', reja=i % 2 == 0)
        aire(m, x + 1.7, 5.6, z); tejado(m, x - paso / 2 + .02, x + paso / 2 - .02, -D + .2, z, 7.7, 1.7 + .3 * (i % 2), .5, T[i], pared=col(U[i]))
    return m


def muro(l=3.0):
    m = M(); m.caja((0, 0, 0), (l, 1.45, .16), 'c6c0b6', 2); m.caja((0, 1.45, 0), (l, .10, .26), 'a9a49b'); m.caja((-l / 2 + .1, 0, 0), (.24, 1.6, .24), 'b3ada3')
    for x in (-.5, .7): m.cara([(x - .19, .85, .085), (x + .19, .85, .085), (x + .19, 1.23, .085), (x - .19, 1.23, .085)], '8a857c')
    m.choque((0, 0, 0), (l, 1.5, .2)); return m


def torii():
    m = M(); c = 'd8402c'
    for x in (-1.9, 1.9): m.cil((x * 1.04, 0, 0), (x * .96, 4.1, 0), .21, c, 10, .17); m.cil((x * 1.04, 0, 0), (x * 1.04, .5, 0), .27, NEGRO, 10); m.choque((x, 0, 0), (.5, 4, .5))
    m.caja((0, 3.25, 0), (4.9, .28, .22), c); m.caja((0, 4.05, 0), (5.3, .28, .30), c); N = 8
    for i in range(N): a, b = -3.1 + 6.2 * i / N, -3.1 + 6.2 * (i + 1) / N; y = lambda x: 4.33 + .034 * x * x; m.caja(((a + b) / 2, (y(a) + y(b)) / 2, 0), (b - a + .03, .26, .42), NEGRO)
    m.caja((0, 3.53, .02), (.55, .55, .12), '3c4a6a'); m.cil((-1.8, 3.05, .1), (1.8, 3.05, .1), .07, 'e9dcae', 6)
    for x in (-1.1, 0, 1.1): m.cara([(x - .12, 2.45, .12), (x + .12, 2.45, .12), (x + .1, 3.0, .12), (x - .1, 3.0, .12)], 'fbfbf6'); m.cara([(x + .12, 2.45, .11), (x - .12, 2.45, .11), (x - .1, 3.0, .11), (x + .1, 3.0, .11)], 'fbfbf6')
    return m


def santuario():
    m = M(); m.caja((0, 0, -3), (8, .7, 7), 'b8b2a8', 2); m.choque((0, 0, -3), (8, .7, 7))
    for i in range(3): m.caja((0, 0, .5 + .35 * (3 - i)), (3.2, .175 * (i + 1) + .0, .36), 'cfc8bc')
    m.caja((0, .7, -3.6), (5.4, 2.7, 4.2), 'f4ead6', 1); m.choque((0, 0, -3.6), (5.4, 4, 4.2))
    for x in (-2.7, -.9, .9, 2.7): m.cil((x, .7, -.6), (x, 3.4, -.6), .13, 'c93a2a', 8); m.cil((x, .7, -1.45), (x, 3.4, -1.45), .13, 'c93a2a', 8)
    m.caja((0, 3.3, -.6), (6.0, .22, .24), 'c93a2a'); m.caja((0, 1.0, -1.42), (1.7, 2.0, .1), MAD); m.cara([(-.7, 1.1, -1.36), (.7, 1.1, -1.36), (.7, 2.9, -1.36), (-.7, 2.9, -1.36)], col('ffd98a', 0.))
    m.caja((0, .7, -.1), (1.3, .75, .55), MAD2); m.cil((0, 1.6, -.35), (0, 3.2, -.35), .05, 'd8402c', 6); m.cil((0, 3.0, -.35), (0, 3.28, -.35), .17, 'd9a93a', 8)
    for x in (-3.2, 3.2):
        m.cil((x, 0, 2.6), (x, 1.1, 2.6), .16, 'aaa59b', 8); m.caja((x, 1.1, 2.6), (.55, .5, .55), col('ffe3a0', 0.)); m.caja((x, 1.6, 2.6), (.95, .16, .95), '8f8a82'); m.caja((x, 0, 2.6), (.7, .22, .7), '9a958c'); m.choque((x, 0, 2.6), (.6, 1.8, .6))
    for a in np.arange(-3.6, 3.7, .24): m.caja((a, .7, .35), (.05, .55, .05), 'c93a2a', sin='d') if abs(a) > 1.7 else None
    tejado(m, -3.1, 3.1, -6.0, -.4, 3.5, 2.1, 1.1, '40545c', pared=col('f4ead6'))
    for x in (-3.8, 3.8):
        for q in (-1, 1): m.cil((x, 5.5, -3.2), (x, 6.7, -3.2 + q * .75), .06, 'd9a93a', 5)
    return m


def barrera():
    """Paso a nivel: poste con aspas y dos focos (los prende el sombreador con `aviso`: COLOR.a = 0,25)."""
    m = M()
    for i in range(6): m.cil((0, i * .55, 0), (0, (i + 1) * .55, 0), .07, 'f2c21c' if i % 2 else NEGRO, 8)
    for q in (1, -1):
        for i in range(6): a = (i / 6 - .5) * 1.7; b = a + 1.7 / 6; m.cil((a, 3.05 + a * q * .75, .09), (b, 3.05 + b * q * .75, .09), .07, 'f2c21c' if i % 2 else NEGRO, 4)
    m.caja((0, 2.12, .05), (1.1, .16, .12), NEGRO)
    for i, x in enumerate((-.38, .38)): m.cil((x, 2.2, .02), (x, 2.2, .12), .23, NEGRO, 12); m.cil((x, 2.2, .12), (x, 2.2, .15), .15, col(['c02018', 'c02018'][i], .25 if i else .3), 10)
    m.caja((.05, .0, -.35), (.5, 1.15, .45), 'e8e4d8'); m.choque((0, 0, 0), (.5, 3, .7)); return m


def pluma(l=4.2):
    m = M(); n = 10
    for i in range(n): m.cil((l * i / n, 0, 0), (l * (i + 1) / n, 0, 0), .045, 'f2c21c' if i % 2 else NEGRO, 5)
    m.caja((-.5, -.14, 0), (.5, .28, .16), NEGRO); return m


def espejo():
    m = M(); m.cil((0, 0, 0), (0, 2.9, 0), .045, 'e8842a', 6); m.cil((0, 2.75, .05), (0, 2.75, .13), .42, 'e8842a', 16); m.cil((0, 2.75, .13), (0, 2.75, .15), .36, 'a9cfe4', 16); m.caja((0, 3.18, .14), (.9, .05, .3), 'e8842a'); return m


def vagon():
    """Coche del trencito local: crema y verde, trompa redondeada a cada lado del convoy. Largo 13 m a lo largo de x."""
    m = M(); L, w = 13., 1.25; V, C = '2f7d5c', 'f3e8c8'
    for z in (1, -1):
        def p(a, b, y0, y1, c, k=0, e=0.):
            q = [(a, y0, z * (w + e)), (b, y0, z * (w + e)), (b, y1, z * (w + e)), (a, y1, z * (w + e))]; m.cara(q if z > 0 else q[::-1], c, k)
        p(-L / 2, L / 2, .75, 1.75, V); p(-L / 2, L / 2, 1.75, 1.85, 'e8b23a'); p(-L / 2, L / 2, 1.85, 3.2, C); p(-L / 2, L / 2, 3.2, 3.35, V)
        for i in range(7): x = -4.6 + i * 1.53; p(x - .55, x + .55, 1.98, 2.95, col('9ccbe6', 0.), e=.01); 
        for x in (-5.75, 5.75): p(x - .45, x + .45, .85, 3.05, '3b8a68', e=.012); p(x - .28, x + .28, 1.95, 2.85, col('9ccbe6', 0.), e=.02)
    for x in (1, -1):
        q = [(x * L / 2, .75, w), (x * L / 2, .75, -w), (x * L / 2, 3.35, -w), (x * L / 2, 3.35, w)]; m.cara(q if x > 0 else q[::-1], V); q = [(x * (L / 2 + .01), 1.95, w * .8), (x * (L / 2 + .01), 1.95, -w * .8), (x * (L / 2 + .01), 2.95, -w * .8), (x * (L / 2 + .01), 2.95, w * .8)]; m.cara(q if x > 0 else q[::-1], '39536b')
        for z in (-.8, .8): m.caja((x * (L / 2 + .02), 1.25, z), (.1, .26, .3), col('fff1c4', 0.))
    N = 6
    for i in range(N): a, b = math.pi * i / N, math.pi * (i + 1) / N; m.cara([(L / 2, 3.35 + .45 * math.sin(a), w * math.cos(a)), (L / 2, 3.35 + .45 * math.sin(b), w * math.cos(b)), (-L / 2, 3.35 + .45 * math.sin(b), w * math.cos(b)), (-L / 2, 3.35 + .45 * math.sin(a), w * math.cos(a))], '8d9698')
    for x in (1, -1): q = [(x * L / 2, 3.35 + .45 * math.sin(math.pi * i / N), w * math.cos(math.pi * i / N)) for i in range(N + 1)]; m.cara(q if x < 0 else q[::-1], '8d9698')
    m.caja((0, .35, 0), (L - 1, .42, 2.1), '33363c')
    for x in (-4.4, -2.9, 2.9, 4.4):
        for z in (-.75, .75): m.cil((x, .38, z - .06), (x, .38, z + .06), .38, '55585e', 12)
    for x in (-2, 1.5): m.caja((x, 3.75, 0), (1.9, .28, 1.2), 'a7aeb0')
    return m


def rieles(l=4.0):
    m = M(); m.cara([(-l / 2, .02, 1.7), (l / 2, .02, 1.7), (l / 2, .02, -1.7), (-l / 2, .02, -1.7)], '8c7d6e', 1)
    for i in range(6): m.caja((-l / 2 + .33 + i * l / 6, .02, 0), (.22, .09, 2.1), '6f5a48', sin='d')
    for z in (-.53, .53): m.caja((0, .10, z), (l, .11, .07), 'a89c94', sin='d')
    return m


def guardar(p, mallas):
    B = bytearray(); j = dict(asset=dict(version='2.0'), scene=0, scenes=[dict(nodes=list(range(len(mallas))))], nodes=[], meshes=[], materials=[dict(name='pueblo')], accessors=[], bufferViews=[])
    def put(a, kind, ct, tg):
        while len(B) % 4: B.append(0)
        j['bufferViews'].append(dict(buffer=0, byteOffset=len(B), byteLength=a.nbytes, target=tg)); B.extend(a.tobytes()); d = dict(bufferView=len(j['bufferViews']) - 1, componentType=ct, count=len(a), type=kind)
        if kind == 'VEC3': d['min'] = a.min(0).tolist(); d['max'] = a.max(0).tolist()
        j['accessors'].append(d); return len(j['accessors']) - 1
    for id, m in mallas.items():
        f = lambda a: np.ascontiguousarray(a, '<f4'); k = np.array(m.k, float); F = np.array(m.f)[:, ::1]
        at = dict(POSITION=put(f(m.v), 'VEC3', 5126, 34962), NORMAL=put(f(m.n), 'VEC3', 5126, 34962), TEXCOORD_0=put(f(m.t), 'VEC2', 5126, 34962), TEXCOORD_1=put(f(k if k.ndim == 2 else np.c_[k, k * 0]), 'VEC2', 5126, 34962), COLOR_0=put(f(m.c), 'VEC4', 5126, 34962))
        j['meshes'].append(dict(name=id, primitives=[dict(attributes=at, indices=put(np.array(F, '<u4').ravel(), 'SCALAR', 5125, 34963), material=0)])); j['nodes'].append(dict(name=id, mesh=len(j['meshes']) - 1)); print('%-11s %5d tri' % (id, len(m.f)))
    while len(B) % 4: B.append(0)
    j['buffers'] = [dict(byteLength=len(B))]; h = json.dumps(j, separators=(',', ':')).encode(); h += b' ' * (-len(h) % 4)
    open(p, 'wb').write(b'glTF' + struct.pack('<II', 2, 28 + len(h) + len(B)) + struct.pack('<I', len(h)) + b'JSON' + h + struct.pack('<I', len(B)) + b'BIN\0' + bytes(B))


if __name__ == '__main__':
    P = dict(vagon=vagon(), pluma=pluma())      # lo que se mueve; el resto lo coloca pueblito_plano.py
    os.makedirs(R, exist_ok=True); guardar(R + 'pueblo.glb', P)
