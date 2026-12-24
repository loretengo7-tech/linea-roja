#!/usr/bin/env python3
"""Arma Hoshimi-cho (星見町) con las piezas de tools/pueblito.py: plano, piso, casas, postes, cables, paso a nivel, santuario y costanera.
Uso: python3 tools/pueblito_plano.py   (antes: pueblito_modelos.py)   ->  assets/anime/pueblo/{hoshimi.glb, hoshimi.json}
Coordenadas locales: x este, z sur, origen en ViaTown.O. Cada celda de 40 m es una sola malla: c_<i>_<j> de cerca y l_<i>_<j> (solo caras grandes) de lejos.
COLOR.a = 1 opaco, 0 luz de noche. UV2 = (acabado, semilla de la casa). Acabados de piso: 5 asfalto, 6 losas, 7 pasto, 8 pintura, 9 grava."""
import json, math, os, sys
import numpy as np
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), 'estilo'))
from pueblito import *
from leer_glb import leer
X0, X1, Z1, CEL = -84., 112., 118., 40.
TONOS = ['f3dcae', 'eebba4', 'b9d3e6', 'efe4cc', 'f0cf8e', 'c6dcae', 'dfc0dc', 'f7ecd2', 'e2b584']
CASAS = dict(casa_0=lambda: casa(8.4, 8.5, '3f5f86', None, 0), casa_1=lambda: casa(9.2, 8.8, '3a3f4c', 'b0775a', 1, entra=2.2), casa_2=lambda: casa(7.6, 9.2, 'a5523e', None, 2, balcon=False), casa_3=lambda: casa(9.0, 9.0, '4d6f62', '8a6248', 3), casa_4=lambda: casa(6.6, 8.6, '45506a', 'd9cdb8', 4), casa_5=lambda: casa(10, 8.6, '54484e', None, 5, entra=2.6))
TIENDAS = dict(tienda_0=lambda: casa(7.8, 8.6, '3f5f86', None, 6, balcon=False, negocio=tienda('d8483a', '2f4c8a', '7a4a30')), tienda_1=lambda: casa(8.6, 8.6, '8f4a3c', None, 7, negocio=tienda('4a8a5c', 'c23a34', '3c4a6a')), tienda_2=lambda: casa(7.0, 9.0, '4d6f62', None, 8, balcon=False, negocio=tienda('3d79b8', '6a3a7a', 'e0b04a')))
ANCHO = dict(casa_0=8.4, casa_1=9.2, casa_2=7.6, casa_3=9., casa_4=6.6, casa_5=10., tienda_0=7.8, tienda_1=8.6, tienda_2=7.)
_h = {}
celdas, solidos, luces, arboles, carteles, sendas, marcas = {}, [], [], [], [], [], {}
rng = np.random.RandomState(12)


def pieza(id):
    if id not in _h: _h[id] = {**CASAS, **TIENDAS}[id]()
    return _h[id]


def poner(m, x, z, giro=0., tono='f4e6cc', y=0., esc=1.):
    """Suma una copia de la malla a la celda que le toca."""
    c, s = math.cos(giro), math.sin(giro); V = np.array(m.v, float) * esc; N = np.array(m.n, float); R = lambda a: np.c_[a[:, 0] * c + a[:, 2] * s, a[:, 1], -a[:, 0] * s + a[:, 2] * c]
    C = np.array(m.c, float); q = (C[:, 3] > .42) & (C[:, 3] < .6); C[q] = col(tono); se = rng.rand() * .9 + .05
    celdas.setdefault((int((x - X0) // CEL), int(max(z, 0) // CEL)), []).append((R(V) + [x, y, z], R(N), np.array(m.t, float), np.c_[np.array(m.k, float), np.full(len(V), se)], C, np.array(m.f)))
    for b in m.solid: p = np.array(b[:3]) * esc; solidos.append([round(v, 3) for v in (x + p[0] * c + p[2] * s, y + p[1], z - p[0] * s + p[2] * c, b[3] * esc, b[4] * esc, b[5] * esc, giro)])


def piso(x0, z0, x1, z1, c, k, y=0.):
    """Parte el rectangulo por celdas para que cada una se dibuje sola."""
    xs = [x0, *[X0 + i * CEL for i in range(1, 6) if x0 < X0 + i * CEL < x1], x1]; zs = [z0, *[j * CEL for j in range(1, 4) if z0 < j * CEL < z1], z1]
    for a, b in zip(xs, xs[1:]):
        for d, e in zip(zs, zs[1:]): m = M(); u, v = (a + b) / 2, (d + e) / 2; m.cara([(a - u, 0, e - v), (b - u, 0, e - v), (b - u, 0, d - v), (a - u, 0, d - v)], c, k); m.t = [(q[0] + u, q[2] + v) for q in m.v]; poner(m, u, v, y=y)


def caja(x, y, z, t, c, k=0, solido=False, sin='d'): m = M(); m.caja((0, 0, 0), t, c, k, sin); (m.choque((0, 0, 0), t) if solido else None); poner(m, x, z, y=y)
def libre(x, l, no): return all(x + l <= a or x >= b for a, b in no)


# ---------------------------------------------------------------- piso
ASF, LOSA, PASTO, GRAVA, BLANCO = '94909a', 'd2c6b4', '7fb35c', 'd9ccb2', 'f4f1ea'
CX, CZ0, CZ1 = -30., 55.4, 73.3              # callecita de colores: hueco en el piso (el modelo trae su canal)
CW = 6.5
piso(X0, 0, X1, 4.4, GRAVA, 9); piso(X0, 4.4, X1, 11.6, 'b8a98f', 9, -.03); piso(X0, 11.6, X1, 16.4, PASTO, 7)
for a, b in ((X0, -3), (3, 82)): piso(a, 16.4, b, 26, LOSA, 6); piso(a, 30, b, 49.5, LOSA, 6); piso(a, 78, b, 98, LOSA, 6)
piso(3, 54.5, 82, 74, LOSA, 6); piso(X0, 54.5, CX - CW, 74, LOSA, 6); piso(CX + CW, 54.5, -3, 74, LOSA, 6); piso(CX - CW, 54.5, CX + CW, CZ0, ASF, 5); piso(CX - CW, CZ1, CX + CW, 74, ASF, 5)
piso(-3, 0, 3, 98, ASF, 5, .005)
for z0, z1 in ((26, 30), (49.5, 54.5), (74, 78)): piso(X0, z0, -3, z1, ASF, 5); piso(3, z0, 82, z1, ASF, 5)
piso(X0, 98, X1, 104, LOSA, 6); piso(X0, 104, X1, 110, PASTO, 7); piso(X0, 110, X1, Z1, LOSA, 6)
piso(82, 16.4, X1, 98, GRAVA, 9); piso(82, 50.4, 92, 53.6, LOSA, 6, .02)
for x in (-2.75, 2.75):      # franjas blancas de borde, cortadas en los cruces
    for z0, z1 in ((14, 26), (30, 49.5), (54.5, 74), (78, 97.5)): piso(x - .07, z0, x + .07, z1, BLANCO, 8, .02)
for z0, z1 in ((26, 30), (49.5, 54.5), (74, 78)):
    for z in (z0 + .3, z1 - .3): piso(X0, z - .06, -3.2, z + .06, BLANCO, 8, .015); piso(3.2, z - .06, 82, z + .06, BLANCO, 8, .015)
for z in (3.6, 12.6): piso(-2.7, z - .15, 2.7, z + .15, BLANCO, 8, .02)
for i in range(6): piso(-2.6 + i * .95, 94.5, -2.1 + i * .95, 97.6, BLANCO, 8, .02)
solidos += [[(X0 + X1) / 2, -1., 27.7, X1 - X0, 1., 55.4, 0.], [(X0 + X1) / 2, -1., (CZ1 + Z1) / 2, X1 - X0, 1., Z1 - CZ1, 0.], [(X0 + CX - CW) / 2, -1., (CZ0 + CZ1) / 2, CX - CW - X0, 1., CZ1 - CZ0, 0.], [(X1 + CX + CW) / 2, -1., (CZ0 + CZ1) / 2, X1 - CX - CW, 1., CZ1 - CZ0, 0.]]
HY = -.80; g = HY                              # fondo y paredes del hueco
for a, b, n in (((CX - CW, CZ0), (CX - CW, CZ1), 1), ((CX + CW, CZ1), (CX + CW, CZ0), 1), ((CX + CW, CZ0), (CX - CW, CZ0), 1), ((CX - CW, CZ1), (CX + CW, CZ1), 1)):
    m = M(); m.cara([(a[0] - CX, g - .1, a[1] - 60), (b[0] - CX, g - .1, b[1] - 60), (b[0] - CX, 0, b[1] - 60), (a[0] - CX, 0, a[1] - 60)][::-1], 'a8a096', 2); poner(m, CX, 60)
piso(CX - CW, CZ0, CX + CW, CZ1, 'b5a28e', 2, g - .02)

# callecita: piso y paredes invisibles sacados del modelo (pasillo libre por franja de 90 cm)
P, _, _, _ = leer(R + 'callecita.glb'); A = np.concatenate([p[2][p[5]].mean(1) for p in P]); S = np.concatenate([p[2][p[5]].ravel().reshape(-1, 3) for p in P]); perfil = []
for i in range(20):
    z = -8.94 + .894 * (i + .5); q = S[abs(S[:, 2] - z) < .5]; f = q[(abs(q[:, 0] - .1) < .45) & (q[:, 1] < 2.0)][:, 1]; y = float(np.percentile(f, 80)) + HY if len(f) else 0.
    w = q[(q[:, 1] > y - HY + .5) & (q[:, 1] < y - HY + 1.7)][:, 0]; l = w[w < 0].max() if (w < 0).any() else -1.6; r = w[w > .2].min() if (w > .2).any() else 1.6; perfil.append([z, y, max(min(l, -.75), -2.2), min(max(r, .85), 2.2)])
for i, (z, y, l, r) in enumerate(perfil):
    zz = z + (CZ0 + CZ1) / 2; ys = [perfil[k][1] for k in (max(i - 1, 0), i, min(i + 1, 19))]; y = sum(ys) / 3; perfil[i].append(y); solidos.append([CX, round(y - 1, 3), round(zz, 3), 4.6, 1., .95, 0.])
    for a, b in ((-CW, l), (r, CW)): solidos.append([round(CX + (a + b) / 2, 3), HY, round(zz, 3), round(b - a, 3), 9., .9, 0.])

# ---------------------------------------------------------------- casas en hilera
FILAS = [(25.6, 0, [], 'n'), (30.4, math.pi, [(-52, -4), (3.5, 15.2)], 'd'), (49.2, 0, [(-50, -4), (3.5, 24.6)], 'b'), (54.8, math.pi, [(CX - CW - .3, CX + CW + .3)], 'b'), (73.7, 0, [(CX - CW - .3, CX + CW + .3), (40, 53)], 'c'), (78.3, math.pi, [], 'c'), (97., 0, [], 'p')]
ids = list(CASAS); prev = None
for f, (z, giro, no, nom) in enumerate(FILAS):
    for lado in (-1, 1):
        x = 4.2; fin = 82 if lado < 0 else 80.5; k = 0
        while x < fin - 6.6:
            opc = list(TIENDAS) if (k == 0 and nom in 'nbc') or (nom == 'b' and k == 3) else ids; id = opc[rng.randint(len(opc))]
            if id == prev: continue
            w = ANCHO[id]; a, b = (x, x + w) if lado > 0 else (-x - w, -x)
            if not libre(a, w, no): x += .4; continue
            if b > 80.6 or a < X0 + .5: break
            prev = id; poner(pieza(id), (a + b) / 2, z, giro, TONOS[rng.randint(len(TONOS))]); k += 1; hu = rng.uniform(1.25, 2.1); c = (b + hu / 2) if lado > 0 else (a - hu / 2); s = 1 if giro == 0 else -1
            m = M(); m.caja((0, 0, 0), (hu, 1.5, .16), 'c6c0b6', 2, 'd'); m.caja((0, 1.5, 0), (hu, .1, .28), 'a9a49b'); m.choque((0, 0, 0), (hu, 2.6, .2)); poner(m, c, z - s * .5)
            if rng.rand() < .55: m = M(); h = rng.uniform(1.9, 2.6); m.caja((0, .2, 0), (hu * .8, h, .9), ['5fa04c', '4d8f55', '7bb354'][rng.randint(3)], 7); poner(m, c, z - s * 1.4)
            x += w + hu
hil = hilera(); poner(hil, -27, 49.2); marcas['hilera'] = [-27., 49.2]

# ---------------------------------------------------------------- plazita, detras de los locales
piso(-51, 30.6, -5, 37.6, PASTO, 7, .02); piso(-30, 30.0, -26, 37.6, GRAVA, 9, .03); caja(-28, 0, 38.0, (46, 2.0, .2), 'c6c0b6', 2, True)
for x in (-49, -41, -34, -21, -14, -7.5): arboles.append(['sakura', x, 34.6 + rng.uniform(-.8, .8), rng.uniform(.62, .8)])
m = M()                                       # hamacas y tobogan
for x in (-1.6, 1.6): m.cil((x, 0, -.8), (x, 2.3, 0), .05, 'e0503a', 6); m.cil((x, 0, .8), (x, 2.3, 0), .05, 'e0503a', 6)
m.cil((-1.6, 2.3, 0), (1.6, 2.3, 0), .05, 'e0503a', 6)
for x in (-.7, .7): m.caja((x, .5, 0), (.5, .05, .25), '3d79b8'); m.cil((x - .22, .5, 0), (x - .22, 2.3, 0), .015, '77787c', 4); m.cil((x + .22, .5, 0), (x + .22, 2.3, 0), .015, '77787c', 4)
m.choque((0, 0, 0), (3.4, 2.3, .4)); poner(m, -37.5, 34.4)
m = M(); m.caja((0, 0, -1.2), (.9, 1.7, .9), 'f2c21c'); m.cara([(-.4, 1.7, -.75), (-.4, .15, 2.2), (.4, .15, 2.2), (.4, 1.7, -.75)], '5fb6d8'); m.caja((0, 1.7, -1.6), (.9, .7, .06), 'e0503a')
for x in (-.42, .42): m.caja((x, .0, .4), (.06, 1.0, 1.2), 'e0503a')
m.choque((0, 0, 0), (1, 1.7, 3)); poner(m, -18, 34.2)


def banco(x, z, giro=0.):
    m = M(); [m.caja((q, 0, 0), (.08, .42, .45), '55585e') for q in (-.7, .7)]; [m.caja((0, .42, -.18 + i * .18), (1.7, .05, .14), MAD2) for i in range(3)]; m.caja((0, .7, -.27), (1.7, .28, .05), MAD2); m.choque((0, 0, 0), (1.7, .45, .5)); poner(m, x, z, giro); marcas.setdefault('bancos', []).append([x, z, giro])


for x in (-45, -24.5, -10.5): banco(x, 31.3, math.pi)

# ---------------------------------------------------------------- costanera
for x in np.arange(X0 + 5, X1 - 2, 9.4): arboles.append(['sakura', float(x), 107. + rng.uniform(-.8, .8), rng.uniform(.85, 1.15)])
for x in np.arange(X0 + 10, X1 - 5, 18.8): banco(float(x), 111.4)
def muralla(x0, z0, x1, z1):
    h = x1 - x0 > z1 - z0; n = max(1, round(max(x1 - x0, z1 - z0) / CEL))
    for i in range(n): a, b = i / n, (i + 1) / n; u0, u1, v0, v1 = (x0 + (x1 - x0) * a, x0 + (x1 - x0) * b, z0, z1) if h else (x0, x1, z0 + (z1 - z0) * a, z0 + (z1 - z0) * b); caja((u0 + u1) / 2, -10.4, (v0 + v1) / 2, (u1 - u0, 11.2, v1 - v0), 'c4beb4', 2, True)
muralla(X0, Z1 - .5, X1, Z1); muralla(X0, 0, X0 + .5, Z1 - .5); muralla(X1 - .5, 0, X1, Z1 - .5)

# ---------------------------------------------------------------- vias, bocas de tunel, andencito y cercos
r_ = rieles()
for x in np.arange(X0 + 2, X1, 4): poner(r_, float(x), 8., y=-.03)
piso(-3, 5.4, 3, 10.6, 'a9a3a6', 5, .10)
for x, s in ((X0 + 5, 1), (X1 - 5, -1)):
    m = M(); m.caja((0, 4.6, 0), (10, 1.2, 7), 'b9b2a6', 2); [m.caja((0, 0, q * 2.9), (10, 4.6, 1.2), 'b9b2a6', 2) for q in (-1, 1)]; m.caja((s * 5.1, 4.5, 0), (.3, 1.5, 7.4), 'd2cabc'); [m.caja((s * 5.1, 0, q * 2.7), (.3, 4.5, .9), 'd2cabc') for q in (-1, 1)]; m.caja((-s * 4.9, 0, 0), (.1, 4.6, 4.6), '14161c'); q = [(s * 4.0, 0, 2.31), (s * 4.0, 0, -2.31), (s * 4.0, 4.6, -2.31), (s * 4.0, 4.6, 2.31)]; m.cara(q if s > 0 else q[::-1], '14161c')
    m.choque((0, 0, 0), (10.2, 5.8, 7)); poner(m, x, 8.); arb = rng.uniform(.6, .8); arboles += [['broad_a', x + 2, 13.8, arb], ['bush_a', x - 3, 13.4, 1.]]
def cerco(x0, x1, z):
    n = max(1, round((x1 - x0) / 20)); L = (x1 - x0) / n
    for i in range(n):
        m = M(); [m.caja((-L / 2 + .5 + q, 0, 0), (.06, 1.15, .06), 'e9ecea', sin='d') for q in np.arange(0, L - .4, 1.0)]; [m.caja((0, h, 0), (L, .06, .05), 'e9ecea') for h in (.45, 1.05)]; m.choque((0, 0, 0), (L, 1.6, .15)); poner(m, x0 + L * (i + .5), z)
cerco(X0 + 10, -4.2, 4.6); cerco(4.2, X1 - 10, 4.6); cerco(X0 + 10, -41, 11.4); cerco(-11, -4.2, 11.4); cerco(4.2, X1 - 10, 11.4)
m = M(); m.caja((0, 0, 0), (30, .95, 3.4), 'c9c2b6', 2); m.caja((0, .95, -1.35), (30, .02, .35), 'f2c21c'); m.choque((0, 0, 0), (30, .95, 3.4))
for x in (-6, 0, 6): m.cil((x, .95, 1.1), (x, 3.7, 1.1), .08, '2f7d5c', 6)
m.caja((0, .95, 1.45), (12.6, 2.6, .1), 'f3e8c8', 1); m.choque((0, .95, 1.45), (12.6, 2.6, .1)); m.cara([(-7, 3.65, -.9), (7, 3.65, -.9), (7, 4.1, 1.9), (-7, 4.1, 1.9)][::-1], '3f5f86', 4); m.cara([(-7, 3.6, -.9), (7, 3.6, -.9), (7, 4.05, 1.9), (-7, 4.05, 1.9)], 'c9b8a4'); m.caja((0, 1.4, 1.1), (8, .08, .5), MAD2)
for x in (-9.5, 9.5): m.cil((x - 1, .95, .9), (x - 1, 3.0, .9), .05, NEGRO, 5); m.cil((x + 1, .95, .9), (x + 1, 3.0, .9), .05, NEGRO, 5); m.caja((x, 2.2, .9), (2.3, .85, .1), 'f7f5ee'); m.caja((x, 2.2, .85), (2.3, .16, .02), '2f7d5c')
poner(m, -26, 13.2); marcas['anden'] = [-26., 13.2]
for i in range(6): caja(-10.7 + i * .35, 0, 13.4, (.36, .95 - i * .158, 2.6), 'c9c2b6', 2)
marcas['rampa'] = [-9.8, 13.4]
b_ = barrera()
for x, z, g_ in ((-3.7, 3.9, math.pi), (3.7, 12.2, 0.)): poner(b_, x, z, g_)
marcas['plumas'] = [[-3.7, 3.9], [3.7, 12.2]]

m = M()                                       # porton de entrada: el cartel lo escribe ViaTown
for x in (-4.6, 4.6): m.cil((x, 0, 0), (x, 6.6, 0), .16, 'c93a2a', 8); m.cil((x, 0, 0), (x, .5, 0), .24, NEGRO, 8); m.choque((x, 0, 0), (.4, 5, .4))
m.caja((0, 5.2, 0), (10.4, .18, .2), 'c93a2a'); m.caja((0, 5.38, 0), (8.6, 1.05, .16), '7a4a30'); m.caja((0, 6.43, 0), (11.2, .2, .34), 'c93a2a'); m.caja((0, 6.63, 0), (11.8, .14, .5), NEGRO)
for x in (-3.6, -1.8, 0, 1.8, 3.6): m.cil((x, 4.55, 0), (x, 5.05, 0), .17, col('e2422e', 0.), 8); m.caja((x, 5.05, 0), (.2, .06, .2), NEGRO)
poner(m, 0, 1.2)

# ---------------------------------------------------------------- santuario al final de la calle
poner(santuario(), 99, 52, -math.pi / 2, y=.0); poner(torii(), 84.2, 52, -math.pi / 2)
for x, z, e in ((106, 40, 1.1), (107, 62, 1.0), (92, 38, 1.2), (93, 67, 1.15), (100, 32, .95), (104, 74, 1.05), (88, 28, .9), (88, 80, .9), (98, 88, 1.)): arboles.append(['sakura' if (x + z) % 2 else 'ginkgo', x, z, e])
for i in range(5): caja(86.5 + i * 1.7, .0, 49.4, (.5, .9 + .0 * i, .5), 'aaa59b', 2); caja(86.5 + i * 1.7, .9, 49.4, (.34, .3, .34), (*col('ffe3a0')[:3], 0.)); caja(86.5 + i * 1.7, 1.2, 49.4, (.6, .1, .6), '8f8a82'); luces.append([86.5 + i * 1.7, 1.2, 49.4, 3.0, 1]) if i % 2 == 0 else None
caja(82, 0, 40.5, (.25, 1.4, 20), 'd9d2c4', 2, True); caja(82, 0, 64.5, (.25, 1.4, 22), 'd9d2c4', 2, True); marcas['altar'] = [96.2, 52.]; marcas['torii'] = [84.2, 52.]

# ---------------------------------------------------------------- postes, faroles y cables
def poste(x, z, giro, tr=True):
    m = M(); m.cil((0, 0, 0), (0, 8.2, 0), .15, '9a958e', 7, .11); m.caja((0, 7.5, 0), (1.9, .10, .10), '77787c'); m.caja((0, 6.8, 0), (1.5, .10, .10), '77787c'); [m.cil((q, 7.6, 0), (q, 7.8, 0), .05, 'ece9e2', 5) for q in (-.85, 0, .85)]
    if tr: m.cil((.42, 5.6, 0), (.42, 6.5, 0), .27, 'a9adb2', 8)
    m.cil((0, 5.0, 0), (0, 5.15, 1.3), .035, '77787c', 4); m.caja((0, 5.02, 1.4), (.2, .1, .62), 'dfe3e6'); m.caja((0, 4.99, 1.4), (.16, .04, .52), col('fff0c8', 0.)); m.caja((0, 1.2, .14), (.34, 1.0, .05), ['f2c21c', '3d79b8', 'd8483a'][rng.randint(3)]); m.choque((0, 0, 0), (.34, 5, .34)); poner(m, x, z, giro); luces.append([x + 1.4 * math.sin(giro), 4.95, z + 1.4 * math.cos(giro), 1.0, 0])


def cables(pts, giro):
    d = np.array([math.cos(giro), -math.sin(giro)])
    for a, b in zip(pts, pts[1:]):
        o = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2); m = M(); L = math.dist(a, b)
        for h, q in ((7.8, -.85), (7.8, 0), (7.8, .85), (6.85, -.6), (6.85, .6)):
            f = lambda t: np.array([a[0] + (b[0] - a[0]) * t - o[0] + d[0] * q, h - 4 * t * (1 - t) * L * .022, a[1] + (b[1] - a[1]) * t - o[1] + d[1] * q])
            for i in range(6): m.cil(f(i / 6), f((i + 1) / 6), .016, '3a3a42', 3)
        poner(m, *o)
        if rng.rand() < .7:      # acometida a una casa
            m = M(); s = math.sin(giro), math.cos(giro); p = np.array([a[0] - o[0], 6.8, a[1] - o[1]]); m.cil(p, p + np.array([(b[0] - a[0]) * .3 - s[0] * 2.4, -1.0, (b[1] - a[1]) * .3 - s[1] * 2.4]), .016, '3a3a42', 3); poner(m, *o)


for z, giro, d in ((26.35, 0., 0.), (54.15, math.pi, 6.), (74.35, 0., -4.)):
    for lado in (-1, 1):
        xs = [x for x in np.arange(8 + abs(d), 80, 19.5)]; pts = [(lado * float(x), z) for x in xs if not (abs(lado * x - CX) < 3 and z > 50)]
        for i, p in enumerate(pts): poste(*p, giro, i % 2 == 0)
        cables(sorted(pts), giro)
pts = [(-3.35, 15.6), (-3.35, 38.5), (-3.35, 63.), (-3.35, 88.)]; [poste(*p, math.pi / 2, i % 2 == 1) for i, p in enumerate(pts)]; cables(pts, math.pi / 2)
for x in np.arange(X0 + 14, X1, 28): m = M(); m.cil((0, 0, 0), (0, 3.6, 0), .06, '3d5a50', 6); m.caja((0, 3.6, 0), (.36, .5, .36), col('ffe3a0', 0.)); m.caja((0, 4.1, 0), (.6, .08, .6), '3d5a50'); m.choque((0, 0, 0), (.2, 3, .2)); poner(m, float(x), 104.5); luces.append([float(x), 3.7, 104.5, 1.0, 0])

# ---------------------------------------------------------------- detalles de vereda
esp = espejo(); [poner(esp, x, z, g_) for x, z, g_ in ((3.3, 30.7, math.pi * .75), (-3.4, 49.1, -math.pi * .25), (3.4, 73.6, math.pi * .25), (-3.4, 97.4, -.4))]
marcas['expendedoras'] = [[-3.7, 57.5, math.pi / 2], [-3.7, 59.2, math.pi / 2], [15.2, 73.1, 0.], [3.6, 33.0, -math.pi / 2], [-12., 98.6, 0.], [25.5, 48.6, 0.]]
for x, z in ((30, 98.3), (-38, 98.3), (58, 54.9), (-62, 78.5), (47, 72.6)):      # bicicletas apoyadas
    m = M(); c = ['d8483a', '3d79b8', '4a8a5c', 'f2c21c'][rng.randint(4)]
    for q in (-.52, .52): [m.cil((q + .33 * math.cos(a), .34 + .33 * math.sin(a), 0), (q + .33 * math.cos(a + .785), .34 + .33 * math.sin(a + .785), 0), .022, NEGRO, 4) for a in np.arange(8) * .785]
    for a, b in (((-.52, .34), (-.15, .34)), ((-.15, .34), (.36, .82)), ((-.15, .34), (-.28, .86)), ((-.28, .8), (.38, .86)), ((.52, .34), (.36, 1.02)), ((-.52, .34), (-.27, .8))): m.cil((*a, 0), (*b, 0), .025, c, 4)
    m.caja((-.3, .86, 0), (.26, .06, .14), NEGRO); m.caja((.36, 1.0, 0), (.05, .05, .5), NEGRO); m.caja((.6, .78, 0), (.3, .24, .34), 'c9b28a'); poner(m, x, z, rng.uniform(-.2, .2))
for (i, x) in enumerate((43, 46.5, 50)): caja(x, 0, 68, (3.2, .012, 5), ASF, 5); caja(x - 1.7, .02, 68, (.1, .012, 5), BLANCO, 8)      # cochera chica con dos kei
marcas['cochera'] = [[43., 68.], [50., 68.]]; marcas['gatos'] = [[-6.5, 31.6, .4], [96.5, 49.0, 1.], [CX + .6, 74.4, 2.], [20.5, 111.3, .1], [-25., 14.2, 3.]]; marcas['modelos'] = [['inakaya', 9.4, 42.6, 0.], ['panaderia', 19.6, 45.2, 0.], ['callecita', CX, (CZ0 + CZ1) / 2, 0.]]
solidos += [[9.4, 0, 40.2, 8.2, 6, 8.4, 0.], [19.6, 0, 45.0, 5.4, 5, 5.0, 0.]]
marcas['pisadas'] = [['止まれ', 1.4, 24.4, 0.], ['止まれ', -1.4, 32., math.pi], ['止まれ', 1.4, 47.8, 0.], ['止まれ', -1.4, 56.4, math.pi]]


# ---------------------------------------------------------------- veredas para la gente
def linea(a, b, alto=None, paso=4.):
    n = max(1, round(math.dist(a, b) / paso)); i0 = len(sendas)
    for i in range(n + 1): t = i / n; x, z = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t; sendas.append([round(x, 2), round(float(alto(z)) if alto else 0., 2), round(z, 2), [i0 + i + d for d in (-1, 1) if 0 <= i + d <= n], i0])
linea((-2.2, 1), (-2.2, 100)); linea((2.2, 1), (2.2, 100))
for z in (26.9, 29.1, 50.5, 53.4, 74.9, 77.1): linea((-80, z), (-3.4, z)); linea((3.4, z), (78, z))
linea((79.5, 52), (90.5, 52)); linea((90.8, 53.6), (92, 56), paso=2.)
linea((X0 + 3, 100.2), (X1 - 3, 100.2)); linea((X0 + 3, 102.6), (X1 - 3, 102.6)); linea((X0 + 6, 112.8), (X1 - 5, 112.8)); linea((-1.5, 104), (-1.5, 112)); linea((60, 104), (60, 112)); linea((-64.9, 104), (-64.9, 112)); linea((92, 56), (92, 97))
ph = lambda z: np.interp(z, [p[0] + (CZ0 + CZ1) / 2 for p in perfil], [p[4] for p in perfil]); linea((CX + .1, 55.2), (CX + .1, 73.4), ph, 1.5)
n0 = len(sendas); linea((CX, 32), (CX + 3, 36.5))
for i, a in enumerate(sendas):
    for k, b in enumerate(sendas):
        if a[4] != b[4] and math.dist(a[:3], b[:3]) < 3.35: a[3].append(k)


def salida():
    mallas = {}
    for (i, j), l in sorted(celdas.items()):
        o = np.cumsum([0] + [len(a[0]) for a in l]); V, N, U, K, C = (np.concatenate([a[q] for a in l]) for q in range(5)); F = np.concatenate([a[5] + o[q] for q, a in enumerate(l)])
        ar = np.linalg.norm(np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]]), axis=1) / 2; m = M(); m.v, m.n, m.t, m.c, m.f, m.k = V, N, U, C, F, K; mallas['c_%d_%d' % (i, j)] = m
        g = F[ar > .55]; u, inv = np.unique(g, return_inverse=True); m = M(); m.v, m.n, m.t, m.c, m.k, m.f = V[u], N[u], U[u], C[u], K[u], inv.reshape(-1, 3); mallas['l_%d_%d' % (i, j)] = m
    guardar(R + 'hoshimi.glb', mallas); print('cerca', sum(len(m.f) for k, m in mallas.items() if k[0] == 'c'), 'lejos', sum(len(m.f) for k, m in mallas.items() if k[0] == 'l'), 'solidos', len(solidos), 'sendas', len(sendas), 'sueltas', sum(not s[3] for s in sendas))
    json.dump(dict(solidos=solidos, luces=[[round(float(v), 2) for v in l] for l in luces], arboles=arboles, sendas=[s[:4] for s in sendas], **marcas), open(R + 'hoshimi.json', 'w'), separators=(',', ':'), default=float, ensure_ascii=False)


salida()
