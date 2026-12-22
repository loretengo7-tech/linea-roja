#!/usr/bin/env python3
"""Convierte avatares Rocketbox (MIT) en piezas intercambiables: cabeza, cuerpo y pelo con LOD, mascaras de recoloreado y esqueleto reducido.

    python3 tools/build_people.py <carpeta_fuente> <salida> Male_Adult_01 [...]
"""
import bpy, sys, os, re, glob
import numpy as np
from PIL import Image, ImageFilter

SRC, OUT = sys.argv[1:3]
FACE = re.compile(r'(Eye|Jaw|Lip|Tongue|Mouth|Masseter|Caninus|Cheek|brow|Nose|lip)')


def target_bone(n):
    """Huesos que no se animan: su peso pasa al padre util."""
    s = n.replace('Bip01 ', '')
    if FACE.search(s):
        return 'Bip01 Head'
    m = re.match(r'(.*Finger\d)2$', n)
    return m.group(1) + '1' if m else n


def raster(uv, tri, data, size):
    """Interpola atributos de vertice en el espacio UV."""
    out = np.zeros((size, size, data.shape[1]), np.float32)
    hit = np.zeros((size, size), bool)
    for t in tri:
        p = uv[t] * [size, size]
        p[:, 1] = size - p[:, 1]
        x0, y0 = np.floor(p.min(0)).astype(int) - 1
        x1, y1 = np.ceil(p.max(0)).astype(int) + 1
        x0, y0 = max(x0, 0), max(y0, 0)
        x1, y1 = min(x1, size - 1), min(y1, size - 1)
        if x1 < x0 or y1 < y0:
            continue
        gx, gy = np.meshgrid(np.arange(x0, x1 + 1) + .5, np.arange(y0, y1 + 1) + .5)
        a, b, c = p
        d = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
        if abs(d) < 1e-9:
            continue
        w0 = ((b[1] - c[1]) * (gx - c[0]) + (c[0] - b[0]) * (gy - c[1])) / d
        w1 = ((c[1] - a[1]) * (gx - c[0]) + (a[0] - c[0]) * (gy - c[1])) / d
        w2 = 1 - w0 - w1
        k = (w0 > -.02) & (w1 > -.02) & (w2 > -.02)
        v = w0[..., None] * data[t[0]] + w1[..., None] * data[t[1]] + w2[..., None] * data[t[2]]
        out[y0:y1 + 1, x0:x1 + 1][k] = v[k]
        hit[y0:y1 + 1, x0:x1 + 1] |= k
    return out, hit


def tex(name, kind, size, mode='RGB'):
    f = glob.glob(f'{SRC}/*__{name}__Textures__*_{kind}.tga')
    return Image.open(f[0]).convert(mode).resize((size, size), Image.LANCZOS) if f else None


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def lab(rgb):
    c = np.where(rgb > .04045, ((rgb + .055) / 1.055) ** 2.4, rgb / 12.92)
    m = np.array([[.4124, .3576, .1805], [.2126, .7152, .0722], [.0193, .1192, .9505]])
    x = c @ m.T / [.9505, 1, 1.089]
    f = np.where(x > .008856, np.cbrt(x), 7.787 * x + 16 / 116)
    return np.stack([116 * f[..., 1] - 16, 500 * (f[..., 0] - f[..., 1]), 200 * (f[..., 1] - f[..., 2])], -1)


def attrs(o, mi):
    """uv, triangulos y (posicion, pesos por zona) de un material."""
    me = o.data
    me.calc_loop_triangles()
    uvl = me.uv_layers.active.data
    names = [g.name for g in o.vertex_groups]
    zones = np.zeros((len(me.vertices), 8), np.float32)   # pos3, mano, pierna, pie, ojo, cabeza
    for v in me.vertices:
        zones[v.index, :3] = o.matrix_world @ v.co
        for g in v.groups:
            n = names[g.group]
            if 'Hand' in n or 'Finger' in n: zones[v.index, 3] += g.weight
            if 'Thigh' in n or 'Calf' in n: zones[v.index, 4] += g.weight
            if 'Foot' in n or 'Toe' in n: zones[v.index, 5] += g.weight
            if n in ('Bip01 REye', 'Bip01 LEye'): zones[v.index, 6] += g.weight
            if n in ('Bip01 Head', 'Bip01 Neck'): zones[v.index, 7] += g.weight
    uv, data, tri = [], [], []
    for t in me.loop_triangles:
        if t.material_index != mi:
            continue
        b = len(uv)
        for l in t.loops:
            uv.append(uvl[l].uv[:])
            data.append(zones[me.loops[l].vertex_index])
        tri.append((b, b + 1, b + 2))
    return np.array(uv, np.float32) % 1.0000001, np.array(tri), np.array(data, np.float32), zones


def one(name):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=glob.glob(f'{SRC}/*__{name}__Export__{name}.fbx')[0], use_anim=False)
    arm = [o for o in bpy.context.scene.objects if o.type == 'ARMATURE'][0]
    ob = [o for o in bpy.context.scene.objects if o.type == 'MESH'][0]
    for o in list(bpy.context.scene.objects):
        if o.type == 'EMPTY':
            bpy.data.objects.remove(o)
    bpy.ops.object.select_all(action='SELECT')
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    mats = [m.name for m in ob.data.materials]
    ih, ib = [i for i, m in enumerate(mats) if 'head' in m][0], [i for i, m in enumerate(mats) if 'body' in m][0]
    io = [i for i, m in enumerate(mats) if 'opacity' in m]
    # --- mascaras
    S = 512
    hc, bc = tex(name, 'head_color', 1024), tex(name, 'body_color', 1024)
    uv, tri, data, zones = attrs(ob, ih)
    P, hit = raster(uv, tri, data, S)
    eyes = zones[zones[:, 6] > .6][:, :3]
    ez, ey = eyes[:, 2].mean(), eyes[:, 1].min()
    ex = np.abs(eyes[:, 0]).mean()
    top = zones[zones[:, 7] > .9][:, 2].max()
    rgb = np.asarray(hc.resize((S, S), Image.LANCZOS), np.float32) / 255
    L = lab(rgb)
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    cheek = hit & (np.abs(z - (ez - .045)) < .02) & (np.abs(np.abs(x) - .04) < .015) & (y < ey + .045)
    ref = np.median(L[cheek], 0)
    dist = np.sqrt(((L - ref) * [.55, 1.3, 1.1]) ** 2 @ np.ones(3))
    skin = 1 - smooth(13, 26, dist)
    face = smooth(ey + .10, ey + .055, y)            # hacia la cara
    scalp = np.clip(smooth(ez + .045, ez + .075, z) + smooth(ey + .075, ey + .105, y) * smooth(ez - .09, ez - .05, z), 0, 1)
    brow = smooth(.010, .016, z - ez) * smooth(.045, .034, z - ez) * smooth(.072, .058, np.abs(x)) * face * smooth(9, 22, ref[0] - L[..., 0])
    hair = np.clip(scalp * (1 - skin) + brow, 0, 1)
    eye = P[..., 6] > .5
    skin = np.where(eye, 0, np.clip(skin + (1 - hair) * .9 * (~eye), 0, 1)) * (1 - hair)
    lips = smooth(6, 12, L[..., 1] - ref[1]) * smooth(.03, .02, np.abs(x)) * smooth(ez - .045, ez - .06, z)
    ax = np.abs(x)
    line = np.where(ax < .026, ez - .049, np.interp(ax, [.026, .034, .05, .07], [-.062, -.074, -.062, -.03]) + ez)
    jaw = smooth(line + .002, line - .011, z) * smooth(ez - .150, ez - .112, z) * smooth(ey + .098, ey + .075, y)
    side = smooth(ey + .098, ey + .085, y) * smooth(ey + .055, ey + .07, y) * smooth(ez + .02, ez - .02, z) * smooth(ez - .17, ez - .13, z)
    beard = np.clip(jaw + side * .8, 0, 1) * (1 - lips) * (~eye)
    # iris: anillo oscuro/saturado delante del globo
    iris = np.zeros((S, S), np.float32)
    for sx in (-1, 1):
        g = eyes[np.sign(eyes[:, 0]) == sx]
        c = np.array([g[:, 0].mean(), g[:, 2].mean()])
        r = np.hypot(x - c[0], z - c[1])
        iris += eye * (np.sign(x) == sx) * smooth(.0066, .0056, r) * smooth(.0018, .0026, r)
    mask = np.stack([skin, hair, beard, np.clip(iris, 0, 1)], -1) * hit[..., None]
    mi = Image.fromarray((np.clip(mask, 0, 1) * 255).astype(np.uint8), 'RGBA').filter(ImageFilter.GaussianBlur(.8))
    mi.save(f'{OUT}/{name}_head_m.png')
    # cuerpo
    uv, tri, data, zb = attrs(ob, ib)
    Q, hb = raster(uv, tri, data, S)
    rgb = np.asarray(bc.resize((S, S), Image.LANCZOS), np.float32) / 255
    B = lab(rgb)
    hand = Q[..., 3] > .75
    hr = ref
    if hand.sum() > 50 and np.linalg.norm((np.median(B[hand], 0) - ref)[1:]) < 22:
        hr = np.median(B[hand], 0)
    d = np.sqrt(((B - hr) * [.42, 1.5, 1.2]) ** 2 @ np.ones(3))
    sk = 1 - smooth(9, 17, d)
    sk = np.asarray(Image.fromarray((sk * 255).astype(np.uint8)).filter(ImageFilter.MedianFilter(7)), np.float32) / 255
    glove = np.linalg.norm((np.median(B[hand], 0) - ref)[1:]) > 22 if hand.sum() > 50 else False
    if not glove:
        sk = np.maximum(sk, smooth(.6, .85, Q[..., 3]))
    foot = smooth(.35, .6, Q[..., 5])
    z2 = Q[..., 2]
    leg = smooth(.4, .6, Q[..., 4]) * (1 - foot)
    core = hb & (np.abs(Q[..., 0]) < .24) & (sk < .3) & (Q[..., 3] < .2)
    tz, bz = core & (z2 > 1.12) & (z2 < 1.35), core & (z2 > .5) & (z2 < .75)
    if tz.sum() > 50 and bz.sum() > 50:      # la cintura se decide por parecido de color
        ct, cb = np.median(B[tz], 0), np.median(B[bz], 0)
        blur = np.asarray(Image.fromarray((np.clip(rgb, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(4)), np.float32) / 255
        BB = lab(blur)
        near_b = smooth(-4, 4, np.linalg.norm(BB - ct, axis=-1) - np.linalg.norm(BB - cb, axis=-1))
        w = core & (z2 > .72) & (z2 < 1.08)
        leg = np.where(w, near_b if np.linalg.norm(ct - cb) > 10 else smooth(.97, .93, z2), leg)
    bm = np.stack([sk, (1 - sk) * (1 - leg) * (1 - foot), (1 - sk) * leg, (1 - sk) * foot], -1) * hb[..., None]
    Image.fromarray((np.clip(bm, 0, 1) * 255).astype(np.uint8), 'RGBA').filter(ImageFilter.GaussianBlur(.7)).save(f'{OUT}/{name}_body_m.png')
    hc.save(f'{OUT}/{name}_head_c.jpg', quality=88)
    bc.save(f'{OUT}/{name}_body_c.jpg', quality=87)
    for k in ('head', 'body'):
        t = tex(name, k + '_normal', 512)
        if t:
            t.save(f'{OUT}/{name}_{k}_n.png')
    if io:
        tex(name, 'opacity_color', 512, 'RGBA').save(f'{OUT}/{name}_hair_c.png')
    # promedios para normalizar el tinte
    def mean(img, m):
        a = (np.asarray(img.resize((S, S)), np.float32) / 255) ** 2.2
        w = m[..., None]
        return [round(float(q), 4) for q in ((a * w).sum((0, 1)) / max(w.sum(), 1))]
    info = {'skin': mean(hc, mask[..., 0] * cheek), 'hair': mean(hc, mask[..., 1]), 'bskin': mean(bc, bm[..., 0]), 'top': mean(bc, bm[..., 1]), 'bottom': mean(bc, bm[..., 2]), 'shoes': mean(bc, bm[..., 3]),
            'eye_z': round(float(ez), 4), 'eye_y': round(float(ey), 4), 'top_z': round(float(top), 4)}
    # --- color de vertice: R = cuero cabelludo (volumen de peinado), G = cresta
    col = ob.data.color_attributes.new('Col', 'FLOAT_COLOR', 'POINT')
    for v in ob.data.vertices:
        p = zones[v.index]
        s = (smooth(ez + .05, ez + .085, p[2]) + smooth(ey + .085, ey + .115, p[1]) * smooth(ez - .06, ez - .02, p[2])) * (p[7] > .9)
        col.data[v.index].color = (float(np.clip(s, 0, 1)), float(np.clip(s, 0, 1) * smooth(.034, .012, abs(p[0]))), 0, 1)
    ob.data.color_attributes.active_color = col
    # --- esqueleto reducido
    for vg in list(ob.vertex_groups):
        t = target_bone(vg.name)
        if t != vg.name:
            dst = ob.vertex_groups.get(t) or ob.vertex_groups.new(name=t)
            for v in ob.data.vertices:
                for g in v.groups:
                    if g.group == vg.index:
                        dst.add([v.index], g.weight, 'ADD')
                        break
            ob.vertex_groups.remove(vg)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode='EDIT')
    for b in list(arm.data.edit_bones):
        if target_bone(b.name) != b.name:
            arm.data.edit_bones.remove(b)
    bpy.ops.object.mode_set(mode='OBJECT')
    arm.name = 'Skel'
    for o in (ob,):
        o.data.validate()
    # --- piezas y LOD
    for i, m in enumerate(ob.data.materials):
        m.name = 'P_' + ('head' if i == ih else 'body' if i == ib else 'hair')
        m.node_tree.nodes.clear()
        m.use_nodes = False
    parts = {}
    for tag, idx in (('Head', ih), ('Body', ib), ('Hair', io[0] if io else -1)):
        if idx < 0:
            continue
        c = ob.copy()
        c.data = ob.data.copy()
        bpy.context.scene.collection.objects.link(c)
        import bmesh
        bm_ = bmesh.new()
        bm_.from_mesh(c.data)
        bmesh.ops.delete(bm_, geom=[f for f in bm_.faces if f.material_index != idx], context='FACES')
        for f in bm_.faces:
            f.material_index = 0
        bm_.to_mesh(c.data)
        bm_.free()
        mt = ob.data.materials[idx]
        c.data.materials.clear()
        c.data.materials.append(mt)
        c.name = c.data.name = tag + '_LOD0'
        parts[tag] = c
        if tag != 'Hair':
            for lod, tris in ((1, {'Head': 420, 'Body': 1150}[tag]),):
                q = c.copy()
                q.data = c.data.copy()
                bpy.context.scene.collection.objects.link(q)
                q.name = q.data.name = f'{tag}_LOD{lod}'
                md = q.modifiers.new('d', 'DECIMATE')
                n = sum(len(f.vertices) - 2 for f in q.data.polygons)
                md.ratio = min(1, tris / n)
                bpy.context.view_layer.objects.active = q
                bpy.ops.object.select_all(action='DESELECT')
                q.select_set(True)
                bpy.ops.object.modifier_move_to_index(modifier='d', index=0)
                bpy.ops.object.modifier_apply(modifier='d')
    bpy.data.objects.remove(ob)
    bpy.ops.export_scene.gltf(filepath=f'{OUT}/{name}.glb', export_format='GLB', export_animations=False, export_yup=True, export_skins=True, export_all_influences=False,
                              export_materials='EXPORT', export_vertex_color='ACTIVE', export_tangents=True, export_def_bones=False)
    import json
    json.dump(info, open(f'{OUT}/{name}.json', 'w'))
    print('OK', name, {k: len(v.data.polygons) for k, v in parts.items()}, info)


for n in sys.argv[3:]:
    one(n)
