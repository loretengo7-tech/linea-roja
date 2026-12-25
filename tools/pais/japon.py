"""El pais entero: Japon con su forma y su orientacion reales (norte arriba), a 20 metros de juego por kilometro. Ciudad Neon es una isla en el Pacifico, al sur de Tokio.
Cada lugar va donde queda de verdad y se corre lo minimo para no pisarse con los vecinos. Coordenadas del mundo: multiplos de 8 (x) y 8 + 4 (z), asi el terreno calza con el borde de cada recorte."""
import math, os, sys
import numpy as np
AQUI = os.path.dirname(os.path.abspath(__file__)); sys.path.append(os.path.join(AQUI, '../shibuya'))
from lugares import L
ESC = 20.0; TOKIO = (35.68, 139.76); ANCLA = (2600., -7000.); MX, MY = 111.32 * math.cos(math.radians(37.0)), 110.95
def crudo(la, lo): return ANCLA[0] + (lo - TOKIO[1]) * MX * ESC, ANCLA[1] - (la - TOKIO[0]) * MY * ESC
def latlon(x, z): return TOKIO[0] - (z - ANCLA[1]) / MY / ESC, TOKIO[1] + (x - ANCLA[0]) / MX / ESC
TRIO = {'akihabara': (0., -2300.), 'shibuya': (0., -1300.), 'tokio': (0., -300.)}      # los tres barrios unidos, respecto de ANCLA
CONO = np.array([-420., 1330.]); R_CONO = 1050.      # del centro de Fujiyoshida a la cumbre: al sur-suroeste, como en la realidad
X, Z = (-16384, 14336), (-30720, 4096); NEON = (0., 0.); ISLA = (1850., 670.)
META = {'yokohama': (2500., -5500.), 'kamakura': (1300., -5350.), 'yotsuya': (1200., -8000.)}      # alrededor de Tokio no entra todo donde va: Yokohama y Kamakura al sur, Yotsuya al oeste
LADO = np.array([960 + 300., 840 + 300.])


def lugares(vueltas=4000):
    ids = list(L); O = np.array([META.get(k) or crudo(L[k]['lat'], L[k]['lon']) for k in ids], float); f = ids.index('fuji'); n = len(ids); T = np.array([(ANCLA[0] + a, ANCLA[1] + b) for a, b in TRIO.values()]); mejor = None
    for sem in range(8):
        P = O + np.random.default_rng(sem).normal(0, 160, O.shape)
        for v in range(vueltas):
            u = v / vueltas; P += np.random.default_rng(v + sem * 9999).normal(0, 14 * (1 - u) ** 2, P.shape) + (O - P) * .06 * max(0, 1 - 1.25 * u) ** 2; s = LADO * min(1.01, .3 + u); A = np.vstack([P, [(ANCLA[0], ANCLA[1] - 1300)]]); d = P[:, None] - A[None]; pen = np.repeat(s[None], n + 1, 0); pen[n, 1] += 2000; pen = pen[None] - abs(d); pen[np.arange(n), np.arange(n)] = -1; mal = (pen > 0).all(2); ax = pen.argmin(2)
            for e in (0, 1): P[:, e] += np.where(mal & (ax == e), np.where(d[..., e] >= 0, 1, -1) * pen[..., e], 0).sum(1) * .3
            c = P[f] + CONO; q = np.maximum(abs(P - c) - LADO / 2 + 120, 0); m = np.hypot(*q.T); m[f] = 1e9; w = P - c; g = np.maximum(R_CONO - m, 0)[:, None] * .2; P += w / np.maximum(np.hypot(*w.T), 1)[:, None] * g; P[f] -= (w / np.maximum(np.hypot(*w.T), 1)[:, None] * g).sum(0) * .5
            q = np.maximum(abs(T - c) - LADO / 2 + 120, 0); m = np.hypot(*q.T); P[f, 0] -= max(R_CONO - m.min(), 0) * .2
        d = abs(P[:, None] - np.vstack([P, T])[None]); d[np.arange(n), np.arange(n)] = 1e9; peor = (d - LADO).max(2).min(); ok = peor > -30; print(sem, round(peor), file=sys.stderr); q = np.hypot(*(P - O).T).mean()
        if ok and (mejor is None or q < mejor[0]): mejor = (q, P.copy())
    print('corrimiento medio', round(mejor[0]), 'm', file=sys.stderr); return {k: (int(round(p[0] / 8) * 8), int(round((p[1] - 4) / 8) * 8 + 4)) for k, p in zip(ids, mejor[1])}


POS = {'osaka': (-4960, -4164), 'kioto': (-3920, -5324), 'sapporo': (5752, -23356), 'yokohama': (2952, -5132), 'nagoya': (-2536, -5884), 'fukuoka': (-14080, -2332), 'hiroshima': (-10352, -4644), 'kanazawa': (-3768, -9228), 'furukawa': (-2496, -8796), 'shirakawa': (-3768, -8076), 'fuji': (528, -6556), 'takayama': (-2496, -7636), 'ginzan': (3968, -13404), 'kinosaki': (-6392, -6868), 'onomichi': (-9056, -4156), 'otaru': (4472, -23644), 'kamakura': (1672, -5148), 'yotsuya': (1328, -8004), 'suwa': (56, -7836), 'oze': (1328, -9780), 'miyajima': (-10672, -3476), 'arashiyama': (-5192, -5324), 'kamikochi': (-1224, -8268), 'ine': (-5120, -7644), 'magome': (-1224, -6484), 'ouchi': (2744, -11460), 'miyama': (-4752, -6476)}
FIJOS = {'boca': (330, -4470), 'muelle': (2312, -4530)}      # por donde se llega de Ciudad Neon: el tunel sale a tierra con el Fuji justo enfrente, y el puente toca la costa entre Kamakura y Yokohama
BARRIOS = {k: (ANCLA[0] + a, ANCLA[1] + b) for k, (a, b) in TRIO.items()}


if __name__ == '__main__':
    A = lugares(); print(A); print({k: round(math.dist(A[k], crudo(L[k]['lat'], L[k]['lon'])) / ESC) for k in A})
