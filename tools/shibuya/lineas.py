"""Arregla la raya blanca de los callejones (ver lineas.gd): saca los tramos que se meten en la boca de un pasaje y alisa los escalones que hacia
donde el borde del terreno salta medio metro. Uso: python3 tools/shibuya/lineas.py <carpeta> <barrio> ..."""
import os, sys, math
import numpy as np, shapely
from shapely.ops import unary_union
from scipy.spatial import cKDTree


class Cerca:
    """Distancia de muchos puntos a una linea larga: la linea va partida en tramos"""
    def __init__(s, g):
        c, i = shapely.get_coordinates(shapely.get_parts(g), return_index=True); j = i[1:] == i[:-1]; s.t = shapely.STRtree(shapely.linestrings(np.stack([c[:-1][j], c[1:][j]], 1)))
    def __call__(s, p):
        p = np.asarray(p); q = p.reshape(-1, 2); d = np.full(len(q), 99.0); (i, _), v = s.t.query_nearest(shapely.points(q), return_distance=True, all_matches=False); d[i] = v; return d.reshape(p.shape[:-1])


def raya(todo):
    """El mismo borde de calzada que dibuja barrio.py"""
    s = todo.buffer(-1.55, join_style="round").buffer(1.10, 3, join_style="round"); return unary_union([g for g in getattr(s, "geoms", [s]) if g.geom_type == "Polygon" and g.area > 90]).boundary


def alisar(g, es_boca, paso=.5, sig=3.2):
    """Puntos de la raya y cuanto se corre cada uno. Las esquinas de verdad quedan donde estan."""
    O, D = [], []
    for l in shapely.get_parts(g):
        L = l.length
        if L < 12: continue
        n = int(L / paso); ce = l.is_ring; t = np.arange(n) * L / n; P = shapely.get_coordinates(shapely.line_interpolate_point(l, t)); Q = P.copy(); b = es_boca(P)
        if b.any() and not b.all():      # la boca se cruza derecho
            i = np.arange(n); ok = np.nonzero(~b)[0]; x = np.r_[ok - n, ok, ok + n] if ce else ok
            for c in (0, 1): Q[:, c] = np.interp(i, x, np.tile(P[ok, c], 3) if ce else P[ok, c])
        m = int(4 * sig / paso); k = np.exp(-.5 * (np.arange(-m, m + 1) * paso / sig) ** 2); k /= k.sum(); ex = np.take(Q, np.arange(-m, n + m), 0, mode="wrap") if ce else np.r_[2 * Q[:1] - Q[m:0:-1], Q, 2 * Q[-1:] - Q[-2:-m - 2:-1]] if n > m + 2 else None
        if ex is None: continue
        q = np.stack([np.convolve(ex[:, c], k, "valid") for c in (0, 1)], 1)
        s2 = np.array(l.simplify(.9).coords); a = np.diff(s2, axis=0); a = np.r_[a, a[:1]] if ce else a; gi = np.abs(np.arctan2(a[:-1, 0] * a[1:, 1] - a[:-1, 1] * a[1:, 0], (a[:-1] * a[1:]).sum(1))); pu = s2[1:len(gi) + 1][gi > .30]
        w = np.ones(n) if not len(pu) else np.clip((cKDTree(pu).query(P)[0] - 2.5) / 5.0, 0, 1); w = w * w * (3 - 2 * w); d = (q - P) * w[:, None]; z = np.hypot(*d.T); d *= np.minimum(1, .40 / np.maximum(z, 1e-6))[:, None]
        O.append(P); D.append(d)
    return (np.concatenate(O), np.concatenate(D)) if O else (np.zeros((1, 2)) + 1e6, np.zeros((1, 2)))


def esquinas(todo):
    """Vertices que entran en la calle: las esquinas de las manzanas"""
    o = []
    for g in getattr(todo, "geoms", [todo]):
        for r in (g.exterior, *g.interiors):
            r = np.array(shapely.simplify(shapely.LinearRing(r.coords), .06).coords)[:-1]
            if len(r) < 3: continue
            a = r - np.roll(r, 1, 0); b = np.roll(r, -1, 0) - r; cr = a[:, 0] * b[:, 1] - a[:, 1] * b[:, 0]; ar = .5 * np.sum(r[:, 0] * np.roll(r, -1, 0)[:, 1] - np.roll(r, -1, 0)[:, 0] * r[:, 1]); s = np.sign(ar) * (1 if r is not None else 1)
            an = np.abs(np.arctan2(cr, (a * b).sum(1))); hueco = not np.allclose(r[0], np.array(g.exterior.coords)[0]) and len(g.interiors) and shapely.LinearRing(r).within(shapely.Polygon(g.exterior)) and not shapely.LinearRing(r).equals(g.exterior)
            o.append(r[((cr * s < 0) != bool(hueco)) & (an > .35)])
    return np.concatenate(o) if o else np.zeros((0, 2))


def boca(p, borde, esq):
    """True donde la raya esta cruzando una boca: lejos del borde, y lo mas cercano es una esquina"""
    d = borde(p); v, _ = cKDTree(esq).query(p); return (d > .57) & (v < d + .05)


if __name__ == "__main__":
    for z in sys.argv[2:]:
        q = np.fromfile(f"{sys.argv[1]}/{z}.suelo", "<f4").reshape(-1, 9); k = q[:, 2].astype(int); T = q[:, 3:].reshape(-1, 3, 2).astype(float); sal = f"{sys.argv[1]}/{z}.lineas"
        ar = np.abs(np.cross(np.c_[T[:, 1] - T[:, 0], np.zeros(len(T))], np.c_[T[:, 2] - T[:, 0], np.zeros(len(T))])[:, 2]); cal = np.isin(k, [0, 1, 7, 8, 25, 26, 28]) & (ar > 1e-5)
        if not (k == 1).any(): open(sal, "wb").close(); print(z, "sin callejones"); continue
        todo = unary_union(shapely.buffer(shapely.polygons(T[cal]), .012, join_style="mitre")).buffer(.04, join_style="mitre").buffer(-.05, join_style="mitre"); al = unary_union(shapely.buffer(shapely.polygons(T[(k == 1) & (ar > 1e-5)]), .02)).buffer(.2)
        ry = raya(todo); r = ry; esq = esquinas(todo); w = np.nonzero(k == 7)[0]; c = T[w].mean(1); shapely.prepare(al); r = Cerca(r)
        es = (r(c) < .10) & (r(T[w]).max(1) < .16) & shapely.contains(al, shapely.points(c)); m = es & boca(c, Cerca(todo.boundary), esq)
        if m.any(): m |= es & (cKDTree(c[m]).query(c)[0] < .75)
        # pedacitos sueltos que quedan entre dos bocas
        res = np.nonzero(es & ~m)[0]; n0 = int(m.sum())
        if len(res):
            g = unary_union(shapely.buffer(shapely.polygons(T[w[res]]), .03)); ch = [x for x in getattr(g, "geoms", [g]) if x.length < 3.4]
            if ch: m[res] |= shapely.STRtree(ch).query_nearest(shapely.points(c[res]), return_distance=True, all_matches=False)[1] < .01
        bo = Cerca(todo.boundary); O, D = alisar(ry, lambda p: boca(p, bo, esq)); u = np.nonzero(es & ~m)[0]; ds, i = cKDTree(O).query(T[w[u]].reshape(-1, 2), k=2); pe = 1 / (ds + .02); co = (D[i] * pe[:, :, None]).sum(1) / pe.sum(1)[:, None]; co[ds[:, 0] > .8] = 0; co = co.reshape(-1, 3, 2); mu = np.hypot(co[:, :, 0], co[:, :, 1]).max(1) > .015
        f = np.concatenate([np.c_[q[w[m], :2], np.zeros(m.sum()), np.zeros((m.sum(), 6))], np.c_[q[w[u[mu]], :2], np.ones(mu.sum()), (T[w[u[mu]]] + co[mu]).reshape(-1, 6)]]).astype("<f4"); f.tofile(sal); print("corridos", int(mu.sum()), "hasta", round(float(np.hypot(co[:, :, 0], co[:, :, 1]).max()), 2), end=" "); print(z, "raya", int(es.sum()), "bocas", n0, "sueltos", int(m.sum()) - n0, "de", len(w), "blancos")
