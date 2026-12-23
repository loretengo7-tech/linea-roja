"""Kit de modelado: primitivas con bisel, color y rol de material por cara, oclusion horneada y exportacion GLB.

Ejes del juego: X derecha, Y arriba, frente = +Z (muebles) o -Z (vehiculos). Unidades: metros.
Roles (material W_<rol>): matte gloss metal chrome glass emit fabric wood marble leather paint tint rubber screen water skinfur
"""
import bpy, bmesh, math
import numpy as np
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree


def lin(h):
    h = h.lstrip('#')
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c)


def R(x=0, y=0, z=0):
    return Matrix.Rotation(math.radians(y), 4, 'Y') @ Matrix.Rotation(math.radians(x), 4, 'X') @ Matrix.Rotation(math.radians(z), 4, 'Z')


class M:
    """Un modelo en construccion."""
    all = []

    def __init__(self, name):
        self.name = name
        self.v, self.f, self.c, self.r, self.uv, self.sm = [], [], [], [], [], []
        self.stack = [Matrix.Identity(4)]
        M.all.append(self)

    # --- transformaciones
    def at(self, x=0, y=0, z=0, r=(0, 0, 0), s=1.0):
        m = self
        t = Matrix.Translation((x, y, z)) @ R(*r) @ (Matrix.Scale(s, 4) if not isinstance(s, tuple) else Matrix.Diagonal((*s, 1)))

        class C:
            def __enter__(self_):
                m.stack.append(m.stack[-1] @ t)

            def __exit__(self_, *a):
                m.stack.pop()
        return C()

    def add(self, vs, fs, col, role='matte', smooth=True, uvs=None):
        b = len(self.v)
        T = self.stack[-1]
        flip = T.to_3x3().determinant() < 0
        col = lin(col) if isinstance(col, str) else col
        self.v += [T @ Vector(p) for p in vs]
        for i, f in enumerate(fs):
            f2 = [b + k for k in f]
            u = uvs[i] if uvs else None
            if flip:
                f2 = f2[::-1]
                u = u[::-1] if u else None
            self.f.append(f2)
            self.c.append(col)
            self.r.append(role)
            self.sm.append(smooth)
            self.uv.append(u)

    def bm(self, bm, col, role, smooth=True):
        bm.verts.index_update()
        self.add([v.co[:] for v in bm.verts], [[v.index for v in f.verts] for f in bm.faces], col, role, smooth)
        bm.free()

    # --- primitivas
    def box(self, w, h, d, x=0, y=0, z=0, col='#888888', role='matte', b=.01, seg=1, r=(0, 0, 0), base=True):
        """y = base (o centro si base=False)."""
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1)
        for v in bm.verts:
            v.co = Vector((v.co.x * w, v.co.y * h, v.co.z * d))
        b = min(b, w * .49, h * .49, d * .49)
        if b > 0:
            bmesh.ops.bevel(bm, geom=bm.edges[:], offset=b, segments=seg, affect='EDGES', profile=.5)
        with self.at(x, y + (h / 2 if base else 0), z, r):
            self.bm(bm, col, role)

    def cyl(self, r, h, x=0, y=0, z=0, col='#888888', role='matte', n=20, r2=None, b=.0, rot=(0, 0, 0), cap=True, base=True):
        r2 = r if r2 is None else r2
        prof = [(0, 0), (r - b, 0), (r, b), (r2, h - b), (r2 - b, h), (0, h)] if b else [(0, 0), (r, 0), (r2, h), (0, h)]
        if not cap:
            prof = prof[1:-1]
        with self.at(x, y, z, rot):
            with self.at(0, 0 if base else -h / 2, 0):
                self.lathe(prof, col, role, n)

    def lathe(self, prof, col, role='matte', n=20, arc=360, x=0, y=0, z=0):
        vs, fs = [], []
        full = arc >= 360
        m = n if full else n + 1
        for (r, h) in prof:
            for i in range(m):
                a = math.radians(arc) * i / n
                vs.append((r * math.sin(a), h, r * math.cos(a)))
        for j in range(len(prof) - 1):
            for i in range(n):
                k = (i + 1) % m
                q = [j * m + i, j * m + k, (j + 1) * m + k, (j + 1) * m + i]
                if prof[j][0] < 1e-6: q = [q[0], q[2], q[3]]
                elif prof[j + 1][0] < 1e-6: q = [q[0], q[1], q[2]]
                fs.append(q)
        with self.at(x, y, z):
            self.add(vs, fs, col, role)

    def sph(self, r, x=0, y=0, z=0, col='#888888', role='matte', n=14, s=(1, 1, 1)):
        k = max(n // 2, 4)
        with self.at(x, y, z, s=(s[0], s[1], s[2])):
            self.lathe([(r * math.sin(math.pi * i / k), -r * math.cos(math.pi * i / k)) for i in range(k + 1)], col, role, n)

    def tube(self, pts, r, col, role='metal', n=8, closed=False, cap=True):
        """Tubo a lo largo de puntos; r puede ser lista."""
        P = [Vector(p) for p in pts]
        rs = r if isinstance(r, (list, tuple)) else [r] * len(P)
        vs, fs = [], []
        up = Vector((0, 1, 0))
        nrm = None
        for i, p in enumerate(P):
            a = P[i - 1] if i or closed else p
            b_ = P[(i + 1) % len(P)] if i < len(P) - 1 or closed else p
            t = (b_ - a).normalized()
            if nrm is None:
                nrm = t.cross(up if abs(t.dot(up)) < .9 else Vector((1, 0, 0))).normalized()
            nrm = (nrm - t * nrm.dot(t)).normalized()
            bn = t.cross(nrm)
            for k in range(n):
                a_ = 2 * math.pi * k / n
                vs.append(p + (nrm * math.cos(a_) + bn * math.sin(a_)) * rs[i])
        L = len(P)
        for i in range(L if closed else L - 1):
            j = (i + 1) % L
            for k in range(n):
                q = (k + 1) % n
                fs.append([i * n + k, i * n + q, j * n + q, j * n + k])
        if cap and not closed:
            fs.append(list(range(n))[::-1])
            fs.append([(L - 1) * n + k for k in range(n)])
        self.add(vs, fs, col, role)

    def loft(self, rings, col, role='matte', closed=True, caps=True, smooth=True):
        """Une anillos con igual numero de puntos."""
        n = len(rings[0])
        vs = [p for r in rings for p in r]
        fs = []
        for j in range(len(rings) - 1):
            for i in range(n if closed else n - 1):
                k = (i + 1) % n
                fs.append([j * n + i, j * n + k, (j + 1) * n + k, (j + 1) * n + i])
        if caps and closed:
            fs.append(list(range(n))[::-1])
            fs.append([(len(rings) - 1) * n + i for i in range(n)])
        self.add(vs, fs, col, role, smooth)

    def quad(self, a, b, c, d, col, role='matte', uv=True):
        self.add([a, b, c, d], [[0, 1, 2, 3]], col, role, False, [[(0, 0), (1, 0), (1, 1), (0, 1)]] if uv else None)

    def panel(self, w, h, x=0, y=0, z=0, col='#ffffff', role='screen', r=(0, 0, 0)):
        """Plano con UV 0-1 mirando a +Z, y = centro."""
        with self.at(x, y, z, r):
            self.quad((-w / 2, -h / 2, 0), (w / 2, -h / 2, 0), (w / 2, h / 2, 0), (-w / 2, h / 2, 0), col, role)

    def cushion(self, w, h, d, x=0, y=0, z=0, col='#888888', role='fabric', puff=.35, r=(0, 0, 0)):
        """Almohadon: costados redondeados, tapa abombada con anillos hasta el centro (la luz y la sombra no se estiran)."""
        big = max(w, d)
        n = 14 if big < .2 else 20 if big < .7 else 28
        # perfil: (radio relativo, altura -1..1)
        k = puff * .16
        prof = [(.0, -1), (.80, -1), (.93, -.82), (1, -.35), (1, .25), (.965 - k * .3, .66), (.88 - k * .5, .88), (.68, .985 - k * .1), (.38, 1.0), (.0, 1.0)]
        if big < .2: prof = [prof[q] for q in (1, 3, 4, 6, 7, 9)]
        dome = puff * .22      # cuanto sube el centro respecto del borde
        rings = []
        for q, t in prof:
            ring = []
            for i in range(n):
                a = 2 * math.pi * i / n
                ca, sa = math.cos(a), math.sin(a)
                e = .42 + (1 - q) * .3
                yy = t * h / 2 * (1 - dome * q ** 3 if t > 0 else 1)
                ring.append((math.copysign(abs(ca) ** e, ca) * w / 2 * max(q, .004), yy, -math.copysign(abs(sa) ** e, sa) * d / 2 * max(q, .004)))
            rings.append(ring)
        with self.at(x, y + h / 2, z, r):
            self.loft(rings, col, role)

    def duvet(self, w, z0, z1, y, drop, col, role='fabric', seed=1, foot=True, th=.03, amp=.012):
        """Acolchado o manta que cae a los costados (y a los pies si `foot`): pliegues suaves, de z0 (cabecera) a z1 (pies). y = altura del colchon."""
        import random
        rr = random.Random(seed)
        wav = [(rr.uniform(2, 9), rr.uniform(-7, 7), rr.uniform(0, 6.3), rr.uniform(.4, 1)) for _ in range(7)]
        noise = lambda a, b: sum(math.sin(a * p + b * q + f) * g for p, q, f, g in wav) / 4.5
        rad, half = .05, w / 2 + .022
        def bend(s, lim):      # recorrido sobre la tela -> (avance horizontal, caida)
            o = abs(s) - (lim - rad)
            if o <= 0: return s, 0.
            sg = 1 if s > 0 else -1; q = o / rad
            if q < math.pi / 2: return sg * (lim - rad + rad * math.sin(q)), rad * (1 - math.cos(q))
            return sg * lim, rad + (o - rad * math.pi / 2)
        nu = 34; side = half + drop + .02
        us = [(1 - 2 * i / nu) for i in range(nu + 1)]; us = [side * (abs(u) ** .9) * (1 if u > 0 else -1) for u in us]
        ln = z1 - z0; nv = max(6, int(ln / .075)); tot = ln + (drop if foot else 0); rows = []
        for j in range(nv + 1):
            t = tot * j / nv; row = []
            zz, fz = bend(t - ln / 2, ln / 2 + .022) if foot else (t - ln / 2, 0.)
            if not foot or t < ln / 2: zz, fz = t - ln / 2, 0.
            for u in us:
                xx, fx = bend(u, half); fall = max(fx, fz); fall = min(fall, drop + .012 * noise(u * 3, t * 3)) if fall > rad else fall
                lump = noise(xx * 1.7, zz * 1.7) * amp; edge = min(1, fall / .12)
                fold = .015 * (1 + math.sin((zz if fx > fz else xx) * 21 + noise(zz, xx) * 2)) * edge
                sx = (1 if u > 0 else -1) * fold if fx > rad * .6 else 0; sz = fold if fz > rad * .6 else 0
                row.append((xx + sx, y + th + (lump * (1 - edge * .7)) - fall, (z0 + z1) / 2 + zz + sz))
            rows.append(row)
        self.loft(rows, col, role, closed=False, caps=False)
        hem = [[(p[0] * .985, p[1] - th * 1.5, p[2] + .03) for p in rows[0]], [(p[0], p[1] - th * .75, p[2] - .008) for p in rows[0]], rows[0]]      # espesor a la vista en el borde de la cabecera
        self.loft(hem, col, role, closed=False, caps=False)

    # --- construccion
    def build(self, ao=True, ao_floor=True, origin=None):
        me = bpy.data.meshes.new(self.name)
        # a ejes de Blender
        me.from_pydata([(p.x, -p.z, p.y) for p in self.v], [], self.f)
        roles = sorted(set(self.r))
        for r in roles:
            me.materials.append(bpy.data.materials.get('W_' + r) or bpy.data.materials.new('W_' + r))
        ix = {r: i for i, r in enumerate(roles)}
        me.polygons.foreach_set('material_index', [ix[r] for r in self.r])
        me.polygons.foreach_set('use_smooth', self.sm)
        ul = me.uv_layers.new(name='UV')
        col = me.color_attributes.new('Col', 'FLOAT_COLOR', 'CORNER')
        occ = np.ones(len(me.vertices), np.float32)
        me.update()
        me.calc_loop_triangles()
        if ao:
            occ = self._ao(me, ao_floor)
        cs = np.ones((len(me.loops), 4), np.float32)
        uvs = np.zeros((len(me.loops), 2), np.float32)
        for p, c, u, r in zip(me.polygons, self.c, self.uv, self.r):
            n = p.normal
            ax = max(range(3), key=lambda k: abs(n[k]))
            for k, li in enumerate(p.loop_indices):
                vi = me.loops[li].vertex_index
                o = 1 if r in ('emit', 'screen', 'japanlit') else .75 + .25 * occ[vi] if r == 'japan' else occ[vi]
                cs[li, :3] = [q * o for q in c]
                co = me.vertices[vi].co
                uvs[li] = u[k] if u else ((co.y, co.z) if ax == 0 else (co.x, co.z) if ax == 1 else (co.x, co.y))
        col.data.foreach_set('color', cs.ravel())
        ul.data.foreach_set('uv', uvs.ravel())
        me.color_attributes.active_color = col
        ob = bpy.data.objects.new(self.name, me)
        bpy.context.scene.collection.objects.link(ob)
        # aristas vivas segun angulo
        bm = bmesh.new()
        bm.from_mesh(me)
        bmesh.ops.recalc_face_normals(bm, faces=[f for f in bm.faces]) if getattr(self, 'recalc', False) else None
        for e in bm.edges:
            if len(e.link_faces) == 2 and e.calc_face_angle(0) > math.radians(38):
                e.smooth = False
        bm.to_mesh(me)
        bm.free()
        return ob

    def _ao(self, me, floor):
        vs = [v.co.copy() for v in me.vertices]
        bvh = BVHTree.FromPolygons(vs, [p.vertices[:] for p in me.polygons], epsilon=1e-5)
        size = max(me.vertices[0].co.length, *(max(abs(c) for c in v) for v in vs))
        reach = min(max(size * .5, .12), 1.2)
        rng = np.random.default_rng(3)
        d = rng.standard_normal((20, 3))
        d /= np.linalg.norm(d, axis=1)[:, None]
        occ = np.ones(len(vs), np.float32)
        low = min(v.z for v in vs)
        for i, v in enumerate(me.vertices):
            n = v.normal
            if n.length < .1:
                continue
            hit = tot = 0
            o = v.co + n * .003
            for q in d:
                q = Vector(q)
                w = q.dot(n)
                if w < 0:
                    q, w = -q, -w
                if w < .08:
                    continue
                tot += w
                h = bvh.ray_cast(o, q, reach)
                if h[0] is not None:
                    hit += w * (1 - h[3] / reach) ** .6
                elif floor and q.z < 0 and (o.z - low) / -q.z < reach:
                    hit += w * .8 * (1 - (o.z - low) / -q.z / reach)
            occ[i] = max(1 - .85 * hit / max(tot, .01), .16)
        return occ


def export(path, only=None):
    """Exporta todos los modelos definidos (cada uno es un objeto con su nombre)."""
    for m in M.all:
        m.build()
    bpy.ops.export_scene.gltf(filepath=path, export_format='GLB', export_animations=False, export_yup=True, export_vertex_color='ACTIVE', export_tangents=False, export_materials='EXPORT')
    print('EXPORT', path, len(M.all), 'modelos', sum(len(m.f) for m in M.all), 'caras')
    M.all.clear()


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    M.all.clear()
