"""Esquinas famosas armadas a mano: lo que la foto aerea no muestra. Nombres y dibujos inventados.

Shibuya: la tienda de la esquina norte del cruce, de azulejo claro con franjas de vidrio, ochava con un cartelon,
telon de varios pisos, letras rojas corporeas, vigas en V sobre la entrada, kiosco de castanas y estructura en la azotea."""
import os
import numpy as np, shapely
from shapely.geometry import Point, Polygon

LUGAR = {'shibuya': (40, 36)}
AQUI = os.path.dirname(os.path.abspath(__file__))


def cual(zona, all_b):
    """Indice del edificio, o -1."""
    if zona not in LUGAR: return -1
    p = Point(LUGAR[zona]); return next((i for i, o in enumerate(all_b) if o.f.contains(p)), -1)


def letras(txt):
    """Contornos de un texto en mayusculas, de un metro de alto: [poligono]."""
    from fontTools.ttLib import TTFont
    from fontTools.pens.recordingPen import DecomposingRecordingPen
    f = TTFont(os.path.join(AQUI, '../../assets/fonts/barlow-condensed-latin-700-normal.woff2')); gs = f.getGlyphSet(); cm = f.getBestCmap(); x = 0; out = []; k = 1 / f['OS/2'].sCapHeight
    for ch in txt:
        pen = DecomposingRecordingPen(gs); gs[cm[ord(ch)]].draw(pen); rings = []; r = []
        for op, a in pen.value:
            if op == 'moveTo': r = [a[0]]
            elif op == 'lineTo': r.append(a[0])
            elif op == 'qCurveTo':
                pts = list(a); p0 = r[-1]
                for i in range(len(pts) - 1):
                    c = pts[i]; e = pts[i + 1] if i == len(pts) - 2 else ((pts[i][0] + pts[i + 1][0]) / 2, (pts[i][1] + pts[i + 1][1]) / 2)
                    for t in (.34, .67, 1): r.append(tuple((1 - t) ** 2 * p0[j] + 2 * t * (1 - t) * c[j] + t * t * e[j] for j in (0, 1)))
                    p0 = e
            elif op == 'curveTo':
                p0 = r[-1]
                for t in (.25, .5, .75, 1): r.append(tuple((1 - t) ** 3 * p0[j] + 3 * t * (1 - t) ** 2 * a[0][j] + 3 * t * t * (1 - t) * a[1][j] + t ** 3 * a[2][j] for j in (0, 1)))
            elif op in ('closePath', 'endPath'): rings.append(Polygon(r).buffer(0))
        g = Polygon()
        for q in sorted(rings, key=lambda q: -q.area): g = g.difference(q) if g.contains(q.representative_point()) else g.union(q)
        g = shapely.affinity.translate(g, x, 0); x += gs[cm[ord(ch)]].width + 40; out += list(getattr(g, 'geoms', [g]))
    return [shapely.affinity.scale(q, k, k, origin=(0, 0)).simplify(.004) for q in out], (x - 40) * k


def armar(o, ht, face, sign, side, tubo, tri, cell_v, cell_p, glow, AT, BASE):
    """Todo lo que se agrega sobre la fachada del edificio o."""
    c = o.c; f = shapely.geometry.polygon.orient(o.f.simplify(.6) if o.f.geom_type == 'Polygon' else o.f.convex_hull); P = np.array(f.exterior.coords); top = o.top
    lados = []      # (largo, centro, t, n)
    for a, b in zip(P[:-1], P[1:]):
        e = b - a; L = float(np.hypot(*e)); t = e / L; n = np.array([t[1], -t[0]]); lados.append((L, (a + b) / 2, t, n))
    och = min(lados, key=lambda q: np.hypot(*(q[1] - P.min(0))) + (0 if 8 < q[0] < 15 else 99)); oeste = max((q for q in lados if q[3][0] < -.7), key=lambda q: q[0]); sur = max((q for q in lados if q[3][1] < -.9), key=lambda q: q[0])
    liso = lambda cel, x=.5, y=.03: ((cel[0] + cel[2] * x), (cel[1] + cel[3] * y))
    rojo, verde, blanco = liso(cell_v(19)), liso(cell_v(8)), liso(cell_v(7), .5, .06)
    def losa(a, b, z0, z1, n, uv, e=0.):
        Q = np.array([(*a, z0), (*b, z0), (*b, z1), (*a, z1)]); face('cartel', c, Q, np.array([[0, 1, 2], [0, 2, 3]]), np.array([*n, 0.]), [uv] * 4, None, (.9, .9, .9, e), None)
    def marco(p, t, n, z, w, h):
        for s in (-1, 1): x = p + t * s * (w / 2 + .1); tubo(c, x - t * .1, x + t * .1, z - h / 2 - .2, z + h / 2 + .2, n)
        for s in (-1, 1): tubo(c, p - t * (w / 2 + .2), p + t * (w / 2 + .2), z + s * (h / 2 + .1) - .1, z + s * (h / 2 + .1) + .1, n)
    # ochava: el cartelon de la lata
    L, m, t, n = och; g = float(ht(*(m + n))); w = min(L - 1.2, 9.4); h = w * 1.5; z = g + 13.5 + h / 2; u, v, du, dv = cell_p(8); k = w / h * 480 / 512
    sign(c, m + n * .45, t, n, z, w, h, (u + du * (1 - k) / 2, v, du * k, dv), 1.); marco(m + n * .45, t, n, z, w, h); glow.append((*(m + n * 6), np.array([.45, .75, 1.]), 1.1, 12))
    # telon de cuatro retratos sobre la avenida, cerca de la esquina
    L, m, t, n = oeste; ini = m - t * L / 2 if np.hypot(*(m - t * L / 2 - och[1])) < np.hypot(*(m + t * L / 2 - och[1])) else m + t * L / 2; d = t if (m - ini) @ t > 0 else -t; g = float(ht(*(ini + d * 9 + n)))
    p = ini + d * 6.2 + n * .4; w = 5.2; h1 = w * (.66 * 480) / (.62 * 512); z = g + 12.6
    for i in (3, 9, 0, 1):
        u, v, du, dv = cell_p(i); sign(c, p, t, n, z + h1 / 2, w, h1, (u + du * .19, v + dv * .04, du * .62, dv * .66), 1.); z += h1
    marco(p, t, n, (z + g + 12.6) / 2, w, z - g - 12.6); glow.append((*(p + n * 5), np.array([1., .6, .85]), 1., 11))
    # letras corporeas: "jishaku", iman
    pol, an = letras('JISHAKU'); k = 1.9; x0 = ini + d * (1.2 if d @ t > 0 else 1.2 + an * k) + n * .15; zb = g + 9.9
    for q in pol:
        q = shapely.geometry.polygon.orient(q); ex = np.array(q.exterior.coords)[:-1]; hh = [np.array(r.coords)[:-1] for r in q.interiors]; ix = tri(ex, hh); a = np.vstack([ex] + hh) * k; xy = x0 + a[:, :1] * t
        face('cartel', c, np.column_stack((xy + n * .45, zb + a[:, 1])), ix, np.array([*n, 0.]), [rojo] * len(a), None, (1, 1, 1, 1.2), None)
        for r in [ex] + hh:
            for a_, b_ in zip(r, np.roll(r, -1, 0)):
                e = (b_ - a_) * k; l = np.hypot(*e)
                if l < .05: continue
                nn = np.array([*(t * e[1] / l), -e[0] / l]); A, B = x0 + t * a_[0] * k, x0 + t * b_[0] * k; za, zc = zb + a_[1] * k, zb + b_[1] * k
                face('cartel', c, np.array([(*A, za), (*B, zc), (*(B + n * .45), zc), (*(A + n * .45), za)]), np.array([[0, 1, 2], [0, 2, 3]]), nn, [rojo] * 4, None, (.45, .45, .45, .3), None)
    glow.append((*(ini + d * 5 + n * 2.5), np.array([1., .15, .12]), 1.1, 8))
    # vigas en V sobre la entrada
    for L, m, t, n in (oeste, sur):
        g = float(ht(*(m + n))); a = m - t * (L / 2 - .5); N = int(min(L, 26) / 2.6)
        if (L, ) == (oeste[0], ): a = ini + d * .5 if d @ t > 0 else ini + d * (.5 + N * 2.6)
        for i in range(N):
            for s in (0, 1):
                A, B = a + t * (i + s * .5) * 2.6 + n * .3, a + t * (i + .5 + s * .5) * 2.6 + n * .3; za, zc = (g + 8.6, g + 5.8) if s == 0 else (g + 5.8, g + 8.6)
                face('cartel', c, np.array([(*A, za - .16), (*B, zc - .16), (*B, zc + .16), (*A, za + .16)]), np.array([[0, 1, 2], [0, 2, 3]]), np.array([*n, 0.]), [blanco] * 4, None, (.62, .64, .68, 0), None)
        for zz in (5.7, 8.7): losa(a + n * .32, a + t * N * 2.6 + n * .32, g + zz - .1, g + zz + .1, n, blanco)
    # kiosco de castanas en la ochava: cartel rojo vertical, toldo verde y mostrador
    L, m, t, n = och; g = float(ht(*(m + n * 2))); p = m + t * (L / 2 - 2.4)
    sign(c, p + n * .5, t, n, g + 8.4, 1.5, 7.0, cell_v(5), 1.1); marco(p + n * .5, t, n, g + 8.4, 1.5, 7.0)
    q = p; a, b = q - t * 2.1, q + t * 2.1; A = np.array([(*(a + n * 1.5), g + 2.5), (*(b + n * 1.5), g + 2.5), (*(b + n * .12), g + 3.3), (*(a + n * .12), g + 3.3)])
    face('cartel', c, A, np.array([[0, 1, 2], [0, 2, 3]]), np.array([*(n * .5), .86]), [verde] * 4, None, (.9, .9, .9, .25), None); face('cartel', c, A, np.array([[0, 2, 1], [0, 3, 2]]), np.array([*(-n * .5), -.86]), [verde] * 4, None, (.5, .5, .5, .1), None)
    losa(a + n * 1.5, b + n * 1.5, g + 2.25, g + 2.5, n, verde, .25); glow.append((*(q + n * 1.8), np.array([1., .8, .5]), 1.2, 4))
    # azotea: baranda de cerchas en la ochava y sobre la avenida, apoyada en el techo de cada ala
    alas = [(Polygon(r[:, :2]).buffer(0), float(r[:, 2].mean()) - BASE) for r, hs, n in o.faces if n[2] > .9]
    def techo(p): q = [z for a, z in alas if a.distance(Point(p)) < .3]; return max(q) if q else top
    for L, m, t, n in (och, oeste, sur):
        L = min(L, 30); m0 = m if L < 15 else (ini + d * L / 2 if n is oeste[3] else m); N = max(2, int(L / 3.2)); h = 4.0; px = [m0 + t * (i / N - .5) * (L - .6) - n * .9 for i in range(N + 1)]; tz = [techo(x - n * .6) for x in px]
        for i, x in enumerate(px):
            tubo(c, x - t * .09, x + t * .09, tz[i] - .1, tz[i] + h, n); tubo(c, x - n * .09, x + n * .09, tz[i] - .1, tz[i] + h, t)
            if i == N or abs(tz[i] - tz[i + 1]) > .5: continue
            y, z = px[i + 1], tz[i]
            for za, zc in ((z + .1, z + h) if i % 2 else (z + h, z + .1), (z + h, z + h), (z + h / 2, z + h / 2)):
                for s in (1, -1): Q = np.array([(*x, za - .08), (*y, zc - .08), (*y, zc + .08), (*x, za + .08)]); face('cartel', c, Q, np.array([[0, 1, 2], [0, 2, 3]])[:, ::s], np.array([*(n * s), 0.]), [(4090 / AT,) * 2] * 4, None, (.5, .5, .5, 0), None)
    print('hito armado', len(pol), 'letras')
