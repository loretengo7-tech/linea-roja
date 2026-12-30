#!/usr/bin/env python3
"""El conjunto f_elfa: las chicas estilo anime (Akari entre ellas) con el vestido "A_pose_elf_heart_outfit" (VerdantTakin7521, CC BY 4.0) sobre su esqueleto.

    python3 tools/estilo/ropa_akari.py huesos.json CARPETA_DE_MAKEHUMAN CARPETA_DE_PAQUETES CARPETA_DE_NEDO vestido.glb

Del modelo se usan el vestido, las mangas, las medias y los zapatos; cara, pelo, hombros y manos son los del juego. Viene en una sola pieza con su
maniqui: se le saca la piel, el escote y el corazon se cierran con tela, y la pollera baja hasta el borde de las medias.
"""
import sys
from pathlib import Path
import numpy as np, trimesh, xatlas
import fast_simplification as fq
from scipy.spatial import cKDTree
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
import ropa as r
from PIL import Image

PIEL = np.array([253, 222, 214.]); BLANCO = np.array([236, 238, 246.]); ORO = np.array([214, 172, 96.])
suave = lambda x, a, b: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))


def leer(p):
    s = trimesh.load(p, process=False); V, C, F = [], [], []; b = 0
    for n in s.graph.nodes_geometry:
        t, g = s.graph[n]; m = s.geometry[g].copy(); m.apply_transform(t); im = np.asarray(m.visual.material.baseColorTexture.convert('RGB')); h, w, _ = im.shape; u = m.visual.uv
        V.append(np.array(m.vertices)); F.append(np.array(m.faces) + b); b += len(m.vertices); C.append(im[np.clip(((1 - u[:, 1]) * h).astype(int), 0, h - 1), np.clip((u[:, 0] * w).astype(int), 0, w - 1)])
    return np.concatenate(V), np.concatenate(C).astype(float), np.concatenate(F)


# --- articulaciones del maniqui (izquierda = +x), en sus unidades
E = {'sh': (.165, .52), 'el': (.252, .27), 'wr': (.322, .045), 'hip': (.085, .0), 'kn': (.075, -.43), 'an': (.045, -.80)}; PISO = -.948


def es_brazo(v): return np.where(v[:, 1] < .36, np.abs(v[:, 0]) > np.interp(v[:, 1], [-.1, 0, .1, .2, .3, .36], [.25, .25, .21, .155, .13, .135]), False)


# altura del torso en cada cuerpo: cadera, cintura, hombros, cuello; centro de la espalda, ancho y reparto entre vertebras
TORSO = {'f': dict(y=[.69, .833, 1.03, 1.224, 1.285, 1.31], zy=[.833, .925, 1.038, 1.16, 1.224, 1.271, 1.31], z=[.005, .005, .002, -.011, -.040, -.045, -.038], x=[.70, .74, .76, .74], hb=[.87, .98, 1.08, 1.18, 1.29], r=.98, p=.68)}


class Lleva:
    """Lleva cualquier punto del maniqui al cuerpo de Akari, con sus pesos."""
    def __init__(s, c, V):
        s.c = c; J = {n: c.R[i, :, 3] for i, n in enumerate(c.nom)}; s.J = J; s.E = {}
        for k, (x, y) in E.items():
            z = V[(np.abs(V[:, 0] - x) < .03) & (np.abs(V[:, 1] - y) < .02), 2]; s.E[k] = np.array([x, y, (z.min() + z.max()) / 2])
        ys = np.arange(-.05, .62, .05); s.ys = ys; s.zc = np.array([(lambda z: (np.percentile(z, 2) + np.percentile(z, 98)) / 2)(V[(np.abs(V[:, 1] - y) < .01) & (np.abs(V[:, 0]) < .09), 2]) for y in ys])

    def __call__(s, v, falda):
        J, e = s.J, s.E; nom = s.c.nom; W = np.zeros((len(v), len(nom))); out = np.zeros_like(v); x, y = np.abs(v[:, 0]), v[:, 1]; lado = np.where(v[:, 0] >= 0, 1, -1); vv = v * np.array([1, 1, 1.]); vv[:, 0] = x
        jl = lambda n: J['Bip01 L ' + n]
        br = np.where(y < .36, es_brazo(v).astype(float), suave(x, .105, .175) * (y < .62)); pi = np.where(br > 0, 0, 1 - suave(y, -.06, .05))
        def tramo(a, b, A, B, rr):
            d = b - a; D = B - A; L = np.linalg.norm(d); d = d / L; M = np.linalg.norm(D); D = D / M; k = np.cross(d, D); K = np.array([[0, -k[2], k[1]], [k[2], 0, -k[0]], [-k[1], k[0], 0]]); Q = np.eye(3) + K + K @ K / (1 + d @ D); p = vv - a; al = p @ d; return A + np.outer(al * M / L, D) + rr * ((p - np.outer(al, d)) @ Q.T), al / L
        P = {}; P['ua'], t1 = tramo(e['sh'], e['el'], jl('UpperArm'), jl('Forearm'), TORSO[s.c.x]['r']); P['fa'], t2 = tramo(e['el'], e['wr'], jl('Forearm'), jl('Hand'), TORSO[s.c.x]['r']); P['th'], _ = tramo(e['hip'], e['kn'], jl('Thigh'), jl('Calf'), TORSO[s.c.x]['p']); P['ca'], _ = tramo(e['kn'], e['an'], jl('Calf'), jl('Foot'), TORSO[s.c.x]['p'])
        esc = np.array([.86, jl('Foot')[1] / (e['an'][1] - PISO), .86]); P['pie'] = jl('Foot') + (vv - e['an']) * esc
        B = TORSO[s.c.x]; ny = np.interp(y, [-.2, 0, .27, .52, .60, .64], B['y']); zt = np.interp(ny, B['zy'], B['z']); P['to'] = np.stack([x * np.interp(y, [0, .27, .52, .6], B['x']), ny, zt + (v[:, 2] - np.interp(y, s.ys, s.zc)) * B['x'][0]], 1)
        w = {}; f1 = suave(t1, .86, 1.14); w['ua'] = br * (1 - f1); w['fa'] = br * f1; k = suave(y, -.38, -.48); a = suave(y, -.77, -.83); w['th'] = pi * (1 - k); w['ca'] = pi * k * (1 - a); w['pie'] = pi * a; w['to'] = 1 - br - pi
        for q in P: out += w[q][:, None] * P[q]
        out[:, 0] *= lado
        for l, m in (('L', lado > 0), ('R', lado < 0)):
            q = lambda n: nom.index(f'Bip01 {l} {n}'); W[m, q('UpperArm')] += w['ua'][m]; h = suave(t2, .9, 1.08); W[m, q('Forearm')] += (w['fa'] * (1 - h))[m]; W[m, q('Hand')] += (w['fa'] * h)[m]; W[m, q('Thigh')] += w['th'][m]; W[m, q('Calf')] += w['ca'][m]; W[m, q('Foot')] += w['pie'][m]
        # la pollera es una sola tela: en el medio va con las dos piernas, y arriba con la cadera
        L, D = (nom.index('Bip01 ' + n) for n in ('L Thigh', 'R Thigh')); a = suave(v[:, 0], -.06, .06); t = W[:, L] + W[:, D] + W[:, nom.index('Bip01 L Calf')] + W[:, nom.index('Bip01 R Calf')]
        W[falda] *= np.array([0. if any(k in n for k in ('Thigh', 'Calf')) else 1. for n in nom]); W[falda, L] = (t * a)[falda]; W[falda, D] = (t * (1 - a))[falda]
        T = ['Bip01 Pelvis', 'Bip01 Spine', 'Bip01 Spine1', 'Bip01 Spine2', 'Bip01 Neck']; hb = np.array(B['hb'])
        for i, n in enumerate(T): W[:, nom.index(n)] += w['to'] * np.interp(ny, hb, np.eye(len(T))[i])
        return out, W / W.sum(1, keepdims=True)


def pintar(V, C):
    """Piel al tono de Akari, escote y corazon de tela, dorado mas vivo."""
    t = cKDTree(V); lum = C.mean(1); oro = (C[:, 1] - C[:, 2] > C[:, 0] * .085) & (C[:, 2] < C[:, 0] * .85) & (C[:, 0] > 50) & ~(es_brazo(V) & (V[:, 1] < .2)) & ~((V[:, 1] < .2) & (V[:, 1] > -.78)); piel = (C[:, 0] > C[:, 2] * 1.12) & ~oro; d, i = t.query(V, 16); suela = V[:, 1] < -.78; oro |= piel & suela; piel &= ~suela; piel = piel[i].mean(1) > .5; oro = oro[i[:, :6]].mean(1) > .3; piel &= ~oro
    o = C.copy(); z = piel & (np.abs(V[:, 0]) < .155) & (V[:, 1] > .28) & (V[:, 1] < .60) & (V[:, 2] > np.percentile(V[(np.abs(V[:, 1] - .4) < .02), 2], 40)) & ~es_brazo(V) & (np.abs(V[:, 0]) < np.interp(V[:, 1], [.36, .46, .52, .6], [.155, .125, .095, .07]))
    m = np.median(lum[piel]); o[piel] = PIEL * np.clip(.80 + .20 * lum[piel] / m, .7, 1.05)[:, None]; o[z] = BLANCO; tel = ~piel & ~oro; o[tel] = BLANCO * np.clip(lum[tel] / 205, .55, 1.06)[:, None]
    o[oro] = ORO * np.clip(lum[oro] / 125, .45, 1.35)[:, None]; return np.clip(o, 0, 255), piel & ~z


def elfa(c, ruta):
    V, C, F = leer(ruta); y = V[:, 1]; C2, piel = pintar(V, C)
    # la pollera baja hasta el borde de las medias: el original deja los muslos al aire
    pol = ((y > -.067) | ((y > -.09) & ~piel)) & ~es_brazo(V) & (y < .10); V = V.copy(); V[pol, 1] = np.maximum(.10 - (.10 - y[pol]) * 1.95, -.212); V[pol, 0] *= 1 + .08 * suave(-V[pol, 1], 0, .2); V[pol, 2] *= 1 + .08 * suave(-V[pol, 1], 0, .2)
    ok = (y < .605) & ~((V[:, 1] > .55) & (C[:, 2] > C[:, 0] * 1.18)); mano = es_brazo(V) & (V[:, 1] < -.11); F = F[ok[F].all(1) & ~mano[F].any(1)]; lad = V[F][..., 0] > 0; F = F[~((lad.any(1) & ~lad.all(1)) & ~pol[F].any(1) & (y[F].max(1) < -.07)) & ~(pol[F].any(1) & ~pol[F].all(1) & (y[F].mean(1) < -.03))]; 
    # por adentro del borde el original tiene un pliegue oscuro que se veia a traves de la pollera
    o0 = leer(ruta)[0]; ang = ((np.arctan2(o0[:, 2] + .01, o0[:, 0]) / np.pi + 1) * 24).astype(int) % 48; b_ = ang + 48 * np.clip(((y + .1) / .01).astype(int), 0, 30); rad = np.hypot(o0[:, 0], o0[:, 2] + .01); mx = np.zeros(48 * 31); np.maximum.at(mx, b_[pol], rad[pol]); den = pol & (y < .03) & (rad < mx[b_] * .80); F = F[~den[F].any(1)]
    C2[pol & piel] = BLANCO * .9; C2[pol & (y < .05)] = np.maximum(C2[pol & (y < .05)], BLANCO * .86); piel &= ~pol; mu = ~pol & (y < -.067) & (y > -.34) & ~es_brazo(V); cx = .10 * np.sign(V[:, 0]); k = .88 + .12 * suave(-V[:, 1], .19, .34); V[mu, 0] = (cx + (V[:, 0] - cx) * k)[mu]; V[mu, 2] = (-.01 + (V[:, 2] + .01) * k)[mu]
    if c.x == 'f': F = F[~(piel & ((y > .05) | es_brazo(V)))[F].any(1)]      # la piel de arriba es la del cuerpo del juego
    _, a, inv = np.unique(np.round(V / 1e-4).astype(int), axis=0, return_index=True, return_inverse=True); f = inv.reshape(-1)[F]; u, f = np.unique(f, return_inverse=True); v = V[a][u]; f = f.reshape(-1, 3); cp = connected_components(coo_matrix((np.ones(len(f) * 2), (f[:, :2].T.reshape(-1), f[:, 1:].T.reshape(-1))), (len(v),) * 2), directed=False)[1]; g = np.bincount(cp); f = f[g[cp[f[:, 0]]] > 3000]
    # las piernas y el vestido se achican por separado: si no, los puntos del borde se confunden
    pata = ~pol[a][u] & (v[:, 1] < -.067) & ~es_brazo(v); fpi = pata[f].all(1); pv, pf, es = [], [], []; n = 0
    for z, meta in ((~fpi, 11000), (fpi, 5000)):
        q_ = f[z]; w_, j = np.unique(q_, return_inverse=True); a1, b1 = fq.simplify(v[w_].astype(np.float32), j.reshape(-1, 3).astype(np.int32), target_reduction=1 - meta / len(q_), agg=5); pv.append(a1); pf.append(b1 + n); es.append(np.full(len(a1), z is fpi)); n += len(a1)
    pv, pf, es = map(np.concatenate, (pv, pf, es)); vm, idx, uv = xatlas.parametrize(pv, pf.astype(np.uint32)); p = pv[vm].astype(float); q = idx.astype(int); es = es[vm]; falda = ~es & (p[:, 1] < .10) & ~es_brazo(p); print('   vestido', len(pf), 'triangulos', flush=True)
    # dibujo nuevo: cada punto de la textura toma el color del original en ese lugar
    N = 1024; im = np.zeros((N, N, 3)); lleno = np.zeros((N, N), bool); pts, pix, tris = [], [], []
    for t in range(len(q)):
        a_ = uv[q[t]] * N; lo = np.maximum(np.floor(a_.min(0)).astype(int) - 1, 0); hi = np.minimum(np.ceil(a_.max(0)).astype(int) + 1, N - 1); gx, gy = np.meshgrid(np.arange(lo[0], hi[0] + 1), np.arange(lo[1], hi[1] + 1)); d = (a_[1, 1] - a_[2, 1]) * (a_[0, 0] - a_[2, 0]) + (a_[2, 0] - a_[1, 0]) * (a_[0, 1] - a_[2, 1])
        if abs(d) < 1e-9: continue
        X, Y = gx + .5 - a_[2, 0], gy + .5 - a_[2, 1]; b0 = ((a_[1, 1] - a_[2, 1]) * X + (a_[2, 0] - a_[1, 0]) * Y) / d; b1 = ((a_[2, 1] - a_[0, 1]) * X + (a_[0, 0] - a_[2, 0]) * Y) / d; b2 = 1 - b0 - b1; k = (b0 > -.35) & (b1 > -.35) & (b2 > -.35); k &= ~lleno[gy, gx] | ((b0 >= 0) & (b1 >= 0) & (b2 >= 0)); lleno[gy[k], gx[k]] = True; tris.append(t); pts.append(np.stack([b0[k], b1[k], b2[k]], 1) @ p[q[t]]); pix.append(np.stack([gy[k], gx[k]], 1))
    fp = falda[q[:, 0]]; cual = np.repeat(fp[tris], [len(a) for a in pts]); pts, pix = np.concatenate(pts), np.concatenate(pix)
    for z in (True, False):
        o = ok & (pol == z); d, i = cKDTree(V[o]).query(pts[cual == z], 4); w = 1 / (d + 3e-4); w /= w.sum(1, keepdims=True); h = pix[cual == z]; im[h[:, 0], h[:, 1]] = (C2[o][i] * w[..., None]).sum(1)
    im[~lleno] = BLANCO
    pos, W = Lleva(c, leer(ruta)[0])(p, falda); ap = ((np.arctan2(p[:, 2] + .01, p[:, 0]) / np.pi + 1) * 24).astype(int) % 48; rp = np.hypot(p[:, 0], p[:, 2] + .01); mp = np.zeros(48); np.maximum.at(mp, ap[falda & (p[:, 1] < 0)], rp[falda & (p[:, 1] < 0)]); capa = np.where(es | (falda & (p[:, 1] < -.03) & (rp < mp[ap] * .88)), 1., 0.); vt = np.stack([uv[:, 0], 1 - uv[:, 1]], 1); return dict(n='elfa', v=pos, W=W, f=np.stack([q, q], -1), vt=vt, tx={'d': Image.fromarray(im.clip(0, 255).astype(np.uint8))}, capa=capa, lic='CC BY 4.0', aut='VerdantTakin7521')


if __name__ == '__main__':
    r.SAL.mkdir(exist_ok=True); c = r.Cuerpo('f'); base = r.RAIZ / 'assets/anime/f_toalla_blanco.glb'; g, acc = r.leer_glb(base); e = elfa(c, sys.argv[5])
    q = g['meshes'][0]['primitives'][0]; v, n, uv = (acc(q['attributes'][k]).astype(float) for k in ('POSITION', 'NORMAL', 'TEXCOORD_0')); z = (v[:, 1] > 1.12) & (v[:, 1] < 1.335) & (np.abs(v[:, 0]) < .13) & ~((uv[:, 0] > .5) | (uv[:, 1] > .5)); m = (e['v'][:, 1] > 1.10) & (np.abs(e['v'][:, 0]) < .13); br = e['W'][:, [i for i, k in enumerate(c.nom) if 'Arm' in k or 'arm' in k or 'Hand' in k]].sum(1) > .6; zb = (np.abs(v[:, 0]) > .14) & (v[:, 1] < 1.24) & (v[:, 1] > .96) & (uv[:, 1] < .5) & (uv[:, 0] < .5)
    for m, z, lejos in ((m & ~br, z, .03), (br, zb, .05)):
        vec = cKDTree(e['v'][m]).query(e['v'][m], 24)[1]
        for _ in range(3):      # el vestido se corre parejo hasta quedar por afuera del cuerpo
            d = r.afuera(e['v'][m], v[z], n[z], .007, lejos) - e['v'][m]
            for _ in range(2): d = d[vec].mean(1)
            e['v'][m] += d * 1.3
    fu = r.piel_tapada(c, g, acc, [e]); J = {k: c.R[c.nom.index('Bip01 L ' + k), :, 3] for k in ('UpperArm', 'Forearm', 'Hand')}
    for k in (0, 1):      # el brazo adentro de la manga no se dibuja
        v = acc(g['meshes'][k]['primitives'][0]['attributes']['POSITION']).astype(float) * 1; v[:, 0] = np.abs(v[:, 0]); d1, d2 = J['Forearm'] - J['UpperArm'], J['Hand'] - J['Forearm']; t1 = (v - J['UpperArm']) @ d1 / (d1 @ d1); t2 = (v - J['Forearm']) @ d2 / (d2 @ d2); den = (v[:, 0] > .13) & (v[:, 1] < 1.24) & (t1 > .80) & (t2 < .93); fu[k] = fu[k][~den[fu[k]].all(1)]
    print(r.escribir('f_elfa', c, 'f', [e], None, g, acc, fu, base, pral=0))
