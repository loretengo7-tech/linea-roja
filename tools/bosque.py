#!/usr/bin/env python3
"""El bosque: arboles, plantas, hongos, troncos, piedras y plantas de agua bajados de Sketchfab (CC BY y CC0, creditos en LICENCIAS.md),
livianos y todos en una sola hoja de textura con un solo material.
Uso: python3 -I tools/bosque.py CARPETA     (CARPETA/<fuente>/m.glb; necesita bpy)   ->  assets/anime/bosque/{bosque.glb,bosque.webp}
COLOR.rgb tiñe la textura; COLOR.a = cuanto lo mueve el viento (0 a 1). Normales de las hojas: las de la copa entera, asi la luz cae en manchas grandes."""
import sys, os, re
import numpy as np
from PIL import Image
AQ = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [AQ, AQ + '/estilo']; ARG = sys.argv[1]; sys.argv = sys.argv[:1] + ['']
import pueblito_modelos as pm
from leer_glb import leer
R = os.path.dirname(AQ) + '/assets/anime/bosque/'
LADO = 2048
# Paginas de la hoja: (fuente, imagen) -> lado, saturacion, luz
PAG = {('pintado', 0): (512, 1.25, 1.7), ('pintado', 1): (512, 1.2, 1.55), ('pintado', 2): (512, 1.25, 1.75), ('pintado', 3): (512, 1.3, 1.6), ('pintado', 5): (512, 1.25, 1.75), ('veg', 0): (512, 1, 1), ('veg', 1): (512, 1, 1),
       ('plantas', 0): (512, 1.25, 1.8), ('pasto', 0): (512, .82, 1.0), ('pack', 0): (512, 1.1, 1.0), ('may', 4): (256, .55, 1.0), ('may', 5): (256, 1.1, 1.05), ('tronco', 0): (256, .70, 1.0), ('musgo', 0): (256, 1.0, 1.55),
       ('loto', 0): (256, 1.0, 1.0), ('loto', 1): (256, 1.0, 1.0), ('loto', 2): (256, 1.0, 1.0)}
PALETA = {'pantano', 'lenos', 'helecho'}      # su textura es una paleta: el color pasa a los vertices
# id: fuente, piezas (expresion sobre "nombre material"), alto en metros (o ancho si es negativo), triangulos (0 = todos), tipo (a: arbol, p: planta, d: duro, r: rama acostada), tinte de las hojas, corrimiento de la textura
D = {
    'sugi': ('veg', r'^Object_(17|18) ', 19.0, 0, 'a', '3f7d4a', None), 'sugi_b': ('veg', r'^Object_(20|21) ', 25.0, 0, 'a', '35734a', None), 'cipres': ('veg', r'^Object_(14|15) ', 14.0, 0, 'a', '55954c', None),
    'haya': ('veg', r'^Object_(46|47) ', 14.5, 0, 'a', '72a63f', None), 'zelkova': ('veg', r'^Object_(43|44) ', 11.0, 0, 'a', '5a9a42', None), 'arbolito': ('veg', r'^Object_(8|9) ', 5.6, 0, 'a', '86b848', None), 'kaki': ('veg', r'^Object_(38|39|41) ', 6.2, 0, 'a', '7fae3e', None),
    'karamatsu': ('pintado', r'^pine_orange_3_', 13.0, 0, 'a', '', None), 'pino_rojo': ('pintado', r'^pine_3_', 13.0, 0, 'a', '', None), 'pino_joven': ('pintado', r'^pine_1_', 7.0, 0, 'a', '', None), 'abeto': ('pintado', r'^spruce_3_', 9.0, 0, 'a', '', None), 'abeto_chico': ('pintado', r'^spruce_1_', 2.4, 0, 'a', '', None),
    'abedul': ('pintado', r'^birch_orange_3_', 11.0, 0, 'a', '', (0, .43)), 'abedul_b': ('pintado', r'^birch__orange_1_', 8.0, 0, 'a', '', (0, .43)), 'abedul_o': ('pintado', r'^birch_orange_2_', 10.0, 0, 'a', '', None),
    'roble_o': ('pintado', r'^oak_orange_1_', 8.5, 0, 'a', '', None),
    'seco': ('pintado', r'^oak_dead_1_', 7.0, 0, 'd', '', None), 'seco_b': ('pintado', r'^birch_dead_', 8.0, 0, 'd', '', None), 'seco_c': ('pintado', r'^pine_dead_2_', 10.0, 0, 'd', '', None),
    'tocon': ('pintado', r'^oak_stump_', .62, 0, 'd', '', None), 'tocon_b': ('pintado', r'^birch_stump_', .45, 0, 'd', '', None), 'tocon_c': ('pintado', r'^srpuce_stump_', .60, 0, 'd', '', None), 'tocon_v': ('may', r'^Circle.004_Wood', 1.15, 200, 'd', '', None),
    'caido': ('pintado', r'^pine_dead_1_', -7.5, 0, 'r', '', None), 'caido_b': ('pintado', r'^spruce_dead_', -5.5, 0, 'r', '', None), 'tronco_musgo': ('tronco', r'.', -3.2, 420, 'd', '', None), 'tronco': ('may', r'^Circle.003_Wood', -2.6, 260, 'd', '', None),
    'rama': ('lenos', r'^SM_WoodLogs_v1_', -1.5, 70, 'd', '', None), 'rama_b': ('lenos', r'^SM_WoodLogs_v3_', -1.3, 120, 'd', '', None), 'rama_c': ('pintado', r'^birch_dead_', -2.2, 0, 'r', '', None), 'lena': ('lenos', r'^SM_WoodLogs_v9_', -1.5, 330, 'd', '', None),
    'roca': ('musgo', r'#0$', -1.0, 0, 'd', '', None), 'roca_b': ('musgo', r'#1$', -1.6, 0, 'd', '', None), 'roca_c': ('musgo', r'#2$', -.8, 0, 'd', '', None), 'roca_d': ('musgo', r'#3$', -1.2, 0, 'd', '', None),
    'canto': ('may', r'^Cube.001_Stones', -.55, 0, 'd', '', None), 'canto_b': ('may', r'^Cube.002_Stones', -.75, 0, 'd', '', None), 'canto_c': ('may', r'^Cube_Stones', -.9, 0, 'd', '', None),
    'mata': ('pintado', r'^bush_', 1.1, 0, 'p', '', None), 'mata_b': ('veg', r'^Object_53 ', 1.7, 0, 'p', '5f8f45', None), 'helecho': ('helecho', r'.', -1.5, 240, 'p', '', None),
    'planta_a': ('plantas', r'^Plants_01_', -1.2, 0, 'p', '', None), 'planta_b': ('plantas', r'^Plants_03_', -1.4, 0, 'p', '', None), 'planta_c': ('plantas', r'^Plants_07_', -1.0, 0, 'p', '', None), 'planta_d': ('plantas', r'^Plants_09_', -.9, 0, 'p', '', None), 'planta_e': ('plantas', r'^Plants_10_', -.8, 0, 'p', '', None),
    'pasto': ('pasto', r'^SM_Grass_03_', -.9, 0, 'p', '', None), 'pasto_b': ('pasto', r'^SM_Grass_08_', -1.1, 0, 'p', '', None), 'pasto_c': ('pasto', r'^SM_Grass_07_', -1.0, 0, 'p', '', None), 'pasto_seco': ('pasto', r'^SM_Grass_09_', -1.1, 0, 'p', '', None),
    'hongo': ('pack', r'^mushroom 1_', .26, 0, 'd', '', None), 'hongos': ('pack', r'^mushroom 2_', -.55, 0, 'd', '', None), 'florcita': ('pack', r'^flower 1_', -.9, 0, 'p', '', None), 'yuyo': ('pack', r'^grass 1_', -.9, 0, 'p', '', None),
    'hojas': ('pintado', r'^leaf_decal_', -2.6, 0, 'p', '', None), 'flores': ('pintado', r'^flower_decal_', -1.5, 0, 'p', '', None),
    'loto': ('loto', r'^Object_(8|12) ', -.55, 0, 'd', '', None), 'loto_hoja': ('loto', r'^Object_4 ', -1.15, 0, 'd', '', None),
    'rana': ('pantano', r'^Object_14 ', .16, 240, 'd', '', None), 'espadana': ('pantano', r'^Object_(26) ', 1.9, 38, 'p', '', None), 'junco': ('pantano', r'^Object_(28) ', 1.6, 34, 'p', '', None)}


def color(h): return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)]) / 255.


def pagina(im, t, sat, luz):
    im = im.convert('RGBA'); a = np.asarray(im.getchannel('A').resize((t, t), Image.LANCZOS), float); q = Image.fromarray(np.asarray(im)[..., :3])
    m = np.asarray(im.getchannel('A'), float)[..., None] / 255; f = np.asarray(im, float)[..., :3]      # sin borde oscuro: el color se corre hacia lo transparente
    if m.min() < .5:
        g, w = f * m, m[..., 0]
        for r in (2, 6, 18, 60):
            from scipy.ndimage import uniform_filter
            gg = np.dstack([uniform_filter(g[..., i], r * 2 + 1) for i in range(3)]); ww = uniform_filter(w, r * 2 + 1)[..., None]; g = np.where(m > .5, f, np.where(ww > 1e-3, gg / np.maximum(ww, 1e-3), g)); w = np.where((m[..., 0] > .5) | (ww[..., 0] > 1e-3), 1., 0.); g = g * w[..., None]
        q = Image.fromarray(np.uint8(np.clip(g, 0, 255)))
    h = np.asarray(q.resize((t, t), Image.LANCZOS), float) / 255; g = h.mean(-1, keepdims=True); h = np.clip(g + (h - g) * sat, 0, 1); h = 1 - (1 - h) ** luz
    return Image.fromarray(np.uint8(np.dstack([h * 255, a])), 'RGBA')


def normales_copa(V, piso):
    lo, hi = V.min(0), V.max(0); c = (lo + hi) / 2; c[1] = lo[1] + (hi[1] - lo[1]) * piso; n = (V - c) / np.maximum(hi - lo, 1e-6); n[:, 1] = n[:, 1] * .8 + .25; return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)


def main():
    os.makedirs(R, exist_ok=True); hoja = Image.new('RGBA', (LADO, LADO), (255, 255, 255, 255)); donde = {}; x = y = alto = 0; src = {}
    for (f, i), (t, sat, luz) in sorted(PAG.items(), key=lambda q: -q[1][0]):
        if f not in src: src[f] = leer(f'{ARG}/{f}/m.glb')
        if x + t > LADO: x = 0; y += alto; alto = 0
        h = pagina(src[f][1][i], t, sat, luz)
        if f == 'veg':      # las hojas venian en blanco liso: a cada una su tono, y manchas grandes de luz
            from scipy.spatial import cKDTree
            r = np.random.RandomState(3); q = r.rand(900 if i == 0 else 500, 2) * t; g = np.stack(np.mgrid[:t, :t], -1).reshape(-1, 2)[:, ::-1]; k = cKDTree(q).query(g)[1]; z = np.array(Image.fromarray(np.uint8(r.rand(7, 7) * 255)).resize((t, t), Image.BICUBIC), float) / 255
            v = np.clip(.66 + .30 * r.rand(len(q))[k].reshape(t, t) + .22 * (z - .5), 0, 1); h = np.array(h); h[..., :3] = (v * 255)[..., None]; h = Image.fromarray(h, 'RGBA')
        hoja.paste(h, (x, y)); donde[f, i] = (x, y, t); x += t; alto = max(alto, t)
    assert y + alto <= LADO - 8, y + alto
    print('hoja usada', y + alto); blanco = 1 - 4 / LADO; sup = []
    for id, (f, pat, medida, n, tipo, tinte, corre) in D.items():
        if f not in src: src[f] = leer(f'{ARG}/{f}/m.glb')
        P, imgs, _, j = src[f]; P = [(f'{q[0]} {j["materials"][q[1]].get("name", "")}#{i}', *q[1:]) for i, q in enumerate(P)]; P = [q for q in P if re.search(pat, q[0])]
        assert P, id; tot = sum(len(q[5]) for q in P); VV, NN, UU, CC = [], [], [], []
        allv = np.concatenate([np.asarray(q[2], float) for q in P]); lo, hi = allv.min(0), allv.max(0)
        for nom, m, V, N, U, T in P:
            V = np.asarray(V, float); T = np.asarray(T); mt = j['materials'][m]; pb = mt.get('pbrMetallicRoughness', {}); t = pb.get('baseColorTexture'); fac = np.array(pb.get('baseColorFactor', [1, 1, 1, 1]), float)[:3]
            U = np.asarray(U if U is not None and len(U) else np.zeros((len(V), 2)), float); C = np.ones((len(V), 4)); im = j['textures'][t['index']]['source'] if t else -1
            hoj = t is not None and mt.get('alphaMode') in ('MASK', 'BLEND') or tipo == 'p'
            if t is None: C[:, :3] = {'Trunk_A': color('6b5040'), 'Trunk_B': color('7a6a5a'), 'Rock': color('7d8088')}.get(mt.get('name', ''), np.clip(fac, 0, 1) ** (1 / 2.2))
            elif f == 'veg': C[:, :3] = color(tinte)
            if id == 'kaki' and mt.get('name') == 'material_0': C[:, :3] = color('ef7d1e')
            if n: v, u, c = pm.simplificar(V, U, C, T, max(12, n * len(T) / tot))
            else: v, u, c = V[T].reshape(-1, 3), U[T].reshape(-1, 2), C[T].reshape(-1, 4)
            if f in PALETA:
                a = np.asarray(imgs[im].convert('RGB'), float) / 255; q = u % 1; c[:, :3] = a[np.minimum((q[:, 1] * a.shape[0]).astype(int), a.shape[0] - 1), np.minimum((q[:, 0] * a.shape[1]).astype(int), a.shape[1] - 1)]
                g = c[:, :3].mean(1, keepdims=True); c[:, :3] = np.clip(g + (c[:, :3] - g) * .9, .04, 1) ** .85; u = np.full_like(u, blanco)
            elif t is None: u = np.full_like(u, blanco)
            else:
                if corre: k = u[:, 0] % 1 * 0 + ((u.reshape(-1, 3, 2).mean(1).repeat(3, 0)[:, 1] % 1) < .6) * (~((u.reshape(-1, 3, 2).mean(1).repeat(3, 0)[:, 0] % 1 > .47) & (u.reshape(-1, 3, 2).mean(1).repeat(3, 0)[:, 0] % 1 < .65))) * (u.reshape(-1, 3, 2).mean(1).repeat(3, 0)[:, 1] % 1 > .17); u = u + np.outer(k, corre)
                px, py, t_ = donde[f, im]; u = u.reshape(-1, 3, 2); u = u - np.floor(u.mean(1, keepdims=True)); u = np.clip(u, .003, .997).reshape(-1, 2); u = (u * t_ + [px, py]) / LADO
            if hoj and tipo == 'a' and f == 'veg':      # y cada ramillete, el suyo
                from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components
                _, w = np.unique(np.round(v, 4), axis=0, return_inverse=True); w = w.ravel(); z = w.reshape(-1, 3); g = connected_components(coo_matrix((np.ones(len(z) * 2), (z[:, [0, 1]].ravel(), z[:, [1, 2]].ravel())), shape=(w.max() + 1,) * 2))[1][w]; q = np.random.RandomState(7).uniform(.80, 1.12, g.max() + 1)[g]; c[:, :3] *= q[:, None]
            if hoj and tipo == 'a': nn = normales_copa(v, .35); al = np.clip((v[:, 1] - lo[1]) / (hi[1] - lo[1]) * .5 + .3, 0, 1); som = .74 + .30 * np.clip((v[:, 1] - lo[1]) / (hi[1] - lo[1]), 0, 1); c[:, :3] = np.clip(c[:, :3] * som[:, None], 0, 1)
            elif tipo == 'p': nn = normales_copa(v, -.6); al = np.clip((v[:, 1] - lo[1]) / max(hi[1] - lo[1], 1e-6), 0, 1)
            else: nn = pm.normales(v); al = np.zeros(len(v))
            c[:, 3] = al; VV.append(v); NN.append(nn); UU.append(u); CC.append(c)
        V, N, U, C = map(np.concatenate, (VV, NN, UU, CC)); M = np.eye(3)
        if tipo == 'r': M = np.array([[0, 1, 0], [-1, 0, 0], [0, 0, 1.]])      # acostado a lo largo de x
        V, N = V @ M.T, N @ M.T
        if id in ('espadana', 'junco'):      # una mata: varias cañas que se abren
            r = np.random.RandomState(len(id)); q = []; h = np.ptp(V[:, 1]); V = V - [(V[:, 0].min() + V[:, 0].max()) / 2, V[:, 1].min(), (V[:, 2].min() + V[:, 2].max()) / 2]
            for k in range(5 if id == 'espadana' else 6):
                a, i, z = r.rand() * 6.28, r.uniform(.03, .16), r.uniform(.62, 1.0); G = np.array([[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]]); v = (V * [1.3, z, 1.3]) @ G.T; v[:, 0] += v[:, 1] * i; b = r.rand() * 6.28; v += np.array([np.cos(b), 0, np.sin(b)]) * h * r.uniform(.03, .13); q.append(v)
            N, U, C = (np.tile(w, (len(q), 1)) for w in (N, U, C)); V = np.concatenate(q)
        lo, hi = V.min(0), V.max(0); e = medida / (hi[1] - lo[1]) if medida > 0 else -medida / max(hi[0] - lo[0], hi[2] - lo[2])
        o = np.array([(lo[0] + hi[0]) / 2, lo[1], (lo[2] + hi[2]) / 2])
        if tipo == 'a':      # el tronco en el centro, no el medio de la copa
            b = V[V[:, 1] < lo[1] + (hi[1] - lo[1]) * .06]; o[[0, 2]] = (b.min(0) + b.max(0))[[0, 2]] / 2
        V = (V - o) * e; sup.append((id, V, N, U, C)); print(f'{id:13} tri {len(V) // 3:5}  {np.ptp(V, 0).round(2).tolist()}')
    pm.guardar(R + 'bosque.glb', sup); hoja.save(R + 'bosque.webp', quality=88, exact=True); print('KB', os.path.getsize(R + 'bosque.glb') // 1024, os.path.getsize(R + 'bosque.webp') // 1024)
main()
