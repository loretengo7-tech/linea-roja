#!/usr/bin/env python3
"""Saca los paredones al borde del agua: la ladera sube como mucho a 45 grados desde la orilla. No toca nada pegado a un lugar, una ruta o un sitio.
Uso (despues de hornear.py, antes de arroyos.py y maqueta.py): python3 tools/pais/orillas.py"""
import json, os, numpy as np
from scipy.ndimage import distance_transform_edt, gaussian_filter
from scipy.spatial import cKDTree
D = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))) + '/assets/pais/'
d = json.load(open(D + 'pais.json')); nx, nz, x0, z0 = int(d['nx']), int(d['nz']), d['x'], d['z']
q = np.fromfile(D + 'alto.bin', '<u2').reshape(nz, nx); A = (q & 1).astype(bool); H = (q & 0xFFFE) / 95 - 100
niv = np.fromfile(D + 'nivel.bin', '<i2').reshape((nz + 1) // 2, (nx + 1) // 2) / 50
# la montana de Kamikochi baja hasta el lago de Suwa en vez de terminar cortada en el borde del lugar
X, Z = np.meshgrid(x0 + np.arange(nx) * 16., z0 + np.arange(nz) * 16.); ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
K, U = d['lugares']['kamikochi'], d['lugares']['suwa']['rect']; a, b, c, e = K['rect']; g = np.hypot(X - np.clip(X, a, c), Z - np.clip(Z, b, e)); s_ = np.hypot(X - np.clip(X, U[0], U[2]), Z - np.clip(Z, U[1], U[3]))
f = gaussian_filter(np.interp(Z[:, 0], b + 8. * np.arange(len(K['lados']['e'][0])), K['lados']['e'][0]), 2)[:, None] * np.ones(nx); f = np.where(X > c, f, gaussian_filter(np.interp(X[0], a + 8. * np.arange(len(K['lados']['s'][0])), K['lados']['s'][0]), 2)[None]); f = (f - 4) * np.clip(1 - g / 330, 0, 1) ** 1.25 - 1.5 + 6 * ss(20, 120, g) * ss(330, 200, g) * np.sin(X / 37 + np.sin(Z / 51) * 2)
su = (X > c - 420) & (g > 0) & (g < 330) & (s_ > 0) & (Z > b + 200) & (Z < e + 260) & (f > H); H = np.where(su, H + (f - H) * ss(12, 70, s_), H); A &= ~(su & (H > -3)); print('ladera de Kamikochi', int(su.sum()), 'celdas')
m, (j, i) = distance_transform_edt(~A, return_indices=True); m *= 16; N = niv[np.minimum(j // 2, niv.shape[0] - 1), np.minimum(i // 2, niv.shape[1] - 1)]
r = gaussian_filter(np.random.default_rng(5).standard_normal(H.shape), 5); r /= r.std(); tope = N + 2 + m * (.92 + .12 * r) + np.maximum(m - 90, 0) ** 1.5 * .05
lej = np.full(H.shape, 1e9)
for l in d['lugares'].values(): a, b, c, e = l['rect']; lej = np.minimum(lej, np.hypot(X - np.clip(X, a, c), Z - np.clip(Z, b, e)))
P = np.concatenate([np.array(t['p']).reshape(-1, 3)[:, [0, 2]] for t in d['tramos']]); c = (~A) & (H > tope); k = np.zeros(H.shape); t, _ = cKDTree(P).query(np.column_stack((X[c], Z[c]))); k[c] = ss(60, 150, t) * ss(0, 90, lej[c]) * ~su[c]
S = d.get('sitios', []); S = list(S.values()) if isinstance(S, dict) else S
for s in S:
    p = s.get('p') or s.get('o') or s.get('at')
    if p: k *= ss(150, 260, np.hypot(X - p[0], Z - p[-1]))
n = H - np.maximum(H - tope, 0) * k; v = gaussian_filter(n, .8); n = np.where(k > 0, v * k + n * (1 - k), H); print('celdas', int((k > 0).sum()), 'bajan hasta', (H - n).max().round(1), 'm; sitios', len(S))
u = (np.clip(np.round((n + 100) * 95), 0, 65535).astype('<u2') & 0xFFFE) | A.astype('<u2'); np.where((k > 0) | su, u, q).astype('<u2').tofile(D + 'alto.bin')
