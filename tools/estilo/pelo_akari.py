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


FLE = np.array([-34, -17, 0, 17, 34.]); ALTF = np.array([1.478, 1.450, 1.418, 1.385])      # el flequillo cuelga de cadenas propias, cortas


def cadenas():
    """Huesos que cuelgan: nueve cadenas alrededor de la cabeza, de la oreja a las puntas."""
    sal = []
    for fi in FIS: P, _ = camino(fi, .012, -4, .99, .045 * np.cos(np.radians(fi)) - .012, abre=.05); o = np.argsort(P[:, 1]); sal.append(np.stack([np.interp(ALTOS, P[o, 1], P[o, e]) for e in range(3)], 1)); sal[-1][:, 1] = ALTOS
    for fi in FLE: P, _ = camino(fi, .017, 27, 1.38, .040, abre=.035, x0=.014); o = np.argsort(P[:, 1]); sal.append(np.stack([np.interp(ALTF, P[o, 1], P[o, e]) for e in range(3)], 1)); sal[-1][:, 1] = ALTF
    return sal


def pesos(v, fi):
    """Hueso 0: la cabeza; despues las cadenas largas (6 huesos) y las del flequillo (3). Cada mechon sigue a las dos cadenas mas cercanas a su lado."""
    corto = abs((fi + 180) % 360 - 180) < 50; F, A, nb, b0 = (FLE, ALTF, 3, 1 + len(FIS) * 6) if corto else (FIS, ALTOS, 6, 1); d = np.abs((F - fi + 180) % 360 - 180); a, b = np.argsort(d)[:2]; wb = d[a] / (d[a] + d[b] + 1e-9) if d[a] < 60 else 0
    J, W = np.zeros((len(v), 4), int), np.zeros((len(v), 4)); s = np.interp(-v[:, 1], -A, np.arange(nb + 1.)); i = np.minimum(s.astype(int), nb - 1); sube = np.clip(.5 - (s - i), 0, .5)
    for j, (c, w) in enumerate(((a, 1 - wb), (b, wb))): J[:, j * 2] = b0 + c * nb + i; W[:, j * 2] = w * (1 - sube); J[:, j * 2 + 1] = np.where(i > 0, b0 + c * nb + i - 1, 0); W[:, j * 2 + 1] = w * sube
    q = v[:, 1] >= A[0]; J[q] = 0; W[q] = [1, 0, 0, 0]; return J, W


XS = (-1, -.6, 0, .6, 1)


def mechon(P, k, ancho, grueso=.22, u0=0., punta=1.35, torsion=0.):
    n = len(P); T = np.gradient(P, axis=0); s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; t = s / s[-1]; an = ancho * np.clip(.42 + t * 1.9, 0, 1) * (1 - np.clip((t - .45) / .55, 0, 1) ** punta); an[-1] = 0; vs, ns, uv = [], [], []
    for i in range(n):
        ta = norma(T[i]); r = P[i] - np.array([C[0], min(P[i][1], C[1]) if P[i][1] < C[1] else C[1], C[2]]); no = norma(r - ta * (r @ ta)); la = np.cross(ta, no); g = torsion * t[i]; la, no = la * np.cos(g) + no * np.sin(g), no * np.cos(g) - la * np.sin(g)
        for x in XS: h = (1 - x * x) * grueso * an[i]; vs.append(P[i] + la * an[i] * .5 * x + no * h); ns.append(norma(no * .8 + la * x * .45 + norma(np.array([r[0], .25 * r[1], r[2]])) * .7)); uv.append([u0 + (x * .5 + .5) * .119 + .003, (.5 * i / (k - 1)) if i < k else .5 + .5 * (s[i] - s[k - 1]) / (s[-1] - s[k - 1])])
    f = [q for i in range(n - 1) for j in range(len(XS) - 1) for a in [i * len(XS) + j] for q in ((a, a + 1, a + len(XS) + 1), (a, a + len(XS) + 1, a + len(XS)))]; return np.array(vs), np.array(ns), np.array(uv), np.array(f)


def peinado(lejos=False):
    """Pocos mechones, anchos y con la punta partida en dos o tres, como se dibuja el pelo: no hebras sueltas."""
    global XS
    XS = (-1, 0, 1) if lejos else (-1, -.6, 0, .6, 1); M = []; n = 11 if lejos else 17; e = lambda a, b: rng.uniform(a, b)
    def suma(fi, capa, fin, y1, ancho, rz, **kw):
        g = {q: kw.pop(q) for q in ('grueso', 'punta', 'torsion') if q in kw}; P, k = camino(fi, capa, fin, y1, rz, n=max(n, 11), **kw); m_ = mechon(P, k, ancho, u0=rng.integers(8) / 8, **g); M.append(m_ + pesos(m_[0], fi))
    def racimo(fi, capa, fin, y1, ancho, rz, hijos, **kw):
        """Un mechon grande y las puntas que se le abren a los costados."""
        suma(fi, capa, fin, y1, ancho, rz, **kw)
        for df, dy, k in (() if lejos else hijos): q = dict(kw); q['abre'] = kw.get('abre', 0) + .010; q['vuelta'] = kw.get('vuelta', 0) + .03; q['punta'] = 2.5; suma(fi + df, capa + .004, fin, y1 + dy, ancho * max(k, .52), rz, **q)
    rz = lambda fi: .045 * np.cos(np.radians(fi)) - .012
    for fi in np.arange(80, 281, 20 if lejos else 16.6): suma(fi, .006, -12, e(1.03, 1.07), .088, rz(fi), abre=.05, grueso=.12, punta=2.6)      # de abajo: tapa la nuca sin huecos
    for i, fi in enumerate(np.arange(84, 277, 19.2)): racimo(fi, .015 + .004 * (i % 2), -4, .955 + .055 * (i % 2) + e(-.01, .01), .072, rz(fi), ((-6, .07, .38), (6.5, .035, .34)), abre=.045 if min(fi, 360 - fi) < 115 else .07, onda=.013, fase=i * 1.9, vuelta=.0, punta=1.7, grueso=.17)
    for s in (-1, 1):      # los que enmarcan la cara y caen adelante
        racimo(s * 68, .015, 4, 1.03, .062, .03, ((s * 5, .05, .36), (-s * 4, .09, .34)), abre=.055, onda=.012, fase=s * 1.2, vuelta=.03, punta=1.6, grueso=.2); racimo(s * 56, .020, 6, 1.155, .044, .03, ((-s * 4, .045, .42),), abre=.045, onda=.010, fase=s * 2.2, vuelta=-.03, punta=1.6, grueso=.24); suma(s * 47, .020, 10, 1.335, .024, .034, abre=.030, vuelta=-.02, punta=1.8, grueso=.28)
    for fi, y1, an, ca, vu in ((-41, 1.392, .034, .016, .0), (-25, 1.430, .042, .019, -.04), (-9, 1.436, .040, .021, -.06), (15, 1.446, .042, .019, .08), (31, 1.422, .042, .017, .12)): suma(fi, ca, 27, y1, an, .040, abre=.035, vuelta=vu, x0=.014, punta=2.1, grueso=.24)      # flequillo en bloques, abierto hacia su izquierda
    if not lejos:
        for fi, y1, an, ca in ((-33, 1.402, .013, .021), (-17, 1.416, .013, .023), (2, 1.400, .013, .024), (23, 1.418, .013, .022)): suma(fi, ca, 27, y1, an, .040, abre=.04, vuelta=.04, x0=.014, punta=1.7, grueso=.3)      # puntas finas entre bloque y bloque
    for fi in (-40, -26, -12, 2, 16, 30, 42): suma(fi, .009, 27, 1.452 + e(-.004, .008), .044, .040, abre=.02, x0=.014, punta=3)      # de abajo
    o, A = 0, [[], [], [], [], [], []]
    for v, nn, u, f, J, W in M: A[4].append(J); A[5].append(W); A[0].append(v); A[1].append(nn); A[2].append(u); A[3].append(f + o); o += len(v)
    v, nn, u, f, J, W = map(np.concatenate, A); return (v - CAB) / K, nn, u, f, J, W


def textura():
    """Ocho tiras pintadas a mano alzada: color plano, borde de tinta, unas pocas lineas largas y una banda de brillo de borde neto."""
    r = np.random.default_rng(11); n = 1024; y, x = np.mgrid[0:n, 0:n] / n; u = (x * 8) % 1; ti = (x * 8).astype(int); L = np.full((n, n), .52); L += .10 * np.sin(u * np.pi); B = np.zeros((n, n))
    for t in range(8):
        for _ in range(6): c, a, f, g, h = r.uniform(.12, .88), r.uniform(.01, .05), r.uniform(0, 6), r.uniform(.006, .020), r.uniform(-.30, .20); y0, y1 = r.uniform(0, .45), r.uniform(.6, 1.05); w = g * np.clip(np.sin(np.clip((y - y0) / (y1 - y0), 0, 1) * np.pi), 0, 1) ** .6 + 1e-5; L += (ti == t) * h * np.clip(1.4 - np.abs(u - c - a * np.sin(y * 4 + f)) / w * 1.4, 0, 1) * (w > .001)
        z = np.interp(np.arange(n), np.linspace(n * t / 8, n * (t + 1) / 8, 8), r.uniform(-.040, .040, 8)); alto = .032 + .020 * np.interp(np.arange(n), np.linspace(n * t / 8, n * (t + 1) / 8, 8), r.uniform(-1, 1, 8)); d = np.abs(y - .315 - z[None]) / alto[None]; B += (ti == t) * np.clip((1 - d) * 5, 0, 1) * np.clip(np.minimum(u, 1 - u) / .10, 0, 1) * (.75 + .25 * np.sin(u * 40 + t))
    L *= .78 + .22 * np.clip(y / .16, 0, 1); L *= 1 + .12 * np.clip((y - .75) / .25, 0, 1); L += .55 * np.exp(-((u - .13) / .035) ** 2) * np.clip((y - .2) / .2, 0, 1); L *= 1 - .75 * np.clip(1 - np.minimum(u, 1 - u) / .075, 0, 1); im = np.stack([L * .97, L * .98, L * 1.07, 1 - .9 * B], 2)      # la transparencia guarda el brillo; Image.fromarray((im.clip(0, 1) * 255).astype(np.uint8)).resize((512, 512), Image.LANCZOS).save(R / 'pelo_akari.png', optimize=True)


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


a, z = peinado(), peinado(True); glb([a, z]); textura(); (R / 'pelo_akari.json').write_text(json.dumps({'laca': [.50, .46, .66], 'ref': [.29, .293, .32], 'top': float(a[0][:, 1].max()), 'cadenas': [((c - CAB) / K).round(4).tolist() for c in cadenas()]})); print('triangulos', len(a[3]), len(z[3]), 'medidas', a[0].min(0).round(2), a[0].max(0).round(2))
