#!/usr/bin/env python3
"""Piezas de los pasillos japoneses (roji): muro de bloques, muro con reja, macetas, aire acondicionado, farol de poste y ropa tendida.
Uso: python3 tools/roji.py CARPETA  ->  assets/anime/roji/roji.glb        (CARPETA/<calle|maceta1|maceta2|aire>/m.glb, creditos en LICENCIAS.md; necesita bpy)
Todas miran a +Z con la espalda en z = 0; el farol cuelga del poste (origen en el eje). Mismo formato que pueblo.glb: color por vertice, a = 0 da luz de noche."""
import sys, os
import numpy as np
A = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [A, A + '/estilo']
from pueblito import M, guardar, col
from leer_glb import leer
import bpy
D = sys.argv[1]; OUT = os.path.dirname(A) + '/assets/anime/roji/'; os.makedirs(OUT, exist_ok=True)


def bajar(V, T, C, n):
    """Menos triangulos; devuelve (caras, colores por cara)."""
    me = bpy.data.meshes.new('m'); ob = bpy.data.objects.new('m', me); bpy.context.scene.collection.objects.link(ob); me.from_pydata(V.tolist(), [], T.tolist()); ca = me.color_attributes.new('c', 'FLOAT_COLOR', 'POINT'); ca.data.foreach_set('color', C.ravel())
    w = ob.modifiers.new('w', 'WELD'); w.merge_threshold = np.ptp(V, 0).max() * 2e-4; d = ob.modifiers.new('d', 'DECIMATE'); d.ratio = min(1, n / len(T))
    e = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); e.calc_loop_triangles(); P = np.array([v.co for v in e.vertices]); q = np.array([t.vertices[:] for t in e.loop_triangles]); c = np.array([x.color[:] for x in e.color_attributes['c'].data]); bpy.data.objects.remove(ob)
    return P[q], c[q].mean(1)


def meter(m, F, C, s=1., o=(0, 0, 0), g=0.):
    a, b = np.cos(g), np.sin(g); F = F * s; F = np.stack([F[..., 0] * a + F[..., 2] * b, F[..., 1], -F[..., 0] * b + F[..., 2] * a], -1) + o
    for f, c in zip(F, C):
        if np.linalg.norm(np.cross(f[1] - f[0], f[2] - f[0])) > 1e-9: m.cara(f, tuple(np.clip(c, 0, 1)))


def tomar(id, n, nodo=None, viva=1.25):
    """Un modelo bajado, con el color de su textura pasado a los vertices, apoyado en el piso y centrado."""
    o, imgs, tex, j = leer(f'{D}/{id}/m.glb'); p = next(q for q in o if nodo is None or nodo in q[0]); _, m, V, N, U, T = p
    try: t = np.asarray(tex(m).convert('RGB'), float) / 255; u = U % 1; C = t[(u[:, 1] * (len(t) - 1)).astype(int), (u[:, 0] * (len(t[0]) - 1)).astype(int)]
    except Exception: C = np.tile(np.array(j['materials'][m]['pbrMetallicRoughness'].get('baseColorFactor', [.8] * 4)[:3]) ** (1 / 2.2), (len(V), 1))
    g = C.mean(1, keepdims=True); C = np.clip(g + (C - g) * viva, 0, 1); lo, hi = V.min(0), V.max(0); V = V - [(lo[0] + hi[0]) / 2, lo[1], (lo[2] + hi[2]) / 2]
    return bajar(V, T, np.c_[C, np.ones(len(C))], n)


P = {}
# Muro de bloques de hormigon con remate y algunos bloques calados, 2,4 m
m = P['bloques'] = M(); m.caja((0, 0, .08), (2.4, 1.5, .10), '8f8a86', 1); r = np.random.default_rng(3)
for f in range(7):
    for k in range(-1, 7):
        x0, x1 = max(-1.2, -1.2 + .4 * k + .2 * (f % 2) + .012), min(1.2, -1.2 + .4 * (k + 1) + .2 * (f % 2) - .012)
        if x1 - x0 < .05: continue
        c = np.array(col('c9c3ba')); c[:3] *= r.uniform(.92, 1.06); y = .02 + f * .205
        if f == 5 and k in (1, 4): [m.caja(((x0 + x1) / 2 + q * .1, y + .03, .137), (.07, .14, .004), '4a4a58') for q in (-1, 0, 1)]
        m.caja(((x0 + x1) / 2, y, .125), (x1 - x0, .193, .022), tuple(np.clip(c, 0, 1)), 1, 'bd')
m.caja((0, 1.455, .08), (2.42, .07, .19), 'b1aba4', 1)
# Muro de color con la reja blanca del callejon, 2,4 m
m = P['reja'] = M(); m.caja((0, 0, .09), (2.4, .92, .14), 'c0655c', 1); m.caja((0, .92, .09), (2.42, .06, .19), 'dcd2c6', 1); m.caja((0, 0, .175), (2.4, .16, .03), '8d4a48', 1)
o, *_ = leer(f'{D}/calle/m.glb'); V, T = next((q[2], q[5]) for q in o if q[0] == 'Object_97'); v = V[T]; lo, hi = v.min(1), v.max(1)
q = (lo[:, 0] > 2.0) & (hi[:, 0] < 2.2) & (lo[:, 1] > 1.2) & (lo[:, 2] > -38.02) & (hi[:, 2] < -35.6); F = v[q]; F = np.stack([-(F[..., 2] + 36.8), F[..., 1] - 1.30 + .98, F[..., 0] - 2.115 + .09], -1); print('barrotes', q.sum())
meter(m, F, np.tile(col('eef0ee'), (len(F), 1)))
for y in (1.12, 1.73): m.caja((0, y, .09), (2.4, .035, .05), 'eef0ee')
# Aire acondicionado de vereda con su caño y la garrafa... del medidor
F, C = tomar('aire', 420, viva=1.4); C[:, :3] = np.clip(C[:, :3] * 1.12, 0, 1); m = P['aire'] = M(); e = .80 / np.ptp(F[..., 0]); meter(m, F, C, e, (0, .10, .24)); [m.caja((x, 0, .24), (.09, .10, .34), '8c8a88') for x in (-.26, .26)]
m.cil((.46, .30, .10), (.46, 2.5, .06), .035, 'e6e1d6', 6); m.caja((.78, .95, .08), (.26, .36, .16), 'd9d4c8'); m.caja((.78, 1.08, .162), (.14, .10, .006), '39404e'); m.cil((.78, 0, .08), (.78, .95, .08), .022, 'b9b2a4', 5)
# Macetas juntas contra la pared
m = P['macetas'] = M(); a, ca = tomar('maceta1', 260, 'lod2'); b, cb = tomar('maceta2', 260, 'lod2'); sa, sb = .52 / np.ptp(a[..., 1]), .42 / np.ptp(b[..., 1])
meter(m, a, ca, sa * 1.25, (-.62, 0, .32), .4); meter(m, b, cb, sb, (-.02, .20, .30), 1.1); m.caja((-.02, 0, .28), (.52, .20, .40), 'a8744c', 3); meter(m, a, ca, sa * .85, (.52, 0, .26), 2.3); meter(m, b, cb, sb * .8, (.98, 0, .30), 4.)
# Farol celeste de los postes
o, _, _, j = leer(f'{D}/calle/m.glb'); p = next(q for q in o if q[0] == 'Object_46'); V = p[2]; T = p[5]; print('farol', np.round(V.min(0), 2), np.round(V.max(0), 2))
F, C = tomar('calle', 340, 'Object_46'); k = F.mean(1); C = C.copy(); C[:] = col('d5d8da'); x = k[:, 0] / np.ptp(F[..., 0]); pan = x > .12; C[pan] = col('4a86c8'); m = P['farol'] = M(); F = np.stack([-F[..., 2], F[..., 1], F[..., 0] + np.ptp(F[..., 0]) / 2], -1); N_ = np.cross(F[:, 1] - F[:, 0], F[:, 2] - F[:, 0]); C[pan & (N_[:, 1] < 0) & (F[:, :, 1].mean(1) < .80 * F[..., 1].max())] = (1., .93, .72, 0.); meter(m, F, C)      # la panza del farol es la que alumbra
# Ropa tendida en un caño, para los balcones y pasillos: se cuelga a 2,6 m
m = P['ropa'] = M(); [m.cil((x, 0, 0), (x, .03, .52), .014, 'c9ccd0', 5) for x in (-.95, .95)]; m.cil((-1.05, .03, .5), (1.05, .03, .5), .013, 'dfe2e4', 5)
def prenda(pts, c): p = [(x, y, .5) for x, y in pts]; m.cara(p, c); m.cara(p[::-1], c)
def remera(x, c): prenda([(x - .21, -.62), (x + .21, -.62), (x + .21, .0), (x - .21, .0)], c); prenda([(x - .36, -.22), (x - .21, -.30), (x - .21, .0)], c); prenda([(x + .21, -.30), (x + .36, -.22), (x + .21, .0)], c)
remera(-.62, 'f4f4f0'); remera(.10, '7fb2d8'); prenda([(.50, -.78), (.92, -.78), (.92, .02), (.50, .02)], 'f2b8c4'); prenda([(.50, -.70), (.92, -.70), (.92, -.62), (.50, -.62)], 'ffffff')
guardar(OUT + 'roji.glb', P)
