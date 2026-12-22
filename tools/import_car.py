#!/usr/bin/env python3
"""Convierte un modelo FBX / GLB / GLTF / OBJ en un auto listo para el juego.

    python3 tools/import_car.py tools/car_specs/mi_auto.json modelo.fbx [carpeta_texturas]

Requiere `pip install bpy` (o ejecutarlo dentro de Blender). Ver docs/IMPORTAR_AUTOS.md.
Salida: vehicles/<id>/model.glb con los nodos
    Body_LOD0/1/2, Hub_F, Hub_R (pinzas, lado izquierdo), Wheel_F, Wheel_R (lado izquierdo) y *_LOD1
y vehicles/<id>/geometry.json con posiciones de rueda, radios, caida y dimensiones.
"""
import json, math, os, re, sys
import bpy, bmesh
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ARGS = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else sys.argv[1:]
SPEC = json.load(open(ARGS[0]))
SRC = ARGS[1]
TEXDIR = ARGS[2] if len(ARGS) > 2 else ''
OUT = os.path.join(ROOT, 'vehicles', SPEC['id'])
os.makedirs(OUT, exist_ok=True)

# Color lineal por defecto de cada rol. El juego reemplaza estos materiales por los suyos.
ROLE_COLOR = {'paint': (.5, .02, .02), 'paint2': (.01, .01, .01), 'carbon': (.02, .02, .02), 'glass': (.02, .02, .02),
              'lightglass': (.3, .3, .3), 'headlight': (.9, .9, .9), 'taillight': (.5, .01, .01), 'rubber': (.015, .015, .015),
              'rim': (.3, .3, .3), 'trim': (.02, .02, .02), 'metal': (.4, .4, .4)}


def load():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    ext = SRC.lower().rsplit('.', 1)[-1]
    if ext == 'fbx':
        bpy.ops.import_scene.fbx(filepath=SRC)
    elif ext == 'obj':
        bpy.ops.wm.obj_import(filepath=SRC)
    else:
        bpy.ops.import_scene.gltf(filepath=SRC)


def base_color(m):
    if m and m.node_tree:
        for n in m.node_tree.nodes:
            if n.type == 'BSDF_PRINCIPLED':
                return tuple(n.inputs['Base Color'].default_value[:3])
    return (.1, .1, .1)


def classify(obj_name, mat):
    """Devuelve (rol, color) segun las reglas del spec: la primera que coincide gana."""
    key = f"{obj_name}::{mat.name if mat else ''}"
    for rule in SPEC['rules']:
        if re.search(rule['match'], key):
            col = rule.get('color') or (base_color(mat) if rule['role'] in ('trim', 'metal') else ROLE_COLOR.get(rule['role'], (.8, .8, .8)))
            return rule['role'], tuple(col), rule.get('part', 'body')
    return SPEC.get('default_role', 'trim'), base_color(mat), 'body'


def gather():
    """Une todas las mallas en listas por (parte, rol), en metros, frente = +Y, piso = z 0."""
    dg = bpy.context.evaluated_depsgraph_get()
    items, cache = [], {}
    for o in [o for o in bpy.context.scene.objects if o.type == 'MESH']:
        me = bpy.data.meshes.new_from_object(o.evaluated_get(dg), depsgraph=dg)
        me.transform(o.matrix_world)
        if o.matrix_world.determinant() < 0:
            me.flip_normals()
        roles = []
        for m in (me.materials if len(me.materials) else [None]):
            k = (o.name, m.name if m else None)
            cache[k] = cache.get(k) or classify(o.name, m)
            roles.append(cache[k])
        items.append((o.name, me, roles))
    kept = [(n, me, r) for n, me, r in items if any(x[0] != 'drop' for x in r)]
    pts = np.concatenate([np.array([v.co for v in me.vertices]) for _, me, _ in kept])
    turn = {'+Y': 0, '-Y': math.pi, '+X': math.pi / 2, '-X': -math.pi / 2}[SPEC['forward']]
    R = np.array(Matrix.Rotation(turn, 3, 'Z'))
    q = pts @ R.T
    lo, hi = q.min(0), q.max(0)
    s = SPEC['length'] / (hi[1] - lo[1])
    M = Matrix.Scale(s, 4) @ Matrix.Translation(Vector((-(lo[0] + hi[0]) / 2, -(lo[1] + hi[1]) / 2, -lo[2]))) @ Matrix.Rotation(turn, 4, 'Z')
    for _, me, _ in kept:
        me.transform(M)
    return kept


def to_bmesh(kept):
    """Un bmesh por (parte, rol); el color va en vertices y las UV se conservan."""
    groups = {}
    for _, me, roles in kept:
        src = bmesh.new()
        src.from_mesh(me)
        uv = src.loops.layers.uv.active
        maps = {}
        for f in src.faces:
            role, col, part = roles[min(f.material_index, len(roles) - 1)]
            if role == 'drop':
                continue
            key = (part, role)
            if key not in groups:
                b = bmesh.new()
                groups[key] = (b, b.loops.layers.uv.new('UVMap'), b.loops.layers.float_color.new('Color'))
            b, buv, bcol = groups[key]
            mp = maps.setdefault(key, {})
            vs = []
            for v in f.verts:
                if v.index not in mp:
                    mp[v.index] = b.verts.new(v.co)
                vs.append(mp[v.index])
            try:
                nf = b.faces.new(vs)
            except ValueError:
                continue
            nf.smooth = True
            for l0, l1 in zip(f.loops, nf.loops):
                if uv:
                    l1[buv].uv = l0[uv].uv
                l1[bcol] = (*col, 1)
        src.free()
    return groups


def box_uv(b, buv, scale):
    for f in b.faces:
        n = f.normal
        a = max(range(3), key=lambda i: abs(n[i]))
        i, j = [(1, 2), (0, 2), (0, 1)][a]
        for l in f.loops:
            l[buv].uv = (l.vert.co[i] * scale, l.vert.co[j] * scale)


def tri_count(b):
    return sum(len(f.verts) - 2 for f in b.faces)


def drop_small(b, size):
    """Quita piezas sueltas (tornillos, logos) que no se ven en los LOD lejanos."""
    b = b.copy()
    b.verts.index_update()
    seen, dead = set(), []
    for v in b.verts:
        if v.index in seen:
            continue
        stack, comp = [v], []
        seen.add(v.index)
        while stack:
            q = stack.pop()
            comp.append(q)
            for e in q.link_edges:
                o = e.other_vert(q)
                if o.index not in seen:
                    seen.add(o.index)
                    stack.append(o)
        c = np.array([q.co for q in comp])
        if np.linalg.norm(np.ptp(c, axis=0)) < size:
            dead += comp
    if len(dead) < len(b.verts):
        bmesh.ops.delete(b, geom=dead, context='VERTS')
    return b


def make_obj(name, b, ratio, angle):
    """bmesh -> objeto, soldado, diezmado y con suavizado por angulo."""
    me = bpy.data.meshes.new(name)
    b.to_mesh(me)
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    if ratio < .98:
        m = ob.modifiers.new('d', 'DECIMATE')
        m.ratio = ratio
        m.use_collapse_triangulate = True
        dg = bpy.context.evaluated_depsgraph_get()
        me2 = bpy.data.meshes.new_from_object(ob.evaluated_get(dg), depsgraph=dg)
        ob.modifiers.clear()
        ob.data = me2
    me = ob.data
    bm = bmesh.new()
    bm.from_mesh(me)
    lim = math.radians(angle)
    for e in bm.edges:
        e.smooth = not (len(e.link_faces) == 2 and e.calc_face_angle(0) > lim)
    for f in bm.faces:
        f.smooth = True
    bm.to_mesh(me)
    bm.free()
    return ob


def bake_ao(objs, dist=.55, rays=26, ground=True):
    """Oclusion ambiental por vertice (multiplica el color). Da profundidad sin costo en el iPhone."""
    vs, fs, off = [], [], 0
    for o in objs:
        if any(k in o.name for k in ('|glass', '|lightglass')):
            continue
        vs += [tuple(v.co) for v in o.data.vertices]
        fs += [tuple(i + off for i in p.vertices) for p in o.data.polygons]
        off = len(vs)
    if ground:
        n = len(vs)
        vs += [(-4, -6, 0), (4, -6, 0), (4, 6, 0), (-4, 6, 0)]
        fs.append((n, n + 1, n + 2, n + 3))
    tree = BVHTree.FromPolygons(vs, fs)
    g = (1 + 5 ** .5) / 2
    sph = [Vector((math.cos(2 * math.pi * i / g) * math.sqrt(1 - z * z), math.sin(2 * math.pi * i / g) * math.sqrt(1 - z * z), z))
           for i in range(rays) for z in [1 - (i + .5) / rays]]
    for o in objs:
        me = o.data
        ao = np.ones(len(me.vertices))
        if '|glass' not in o.name:
            for v in me.vertices:
                nrm = v.normal
                q = Vector((0, 0, 1)).rotation_difference(nrm)
                p = v.co + nrm * .004
                occ = 0.
                for d in sph:
                    r = tree.ray_cast(p, q @ d, dist)
                    if r[0] is not None:
                        occ += 1 - r[3] / dist
                ao[v.index] = max(.12, 1 - 1.15 * occ / rays)
        a = me.color_attributes.get('Color')
        c = np.empty(len(a.data) * 4, np.float32)
        a.data.foreach_get('color', c)
        c = c.reshape(-1, 4)
        idx = np.empty(len(me.loops), np.int64)
        me.loops.foreach_get('vertex_index', idx)
        role = o.name.split('|')[1]
        if role in ('trim', 'metal'):
            c[:, :3] *= ao[idx][:, None]
        else:
            c[:, :3] = ao[idx][:, None]
        a.data.foreach_set('color', c.ravel())


IMAGES = {}


def find_image(name):
    for im in bpy.data.images:
        if im.name == name or os.path.basename(im.filepath or '') == name:
            if im.size[0]:
                return im
    p = os.path.join(TEXDIR, name)
    if TEXDIR and os.path.exists(p):
        return bpy.data.images.load(p)
    raise SystemExit(f'No se encuentra la textura {name}')


def material(role):
    m = bpy.data.materials.get('LR_' + role)
    if m:
        return m
    m = bpy.data.materials.new('LR_' + role)
    m.use_nodes = True
    bs = next(n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
    bs.inputs['Base Color'].default_value = (*ROLE_COLOR.get(role, (.8, .8, .8)), 1)
    bs.inputs['Roughness'].default_value = .5
    if role.startswith('tex_'):
        t = SPEC['textures'][role]
        bs.inputs['Metallic'].default_value = t.get('metallic', 0)
        bs.inputs['Roughness'].default_value = t.get('roughness', .5)
        for slot in ('color', 'normal'):
            if slot not in t:
                continue
            im = find_image(t[slot]).copy()
            size = t.get('size', 1024)
            if max(im.size) > size:
                k = size / max(im.size)
                im.scale(int(im.size[0] * k), int(im.size[1] * k))
            im.name = f"{SPEC['id']}_{role[4:]}_{slot}"
            tn = m.node_tree.nodes.new('ShaderNodeTexImage')
            tn.image = im
            if slot == 'color':
                m.node_tree.links.new(tn.outputs[0], bs.inputs['Base Color'])
                if t.get('alpha'):
                    m.node_tree.links.new(tn.outputs[1], bs.inputs['Alpha'])
            else:
                im.colorspace_settings.name = 'Non-Color'
                nm = m.node_tree.nodes.new('ShaderNodeNormalMap')
                m.node_tree.links.new(tn.outputs[0], nm.inputs['Color'])
                m.node_tree.links.new(nm.outputs[0], bs.inputs['Normal'])
    return m


def join(objs, name):
    objs = [o for o in objs if len(o.data.polygons)]
    if not objs:
        return None
    for o in objs:
        o.data.materials.clear()
        o.data.materials.append(material(o.name.split('|')[1]))
        for p in o.data.polygons:
            p.material_index = 0
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    if len(objs) > 1:
        bpy.ops.object.join()
    r = bpy.context.view_layer.objects.active
    r.name = r.data.name = name
    return r


def main():
    load()
    kept = gather()
    groups = to_bmesh(kept)
    for (part, role), (b, buv, _) in groups.items():
        bmesh.ops.remove_doubles(b, verts=b.verts, dist=.0002)
        bmesh.ops.dissolve_degenerate(b, edges=b.edges, dist=.00005)
        if SPEC.get('fix_normals'):
            bmesh.ops.recalc_face_normals(b, faces=b.faces)
        b.normal_update()
        if not role.startswith('tex_'):
            box_uv(b, buv, 8.)

    # --- Ruedas: el centro y el eje salen de los neumaticos ---
    tyre = np.concatenate([np.array([v.co for v in b.verts]) for (p, r), (b, _, _) in groups.items() if p == 'wheel' and r in SPEC.get('tyre_roles', ['rubber'])])
    # Autoalineado: el eje delantero y el trasero deben quedar centrados y sin guinada.
    mid = lambda sy: np.mean([(lambda w: (w.min(0) + w.max(0)) / 2)(tyre[(np.sign(tyre[:, 0]) == sx) & (np.sign(tyre[:, 1]) == sy)]) for sx in (-1, 1)], axis=0)
    fr, re_ = mid(1), mid(-1)
    align = Matrix.Rotation(math.atan2(fr[0] - re_[0], fr[1] - re_[1]), 4, 'Z') @ Matrix.Translation(Vector((-(fr[0] + re_[0]) / 2, 0, 0)))
    for b, _, _ in groups.values():
        b.transform(align)
    A = np.array(align)
    tyre = tyre @ A[:3, :3].T + A[:3, 3]
    wheels = {}
    for tag, sy in (('F', 1), ('R', -1)):
        for side, sx in (('L', -1), ('R', 1)):
            w = tyre[(np.sign(tyre[:, 0]) == sx) & (np.sign(tyre[:, 1]) == sy)]
            c = (w.min(0) + w.max(0)) / 2
            u, s, vt = np.linalg.svd(w - w.mean(0), full_matrices=False)
            ax = vt[2] * np.sign(vt[2][0])
            rad = (w[:, 2].max() - w[:, 2].min()) / 2
            wheels[tag + side] = dict(c=c, axis=ax, radius=float(rad), width=float(np.ptp((w - c) @ ax)))
    parts = {}
    for tag in 'FR':
        w = wheels[tag + 'L']
        c, ax = Vector(w['c']), Vector(w['axis'])
        fix = ax.rotation_difference(Vector((1, 0, 0))).to_matrix().to_4x4()
        for (part, role), (b, buv, bcol) in groups.items():
            if part not in ('wheel', 'hub'):
                continue
            nb = b.copy()
            r = w['radius'] * 1.04
            dead = [f for f in nb.faces if (lambda q: abs(q.x - c.x) > .32 or math.hypot(q.y - c.y, q.z - c.z) > r)(f.calc_center_median())]
            bmesh.ops.delete(nb, geom=dead, context='FACES')
            bmesh.ops.delete(nb, geom=[v for v in nb.verts if not v.link_faces], context='VERTS')
            if part == 'wheel':
                nb.transform(fix @ Matrix.Translation(-c))
            else:
                yaw = Matrix.Rotation(-math.atan2(ax.y, ax.x), 4, 'Z')
                nb.transform(yaw @ Matrix.Translation(-c))
            nb.normal_update()
            parts[(('Wheel_' if part == 'wheel' else 'Hub_') + tag, role)] = nb
    body = {r: g[0] for (p, r), g in groups.items() if p == 'body'}
    # Las piezas marcadas como rueda que no estan en ninguna rueda se descartan; se avisa.
    ratios, L = SPEC.get('ratios', {}), SPEC.get('lod_tris', [90000, 20000, 5500])
    print('tris origen', {f'{p}/{r}': tri_count(g[0]) for (p, r), g in groups.items()})
    final = []
    inner = SPEC.get('interior_roles', [])
    t0 = {r: tri_count(b) * ratios.get(r, 1) for r, b in body.items()}
    k0 = min(1, L[0] / max(1, sum(t0.values())))
    for lod in range(3):
        objs = []
        small = {(lod, r): drop_small(b, SPEC.get('drop_size', [0, .16, .34])[lod]) for r, b in body.items() if lod and r not in inner}
        tot = sum(tri_count(b) * max(.35, ratios.get(r, 1)) for (_, r), b in small.items()) if lod else 0
        for r, b in body.items():
            if lod and r in inner:
                continue
            ratio = ratios.get(r, 1) * (1 if lod == 0 and r in SPEC.get('keep', ['paint']) else k0)
            if lod:
                src = small[(lod, r)]
                ratio = min(1, L[lod] / tot * max(.35, ratios.get(r, 1)))
                b = src
            objs.append(make_obj(f'B{lod}|{r}', b, ratio, 38 if lod == 0 else 50))
        bake_ao(objs, rays=26 if lod == 0 else 14)
        final.append(join(objs, f'Body_LOD{lod}'))
    WT = SPEC.get('wheel_tris', [9000, 1400])
    for name in ('Wheel_F', 'Wheel_R', 'Hub_F', 'Hub_R'):
        bs = {r: b for (n, r), b in parts.items() if n == name and len(b.faces)}
        if not bs:
            continue
        wr = SPEC.get('wheel_ratios', {})
        tot = sum(tri_count(b) * wr.get(r, 1) for r, b in bs.items())
        for lod in range(2):
            if name.startswith('Hub') and lod:
                continue
            tgt = WT[lod] if name.startswith('Wheel') else 1500
            if lod:
                bs = {r: drop_small(b, .1) for r, b in bs.items()}
                tot = sum(tri_count(b) * wr.get(r, 1) for r, b in bs.items())
            objs = [make_obj(f'W{lod}|{r}|{name}', b, wr.get(r, 1) * min(1, tgt / tot), 40) for r, b in bs.items()]
            bake_ao(objs, dist=.2, rays=20, ground=False)
            o = join(objs, name + ('_LOD1' if lod else ''))
            if o:
                final.append(o)
    for o in list(bpy.data.objects):
        if o not in final:
            bpy.data.objects.remove(o)
    pts = np.array([v.co for v in bpy.data.objects['Body_LOD0'].data.vertices])
    lo, hi = pts.min(0), pts.max(0)
    g2 = lambda v: [round(float(v[0]), 4), round(float(v[2]), 4), round(float(-v[1]), 4)]  # Blender -> Godot
    camb = lambda t: round(math.degrees(math.asin(max(-1, min(1, wheels[t + 'L']['axis'][2])))), 2)
    geo = {'wheels': {k: g2(w['c']) for k, w in wheels.items()}, 'radius_f': round(wheels['FL']['radius'], 4), 'radius_r': round(wheels['RL']['radius'], 4),
           'width_f': round(wheels['FL']['width'], 3), 'width_r': round(wheels['RL']['width'], 3), 'camber_f': camb('F'), 'camber_r': camb('R'),
           'size': [round(float(hi[0] - lo[0]), 3), round(float(hi[2] - lo[2]), 3), round(float(hi[1] - lo[1]), 3)], 'min_y': round(float(lo[2]), 3)}
    json.dump(geo, open(os.path.join(OUT, 'geometry.json'), 'w'), indent=1)
    print('GEO', geo)
    for o in final:
        ca = o.data.color_attributes      # Sin color activo el exportador descarta la oclusion y los colores
        if 'Color' in ca:
            ca.active_color_index = ca.render_color_index = ca.find('Color')
        print('OUT', o.name, len(o.data.polygons), [m.name for m in o.data.materials])
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, 'model.glb'), export_format='GLB', export_yup=True, export_apply=False,
                              export_vertex_color='ACTIVE', export_all_vertex_colors=False, export_image_format='WEBP' if SPEC.get('webp') else 'AUTO',
                              export_animations=False, export_tangents=False)
    print('OK', os.path.getsize(os.path.join(OUT, 'model.glb')) // 1024, 'KB')


main()
