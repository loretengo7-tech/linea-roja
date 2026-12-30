"""El top corto que Akari lleva debajo del sueter: banda acanalada con breteles y un volado fino en el borde. Lo usa tejido_akari.py.

La banda va tensa (contorno convexo de cada altura, como una tela estirada) y firme; el volado cuelga suelto y lo mueve nedo. El sueter choca contra el top, no contra la piel.
"""
import numpy as np
from scipy.spatial import ConvexHull
import ropa as r

ABAJO, ADELANTE, COSTADO, ATRAS = 1.030, 1.176, 1.148, 1.140      # alturas de la banda
BRETEL, GRUESO = .072, .0065


def rayo(o, d, A, B, C):
    """Hasta donde llega cada rayo que sale de adentro del cuerpo (el ultimo choque), o nan."""
    s = np.full(len(o), np.nan); e1, e2 = B - A, C - A
    for k in range(len(o)):
        p = np.cross(d[k], e2); det = (e1 * p).sum(1); det = np.where(np.abs(det) < 1e-12, 1e-12, det); t = o[k] - A; u = (t * p).sum(1) / det; q = np.cross(t, e1); v = (q @ d[k]) / det; h = (e2 * q).sum(1) / det; z = (u > -1e-4) & (v > -1e-4) & (u + v < 1.0001) & (h > 0)
        if z.any(): s[k] = h[z].max()
    return s


def tenso(P, D, sobra):
    """Contorno convexo de los puntos P, medido en las direcciones D desde el origen."""
    H = ConvexHull(P); den = D @ H.equations[:, :2].T; return np.where(den > 1e-6, -H.equations[:, 2] / np.maximum(den, 1e-6), 9).min(1) + sobra


def arma(m, fino):
    """Puntos, dibujo (u, v de 0 a 1), triangulos y firmeza (1 agarrado, 0 suelto)."""
    v = m['v']; f = m['f'][(m['br'][m['f']] < .35).all(1) & (v[m['f']][..., 1] > .98).all(1) & (v[m['f']][..., 1] < 1.36).all(1)]; A, B, C = v[f[:, 0]], v[f[:, 1]], v[f[:, 2]]
    V, U, F, X = [], [], [], []
    def malla(P, W, S): a, b = P.shape[:2]; o = len(V); V.extend(P.reshape(-1, 3)); U.extend(W.reshape(-1, 2)); X.extend(np.asarray(S, float).reshape(-1)); F.extend(x for i in range(a - 1) for j in range(b - 1) for k in [o + i * b + j] for x in ((k, k + b, k + 1), (k + 1, k + b, k + b + 1)))
    n, filas = (97, 7) if fino else (33, 4); q = np.linspace(0, 2 * np.pi, n); alto = np.where(np.cos(q) > 0, COSTADO + (ADELANTE - COSTADO) * np.clip(np.cos(q), 0, 1) ** .8, COSTADO + (ATRAS - COSTADO) * np.clip(-np.cos(q), 0, 1)); w = np.linspace(0, 2 * np.pi, 96, endpoint=False); Dw = np.stack([np.sin(w), np.cos(w)], 1); ys = np.linspace(ABAJO - .01, ADELANTE + .01, 18); tab = []
    for y in ys:
        l = rayo(np.tile([0, y, .005], (96, 1)), np.stack([Dw[:, 0], w * 0, Dw[:, 1]], 1), A, B, C); z = np.isfinite(l); tab.append(tenso(Dw[z] * l[z, None], Dw, GRUESO))
    tab = np.array(tab)
    for _ in range(2): tab[1:-1] = np.maximum(tab[1:-1], (tab[:-2] + tab[2:]) / 2)      # tampoco se hunde de arriba a abajo
    def radio(y, q): i = np.clip((y - ys[0]) / (ys[1] - ys[0]), 0, len(ys) - 1.001); a = i.astype(int); g = (q / (2 * np.pi) % 1) * 96; b = g.astype(int) % 96; i, g = i - a, g - g.astype(int); c = (b + 1) % 96; return (tab[a, b] * (1 - g) + tab[a, c] * g) * (1 - i) + (tab[a + 1, b] * (1 - g) + tab[a + 1, c] * g) * i
    arma.radio = radio      # para que el sueter choque contra la banda
    def cil(y, q, mas): R = radio(y, q) + mas; return np.stack([np.sin(q) * R, y, .005 + np.cos(q) * R], -1)
    t = np.linspace(0, 1, filas)[:, None]; Y = alto + (ABAJO - alto) * t; Q = np.tile(q, (filas, 1)); malla(cil(Y, Q, 0), np.stack([Q / (2 * np.pi), .30 + .68 * t + 0 * Q], 2), np.ones_like(Y))
    # volado: sale del borde y cae 2,6 cm, con frunces
    fr = 3 if fino else 2; k = 169 if fino else 49; q = np.linspace(0, 2 * np.pi, k); al = np.interp(q, Q[0], alto); t = np.linspace(0, 1, fr)[:, None]; Y = al + .003 - .026 * t; Q = np.tile(q, (fr, 1)); malla(cil(Y, Q, .0012 + .0035 * t + .0030 * t * (1 + np.sin(q * 28))), np.stack([Q / (2 * np.pi), .02 + .22 * t + 0 * Q], 2), np.where(t < .01, 1., 0) + 0 * Q)
    # breteles: por arriba del hombro, tensos
    g = 22 if fino else 9
    for l in (1, -1):
        tira = []
        for a in (-.0065, 0, .0065):
            x = l * BRETEL + a; w = np.linspace(-.35, np.pi + .35, 60); D = np.stack([np.cos(w), np.sin(w)], 1); d = rayo(np.tile([x, 1.165, 0.], (60, 1)), np.stack([w * 0, D[:, 1], D[:, 0]], 1), A, B, C); z = np.isfinite(d); R = tenso(D[z] * d[z, None], D, .0055 if a else .0062); P = np.stack([w * 0 + x, 1.165 + D[:, 1] * R, D[:, 0] * R], 1)
            i0 = int(np.argmax(P[:, 1] > ADELANTE - .012)); i1 = 59 - int(np.argmax(P[::-1, 1] > ATRAS - .006)); P = P[i0:i1 + 1]; c = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]); s = np.linspace(0, c[-1], g); tira.append(np.stack([np.interp(s, c, P[:, j]) for j in range(3)], 1))
        P = np.stack(tira, 1); malla(P, np.stack([np.tile(np.array([.10, .105, .11]), (g, 1)), np.tile(np.linspace(.4, .9, g)[:, None], (1, 3))], 2), np.ones((g, 3)))
    return np.array(V), np.array(U), np.array(F), np.array(X)


def encima(p, sobra):
    """Los puntos que quedan mas adentro que la banda (mas `sobra`) salen hacia afuera."""
    q, R = np.arctan2(p[:, 0], p[:, 2] - .005), np.hypot(p[:, 0], p[:, 2] - .005); falta = np.maximum(arma.radio(p[:, 1], q) + sobra - R, 0) * r_banda(p); o = p.copy(); o[:, 0] += np.sin(q) * falta; o[:, 2] += np.cos(q) * falta; return o


def r_banda(p): y = p[:, 1]; return np.clip((y - 1.02) / .070, 0, 1) * np.clip((1.195 - y) / .02, 0, 1) * (np.abs(p[:, 0]) < .135)
