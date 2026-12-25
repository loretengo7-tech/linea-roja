"""Casas japonesas a partir de la planta real: paredes, techo a dos o cuatro aguas con alero, y el alerito de la planta baja que da a la calle.
Las caras salen como en leer.py: (anillo [este, norte, cota], huecos), en sentido antihorario visto de afuera."""
import math
import numpy as np
from shapely.geometry import Point, Polygon, box
from shapely.ops import unary_union

EST = {'casa': 8, 'machiya': 13, 'ryokan': 13, 'kura': 14, 'gassho': 'gassho', 'kaya': 'gassho', 'funaya': 13, 'cobertizo': 8}


def caja(f, z, h):
    """Prisma simple con techo plano y pretil."""
    f = max(f.geoms, key=lambda q: q.area) if f.geom_type != 'Polygon' else f; c = np.array(f.simplify(.2).exterior.coords)[:-1]
    if not f.exterior.is_ccw: c = c[::-1]
    o = [(np.column_stack((c, np.full(len(c), z + h))), [])]
    for a, b in zip(c, np.roll(c, -1, 0)): o.append((np.array([(*a, z), (*b, z), (*b, z + h), (*a, z + h)]), []))
    return o


def _marco(p):
    r = np.array(p.minimum_rotated_rectangle.exterior.coords)[:4]
    if len(r) < 4: return None
    e = [np.linalg.norm(r[1] - r[0]), np.linalg.norm(r[2] - r[1])]; k = int(e[1] > e[0]); u = (r[k + 1] - r[k]) / max(e[k], 1e-6); return r.mean(0), u, e[k], e[1 - k]


def partes(p, prof=0):
    """Planta partida en rectangulos: [(centro, direccion del largo, largo, ancho)]."""
    m = _marco(p)
    if m is None or p.area < 6: return []
    c, u, L, A = m; v = np.array([-u[1], u[0]]); llena = p.area / max(L * A, .1)
    if llena < .82 and prof < 3 and p.area > 40:
        q = np.array(p.exterior.coords) - c; mejor = None
        for e, o, T in ((u, v, L), (v, u, A)):
            for s in np.unique(np.round(q @ e, 1)):
                if abs(s) > T / 2 - 1.8: continue
                R = 200.; h = Polygon([c + e * s - o * R, c + e * s + o * R, c + e * (s + R) + o * R, c + e * (s + R) - o * R]); a, b = p.intersection(h), p.difference(h); k = 0
                for g in (a, b):
                    for w in getattr(g, 'geoms', [g]):
                        if w.geom_type == 'Polygon' and w.area > .5: k += w.minimum_rotated_rectangle.area
                if mejor is None or k < mejor[0]: mejor = (k, a, b)
        if mejor and mejor[0] < L * A * .9:
            return [r for g in mejor[1:] for w in getattr(g, 'geoms', [g]) if w.geom_type == 'Polygon' for r in partes(w, prof + 1)]
    k = math.sqrt(min(1, llena + .04)); return [(c, u, L * k, A * k)]


def rect(c, u, L, A): v = np.array([-u[1], u[0]]); return np.array([c - u * L / 2 - v * A / 2, c + u * L / 2 - v * A / 2, c + u * L / 2 + v * A / 2, c - u * L / 2 + v * A / 2])


def losa(o, P, g):
    """Faldon con espesor: cara de arriba, cara de abajo y cantos."""
    P = np.asarray(P, float); w, r, b = o; r.append((P, [])); Q = P - [0, 0, g]; b.append((Q[::-1], []))
    for i in range(len(P)): j = (i + 1) % len(P); w.append((np.array([Q[i], Q[j], P[j], P[i]]), []))


def casa(f, z, n, tipo, rng, calle):
    f = max(f.geoms, key=lambda q: q.area) if f.geom_type != 'Polygon' else f
    alto, pend, al, ver = {'casa': (2.9 * n + .2, .42, .55, .35), 'machiya': (2.75 * min(n, 2) + .1, .36, .85, .45), 'kura': (2.9 * n + .3, .52, .35, .25), 'ryokan': (3.05 * max(n, 3 if f.area > 90 else 2) + .2, .40, .9, .6), 'gassho': (3.1, 1.62, .9, .7), 'kaya': (2.9, 1.0, 1.1, .8), 'funaya': (5.3, .5, .6, .7), 'cobertizo': (2.4, .3, .4, .3)}[tipo]
    alto = float(alto + rng.uniform(-.15, .35)); o = ([], [], []); F = []; cuatro = tipo in ('casa', 'ryokan') and rng.random() < .35; R = partes(f) or [(np.array(f.centroid.coords[0]), np.array([1., 0]), 4., 4.)]; R.sort(key=lambda r: -r[2] * r[3])
    for i, (c, u, L, A) in enumerate(R):
        if A < 1.6 and i: continue
        if tipo in ('gassho', 'kaya') and i == 0 and L < A * 1.1: u = np.array([-u[1], u[0]]); L, A = A, L
        v = np.array([-u[1], u[0]]); h = alto if i == 0 else alto - (1.0 if n < 2 or L * A > .55 * R[0][2] * R[0][3] else 2.7); h = max(h, 2.3); q = rect(c, u, L, A); F.append(Polygon(q)); k = min(pend, 9.5 / A) if tipo not in ('gassho', 'kaya') else pend; cum = z + h + k * A / 2; hip = (cuatro or tipo == 'kaya' and i == 0) and L > A * 1.15
        for a, b in zip(q, np.roll(q, -1, 0)): o[0].append((np.array([(*a, z), (*b, z), (*b, z + h), (*a, z + h)]), []))
        E = h - al * k; g = .5 if tipo in ('gassho', 'kaya') else .16
        P = lambda x, y, zz: (*(c + u * x + v * y), z + zz); X, Y = L / 2 + (al if hip else ver), A / 2 + al; top = h + k * A / 2
        if hip:
            m = max(L / 2 - A / 2, .2)
            losa(o, [P(-X, -Y, E), P(X, -Y, E), P(m, 0, top), P(-m, 0, top)], g); losa(o, [P(X, Y, E), P(-X, Y, E), P(-m, 0, top), P(m, 0, top)], g)
            losa(o, [P(X, -Y, E), P(X, Y, E), P(m, 0, top)], g); losa(o, [P(-X, Y, E), P(-X, -Y, E), P(-m, 0, top)], g)
        else:
            losa(o, [P(-X, -Y, E), P(X, -Y, E), P(X, 0, top), P(-X, 0, top)], g); losa(o, [P(X, Y, E), P(-X, Y, E), P(-X, 0, top), P(X, 0, top)], g)
            o[0].append((np.array([P(L / 2, -A / 2, h), P(L / 2, A / 2, h), P(L / 2, 0, top)]), [])); o[0].append((np.array([P(-L / 2, A / 2, h), P(-L / 2, -A / 2, h), P(-L / 2, 0, top)]), []))
            if tipo != 'cobertizo' and L > 6:      # caballete
                r = np.array([P(-X, -.16, top - .05), P(X, -.16, top - .05), P(X, .16, top - .05), P(-X, .16, top - .05)]); r2 = r + [0, 0, .28]; o[1].append((r2, []))
                for a in range(4): b = (a + 1) % 4; o[0].append((np.array([r[a], r[b], r2[b], r2[a]]), []))
        if h > 4.8 and tipo in ('machiya', 'ryokan', 'casa') and (tipo != 'casa' or rng.random() < .45):      # alerito de la planta baja
            for a, b in zip(q, np.roll(q, -1, 0)):
                ln = np.linalg.norm(b - a)
                if ln < 3: continue
                t = (b - a) / ln; e = np.array([t[1], -t[0]])
                if calle.distance(Point(*((a + b) / 2 + e * 1.6))) > 2.2: continue
                d = .95; losa(o, [(*(a + e * d - t * .1), z + 2.95), (*(b + e * d + t * .1), z + 2.95), (*(b + t * .1), z + 3.32), (*(a - t * .1), z + 3.32)], .10)
    p = unary_union(F).buffer(.01); p = max(p.geoms, key=lambda q: q.area) if p.geom_type != 'Polygon' else p
    return o[0], o[1], o[2], EST[tipo], p
