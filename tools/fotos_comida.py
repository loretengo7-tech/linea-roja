"""Fotos de comida para las etiquetas de los productos de las tiendas: se arma cada alimento y se lo fotografia con Cycles en un
mini estudio (fondo transparente). Los modelos de Poly Haven son CC0; el resto se modela aca. Salen en tools/models/fuente/fotos/*.webp
Uso: python3 tools/fotos_comida.py <carpeta con ph/ y ph2/> [nombres...]   (necesita bpy)"""
import bpy, bmesh, glob, math, os, random, sys
import numpy as np
from mathutils import Matrix, Vector, noise
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); L = os.path.abspath(sys.argv[1]); ONLY = sys.argv[2:]; OUT = R + '/tools/models/fuente/fotos/'
PX = int(os.environ.get('PX', 512)); SPP = int(os.environ.get('SPP', 64))


def clean():
    bpy.ops.wm.read_factory_settings(use_empty=True); s = bpy.context.scene; s.render.engine = 'CYCLES'; c = s.cycles; c.samples = SPP; c.use_denoising = True; c.use_adaptive_sampling = True; c.adaptive_threshold = .03
    c.max_bounces = 7; s.render.film_transparent = True; s.render.resolution_x = s.render.resolution_y = PX; s.view_settings.view_transform = 'Standard'; s.view_settings.look = 'None'; s.render.threads_mode = 'FIXED'; s.render.threads = int(os.environ.get('HILOS', 3))
    w = bpy.data.worlds.new('w'); s.world = w; w.use_nodes = True; b = w.node_tree.nodes['Background'] if 'Background' in w.node_tree.nodes else w.node_tree.nodes.new('ShaderNodeBackground'); b.inputs[0].default_value = (1, .98, .95, 1); b.inputs[1].default_value = .42
    if not w.node_tree.nodes.get('World Output'): o = w.node_tree.nodes.new('ShaderNodeOutputWorld'); w.node_tree.links.new(b.outputs[0], o.inputs[0])


def light(p, size, power, col=(1, 1, 1)):
    l = bpy.data.lights.new('l', 'AREA'); l.size = size; l.energy = power; l.color = col; o = bpy.data.objects.new('l', l); bpy.context.collection.objects.link(o); o.location = p; o.rotation_euler = (Vector((0, 0, .03)) - Vector(p)).to_track_quat('-Z', 'Y').to_euler()


def mat(name, col, rough=.5, sss=0., sssc=None, coat=0., metal=0., trans=0., bump=0., bscale=60., mix=None, mscale=20., ior=1.45, spec=.5):
    """Material con variacion: `mix` es un segundo color que se mezcla con ruido; `bump` relieve en metros."""
    m = bpy.data.materials.new(name); m.use_nodes = True; t = m.node_tree; b = next(n for n in t.nodes if n.type == 'BSDF_PRINCIPLED'); I = b.inputs
    lin = lambda c: tuple(((v / 255) / 12.92 if v <= 10 else ((v / 255 + .055) / 1.055) ** 2.4) for v in c) + (1,)
    I['Base Color'].default_value = lin(col); I['Roughness'].default_value = rough; I['Metallic'].default_value = metal; I['IOR'].default_value = ior; I['Transmission Weight'].default_value = trans; I['Coat Weight'].default_value = coat; I['Coat Roughness'].default_value = .08; I['Specular IOR Level'].default_value = spec
    if sss: I['Subsurface Weight'].default_value = sss; I['Subsurface Radius'].default_value = (.010, .005, .003); I['Subsurface Scale'].default_value = 1.
    tc = t.nodes.new('ShaderNodeTexCoord')
    if mix:
        n = t.nodes.new('ShaderNodeTexNoise'); n.inputs['Scale'].default_value = mscale; n.inputs['Detail'].default_value = 5; t.links.new(tc.outputs['Object'], n.inputs['Vector']); r = t.nodes.new('ShaderNodeValToRGB'); r.color_ramp.elements[0].position = .38; r.color_ramp.elements[1].position = .64
        r.color_ramp.elements[0].color = lin(col); r.color_ramp.elements[1].color = lin(mix); t.links.new(n.outputs[0], r.inputs[0]); t.links.new(r.outputs[0], I['Base Color'])
    if bump:
        n = t.nodes.new('ShaderNodeTexNoise'); n.inputs['Scale'].default_value = bscale; n.inputs['Detail'].default_value = 4; t.links.new(tc.outputs['Object'], n.inputs['Vector']); u = t.nodes.new('ShaderNodeBump'); u.inputs['Distance'].default_value = bump; u.inputs['Strength'].default_value = 1.; t.links.new(n.outputs[0], u.inputs['Height']); t.links.new(u.outputs[0], I['Normal'])
    return m


def obj(me, m=None, loc=(0, 0, 0), rot=(0, 0, 0), sc=1.):
    o = bpy.data.objects.new(me.name, me); bpy.context.collection.objects.link(o); o.location = loc; o.rotation_euler = rot; o.scale = (sc,) * 3 if isinstance(sc, (int, float)) else sc
    if m and not me.materials: me.materials.append(m)
    return o


def lathe(prof, n=48, sx=1., sy=1., name='l'):
    v, f = [], []; k = len(prof)
    for i in range(n):
        a = i * math.tau / n
        for r, z in prof: v.append((r * math.cos(a) * sx, r * math.sin(a) * sy, z))
    for i in range(n):
        for j in range(k - 1): a, b = i * k + j, (i + 1) % n * k + j; f.append((a, b, b + 1, a + 1))
    me = bpy.data.meshes.new(name); me.from_pydata(v, [], f); me.polygons.foreach_set('use_smooth', [True] * len(f)); b = bmesh.new(); b.from_mesh(me); bmesh.ops.remove_doubles(b, verts=b.verts, dist=1e-6); bmesh.ops.recalc_face_normals(b, faces=b.faces); b.to_mesh(me); b.free(); return me


def ball(r, sx=1., sy=1., sz=1., amp=0., f=30., seg=3, seed=0, name='b'):
    me = bpy.data.meshes.new(name); b = bmesh.new(); bmesh.ops.create_icosphere(b, subdivisions=seg, radius=r)
    for v in b.verts: d = 1 + amp * noise.noise(v.co * f + Vector((seed * 7.3, 0, 0))); v.co = Vector((v.co.x * sx, v.co.y * sy, v.co.z * sz)) * d
    b.to_mesh(me); b.free(); me.polygons.foreach_set('use_smooth', [True] * len(me.polygons)); return me


def slab(x, y, z, bev=.002, seg=3, name='s', amp=0., f=40., cuts=0):
    me = bpy.data.meshes.new(name); b = bmesh.new(); bmesh.ops.create_cube(b, size=1.)
    for v in b.verts: v.co = Vector((v.co.x * x, v.co.y * y, v.co.z * z))
    if cuts: bmesh.ops.subdivide_edges(b, edges=b.edges[:], cuts=cuts, use_grid_fill=True)
    if bev: bmesh.ops.bevel(b, geom=[e for e in b.edges if e.is_boundary or e.calc_face_angle(0) > .5], offset=bev, segments=seg, affect='EDGES', profile=.5)
    for v in b.verts:
        if amp: v.co += v.co.normalized() * amp * noise.noise(v.co * f)
    b.to_mesh(me); b.free(); me.polygons.foreach_set('use_smooth', [True] * len(me.polygons)); return me


def tube(pts, r, n=10, name='t'):
    c = bpy.data.curves.new(name, 'CURVE'); c.dimensions = '3D'; c.bevel_depth = r; c.bevel_resolution = 3; c.use_fill_caps = True; s = c.splines.new('NURBS'); s.points.add(len(pts) - 1)
    for p, q in zip(s.points, pts): p.co = (*q, 1)
    s.use_endpoint_u = True; s.order_u = 3; return c


def catcher():
    me = bpy.data.meshes.new('piso'); me.from_pydata([(-2, -2, 0), (2, -2, 0), (2, 2, 0), (-2, 2, 0)], [], [(0, 1, 2, 3)]); o = obj(me, mat('piso', (225, 222, 218), .6)); o.is_shadow_catcher = True; return o


def pile(make, gap, R, H, seed=1, flat=0., layers=3, fill=None):
    """Monton: capas de una loma con las piezas a `gap` metros entre si. `make(i)` crea la pieza i. flat = cuanto se acuestan contra la superficie."""
    random.seed(seed); n = 0; out = []
    for L_ in range(layers):
        k = 1 - L_ * gap * .62 / R; P = []; r_, h_ = R * k, max(H * k - (0 if L_ == 0 else gap * .1), gap * .3)
        for _ in range(9000):
            a = random.random() * math.tau; u = math.sqrt(random.random()); z = h_ * max(0, 1 - u ** 2.1) ** .75; p = Vector((u * r_ * math.cos(a), u * r_ * math.sin(a), z + gap * .28))
            if all((p - q).length_squared > gap * gap * (.72 if L_ else .60) for q in P):
                P.append(p); o = make(n); n += 1; nr = Vector((p.x / r_ * h_ / R * 1.6, p.y / r_ * h_ / R * 1.6, 1)).normalized(); q0 = nr.to_track_quat('Z', 'Y') @ Matrix.Rotation(random.random() * 6.28, 3, 'Z').to_quaternion()
                q1 = Matrix.Rotation(random.random() * 6.28, 3, Vector((random.gauss(0, 1), random.gauss(0, 1), random.gauss(0, 1))).normalized()).to_quaternion(); o.rotation_mode = 'QUATERNION'; o.rotation_quaternion = q1.slerp(q0, flat); o.location = p; out.append(o)
        if L_ == 0: bpy.context.view_layer.update()
    if fill: obj(ball(R * .82, 1, 1, H / R * .80, 0, 1, 4), fill)
    return out


def ph(name, n=1, sub='ph2', objs=None):
    """Modelo de Poly Haven unido en un solo objeto; devuelve n copias."""
    p = [q for q in (f'{L}/ph/{name}/{name}.gltf', f'{L}/ph2/{name}/{name}.gltf') if os.path.exists(q)][0]; old = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=p); new = [o for o in bpy.data.objects if o not in old]; ms = [o for o in new if o.type == 'MESH']
    if objs is not None: ms = [sorted(ms, key=lambda o: o.name)[i] for i in objs]
    bpy.context.view_layer.update(); b = bmesh.new(); mats = []; T = []
    for o in ms:
        me = o.data.copy(); me.transform(o.matrix_world); k = len(mats); mats += list(me.materials); T.append((me, k))
    for me, k in T:
        f0 = len(b.faces); b.from_mesh(me); b.faces.ensure_lookup_table()
        for f in b.faces[f0:]: f.material_index += k
    out = bpy.data.meshes.new(name); b.to_mesh(out); b.free(); [out.materials.append(m) for m in mats]
    co = np.array([v.co for v in out.vertices]); c = (co.min(0) + co.max(0)) / 2; out.transform(Matrix.Translation(-Vector(c)))
    for o in new: bpy.data.objects.remove(o)
    q = [obj(out)]
    for _ in range(n - 1): q.append(obj(out))
    return q


def shot(name, el=28, az=0, zoom=1.0, lens=85, up=0.):
    """Encuadra todo lo visible y dispara."""
    catcher(); bpy.context.view_layer.update(); dg = bpy.context.evaluated_depsgraph_get(); P = []
    for o in bpy.context.scene.objects:
        if o.type in ('MESH', 'CURVE') and not o.hide_render and not o.is_shadow_catcher:
            e = o.evaluated_get(dg); me = e.to_mesh(); a = np.empty(len(me.vertices) * 3, 'f4'); me.vertices.foreach_get('co', a); M = np.array(o.matrix_world); a = a.reshape(-1, 3)[::max(1, len(me.vertices) // 400)]; P.append(a @ M[:3, :3].T + M[:3, 3]); e.to_mesh_clear()
    P = np.vstack(P); e, a = math.radians(el), math.radians(az); d = np.array([math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)]); r = np.array([math.cos(a), math.sin(a), 0]); u = np.cross(r, -d) * 1.
    u = np.cross(d, r); x, y = P @ r, P @ u; cx, cy = (x.max() + x.min()) / 2, (y.max() + y.min()) / 2; h = max(x.max() - x.min(), y.max() - y.min()) * 1.10 / zoom
    ce = r * cx + u * cy; cam = bpy.data.cameras.new('c'); cam.lens = lens; o = bpy.data.objects.new('c', cam); bpy.context.collection.objects.link(o); dist = h * lens / 36 + (P @ d).max() * .5; o.location = Vector(ce + d * dist); o.rotation_euler = Vector(-d).to_track_quat('-Z', 'Y').to_euler(); cam.clip_start = .001
    bpy.context.scene.camera = o; k = h / .25
    light((-.45 * k, -.30 * k, .60 * k), .35 * k, 7.4 * k * k); light((.55 * k, -.10 * k, .35 * k), .5 * k, 3.0 * k * k, (1, .95, .88)); light((.05 * k, .55 * k, .45 * k), .3 * k, 5 * k * k, (.95, .97, 1))
    s = bpy.context.scene; s.render.image_settings.file_format = 'WEBP'; s.render.image_settings.color_mode = 'RGBA'; s.render.image_settings.quality = 90; s.render.filepath = OUT + name + '.webp'; bpy.ops.render.render(write_still=True)


rnd = random.uniform
F = {}
def foto(f): F[f.__name__] = f; return f


def place(q, spots):
    for o, (x, y, z, rx, ry, rz) in zip(q, spots): o.location = (x, y, z); o.rotation_euler = [math.radians(v) for v in (rx, ry, rz)]
def rest(o, z=0.):
    """Apoya el objeto en el piso."""
    bpy.context.view_layer.update(); co = np.array([o.matrix_world @ v.co for v in o.data.vertices]); o.location.z -= co[:, 2].min() - z
def group(name, spots, **k):
    q = ph(name, len(spots), **k); place(q, [(x, y, 0, rx, ry, rz) for x, y, rx, ry, rz in spots]); [rest(o) for o in q]; return q


@foto
def manzana(): group('food_apple_01', [(0, 0, 0, 0, 20), (.075, .035, 0, 0, 160), (-.055, .06, 12, 0, 250)]); shot('manzana', 22)
@foto
def palta(): group('food_avocado_01', [(0, 0, 80, 0, 20), (.07, .05, 90, 0, 70), (-.05, .07, 0, 0, 200)]); shot('palta', 26)
@foto
def limon(): group('lemon', [(0, 0, 0, 0, 20), (.07, .04, 0, 10, 100), (-.05, .06, 10, 0, 190)]); shot('limon', 26)
@foto
def lima(): group('food_lime_01', [(0, 0, 0, 80, 20), (.055, .035, 0, 90, 100), (-.045, .05, 10, 80, 190)]); shot('lima', 26)
@foto
def kiwi(): group('food_kiwi_01', [(0, 0, 0, 90, 20), (.06, .035, 0, 90, 110), (-.05, .05, 0, 80, 200)]); shot('kiwi', 26)
@foto
def lichi(): group('food_lychee_01', [(0, 0, 0, 0, 0), (.045, .02, 20, 0, 90), (-.035, .035, 0, 30, 200)]); shot('lichi', 26)
@foto
def pera(): group('food_pears_asian_01', [(0, 0, 0, 0, 0)]); shot('pera', 24)
@foto
def granada(): group('food_pomegranate_01', [(0, 0, 0, 0, 20), (.09, .05, 15, 0, 120)]); shot('granada', 24)
@foto
def banana(): group('bananas', [(0, 0, 0, 0, 0)], objs=[-1]); shot('banana', 30)
@foto
def cebolla(): group('yellow_onion', [(0, 0, 0, 0, 20), (.09, .05, 0, 40, 140)]); shot('cebolla', 24)
@foto
def batata(): group('sweet_potato', [(0, 0, 90, 0, 60), (.02, .08, 90, 0, 100)]); shot('batata', 28)
@foto
def croissant(): group('croissant', [(0, 0, 0, 0, 10), (.05, .13, 0, 0, 190)]); shot('croissant', 32)
@foto
def torta_zanahoria(): group('carrot_cake', [(0, 0, 0, 0, 0)]); shot('torta_zanahoria', 28, 25)
@foto
def torta_choco(): group('strawberry_chocolate_cake', [(0, 0, 0, 0, 0)]); shot('torta_choco', 28, 20)


def beads(me, m, n, r, h, seed=2, sc=(.9, 1.1)):
    """Monton de granos sin simulacion: cascara de una loma, cada uno apoyado al azar."""
    random.seed(seed); me.materials.append(m) if not me.materials else 0
    for i in range(n):
        a = rnd(0, math.tau); q = r * math.sqrt(random.random()); z = h * (1 - (q / r) ** 2) ** .8; obj(me, None, (q * math.cos(a), q * math.sin(a), max(z + rnd(-.002, .001), .002)), [rnd(0, 6.28) for _ in range(3)], rnd(*sc))


@foto
def papas():
    m = mat('chip', (226, 172, 84), .45, .15, coat=.1, mix=(190, 116, 44), mscale=55, bump=.0012, bscale=110); q = []
    for k in range(5):
        me = bpy.data.meshes.new('chip'); b = bmesh.new(); bmesh.ops.create_circle(b, cap_ends=True, segments=40, radius=.024); bmesh.ops.triangulate(b, faces=b.faces); bmesh.ops.subdivide_edges(b, edges=b.edges[:], cuts=4, use_grid_fill=True); c = rnd(14, 24)
        for v in b.verts: x, y = v.co.x, v.co.y; v.co.x *= 1.12; v.co.z = c * (x * x - .35 * y * y) * .7 + .0022 * noise.noise(Vector((x * 70 + k * 9, y * 70, 0))); v.co *= 1 + .05 * noise.noise(Vector((x * 40, y * 40, k * 3.)))
        b.to_mesh(me); b.free(); me.polygons.foreach_set('use_smooth', [True] * len(me.polygons)); me.materials.append(m); q.append(me)
    def one(i): o = obj(q[i % 5]); d = o.modifiers.new('s', 'SOLIDIFY'); d.thickness = .0013; return o
    pile(one, .027, .075, .050, 3, .72, 4, mat('f', (150, 90, 30))); shot('papas', 34, zoom=1.08)


@foto
def galletitas():
    m = mat('g', (206, 150, 86), .75, .1, mix=(168, 108, 54), mscale=45, bump=.0022, bscale=75); ch = mat('ch', (52, 26, 14), .28, coat=.3); items = []
    spots = [(0, 0, .0085, 0, 0, 0), (.004, .002, .0250, 3, 2, 60), (-.003, .001, .0415, -3, 1, 130), (.002, -.002, .0580, 2, -4, 200), (.052, -.030, .026, 58, 0, 40), (-.050, -.036, .0085, 0, 0, 90), (-.040, -.052, .0245, 9, -5, 10), (.058, .012, .0085, 0, 0, 0)]
    for k, (x, y, z, rx, ry, rz) in enumerate(spots): me = ball(.031, 1, 1, .26, .16, 45, 5, k); me.materials.append(m); items.append(obj(me, None, (x, y, z), [math.radians(v) for v in (rx, ry, rz)]))
    bpy.context.view_layer.update(); random.seed(5)
    for o in items:
        for j in range(15):
            a = rnd(0, 6.28); r = .026 * math.sqrt(random.random()); s = 1 if j % 3 else -1; c = obj(ball(rnd(.0032, .005), 1, 1, .8, .3, 200, 2, j), ch); c.matrix_world = o.matrix_world @ Matrix.Translation((r * math.cos(a), r * math.sin(a), s * .0077 * math.sqrt(max(0, 1 - (r / .031) ** 2))))
    shot('galletitas', 34)


@foto
def cereal():
    c = [mat('a%d' % i, a, .6, .2, mix=b, mscale=70, bump=.0009, bscale=160) for i, (a, b) in enumerate((((226, 160, 74), (190, 112, 40)), ((232, 96, 70), (196, 58, 46)), ((244, 196, 84), (220, 152, 50))))]; items = []
    for i in range(3):
        me = bpy.data.meshes.new('t'); v = []; f = []; n, k = 20, 10
        for a in range(n):
            for b in range(k): t, u = a * math.tau / n, b * math.tau / k; r = .0062 + .0030 * math.cos(u); v.append((r * math.cos(t), r * math.sin(t), .0030 * math.sin(u)))
        for a in range(n):
            for b in range(k): f.append((a * k + b, (a + 1) % n * k + b, (a + 1) % n * k + (b + 1) % k, a * k + (b + 1) % k))
        me.from_pydata(v, [], f); me.polygons.foreach_set('use_smooth', [True] * len(f)); items.append(me)
    q = [items[k] for k in range(3)]; [q[k].materials.append(c[k]) for k in range(3)]; pile(lambda i: obj(q[i % 3]), .0150, .052, .034, 4, .45, fill=mat('f', (120, 60, 20))); shot('cereal', 34)


@foto
def cafe():
    m = mat('c', (74, 38, 20), .32, coat=.35, mix=(48, 24, 12), mscale=80, bump=.0004, bscale=200); me = ball(.0062, 1.25, .92, .62, .05, 90, 4)
    for v in me.vertices:
        if v.co.z > 0: v.co.z *= .55 + .45 * min(1, (abs(v.co.y) / .0016) ** .8) if abs(v.co.y) < .0016 else 1
    me.materials.append(m); pile(lambda i: obj(me), .0106, .046, .028, 6, .5, fill=mat('f', (24, 12, 6))); shot('cafe', 36)


@foto
def fideos():
    m = mat('f', (240, 196, 98), .35, .35, coat=.2); random.seed(7)
    for i in range(230):
        a = rnd(0, 6.28); r = .021 * math.sqrt(random.random()); x, z = r * math.cos(a), .022 + r * math.sin(a); t = rnd(-.035, .035); u = rnd(-.035, .035); y = rnd(-.006, .006); obj(tube([(x * 1.5 + t, -.12 + y, max(.001, z * 1.25 - .003 + rnd(-.006, .006))), (x, -.01, z), (x, .01, z), (x * 1.5 + u, .12 + y, max(.001, z * 1.25 + rnd(-.006, .006)))], .0009), m)
    obj(lathe([(.0225, -.006), (.0245, -.006), (.0245, .006), (.0225, .006), (.0225, -.006)], 40), mat('hilo', (196, 40, 34), .6), (0, 0, .022), (math.pi / 2, 0, 0)); shot('fideos', 34, 48)


@foto
def arroz():
    m = mat('a', (246, 242, 232), .35, .5, trans=.0); beads(ball(.0016, 1, 1, 2.5, 0, 1, 2), m, 2600, .055, .030); obj(ball(.054, 1, 1, .52, 0, 1, 4), m, (0, 0, -.001)); shot('arroz', 30)


@foto
def chocolate():
    m = mat('ch', (82, 42, 22), .30, .05, coat=.25, bump=.0002, bscale=160); q = []
    def bar(nx, ny, loc, rot):
        o = obj(slab(nx * .024, ny * .024, .006, .001), m, loc, rot); bpy.context.view_layer.update()
        for i in range(nx):
            for j in range(ny):
                me = slab(.0216, .0216, .005, 0, name='q')
                for v in me.vertices:
                    if v.co.z > 0: v.co.x *= .80; v.co.y *= .80
                b = bmesh.new(); b.from_mesh(me); bmesh.ops.bevel(b, geom=b.edges[:], offset=.0009, segments=3, affect='EDGES', profile=.6); b.to_mesh(me); b.free(); me.polygons.foreach_set('use_smooth', [True] * len(me.polygons)); s = obj(me, m); s.matrix_world = o.matrix_world @ Matrix.Translation(((i - (nx - 1) / 2) * .024, (j - (ny - 1) / 2) * .024, .0052))
    bar(4, 5, (0, 0, .003), (0, 0, .35)); bar(3, 2, (.012, -.028, .017), (.10, .05, -.3)); bar(2, 1, (-.045, .012, .014), (0, .16, .9)); shot('chocolate', 38)


@foto
def tomate():
    m = mat('t', (206, 34, 22), .16, .25, coat=.6, mix=(222, 62, 28), mscale=9); g = mat('g', (70, 120, 40), .55, .1)
    for x, y, a, s in ((0, 0, 0, 1), (.066, .04, 1, .92), (-.052, .056, 2, .96)):
        me = ball(.034 * s, 1, 1, .84, .0, 1, 5)
        for v in me.vertices: r = math.hypot(v.co.x, v.co.y); th = math.atan2(v.co.y, v.co.x); v.co.z -= .009 * s * math.exp(-(r / .009) ** 2) * (1 if v.co.z > 0 else -.4); k = 1 + .018 * math.cos(th * 5 + a) * min(1, r / .02); v.co.x *= k; v.co.y *= k
        obj(me, m, (x, y, .0285 * s), (.12 * a, .1, a)); 
        for k in range(5): t = k * 1.257 + a; obj(tube([(x, y, .051 * s), (x + .010 * math.cos(t), y + .010 * math.sin(t), .0545 * s), (x + .021 * math.cos(t), y + .021 * math.sin(t), .0525 * s)], .0013), g)
        obj(tube([(x, y, .050 * s), (x + .002, y, .058 * s), (x + .006, y + .002, .064 * s)], .0018), g)
    shot('tomate', 28)


@foto
def arvejas(): m = mat('p', (112, 168, 48), .25, .35, coat=.35, mix=(136, 190, 66), mscale=12, bump=.0002, bscale=240); me = ball(.0046, 1, 1, .97, .02, 200, 4); me.materials.append(m); pile(lambda i: obj(me), .0092, .036, .024, 9, fill=mat('f', (60, 96, 24))); shot('arvejas', 34)
@foto
def choclo():
    m = mat('k', (250, 200, 48), .22, .4, coat=.4, mix=(244, 176, 30), mscale=60); me = ball(.0052, .85, .62, 1, .06, 90, 4)
    for v in me.vertices: v.co.x *= 1 + v.co.z * 60 * .5; v.co.y *= 1 + v.co.z * 30
    me.materials.append(m); pile(lambda i: obj(me), .0094, .038, .025, 10, fill=mat('f', (190, 130, 20))); shot('choclo', 34)
@foto
def almendras():
    m = mat('n', (158, 96, 50), .6, .1, mix=(126, 72, 34), mscale=70, bump=.0007, bscale=180); me = ball(.0085, 1.45, .92, .55, .05, 80, 4)
    for v in me.vertices: v.co.y *= 1 - max(0, v.co.x) * 34
    me.materials.append(m); pile(lambda i: obj(me), .0170, .056, .034, 11, .55, fill=mat('f', (60, 30, 14))); shot('almendras', 34)
@foto
def gomitas():
    cs = [(226, 30, 40), (250, 160, 20), (60, 190, 60), (250, 220, 40), (240, 90, 140)]; ms = [mat('g%d' % i, c, .12, .6, trans=.55, ior=1.4, coat=.2) for i, c in enumerate(cs)]; q = [slab(.013, .013, .010, .0035, 5) for _ in cs]; [q[k].materials.append(ms[k]) for k in range(5)]; pile(lambda i: obj(q[i % 5]), .0150, .044, .028, 12, .35); shot('gomitas', 34)
@foto
def croquetas():
    a, b = [mat('d%d' % i, c, .8, 0, mix=c2, mscale=60, bump=.0011, bscale=150) for i, (c, c2) in enumerate((((150, 92, 48), (118, 68, 34)), ((176, 64, 40), (142, 44, 28))))]; q = [ball(.0072, 1, 1, .55, .22, 110, 3, i) for i in range(8)]; [e.materials.append(a if i % 4 else b) for i, e in enumerate(q)]; pile(lambda i: obj(q[i % 8]), .0132, .054, .034, 13, .5, fill=mat('f', (70, 40, 20))); shot('croquetas', 34)


@foto
def frutilla():
    m = mat('f', (204, 22, 28), .22, .3, coat=.55, mix=(222, 50, 40), mscale=14); sd = mat('s', (236, 196, 110), .5); g = mat('g', (72, 132, 44), .5, .1); random.seed(3)
    for x, y, rx, rz in ((0, 0, 1.95, .5), (.045, .025, 2.05, -.7), (-.035, .040, 1.8, 1.7)):
        me = ball(.020, 1, 1, 1.25, .03, 50, 5)
        for v in me.vertices: k = 1 - max(0, -v.co.z) * 22; v.co.x *= k; v.co.y *= k
        o = obj(me, m, (x, y, .0185), (rx, 0, rz)); bpy.context.view_layer.update(); n = 74
        for i in range(n):
            z = 1 - 2 * (i + .5) / n; t = i * 2.39996; r = math.sqrt(1 - z * z); p = Vector((r * math.cos(t) * .020, r * math.sin(t) * .020, z * .025)); k = 1 - max(0, -p.z) * 22; p.x *= k; p.y *= k; s = obj(ball(.0009, .7, .5, 1.2, 0, 1, 1), sd); s.matrix_world = o.matrix_world @ Matrix.Translation(p * 1.0)
        for i in range(8): t = i * .785; h = obj(tube([(0, 0, .0245), (.008 * math.cos(t), .008 * math.sin(t), .0262), (.016 * math.cos(t), .016 * math.sin(t), .0225)], .0016), g); h.matrix_world = o.matrix_world.copy(); h.scale.z = 1
    shot('frutilla', 26)


@foto
def queso():
    m = mat('q', (248, 196, 74), .38, .5, coat=.1, bump=.0002, bscale=120); me = bpy.data.meshes.new('q'); b = bmesh.new(); n = 16; h = .036; V = [b.verts.new((0, 0, z)) for z in (0, h)]; T = [[b.verts.new((.10 * math.cos(-.35 + i * .7 / n), .10 * math.sin(-.35 + i * .7 / n), z)) for z in (0, h)] for i in range(n + 1)]
    for i in range(n): b.faces.new((T[i][0], T[i + 1][0], T[i + 1][1], T[i][1])); b.faces.new((V[1], T[i][1], T[i + 1][1])); b.faces.new((V[0], T[i + 1][0], T[i][0]))
    b.faces.new((V[0], T[0][0], T[0][1], V[1])); b.faces.new((T[n][0], V[0], V[1], T[n][1])); bmesh.ops.recalc_face_normals(b, faces=b.faces); b.to_mesh(me); b.free(); o = obj(me, m, (-.05, .0, 0), (0, 0, -.6)); random.seed(8)
    for i in range(15): r = rnd(.0035, .0085); t = rnd(.012, .09); s = rnd(-1, 1); c = obj(ball(r, 1, 1, 1, 0, 1, 3), None, (0, 0, 0)); c.hide_render = True; e = -.35 if i % 2 else .35; c.matrix_world = o.matrix_world @ Matrix.Translation((t * math.cos(e), t * math.sin(e), rnd(.006, .031)) if i < 11 else (t, rnd(-.2, .2) * t, h)); d = o.modifiers.new('b', 'BOOLEAN'); d.operation = 'DIFFERENCE'; d.object = c; d.solver = 'EXACT'
    b2 = o.modifiers.new('bv', 'BEVEL'); b2.width = .0008; b2.segments = 2; shot('queso', 28)


@foto
def carne():
    me = ball(.055, 1.45, .95, .20, .10, 22, 6, 3); m = mat('c', (150, 24, 26), .28, .3, coat=.35, bump=.0006, bscale=60); t = m.node_tree; N = t.nodes; L_ = t.links; b = next(n for n in N if n.type == 'BSDF_PRINCIPLED'); tc = N.new('ShaderNodeTexCoord'); w = N.new('ShaderNodeTexWave'); w.inputs['Scale'].default_value = 11; w.inputs['Distortion'].default_value = 11; w.inputs['Detail'].default_value = 4; w.inputs['Detail Scale'].default_value = 1.6; L_.new(tc.outputs['Object'], w.inputs['Vector']); r = N.new('ShaderNodeValToRGB'); e = r.color_ramp.elements; e[0].position = 0; e[0].color = (.30, .012, .016, 1); e[1].position = .93; e[1].color = (.86, .60, .50, 1); x = e.new(.76); x.color = (.42, .03, .03, 1); L_.new(w.outputs[0], r.inputs[0]); L_.new(r.outputs[0], b.inputs['Base Color'])
    obj(me, m, (0, 0, .012), (0, 0, .2)); f = ball(.056, 1.45, .97, .19, .10, 22, 5, 3); o = obj(f, mat('gr', (240, 220, 200), .4, .5), (0, .0045, .0115), (0, 0, .2))
    for i in range(3): obj(tube([(-.03 + i * .02, -.03, .022), (-.02 + i * .02, -.01, .026), (-.02 + i * .021, .012, .025)], .0011), mat('v', (60, 120, 40), .5))
    shot('carne', 48)


@foto
def salmon():
    m = mat('s', (246, 120, 66), .25, .45, coat=.35); t = m.node_tree; N = t.nodes; L_ = t.links; b = next(n for n in N if n.type == 'BSDF_PRINCIPLED'); tc = N.new('ShaderNodeTexCoord'); w = N.new('ShaderNodeTexWave'); w.inputs['Scale'].default_value = 26; w.inputs['Distortion'].default_value = 1.6; w.inputs['Detail Scale'].default_value = .6; L_.new(tc.outputs['Object'], w.inputs['Vector']); r = N.new('ShaderNodeValToRGB'); e = r.color_ramp.elements; e[0].position = 0; e[0].color = (.90, .16, .05, 1); e[1].position = .97; e[1].color = (.98, .66, .46, 1); x = e.new(.80); x.color = (.92, .22, .08, 1); L_.new(w.outputs[0], r.inputs[0]); L_.new(r.outputs[0], b.inputs['Base Color'])
    for i in range(6): o = obj(slab(.030, .062, .009, .003, 4, amp=.0012, f=60, cuts=6), m, (-.055 + i * .021, 0, .012), (0, -.55, rnd(-.04, .04)))
    for x, y in ((.075, -.02), (.082, .0), (.075, .02)): obj(lathe([(0, 0), (.011, 0), (.0118, .0015), (.0118, .003), (0, .003)], 30), mat('l', (238, 214, 74), .3, .4), (x, y, .004), (.5, .2, 0))
    shot('salmon', 40)


@foto
def onigiri():
    ar = mat('a', (248, 246, 190), .45, .5); no = mat('n', (18, 30, 20), .42, bump=.0004, bscale=300); g = ball(.0017, 1, 1, 2.2, 0, 1, 2); g.materials.append(ar); random.seed(4)
    for x, y, rz in ((-.028, 0, .2), (.040, .035, -.35)):
        me = bpy.data.meshes.new('o'); b = bmesh.new(); bmesh.ops.create_circle(b, cap_ends=True, segments=3, radius=.043); e = bmesh.ops.extrude_face_region(b, geom=b.faces[:]); [setattr(v, 'co', v.co + Vector((0, 0, .028))) for v in e['geom'] if isinstance(v, bmesh.types.BMVert)]; bmesh.ops.recalc_face_normals(b, faces=b.faces); bmesh.ops.bevel(b, geom=b.edges[:], offset=.012, segments=6, affect='EDGES', profile=.5); b.to_mesh(me); b.free(); me.polygons.foreach_set('use_smooth', [True] * len(me.polygons)); me.transform(Matrix.Rotation(math.pi / 2, 4, 'X') @ Matrix.Rotation(math.pi / 2, 4, 'Z') @ Matrix.Translation((0, 0, -.014)))
        o = obj(me, ar, (x, y, .0215), (0, 0, rz)); bpy.context.view_layer.update(); me.calc_loop_triangles(); T = [t for t in me.loop_triangles]; W = [t.area for t in T]
        for t in random.choices(T, W, k=900): u, v = sorted((random.random(), random.random())); P = [me.vertices[i].co for i in t.vertices]; p = P[0] * u + P[1] * (v - u) + P[2] * (1 - v); s = obj(g); s.matrix_world = o.matrix_world @ Matrix.Translation(p) @ Matrix.Rotation(rnd(0, 6.28), 4, 'Y') @ Matrix.Rotation(1.57 + rnd(-.3, .3), 4, 'X')
        w = obj(slab(.031, .0325, .040, .0015), no); w.matrix_world = o.matrix_world @ Matrix.Translation((0, 0, -.0045))
    shot('onigiri', 20)


@foto
def huevos():
    for i, (x, y, rz) in enumerate(((0, 0, .3), (.05, .02, 1.6), (-.03, .046, 2.6))):
        me = ball(.0225, 1, 1, 1.28, 0, 1, 5)
        for v in me.vertices: k = 1 - v.co.z * 4.2; v.co.x *= k; v.co.y *= k
        o = obj(me, mat('h%d' % i, (226, 178, 138) if i != 1 else (244, 236, 224), .45, .3, bump=.00008, bscale=700), (x, y, 0), (1.45, 0, rz)); rest(o)
    shot('huevos', 26)


def glass(h=.11, r=.033, liquid=(250, 248, 242), fill=.8, sss=.5, trans=0., ice=False, foam=False):
    g = mat('v', (255, 255, 255), .0, trans=1., ior=1.46); obj(lathe([(0, 0), (r * .86, 0), (r * .88, .002), (r, h), (r - .0016, h), (r * .88 - .0016, .006), (0, .006)], 64), g); z = h * fill
    obj(lathe([(0, .0063), (r * .88 - .0019, .0063), (r * .88 + (r * .12) * fill - .0019, z), (0, z)], 64), mat('l', liquid, .05, sss, trans=trans, ior=1.34)); random.seed(2)
    if ice: [obj(slab(.019, .019, .019, .003, 3), mat('i%d' % i, (250, 252, 255), .05, trans=.95, ior=1.31), (rnd(-.011, .011), rnd(-.011, .011), z - .004 - i * .012), (rnd(0, 1), rnd(0, 1), rnd(0, 3))) for i in range(3)]
    if foam: obj(lathe([(0, z - .001), (r * .97 - .002, z - .001), (r * .985 - .002, z + .020), (r * .8, z + .026), (0, z + .027)], 64), mat('e', (252, 248, 236), .8, .4, bump=.0008, bscale=300))
@foto
def leche(): glass(); shot('leche', 16)
@foto
def cola(): glass(liquid=(70, 26, 12), sss=0, trans=.75, ice=True, fill=.84); shot('cola', 16)
@foto
def jugo(): glass(liquid=(252, 150, 20), sss=.6); obj(lathe([(0, 0), (.030, 0), (.031, .003), (.030, .006), (0, .006)], 48), mat('n', (250, 160, 40), .3, .4), (.028, -.012, .108), (1.35, .3, .6)); shot('jugo', 16)
@foto
def cerveza(): glass(h=.13, r=.036, liquid=(236, 156, 30), sss=0, trans=.85, fill=.78, foam=True); shot('cerveza', 14)
@foto
def te_verde(): glass(h=.095, r=.034, liquid=(150, 178, 60), sss=.1, trans=.7, ice=True, fill=.82); shot('te_verde', 16)


@foto
def matcha():
    obj(lathe([(0, 0), (.022, 0), (.024, .004), (.050, .022), (.056, .050), (.054, .051), (.047, .024), (.022, .008), (0, .007)], 64), mat('b', (54, 48, 44), .35, coat=.5, bump=.0004, bscale=90, mix=(96, 70, 50), mscale=18)); obj(lathe([(0, .0385), (.049, .0385), (.0515, .0385)], 64), mat('m', (122, 158, 52), .55, .3, bump=.0006, bscale=260, mix=(156, 188, 84), mscale=60)); beads(ball(.0008, 1, 1, 1, 0, 1, 1), mat('p', (110, 152, 40), .9), 1500, .018, .010); 
    for o in bpy.context.scene.objects:
        if o.data and o.data.name.startswith('b.') and len(o.data.vertices) < 20: o.location.x += .078; o.location.y -= .03
    shot('matcha', 34)


@foto
def ramen():
    obj(lathe([(0, 0), (.040, 0), (.042, .006), (.075, .030), (.100, .074), (.0975, .075), (.072, .034), (.04, .012), (0, .011)], 96), mat('b', (170, 22, 20), .18, coat=.7)); obj(lathe([(0, .056), (.0885, .056)], 64), mat('c', (188, 104, 38), .08, .2, coat=.6, mix=(160, 78, 24), mscale=30)); n = mat('n', (246, 212, 128), .3, .4, coat=.3); random.seed(6)
    for i in range(120): a = rnd(0, 6.28); r = rnd(.0, .055); x, y = r * math.cos(a), r * math.sin(a); t = rnd(-.5, .5); d = .034; obj(tube([(x - d * math.cos(t), y - d * math.sin(t), .054), (x - d * .3 * math.cos(t), y - d * .3 * math.sin(t) + .004, .0625 + rnd(0, .004)), (x + d * .3 * math.cos(t), y + d * .3 * math.sin(t) - .004, .0625 + rnd(0, .004)), (x + d * math.cos(t), y + d * math.sin(t), .054)], .00145), n)
    for i in range(3): obj(ball(.026, 1.15, .82, .20, .10, 40, 5, i), mat('ch%d' % i, (196, 120, 82), .4, .3, coat=.3, mix=(240, 208, 180), mscale=34), (-.045 + i * .016, .036 - i * .012, .069 + i * .003), (.25, .1, .5 + i * .2))
    for x, y in ((.034, .034), (.050, .008)): obj(ball(.020, 1.18, 1, .55, 0, 1, 5), mat('hu', (250, 246, 238), .3, .4), (x, y, .066)); obj(ball(.0115, 1, 1, .5, 0, 1, 4), mat('ye', (246, 146, 20), .12, .4, coat=.6), (x, y, .0725))
    obj(slab(.046, .0008, .052, 0), mat('nori', (18, 34, 24), .45, bump=.0005, bscale=260), (-.012, .076, .078), (-.18, 0, .12)); obj(slab(.042, .0008, .048, 0), mat('nori2', (18, 34, 24), .45, bump=.0005, bscale=260), (.022, .078, .076), (-.22, .05, -.15)); g = mat('ci', (110, 176, 56), .4, .3); gi = lathe([(.0022, 0), (.0032, 0), (.0032, .003), (.0022, .003), (.0022, 0)], 14); gi.materials.append(g)
    for i in range(60): a = rnd(0, 6.28); r = .021 * math.sqrt(random.random()); obj(gi, None, (.004 + r * math.cos(a), -.032 + r * math.sin(a), .068 + rnd(0, .004)), (rnd(-.6, .6), rnd(-.6, .6), 0))
    na = lathe([(0, 0), (.0135, 0), (.0135, .0035), (0, .0035)], 40); [setattr(v, 'co', v.co * (1 + .10 * math.cos(9 * math.atan2(v.co.y, v.co.x)))) for v in na.vertices]; obj(na, mat('na', (252, 248, 248), .4, .5), (.050, -.026, .068), (.2, .1, 0)); obj(tube([(.0 + .0075 * k / 26 * math.cos(k * .42), .0075 * k / 26 * math.sin(k * .42), 0) for k in range(4, 27)], .0009), mat('ro', (236, 90, 130), .4), (.050, -.026, .0722), (.2, .1, 0)); shot('ramen', 42)


@foto
def hamburguesa():
    q = ph('hamburger_buns'); o = q[0]; z = np.array([v.co.z for v in o.data.vertices]); bpy.context.view_layer.update(); print('  panes', o.dimensions[:]); bun = mat('p', (206, 132, 60), .42, .2, coat=.25, mix=(182, 104, 40), mscale=24, bump=.0003, bscale=90); bpy.data.objects.remove(o)
    obj(lathe([(0, 0), (.046, 0), (.050, .004), (.050, .012), (.046, .016), (0, .016)], 64), bun); obj(ball(.047, 1.03, 1.03, .24, .10, 60, 5, 2), mat('ca', (84, 44, 24), .55, coat=.25, bump=.0018, bscale=110, mix=(58, 28, 14), mscale=40), (0, 0, .025)); ch = slab(.088, .088, .0022, .0006, 2, cuts=12)
    for v in ch.vertices: r = max(abs(v.co.x), abs(v.co.y)); v.co.z -= max(0, r - .034) ** 1.2 * 3.2
    obj(ch, mat('qu', (250, 176, 40), .3, .5, coat=.2), (0, 0, .0375), (0, 0, .5)); le = lathe([(.0 + .0545 * i / 14, 0) for i in range(15)], 120)
    for v in le.vertices: r = math.hypot(v.co.x, v.co.y); a = math.atan2(v.co.y, v.co.x); v.co.z += (max(0, r - .03) * 5) ** 2 * .30 * math.sin(a * 13 + 2 * math.sin(a * 3)); v.co.z -= max(0, r - .046) * .5
    obj(le, mat('le', (120, 178, 50), .4, .4, mix=(160, 206, 90), mscale=40), (0, 0, .043)); [obj(lathe([(0, 0), (.022, 0), (.0235, .0025), (.022, .005), (0, .005)], 40), mat('to%d' % i, (210, 44, 28), .2, .4, coat=.4), (.024 * math.cos(i * 2.1 + .8), .024 * math.sin(i * 2.1 + .8), .0455)) for i in range(3)]
    obj(lathe([(0, .0), (.047, 0), (.0515, .005), (.0495, .018), (.040, .029), (.024, .0365), (0, .0385)], 72), bun, (0, 0, .051)); se = ball(.0016, 1, 1.5, .55, 0, 1, 2); se.materials.append(mat('se', (248, 230, 190), .5, .3)); random.seed(4)
    for i in range(110): a = rnd(0, 6.28); u = math.sqrt(random.random()) * .92; x = u * .047; h = np.interp(x, [0, .024, .040, .0495], [.0385, .0365, .029, .018]); n = Vector((math.cos(a) * (x / .047) ** 2, math.sin(a) * (x / .047) ** 2, 1 - .5 * u)).normalized(); obj(se, None, (x * math.cos(a), x * math.sin(a), .051 + h + .0002), (n.to_track_quat('Z', 'Y') @ Matrix.Rotation(rnd(0, 3), 3, 'Z').to_quaternion()).to_euler())
    shot('hamburguesa', 14)


@foto
def helado():
    for i, (x, y, z, c, c2) in enumerate(((-.028, 0, .026, (246, 190, 186), (236, 120, 150)), (.030, .004, .026, (250, 190, 214), (244, 228, 190)), (.0, .012, .062, (104, 62, 40), (74, 40, 24)))): obj(ball(.029, 1, 1, .95, .10, 60, 6, i), mat('h%d' % i, c, .55, .3, mix=c2, mscale=40, bump=.0016, bscale=150), (x, y, z))
    shot('helado', 20)
@foto
def pizza():
    random.seed(9); obj(lathe([(0, .008), (.105, .008), (.108, .016), (.118, .022), (.126, .016), (.126, .004), (.12, 0), (0, 0)], 96), mat('ma', (222, 164, 92), .65, .2, mix=(176, 104, 44), mscale=26, bump=.0014, bscale=60)); ds = ball(.108, 1, 1, .045, .4, 34, 6, 5); obj(ds, mat('qs', (252, 214, 120), .28, .4, coat=.35, mix=(222, 96, 34), mscale=22, bump=.0012, bscale=70), (0, 0, .0095))
    for i in range(15): a = i * 2.4; r = .094 * math.sqrt((i + .5) / 15); obj(lathe([(0, .003), (.013, .003), (.0145, .0042), (.0145, .001), (0, 0)], 36), mat('pe%d' % i, (178, 38, 24), .3, .2, coat=.4, mix=(206, 78, 50), mscale=120), (r * math.cos(a), r * math.sin(a), .0135), (rnd(-.1, .1), rnd(-.1, .1), 0))
    for i in range(9): a = rnd(0, 6.28); r = rnd(.02, .085); obj(ball(.012, 1.4, .8, .12, .2, 90, 4, i), mat('al%d' % i, (50, 104, 34), .4, .2), (r * math.cos(a), r * math.sin(a), .017), (rnd(-.4, .4), rnd(-.4, .4), a))
    shot('pizza', 46)
@foto
def sushi():
    ar = mat('a', (248, 246, 190), .45, .5); g = ball(.0016, 1, 1, 2.2, 0, 1, 2); g.materials.append(ar); random.seed(5); tops = [(246, 110, 56), (250, 210, 60), (206, 40, 44), (246, 150, 120)]
    for i in range(4):
        x = -.066 + i * .044; me = ball(.018, .82, 1.5, .8, .04, 40, 4, i); o = obj(me, ar, (x, 0, .0135)); me.calc_loop_triangles(); T = list(me.loop_triangles)
        for t in random.choices(T, [q.area for q in T], k=260): p = me.vertices[t.vertices[0]].co; obj(g, None, (x + p.x, p.y, .0135 + p.z), (rnd(0, 6), rnd(0, 6), 0))
        to = slab(.026, .060, .007, .0028, 4, cuts=8)
        for v in to.vertices: v.co.z -= (abs(v.co.y) / .03) ** 2 * .008
        obj(to, mat('t%d' % i, tops[i], .2, .45, coat=.4, mix=tuple(min(255, c + 40) for c in tops[i]), mscale=60), (x, 0, .0295))
    shot('sushi', 34, 28)


for _n, _m, _e, _a in (('f_consola', 'gaming_console', 24, 25), ('f_gamepad', 'gamepad', 48, 15), ('f_camara', 'Camera_01', 14, 25), ('f_laptop', 'classic_laptop', 22, 25), ('f_boombox', 'boombox', 12, 22), ('f_reloj', 'digital_wrist_watch', 34, 20), ('f_filmadora', 'vintage_video_camera', 16, 40), ('f_casetera', 'cassette_player', 40, 15), ('f_llave', 'adjustable_wrench', 60, 30)):
    F[_n] = lambda n=_n, m=_m, e=_e, a=_a: (group(m, [(0, 0, 0, 0, 0)]), shot(n, e, a))
names = ONLY or list(F)
for n in names:
    if not ONLY and os.path.exists(OUT + n + '.webp'): continue
    clean()
    import time; t0 = time.time()
    try: F[n]()
    except Exception as e: print('FALLO', n, repr(e)[:300]); continue
    print('ok', n, round(time.time() - t0), 's', flush=True)
