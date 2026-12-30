#!/usr/bin/env python3
"""Viste a los personajes con prendas de MakeHuman (CC0 y CC BY) y simula su tela con nedo-blender.

    godot --headless --path . res://tools/estilo/huesos_ropa.tscn -- huesos.json
    python3 tools/estilo/ropa.py huesos.json CARPETA_DE_MAKEHUMAN CARPETA_DE_PAQUETES CARPETA_DE_NEDO [conjunto ...]

Cada prenda viene atada a tres vertices del cuerpo base de MakeHuman: se deforma ese cuerpo hasta calzar con el esqueleto del juego y las prendas lo
siguen. Sale assets/anime/ropa/<conjunto>.glb (cuerpo sin la toalla + prendas, dos detalles) y, si tiene partes sueltas, <conjunto>.bin con el movimiento:
int32 n, cuadros y marchas; por marcha int32 cuadros; despues, por cuadro, n corrimientos (x, y, z, 0) en float16, en el espacio del esqueleto.
nedo-blender (GPL-3.0) y MakeHuman no estan en este repositorio ni viajan con el juego: aca llega solo el resultado.
"""
import glob, json, os, re, struct, sys
from pathlib import Path
import numpy as np
from scipy.spatial import cKDTree
from PIL import Image, ImageFilter

RAIZ = Path(__file__).resolve().parents[2]; SAL = RAIZ / 'assets/anime/ropa'
HUESOS, MH, PAQ, NEDO = sys.argv[1:5]; MHD = Path(MH) / 'makehuman/data'
BASE = {'f': 'f_toalla_blanco', 'm': 'm_toalla_buzo'}
# conjunto: sexo, prendas (de adentro hacia afuera) y altura desde la que cuelga suelta la tela (None = nada suelto); mangas = tambien las mangas
CONJ = {
    'f_abrigo': ('f', ['punkduck_running_shoes_01', 'punkduck_female_tight_jeans', 'punkduck_winter_coat'], ('punkduck_winter_coat', 0.0)),
    'f_verano': ('f', ['medias:e9e4de', 'mindfront_shoes_oxford_female', 'toigo_camisole_dress_with_full_skirt'], ('toigo_camisole_dress_with_full_skirt', .03)),
    'f_sueter': ('f', ['medias:e9e4de', 'mindfront_shoes_oxford_female', 'toigo_long_full_skirt', 'toigo_fisherman_sweater'], ('toigo_long_full_skirt', -.02)),
    'f_cuadros': ('f', ['medias:e9e4de', 'mindfront_shoes_oxford_female', 'mindfront_f_dress_11'], ('mindfront_f_dress_11', -.09)),
    'm_campera': ('m', ['punkduck_running_shoes_01', 'male_casualsuit05'], None),
    'm_traje': ('m', ['mindfront_shoes_oxford_male', 'mindfront_m_suit_01'], None),
    'm_chomba': ('m', ['punkduck_running_shoes_01', 'punkduck_male_classic_jeans', 'namuhekam_male_polo_shirt'], None),
    'm_sueter': ('m', ['mindfront_shoes_oxford_male', 'mindfront_male_trousers_1', 'toigo_fisherman_sweater'], None),
}
LISO = {'toigo_camisole_dress_with_full_skirt': (214, 122, 104), 'toigo_long_full_skirt': (62, 74, 104)}      # estampados que de lejos son ruido: queda el color liso, con los pliegues


def obj(p):
    v, vt, f, g = [], [], [], {}; n = ''
    for l in open(p, errors='ignore'):
        q = l.split()
        if not q: continue
        if q[0] == 'v': v.append([float(x) for x in q[1:4]])
        elif q[0] == 'vt': vt.append([float(x) for x in q[1:3]])
        elif q[0] == 'g': n = q[1] if len(q) > 1 else ''
        elif q[0] == 'f':
            c = [tuple(int(x) - 1 if x else 0 for x in (r + '/').split('/')[:2]) for r in q[1:]]; g.setdefault(n, set()).update(a for a, _ in c)
            for i in range(1, len(c) - 1): f.append((c[0], c[i], c[i + 1]))
    return np.array(v), np.array(vt) if vt else None, np.array(f), g


def normales(v, f):
    n = np.zeros_like(v); c = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    for k in range(3): np.add.at(n, f[:, k], c)
    return n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-12)


def leer_glb(p):
    b = open(p, 'rb').read(); k = struct.unpack('<I', b[12:16])[0]; g = json.loads(b[20:20 + k]); B = b[28 + k:]
    T = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}; C = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}
    def acc(i):
        a = g['accessors'][i]; w = g['bufferViews'][a['bufferView']]; t = np.dtype(T[a['componentType']]); c = C[a['type']]; o = w.get('byteOffset', 0) + a.get('byteOffset', 0); s = w.get('byteStride', 0) or t.itemsize * c
        r = np.lib.stride_tricks.as_strided(np.frombuffer(B, np.uint8, offset=o)[:s * (a['count'] - 1) + t.itemsize * c], (a['count'], t.itemsize * c), (s, 1)).copy().view(t).reshape(a['count'], c)
        return r / np.iinfo(t).max if a.get('normalized') else r
    return g, acc


# --------------------------------------------------------------- el cuerpo de MakeHuman, con la forma y las proporciones del juego
bv, _, bf, grupos = obj(MHD / '3dobjs/base.obj'); NB = max(grupos['body']) + 1
PES = json.load(open(MHD / 'rigs/default_weights.mhw'))['weights']; H = json.load(open(HUESOS))


def bip(n):
    l = {'L': 'L ', 'R': 'R '}.get(n[-1], '') if '.' in n else ''; b = n.split('.')[0]
    for k, r in (('upperleg', 'Thigh'), ('lowerleg', 'Calf'), ('foot', 'Foot'), ('toe', 'Toe0'), ('upperarm', 'UpperArm'), ('shoulder01', 'Clavicle'), ('clavicle', 'Clavicle'), ('lowerarm', 'Forearm'), ('wrist', 'Hand'), ('metacarpal', 'Hand'), ('finger', 'Hand')):
        if b.startswith(k): return 'Bip01 ' + l + r
    return 'Bip01 ' + {'root': 'Pelvis', 'pelvis': 'Pelvis', 'spine05': 'Spine', 'spine04': 'Spine1', 'spine03': 'Spine2', 'spine02': 'Spine2', 'spine01': 'Spine2', 'breast': 'Spine2', 'neck01': 'Neck', 'neck02': 'Neck', 'neck03': 'Neck'}.get(b, 'Head')


def objetivo(v, n, k):
    for l in open(MHD / 'targets/macrodetails' / n):
        q = l.split()
        if len(q) == 4 and q[0] != '#': v[int(q[0])] += k * np.array([float(x) for x in q[1:]])


class Cuerpo:
    def __init__(s, x):
        s.x = x
        s.h = H[x]; s.nom = s.h['huesos']; s.R = np.array(s.h['reposo']).reshape(-1, 3, 4); J = {n: s.R[i, :, 3] for i, n in enumerate(s.nom)}; g = 'male' if x == 'm' else 'female'
        v = bv.copy(); objetivo(v, f'universal-{g}-young-averagemuscle-averageweight.target', 1.); objetivo(v, f'asian-{g}-young.target', 1.); v *= .1; s.mh = v
        W = np.zeros((len(bv), len(s.nom)))
        for n, l in PES.items():
            for i, w in l: W[i, s.nom.index(bip(n))] += w
        falta = W.sum(1) < .01; t = cKDTree(v[:NB][~falta[:NB]]); idx = np.where(~falta[:NB])[0]; W[falta] = W[idx[t.query(v[falta])[1]]]; s.W = W / W.sum(1, keepdims=True)
        j = lambda n: v[list(grupos['joint-' + n])].mean(0)
        # torso: alturas ancladas; ancho segun hombros y caderas
        ya = np.array([j('l-upper-leg')[1], j('spine-2')[1], j('l-shoulder')[1], j('neck')[1], j('head')[1]]); yb = np.array([J['Bip01 L Thigh'][1], J['Bip01 Spine2'][1], J['Bip01 L UpperArm'][1], J['Bip01 Neck'][1], J['Bip01 Head'][1]])
        s.prop = dict(piernas=yb[0] / (ya[0] - j('l-ankle')[1]), hombros=J['Bip01 L UpperArm'][0] / j('l-shoulder')[0], cadera=J['Bip01 L Thigh'][0] / j('l-upper-leg')[0])
        y = v[:, 1]; kk = (yb[2] - yb[0]) / (ya[2] - ya[0]); ny = np.where(y < ya[0], yb[0] + (y - ya[0]) * kk, np.where(y > ya[-1], yb[-1] + (y - ya[-1]) * kk, np.interp(y, ya, yb)))
        kx = np.interp(y, [ya[0], ya[1], ya[2]], [min(s.prop['cadera'], 1.04 * kk), kk * .96, s.prop['hombros']]); kz = kk * FONDO[x]
        za = np.interp(y, ya, [j('l-upper-leg')[2], j('spine-2')[2], j('l-shoulder')[2], j('neck')[2], j('head')[2]]); zb = np.interp(y, ya, [J['Bip01 L Thigh'][2], J['Bip01 L Thigh'][2] * .5 + J['Bip01 Neck'][2] * .5, J['Bip01 L UpperArm'][2], J['Bip01 Neck'][2], J['Bip01 Head'][2]])
        tor = np.stack([v[:, 0] * kx, ny, zb + (v[:, 2] - za) * kz], 1)
        # brazos y piernas: cada tramo gira y se estira hasta sus articulaciones
        def tramo(a, b, A, B, r):
            d = b - a; D = B - A; L = np.linalg.norm(d); d = d / L; Lb = np.linalg.norm(D); D = D / Lb; c = np.cross(d, D); cc = d @ D; K = np.array([[0, -c[2], c[1]], [c[2], 0, -c[0]], [-c[1], c[0], 0]]); Q = np.eye(3) + K + K @ K / (1 + cc)
            p = v - a; al = p @ d; return A + np.outer(al * Lb / L, D) + r * ((p - np.outer(al, d)) @ Q.T)
        o = np.zeros_like(v); peso = np.zeros(len(v)); G = RADIO[x]
        for l, m in (('L', 'l'), ('R', 'r')):
            B = lambda n: J[f'Bip01 {l} {n}']
            for h, a, b, A, C, r in (('UpperArm', 'shoulder', 'elbow', 'UpperArm', 'Forearm', G[0]), ('Forearm', 'elbow', 'hand', 'Forearm', 'Hand', G[1]), ('Thigh', 'upper-leg', 'knee', 'Thigh', 'Calf', G[2]), ('Calf', 'knee', 'ankle', 'Calf', 'Foot', G[3])):
                w = s.W[:, s.nom.index(f'Bip01 {l} {h}')]; o += w[:, None] * tramo(j(f'{m}-{a}'), j(f'{m}-{b}'), B(A), B(C), r); peso += w
            w = s.W[:, [s.nom.index(f'Bip01 {l} Hand')]].sum(1); o += w[:, None] * tramo(j(f'{m}-elbow'), j(f'{m}-hand'), B('Forearm'), B('Hand'), G[1]); peso += w
            w = s.W[:, s.nom.index(f'Bip01 {l} Foot')] + s.W[:, s.nom.index(f'Bip01 {l} Toe0')]; p = v - j(f'{m}-ankle'); o += w[:, None] * (B('Foot') + p * [PIE[x], B('Foot')[1] / (j(f'{m}-ankle')[1] - v[:NB, 1].min()), PIE[x]] + np.array([0, 0, .0])); peso += w
        s.v = o + (1 - peso)[:, None] * tor


FONDO = {'f': 1.0, 'm': 1.0, 'akari': 1.0}; RADIO = {k: (.92, .92, .95, .92) for k in FONDO}; PIE = {'f': .92, 'm': .95, 'akari': .92}


def medias(c, n):
    """Medias: las piernas del cuerpo de MakeHuman, apenas infladas y de un solo color. No hay piel modelada."""
    import fast_simplification as fq
    pi = [i for i, h in enumerate(c.nom) if any(o in h for o in ('Thigh', 'Calf', 'Foot', 'Toe'))]; ok = np.zeros(len(c.v), bool); ok[:NB] = c.W[:NB][:, pi].sum(1) > .5
    f = bf[..., 0]; nn = normales(c.v, f[(f < NB).all(1)]); f = f[ok[f].all(1)]; u, inv = np.unique(f, return_inverse=True); v, f = fq.simplify((c.v[u] + nn[u] * np.where(c.v[u][:, 1:2] < .10, -.005, .0015)).astype(np.float32), inv.reshape(-1, 3).astype(np.int32), target_reduction=max(0., 1 - 1800 / len(f)), agg=3)
    W = c.W[u][cKDTree(c.v[u]).query(v)[1]]; col = tuple(int(n[7 + i:9 + i], 16) for i in (0, 2, 4)); f = f.astype(int); return dict(n='medias', v=v.astype(float), W=W, f=np.stack([f, np.zeros_like(f)], -1), vt=np.array([[.5, .5]]), tx={'d': Image.new('RGBA', (64, 64), col + (255,))}, lic='CC0', aut='MakeHuman')


def prenda(c, n):
    if n.startswith('medias'): return medias(c, n)
    d = next(iter(glob.glob(f'{PAQ}/*/clothes/{n}')), None); m = open(glob.glob(d + '/*.mhclo')[0], errors='ignore').read().split('\n'); ref, w, off, esc, enc = [], [], [], {}, False; ob = None; mat = None; bajo = []; borra = False
    for l in m:
        q = l.split()
        if not q: continue
        if q[0] == 'obj_file': ob = q[1]
        if q[0] == 'material': mat = q[1]
        if q[0][1:] == '_scale': esc['xyz'.index(q[0][0])] = (int(q[1]), int(q[2]), float(q[3]))
        if q[0] == 'verts': enc = True; continue
        if q[0] == 'delete_verts': enc = False; borra = True; continue
        if enc and re.match(r'^\d', q[0]):
            if len(q) == 1: ref.append([int(q[0])] * 3); w.append([1, 0, 0]); off.append([0, 0, 0])
            else: ref.append([int(i) for i in q[:3]]); w.append([float(i) for i in q[3:6]]); off.append([float(i) for i in q[6:9]] if len(q) > 6 else [0, 0, 0])
        elif enc: enc = False
    ref = np.array(ref); w = np.array(w); off = np.array(off); k = np.array([abs(c.v[esc[i][0], i] - c.v[esc[i][1], i]) / esc[i][2] if i in esc else .1 for i in range(3)])
    v = (c.v[ref] * w[..., None]).sum(1) + off * k; W = (c.W[ref] * np.clip(w, 0, 1)[..., None]).sum(1); W /= W.sum(1, keepdims=True)
    _, vt, f, _ = obj(d + '/' + ob); assert len(v) == len(obj(d + '/' + ob)[0]), n
    tx = {}
    if mat and os.path.exists(d + '/' + mat):
        for l in open(d + '/' + mat, errors='ignore'):
            q = l.split()
            if len(q) > 1 and q[0] in ('diffuseTexture', 'normalmapTexture'): tx[q[0][0]] = d + '/' + q[1]
    lic = next((l for l in m if re.match(r'#?\s*license', l)), '?'); aut = next((l for l in m if re.match(r'#?\s*author', l)), '?'); return dict(n=n, v=v, W=W, f=f, vt=vt, tx=tx, lic=lic, aut=aut)


def afuera(p, v, n, gap, tope=.05):
    """Empuja los puntos `p` que quedaron metidos en la superficie (v, n)."""
    t = cKDTree(v); d, i = t.query(p, 4); dir_ = p[:, None] - v[i]; s = (dir_ * n[i]).sum(2).mean(1); N = n[i].mean(1); N /= np.linalg.norm(N, axis=1, keepdims=True) + 1e-9; e = np.where((s < gap) & (d[:, 0] < tope), gap - s, 0); return p + N * np.clip(e, 0, tope)[:, None]


def tapados(p, n, v, f, lejos=.07, atras=.012):
    """Que puntos (con su normal) tienen tela por delante, a menos de `lejos`."""
    a, b, c = v[f[:, 0]], v[f[:, 1]], v[f[:, 2]]; cen = (a + b + c) / 3; rad = np.sqrt(np.max([((x - cen) ** 2).sum(1) for x in (a, b, c)], 0)); t = cKDTree(cen); o = np.zeros(len(p), bool)
    for i, l in enumerate(t.query_ball_point(p, lejos + np.percentile(rad, 98))):
        if not l: continue
        l = np.array(l); e1, e2 = b[l] - a[l], c[l] - a[l]; h = np.cross(n[i], e2); det = (e1 * h).sum(1); ok = np.abs(det) > 1e-12; iv = 1 / np.where(ok, det, 1); s = p[i] - n[i] * atras - a[l]; u = (s * h).sum(1) * iv
        q = np.cross(s, e1); w = (q @ n[i]) * iv; d = (e2 * q).sum(1) * iv; o[i] = (ok & (u >= -.02) & (w >= -.02) & (u + w <= 1.02) & (d > 0) & (d < lejos)).any()
    return o


def _una(q): return _M(q)


def simular(c, g, capas, yc, x):
    """nedo-blender: lo que cuelga por debajo de `yc` se mueve solo; el resto va pegado al cuerpo. Devuelve indices, corrimientos y normales por marcha."""
    sys.path.insert(0, NEDO)
    from nedo_sim.core import NedoSolver, SimConfig, SimControl, build_cloth_model, load_weights, LearnedOptimizer
    red = load_weights(Path(NEDO) / 'nedo_sim/weights/nedo_2026_12_05.npz'); red = LearnedOptimizer(*red) if isinstance(red, tuple) else red
    import fast_simplification as fq
    v, f, W = g['v'], g['f'][..., 0], g['W']; LIB = np.where(v[:, 1] < yc)[0]
    # una malla pareja y gruesa para la fisica: suelda dobladillos, reduce y despues le pasa el movimiento a la fina
    _, uno, a_ = np.unique(np.round(v / .007).astype(int), axis=0, return_index=True, return_inverse=True); a_ = a_.reshape(-1); ff = a_[f]; ff = ff[(ff[:, 0] != ff[:, 1]) & (ff[:, 1] != ff[:, 2]) & (ff[:, 2] != ff[:, 0])]; _, k_ = np.unique(np.sort(ff, 1), axis=0, return_index=True); ff = ff[np.sort(k_)]
    from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components
    nc, comp = connected_components(coo_matrix((np.ones(len(ff) * 2), (ff[:, :2].T.reshape(-1), ff[:, 1:].T.reshape(-1))), (len(uno),) * 2), directed=False)
    ff = ff[comp[ff[:, 0]] == np.bincount(comp).argmax()]; us_, inv = np.unique(ff, return_inverse=True); sv, sf = fq.simplify(v[uno][us_].astype(np.float32), inv.reshape(-1, 3).astype(np.int32), target_reduction=max(0., 1 - 1500 / len(ff)), agg=3)
    d, i = cKDTree(v).query(sv, 4); d = 1 / (d + 1e-4); d /= d.sum(1, keepdims=True); SW = (W[i] * d[..., None]).sum(1); sv = sv.astype(float); pin = sv[:, 1] >= yc
    ar = np.concatenate([sf[:, [0, 1]], sf[:, [1, 2]], sf[:, [2, 0]]]); VEC = coo_matrix((np.ones(len(ar) * 2), (ar.T.reshape(-1), ar[:, ::-1].T.reshape(-1))), (len(sv),) * 2).tocsr(); from scipy.sparse import diags; VEC = diags(1 / np.asarray(VEC.sum(1)).reshape(-1)) @ VEC
    ar = np.concatenate([ff[:, [0, 1]], ff[:, [1, 2]], ff[:, [2, 0]]]); VEF = coo_matrix((np.ones(len(ar) * 2), (ar.T.reshape(-1), ar[:, ::-1].T.reshape(-1))), (len(uno),) * 2).tocsr(); VEF = diags(1 / np.maximum(np.asarray(VEF.sum(1)).reshape(-1), 1)) @ VEF + diags((np.asarray(VEF.sum(1)).reshape(-1) == 0).astype(float))
    d, VI = cKDTree(sv).query(v[LIB], 8); VW = 1 / (d + 2e-3) ** 2; VW /= VW.sum(1, keepdims=True)
    piel = np.unique(np.concatenate([np.where((bodyW := c.W[:NB])[:, [i for i, n in enumerate(c.nom) if any(k in n for k in ('Thigh', 'Calf', 'Pelvis', 'Spine', 'Foot'))]].sum(1) > .6)[0]])); cf = bf[..., 0]; cf = cf[(cf < NB).all(1)]; BV, BW = c.v[:NB], c.W[:NB]
    if hasattr(c, 'choque'): BV, BW, cf = c.choque; piel = np.where(BW[:, [i for i, n in enumerate(c.nom) if any(k in n for k in ('Thigh', 'Calf', 'Pelvis', 'Spine', 'Foot'))]].sum(1) > .6)[0]
    Ri = np.linalg.inv(np.concatenate([c.R, np.tile([[[0, 0, 0, 1]]], (len(c.R), 1, 1))], 1))
    def pose(q, V, WW): M = np.concatenate([q, np.tile([[[0, 0, 0, 1]]], (len(q), 1, 1))], 1) @ Ri; B = np.einsum('vj,jab->vab', WW, M[:, :3]); return np.einsum('vab,vb->va', B, np.concatenate([V, np.ones((len(V), 1))], 1))
    infl = BV + normales(BV, cf) * (.012 if len(capas) > 1 else .006)      # el cuerpo, con el pantalon de abajo
    marchas = [('idle', 0.), ('stroll', .75), ('u_walk' if x == 'm' else 'u_walk_f', 1.45), ('u_jog', 3.6), ('u_sprint', 5.8)]
    def empuja(st, tr, cu, nn, pin):
        """Choque duro: lo que quedo adentro de la pierna sale por donde entro y pierde la velocidad hacia adentro. Sin esto, al trotar la rodilla cruza la tela."""
        p = np.array(st.positions, float); d, i = tr.query(p, 3); n = nn[i].mean(1); n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9; h = ((p[:, None] - cu[i]) * nn[i]).sum(2).mean(1); k = (h < .010) & (d[:, 0] < .09) & ~pin
        st.positions[k] += (n[k] * (.010 - h[k])[:, None]).astype(np.float32); V = st.velocity; vn = (V[k] * n[k]).sum(1); V[k] -= (n[k] * np.minimum(vn, 0)[:, None]).astype(np.float32)
    def marcha(q):
        a, vel = q; A = c.h['anims'][a]; Q = np.array(A['cuadros']).reshape(len(A['cuadros']), -1, 3, 4); n = len(Q)
        if a == 'idle': Q = Q[:1]; n = 1
        sub = max(4, int(np.ceil(A['largo'] / n * 120))) if n > 1 else 4; dt = A['largo'] / n / sub if n > 1 else 1 / 120
        s = NedoSolver(build_cloth_model(sv.astype(np.float32), sf.astype(np.int32), pinned=pin), red, SimConfig(dt=dt, iterations=8, density=.28, tri_ke=80., tri_ka=80., edge_ke=2e-3, damping_rate=1., enable_self_collision=False, wind_velocity=(0., 0., -vel * .4), wind_strength=1., body_contact_radius=.005)); st = s.create_state()
        QQ = [pose(q, sv, SW) for q in Q]; CC = [pose(q, infl, BW) for q in Q]; NC = [normales(q, cf) for q in CC]; CP = [q[piel] for q in CC]; NP = [q[piel] for q in NC]; ult = CP[0]; guarda = []; vueltas = 3 if n > 1 else 60
        for z in range(24):      # de la pose de reposo a la primera de la marcha
            t = (z + 1) / 24; s.step(st, SimControl(pin_targets=(sv[pin] * (1 - t) + QQ[0][pin] * t).astype(np.float32)))
        for k in range(n * vueltas):
            i0, i1 = k % n, (k + 1) % n
            for z in range(sub):
                t = (z + 1) / sub; cu = CP[i0] * (1 - t) + CP[i1] * t; nn = NP[i0] * (1 - t) + NP[i1] * t; tr = cKDTree(cu); i = tr.query(st.positions, 4)[1]
                s.step(st, SimControl(pin_targets=(QQ[i0][pin] * (1 - t) + QQ[i1][pin] * t).astype(np.float32), body_points=cu[i].astype(np.float32), body_disp=(cu[i] - ult[i]).astype(np.float32), body_normals=nn[i].astype(np.float32))); ult = cu
                empuja(st, tr, cu, nn, pin)
            guarda.append(np.array(st.positions))
        G_ = np.array(guarda); assert np.isfinite(G_).all(), a; D = []; NM = []
        if n > 1: w = np.linspace(0, 1, n, endpoint=False)[:, None, None]; w = w * w * (3 - 2 * w); P = np.roll(G_[-2 * n:-n] * w + G_[-n:] * (1 - w), 1, 0)
        else: P = G_[-1:]
        C_ = P - np.array(QQ)
        for _ in range(2): C_ = C_ * .4 + .6 * np.stack([VEC @ q for q in C_])
        P = np.array(QQ) + C_
        for k in range(n):
            lbs = pose(Q[k], v, W); d = np.zeros_like(v); d[LIB] = ((P[k] - QQ[k])[VI] * VW[..., None]).sum(1) * np.clip((yc - v[LIB, 1]) / .05, 0, 1)[:, None]
            for z in range(5):      # alisa sobre la malla soldada (asi no se abren las costuras) y la saca del cuerpo
                if z in (1, 3): d[LIB] = afuera(lbs[LIB] + d[LIB], CC[k], NC[k], .009, .10) - lbs[LIB]
                g_ = np.stack([np.bincount(a_, d[:, h], len(uno)) for h in range(3)], 1) / np.bincount(a_, minlength=len(uno))[:, None]; d = (g_ * .5 + .5 * (VEF @ g_))[a_]
            d[v[:, 1] >= yc] = 0; full = lbs + d; D.append((full - lbs)[LIB]); NM.append(normales(full, f)[LIB])
        D = np.array(D); print(f"    {a}: malla {len(sv)}, corre {np.abs(D).max((0, 1)).round(3)}, media {np.linalg.norm(D, axis=2).mean():.3f}, salto {np.abs(np.diff(D, axis=0)).max() if n > 1 else 0:.3f}, cierre {np.abs(D[0] - D[-1]).max():.3f}, estira {float(st.max_edge_ratio):.2f}", flush=True); return n, D, np.array(NM)
    if os.environ.get('JUNTAS'):      # una marcha por nucleo (con OMP_NUM_THREADS=1)
        import multiprocessing as mp; global _M; _M = marcha
        with mp.get_context('fork').Pool(4) as p: res = p.map(_una, marchas, 1)
    else: res = [marcha(q) for q in marchas]
    return LIB, res


def guardado(n):
    b = (Path(os.environ['REUSAR']) / f'{n}.bin').read_bytes(); m, t, k = np.frombuffer(b, np.int32, 3); q = np.frombuffer(b, np.int32, k, 12); o = 12 + 4 * k; D = np.frombuffer(b, np.float16, m * t * 4, o).reshape(t, m, 4)[..., :3].astype(float); NN = np.frombuffer(b, np.uint8, m * t * 4, o + m * t * 8).reshape(t, m, 4)[..., :3] / 127.5 - 1; r = []; a = 0
    for z in q: r.append((int(z), D[a:a + z], NN[a:a + z])); a += z
    return None, r


def guarda(sims, donde):
    r = sims[1]; m = r[0][1].shape[1]; cab = np.array([m, sum(q[0] for q in r), len(r)] + [q[0] for q in r], np.int32); D = np.concatenate([q[1] for q in r]); D = np.concatenate([D, np.zeros(D.shape[:2] + (1,))], 2).astype(np.float16)
    NN = np.concatenate([q[2] for q in r]); NN = np.concatenate([np.round(NN * 127 + 127.5), np.full(NN.shape[:2] + (1,), 255)], 2).clip(0, 255).astype(np.uint8); donde.write_bytes(cab.tobytes() + D.tobytes() + NN.tobytes())


def asienta(c, P, pr_, r, yc, x):
    """Repasa la simulacion: saca los saltos y deja cada punto de la tela del lado de afuera de la parte de pierna que tiene abajo en reposo.
    Trotando y corriendo la tela simulada queda atras de la pierna: ahi pesa menos."""
    from scipy.sparse import coo_matrix, diags
    g = P[pr_]; v, W, f = g['v'], g['W'], g['f'][..., 0]; LIB = np.where(v[:, 1] < yc)[0]; Ri = np.linalg.inv(np.concatenate([c.R, np.tile([[[0, 0, 0, 1]]], (len(c.R), 1, 1))], 1)); a = [p for p in P[:pr_] if 'shoe' not in p['n']]
    lv, lw, ln = np.concatenate([p['v'] for p in a]), np.concatenate([p['W'] for p in a]), np.concatenate([normales(p['v'], p['f'][..., 0]) for p in a]); of = np.cumsum([0] + [len(p['v']) for p in a]); lf = np.concatenate([p['f'][..., 0] + o for p, o in zip(a, of)])
    def pose(q, V, WW): M = np.concatenate([q, np.tile([[[0, 0, 0, 1]]], (len(q), 1, 1))], 1) @ Ri; B = np.einsum('vj,jab->vab', WW, M[:, :3]); return np.einsum('vab,vb->va', B, np.concatenate([V, np.ones((len(V), 1))], 1))
    _, uno, a_ = np.unique(np.round(v / .007).astype(int), axis=0, return_index=True, return_inverse=True); a_ = a_.reshape(-1); ff = a_[f]; ar = np.concatenate([ff[:, [0, 1]], ff[:, [1, 2]], ff[:, [2, 0]]]); V_ = coo_matrix((np.ones(len(ar) * 2), (ar.T.reshape(-1), ar[:, ::-1].T.reshape(-1))), (len(uno),) * 2).tocsr(); V_ = diags(1 / np.maximum(np.asarray(V_.sum(1)).reshape(-1), 1)) @ V_
    # abajo de cada punto: la pierna mas cercana en reposo, y tambien lo que tiene mas arriba y mas abajo (la rodilla sube al doblarse)
    us_ = np.unique(lf); t = cKDTree(lv[us_]); ab = [us_[t.query(v[LIB] + [0, dy, 0], 3)[1]] for dy in (0, .06, -.06, .12)]; o = []
    for i, m in enumerate(['idle', 'stroll', 'u_walk' if x == 'm' else 'u_walk_f', 'u_jog', 'u_sprint']):
        Q = np.array(c.h['anims'][m]['cuadros']).reshape(len(c.h['anims'][m]['cuadros']), -1, 3, 4); k_, D, _ = r[i]; D = D.copy(); loco = np.linalg.norm(D, axis=2).max(1) > .75; D[loco] = 0
        if loco.any(): D[:] = 0; print(f'    {m}: la simulacion se disparo en {loco.sum()} cuadros; esa marcha va pegada al cuerpo', flush=True)
        D *= getattr(c, 'fuerza', (1, 1, 1, .45, .35))[i]; N2 = []
        for k in range(k_):
            lbs = pose(Q[k], v, W); d = np.zeros_like(v); d[LIB] = D[k]; p = pose(Q[k], lv, lw); nn = normales(p, lf); pie = np.clip((yc - v[:, 1]) / .05, 0, 1)[:, None]
            for z in range(7):
                q = lbs[LIB] + d[LIB]; em = np.zeros_like(q); mx = np.zeros(len(q))
                for id_ in ab[:1 if i < 3 and not hasattr(c, 'fuerza') else 4]:
                    n = nn[id_].mean(1); n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9; dif = q[:, None] - p[id_]; h = (dif * nn[id_]).sum(2).mean(1); cerca = np.linalg.norm(dif.mean(1) - n * h[:, None], axis=1) < .09; e = np.where(cerca & (h < .012), np.clip(.012 - h, 0, .25), 0); u = e > mx; em[u] = (n * e[:, None])[u]; mx = np.maximum(mx, e)
                d[LIB] += em
                if z < 6: g_ = np.stack([np.bincount(a_, d[:, h], len(uno)) for h in range(3)], 1) / np.bincount(a_, minlength=len(uno))[:, None]; d = (g_ * .5 + .5 * (V_ @ g_))[a_] * pie
            d *= pie; D[k] = d[LIB]; N2.append(normales(lbs + d, f)[LIB])
        o.append((k_, D, np.array(N2)))
    return o


def medir(c, P, pr_, sims, yc, x, n):
    """Cuanto asoma la capa de abajo por afuera de la tela en cada marcha: el sombreador perdona 10 cm; mas que eso se veria."""
    g = P[pr_]; LIB = np.where(g['v'][:, 1] < yc)[0]; Ri = np.linalg.inv(np.concatenate([c.R, np.tile([[[0, 0, 0, 1]]], (len(c.R), 1, 1))], 1)); a = [p for p in P[:pr_] if 'shoe' not in p['n']]; v = np.concatenate([p['v'] for p in a]); W = np.concatenate([p['W'] for p in a]); of = np.cumsum([0] + [len(p['v']) for p in a]); f = np.concatenate([p['f'][..., 0] + o for p, o in zip(a, of)]); us_ = np.unique(f); us_ = us_[::max(1, len(us_) // 500)]
    def pose(q, V, WW): M = np.concatenate([q, np.tile([[[0, 0, 0, 1]]], (len(q), 1, 1))], 1) @ Ri; B = np.einsum('vj,jab->vab', WW, M[:, :3]); return np.einsum('vab,vb->va', B, np.concatenate([V, np.ones((len(V), 1))], 1))
    for i, m in enumerate(['idle', 'stroll', 'u_walk' if x == 'm' else 'u_walk_f', 'u_jog', 'u_sprint']):
        Q = np.array(c.h['anims'][m]['cuadros']).reshape(len(c.h['anims'][m]['cuadros']), -1, 3, 4); k_, D, _ = sims[1][i]; peor = [0, 0]
        for k in range(0, k_, max(1, k_ // 6)):
            t = pose(Q[k], g['v'], g['W']); t[LIB] += D[k]; p = pose(Q[k], v, W); nn = normales(p, f); tf = g['f'][..., 0]; fuera = ~tapados(p[us_], nn[us_], t, tf, .5, 0.); s1 = fuera & tapados(p[us_], -nn[us_], t, tf, .05, 0.); s2 = fuera & ~s1 & tapados(p[us_], -nn[us_], t, tf, .12, 0.); peor = [max(peor[0], s1.mean()), max(peor[1], s2.mean())]
        print(f"    medida {n} {m}: asoma hasta 5 cm {peor[0]:.1%}, mas {peor[1]:.1%}", flush=True)


def liso(p, c):
    a = np.asarray(Image.open(p).convert('L').resize((1024, 1024)).filter(ImageFilter.GaussianBlur(14)), float); a = a / a.mean(); return Image.fromarray(np.clip((.75 + .25 * a)[..., None] * c, 0, 255).astype(np.uint8))


def piel_tapada(c, g, acc, P):
    # piel tapada: no se dibuja
    tv = np.concatenate([p['v'] for p in P]); of = np.cumsum([0] + [len(p['v']) for p in P]); tf = np.concatenate([p['f'][..., 0] + o for p, o in zip(P, of)])
    fuera = []
    for k in (0, 1):
        q = g['meshes'][k]['primitives'][0]; v = acc(q['attributes']['POSITION']).astype(float); nn = acc(q['attributes']['NORMAL']).astype(float); uv = acc(q['attributes']['TEXCOORD_0']); I = acc(q['indices']).reshape(-1, 3); ca = uv[:, 1] > .5; to = (uv[:, 0] > .5) & ~ca
        t = np.zeros(len(v), bool); z = np.where(~ca & ~to)[0]; t[z] = tapados(v[z], nn[z], tv, tf)
        JN = acc(q['attributes']['JOINTS_0'])[np.arange(len(v)), acc(q['attributes']['WEIGHTS_0']).argmax(1)]; brazo = np.isin(JN, [i for i, h in enumerate(c.nom) if any(o in h for o in ('Arm', 'Forearm', 'Hand', 'Finger'))]) & (np.abs(v[:, 0]) > .15)
        z = np.where(~ca & ~to & ~brazo)[0]; t[z] |= tapados(v[z], nn[z], tv, tf, .09, .045) | (v[z, 1] < c.R[c.nom.index('Bip01 L UpperArm'), 1, 3] - .17);      # el torso y las piernas del cuerpo base no se mueven: solo queda el escote
        I = I[~(t[I].all(1) | to[I].any(1))]; fuera.append(I.astype(np.uint32))
    return fuera


def hacer(n):
    x, piezas, tela = CONJ[n]; c = Cuerpo(x); g, acc = leer_glb(RAIZ / f'assets/anime/{BASE[x]}.glb'); P = [prenda(c, q) for q in piezas]; pr = g['meshes'][0]['primitives'][0]; V = acc(pr['attributes']['POSITION']).astype(float); N = acc(pr['attributes']['NORMAL']).astype(float); UV = acc(pr['attributes']['TEXCOORD_0']); piel = (UV[:, 0] < .5) & (UV[:, 1] < .5) & np.isin(acc(pr['attributes']['JOINTS_0'])[np.arange(len(V)), acc(pr['attributes']['WEIGHTS_0']).argmax(1)], [i for i, h in enumerate(c.nom) if 'Arm' in h or 'Forearm' in h])
    antes = None
    for p in P:
        p['v'] = afuera(p['v'], V[piel], N[piel], .004, .012); f = p['f'][..., 0]
        
        if antes is not None:
            for _ in range(3): p['v'] = afuera(p['v'], antes[0], antes[1], .003 if 'shoe' in p['n'] or 'mary' in p['n'] or 'sandal' in p['n'] else .010, .03)
       
        nn = normales(p['v'], f); antes = (p['v'], nn) if antes is None else (np.concatenate([antes[0], p['v']]), np.concatenate([antes[1], nn]))
    # lo de abajo que nunca se ve no se dibuja (salvo donde la tela de arriba se abre al caminar)
    for i in range(len(P) - 1):
        a = P[i]; f = a['f'][..., 0]; n_ = normales(a['v'], f); t = np.zeros(len(a['v']), bool)
        for o in P[i + 1:]:
            q = tapados(a['v'], n_, o['v'], o['f'][..., 0], .06); t |= q & (a['v'][:, 1] > c.R[0, 1, 3] + tela[1] - .02) if tela and tela[0] == o['n'] else q
        a['f'] = a['f'][~t[f].all(1)]
    return escribir(n, c, x, P, tela, g, acc, piel_tapada(c, g, acc, P), RAIZ / f'assets/anime/{BASE[x]}.glb')


def escribir(n, c, x, P, tela, g, acc, fuera, base, pral=None):
    # malla y atlas: la prenda principal ocupa la mitad izquierda; las otras, cuartos de la derecha
    pr_ = max(range(len(P)), key=lambda i: np.ptp(P[i]['v'], axis=0).prod()) if not tela else [p['n'] for p in P].index(tela[0]); L = 1024; col = Image.new('RGBA', (2 * L, L), (128, 128, 128, 255)); nor = Image.new('RGB', (L, L // 2), (128, 128, 255)); lug = [(1., 0.), (1., .5), (1.5, 0.), (1.5, .5)]; vs, ns, us, ws, si, fs = [], [], [], [], [], []; capa = []; b = 0; sims = None
    if tela: sims = guardado(n) if os.environ.get('REUSAR') else simular(c, P[pr_], P, c.R[0, 1, 3] + tela[1], x); (Path(sys.argv[1]).parent / 'crudo').mkdir(exist_ok=True) if not os.environ.get('REUSAR') else None; guarda(sims, (Path(sys.argv[1]).parent / 'crudo' / f'{n}.bin')) if not os.environ.get('REUSAR') else None; sims = (None, asienta(c, P, pr_, sims[1], c.R[0, 1, 3] + tela[1], x)); medir(c, P, pr_, sims, c.R[0, 1, 3] + tela[1], x, n)
    for i, p in enumerate(P):
        ox, oy, t = (0., 0., 1.) if i == (pr_ if pral is None else pral) else (*lug.pop(0), .5); vt = p['vt'].copy(); r = (vt.min(0).round(2), vt.max(0).round(2)); vt = np.clip(vt, 0, 1) if (vt.min() >= -.1 and vt.max() <= 1.1) else vt % 1; im = (p['tx']['d'] if not isinstance(p['tx']['d'], str) else liso(p['tx']['d'], LISO[p['n']]) if p['n'] in LISO else Image.open(p['tx']['d'])).convert('RGBA').resize((int(L * t),) * 2, Image.LANCZOS); col.paste(im, (int(ox * L), int(oy * L)))
        if 'n' in p['tx']: nor.paste(Image.open(p['tx']['n']).convert('RGB').resize((int(L * t / 2),) * 2, Image.LANCZOS), (int(ox * L / 2), int(oy * L / 2)))
        fl = p['f'].reshape(-1, 2); un, inv = np.unique(fl, axis=0, return_inverse=True); m = .004 / t; uv = np.stack([(ox + np.clip(vt[un[:, 1], 0], m, 1 - m) * t) / 2, oy + (1 - np.clip(vt[un[:, 1], 1], m, 1 - m)) * t], 1)
        idx = np.full(len(p['v']), -1);
        if i == pr_ and sims: L_ = np.where(p['v'][:, 1] < c.R[0, 1, 3] + tela[1])[0]; idx[L_] = np.arange(len(L_)); sims = (L_, sims[1])
        vs.append(p['v'][un[:, 0]]); ns.append(normales(p['v'], p['f'][..., 0])[un[:, 0]]); us.append(uv); ws.append(p['W'][un[:, 0]]); si.append(idx[un[:, 0]]); capa.append(p['capa'][un[:, 0]] if 'capa' in p else np.full(len(un), 0. if i == len(P) - 1 or (tela and p['n'] == tela[0]) else .4 if 'shoe' in p['n'] else 1. if tela or p['n'] == 'medias' else .3)); fs.append(inv.reshape(-1, 3) + b); b += len(un); print('   ', p['n'], len(p['f']), 'tri', 'uv', *r, list(p['tx']), p['lic'], '|', p['aut'])
    vs, ns, us, ws, si, fs, capa = map(np.concatenate, (vs, ns, us, ws, si, fs, capa)); col.save(SAL / f'{n}.png'); nor.save(SAL / f'{n}_n.png')
    import fast_simplification as fq
    from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components
    cer, pf, nb = [], [], 0; isla = connected_components(coo_matrix((np.ones(len(fs) * 2), (fs[:, :2].T.reshape(-1), fs[:, 1:].T.reshape(-1))), (len(vs),) * 2), directed=False)[1]; tot = len(fs); ini = np.cumsum([0] + [len(p['f']) for p in P])
    for i in range(len(P)):      # de lejos: cada prenda por su lado y cada punto con su propio pedazo de textura
        F = fs[ini[i]:ini[i + 1]]; _, a_, inv = np.unique(np.round(vs[F.reshape(-1)] * 1e5).astype(int), axis=0, return_index=True, return_inverse=True); vv = vs[F.reshape(-1)[a_]]; pv, q = fq.simplify(vv.astype(np.float32), inv.reshape(-1, 3).astype(np.int32), target_reduction=max(0., 1 - 3000 / tot), agg=4)
        cen = cKDTree(vs[F].mean(1)); isf = isla[F[cen.query(pv[q].mean(1))[1], 0]]; out = np.zeros(q.shape, int)
        for z in np.unique(isf):
            mi = np.where(isla == z)[0]; k = isf == z; out[k] = mi[cKDTree(vs[mi]).query(pv[q[k]].reshape(-1, 3))[1]].reshape(-1, 3)
        out = out[(out[:, 0] != out[:, 1]) & (out[:, 1] != out[:, 2]) & (out[:, 0] != out[:, 2])]; u, inv = np.unique(out, return_inverse=True); cer.append(u); pf.append(inv.reshape(-1, 3) + nb); nb += len(u)
    cer, pf = np.concatenate(cer), np.concatenate(pf)
    # glb: el original, con menos piel y dos mallas mas
    b0 = open(base, 'rb').read(); k = struct.unpack('<I', b0[12:16])[0]; B = bytearray(b0[28 + k:])
    def mete(a, tipo, comp, extra=None):
        while len(B) % 4: B.append(0)
        g['bufferViews'].append({'buffer': 0, 'byteOffset': len(B), 'byteLength': a.nbytes}); B.extend(a.tobytes()); d = {'bufferView': len(g['bufferViews']) - 1, 'componentType': comp, 'count': len(a), 'type': tipo}; d.update(extra or {}); g['accessors'].append(d); return len(g['accessors']) - 1
    for k in (0, 1): g['meshes'][k]['primitives'][0]['indices'] = mete(fuera[k].reshape(-1), 'SCALAR', 5125)
    padre = next(q for q in g['nodes'] if any('mesh' in g['nodes'][h] for h in q.get('children', []))) if any(any('mesh' in g['nodes'][h] for h in q.get('children', [])) for q in g['nodes']) else None; mn = [q for q in g['nodes'] if 'mesh' in q][0]
    for k, (sel, tri) in enumerate(((np.arange(len(vs)), fs), (cer, pf))):
        w = ws[sel]; j = np.argsort(-w, 1)[:, :4]; ww = np.take_along_axis(w, j, 1); ww /= ww.sum(1, keepdims=True); pp = vs[sel].astype(np.float32)
        at = {'POSITION': mete(pp, 'VEC3', 5126, {'min': pp.min(0).tolist(), 'max': pp.max(0).tolist()}), 'NORMAL': mete(ns[sel].astype(np.float32), 'VEC3', 5126), 'TEXCOORD_0': mete(us[sel].astype(np.float32), 'VEC2', 5126), 'JOINTS_0': mete(j.astype(np.uint16), 'VEC4', 5123), 'WEIGHTS_0': mete(ww.astype(np.float32), 'VEC4', 5126)}
        at['TEXCOORD_1'] = mete(np.stack([(si[sel] + 1) / 4096., capa[sel]], 1).astype(np.float32), 'VEC2', 5126)
        g['meshes'].append({'name': f'Ropa_LOD{k}', 'primitives': [{'attributes': at, 'indices': mete(tri.reshape(-1).astype(np.uint32), 'SCALAR', 5125)}]}); g['nodes'].append({'name': f'Ropa_LOD{k}', 'mesh': len(g['meshes']) - 1, 'skin': mn['skin']}); (padre['children'] if padre else g['scenes'][0]['nodes']).append(len(g['nodes']) - 1)
    while len(B) % 4: B.append(0)
    g['buffers'][0]['byteLength'] = len(B); js = json.dumps(g, separators=(',', ':')).encode(); js += b' ' * (-len(js) % 4); (SAL / f'{n}.glb').write_bytes(struct.pack('<III', 0x46546C67, 2, 28 + len(js) + len(B)) + struct.pack('<II', len(js), 0x4E4F534A) + js + struct.pack('<II', len(B), 0x004E4942) + bytes(B))
    if sims: guarda(sims, SAL / f'{n}.bin')
    return f"{n}: {len(fs)} triangulos de ropa ({len(pf)} de lejos), piel {[len(q) for q in fuera]}"


if __name__ == '__main__':
    SAL.mkdir(parents=True, exist_ok=True)
    for n in sys.argv[5:] or CONJ: print(hacer(n), flush=True)
