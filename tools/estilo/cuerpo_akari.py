#!/usr/bin/env python3
"""El cuerpo de Akari: el de f_marina con anatomia de verdad (cintura, cadera, muslos, rodillas y pantorrillas) en vez de recto y plano.

    python3 tools/estilo/cuerpo_akari.py      # -> assets/anime/ropa/f_silueta.{glb,png} y _n.png

Se mueven los puntos con un campo suave: cuerpo y ropa se corren juntos y en orden, asi nada atraviesa nada. Huesos, pesos y dibujo no cambian.
La pollera lisa se reemplaza por una tableada de verdad (doblez por doblez) con escocés propio y dos cinturones.
"""
import json, struct
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.spatial import cKDTree
R = Path(__file__).resolve().parents[2] / 'assets/anime'
gau = lambda y, c, s: np.exp(-((y - c) / s) ** 2)
sua = lambda x, a, b: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
Y = [.00, .10, .14, .20, .30, .38, .45, .50, .55, .62, .70, .78, .88]      # alturas de la pierna
ANCHO = [0, 0, .000, .001, .006, .009, .006, .003, .007, .014, .020, .023, .021]      # cuanto crece hacia afuera
ATRAS = [0, 0, .000, .002, .008, .012, .008, .003, .004, .010, .015, .018, .017]      # gemelo y parte de atras del muslo
DELANTE = [0, 0, .000, .000, .002, .003, .002, .003, .006, .012, .016, .014, .006]


def campo(p, brazo):
    x, y, z = p.T; s = np.where(x < 0, -1., 1.); ax = np.abs(x); q = p.copy()
    ex = np.interp(y, [.122, .518, .872], [.098, .084, .071]); ez = np.interp(y, [.122, .518, .872], [-.045, -.024, -.004]); dx, dz = ax - ex, z - ez; d = np.hypot(dx, dz) + 1e-6; cx, cz = dx / d, dz / d
    k = np.minimum(d / .035, 1); baja = 1 - sua(y, .80, .90); I = lambda t: np.interp(y, Y, t)
    q[:, 0] += s * k * baja * I(ANCHO) * np.where(cx > 0, cx, cx * .30); q[:, 2] += k * baja * np.where(cz < 0, cz * I(ATRAS), cz * I(DELANTE))
    w = (1 - brazo) * sua(y, .55, .80); r = np.minimum(ax / .09, 1); q[:, 0] += s * r * w * (.027 * gau(y, .860, .085) - .019 * gau(y, 1.035, .050) + .007 * gau(y, 1.20, .05))      # cadera, cintura, espalda
    a = np.minimum(np.hypot(ax, z) / .06, 1); q[:, 2] -= w * a * sua(-z, -.01, .04) * (.026 * gau(y, .845, .068) * (.62 + .38 * gau(ax, .062, .05)) - .010 * gau(y, 1.01, .05)); q[:, 2] -= w * a * sua(z, 0, .04) * .005 * gau(y, 1.02, .06)
    q[:, 2] += w * sua(z, .0, .05) * .020 * gau(y, 1.163, .040) * gau(ax, .043, .045); return q


TABLAS = 22; Y0, Y1 = 1.012, .705      # cintura y ruedo


def perfil(P, T):
    """Radio del cuerpo en cada altura y angulo: por afuera de esto va la tela."""
    p = P[np.unique(T)]; al = np.arange(.66, 1.05, .01); an = np.radians(np.arange(0, 360, 10)); r = np.zeros((len(al), 36)); a = np.arctan2(p[:, 0], p[:, 2]); d = np.hypot(p[:, 0], p[:, 2])
    for i, y in enumerate(al):
        for j, q in enumerate(an): k = (abs(p[:, 1] - y) < .022) & (np.cos(a - q) > .97); r[i, j] = (d[k] * np.cos(a[k] - q)).max() if k.any() else 0
    return al, an, r


def radio(per, y, q):
    al, an, r = per; i = np.clip((y - al[0]) / .01, 0, len(al) - 1.001); j = (np.degrees(q) % 360) / 10; i0, j0 = i.astype(int), j.astype(int) % 36; fi, fj = i - i0, j - j.astype(int); g = lambda a, b: r[a, b % 36]
    return (g(i0, j0) * (1 - fj) + g(i0, j0 + 1) * fj) * (1 - fi) + (g(i0 + 1, j0) * (1 - fj) + g(i0 + 1, j0 + 1) * fj) * fi


def vuelo(per, yy, q):
    """Radio de la pollera (sin el doblez) en cada altura y angulo."""
    el = lambda a, b: 1 / np.sqrt((np.sin(q) / a) ** 2 + (np.cos(q) / b) ** 2); tt = np.clip((Y0 - yy) / (Y0 - Y1), 0, 1); f = tt ** .85; r = el(.128 + .078 * f, .100 + .078 * f); piso = radio(per, yy, q) + .007 + .004 * tt; k = .010; m = np.maximum(r, piso); return m + k * np.exp(-np.abs(r - piso) / k) * .5


def pollera(per, filas):
    """Tablas a cuchillo: cada una es una cara que se levanta hacia su borde y un doblez que vuelve por debajo."""
    V, U, F = [], [], []; t = np.linspace(0, 1, filas); y = Y0 + (Y1 - Y0) * t; D = 2 * np.pi / TABLAS; base = lambda yy, q: vuelo(per, yy, q)
    for n in range(TABLAS):
        for (a0, a1, h0, h1, u0, u1, c) in ((0, 1.04, 0, 1, 0, 1, 5), (1.04, .58, 1, .12, 1, .55, 2)):      # la cara y el doblez
            o = len(V); e = np.linspace(0, 1, c)
            for i in range(filas):
                hondo = .0025 + .0135 * t[i] ** .8; onda = 1 + .012 * t[i] ** 2 * np.sin(n * 2.4)
                for x in e:
                    q = np.array((n + a0 + (a1 - a0) * x) * D); r = base(np.array(y[i]), q) * onda + hondo * (h0 + (h1 - h0) * x ** 1.3 if c > 2 else h0 + (h1 - h0) * x) + .002 * t[i] * np.sin(np.pi * x) * (c > 2); V.append([np.sin(q) * r, y[i] - .004 * (c == 2), np.cos(q) * r]); U.append([(n + u0 + (u1 - u0) * x) / TABLAS, .60 * (.01 + .98 * t[i])])
            for i in range(filas - 1):
                for j in range(c - 1): a = o + i * c + j; F += [(a, a + c, a + 1), (a + 1, a + c, a + c + 1)]
    return map(np.array, (V, U, F))


def cinta(per, y0, inclina, alto, sale, v0, v1, n=48):
    """Cinturon: una banda con canto."""
    V, U, F = [], [], []; q = np.linspace(0, 2 * np.pi, n + 1); yc = y0 + inclina * np.sin(q); t = (Y0 - yc) / (Y0 - Y1); f = np.clip(t, 0, 1) ** .85; r = vuelo(per, yc, q) + sale
    for k, (dy, dr, v) in enumerate(((alto / 2, -.006, 0), (alto / 2, 0, .06), (-alto / 2, 0, .94), (-alto / 2, -.006, 1))): V.append(np.stack([np.sin(q) * (r + dr), yc + dy, np.cos(q) * (r + dr)], 1)); U.append(np.stack([q / (2 * np.pi), np.full(n + 1, v0 + (v1 - v0) * v)], 1))
    for k in range(3):
        for i in range(n): a = k * (n + 1) + i; F += [(a, a + n + 1, a + 1), (a + 1, a + n + 1, a + n + 2)]
    return np.concatenate(V), np.concatenate(U), np.array(F), lambda a: np.array([np.interp(a, q, np.sin(q) * r), np.interp(a, q, yc), np.interp(a, q, np.cos(q) * r)])


def marco(c, a, w, h, g=.0045, uv=(.5, .93)):
    """Hebilla: marco de cuatro barras, mirando hacia afuera."""
    X = np.array([np.cos(a), 0, -np.sin(a)]); Yv = np.array([0, 1., 0]); Z = np.array([np.sin(a), 0, np.cos(a)]); V, F = [], []
    for cx, cy, hx, hy in ((-w, 0, g, h + g), (w, 0, g, h + g), (0, h, w, g), (0, -h, w, g), (w * .3, 0, w * .7, g * .5)):
        o = len(V); V += [c + X * (cx + sx * hx) + Yv * (cy + sy * hy) + Z * (.003 + sz * .003) for sz in (-1, 1) for sy in (-1, 1) for sx in (-1, 1)]; F += [(o + i, o + j, o + k) for i, j, k in ((4, 5, 6), (5, 7, 6), (0, 4, 2), (4, 6, 2), (5, 1, 7), (1, 3, 7), (6, 7, 2), (7, 3, 2), (0, 1, 4), (1, 5, 4))]
    return np.array(V), np.tile(uv, (len(V), 1)), np.array(F)


def normales(V, F, U):
    n = np.zeros_like(V); f = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]])
    for k in range(3): np.add.at(n, F[:, k], f)
    return n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-12)


def telas():
    """Escocés propio: negro y bordo, lineas rojas y un hilo marfil, tejido en sarga; la franja del ruedo es roja. Abajo, el cuero de los cinturones y el metal."""
    n, h = 2048, 1024; k = int(h * .6); y, x = np.mgrid[0:k, 0:n].astype(float); per = n / TABLAS * 2
    def trama(c):
        c = (c / per) % 1; o = np.zeros((*c.shape, 3)) + np.array([.055, .050, .062]); f = lambda a, b: ((c > a) & (c < b))[..., None]; o = np.where(f(.08, .42), [.26, .030, .045], o); o = np.where(f(.16, .20) | f(.30, .34), [.62, .055, .080], o); o = np.where(f(.70, .725), [.80, .76, .70], o); return np.where(f(.60, .625) | f(.80, .825), [.55, .05, .07], o)
    s = ((x + y).astype(int) // 2) % 2 == 0; c = np.where(s[..., None], trama(x), trama(y * 1.45)) * .62 + (trama(x) + trama(y * 1.45)) * .19; t = y / k; u = (x / n * TABLAS) % 1; c *= (1 - .42 * np.clip(1 - u / .20, 0, 1) ** 1.5 * (.35 + .65 * t) + .16 * np.clip((u - .84) / .16, 0, 1))[..., None]; c *= (.80 + .20 * np.clip(t / .18, 0, 1))[..., None]; c = np.where(((t > .90) & (t < .935))[..., None], np.array([.66, .055, .085]) * (.9 + .1 * s[..., None]), c)
    r = np.random.default_rng(5); C = np.zeros((h, n, 3)); C[:k] = c ** (1 / 1.35); g = r.normal(0, 1, (h - k, n)); cu = np.array([.085, .080, .092]) * (1 + .10 * g[..., None]); C[k:] = cu; v0, v1 = int(h * .64), int(h * .74); C[v0:v1] *= (1 + .5 * np.exp(-((np.arange(v0, v1) - (v0 + v1) / 2) / 18) ** 2))[:, None, None]
    for v in (v0 + 14, v1 - 16): C[v:v + 3, (np.arange(n) // 14) % 2 == 0] = [.52, .06, .08]      # pespunte
    C[int(h * .88):] = [.62, .63, .69]; im = Image.fromarray((C.clip(0, 1) * 255).astype(np.uint8)).resize((1024, 512), Image.LANCZOS).convert('RGBA'); im.save(R / 'ropa/f_silueta.png', optimize=True)
    a = np.zeros((h, n)); a[:k] = np.sin((x + y) * np.pi / 3) * .35; a[k:int(h * .88)] = np.asarray(Image.fromarray(((g * 40 + 128).clip(0, 255)).astype(np.uint8)).filter(ImageFilter.GaussianBlur(2)), float)[:int(h * .88) - k] / 128 * 2; gy, gx = np.gradient(a); z = np.stack([-gx, gy, np.ones_like(a) * 2.2], 2); z /= np.linalg.norm(z, axis=2, keepdims=True); Image.fromarray(((z * .5 + .5) * 255).astype(np.uint8)).resize((1024, 512), Image.LANCZOS).save(R / 'ropa/f_silueta_n.png', optimize=True)


def leer(n='f_marina'):
    """Las dos mallas del cuerpo ya con su forma: puntos, normales, huesos y pesos, zona y triangulos."""
    b = (R / f'{n}.glb').read_bytes(); k = struct.unpack('<I', b[12:16])[0]; g = json.loads(b[20:20 + k]); B = b[28 + k:]; nom = [g['nodes'][i]['name'] for i in g['skins'][0]['joints']]; bz = np.array([any(t in n for t in ('UpperArm', 'Forearm', 'Hand', 'Finger')) for n in nom]); cl = np.array(['Clavicle' in n for n in nom]); sal = []
    def ver(i):
        a = g['accessors'][i]; v = g['bufferViews'][a['bufferView']]; t = {5121: 'u1', 5123: '<u2', 5125: '<u4', 5126: '<f4'}[a['componentType']]; c = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}[a['type']]; return np.frombuffer(B, t, a['count'] * c, v.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, c)
    for m in g['meshes']:
        pr = m['primitives'][0]; A = pr['attributes']; J, W = ver(A['JOINTS_0']), ver(A['WEIGHTS_0']).astype(float); W = W / W.sum(1, keepdims=True); br = (W * bz[J]).sum(1) + .3 * (W * cl[J]).sum(1); sal.append(dict(v=campo(ver(A['POSITION']).astype(float), br), J=J, W=W, br=br, z=np.round(ver(A['COLOR_0'])[:, 0] / 65535 * 8).astype(int), f=ver(pr['indices']).reshape(-1, 3).astype(int)))
    return sal, nom


def maniqui():
    """El cuerpo sin campera ni pollera, con los brazos completos: contra esto cae la tela."""
    m = leer()[0][0]; F = m['f'][~(np.isin(m['z'], (2, 3)) & (m['v'][:, 1] > .5))[m['f']].any(1)]; V = [m['v']]; o = len(m['v']); F = [F]
    for l in (1, -1):
        a, b = np.array([.0831 * l, 1.2533, -.0426]), np.array([.2617 * l, 1.0905, -.0448]); d = (b - a) / np.linalg.norm(b - a); u = np.cross(d, [0, 0, 1]); u /= np.linalg.norm(u); w = np.cross(d, u); q = np.linspace(0, 2 * np.pi, 13)[:-1]; t = np.linspace(-.05, 1.1, 10)
        V.append(np.concatenate([a + (b - a) * k + np.interp(k, [-.05, .1, 1.1], [.020, .037, .029]) * (np.cos(q)[:, None] * u + np.sin(q)[:, None] * w) for k in t])); F.append(np.array([x for i in range(9) for j in range(12) for A in [o + i * 12 + j] for C in [o + i * 12 + (j + 1) % 12] for x in ((A, C, A + 12), (C, C + 12, A + 12))])); o += 120
    return np.concatenate(V), np.concatenate(F)


def main(sale='ropa/f_silueta.glb'):
    b = (R / 'f_marina.glb').read_bytes(); k = struct.unpack('<I', b[12:16])[0]; g = json.loads(b[20:20 + k]); B = bytearray(b[28 + k:]); nom = [g['nodes'][i]['name'] for i in g['skins'][0]['joints']]
    esbrazo = np.array([any(t in n for t in ('UpperArm', 'Forearm', 'Hand', 'Finger')) for n in nom]); clav = np.array(['Clavicle' in n for n in nom])
    def ver(i):
        a = g['accessors'][i]; v = g['bufferViews'][a['bufferView']]; t = {5121: 'u1', 5123: '<u2', 5125: '<u4', 5126: '<f4'}[a['componentType']]; c = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}[a['type']]; return np.frombuffer(bytes(B), t, a['count'] * c, v.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, c)
    def mete(a, tipo, comp, **x):
        while len(B) % 4: B.append(0)
        g['bufferViews'].append({'buffer': 0, 'byteOffset': len(B), 'byteLength': a.nbytes}); B.extend(a.tobytes()); g['accessors'].append({'bufferView': len(g['bufferViews']) - 1, 'componentType': comp, 'count': len(a), 'type': tipo, **x}); return len(g['accessors']) - 1
    per = None; mn = next(q for q in g['nodes'] if 'mesh' in q); padre = next((q for q in g['nodes'] if any('mesh' in g['nodes'][h] for h in q.get('children', []))), None)
    for li, m in enumerate(list(g['meshes'])):
        pr = m['primitives'][0]; A = pr['attributes']; P, N, J, W, Z = (ver(A[n]) for n in ('POSITION', 'NORMAL', 'JOINTS_0', 'WEIGHTS_0', 'COLOR_0')); T = ver(pr['indices']).reshape(-1, 3).astype(int); w = W.astype(float); w /= w.sum(1, keepdims=True); br = (w * esbrazo[J]).sum(1) + .3 * (w * clav[J]).sum(1)
        p = P.astype(float); h = 1e-4; D = np.stack([(campo(p + h * e, br) - campo(p - h * e, br)) / (2 * h) for e in np.eye(3)], 2); n = np.einsum('nji,nj->ni', np.linalg.inv(D), N.astype(float)); n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9; q = campo(p, br).astype('<f4')
        A['POSITION'] = mete(q, 'VEC3', 5126, min=q.min(0).tolist(), max=q.max(0).tolist()); A['NORMAL'] = mete(n.astype('<f4'), 'VEC3', 5126); z = np.round(Z[:, 0] / 65535 * 8).astype(int); vieja = (z == 3) & (p[:, 1] > .5); T2 = T[~vieja[T].all(1)]; pr['indices'] = mete(T2.reshape(-1).astype('<u4'), 'SCALAR', 5125)
        if per is None: campera = (z == 2) | (br > .3); per = perfil(q.astype(float), T2[~campera[T2].any(1)]); pass
        an = np.arctan2(q[:, 0], q[:, 2]); ra = np.hypot(q[:, 0], q[:, 2]); cm = (z == 2) & (br < .5) & (q[:, 1] < 1.06); falta = vuelo(per, np.minimum(q[:, 1], Y0).astype(float), an) + .003 + .028 * sua(q[:, 1], 1.06, .97) - ra      # la campera va por fuera de pollera y cinturones
        mx = np.where(cm, np.maximum(falta, 0) * sua(q[:, 1], 1.06, 1.01) * (1 - br), 0); q = q.copy(); q[:, 0] += np.sin(an) * mx; q[:, 2] += np.cos(an) * mx; g['accessors'][A['POSITION']]['min'] = q.min(0).tolist(); g['accessors'][A['POSITION']]['max'] = q.max(0).tolist(); v_ = g['bufferViews'][g['accessors'][A['POSITION']]['bufferView']]; B[v_['byteOffset']:v_['byteOffset'] + q.nbytes] = q.astype('<f4').tobytes(); print('campera corrida', (mx > 0).sum(), 'puntos, hasta', mx.max().round(4))
        pz = [tuple(pollera(per, 9 if li == 0 else 4))]; c1 = cinta(per, .996, 0, .024, .005, .64, .74); c2 = cinta(per, .952, .020, .015, .010, .76, .84); pz += [c1[:3], c2[:3], marco(c1[3](.10), .10, .014, .011, .0032), marco(c2[3](5.6), 5.6, .010, .008, .0026)]
        V, U, F, NN, o = [], [], [], [], 0
        for v, u, f in pz: V.append(v); U.append(u); F.append(f + o); NN.append(normales(v, f, u)); o += len(v)
        V, U, F, NN = map(np.concatenate, (V, U, F, NN)); s = np.where(vieja)[0]; dq = q[s].astype(float); e = V.copy(); e[:, 1] = np.interp(V[:, 1], [Y1, Y0], [dq[:, 1].min(), dq[:, 1].max()]); dd, ii = cKDTree(dq).query(e, k=6); pe = 1 / (dd + .004); pe /= pe.sum(1, keepdims=True); full = np.zeros((len(V), len(nom)))
        for c in range(6):
            for t in range(4): np.add.at(full, (np.arange(len(V)), J[s[ii[:, c]], t]), pe[:, c] * w[s[ii[:, c]], t])
        j = np.argsort(-full, 1)[:, :4]; ww = np.take_along_axis(full, j, 1); ww /= ww.sum(1, keepdims=True); v = V.astype('<f4'); at = {'POSITION': mete(v, 'VEC3', 5126, min=v.min(0).tolist(), max=v.max(0).tolist()), 'NORMAL': mete(NN.astype('<f4'), 'VEC3', 5126), 'TEXCOORD_0': mete(U.astype('<f4'), 'VEC2', 5126), 'JOINTS_0': mete(j.astype('<u2'), 'VEC4', 5123), 'WEIGHTS_0': mete(ww.astype('<f4'), 'VEC4', 5126), 'TEXCOORD_1': mete(np.zeros((len(V), 2), '<f4'), 'VEC2', 5126)}
        g['meshes'].append({'name': f'Ropa_LOD{li}', 'primitives': [{'attributes': at, 'indices': mete(F.reshape(-1).astype('<u4'), 'SCALAR', 5125)}]}); g['nodes'].append({'name': f'Ropa_LOD{li}', 'mesh': len(g['meshes']) - 1, 'skin': mn['skin']}); (padre['children'] if padre else g['scenes'][0]['nodes']).append(len(g['nodes']) - 1); print(m['name'], 'corrimiento maximo', np.linalg.norm(q - p, axis=1).max().round(4), 'pollera vieja', vieja.sum(), 'nueva', len(F), 'triangulos')
    while len(B) % 4: B.append(0)
    g['buffers'][0]['byteLength'] = len(B); j = json.dumps(g).encode(); j += b' ' * (-len(j) % 4); (R / sale).write_bytes(struct.pack('<III', 0x46546C67, 2, 28 + len(j) + len(B)) + struct.pack('<II', len(j), 0x4E4F534A) + j + struct.pack('<II', len(B), 0x004E4942) + bytes(B)); telas()


if __name__ == '__main__': main()
