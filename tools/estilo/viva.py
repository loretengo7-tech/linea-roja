#!/usr/bin/env python3
"""La tela de los conjuntos de fabrica y los dos del prota, movida por nedo-blender: buzos, camperas, remeras, yukatas y pantalones sueltos.

    godot --headless --path . res://tools/estilo/huesos_cuerpos.tscn -- CARPETA f_buzo,m_buzo,...
    python3 tools/estilo/viva.py CARPETA NEDO f_buzo m_buzo ...      # -> assets/anime/ropa/<cuerpo>.bin y el lugar de cada punto en la segunda UV del .glb

La malla es la de siempre (assets/anime/<cuerpo>.glb): no se separa nada ni cambia el dibujo. Cada punto de tela puede moverse segun cuanto lo separa del cuerpo; cuello,
hombros, cintura y puños van agarrados. El choque es la misma prenda metida hacia adentro ese espacio. Las polleras no: ya tienen su fisica en vivo (src/people/vuelo.gd).
"""
import json, struct, sys, time
from pathlib import Path
import numpy as np
from scipy.sparse import coo_matrix, diags
from scipy.sparse.csgraph import connected_components
from scipy.spatial import cKDTree
import fast_simplification as fq

R = Path(__file__).resolve().parents[2] / 'assets/anime'
POLLERA = ('f_blanco', 'f_blusa', 'f_colegio', 'f_marina', 'f_miko', 'f_noche', 'f_rosa', 'f_uni', 'f_verde', 'f_urbana')
MARCHAS = {'idle': 0., 'stroll': .75, 'u_walk_f': 1.55, 'u_jog': 4.3, 'u_sprint': 6.2}
CAIDA = np.array([.55, .30, .30, .45, .45]); MUEVE = np.array([1.35, 1.25, 1.25, 1.35, 1.35])      # torso, brazos y piernas: cuanto queda de la caida media y cuanto del movimiento
TOPE, SUBE = .055, .015
sua = lambda x, a, b: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
TI = {5121: 'u1', 5123: '<u2', 5125: '<u4', 5126: '<f4'}; NC = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}


def normales(v, f):
    n = np.zeros_like(v); c = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    for k in range(3): np.add.at(n, f[:, k], c)
    return n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-12)


def vecinos(f, n): a = np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]); m = coo_matrix((np.ones(len(a) * 2), (a.T.reshape(-1), a[:, ::-1].T.reshape(-1))), (n, n)).tocsr(); return diags(1 / np.maximum(np.asarray(m.sum(1)).reshape(-1), 1)) @ m


class Glb:
    def __init__(s, p): b = p.read_bytes(); k = struct.unpack('<I', b[12:16])[0]; s.p = p; s.g = json.loads(b[20:20 + k]); s.B = bytearray(b[28 + k:28 + k + s.g['buffers'][0]['byteLength']])
    def ver(s, i):
        a = s.g['accessors'][i]; w = s.g['bufferViews'][a['bufferView']]; t = np.dtype(TI[a['componentType']]); c = NC[a['type']]; o = w.get('byteOffset', 0) + a.get('byteOffset', 0); st = w.get('byteStride', 0) or t.itemsize * c
        r = np.lib.stride_tricks.as_strided(np.frombuffer(bytes(s.B), np.uint8, offset=o), (a['count'], t.itemsize * c), (st, 1)).copy().view(t).reshape(a['count'], c); return r / np.iinfo(t).max if a.get('normalized') else r
    def pone_uv2(s, pr, uv):
        A = pr['attributes']; a = uv.astype('<f4')
        if 'TEXCOORD_1' in A: q = s.g['accessors'][A['TEXCOORD_1']]; w = s.g['bufferViews'][q['bufferView']]; o = w.get('byteOffset', 0); s.B[o:o + a.nbytes] = a.tobytes(); return
        while len(s.B) % 4: s.B.append(0)
        s.g['bufferViews'].append({'buffer': 0, 'byteOffset': len(s.B), 'byteLength': a.nbytes}); s.B.extend(a.tobytes()); s.g['accessors'].append({'bufferView': len(s.g['bufferViews']) - 1, 'componentType': 5126, 'count': len(a), 'type': 'VEC2'}); A['TEXCOORD_1'] = len(s.g['accessors']) - 1
    def pone_color(s, pr, c):
        a = np.stack([c, c * 0, c * 0, c * 0 + 1], 1).astype('<f4'); A = pr['attributes']
        if 'COLOR_0' in A: w = s.g['bufferViews'][s.g['accessors'][A['COLOR_0']]['bufferView']]; s.B[w['byteOffset']:w['byteOffset'] + a.nbytes] = a.tobytes(); return
        while len(s.B) % 4: s.B.append(0)
        s.g['bufferViews'].append({'buffer': 0, 'byteOffset': len(s.B), 'byteLength': a.nbytes}); s.B.extend(a.tobytes()); s.g['accessors'].append({'bufferView': len(s.g['bufferViews']) - 1, 'componentType': 5126, 'count': len(a), 'type': 'VEC4'}); A['COLOR_0'] = len(s.g['accessors']) - 1
    def guarda(s):
        while len(s.B) % 4: s.B.append(0)
        s.g['buffers'][0]['byteLength'] = len(s.B); j = json.dumps(s.g, separators=(',', ':')).encode(); j += b' ' * (-len(j) % 4); s.p.write_bytes(struct.pack('<III', 0x46546C67, 2, 28 + len(j) + len(s.B)) + struct.pack('<II', len(j), 0x4E4F534A) + j + struct.pack('<II', len(s.B), 0x004E4942) + bytes(s.B))


def pose(q, Ri, V, W): M = np.concatenate([q, np.tile([[[0, 0, 0, 1]]], (len(q), 1, 1))], 1) @ Ri; B = np.einsum('vj,jab->vab', W, M[:, :3]); return np.einsum('vab,vb->va', B, np.concatenate([V, np.ones((len(V), 1))], 1))


def zona(c): return np.where(np.abs(c - .4) < .05, 3, np.where(c < .05, 1, 2))      # calzado, la prenda de arriba y las de abajo


def main(carpeta, nedo, id):
    t0 = time.time(); sys.path.insert(0, nedo)
    from nedo_sim.core import NedoSolver, SimConfig, SimControl, build_cloth_model, load_weights, LearnedOptimizer
    red = load_weights(Path(nedo) / 'nedo_sim/weights/nedo_2026_12_05.npz'); red = LearnedOptimizer(*red) if isinstance(red, tuple) else red
    h = json.loads((Path(carpeta) / f'{id}.json').read_text()); nom = h['huesos']; RE = np.array(h['reposo']).reshape(-1, 3, 4); Ri = np.linalg.inv(np.concatenate([RE, np.tile([[[0, 0, 0, 1]]], (len(RE), 1, 1))], 1)); P = {n.replace('Bip01 ', ''): RE[i, :, 3] for i, n in enumerate(nom)}
    suelta = (R / f'ropa/{id}.glb').exists()      # prendas de la tienda: la ropa va en sus propias mallas y UV2.y ya dice que capa es
    G = Glb(R / (f'ropa/{id}.glb' if suelta else f'{id}.glb')); g = G.g; ms = []
    for nd in g['nodes']:
        if 'mesh' not in nd or suelta and not g['meshes'][nd['mesh']]['name'].startswith('Ropa'): continue
        pr = g['meshes'][nd['mesh']]['primitives'][0]; A = pr['attributes']; jn = [g['nodes'][i]['name'] for i in g['skins'][nd['skin']]['joints']]; J, w = G.ver(A['JOINTS_0']).astype(int), G.ver(A['WEIGHTS_0']).astype(float); W = np.zeros((len(J), len(nom))); mapa = np.array([nom.index(n.replace('_', ' ') if n not in nom else n) for n in jn])
        for k in range(4): np.add.at(W, (np.arange(len(J)), mapa[J[:, k]]), w[:, k])
        ms.append(dict(pr=pr, n=g['meshes'][nd['mesh']]['name'], v=G.ver(A['POSITION']).astype(float), W=W / W.sum(1, keepdims=True), z=zona(G.ver(A['TEXCOORD_1'])[:, 1]) if suelta else np.floor(G.ver(A['COLOR_0'])[:, 0] * 8 + .25).astype(int), f=G.ver(pr['indices']).reshape(-1, 3).astype(int)))
    ms.sort(key=lambda m: m['n']); m = ms[0]
    # --- la tela, soldada por lugar
    tela = np.isin(m['z'], (1, 2)); F = m['f'][tela[m['f']].all(1)]; us = np.unique(F); _, uno, inv = np.unique(np.round(m['v'][us] / 2e-4).astype(int), axis=0, return_index=True, return_inverse=True); inv = inv.ravel(); v = m['v'][us][uno]; W = m['W'][us][uno]; zz = m['z'][us][uno]; a = np.zeros(len(m['v']), int); a[us] = inv; f = a[F]; f = f[(f[:, 0] != f[:, 1]) & (f[:, 1] != f[:, 2]) & (f[:, 2] != f[:, 0])]
    grupo = lambda *k: W[:, [i for i, n in enumerate(nom) if any(q in n for q in k)]].sum(1)
    parte = np.argmax(np.stack([grupo('Pelvis', 'Spine', 'Neck', 'Head', 'Clavicle'), grupo('L UpperArm', 'L Forearm', 'L Hand', 'L Finger'), grupo('R UpperArm', 'R Forearm', 'R Hand', 'R Finger'), grupo('L Thigh', 'L Calf', 'L Foot', 'L Toe'), grupo('R Thigh', 'R Calf', 'R Foot', 'R Toe')], 1), 1)
    # --- cuanto aire hay entre la tela y el cuerpo
    aire = np.full(len(v), 9.); hom = id[0] == 'm'; E = 1.08 if hom else 1.
    def hueso(a, b, ra, rb, q): A_, B_ = P[a], P[b]; e = B_ - A_; t = np.clip(((v[q] - A_) @ e) / (e @ e), 0, 1); aire[q] = np.minimum(aire[q], np.linalg.norm(v[q] - A_ - e * t[:, None], axis=1) - (ra + (rb - ra) * t) * E)
    for l, pa, pp in (('L', 1, 3), ('R', 2, 4)):
        q = np.flatnonzero(parte == pa); hueso(f'{l} UpperArm', f'{l} Forearm', .046, .036, q); hueso(f'{l} Forearm', f'{l} Hand', .036, .026, q); q = np.flatnonzero(parte == pp); hueso(f'{l} Thigh', f'{l} Calf', .082, .052, q); hueso(f'{l} Calf', f'{l} Foot', .052, .036, q)
    q = np.flatnonzero(parte == 0); y = np.array([P['Pelvis'][1] - .05, P['Spine'][1] + .03, P['Spine2'][1] + .05, P['Neck'][1]]); rx = np.interp(v[q, 1], y, np.array([.150, .112, .135, .07]) * E); rz = np.interp(v[q, 1], y, np.array([.105, .085, .105, .06]) * E); c = np.interp(v[q, 1], y, [P['Pelvis'][2], P['Spine'][2] + .005, P['Spine2'][2] + .01, P['Neck'][2]]); d = np.stack([v[q, 0], v[q, 2] - c], 1); r = np.linalg.norm(d, axis=1); u = d / (r[:, None] + 1e-9); aire[q] = r - 1 / np.sqrt((u[:, 0] / rx) ** 2 + (u[:, 1] / rz) ** 2)
    VEF = vecinos(f, len(v)); aire = np.clip(aire, .002, .07)
    for _ in range(3): aire = .5 * aire + .5 * (VEF @ aire)
    firme = .85 * (1 - sua(aire, .005, .026)); hy, ny, py = P['L UpperArm'][1], P['Neck'][1], P['Pelvis'][1]
    firme = np.maximum(firme, np.where(parte == 0, sua(v[:, 1], hy - .09, hy - .01), 0))      # hombros y cuello
    for l, pa in (('L', 1), ('R', 2)):
        q = parte == pa; e = P[f'{l} Forearm'] - P[f'{l} UpperArm']; t = ((v - P[f'{l} UpperArm']) @ e) / (e @ e); e2 = P[f'{l} Hand'] - P[f'{l} Forearm']; t2 = ((v - P[f'{l} Forearm']) @ e2) / (e2 @ e2); firme = np.where(q, np.maximum(firme, np.maximum(sua(-t, -.35, -.05), sua(t2, .78, .95) if 'yukata' not in id else 0)), firme)
    firme = np.maximum(firme, np.where((zz == 2), sua(v[:, 1], py - .10, py - .02), 0))      # la cintura del pantalon
    if id in POLLERA: firme = np.where((v[:, 1] < py + .03) & np.isin(parte, (0, 3, 4)), 1, firme)
    yuk = 'yukata' in id; bajo = yuk & (v[:, 1] < py - .12) & np.isin(parte, (0, 3, 4))
    if yuk: firme = np.where(parte == 0, np.maximum(firme, sua(v[:, 1], py - .12, py - .04)), firme)      # el cinturon aprieta: sueltas quedan las mangas y la falda
    for _ in range(4): firme = np.maximum(firme, .5 * firme + .5 * (VEF @ firme))
    if yuk: firme[bajo] = np.minimum(firme[bajo], .6)
    firme = np.where(firme > .93, 1, firme)
    if (firme < .97).sum() > 4000: firme = np.clip(firme / np.sort(firme)[3999] * .97, 0, 1)      # lo que entra en el ancho de la lamina: los mas sueltos
    if (firme < .8).sum() < 60: print(id, 'sin tela suelta'); return
    # --- malla para la fisica: solo los pedazos grandes y agarrados; lo demas (bolsillos, cordones, forros) copia al de al lado
    _, co = connected_components(coo_matrix((np.ones(len(f) * 2), (f[:, :2].T.reshape(-1), f[:, 1:].T.reshape(-1))), (len(v),) * 2), directed=False); tam = np.bincount(co); ag = np.bincount(co, firme > .5); bu = (tam > max(60, .06 * tam.max())) & (ag > 6); fs = f[bu[co[f[:, 0]]]]; u2, i2 = np.unique(fs, return_inverse=True); i2 = i2.reshape(-1, 3)
    sv, sf = fq.simplify(v[u2].astype(np.float32), i2.astype(np.int32), target_reduction=max(0., 1 - 2200 / len(i2)), agg=3) if len(i2) > 2200 else (v[u2], i2); sv, sf = np.asarray(sv, float), np.asarray(sf); q = np.unique(sf); k = np.zeros(len(sv), int); k[q] = np.arange(len(q)); sv, sf = sv[q], k[sf]
    d, i = cKDTree(v).query(sv, 3); w = 1 / (d + 1e-4); w /= w.sum(1, keepdims=True); SW = (W[i] * w[..., None]).sum(1); SW /= SW.sum(1, keepdims=True); sfi = (firme[i] * w).sum(1); pin = sfi > .5; sp = parte[i[:, 0]]; sa = (aire[i] * w).sum(1); VEC = vecinos(sf, len(sv)); gr = np.where(parte == 0, 0, parte); VI, VW = np.zeros((len(v), 6), int), np.zeros((len(v), 6))
    for z in range(5):
        a_, b_ = np.flatnonzero(gr == z), np.flatnonzero(sp == z)
        if not len(a_): continue
        if len(b_) < 6: b_ = np.arange(len(sv))
        d, i = cKDTree(sv[b_]).query(v[a_], 6); w = 1 / (d + 3e-3) ** 2; VI[a_], VW[a_] = b_[i], w / w.sum(1, keepdims=True)
    res = []; libre = np.flatnonzero(firme < .97)
    for mar, vel in MARCHAS.items():
        an = h['anims'][mar]; Q = np.array(an['cuadros']).reshape(len(an['cuadros']), -1, 3, 4); n = 1 if mar == 'idle' else len(Q); Q = Q[:n]; sub = max(3, int(np.ceil(an['largo'] / n * 90))) if n > 1 else 3; dt = an['largo'] / n / sub if n > 1 else .01; QQ = [pose(q, Ri, sv, SW) for q in Q]; NP = [normales(q, sf) for q in QQ]; CP = [q - m_ * (sa + .008)[:, None] for q, m_ in zip(QQ, NP)]
        s = NedoSolver(build_cloth_model(sv.astype(np.float32), sf.astype(np.int32), pinned=pin), red, SimConfig(dt=dt, iterations=6, density=.30, tri_ke=70., tri_ka=60., edge_ke=6e-4, damping_rate=.35, enable_self_collision=False, wind_velocity=(0., 0., -vel * .55), wind_strength=1., body_contact_radius=.005)); st = s.create_state(); st.positions[:] = QQ[0].astype(np.float32); ult = CP[0]; sale = []
        for k in range(n * 2 + n // 2 if n > 1 else 45):
            i0, i1 = k % n, (k + 1) % n
            for z in range(sub):
                t = (z + 1) / sub; cu = CP[i0] * (1 - t) + CP[i1] * t; nn = NP[i0] * (1 - t) + NP[i1] * t; d, i = cKDTree(cu).query(st.positions, 3); j = i[:, [0, 1, 2, 2]]; qq = QQ[i0] * (1 - t) + QQ[i1] * t
                s.step(st, SimControl(pin_targets=qq[pin].astype(np.float32), body_points=cu[j].astype(np.float32), body_disp=(cu[j] - ult[j]).astype(np.float32), body_normals=nn[j].astype(np.float32))); ult = cu
                p = np.array(st.positions, float); e = p - cu; hh = (e * nn).sum(1); V = st.velocity; q = (hh < .002) & ~pin; p[q] += (nn[q] * (.002 - hh[q])[:, None]); V[q] -= (nn[q] * np.minimum((V[q] * nn[q]).sum(1), 0)[:, None]).astype(np.float32)      # cada punto, del lado de afuera de su propio lugar
                e = p - qq; l = np.linalg.norm(e, axis=1); q = (l > TOPE) & ~pin; p[q] = qq[q] + e[q] * (TOPE / l[q])[:, None]; V[q] *= .3; st.positions[:] = p.astype(np.float32)
            sale.append(np.array(st.positions))
        S = np.array(sale); assert np.isfinite(S).all(), (id, mar)
        if n > 1: o = np.array([((k + 1) % n) for k in range(len(S))]); ul = np.stack([S[np.flatnonzero(o == k)[-1]] for k in range(n)]); an_ = np.stack([S[np.flatnonzero(o == k)[-2]] for k in range(n)]); D = (ul + an_) / 2 - np.array(QQ)
        else: D = S[-1:] - np.array(QQ)
        D = D * .5 + .5 * np.stack([VEC @ q for q in D]); med = D.mean(0); D = med * CAIDA[sp][:, None] + (D - med) * MUEVE[sp][:, None]; dd, nn = [], []
        for j in range(n):
            base = pose(Q[j], Ri, v, W); nb = normales(base, f); x = (D[j][VI] * VW[..., None]).sum(1) * (1 - firme)[:, None]
            for z in range(3):
                a_ = (x * nb).sum(1); x += nb * np.maximum(-a_ - aire * .6, 0)[:, None]      # nunca mas adentro que el aire que habia
                if z < 2: x = .6 * x + .4 * (VEF @ x)
            if yuk:      # la falda pasa por afuera de las piernas: cada punto sale derecho desde el centro hasta dejar la pantorrilla adentro
                gl = Q[j][:, :, 3]; hu = {n_.replace('Bip01 ', ''): gl[i_] for i_, n_ in enumerate(nom)}; di = v[bajo] - P['Pelvis']; di[:, 1] = 0; di /= np.linalg.norm(di, axis=1, keepdims=True) + 1e-9
                for z in range(14):
                    w_ = base[bajo] + x[bajo]; sal = np.zeros(len(w_))
                    for l in 'LR':
                        for a1, b1, r1, r2 in (('Thigh', 'Calf', .088, .066), ('Calf', 'Foot', .066, .046)):
                            a2 = hu[f'{l} {a1}']; e_ = hu[f'{l} {b1}'] - a2; L_ = np.linalg.norm(e_); ej = e_ / L_; w2 = w_ - a2; b_ = di @ ej; c_ = (di * w2).sum(1); g_ = w2 @ ej; q_ = np.maximum(1 - b_ ** 2, .12); t_ = np.clip((g_ - b_ * c_) / q_, 0, L_); s_ = b_ * t_ - c_; r_ = (r1 + (r2 - r1) * t_ / L_) * (1.08 if hom else 1.) + .012; m_ = ((w2 + di * s_[:, None] - ej * t_[:, None]) ** 2).sum(1); sal = np.maximum(sal, np.where(m_ < r_ ** 2, s_ + np.sqrt(np.maximum(r_ ** 2 - m_, 0) / q_), 0))
                    x[bajo] += di * np.clip(sal, 0, .45)[:, None]
                    if z < 13: x = np.where(bajo[:, None], .45 * x + .55 * (VEF @ x), x)
            x *= (firme < .97)[:, None]; x[:, 1] = np.where(parte == 0, np.minimum(x[:, 1], SUBE), x[:, 1]); dd.append(x); nn.append(normales(base + x, f)[libre])
        o = np.array(dd); mov = np.linalg.norm(np.ptp(o, axis=0), axis=1)[libre]; print(f'  {id} {mar}: se mueve {np.percentile(mov, 50):.3f} y hasta {np.percentile(mov, 99):.3f}; corre {np.linalg.norm(o, axis=2).max():.3f}; salto {np.abs(np.diff(o, axis=0, append=o[:1])).max():.3f}', flush=True); res.append((n, o[:, libre], np.array(nn)))
    assert len(libre) < 4095, len(libre)
    cab = np.array([len(libre), sum(x[0] for x in res), len(res)] + [x[0] for x in res], np.int32); D = np.concatenate([x[1] for x in res]); D = np.concatenate([D, np.zeros(D.shape[:2] + (1,))], 2).astype(np.float16); N = np.concatenate([x[2] for x in res]); N = np.concatenate([np.round(N * 127 + 127.5), np.full(N.shape[:2] + (1,), 255)], 2).clip(0, 255).astype(np.uint8); (R / f'ropa/{id}.bin').write_bytes(cab.tobytes() + D.tobytes() + N.tobytes())
    lu = np.full(len(v), -1); lu[libre] = np.arange(len(libre)); ruedo = np.where(parte == 0, sua(-v[:, 1], -(hy - .10), -(py + .05)), np.where((parte > 2) & (id not in POLLERA), .35 * sua(-v[:, 1], -(py - .15), -.25), 0)) * (1 - firme) / .6; ruedo = np.clip(ruedo, 0, 1)
    for li, m in enumerate(ms):
        uv = np.zeros((len(m['v']), 2)); te = np.flatnonzero(np.isin(m['z'], (1, 2)))
        if li == 0: q = np.full(len(m['v']), -1); q[us] = inv; ok = te[q[te] >= 0]; uv[ok, 0] = (lu[q[ok]] + 1) / 4096; uv[ok, 1] = ruedo[q[ok]]
        else:
            d, i = cKDTree(v).query(m['v'][te]); uv[te, 0] = np.where(d < .05, lu[i] + 1, 0) / 4096; uv[te, 1] = np.where(d < .05, ruedo[i], 0)
        if suelta: G.pone_color(m['pr'], uv[:, 1]); uv[:, 1] = G.ver(m['pr']['attributes']['TEXCOORD_1'])[:, 1]
        G.pone_uv2(m['pr'], uv)
    G.guarda(); print('OK', id, len(libre), 'puntos sueltos de', len(v), 'malla', len(sv), f'{time.time() - t0:.0f} s', f'{(R / f"ropa/{id}.bin").stat().st_size / 1e6:.1f} MB', flush=True)


for x in sys.argv[3:]: main(sys.argv[1], sys.argv[2], x)
