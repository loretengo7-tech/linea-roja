#!/usr/bin/env python3
"""Mascotas -> assets/pets/*.glb. Perros: Rocketbox (MIT). Gato, conejo, ave y pez: modelados aca.
Todos usan los mismos nombres de hueso, asi una sola animacion procedural sirve para cualquiera.   uso: build_pets.py <fuente_rocketbox>"""
import bpy, bmesh, sys, os, glob, math
import numpy as np
from mathutils import Vector, Matrix
from PIL import Image
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), 'models'))
SRC = sys.argv[1]
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../assets/pets/')


def save(name):
    bpy.ops.export_scene.gltf(filepath=OUT + name + '.glb', export_format='GLB', export_animations=False, export_yup=True, export_skins=True, export_vertex_color='ACTIVE', export_tangents=False)
    print('OK', name, [len(o.data.polygons) for o in bpy.data.objects if o.type == 'MESH'])


def dog(name, src, pre, tex):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=glob.glob(f'{SRC}/Animals__{src}__Export__*.fbx')[0], use_anim=False)
    arm = [o for o in bpy.data.objects if o.type == 'ARMATURE'][0]; ob = [o for o in bpy.data.objects if o.type == 'MESH'][0]
    for o in list(bpy.data.objects):
        if o.type == 'EMPTY': bpy.data.objects.remove(o)
    bpy.ops.object.select_all(action='SELECT'); bpy.context.view_layer.objects.active = arm
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    for b in arm.data.bones: b.name = b.name.replace(pre + ' ', '')
    arm.name = 'Skel'; ob.name = ob.data.name = 'Pet'
    for m in ob.data.materials: m.name = 'P_fur'; m.node_tree.nodes.clear(); m.use_nodes = False
    Image.open(glob.glob(f'{SRC}/Animals__{src}__Textures__*{tex}*color.tga')[0]).convert('RGB').resize((1024, 1024), Image.LANCZOS).save(OUT + name + '.jpg', quality=88)
    save(name)


def lin(h): return [((int(h[i:i + 2], 16) / 255 + .055) / 1.055) ** 2.4 for i in (0, 2, 4)]


def organic(name, balls, bones, voxel, tris, color, extra=None):
    """balls: (centro, radios, dir) elipsoides que se funden por remallado; bones: nombre, padre, cabeza, cola (x, y atras, z arriba)."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bm = bmesh.new()
    for c, r, *rot in balls:
        M_ = Matrix.Translation(c) @ (Matrix.Rotation(math.radians(rot[0]), 4, 'X') if rot else Matrix.Identity(4)) @ Matrix.Diagonal((*r, 1))
        bmesh.ops.create_icosphere(bm, subdivisions=3, radius=1, matrix=M_)
    me = bpy.data.meshes.new('Pet'); bm.to_mesh(me); bm.free()
    ob = bpy.data.objects.new('Pet', me); bpy.context.scene.collection.objects.link(ob); bpy.context.view_layer.objects.active = ob; ob.select_set(True)
    for t, kw in (('REMESH', dict(mode='VOXEL', voxel_size=voxel)), ('SMOOTH', dict(factor=.6, iterations=6))):
        md = ob.modifiers.new('m', t); [setattr(md, k, v) for k, v in kw.items()]; bpy.ops.object.modifier_apply(modifier='m')
    n = sum(len(p.vertices) - 2 for p in ob.data.polygons); md = ob.modifiers.new('m', 'DECIMATE'); md.ratio = min(1, tris / n); bpy.ops.object.modifier_apply(modifier='m')
    if extra:
        bm = bmesh.new(); bm.from_mesh(ob.data); extra(bm); bm.to_mesh(ob.data); bm.free()
    me = ob.data; me.polygons.foreach_set('use_smooth', [True] * len(me.polygons))
    col = me.color_attributes.new('Col', 'FLOAT_COLOR', 'POINT')
    for v in me.vertices: col.data[v.index].color = (*color(v.co, v.normal), 1)
    me.color_attributes.active_color = col
    me.materials.append(bpy.data.materials.new('P_fur'))
    arm = bpy.data.objects.new('Skel', bpy.data.armatures.new('Skel')); bpy.context.scene.collection.objects.link(arm); bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode='EDIT')
    for n_, p, h, t in bones:
        b = arm.data.edit_bones.new(n_); b.head = h; b.tail = t; b.roll = 0
        if p: b.parent = arm.data.edit_bones[p]
    bpy.ops.object.mode_set(mode='OBJECT')
    seg = [(n_, Vector(h), Vector(t)) for n_, p, h, t in bones]
    for n_, *_ in bones: ob.vertex_groups.new(name=n_)
    for v in me.vertices:
        ds = []
        for n_, a, b in seg:
            d = b - a; k = max(0, min(1, (v.co - a).dot(d) / d.length_squared)); q = a + d * k; dist = (v.co - q).length
            if n_[:2] in ('L ', 'R ') and (v.co.x > .004) != (n_[0] == 'L') and abs(v.co.x) > .004: dist += .2
            ds.append((dist, n_))
        ds.sort(); w = [(1 / (d + .004) ** 4, n_) for d, n_ in ds[:3]]; s = sum(a for a, _ in w)
        for a, n_ in w: ob.vertex_groups[n_].add([v.index], a / s, 'REPLACE')
    ob.parent = arm; md = ob.modifiers.new('Armature', 'ARMATURE'); md.object = arm
    save(name)


def quad_bones(L, h, sx, hd, tail, leg=1.0):
    """Esqueleto de cuadrupedo. L = largo del tronco, h = altura del lomo; frente = -Y."""
    f, b = -L / 2, L / 2
    B = [('Pelvis', None, (0, b, h), (0, b * .5, h)), ('Spine', 'Pelvis', (0, b * .5, h), (0, 0, h)), ('Spine1', 'Spine', (0, 0, h), (0, f * .5, h)), ('Spine2', 'Spine1', (0, f * .5, h), (0, f, h)),
         ('Neck', 'Spine2', (0, f, h), (0, (f + hd[1]) / 2, (h + hd[2]) / 2)), ('Head', 'Neck', (0, (f + hd[1]) / 2, (h + hd[2]) / 2), hd)]
    for s, sg in (('L', 1), ('R', -1)):
        x = sg * sx
        B += [(s + ' UpperArm', 'Spine2', (x, f * .85, h * .85), (x, f * .75, h * .5)), (s + ' Forearm', s + ' UpperArm', (x, f * .75, h * .5), (x, f * .85, h * .12)), (s + ' Hand', s + ' Forearm', (x, f * .85, h * .12), (x, f * 1.05, h * .02)),
              (s + ' Thigh', 'Pelvis', (x, b * .85, h * .85), (x, b * .7, h * .48)), (s + ' Calf', s + ' Thigh', (x, b * .7, h * .48), (x, b * 1.05, h * .2)), (s + ' Foot', s + ' Calf', (x, b * 1.05, h * .2), (x, b * .85, h * .02))]
    p = 'Pelvis'; pt = (0, b, h)
    for i, q in enumerate(tail): B.append(('Tail%s' % (i or ''), p, pt, q)); p, pt = 'Tail%s' % (i or ''), q
    return B


def limb(a, b, ra, rb, n=6):
    a, b = Vector(a), Vector(b); return [((a + (b - a) * i / (n - 1))[:], [ra + (rb - ra) * i / (n - 1)] * 3) for i in range(n)]


def cat():
    h, L = .235, .30; f, b = -.15, .15; hd = (0, -.255, .315)
    B = [((0, -.09, .215), (.055, .085, .068)), ((0, 0, .215), (.052, .10, .062)), ((0, .09, .215), (.056, .085, .066)), ((0, -.175, .265), (.036, .05, .042), 40), ((0, -.225, .305), (.050, .050, .045)), ((0, -.262, .292), (.026, .026, .020)), ((0, -.24, .325), (.038, .03, .026))]
    for s in (-1, 1):
        x = s * .038
        B += limb((x, -.12, .2), (x, -.115, .11), .03, .019) + limb((x, -.115, .11), (x, -.125, .02), .018, .014) + [((x, -.137, .013), (.018, .026, .013))]
        B += limb((x, .115, .2), (x, .095, .115), .042, .026) + limb((x, .095, .115), (x, .15, .06), .022, .014) + limb((x, .15, .06), (x, .135, .015), .014, .013, 4) + [((x, .122, .013), (.018, .028, .013))]
        B += [((s * .021, -.262, .284), (.014, .016, .012))]
    tail = [(0, .22, .255), (0, .285, .30), (0, .32, .365), (0, .325, .44)]
    pts = [(0, .15, .235)] + tail
    for i in range(4): B += limb(pts[i], pts[i + 1], .016 - .002 * i, .014 - .002 * i)

    def ears(bm):
        for s in (-1, 1):
            a, c, d = Vector((s * .012, -.222, .342)), Vector((s * .046, -.212, .325)), Vector((s * .038, -.222, .385)); k = Vector((s * .030, -.200, .335)); vs = [bm.verts.new(q) for q in (a, c, d, k)]
            for q in ((0, 1, 2), (1, 3, 2), (3, 0, 2)): bm.faces.new([vs[i] for i in (q if s < 0 else q[::-1])])
        for s in (-1, 1): bmesh.ops.create_uvsphere(bm, u_segments=10, v_segments=6, radius=.0098, matrix=Matrix.Translation((s * .0205, -.267, .313)))
        bmesh.ops.create_uvsphere(bm, u_segments=8, v_segments=5, radius=.0052, matrix=Matrix.Translation((0, -.2885, .297)))

    def color(p, n):
        for s in (-1, 1):
            d = (p - Vector((s * .0205, -.267, .313))).length
            if d < .0103: return (.004, .004, .004) if abs(p.x - s * .0215) < .003 and p.y < -.273 else (.30, .55, .06)
        if (p - Vector((0, -.2885, .297))).length < .0056: return (.45, .12, .10)
        w = 1.0 if (p.z < .16 and abs(p.x) < .03) or p.z < .03 or (p.y < -.255 and p.z < .298) else 0.0
        st = .5 + .5 * math.sin((p.y * 95 + abs(p.x) * 40) if p.y > -.2 else p.x * 260); st = 1 if st > .62 else 0
        return tuple(1.6 if w else (.55 if st and p.z > .1 else 1.0) for _ in range(3))
    organic('cat', B, quad_bones(L, h, .038, hd, tail), .006, 5200, color, ears)


def rabbit():
    h = .13; hd = (0, -.15, .20)
    B = [((0, .05, .105), (.065, .085, .075)), ((0, -.04, .10), (.05, .07, .058)), ((0, -.115, .165), (.036, .05, .038), 15), ((0, -.145, .155), (.022, .022, .02)), ((0, .135, .10), (.026, .024, .024))]
    for s in (-1, 1): B += limb((s * .03, -.07, .08), (s * .03, -.08, .015), .02, .013) + [((s * .045, .05, .06), (.03, .055, .042)), ((s * .045, .015, .013), (.017, .055, .013))] + limb((s * .016, -.10, .195), (s * .028, -.075, .29), .012, .013, 9)
    def eyes(bm): [bmesh.ops.create_uvsphere(bm, u_segments=8, v_segments=6, radius=.008, matrix=Matrix.Translation((s * .031, -.13, .175))) for s in (-1, 1)]
    def color(p, n): return (.004, .003, .003) if min((p - Vector((s * .031, -.13, .175))).length for s in (-1, 1)) < .0084 else ((1.6,) * 3 if p.z < .05 or p.y > .13 else (1,) * 3)
    organic('rabbit', B, quad_bones(.16, h, .03, hd, [(0, .11, .12)]), .006, 3000, color, eyes)


if len(sys.argv) < 3 or 'dog' in sys.argv[2:]:
    dog('dog_beagle', 'Dog_Beagle_01', 'beagle', 'beagle'); dog('dog_shepherd', 'Dog_GermanShepard_01', 'dog', '')
cat(); rabbit()
# Ave en jaula y pecera
from kit import *
reset()
m = M('bird'); m.sph(.035, 0, .0, 0, '#ffffff', 'tint', 14, (1, 1.25, 1.1)); m.sph(.024, 0, .05, .012, '#ffffff', 'tint', 12); m.lathe([(0, .012), (.008, 0)], '#e8a01f', 'gloss', 8) if 0 else m.add([(0, .055, .05), (.007, .05, .032), (-.007, .05, .032), (0, .042, .034)], [[0, 1, 2], [0, 3, 1], [0, 2, 3]], '#e8a01f', 'gloss'); [m.sph(.004, s * .017, .056, .028, '#050506', 'gloss', 6) for s in (-1, 1)]; m.box(.03, .008, .09, 0, -.03, -.06, '#ffffff', 'tint', .003, r=(25, 0, 0)); [m.sph(.02, s * .033, .0, -.01, '#c9d4dc', 'fabric', 8, (.35, 1.3, 1.5)) for s in (-1, 1)]; [m.tube([(s * .01, -.04, 0), (s * .01, -.062, .005)], .002, '#e8a01f', 'gloss', 4) for s in (-1, 1)]
m = M('cage'); m.cyl(.2, .04, 0, .7, 0, '#a08040', 'chrome', 24, b=.01); m.cyl(.02, .7, 0, 0, 0, '#1c1e23', 'metal', 8); m.cyl(.16, .02, 0, 0, 0, '#1c1e23', 'metal', 20); [m.tube([(.19 * math.cos(a), .74, .19 * math.sin(a)), (.19 * math.cos(a), 1.1, .19 * math.sin(a)), (.12 * math.cos(a), 1.22, .12 * math.sin(a)), (0, 1.27, 0)], .0022, '#c9a85a', 'chrome', 4) for a in [2 * math.pi * i / 22 for i in range(22)]]; m.tube([(-.18, .88, 0), (.18, .88, 0)], .005, '#8a6238', 'wood', 6)
m = M('bowl'); m.lathe([(0, 0), (.09, 0), (.16, .08), (.17, .15), (.12, .24), (.125, .245)], '#cfe6ea', 'glass', 24); m.lathe([(0, .19), (.155, .19)][::-1], '#3fa4c8', 'water', 24); m.lathe([(0, .02), (.1, .02)][::-1], '#d9c79a', 'matte', 18)
m = M('fish'); m.sph(.022, 0, 0, 0, '#ffffff', 'tint', 12, (.55, .9, 1.5)); m.add([(0, 0, -.028), (0, .022, -.058), (0, -.022, -.058)], [[0, 1, 2], [2, 1, 0]], '#ffffff', 'tint', False); m.add([(0, .016, .01), (0, .034, -.012), (0, .014, -.02)], [[0, 1, 2], [2, 1, 0]], '#ffffff', 'tint', False); [m.sph(.003, s * .011, .004, .021, '#050506', 'gloss', 6) for s in (-1, 1)]
export(OUT + 'small.glb')
