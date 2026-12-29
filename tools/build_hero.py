"""Convierte un personaje externo (GLB/FBX/OBJ en pose T o A) en un personaje jugable sobre el esqueleto Bip01.
Uso: python3 -I tools/build_hero.py <id> <modelo> <salida> [carpeta_texturas]
Los datos de cada personaje (articulaciones como fraccion de la altura, zonas de color y piezas) estan en HEROES.
Salida: <id>.glb (Body/Extra con LOD), <id>_c.png (atlas; alfa = cuanto acepta tinte), <id>.json"""
import bpy, sys, os, json, math
import numpy as np
from mathutils import Matrix, Vector, Quaternion
from mathutils.kdtree import KDTree
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
NONE, TOP, BOTTOM, SHOES, HAIR, SKIN = 0, 1, 2, 3, 4, 5
# articulaciones: (x, z) como fraccion de la altura
HEROES = {
 'scarlet': dict(sex='f', h=1.68, tris=24000, pel=.53, neck=.79, head=.815, sh=(.085, .765), el=(.235, .765), wr=(.345, .757), hip=(.045, .53), kn=(.048, .28), an=(.048, .06),
                 mats={'*': None}, hue=(0.90, 0.06), hair='comp'),
 'casual': dict(sex='f', h=1.64, tris=24000, pel=.54, neck=.785, head=.81, sh=(.085, .775), el=(.235, .77), wr=(.335, .765), hip=(.05, .54), kn=(.055, .29), an=(.042, .065),
                mats={'material3': TOP, 'material4': BOTTOM, 'material5': SHOES, 'material2': HAIR, 'Material1': SKIN, 'Material_1': NONE}, hair='zone'),
 'gura': dict(sex='f', h=1.55, tris=12000, pel=.52, neck=.755, head=.785, sh=(.075, .74), el=(.235, .738), wr=(.36, .737), hip=(.045, .50), kn=(.058, .26), an=(.065, .05),
              mats={'BodyMat': TOP, 'BagMat': NONE, 'HairMat': HAIR, 'HeadMat': NONE, 'EyesMat': NONE}, hue=(0.50, 0.70), hair='zone', extra=['BagMat'], tex={'BodyMat': 'Texture_BodyMat.png', 'BagMat': 'Texture_BagMat.png', 'HairMat': 'Texture_HairMat.png', 'HeadMat': 'Texture_HeadMat.png', 'EyesMat': 'Texture_EyesMat.png'}),
 'akari': dict(sex='f', h=1.62, tris=60000, prep=True, slope=True, suelto=.075, pel=.545, neck=.835, head=.865, sh=(.080, .795), el=(.142, .668), wr=(.203, .545), hip=(.048, .53), kn=(.066, .315), an=(.080, .075),
              mats={'*': None}, hair='zone', low={'Body': 7000}),
 'toji': dict(sex='m', h=1.86, tris=26000, rig=True, skip=['OH_Outline_Material'],
              mats={'Hair': HAIR, 'eyebrows': HAIR, 'shirt.001': TOP, 'shirt.002': TOP, 'pants.001': BOTTOM, 'pants.002': BOTTOM, 'belts.001': NONE, 'belts.002': NONE, 'shoes.001': SHOES, 'shoes.002': SHOES, 'shoes.003': SHOES},
              hair='zone', extra=['sword.']),
 'frieren': dict(sex='f', h=1.58, tris=60000, prep=True, open=(13, 8), cx=0.0, slope=True, pel=.555, neck=.822, head=.848, sh=(.066, .785), el=(.178, .69), wr=(.29, .60), hip=(.046, .52), kn=(.050, .272), an=(.047, .05),
              mats={'piel': NONE, 'ojo': NONE, 'esclera': NONE, 'pelo': HAIR, 'vestido': TOP, 'cuello': TOP, 'capa': TOP, 'gema': NONE, 'capa_gema': NONE, 'calzas': BOTTOM, 'botas': SHOES, 'baston': NONE, 'baston_rojo': NONE, 'pijama': NONE, 'pijama_borde': NONE},
              hair='zone', white=['vestido', 'cuello', 'capa'], parts={'Extra': ['baston'], 'Cape': ['capa'], 'Dress': ['vestido', 'cuello', 'gema', 'calzas', 'botas'], 'Home': ['pijama']},
              low={'Body': 3600, 'Dress': 3000, 'Cape': 800, 'Extra': 500, 'Home': 1500},
              rects={'piel': (0, 0, 1024), 'vestido': (1024, 0, 1024), 'capa': (0, 1024, 640), 'cuello': (0, 1024, 640), 'botas': (640, 1024, 512), 'baston': (1152, 1024, 512), 'pijama': (1664, 1024, 384), 'ojo': (640, 1536, 256), 'esclera': (896, 1536, 256)}),
}
RIGIFY = {'spine': 'Pelvis', 'spine.001': 'Spine', 'spine.002': 'Spine1', 'spine.003': 'Spine2', 'spine.004': 'Neck', 'spine.005': 'Neck', 'spine.006': 'Head', 'pelvis': 'Pelvis', 'breast': 'Spine2',
          'shoulder': 'Clavicle', 'upper_arm': 'UpperArm', 'forearm': 'Forearm', 'thigh': 'Thigh', 'shin': 'Calf', 'foot': 'Foot', 'heel': 'Foot', 'toe': 'Toe0'}


GLTF_COL = {}


def cut(o, keep):
    """Deja solo las caras cuyo centro cumple keep(centro en metros)."""
    import bmesh
    bm = bmesh.new(); bm.from_mesh(o.data); mw = o.matrix_world
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if not keep(mw @ f.calc_center_median())], context='FACES')
    bm.to_mesh(o.data); bm.free()


def thin(o, want):
    n = sum(len(p.vertices) - 2 for p in o.data.polygons)
    if n > want:
        bpy.context.view_layer.objects.active = o
        md = o.modifiers.new('d', 'DECIMATE'); md.ratio = want / n; bpy.ops.object.modifier_apply(modifier='d')


def pajama(co):
    """Pijama holgado: anillos convexos alrededor de cada tramo del cuerpo, con aire de sobra."""
    verts, faces, uvs, trim = [], [], [], []
    N = 20
    def tube(rings, turn, vs, edge=(), floor=False):      # turn: cuanto del estampado entra en una vuelta, para que no se estire
        b = len(verts)
        for c, ax, ay, pts, air in rings:
            q = np.stack([(pts - c) @ ax, (pts - c) @ ay], 1)
            for k in range(N):
                a = 2 * math.pi * k / N; d = np.array([math.cos(a), math.sin(a)])
                # el radio es el soporte suavizado: nunca sigue el relieve del cuerpo
                sup = max((q @ np.array([math.cos(a + e), math.sin(a + e)])).max() * math.cos(e) for e in (-.35, 0, .35))
                p = c + (ax * d[0] + ay * d[1]) * max(sup + air, .002)
                if floor: p[2] = max(p[2], .004)
                verts.append(p)
        for i in range(len(rings) - 1):
            for k in range(N):
                k2 = (k + 1) % N; faces.append((b + i * N + k, b + i * N + k2, b + (i + 1) * N + k2, b + (i + 1) * N + k))
                f = lambda a, j: (a / N * turn, vs[j])
                uvs.append((f(k, i), f(k + 1, i), f(k + 1, i + 1), f(k, i + 1))); trim.append(1 if i in edge else 0)
    X, Y, Z = np.eye(3)
    def slab(sel, z, r=.02): return co[sel & (np.abs(co[:, 2] - z) < r)]
    trunk = np.abs(co[:, 0]) < .135
    zs = [.80, .86, .92, .98, 1.04, 1.10, 1.16, 1.21, 1.25, 1.275]
    rg = []
    for z in zs:
        q = slab(trunk if z < 1.24 else np.abs(co[:, 0]) < .075, z); c = np.array([0, (q[:, 1].min() + q[:, 1].max()) / 2, z])
        rg.append((c, X, Y, q, .026 if z < .9 else .016 if z < 1.15 else .010))
    # cintura recta: ningun anillo mas angosto que el promedio de los vecinos
    tube(rg, .95, [.02 + (z - .8) / .95 for z in zs], (len(zs) - 2,))
    for sg in (1, -1):
        zs = [.86, .78, .70, .60, .50, .40, .30, .20, .12, .085]; rg = []
        for z in zs:
            q = slab((co[:, 0] * sg > .004) & (np.abs(co[:, 0]) < .19), z); c = q.mean(0); c[2] = z; c[:2] = (q[:, :2].min(0) + q[:, :2].max(0)) / 2
            rg.append((c, X, Y, q, .020 if z > .1 else .012))
        tube(rg, .52, [(z - .08) / .95 for z in zs], (len(zs) - 2,))
        # pantuflas
        ft = co[(co[:, 0] * sg > 0) & (co[:, 2] < .075)]; y0, y1 = ft[:, 1].min(), ft[:, 1].max(); rg = []
        for u, air in ((-.02, -.02), (0, .004), (.08, .012), (.25, .014), (.45, .014), (.65, .014), (.85, .012), (1., .004), (1.02, -.02)):
            y = y0 + (y1 - y0) * u; q = ft[np.abs(ft[:, 1] - min(max(y, y0 + .012), y1 - .012)) < .016]; c = (q.min(0) + q.max(0)) / 2; c[1] = y
            rg.append((c, X, Z, q if air > 0 else np.array([c, c]), max(air, .001)))
        tube(rg, .1, [0] * len(rg), range(len(rg)), True)
        a, b = np.array([.095 * sg, 0, 1.235]), np.array([.462 * sg, 0, .945]); L = np.linalg.norm(b - a); d = (b - a) / L; up = np.array([-d[2] * sg, 0, d[0] * sg]); rg = []
        ts = [.07, .14, .25, .4, .55, .7, .85, .95, 1.0]
        for t in ts:
            m = a + d * L * t; w = (co - m) @ d
            q = co[(np.abs(w) < .02) & (np.abs((co - m) @ up) < .085) & (co[:, 0] * sg > .05)]
            c = m.copy(); c[1] = (q[:, 1].min() + q[:, 1].max()) / 2; c = c + up * ((q - m) @ up).mean() * .6
            rg.append((c, up, Y, q, -.012 if t < .1 else .004 if t < .2 else .016 if t < .97 else .009))
        tube(rg, .36, [.02 + t * .5 for t in ts], (len(ts) - 2,))
    me = bpy.data.meshes.new('pijama'); me.from_pydata([tuple(v) for v in verts], [], faces)
    uv = me.uv_layers.new(name='UVMap'); uv.data.foreach_set('uv', np.array(uvs).reshape(-1))
    me.materials.append(None); me.materials.append(None); me.polygons.foreach_set('material_index', trim)
    o = bpy.data.objects.new('Pijama', me); bpy.context.scene.collection.objects.link(o); return o


def pajama_tex(path):
    from PIL import Image, ImageDraw
    S = 768; im = Image.new('RGB', (S, S), (124, 146, 196)); d = ImageDraw.Draw(im); import random; rnd = random.Random(3)
    for i in range(6):
        for j in range(6):
            x, y = (i + (j % 2) * .5) * S / 6 + rnd.uniform(-8, 8), j * S / 6 + rnd.uniform(-8, 8); k = rnd.choice([12, 16]); c = rnd.choice([(255, 240, 196), (232, 238, 255)])
            for ox in (0, S, -S):
                if (i + j) % 3: d.polygon([(x + ox + math.cos(-math.pi / 2 + a * math.pi / 5) * (k if a % 2 == 0 else k * .45), y + math.sin(-math.pi / 2 + a * math.pi / 5) * (k if a % 2 == 0 else k * .45)) for a in range(10)], fill=c)
                else: d.ellipse((x + ox - k, y - k, x + ox + k, y + k), fill=c); d.ellipse((x + ox - k + 9, y - k - 3, x + ox + k + 7, y + k - 5), fill=(124, 146, 196))
    im.save(path)


def prep_akari(texdir):
    """Modelo del duenio del juego: una sola malla de 2,6 millones de triangulos, sin esqueleto."""
    for o in [o for o in bpy.data.objects if o.type == 'MESH']:
        bpy.context.view_layer.objects.active = o; o.select_set(True)
        bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.remove_doubles(threshold=.00002); bpy.ops.object.mode_set(mode='OBJECT')
        # la cara casi no se reduce: es lo que se mira de cerca en las escenas
        co = np.array([v.co for v in o.data.vertices]) @ np.array(o.matrix_world)[:3, :3].T; z0, alto = co[:, 2].min(), np.ptp(co[:, 2]); r = (co[:, 2] - z0) / alto
        cara = (r > .855) & (r < .945) & (np.abs(co[:, 0]) < .042 * alto) & (co[:, 1] < np.percentile(co[r > .86, 1], 45))
        g = o.vertex_groups.new(name='cara'); g.add(np.nonzero(~cara)[0].tolist(), 1.0, 'REPLACE'); g.add(np.nonzero(cara)[0].tolist(), .3, 'REPLACE')
        n = sum(len(p.vertices) - 2 for p in o.data.polygons)
        md = o.modifiers.new('d', 'DECIMATE'); md.ratio = HEROES['akari']['tris'] / n; md.vertex_group = 'cara'; md.vertex_group_factor = .3; bpy.ops.object.modifier_apply(modifier='d')
        co = np.array([v.co for v in o.data.vertices]); print('  cara', int(((co[:, 2] - z0) / alto > .855).sum()), 'de', len(co))


def prep_frieren(texdir):
    """El archivo trae dos copias: se usa solo la vestida. Del cuerpo quedan cabeza y manos; lo tapado por la ropa se descarta."""
    ob = bpy.data.objects
    body = ob['Body01']; mw = np.array(body.matrix_world); co = np.array([v.co for v in body.data.vertices]) @ mw[:3, :3].T + mw[:3, 3]
    pj = pajama(co)
    for o in list(ob):
        if o.type != 'MESH' or o.name.endswith('.001') or o.name in ('Bra', 'Panties', 'Object_3'): bpy.data.objects.remove(o)
    def mat(name, src=None, col=None, img=None):
        m = src.copy() if src else bpy.data.materials.new(name); m.name = name; m.use_nodes = True
        if img:
            n = m.node_tree.nodes.new('ShaderNodeTexImage'); n.image = bpy.data.images.load(img); m.node_tree.links.new(n.outputs[0], m.node_tree.nodes['Principled BSDF'].inputs['Base Color'])
        if col: GLTF_COL[name] = col
        return m
    def split(o, name, keep):
        c = o.copy(); c.data = o.data.copy(); c.name = name; bpy.context.scene.collection.objects.link(c); cut(c, keep); return c
    hands = split(body, 'Manos', lambda p: abs(p.x) > .425)
    cut(body, lambda p: p.z > 1.225 and abs(p.x) < .16 and (p.z > 1.32 or abs(p.x) < .062))
    feet = None
    thin(body, 5600); thin(hands, 2600)
    piel = mat('piel', bpy.data.materials['defaultMat'])
    for o in (body, hands): o.data.materials[0] = piel
    lila = (.67, .64, .74); bpy.data.materials['eyelashes_and_stuff'].name = 'pelo'; GLTF_COL['pelo'] = lila
    thin(ob['Object_6'], 6000); thin(ob['Object_7'], 4600); thin(ob['Object_4'], 1500); thin(ob['FrierenEyes_FrierenIris_0'], 800)
    bpy.data.materials['FrierenIris'].name = 'ojo'; bpy.data.materials['FrierenSclera'].name = 'esclera'
    lg = ob['Leggings']; cut(lg, lambda p: .30 < p.z < .575); thin(lg, 1300); bpy.data.materials['Leggings'].name = 'calzas'; GLTF_COL['calzas'] = (.018, .018, .022)
    thin(ob['Boots'], 2200); bpy.data.materials['FrierenBoots'].name = 'botas'
    # vestido: la capa se separa por piezas sueltas
    d = ob['Dress Skirt']; me = d.data
    par = list(range(len(me.vertices)))
    def f(a):
        while par[a] != a: par[a] = par[par[a]]; a = par[a]
        return a
    for e in me.edges:
        a, b = f(e.vertices[0]), f(e.vertices[1])
        if a != b: par[a] = b
    wide = {}
    for v in me.vertices: k = f(v.index); wide[k] = max(wide.get(k, 0), abs((d.matrix_world @ v.co).x))
    names = [m.name for m in me.materials]
    me.materials.append(mat('capa', bpy.data.materials['M_Frieren_002'])); me.materials.append(mat('capa_gema', col=(.74, .0, .0)))
    for q in me.polygons:
        nm = names[q.material_index]; big = wide[f(q.vertices[0])] > .07
        if nm == 'M_Frieren_002' and big: q.material_index = len(names)
        elif nm == 'M_Frieren_001_Glass' and .07 < wide[f(q.vertices[0])] < .30: q.material_index = len(names) + 1
    for a, b in (('M_Frieren_001_Skirt', 'vestido'), ('M_Frieren_002', 'cuello'), ('M_Frieren_001_Glass', 'gema')): bpy.data.materials[a].name = b
    GLTF_COL['gema'] = (.74, .0, .0)
    for i, m in enumerate(me.materials):
        if m.name == 'M_Frieren_001': me.materials[i] = bpy.data.materials['vestido']
    # baston: cruzado en la espalda
    st = ob['Staff']; bpy.data.materials['Cylinder_001'].name = 'baston'; bpy.data.materials['StaffRed'].name = 'baston_rojo'; GLTF_COL['baston_rojo'] = (.21, .02, .01)
    q = np.array([v.co for v in st.data.vertices]); w = np.array(st.matrix_world); q = q @ w[:3, :3].T + w[:3, 3]
    q -= [-.52, -.115, .78]; a = math.radians(-32); q = q @ np.array([[math.cos(a), 0, math.sin(a)], [0, 1, 0], [-math.sin(a), 0, math.cos(a)]]).T
    q += [0, .205, 1.0]; st.matrix_world = Matrix.Identity(4); st.data.vertices.foreach_set('co', q.reshape(-1)); thin(st, 2600)
    pajama_tex(texdir + '/pijama.png'); pj.data.materials[0] = mat('pijama', img=texdir + '/pijama.png'); pj.data.materials[1] = mat('pijama_borde', col=(.80, .76, .68))
    bpy.context.view_layer.update()


def gltf_colors(path):
    import struct
    b = open(path, 'rb').read(); n = struct.unpack('<I', b[12:16])[0]
    for m in json.loads(b[20:20 + n]).get('materials', []):
        c = m.get('emissiveFactor') or m.get('pbrMetallicRoughness', {}).get('baseColorFactor', [.8] * 3)
        GLTF_COL[m.get('name', '')] = tuple(c[:3])


def main():
    name, path, out = sys.argv[1:4]
    texdir = sys.argv[4] if len(sys.argv) > 4 else os.path.dirname(path)
    H = HEROES[name]
    if path.lower().endswith('.glb'): gltf_colors(path)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    ext = path.lower().rsplit('.', 1)[-1]
    {'glb': lambda: bpy.ops.import_scene.gltf(filepath=path), 'fbx': lambda: bpy.ops.import_scene.fbx(filepath=path), 'obj': lambda: bpy.ops.wm.obj_import(filepath=path)}[ext]()
    bpy.context.view_layer.update()
    if H.get('prep'): globals()['prep_' + name](texdir)
    src = [o for o in bpy.data.objects if o.type == 'MESH' and not o.name.startswith('Icosphere') and o.data.materials]
    rig = next((o for o in bpy.data.objects if o.type == 'ARMATURE'), None)
    skip = H.get('skip', [])
    V, T, UV, M, GW, mats = [], [], [], [], [], []
    base = 0
    for o in src:
        me = o.data
        if any(m and m.name.split('.0')[0] in skip or m and m.name in skip for m in me.materials):
            continue
        dg = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).data if rig else me
        me.calc_loop_triangles()
        w = np.array(o.matrix_world)
        co = np.array([v.co for v in dg.vertices]) if len(dg.vertices) == len(me.vertices) else np.array([v.co for v in me.vertices])
        V.append(co @ w[:3, :3].T + w[:3, 3])
        uvl = me.uv_layers.active
        slot = []
        for m in me.materials:
            if m not in mats:
                mats.append(m)
            slot.append(mats.index(m))
        gn = [g.name for g in o.vertex_groups]
        for v in me.vertices:
            GW.append({gn[g.group]: g.weight for g in v.groups})
        for t in me.loop_triangles:
            T.append([base + i for i in t.vertices])
            UV.append([tuple(uvl.data[l].uv) if uvl else (0, 0) for l in t.loops])
            M.append(slot[t.material_index])
        base += len(co)
    V = np.concatenate(V); T = np.array(T); UV = np.array(UV); M = np.array(M)
    z0 = V[:, 2].min(); s = H['h'] / (V[:, 2].max() - z0)
    body = V[:, 2] > 0
    cx = H['cx'] if 'cx' in H else (V[:, 0].max() + V[:, 0].min()) / 2 if not rig else 0.0
    V = (V - [cx, 0, z0]) * s
    print('altura', H['h'], 'escala', s, 'mats', [m.name for m in mats])

    # ---- donante
    before = set(bpy.data.objects)
    donor = 'Male_Adult_09' if H['sex'] == 'm' else 'Female_Adult_08'
    bpy.ops.import_scene.gltf(filepath=f'{ROOT}/assets/people/{donor}.glb')
    new = [o for o in bpy.data.objects if o not in before]
    arm = next(o for o in new if o.type == 'ARMATURE')
    P = {b.name[6:]: np.array(arm.matrix_world @ b.head_local) for b in arm.data.bones}
    par = {b.name[6:]: b.parent.name[6:] if b.parent else None for b in arm.data.bones}
    dv, dw = [], []
    for o in new:
        if o.type == 'MESH' and o.name.split('.')[0] in ('Body_LOD0', 'Head_LOD0'):
            gn = [g.name[6:] for g in o.vertex_groups]
            for v in o.data.vertices:
                dv.append(o.matrix_world @ v.co); dw.append({gn[g.group]: g.weight for g in v.groups if g.weight > .01})
    dv = np.array([tuple(v) for v in dv])

    # ---- articulaciones del personaje
    h = H['h']
    J = {}
    def mid_y(z, x=None, r=.03):
        q = V[np.abs(V[:, 2] - z) < r]
        if x is not None:
            q = q[np.abs(q[:, 0] - x) < .07]
        return (np.percentile(q[:, 1], 10) + np.percentile(q[:, 1], 90)) / 2 if len(q) else 0.
    if rig:
        B = {b.name.rsplit('_', 1)[0]: (np.array(rig.matrix_world @ b.matrix_local.translation) - [cx, 0, z0]) * s for b in rig.data.bones}
        J.update(Pelvis=B['spine'], Spine=B['spine.001'], Spine1=B['spine.002'], Spine2=B['spine.003'], Neck=B['spine.004'], Head=B['spine.006'])
        for a in 'LR':
            for k, n in (('shoulder', 'Clavicle'), ('upper_arm', 'UpperArm'), ('forearm', 'Forearm'), ('hand', 'Hand'), ('thigh', 'Thigh'), ('shin', 'Calf'), ('foot', 'Foot'), ('toe', 'Toe0')):
                J[f'{a} {n}'] = B[f'{k}.{a}']
    else:
        yb = mid_y(H['pel'] * h, 0)
        yn = mid_y(H['neck'] * h, 0, .015)
        J['Pelvis'] = np.array([0, yb, H['pel'] * h])
        dn = P['Neck'][2] - P['Pelvis'][2]
        for k in ('Spine', 'Spine1', 'Spine2'):
            u = (P[k][2] - P['Pelvis'][2]) / dn
            J[k] = np.array([0, yb + (yn - yb) * u, (H['pel'] + (H['neck'] - H['pel']) * u) * h])
        J['Neck'] = np.array([0, yn, H['neck'] * h]); J['Head'] = np.array([0, yn - .005, H['head'] * h])
        for a, sg in (('L', 1), ('R', -1)):
            def arm_at(p):
                x, z = p[0] * h * sg, p[1] * h
                q = V[(np.abs(V[:, 0] - x) < .02) & (np.abs(V[:, 2] - z) < .09)]
                return np.array([x, (q[:, 1].min() + q[:, 1].max()) / 2 if len(q) else yn, z])
            J[a + ' UpperArm'] = arm_at(H['sh']); J[a + ' Forearm'] = arm_at(H['el']); J[a + ' Hand'] = arm_at(H['wr'])
            J[a + ' UpperArm'][1] = J[a + ' Forearm'][1]
            J[a + ' Clavicle'] = J['Neck'] * .65 + J[a + ' UpperArm'] * .35 - [0, 0, .02]
            for k, n in (('hip', 'Thigh'), ('kn', 'Calf'), ('an', 'Foot')):
                x, z = H[k][0] * h * sg, H[k][1] * h
                J[f'{a} {n}'] = np.array([x, mid_y(z, x), z])
            J[a + ' Thigh'][1] = yb
            f = J[a + ' Foot']; f[1] = J[a + ' Calf'][1] + .015
            J[a + ' Toe0'] = np.array([f[0], f[1] - .13 * h / 1.7, .015])
    # dedos: acompanan a la mano
    MAIN = {'Pelvis': 'Spine', 'Spine': 'Spine1', 'Spine1': 'Spine2', 'Spine2': 'Neck', 'Neck': 'Head'}
    for a in 'LR':
        MAIN.update({f'{a} Clavicle': f'{a} UpperArm', f'{a} UpperArm': f'{a} Forearm', f'{a} Forearm': f'{a} Hand', f'{a} Thigh': f'{a} Calf', f'{a} Calf': f'{a} Foot', f'{a} Foot': f'{a} Toe0'})
    R, S = {}, {}
    order = [b.name[6:] for b in arm.data.bones]
    for b in order:
        if b in MAIN:
            d0 = P[MAIN[b]] - P[b]; d1 = J[MAIN[b]] - J[b]
            R[b] = np.array(Vector(d0).rotation_difference(Vector(d1)).to_matrix()); S[b] = np.linalg.norm(d1) / np.linalg.norm(d0)
        elif b == 'Head':
            R[b] = np.eye(3); S[b] = 1.0
        else:
            R[b] = R[par[b]]; S[b] = S[par[b]]
            if b not in J:
                J[b] = J[par[b]] + R[b] @ (P[b] - P[par[b]]) * S[b]
    # brazos mas abiertos que en el esqueleto comun: con pollera o ropa suelta las manos se meterian adentro
    up, fo = H.get('open', (0, 0))
    for a, sg in (('L', 1), ('R', -1)):
        for b in order:
            if not b.startswith(a + ' ') or not (up or fo): continue
            g = up if b == a + ' UpperArm' else fo if any(k in b for k in ('Forearm', 'Hand', 'Finger')) else 0
            t = -math.radians(g) * sg; E = np.array([[math.cos(t), 0, math.sin(t)], [0, 1, 0], [-math.sin(t), 0, math.cos(t)]])
            R[b] = R[b] @ E.T
    for a in 'LR':   # el pie conserva su orientacion salvo el giro horizontal
        R[a + ' Toe0'] = np.eye(3)

    # ---- pesos
    n = len(V)
    bi = {b: i for i, b in enumerate(order)}
    W = np.zeros((n, len(order)))
    if rig:
        for i, g in enumerate(GW):
            for k, w in g.items():
                k = k.rsplit('_', 1)[0]
                side = k[-1] if k.endswith(('.L', '.R')) or '.L.' in k or '.R.' in k else ''
                side = 'L' if '.L' in k else 'R' if '.R' in k else ''
                b = k.replace('.L', '').replace('.R', '')
                t = None
                if b in RIGIFY:
                    t = RIGIFY[b]
                else:
                    r = b.split('.')[0]
                    if r in RIGIFY and r != 'spine': t = RIGIFY[r]
                    elif r in ('hand', 'palm', 'thumb', 'f_index', 'f_middle', 'f_ring', 'f_pinky'): t = 'Hand'
                    else: t = 'Head'
                if t in ('Clavicle', 'UpperArm', 'Forearm', 'Hand', 'Thigh', 'Calf', 'Foot', 'Toe0'): t = f'{side} {t}'
                W[i, bi[t]] += w
        lone = W.sum(1) < .01
        W[lone, bi['Pelvis']] = 1           # la espada cuelga del cinturon
    else:
        DW = np.zeros((len(dv), len(order)))
        for i, g in enumerate(dw):
            for k, w in g.items():
                k2 = k
                if 'Finger' in k: k2 = k.split(' ')[0] + ' Hand'
                if k2 in bi: DW[i, bi[k2]] += w
        DW /= np.maximum(DW.sum(1, keepdims=True), 1e-6)
        dp = np.zeros_like(dv)
        for b in order:
            loc = (dv - P[b]) * (S[b] if b != 'Head' else 1.0)
            dp += DW[:, [bi[b]]] * (loc @ R[b].T + J[b])
        kd = KDTree(len(dp))
        for i, p in enumerate(dp): kd.insert(p, i)
        kd.balance()
        for i, p in enumerate(V):
            for _, j, d in kd.find_n(p, 8):
                W[i] += DW[j] / (d * d + 1e-5)
        side = V[:, 0]
        for a, sg in (('L', 1), ('R', -1)):
            leg = [bi[f'{a} {k}'] for k in ('Thigh', 'Calf', 'Foot', 'Toe0')]
            W[np.ix_(side * sg < -.004, leg)] = 0
            ar = [bi[f'{a} {k}'] for k in ('UpperArm', 'Forearm', 'Hand')]
            W[np.ix_(side * sg < H['sh'][0] * h * .62, ar)] = 0
            if H.get('slope'):      # brazos en diagonal: la distancia se mide a la linea hombro-muneca
                p0, p1 = J[a + ' UpperArm'], J[a + ' Hand']; ax = (p1 - p0) / np.linalg.norm(p1 - p0); off = (V - p0) - ((V - p0) @ ax)[:, None] * ax
                W[np.ix_(np.linalg.norm(off, axis=1) > .17, ar)] = 0
            else:
                W[np.ix_(np.abs(V[:, 2] - H['sh'][1] * h) > .17, ar)] = 0
    W[W.sum(1) < 1e-6, bi['Pelvis']] = 1
    W /= W.sum(1, keepdims=True)
    # suavizado sobre la malla soldada
    key = np.unique(np.round(V, 4), axis=0, return_inverse=True)[1].ravel()
    nk = key.max() + 1
    E = np.concatenate([T[:, [0, 1]], T[:, [1, 2]], T[:, [2, 0]]]); E = key[E]
    WK = np.zeros((nk, len(order))); np.add.at(WK, key, W); cnt = np.bincount(key, minlength=nk)[:, None]; WK /= cnt
    deg = np.bincount(np.concatenate([E[:, 0], E[:, 1]]), minlength=nk)[:, None]
    for _ in range(0 if rig else 14):
        q = np.zeros_like(WK); np.add.at(q, E[:, 0], WK[E[:, 1]]); np.add.at(q, E[:, 1], WK[E[:, 0]])
        WK = np.where(deg > 0, WK * .4 + .6 * q / np.maximum(deg, 1), WK)
    W = WK[key]
    # componentes conexas
    lab = np.arange(nk)
    while True:
        m = lab.copy(); np.minimum.at(m, E[:, 0], lab[E[:, 1]]); np.minimum.at(m, E[:, 1], lab[E[:, 0]]); m = m[m]
        if (m == lab).all(): break
        lab = m
    comp = lab[key]
    zone_v = np.zeros(n, int)
    zm = H['mats']
    for t, m in zip(T, M):
        z = zm.get(mats[m].name, NONE) if '*' not in zm else NONE
        zone_v[t] = z
    hair = zone_v == HAIR
    if H['hair'] == 'comp':
        zmax = np.full(nk, -9.); np.maximum.at(zmax, comp, V[:, 2]); zmean = np.bincount(comp, V[:, 2], nk) / np.maximum(np.bincount(comp, minlength=nk), 1)
        hair = (zmax[comp] > .86 * h) & (np.abs(V[:, 0]) < .22 * h)
        rel = V[:, 2] / h
        zone_v = np.where(hair & (rel < 9), HAIR, np.where(rel < .115, SHOES, np.where(rel < .60, BOTTOM, TOP)))
    if not rig:   # pelo largo: la raiz sigue a la cabeza y las puntas al torso
        u = np.clip((V[:, 2] / h - (H['neck'] - .14)) / .16, .35, 1)[:, None]
        w = np.zeros_like(W); w[:, bi['Head']] = 1; w = w * u; w[:, bi['Spine2']] = 1 - u[:, 0]
        low = (V[:, 2] < H['neck'] * h)
        W = np.where(hair[:, None], w, W)
        up = V[:, 2] > (H['head'] + .02) * h
        W[up] = 0; W[up, bi['Head']] = 1
        if name == 'gura':     # cola: sigue a la cadera
            tail = (V[:, 1] > J['Pelvis'][1] + .10) & (V[:, 2] < H['pel'] * h) & ~hair
            tail |= (np.abs(V[:, 0]) < .028 * h) & (V[:, 2] < .38 * h) & (V[:, 1] > J['Pelvis'][1] + .03)
            W[tail] = 0; W[tail, bi['Pelvis']] = 1
            sk = (V[:, 2] > .36 * h) & (V[:, 2] < .56 * h) & ~tail & (zone_v == TOP)
            pel = np.zeros(len(order)); pel[bi['Pelvis']] = 1
            W[sk] = W[sk] * .55 + pel * .45
    if H.get('suelto'):      # pelo largo suelto pegado a la ropa en una sola malla: lo que queda lejos del brazo no lo sigue; de la nuca para arriba va con la cabeza
        lejos = np.ones(n, bool)
        for a in 'LR':
            for p0, p1 in ((J[a + ' UpperArm'], J[a + ' Forearm']), (J[a + ' Forearm'], J[a + ' Hand'] + (J[a + ' Hand'] - J[a + ' Forearm']) * .5)):
                q = p1 - p0; u = np.clip(((V - p0) @ q) / (q @ q), 0, 1)[:, None]
                lejos &= np.linalg.norm(V - p0 - u * q, axis=1) > H['suelto'] * h
        cuello = np.linalg.norm(V[:, :2] - J['Neck'][:2], axis=1) > .045 * h
        m = lejos & cuello & (V[:, 2] > H['pel'] * h) & ((V[:, 1] > J['Neck'][1] + .035 * h) | (V[:, 2] > (H['neck'] - .02) * h))
        u = np.clip((V[:, 2] / h - (H['neck'] - .10)) / .13, 0, 1)[:, None]; u = u * u * (3 - 2 * u)
        w = np.zeros_like(W); w[:, bi['Head']] = u[:, 0]; w[:, bi['Spine2']] = 1 - u[:, 0]
        W = np.where(m[:, None], w, W)
    if name == 'frieren':
        part = np.zeros(n, int); nm = [m.name for m in mats]
        for t, m in zip(T, M): part[t] = m
        one = lambda b: np.eye(len(order))[bi[b]]
        is_ = lambda *k: np.isin(part, [nm.index(x) for x in k if x in nm])
        W[is_('baston', 'baston_rojo')] = one('Spine2')
        # pollera: cuelga de la cadera y acompana a cada muslo de a poco hacia el ruedo
        sk = is_('vestido') & (V[:, 2] < .985) & (np.abs(V[:, 0]) < .235)
        dn = np.clip((.97 - V[:, 2]) / .45, 0, 1); lr = np.clip(.5 + V[:, 0] / .16, 0, 1)
        g = (dn ** .8 * .92)[:, None]; q = one('Pelvis') * (1 - g) + g * (lr[:, None] * one('L Thigh') + (1 - lr[:, None]) * one('R Thigh'))
        W = np.where(sk[:, None], q, W)
        # capa: sigue al torso y cede un poco con los brazos
        cp = is_('capa', 'capa_gema'); W[cp] = W[cp] * .45 + .55 * one('Spine2')
        hd = is_('piel') & (np.abs(V[:, 0]) > .40)
        for a, sg in (('L', 1), ('R', -1)): W[hd & (V[:, 0] * sg > .475)] = one(a + ' Hand')
    # solo 4 influencias
    idx = np.argsort(-W, 1)[:, 4:]
    np.put_along_axis(W, idx, 0, 1); W[W < .02] = 0; W /= W.sum(1, keepdims=True)

    # ---- a la pose de reposo del esqueleto comun, con los largos propios
    Q = {}
    for b in order:
        p = par[b]
        Q[b] = J[b].copy() if p is None else Q[p] + R[p].T @ (J[b] - J[p])
    # los pies quedan apoyados
    X = np.zeros_like(V)
    for b in order:
        X += W[:, [bi[b]]] * ((V - J[b]) @ R[b] + Q[b])
    lift = X[:, 2].min(); X[:, 2] -= lift
    for b in order: Q[b] = Q[b] - [0, 0, lift]
    print('piso', lift, 'cadera', Q['Pelvis'], 'mano', Q['L Hand'])

    # ---- atlas
    from PIL import Image
    used = sorted(set(M.tolist())); tex = {}
    flat = {}
    for m in used:
        mt = mats[m]; im = None; col = (.8, .8, .8)
        f = H.get('tex', {}).get(mt.name)
        if f:
            for base_ in (texdir, os.path.join(os.path.dirname(os.path.dirname(path)), 'Textures')):
                if os.path.exists(os.path.join(base_, f)): im = Image.open(os.path.join(base_, f)).convert('RGBA'); break
        elif mt.use_nodes:
            imgs = [nd for nd in mt.node_tree.nodes if nd.type == 'TEX_IMAGE' and nd.image]
            pick = None
            for nd in imgs:
                for l in nd.outputs[0].links:
                    if l.to_socket.name in ('Base Color', 'Color', 'Emission Color', 'A', 'B', 'Emission'): pick = pick or nd.image
            if pick:
                im = pick
                a = np.array(im.pixels[:], np.float32).reshape(im.size[1], im.size[0], 4)[::-1]
                im = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8), 'RGBA')
            else:
                col = GLTF_COL.get(mt.name, col)
        if im is None:
            c = [int(255 * (12.92 * x if x < .0031308 else 1.055 * x ** (1 / 2.4) - .055)) for x in col]
            flat[m] = tuple(c); print('  color', mt.name, c)
        else:
            tex[m] = im; print('  textura', mt.name, im.size)
    k = len(tex); g = 1 if k <= 1 else 2 if k <= 4 else 3
    N = 2048; c = N // g
    atlas = np.zeros((N, N, 4), np.uint8); rect = {}
    import colorsys
    cells = [(i % g, i // g) for i in range(max(g * g, len(tex)))]
    strip = 32 if flat else 0
    for i, m in enumerate(tex):
        x, y = cells[i]; size = c - strip
        if 'rects' in H: x, y, size = H['rects'][mats[m].name]; c = 1
        im = np.array(tex[m].convert('RGB').resize((size, size), Image.LANCZOS))
        al = np.full((size, size), 255, np.uint8)
        z = zm.get(mats[m].name, NONE) if '*' not in zm else TOP
        if 'hue' in H and z == TOP:
            hsv = np.array(Image.fromarray(im).convert('HSV')).astype(float) / 255
            lo, hi = H['hue']; hh = hsv[..., 0]
            inside = (hh > lo) & (hh < hi) if lo < hi else (hh > lo) | (hh < hi)
            sat = np.clip((hsv[..., 1] - (.62 if name == 'scarlet' else .22)) / .15, 0, 1)
            al = (np.where(inside, sat, 0) * 255).astype(np.uint8)
        elif mats[m].name in H.get('white', []):      # solo la tela blanca acepta tinte; ribetes y rayas quedan
            hsv = np.array(Image.fromarray(im).convert('HSV')).astype(float) / 255
            al = (np.clip((.30 - hsv[..., 1]) / .12, 0, 1) * np.clip((hsv[..., 2] - .45) / .2, 0, 1) * 255).astype(np.uint8)
        elif z in (NONE, SKIN): al[:] = 0
        atlas[y * c:y * c + size, x * c:x * c + size] = np.dstack([im, al]); rect[m] = (x * c, y * c, size)
    for i, m in enumerate(flat):
        x0 = (i % (N // 32)) * 32; y0 = N - 32
        z = zm.get(mats[m].name, NONE)
        atlas[y0:y0 + 32, x0:x0 + 32] = (*flat[m], 0 if z in (NONE, SKIN) else 255); rect[m] = (x0 + 16, y0 + 16, 0)
    Image.fromarray(atlas, 'RGBA').save(f'{out}/{name}_c.png', optimize=True)
    # tono medio de cada zona, para que el tinte conserve sombras
    ref = {}
    lin = lambda a: np.where(a < .04045, a / 12.92, ((a + .055) / 1.055) ** 2.4)
    acc = {z: [] for z in range(6)}
    NUV = np.zeros_like(UV)
    for i in range(len(T)):
        x, y, sz = rect[M[i]]
        for j in range(3):
            u, v = UV[i, j]; u = u % 1 if u < 0 or u > 1 else u; v = v % 1 if v < 0 or v > 1 else v
            NUV[i, j] = ((x + u * (sz - 1) + .5) / N, 1 - (y + (1 - v) * (sz - 1) + .5) / N) if sz else ((x) / N, 1 - y / N)
        q = NUV[i].mean(0); px = atlas[min(int((1 - q[1]) * N), N - 1), min(int(q[0] * N), N - 1)]
        if px[3] > 128: acc[zone_v[T[i, 0]]].append(px[:3])
    for z, a in acc.items():
        if len(a) > 20: ref[z] = [float(x) for x in lin(np.array(a) / 255.).mean(0)]
    print('zonas', {z: [round(x, 3) for x in r] for z, r in ref.items()})

    # ---- armazon nuevo
    bpy.ops.object.select_all(action='DESELECT')
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode='EDIT')
    inv = arm.matrix_world.inverted()
    for b in arm.data.edit_bones: b.use_connect = False
    mt4 = {b.name: b.matrix.copy() for b in arm.data.edit_bones}
    for b in arm.data.edit_bones:
        m = mt4[b.name]; m.translation = inv @ Vector(Q[b.name[6:]]); b.matrix = m
    bpy.ops.object.mode_set(mode='OBJECT')
    extra = H.get('extra', [])
    parts = H.get('parts') or {'Extra': extra}
    who = np.array(['Body'] * len(M), object)
    for tag, pre in parts.items():
        who[[any(mats[m].name.startswith(e) for e in pre) for m in M]] = tag
    ex = who == 'Extra'
    low = H.get('low', {})
    objs = []
    for tag, sel in ((t, who == t) for t in ['Body'] + list(parts)):
        if not sel.any(): continue
        for lod in (0, 1):
            tt = T[sel]; uu = NUV[sel]; u_, invx = np.unique(tt, return_inverse=True); invx = invx.reshape(tt.shape)
            me = bpy.data.meshes.new(f'{tag}_LOD{lod}'); me.from_pydata(X[u_].tolist(), [], invx.tolist())
            uvl = me.uv_layers.new(name='UVMap'); uvl.data.foreach_set('uv', uu.reshape(-1))
            ca = me.color_attributes.new(name='Col', type='FLOAT_COLOR', domain='CORNER')
            cc = np.zeros((len(tt) * 3, 4)); cc[:, 0] = zone_v[tt.reshape(-1)] / 8.0; cc[:, 3] = 1; ca.data.foreach_set('color', cc.reshape(-1))
            me.color_attributes.active_color = ca; me.color_attributes.render_color_index = 0
            o = bpy.data.objects.new(f'{tag}_LOD{lod}', me); bpy.context.scene.collection.objects.link(o)
            for b in order: o.vertex_groups.new(name='Bip01 ' + b)
            for i, v in enumerate(u_):
                for k_ in np.nonzero(W[v])[0]: o.vertex_groups[int(k_)].add([i], float(W[v, k_]), 'REPLACE')
            bpy.context.view_layer.objects.active = o; o.select_set(True)
            if True:
                bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.remove_doubles(threshold=.00005); bpy.ops.object.mode_set(mode='OBJECT')
            want = (H['tris'] if tag == 'Body' or low else 2500) if lod == 0 else low.get(tag, 3800 if tag == 'Body' else 400)
            if len(me.polygons) > want:
                md = o.modifiers.new('d', 'DECIMATE'); md.ratio = want / len(me.polygons); bpy.ops.object.modifier_apply(modifier='d')
            for p in me.polygons: p.use_smooth = True
            mt = bpy.data.materials.get('P_hero') or bpy.data.materials.new('P_hero'); me.materials.clear(); me.materials.append(mt)
            md = o.modifiers.new('Armature', 'ARMATURE'); md.object = arm; o.parent = arm
            o.select_set(False); objs.append(o); print(' ', o.name, len(me.polygons))
    for o in list(bpy.data.objects):
        if o not in objs and o != arm: bpy.data.objects.remove(o)
    arm.name = 'Skel'
    for o in objs:
        o.name = o.name.split('.')[0]; o.data.name = o.name; o.data.validate()
    bpy.ops.export_scene.gltf(filepath=f'{out}/{name}.glb', export_format='GLB', export_animations=False, export_yup=True, export_skins=True, export_all_influences=False, export_materials='EXPORT', export_vertex_color='ACTIVE', export_tangents=False, export_def_bones=False)
    face = X[(X[:, 2] > Q['Head'][2] + .05) & (np.abs(X[:, 0]) < .03)]
    eye = Q['Head'][2] + (h - J['Head'][2]) * .42
    f = face[np.abs(face[:, 2] - eye) < .02]
    json.dump({'sex': H['sex'], 'ref': ref, 'eye_z': float(eye), 'eye_y': float(f[:, 1].min() if len(f) else -.1), 'extra': bool(ex.any()), 'height': h, 'top': float(X[:, 2].max())}, open(f'{out}/{name}.json', 'w'))
    print('OK', name)


main()
