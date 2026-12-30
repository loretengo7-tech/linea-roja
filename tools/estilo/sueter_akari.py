#!/usr/bin/env python3
"""El sueter grande de Akari: molde propio (un tubo ancho con mangas y un hombro caido) que Blender deja caer sobre su cuerpo, asi las arrugas son de verdad.

    PYTHONPATH=CARPETA_CON_BPY:CARPETA_CON_SKIMAGE python3 tools/estilo/sueter_akari.py molde.npz      # despues lo usa cuerpo_akari.py
"""
import sys
import numpy as np, bpy
from scipy.spatial import cKDTree
from skimage.measure import marching_cubes
import cuerpo_akari as c
sua = c.sua; HO, CO, MA = np.array([.1089, 1.2554, -.0488]), np.array([.2729, 1.1059, -.0508]), np.array([.4215, .9741, .0330])      # hombro, codo y muñeca de f_akai


def brazo(p, lado):
    """Distancia al eje del brazo y cuanto se avanzo (0 hombro, 1 codo, 2 muñeca)."""
    q = p * [lado, 1, 1]; D, T = np.full(len(p), 9.), np.zeros(len(p))
    for k, (a, b) in enumerate(((HO, CO), (CO, MA))): d = b - a; t = np.clip((q - a) @ d / (d @ d), 0, 1.35 if k else 1); e = np.linalg.norm(q - a - t[:, None] * d, axis=1); m = e < D; D[m], T[m] = e[m], (t + k)[m]
    return D, T


def ruedo(p):
    """Altura contada desde un ruedo en diagonal: mas largo del lado derecho, mas corto del izquierdo."""
    return p[:, 1] - .28 * np.clip(p[:, 0], -.2, .2) * sua(-p[:, 1], -1.10, -.88)


def campo(p):
    y = ruedo(p) + .040 * (1 - sua(p[:, 1], .92, 1.18)); rx = np.interp(y, [.86, .89, .95, 1.05, 1.15, 1.22, 1.27, 1.30], [.190, .200, .202, .180, .172, .158, .115, .055]); rz = np.interp(y, [.86, .89, .95, 1.05, 1.15, 1.22, 1.27, 1.30], [.168, .172, .160, .132, .136, .108, .080, .045]); cz = np.interp(y, [.85, 1.1, 1.25], [-.004, .006, -.030])
    f = [(np.hypot(p[:, 0] / rx, (p[:, 2] - cz) / rz) - 1) * np.minimum(rx, rz)]
    for l in (1, -1): d, t = brazo(p, l); f.append(d - np.interp(t, [0, .5, 1, 1.6, 1.85, 2.3], [.062, .057, .053, .056, .044, .040]))
    k = .030; a = np.array(f); return -k * np.log(np.exp(-a / k).sum(0))


def molde(h=.0105):
    ej = [np.arange(-.52, .52, h), np.arange(.74, 1.34, h), np.arange(-.23, .23, h)]; G = np.stack(np.meshgrid(*ej, indexing='ij'), -1); v, f, _, _ = marching_cubes(campo(G.reshape(-1, 3)).reshape(G.shape[:3]), 0.); v = v * h + [e[0] for e in ej]
    t = np.maximum(*[np.where(brazo(v, l)[0] < .13, brazo(v, l)[1], 0) * (v[:, 0] * l > .17) for l in (1, -1)]); cuello = (((v[:, 0] - .034) / .130) ** 2 + ((v[:, 2] + .022) / .098) ** 2 < 1) & (v[:, 1] > 1.19); q = (ruedo(v) > .834) & (t < 1.98) & ~cuello; f = f[q[f].all(1)]; u, i = np.unique(f, return_inverse=True); v, f = v[u], i.reshape(-1, 3); e = np.sort(np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]), 1); e, k = np.unique(e, axis=0, return_counts=True); e = e[k == 1]
    for z in range(30):      # los bordes salen en escalera: se alisan a lo largo del ruedo
        s, m = np.zeros_like(v), np.zeros(len(v)); np.add.at(s, e[:, 0], v[e[:, 1]]); np.add.at(s, e[:, 1], v[e[:, 0]]); np.add.at(m, e.reshape(-1), 1); b = m > 0; v[b] = v[b] * .5 + .5 * s[b] / m[b][:, None]
        if z % 6 == 5: s, m = np.zeros_like(v), np.zeros(len(v)); [(np.add.at(s, f[:, a], v[f[:, c_]]), np.add.at(m, f[:, a], 1)) for a in range(3) for c_ in range(3) if a != c_]; v[~b] = v[~b] * .6 + .4 * s[~b] / m[~b][:, None]
    return v, f


def borde(F):
    e = np.sort(np.concatenate([F[:, [0, 1]], F[:, [1, 2]], F[:, [2, 0]]]), 1); u, n = np.unique(e, axis=0, return_counts=True); return np.unique(u[n == 1])


def main(sale):
    v, f = molde(); bo = borde(f); yb = v[bo]; cu = bo[(yb[:, 1] > 1.15) & (np.abs(yb[:, 0]) < .2)]; print('molde', len(v), len(f), 'borde del cuello', len(cu)); al = lambda a: np.stack([a[:, 0], -a[:, 2], a[:, 1]], 1)
    B, BT = c.maniqui(); bpy.ops.wm.read_factory_settings(use_empty=True); s = bpy.context.scene
    def objeto(n, V, F): m = bpy.data.meshes.new(n); m.from_pydata(al(V).tolist(), [], F.tolist()); m.update(); o = bpy.data.objects.new(n, m); s.collection.objects.link(o); return o
    mu = objeto('cuerpo', B, BT); mu.modifiers.new('c', 'COLLISION'); mu.collision.thickness_outer = .006; mu.collision.cloth_friction = 12
    o = objeto('sueter', v, f); t = np.maximum(brazo(v, 1)[1] * (v[:, 0] > .17), brazo(v, -1)[1] * (v[:, 0] < -.17)); puno = np.maximum(sua(t, 1.74, 1.82), sua(-ruedo(v), -.876, -.856)); d = cKDTree(v[cu]).query(v)[0]
    for n, w in (('fijo', np.clip(1 - d / .012, 0, 1)), ('puno', puno)):
        g = o.vertex_groups.new(name=n)
        for i in np.where(w > .01)[0]: g.add([int(i)], float(w[i]), 'REPLACE')
    k = o.modifiers.new('t', 'CLOTH'); q = k.settings; q.quality = 5; q.mass = .25; q.tension_stiffness = q.compression_stiffness = 12; q.shear_stiffness = 4; q.bending_stiffness = .35; q.tension_damping = q.compression_damping = 8; q.air_damping = 2; q.vertex_group_mass = 'fijo'; q.pin_stiffness = .6; q.vertex_group_shrink = 'puno'; q.shrink_min = -.05; q.shrink_max = .12
    k.collision_settings.collision_quality = 2; k.collision_settings.distance_min = .005; k.collision_settings.use_self_collision = False; k.collision_settings.self_distance_min = .004; k.point_cache.frame_end = 30; s.frame_end = 30
    for i in range(1, 31): s.frame_set(i)
    e = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).data; w = np.array([x.co[:] for x in e.vertices]); w = np.stack([w[:, 0], w[:, 2], -w[:, 1]], 1); print('caida', np.linalg.norm(w - v, axis=1).max().round(3), 'alto', w[:, 1].min().round(3), w[:, 1].max().round(3)); np.savez(sale, reposo=v, v=w, f=f)


if __name__ == '__main__': main(sys.argv[1])
