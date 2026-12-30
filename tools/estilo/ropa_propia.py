#!/usr/bin/env python3
"""El conjunto f_akari: el cuerpo y la ropa del modelo de Akari hecho por el dueño, con la cabeza y el pelo del juego (que tienen gestos y movimiento).

    python3 tools/estilo/ropa_propia.py huesos.json CARPETA_DE_MAKEHUMAN CARPETA_DE_PAQUETES CARPETA_DE_NEDO

huesos.json tiene que traer tambien el esqueleto "akari" (assets/heroes/akari.glb). El modelo viene en una sola pieza: se le saca el pelo y la cabeza, se
cierran los agujeros que dejan y se lleva cada hueso a su lugar en el esqueleto del juego.
"""
import sys
import numpy as np, xatlas
import fast_simplification as fq
from PIL import Image
from scipy.spatial import cKDTree
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
import ropa as r
TONO = np.array([1.0, 1.06, .99]); CUELLO = 1.372      # por encima va la cabeza del juego


def brazo(c):
    """Distancia al eje del brazo en la pose del modelo."""
    p = c.copy(); p[:, 0] = np.abs(p[:, 0]); d = np.full(len(p), 9.)
    for a, b in (((.141, 1.298, -.097), (.31, 1.144, -.099)), ((.31, 1.144, -.099), (.47, 1.002, -.009))):
        a, b = np.array(a), np.array(b); t = np.clip((p - a) @ (b - a) / ((b - a) @ (b - a)), 0, 1); d = np.minimum(d, np.linalg.norm(p - a - t[:, None] * (b - a), axis=1))
    return d


def escote(x): return 1.303 + (np.abs(x) / .09) ** 2 * .026


def sucio(c, col):
    """Mechones que caen por delante: grises u oscuros sobre el pecho, los hombros y el forro."""
    x, y, z = c.T; ax = np.abs(x); gris = np.ptp(col, axis=1) < 30; L = col.mean(1)
    return (gris & (L < 168) & (y > 1.19) & (ax < .165) & ((z > -.10) | (y > 1.25))) | (gris & (L > 37) & (L < 85) & (y > 1.0) & (y < 1.25) & (ax > .105) & (ax < .185) & (z > .0)) | (gris & (L > 38) & (L < 95) & (y > .80) & (y < 1.1) & (z < -.035))


def pieza(pts, dentro, medio, y0, y1, lado, paso=.006, afuera=0., suave=2e-3):
    """Superficie lisa z(x, y) ajustada a los puntos buenos (y a su espejo), como malla de cuadricula; el borde queda hundido 2 mm para no pelearse con lo de al lado."""
    from scipy.interpolate import RBFInterpolator, RegularGridInterpolator
    p = np.concatenate([pts, pts * [-1, 1, 1]]); b = np.round(p[:, :2] / .008).astype(int); o = np.lexsort((b[:, 1], b[:, 0])); p, b = p[o], b[o]; cor = np.flatnonzero(np.any(np.diff(b, axis=0), 1)) + 1
    m = np.array([[*q[:, :2].mean(0), np.percentile(q[:, 2] * lado, 85) * lado] for q in np.split(p, cor) if len(q) > 8]); f = RBFInterpolator(m[:, :2], m[:, 2], smoothing=suave, neighbors=120, kernel='thin_plate_spline')
    X, Y = np.meshgrid(np.arange(-medio, medio + paso / 2, paso), np.arange(y0, y1 + paso / 2, paso)); g = np.stack([X.ravel(), Y.ravel()], 1); z = f(g); ry, rx = Y[:, 0], X[0]; rg = RegularGridInterpolator((ry, rx), z.reshape(X.shape)); f = lambda h: rg(np.stack([h[:, 1].clip(ry[0], ry[-1]), h[:, 0].clip(rx[0], rx[-1])], 1)); k = dentro(g); n = X.shape[1]
    d = np.minimum(np.minimum(g[:, 0] + medio, medio - g[:, 0]), np.minimum(g[:, 1] - y0, y1 - g[:, 1])); t = np.clip(d / .07, 0, 1); z = z + lado * (afuera * t * t * (3 - 2 * t) - .002 * (d < paso * .9)); q = []
    for i in range(X.shape[0] - 1):
        for j in range(n - 1):
            a = i * n + j; c = [a, a + 1, a + n + 1, a + n]
            if k[c].all(): q += [[c[0], c[1], c[2]], [c[0], c[2], c[3]]] if lado > 0 else [[c[0], c[2], c[1]], [c[0], c[3], c[2]]]
    return np.concatenate([g, z[:, None]], 1), np.array(q), f


def pintar(p, col, enp, ene):
    """El pecho y la espalda de la campera, que son piezas nuevas, y el tono de la piel."""
    x, y, z = p.T; ax = np.abs(x); o = col.copy(); blanco = (col.min(1) > 165) & (np.ptp(col, axis=1) < 26); piel = (col[:, 0] > 190) & (col[:, 0] - col[:, 2] > 22) & (col[:, 1] > 130); PIEL = np.median(col[piel & (y > 1.15)], axis=0); TELA = np.median(col[blanco & (y > 1.05) & (y < 1.25) & (z > 0)], axis=0)
    t = np.clip((escote(x) - y) / .002 + .5, 0, 1)[:, None]; c = np.where(blanco[:, None], col, TELA) * t + PIEL * (1 - t); c = np.where((np.abs(y - escote(x)) < .0022)[:, None], TELA * .84, c); o[enp] = c[enp]
    tira = (y > escote(x) - .004) & (y < 1.40) & (np.abs(ax - .088) < .0055) & (z > -.12); o[tira] = TELA
    gris = np.ptp(col, axis=1) < 34; br = gris & (((y > 1.225) & (brazo(p) < .075) & (ax > .112) & (ax < .19)) | ((y > 1.33) & (ax < .13) & ~tira)); o[br] = PIEL
    n = np.sin(x * 61 + np.sin(y * 23) * 1.7) * 2.5; o[ene] = np.array([31, 29, 36.]) + n[ene][:, None]
    piel = (o[:, 0] > 185) & (o[:, 0] - o[:, 2] > 20) & (o[:, 1] > 125); o[piel] = np.clip(o[piel] * TONO, 0, 255); return o


def pelo(c, col, n):
    """Que triangulos son pelo: grises oscuros sin color, por color y por lugar (la campera es mas negra y esta mas adelante)."""
    L = col.mean(1); gris = np.ptp(col, axis=1) < 16; vec = cKDTree(c).query(c, 14)[1]; h = (gris & (L > 38) & (L < 95))[vec].mean(1); osc = (gris & (L < 95))[vec].mean(1); x, y, z = c.T; x = np.abs(x)
    return (y > .72) & (((h > .45) & (z < -.075)) | ((osc > .3) & (z < np.interp(y, [.8, 1.0, 1.2], [-.155, -.165, -.17]))) | ((h > .5) & (y > 1.17)) | ((osc > .5) & (y > 1.24) & (y < 1.345)) | ((h > .6) & (x > .3) & (z < -.05)) | ((x > .17) & (osc > .3) & (brazo(c) > np.interp(y, [.9, 1.1, 1.25], [.135, .125, .10])) & (z < -.09)))


def lados(f):
    e = np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]); s = np.sort(e, 1); _, i, k = np.unique(s, axis=0, return_index=True, return_counts=True); return e[i[k == 1]]


def cerrar(v, f, tope):
    """Tapa los agujeros chicos con un abanico."""
    e = lados(f); sig = {}
    for a, b in e: sig.setdefault(b, []).append(a)
    nv, nf = [v], [f]; n = len(v); k = 0
    while sig:
        a = next(iter(sig)); vuelta = [a]; p = a
        while p in sig:
            q = sig[p].pop()
            if not sig[p]: del sig[p]
            if q in vuelta: vuelta = vuelta[vuelta.index(q):]; break
            vuelta.append(q); p = q
        if len(vuelta) < 3: continue
        w = np.array(vuelta); p_ = v[w]
        if np.ptp(p_, axis=0).max() > tope: continue
        nv.append(p_.mean(0)[None]); nf.append(np.stack([w, np.roll(w, -1), np.full(len(w), n)], 1)); n += 1; k += 1
    print('   agujeros cerrados', k); return np.concatenate(nv), np.concatenate(nf)


def cuerpo(c, o):
    g, acc = r.leer_glb(r.RAIZ / 'assets/heroes/akari.glb'); q = g['meshes'][0]['primitives'][0]; at = q['attributes']; v = acc(at['POSITION']).astype(float); uv = acc(at['TEXCOORD_0']).astype(float); I = acc(q['indices']).reshape(-1, 3).astype(int); J = acc(at['JOINTS_0']).astype(int); Wj = acc(at['WEIGHTS_0']).astype(float)
    im = np.asarray(Image.open(r.RAIZ / 'assets/heroes/akari_c.png').convert('RGB')).astype(float); n = im.shape[0]; pix = lambda u: im[np.clip((u[:, 1] * n).astype(int), 0, n - 1), np.clip((u[:, 0] * n).astype(int), 0, n - 1)]
    cen = v[I].mean(1); col = pix(uv[I].mean(1)); f = I[~pelo(cen, col, n) & ~sucio(cen, col) & (cen[:, 1] < CUELLO)]
    # colores: muchos puntos sobre lo que queda
    a, b, d = (v[f[:, i]] for i in range(3)); ar = np.linalg.norm(np.cross(b - a, d - a), axis=1); rng = np.random.default_rng(1); t = rng.choice(len(f), 1500000, p=ar / ar.sum()); u = rng.random((len(t), 2)); m = u.sum(1) > 1; u[m] = 1 - u[m]; w = np.stack([1 - u.sum(1), u[:, 0], u[:, 1]], 1)
    pts = (v[f[t]] * w[..., None]).sum(1); pc = pix((uv[f[t]] * w[..., None]).sum(1)); x, y, z = pts.T; ax = np.abs(x); claro = pc.min(1) > 125
    k = claro & (y > 1.10) & (y < 1.37) & (ax < .108) & (z > np.interp(y, [1.1, 1.3, 1.36], [-.03, -.05, -.075])); dp = lambda g: (np.abs(g[:, 0]) < np.interp(g[:, 1], [1.18, 1.24], [.0841, .1021])) & (g[:, 1] < 1.352 - .15 * np.maximum(np.abs(g[:, 0]) - .045, 0)); P1 = pieza(pts[k], dp, .102, 1.18, 1.352, 1)
    Lp = pc.mean(1); osc = ~claro & (z < .06) & ~((np.ptp(pc, axis=1) < 16) & (Lp > 37)); alto = lambda x: 1.112 + (np.abs(x) / .2) ** 2 * .055; bajo = .862; k = osc & (ax < .27) & (((y > bajo - .035) & (y < bajo - .002)) | ((y > alto(x) + .002) & (y < alto(x) + .03)) | ((ax > .205) & (y > bajo) & (y < 1.1))); de = lambda g: (np.abs(g[:, 0]) < .2041) & (g[:, 1] < alto(g[:, 0])); P2 = pieza(pts[k], de, .204, bajo, 1.17, -1, .008, .040)
    print('   piezas', len(P1[1]), len(P2[1]))
    _, ia, inv = np.unique(np.round(v / 1e-4).astype(int), axis=0, return_index=True, return_inverse=True); f = inv.reshape(-1)[f]; v0 = v[ia]; f = f[(f[:, 0] != f[:, 1]) & (f[:, 1] != f[:, 2]) & (f[:, 2] != f[:, 0])]
    cp = connected_components(coo_matrix((np.ones(len(f) * 2), (f[:, :2].T.reshape(-1), f[:, 1:].T.reshape(-1))), (len(v0),) * 2), directed=False)[1]; k = np.bincount(cp[f[:, 0]]); f = f[k[cp[f[:, 0]]] > 400]; m = v0[f].mean(1); enp = dp(m) & (m[:, 1] > 1.186) & (m[:, 2] > P1[2](m[:, :2]) - .012); ene = de(m) & (m[:, 1] > bajo + .004) & (m[:, 2] < P2[2](m[:, :2]) + .006) & (np.abs(m[:, 0]) < .198); cm = pix(uv[ia[f]].mean(1)); forro = de(m) & (m[:, 1] > bajo + .004) & (m[:, 2] < P2[2](m[:, :2]) + .085) & (np.abs(m[:, 0]) < .19) & (cm[:, 0] - cm[:, 1:].max(1) > 22); f = f[~enp & ~ene & ~forro]; us, f = np.unique(f, return_inverse=True); buenos = ia[us]; vv, ff = cerrar(v0[us], f.reshape(-1, 3), .12)
    for a_, b_, _ in (P1, P2):
        u_, i_ = np.unique(b_, return_inverse=True); ff = np.concatenate([ff, i_.reshape(-1, 3) + len(vv)]); vv = np.concatenate([vv, a_[u_]])
    pv, pf = fq.simplify(vv.astype(np.float32), ff.astype(np.int32), target_reduction=max(0., 1 - 24000 / len(ff)), agg=4); vm, idx, tu = xatlas.parametrize(pv, pf.astype(np.uint32)); p = pv[vm].astype(float); q = idx.astype(int); print('   cuerpo', len(I), '->', len(pf), 'triangulos', flush=True)
    N = 1024; lleno = np.zeros((N, N), bool); dib = np.zeros((N, N, 3)); P, X = [], []
    for t in range(len(q)):
        a_ = tu[q[t]] * N; lo = np.maximum(np.floor(a_.min(0)).astype(int) - 1, 0); hi = np.minimum(np.ceil(a_.max(0)).astype(int) + 1, N - 1); gx, gy = np.meshgrid(np.arange(lo[0], hi[0] + 1), np.arange(lo[1], hi[1] + 1)); d = (a_[1, 1] - a_[2, 1]) * (a_[0, 0] - a_[2, 0]) + (a_[2, 0] - a_[1, 0]) * (a_[0, 1] - a_[2, 1])
        if abs(d) < 1e-9: continue
        x, y = gx + .5 - a_[2, 0], gy + .5 - a_[2, 1]; b0 = ((a_[1, 1] - a_[2, 1]) * x + (a_[2, 0] - a_[1, 0]) * y) / d; b1 = ((a_[2, 1] - a_[0, 1]) * x + (a_[0, 0] - a_[2, 0]) * y) / d; b2 = 1 - b0 - b1; k = (b0 > -.35) & (b1 > -.35) & (b2 > -.35); k &= ~lleno[gy, gx] | ((b0 >= 0) & (b1 >= 0) & (b2 >= 0)); lleno[gy[k], gx[k]] = True; P.append(np.stack([b0[k], b1[k], b2[k]], 1) @ p[q[t]]); X.append(np.stack([gy[k], gx[k]], 1))
    P, X = np.concatenate(P), np.concatenate(X); d, i = cKDTree(pts).query(P, 3); dib[X[:, 0], X[:, 1]] = pintar(P, pc[i].mean(1), dp(P) & (P[:, 1] > 1.178) & (P[:, 2] > P1[2](P[:, :2]) - .006), de(P) & (P[:, 1] > bajo - .002) & (P[:, 2] < P2[2](P[:, :2]) + .007)); dib[~lleno] = (40, 38, 44)
    # pesos y huesos: del esqueleto del modelo al del juego
    W = np.zeros((len(v), len(o.nom))); np.add.at(W, (np.arange(len(v))[:, None], J), Wj); d, i = cKDTree(v[buenos]).query(p, 4); i = buenos[i]; d = 1 / (d + 1e-4); d /= d.sum(1, keepdims=True); W0, W = W, (W[i] * d[..., None]).sum(1)
    # la espalda de la campera no copia a la pollera ni al brazo que tiene mas cerca: mezcla lo que hacen el cuello y el elastico que la rodean
    b = v[buenos]; ab = np.abs(b[:, 0]); cb = pix(uv[buenos]); aro = buenos[(cb.min(1) < 125) & (b[:, 2] < .06) & (ab < .27) & (((b[:, 1] > bajo - .035) & (b[:, 1] < bajo + .002)) | ((b[:, 1] > alto(b[:, 0]) - .002) & (b[:, 1] < alto(b[:, 0]) + .03)) | ((ab > .20) & (b[:, 1] > bajo) & (b[:, 1] < 1.1)))]
    m = np.flatnonzero(de(p) & (p[:, 1] > bajo - .003) & (np.abs(p[:, 2] - P2[2](p[:, :2])) < .006)); dd = ((p[m, None, :2] - v[aro][None, :, :2]) ** 2).sum(-1); dd = 1 / (dd + 2e-5) ** 1.5; dd /= dd.sum(1, keepdims=True); W[m] = dd @ W0[aro]; print('   espalda', len(m), 'vertices, aro', len(aro), {o.nom[j][6:]: round(float(W[m][:, j].mean()), 2) for j in np.argsort(-W[m].mean(0))[:6]})
    # el cuerpo de la campera venia soldado a las mangas: cerca del torso el brazo casi no lo arrastra, y el elastico sigue mas a la cadera que a cada pierna
    ax, y, z = np.abs(p[:, 0]), p[:, 1], p[:, 2]; col_ = lambda *k: [j for j, n_ in enumerate(o.nom) if any(x in n_ for x in k)]; t = np.clip((ax - .15) / .12, 0, 1); k = np.where((y < 1.15) & (y > .8), t * t * (3 - 2 * t), 1); k += (1 - k) * np.clip((y - 1.09) / .06, 0, 1)
    b = col_('UpperArm', 'Forearm', 'Hand', 'Finger'); q_ = W[:, b].sum(1) * (1 - k); W[:, b] *= k[:, None]; h = np.clip((y - .92) / .2, 0, 1); W[:, o.nom.index('Bip01 Spine1')] += q_ * h; W[:, o.nom.index('Bip01 Spine')] += q_ * (1 - h)
    b = col_('Thigh'); k = (z < P2[2](p[:, :2]) + .012) & (ax < .27) & (y > .81) & (y < 1.05); q_ = W[:, b].sum(1) * k * .55; W[:, b] *= (1 - .55 * k)[:, None]; W[:, o.nom.index('Bip01 Pelvis')] += q_
    X4 = lambda R: np.concatenate([R, np.tile([[[0, 0, 0, 1]]], (len(R), 1, 1))], 1); mapa = [c.nom.index(k) for k in o.nom]; A = X4(o.R); F = X4(c.R)[mapa]; T = np.zeros((len(o.nom), 4, 4)); hijo = {'UpperArm': 'Forearm', 'Forearm': 'Hand', 'Thigh': 'Calf', 'Calf': 'Foot'}
    for i, k in enumerate(o.nom):      # cada tramo se estira hasta la articulacion siguiente; el torso y las manos solo se corren
        L = np.eye(3); par = next((x for x in hijo if k.endswith(x)), None)
        if par:
            j = o.nom.index(k[:-len(par)] + hijo[par]); d0, d1 = A[j, :3, 3] - A[i, :3, 3], F[j, :3, 3] - F[i, :3, 3]; l0, l1 = np.linalg.norm(d0), np.linalg.norm(d1); d0, d1 = d0 / l0, d1 / l1; x = np.cross(d0, d1); K = np.array([[0, -x[2], x[1]], [x[2], 0, -x[0]], [-x[1], x[0], 0]]); L = (np.eye(3) + K + K @ K / (1 + d0 @ d1)) @ (np.eye(3) + np.outer(d0, d0) * (l1 / l0 - 1))
        T[i, :3, :3] = L; T[i, :3, 3] = F[i, :3, 3] - L @ A[i, :3, 3]; T[i, 3, 3] = 1
    pos = np.einsum('vj,jab,vb->va', W, T[:, :3], np.concatenate([p, np.ones((len(p), 1))], 1)); W2 = np.zeros((len(p), len(c.nom)))
    for i, k in enumerate(mapa): W2[:, k] += W[:, i]
    return dict(n='akari', v=pos, W=W2 / W2.sum(1, keepdims=True), f=np.stack([q, q], -1), vt=np.stack([tu[:, 0], 1 - tu[:, 1]], 1), tx={'d': Image.fromarray(dib.clip(0, 255).astype(np.uint8))}, capa=np.zeros(len(p)), lic='del dueño', aut='del dueño')


def adornos(c, e, acc, g):
    """Gargantilla con colgante, hebilla en X y lunar: en el modelo venian pegados al pelo."""
    q = g['meshes'][0]['primitives'][0]; v = acc(q['attributes']['POSITION']).astype(float); im = Image.new('RGB', (64, 64)); C = {'negro': (0, 0, (26, 25, 30)), 'rojo': (1, 0, (176, 28, 44)), 'plata': (0, 1, (196, 198, 208)), 'lunar': (1, 1, (74, 40, 40))}
    for a, b, k in C.values(): im.paste(k, (a * 32, b * 32, a * 32 + 32, b * 32 + 32))
    V, F, U, H = [], [], [], []
    def suma(p, f, color, hueso): a, b, _ = C[color]; F.append(np.array(f) + sum(map(len, V))); V.append(np.array(p, float)); U.append(np.tile([(a * 32 + 16) / 64, 1 - (b * 32 + 16) / 64], (len(p), 1))); H.append(np.full(len(p), c.nom.index('Bip01 ' + hueso)))
    CARAS = [[0, 1, 3], [0, 3, 2], [4, 7, 5], [4, 6, 7], [0, 5, 1], [0, 4, 5], [2, 3, 7], [2, 7, 6], [0, 2, 6], [0, 6, 4], [1, 5, 7], [1, 7, 3]]
    def caja(m, t, R_, color, hueso): suma([np.array(m) + R_ @ (np.array(t) * [sx, sy, sz]) for sx in (-1, 1) for sy in (-1, 1) for sz in (-1, 1)], CARAS, color, hueso)
    todo = v[np.abs(v[:, 0]) < .06]; an = 28; y = 1.318; k = todo[np.abs(todo[:, 1] - y) < .013]; cx = np.array([0, (k[:, 2].min() + k[:, 2].max()) / 2]); th = np.arctan2(k[:, 0], k[:, 2] - cx[1]); rr = np.hypot(k[:, 0], k[:, 2] - cx[1]); A = np.linspace(-np.pi, np.pi, an, endpoint=False)
    rad = np.array([rr[np.abs((th - a + np.pi) % (2 * np.pi) - np.pi) < .35].max(initial=0) for a in A]); rad = np.where(rad == 0, rad[rad > 0].mean(), rad); rad = np.minimum(rad, np.median(rad) * 1.25); rad = (np.roll(rad, 1) + rad * 2 + np.roll(rad, -1)) / 4 + .004; aro = []
    for dy, m in ((-.0065, 1.), (-.0055, 1.03), (.0055, 1.03), (.0065, 1.)): aro.append(np.stack([np.sin(A) * rad * m, np.full(an, y + dy), cx[1] + np.cos(A) * rad * m], 1))
    f = [[j * an + i, j * an + (i + 1) % an, (j + 1) * an + i] for j in range(3) for i in range(an)] + [[j * an + (i + 1) % an, (j + 1) * an + (i + 1) % an, (j + 1) * an + i] for j in range(3) for i in range(an)]; suma(np.concatenate(aro), f, 'negro', 'Neck'); zf = cx[1] + rad[an // 2] * 1.03
    for s_ in (-1, 1): caja((s_ * .0075, y, zf + .001), (.0011, .008, .0015), np.eye(3), 'plata', 'Neck'); caja((0, y + s_ * .008, zf + .001), (.0086, .0011, .0015), np.eye(3), 'plata', 'Neck')
    caja((0, y - .014, zf + .001), (.0009, .006, .0009), np.eye(3), 'plata', 'Neck'); m = np.array([0, y - .031, zf + .003]); est = []
    for i in range(8): a = i * np.pi / 4; l = (.0115 if i % 4 == 0 else .009) if i % 2 == 0 else .0028; est.append(m + [np.sin(a) * l, np.cos(a) * l, 0])
    suma(est + [m + [0, 0, .003], m - [0, 0, .003]], [[(i + 1) % 8, i, 8] for i in range(8)] + [[i, (i + 1) % 8, 9] for i in range(8)], 'plata', 'Neck')
    # hebilla sobre el pelo largo, y lunar bajo el ojo izquierdo
    gh, ah = r.leer_glb(r.RAIZ / 'assets/anime/pelo_shino.glb'); ph = ah(gh['meshes'][0]['primitives'][0]['attributes']['POSITION']).astype(float) * .960 + c.R[c.nom.index('Bip01 Head'), :, 3]; x0, y0 = .068, 1.492; k = ph[(np.hypot(ph[:, 0] - x0, ph[:, 1] - y0) < .013) & (ph[:, 2] > 0)]; z0 = k[:, 2].max() + .003; gi = np.array([[np.cos(.75), 0, np.sin(.75)], [0, 1, 0], [-np.sin(.75), 0, np.cos(.75)]])
    for a in (.75, -.75): caja((x0, y0, z0), (.0036, .019, .0022), gi @ np.array([[np.cos(a), -np.sin(a), 0], [np.sin(a), np.cos(a), 0], [0, 0, 1]]), 'rojo', 'Head')
    k = v[(np.hypot(v[:, 0] - .049, v[:, 1] - 1.396) < .012) & (v[:, 2] > 0)]; m = np.array([.049, 1.396, k[:, 2].max() - .0005]); suma([m + [np.cos(i * np.pi / 3) * .0014, np.sin(i * np.pi / 3) * .0014, 0] for i in range(6)] + [m + [0, 0, .0012]], [[i, (i + 1) % 6, 6] for i in range(6)], 'lunar', 'Head')
    V, F, U, H = map(np.concatenate, (V, F, U, H)); W = np.zeros((len(V), len(c.nom))); W[np.arange(len(V)), H] = 1; print('   hebilla', z0.round(3), 'gargantilla', rad.round(3)[::7]); return dict(n='adornos', v=V, W=W, f=np.stack([F, F], -1), vt=U, tx={'d': im}, capa=np.zeros(len(V)), lic='propio', aut='propio')


if __name__ == '__main__':
    o, c = r.Cuerpo('akari'), r.Cuerpo('f'); base = r.RAIZ / 'assets/anime/f_toalla_blanco.glb'; g, acc = r.leer_glb(base); e = cuerpo(c, o); fu = []
    for k in (0, 1):      # del cuerpo del juego quedan la cabeza y el cuello
        q = g['meshes'][k]['primitives'][0]; v = acc(q['attributes']['POSITION']); I = acc(q['indices']).reshape(-1, 3); y = v[I][..., 1].min(1); fu.append(I[(y > 1.255) & (np.abs(v[I][..., 0]).max(1) < .13)].astype(np.uint32))
    print('   cuello', e['v'][:, 1].max().round(3)); print(r.escribir('f_akari', c, 'f', [e, adornos(c, e, acc, g)], None, g, acc, fu, base, pral=0))
