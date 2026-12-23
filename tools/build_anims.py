#!/usr/bin/env python3
"""Hornea la captura de movimiento Rocketbox (MIT) sobre el esqueleto reducido de los personajes.

    python3 tools/build_anims.py <fuente> <salida.glb> m|f
"""
import bpy, sys, glob, re
from mathutils import Matrix, Quaternion, Vector
sys.path.insert(0, __file__.rsplit('/', 1)[0])
SRC, OUT, SEX = sys.argv[1:4]
AV = {'m': 'Male_Adult_09', 'f': 'Female_Adult_08'}[SEX]
#  nombre -> (clip, inicio, fin en cuadros, 0 = entero, bucle)
CLIPS = {
    'idle': ('idle_neutral_01', 0, 240), 'idle2': ('idle_look_around_01', 0, 200), 'wait': ('idle_waiting_01', 0, 200), 'yawn': ('idle_yawn_01', 0, 0),
    'walk': ('walk_neutral_01', 0, 0), 'walk_slow': ('walk_slow_01', 0, 0), 'walk_fast': ('walk_fast_01', 0, 0), 'stroll': ('walk_stroll_01', 0, 0), 'hurt': ('walk_bruised', 0, 0),
    'run': ('run_neutral_01', 0, 0), 'run_slow': ('run_slow_01', 0, 0), 'sprint': ('run_fast_01', 0, 0),
    'crouch': ('crouch_idle', 0, 150), 'sit': ('sit_chair_idle_neutral_01', 0, 180), 'sit_relax': ('sit_chair_idle_relaxed_01', 0, 180), 'sit_table': ('sit_table_idle_neutral_01', 0, 180),
    'sit_down': ('sit_down_chair_01', 0, 0), 'stand_up': ('sit_stand_up_chair_01', 0, 0), 'talk': ('gestic_talk_neutral_01', 0, 200), 'talk2': ('gestic_talk_relaxed_01', 0, 200), 'listen': ('gestic_listen_accept_01', 0, 150),
    'wave': ('wave_01', 0, 0), 'phone': ('cell_phone_textmessage', 0, 180), 'call': ('cell_phone_talk_01', 0, 180), 'drink': ('drink_drinking', 0, 0), 'work': ('work_table', 0, 200), 'work_mid': ('work_mid', 0, 200),
    'dance': ('dancing_cool', 0, 600), 'dance2': ('dancing_neutral', 0, 600), 'clap': ('claphands_01', 0, 90), 'hold': ('hold_bag_idle', 0, 90), 'photo': ('take_picture', 0, 0),
    # bailes enteros y gestos (sin cortar: duran lo que dura la toma)
    'dance3': ('dancing_affective', 0, 600), 'dance4': ('dancing_silly', 0, 600), 'dance5': ('dancing_aggressive', 0, 600),
    'cheer': ('cheer_01', 0, 0), 'cheer2': ('cheer_03', 0, 0), 'laugh': ('gestic_laugh_loud', 0, 0), 'shrug': ('gestic_shrug_01', 0, 0), 'think': ('gestic_thoughtful_01', 0, 0),
    'warmup': ('idle_stretch_arms_01', 0, 0), 'knock': ('knock_door', 0, 0), 'groove': ('headphones_idle', 0, 240), 'tale': ('gestic_talk_excited_01', 0, 200), 'umbrella': ('umbrella_idle_01', 0, 150), 'news': ('newspaper_hand_idle', 0, 150),
}
CYCLE = {'walk', 'walk_slow', 'walk_fast', 'stroll', 'hurt', 'run', 'run_slow', 'sprint'}


def load(p):
    old = set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=p)
    new = [o for o in bpy.data.objects if o not in old]
    return [o for o in new if o.type == 'ARMATURE'][0], new


bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=f'{OUT.rsplit("/", 1)[0]}/{AV}.glb')
arm = [o for o in bpy.data.objects if o.type == 'ARMATURE'][0]
for o in list(bpy.data.objects):
    if o.type != 'ARMATURE':
        bpy.data.objects.remove(o)
bones = [b.name for b in arm.data.bones]
sc = bpy.context.scene
sc.render.fps = 30
arm.animation_data_create()
# pose de reposo del FBX original (ejes 3ds Max) para pasar a los ejes del GLB
ref, extra = load(glob.glob(f'{SRC}/*__{AV}__Export__{AV}.fbx')[0])
rest_src = {b.name: (ref.matrix_world @ b.matrix_local).to_quaternion() for b in ref.data.bones}
rest_dst = {b.name: b.matrix_local.to_quaternion() for b in arm.data.bones}
off = {n: rest_src[n].inverted() @ rest_dst[n] for n in bones}
pel_src = (ref.matrix_world @ ref.data.bones['Bip01 Pelvis'].matrix_local).to_translation()
for o in extra:
    bpy.data.objects.remove(o)
order = [b.name for b in arm.data.bones]
report = {}
for name, (clip, a, b) in CLIPS.items():
    c = [f for f in glob.glob(f'{SRC}/Animations__*__{SEX}_{clip}*.max.fbx') if re.search(rf'__{SEX}_{clip}(_01)?\.max', f)]
    if not c:
        c = [f for f in glob.glob(f'{SRC}/Animations__*__*_{clip}*.max.fbx') if re.search(rf'__[mf]_{clip}(_01)?\.max', f)]
    if not c:
        print('FALTA', name); continue
    src, extra = load(c[0])
    f0, f1 = [int(x) for x in src.animation_data.action.frame_range]
    if b and f1 - f0 > b:
        f1 = f0 + b
    step = 1 if name in CYCLE else 2
    frames = list(range(f0, f1 + 1, step))
    data = []
    for f in frames:
        sc.frame_set(f)
        w = src.matrix_world
        data.append(({n: ((w @ src.pose.bones[n].matrix).to_quaternion() @ off[n]).normalized() for n in bones if n in src.pose.bones},
                     (w @ src.pose.bones['Bip01 Pelvis'].matrix).to_translation()))
    for o in extra:
        bpy.data.objects.remove(o)
    p0, p1 = data[0][1], data[-1][1]
    dur = (frames[-1] - frames[0]) / 30
    vel = (p1 - p0) / dur if name in CYCLE else Vector()
    # rumbo: el avance del ciclo se alinea con -Y
    yaw = Quaternion()
    if name in CYCLE:
        import math
        d = Vector((vel.x, vel.y))
        yaw = Quaternion((0, 0, 1), -math.pi / 2 - math.atan2(d.y, d.x))
        report[name] = round(d.length, 3)
    n = len(frames)
    if name not in CYCLE and name not in ('yawn', 'sit_down', 'stand_up', 'wave', 'drink', 'photo', 'cheer', 'cheer2', 'laugh', 'shrug', 'think', 'warmup', 'knock') and n > 24:
        k = 10                                    # cierre de bucle: funde el final con el principio
        for i in range(k + 1):
            t = i / k
            t = t * t * (3 - 2 * t)
            q, p = data[n - 1 - k + i]
            q0, pp = data[0]
            data[n - 1 - k + i] = ({b_: q[b_].slerp(q0[b_], t) for b_ in q}, p.lerp(pp, t))
    act = bpy.data.actions.new(name)
    arm.animation_data.action = act
    last = {}
    for i, (q, p) in enumerate(data):
        fr = 1 + i * step
        world = {}
        t = i * step / 30
        pos = p - vel * t
        if name in CYCLE:
            pos = yaw @ (pos - Vector((p0.x, p0.y, 0)))
        for bn in order:
            pb = arm.pose.bones[bn]
            g = yaw @ q[bn] if bn in q else None
            par = pb.parent
            lr = (par.bone.matrix_local.inverted() @ pb.bone.matrix_local).to_quaternion() if par else pb.bone.matrix_local.to_quaternion()
            base = (world[par.name] @ lr) if par else lr
            if g is None:
                g = base
            world[bn] = g
            r = (base.inverted() @ g).normalized()
            if bn in last and last[bn].dot(r) < 0:
                r.negate()
            last[bn] = r.copy()
            pb.rotation_mode = 'QUATERNION'
            pb.rotation_quaternion = r
            pb.keyframe_insert('rotation_quaternion', frame=fr)
            if bn == 'Bip01 Pelvis':
                h = pb.bone.matrix_local
                pb.location = h.to_quaternion().inverted() @ (pos - h.to_translation())
                pb.keyframe_insert('location', frame=fr)
    tr = arm.animation_data.nla_tracks.new()
    tr.name = name
    tr.strips.new(name, 1, act)
    tr.mute = True
    arm.animation_data.action = None
    print(name, n, 'cuadros', c[0].rsplit('__', 1)[1])
for pb in arm.pose.bones:
    pb.rotation_quaternion = (1, 0, 0, 0)
    pb.location = (0, 0, 0)
bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', export_animations=True, export_animation_mode='NLA_TRACKS', export_force_sampling=False, export_optimize_animation_size=True, export_yup=True)
import json
json.dump(report, open(OUT.replace('.glb', '.json'), 'w'))
print('VEL', report)
