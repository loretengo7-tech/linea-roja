#!/usr/bin/env python3
"""Casas y objetos del campo (src/pais/pais_detalle.gd). Todo propio, por codigo, con las piezas de tools/pueblito.py.
Uso: python3 tools/pais/piezas.py  ->  assets/anime/pueblo/campo.glb y campo.json (medidas de cada casa)"""
import json, math, os, sys
import numpy as np
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
import pueblito as P
from pueblito import M, col, MAD, MAD2, HORM, NEGRO


def centrar(m, d):
    for i in range(len(m.v)): m.v[i] = np.array(m.v[i], float) + [0, 0, d / 2]
    return m


def minka(w=12.5, d=9.0, paja='8d774d', n=0):
    """Casona de campo: paredes bajas de madera y barro, galeria y techo de paja a cuatro aguas."""
    m = M(); h = 2.75; m.caja((0, 0, 0), (w, .4, d), '9a948c', 1, 'd'); m.caja((0, .4, 0), (w - .1, h - .4, d - .1), 'e9dcc0', 1, 'd')
    for x in np.linspace(-w / 2, w / 2, 7):
        for z in (d / 2, -d / 2): m.caja((x, .4, z), (.20, h - .4, .16), MAD, sin='d')
    for z in (d / 2 + .02, -d / 2 - .02): m.caja((0, .4, z), (w, .75, .06), '5a3c2c', sin='d')
    i0 = len(m.v)
    for i in range(4):      # puertas corredizas de papel
        x = -w * .22 + (i - 1.5) * 1.45; m.caja((x, .5, 0), (1.42, 2.0, .07), MAD, sin='bd'); m.cara([(x - .62, .8, .04), (x + .62, .8, .04), (x + .62, 2.4, .04), (x - .62, 2.4, .04)], col('f6ecd2', 0.))
        for q in (-.2, .2): m.caja((x + q, .8, .045), (.035, 1.6, .02), MAD, sin='bd')
        for q in (.4, .8, 1.2): m.caja((x, .8 + q, .045), (1.24, .035, .02), MAD, sin='bd')
    m.caja((-w * .22, .36, .55), (6.2, .10, 1.1), MAD2); P.puerta(m, w * .28, 0, .3); m.caja((-w * .22, 0, 1.0), (1.4, .2, .5), '8f8a84')
    for i in range(i0, len(m.v)): m.v[i] = m.v[i] + np.array([0, 0, d / 2 + .06])
    v, H = 1.15, 5.2 if n == 0 else 4.6; X, Z = w / 2 + v, d / 2 + v; y0 = h - .35; cu = w * .27; g = .55; y1 = h + H      # techo de paja gruesa
    A = [(-X, y0, Z), (X, y0, Z), (X, y0, -Z), (-X, y0, -Z)]; B = [(a, b + g, c) for a, b, c in A]; C = [(-cu, y1, 0), (cu, y1, 0)]
    for i in range(4): m.cara([A[i], A[(i + 1) % 4], B[(i + 1) % 4], B[i]], '6e5a38', 1)
    m.cara([B[0], B[1], C[1], C[0]], paja, 1); m.cara([B[2], B[3], C[0], C[1]], paja, 1); m.cara([B[1], B[2], C[1]], paja, 1); m.cara([B[3], B[0], C[0]], paja, 1); m.cara(A[::-1], '4a3a28')
    m.caja((0, y1 - .25, 0), (cu * 2 + .7, .5, 1.0), '5a4a34', 1)
    for x in np.linspace(-cu, cu, 5): m.caja((x, y1 - .1, 0), (.16, .5, 1.25), MAD)
    return m, w, d, y1


def kura(w=6.4, d=5.2):
    """Deposito de paredes blancas con zocalo de tejas en damero."""
    m = M(); h = 4.4; m.caja((0, 0, 0), (w, h, d), 'f4f1ea', 1, 'd'); m.caja((0, 0, 0), (w + .06, 1.5, d + .06), '3a3f4a', 1, 'd')
    for z in (1, -1):
        for i in range(int(w / .8)):
            x = -w / 2 + .4 + i * .8; q = [(x, .1, z * (d / 2 + .045)), (x + .4, .7, z * (d / 2 + .045)), (x, 1.4, z * (d / 2 + .045)), (x - .4, .7, z * (d / 2 + .045))]; m.cara(q if z > 0 else q[::-1], 'e8e5de')
    m.caja((0, .1, d / 2 + .08), (1.7, 2.3, .16), '2c2f3a', sin='bd'); m.caja((0, .2, d / 2 + .14), (1.3, 2.05, .12), 'dcd8cf', sin='bd'); m.caja((0, 2.6, d / 2 + .3), (2.2, .12, .7), '3a3f4a'); P.ventana(m, 0, 3.2, d / 2, .8, .7, marco='2c2f3a')
    P.tejado(m, -w / 2, w / 2, -d / 2, d / 2, h, 1.5, .55, '3a3f4a', pared='f4f1ea'); return m, w, d, h + 1.5


def poste():
    m = M(); H = 9.2; m.cil((0, -.8, 0), (0, H, 0), .17, 'a9a7a2', 8, .11)
    for i in range(4): m.cil((0, .6 + i * .3, 0), (0, .75 + i * .3, 0), .175, 'f0c01c' if i % 2 else NEGRO, 8)
    for y in (8.9, 7.7): m.caja((0, y - .06, 0), (1.3, .11, .11), '7f8388')
    for x in (-.45, .45): m.cil((x, 8.95, 0), (x, 9.12, 0), .05, 'e9e6de', 5)
    m.cil((.12, 7.72, 0), (.12, 7.9, 0), .05, 'e9e6de', 5); m.cil((.42, 6.3, 0), (.42, 7.3, 0), .26, '8c9196', 8); m.caja((.2, 6.7, 0), (.3, .08, .12), '7f8388')
    m.cil((0, 5.4, 0), (0, 5.6, .55), .03, '8c9196', 4); m.caja((0, 5.5, .62), (.18, .10, .42), 'dfe1e2'); m.cara([(-.08, 5.495, .44), (.08, 5.495, .44), (.08, 5.495, .80), (-.08, 5.495, .80)][::-1], col('fff0c8', 0.)); return m


def baranda(l=6.0):
    m = M(); c = 'f1f0ec'
    for x in (-2, 0, 2): m.cil((x, -.6, 0), (x, .78, 0), .06, c, 6)
    for z in (.07, .12): m.caja((0, .42 if z > .1 else .46, z), (l + .06, .32 if z < .1 else .12, .05), c)
    m.caja((0, .62, .12), (l + .06, .11, .05), c); m.caja((-2, .56, .16), (.12, .08, .02), 'e8842a'); return m


def tubo(l=6.0):
    """Baranda de caños blancos, de los caminos entre arrozales."""
    m = M()
    for x in (-2.95, -1, 1): m.cil((x, -.5, 0), (x, .82, 0), .05, 'f4f3ef', 6)
    for y in (.45, .78): m.cil((-l / 2, y, 0), (l / 2, y, 0), .035, 'f4f3ef', 5)
    return m


def flecha():
    m = M(); m.cil((0, -.4, 0), (0, 1.5, 0), .04, 'b9b9b4', 6); m.caja((0, .85, .06), (.62, .85, .04), 'd8322a'); m.cara([(-.18, 1.0, .085), (.02, 1.0, .085), (.22, 1.28, .085), (.02, 1.56, .085), (-.18, 1.56, .085), (.02, 1.28, .085)][:3] + [(.02, 1.28, .085)], 'ffffff'); m.cara([(.02, 1.28, .085), (.22, 1.28, .085), (.02, 1.56, .085), (-.18, 1.56, .085)], 'ffffff'); return m


def delineador():
    m = M(); m.cil((0, -.3, 0), (0, .85, 0), .055, 'f4f3ef', 6); m.cil((0, .68, 0), (0, .78, 0), .062, 'ef7d22', 6); return m


def cartel():
    """Cartel azul de destinos: los nombres los escribe el juego."""
    m = M()
    for x in (-1.25, 1.25): m.cil((x, -.6, 0), (x, 4.2, 0), .06, 'b3b6b8', 6)
    m.caja((0, 2.2, .08), (3.5, 2.0, .06), 'f6f6f4'); m.cara([(-1.68, 2.27, .115), (1.68, 2.27, .115), (1.68, 4.13, .115), (-1.68, 4.13, .115)], '1f4fa3'); return m


def kakashi():
    """Espantapajaros."""
    m = M(); m.cil((0, -.3, 0), (0, 1.9, 0), .04, MAD2, 5); m.cil((-.75, 1.35, 0), (.75, 1.35, 0), .035, MAD2, 5); m.caja((0, .75, 0), (.55, .75, .26), '4a68a0', 1); m.caja((0, 1.2, 0), (1.35, .26, .22), '4a68a0', 1); m.caja((0, 1.52, 0), (.28, .32, .26), 'f0e4c8')
    m.cil((0, 1.78, 0), (0, 2.02, 0), .42, 'c9a85c', 10, .04)
    for x in (-.07, .07): m.caja((x, 1.68, .135), (.045, .045, .01), NEGRO)
    m.caja((0, 1.60, .135), (.12, .025, .01), NEGRO); return m


def secado():
    """Paja de arroz colgada a secar."""
    m = M()
    for x in (-2.6, 0, 2.6): m.cil((x - .5, -.2, .3), (x, 1.75, 0), .035, MAD2, 4); m.cil((x + .5, -.2, -.3), (x, 1.75, 0), .035, MAD2, 4)
    m.cil((-3, 1.62, 0), (3, 1.62, 0), .035, MAD2, 4)
    for i in range(17): x = -2.8 + i * .35; q = [(x - .16, .55, .20), (x + .16, .55, .20), (x + .13, 1.68, .03), (x - .13, 1.68, .03)]; c = ['d9b45a', 'cfa64c', 'e2c06a'][i % 3]; m.cara(q, c, 1); m.cara([(a, b, -z) for a, b, z in q[::-1]], c, 1)
    return m


def invernadero(l=14., w=5.4):
    m = M(); n = 8; c = 'e4eef0'
    for i in range(n):
        a, b = math.pi * i / n, math.pi * (i + 1) / n; q = [(l / 2, 2.7 * math.sin(a), w / 2 * math.cos(a)), (l / 2, 2.7 * math.sin(b), w / 2 * math.cos(b)), (-l / 2, 2.7 * math.sin(b), w / 2 * math.cos(b)), (-l / 2, 2.7 * math.sin(a), w / 2 * math.cos(a))]; m.cara(q[::-1], c)
    for x in (1, -1): q = [(x * l / 2, 2.7 * math.sin(math.pi * i / n), w / 2 * math.cos(math.pi * i / n)) for i in range(n + 1)]; m.cara(q[::-1] if x > 0 else q, 'd5e2e6')
    m.caja((l / 2 + .02, 0, 0), (.06, 2.0, 1.4), '9fb4bd'); return m


def jizo():
    m = M(); m.caja((0, 0, 0), (.7, .35, .6), '8d8a86', 1); m.cil((0, .35, 0), (0, .95, 0), .20, 'a5a29c', 8, .15); m.cil((0, .93, 0), (0, 1.2, 0), .14, 'b0ada7', 8, .10); m.cil((0, .82, 0), (0, .96, 0), .22, 'd8322a', 8, .13); m.cil((0, 1.10, 0), (0, 1.26, 0), .15, 'd8322a', 8, .06)
    for x in (-.28, .28): m.caja((x, .35, .22), (.10, .16, .10), 'e4e0d8'); m.caja((x, .51, .22), (.16, .16, .16), 'f0c83a')
    return m


def parada():
    m = M()
    for x in (-1.5, 1.5):
        for z in (-.7, .5): m.caja((x, 0, z), (.12, 2.4, .12), MAD, sin='d')
    m.caja((0, .5, -.72), (3.0, 1.7, .06), MAD2, 1); m.caja((0, .42, -.4), (2.6, .07, .45), MAD2)
    for x in (-1, 1): m.caja((x, 0, -.4), (.1, .42, .4), MAD)
    P.tejado(m, -1.6, 1.6, -.8, .6, 2.4, .55, .35, '3d5a80'); m.cil((2.4, 0, .4), (2.4, 2.3, .4), .04, 'c9ccd0', 6); m.cil((2.4, 2.3, .37), (2.4, 2.3, .43), .34, 'e2683a', 14); m.caja((2.4, 1.2, .42), (.5, .65, .04), 'f6f5f0'); return m


TE = ['3b4252', '4a4f58', '2f4a72', '3a3d44', '7a4334', '45505e']; ZO = [None, '6b4a35', 'c9b8a4', None, '54382a', 'b0a89c']; DI = [(8.4, 7.6), (9.6, 7.8), (8.8, 8.2), (10.4, 7.6), (9.0, 7.4), (10.0, 8.4)]
O, D = {}, {}
for i in range(6): w, d = DI[i]; m = P.casa(w, d, TE[i], ZO[i], i, balcon=i % 2 == 0, entra=[0, 1.6, 0, 2.2, 0, 1.4][i]); O[f'c_{i}'] = centrar(m, d); D[f'c_{i}'] = [w, 5.5 + 1.35, d]
for k, (m, w, d, h) in dict(c_6=minka(), c_7=minka(10.5, 8.2, '9c8658', 1), c_8=kura()).items(): O[k] = m; D[k] = [w, h, d]
O.update(poste=poste(), baranda=baranda(), tubo=tubo(), flecha=flecha(), delineador=delineador(), cartel=cartel(), kakashi=kakashi(), secado=secado(), invernadero=invernadero(), jizo=jizo(), parada=parada(), espejo=P.espejo())
P.guardar(P.R + 'campo.glb', O); json.dump(D, open(P.R + 'campo.json', 'w'))
