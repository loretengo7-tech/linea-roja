"""El sueter entero movido por nedo-blender: agarrado del cuello, los hombros y los puños; el torso, las mangas y el ruedo caen y se atrasan con su propio peso.
Lo usa tejido_akari.py. Choca con el cuerpo, los brazos y la pollera ya simulada.
"""
import os, sys
from pathlib import Path
import numpy as np
from scipy.sparse import coo_matrix, diags
from scipy.spatial import cKDTree
import fast_simplification as fq
import ropa as r

## Torso y mangas: cuanto se queda de la caida media (con todo, la manga se pega al brazo y el sueter deja de ser grande) y cuanto del movimiento.
CAIDA, MUEVE = (.55, .30), {'idle': (1., 1.), 'stroll': (1.5, 1.2), 'u_walk_f': (1.4, 1.1), 'u_jog': (1., .8), 'u_sprint': (1., .8)}
CRUDO = os.environ.get('CRUDO')      # carpeta donde guardar lo simulado, para volver a armarlo sin simular
MARCHAS = [('idle', 0.), ('stroll', .75), ('u_walk_f', 1.55), ('u_jog', 4.3), ('u_sprint', 6.2)]
TOPE, SUBE = .024, .015
_F = None
def _una(q): return _F(q)


def vecinos(f, n):
    a = np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]); m = coo_matrix((np.ones(len(a) * 2), (a.T.reshape(-1), a[:, ::-1].T.reshape(-1))), (n, n)).tocsr(); return diags(1 / np.maximum(np.asarray(m.sum(1)).reshape(-1), 1)) @ m


def pose(q, Ri, V, W): M = np.concatenate([q, np.tile([[[0, 0, 0, 1]]], (len(q), 1, 1))], 1) @ Ri; B = np.einsum('vj,jab->vab', W, M[:, :3]); return np.einsum('vab,vb->va', B, np.concatenate([V, np.ones((len(V), 1))], 1))


def despega(P, CU, cf, f, firme):
    """Posturas sin simular (sentada, manejando): cuanto hay que correr cada punto para que la tela no quede adentro del cuerpo."""
    us = np.unique(cf); VE = vecinos(f, len(firme)); sal = []
    for p, cu in zip(P, CU):
        no = r.normales(cu, cf)[us]; cu = cu[us]; tr = cKDTree(cu); d = np.zeros_like(p)
        for z in range(3):
            q_ = p + d; dd, i = tr.query(q_, 3); m = no[i].mean(1); m /= np.linalg.norm(m, axis=1, keepdims=True) + 1e-9; h = ((q_[:, None] - cu[i]) * no[i]).sum(2).mean(1); q = (h < .009) & (dd[:, 0] < .05); d[q] += m[q] * (.009 - h[q])[:, None]
            if z < 2: d = d * .5 + .5 * (VE @ d)
        sal.append(d * (firme < .995)[:, None])
    return np.array(sal)


def simula(C, v, f, W, fijo, manga, cuerpo, funda, nombre='sueter'):
    """v, f, W: el sueter y sus pesos; fijo: 0 suelto a 1 agarrado; manga: a que parte pertenece cada punto; cuerpo: (v, W, f); funda: (v, W, f, corrimiento por marcha). Con nombre 'top' mueve el volado del top."""
    sys.path.insert(0, r.NEDO)
    from nedo_sim.core import NedoSolver, SimConfig, SimControl, build_cloth_model, load_weights, LearnedOptimizer
    red = load_weights(Path(r.NEDO) / 'nedo_sim/weights/nedo_2026_12_05.npz'); red = LearnedOptimizer(*red) if isinstance(red, tuple) else red
    sv, sf = fq.simplify(v.astype(np.float32), f.astype(np.int32), target_reduction=max(0., 1 - 2300 / len(f)), agg=3); sv = sv.astype(float); d, i = cKDTree(v).query(sv, 3); w = 1 / (d + 1e-4); w /= w.sum(1, keepdims=True)
    SW = (W[i] * w[..., None]).sum(1); pin = (fijo[i] * w).sum(1) > .5; gm = manga[i[:, 0]]; VEC, VEF = vecinos(sf, len(sv)), vecinos(f, len(v)); VI, VW = np.zeros((len(v), 6), int), np.zeros((len(v), 6))
    for g in np.unique(manga):      # cada parte copia solo de la suya: la manga no arrastra al torso
        a, b = np.where(manga == g)[0], np.where(gm == g)[0]; d, i = cKDTree(sv[b]).query(v[a], 6); w = 1 / (d + 3e-3) ** 2; VI[a], VW[a] = b[i], w / w.sum(1, keepdims=True)
    Ri = np.linalg.inv(np.concatenate([C.R, np.tile([[[0, 0, 0, 1]]], (len(C.R), 1, 1))], 1)); BV, BW, bf = cuerpo; FV, FW, ff, FD = funda; cf = np.concatenate([bf, ff + len(BV)]); us = np.unique(cf)
    def marcha(q):
        a, vel = q; A = C.h['anims'][a]; Q = np.array(A['cuadros']).reshape(len(A['cuadros']), -1, 3, 4); k_ = [m[0] for m in MARCHAS].index(a); n = 1 if a == 'idle' else len(Q); Q = Q[:n]
        sub = max(3, int(np.ceil(A['largo'] / n * 90))) if n > 1 else 3; dt = A['largo'] / n / sub if n > 1 else 1 / 100
        QQ = [pose(q, Ri, sv, SW) for q in Q]; CC = [np.concatenate([pose(q, Ri, BV, BW), pose(q, Ri, FV, FW) + FD[k_][j]]) for j, q in enumerate(Q)]; NC = [r.normales(q, cf) for q in CC]; CP = [q[us] for q in CC]; NP = [q[us] for q in NC]
        crudo = Path(CRUDO) / f'{nombre}_{a}.npy' if CRUDO else None
        if crudo and crudo.exists(): P = np.load(crudo)
        else:
            s = NedoSolver(build_cloth_model(sv.astype(np.float32), sf.astype(np.int32), pinned=pin), red, SimConfig(dt=dt, iterations=8, density=.30, tri_ke=70., tri_ka=60., edge_ke=6e-4, damping_rate=.35, enable_self_collision=False, wind_velocity=(0., 0., -vel * .55), wind_strength=1., body_contact_radius=.006)); st = s.create_state(); ult = CP[0]; sale = []
            for z in range(24): t = (z + 1) / 24; s.step(st, SimControl(pin_targets=(sv[pin] * (1 - t) + QQ[0][pin] * t).astype(np.float32)))
            for k in range(n * 3 if n > 1 else 70):
                i0, i1 = k % n, (k + 1) % n
                for z in range(sub):
                    t = (z + 1) / sub; cu = CP[i0] * (1 - t) + CP[i1] * t; nn = NP[i0] * (1 - t) + NP[i1] * t; tr = cKDTree(cu); d, i = tr.query(st.positions, 3); j = i[:, [0, 1, 2, 2]]
                    s.step(st, SimControl(pin_targets=(QQ[i0][pin] * (1 - t) + QQ[i1][pin] * t).astype(np.float32), body_points=cu[j].astype(np.float32), body_disp=(cu[j] - ult[j]).astype(np.float32), body_normals=nn[j].astype(np.float32))); ult = cu
                    p = np.array(st.positions, float); m = nn[i].mean(1); m /= np.linalg.norm(m, axis=1, keepdims=True) + 1e-9; h = ((p[:, None] - cu[i]) * nn[i]).sum(2).mean(1); q = (h < .009) & (d[:, 0] < .07) & ~pin      # lo que entro al cuerpo sale por donde entro
                    st.positions[q] += (m[q] * (.009 - h[q])[:, None]).astype(np.float32); V = st.velocity; V[q] -= (m[q] * np.minimum((V[q] * m[q]).sum(1), 0)[:, None]).astype(np.float32)
                    if nombre == 'top': e = np.array(st.positions, float) - (QQ[i0] * (1 - t) + QQ[i1] * t); l = np.linalg.norm(e, axis=1); q = l > TOPE; st.positions[q] -= (e[q] * (1 - TOPE / l[q])[:, None]).astype(np.float32); V[q] = 0      # un volado de 2,6 cm no se va mas lejos que eso
                    if nombre != 'top': q = (gm == 0) & ~pin; e = np.array(st.positions, float)[:, 1] - (QQ[i0][:, 1] * (1 - t) + QQ[i1][:, 1] * t) - SUBE; q &= e > 0; st.positions[q, 1] -= e[q].astype(np.float32); V[q, 1] = np.minimum(V[q, 1], 0)      # el ruedo vuela para los costados, no se arremanga
                sale.append(np.array(st.positions))
            G = np.array(sale); assert np.isfinite(G).all(), a
            if n > 1: w = np.linspace(0, 1, n, endpoint=False)[:, None, None]; w = w * w * (3 - 2 * w); P = np.roll(G[-2 * n:-n] * w + G[-n:] * (1 - w), 1, 0)
            else: P = G[-1:]
            if crudo: np.save(crudo, P)
        D = P - np.array(QQ); D = D * .5 + .5 * np.stack([VEC @ q for q in D]); med = D.mean(0); D = med * np.where(gm == 0, *CAIDA)[:, None] + (D - med) * np.where(gm == 0, *MUEVE[a])[:, None]; o, no = [], []
        for j in range(n):
            base = pose(Q[j], Ri, v, W); d = (D[j][VI] * VW[..., None]).sum(1) * (1 - fijo)[:, None]; tr = cKDTree(CP[j])
            for z in range(4):      # afuera del cuerpo y sin picos
                p = base + d; dd, i = tr.query(p, 3); m = NP[j][i].mean(1); m /= np.linalg.norm(m, axis=1, keepdims=True) + 1e-9; h = ((p[:, None] - CP[j][i]) * NP[j][i]).sum(2).mean(1); q = (h < .010) & (dd[:, 0] < .07); d[q] += (m[q] * (.010 - h[q])[:, None])
                if z < 3: d = d * .6 + .4 * (VEF @ d)
            if nombre != 'top': d[:, 1] = np.where(manga == 0, np.minimum(d[:, 1], SUBE), d[:, 1])
            if nombre == 'top': d *= np.minimum(1, TOPE / (np.linalg.norm(d, axis=1) + 1e-9))[:, None]
            o.append(d)
        o = np.array(o); mov = np.linalg.norm(np.ptp(o, axis=0), axis=1); ad = 0
        for j in range(n): p = pose(Q[j], Ri, v, W) + o[j]; dd, i = cKDTree(CP[j]).query(p, 3); ad += int((((p[:, None] - CP[j][i]) * NP[j][i]).sum(2).mean(1) < 0)[dd[:, 0] < .07].sum())
        print(f"    {nombre} {a}: malla {len(sv)}, se mueve {np.percentile(mov, 50):.3f} de media y hasta {np.percentile(mov, 99):.3f}, corre {np.linalg.norm(o, axis=2).max():.3f}, salto {np.abs(np.diff(o, axis=0)).max() if n > 1 else 0:.3f}, cierre {np.abs(o[0] - o[-1]).max():.3f}, adentro {ad} de {n * len(v)}", flush=True); return n, o
    import multiprocessing as mp; global _F; _F = marcha
    with mp.get_context('fork').Pool(4) as p: return p.map(_una, MARCHAS[::-1], 1)[::-1]
