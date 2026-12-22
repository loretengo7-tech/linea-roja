#!/usr/bin/env python3
"""Genera arboles (con impostores para la distancia) y rocas. Uso: python3 tools/gen_props.py"""
import bpy, bmesh, math, os
import numpy as np
from mathutils import Matrix, Vector, noise as mn
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
T, O = R + '/assets/textures/', R + '/assets/models/'


def mat(name, tex, leaf):
    m = bpy.data.materials.get(name)
    if m:
        return m
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    bs = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED')
    t = nt.nodes.new('ShaderNodeTexImage')
    t.image = bpy.data.images.load(T + tex, check_existing=True)
    bs.inputs['Roughness'].default_value = 1
    bs.inputs['Specular IOR Level'].default_value = 0
    nt.links.new(t.outputs[0], bs.inputs['Base Color'])
    if leaf:
        nt.links.new(t.outputs[1], bs.inputs['Alpha'])
    return m


class Mesh:
    def __init__(s):
        s.v, s.n, s.uv, s.f, s.m, s.c = [], [], [], [], [], []

    def quad(s, p, uv, nrm, m, col):
        i = len(s.v)
        s.v += p; s.uv += uv; s.n += nrm; s.c += col
        s.f.append((i, i + 1, i + 2, i + 3)); s.m.append(m)

    def card(s, base, up, side, w, h, center, m, bend=0., ao=(.5, 1.), segs=1):
        """Tarjeta de hojas; las normales apuntan hacia afuera de la copa (luz suave)."""
        for k in range(segs):
            t0, t1 = k / segs, (k + 1) / segs
            pt = lambda t: base + up * h * t + Vector((0, 0, -bend * h * t * t))
            P = [pt(t0) - side * w / 2, pt(t0) + side * w / 2, pt(t1) + side * w / 2, pt(t1) - side * w / 2]
            N = [((q - center).normalized() + Vector((0, 0, .35))).normalized() for q in P]
            C = [ao[0] + (ao[1] - ao[0]) * t for t in (t0, t0, t1, t1)]
            s.quad(P, [(0, t0), (1, t0), (1, t1), (0, t1)], N, m, C)

    def tube(s, pts, rad, m, sides=6):
        for k in range(len(pts) - 1):
            for j in range(sides):
                q = []
                for (kk, jj) in ((k, j), (k, j + 1), (k + 1, j + 1), (k + 1, j)):
                    a = 2 * math.pi * jj / sides
                    q.append((pts[kk], Vector((math.cos(a), math.sin(a), 0)), rad[kk], jj / sides, kk))
                s.quad([p + d * r for p, d, r, _, _ in q], [(u * 2, kk * 1.2) for *_, u, kk in q], [d for _, d, *_ in q], m, [.45 + .3 * k / len(pts)] * 4)

    def obj(s, name, mats):
        me = bpy.data.meshes.new(name)
        me.from_pydata([tuple(v) for v in s.v], [], s.f)
        uv = me.uv_layers.new(name='UVMap')
        uv.data.foreach_set('uv', np.array(s.uv, np.float32).ravel())
        ca = me.color_attributes.new('Color', 'FLOAT_COLOR', 'CORNER')
        c = np.ones((len(s.c), 4), np.float32); c[:, :3] = np.array(s.c)[:, None]
        ca.data.foreach_set('color', c.ravel())
        for m in mats:
            me.materials.append(m)
        me.polygons.foreach_set('material_index', s.m)
        me.polygons.foreach_set('use_smooth', [True] * len(s.f))
        me.normals_split_custom_set([tuple(n) for n in s.n])
        o = bpy.data.objects.new(name, me)
        bpy.context.scene.collection.objects.link(o)
        return o


def rv(r, z=0):
    a = r.uniform(0, 2 * math.pi)
    return Vector((math.cos(a), math.sin(a), z))


def pine(name, seed, H, lv, W):
    r, m = np.random.default_rng(seed), Mesh()
    m.tube([Vector((0, 0, z * H)) for z in (0, .3, .65, 1)], [H * .017, H * .013, H * .008, .01], 0, 7)
    for i in range(lv):
        t = i / (lv - 1)
        z = H * (.13 + .84 * t)
        L = W * (1 - t) ** .8 * r.uniform(.82, 1.08) + .35
        n = 7 if t < .5 else 5
        a0 = r.uniform(0, 6.28)
        for k in range(n):
            a = a0 + 6.283 * k / n + r.normal() * .15
            d = Vector((math.cos(a), math.sin(a), r.uniform(-.18, .12) + .5 * t)).normalized()
            s = d.cross(Vector((0, 0, 1))).normalized()
            s = (Matrix.Rotation(r.normal() * .35, 3, d) @ s)
            m.card(Vector((0, 0, z)), d, s, L * .85, L, Vector((0, 0, z - H * .12)), 1, bend=.22, ao=(.38, 1.), segs=2)
    m.card(Vector((0, 0, H * .9)), Vector((0, 0, 1)), Vector((1, 0, 0)), H * .09, H * .13, Vector((0, 0, H * .8)), 1)
    m.card(Vector((0, 0, H * .9)), Vector((0, 0, 1)), Vector((0, 1, 0)), H * .09, H * .13, Vector((0, 0, H * .8)), 1)
    return m.obj(name, [mat('LR_bark', 'bark_albedo.png', 0), mat('LR_leaf_pine', 'leaf_pine.png', 1)])


def broad(name, seed, H, W, blobs, trunk=True, mt=('LR_leaf_broad', 'leaf_broad.png'), card=.42):
    r, m = np.random.default_rng(seed), Mesh()
    C = Vector((0, 0, H * .62))
    if trunk:
        m.tube([Vector((0, 0, 0)), Vector((.1, .05, H * .25)), Vector((.0, .1, H * .5))], [H * .03, H * .021, H * .012], 0, 7)
        for k in range(6):
            d = rv(r, r.uniform(.5, 1.1)).normalized()
            b = Vector((.05, .05, H * r.uniform(.24, .42)))
            m.tube([b, b + d * H * .17, b + d * H * .34 + Vector((0, 0, .3))], [H * .011, H * .007, .02], 0, 4)
    for i in range(blobs):
        d = Vector(r.normal(size=3)).normalized()
        if d.z < -.45:
            d.z *= -.6
        rad = r.uniform(.45, 1.) ** .6
        p = C + Vector((d.x * W * .5 * rad, d.y * W * .5 * rad, d.z * H * .36 * rad))
        sz = W * card * r.uniform(.75, 1.15)
        u = Vector(r.normal(size=3)).normalized()
        s = u.cross(Vector(r.normal(size=3))).normalized()
        m.card(p - u * sz / 2, u, s, sz, sz, C - Vector((0, 0, H * .15)), 1, ao=(.45 + .5 * rad * max(.3, .5 + .5 * d.z),) * 2)
    return m.obj(name, [mat('LR_bark', 'bark_albedo.png', 0), mat(*mt, 1)])


def palm(name, seed, H):
    r, m = np.random.default_rng(seed), Mesh()
    P = [Vector((.9 * (t ** 2), .25 * t, H * t)) for t in np.linspace(0, 1, 7)]
    m.tube(P, [.24, .19, .165, .15, .14, .135, .15], 0, 8)
    top = P[-1]
    for i in range(30):
        el = 1.25 - 1.9 * (i / 30) ** .9
        a = i * 2.39996 + r.normal() * .1
        d = Vector((math.cos(a) * math.cos(el), math.sin(a) * math.cos(el), math.sin(el)))
        s = d.cross(Vector((0, 0, 1))).normalized()
        L = r.uniform(2.6, 3.3)
        m.card(top, d, s, 1.05, L, top - Vector((0, 0, 1.2)), 1, bend=.5, ao=(.5, 1.), segs=4)
    return m.obj(name, [mat('LR_bark', 'bark_albedo.png', 0), mat('LR_leaf_palm', 'leaf_palm.png', 1)])


def tuft(name, tex, mn_):
    m = Mesh()
    for k in range(3):
        a = k * math.pi / 3
        s = Vector((math.cos(a), math.sin(a), 0))
        m.card(Vector((0, 0, -.03)), Vector((0, 0, 1)), s, 1., .62, Vector((0, 0, -3)), 0, ao=(.45, 1.1))
    return m.obj(name, [mat(mn_, tex, 1)])


def rock(name, seed, sub=3, squash=.7):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1)
    off = Vector((seed * 7.3, seed * 1.7, 0))
    for v in bm.verts:
        p = v.co.copy()
        q = p * 1.1 + off
        # Facetas tipo roca: valores celulares + ruido fractal
        k = 1 + .34 * mn.noise(q) + .16 * mn.noise(q * 2.7) - .3 * mn.voronoi(q * 1.3)[0][0] + .05 * mn.noise(q * 7)
        v.co = Vector((p.x * k, p.y * k * .85, p.z * k * squash))
    me = bpy.data.meshes.new(name)
    for f in bm.faces:
        f.smooth = True
    for e in bm.edges:
        e.smooth = e.calc_face_angle(0) < .55
    bm.to_mesh(me)
    m = bpy.data.materials.get('LR_rock') or bpy.data.materials.new('LR_rock')
    me.materials.append(m)
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    return o


def impostor(o, name):
    """Render ortografico con luz plana: textura para el LOD lejano (dos planos cruzados)."""
    S = bpy.context.scene
    for q in S.objects:
        q.hide_render = q.type == 'MESH' and q != o
    v = np.array([x.co for x in o.data.vertices])
    w, h = max(np.ptp(v[:, 0]), np.ptp(v[:, 1])) * 1.04, v[:, 2].max() * 1.02
    cam = S.camera
    cam.data.type = 'ORTHO'
    cam.data.ortho_scale = max(w, h)
    cam.location = (0, -60, h / 2); cam.rotation_euler = (math.pi / 2, 0, 0)
    k = 512 / max(w, h)
    S.render.resolution_x, S.render.resolution_y = int(round(w * k / 4) * 4), int(round(h * k / 4) * 4)
    S.render.filepath = T + f'imp_{name}.png'
    bpy.ops.render.render(write_still=True)
    from PIL import Image
    from scipy import ndimage as ndi
    a = np.asarray(Image.open(S.render.filepath).convert('RGBA'), np.float32) / 255
    _, idx = ndi.distance_transform_edt(a[..., 3] < .7, return_indices=True)
    a = a.copy(); a[..., :3] = a[..., :3][idx[0], idx[1]]
    Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8), 'RGBA').resize((256, 512) if h > w * 1.3 else (512, 512)).save(S.render.filepath)
    return dict(w=round(float(w), 2), h=round(float(h), 2))


bpy.ops.wm.read_factory_settings(use_empty=True)
S = bpy.context.scene
S.render.engine = 'CYCLES'; S.cycles.samples = 24; S.render.film_transparent = True; S.cycles.transparent_max_bounces = 40; S.cycles.max_bounces = 3
S.view_settings.view_transform = 'Standard'
w = bpy.data.worlds.new('w'); S.world = w; w.use_nodes = True
next(n for n in w.node_tree.nodes if n.type == 'BACKGROUND').inputs[0].default_value = (1, 1, 1, 1)
S.camera = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); S.collection.objects.link(S.camera)
trees = [pine('pine_a', 1, 15, 17, 3.6), pine('pine_b', 2, 20, 20, 3.9), broad('broad_a', 3, 10, 8, 95), broad('broad_b', 4, 7.5, 7, 75), palm('palm_a', 5, 8.5), broad('bush_a', 6, 2.0, 2.6, 30, False, card=.55)]
import json
info = {o.name: impostor(o, o.name) for o in trees}
json.dump(info, open(O + 'trees.json', 'w'), indent=1)
bpy.data.objects.remove(S.camera)
tuft('grass_a', 'leaf_grass.png', 'LR_leaf_grass'); tuft('dry_a', 'leaf_dry.png', 'LR_leaf_dry')
for i in range(3):
    rock(f'rock_{"abc"[i]}', i + 1, 3, [.7, .95, .55][i])
for m in bpy.data.materials:   # Las texturas se asignan en el juego: el GLB solo lleva geometria
    for n in list(m.node_tree.nodes) if m.node_tree else []:
        if n.type == 'TEX_IMAGE':
            m.node_tree.nodes.remove(n)
bpy.ops.export_scene.gltf(filepath=O + 'props.glb', export_format='GLB', export_vertex_color='ACTIVE', export_animations=False)
print({o.name: len(o.data.polygons) for o in bpy.data.objects}, info)
