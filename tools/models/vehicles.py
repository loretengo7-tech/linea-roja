#!/usr/bin/env python3
"""Vehiculos civiles originales -> vehicles/<id>/model.glb (jugables) y assets/models/traffic.glb (version de trafico de una sola malla).
Frente = -Z, origen en el piso entre ejes."""
import sys, os, math, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../')
D, STL, BLK = '#1c1e23', '#b9bdc3', '#08090b'
WHITE = (1, 1, 1)


def smoothi(xs, ys, x):
    if x <= xs[0]: return ys[0]
    for i in range(len(xs) - 1):
        if x <= xs[i + 1]:
            t = (x - xs[i]) / (xs[i + 1] - xs[i]); t = t * t * (3 - 2 * t); return ys[i] + (ys[i + 1] - ys[i]) * t
    return ys[-1]


def carve(m, i0, cyls):
    """Resta cilindros (pasos de rueda) a las caras agregadas desde i0."""
    vs = m.v; fs = m.f[i0:]
    me = bpy.data.meshes.new('t'); used = sorted({k for f in fs for k in f}); ix = {k: i for i, k in enumerate(used)}
    me.from_pydata([vs[k] for k in used], [], [[ix[k] for k in f] for f in fs])
    roles = ['paint', 'matte']; [me.materials.append(bpy.data.materials.new(r)) for r in roles]
    a = bpy.data.objects.new('a', me); bpy.context.scene.collection.objects.link(a)
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.0005); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    for (x, y, z, r, w) in cyls:
        bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=30, radius1=r, radius2=r, depth=w, matrix=Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.pi / 2, 4, 'Y'))
        cm = bpy.data.meshes.new('c'); bm.to_mesh(cm); bm.free(); cm.materials.append(me.materials[1]); cm.polygons.foreach_set('material_index', [0] * len(cm.polygons))
        c = bpy.data.objects.new('c', cm); bpy.context.scene.collection.objects.link(c)
        md = a.modifiers.new('b', 'BOOLEAN'); md.object = c; md.operation = 'DIFFERENCE'; md.solver = 'EXACT'; md.material_mode = 'TRANSFER'
        bpy.context.view_layer.objects.active = a; bpy.ops.object.modifier_apply(modifier='b'); bpy.data.objects.remove(c)
    me = a.data
    del m.f[i0:], m.c[i0:], m.r[i0:], m.sm[i0:], m.uv[i0:]
    names = [q.name.split('.')[0] if q else 'paint' for q in me.materials]
    groups = {}
    for p in me.polygons: groups.setdefault(names[p.material_index] if p.material_index < len(names) else 'paint', []).append(list(p.vertices))
    for r, g in groups.items(): m.add([v.co[:] for v in me.vertices], g, WHITE if r == 'paint' else '#0b0c0e', r)
    bpy.data.objects.remove(a)


def wheel(m, x, y, z, r, w, style=5, side=1, rim='#ffffff', truck=False):
    with m.at(x, y, z, (0, 90 if side > 0 else -90, 0)):
        with m.at(r=(90, 0, 0)):
            m.lathe([(r * .62, -w / 2), (r * .93, -w / 2), (r, -w / 2 + .03), (r, w / 2 - .03), (r * .93, w / 2), (r * .68, w / 2), (r * .66, w / 2 - .02)], '#141517', 'rubber', 28)
            m.lathe([(r * .67, w / 2 - .005), (r * .63, w / 2 - .02), (r * .6, w / 2 - .09), (0, w / 2 - .1)], '#2a2c30' if not truck else '#d0d3d8', 'metal', 28)
            m.cyl(r * .42, .02, 0, w / 2 - .098, 0, '#8f9298', 'metal', 24)
            m.lathe([(r * .12, w / 2 - .02), (r * .1, w / 2 - .005), (0, w / 2 - .003)], rim, 'rim', 16)
        for i in range(style):
            a = 2 * math.pi * i / style
            for s in (-1, 1):
                b = a + s * .16
                p0 = (r * .1 * math.cos(a), r * .1 * math.sin(a), w / 2 - .02); p1 = (r * .64 * math.cos(b), r * .64 * math.sin(b), w / 2 - .022)
                m.tube([p0, p1], [r * .055, r * .045], rim, 'rim', 5)


def car(n, L=4.7, W=1.84, H=1.45, wb=2.8, r=.335, belt=.93, hood=.80, nose=.62, deck=.98, ws=(-.95, -.30), rs=(.95, 1.75), ride=.19, tail_top=None, van=False, bed=None, taxi=False, light='bar', grille=True, roof_col=None, seats=2, lean=.72, name_plate=True, split=None):
    m = M(n); hw = W / 2; zf, zr = -L / 2, L / 2; axf, axr = -wb / 2 - .02, wb / 2 - .02; tail_top = tail_top or deck - .03
    # --- carroceria baja
    N = 34; rings = []
    for i in range(N + 1):
        t = i / N; z = zf + L * t
        e = max(0, 1 - (z - zf) / .75); e2 = max(0, 1 - (zr - z) / .6)
        w = hw * (1 - .20 * e ** 2.4 - .12 * e2 ** 2.4)
        top = smoothi([zf, zf + .10, zf + .5, ws[0], ws[0] + .2, rs[1] - .12, rs[1] + .15, zr - .12, zr], [nose - .04, nose + .02, hood - .05, hood + .05, belt, belt + .015, deck, tail_top, tail_top - .05], z)
        yb = ride + .10 * e ** 1.5 + .13 * e2 ** 1.5; mid = (yb + top) / 2; sh = top - .10
        p = [(0, yb), (w * .84, yb), (w * .955, yb + .05), (w * .985, mid - .04), (w * .975, mid + .06), (w, sh - .02), (w * .985, sh + .045), (w * .93, top - .012), (w * .80, top + .008), (w * .4, top + .02), (0, top + .025)]
        rings.append([(-q[0], q[1], z) for q in p[1:-1]][::-1] + [(0, p[0][1], z)] + [(q[0], q[1], z) for q in p[1:-1]] + [(0, p[-1][1], z)])
    i0 = len(m.f); m.loft([q[::-1] for q in rings], WHITE, 'paint')
    carve(m, i0, [(s * hw, r + .02, z, r + .065, .62) for s in (-1, 1) for z in (axf, axr)])
    # hueco de la cabina: la chapa de arriba no tapa los asientos
    def lid(f): q = [m.v[k] for k in f]; return all(v[1] > belt - .07 and abs(v[0]) < hw * .83 and ws[0] - .02 < v[2] < (rs[1] if not van else ws[1] + 1.3) + .06 for v in q)
    keep = [i for i in range(len(m.f)) if i < i0 or not lid(m.f[i])]
    for k in ('f', 'c', 'r', 'sm', 'uv'): setattr(m, k, [getattr(m, k)[i] for i in keep])
    # --- cabina
    yr = H; z0, z1 = ws; z2, z3 = rs; wb_, wr = hw * .90, hw * lean; yb0, yb1 = belt - .005, belt + .015
    if bed: yb1 = belt + .01
    def side(s, z, u):   # u 0 = cintura, 1 = techo
        return (s * (wb_ + (wr - wb_) * u ** 1.25), 0, z)
    def P(s, zb, zt, u, extra=0): z = zb + (zt - zb) * u; x = side(s, z, u)[0]; return (x + s * extra, yb0 + (yr - .03 - yb0) * u, z)
    glass = 'glass'
    U = [0, .35, .7, 1]
    zb_ = [z0 + .16, z0 + (z3 - z0) * .47, z3 - .12]; zt_ = [z1 + .06, z1 + (z2 - z1) * .52, z2 - .05]
    if van: zb_[2] = zb_[1] + .05; zt_[2] = zt_[1] + .05
    for s in (-1, 1):
        for k in range(2):
            a = [P(s, zb_[k] + .03, zt_[k] + .03, u) for u in U]; b_ = [P(s, zb_[k + 1] - .03, zt_[k + 1] - .03, u) for u in U]
            if van and k == 1: continue
            m.loft([a, b_] if s > 0 else [b_, a], '#ffffff', glass, closed=False, caps=False)
        def pillar(zb, zt, wdt, col=WHITE, role='paint', off=.004):
            a = [P(s, zb - wdt / 2, zt - wdt / 2, u, off) for u in U]; b_ = [P(s, zb + wdt / 2, zt + wdt / 2, u, off) for u in U]; m.loft([a, b_] if s > 0 else [b_, a], col, role, closed=False, caps=False)
        pillar(zb_[1], zt_[1], .10, BLK, 'paint2')
        a = [P(s, z0 - .02, z1 - .02, u, .004) for u in U]; b_ = [P(s, zb_[0] + .035, zt_[0] + .035, u, .004) for u in U]; m.loft([a, b_] if s > 0 else [b_, a], WHITE, 'paint', closed=False, caps=False)
        zz = zb_[2] - .035, zt_[2] - .035
        a = [P(s, zz[0], zz[1], u, .004) for u in U]; b_ = [P(s, z3 + .02, z2 + .02, u, .004) for u in U]; m.loft([a, b_] if s > 0 else [b_, a], WHITE, 'paint', closed=False, caps=False)
        m.tube([P(s, z0, z1, 0, .006), P(s, z3, z2, 0, .006)], .010, BLK if not taxi else STL, 'paint2', 5)
    X = [-1, -.6, 0, .6, 1]
    def cross(z, y, w, bow, dz=0): return [(x * w, y + bow * (1 - x * x), z + dz * (1 - x * x)) for x in X]
    m.loft([cross(z1, yr - .035, wr, .03, -.02), cross(z0, yb0 + .01, wb_ * .97, .02, -.10)], '#ffffff', glass, closed=False, caps=False)
    if van: m.loft([cross(z3, yb1, wb_ * .97, .0, .02), cross(z2, yr - .035, wr, .03, .02)], WHITE, 'paint', closed=False, caps=False); m.panel(wb_ * 1.3, .42, 0, yb1 + .32, (z2 + z3) / 2 + .045, BLK, 'paint2')
    else: m.loft([cross(z3, yb1, wb_ * .95, .02, .05), cross(z2, yr - .035, wr, .03, .02)], '#ffffff', glass, closed=False, caps=False)
    K = 6; m.loft([cross(z1 - .03 + (z2 - z1 + .06) * k / K, yr - .035 + .03 * math.sin(math.pi * (.12 + .76 * k / K)), wr + .012, .035) for k in range(K + 1)][::-1], roof_col or WHITE, 'paint2' if roof_col else 'paint', closed=False, caps=False)
    m.loft([cross(z1 + (z2 - z1) * k / 2, yr - .05, wr, .02) for k in range(3)], '#8d8a84', 'matte', closed=False, caps=False)
    # (el interior lo agrega tools/car_cabins.py, igual que a los autos importados)
    # --- detalles: juntas de puertas, manijas, espejos, paragolpes, luces, chapa
    for s in (-1, 1):
        for zd in ([zb_[0] + .06, zb_[1], min(zb_[2] - .02, axr - r - .1 if not bed else 9)] if seats > 1 else [zb_[0] + .06, zb_[1] + .1]):
            m.box(.012, belt - ride - .24, .008, s * (hw * .982), ride + .14, zd, '#050506', 'matte', 0)
        for zd in ([zb_[1] - .13, zb_[2] - .2] if seats > 1 and not van else [zb_[1] - .06]): m.box(.022, .022, .16, s * (hw * .995), belt - .13, zd, BLK if light == 'bar' else STL, 'metal', .008)
        m.box(.05, .1, wb - 2 * r - .22, s * hw * .955, ride - .01, 0, '#0e0f11', 'matte', .015)
        with m.at(s * (hw + .06), belt + .05, z0 + .34): m.cushion(.17, .13, .09, 0, 0, 0, WHITE, 'paint', .8); m.panel(.14, .09, 0, .065, .047, '#7f8d96', 'metal'); m.box(.12, .02, .03, -s * .1, .01, 0, BLK, 'matte', .005)
    m.box(W * .70, .13, .05, 0, ride + .13, zf + .012, '#0b0c0e', 'matte', .02); m.box(W * .62, .11, .05, 0, ride + .16, zr - .012, '#0b0c0e', 'matte', .02)
    m.box(W * .50, .15, .03, 0, nose - .215, zf + .010, '#08090b', 'paint2', .02) if grille else None
    if grille:
        for k in range(4): m.box(W * .44, .014, .03, 0, nose - .20 + k * .034, zf + .006, STL if k % 3 == 0 else D, 'metal', .004)
    if light == 'bar':
        m.box(W * .80, .022, .05, 0, nose - .055, zf + .018, '#ffffff', 'headlight', .008); m.box(W * .84, .03, .05, 0, tail_top - .13, zr - .014, '#ffffff', 'taillight', .008)
        for s in (-1, 1): m.box(.2, .06, .1, s * W * .36, nose - .10, zf + .062, '#ffffff', 'headlight', .015)
    else:
        for s in (-1, 1): m.box(.36, .11, .12, s * W * .345, nose - .12, zf + .066, '#ffffff', 'headlight', .03, 2, r=(0, -s * 14, 0)); m.box(.12, .2 if not van else .5, .1, s * W * .405, tail_top - .30, zr - .035, '#ffffff', 'taillight', .02)
    m.box(.46, .11, .012, 0, nose - .34, zf - .004, '#e9e9e4', 'matte', .003); m.box(.46, .11, .012, 0, ride + .33, zr + .004, '#e9e9e4', 'matte', .003)
    if bed:
        zb0, zb1 = z3 + .06, zr - .06; m.box(W * .80, .05, zb1 - zb0, 0, deck - .02, (zb0 + zb1) / 2, '#121315', 'matte', 0)
        for s in (-1, 1): m.box(.09, .2, zb1 - zb0, s * hw * .87, deck - .02, (zb0 + zb1) / 2, WHITE, 'paint', .02)
        m.box(W * .87, .2, .07, 0, deck - .02, zb1, WHITE, 'paint', .02); m.tube([(-.7, deck + .15, zb0 + .1), (-.62, yr - .02, zb0), (.62, yr - .02, zb0), (.7, deck + .15, zb0 + .1)], .03, BLK, 'metal', 8)
    if taxi:
        m.box(.5, .13, .16, 0, yr + .02, (z1 + z2) / 2 - .1, '#ffd23a', 'taxi', .03, 2)
        for s in (-1, 1):
            for k in range(14): m.box(.006, .06, .06, s * (hw * .987), belt - .28 + .06 * (k % 2), -.9 + k * .13, BLK, 'matte', 0)
    wh = [(s * (hw - .115), r, z) for z in (axf, axr) for s in (-1, 1)]
    return m, wh, r, .225


# ---------------------------------------------------------------- definicion y exportacion
TRAF = []
OUTS = {}


def collect(m, wh, r, w, style=5, truck=False):
    TRAF.append((m.name, m, wh, r, w, style, truck))


def flat(name, m, wh, r, w, style, truck):
    """Version de una sola superficie. UV=(rol, z del eje), UV2=(y del eje,0)."""
    code = {'paint': 0, 'paint2': 1, 'glass': 2, 'headlight': 3, 'taillight': 4, 'metal': 5, 'rim': 5, 'rubber': 6, 'matte': 7, 'taxi': 8, 'emit': 9, 'carbon': 1, 'lightglass': 2}
    q = M(name + '_T'); q.v, q.f, q.c, q.r, q.sm, q.uv = list(m.v), [], [], [], [], []
    for f, c, ro, s in zip(m.f, m.c, m.r, m.sm):
        q.f.append(f); q.c.append(c); q.r.append('traffic'); q.sm.append(s); q.uv.append([(code.get(ro, 7) + .5, 0)] * len(f))
    for (x, y, z) in wh:
        i0 = len(q.f)
        with q.at(x, y, z, (0, 90 if x > 0 else -90, 0)):
            with q.at(r=(90, 0, 0)):
                q.lathe([(0, w / 2 - .06), (r * .62, w / 2 - .02), (r * .66, w / 2), (r, w / 2 - .03), (r, -w / 2 + .03), (0, -w / 2 + .03)][::-1], '#141517', 'traffic', 14)
        for i in range(i0, len(q.f)): q.uv[i] = [(6.5, 0)] * len(q.f[i])
        i0 = len(q.f)
        with q.at(x, y, z, (0, 90 if x > 0 else -90, 0)):
            for k in range(5): a = 2 * math.pi * k / 5; q.tube([(0, 0, w / 2 - .03), (r * .6 * math.cos(a), r * .6 * math.sin(a), w / 2 - .02)], r * .07, '#b9bdc3', 'traffic', 4)
        for i in range(i0, len(q.f)): q.uv[i] = [(5.5, 0)] * len(q.f[i])
    M.all.remove(q); return q


SP = {
    'aurora_sedan': dict(L=4.78, W=1.86, H=1.45, wb=2.86),
    'nimbo_hatch': dict(L=4.05, W=1.77, H=1.50, wb=2.56, r=.31, hood=.86, belt=.96, nose=.68, deck=1.02, ws=(-.98, -.42), rs=(1.35, 1.86), light='box', tail_top=.98),
    'kodiak_suv': dict(L=4.82, W=1.96, H=1.76, wb=2.88, r=.39, hood=1.02, belt=1.12, nose=.80, deck=1.18, ws=(-1.02, -.45), rs=(1.70, 2.12), ride=.27, tail_top=1.12, lean=.78, roof_col=BLK),
    'pampa_pickup': dict(L=5.35, W=1.98, H=1.84, wb=3.25, r=.41, hood=1.08, belt=1.16, nose=.86, deck=1.12, ws=(-1.15, -.55), rs=(.62, .82), ride=.32, bed='double', tail_top=1.10, light='box', lean=.80),
    'cargo_van': dict(L=5.4, W=2.0, H=2.35, wb=3.35, r=.35, hood=1.12, belt=1.25, nose=.80, deck=1.26, ws=(-2.05, -1.35), rs=(2.50, 2.58), van=True, light='box', tail_top=1.24, lean=.86, seats=1),
    'volta_ev': dict(L=4.62, W=1.95, H=1.33, wb=2.82, r=.35, hood=.80, belt=.88, nose=.60, deck=.95, ws=(-1.10, -.15), rs=(.65, 1.95), ride=.15, grille=False, roof_col=BLK, lean=.68),
    'taxi_neo': dict(L=4.78, W=1.86, H=1.50, wb=2.86, taxi=True, belt=.95),
    'halcon_82': dict(L=4.55, W=1.80, H=1.30, wb=2.62, r=.325, hood=.84, belt=.90, nose=.68, deck=.93, ws=(-.72, -.02), rs=(.78, 1.62), light='box', lean=.74, seats=1),
}
CFG = {}
reset()
for k, s in SP.items():
    m, wh, r, w = car(k, **s); collect(m, wh, r, w, {'volta_ev': 7, 'kodiak_suv': 6, 'halcon_82': 4}.get(k, 5)); CFG[k] = (s, wh, r)


def boxy(n, L, W, H, r, wh, front, col=WHITE):
    return M(n)


# Camion con caja
m = M('titan_truck'); L, W = 7.6, 2.4; r = .5
def slab(z0_, z1_, y0, y1, a, b, col=WHITE, role='paint', t0=0, t1=0):   # pared entre dos x, con el frente inclinado
    m.box(b - a, y1 - y0, z1_ - z0_, (a + b) / 2, y0, (z0_ + z1_) / 2, col, role, .012)
def ring8(y, x, za, zb, c=.10): return [(-x, y, zb), (-x, y, za + c), (-x + c, y, za), (x - c, y, za), (x, y, za + c), (x, y, zb)]
m.loft([ring8(.52, 1.12, -3.74, -1.74), ring8(.62, 1.18, -3.80, -1.74), ring8(1.48, 1.18, -3.76, -1.74)][::-1], WHITE, 'paint', caps=False)
m.loft([ring8(2.36, 1.10, -3.42, -1.74), ring8(2.52, 1.09, -3.36, -1.74), ring8(2.64, .98, -3.20, -1.78)][::-1], WHITE, 'paint', caps=False); m.box(1.96, .02, 1.42, 0, 2.625, -2.49, WHITE, 'paint', 0)
m.box(2.3, 2.1, .05, 0, .52, -1.76, WHITE, 'paint', .01); m.box(2.24, .05, 2.0, 0, .55, -2.74, D, 'matte', 0)
for s in (-1, 1):
    m.tube([(s * 1.10, 1.46, -3.70), (s * 1.04, 2.38, -3.38)], .05, WHITE, 'paint', 6); m.box(.05, .94, .32, s * 1.13, 1.45, -1.92, WHITE, 'paint', .01, r=(0, 0, s * 3))
    a = [(s * 1.165, 1.48, -3.58), (s * 1.085, 2.38, -3.30)]; b_ = [(s * 1.165, 1.48, -2.06), (s * 1.085, 2.38, -2.06)]; m.loft([a, b_] if s > 0 else [b_, a], '#ffffff', 'glass', closed=False, caps=False)
m.loft([[(x * 1.02, 2.38, -3.40 - .04 * (1 - x * x)) for x in (-1, -.4, .4, 1)], [(x * 1.09, 1.48, -3.72 - .06 * (1 - x * x)) for x in (-1, -.4, .4, 1)]], '#ffffff', 'glass', closed=False, caps=False)
for s in (-1, 1): m.box(.12, .42, .2, s * 1.36, 1.55, -3.35, BLK, 'matte', .03); m.box(.35, .18, .08, s * .88, .85, -3.80, '#ffffff', 'headlight', .02); m.box(.3, .14, .05, s * .95, .62, 3.79, '#ffffff', 'taillight', .01); m.box(.05, .5, 2.4, s * 1.15, .5, .1, D, 'metal', .01)
m.box(W, 2.55, 5.3, 0, 1.0, 1.15, '#e9e9e6', 'matte', .03); m.box(W + .02, .5, 4.6, 0, 2.2, 1.2, '#ff4a1c', 'matte', .005); m.box(W * .9, .2, 7.2, 0, .72, .1, D, 'metal', .01); m.box(2.2, 2.4, .02, 0, 1.05, 3.805, '#d5d6d6', 'matte', .01); m.box(.02, 2.3, .03, 0, 1.1, 3.82, D, 'metal', 0); m.box(1.4, .5, .05, 0, .75, -3.82, D, 'metal', .02)
wh = [(s * (W / 2 - .17), r, z) for z in (-2.75, 2.3) for s in (-1, 1)]; collect(m, wh, r, .3, 6, True); CFG['titan_truck'] = (dict(L=L, W=W, H=3.55), wh, r)
# Colectivo
m = M('metro_bus'); L, W, H = 11.5, 2.5, 3.1; r = .48
def rrs(w, y0, y1, z, c=.22): return [(x, y, z) for x, y in ((-w / 2 + .06, y0), (-w / 2, y0 + .1), (-w / 2, y1 - c), (-w / 2 + c * .4, y1 - c * .35), (-w / 2 + c * 1.2, y1), (w / 2 - c * 1.2, y1), (w / 2 - c * .4, y1 - c * .35), (w / 2, y1 - c), (w / 2, y0 + .1), (w / 2 - .06, y0))]
def low(z, w, y1=1.30): return [(-w / 2, y1, z), (-w / 2, .44, z), (-w / 2 + .06, .33, z), (w / 2 - .06, .33, z), (w / 2, .44, z), (w / 2, y1, z)]
def high(z, w, h=H, c=.20): return [(w / 2, 2.44, z), (w / 2, h - c, z), (w / 2 - c * .4, h - c * .35, z), (w / 2 - c * 1.2, h, z), (-w / 2 + c * 1.2, h, z), (-w / 2 + c * .4, h - c * .35, z), (-w / 2, h - c, z), (-w / 2, 2.44, z)]
m.loft([low(5.75, W), low(-5.3, W), low(-5.62, W * .97), low(-5.75, W * .93)][::-1], WHITE, 'paint', closed=False, caps=False, smooth=False)
m.loft([high(5.75, W), high(-5.3, W), high(-5.55, W * .97, H - .05), high(-5.72, W * .93, H - .18)][::-1], WHITE, 'paint', closed=False, caps=False, smooth=False)
m.box(W - .02, H - .5, .05, 0, .36, 5.74, WHITE, 'paint', .01); m.box(1.7, .7, .03, 0, 1.55, 5.772, BLK, 'paint2', .02); m.box(W * .93, .92, .05, 0, .36, -5.74, WHITE, 'paint', .02); m.box(W * .93, .34, .05, 0, 2.52, -5.71, BLK, 'paint2', .02)
m.box(W - .08, .06, 11.3, 0, .36, .05, '#3a3d42', 'matte', 0); m.box(W - .1, .03, 11.2, 0, 2.72, .05, '#d9dbd8', 'matte', 0)
for s in (-1, 1):
    X = s * W / 2
    for z in [5.62, -5.32] + [-4.05 + k * 1.38 for k in range(7)]: m.box(.05, 1.16, .10 if abs(z) < 5 else .26, s * (W / 2 - .025), 1.29, z, BLK, 'paint2', .006)
    m.box(.03, 1.12, .14, s * (W / 2 * .955), 1.30, -5.64, BLK, 'paint2', .006)
    a, b_ = [(X * .997, 1.30, -5.45), (X * .997, 2.45, -5.45)], [(X * .997, 1.30, 5.50), (X * .997, 2.45, 5.50)]; m.loft([a, b_] if s > 0 else [b_, a], '#ffffff', 'glass', closed=False, caps=False)
    m.box(.012, .82, 11.0, s * (W / 2 - .03), .46, .1, '#c9ccc8', 'matte', 0); m.box(.022, .10, 11.0, s * (W / 2 + .002), 1.18, 0, '#00e5ff', 'emit', 0)
    m.box(.06, .03, 10.4, s * .72, 2.66, .2, '#fff4d8', 'taxi', 0)
    m.box(.45, .16, .06, s * .85, .62, -5.76, '#ffffff', 'headlight', .02); m.box(.16, .5, .05, s * 1.05, .9, 5.77, '#ffffff', 'taillight', .01); m.box(.1, .4, .18, s * 1.38, 2.0, -5.5, BLK, 'matte', .03)
    for z in (-3.6, 3.0): m.cyl(r + .08, .03, s * (W / 2 + .003), r, z, '#0b0c0e', 'matte', 26, rot=(0, 0, 90), base=False)
    for k in range(6):
        z = -2.6 + k * 1.38
        if s > 0 and k in (1, 2): continue
        for dx in (.30, .76): m.box(.42, .07, .42, s * dx + s * .14, .82, z, '#1d4a78', 'matte', .02); m.box(.42, .62, .07, s * dx + s * .14, .84, z + .22, '#1d4a78', 'matte', .02, r=(-8, 0, 0))
        m.box(.80, .40, .06, s * .67, .42, z, '#26282c', 'matte', 0); m.tube([(s * .28, .42, z + .24), (s * .28, 2.70, z + .24)], .017, '#ffc21a', 'metal', 5)
for z in (-4.72, .15): m.box(.03, .92, 1.22, W / 2 + .006, .40, z, '#10141a', 'paint2', 0); m.box(.035, 2.0, .04, W / 2 + .010, .42, z, STL, 'metal', 0)
m.loft([[(x * W * .455, 2.54, -5.70 - .04 * (1 - x * x)) for x in (-1, -.5, 0, .5, 1)], [(x * W * .462, 1.27, -5.76 - .05 * (1 - x * x)) for x in (-1, -.5, 0, .5, 1)]], '#ffffff', 'glass', closed=False, caps=False)
m.box(1.9, .24, .05, 0, 2.57, -5.75, '#ffb020', 'emit', .01); m.box(1.7, .2, 3.0, 0, H - .02, 1.5, '#d5d6d6', 'matte', .04); m.box(2.3, .3, .1, 0, .36, -5.76, D, 'matte', .02)
wh = [(s * (W / 2 - .13), r, z) for z in (-3.6, 3.0) for s in (-1, 1)]; collect(m, wh, r, .3, 6, True); CFG['metro_bus'] = (dict(L=L, W=W, H=H), wh, r)
# Moto
m = M('raya_moto'); r = .32
m.loft([[(w * math.sin(a), y + h * math.cos(a), z) for a in [2 * math.pi * i / 14 for i in range(14)]] for z, y, w, h in ((-.62, .86, .05, .06), (-.48, .88, .13, .15), (-.25, .86, .17, .19), (.0, .84, .16, .17), (.2, .80, .11, .10), (.55, .88, .10, .06), (.82, .98, .07, .04), (.92, 1.02, .03, .02))][::-1], WHITE, 'paint')
m.box(.24, .34, .5, 0, .38, -.05, '#2a2c30', 'metal', .04, 2); m.box(.2, .1, .44, 0, .84, .34, '#101113', 'matte', .04, 2); m.box(.28, .06, .06, 0, .90, -.66, '#ffffff', 'headlight', .02); m.box(.16, .035, .04, 0, 1.0, .92, '#ffffff', 'taillight', .008)
for s in (-1, 1): m.tube([(s * .1, r, -.70), (s * .1, .98, -.46)], .024, STL, 'metal', 8); m.tube([(0, 1.0, -.46), (s * .2, 1.02, -.44), (s * .34, .98, -.36)], .013, D, 'metal', 6); m.tube([(s * .26, 1.0, -.41), (s * .35, .975, -.35)], .019, '#101113', 'rubber', 8); m.tube([(s * .12, .42, .1), (s * .1, r, .66)], .03, '#2a2c30', 'metal', 6); m.box(.14, .02, .04, s * .22, .32, .22, STL, 'metal', .005)
m.loft([[(x * .15, y, z) for x in (-1, -.5, 0, .5, 1)] for y, z in ((.98, -.60), (1.10, -.52), (1.2, -.40))], '#ffffff', 'glass', closed=False, caps=False); m.tube([(.14, .35, .1), (.16, .4, .4), (.17, .52, .72)], [.03, .045, .05], STL, 'metal', 10); m.box(.02, .02, .9, 0, .36, .02, '#00e5ff', 'emit', .003)
wh = [(0, r, -.72), (0, r, .68)]; collect(m, wh, r, .15, 6); CFG['raya_moto'] = (dict(L=2.1, W=.7, H=1.2), wh, r)
PROPIOS = ('cargo_van', 'halcon_82', 'metro_bus', 'raya_moto', 'titan_truck', 'volta_ev')      # los demas son del paquete importado (tools/import_pack.py)
order = list(TRAF); flats = [flat(*t) for t in order]
# --- modelos jugables
for (name, m, wh, r, w, style, truck) in order:
    if name not in PROPIOS: continue
    M.all[:] = [m]
    tags = ['fl', 'fr', 'rl', 'rr'] if len(wh) == 4 else ['f', 'r']
    for (x, y, z), t in zip(wh, tags):
        q = M('wheel_' + t); wheel(q, x, y, z, r, w, style, 1 if x >= 0 else -1, truck=truck)
        if name == 'raya_moto': wheel(q, x, y, z, r, w, style, -1)
    m.name = 'body'; d = ROOT + 'vehicles/' + name; os.makedirs(d, exist_ok=True)
    for o in list(bpy.data.objects): bpy.data.objects.remove(o)
    for mt in list(bpy.data.materials): bpy.data.materials.remove(mt)
    for q in M.all: q.build(ao=not q.name.startswith('wheel'))
    for mt in bpy.data.materials:
        if mt.name.startswith('W_'): mt.name = 'LR_' + mt.name[2:]
    bpy.ops.export_scene.gltf(filepath=d + '/model.glb', export_format='GLB', export_animations=False, export_yup=True, export_vertex_color='ACTIVE', export_tangents=False)
    print('EXPORT', name, sum(len(q.f) for q in M.all))
os.makedirs(ROOT + 'tools/models/fuente', exist_ok=True); reset(); M.all[:] = [q for q in flats if q.name[:-2] in PROPIOS]; export(ROOT + 'tools/models/fuente/traffic.glb')
info = json.load(open(ROOT + 'assets/models/traffic.json'))
for k, v in CFG.items():
    if k in PROPIOS: info[k] = dict(L=v[0]['L'], W=v[0]['W'], H=v[0]['H'], wheels=v[1], r=v[2])
json.dump(info, open(ROOT + 'assets/models/traffic.json', 'w'), default=float)
