"""Un modelo propio para cada producto de las tiendas y la heladera -> assets/models/furniture_compras.bin (mismo formato que los muebles).
Las piezas de comida salen del Food Kit de Kenney (CC0); los envases y objetos se arman aca con formas simples y color por vertice.
Uso: python3 -I tools/compras.py <carpeta con kenney_food-kit>   (numpy y Pillow)"""
import glob, json, math, os, struct, sys, zlib
import numpy as np
from PIL import Image
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); L = os.path.abspath(sys.argv[1])
T = {5121: 'u1', 5123: '<u2', 5125: '<u4', 5126: '<f4'}; K = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}
lin = lambda s: np.where(s <= .04045, s / 12.92, ((s + .055) / 1.055) ** 2.4)
hexa = lambda c: lin(np.array([int(c[i:i + 2], 16) for i in (0, 2, 4)]) / 255.)
PAL = None


def rot(x=0, y=0, z=0):
    x, y, z = map(math.radians, (x, y, z)); cx, sx, cy, sy, cz, sz = math.cos(x), math.sin(x), math.cos(y), math.sin(y), math.cos(z), math.sin(z)
    return np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]]) @ np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]]) @ np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])


class M:
    """Triangulos sueltos: posicion, normal, color. Y = arriba."""
    def __init__(s): s.p, s.n, s.c = [], [], []
    def add(s, P, N, C, at=(0, 0, 0), r=(0, 0, 0), k=1.):
        Q = rot(*r); s.p.append((np.asarray(P) * k) @ Q.T + np.array(at)); s.n.append(np.asarray(N) @ Q.T); s.c.append(np.broadcast_to(C, (len(P), 3))); return s
    def kit(s, f, at=(0, 0, 0), w=.1, r=(0, 0, 0), tinte=None):
        """Pieza del Food Kit; `w` = medida mayor en planta (o alto si es negativo)."""
        global PAL
        path = glob.glob(L + '/**/%s.glb' % f, recursive=True)[0]; b = open(path, 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; g = json.loads(b[20:20 + n]); d = b[28 + n:]
        if PAL is None: PAL = np.asarray(Image.open(glob.glob(os.path.dirname(path) + '/Textures/colormap.png')[0]).convert('RGB')).astype(float) / 255
        def acc(i):
            a = g['accessors'][i]; v = g['bufferViews'][a['bufferView']]; q = K[a['type']]; t = np.dtype(T[a['componentType']]); return np.ndarray((a['count'], q), t, d, v.get('byteOffset', 0) + a.get('byteOffset', 0), (v.get('byteStride', t.itemsize * q), t.itemsize)).copy()
        P, N, U = [], [], []
        def baja(i, X):
            nd = g['nodes'][i]; Y = np.eye(4)
            if 'matrix' in nd: Y = np.array(nd['matrix']).reshape(4, 4).T
            else:
                x, y, z, w_ = nd.get('rotation', (0, 0, 0, 1)); Rm = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w_), 2 * (x * z + y * w_)], [2 * (x * y + z * w_), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w_)], [2 * (x * z - y * w_), 2 * (y * z + x * w_), 1 - 2 * (x * x + y * y)]])
                Y[:3, :3] = Rm * np.array(nd.get('scale', (1, 1, 1))); Y[:3, 3] = nd.get('translation', (0, 0, 0))
            X = X @ Y
            if 'mesh' in nd:
                for q in g['meshes'][nd['mesh']]['primitives']:
                    ix = acc(q['indices']).ravel(); a = q['attributes']; P.append(acc(a['POSITION'])[ix] @ X[:3, :3].T + X[:3, 3]); m = acc(a['NORMAL'])[ix] @ np.linalg.inv(X[:3, :3]); N.append(m / np.maximum(np.linalg.norm(m, axis=1), 1e-6)[:, None]); U.append(acc(a['TEXCOORD_0'])[ix])
            for j in nd.get('children', []): baja(j, X)
        for i in g['scenes'][0]['nodes']: baja(i, np.eye(4))
        P, N, U = map(np.vstack, (P, N, U)); u = U.reshape(-1, 3, 2).mean(1).repeat(3, 0) * .4 + U * .6; h, wd = PAL.shape[:2]; C = lin(PAL[np.clip((u[:, 1] % 1 * h).astype(int), 0, h - 1), np.clip((u[:, 0] % 1 * wd).astype(int), 0, wd - 1)]) * .9
        if tinte: C = C * hexa(tinte) * 1.5
        lo, hi = P.min(0), P.max(0); e = -w / (hi[1] - lo[1]) if w < 0 else w / max(hi[0] - lo[0], hi[2] - lo[2]); return s.add(P - [(lo[0] + hi[0]) / 2, lo[1], (lo[2] + hi[2]) / 2], N, C, at, r, e)
    def tor(s, prof, c, at=(0, 0, 0), r=(0, 0, 0), m=20, aplasta=1., liso=False):
        """Perfil [(radio, alto), ...] girado; `c` un color o uno por tramo."""
        an = np.linspace(0, 2 * math.pi, m + 1); P, N, C = [], [], []
        for i, ((r0, y0), (r1, y1)) in enumerate(zip(prof, prof[1:])):
            col = hexa(c if isinstance(c, str) else c[min(i, len(c) - 1)])
            for a, b in zip(an, an[1:]):
                f = lambda rr, t, y: [rr * math.cos(t), y, rr * math.sin(t) * aplasta]; q = [f(r0, a, y0), f(r1, a, y1), f(r1, b, y1), f(r0, a, y0), f(r1, b, y1), f(r0, b, y0)]
                d = np.array([y1 - y0, r0 - r1]); d = d / max(np.hypot(*d), 1e-9); nn = [[math.cos(t) * d[0], d[1], math.sin(t) * d[0]] for t in (a, a, b, a, b, b)]; P += q; N += nn; C += [col] * 6
        return s.add(P, N, np.array(C), at, r)
    def bola(s, rx, ry, rz, c, at=(0, 0, 0), r=(0, 0, 0), m=14, pot=1.):
        P, N = [], []
        def f(u, v): x, y, z = math.cos(v) * math.cos(u), math.sin(v), math.cos(v) * math.sin(u); g = lambda t: math.copysign(abs(t) ** pot, t); return np.array([g(x) * rx, g(y) * ry, g(z) * rz]), np.array([x / rx, y / ry, z / rz])
        for i in range(m):
            for j in range(m // 2):
                a, b = i * 2 * math.pi / m, (i + 1) * 2 * math.pi / m; v, w = -math.pi / 2 + j * math.pi / (m // 2), -math.pi / 2 + (j + 1) * math.pi / (m // 2)
                for q in ((a, v), (a, w), (b, w), (a, v), (b, w), (b, v)): p, n = f(*q); P.append(p); N.append(n / np.linalg.norm(n))
        return s.add(P, N, hexa(c), at, r)
    def caja(s, x, y, z, c, at=(0, 0, 0), r=(0, 0, 0), b=.004):
        """Caja apoyada, con el canto apenas biselado. `c`: un color o seis (frente, atras, der, izq, arriba, abajo)."""
        cs = [c] * 6 if isinstance(c, str) else c; b = min(b, x * .3, y * .3, z * .3); H = np.array([x, y, z]) / 2; P, N, C = [], [], []
        ej = [(2, 1), (2, -1), (0, 1), (0, -1), (1, 1), (1, -1)]
        def quad(q, n, col):
            if np.dot(np.cross(q[1] - q[0], q[2] - q[0]), n) > 0: q = q[::-1]
            P.extend([q[0], q[1], q[2], q[0], q[2], q[3]]); N.extend([n] * 6); C.extend([col] * 6)
        for (a, sg), col in zip(ej, cs):
            u, v = [i for i in range(3) if i != a]; q = []
            for su, sv in ((-1, -1), (1, -1), (1, 1), (-1, 1)): p = np.zeros(3); p[a] = sg * H[a]; p[u] = su * (H[u] - b); p[v] = sv * (H[v] - b); q.append(p)
            n = np.zeros(3); n[a] = sg; quad(q, n, hexa(col))
        for i, (a, sa) in enumerate(ej):
            for j, (d, sd) in enumerate(ej):
                if j <= i or a == d: continue
                e = 3 - a - d; q = []
                for w, z_ in ((0, -1), (1, -1), (1, 1), (0, 1)): p = np.zeros(3); p[a] = sa * (H[a] - b * w); p[d] = sd * (H[d] - b * (1 - w)); p[e] = z_ * (H[e] - b); q.append(p)
                n = np.zeros(3); n[a] = sa; n[d] = sd; quad(q, n / 1.4142, (hexa(cs[i]) + hexa(cs[j])) / 2)
        P = np.array(P) + [0, y / 2, 0]; return s.add(P, N, np.array(C), at, r)
    def bolsa(s, x, y, z, c, banda=None, at=(0, 0, 0), r=(0, 0, 0)):
        """Bolsa inflada, plana en los dos cierres; `banda` = (desde, hasta, color) del alto."""
        P, N, C = [], [], []; n = 10; f = lambda u, v, l: np.array([(u - .5) * x * (1 - .06 * math.sin(v * math.pi)), v * y, l * z / 2 * (math.sin(u * math.pi) ** .5) * (math.sin(min(max((v - .05) / .9, 0), 1) * math.pi) ** .55)])
        for l in (1, -1):
            for i in range(n):
                for j in range(n):
                    q = [f(a / n, b / n, l) for a, b in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))]; m = np.cross(q[1] - q[0], q[3] - q[0]) + np.cross(q[2] - q[1], q[3] - q[2]); m = m / max(np.linalg.norm(m), 1e-9) * l; q = q if l < 0 else q[::-1]
                    col = c; v = (j + .5) / n
                    for t in banda or []:
                        if t[0] <= v < t[1] and (len(t) < 4 or abs((i + .5) / n - .5) < t[3]): col = t[2]
                    if v < .1 or v > .9: col = 'd8dade'
                    P += [q[0], q[1], q[2], q[0], q[2], q[3]]; N += [m] * 6; C += [hexa(col)] * 6
        return s.add(P, N, np.array(C), at, r)
    def anillo(s, R_, g, c, at=(0, 0, 0), r=(0, 0, 0), m=24, k=8, alto=1.):
        P, N = [], []; f = lambda a, b: (np.array([(R_ + g * math.cos(b)) * math.cos(a), g * alto * math.sin(b), (R_ + g * math.cos(b)) * math.sin(a)]), np.array([math.cos(b) * math.cos(a), math.sin(b), math.cos(b) * math.sin(a)]))
        for i in range(m):
            for j in range(k):
                a, b, v, w = i * 2 * math.pi / m, (i + 1) * 2 * math.pi / m, j * 2 * math.pi / k, (j + 1) * 2 * math.pi / k
                for q in ((a, v), (a, w), (b, w), (a, v), (b, w), (b, v)): p, n = f(*q); P.append(p); N.append(n)
        return s.add(P, N, hexa(c), at, r)
    def resorte(s, R_, g, alto, vueltas, c, at=(0, 0, 0)):
        m = int(vueltas * 14); pts = [np.array([R_ * math.cos(i / 14 * 2 * math.pi), i / m * alto, R_ * math.sin(i / 14 * 2 * math.pi)]) for i in range(m + 1)]
        for a, b in zip(pts, pts[1:]): s.palo(a, b, g, c, at)
        return s
    def palo(s, a, b, g, c, at=(0, 0, 0), g2=None, m=7):
        a, b = np.array(a, float), np.array(b, float); d = b - a; l = np.linalg.norm(d); d = d / l; u = np.cross(d, [0, 0, 1.]) if abs(d[2]) < .9 else np.cross(d, [1., 0, 0]); u /= np.linalg.norm(u); v = np.cross(d, u); P, N = [], []; g2 = g if g2 is None else g2
        for i in range(m):
            t, w = i * 2 * math.pi / m, (i + 1) * 2 * math.pi / m; n0, n1 = u * math.cos(t) + v * math.sin(t), u * math.cos(w) + v * math.sin(w)
            P += [a + n0 * g, b + n1 * g2, b + n0 * g2, a + n0 * g, a + n1 * g, b + n1 * g2]; N += [n0, n1, n0, n0, n1, n1]; P += [a, a + n1 * g, a + n0 * g, b, b + n0 * g2, b + n1 * g2]; N += [-d] * 3 + [d] * 3
        return s.add(P, N, hexa(c), at)


O = {}
def cosa(id):
    m = O[id] = M(); return m
def flor(m, at, c, k=1., centro='f4d35e', n=6):
    for i in range(n): a = i * 2 * math.pi / n; m.bola(.017 * k, .007 * k, .012 * k, c, (at[0] + math.cos(a) * .016 * k, at[1], at[2] + math.sin(a) * .016 * k), (0, -math.degrees(a), 18), 8)
    m.bola(.009 * k, .008 * k, .009 * k, centro, (at[0], at[1] + .004 * k, at[2]), m=8)
def peonia(m, at, c, c2):
    for q, (h, rr, n) in enumerate(((0, .030, 7), (.008, .020, 6), (.015, .010, 4))):
        for i in range(n): a = (i + q * .4) * 2 * math.pi / n; m.bola(.018, .015, .011, c if q < 2 else c2, (at[0] + math.cos(a) * rr, at[1] + h, at[2] + math.sin(a) * rr), (0, 90 - math.degrees(a), 0), 8)
def plato(m, w=.22, c='f2efe8'): m.tor([(0, .004), (w * .30, .004), (w * .48, .018), (w * .5, .020), (w * .48, .014), (w * .28, 0), (0, 0)], c, m=26)
def pata(m, at, c, k=1.):      # huella de mascota, mirando al frente
    m.bola(.011 * k, .009 * k, .002, c, at)
    for x, y in ((-.012, .012), (-.004, .018), (.005, .018), (.013, .012)): m.bola(.0042 * k, .0052 * k, .002, c, (at[0] + x * k, at[1] + y * k, at[2]))

cosa('snack').bolsa(.17, .24, .075, 'f2b61c', [(.18, .34, 'd8281c'), (.52, .80, 'd8281c', .34), (.57, .75, 'fff3d0', .24)])
cosa('bread').kit('loaf', (0, 0, 0), .24).kit('bread', (.02, 0, .10), .12, (0, 20, 0))
cosa('cheese').kit('cheese', (0, 0, 0), .19).kit('cheese-cut', (.10, 0, .09), .10, (0, 30, 0))
m = cosa('pasta'); m.caja(.085, .27, .035, ['1f5fae'] * 4 + ['17488a'] * 2)
m.caja(.055, .12, .004, 'f3d27a', (0, .03, .0175)); [m.palo((-.022 + i * .0063, .035, .0205), (-.022 + i * .0063, .145, .0205), .0022, 'e0b04a') for i in range(8)]; m.caja(.07, .05, .003, 'f4f1ea', (0, .18, .0175)).caja(.05, .012, .003, 'd8281c', (0, .20, .019))
m = cosa('rice'); m.bolsa(.20, .29, .09, 'f4f1ea', [(.12, .30, '2f8f5a')]); m.bola(.045, .045, .006, 'd8281c', (0, .175, .043))
m = cosa('eggs'); m.caja(.19, .035, .13, 'a9b0a4', b=.008)
for i in range(3):
    for j in range(2): m.tor([(.026, .036), (.030, .046), (.026, .046)], '98a094', (-.058 + i * .058, -.002, -.029 + j * .058), m=12); m.kit('egg', (-.058 + i * .058, .024, -.029 + j * .058), .042, tinte=('f0c9a0' if (i + j) % 2 else 'f7e6d2'))
m = cosa('flour'); m.caja(.12, .20, .075, ['f3efe6'] * 6, b=.012).caja(.122, .055, .077, '2d6ab0', (0, .035, 0)); m.caja(.11, .03, .02, 'e6dfd0', (0, .195, 0), (0, 0, 0)); [m.palo((0, .11, .039), (0, .175, .039), .002, 'c8922a')]; [m.bola(.006, .011, .003, 'd9a63a', (x * .011, .125 + q * .016, .039), (0, 0, -30 * x)) for q in range(4) for x in (-1, 1)]
m = cosa('coffee_beans'); m.bolsa(.13, .23, .08, '4a2c1a', [(.16, .24, 'c8922a')]); m.bola(.036, .036, .005, 'f1e4cc', (0, .135, .039)); [m.bola(.011, .017, .006, '3a2114', (x, .135, .043), (0, 0, z)) for x, z in ((-.012, 20), (.013, -25))]
m = cosa('tea_bags'); m.caja(.15, .08, .075, ['3c8f56'] * 4 + ['2f7446'] * 2); m.caja(.08, .035, .003, 'f4f1dc', (0, .022, .038)); m.bola(.011, .006, .003, '3c8f56', (-.008, .04, .041), (0, 0, 30)); m.bola(.011, .006, .003, '5bb277', (.010, .042, .041), (0, 0, -30)); m.caja(.03, .036, .004, 'f0ead8', (.055, 0, .075), (0, 15, 0)).palo((.055, .036, .075), (.06, .08, .036), .0008, 'f0ead8')
m = cosa('soap'); [(m.tor([(0, 0), (.032, 0), (.034, .01), (.034, .12), (.026, .14), (.012, .146), (.012, .16)], c, (x, 0, 0)), m.caja(.040, .055, .004, 'fbfbf8', (x, .04, .0325)), m.tor([(.014, .158), (.014, .172), (0, .172)], 'f2f2ee', (x, 0, 0)), m.palo((x, .17, 0), (x, .192, 0), .004, 'f2f2ee'), m.caja(.014, .008, .040, 'f2f2ee', (x, .190, .012))) for x, c in ((-.04, '5fc3d8'), (.04, 'f2a0b8'))]; m.caja(.05, .018, .034, 'f6e3a8', (0, 0, .06), (0, 15, 0), .008)
m = cosa('chocolate'); m.caja(.19, .022, .14, '7a1828', b=.005); m.caja(.176, .004, .126, 'f3e3cf', (0, .021, 0)); [m.tor([(.0165, 0), (.0175, .012), (.012, .019), (0, .020)], ('4a2413', '6b3a1f', 'e9d6bd')[(i + j) % 3], (-.063 + i * .042, .024, -.042 + j * .042), m=12) for i in range(4) for j in range(3)]; m.caja(.19, .014, .14, '8f1e30', (0, 0, -.105), (-68, 0, 0), .004)
m = cosa('pet_shampoo'); m.tor([(0, 0), (.036, 0), (.038, .01), (.038, .13), (.022, .16), (.014, .165)], '7fc36a', aplasta=.7).tor([(.018, .163), (.018, .195), (0, .197)], 'f4f1ea', aplasta=.8).caja(.05, .06, .004, 'fbfbf4', (0, .045, .0245)); pata(m, (0, .068, .028), '4a8f3a')
m = cosa('part_engine'); m.caja(.36, .22, .24, '6b7078', b=.012); m.caja(.30, .07, .16, 'a83224', (0, .22, 0), b=.012); [m.palo((-.10 + i * .067, .29, 0), (-.10 + i * .067, .315, 0), .012, '24262a') for i in range(4)]; m.palo((-.18, .10, 0), (-.225, .10, 0), .065, '2c2f34', m=16); m.palo((-.18, .20, .06), (-.215, .20, .06), .035, '2c2f34', m=14); [m.palo((-.10 + i * .067, .16, .12), (-.10 + i * .067, .08, .19), .017, '9aa0a6') for i in range(4)]; m.palo((-.12, .08, .19), (.13, .08, .19), .02, '9aa0a6'); m.caja(.34, .03, .26, '3a3d42', (0, -.01, 0))
m = cosa('part_body'); m.caja(.50, .36, .02, 'c22a1d', (0, 0, 0), (-12, 0, 0), .01).caja(.42, .14, .012, '20242a', (0, .19, -.02), (-12, 0, 0)).caja(.07, .016, .02, 'd8dade', (.16, .15, .0), (-12, 0, 0)); m.caja(.42, .015, .24, 'e8e6e0', (0, 0, .16), b=.006)
m = cosa('part_susp'); [(m.resorte(.042, .008, .20, 5.5, 'e2a51c', (x, .06, 0)), m.palo((x, 0, 0), (x, .16, 0), .022, '2c2f34', m=12), m.palo((x, .16, 0), (x, .31, 0), .008, 'c9ced4'), m.tor([(0, .26), (.052, .26), (.052, .272), (0, .272)], '4a4e55', (x, 0, 0)), m.tor([(0, .05), (.052, .05), (.052, .062), (0, .062)], '4a4e55', (x, 0, 0))) for x in (-.07, .07)]
m = cosa('part_brakes'); m.tor([(.05, 0), (.15, 0), (.15, .016), (.05, .016)], 'aab0b6', (0, .15, 0), (90, 0, 0), 32).tor([(0, .0), (.055, 0), (.055, .035), (.02, .045), (0, .045)], '3a3d42', (0, .15, 0), (90, 0, 0)); [m.palo((math.cos(a) * .034, .15 + math.sin(a) * .034, .04), (math.cos(a) * .034, .15 + math.sin(a) * .034, .06), .006, 'c9ced4') for a in np.arange(5) * 1.2566]; m.caja(.06, .13, .06, 'c22a1d', (.12, .16, .01), (0, 0, -20), .012)
m = cosa('part_tyres'); [(m.tor([(.10, .0), (.16, .0), (.18, .02), (.18, .085), (.16, .105), (.10, .105), (.095, .05), (.10, 0)], '26282c', (0, i * .108, 0), m=26), m.tor([(0, .03), (.098, .03), (.098, .09), (.07, .075), (.03, .07), (0, .078)], 'a4aab1', (0, i * .108, 0), m=20)) for i in range(3)]
m = cosa('jack'); m.tor([(.10, .0), (.16, .0), (.18, .02), (.18, .085), (.16, .105), (.10, .105), (.095, .05), (.10, 0)], '26282c', (0, .18, 0), (90, 0, 0), 28).tor([(0, .03), (.098, .03), (.098, .09), (.07, .075), (.03, .07), (0, .078)], 'b8bec5', (0, .18, 0), (90, 0, 0)); [m.palo((math.cos(a) * .045, .18 + math.sin(a) * .045, .072), (math.cos(a) * .045, .18 + math.sin(a) * .045, .084), .007, '4a4e55') for a in np.arange(5) * 1.2566]
m = cosa('cards'); [m.caja(.068, .098, .006, c, (x, .001, z), (-12, y, 0), .002).caja(.050, .040, .002, d, (x, .036, z + .001), (-12, y, 0), .001) for x, z, y, c, d in ((-.022, 0, 14, '3a55c8', 'ffd84a'), (.026, .012, -12, 'c22a5a', 'e8f4ff'))]; [m.bola(.010, .010, .003, 'fff3b0', (x, .052, z), m=8) for x, z in ((-.021, -.004), (.024, .008))]
m = cosa('mask'); m.caja(.11, .15, .005, 'dff0ea', (0, .002, 0), (-14, 0, 0), .002).caja(.112, .03, .006, '6fc2a8', (0, .115, -.028), (-14, 0, 0), .002); m.bola(.034, .044, .004, 'fdf7ee', (0, .068, -.013), (-14, 0, 0)); [m.bola(.007, .0035, .003, '5a4038', (x, .076, -.010), (-14, 0, 0), 8) for x in (-.013, .013)]; m.bola(.008, .003, .003, 'd86a7a', (0, .050, -.004), (-14, 0, 0), 8)
m = cosa('omamori'); m.caja(.055, .078, .012, 'b81e2c', b=.005).caja(.055, .006, .013, 'e2b23a', (0, .062, 0), b=.001).caja(.026, .044, .003, 'e2b23a', (0, .010, .0062), b=.001).caja(.020, .038, .003, 'f7efdc', (0, .013, .0072), b=.001); [m.caja(.012, .0035, .002, 'b81e2c', (0, .018 + i * .009, .0090), b=.0005) for i in range(4)]; m.palo((-.012, .078, 0), (0, .092, 0), .0025, 'f7f0e0').palo((.012, .078, 0), (0, .092, 0), .0025, 'f7f0e0').bola(.008, .006, .006, 'f7f0e0', (0, .092, 0), m=8).anillo(.013, .002, 'f7f0e0', (0, .108, 0), (90, 0, 0), 14, 6)
cosa('fruit').kit('apple', w=.085)
m = cosa('tomato'); [m.kit('tomato', a, .075, (0, y, 0)) for a, y in (((-.04, 0, 0), 0), ((.04, 0, .005), 70), ((0, 0, .06), 140))]
cosa('lettuce').kit('cabbage', w=.20, tinte='b8e07a')
m = cosa('potato'); [m.bola(x, y, z, c, a, r, 12) for x, y, z, c, a, r in ((.052, .036, .038, 'c49a5e', (-.045, .036, 0), (0, 15, 0)), (.046, .034, .036, 'b98d52', (.05, .034, .012), (0, -30, 0)), (.050, .033, .034, 'cba468', (.004, .033, .07), (0, 60, 0)), (.044, .032, .034, 'c1955a', (.006, .088, .024), (0, 5, 8)))]
m = cosa('flowers'); m.tor([(.012, 0), (.030, .10), (.065, .20)], 'f3e3cf', m=14).tor([(.0, .19), (.062, .195)], '4f8f4a', m=14).anillo(.024, .006, 'd84a6a', (0, .075, 0), m=14, k=6); [flor(m, (math.cos(i * 2.4) * .019 * math.sqrt(i), .212 + .008 * (i % 3), math.sin(i * 2.4) * .019 * math.sqrt(i)), ('e8455f', 'f7b4c4', 'fff4e6', 'f29a3a')[i % 4], 1.05) for i in range(10)]
m = cosa('bouquet_big'); m.tor([(.016, 0), (.045, .14), (.105, .26)], 'f6dfe6', m=16).tor([(.0, .25), (.10, .255)], '5a9a55', m=16).anillo(.036, .009, 'f2f2f2', (0, .10, 0), m=16, k=6); [peonia(m, (math.cos(i * 2.4) * .031 * math.sqrt(i), .275 + .010 * (i % 2), math.sin(i * 2.4) * .031 * math.sqrt(i)), ('f28fb0', 'fbd3df', 'e8668f')[i % 3], ('fbd3df', 'fff0f4', 'f6a8c0')[i % 3]) for i in range(9)]
m = cosa('manzana_caramelo'); m.palo((0, 0, 0), (0, .10, 0), .004, 'e9d3a0').kit('apple', (0, .085, 0), .085, tinte='ff3a2a').tor([(0, .083), (.030, .083), (.034, .092), (.030, .10)], 'b3140f', m=16)
m = cosa('steak'); plato(m, .25); m.kit('meat-cooked', (-.03, .014, 0), .14).kit('fries', (.07, .014, -.03), .07).kit('broccoli', (.06, .014, .05), .045)
m = cosa('meal_day'); m.caja(.36, .014, .25, '7a2a1c', b=.006); [m.tor([(0, .0), (.03, 0), (.055, .035), (.05, .035), (.0, .03)], ['30343a', '30343a', '30343a', c], a) for a, c in (((-.11, .014, .055), 'fbf8f0'), ((.0, .014, .062), 'a85a24'))]; m.caja(.15, .010, .09, 'e9e4d8', (.03, .014, -.05), b=.004).kit('fish', (.03, .026, -.05), .13, (0, 90, 0)).kit('sushi-egg', (.13, .014, .05), .05).kit('soy', (-.12, .014, -.05), .05); [m.palo((-.14, .018, .115 + i * .008), (.12, .018, .115 + i * .008), .0025, '3a2114') for i in range(2)]
m = cosa('seafood'); plato(m, .25); [m.kit('mussel-open', (math.cos(a) * .06, .014, math.sin(a) * .06), .06, (0, -math.degrees(a), 0)) for a in np.arange(5) * 1.2566]; m.kit('lemon-half', (0, .014, 0), .045)
m = cosa('meat'); m.caja(.21, .018, .15, 'fbfbfb', b=.008).kit('meat-raw', (0, .014, 0), .16, tinte='c84a4a')
m = cosa('fish'); m.caja(.27, .016, .13, 'dfeaf0', b=.007).kit('fish', (0, .015, 0), .23, (0, 90, 0))
m = cosa('chicken'); m.caja(.21, .018, .16, 'f6e27a', b=.008).kit('turkey', (0, .015, 0), .17)
m = cosa('d_pasta'); plato(m, .24); [m.anillo(.026 + .012 * (i % 4), .0045, ('f0cf7c', 'e8c064')[i % 2], ((i % 3 - 1) * .008, .018 + i * .0035, (i % 2) * .008), (6 * (i % 3 - 1), 40 * i, 5), 18, 6) for i in range(9)]; m.bola(.036, .012, .034, 'c8321c', (0, .050, 0)); [m.bola(.012, .006, .006, '3f8f3a', (x, .062, z), (0, y, 0), 8) for x, z, y in ((0, 0, 20), (.010, .006, 100))]
m = cosa('d_rice'); m.tor([(0, 0), (.035, 0), (.08, .05), (.085, .055), (.078, .055), (.0, .048)], ['2c4a7a', '2c4a7a', 'f2efe8', 'f2efe8', 'fbf8f0'], m=24); m.bola(.065, .022, .065, 'fbf8f0', (0, .050, 0)); [m.caja(.030, .014, .020, 'c98a4a', (x, .066, z), (0, y, 0), .004) for x, z, y in ((-.02, -.01, 10), (.02, .0, 50), (0, .028, 95), (.005, -.032, 140))]; [m.bola(.006, .004, .006, '4a9a45', (math.cos(a) * .045, .066, math.sin(a) * .045), m=6) for a in range(6)]
m = cosa('d_eggs'); plato(m, .22); m.kit('egg-cooked', (-.03, .014, 0), .10).kit('egg-cooked', (.04, .016, .02), .09, (0, 80, 0)).kit('bacon', (.0, .014, -.06), .10)
cosa('d_salad').kit('salad', w=.20)
m = cosa('d_omelette'); plato(m, .22); m.bola(.085, .026, .045, 'f2c23e', (0, .024, 0), (0, 12, 0)).bola(.05, .006, .012, 'c8321c', (0, .050, 0), (0, 12, 0)).kit('tomato-slice', (.06, .014, .055), .04)
m = cosa('d_fish'); plato(m, .27); m.kit('fish', (-.02, .014, -.02), .19, (0, 75, 0)).kit('fries', (.05, .014, .05), .07).kit('lemon-half', (-.06, .014, .06), .04)
m = cosa('d_burnt'); plato(m, .22); [m.bola(x, y, z, c, a, m=9, pot=.8) for x, y, z, c, a in ((.05, .02, .04, '1c1815', (0, .026, 0)), (.03, .018, .03, '2a221c', (.035, .024, .03)), (.028, .016, .024, '120f0d', (-.036, .024, .022)))]
cosa('kebab').kit('taco', w=.17); cosa('croissant').kit('croissant', w=.13); cosa('d_pizza').kit('pizza', w=.30)
m = cosa('d_sandwich'); plato(m, .20); m.kit('sandwich', (0, .014, 0), .13)
m = cosa('sando'); [(m.caja(.020, .095, .115, 'fbf3e2', (x, 0, 0), b=.005), m.caja(.006, .097, .117, 'c98a4a', (x * 1.42, -.001, 0), b=.002)) for x in (-.032, .032)]; m.caja(.046, .088, .106, 'fffdf6', (0, .002, 0)); [m.bola(.017, .017, .010, c, (x, y, .053), m=10) for x, y, c in ((-.004, .028, 'e23a3a'), (.004, .062, 'f29a3a'))]; m.bola(.015, .010, .018, '8fc84a', (0, .092, .018), m=10).bola(.015, .010, .018, 'e23a3a', (0, .092, -.022), m=10)
m = cosa('bandage'); m.tor([(.012, 0), (.034, 0), (.034, .055), (.012, .055)], ['e8e4da', 'fbfbf8', 'e8e4da'], (0, .034, .0275), (90, 0, 0)).caja(.060, .003, .055, 'fbfbf8', (.034, 0, 0), b=.001).caja(.10, .055, .03, 'fbfbf8', (0, 0, -.055), b=.004).caja(.034, .010, .003, 'd8281c', (0, .022, -.040), b=.001).caja(.010, .034, .003, 'd8281c', (0, .010, -.040), b=.001)
m = cosa('vitamins'); m.tor([(0, 0), (.032, 0), (.034, .004), (.034, .075), (.024, .085)], 'e8842a').tor([(.028, .083), (.029, .108), (0, .110)], 'fbfbf8').tor([(.0346, .018), (.0346, .060)], 'fbfbf4'); m.caja(.030, .006, .003, '3a9a5a', (0, .036, .034), b=.001); [m.bola(.010, .0055, .0055, c, (x, .0055, z), (0, y, 0), 8) for c, x, z, y in (('e8c22a', .05, .02, 20), ('e8842a', .062, .0, 80))]
m = cosa('pet_treat'); [m.palo((-.045, .018, z), (.045, .018, z), .011, 'e9d3a8', m=10) or [m.bola(.017, .015, .015, 'e9d3a8', (x, .018, z + q), m=8) for x in (-.052, .052) for q in (-.012, .012)] for z in (-.03, .03)]
m = cosa('capsule_toy'); m.tor([(0, 0), (.020, .003), (.035, .018), (.040, .040)], 'e23a5a', m=22).tor([(.041, .038), (.042, .043), (.041, .047)], 'fbfbfb', m=22); m.bola(.020, .020, .018, 'f7d9c0', (0, .062, 0)).bola(.022, .015, .020, '3a55c8', (0, .072, -.002)).bola(.016, .018, .014, 'ffd84a', (0, .044, 0)); [m.bola(.0028, .004, .002, '20242a', (x, .061, .0175), m=6) for x in (-.007, .007)]
m = cosa('camera_pro'); m.caja(.14, .085, .055, '24262b', b=.008).caja(.045, .022, .040, '24262b', (0, .083, 0), b=.006).caja(.142, .030, .057, '5a3a28', (0, .024, 0), b=.004); m.tor([(0, 0), (.036, 0), (.036, .040), (.032, .046), (.028, .046), (.022, .034), (0, .034)], ['24262b', '2f3238', '9aa0a6', '9aa0a6', '14161a', '3a6a9a'], (0, .042, .026), (90, 0, 0), 24); m.palo((.048, .085, 0), (.048, .094, 0), .009, 'c22a1d', m=10).palo((-.05, .085, 0), (-.05, .093, 0), .012, '9aa0a6', m=12)
m = cosa('cosmetics'); m.tor([(0, 0), (.040, 0), (.042, .004), (.040, .010), (0, .010)], 'e88aa8', (.03, 0, .02), m=22).tor([(0, .0101), (.031, .0101)], 'f7cdb4', (.03, .0006, .02), m=20).tor([(0, 0), (.040, 0), (.042, .004), (.040, .008), (0, .008)], 'e88aa8', (.03, .030, -.022), (-72, 0, 0), 22); m.palo((-.04, 0, 0), (-.04, .042, 0), .011, '24262b', m=12).palo((-.04, .042, 0), (-.04, .056, 0), .0095, 'e2b23a', m=12).palo((-.04, .056, 0), (-.04, .080, .0), .008, 'c81e3c', g2=.0045, m=12)
m = cosa('ring'); m.caja(.062, .030, .062, '3a1420', b=.006).caja(.050, .004, .050, 'f3e9e2', (0, .029, 0), b=.002).caja(.062, .018, .062, '3a1420', (0, .030, -.036), (-75, 0, 0), .006); m.anillo(.013, .0022, 'd5dae0', (0, .043, 0), (90, 0, 0), 22, 7).tor([(0, -.006), (.0055, 0), (.0035, .003), (0, .003)], 'dff4ff', (0, .061, 0), m=8)
m = cosa('stationery'); m.caja(.15, .012, .21, 'f2a0b8', b=.003).caja(.146, .010, .206, 'fbfbf4', (.003, .001, 0), b=.001).caja(.09, .002, .035, 'fbfbf4', (0, .0115, -.05), b=.0005); [m.palo((.095 + i * .016, .006, -.07), (.095 + i * .016, .006, .06), .0052, c, m=8) or m.palo((.095 + i * .016, .006, .06), (.095 + i * .016, .006, .076), .0052, 'e9d3a0', g2=.001, m=8) for i, c in enumerate(('3a8ac8', 'f2b61c', '4aa060'))]
m = cosa('manga'); [m.caja(.115, .020, .172, ['f4efe2', c, 'f4efe2', 'f4efe2', c, c], (dx, i * .0205, 0), (0, y, 0), .002) for i, (c, dx, y) in enumerate((('2f6ac0', 0, 0), ('d8281c', .004, 6)))]; m.caja(.10, .002, .09, 'ffd84a', (.004, .0405, .012), (0, 6, 0), .0005).caja(.09, .002, .024, 'fbfbf8', (.0, .0405, -.058), (0, 6, 0), .0005); m.bola(.026, .002, .028, '20242a', (.004, .0425, .016)).bola(.016, .003, .020, 'f7d9c0', (.004, .0430, .022))
m = cosa('light_novel'); m.caja(.106, .018, .152, ['f4efe2', '7a5ac8', 'f4efe2', 'f4efe2', 'a98ae8', '7a5ac8'], b=.002).caja(.094, .002, .05, 'fbeef4', (0, .0175, .036), b=.0005); flor(m, (.018, .021, -.022), 'fbd3df', 1.4)
m = cosa('photo_strip'); m.caja(.05, .20, .002, 'fbfbfb', (0, .002, 0), (-14, 0, 0), .0005); [(m.caja(.042, .042, .002, c, (0, .008 + i * .0475, .0015 - i * .0118), (-14, 0, 0), .0005), [m.bola(.008, .009, .002, 'f7d9c0', (x, .026 + i * .0475, -.0014 - i * .0118), (-14, 0, 0), 8) or m.bola(.009, .005, .002, h, (x, .033 + i * .0475, -.0022 - i * .0118), (-14, 0, 0), 8) for x, h in ((-.009, '20242a'), (.009, 'e2b23a'))]) for i, c in enumerate(('f7b4c4', 'a8d8f0', 'f7e08a', 'c8b4f0'))]
m = cosa('fan'); m.palo((0, 0, 0), (0, .11, 0), .006, 'c49a5e', g2=.005); m.tor([(0, -.0015), (.082, -.0015), (.084, 0), (.082, .0015), (0, .0015)], ['e8f0f8', 'c22a1d', 'c22a1d', 'e8f0f8'], (0, .175, 0), (90, 0, 0), 30); [m.bola(.030, .013, .002, c, (x, y, .002), (0, 0, 0), 10) for c, x, y in (('3a7ac8', -.022, .15), ('6fa8e0', .024, .14), ('3a7ac8', .010, .13))]; m.bola(.022, .022, .002, 'd8281c', (.022, .20, .002))
m = cosa('coffee'); m.tor([(0, 0), (.028, 0), (.038, .095), (.040, .096)], 'fbfbf8', m=22).tor([(.0315, .030), (.0366, .072)], '8a5a34', m=22).tor([(.042, .094), (.042, .104), (.036, .112), (0, .112)], '3a2114', m=22)
m = cosa('tea'); m.tor([(0, 0), (.026, 0), (.034, .01), (.037, .07), (.034, .07), (.032, .055), (0, .055)], ['4a6a58', '4a6a58', '5f8570', '5f8570', '5f8570', '9ab84a'], m=22)

blob, idx, at = [], {}, 0
for id, m in O.items():
    P, N, C = np.vstack(m.p), np.vstack(m.n), np.vstack(m.c); P = np.round(P * 8192) / 8192; N = np.round(N * 512) / 512; C = np.round(np.clip(C, 0, 1) * 1024) / 1024
    # todas las caras miran hacia su normal, en el sentido de Godot (horario)
    t = np.arange(len(P)).reshape(-1, 3); g = np.einsum('ij,ij->i', np.cross(P[t[:, 1]] - P[t[:, 0]], P[t[:, 2]] - P[t[:, 0]]), N[t].sum(1)); t[g > 0] = t[g > 0][:, [0, 2, 1]]
    V, inv = np.unique(np.hstack([P, N, C]), axis=0, return_inverse=True); ix = inv.ravel()[t]; ix = ix[(ix[:, 0] != ix[:, 1]) & (ix[:, 1] != ix[:, 2]) & (ix[:, 0] != ix[:, 2])]; n = len(V)
    d = V[:, :3].astype('<f4').tobytes() + V[:, 3:6].astype('<f4').tobytes() + np.hstack([V[:, 6:], np.ones((n, 1))]).astype('<f4').tobytes() + np.zeros((n, 2), '<f4').tobytes() + ix.astype('<i4').tobytes(); z = zlib.compress(d, 9); lo, hi = V[:, :3].min(0), V[:, :3].max(0)
    idx['cp_' + id] = [at, len(z), len(d), [['gloss', n, int(ix.size)]], [round(float(x), 5) for x in (*lo, *(hi - lo))]]; blob.append(z); at += len(z)
h = json.dumps(idx, separators=(',', ':')).encode(); open(R + '/assets/models/furniture_compras.bin', 'wb').write(struct.pack('<I', len(h)) + h + b''.join(blob)); print(len(idx), 'productos', at // 1024, 'KB', {k: e[3][0][2] // 3 for k, e in idx.items() if e[3][0][2] > 9000})
P = R + '/data/life/items.json'; s = open(P).read(); J = json.loads(s)
CAMBIA = {'d_burger': 'burger', 'd_coffee': 'cm_cafe', 'd_tea': 'cm_te', 'headset': 'headphones', 'toolbox': 'ph_caja_metal', 'sandwich': 'sandwich'}
for k, v in J.items(): v['mesh'] = CAMBIA.get(k, 'cp_' + k if k in O else v['mesh'])
open(P, 'w').write('{\n' + ',\n'.join('  %s: %s' % (json.dumps(k, ensure_ascii=False), json.dumps(v, ensure_ascii=False)) for k, v in J.items()) + '\n}\n')
