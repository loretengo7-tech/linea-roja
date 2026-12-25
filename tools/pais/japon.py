"""El pais entero: donde va cada ciudad y pueblo de lugares.py, y de que coordenada real sale cada punto del mapa del juego.
Japon girado 50 grados (asi entra encima de la bahia de Ciudad Neon) y achicado unas 100 veces; los lugares se separan lo justo para que haya ruta entre ellos.
Salida de `lugares()`: id -> (x, z) en metros del mundo, multiplos de 8 (x) y 8 + 4 (z) para que el terreno calce con el borde de cada recorte."""
import math, os, sys
import numpy as np
AQUI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(AQUI, '../shibuya'))
from lugares import L
GIRO = math.radians(50); TOKIO = (35.66, 139.72); ESC = 11.0      # metros de juego por kilometro real
BOCA = (2040.0, -2300.0)      # donde sale el tunel que viene de la isla
X = (-7168, 11264); Z = (-10240, -2048)
def km(la, lo): return ((lo - TOKIO[1]) * 111.32 * math.cos(math.radians((la + TOKIO[0]) / 2)), (la - TOKIO[0]) * 110.95)
def gira(e, n): c, s = math.cos(GIRO), math.sin(GIRO); return e * c + n * s, -e * s + n * c      # reloj
def crudo(la, lo): e, n = gira(*km(la, lo)); return 2040 + e * ESC * 1.0, -3300 - n * ESC
FIJOS = {'boca': (2040., -2700.)}


def lugares(sep=1750., vueltas=6000):
    ids = list(L); O = np.array([crudo(L[k]['lat'], L[k]['lon']) for k in ids]); f = ids.index('fuji'); n = len(ids); mejor = None
    for sem in range(12):      # varias semillas: gana la que mejor respeta hacia donde queda cada lugar de los demas
        P = O * [1.0, 1.0] + np.random.default_rng(sem).normal(0, 90, O.shape)
        for v in range(vueltas):
            k = .05 * (1 - v / vueltas) ** 2; P += (O - P) * k
            d = P[:, None] - P[None]; m = np.maximum(np.hypot(d[..., 0], d[..., 1]), 1e-3); np.fill_diagonal(m, 1e9); s = sep * min(1, .25 + v / vueltas)
            w = np.maximum(s - m, 0); P += (d / m[..., None] * w[..., None]).sum(1) * .22
            e = P - (P[f] + CONO); m = np.hypot(*e.T); m[f] = 1e9; P += e / m[:, None] * np.maximum(1700 - m, 0)[:, None] * .3      # el Fuji necesita su lugar
            e = P - np.array(FIJOS['boca']); m = np.hypot(*e.T); P += e / m[:, None] * np.maximum(1250 - m, 0)[:, None] * .3
            P[f, 1] = min(P[f, 1], -5560); P[ids.index('kamakura'), 1] = -3052; P[ids.index('miyajima'), 0] = min(P[ids.index('miyajima'), 0], -5400); P[ids.index('otaru'), 1] = min(P[ids.index('otaru'), 1], -8900)
            P[:, 0] = np.clip(P[:, 0], X[0] + 1100, X[1] - 1100); P[:, 1] = np.clip(P[:, 1], Z[0] + 1000, Z[1] - 1000)
        a = O[:, None] - O[None]; b = P[:, None] - P[None]; la, lb = np.hypot(a[..., 0], a[..., 1]) + 1e-6, np.hypot(b[..., 0], b[..., 1]) + 1e-6; q = ((a * b).sum(2) / la / lb)[~np.eye(n, dtype=bool)].mean(); g = lb[~np.eye(n, dtype=bool)].min()
        if g > sep * .93 and (mejor is None or q > mejor[0]): mejor = (q, P.copy(), g)
    P = mejor[1]; print('acuerdo de rumbos', round(mejor[0], 3), 'separacion', round(mejor[2]), file=sys.stderr)
    return {k: (int(round(p[0] / 8) * 8), int(round((p[1] - 4) / 8) * 8 + 4)) for k, p in zip(ids, P)}
# el reparto elegido queda escrito: las partidas guardadas dependen de estas posiciones, no se vuelven a sortear
POS = {'osaka': (-3488, -5388),
    'kioto': (-1792, -4956),
    'sapporo': (10080, -7244),
    'yokohama': (3536, -3052),
    'nagoya': (-1232, -3300),
    'fukuoka': (-6064, -9244),
    'hiroshima': (-4384, -8772),
    'kanazawa': (1832, -8892),
    'furukawa': (2440, -7252),
    'shirakawa': (720, -7548),
    'fuji': (2888, -5564),
    'takayama': (1160, -5852),
    'ginzan': (6768, -6212),
    'kinosaki': (-2688, -8340),
    'onomichi': (-3944, -7076),
    'otaru': (9736, -8956),
    'kamakura': (712, -3052),
    'yotsuya': (5280, -3052),
    'suwa': (4344, -4596),
    'oze': (5016, -6212),
    'miyajima': (-5632, -7548),
    'arashiyama': (-2248, -6644),
    'kamikochi': (4128, -7724),
    'ine': (-976, -7996),
    'magome': (-72, -4612),
    'ouchi': (6096, -4596),
    'miyama': (-536, -6300)}
CONO = np.array([-760., 1560.])      # del centro de Fujiyoshida a la cumbre del Fuji, en el juego (al sur-suroeste, como en la realidad)


if __name__ == '__main__':
    A = lugares(); d = [(math.dist(A[a], A[b]), a, b) for a in A for b in A if a < b]; print(A); print(sorted(d)[:8], max(abs(v) for q in A.values() for v in q))
