#!/usr/bin/env python3
"""Convierte el "Generic passenger car pack" (FBX + texturas) en vehiculos del juego recoloreables.
Uso: python3 tools/import_pack.py <carpeta con source/fab.fbx y textures/>
Atlas por auto (RGBA): R luminancia, G metal, B brillo, A mascara de pintura. TEXCOORD_1.x = codigo: 0 cuerpo, 1 vidrio, 2 faro, 3 stop, 4 giro, 5 marcha atras, 6 cartel."""
import bpy, sys, os, json, math, re
import numpy as np
from PIL import Image
from mathutils import Vector, Matrix
SRC = sys.argv[1]; ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + '/'
T = SRC + '/textures/'
P = lambda *a, **k: dict(zip(('id', 'name', 'brand', 'year', 'desc', 'paint', 'kw', 'mass', 'top', 'z100', 'drive', 'grip', 'brake'), a), **k)
CARS = {
    'Sedan Body': ('SedanYellow', 'Sedan', 'Wheel_A', [P('aurora_sedan', 'Aurora 2.0', 'Aurora', 2038, 'Sedán familiar: cómodo, noble y barato de mantener.', '#7D8A99', 125, 1480, 215, 8.4, 2, .98, 9.6), P('taxi_neo', 'Aurora Taxi', 'Aurora', 2038, 'Unidad de RadioTaxi Neón.', '#D9A016', 110, 1520, 195, 9.6, 2, .97, 9.6, taxi=True)]),
    'Compact Body': ('CompactBlue', 'Compact', 'wheel_C', [P('nimbo_hatch', 'Nimbo City', 'Nimbo', 2036, 'Chico, económico y fácil de estacionar. El primer auto de media ciudad.', '#1C8FA8', 62, 960, 168, 13.2, 2, .94, 9.0)]),
    'Hatchback Body': ('HatchbackYellow', 'Hatchback', 'wheel_B', [P('brisa_hatch', 'Brisa RS', 'Nimbo', 2039, 'Compacto deportivo: liviano, ágil y divertido.', '#C99A08', 147, 1290, 232, 6.9, 2, 1.04, 10.2)]),
    'Coupe Body': ('CoupeBlue', 'Coupe', 'wheel_1', [P('centella_coupe', 'Centella V8', 'Halcón', 1991, 'Cupé de tracción trasera de otra época: mucho motor y poca electrónica.', '#123C9E', 228, 1540, 248, 6.1, 0, 1.0, 9.4)]),
    'minivan body': ('MinivanRed', 'Minivan', 'wheel_D', [P('nido_van', 'Nido 7', 'Aurora', 2035, 'Monovolumen de siete plazas con baúl enorme.', '#5A1016', 118, 1820, 188, 11.0, 2, .93, 9.0)]),
    'Offroad Body': ('OffroadGreen', 'Offroad', 'wheel_G', [P('duna_4x4', 'Duna 4x4', 'Kodiak', 2037, 'Doble tracción para sierra, barro y playa.', '#4C6614', 150, 1850, 178, 10.2, 1, .98, 9.0)]),
    'Pickup Body': ('PickupGreen', 'Pickup', 'wheel_E', [P('pampa_pickup', 'Pampa 3.0', 'Kodiak', 2037, 'Pickup de trabajo doble cabina.', '#14532D', 170, 2150, 186, 9.8, 1, .95, 9.0)]),
    'Sport body': ('SportRed', 'Sport', 'wheel_H', [P('rayo_gt', 'Rayo GT', 'Centella', 2041, 'Superdeportivo de motor central homologado para la calle.', '#B0100C', 405, 1390, 322, 3.5, 0, 1.18, 12.4)]),
    'SUV Body': ('SUVBlack', 'SUV', 'wheel_E', [P('kodiak_suv', 'Kodiak XL', 'Kodiak', 2040, 'SUV grande de lujo con tracción integral.', '#15171A', 240, 2280, 214, 7.4, 1, .98, 9.6)]),
    'Wagon Body': ('WagonBlue', 'Wagon', 'Wheel_A', [P('aurora_wagon', 'Aurora Rural', 'Aurora', 2036, 'Familiar rápido con el baúl más grande de su clase.', '#4F7B86', 160, 1610, 226, 7.9, 1, 1.0, 9.8)]),
}
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.fbx(filepath=SRC + '/source/fab.fbx')
WH = [o for o in bpy.data.objects if o.type == 'MESH' and o.name.lower().startswith('wheel')]
lights = np.asarray(Image.open(T + 'lights.jpg').convert('RGB')).astype(float) / 255
L = lambda f, s: np.asarray(Image.open(T + f).convert('RGB').resize((s, s), Image.LANCZOS)).astype(float) / 255


def atlas(tex, base, wheel, out):
    a = np.zeros((1024, 1536, 4))
    d = L(tex + '.png', 1024); me = L(base + '_Metallic.png', 1024)[..., 0]; gl = L(base + '_Glossiness.png', 1024)[..., 0]
    mask = np.clip((.18 - me) / .08, 0, 1) * np.clip((gl - .72) / .06, 0, 1)
    lum = d.max(-1); sat = lum - d.min(-1)
    if sat[mask > .5].mean() > .12: mask *= np.clip(sat / np.maximum(lum, .02) / .3, 0, 1)
    if mask.mean() < .25: mask = np.clip((sat / np.maximum(lum, .02) - .35) / .2, 0, 1) * (lum > .03)   # sin mapa util: por saturacion
    ref = np.percentile(lum[mask > .5], 97)
    r = np.where(mask > .5, np.clip(lum / ref, 0, 1), lum)
    a[:, :1024] = np.dstack([r, me, gl, mask])
    w = L(wheel + '_Diffuse.png', 512).max(-1); a[:512, 1024:] = np.dstack([w, L(wheel + '_Metallic.png', 512)[..., 0], L(wheel + '_Glossiness.png', 512)[..., 0], np.zeros((512, 512))])
    li = np.asarray(Image.open(T + 'lights.jpg').convert('L').resize((512, 512), Image.LANCZOS)).astype(float) / 255
    a[512:, 1024:] = np.dstack([li, np.zeros_like(li), np.ones_like(li) * .9, np.zeros_like(li)])
    Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8), 'RGBA').save(out)


def faces(o, M, kind):
    """-> lista de (puntos, normales, uv, codigo)"""
    me = o.data; uv = me.uv_layers[0].data; N = M.to_3x3().inverted().transposed(); out = []; nrm = me.corner_normals
    names = [m.name for m in me.materials]
    for p in me.polygons:
        n = names[p.material_index] if kind == 'body' else 'Wheel'
        ps = [M @ me.vertices[v].co for v in p.vertices]; us = [uv[l].uv for l in p.loop_indices]; code = 0
        wrap = lambda u: (u[0] - math.floor(np.mean([q[0] for q in us])), u[1] - math.floor(np.mean([q[1] for q in us])))
        us = [wrap(u) for u in us]
        cx = np.mean([u[0] for u in us]); cy = np.mean([u[1] for u in us])
        if n.startswith('Optics'):
            c = lights[int((1 - cy) % 1 * (lights.shape[0] - 1)), int(cx % 1 * (lights.shape[1] - 1))]; front = np.mean([q.y for q in ps]) > 0
            code = 3 if c[0] > .25 and c[1] < c[0] * .35 else 4 if c[0] > .4 and c[2] < c[0] * .35 else (2 if front else 5)
            us = [(2 / 3 + u[0] / 3, u[1] * .5) for u in us]
        elif n.startswith('Glass'): code = 1
        elif n.startswith('Whee'): us = [(2 / 3 + u[0] / 3, .5 + u[1] * .5) for u in us]
        else: us = [(u[0] * 2 / 3, u[1]) for u in us]
        out.append((ps, [(N @ nrm[l].vector).normalized() for l in p.loop_indices], us, code))
    return out


def build(name, fs, mats):
    v, f, uv, c, no, mi = [], [], [], [], [], []
    for ps, ns, us, code in fs:
        b = len(v); v += [tuple(q) for q in ps]; f.append(range(b, b + len(ps))); uv += us; c += [code] * len(ps); no += [tuple(q) for q in ns]; mi.append(1 if code == 1 and len(mats) > 1 else 0)
    me = bpy.data.meshes.new(name); me.from_pydata(v, [], [list(x) for x in f])
    for m in mats: me.materials.append(M(m))
    a = me.uv_layers.new(name='UVMap'); b = me.uv_layers.new(name='code')
    a.data.foreach_set('uv', np.array(uv, float).ravel()); b.data.foreach_set('uv', np.array([(x, 0) for x in c], float).ravel())
    me.polygons.foreach_set('material_index', mi); me.polygons.foreach_set('use_smooth', [True] * len(f)); me.normals_split_custom_set(no)
    import bmesh; bm = bmesh.new(); bm.from_mesh(me); bm.free()
    o = bpy.data.objects.new(name, me); return o


def M(n): return bpy.data.materials.get(n) or bpy.data.materials.new(n)


def export(objs, path):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: bpy.context.scene.collection.objects.link(o); o.select_set(True)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=path, use_selection=True, export_format='GLB', export_yup=True, export_materials='EXPORT', export_animations=False, export_tangents=False)
    for o in objs: bpy.context.scene.collection.objects.unlink(o)


traffic, info = [], json.load(open(ROOT + 'assets/models/traffic.json'))
TPL = open(ROOT + 'vehicles/volta_ev/vehicle.tres').read()
for bn, (tex, base, wt, defs) in CARS.items():
    b = bpy.data.objects[bn]
    near = sorted(WH, key=lambda w: (w.matrix_world.translation - b.matrix_world.translation).length)[:4]
    M0 = b.matrix_world.copy(); inv = M0.inverted(); pos = [inv @ w.matrix_world.translation for w in near]
    # Eje longitudinal: direccion entre los dos pares de ruedas mas separados
    d = max(((pos[i] - pos[j]) for i in range(4) for j in range(4)), key=lambda q: q.length)
    pair = sorted(range(1, 4), key=lambda i: (pos[i] - pos[0]).length); ax = (pos[pair[1]] - pos[0]); ax.z = 0; ax.normalize()
    if bn == 'Coupe Body':   # viene girado: el lado de las opticas rojas es la cola
        k = [i for i, m in enumerate(b.data.materials) if m.name.startswith('Optics')][0]; s = 0
        for p in b.data.polygons:
            if p.material_index == k:
                u = np.mean([b.data.uv_layers[0].data[l].uv for l in p.loop_indices], 0); c = lights[int((1 - u[1]) % 1 * (lights.shape[0] - 1)), int(u[0] % 1 * (lights.shape[1] - 1))]
                if c[0] > .25 and c[1] < c[0] * .35: s += 1 if p.center.dot(ax) > 0 else -1
        front = -ax if s > 0 else ax
    else: front = Vector((0, -1, 0))
    rot = Matrix.Rotation(math.atan2(front.x, front.y), 4, 'Z')   # frente -> +Y (que exporta como -Z)
    sc = Matrix.Scale(M0.to_scale().x, 4); A = rot @ sc
    pp = [A @ q for q in pos]; mid = sum((q.y for q in pp)) / 4; off = Matrix.Translation((0, -mid * .0, 0)); A = off @ A
    pp = [A @ q for q in pos]
    body = faces(b, A, 'body'); co = np.array([q for f in body for q in f[0]]); low = co[:, 2].min()
    order = sorted(range(4), key=lambda i: (-(pp[i].y > 0), pp[i].x)); order = [min(range(4), key=lambda i: abs(pp[i].x - sx * 9) + (0 if (pp[i].y > 0) == fr else 99)) for fr in (True, False) for sx in (-1, 1)]
    wheels = []
    for k, i in enumerate(order):
        w = near[i]; WM = A @ inv @ w.matrix_world; fs = faces(w, WM, 'wheel'); q = np.array([x for f in fs for x in f[0]]); c = (q.min(0) + q.max(0)) / 2
        wheels.append((fs, c, (q[:, 2].max() - q[:, 2].min()) / 2))
    W = float(np.percentile(np.abs(co[:, 0]), 90) * 2); H = float(co[:, 2].max()); y0, y1 = float(co[:, 1].min()), float(co[:, 1].max()); Ln = y1 - y0
    hp = [np.mean(np.array(f[0]), 0) for f in body if f[3] == 2]; hl = np.mean([(abs(q[0]), q[1], q[2]) for q in hp], 0) if hp else (W * .36, y1 - .1, .65)
    for D in defs:
        vid = D['id']; folder = ROOT + 'vehicles/' + vid + '/'; os.makedirs(folder, exist_ok=True)
        atlas(tex, base, wt, folder + 'atlas.png'); fs = list(body)
        if D.get('taxi'):
            x, y, z, h = .30, .11, H - .01, .15; y += 0; cy = float(np.mean([y0, y1])) - .1
            v = [Vector((sx * x, cy + sy * y, z + sz * h)) for sx in (-1, 1) for sy in (-1, 1) for sz in (0, 1)]
            for q in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (1, 5, 7, 3)): n = (v[q[1]] - v[q[0]]).cross(v[q[2]] - v[q[0]]).normalized(); fs.append(([v[i] for i in q], [n] * 4, [(.9, .2)] * 4, 6))
        obs = [build('body', fs, ['LR_pack', 'LR_glass'])]
        for t, (wf, c, r) in zip(('fl', 'fr', 'rl', 'rr'), wheels): obs.append(build('wheel_' + t, wf, ['LR_pack']))
        export(obs, folder + 'model.glb')
        traffic.append(build(vid + '_T', fs + [f for w in wheels for f in w[0]], ['W_pack_' + vid]))
        ws = [w[1] for w in wheels]; rf, rr = wheels[0][2], wheels[2][2]
        info[vid] = dict(L=Ln, W=W, H=H, r=rf, wheels=[[float(c[0]), float(c[2]), float(-c[1])] for c in ws], pack=True)
        col = [int(D['paint'][i:i + 2], 16) / 255 for i in (1, 3, 5)]; mt = (D['top'] * 1.02 / 3.6)
        S = dict(id=f'"{vid}"', model_path=f'"res://vehicles/{vid}/model.glb"', category='"civil"' if not D.get('taxi') else '"work"', half_track_f=f'{abs(ws[0][0]):.3f}', half_track_r=f'{abs(ws[2][0]):.3f}', axle_f=f'{-ws[0][1]:.3f}', axle_r=f'{-ws[2][1]:.3f}', radius_f=f'{rf:.3f}', radius_r=f'{rr:.3f}', size=f'Vector3({W:.2f}, {H:.2f}, {Ln:.2f})',
                 display_name=f'"{D["name"]}"', brand=f'"{D["brand"]}"', year=D['year'], description=f'"{D["desc"]}"', default_paint='Color(%.4f, %.4f, %.4f, 1)' % tuple(col), mass=D['mass'], cg_height=f'{.36 * H:.2f}', weight_front=.45 if vid == 'rayo_gt' else .54, power_kw=D['kw'], power_rpm=5800, torque_nm=round(D['kw'] * 1.95), torque_rpm=2600, idle_rpm=800, redline=6600 if D['kw'] < 300 else 8200,
                 gears='PackedFloat32Array(3.6, 2.1, 1.45, 1.1, 0.86, 0.7)', final_drive=f'{(6500 if D["kw"] < 300 else 8000) * 2 * math.pi / 60 * rr / mt / .7:.3f}', shift_time=.16 if D['kw'] < 300 else .07, top_speed_kmh=D['top'], zero_to_100=D['z100'], drive=D['drive'], grip=D['grip'], brake_decel=D['brake'], spring_hz=2.3 if D['kw'] > 300 else 1.75, downforce=1.4 if D['kw'] > 300 else .3,
                 engine_voice='"v8"' if D['kw'] > 200 else '"i6"', engine_pitch=1.0 if D['kw'] > 200 else 1.08, cockpit_camera=f'Vector3(-0.36, {H * .79:.2f}, 0.1)', hood_camera=f'Vector3(0, {H * .8:.2f}, {-(y1 * .55):.2f})', bumper_camera=f'Vector3(0, 0.6, {-(y1 + .04):.2f})', headlights='Vector3(%.2f, %.2f, %.2f)' % (hl[0], hl[2], -y1 + .06), exhausts=f'PackedVector3Array(-0.5, 0.3, {-y0 - .04:.2f})', has_interior='false')
        t = TPL
        for k, v in S.items(): t, n = re.subn(rf'(?m)^{k} = .*$', lambda m: f'{k} = {v}', t); t = t if n else t.rstrip() + f'\n{k} = {v}\n'
        open(folder + 'vehicle.tres', 'w').write(t); print('OK', vid, 'L%.2f W%.2f H%.2f' % (Ln, W, H), 'ruedas', [round(float(x), 2) for x in (ws[0][0], ws[0][1], ws[2][1], rf, rr)], 'luces', np.round(hl, 2), 'caras', len(fs))
export(traffic, ROOT + 'tools/models/fuente/traffic_pack.glb'); json.dump(info, open(ROOT + 'assets/models/traffic.json', 'w'), default=float)
