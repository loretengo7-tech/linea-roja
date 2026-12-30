#!/usr/bin/env python3
"""El pelo de Akari, mechon por mechon, con Blender (modulo bpy) y a partir del dibujo del dueño: negro, muy largo, raya apenas corrida y flequillo abierto.

    PYTHONPATH=CARPETA_CON_BPY python3 tools/estilo/pelo_akari.py      # -> assets/anime/pelo_akari.{glb,png,json}

Cada mechon nace en la raya, se apoya en la cabeza a una altura (capas) y despues cae; donde toca hombros o ropa se corre hacia afuera.
Medidas en metros sobre f_marina; se guarda respecto de la articulacion de la cabeza y dividido por su escala, como los demas peinados.
"""
import json, struct
from pathlib import Path
import numpy as np, bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from PIL import Image, ImageFilter
R = Path(__file__).resolve().parents[2] / 'assets/anime'; K = json.loads((R / 'f_marina.json').read_text())['k']; CAB = np.array([0, 1.365, -.0266]); C = np.array([0, 1.462, -.004]); rng = np.random.default_rng(7)
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=str(R / 'f_marina.glb')); m = bpy.data.objects['Body_LOD0'].data
V = np.array([v.co[:] for v in m.vertices]); V = np.stack([V[:, 0], V[:, 2], -V[:, 1]], 1); F = [tuple(p.vertices) for p in m.polygons]; CUERPO = BVHTree.FromPolygons(V.tolist(), F); CRANEO = BVHTree.FromPolygons(V.tolist(), [f for f in F if V[list(f), 1].min() > 1.345])
norma = lambda a: a / (np.linalg.norm(a) + 1e-9)


def craneo(d):
    """Punto del craneo en esa direccion: el mas lejano, para no caer en los ojos."""
    h = CRANEO.ray_cast(Vector(C + d * .3), Vector(-d)); return np.array(h[0]) if h[0] else C + d * .105


def afuera(p, sep):
    """Corre el punto hasta quedar a `sep` por fuera de cabeza, hombros y ropa."""
    for _ in range(3):
        q, n, _, dist = CUERPO.find_nearest(Vector(p)); q, n = np.array(q), np.array(n); s = (p - q) @ n
        if s >= sep or dist > .12 and s > 0: break
        p = q + n * sep if s < 0 else p + norma(p - q) * (sep - dist) if dist < sep else p
        if dist >= sep and s > 0: break
    return p


def camino(fi, capa, fin, y1, raiz_z, abre=0., onda=0., fase=0., n=18, vuelta=0., x0=.010):
    """fi: hacia donde peina (0 adelante, 90 a la izquierda de ella); fin: hasta que altura (grados) sigue apoyado en la cabeza; y1: donde termina la punta."""
    a = np.radians(fi); ho = np.array([np.sin(a), 0, np.cos(a)]); top = np.array([x0, C[1] + .11, raiz_z]); d0 = norma(top - C); d1 = norma(ho * np.cos(np.radians(fin)) + np.array([0, np.sin(np.radians(fin)), 0])); k = 9; pts = []
    w = np.arccos(np.clip(d0 @ d1, -1, 1))
    for i in range(k): t = i / (k - 1); d = norma((np.sin((1 - t) * w) * d0 + np.sin(t * w) * d1) / np.sin(w)); pts.append(craneo(d) + d * (capa * (.55 + .45 * min(1, t * 3)) + .013 * max(d[1], 0) ** 3))
    p = pts[-1]; v = norma(pts[-1] - pts[-2]); L = max(p[1] - y1, .01); paso = L / (n - k) ; lado = np.cross([0, 1, 0], ho)
    for i in range(n - k):
        t = (i + 1) / (n - k); v = norma(v * .45 + (np.array([0, -1., 0]) + ho * (abre + vuelta * t * t)) * .55); p = p + v / max(-v[1], .35) * paso; q = p + lado * np.sin(fase + t * 5.2) * onda * t; q = afuera(q, capa + .003); p = p * .4 + q * .6 if onda else q; pts.append(q)
    P = np.array(pts); P[k - 1:-1] = (P[k - 2:-2] + 2 * P[k - 1:-1] + P[k:]) / 4; return P, k


ALTOS = np.array([1.425, 1.355, 1.285, 1.215, 1.145, 1.075, 1.005]); FIS = np.array([-155, -125, -95, -62, 62, 95, 125, 155, 180.])


def cadenas():
    """Huesos que cuelgan: nueve cadenas alrededor de la cabeza, de la oreja a las puntas."""
    sal = []
    for fi in FIS: P, _ = camino(fi, .012, -4, .99, .045 * np.cos(np.radians(fi)) - .012, abre=.05); o = np.argsort(P[:, 1]); sal.append(np.stack([np.interp(ALTOS, P[o, 1], P[o, e]) for e in range(3)], 1)); sal[-1][:, 1] = ALTOS
    return np.array(sal)


def pesos(v, fi):
    """Hueso 0: la cabeza. Despues 1 + cadena * 6 + tramo. Cada mechon sigue a las dos cadenas mas cercanas a su lado."""
    d = np.abs((FIS - fi + 180) % 360 - 180); a, b = np.argsort(d)[:2]; wb = d[a] / (d[a] + d[b] + 1e-9) if d[a] < 60 else 0; J, W = np.zeros((len(v), 4), int), np.zeros((len(v), 4)); s = np.interp(-v[:, 1], -ALTOS, np.arange(7.)); i = np.minimum(s.astype(int), 5); fr = s - i; sube = np.clip(.5 - fr, 0, .5)
    for j, (c, w) in enumerate(((a, 1 - wb), (b, wb))): J[:, j * 2] = 1 + c * 6 + i; W[:, j * 2] = w * (1 - sube); J[:, j * 2 + 1] = np.where(i > 0, c * 6 + i, 0); W[:, j * 2 + 1] = w * sube
    q = (v[:, 1] >= ALTOS[0]) | (abs((fi + 180) % 360 - 180) < 50); J[q] = 0; W[q] = [1, 0, 0, 0]; return J, W


def mechon(P, k, ancho, grueso=.22, u0=0., punta=1.35, torsion=0.):
    n = len(P); T = np.gradient(P, axis=0); s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; t = s / s[-1]; an = ancho * np.clip(.45 + t * 3.2, 0, 1) * (1 - np.clip((t - .35) / .65, 0, 1) ** punta); an[-1] = 0; vs, ns, uv = [], [], []
    for i in range(n):
        ta = norma(T[i]); r = P[i] - np.array([C[0], min(P[i][1], C[1]) if P[i][1] < C[1] else C[1], C[2]]); no = norma(r - ta * (r @ ta)); la = np.cross(ta, no); g = torsion * t[i]; la, no = la * np.cos(g) + no * np.sin(g), no * np.cos(g) - la * np.sin(g)
        for x in (-1, -.45, .45, 1): h = (1 - x * x) * grueso * an[i]; vs.append(P[i] + la * an[i] * .5 * x + no * h); ns.append(norma(no + la * x * .55)); uv.append([u0 + (x * .5 + .5) * .118 + .003, (.5 * i / (k - 1)) if i < k else .5 + .5 * (s[i] - s[k - 1]) / (s[-1] - s[k - 1])])
    f = [q for i in range(n - 1) for j in range(3) for a in [i * 4 + j] for q in ((a, a + 1, a + 5), (a, a + 5, a + 4))]; return np.array(vs), np.array(ns), np.array(uv), np.array(f)


def peinado(lejos=False):
    M = []; n = 11 if lejos else 18; e = lambda a, b: rng.uniform(a, b)
    def suma(fi, capa, fin, y1, ancho, rz, **kw):
        g = {q: kw.pop(q) for q in ('grueso', 'punta', 'torsion') if q in kw}; P, k = camino(fi, capa, fin, y1, rz, n=max(n, 11), **kw); m_ = mechon(P, k, ancho, u0=rng.integers(8) / 8, **g); M.append(m_ + pesos(m_[0], fi))
    rz = lambda fi: .045 * np.cos(np.radians(fi)) - .012
    for fi in np.arange(78, 283, 13 if lejos else 11.5): suma(fi, .007, -12, e(1.03, 1.08), .052, rz(fi), abre=.05)                                    # de abajo: tapa la nuca
    if not lejos:
        for fi in np.arange(72, 290, 9.4): f = fi + e(-3, 3); suma(f, .015 + e(0, .004), -4, e(.965, 1.05), e(.030, .044), rz(fi), abre=e(.05, .11), onda=e(.004, .011), fase=e(0, 6), vuelta=e(-.05, .12))      # de arriba
        for fi in (98, 128, 152, 214, 238, 262): suma(fi + e(-5, 5), .021, 0, e(.95, 1.02), .021, rz(fi), abre=e(.06, .11), onda=.014, fase=e(0, 6), vuelta=.12, punta=2.2)      # sueltos
    for s in (-1, 1):
        for fi, y1, an, ca in ((70, 1.06, .036, .012), (60, 1.13, .030, .015), (52, 1.23, .022, .017)): suma(s * fi, ca, 6, y1, an, .03, abre=.05, onda=.006, fase=s, vuelta=.03)      # los largos que enmarcan la cara y caen adelante
        for fi, y1, an in ((46, 1.335, .017), (76, 1.02, .018)): suma(s * fi, .020, 8, y1, an, .03, abre=.05, onda=.009, fase=s * 2, vuelta=.05, punta=2)
    for fi, y1, an, ca in ((-41, 1.392, .031, .015), (-30, 1.418, .032, .017), (-19, 1.428, .031, .019), (-9, 1.424, .027, .021), (0, 1.408, .020, .023), (13, 1.446, .024, .019), (24, 1.432, .032, .018), (34, 1.412, .032, .016), (43, 1.385, .029, .015)): suma(fi, ca, 27, y1, an, .040, abre=.035, vuelta=-.05, x0=.014, punta=1.8, grueso=.28)      # flequillo
    for fi in (-36, -24, -13, 6, 19, 30): suma(fi, .010, 27, 1.442 + e(-.006, .012), .036, .040, abre=.02, x0=.014, punta=2.2)      # flequillo de abajo
    o, A = 0, [[], [], [], [], [], []]
    for v, nn, u, f, J, W in M: A[4].append(J); A[5].append(W); A[0].append(v); A[1].append(nn); A[2].append(u); A[3].append(f + o); o += len(v)
    v, nn, u, f, J, W = map(np.concatenate, A); return (v - CAB) / K, nn, u, f, J, W


def textura():
    """Ocho tiras: hebras finas, raiz y punta mas oscuras y la banda de brillo en zigzag."""
    r = np.random.default_rng(3); n = 512; y, x = np.mgrid[0:n, 0:n] / n; h = np.zeros(n)
    for a, k in ((.10, 40), (.07, 90), (.05, 200)): h += a * np.interp(np.arange(n), np.linspace(0, n, k), r.uniform(-1, 1, k))
    u = (x * 8) % 1; L = .55 + h[None] * .75 + .07 * np.sin(u * np.pi); L *= .74 + .26 * np.clip(y / .12, 0, 1); L *= 1 - .26 * np.clip((y - .72) / .28, 0, 1)
    z = np.interp(np.arange(n), np.linspace(0, n, 49), r.uniform(-.045, .045, 49))[None]; b = np.exp(-(((y - .30 - z) / .042) ** 2) ** 1.6); L = L + b * (.50 + h[None]); b2 = np.exp(-(((y - .66 - z * .8) / .03) ** 2)); L = L + b2 * .10
    L *= 1 - .45 * np.clip(1 - np.minimum(u, 1 - u) / .07, 0, 1); im = np.stack([L * .97, L * .98, L * 1.06, np.ones_like(L)], 2); Image.fromarray((im.clip(0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(.6)).save(R / 'pelo_akari.png', optimize=True)


def glb(mallas):
    b = bytearray(); vis, acs, ms = [], [], []
    def mete(a, tipo, ct, obj, **x):
        while len(b) % 4: b.append(0)
        vis.append({'buffer': 0, 'byteOffset': len(b), 'byteLength': a.nbytes, 'target': obj}); b.extend(a.tobytes()); acs.append({'bufferView': len(vis) - 1, 'componentType': ct, 'count': len(a) if a.ndim > 1 else a.size, 'type': tipo, **x}); return len(acs) - 1
    for i, (v, n, u, f, J, W) in enumerate(mallas):
        v = v.astype('<f4'); col = np.tile(np.array([32768, 0, 0, 65535], '<u2'), (len(v), 1)); at = {'POSITION': mete(v, 'VEC3', 5126, 34962, min=v.min(0).tolist(), max=v.max(0).tolist()), 'NORMAL': mete(n.astype('<f4'), 'VEC3', 5126, 34962), 'TEXCOORD_0': mete(u.astype('<f4'), 'VEC2', 5126, 34962), 'COLOR_0': mete(col, 'VEC4', 5123, 34962, normalized=True), 'JOINTS_0': mete(J.astype('<u2'), 'VEC4', 5123, 34962), 'WEIGHTS_0': mete((W / W.sum(1, keepdims=True)).astype('<f4'), 'VEC4', 5126, 34962)}
        ms.append({'name': f'Hair_LOD{i}', 'primitives': [{'attributes': at, 'indices': mete(f.astype('<u4').reshape(-1), 'SCALAR', 5125, 34963), 'material': 0}]})
    while len(b) % 4: b.append(0)
    j = json.dumps({'asset': {'version': '2.0', 'generator': 'pelo_akari.py'}, 'scene': 0, 'scenes': [{'nodes': [0, 1]}], 'nodes': [{'mesh': i, 'name': f'Hair_LOD{i}'} for i in range(2)], 'meshes': ms, 'materials': [{'name': 'P_hero', 'doubleSided': True, 'pbrMetallicRoughness': {'metallicFactor': 0, 'roughnessFactor': .5}}], 'accessors': acs, 'bufferViews': vis, 'buffers': [{'byteLength': len(b)}]}).encode(); j += b' ' * (-len(j) % 4)
    (R / 'pelo_akari.glb').write_bytes(struct.pack('<III', 0x46546C67, 2, 28 + len(j) + len(b)) + struct.pack('<II', len(j), 0x4E4F534A) + j + struct.pack('<II', len(b), 0x004E4942) + bytes(b))


a, z = peinado(), peinado(True); glb([a, z]); textura(); (R / 'pelo_akari.json').write_text(json.dumps({'ref': [.40, .405, .435], 'top': float(a[0][:, 1].max()), 'cadenas': ((cadenas() - CAB) / K).round(4).tolist()})); print('triangulos', len(a[3]), len(z[3]), 'medidas', a[0].min(0).round(2), a[0].max(0).round(2))
