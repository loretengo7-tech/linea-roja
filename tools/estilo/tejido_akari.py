#!/usr/bin/env python3
"""El conjunto f_tejido de Akari: sueter grande acanalado (molde de sueter_akari.py) con dibujo propio y pollera tableada movida por nedo-blender.

    python3 tools/estilo/tejido_akari.py huesos.json CARPETA_DE_MAKEHUMAN CARPETA_DE_PAQUETES CARPETA_DE_NEDO molde.npz [tela.bin ya calculada]

huesos.json sale de huesos_ropa.tscn con f_silueta como cuerpo. Sale assets/anime/ropa/f_tejido.{glb,png,bin} y _n.png. Lo que queda debajo del sueter se saca: no hay
nada que pueda atravesarlo.
"""
import json, struct, sys
from pathlib import Path
import numpy as np
import fast_simplification as fq
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy.interpolate import griddata
from scipy.spatial import cKDTree
import ropa as r, cuerpo_akari as c
R = c.R; sua = c.sua; HO, CO, MA = np.array([.0831, 1.2533, -.0426]), np.array([.2617, 1.0905, -.0448]), np.array([.4239, .9467, .0467]); N = 1536; YC = .995; AL = 1.05
VT, VS, VP = (0, .37), (.38, .63), (.64, 1.)      # renglones del dibujo: torso, mangas y pollera


def manga(p):
    """Lado, distancia y avance por el brazo (0 a 2) de cada punto del molde sin caer."""
    l = np.where(p[:, 0] >= 0, 1., -1.); q = p * np.stack([l, l * 0 + 1, l * 0 + 1], 1); D, T, A = np.full(len(p), 9.), np.zeros(len(p)), np.zeros(len(p))
    for k, (a, b) in enumerate(((HO, CO), (CO, MA))):
        d = b - a; t = np.clip((q - a) @ d / (d @ d), 0, 1.35 if k else 1); e = q - a - t[:, None] * d; x = np.linalg.norm(e, axis=1); u = d / np.linalg.norm(d); ab = np.array([0, -1., 0]); ab = ab - u * (ab @ u); ab /= np.linalg.norm(ab); la = np.cross(u, ab); m = x < D; D[m], T[m] = x[m], (t + k)[m]; A[m] = np.arctan2(e @ la, -(e @ ab))[m]      # la costura queda por abajo
    return l, D, T, A


def dibuja(p, tri):
    """Lugar de cada esquina en el dibujo."""
    l, D, T, A = manga(p); es = (np.abs(p[:, 0]) > .165) & (T > .28) & (D < .10); q = p[tri]; ch = es[tri].sum(1) >= 2; th = np.arctan2(p[:, 0], p[:, 2] - np.interp(p[:, 1], [.85, 1.1, 1.25], [-.004, .006, -.030])); u = np.where(ch[:, None], .5 + A[tri] / (2 * np.pi), .5 + th[tri] / (2 * np.pi)); v = np.where(ch[:, None], (T[tri] - .15) / 1.95, (1.33 - p[tri][..., 1]) / .47)
    u = np.where((np.ptp(u, axis=1) > .5)[:, None] & (u < .5), u + 1, u); X = np.where(ch[:, None], (.02 + u.clip(0, 1.12) * .42) + np.where(l[tri[:, :1]] < 0, .5, 0), u); Y = np.where(ch[:, None], VS[0] + v.clip(0, 1) * (VS[1] - VS[0]), VT[0] + v.clip(0, 1) * (VT[1] - VT[0])); return np.stack([X, Y], 2), ch


def suaviza(v, f, n):
    for _ in range(n):
        s, m = np.zeros_like(v), np.zeros(len(v))
        for a in range(3): np.add.at(s, f[:, a], v[f[:, (a + 1) % 3]] + v[f[:, (a + 2) % 3]]); np.add.at(m, f[:, a], 2)
        v = v * .5 + .5 * s / m[:, None]
    return v


def gato(d, cx, cy, k):
    """Dibujo propio a lapiz: un gato dormido sobre la luna con la hebilla en X, y 赤い夜."""
    t = 7; L = lambda P: d.line([(cx + x * k, cy + y * k) for x, y in P], fill=255, width=t, joint='curve'); ar = lambda x, y, a, b, g0, g1, n=26: [(x + a * np.cos(np.radians(g)), y + b * np.sin(np.radians(g))) for g in np.linspace(g0, g1, n)]
    L(ar(0, .18, .82, .82, -28, 208, 50)); L(ar(.02, -.06, .80, .72, 14, 166, 40))      # luna
    L(ar(-.30, .02, .33, .27, 20, 235)); L([(-.49, -.20), (-.55, -.47), (-.37, -.29)]); L(ar(-.29, .03, .33, .33, 250, 290)); L([(-.18, -.28), (-.04, -.47), (.00, -.13)]); L(ar(-.30, .02, .33, .27, -38, 20))      # cabeza y orejas
    L(ar(-.42, .03, .075, .05, 10, 170)); L(ar(-.17, .03, .075, .05, 10, 170)); L([(-.32, .10), (-.295, .125), (-.27, .10)]); L(ar(-.335, .13, .04, .035, 0, 160)); L(ar(-.255, .13, .04, .035, 20, 180))      # ojos cerrados y boca
    for y in (.10, .15): L([(-.56, y), (-.70, y - .03)]); L([(-.03, y), (.09, y - .03)])
    L(ar(.22, .16, .43, .37, -118, 40, 40)); L(ar(.40, .30, .33, .20, 20, 150)); L(ar(.44, .24, .14, .10, 150, 330)); L([(-.12, .36), (.10, .40), (.13, .33)]); L([(.06, -.10), (.13, -.02)]); L([(.18, -.15), (.24, -.05)]); L([(.31, -.13), (.35, -.04)])      # lomo, cola y rayas
    for x, y, q in ((-.92, -.45, .10), (.80, -.52, .13), (.96, -.10, .07), (-1.0, .10, .06), (.42, -.66, .06)): L([(x, y - q), (x + q * .2, y - q * .2), (x + q * .8, y), (x + q * .2, y + q * .2), (x, y + q), (x - q * .2, y + q * .2), (x - q * .8, y), (x - q * .2, y - q * .2), (x, y - q)])      # estrellas
    fu = ImageFont.truetype('/usr/share/fonts/opentype/ipafont-gothic/ipag.ttf', int(k * .30)); [d.text((cx + (i - 1) * k * .36, cy + k * 1.24), ch, font=fu, fill=255, anchor='mm', stroke_width=2) for i, ch in enumerate('赤い夜')]


def telas(reposo, v, f):
    """Color y relieve: acanalado, pliegues de la caida (la luz que les falta en el fondo), dibujo y puños."""
    col = np.zeros((N, N, 3)); alt = np.zeros((N, N)); uv, ch = dibuja(reposo, f); hondo = (v - suaviza(v, f, 14)); nn = r.normales(v, f); hondo = (hondo * nn).sum(1); yy, xx = np.mgrid[0:N, 0:N]; yy, xx = (yy + .5) / N, (xx + .5) / N; cav = np.zeros((N, N))
    for m, (a, b), x0, x1 in ((~ch, VT, 0, 1), (ch & (uv[:, 0, 0] < .5), VS, 0, .5), (ch & (uv[:, 0, 0] >= .5), VS, .5, 1)):
        P = uv[m].reshape(-1, 2); q = hondo[f[m]].reshape(-1); P = np.concatenate([P, P - [1, 0], P + [1, 0]]) if x1 - x0 == 1 else P; q = np.tile(q, len(P) // len(q)); P, i = np.unique(np.round(P, 5), axis=0, return_index=True); q = q[i]; z = (slice(int(a * N), int(b * N)), slice(int(x0 * N), int(x1 * N))); w = griddata(P, q, (xx[z][::3, ::3], yy[z][::3, ::3]), method='linear'); w = np.where(np.isfinite(w), w, 0); cav[z] = np.asarray(Image.fromarray(w.astype(np.float32)).resize((z[1].stop - z[1].start, z[0].stop - z[0].start), Image.BICUBIC))
    cav = np.asarray(Image.fromarray(cav.astype(np.float32)).filter(ImageFilter.GaussianBlur(2))) if False else cav; to = yy < VT[1] + .005; ma = (yy >= VT[1] + .005) & (yy < VS[1] + .005); paso = 1 / 92; ca = np.where(to, xx / paso, (xx % .5) / (paso * 1.05)); s = .5 + .5 * np.cos(ca * 2 * np.pi); punto = .5 + .5 * np.cos(yy * N / 5 * 2 * np.pi + (np.round(ca) % 2) * np.pi)
    vt, vs = (yy - VT[0]) / (VT[1] - VT[0]) * .47, (yy - VS[0]) / (VS[1] - VS[0]); dobla = np.where(to, vt > .425, vs > .86); s = np.where(dobla, .5 + .5 * np.cos(ca * 1.5 * 2 * np.pi), s); base = np.array([.905, .875, .850]); c_ = base * (.80 + .20 * s ** .7)[..., None] * (.96 + .04 * punto)[..., None]; c_ *= np.where(dobla & (np.abs(np.where(to, vt - .4285, (vs - .868) * .32)) < .0016), .62, 1)[..., None]
    tin = Image.new('L', (N, N), 0); d = ImageDraw.Draw(tin); gato(d, N * .5, N * .37 * .50, 140)
    for lado in (0, .5):
        for x, y, q in ((.23, .30, 17), (.29, .47, 11), (.19, .60, 14)): X, Y = (lado + x) * N, (VS[0] + (VS[1] - VS[0]) * y) * N; [d.line([(X - q, Y - q * g), (X + q, Y + q * g)], fill=255, width=6) for g in (-1, 1)]
    w = np.asarray(tin.filter(ImageFilter.GaussianBlur(.8))).astype(float)[..., None] / 255 * (.55 + .45 * s ** .5)[..., None]; c_ = c_ * (1 - w) + np.array([.085, .070, .085]) * w; som = np.clip(cav / .006, -1, 1); c_ *= (1 + np.where(som < 0, .42, .10) * som)[..., None] * np.where((som < 0)[..., None], 1 + np.array([.05, -.01, .03]) * -som[..., None], 1); k = to | ma; col[k] = c_[k]; alt = np.where(k, s * 2.2 + np.clip(cav / .001, -8, 8) * 1.3, 0)
    im = Image.fromarray((col.clip(0, 1) * 255).astype(np.uint8)); a, b = int(VP[0] * N), int(VP[1] * N); c.telas(); po = Image.open(R / 'ropa/f_silueta.png').convert('RGB'); im.paste(po.resize((N, b - a), Image.LANCZOS), (0, a)); im.convert('RGBA').save(R / 'ropa/f_tejido.png', optimize=True)
    gy, gx = np.gradient(alt); n = np.stack([-gx, gy, np.ones_like(gx) * 1.5], 2); n /= np.linalg.norm(n, axis=2, keepdims=True); ni = Image.fromarray(((n * .5 + .5) * 255).astype(np.uint8)); ni.paste(Image.open(R / 'ropa/f_silueta_n.png').convert('RGB').resize((N, b - a), Image.LANCZOS), (0, a)); ni.resize((1024, 1024), Image.LANCZOS).save(R / 'ropa/f_tejido_n.png', optimize=True)


def funda(per, n=60, m=17):
    """Tela lisa que envuelve la cadera, del talle al ruedo: es la que simula nedo. Las tablas y el borde del sueter copian su movimiento, asi nunca se cruzan entre si."""
    q = np.arange(n) * 2 * np.pi / n; y = np.linspace(AL, c.Y1, m); V = np.concatenate([np.stack([np.sin(q) * (r_ := c.vuelo(per, np.full(n, min(a, c.Y0)), q) + .008), np.full(n, a), np.cos(q) * r_], 1) for a in y]); F = [x for i in range(m - 1) for j in range(n) for a, b in [(i * n + j, i * n + (j + 1) % n)] for x in ((a, a + n, b), (b, a + n, b + n))]; return V, np.array(F)


def en_funda(p, n=60, m=17):
    """Los cuatro puntos de la funda que rodean a cada punto, y cuanto pesa cada uno."""
    j = (np.arctan2(p[:, 0], p[:, 2]) / (2 * np.pi) % 1) * n; i = np.clip((AL - p[:, 1]) / (AL - c.Y1) * (m - 1), 0, m - 1.001); i0, j0 = i.astype(int), j.astype(int) % n; a, b = i - i0, j - j.astype(int); j1 = (j0 + 1) % n; return np.stack([i0 * n + j0, i0 * n + j1, (i0 + 1) * n + j0, (i0 + 1) * n + j1], 1), np.stack([(1 - a) * (1 - b), (1 - a) * b, a * (1 - b), a * b], 1)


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


class Cuerpo:
    def __init__(s, m, nom, W): s.x = 'f'; s.h = r.H['f']; s.nom = s.h['huesos']; s.R = np.array(s.h['reposo']).reshape(-1, 3, 4); i = [nom.index(n) for n in s.nom]; s.orden = i; s.v = m['v']; s.W = W[:, i]


def r_pose(q, Ri, V, W): M = np.concatenate([q, np.tile([[[0, 0, 0, 1]]], (len(q), 1, 1))], 1) @ Ri; B = np.einsum('vj,jab->vab', W, M[:, :3]); return np.einsum('vab,vb->va', B, np.concatenate([V, np.ones((len(V), 1))], 1))


def denso(J, W, n): o = np.zeros((len(J), n)); [np.add.at(o, (np.arange(len(J)), J[:, k]), W[:, k]) for k in range(4)]; return o


def main(molde, tela=None):
    z = np.load(molde); rep, V, F = z['reposo'], z['v'].copy(), z['f']; ms, nom = c.leer(); sal = []; sims = None; b = (R / 'f_marina.glb').read_bytes(); k = struct.unpack('<I', b[12:16])[0]; g = json.loads(b[20:20 + k]); B = bytearray(b[28 + k:])
    def mete(a, tipo, comp, **x):
        while len(B) % 4: B.append(0)
        g['bufferViews'].append({'buffer': 0, 'byteOffset': len(B), 'byteLength': a.nbytes}); B.extend(a.tobytes()); g['accessors'].append({'bufferView': len(g['bufferViews']) - 1, 'componentType': comp, 'count': len(a), 'type': tipo, **x}); return len(g['accessors']) - 1
    def ver(i): a = g['accessors'][i]; v = g['bufferViews'][a['bufferView']]; return np.frombuffer(b, '<f4', a['count'] * 2, 28 + kk_ + v.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, 2)
    kk_ = k; m0 = ms[0]; W0 = denso(m0['J'], m0['W'], len(nom)); per = c.perfil(m0['v'], m0['f'][~((np.isin(m0['z'], (2, 3)) & (m0['v'][:, 1] > .5)) | (m0['br'] > .3))[m0['f']].any(1)])
    an = np.arctan2(V[:, 0], V[:, 2]); l_, D_, T_, _ = manga(rep); tor = ~((np.abs(rep[:, 0]) > .165) & (T_ > .28) & (D_ < .10)); falta = c.vuelo(per, np.minimum(V[:, 1], c.Y0), an) + .009 + .012 * sua(-V[:, 1], -.95, -.88) - np.hypot(V[:, 0], V[:, 2]); mx = np.where(tor, np.maximum(falta, 0) * sua(-V[:, 1], -1.05, -1.0), 0); V[:, 0] += np.sin(an) * mx; V[:, 2] += np.cos(an) * mx; V = suaviza(V, F, 1); print('sueter sobre la pollera: corrido hasta', mx.max().round(4))
    telas(rep, V, F)
    vieja = np.where((m0['z'] == 3) & (m0['v'][:, 1] > .5))[0]; camp = np.where(m0['z'] == 2)[0]; vv = m0['v']
    def pesa(p, idx, n=8, alto=None): q = vv[idx]; e = p.copy(); e[:, 1] = np.interp(p[:, 1], alto, [q[:, 1].min(), q[:, 1].max()]) if alto else p[:, 1]; d, i = cKDTree(q).query(e, n); w = 1 / (d + .006); w /= w.sum(1, keepdims=True); return (W0[idx][i] * w[..., None]).sum(1)
    fv, ff = funda(per); fw = pesa(fv, vieja, 6, [c.Y1, c.Y0]); d_, i_ = cKDTree(fv).query(fv, 13); fw = fw[i_].mean(1)
    for li, m in enumerate(ms):
        pv, pu, pf = c.pollera(per, 9 if li == 0 else 4); pn = c.normales(pv, pf, pu); pu = np.stack([pu[:, 0], VP[0] + pu[:, 1] * (VP[1] - VP[0])], 1); ei, ew = en_funda(pv); pw = (fw[ei] * ew[..., None]).sum(1); alto = pv[:, 1] > .965; pf = pf[~alto[pf].any(1)]
        sv, sf = fq.simplify(V.astype(np.float32), F.astype(np.int32), target_reduction=1 - (6400 if li == 0 else 1700) / len(F), agg=4); d, i = cKDTree(V).query(sv, 3); w = 1 / (d + 1e-5); w /= w.sum(1, keepdims=True); sr = (rep[i] * w[..., None]).sum(1); sn = (r.normales(suaviza(V, F, 2), F)[i] * w[..., None]).sum(1); sn /= np.linalg.norm(sn, axis=1, keepdims=True); sw = pesa(sv.astype(float), camp); q = sua(-sv[:, 1], -1.05, -.985)[:, None] * tor[i[:, 0]][:, None]; sw = suaviza(sw, sf, 6); ei, ew = en_funda(sv); sw = sw * (1 - q) + q * (fw[ei] * ew[..., None]).sum(1); uv, _ = dibuja(sr, sf); cl = np.concatenate([sf.reshape(-1, 1), np.round(uv.reshape(-1, 2) * 1e5)], 1).astype(np.int64); _, a, inv = np.unique(cl, axis=0, return_index=True, return_inverse=True); vi = sf.reshape(-1)[a]
        VV = np.concatenate([pv, sv[vi]]); NN = np.concatenate([pn, sn[vi]]); UU = np.concatenate([pu, uv.reshape(-1, 2)[a]]); WW = np.concatenate([pw, sw[vi]]); FF = np.concatenate([pf, inv.reshape(-1, 3) + len(pv)]); lib = np.full(len(VV), -1)
        if li == 0:
            C = Cuerpo(m, nom, W0); o = C.orden; pierna = ~((np.isin(m['z'], (2, 3)) & (m['v'][:, 1] > .5)) | (m['br'] > .3)); Fc = m['f'][pierna[m['f']].all(1)]; C.choque = (m['v'], W0[:, o], Fc); C.fuerza = (1, 1, 1, 1, 1); P = [dict(n='cuerpo', v=m['v'], W=W0[:, o], f=Fc[(m['v'][Fc][..., 1] < 1.0).all(1)][..., None]), dict(n='funda', v=fv, W=fw[:, o], f=ff[..., None])]
            if tela: r.os.environ['REUSAR'] = str(Path(tela).parent); sims = (0, r.guardado(Path(tela).stem)[1])
            else: sims = r.simular(C, P[1], P, YC, 'f'); r.guarda(sims, Path(molde).with_name('tela_cruda.bin'))
            sim = asienta(C, fv, fw[:, o], ff, sims[1], m['v'], W0[:, o], P[0]['f'][..., 0]); LF = np.where(fv[:, 1] < YC)[0]; de = np.concatenate([np.zeros(len(pv), bool), tor[i[:, 0]][vi]]); L = np.where((VV[:, 1] < YC) & np.concatenate([np.ones(len(pv), bool), de[len(pv):]]))[0]; EI, EW = en_funda(VV[L]); Ri = np.linalg.inv(np.concatenate([C.R, np.tile([[[0, 0, 0, 1]]], (len(C.R), 1, 1))], 1)); res = []; VC = np.concatenate([pv, sv]); FC = np.concatenate([pf, sf + len(pv)]); VI = np.concatenate([np.arange(len(pv)), vi + len(pv)])
            for mar, (kn, D, _) in zip(['idle', 'stroll', 'u_walk_f', 'u_jog', 'u_sprint'], sim):
                Q = np.array(C.h['anims'][mar]['cuadros']).reshape(len(C.h['anims'][mar]['cuadros']), -1, 3, 4); G = np.zeros((kn, len(fv), 3)); G[:, LF] = D; dd = (G[:, EI] * EW[None, ..., None]).sum(2); nn = []
                for q_, d_ in zip(Q, dd): full = r_pose(q_, Ri, VV, WW[:, o]); full[L] += d_; w_ = np.zeros((len(VC), 3)); w_[VI] = full; nn.append(r.normales(w_, FC)[VI][L])
                res.append((kn, dd, np.array(nn)))
            sims = (L, res); r.guarda(sims, R / 'ropa/f_tejido.bin'); print('puntos sueltos', len(L))
        elif sims: pass
        if li == 0: lib[L] = np.arange(len(L)); PV = VV
        else: d, ii = cKDTree(PV[L]).query(VV); k_ = (VV[:, 1] < YC) & (d < .03) & np.concatenate([np.ones(len(pv), bool), tor[i[:, 0]][vi]]); lib[k_] = ii[k_]
        j = np.argsort(-WW, 1)[:, :4]; ww = np.take_along_axis(WW, j, 1); ww /= ww.sum(1, keepdims=True); f4 = lambda a: a.astype('<f4'); vf = f4(VV); at = {'POSITION': mete(vf, 'VEC3', 5126, min=vf.min(0).tolist(), max=vf.max(0).tolist()), 'NORMAL': mete(f4(NN), 'VEC3', 5126), 'TEXCOORD_0': mete(f4(UU), 'VEC2', 5126), 'JOINTS_0': mete(j.astype('<u2'), 'VEC4', 5123), 'WEIGHTS_0': mete(f4(ww), 'VEC4', 5126), 'TEXCOORD_1': mete(f4(np.stack([(lib + 1) / 4096, np.zeros(len(VV))], 1)), 'VEC2', 5126)}
        # del cuerpo queda lo que se ve: cabeza, escote, hombros, manos y piernas
        pr = g['meshes'][li]['primitives'][0]; v = m['v']; _, Dm, Tm, _ = manga(v); fuera = (np.isin(m['z'], (2, 3)) & (v[:, 1] > .5)) | ((v[:, 1] > .93) & (v[:, 1] < 1.165) & (np.abs(v[:, 0]) < .17)) | ((m['br'] > .5) & (Tm < 1.74) & (np.abs(v[:, 0]) > .17)); uv0 = ver(pr['attributes']['TEXCOORD_0']); fuera |= (uv0[:, 0] > .5) & (uv0[:, 1] < .5); T2 = m['f'][~fuera[m['f']].any(1)]; q = f4(v); D = q - 0; n0 = r.normales(v, m['f']); A = pr['attributes']
        A['POSITION'] = mete(q, 'VEC3', 5126, min=q.min(0).tolist(), max=q.max(0).tolist()); pr['indices'] = mete(T2.reshape(-1).astype('<u4'), 'SCALAR', 5125); sal.append((f'Ropa_LOD{li}', at, mete(FF.reshape(-1).astype('<u4'), 'SCALAR', 5125))); print('LOD', li, 'ropa', len(FF), 'puntos', len(VV), 'cuerpo', len(T2), 'de', len(m['f']))
    mn = next(q for q in g['nodes'] if 'mesh' in q); padre = next((q for q in g['nodes'] if any('mesh' in g['nodes'][h] for h in q.get('children', []))), None)
    for n, at, ix in sal: g['meshes'].append({'name': n, 'primitives': [{'attributes': at, 'indices': ix}]}); g['nodes'].append({'name': n, 'mesh': len(g['meshes']) - 1, 'skin': mn['skin']}); (padre['children'] if padre else g['scenes'][0]['nodes']).append(len(g['nodes']) - 1)
    while len(B) % 4: B.append(0)
    g['buffers'][0]['byteLength'] = len(B); j = json.dumps(g).encode(); j += b' ' * (-len(j) % 4); (R / 'ropa/f_tejido.glb').write_bytes(struct.pack('<III', 0x46546C67, 2, 28 + len(j) + len(B)) + struct.pack('<II', len(j), 0x4E4F534A) + j + struct.pack('<II', len(B), 0x004E4942) + bytes(B))


if __name__ == '__main__': main(*sys.argv[5:7])
