#!/usr/bin/env python3
"""Arboles del estilo realista: troncos y ramas de modelos libres (CC BY, creditos en LICENCIAS.md) con hojas, flores de cerezo y arces de fotos.
Uso: python3 -I tools/arboles_real.py CARPETA   (CARPETA/<fuente>/m.glb; necesita bpy)  ->  assets/real/{arboles.glb,arboles.webp}
Cada especie sale dos veces: `id` (cerca) y `id_l` (lejos: menos ramilletes, mas grandes). COLOR.rgb = tinte por la sombra de adentro de la copa,
COLOR.a = viento (0 = tronco: su textura se repite y la UV lleva +10)."""
import sys, os
import numpy as np
from PIL import Image, ImageEnhance
AQ = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [AQ, AQ + '/estilo']; ARG = sys.argv[1]; sys.argv = sys.argv[:1] + ['']
import pueblito_modelos as pm
from leer_glb import leer
R = os.path.dirname(AQ) + '/assets/real/'; W, H = 2048, 1536
src = {}
def F(f):
    if f not in src: src[f] = leer(f'{ARG}/{f}/m.glb')
    return src[f]
def im(f, i): return F(f)[1][i].convert('RGBA')


def ramillete(foto, forma, n, tam, semilla):
    """Muchas ramitas fotografiadas, unas sobre otras, dentro de la silueta de una rama grande."""
    r = np.random.RandomState(semilla); T = 512; m = np.asarray(forma.resize((T, T)).getchannel('A')) > 128; Y, X = np.nonzero(m); o = Image.new('RGBA', (T, T), (0, 0, 0, 0))
    for k in range(n):
        q = r.randint(len(X)); s = int(tam * r.uniform(.7, 1.15)); g = foto.resize((s, max(int(s * foto.height / foto.width), 1)), Image.LANCZOS).rotate(r.uniform(0, 360), expand=True, resample=Image.BICUBIC)
        a = g.getchannel('A'); g = ImageEnhance.Brightness(g.convert('RGB')).enhance(.55 + .50 * k / n); g.putalpha(a); o.alpha_composite(g, (int(np.clip(X[q] - g.width / 2, 0, max(T - g.width, 0))), int(np.clip(Y[q] - g.height / 2, 0, max(T - g.height, 0)))))
    return o


def sangrar(h):      # el color se corre hacia lo transparente: sin borde oscuro
    from scipy.ndimage import distance_transform_edt
    a = np.asarray(h); i = distance_transform_edt(a[..., 3] < 140, return_distances=False, return_indices=True); return Image.fromarray(np.dstack([a[..., :3][i[0], i[1]], a[..., 3]]), 'RGBA')


def hoja():
    v = im('coni', 2); arc = im('arce', 0); arc = np.array(arc.crop((456, 512, 1024, 1024))); arc[(arc[..., :3].max(-1) < 70) | (arc[..., 0] < arc[..., 1] * 1.25), 3] = 0; arc = Image.fromarray(arc, 'RGBA');      # solo la ramita: afuera, retazos de corteza
    O = Image.new('RGBA', (W, H), (128, 128, 128, 255)); g = np.asarray(v, float).copy(); l = g[..., :3] @ [.3, .55, .15]; l = np.clip(l / np.percentile(l[g[..., 3] > 128], 92), 0, 1.1) ** .85 * 215; g[..., :3] = l[..., None] * [1, 1, .97]
    C = {'verde': (v, 0, 0, 1024), 'sakura': (ramillete(im('sak', 1).crop(im('sak', 1).getchannel('A').getbbox()), v, 62, 104, 1), 1024, 0, 512), 'momiji': (ramillete(arc.crop(arc.getchannel('A').getbbox()), v, 34, 140, 2), 1536, 0, 512), 'neutro': (Image.fromarray(np.uint8(np.clip(g, 0, 255)), 'RGBA'), 1024, 512, 512), 'aguja': (im('abeto', 3), 1536, 512, 512)}
    for q, x, y, t in C.values(): O.paste(sangrar(q.resize((t, t), Image.LANCZOS)), (x, y))
    for k, q in enumerate((im('coni', 0), im('abeto', 0), im('sak', 0))): q = q.convert('RGB').resize((512, 512), Image.LANCZOS); O.paste(q, (k * 512, 1024))
    return O


CEL = {'verde': (0, 0, 1024), 'sakura': (1024, 0, 512), 'momiji': (1536, 0, 512), 'neutro': (1024, 512, 512), 'aguja': (1536, 512, 512)}
# id: (fuente, pieza del tronco, pieza de las hojas), celda, corteza, alto, ancho (factor), tinte, triangulos del tronco
A, B, Cc, D_, E, P = ('coni', 2, 3), ('coni', 6, 7), ('coni', 4, 5), ('coni', 0, 1), ('abeto', 4, 5), ('abeto', 11, 12)
IDS = {'broad_a': (A, 'verde', 0, 11.0, 1.15, '', 700), 'broad_b': (A, 'verde', 0, 8.6, 1.5, 'e8f0c8', 700), 'haya': (A, 'neutro', 0, 14.5, 1.0, '7f9a4c', 700), 'zelkova': (A, 'neutro', 0, 11.0, 1.4, '6d8a45', 700), 'arbolito': (Cc, 'neutro', 0, 5.6, 1.0, '8ea254', 420),
       'kaki': (Cc, 'neutro', 0, 6.2, 1.1, 'a58c3a', 420), 'sakura': (A, 'sakura', 2, 8.2, 1.85, '', 900), 'momiji': (A, 'momiji', 2, 7.0, 1.65, '', 900), 'ginkgo': (D_, 'neutro', 0, 12.0, 1.0, 'e0b02c', 600), 'abedul': (D_, 'neutro', 0, 11.0, 1.0, 'b9a03c', 500), 'abedul_b': (Cc, 'neutro', 0, 8.0, .9, 'a8a445', 420),
       'abedul_o': (D_, 'neutro', 0, 10.0, .9, 'c28a34', 500), 'roble_o': (A, 'neutro', 0, 8.5, 1.4, 'b0722e', 700), 'bush_a': (Cc, 'verde', 0, 2.6, 1.6, '', 160), 'pine_a': (E, 'aguja', 1, 13.0, .95, '', 500), 'pine_b': (P, 'aguja', 1, 18.0, .85, '', 500),
       'sugi': (E, 'aguja', 1, 19.0, .72, 'c8d0b8', 500), 'sugi_b': (P, 'aguja', 1, 25.0, .66, 'b4c4b0', 500), 'cipres': (P, 'aguja', 1, 14.0, .74, 'd6dcb0', 500), 'karamatsu': (E, 'aguja', 1, 13.0, .9, 'e0c880', 500), 'pino_rojo': (E, 'aguja', 1, 13.0, 1.0, 'dfe6c8', 500), 'pino_joven': (P, 'aguja', 1, 7.0, 1.0, 'e4ecc4', 300), 'abeto': (E, 'aguja', 1, 9.0, 1.05, '', 400)}


def main():
    os.makedirs(R, exist_ok=True); O = hoja(); O.save(R + 'arboles.webp', quality=90, exact=True); O.convert('RGB').save(ARG + '/hoja.jpg'); sup = []
    for id, ((f, it, ih), cel, cor, alto, ancho, tinte, ntr) in IDS.items():
        Q = F(f)[0]; tV, tU, tT = (np.asarray(Q[it][k], float if k < 5 else int) for k in (2, 4, 5)); hV, hU, hT = (np.asarray(Q[ih][k], float if k < 5 else int) for k in (2, 4, 5))
        lo, hi = tV.min(0), np.maximum(tV.max(0), hV.max(0)); base = tV[tV[:, 1] < lo[1] + (hi[1] - lo[1]) * .05]; o = np.array([(base[:, 0].min() + base[:, 0].max()) / 2, lo[1], (base[:, 2].min() + base[:, 2].max()) / 2]); e = alto / (hi[1] - lo[1]); E3 = np.array([e * ancho, e, e * ancho]); t = np.array([int(tinte[i:i + 2], 16) for i in (0, 2, 4)]) / 255 if tinte else np.ones(3)
        px, py, l = CEL[cel]; _, k, w = np.unique(np.round(tV / np.ptp(tV) * 4e3).astype(int), axis=0, return_index=True, return_inverse=True); w = w.ravel(); tT = w[tT]; tT = tT[(tT[:, 0] != tT[:, 1]) & (tT[:, 1] != tT[:, 2]) & (tT[:, 0] != tT[:, 2])]; tV, tU = tV[k], tU[k]      # vertices soldados: si no, no se deja aligerar
        from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components
        def partes(T, n): return connected_components(coo_matrix((np.ones(len(T) * 2), (T[:, [0, 1]].ravel(), T[:, [1, 2]].ravel())), shape=(n, n)))[1][T[:, 0]]
        q = partes(tT, len(tV)); largo = np.array([np.linalg.norm(np.ptp(tV[tT[q == i]].reshape(-1, 3), 0)) if (q == i).any() else 0 for i in range(q.max() + 1)]); orden = np.argsort(-largo)      # ramas de la mas larga a la mas corta
        for suf in ('', '_l'):
            tT_ = tT[np.isin(q, orden[:26 if not suf else 5])]
            v, u, c = pm.simplificar(tV, tU, np.ones((len(tV), 4)), tT_, ntr if not suf else 70); v = (v - o) * E3; n = pm.normales(v); c = np.ones((len(v), 4)); c[:, 3] = 0; u = np.stack([u[:, 0] + 10 + 4 * cor - np.floor(u[:, 0].min()) * 0, u[:, 1]], 1)
            u[:, 0] = 10 + 20 * cor + np.mod(u.reshape(-1, 3, 2)[:, :, 0] - np.floor(u.reshape(-1, 3, 2)[:, :1, 0]), 8).ravel()
            h, hu = (hV[hT].reshape(-1, 3) - o) * E3, hU[hT].reshape(-1, 2)
            if suf or (f == 'coni' and ih == 7):      # se queda una parte de los ramilletes y crecen para tapar lo mismo
                g = partes(hT, len(hV)); ng = g.max() + 1; k = .26 if suf else .56; si = np.random.RandomState(5).rand(ng) < k; g3 = g.repeat(3); cen = np.zeros((ng, 3)); np.add.at(cen, g3, h); cen /= np.maximum(np.bincount(g3, minlength=ng), 1)[:, None]
                h = cen[g3] + (h - cen[g3]) * (min(k ** -.42, 1.7) if suf else 1.08); h, hu = h[si[g3]], hu[si[g3]]
            if f == 'coni' and id != 'bush_a':      # tronco a la vista: la copa arranca mas arriba
                sube = lambda y: np.where(y < .1 * alto, y * 2.9, .29 * alto + (y - .1 * alto) * .79); v[:, 1] = sube(v[:, 1]); h[:, 1] = sube(h[:, 1])
            hu = hu.reshape(-1, 3, 2); hu = np.clip(hu - np.floor(hu.mean(1, keepdims=True)), .004, .996).reshape(-1, 2); hu = (hu * l + [px, py]) / [W, H]
            a, b = h.min(0), h.max(0); m = (a + b) / 2; m[1] = a[1] + (b[1] - a[1]) * .38; d = (h - m) / ((b - a) / 2); r = np.linalg.norm(d, axis=1, keepdims=True); nn = d / np.maximum(r, 1e-6); nn[:, 1] = nn[:, 1] * .8 + .28; nn /= np.linalg.norm(nn, axis=1, keepdims=True)
            som = np.clip(.42 + .50 * r[:, 0] + .16 * d[:, 1], .34, 1.0); hc = np.concatenate([np.clip(som[:, None] * t, 0, 1), np.clip(h[:, 1:2] / alto * .5 + .35, .1, 1)], 1)
            sup.append((id + suf, np.concatenate([v, h]), np.concatenate([n, nn]), np.concatenate([u, hu]), np.concatenate([c, hc]))); print(f'{id + suf:12} tri {(len(v) + len(h)) // 3:5}', np.ptp(np.concatenate([v, h]), 0).round(1).tolist())
    pm.guardar(R + 'arboles.glb', sup); print('KB', os.path.getsize(R + 'arboles.glb') // 1024, os.path.getsize(R + 'arboles.webp') // 1024)
main()
