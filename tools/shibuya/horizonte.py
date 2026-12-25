"""Terreno que se ve detras de un lugar de lugares.py: las montanas de verdad, con las alturas del GSI (trazar.py -> horizonte.pkl).
Hasta 1,4 km va a escala; mas lejos se acerca y se achica en la misma proporcion, asi desde la calle se ve igual que en la realidad y no hace falta dibujar a 20 km."""
import math, pickle
import numpy as np
OJO = 2.0


def armar(W, V, ht, put, nieve, campo=False):
    d = pickle.load(open(f'{W}/horizonte.pkl', 'rb')); K = 2; ang, rad, Z = d['ang'], d['rad'], d['z']
    for i in range(len(rad)):      # huecos: lo de mas cerca, bajando
        m = np.isnan(Z[i]); Z[i][m] = (Z[i - 1][m] * .85 if i else 0.0)
    rad, Z = rad[2:], Z[2:]; n = len(ang); P, T, Ro = [], [], []
    c, s = np.cos(ang), np.sin(ang); lim = np.minimum(np.where(abs(c) > 1e-6, np.where(c > 0, V[2], -V[0]) / np.maximum(abs(c), 1e-6), 1e9), np.where(abs(s) > 1e-6, np.where(s > 0, V[3], -V[1]) / np.maximum(abs(s), 1e-6), 1e9)); lim = lim - .6
    h0 = ht(c * lim, s * lim); fila = [np.column_stack((c * lim, s * lim, h0 - .15))]
    for r, z in zip(rad, Z):
        q = np.maximum(lim + 12, r) if r < 700 else np.full(n, r); R = np.where(q < 1400, q, 1400 + 2100 * np.log(q / 1400) / math.log(20000 / 1400)); k = R / q
        w = np.clip((q - lim) / 260, 0, 1); zz = np.where(q < 900, h0 * (1 - w) + np.minimum(z, h0 + (q - lim) * 1.1) * w, z); fila.append(np.column_stack((c * R, s * R, OJO + (zz - OJO) * k)))
    G = np.array(fila); real = np.vstack([h0[None], Z]); nr = len(G); BASE = 0
    # esquinas del rectangulo: sin ellas queda un triangulo sin suelo
    tri = [[] for _ in range(12)]
    def pon(a, b, c_, k, sec): tri[sec].append((a, b, c_, k))
    for i in range(nr - 1):
        for j in range(n):
            j2 = (j + 1) % n; sec = int(j * 12 / n); A, B, C_, D = G[i, j], G[i, j2], G[i + 1, j2], G[i + 1, j]; h = max(real[i, j], real[min(i + 1, nr - 1), j]); pen = np.ptp([real[i, j], real[i + 1, j], real[i + 1, j2]]) / max(1, (rad[i] - (rad[i - 1] if i else 430)))
            tipo = 20 if pen > .09 or h > 130 else (24 if campo else 11)
            if d.get('base', 0) + h > 1500 or nieve > .5 and h > 160: tipo = 21      # cumbres nevadas
            pon(A, D, C_, tipo, sec); pon(A, C_, B, tipo, sec)
    for a, b in ((V[0], V[1]), (V[2], V[1]), (V[2], V[3]), (V[0], V[3])):
        t = math.atan2(b, a) % (2 * math.pi); j = int(t / (2 * math.pi) * n) % n; e = np.array([a * .9985, b * .9985, float(ht(a, b)) - .15]); pon(G[0, j], e, G[0, (j + 1) % n], 24 if campo else 11, int(j * 12 / n))
    N = {}      # normales suaves por punto
    for L in tri:
        for a, b, c_, k in L:
            q = np.cross(b - a, c_ - a); q = q if q[2] > 0 else -q
            for v in (a, b, c_): N[tuple(np.round(v, 2))] = N.get(tuple(np.round(v, 2)), 0) + q
    nt = 0
    for sec, L in enumerate(tri):
        v = np.array([p for a, b, c_, k in L for p in ((a, b, c_) if np.cross(b - a, c_ - a)[2] < 0 else (a, c_, b))]); k = np.repeat([q[3] for q in L], 3); m = np.array([N[tuple(np.round(p, 2))] for p in v]); m /= np.linalg.norm(m, axis=1)[:, None]
        key = np.round(np.column_stack((v * 20, k))).astype(np.int64); _, a, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); v, k, m = v[a], k[a], m[a]; inv = inv.ravel(); nt += len(inv) // 3
        put(f'monte_{sec}', [np.column_stack((v[:, 0], v[:, 2], -v[:, 1])).astype('<f4'), np.column_stack((m[:, 0], m[:, 2], -m[:, 1])).astype('<f4'), k.astype('<f4'), inv.astype('<i4')], dict(t='suelo', v=len(v), i=int(inv.size)))
    print('montes', nt, 'triangulos, hasta', round(float(np.nanmax(Z))), 'm')
