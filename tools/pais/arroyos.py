#!/usr/bin/env python3
"""Arroyos, rios y pantanos del campo: siguen la bajada del relieve desde la sierra hasta el mar, un lago o el borde de un lugar.
Uso: python3 tools/pais/arroyos.py     (despues de hornear.py y antes de mapa.py)   ->   assets/pais/arroyos.bin
Cabecera: json {arroyos: [[desde, cuantos], ...], puentes: [punto de ruta, ...], pantanos: [[x, z, radio, nivel, semilla], ...]}; despues x, z, nivel, ancho (float32) cada 7 m.
Donde uno angosto cruza una ruta pasa por una alcantarilla (la ruta no se toca); si es un rio, la ruta lo cruza sobre un puente."""
import json, os, struct, heapq, sys
import numpy as np
from scipy.ndimage import gaussian_filter, map_coordinates, distance_transform_edt, uniform_filter, minimum_filter, maximum_filter
from scipy.spatial import cKDTree
D = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))) + '/assets/pais/'
J = json.load(open(D + 'pais.json')); NX, NZ, X0, Z0 = J['nx'], J['nz'], J['x'], J['z']
Q = np.fromfile(D + 'alto.bin', '<u2').reshape(NZ, NX); H = (Q & 0xFFFE) / 95. - 100; AG = (Q & 1) == 1
B = np.fromfile(D + 'bioma.bin', 'u1').reshape((NZ + 1) // 2, (NX + 1) // 2, 4) / 255.
P32 = 32.; h = gaussian_filter(H, 1.0)[::2, ::2]; ag = AG[::2, ::2]; nz, nx = h.shape; Xg = X0 + np.arange(nx) * P32; Zg = Z0 + np.arange(nz) * P32
veda = np.zeros(h.shape, bool)      # lugares, isla de Neon y lugares famosos: ahi no entra
def caja(x0, z0, x1, z1, m): veda[max(0, int((z0 - m - Z0) / P32)):max(0, int((z1 + m - Z0) / P32) + 1), max(0, int((x0 - m - X0) / P32)):max(0, int((x1 + m - X0) / P32) + 1)] = True
for l in J['lugares'].values(): caja(*l['rect'], 40)
caja(-2560, -2048, 2560, 2560, 64); XX, ZZ = np.meshgrid(Xg, Zg)
for s in J['sitios']:
    f = np.array(s['f']); u = (XX - s['o'][0]) * f[0] + (ZZ - s['o'][2]) * f[1]; v = np.abs((XX - s['o'][0]) * -f[1] + (ZZ - s['o'][2]) * f[0]); veda |= (u > -45) & (u < s['l'] + 45) & (v < max(s['a'], 40) * .5 + 45)
# ---- por donde baja el agua (relleno de hoyos y direccion de cada celda)
fin = ag | veda; llen = np.full(h.shape, np.inf); a = np.full(h.shape, -1, np.int64); cola = []; orden = []; visto = np.zeros(h.shape, bool)
borde = fin.copy(); borde[[0, -1]] = True; borde[:, [0, -1]] = True; toca = borde & ~minimum_filter(borde, 3)
for j, i in zip(*np.nonzero(toca)): heapq.heappush(cola, (h[j, i], int(j) * nx + int(i))); visto[j, i] = True
visto |= borde; hf = h.ravel().tolist(); vf = visto.ravel().tolist(); af = [-1] * (nx * nz); V8 = [(-1, 1.), (1, 1.), (-nx, 1.), (nx, 1.), (-nx - 1, 1.41), (-nx + 1, 1.41), (nx - 1, 1.41), (nx + 1, 1.41)]
rng = np.random.default_rng(5); ru = (rng.random(nx * nz) * .35).tolist()
while cola:
    e, c = heapq.heappop(cola); orden.append(c)
    for d, _ in V8:
        k = c + d
        if 0 <= k < nx * nz and not vf[k]: vf[k] = True; af[k] = c; heapq.heappush(cola, (max(hf[k] + ru[k], e + .01), k))
ac = np.ones(nx * nz); ac *= (~fin).ravel()
for c in reversed(orden):
    if af[c] >= 0: ac[af[c]] += ac[c]
km2 = ac * P32 * P32 / 1e6; UMB = .13
corre = (km2 > UMB) & ~fin.ravel(); recibe = np.zeros(nx * nz, bool); idx = np.nonzero(corre)[0]; af = np.array(af); recibe[af[idx][af[idx] >= 0]] = True
nac = [c for c in idx if not recibe[c]]; nac.sort(key=lambda c: -km2[c]); usado = {}; lin = []
largo_ = {}
for c in reversed(orden): pass
def cam(c):
    o = [c]
    while af[c] >= 0 and not fin.ravel()[c]:
        c = int(af[c]); o.append(c)
        if c in usado: break
    return o
nac.sort(key=lambda c: -hf[c])
for c in nac:
    o = cam(int(c))
    if len(o) < 9: continue
    for q in o: usado[q] = 1
    lin.append(o)
alt = lambda x, z: map_coordinates(H, [(np.asarray(z) - Z0) / 16, (np.asarray(x) - X0) / 16], order=1, mode='nearest')
agua = lambda x, z: AG[np.clip(np.round((np.asarray(z) - Z0) / 16).astype(int), 0, NZ - 1), np.clip(np.round((np.asarray(x) - X0) / 16).astype(int), 0, NX - 1)]
R = []; RI = []; n0 = 0      # puntos de ruta con el mismo numero que en el juego
for t in J['tramos']: p = np.array(t['p']).reshape(-1, 3); R.append(p); RI += [c == '1' for c in t['ag']]
R = np.concatenate(R); RI = np.array(RI); AR = cKDTree(R[:, [0, 2]]); puentes = set(); sale = []; pts = []; tot = 0; cruz = [0, 0]; lagunas = []
for o in lin:
    o = np.array(o); p = np.column_stack((X0 + o % nx * P32, Z0 + o // nx * P32)).astype(float); w = np.clip(1.9 + 4.0 * np.sqrt(km2[o]), 3.2, 15.)
    for _ in range(3): p[1:-1] = p[1:-1] * .5 + (p[:-2] + p[2:]) * .25
    s = np.r_[0, np.cumsum(np.hypot(*np.diff(p, axis=0).T))]; m = max(4, int(s[-1] / 7)); u = np.linspace(0, s[-1], m); q = np.column_stack([np.interp(u, s, p[:, i]) for i in (0, 1)]); w = gaussian_filter(np.interp(u, s, w), 6)
    t = np.gradient(q, axis=0); t /= np.maximum(np.hypot(*t.T), 1e-6)[:, None]; g = np.interp(u, np.arange(0, s[-1] + 42, 42), rng.normal(0, 1, len(np.arange(0, s[-1] + 42, 42)))); g = gaussian_filter(g, 2.5) * np.minimum(1, np.minimum(np.arange(m), np.arange(m)[::-1]) / 10); q = q + np.column_stack((-t[:, 1], t[:, 0])) * g[:, None] * (5 + w)[:, None]      # meandros
    lado = np.column_stack((-t[:, 1], t[:, 0])); hh = np.min([alt(*(q + lado * k * (w[:, None] / 2 + 3)).T) for k in (-1, 0, 1)], 0); y = hh - .45
    d, k = AR.query(q); ry = R[k, 1]
    ancho = w > 6.5; y = np.where((d < 15) & ~RI[k], np.minimum(y, ry - np.where(ancho, 2.6, 1.25)), y); y = np.where((d < 15) & RI[k], np.minimum(y, ry - 2.6), y)
    y = gaussian_filter(y, 1.2); fuera = agua(*q.T) | veda[np.clip(((q[:, 1] - Z0) / P32).round().astype(int), 0, nz - 1), np.clip(((q[:, 0] - X0) / P32).round().astype(int), 0, nx - 1)]
    ini = 0
    while ini < m - 14:      # por pedazos: si para seguir tuviera que cavar un cañon, ahi termina en una laguna y del otro lado nace otro
        while ini < m and fuera[ini]: ini += 1
        if ini >= m - 14: break
        yy = np.minimum.accumulate(y[ini:]); hondo = np.nonzero(hh[ini:] - yy > 2.6)[0]; z = np.nonzero(fuera[ini:])[0]; f_ = min(m - ini, int(z[0]) + 3 if len(z) else 10 ** 9); sigue = m; corta = False
        if len(hondo) and hondo[0] < f_:
            i = int(hondo[0]); baja = int(np.nonzero(yy == yy[i])[0][0]); cima = ini + baja + int(np.argmax(hh[ini + baja:ini + i + 60])); f_ = baja + 1; sigue = max(cima, ini + baja + 6); corta = True
        a, b = ini, ini + f_; ini = sigue if corta else (b + 1 if len(z) else m)
        if b - a < 14: continue
        q_, y_, w_, d_, k_, an = (v[a:b] for v in (q, np.r_[np.zeros(a), yy], w, d, k, ancho)); y_ = np.maximum(np.minimum.accumulate(gaussian_filter(y_, 1.0)), J['mar'] - .1)
        for i in np.nonzero((d_ < 14) & an)[0]:      # rio: la ruta pasa por un puente
            for r in AR.query_ball_point(q_[i], w_[i] / 2 + 9): puentes.add(int(r))
        c_ = (d_ < 5) & (np.r_[99, d_[:-1]] >= 5); cruz[0] += int((c_ & ~an).sum()); cruz[1] += int((c_ & an).sum())
        w_ = w_ * np.clip(np.arange(len(w_)) / 12 + .35, 0, 1); pts.append([tot, len(q_)]); tot += len(q_); sale.append(np.column_stack((q_, y_, w_)))
        if corta and d_[-1] > 34: lagunas.append((*q_[-1], float(min(d_[-1] - 16, 27)), float(y_[-1])))
A = np.concatenate(sale); TA = cKDTree(A[:, :2])
# ---- pantanos: bajos llanos cerca de una ruta, uno por zona
h16 = gaussian_filter(H, 1.5); sd = np.sqrt(np.maximum(uniform_filter(h16 ** 2, 9) - uniform_filter(h16, 9) ** 2, 0))[::2, ::2]; bi = B[:nz, :nx]; c = (sd < .85) & ~veda & ~maximum_filter(ag, 7) & (bi[..., 2] < .12) & (h > 1.5) & (h < 160); jj, ii = np.nonzero(c); cx = np.column_stack((X0 + ii * P32, Z0 + jj * P32))
d, k = AR.query(cx); n_ = bi[jj, ii, 1]; ok = (d > 62) & (d < 230); cx, dd, sd_, cu = cx[ok], d[ok], sd[jj, ii][ok], n_[ok]; val = sd_ * 1.2 + cu * .8 + rng.random(len(cx)) * .5; pan = []
for i in np.argsort(val):
    if len(pan) >= 22: break
    if any(np.hypot(*(cx[i] - np.array(p[:2]))) < 1500 for p in pan): continue
    r = float(np.clip(dd[i] - 24, 38, 72)); a_ = np.linspace(0, 6.28, 24); z = np.concatenate([alt(cx[i][0] + np.cos(a_) * r * f, cx[i][1] + np.sin(a_) * r * f) for f in (.25, .5, .75, 1.)])
    if np.ptp(z) > 3.6: continue
    pan.append([round(float(cx[i][0]), 1), round(float(cx[i][1]), 1), round(r, 1), round(float(np.percentile(z, 30)) - .1, 2), int(rng.integers(1, 99))])
for x, z, r, y in lagunas:      # donde el arroyo no encuentra salida
    if all(np.hypot(x - q[0], z - q[1]) > r + q[2] + 12 for q in pan): pan.append([round(float(x), 1), round(float(z), 1), round(r, 1), round(y, 2), int(rng.integers(1, 99))])
c = json.dumps(dict(arroyos=pts, puentes=sorted(puentes), pantanos=pan), separators=(',', ':')).encode(); c += b' ' * (-len(c) % 4)
open(D + 'arroyos.bin', 'wb').write(struct.pack('<I', len(c)) + c + A.astype('<f4').tobytes())
print('arroyos', len(pts), 'km', round(tot * 7 / 1000), 'ancho', A[:, 3].min().round(1), np.median(A[:, 3]).round(1), A[:, 3].max().round(1), '| cruces por caño', cruz[0], 'por puente', cruz[1], '| puntos de ruta en puente', len(puentes), '| pantanos', len(pan), '| KB', os.path.getsize(D + 'arroyos.bin') // 1024)
y = A[:, 2]; g = alt(A[:, 0], A[:, 1]); print('debajo del suelo', np.percentile(g - y, [1, 50, 95, 99, 100]).round(1))
