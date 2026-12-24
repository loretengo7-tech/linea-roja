#!/usr/bin/env python3
"""Arboles y arbustos del estilo anime: tronco, corazon macizo y copa de ramilletes con normales de esfera.
Uso: python3 tools/estilo/arboles.py  ->  assets/anime/plantas/{hojas.png,arboles.glb}   (cada uno con su version lejana: <id>_l)
UV: x < 1 hoja; x >= 2 macizo (tronco si y > 0,5). COLOR.r = altura dentro de la copa, COLOR.g = profundidad (0 adentro, 1 afuera)."""
import json, math, os, struct
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))) + '/assets/anime/plantas/'


def hojas():
    n = 2048; rng = np.random.RandomState(4); im = Image.new('L', (n, n), 0); al = Image.new('L', (n, n), 0); d, da = ImageDraw.Draw(im), ImageDraw.Draw(al)
    L = []
    for i in range(230):
        r = math.sqrt(rng.rand()) * .80; a = rng.rand() * math.tau; L.append((rng.rand() * .55 + r * .45, r, a))
    for q, (o, r, a) in enumerate(sorted(L, key=lambda t: -t[0])):      # las de afuera atras, las de adelante mas claras
        x, y = n / 2 + math.cos(a) * r * n / 2 * .94, n / 2 + math.sin(a) * r * n / 2 * .94; t = a + rng.normal(0, 1.1); l = n * rng.uniform(.060, .095); w = l * rng.uniform(.40, .52); p = []
        for k in range(17): u = k / 8; s = 1 if k <= 8 else -1; u = u if k <= 8 else 2 - u; v = math.sin(math.pi * min(u, 1) ** .8) * w * s; p.append((x + math.cos(t) * (u - .5) * 2 * l - math.sin(t) * v, y + math.sin(t) * (u - .5) * 2 * l + math.cos(t) * v))
        c = int(255 * np.clip(.42 + .50 * q / 230 + rng.normal(0, .05), .3, 1)); d.polygon(p, fill=c); da.polygon(p, fill=255)
        d.line((p[0], p[8]), fill=max(c - 22, 0), width=5)
    im = im.resize((512, 512), Image.LANCZOS); al = al.resize((512, 512), Image.LANCZOS); a = np.asarray(im, float); m = np.asarray(al, float) / 255; b = np.asarray(im.filter(ImageFilter.MaxFilter(9)), float); a = np.where(m > .5, a, np.where(b > 0, b, 150))
    Image.fromarray(np.uint8(np.dstack([a, a, a, m * 255]))).save(R + 'hojas.png')


class Malla:
    def __init__(s): s.v, s.n, s.t, s.c, s.f = [], [], [], [], []
    def carta(s, p, nrm, lado, giro, col, abre=.35):
        """Ramillete: cuadro de cara a `nrm`, apenas combado; todas sus normales son las de la bola."""
        nrm = nrm / np.linalg.norm(nrm); up = np.array([0, 1., 0]) if abs(nrm[1]) < .9 else np.array([1., 0, 0]); x = np.cross(up, nrm); x /= np.linalg.norm(x); y = np.cross(nrm, x); a, b = math.cos(giro), math.sin(giro); x, y = x * a + y * b, y * a - x * b; k = len(s.v)
        for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1)): s.v.append(p + (x * i + y * j) * lado / 2); q = nrm + (x * i + y * j) * abre; s.n.append(q / np.linalg.norm(q)); s.t.append(((i + 1) / 2, (1 - j) / 2)); s.c.append(col)
        s.f += [(k, k + 1, k + 2), (k, k + 2, k + 3)]
    def bola(s, c, r, col, lados=6, pisos=3):
        k = len(s.v)
        for i in range(pisos + 1):
            for j in range(lados): a = math.pi * i / pisos; b = math.tau * (j + .5 * (i % 2)) / lados; q = np.array([math.sin(a) * math.cos(b), math.cos(a), math.sin(a) * math.sin(b)]); s.v.append(c + q * r); s.n.append(q); s.t.append((2.5, .2)); s.c.append(col)
        for i in range(pisos):
            for j in range(lados): a, b = k + i * lados + j, k + i * lados + (j + 1) % lados; s.f += [(a, b, b + lados), (a, b + lados, a + lados)]
    def tubo(s, ps, rs, lados):
        k = len(s.v)
        for p, r in zip(ps, rs):
            for j in range(lados): b = math.tau * j / lados; q = np.array([math.cos(b), 0, math.sin(b)]); s.v.append(np.asarray(p) + q * r); s.n.append(q); s.t.append((2.5, .8)); s.c.append((0, 1))
        for i in range(len(ps) - 1):
            for j in range(lados): a, b = k + i * lados + j, k + i * lados + (j + 1) % lados; s.f += [(a, a + lados, b + lados), (a, b + lados, b)]


def fib(n):
    i = np.arange(n) + .5; f = np.arccos(1 - 2 * i / n); t = math.pi * (1 + 5 ** .5) * i; return np.c_[np.sin(f) * np.cos(t), np.cos(f), np.sin(f) * np.sin(t)]


# id: bolas (x, y, z, radio, achatado), tronco alto y radio
FORMAS = {
 'broad_a': ([(0, 8.0, 0, 2.7, .86), (2.3, 6.3, .5, 2.2, .82), (-2.1, 6.5, .9, 2.25, .82), (.3, 6.1, -2.3, 2.1, .82), (-.2, 5.9, 2.4, 2.0, .82), (.2, 9.6, .2, 1.7, .88)], 5.6, .26),
 'broad_b': ([(0, 6.0, 0, 2.4, .80), (2.6, 4.9, -.4, 2.0, .74), (-2.5, 5.1, .5, 2.05, .74), (.5, 4.7, 2.4, 1.9, .74), (-.4, 4.8, -2.4, 1.9, .74)], 4.2, .24),
 'bush_a': ([(0, .95, 0, 1.15, .85), (1.05, .70, .3, .80, .85), (-1.0, .75, -.2, .85, .85), (.1, .65, 1.0, .75, .85)], 0, 0)}


def arbol(id, lejos):
    bolas, alto, grosor = FORMAS[id]; m = Malla(); rng = np.random.RandomState(9); B = [(np.array(b[:3], float), b[3], b[4]) for b in bolas]; cen = np.mean([b[0] for b in B], 0); y0 = min(c[1] - r * k for c, r, k in B); y1 = max(c[1] + r * k for c, r, k in B)
    if alto:
        curva = [(0, 0, 0), (.06, alto * .35, .05), (-.05, alto * .7, .02), (0, alto + .6, 0)]; m.tubo(curva if not lejos else [curva[0], curva[3]], [grosor * 1.5, grosor, grosor * .85, grosor * .5] if not lejos else [grosor * 1.2, grosor * .6], 7 if not lejos else 4)
        if not lejos:
            for c, r, k in B[1:]: a = np.array([0, alto * .62, 0]); m.tubo([a, a + (c - a) * .5 + (0, .15, 0), c], [grosor * .55, grosor * .4, grosor * .2], 5)
    for c, r, k in B:
        e = np.array([1, k, 1]); m.bola(c, r * .74 * e, (np.clip((c[1] - y0) / (y1 - y0), 0, 1) * .6, 0), 7 if not lejos else 5, 4 if not lejos else 3)
        n = int((16 if id != 'bush_a' else 11) * (r / 2.1 if id != 'bush_a' else 1)) if not lejos else 5; lado = r * (1.08 if not lejos else 1.75)
        for q in fib(n):
            q = q + rng.normal(0, .12, 3); q /= np.linalg.norm(q); p = c + q * e * r * (.86 if not lejos else .70)
            if any(np.linalg.norm((p - c2) / np.array([1, k2, 1])) < r2 * .66 for c2, r2, k2 in B if c2 is not c) or (q[1] < -.75): continue      # tapados por otra bola o por debajo
            cara = q + rng.normal(0, .30, 3); nr = q * .75 + (p - cen) / np.linalg.norm(p - cen) * .35; k0 = len(m.n); m.carta(p, cara, lado * rng.uniform(.88, 1.15), rng.rand() * 6.3, (float(np.clip((p[1] - y0) / (y1 - y0), 0, 1)), 1))
            for i in range(4): v = m.n[k0 + i] * .45 + nr; m.n[k0 + i] = v / np.linalg.norm(v)
    return m


def guardar(p, mallas):
    B = bytearray(); j = dict(asset=dict(version='2.0'), scene=0, scenes=[dict(nodes=list(range(len(mallas))))], nodes=[], meshes=[], materials=[dict(name='hoja', doubleSided=True)], accessors=[], bufferViews=[])
    def put(a, kind, ct, tg):
        while len(B) % 4: B.append(0)
        j['bufferViews'].append(dict(buffer=0, byteOffset=len(B), byteLength=a.nbytes, target=tg)); B.extend(a.tobytes()); d = dict(bufferView=len(j['bufferViews']) - 1, componentType=ct, count=len(a), type=kind)
        if kind == 'VEC3': d['min'] = a.min(0).tolist(); d['max'] = a.max(0).tolist()
        j['accessors'].append(d); return len(j['accessors']) - 1
    for id, m in mallas.items():
        c = np.c_[np.array(m.c, 'f4'), np.zeros(len(m.c), 'f4'), np.ones(len(m.c), 'f4')]; f = lambda a: np.ascontiguousarray(a, '<f4')
        at = dict(POSITION=put(f(m.v), 'VEC3', 5126, 34962), NORMAL=put(f(m.n), 'VEC3', 5126, 34962), TEXCOORD_0=put(f(m.t), 'VEC2', 5126, 34962), COLOR_0=put(f(c), 'VEC4', 5126, 34962))
        j['meshes'].append(dict(name=id, primitives=[dict(attributes=at, indices=put(np.array(m.f, '<u4').ravel(), 'SCALAR', 5125, 34963), material=0)])); j['nodes'].append(dict(name=id, mesh=len(j['meshes']) - 1)); print(id, len(m.f), 'tri')
    while len(B) % 4: B.append(0)
    j['buffers'] = [dict(byteLength=len(B))]; h = json.dumps(j, separators=(',', ':')).encode(); h += b' ' * (-len(h) % 4)
    open(p, 'wb').write(b'glTF' + struct.pack('<II', 2, 28 + len(h) + len(B)) + struct.pack('<I', len(h)) + b'JSON' + h + struct.pack('<I', len(B)) + b'BIN\0' + bytes(B))


os.makedirs(R, exist_ok=True); hojas(); guardar(R + 'arboles.glb', {id + s: arbol(id, bool(s)) for id in FORMAS for s in ('', '_l')})
