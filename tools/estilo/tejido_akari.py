#!/usr/bin/env python3
"""El conjunto f_tejido de Akari: sueter grande acanalado (molde de sueter_akari.py) con dibujo propio y pollera cruzada a cuadros con moño, movida por nedo-blender.

    python3 tools/estilo/tejido_akari.py huesos.json CARPETA_DE_MAKEHUMAN CARPETA_DE_PAQUETES CARPETA_DE_NEDO molde.npz [tela.bin ya calculada]

huesos.json sale de huesos_ropa.tscn con f_akai como cuerpo. Sale assets/anime/ropa/f_tejido.{glb,png,bin} y _n.png. Lo que queda debajo del sueter se saca: no hay
nada que pueda atravesarlo.
"""
import json, struct, sys
from pathlib import Path
import numpy as np
import fast_simplification as fq
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy.interpolate import griddata
from scipy.spatial import ConvexHull, cKDTree
import ropa as r, cuerpo_akari as c, sueter_vivo, top_akari
R = c.R; sua = c.sua; HO, CO, MA = np.array([.1089, 1.2554, -.0488]), np.array([.2729, 1.1059, -.0508]), np.array([.4215, .9741, .0330]); N = 1536; YC = .973; AL = 1.03
Y0, Y1 = .990, .700; AT = .60      # talle y ruedo de la pollera, alto del renglon del torso
VUELO = .7
VTOP = (.971, .999)      # renglon del top, en la mitad derecha
VT, VS, VP = (0, .42), (.43, .66), (.67, 1.)      # renglones del dibujo: torso, mangas y pollera


def manga(p):
    """Lado, distancia y avance por el brazo (0 a 2) de cada punto del molde sin caer."""
    l = np.where(p[:, 0] >= 0, 1., -1.); q = p * np.stack([l, l * 0 + 1, l * 0 + 1], 1); D, T, A = np.full(len(p), 9.), np.zeros(len(p)), np.zeros(len(p))
    for k, (a, b) in enumerate(((HO, CO), (CO, MA))):
        d = b - a; t = np.clip((q - a) @ d / (d @ d), 0, 1.35 if k else 1); e = q - a - t[:, None] * d; x = np.linalg.norm(e, axis=1); u = d / np.linalg.norm(d); ab = np.array([0, -1., 0]); ab = ab - u * (ab @ u); ab /= np.linalg.norm(ab); la = np.cross(u, ab); m = x < D; D[m], T[m] = x[m], (t + k)[m]; A[m] = np.arctan2(e @ la, -(e @ ab))[m]      # la costura queda por abajo
    return l, D, T, A


def dibuja(p, tri):
    """Lugar de cada esquina en el dibujo."""
    l, D, T, A = manga(p); es = (np.abs(p[:, 0]) > .165) & (T > .28) & (D < .10); q = p[tri]; ch = es[tri].sum(1) >= 2; th = np.arctan2(p[:, 0], p[:, 2] - np.interp(p[:, 1], [.85, 1.1, 1.25], [-.004, .006, -.030])); u = np.where(ch[:, None], .5 + A[tri] / (2 * np.pi), .5 + th[tri] / (2 * np.pi)); v = np.where(ch[:, None], (T[tri] - .15) / 1.95, (1.33 - p[tri][..., 1]) / AT)
    u = np.where((np.ptp(u, axis=1) > .5)[:, None] & (u < .5), u + 1, u); X = np.where(ch[:, None], (.02 + u.clip(0, 1.12) * .42) + np.where(l[tri[:, :1]] < 0, .5, 0), u); Y = np.where(ch[:, None], VS[0] + v.clip(0, 1) * (VS[1] - VS[0]), VT[0] + v.clip(0, 1) * (VT[1] - VT[0])); return np.stack([X, Y], 2), ch


def suaviza(v, f, n):
    for _ in range(n):
        s, m = np.zeros_like(v), np.zeros(len(v))
        for a in range(3): np.add.at(s, f[:, a], v[f[:, (a + 1) % 3]] + v[f[:, (a + 2) % 3]]); np.add.at(m, f[:, a], 2)
        v = v * .5 + .5 * s / m[:, None]
    return v


def vuelo(per, yy, q):
    """Radio de la pollera: recta, apenas abierta abajo."""
    el = lambda a, b: 1 / np.sqrt((np.sin(q) / a) ** 2 + (np.cos(q) / b) ** 2); t = np.clip((Y0 - yy) / (Y0 - Y1), 0, 1); r = el(.128 + .052 * t, .100 + .050 * t); piso = c.radio(per, yy, q) + .008 + .006 * t; k = .010; m = np.maximum(r, piso); return m + k * np.exp(-np.abs(r - piso) / k) * .5


def pollera(per, filas):
    """Pollera cruzada: un paño que da la vuelta y se encima adelante con la punta redondeada, mas un moño y dos cintas en la cadera izquierda."""
    V, U, F = [], [], []; n = 14 * (filas - 1) // 2; Q0, Q1 = -.35, 2 * np.pi + .75; t = np.linspace(0, 1, filas); qs = np.linspace(Q0, Q1, n)
    def malla(P, W, a, b): o = len(V); V.extend(P.reshape(-1, 3)); U.extend(W.reshape(-1, 2)); F.extend(x for i in range(a - 1) for j in range(b - 1) for k in [o + i * b + j] for x in ((k, k + b, k + 1), (k + 1, k + b, k + b + 1)))
    P = np.zeros((filas, n, 3)); W = np.zeros((filas, n, 2))
    for j, q in enumerate(qs):
        enc = sua(q, Q1 - 1.25, Q1 - .95); largo = Y1 + .010 * np.sin(q) + .105 * np.clip((q - (Q1 - .62)) / .62, 0, 1) ** 2.2; y = Y0 + (largo - Y0) * t; r_ = vuelo(per, y, np.full(filas, q)) + .002 + .0045 * enc + .0035 * t * np.sin(q * 5 + .6) * t; P[:, j] = np.stack([np.sin(q) * r_, y, np.cos(q) * r_], 1); W[:, j] = np.stack([np.full(filas, q / (2 * np.pi) + .5), (Y0 - y) / .36], 1)
    malla(P, W, filas, n)
    qm, ym = 1.12, .862; C = np.array([np.sin(qm), 0, np.cos(qm)]) * (vuelo(per, np.array([ym]), np.array([qm]))[0] + .016) + [0, ym, 0]; S = np.array([np.cos(qm), 0, -np.sin(qm)]); O = np.array([np.sin(qm), 0, np.cos(qm)]); A = np.array([0, 1., 0]); m = 7 if filas > 5 else 4
    for l in (1, -1):      # los dos lazos
        a = np.linspace(0, 2 * np.pi, 2 * m + 1); L = np.zeros((len(a), 3, 3)); X = np.zeros((len(a), 3, 2))
        for i, g in enumerate(a):
            x = .029 * (1 - np.cos(g)); an = .006 + .016 * np.sin(g / 2) ** 1.2
            for k, e in enumerate((-1, 0, 1)): L[i, k] = C + S * l * x + O * (.009 * np.sin(g) * (1 if g < np.pi else .8)) + A * (e * an + l * .10 * x); X[i, k] = (.1 + g * .010, .35 + e * .05)
        malla(L, X, len(a), 3)
    a = np.linspace(0, 2 * np.pi, 7); malla(np.array([[C + A * (e * .008) + S * .008 * np.cos(g) + O * .012 * np.sin(g) for g in a] for e in (1, 0, -1)]), np.array([[(.3 + g * .004, .40 + e * .02) for g in a] for e in (1, 0, -1)]), 3, 7)      # el nudo
    for l, largo, ancho, tela in ((1, .125, .013, 0), (-1, .105, .013, 0), (.5, .25, .008, 1), (-.4, .21, .008, 1)):      # puntas a cuadros y cintas oscuras
        h = np.linspace(0, 1, 2 * m); L = np.zeros((len(h), 3, 3)); X = np.zeros((len(h), 3, 2))      # con un pliegue al medio: de canto tambien se ven
        for i, z in enumerate(h):
            y = ym - largo * z; qq = qm + l * (.03 + .15 * z) + .02 * np.sin(z * 7 + l); r_ = vuelo(per, np.array([max(y, Y1)]), np.array([qq]))[0] + .013 + .004 * tela * (l > 0) + .003 * np.sin(z * 9)
            for k, e in enumerate((-1, 0, 1)): w = qq + e * ancho * (.55 + .45 * z ** .5) / r_; rr = r_ + .007 * (e == 0) * min(1, z * 5); L[i, k] = [np.sin(w) * rr, y + e * .006 * (z == 1), np.cos(w) * rr]; X[i, k] = (.2 + e * ancho, .2 + largo * z / .36) if not tela else (.1 + .1 * z, .95 + e * .025)
        malla(L, X, len(h), 3)
    return np.array(V), np.array(U), np.array(F)


def conejo(d, cx, cy, k):
    """Dibujo propio a lapiz, bien grande: un conejo de peluche remendado, con ojo en X y corazon, y 赤い夜 a mano."""
    az = np.random.default_rng(4); ar = lambda x, y, a, b, g0, g1, n=40: [(x + a * np.cos(np.radians(g)), y + b * np.sin(np.radians(g))) for g in np.linspace(g0, g1, n)]
    def L(P, t=6):      # dos trazos que no coinciden del todo, como a mano
        for z in range(2): q = az.normal(0, .010, (2, 2)); w = np.linspace(0, 1, len(P)); d.line([(cx + (x + q[0, 0] * (1 - s) + q[1, 0] * s) * k * 1.26, cy + (y + q[0, 1] * (1 - s) + q[1, 1] * s) * k) for (x, y), s in zip(P, w)], fill=255, width=t - 2 * z, joint='curve')
    def punt(P, h=.035):      # costura
        L(P, 4); P = np.array(P)
        for i in range(2, len(P) - 2, max(len(P) // 7, 1)): u = P[i + 1] - P[i - 1]; u = np.array([-u[1], u[0]]) / (np.linalg.norm(u) + 1e-9) * h; L([tuple(P[i] - u), tuple(P[i] + u)], 4)
    L(ar(0, -.42, .46, .37, -62, 242, 60)); L(ar(-.24, -1.02, .14, .36, 118, 412, 50)); L(ar(-.24, -1.0, .065, .24, 110, 420, 40), 4)      # cabeza y oreja parada
    L([(.13, -.75), (.17, -1.05), (.27, -1.24), (.43, -1.22), (.60, -1.02), (.69, -.80), (.62, -.70), (.50, -.80), (.40, -.93), (.33, -.72)]); L([(.30, -1.10), (.46, -1.02), (.58, -.84)], 4)      # oreja caida
    [L([(-.19 - .065 * g, -.47 - .065), (-.19 + .065 * g, -.47 + .065)], 9) for g in (-1, 1)]; [L(ar(.19, -.47, a, a * 1.15, 0, 360, 24), 7) for a in (.062, .035, .012)]
    L([(-.05, -.34), (.05, -.34), (0, -.28), (-.05, -.34)], 7); L(ar(-.07, -.27, .07, .06, 0, 170)); L(ar(.07, -.27, .07, .06, 10, 180)); punt([(.04 + .02 * np.sin(i), -.79 + i * .025) for i in range(10)])
    L(ar(0, .36, .47, .50, -58, 238, 60)); L(ar(-.50, .16, .15, .30, 40, 290)); L(ar(.50, .16, .15, .30, -110, 140))      # panza y brazos
    for x in (-.34, .34): L(ar(x, .80, .25, .20, 0, 360, 44)); L(ar(x, .81, .13, .11, 0, 360, 30), 4); punt([(x - .10 + .02 * i, .68) for i in range(11)], .022)
    co = lambda x, y, e: [(x + e * 16 * np.sin(g) ** 3 / 16, y - e * (13 * np.cos(g) - 5 * np.cos(2 * g) - 2 * np.cos(3 * g) - np.cos(4 * g)) / 16) for g in np.linspace(0, 2 * np.pi, 46)]
    L(co(0, .26, .24), 9); L(co(0, .25, .17), 4); punt([(-.10 + .02 * i, .24) for i in range(11)], .03); punt([(-.36 + .035 * i, .56 + .02 * np.sin(i * .5)) for i in range(20)], .025)
    for x, y, q in ((-.78, -.62, .12), (-.68, -.30, .07), (.86, -.42, .12), (.78, -.10, .07), (-.82, .52, .09), (.84, .56, .10)): L([(x, y - q), (x + q * .2, y - q * .2), (x + q * .8, y), (x + q * .2, y + q * .2), (x, y + q), (x - q * .2, y + q * .2), (x - q * .8, y), (x - q * .2, y - q * .2), (x, y - q)], 5)
    fu = ImageFont.truetype('/usr/share/fonts/opentype/ipafont-gothic/ipag.ttf', int(k * .30)); [d.text((cx + (i - 1) * k * .40 - k * .72, cy + k * (1.20 - .05 * i)), ch, font=fu, fill=255, anchor='mm', stroke_width=2) for i, ch in enumerate('赤い夜')]
    return co


def telas(reposo, v, f):
    """Color y relieve: acanalado, pliegues de la caida (la luz que les falta en el fondo), dibujo y puños."""
    col = np.zeros((N, N, 3)); alt = np.zeros((N, N)); uv, ch = dibuja(reposo, f); hondo = (v - suaviza(v, f, 14)); nn = r.normales(v, f); hondo = (hondo * nn).sum(1); yy, xx = np.mgrid[0:N, 0:N]; yy, xx = (yy + .5) / N, (xx + .5) / N; cav = np.zeros((N, N))
    for m, (a, b), x0, x1 in ((~ch, VT, 0, 1), (ch & (uv[:, 0, 0] < .5), VS, 0, .5), (ch & (uv[:, 0, 0] >= .5), VS, .5, 1)):
        P = uv[m].reshape(-1, 2); q = hondo[f[m]].reshape(-1); P = np.concatenate([P, P - [1, 0], P + [1, 0]]) if x1 - x0 == 1 else P; q = np.tile(q, len(P) // len(q)); P, i = np.unique(np.round(P, 5), axis=0, return_index=True); q = q[i]; z = (slice(int(a * N), int(b * N)), slice(int(x0 * N), int(x1 * N))); w = griddata(P, q, (xx[z][::3, ::3], yy[z][::3, ::3]), method='linear'); w = np.where(np.isfinite(w), w, 0); cav[z] = np.asarray(Image.fromarray(w.astype(np.float32)).resize((z[1].stop - z[1].start, z[0].stop - z[0].start), Image.BICUBIC))
    cav = np.asarray(Image.fromarray(cav.astype(np.float32)).filter(ImageFilter.GaussianBlur(2))) if False else cav; to = yy < VT[1] + .005; ma = (yy >= VT[1] + .005) & (yy < VS[1] + .005); paso = 1 / 104; ca = np.where(to, xx / paso, (xx % .5) / (paso * 1.05)); s = .5 + .5 * np.cos(ca * 2 * np.pi); punto = .5 + .5 * np.cos(yy * N / 5 * 2 * np.pi + (np.round(ca) % 2) * np.pi)
    vt, vs = (yy - VT[0]) / (VT[1] - VT[0]) * AT, (yy - VS[0]) / (VS[1] - VS[0]); al = 1.33 - vt; al = al - .28 * .19 * np.sin((xx - .5) * 2 * np.pi) * sua(-al, -1.10, -.88) - .834; dobla = np.where(to, al < .036, vs > .86); s = np.where(dobla, .5 + .5 * np.cos(ca * 1.5 * 2 * np.pi), s); base = np.array([.925, .915, .925]); c_ = base * (.56 + .44 * s ** .42)[..., None] * (.96 + .04 * punto)[..., None]; c_ *= np.where(dobla & (np.abs(np.where(to, al - .033, (vs - .868) * .32)) < .0016), .62, 1)[..., None]
    tin = Image.new('L', (N, N), 0); d = ImageDraw.Draw(tin); co = conejo(d, N * .455, N * VT[1] * .560, 143)
    for lado in (0, .5):      # corazones y estrellas en las mangas
        for x, y, q in ((.23, .28, 30), (.17, .50, 20), (.28, .62, 34), (.12, .74, 24)): X, Y = (lado + x) * N, (VS[0] + (VS[1] - VS[0]) * y) * N; [d.line([(X + a * e, Y + b * e) for a, b in co(0, 0, 1)], fill=255, width=w_, joint='curve') for e, w_ in ((q, 6), (q * .62, 3))]
    w = np.asarray(tin.filter(ImageFilter.GaussianBlur(.8))).astype(float)[..., None] / 255 * (.55 + .45 * s ** .5)[..., None]; c_ = c_ * (1 - w) + np.array([.085, .070, .085]) * w; som = np.clip(cav / .006, -1, 1); c_ *= (1 + np.where(som < 0, .42, .10) * som)[..., None] * np.where((som < 0)[..., None], 1 + np.array([.05, -.01, .03]) * -som[..., None], 1); k = to | ma; col[k] = c_[k]; alt = np.where(k, s * 2.2 + np.clip(cav / .001, -8, 8) * 1.3, 0)
    po = yy >= VP[0]; X, Y = (xx * N) % 64, ((yy - VP[0]) * N) % 64; raya = lambda q, a, g: (np.minimum(np.abs(q - a), 64 - np.abs(q - a)) < g).astype(float); sar = ((xx * N + yy * N).astype(int) // 2 % 2) * .5 + .5      # cuadros negros y blancos con hilo cruzado
    tr = lambda q: np.maximum.reduce([raya(q, 32, 9) * .34, raya(q, 6, 2.2) * .85, raya(q, 58, 2.2) * .85, raya(q, 32, 1.4) * .75]); pl = np.clip(tr(X) * (.60 + .40 * sar) + tr(Y) * (1 - .40 * sar), 0, 1)[..., None]; q = np.array([.060, .055, .070]) * (1 - pl) + np.array([.90, .87, .87]) * pl; m = (yy - VP[0]) / (VP[1] - VP[0]); q = np.where((np.abs(m - .795) < .003)[..., None], q * .5, q); q = np.where((m > .90)[..., None], np.array([.085, .080, .110]) * (.85 + .3 * sar[..., None]), q); col[po] = q[po]; alt = np.where(po, sar * .5, alt)
    to_ = (yy > .9685) & (xx >= .5); h = (yy - VTOP[0]) / (VTOP[1] - VTOP[0]); ca = .5 + .5 * np.cos(xx * N / 6 * 2 * np.pi); q = np.array([.105, .095, .125]) * (.70 + .55 * ca)[..., None]; q = np.where(((h > .15) & (h < .27))[..., None], np.array([.86, .83, .86]), q); col[to_] = q[to_]; alt = np.where(to_, ca * .8, alt)      # top negro acanalado, con vivo claro en la punta del volado
    Image.fromarray((col.clip(0, 1) * 255).astype(np.uint8)).convert('RGBA').save(R / 'ropa/f_tejido.png', optimize=True)
    gy, gx = np.gradient(alt); n = np.stack([-gx, gy, np.ones_like(gx) * 1.5], 2); n /= np.linalg.norm(n, axis=2, keepdims=True); ni = Image.fromarray(((n * .5 + .5) * 255).astype(np.uint8)); ni.resize((1024, 1024), Image.LANCZOS).save(R / 'ropa/f_tejido_n.png', optimize=True)


def funda(per, n=60, m=17):
    """Tela lisa que envuelve la cadera, del talle al ruedo: es la que simula nedo. Las tablas y el borde del sueter copian su movimiento, asi nunca se cruzan entre si."""
    q = np.arange(n) * 2 * np.pi / n; y = np.linspace(AL, Y1, m); V = np.concatenate([np.stack([np.sin(q) * (r_ := vuelo(per, np.full(n, min(a, Y0)), q) + .008), np.full(n, a), np.cos(q) * r_], 1) for a in y]); F = [x for i in range(m - 1) for j in range(n) for a, b in [(i * n + j, i * n + (j + 1) % n)] for x in ((a, a + n, b), (b, a + n, b + n))]; return V, np.array(F)


def en_funda(p, n=60, m=17):
    """Los cuatro puntos de la funda que rodean a cada punto, y cuanto pesa cada uno."""
    j = (np.arctan2(p[:, 0], p[:, 2]) / (2 * np.pi) % 1) * n; i = np.clip((AL - p[:, 1]) / (AL - Y1) * (m - 1), 0, m - 1.001); i0, j0 = i.astype(int), j.astype(int) % n; a, b = i - i0, j - j.astype(int); j1 = (j0 + 1) % n; return np.stack([i0 * n + j0, i0 * n + j1, (i0 + 1) * n + j0, (i0 + 1) * n + j1], 1), np.stack([(1 - a) * (1 - b), (1 - a) * b, a * (1 - b), a * b], 1)


def asienta(C, V, W, F, sims, body, bw, bf):
    """Repasa lo que simulo nedo: ninguna hebra se estira mas de un 15 %, ningun punto queda dentro del cuerpo y no hay saltos entre cuadros."""
    n = 60; e = np.sort(np.concatenate([F[:, [0, 1]], F[:, [1, 2]], F[:, [2, 0]]]), 1); e = np.unique(e, axis=0); L0 = np.linalg.norm(V[e[:, 0]] - V[e[:, 1]], axis=1); gr = np.maximum(np.bincount(e.reshape(-1), minlength=len(V)), 1)[:, None]; fijo = V[:, 1] >= YC; LF = np.where(~fijo)[0]; Ri = np.linalg.inv(np.concatenate([C.R, np.tile([[[0, 0, 0, 1]]], (len(C.R), 1, 1))], 1)); us = np.unique(bf); sal = []
    for mar, (kn, D, _) in zip(['idle', 'stroll', 'u_walk_f', 'u_jog', 'u_sprint'], sims):
        Q = np.array(C.h['anims'][mar]['cuadros']).reshape(len(C.h['anims'][mar]['cuadros']), -1, 3, 4)[:kn]; B = [r_pose(q, Ri, V, W) for q in Q]; P = [b.copy() for b in B]; cu = [r_pose(q, Ri, body, bw) for q in Q]; no = [r.normales(q, bf)[us] for q in cu]; cu = [q[us] for q in cu]; tr = [cKDTree(q) for q in cu]
        for k in range(kn): P[k][LF] += D[k]
        P = np.array(P)
        for vuelta in range(4):
            if vuelta and kn > 1: P = P * .5 + .25 * (np.roll(P, 1, 0) + np.roll(P, -1, 0))
            for k in range(kn):
                p = P[k]
                for z in range(40):
                    d = p[e[:, 1]] - p[e[:, 0]]; l = np.linalg.norm(d, axis=1) + 1e-9; f = np.where(l > L0 * 1.15, l - L0 * 1.15, np.where(l < L0 * .55, l - L0 * .55, 0)) / l * .5; m = np.zeros_like(p); np.add.at(m, e[:, 0], d * f[:, None]); np.add.at(m, e[:, 1], -d * f[:, None]); p = p + m / gr * 1.7
                    if z % 4 == 3: dd, i = tr[k].query(p, 3); nn = no[k][i].mean(1); nn /= np.linalg.norm(nn, axis=1, keepdims=True) + 1e-9; h = ((p[:, None] - cu[k][i]) * no[k][i]).sum(2).mean(1); q = (h < .012) & (dd[:, 0] < .09); p[q] += nn[q] * (.012 - h[q])[:, None]
                    p[fijo] = B[k][fijo]
                P[k] = p
        l = np.linalg.norm(P[:, e[:, 1]] - P[:, e[:, 0]], axis=2) / L0; ad = 0
        for k in range(kn): dd, i = tr[k].query(P[k][LF], 3); h = ((P[k][LF][:, None] - cu[k][i]) * no[k][i]).sum(2).mean(1); ad += ((h < 0) & (dd[:, 0] < .09)).sum()
        G = P - np.array(B); print(f"    {mar}: estira {np.percentile(l, 99.5):.2f} (max {l.max():.2f}), adentro {ad} de {kn * len(LF)}, salto {np.abs(np.diff(G, axis=0)).max() if kn > 1 else 0:.3f}"); sal.append((kn, G[:, LF], None))
    return sal


SENTADA = ['crouch', 'drive', 'e_agotada', 'e_agotada_piso', 'e_arrodilla', 'e_ayuda', 'e_baranda', 'e_camina_cuidado', 'e_camina_f', 'e_camina_feliz', 'e_camina_herida', 'e_camina_mensaje', 'e_camina_suelta', 'e_corre_anime', 'e_corre_f', 'e_herida', 'e_llora_piso', 'e_medita', 'e_piso', 'e_reza', 'e_tambalea', 'e_tiembla', 'floor', 'kneel', 'llora_rodillas', 'ride', 'sit', 'sit_down', 'sit_escribe', 'sit_habla', 'sit_relax', 'sit_table', 'squat', 'stand_up', 'swing', 'u_crouch', 'u_crouch_walk', 'warm']      # en el orden de MARCHAS (src/people/prenda.gd), desde la 5


def apoya(C, V, W, body, bw, bf, n=60):
    """Sentada, la tela no se hunde entre las piernas: cada vuelta de la funda es la tira tensa que rodea a los dos muslos en un plano que va girando de la cintura al ruedo."""
    Ri = np.linalg.inv(np.concatenate([C.R, np.tile([[[0, 0, 0, 1]]], (len(C.R), 1, 1))], 1)); LF = np.where(V[:, 1] < YC)[0]; hu = lambda q, b: q[C.nom.index('Bip01 ' + b)][:, 3]; bf = bf[(body[bf][..., 1] > .58).all(1)]; m = len(V) // n; ar = np.concatenate([bf[:, [0, 1]], bf[:, [1, 2]], bf[:, [2, 0]]]); sal = []
    def anda(P, d): P = np.array(P); l = np.linalg.norm(np.diff(P, axis=0), axis=1); a = np.concatenate([[0], np.cumsum(l)]); return np.array([np.interp(d, a, P[:, k]) for k in range(3)])
    for mar in SENTADA:
        Q = np.array(C.h['anims'][mar]['cuadros']); Q = Q.reshape(len(Q), -1, 3, 4); G = []
        for q in Q:
            L = r_pose(q, Ri, V, W); cu = r_pose(q, Ri, body, bw); ca = (hu(q, 'L Thigh') + hu(q, 'R Thigh')) / 2; t = (hu(q, 'L Calf') + hu(q, 'R Calf')) / 2 - ca; t[0] = 0; t /= np.linalg.norm(t); al = np.degrees(np.arccos(np.clip(-t[1], -1, 1))); mu = [hu(q, l + ' Calf') - hu(q, l + ' Thigh') for l in 'LR']; ab = np.degrees(np.arccos(np.clip(mu[0] @ mu[1] / np.linalg.norm(mu[0]) / np.linalg.norm(mu[1]), -1, 1))); k = max(sua(al, 12, 50), sua(ab, 18, 50)); O = L.copy(); f0 = int(np.argmax(V[::n, 1] < YC)); arr = np.array([t[1] * 0, 0, 0]); no = np.array([0, t[2], -t[1]])      # `no`: hacia arriba del muslo
            if k > 0:
                Wf, Wb = L[(f0 - 1) * n], L[(f0 - 1) * n + n // 2]; pl = ca + no * .085; ad = [Wf, [0, max(pl[1], ca[1] + .085) + .02, Wf[2]], pl + t * .36]; at = [Wb, [0, ca[1] + .02, Wb[2] - .02], [0, ca[1] - .10, Wb[2] + .05], ca - no * .09 + t * .40]
                for i in range(f0, m):
                    d = V[(f0 - 1) * n, 1] - V[i * n, 1]; do = sua(al, 95, 122); a, b = anda(ad, d * (1.18 - .68 * do)), anda(at, d * (1.30 + .75 * do)); e = a - b; e[0] = 0; an = np.linalg.norm(e); e /= an; nn = np.cross([1., 0, 0], e); h = (cu - b) @ nn; c_ = h[ar[:, 0]] * h[ar[:, 1]] < 0; x = ar[c_]; u = (h[x[:, 0]] / (h[x[:, 0]] - h[x[:, 1]]))[:, None]; p = cu[x[:, 0]] * (1 - u) + cu[x[:, 1]] * u; p = np.stack([p[:, 0], (p - b) @ e], 1); p = p[(p[:, 1] < an + .05 - .03 * do) & (p[:, 1] > -.05)]
                    if len(p) < 6: O[i * n:(i + 1) * n] = O[(i - 1) * n:i * n]; continue
                    g = np.arange(12) * np.pi / 6; p = (p[:, None] + .013 * np.stack([np.cos(g), np.sin(g)], 1)[None]).reshape(-1, 2); H = ConvexHull(p); ce = (p.min(0) + p.max(0)) / 2; w = np.arange(n) * 2 * np.pi / n; D = np.stack([np.sin(w), np.cos(w)], 1); den = D @ H.equations[:, :2].T; nu = -(H.equations[:, :2] @ ce + H.equations[:, 2]); r_ = np.where(den > 1e-6, nu / np.maximum(den, 1e-6), 9).min(1); r_ = np.convolve(np.concatenate([r_[-2:], r_, r_[:2]]), [.1, .2, .4, .2, .1], 'valid'); z = ce + D * r_[:, None]; cae = (1 - do) * np.where(D[:, 1] > 0, .075 * sua(d, .12, .27) * np.exp(-(z[:, 0] - (hu(q, 'L Calf') + hu(q, 'R Calf'))[0] * .3) ** 2 / .055 ** 2), 0); de_ = np.abs(z[:, None, 0] - p[None, :, 0]) < .014; piso = np.where(de_, p[None, :, 1], -9).max(1); z[:, 1] = np.where(cae > 0, np.minimum(z[:, 1], np.maximum(z[:, 1] - cae, piso + .004)), z[:, 1]); T = b + z[:, :1] * np.array([1., 0, 0]) + z[:, 1:] * e; j = k * sua(d, 0, .06); O[i * n:(i + 1) * n] = L[i * n:(i + 1) * n] * (1 - j) + T * j
            G.append((O - L)[LF])
        sal.append((len(Q), np.array(G), None)); print(f'    {mar}: muslo a {al:.0f} grados, corre hasta {np.abs(G).max():.2f}')
    return sal


class Cuerpo:
    def __init__(s, m, nom, W): s.x = 'f'; s.h = r.H['f']; s.nom = s.h['huesos']; s.R = np.array(s.h['reposo']).reshape(-1, 3, 4); i = [nom.index(n) for n in s.nom]; s.orden = i; s.v = m['v']; s.W = W[:, i]


def r_pose(q, Ri, V, W): M = np.concatenate([q, np.tile([[[0, 0, 0, 1]]], (len(q), 1, 1))], 1) @ Ri; B = np.einsum('vj,jab->vab', W, M[:, :3]); return np.einsum('vab,vb->va', B, np.concatenate([V, np.ones((len(V), 1))], 1))


def denso(J, W, n): o = np.zeros((len(J), n)); [np.add.at(o, (np.arange(len(J)), J[:, k]), W[:, k]) for k in range(4)]; return o


def main(molde, tela=None):
    z = np.load(molde); rep, V, F = z['reposo'], z['v'].copy(), z['f']; ms, nom = c.leer(); sal = []; sims = None; b = (R / 'f_akai.glb').read_bytes(); k = struct.unpack('<I', b[12:16])[0]; g = json.loads(b[20:20 + k]); B = bytearray(b[28 + k:])
    def mete(a, tipo, comp, **x):
        while len(B) % 4: B.append(0)
        g['bufferViews'].append({'buffer': 0, 'byteOffset': len(B), 'byteLength': a.nbytes}); B.extend(a.tobytes()); g['accessors'].append({'bufferView': len(g['bufferViews']) - 1, 'componentType': comp, 'count': len(a), 'type': tipo, **x}); return len(g['accessors']) - 1
    m0 = ms[0]; W0 = denso(m0['J'], m0['W'], len(nom)); per = c.perfil(m0['v'], m0['f'][~((np.isin(m0['z'], (2, 3)) & (m0['v'][:, 1] > .5)) | (m0['br'] > .3))[m0['f']].any(1)])
    an = np.arctan2(V[:, 0], V[:, 2]); l_, D_, T_, _ = manga(rep); tor = ~((np.abs(rep[:, 0]) > .165) & (T_ > .28) & (D_ < .10)); falta = vuelo(per, np.minimum(V[:, 1], Y0), an) + .009 + .012 * sua(-V[:, 1], -.93, -.86) - np.hypot(V[:, 0], V[:, 2]); mx = np.where(tor, np.maximum(falta, 0) * sua(-V[:, 1], -1.03, -.98), 0); V[:, 0] += np.sin(an) * mx; V[:, 2] += np.cos(an) * mx; V = suaviza(V, F, 1); print('sueter sobre la pollera: corrido hasta', mx.max().round(4))
    uf = np.unique(m0['f']); arb = cKDTree(m0['v'][uf]); nb = r.normales(m0['v'], m0['f'])[uf]
    def afuera(p, h=.008):      # ningun punto del sueter a menos de 8 mm de la piel, tambien despues de simplificar
        for _ in range(3): d, i = arb.query(p, 4); n = nb[i].mean(1); n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9; a = ((p[:, None] - m0['v'][uf][i]) * nb[i]).sum(2).mean(1); h = np.where((p[:, 1] < 1.185) & (np.abs(p[:, 0]) < .13), .0165, np.where(np.abs(np.abs(p[:, 0]) - top_akari.BRETEL) < .020, .0135, .008)); q = (a < h) & (d[:, 0] < .05) & (np.abs(p[:, 0]) < .20) & (p[:, 1] > 1.05); p = p.copy(); p[q] += (n * (h - a)[:, None])[q]      # donde esta el top, por afuera del top
        return top_akari.encima(p, .011)
    top_akari.arma(m0, False)
    # el sueter apoya: el cuello abraza la piel en todo el contorno, y la tela descansa sobre los hombros y la parte de arriba del brazo (adelante sigue suelto y hace puente sobre el pliegue de la axila)
    ar_ = np.sort(np.concatenate([F[:, [0, 1]], F[:, [1, 2]], F[:, [2, 0]]]), 1); ar_, ca_ = np.unique(ar_, axis=0, return_counts=True); bo = np.unique(ar_[ca_ == 1]); bo = bo[(V[bo, 1] > 1.15) & (np.abs(V[bo, 0]) < .25)]; lejos = cKDTree(V[bo]).query(V)[0]
    for paso_ in range(3):
        _, i = arb.query(V, 6); n_ = nb[i].mean(1); n_ /= np.linalg.norm(n_, axis=1, keepdims=True) + 1e-9; q_ = m0['v'][uf][i].mean(1); k_ = np.maximum(sua(-lejos, -.055, -.012) * np.where(V[:, 2] > 0, sua(n_[:, 1], .0, .30), 1), .92 * sua(n_[:, 1], .12, .55) * sua(V[:, 1], 1.09, 1.17) * sua(np.abs(V[:, 0]), .085, .125)); meta = V - n_ * (((V - q_) * n_).sum(1) - np.where(V[:, 1] < 1.19, .0165, .0085))[:, None]; nue = V * (1 - k_[:, None]) + meta * k_[:, None]; V = nue + (suaviza(nue, F, 2) - nue) * (.6 * sua(lejos, .004, .03) * (V[:, 1] > 1.05))[:, None]
    d_, i = arb.query(V[bo], 3); print('cuello a la piel: %.3f de media, %.3f lo mas lejos' % (d_[:, 0].mean(), d_[:, 0].max()))
    telas(rep, V, F)
    vv = m0['v']; camp = np.where((m0['z'] == 5) & (m0['u'] < .5).all(1) & (vv[:, 1] > .80) & (vv[:, 1] < 1.32))[0]; hu = lambda n: np.eye(len(nom))[nom.index('Bip01 ' + n)]
    def pesa(p, idx, n=8, alto=None): q = vv[idx]; e = p.copy(); e[:, 1] = np.interp(p[:, 1], alto, [q[:, 1].min(), q[:, 1].max()]) if alto else p[:, 1]; d, i = cKDTree(q).query(e, n); w = 1 / (d + .006); w /= w.sum(1, keepdims=True); return (W0[idx][i] * w[..., None]).sum(1)
    fv, ff = funda(per); dn = (np.clip((.93 - fv[:, 1]) / (.93 - Y1), 0, 1) * .72)[:, None]; lr = np.clip(.5 + fv[:, 0] / .20, 0, 1)[:, None]; fw = hu('Pelvis') * (1 - dn) + dn * (lr * hu('L Thigh') + (1 - lr) * hu('R Thigh'))      # cuelga de la cadera y acompaña a cada muslo
    for li, m in enumerate(ms):
        pv, pu, pf = pollera(per, 9 if li == 0 else 4); pn = r.normales(pv, pf); pu = np.stack([pu[:, 0], VP[0] + pu[:, 1] * (VP[1] - VP[0])], 1); ei, ew = en_funda(pv); pw = (fw[ei] * ew[..., None]).sum(1); alto = pv[:, 1] > .943; pf = pf[~alto[pf].any(1)]
        sv, sf = fq.simplify(V.astype(np.float32), F.astype(np.int32), target_reduction=1 - (6400 if li == 0 else 1700) / len(F), agg=4); sv = afuera(sv.astype(float)); d, i = cKDTree(V).query(sv, 3); w = 1 / (d + 1e-5); w /= w.sum(1, keepdims=True); sr = (rep[i] * w[..., None]).sum(1); sn = (r.normales(suaviza(V, F, 2), F)[i] * w[..., None]).sum(1); sn /= np.linalg.norm(sn, axis=1, keepdims=True); sw = pesa(sv.astype(float), camp); q = sua(-sv[:, 1], -1.03, -.963)[:, None] * tor[i[:, 0]][:, None]; sw = suaviza(sw, sf, 6); ei, ew = en_funda(sv); sw = sw * (1 - q) + q * (fw[ei] * ew[..., None]).sum(1); uv, _ = dibuja(sr, sf); cl = np.concatenate([sf.reshape(-1, 1), np.round(uv.reshape(-1, 2) * 1e5)], 1).astype(np.int64); _, a, inv = np.unique(cl, axis=0, return_index=True, return_inverse=True); vi = sf.reshape(-1)[a]
        tv, tu, tf, tx = top_akari.arma(m0, li == 0); tn = r.normales(tv, tf); tw = suaviza(pesa(tv, camp), tf, 2); tu = np.stack([.505 + tu[:, 0] * .49, VTOP[0] + tu[:, 1] * (VTOP[1] - VTOP[0])], 1)
        VV = np.concatenate([pv, sv[vi], tv]); NN = np.concatenate([pn, sn[vi], tn]); UU = np.concatenate([pu, uv.reshape(-1, 2)[a], tu]); WW = np.concatenate([pw, sw[vi], tw]); FF = np.concatenate([pf, inv.reshape(-1, 3) + len(pv), tf + len(pv) + len(vi)]); lib = np.full(len(VV), -1)
        if li == 0:
            C = Cuerpo(m, nom, W0); o = C.orden; pierna = ~((np.isin(m['z'], (2, 3)) & (m['v'][:, 1] > .5)) | (m['br'] > .3)); Fc = m['f'][pierna[m['f']].all(1)]; C.choque = (m['v'], W0[:, o], Fc); C.fuerza = (1, 1, 1, 1, 1); P = [dict(n='cuerpo', v=m['v'], W=W0[:, o], f=Fc[(m['v'][Fc][..., 1] < 1.0).all(1)][..., None]), dict(n='funda', v=fv, W=fw[:, o], f=ff[..., None])]
            if tela: r.os.environ['REUSAR'] = str(Path(tela).parent); sims = (0, r.guardado(Path(tela).stem)[1])
            else: sims = r.simular(C, P[1], P, YC, 'f'); r.guarda(sims, Path(molde).with_name('tela_cruda.bin'))
            sim = asienta(C, fv, fw[:, o], ff, sims[1], m['v'], W0[:, o], P[0]['f'][..., 0]) + apoya(C, fv, fw[:, o], m['v'], W0[:, o], Fc); LF = np.where(fv[:, 1] < YC)[0]; st = tor[i[:, 0]]; Ri = np.linalg.inv(np.concatenate([C.R, np.tile([[[0, 0, 0, 1]]], (len(C.R), 1, 1))], 1)); LP = np.where(pv[:, 1] < YC)[0]; EI, EW = en_funda(pv[LP]); SI, SQ = en_funda(sv); bajo = (st & (sv[:, 1] < YC))[:, None]
            # el sueter: firme en el cuello, los hombros y los puños; suelto en lo demas
            ls, Ds, Ts, _ = manga(sr); da, ia = arb.query(sv); firme = np.where(st, np.maximum(sua(sv[:, 1], 1.17, 1.23), sua(sv[:, 1], 1.10, 1.17) * sua(-da, -.020, -.011)), np.maximum(sua(-Ts, -.42, -.12) * sua(-da, -.024, -.012), sua(Ts, 1.74, 1.88)))
            FD = []
            for kn, D, _ in sim[:5]: G = np.zeros((kn, len(fv), 3)); G[:, LF] = D; FD.append(G)
            cf_ = m['f'][(m['v'][m['f']][..., 1] < 1.30).all(1) & ~(np.isin(m['z'], (2, 3)) & (m['v'][:, 1] > .5))[m['f']].any(1)]
            gordo = m['v'] + r.normales(m['v'], m['f']) * (.011 * sua(m['v'][:, 1], 1.0, 1.08) * sua(-m['v'][:, 1], -1.19, -1.165) * (m['br'] < .35))[:, None]      # el cuerpo con el top puesto
            gordo = np.where((m['br'] < .35)[:, None], top_akari.encima(gordo, .005), gordo)
            vivo = sueter_vivo.simula(C, sv, sf, sw[:, o], firme, np.where(st, 0, np.where(ls > 0, 1, 2)), (gordo, W0[:, o], cf_), (fv, fw[:, o], ff, FD)); res = []; vola = sueter_vivo.simula(C, tv, tf, tw[:, o], tx, np.zeros(len(tv)), (m['v'], W0[:, o], cf_), (fv, fw[:, o], ff, FD), 'top'); TL = np.where(tx < .995)[0]; SL = np.where(firme < .995)[0]
            cb_ = np.unique(P[0]['f'][..., 0])
            for q_ in range(1, 5):      # mas vuelo a la pollera: se exagera lo que se mueve, no donde cae, y nada entra al muslo
                kn, D, _ = sim[q_]; med = D.mean(0); D = med + (D - med) * (1 + VUELO * sua(-fv[LF][:, 1], -.93, -.80)[:, None] * np.array([1, 0, 1])); Q = np.array(C.h['anims'][['idle', 'stroll', 'u_walk_f', 'u_jog', 'u_sprint'][q_]]['cuadros']); Q = Q.reshape(len(Q), -1, 3, 4)
                for k_ in range(kn):
                    b_ = r_pose(Q[k_], Ri, fv, fw[:, o])[LF]; cu = r_pose(Q[k_], Ri, m['v'], W0[:, o]); no = r.normales(cu, P[0]['f'][..., 0])[cb_]; cu = cu[cb_]; tr = cKDTree(cu); alza = fv[LF][:, 1] + Q[k_][C.nom.index('Bip01 Pelvis')][1, 3] - C.R[C.nom.index('Bip01 Pelvis')][1, 3] + .012      # vuela para los costados, pero el ruedo no se levanta
                    for _ in range(2): p_ = b_ + D[k_]; D[k_][:, 1] -= np.maximum(p_[:, 1] - alza, 0); p_ = b_ + D[k_]; dd, i_ = tr.query(p_, 3); n_ = no[i_].mean(1); n_ /= np.linalg.norm(n_, axis=1, keepdims=True) + 1e-9; h_ = ((p_[:, None] - cu[i_]) * no[i_]).sum(2).mean(1); z_ = (h_ < .012) & (dd[:, 0] < .09); D[k_][z_] += n_[z_] * (.012 - h_[z_])[:, None]
                sim[q_] = (kn, D, None)
            for q_, (mar, (kn, D, _)) in enumerate(zip(['idle', 'stroll', 'u_walk_f', 'u_jog', 'u_sprint'] + SENTADA, sim)):
                Q = np.array(C.h['anims'][mar]['cuadros']).reshape(len(C.h['anims'][mar]['cuadros']), -1, 3, 4); G = np.zeros((kn, len(fv), 3)); G[:, LF] = D; dp = np.zeros((kn, len(pv), 3)); dp[:, LP] = (G[:, EI] * EW[None, ..., None]).sum(2); ds = vivo[q_][1] if q_ < 5 else (G[:, SI] * SQ[None, ..., None]).sum(2) * bajo; ds = ds if q_ < 5 else ds + sueter_vivo.despega([r_pose(q, Ri, sv, sw[:, o]) + d for q, d in zip(Q, ds)], [r_pose(q, Ri, gordo, W0[:, o]) for q in Q], cf_, sf, firme); dt = vola[q_][1] if q_ < 5 else np.zeros((kn, len(tv), 3)); nn = []
                for k_ in range(kn): nn.append(np.concatenate([r.normales(r_pose(Q[k_], Ri, pv, pw[:, o]) + dp[k_], pf)[LP], r.normales(r_pose(Q[k_], Ri, sv, sw[:, o]) + ds[k_], sf)[SL], r.normales(r_pose(Q[k_], Ri, tv, tw[:, o]) + dt[k_], tf)[TL]]))
                res.append((kn, np.concatenate([dp[:, LP], ds[:, SL], dt[:, TL]], 1), np.array(nn)))
            COL = np.concatenate([pv[LP], sv[SL], tv[TL]]); parte = np.concatenate([np.zeros(len(LP)), np.where(st[SL], 1, 2), np.full(len(TL), 3)]); sims = (LP, res); r.guarda(sims, R / 'ropa/f_tejido.bin'); print('puntos sueltos', len(COL)); assert len(COL) < 4096
            de_p = np.full(len(pv), -1); de_p[LP] = np.arange(len(LP)); de_s = np.full(len(sv), -1); de_s[SL] = len(LP) + np.arange(len(SL)); de_t = np.full(len(tv), -1); de_t[TL] = len(LP) + len(SL) + np.arange(len(TL))
        elif sims: pass
        if li == 0: lib = np.concatenate([de_p, de_s[vi], de_t])
        else:
            mia = np.concatenate([np.zeros(len(pv)), np.where(tor[i[:, 0]][vi], 1, 2), np.where(tx < .995, 3, 4)])
            for g_ in (0, 1, 2, 3): x_, y_ = np.where(mia == g_)[0], np.where(parte == g_)[0]; d, ii = cKDTree(COL[y_]).query(VV[x_]); lib[x_] = np.where((d < .04) & ((g_ > 0) | (VV[x_, 1] < YC)), y_[ii], -1)
        dt_ = np.concatenate([np.ones(len(pv), bool), tor[i[:, 0]][vi], np.zeros(len(tv), bool)]); lm, _, tm, _ = manga(sr[vi]); mg = np.concatenate([np.zeros(len(pv)), np.clip(np.sin(np.clip((tm - .15) / 1.65, 0, 1) * np.pi), 0, 1), np.zeros(len(tv))]) * ~dt_; ld = np.concatenate([np.ones(len(pv)), lm, np.ones(len(tv))]); hem = np.where(np.arange(len(VV)) < len(pv), .75 * sua(-VV[:, 1], -.94, -.72), sua(-VV[:, 1], -1.16, -.90)) * dt_
        cuelga = np.stack([hem, mg * (ld > 0), mg * (ld < 0), np.ones(len(VV))], 1)
        j = np.argsort(-WW, 1)[:, :4]; ww = np.take_along_axis(WW, j, 1); ww /= ww.sum(1, keepdims=True); f4 = lambda a: a.astype('<f4'); vf = f4(VV); at = {'POSITION': mete(vf, 'VEC3', 5126, min=vf.min(0).tolist(), max=vf.max(0).tolist()), 'NORMAL': mete(f4(NN), 'VEC3', 5126), 'TEXCOORD_0': mete(f4(UU), 'VEC2', 5126), 'JOINTS_0': mete(j.astype('<u2'), 'VEC4', 5123), 'WEIGHTS_0': mete(f4(ww), 'VEC4', 5126), 'COLOR_0': mete(f4(cuelga), 'VEC4', 5126), 'TEXCOORD_1': mete(f4(np.stack([(lib + 1) / 4096, np.concatenate([np.zeros(len(VV) - len(tv)), .35 * sua(-tv[:, 1], -1.150, -1.115)])], 1)), 'VEC2', 5126)}
        # del cuerpo queda lo que se ve: cabeza, escote, hombros, manos y piernas (del lado del hombro al aire, tambien la axila: al trotar el escote baja). La espalda y lo que cubre el top no van
        pr = g['meshes'][li]['primitives'][0]; v = m['v']; nv_ = r.normales(v, m['f']); _, Dm, Tm, _ = manga(v); fuera = (np.isin(m['z'], (2, 3)) & (v[:, 1] > .5)) | ((v[:, 2] < -.04) & (v[:, 1] > .91) & (v[:, 1] < 1.205) & (Tm < 1.74)) | ((v[:, 1] > .91) & (v[:, 1] < 1.105) & (np.abs(v[:, 0]) < .17) & (m['br'] < .5)) | ((m['br'] > .5) & (Tm < 1.74) & (np.abs(v[:, 0]) > np.where((v[:, 0] > 0) & ((nv_[:, 2] > .35) | (nv_[:, 1] > .35)), .225, .17))); T2 = m['f'][~fuera[m['f']].any(1)]; q = f4(v); D = q - 0; n0 = r.normales(v, m['f']); A = pr['attributes']
        A['POSITION'] = mete(q, 'VEC3', 5126, min=q.min(0).tolist(), max=q.max(0).tolist()); pr['indices'] = mete(T2.reshape(-1).astype('<u4'), 'SCALAR', 5125); sal.append((f'Ropa_LOD{li}', at, mete(FF.reshape(-1).astype('<u4'), 'SCALAR', 5125))); print('LOD', li, 'ropa', len(FF), 'puntos', len(VV), 'cuerpo', len(T2), 'de', len(m['f']))
    mn = next(q for q in g['nodes'] if 'mesh' in q); padre = next((q for q in g['nodes'] if any('mesh' in g['nodes'][h] for h in q.get('children', []))), None)
    for n, at, ix in sal: g['meshes'].append({'name': n, 'primitives': [{'attributes': at, 'indices': ix}]}); g['nodes'].append({'name': n, 'mesh': len(g['meshes']) - 1, 'skin': mn['skin']}); (padre['children'] if padre else g['scenes'][0]['nodes']).append(len(g['nodes']) - 1)
    while len(B) % 4: B.append(0)
    g['buffers'][0]['byteLength'] = len(B); j = json.dumps(g).encode(); j += b' ' * (-len(j) % 4); (R / 'ropa/f_tejido.glb').write_bytes(struct.pack('<III', 0x46546C67, 2, 28 + len(j) + len(B)) + struct.pack('<II', len(j), 0x4E4F534A) + j + struct.pack('<II', len(B), 0x004E4942) + bytes(B))


if __name__ == '__main__': main(*sys.argv[5:7])
