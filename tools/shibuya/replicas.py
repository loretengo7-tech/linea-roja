"""Replicas: edificios reales copiados a mano desde fotos libres (Wikimedia Commons, KartaView), redibujados en estilo anime.
Los datos de cada barrio estan en replicas_<zona>.py. Una fachada es un `Frente`: una linea de puntos (este, norte) recorrida de izquierda a
derecha como se la ve desde la calle; `u` = metros a lo largo, `z` = metros sobre la vereda, `d` = metros hacia afuera.
Todo va en la capa 'replica' de la malla, con su propio atlas (replicas.webp) y sombreador (shib_replica)."""
import importlib, math, os
import numpy as np
from shapely.geometry import LineString, Point
import replica_arte as RA
lin = lambda c: tuple((q / 255) ** 2.2 for q in RA.rgb(c))


class Replicas:
    def __init__(s, zona, ht):
        s.ht, s.zona = ht, zona; s.at = RA.Atlas(); s.q = []; s.glow = []; s.frentes = []; s.pantallas = []; s.libre = []; s.edif = set(); s.n = 0
        try: m = importlib.import_module('replicas_' + zona)
        except ModuleNotFoundError: return
        m.armar(s)

    def marca(s, i, vert):
        """Casilla del cartel de la cadena `i` (marcas.py)."""
        import marcas
        k = f'm{i}{"v" if vert else "h"}'; s.at.pide(k, *((56, 224) if vert else (288, 56)), marcas.dibujo(i, vert)); return k

    def arte(s, k, w, h, fn): return s.at.pide(k, w, h, fn)

    def cara(s, P, n, cel, uv=((0, 1), (1, 1), (1, 0), (0, 0)), col='ffffff', e=0.):
        """Cuadrilatero P (este, norte, z) en orden antihorario visto de frente: abajo izq, abajo der, arriba der, arriba izq."""
        s.at.pide(cel); s.q.append((np.array(P, float), np.array(n, float), cel, np.array(uv, float), lin(col), e))

    def luz(s, p, col, f, r): s.glow.append((float(p[0]), float(p[1]), np.array(lin(col)) ** .6, f, r))

    def viga(s, a, b, g, col='c8ccd4', mat='liso', e=0.):
        """Barra de seccion cuadrada entre dos puntos (este, norte, z absoluta)."""
        a, b = np.array(a, float), np.array(b, float); w = b - a; w /= np.linalg.norm(w); k = np.array([0, 0, 1.]) if abs(w[2]) < .9 else np.array([1., 0, 0]); x = np.cross(w, k); x /= np.linalg.norm(x); y = np.cross(x, w); g /= 2
        for n, m in ((x, y), (-x, -y), (y, -x), (-y, x)):
            o = n * g; r = m * g; Q = [a + o - r, a + o + r, b + o + r, b + o - r]
            if np.cross(Q[1] - Q[0], Q[2] - Q[0]) @ n < 0: Q = [Q[1], Q[0], Q[3], Q[2]]
            s.cara(Q, n, mat, col=col, e=e)

    def frente(s, *pts, **k): f = Frente(s, pts, **k); s.frentes.append(f); return f

    def tapa(s, cen, n):
        """La pared generica (centro, normal) queda detras de una replica: sin carteles sorteados."""
        return any(f.linea.distance(Point(cen)) < 2.6 for f in s.frentes if f.tapa)

    def emitir(s, face, ruta):
        if not s.q: return
        im, u = s.at.arma(ruta); M = {k: v for k, v in s.at.uv.items()}
        for P, n, cel, uv, col, e in s.q:
            a, b, c, d = M[cel]; q = np.column_stack((a + uv[:, 0] * c, b + uv[:, 1] * d)); face('replica', P[:, :2].mean(0), P, np.array([[0, 1, 2], [0, 2, 3]]), n, q, None, (*col, e), None)
        print('replicas', len(s.frentes), 'frentes', len(s.q) * 2, 'triangulos, atlas', im.size, f'{u:.0%}', len(s.at.c), 'dibujos, escala', round(s.at.escala, 2))


class Frente:
    def __init__(s, R, pts, d=.14, g=None, tapa=True):
        s.R = R; P = np.array(pts, float); s.P = P; e = np.diff(P, axis=0); s.l = np.hypot(*e.T); s.t = e / s.l[:, None]; s.n = np.column_stack((s.t[:, 1], -s.t[:, 0])); s.c = np.concatenate([[0], np.cumsum(s.l)]); s.L = float(s.c[-1]); s.d = d; s.tapa = tapa; s.linea = LineString(P)
        # en las esquinas el desplazamiento va por la bisectriz: las placas se juntan sin rendija
        s.v = [s.n[0]] + [(a + b) / max(1 + a @ b, .4) for a, b in zip(s.n[:-1], s.n[1:])] + [s.n[-1]]
        m = s.p(s.L / 2, 1.5); s.g = float(R.ht(*m)) if g is None else g

    def seg(s, u): return int(np.clip(np.searchsorted(s.c, u, 'right') - 1, 0, len(s.l) - 1))

    def p(s, u, d=0.):
        i = s.seg(u); k = np.clip((u - s.c[i]) / s.l[i], -9, 9); q = s.P[i] + s.t[i] * (u - s.c[i])
        return q + (s.v[i] * (1 - k) + s.v[i + 1] * k if 0 <= k <= 1 and len(s.l) > 1 else s.n[i]) * d

    def nor(s, u): return s.n[s.seg(u)]

    def cortes(s, u0, u1): return [u0] + [c for c in s.c[1:-1] if u0 + .02 < c < u1 - .02] + [u1]

    def tira(s, u0, u1, z0, z1, cel, d=0., col='ffffff', e=0., uv=(0, 0, 1, 1)):
        """Placa que sigue la curva del frente. uv = recorte del dibujo (x0, y0, x1, y1)."""
        C = s.cortes(u0, u1); d += s.d
        for a, b in zip(C[:-1], C[1:]):
            m = (a + b) / 2; n = s.nor(m); A, B = s.p(a + 1e-6, d), s.p(b - 1e-6, d); k = lambda q: uv[0] + (uv[2] - uv[0]) * (q - u0) / (u1 - u0)
            s.R.cara([(*A, s.g + z0), (*B, s.g + z0), (*B, s.g + z1), (*A, s.g + z1)], (*n, 0), cel, ((k(a), uv[3]), (k(b), uv[3]), (k(b), uv[1]), (k(a), uv[1])), col, e)

    def piel(s, z0, z1, mat, tam=(4.8, 4.8), u0=0., u1=None, col='ffffff', e=0., d=0.):
        """Muro cubierto con un mosaico: un cuadrilatero por repeticion (cortado en los bordes)."""
        u1 = s.L if u1 is None else u1; nu = max(1, round((u1 - u0) / tam[0])); nz = max(1, round((z1 - z0) / tam[1])) if tam[1] < (z1 - z0) * 1.5 else 1; fu = (u1 - u0) / tam[0] if (u1 - u0) < tam[0] * .75 else 1; fz = min(1, (z1 - z0) / tam[1]) if nz == 1 and (z1 - z0) < tam[1] * .75 else 1
        if mat in ('liso', 'luz'): nu = nz = 1; fu = fz = 1
        for i in range(nu):
            for j in range(nz): s.tira(u0 + (u1 - u0) * i / nu, u0 + (u1 - u0) * (i + 1) / nu, z0 + (z1 - z0) * j / nz, z0 + (z1 - z0) * (j + 1) / nz, mat, d, col, e, (0, 0, fu, fz))

    def caja(s, u0, u1, z0, z1, d0, d1, mat='liso', col='ffffff', e=0., uv=(0, 0, 1, 1), canto=None, atras=False):
        """Volumen que sobresale de d0 a d1: frente, costados y tapas."""
        canto = canto or RA.mez(col, '3a3850', .35); s.tira(u0, u1, z0, z1, mat, d1, col, e, uv); C = s.cortes(u0, u1); D0, D1 = d0 + s.d, d1 + s.d; g = s.g
        for u, k in ((u0 + 1e-6, -1), (u1 - 1e-6, 1)):
            A, B = s.p(u, D0), s.p(u, D1); s.R.cara([(*A, g + z0), (*B, g + z0), (*B, g + z1), (*A, g + z1)], (*(s.R_t(u) * k), 0), 'liso', col=canto, e=e * .3)
        for a, b in zip(C[:-1], C[1:]):
            A0, A1, B0, B1 = s.p(a + 1e-6, D0), s.p(a + 1e-6, D1), s.p(b - 1e-6, D0), s.p(b - 1e-6, D1)
            s.R.cara([(*A1, g + z1), (*B1, g + z1), (*B0, g + z1), (*A0, g + z1)], (0, 0, 1), 'liso', col=RA.mez(canto, 'ffffff', .25)); s.R.cara([(*A0, g + z0), (*B0, g + z0), (*B1, g + z0), (*A1, g + z0)], (0, 0, -1), 'liso', col=RA.mez(canto, '1a1828', .4))
        if atras:
            for a, b in zip(C[:-1], C[1:]): A, B = s.p(a + 1e-6, D0), s.p(b - 1e-6, D0); s.R.cara([(*B, g + z0), (*A, g + z0), (*A, g + z1), (*B, g + z1)], (*-s.nor((a + b) / 2), 0), 'liso', col='4a4e5a')

    def R_t(s, u): return s.t[s.seg(u)]

    def cartel(s, u, z, w, h, k, fn=None, px=None, d=.22, e=1., canto='4a4c58', luz=None):
        """Cartel centrado en (u, z). `px` = pixeles por metro (por defecto, segun el tamano)."""
        if fn: px = px or min(60, 560 / max(w, h)); s.R.arte(k, max(32, round(w * px)), max(24, round(h * px)), fn)
        u0, u1 = max(u - w / 2, .0), min(u + w / 2, s.L); s.caja(u0, u1, z - h / 2, z + h / 2, 0, d, k, e=e, canto=canto)
        if luz: s.R.luz(s.p(u, 3), luz, min(1.2, .35 + w * h / 60), 5 + max(w, h) * .6)

    def bandera(s, u, z, w, h, k, fn=None, px=None, e=1., canto='4a4c58', sep=.25, gr=.22, luz=None):
        """Cartel perpendicular a la pared, con el mismo dibujo de los dos lados."""
        if fn: px = px or min(80, 760 / max(w, h)); s.R.arte(k, max(32, round(w * px)), max(24, round(h * px)), fn)
        n, t, g = s.nor(u), s.R_t(u), s.g; a, b = s.p(u, s.d + sep), s.p(u, s.d + sep + w); x = t * gr / 2; z0, z1 = g + z - h / 2, g + z + h / 2
        s.R.cara([(*(b + x), z0), (*(a + x), z0), (*(a + x), z1), (*(b + x), z1)], (*t, 0), k, e=e); s.R.cara([(*(a - x), z0), (*(b - x), z0), (*(b - x), z1), (*(a - x), z1)], (*-t, 0), k, e=e)
        s.R.cara([(*(b - x), z0), (*(b + x), z0), (*(b + x), z1), (*(b - x), z1)], (*n, 0), 'liso', col=canto)
        for zz, m in ((z1, 1), (z0, -1)): Q = [(*(a - x), zz), (*(a + x), zz), (*(b + x), zz), (*(b - x), zz)]; s.R.cara(Q if m > 0 else Q[::-1], (0, 0, m), 'liso', col=canto)
        for zz in (z0 + h * .15, z1 - h * .15): s.R.viga((*s.p(u, 0), zz), (*a, zz), .1, '6a6e7a')
        if luz: s.R.luz(s.p(u, 1.8), luz, .4, 5)

    def valla(s, u, z, w, h, k, fn=None, px=None, d=-1.2, e=1., patas=1.6, luz=None, curva=False, uv=(0, 0, 1, 1)):
        """Cartelera de azotea sobre bastidor: `z` es el borde de abajo; detras va el reticulado."""
        if fn: px = px or min(60, 900 / max(w, h)); s.R.arte(k, round(w * px), round(h * px), fn)
        D = s.d; s.d = 0
        if curva: s.caja(u - w / 2, u + w / 2, z, z + h, d - .3, d, k, e=e, atras=True, uv=uv)
        else:
            n, t = s.nor(u), s.R_t(u); c = s.p(u, d); a, b = c - t * w / 2, c + t * w / 2; z0, z1 = s.g + z, s.g + z + h; q = -n * .3
            s.R.cara([(*a, z0), (*b, z0), (*b, z1), (*a, z1)], (*n, 0), k, e=e); s.R.cara([(*(b + q), z0), (*(a + q), z0), (*(a + q), z1), (*(b + q), z1)], (*-n, 0), 'cercha', ((0, 1), (w / 8, 1), (w / 8, 0), (0, 0)) if w <= 8 else ((0, 1), (1, 1), (1, 0), (0, 0)))
            for p, r in ((a, -t), (b, t)): Q = [(*p, z0), (*(p + q), z0), (*(p + q), z1), (*p, z1)]; Q = Q if r @ t > 0 else [Q[1], Q[0], Q[3], Q[2]]; s.R.cara(Q, (*r, 0), 'liso', col='5a5e6a')
            s.R.cara([(*a, z1), (*b, z1), (*(b + q), z1), (*(a + q), z1)], (0, 0, 1), 'liso', col='7a7e8a')
            N = max(2, round(w / 3))
            for i in range(N + 1):
                x = a + (b - a) * (i / N * .96 + .02) + q; s.R.viga((*x, z0 - patas), (*x, z1), .16, '8a8e9a'); s.R.viga((*(x - n * 1.8), z0 - patas), (*x, z0 + h * .55), .12, '8a8e9a')
            for zz in (z0 - patas * .5, z0): s.R.viga((*(a + q), zz), (*(b + q), zz), .12, '8a8e9a')
        s.d = D
        if luz: s.R.luz(s.p(u, d + 5), luz, min(1.2, .4 + w * h / 90), 8 + w * .5)

    def pantalla(s, u, z, w, h, d=.4):
        """Pantalla animada: cuatro cuadros apilados del atlas que el material va pasando."""
        s.caja(u - w / 2 - .2, u + w / 2 + .2, z - h / 2 - .2, z + h / 2 + .2, 0, d, col='22242e'); r = w / h; k = 'ancha' if r > 2.6 else ('cuadrada' if r < 1.25 else 'media')
        s.tira(u - w / 2, u + w / 2, z - h / 2, z + h / 2, s.R.arte('p_' + k, {'ancha': 1024, 'cuadrada': 256, 'media': 456}[k], 1024, __import__('replica_dibujos').PANTALLA), d + .06, e=2., uv=(0, 0, 1, .25)); s.R.luz(s.p(u, 9), '8fb0ff', 2.2 * w * h / 90, 17)


def arco(cx, cy, r, a0, a1, k=8):
    """Puntos de un arco (grados, 0 = este, antihorario)."""
    return [(cx + r * math.cos(math.radians(a0 + (a1 - a0) * i / k)), cy + r * math.sin(math.radians(a0 + (a1 - a0) * i / k))) for i in range(k + 1)]
