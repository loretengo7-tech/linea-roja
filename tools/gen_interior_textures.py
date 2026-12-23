#!/usr/bin/env python3
"""Materiales de interiores: dos matrices de texturas (color+rugosidad y relieve) que comparten casas, locales y muebles.
Todo es procedural y se repite sin costuras. Uso: gen_interior_textures.py [hoja.png]"""
import sys, os, math
import numpy as np
from PIL import Image
from scipy import ndimage as ndi
O = os.environ.get('OUT') or os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'assets', 'textures')
N = 512
Y, X = np.mgrid[0:N, 0:N] / N
NAMES = ['paint', 'oak', 'walnut', 'herringbone', 'calacatta', 'marquina', 'stoneware', 'metro', 'terrazzo', 'concrete', 'brick', 'carpet',
         'tatami', 'slats', 'mosaic', 'damask', 'ledger', 'grain', 'weave', 'hide', 'siding', 'stucco', 'shingle', 'patterned']


def hexc(h): return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])


def noise(beta, seed, lo=1, hi=None, sx=1.0, sy=1.0):
    """Ruido fractal periodico; sx/sy estiran el grano."""
    r = np.random.default_rng(seed)
    fy, fx = np.meshgrid(np.fft.fftfreq(N) * N, np.fft.fftfreq(N) * N, indexing='ij')
    f = np.hypot(fx * sx, fy * sy)
    f[0, 0] = 1
    a = f ** (-beta)
    a[f < lo] = 0
    if hi: a[f > hi] = 0
    v = np.fft.ifft2(np.fft.fft2(r.standard_normal((N, N))) * a).real
    return (v - v.mean()) / v.std()


def ss(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def mix(a, b, t): return a * (1 - t[..., None]) + b * t[..., None]
def flat(c): return np.ones((N, N, 3)) * c
def warp(img, dx, dy): return np.stack([ndi.map_coordinates(img[..., k], [(Y * N + dy) % N, (X * N + dx) % N], order=1, mode='wrap') for k in range(img.shape[2])], -1) if img.ndim == 3 else ndi.map_coordinates(img, [(Y * N + dy) % N, (X * N + dx) % N], order=1, mode='wrap')


def wood_grain(seed, rings=5.0, along='x'):
    """Veta de madera: anillos deformados + fibra + poros. Devuelve (claro 0-1, poro 0-1)."""
    sx, sy = (6.0, .55) if along == 'x' else (.55, 6.0)
    c = Y if along == 'x' else X
    w = noise(1.7, seed, 1, 40, sx, sy) * .10 + noise(1.2, seed + 1, 2, 90, sx, sy) * .028
    ph = (c * rings + w * rings) * 2 * np.pi
    ring = .5 + .5 * np.sin(ph)
    ring = ring ** 1.6
    fibre = noise(.55, seed + 2, 8, None, 16 if along == 'x' else .4, .4 if along == 'x' else 16)
    pore = ss(1.25, 2.4, noise(.25, seed + 3, 20, None, 14 if along == 'x' else .5, .5 if along == 'x' else 14))
    return np.clip(.5 + .30 * (ring - .4) + .13 * fibre, 0, 1), pore


def planks(seed, rows, base, dark, tone, gap=.0022, bevel=True):
    """Tablas a lo largo de X con largo y tono variables."""
    r = np.random.default_rng(seed)
    col = np.zeros((N, N, 3)); h = np.zeros((N, N)); rough = np.zeros((N, N))
    gs = [wood_grain(seed * 10 + k * 7, 3.0 + 2.2 * k) for k in range(5)]
    for j in range(rows):
        y0, y1 = int(round(j * N / rows)), int(round((j + 1) * N / rows))
        cut = sorted([(r.random() * .5) % 1, .5 + r.random() * .45])
        x = np.arange(N) / N
        for k in range(2):
            a, b = cut[k], cut[(k + 1) % 2] + (1 if k == 1 else 0)
            sel = ((x - a) % 1) < (b - a)
            g, p = gs[r.integers(5)]
            ox, oy = r.integers(N), r.integers(N)
            gg = np.roll(g, (oy, ox), (0, 1))[y0:y1][:, sel]
            pp = np.roll(p, (oy, ox), (0, 1))[y0:y1][:, sel]
            t = 1 + (r.random() - .5) * tone
            hue = np.array([1 + (r.random() - .5) * .05, 1, 1 + (r.random() - .5) * .08])
            c = dark + (base - dark) * gg[..., None]
            c = c * t * hue * (1 - .28 * pp[..., None])
            block = np.zeros((y1 - y0, N), bool); block[:, sel] = True
            col[y0:y1][block] = c.reshape(-1, 3)
            h[y0:y1][block] = (gg * .10 - pp * .22).ravel()
            rough[y0:y1][block] = (.36 + .16 * (1 - gg) + .14 * pp).ravel()
            e = np.minimum(np.abs(x - a), np.abs((x - a) - 1)); e = np.minimum(e, np.abs(x - a + 1))
            jo = 1 - ss(gap * .4, gap * 1.6, e)
            col[y0:y1] *= (1 - .78 * jo)[None, :, None]; h[y0:y1] -= jo[None, :] * 1.0
    yy = (Y * rows) % 1
    e = np.minimum(yy, 1 - yy) / rows
    jo = 1 - ss(gap * .4, gap * 1.6, e)
    col *= (1 - .78 * jo)[..., None]
    h -= jo
    return col, h, np.clip(rough + jo * .3, 0, 1)


def tiles(nx, ny, joint, offset=0.0):
    """Celdas de una grilla: (id x, id y, distancia al borde en fraccion de textura)."""
    j = np.floor(Y * ny).astype(int) % ny
    xx = X * nx + (j % 2) * offset
    i = np.floor(xx).astype(int) % nx
    fx, fy = xx % 1, (Y * ny) % 1
    d = np.minimum(np.minimum(fx, 1 - fx) / nx, np.minimum(fy, 1 - fy) / ny)
    return i, j, d, ss(joint * .5, joint * 1.1, d), fx, fy


def vein(seed, scale=2.0, sharp=.035, w=.09):
    a = noise(1.9, seed, 1, 60)
    b = noise(1.6, seed + 1, 1, 60)
    c = noise(1.5, seed + 2, 2, 80)
    f = np.abs(np.sin((X * scale + Y * scale * 1.0) * 2 * np.pi * .5 * 2 / 2 + a * w * 22) + b * .22)
    return np.clip(1 - f / sharp / 6, 0, 1) ** 1.8, a, c


def build():
    L = []
    def add(col, h, rough, k=1.0): L.append((np.clip(col, 0, 1), h * k, np.clip(rough, .04, 1)))
    # 0 pintura con textura de rodillo
    n = noise(.9, 1, 18, 150)
    add(flat(.93) * (1 + .010 * noise(1.8, 2, 1, 8))[..., None], n * .06, .80 + .03 * n)
    # 1 roble, 2 nogal
    c, h, r = planks(3, 10, hexc('d3ab78'), hexc('9c7346'), .22); add(c, h, r, 1.0)
    c, h, r = planks(4, 10, hexc('8f6240'), hexc('4d2f1d'), .30); add(c, h, r - .03, 1.0)
    # 3 espiga
    k = 8                                       # ancho de tablilla = N/k/... patron periodico de espiga
    s = N // 16
    g1, p1 = wood_grain(50, 4, 'x'); g2, p2 = wood_grain(60, 4, 'y')
    col = np.zeros((N, N, 3)); h = np.zeros((N, N)); rr = np.zeros((N, N))
    iy, ix = np.mgrid[0:N, 0:N]
    cx, cy = ix // s, iy // s
    L4 = 4
    m = (cx - cy) % (2 * L4)
    hor = m < L4
    rid = np.where(hor, cy * 131 + (cx - m) * 17, cx * 137 + (cy - (2 * L4 - 1 - m)) * 19) % 997
    rg = np.random.default_rng(5); tone = rg.random(997); sh = rg.integers(0, N, (997, 2))
    gA = g1[(iy + sh[rid, 0]) % N, (ix + sh[rid, 1]) % N]; gB = g2[(iy + sh[rid, 0]) % N, (ix + sh[rid, 1]) % N]
    pA = p1[(iy + sh[rid, 0]) % N, (ix + sh[rid, 1]) % N]; pB = p2[(iy + sh[rid, 0]) % N, (ix + sh[rid, 1]) % N]
    g = np.where(hor, gA, gB); p = np.where(hor, pA, pB)
    c = hexc('8a5e38') + (hexc('c99a63') - hexc('8a5e38')) * g[..., None]
    c *= (.84 + .32 * tone[rid] + np.where(hor, .03, -.03))[..., None] * (1 - .25 * p)[..., None]
    up = np.roll(rid, 1, 0) != rid; lf = np.roll(rid, 1, 1) != rid
    ed = ndi.maximum_filter((up | lf).astype(float), 2, mode='wrap')
    c *= (1 - .7 * ed)[..., None]
    add(c, g * .1 - ed, .36 + .12 * (1 - g) + .1 * ed)
    # 4 calacatta, 5 marquina: placas de 1 m con junta fina
    i, j, d, t, _, _ = tiles(2, 2, .0022)
    v1, a, cc = vein(70, 2, .03); v2, _, _ = vein(80, 3, .012)
    off = [(0, 0), (190, 90), (70, 260), (330, 400)]
    idx = i * 2 + j
    pick = lambda im: np.choose(idx, [np.roll(im, o, (0, 1)) for o in off])
    v1, v2, a2 = pick(v1), pick(v2), pick(ndi.gaussian_filter(noise(1.6, 71, 1, 30), 2, mode='wrap'))
    soft = np.clip(.5 + .25 * a2, 0, 1)
    c = mix(flat(hexc('f1efea')), flat(hexc('d9d6d0')), soft * .55)
    halo = np.clip(ndi.gaussian_filter(v1, 7, mode='wrap') * 3.2 * soft + ndi.gaussian_filter(v1, 2, mode='wrap') * 1.1, 0, 1)
    c = mix(c, flat(hexc('a39c93')), halo * .75); c = mix(c, flat(hexc('7d766c')), np.clip(v1 * .55, 0, 1)); c = mix(c, flat(hexc('b59a6a')), np.clip(v2 * .38, 0, 1))
    c *= (.72 + .28 * t)[..., None]
    add(c, t * .5, .10 + .05 * soft + (1 - t) * .5)
    v3, _, _ = vein(90, 2, .016); v4, _, _ = vein(100, 4, .008)
    v3, v4 = pick(v3), pick(v4)
    c = flat(hexc('16161a')) * (1 + .3 * a2 * .3)[..., None]
    c = mix(c, flat(hexc('d8d2c6')), np.clip(v3 * .72, 0, 1)); c = mix(c, flat(hexc('a08f70')), np.clip(v4 * .5, 0, 1))
    c *= (.4 + .6 * t)[..., None]
    add(c, t * .5, .09 + (1 - t) * .5)
    # 6 porcelanato 60x60 (repeticion 1.8 m = 3 placas)
    i, j, d, t, _, _ = tiles(3, 3, .0032)
    rg = np.random.default_rng(8); tn = rg.random((3, 3))
    q = noise(1.3, 110, 2, 120); q2 = noise(.6, 111, 30)
    c = flat(hexc('b4b1ab')) * (1 + .035 * q + .02 * q2 + (tn[i, j] - .5) * .07)[..., None]
    c = mix(flat(hexc('7e7b76')), c, t)
    add(c, t * .9 + q2 * .02, .34 + .05 * q + (1 - t) * .45)
    # 7 azulejo metro 10x20 (repeticion 0.8 m)
    i, j, d, t, fx, fy = tiles(4, 8, .0060, .5)
    rg = np.random.default_rng(9); tn = rg.random((4, 8))
    c = flat(hexc('eceae5')) * (1 + (tn[i, j] - .5) * .045 + .006 * noise(1.5, 120, 1, 20))[..., None]
    c = mix(flat(hexc('a9a6a0')), c, t)
    bev = ss(.004, .016, d)
    add(c, bev * 1.6 + .02 * noise(1.6, 121, 2, 14), .10 + (1 - t) * .7)
    # 8 terrazo
    rg = np.random.default_rng(10)
    base = flat(hexc('dcd7cd')) * (1 + .02 * noise(.8, 130, 10))[..., None]
    pal = [hexc(x) for x in ['8f877c', '5b564f', 'c2a27d', 'b2836a', '7f8d8a', 'efeae0', '3e3b39', 'a9a094']]
    lab = np.zeros((N, N), int)
    for q in range(620):
        y0, x0 = rg.integers(0, N, 2); rad = rg.choice([3, 4, 5, 7, 10, 14], p=[.3, .25, .2, .13, .08, .04]); k = rg.integers(5, 8)
        ang = rg.random() * 6.28; w = 26
        yy, xx = np.mgrid[-w:w, -w:w]
        an = np.arctan2(yy, xx) + ang
        rr_ = rad * .8 / np.cos(((an * k / (2 * np.pi)) % 1 - .5) * 2 * np.pi / k) * (1 + .22 * np.cos(an * 2 + ang))
        m_ = np.hypot(yy, xx) < rr_
        ys, xs = (y0 + yy[m_]) % N, (x0 + xx[m_]) % N
        if (lab[ys, xs] > 0).mean() < .12: lab[ys, xs] = q + 1; base[ys, xs] = pal[rg.integers(len(pal))] * (.9 + .2 * rg.random())
    add(base, np.zeros((N, N)), np.full((N, N), .20))
    # 9 cemento alisado
    q = noise(1.5, 140, 1, 60); q2 = noise(1.0, 141, 8, 200); sp = ss(2.2, 3.4, noise(.5, 142, 20, 120))
    c = flat(hexc('9b9a97')) * (1 + .07 * q + .035 * q2 - .16 * sp)[..., None]
    add(c, .05 * q2 - .4 * sp, .46 + .08 * q + .05 * q2)
    # 10 ladrillo (repeticion 1.0 m x 0.96: 4 x 13)
    i, j, d, t, fx, fy = tiles(4, 14, .0050, .5)
    rg = np.random.default_rng(11); tn = rg.random((4, 14)); tn2 = rg.random((4, 14))
    er = noise(1.1, 150, 6, 160)
    t = ss(.0030, .0085, d + er * .0011)
    q = noise(1.2, 151, 4, 220)
    c = (hexc('9c4f38') + (hexc('6f3428') - hexc('9c4f38')) * tn[i, j][..., None]) * (1 + (tn2[i, j] - .5) * .35 + .10 * q)[..., None]
    c = mix(flat(hexc('b3aa9d')) * (1 + .05 * er)[..., None], c, t)
    add(c, t * 1.8 + q * .16, .86 - .08 * t)
    # 11 alfombra de lana (tenible)
    q = noise(.1, 160, 40); q2 = noise(1.4, 161, 2, 30)
    tuft = ndi.gaussian_filter(np.random.default_rng(12).standard_normal((N, N)), 1.4, mode='wrap'); tuft /= tuft.std()
    add(flat(.86) * (1 + .075 * tuft + .03 * q2)[..., None], tuft * .55, .96 + 0 * q)
    # 12 tatami: 2 esteras por repeticion (1.8 m)
    rushes = np.sin(Y * 2 * np.pi * 128) * .5 + .5; wv = np.sin(X * 2 * np.pi * 64 + (np.floor(Y * 128) % 2) * np.pi) * .5 + .5
    hx = X < .5
    mat = np.where(hx, rushes, np.roll(rushes, 0))
    q = noise(1.0, 170, 2, 200, .3, 3)
    c = mix(flat(hexc('a9a266')), flat(hexc('cdc48a')), np.clip(.5 * mat + .3 * wv + .12 * q, 0, 1))
    bx = np.minimum(np.abs(X - 0), np.minimum(np.abs(X - .5), np.abs(X - 1)))
    bo = 1 - ss(.013, .0145, bx)
    c = mix(c, flat(hexc('23301f')) * (1 + .2 * np.sin(Y * 2 * np.pi * 32) * np.sin(X * 2 * np.pi * 128))[..., None], bo)
    ln = 1 - ss(.001, .003, np.minimum(Y, 1 - Y)); c *= (1 - .6 * ln)[..., None]
    add(c, mat * .35 + bo * .3 - ln, .82 - bo * .1)
    # 13 listones de madera (panel acustico): 16 por 0.8 m
    g, p = wood_grain(180, 5, 'y')
    ph = (X * 16) % 1; sl = ss(.0, .06, ph) * (1 - ss(.62, .68, ph))
    rg = np.random.default_rng(13); tn = rg.random(16)[np.floor(X * 16).astype(int) % 16]
    c = (hexc('7a5233') + (hexc('b98a5a') - hexc('7a5233')) * g[..., None]) * (.88 + .24 * tn)[..., None] * (1 - .2 * p)[..., None]
    c = mix(flat(hexc('0f0d0c')), c, sl)
    add(c, sl * 5.0 + g * .05, .46 + .3 * (1 - sl))
    # 14 venecita (repeticion 0.4 m, 16x16)
    i, j, d, t, _, _ = tiles(16, 16, .0060)
    rg = np.random.default_rng(14); tn = rg.random((16, 16))
    c = flat(.92) * (.80 + .32 * tn[i, j])[..., None]; c = mix(flat(.70), c, t)
    add(c, ss(.002, .012, d) * 1.4, .12 + (1 - t) * .6)
    # 15 empapelado damasco (tenible, dos tonos)
    U = (X * 2) % 1 - .5; V = (Y * 2) % 1 - .5
    def motif(u, v):
        a = np.arctan2(v, u * 1.25); r_ = np.hypot(u * 1.25, v)
        pet = .17 + .085 * np.cos(6 * a) + .03 * np.cos(12 * a)
        o = ss(.012, 0, np.abs(r_ - pet) - .008) + ss(.012, 0, r_ - pet * .52) + ss(.01, 0, np.abs(r_ - (.31 + .03 * np.cos(8 * a))) - .006)
        return np.clip(o, 0, 1)
    mo = np.maximum(motif(U, V), motif((U + 1) % 1 - .5, (V + 1) % 1 - .5))
    q = noise(.4, 190, 20)
    add(flat(.80) * (1 + .16 * mo + .012 * q)[..., None], mo * .5, .74 - .26 * mo)
    # 16 piedra laja
    rg = np.random.default_rng(15)
    c = np.zeros((N, N, 3)); h = np.zeros((N, N)); y = 0; q = noise(1.4, 200, 3, 200); q2 = noise(1.0, 201, 10)
    rows = []
    while y < N:
        hh = int(rg.integers(14, 34)); hh = N - y if N - y - hh < 14 else hh; rows.append((y, hh)); y += hh
    for y, hh in rows:
        x = int(rg.integers(0, 80)); x_end = x + N
        while x < x_end:
            ww = int(rg.integers(50, 150)); ww = x_end - x if x_end - x - ww < 50 else ww
            xs = np.arange(x, x + ww) % N; hgt = rg.random() * 1.0; t_ = hexc(['8a8379', '6f6a64', 'a0968a', '7b7f80', '948a7a'][rg.integers(5)]) * (.8 + .4 * rg.random())
            b = np.minimum(np.minimum(np.arange(ww), ww - 1 - np.arange(ww))[None, :], np.minimum(np.arange(hh), hh - 1 - np.arange(hh))[:, None])
            e = ss(0, 4, b)
            c[y:y + hh][:, xs] = t_ * (.25 + .75 * e)[..., None]; h[y:y + hh][:, xs] = (hgt + .6) * e * 2
            x += ww
    add(c * (1 + .14 * q + .06 * q2)[..., None], h + q * .7 + q2 * .12, .84 + 0 * q)
    # 17 veta lisa para muebles (tenible)
    g, p = wood_grain(210, 7, 'x')
    add(flat(1.0) * (.66 + .42 * g - .20 * p)[..., None], g * .06 - p * .2, .42 + .12 * (1 - g) + .1 * p)
    # 18 tela (tenible)
    a_ = np.sin(X * 2 * np.pi * 64); b_ = np.sin(Y * 2 * np.pi * 64)
    chk = np.where((np.floor(X * 128) + np.floor(Y * 128)) % 2 == 0, np.abs(a_), np.abs(b_))
    q = noise(.3, 220, 30); q2 = noise(1.2, 221, 2, 60)
    add(flat(1.0) * (.76 + .18 * chk + .05 * q + .012 * q2)[..., None], chk * .5 + q * .08, .93 + 0 * q)
    # 19 cuero (tenible)
    pts = np.random.default_rng(16).random((2600, 2)) * N
    gy, gx = pts.astype(int).T; lab = np.zeros((N, N), int); lab[gy, gx] = np.arange(1, len(pts) + 1)
    t_ = np.tile(lab, (3, 3))[N - 24:2 * N + 24, N - 24:2 * N + 24]
    dd, ii = ndi.distance_transform_edt(t_ == 0, return_indices=True)
    cell = t_[ii[0], ii[1]]
    bd = ((np.roll(cell, 1, 0) != cell) | (np.roll(cell, 1, 1) != cell)).astype(float)
    bd = ndi.gaussian_filter(bd, 1.0)[24:-24, 24:-24]; bd = np.clip(bd * 2, 0, 1)
    q = noise(1.4, 230, 1, 20)
    add(flat(1.0) * (.92 - .16 * bd + .02 * q)[..., None], -bd * .7, .40 + .18 * bd + .03 * q)
    # 20 tablas de fachada (tenible), horizontales solapadas: 8 por 1.6 m
    g, p = wood_grain(240, 6, 'x')
    v = (Y * 8) % 1
    lap = ss(0, .05, v)
    add(flat(1.0) * ((.80 + .22 * g - .1 * p) * (.40 + .60 * lap))[..., None], v * 3.0 + g * .08, .66 + 0 * g)
    # 21 revoque
    q = noise(.9, 250, 10, 180); q2 = noise(1.6, 251, 1, 12)
    add(flat(.92) * (1 + .035 * q + .03 * q2)[..., None], q * .55, .90 + 0 * q)
    # 22 tejas (tenible)
    i, j, d, t, fx, fy = tiles(8, 8, .003, .5)
    rg = np.random.default_rng(17); tn = rg.random((8, 8))
    q = noise(1.0, 260, 8, 200)
    sh = ss(0, .12, fy)
    add(flat(1.0) * ((.70 + .36 * tn[i, j] + .07 * q) * (.40 + .60 * sh) * (.55 + .45 * ss(0, .03, np.minimum(fx, 1 - fx))))[..., None], fy * 3 + q * .2, .82 + 0 * q)
    # 23 calcareo con dibujo (repeticion 0.8 m, 4x4)
    i, j, d, t, fx, fy = tiles(4, 4, .0030)
    u, v = fx - .5, fy - .5
    a = np.arctan2(v, u); r_ = np.hypot(u, v)
    star = r_ < .20 + .10 * np.cos(4 * a); ring = np.abs(r_ - .40) < .035; cor = np.hypot(np.abs(u) - .5, np.abs(v) - .5) < .22; cor2 = np.hypot(np.abs(u) - .5, np.abs(v) - .5) < .12
    c = flat(hexc('e4ddcf')); s_ = lambda m: ndi.gaussian_filter(m.astype(float), .7, mode='wrap')
    c = mix(c, flat(hexc('3a4c57')), s_(ring)); c = mix(c, flat(hexc('3a4c57')), s_(cor)); c = mix(c, flat(hexc('b98f5f')), s_(cor2)); c = mix(c, flat(hexc('58707a')), s_(star)); c = mix(c, flat(hexc('e4ddcf')), s_(r_ < .07))
    c *= (1 + .03 * noise(1.2, 270, 3, 120))[..., None]; c = mix(flat(hexc('9b958a')), c, t)
    add(c, t * .7, .48 + (1 - t) * .4)
    return L


L = build()
assert len(L) == len(NAMES)
H = len(L)
alb = np.zeros((H // 4 * N, 4 * N, 4), np.uint8); nor = np.zeros_like(alb)
KN = dict(paint=1.1, oak=1.0, walnut=1.0, herringbone=1.0, slats=.9, brick=1.1, ledger=1.0, siding=.9, shingle=.8)
for k, (c, h, r) in enumerate(L):
    s = KN.get(NAMES[k], 1.0) * 1.1
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * s; gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * s
    n = np.dstack([-gx, gy, np.ones_like(h)]); n /= np.linalg.norm(n, axis=2, keepdims=True)
    y, x = k // 4 * N, k % 4 * N
    alb[y:y + N, x:x + N, :3] = (c * 255 + .5).astype(np.uint8); alb[y:y + N, x:x + N, 3] = (r * 255).astype(np.uint8)
    nor[y:y + N, x:x + N, :2] = ((n[..., :2] * .5 + .5) * 255 + .5).astype(np.uint8); nor[y:y + N, x:x + N, 2] = (r * 255).astype(np.uint8); nor[y:y + N, x:x + N, 3] = 255
Image.fromarray(alb[..., :3]).save(os.path.join(O, 'interior_c.png'), optimize=True)
Image.fromarray(nor[..., :3]).save(os.path.join(O, 'interior_n.png'), optimize=True)
if len(sys.argv) > 1: Image.fromarray(alb[..., :3]).resize((1024, 256 * (H // 4))).save(sys.argv[1])
print({n: i for i, n in enumerate(NAMES)}, [os.path.getsize(os.path.join(O, f'interior_{q}.png')) // 1024 for q in 'cn'])
