"""Personajes anime modulares a partir de avatares VRoid (VRM 0.x, ver LICENCIAS.md) sobre el esqueleto Bip01 del juego.
Uso: python3 tools/build_vroid.py CARPETA_VRM assets/anime cuerpo <id> | cara <id> | pelo <id>
Deja  <id>.glb (Body_LOD0/1 con piel, ropa y cara, pesado al esqueleto) + <id>.png (atlas; alfa = tinte o recorte) + <id>.json
      cara_<id>.glb (la cara sola, sin decimar, con 24 gestos como formas mezclables; rigida, con origen en la articulacion de la cabeza)
y     pelo_<id>.glb (Hair_LOD0/1, rigido, con origen en la articulacion de la cabeza) + pelo_<id>.png
Zonas en COLOR.r * 8: 0 fija, 1 arriba, 2 abajo, 3 calzado, 4 pelo, 5 piel, 6 recorte, 7 iris, 8 ceja y pestania."""
import bpy, sys, os, json, struct, io, math
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from PIL import Image, ImageFilter
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC, OUT = sys.argv[1:3]
CUERPOS = {   # vrm del cuerpo, vrm de la cara, sexo, altura
 'f_uni': ('base_female', 'avatarsample_d_0', 'f', 1.62), 'f_verde': ('avatarsample_e', 'avatarsample_e', 'f', 1.58), 'f_rosa': ('avatarsample_g', 'avatarsample_g', 'f', 1.60),
 'f_blanco': ('hairsample_female', 'hairsample_female', 'f', 1.63), 'm_uni': ('base_male', 'base_male', 'm', 1.76), 'm_buzo': ('hairsample_male', 'hairsample_male', 'm', 1.77),
 'f_buzo': ('hairsample_male', 'hairsample_female', 'f', 1.64),
 'f_colegio': ('arisa', 'arisa', 'f', 1.62), 'f_blusa': ('megumi', 'megumi', 'f', 1.60), 'f_yukata': ('base_female', 'janna', 'f', 1.61), 'm_colegio': ('souta', 'souta', 'm', 1.75), 'm_cardigan': ('yong', 'yong', 'm', 1.77), 'm_yukata': ('base_male', 'muestra_c', 'm', 1.76),
 'm_abrigo': ('fumiriya', 'fumiriya', 'm', 1.78), 'm_urbano': ('muestra_c', 'muestra_c', 'm', 1.75), 'f_capa': ('shino', 'shino', 'f', 1.60), 'f_urbana': ('muestra_a', 'muestra_a', 'f', 1.61), 'f_marina': ('muestra_b', 'muestra_b', 'f', 1.63),
 'f_akai': ('akai', 'akai', 'f', 1.66),      # modelo del dueño: cuerpo, cara y pelo tal cual; la ropa la hace tools/estilo/tejido_akari.py
 'f_hoshi': ('estrella', 'estrella', 'f', 1.64),      # otro modelo del dueño: entero, con su ropa; el pelo lo hace tools/estilo/hoshi_vrm.py
 'm_ren': ('ren', 'ren', 'm', 1.77),      # el prota hombre, del dueño; el pelo lo hace tools/estilo/hoshi_vrm.py
 'f_noche': ('oscura', 'oscura', 'f', 1.62), 'f_miko': ('youko', 'youko', 'f', 1.61)}
# recien baniado: sin ropa que se vea, con una toalla larga hecha sobre el cuerpo (lo que queda debajo no se dibuja). <sexo>_toalla_<cuerpo de la misma cara>
CUERPOS.update({f'{k[0]}_toalla_{k[2:]}': ('base_female' if k[0] == 'f' else 'base_male', *CUERPOS[k][1:]) for k in ('f_uni', 'f_verde', 'f_rosa', 'f_blanco', 'm_uni', 'm_buzo', 'f_colegio', 'f_blusa', 'f_yukata', 'm_colegio', 'm_cardigan', 'm_yukata')})
PROPIOS = ('f_akai', 'f_hoshi', 'm_ren')      # con sus colores, tres falanges por dedo y sin reducir la cara
RECORTE = ('m_abrigo', 'm_urbano', 'f_capa', 'f_urbana', 'f_marina', 'f_noche', 'f_miko', 'm_cardigan')
PELOS = {'bob': 'avatarsample_d_0', 'rodetes': 'avatarsample_e', 'melena': 'avatarsample_f', 'coleta': 'avatarsample_g', 'colitas': 'hairsample_female', 'corto': 'hairsample_male', 'lacio': 'arisa', 'hongo': 'megumi', 'alta': 'janna', 'mechon': 'mia', 'revuelto': 'souta', 'lado': 'akira', 'capas': 'youko', 'ondas': 'fumiriya', 'shino': 'shino', 'largo_a': 'muestra_a', 'largo_b': 'muestra_b', 'corto_c': 'muestra_c', 'oscuro': 'oscura', 'maya': 'maya', 'gala': 'emily'}
PIEZAS = ('FaceMouth', 'EyeWhite', 'FaceEyeline', 'FaceEyelash', 'FaceBrow', 'EyeIris', 'EyeHighlight', 'Face_00')
CT = {5121: 'u1', 5123: '<u2', 5125: '<u4', 5126: '<f4'}; NC = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}
BONES = {'C_Hips': 'Pelvis', 'C_Spine': 'Spine', 'C_Chest': 'Spine1', 'C_UpperChest': 'Spine2', 'C_Neck': 'Neck', 'C_Head': 'Head'}
for a in 'LR':
    BONES.update({f'{a}_Shoulder': f'{a} Clavicle', f'{a}_UpperArm': f'{a} UpperArm', f'{a}_LowerArm': f'{a} Forearm', f'{a}_Hand': f'{a} Hand', f'{a}_UpperLeg': f'{a} Thigh', f'{a}_LowerLeg': f'{a} Calf', f'{a}_Foot': f'{a} Foot', f'{a}_ToeBase': f'{a} Toe0'})
    for i, f in enumerate(('Thumb', 'Index', 'Middle', 'Ring', 'Little')):
        for k in (1, 2, 3): BONES[f'{a}_{f}{k}'] = f'{a} Finger{i}' + ('' if k == 1 else str(k - 1))


class Vrm:
    def __init__(s, n):
        b = open(f'{SRC}/{n}/m.glb', 'rb').read(); L = struct.unpack('<I', b[12:16])[0]; s.j = json.loads(b[20:20 + L]); s.B = b[28 + L:]; j = s.j
        par = {c: i for i, nd in enumerate(j['nodes']) for c in nd.get('children', [])}; s.pos = {}
        def world(i):
            p = np.array(j['nodes'][i].get('translation', (0, 0, 0)), float); return p + (world(par[i]) if i in par else 0)
        s.world = [world(i) for i in range(len(j['nodes']))]; s.name = [nd.get('name', '') for nd in j['nodes']]; s.par = par
        s.J = {BONES[n[6:]]: s.fix(s.world[i]) for i, n in enumerate(s.name) if n.startswith('J_Bip_') and n[6:] in BONES}
    @staticmethod
    def fix(p): p = np.asarray(p, float); return np.stack([-p[..., 0], p[..., 2], p[..., 1]], -1)
    def acc(s, i):
        a = s.j['accessors'][i]; v = s.j['bufferViews'][a['bufferView']]; c = NC[a['type']]; dt = np.dtype(CT[a['componentType']]); o = v.get('byteOffset', 0) + a.get('byteOffset', 0); st = v.get('byteStride', 0)
        if st and st != dt.itemsize * c: r = np.stack([np.frombuffer(s.B, dt, c, o + k * st) for k in range(a['count'])])
        else: r = np.frombuffer(s.B, dt, a['count'] * c, o).reshape(-1, c)
        return r / np.iinfo(dt).max if a.get('normalized') else r
    def img(s, m):
        t = m.get('pbrMetallicRoughness', {}).get('baseColorTexture'); 
        if not t: return None
        v = s.j['bufferViews'][s.j['images'][s.j['textures'][t['index']]['source']]['bufferView']]; return Image.open(io.BytesIO(s.B[v.get('byteOffset', 0):v.get('byteOffset', 0) + v['byteLength']])).convert('RGBA')
    def bone(s, i):
        """Hueso util: los de resorte (pollera, capucha, pelo) pasan a su padre."""
        while i in s.par or s.name[i].startswith('J_Bip'):
            n = s.name[i]
            if n.startswith('J_Bip_') and n[6:] in BONES: return BONES[n[6:]]
            i = s.par[i]
        return 'Pelvis'
    def parts(s, mesh):
        """[(material, V, N, UV, pesos {hueso: vector}, resorte, T)] por primitiva, sin repetir la malla."""
        out = {}
        for nd in s.j['nodes']:
            if 'mesh' not in nd or not s.j['meshes'][nd['mesh']]['name'].startswith(mesh): continue
            sk = s.j['skins'][nd['skin']]; at = None
            for q in s.j['meshes'][nd['mesh']]['primitives']:
                A = q['attributes']
                if at is None or at[0] != A['POSITION']:
                    V = s.fix(s.acc(A['POSITION'])); N = s.fix(s.acc(A['NORMAL'])); U = s.acc(A['TEXCOORD_0']).astype(float); jn = s.acc(A['JOINTS_0']).astype(int); w = s.acc(A['WEIGHTS_0']).astype(float); w = w / np.maximum(w.sum(1, keepdims=True), 1e-6)
                    W = {}; spring = np.zeros(len(V))
                    for k, nn in enumerate(sk['joints']):
                        on = (jn == k) * w; t = on.sum(1)
                        if t.any():
                            b = s.bone(nn); W[b] = W.get(b, 0) + t
                            if 'Skirt' in s.name[nn] or 'CoatSkirt' in s.name[nn]: spring += t
                    at = (A['POSITION'], V, N, U, W, spring)
                m = s.j['materials'][q['material']]; T = s.acc(q['indices']).reshape(-1, 3).astype(int); k = m['name']
                if k in out: out[k][1].append(T)
                else: out[k] = [m, [T], at]
        return [(k, v[0], *v[2][1:], np.concatenate(v[1])) for k, v in out.items()]


class Sk(Vrm):
    """Avatar de VRoid bajado de Sketchfab: mismos materiales, huesos con otros nombres y mirando para el otro lado."""
    CHAIN = {'Hips': 'Pelvis', 'Spine': 'Spine', 'Chest': 'Spine2', 'Neck': 'Neck', 'Head': 'Head'}
    for a, q in (('L', 'Left'), ('R', 'Right')):
        for u, v in (('shoulder', 'Clavicle'), ('arm', 'UpperArm'), ('elbow', 'Forearm'), ('wrist', 'Hand'), ('leg', 'Thigh'), ('knee', 'Calf'), ('ankle', 'Foot'), ('toe', 'Toe0')): CHAIN[f'{q} {u}'] = f'{a} {v}'
        for i, f in enumerate(('Index', 'Middle', 'Ring', 'Little')):
            for k in (1, 2, 3): CHAIN[f'{f}Finger{k}_{a}'] = f'{a} Finger{i + 1}' + ('' if k == 1 else str(k - 1))
        for k in (0, 1, 2): CHAIN[f'Thumb{k}_{a}'] = f'{a} Finger0' + ('' if k == 0 else str(k))
    def __init__(s, n):
        b = open(f'{SRC}/{n}/m.glb', 'rb').read(); L = struct.unpack('<I', b[12:16])[0]; s.j = json.loads(b[20:20 + L]); s.B = b[28 + L:]; j = s.j; sk = j['skins'][0]
        s.par = {c: i for i, nd in enumerate(j['nodes']) for c in nd.get('children', [])}; a = j['accessors'][sk['inverseBindMatrices']]; v = j['bufferViews'][a['bufferView']]
        M = np.linalg.inv(np.frombuffer(s.B, '<f4', a['count'] * 16, v.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, 4, 4).transpose(0, 2, 1).astype(float)); s.world = [np.zeros(3) for _ in j['nodes']]
        for k, i in enumerate(sk['joints']): s.world[i] = M[k][:3, 3]
        s.name = [nd.get('name', '').rsplit('_', 1)[0] for nd in j['nodes']]; s.name = ['J_Adj_L_FaceEye' if n == 'Eye_L' else n for n in s.name]
        s.J = {s.CHAIN[n]: s.fix(s.world[i]) for i, n in enumerate(s.name) if n in s.CHAIN}; s.J['Spine1'] = (s.J['Spine'] + s.J['Spine2']) / 2
    @staticmethod
    def fix(p): p = np.asarray(p, float); return np.stack([p[..., 0], -p[..., 2], p[..., 1]], -1)
    def bone(s, i):
        while i in s.par:
            if s.name[i] in s.CHAIN: return s.CHAIN[s.name[i]]
            i = s.par[i]
        return 'Pelvis'
    def parts(s, mesh):
        out = []
        for nd in s.j['nodes']:
            if 'mesh' not in nd or 'skin' not in nd: continue
            for q in s.j['meshes'][nd['mesh']]['primitives']:
                m = s.j['materials'][q['material']]; k = m['name']; de = 'Face' if any(c in k for c in ('_FACE', '_EYE', 'Face_00')) else 'Hair' if '_HAIR' in k and 'HairBack' not in k else 'Body'
                if de != mesh: continue
                A = q['attributes']; V = s.fix(s.acc(A['POSITION'])); jn = s.acc(A['JOINTS_0']).astype(int); w = s.acc(A['WEIGHTS_0']).astype(float); w = w / np.maximum(w.sum(1, keepdims=True), 1e-6); W = {}; sp = np.zeros(len(V))
                for c, nn in enumerate(s.j['skins'][nd['skin']]['joints']):
                    on = ((jn == c) * w).sum(1)
                    if on.any():
                        b = s.bone(nn); W[b] = W.get(b, 0) + on
                        if 'Skirt' in s.name[nn]: sp += on
                U = s.acc(A['TEXCOORD_0']).astype(float); out.append((k, m, V, s.fix(s.acc(A['NORMAL'])), U, W, sp, s.acc(q['indices']).reshape(-1, 3).astype(int)))
        return out


class Viejo(Vrm):
    """VRM de un VRoid viejo: las mallas se llaman con un codigo y las orejas van aparte. Se separa por material."""
    def parts(s, mesh):
        o = {}; s.orejas = 0
        for me in dict.fromkeys(m['name'] for m in s.j['meshes']):
            for k, m, V, N, U, W, sp, T in Vrm.parts(s, me):
                de = 'Face' if any(c in k for c in ('_FACE', '_EYE', 'Face_00')) else 'Hair' if '_HAIR' in k and 'HairBack' not in k else 'Body'
                if de != mesh: continue
                if k not in o: o[k] = (k, m, V, N, U, W, sp, T); continue
                q = o[k]; n, a = len(q[2]), len(V); s.orejas += a * ('Face_00' in k); o[k] = (k, m, np.concatenate([q[2], V]), np.concatenate([q[3], N]), np.concatenate([q[4], U]), {b: np.concatenate([q[5].get(b, np.zeros(n)), W.get(b, np.zeros(a))]) for b in {*q[5], *W}}, np.concatenate([q[6], sp]), np.concatenate([q[7], T + n]))
        return list(o.values())


class Estrella(Vrm):
    """Modelo del dueño ya optimizado: pocas laminas con todo junto. Se vuelve a separar por el lugar de cada triangulo en la lamina."""
    DE = {'Cara': lambda u, v: np.where((u > .5) & (v > .5), 'FaceMouth', np.where((u < .5) & (v > .5), 'EyeWhite', 'Face_00')),
          'CaraDetalle': lambda u, v: np.where(v < .25, 'EyeIris', np.where(v < .5, 'EyeHighlight', np.where(u > .5, 'FaceBrow', np.where(v > .865, 'FaceEyelash', 'FaceEyeline')))),
          'Ropa': lambda u, v: np.where(u > .752, np.where(v < .5, 'Tops', 'Accessory'), np.where(v < .538, np.where(u > .537, 'Tops', 'Bottoms'), 'Shoes')), 'Piel': lambda u, v: np.full(len(u), 'Body')}
    def parts(s, mesh):
        o = []
        for k, m, V, N, U, W, sp, T in Vrm.parts(s, mesh):
            if k not in s.DE: continue
            c = U[T].mean(1); z = s.DE[k](c[:, 0], c[:, 1]); o += [(n, m, V, N, U, W, sp, T[z == n]) for n in np.unique(z)]
        return o


class RenEl(Estrella):
    """El otro modelo del dueño: cada prenda con su lamina; algunas laminas se reparten en dos mallas. El rapado va con el pelo."""
    DE = {**{k: Estrella.DE[k] for k in ('Cara', 'CaraDetalle')}, **{k: (lambda n: lambda u, v: np.full(len(u), n))(n) for k, n in {'Piel': 'Body', 'Remera': 'Tops', 'Jean': 'Bottoms', 'Zapatillas': 'Shoes', 'Accesorios': 'Accessory', 'Cinto': 'Cinto', 'Bolsillos': 'Bolsillos'}.items()}}
    def parts(s, mesh):
        o = []
        for nd in s.j['nodes']:      # una primitiva por vez
            if 'mesh' not in nd or not s.j['meshes'][nd['mesh']]['name'].startswith(mesh): continue
            me = s.j['meshes'][nd['mesh']]; todas = me['primitives']
            for q in todas: me['primitives'] = [q]; o += Estrella.parts(s, mesh)
            me['primitives'] = todas
        return o


def abre(n): return RenEl(n) if n == 'ren' else Estrella(n) if n == 'estrella' else (Viejo if n == 'akai' else Vrm if b'J_Bip_C_Hips' in open(f'{SRC}/{n}/m.glb', 'rb').read(3000000) else Sk)(n)
def ojo(v): return v.fix(v.world[next(i for i, n in enumerate(v.name) if n == 'J_Adj_L_FaceEye')]) - v.J['Head']
def uni(v):
    """Tamanio de cabeza de un avatar de Sketchfab en medidas de los de VRoid (vienen en escalas distintas)."""
    return 1. if isinstance(v, Vrm) and type(v) is not Sk else float(np.linalg.norm(ojo(v)) / np.linalg.norm(ojo(abre('base_female'))))


# gestos: nombre en el juego -> forma de VRoid
GESTOS = {'c_enojo': 'BRW_Angry', 'c_dulce': 'BRW_Fun', 'c_alegre': 'BRW_Joy', 'c_triste': 'BRW_Sorrow', 'c_sorpresa': 'BRW_Surprised',
          'o_enojo': 'EYE_Angry', 'o_cierra': 'EYE_Close', 'o_cierra_i': 'EYE_Close_L', 'o_cierra_d': 'EYE_Close_R', 'o_alegre': 'EYE_Joy', 'o_triste': 'EYE_Sorrow', 'o_sorpresa': 'EYE_Surprised',
          'b_sube': 'MTH_Up', 'b_baja': 'MTH_Down', 'b_enojo': 'MTH_Angry', 'b_dulce': 'MTH_Fun', 'b_alegre': 'MTH_Joy', 'b_triste': 'MTH_Sorrow', 'b_sorpresa': 'MTH_Surprised', 'b_a': 'MTH_A', 'b_i': 'MTH_I', 'b_u': 'MTH_U', 'b_e': 'MTH_E', 'b_o': 'MTH_O'}


def gestos(v):
    """{material: (V, U, {gesto: desplazamiento})} de un avatar que trae las formas."""
    o = {}
    for me in v.j['meshes']:
        for q in me['primitives']:
            if not q.get('targets'): continue
            nm = [n.split('Fcl_')[-1].lower() for n in (q.get('extras') or me.get('extras'))['targetNames']]; k = v.j['materials'][q['material']]['name']
            if k in o or 'brw_angry' not in nm: continue
            o[k] = (v.fix(v.acc(q['attributes']['POSITION'])), v.acc(q['attributes']['TEXCOORD_0']).astype(float), {g: v.fix(v.acc(q['targets'][nm.index(s.lower())]['POSITION'])) for g, s in GESTOS.items()})
    if isinstance(v, Estrella): o = {n: o[k] for k in o for n in ('Face_00', 'EyeWhite', 'FaceMouth', 'EyeIris', 'EyeHighlight', 'FaceBrow', 'FaceEyelash', 'FaceEyeline') if (n in ('Face_00', 'EyeWhite', 'FaceMouth')) == (k == 'Cara')}
    if getattr(v, 'orejas', 0):      # las orejas no tienen gestos
        for k in o:
            if 'Face_00' in k: o[k] = (*o[k][:2], {g: np.concatenate([d, np.zeros((v.orejas, 3))]) for g, d in o[k][2].items()})
    return o


def prestar(v, face, sex):
    """Los de Sketchfab perdieron las formas, pero la malla de la cara es la misma: se copian por UV (viene con la V al reves), lado y cercania."""
    b = abre('base_male' if sex == 'm' else 'base_female'); G = gestos(b); r = uni(v); o = {}
    for k, m, V, N, U, W, sp, T in face:
        kind = next((c for c in PIEZAS if c in k), None); src = next((x for n, x in G.items() if kind and kind in n), None)
        if src is None: continue
        A, UA, D = src; A = A - b.J['Head']; P = (V - v.J['Head']) / r; ix = np.zeros(len(P), int); peor = 0.
        for i in np.unique(T):
            du = np.abs(UA - [U[i, 0], 1 - U[i, 1]]).sum(1); dp = ((A - P[i]) ** 2).sum(1); c = du * 40 + dp * 60 + (np.sign(A[:, 0]) != np.sign(P[i, 0])) * (np.abs(P[i, 0]) > .004) * 50; j = int(c.argmin()); ix[i] = j; peor = max(peor, du[j])
        print('   gestos prestados', kind, 'uv', round(float(peor), 3)); o[k] = {g: d[ix] * r for g, d in D.items()}
    return o


def smooth(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
lin = lambda a: np.where(a < .04045, a / 12.92, ((a + .055) / 1.055) ** 2.4)


def donor(sex):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=f'{ROOT}/assets/people/{"Male_Adult_09" if sex == "m" else "Female_Adult_08"}.glb')
    arm = next(o for o in bpy.data.objects if o.type == 'ARMATURE')
    P = {b.name[6:]: np.array(arm.matrix_world @ b.head_local) for b in arm.data.bones}; par = {b.name[6:]: b.parent.name[6:] if b.parent else None for b in arm.data.bones}
    for o in [o for o in bpy.data.objects if o.type == 'MESH']: me = o.data; bpy.data.objects.remove(o); bpy.data.meshes.remove(me)      # si no, los nombres nuevos salen con .001
    return arm, P, par, [b.name[6:] for b in arm.data.bones]


def make(tag, V, T, UV, Z, W=None, order=None, want=None, weld=5e-5):
    me = bpy.data.meshes.new(tag); u, inv = np.unique(T, return_inverse=True); inv = inv.reshape(T.shape)
    me.from_pydata(V[u].tolist(), [], inv.tolist()); me.uv_layers.new(name='UVMap').data.foreach_set('uv', UV[T].reshape(-1))
    ca = me.color_attributes.new(name='Col', type='FLOAT_COLOR', domain='CORNER'); cc = np.zeros((T.size, 4)); cc[:, 0] = Z[T].reshape(-1) / 8.; cc[:, 3] = 1; ca.data.foreach_set('color', cc.reshape(-1)); me.color_attributes.active_color = ca; me.color_attributes.render_color_index = 0
    o = bpy.data.objects.new(tag, me); bpy.context.scene.collection.objects.link(o)
    if W is not None:
        for b in order: o.vertex_groups.new(name='Bip01 ' + b)
        for i, v in enumerate(u):
            for k in np.nonzero(W[v])[0]: o.vertex_groups[int(k)].add([i], float(W[v, k]), 'REPLACE')
    bpy.context.view_layer.objects.active = o; o.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.remove_doubles(threshold=weld); bpy.ops.object.mode_set(mode='OBJECT')
    if want and len(me.polygons) > want:
        md = o.modifiers.new('d', 'DECIMATE'); md.ratio = want / len(me.polygons); bpy.ops.object.modifier_apply(modifier='d')
    for p in me.polygons: p.use_smooth = True
    o.select_set(False); return o


def join(name, objs, arm):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    if len(objs) > 1: bpy.ops.object.join()
    o = objs[0]; o.name = name; o.data.name = name; mt = bpy.data.materials.get('P_hero') or bpy.data.materials.new('P_hero'); o.data.materials.clear(); o.data.materials.append(mt)
    if arm: md = o.modifiers.new('Armature', 'ARMATURE'); md.object = arm; o.parent = arm
    o.select_set(False); print('  ', name, len(o.data.polygons), 'tri'); return o


def export(p, objs, keep):
    for o in list(bpy.data.objects):
        if o not in objs and o != keep: bpy.data.objects.remove(o)
    for o in objs: o.data.validate()
    bpy.ops.export_scene.gltf(filepath=p, export_format='GLB', export_animations=False, export_yup=True, export_skins=True, export_all_influences=False, export_materials='EXPORT', export_vertex_color='ACTIVE', export_image_format='NONE')


def toalla(cuerpo, h, sex):
    """Tubo de tela alrededor del cuerpo: de las axilas (o la cintura) a las rodillas, un poco despegado, con el borde doblado y dos franjas."""
    used = np.unique(cuerpo['T']); V = cuerpo['V'][used]; arm = sum(w for b, w in cuerpo['W'].items() if any(k in b for k in ('Arm', 'Hand', 'Finger', 'Clavicle', 'Forearm')))[used]
    V = V[arm < .35]; hi, lo = (.752 if sex == 'f' else .60) * h, .30 * h; NA, NZ = 40, 15; R = np.zeros((NZ, NA)); zs = np.linspace(hi, lo, NZ); an = np.arange(NA) / NA * 2 * np.pi; D = np.stack([np.cos(an), np.sin(an)], 1)
    cy = np.zeros(NZ)
    for i, z in enumerate(zs):
        q = V[np.abs(V[:, 2] - z) < .03 * h][:, :2]; cy[i] = (q[:, 1].min() + q[:, 1].max()) / 2; R[i] = ((q - [0, cy[i]]) @ D.T).max(0)      # casco convexo (radio de apoyo)
    for i in range(1, NZ): R[i] = np.maximum(R[i], R[i - 1] * .985)      # cuelga: hacia abajo no se mete
    cy = np.convolve(np.pad(cy, 2, 'edge'), np.ones(5) / 5, 'valid'); out = []
    for i in range(NZ):
        r = R[i] + .012 + .010 * i / NZ; k = np.array([min(r[j] / max(D[j] @ D[a], 1e-3) for j in range(NA) if D[j] @ D[a] > .2) for a in range(NA)]); k = k + .006 * np.sin(an * 9 + 1) * i / NZ
        out.append(np.column_stack([D * k[:, None] + [0, cy[i]], np.full(NA, zs[i])]))
    top = out[0].copy(); inn = top.copy(); inn[:, :2] = (inn[:, :2] - [0, cy[0]]) * .90 + [0, cy[0]]; inn[:, 2] -= .02 * h; roll = top.copy(); roll[:, :2] = (roll[:, :2] - [0, cy[0]]) * 1.05 + [0, cy[0]]; roll[:, 2] -= .012 * h
    low = out[-1].copy(); low[:, :2] = (low[:, :2] - [0, cy[-1]]) * .93 + [0, cy[-1]]; low[:, 2] += .01
    G = np.stack([inn, top, roll] + out[1:] + [low]); n = len(G); vs = np.concatenate([[0, .02, .06], np.linspace(.1, .98, NZ - 1), [1]]); P = np.concatenate([G, G[:, :1]], 1); T = []
    for i in range(n - 1):
        for a in range(NA): q = i * (NA + 1) + a; T += [[q, q + NA + 1, q + 1], [q + 1, q + NA + 1, q + NA + 2]]
    U = np.stack([np.tile(np.linspace(0, 1, NA + 1), n), np.repeat(vs, NA + 1)], 1); X = P.reshape(-1, 3); T = np.array(T); nr = np.cross(X[T[:, 1]] - X[T[:, 0]], X[T[:, 2]] - X[T[:, 0]]); c = X[T].mean(1)
    if (nr[:, :2] * c[:, :2]).sum() < 0: T = T[:, ::-1]
    N = np.column_stack([X[:, :2], np.zeros(len(X))]); N /= np.linalg.norm(N, axis=1, keepdims=True)
    # pesos: los del cuerpo mas cercano (sin brazos)
    full = cuerpo['V'][used][arm < .35]; W = {}; near = np.array([np.argmin(((full - v) ** 2).sum(1)) for v in X])
    for b, w in cuerpo['W'].items(): W[b] = w[used][arm < .35][near]
    im = np.full((128, 128, 4), 255, np.uint8); im[..., :3] = [250, 247, 242]; im[96:101, :, :3] = im[106:111, :, :3] = [240, 160, 176] if sex == 'f' else [120, 160, 214]
    return dict(kind='Tops', V=X, N=N, U=U, W=W, sp=np.zeros(len(X)), T=T, im=Image.fromarray(im, 'RGBA'))


def tubo(rings, us, vs):
    """Anillos de puntos -> malla con costura propia: V, U, T."""
    n, m = len(rings), len(rings[0]); P = np.stack([np.concatenate([r, r[:1]]) for r in rings]); T = []
    for i in range(n - 1):
        for a in range(m): q = i * (m + 1) + a; T += [[q, q + m + 1, q + 1], [q + 1, q + m + 1, q + m + 2]]
    return P.reshape(-1, 3), np.stack([np.tile(np.linspace(us[0], us[1], m + 1), n), np.repeat(vs, m + 1)], 1), np.array(T)


def normales(V, T):
    f = np.cross(V[T[:, 1]] - V[T[:, 0]], V[T[:, 2]] - V[T[:, 0]]); N = np.zeros_like(V)
    k = np.unique(np.round(V, 4), axis=0, return_inverse=True)[1].ravel(); A = np.zeros((k.max() + 1, 3))
    for c in range(3): np.add.at(A, k[T[:, c]], f)
    N = A[k]; return N / np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)


def dibujo(sex):
    """Tela de yukata: fondo que toma el color elegido y dibujo blanco que queda."""
    from PIL import ImageDraw
    im = Image.new('RGBA', (1024, 1024), (104, 104, 104, 255)); d = ImageDraw.Draw(im); r = np.random.default_rng(5)
    if sex == 'f':      # flores de cinco petalos y ramitas
        for gx in range(9):
            for gy in range(9):
                x, y = gx * 118 + (59 if gy % 2 else 0) + r.uniform(-14, 14), gy * 118 + r.uniform(-14, 14); R = r.uniform(24, 38); a0 = r.uniform(0, 6.28); c = [(250, 248, 246), (252, 236, 242)][int(r.integers(2))]
                for k in range(5): a = a0 + k * 1.2566; px, py = x + math.cos(a) * R * .62, y + math.sin(a) * R * .62; d.ellipse([px - R * .46, py - R * .46, px + R * .46, py + R * .46], fill=c)
                d.ellipse([x - R * .22, y - R * .22, x + R * .22, y + R * .22], fill=(244, 214, 200)); b = a0 + .6; d.line([x + math.cos(b) * R * 1.1, y + math.sin(b) * R * 1.1, x + math.cos(b + .3) * R * 1.9, y + math.sin(b + .3) * R * 1.9], fill=c, width=4)
    else:      # rayas finas de a dos
        for x in range(0, 1024, 64): d.line([x + 18, 0, x + 18, 1024], fill=(236, 238, 244), width=5); d.line([x + 32, 0, x + 32, 1024], fill=(236, 238, 244), width=3)
    return im


def yukata(cu, h, sex, J):
    """Yukata de algodon sobre el cuerpo: parte de arriba cruzada, mangas anchas abiertas, falda recta hasta el tobillo, faja (con monio atras) y sandalias."""
    V, N, T, W = cu['V'], cu['N'], cu['T'], cu['W']; f = sex == 'f'; arm = sum(w for b, w in W.items() if any(k in b for k in ('Arm', 'Hand', 'Finger', 'Forearm'))); O = []; img = dibujo(sex)
    def pieza(kind, X, U, TT, WW, im): O.append(dict(kind=kind, V=X, N=normales(X, TT), U=U, W=WW, sp=np.zeros(len(X)), T=TT, im=im))
    def peso(X, src):      # los del cuerpo mas cercano dentro de src
        ix = np.nonzero(src)[0]; q = np.array([ix[np.argmin(((V[ix] - v) ** 2).sum(1))] for v in X]); return {b: w[q] for b, w in W.items() if w[q].any()}
    used = np.zeros(len(V), bool); used[T] = True; torso = used & (arm < .3); zt = J['Neck'][2]; zc = (.60 if f else .565) * h; xe = abs(J['L Forearm'][0]); xs = abs(J['L UpperArm'][0]); xw = abs(J['L Hand'][0])
    # 1. torso y hombros: la piel inflada, con el escote cruzado
    c = V[T].mean(1); zv = zt - .075 * h; ab = np.clip((c[:, 2] - zv) / (zt - zv), 0, 1.6) * .040 * h
    ze = zt + .012 * h; vb = np.clip((V[:, 2] - zv) / (zt - zv), 0, 1.6) * .040 * h; dentro = (V[:, 1] < J['Neck'][1] + .01) & (np.abs(V[:, 0]) < vb)
    k = (c[:, 2] > zc - .03 * h) & (np.abs(c[:, 0]) < xs + (xe - xs) * .55) & (V[T][..., 2].min(1) < ze) & ~dentro[T].all(1); TT = T[k]; ids, inv = np.unique(TT, return_inverse=True); TT = inv.reshape(-1, 3)
    V0 = V; V = V.copy(); V[dentro, 0] = np.where(V[dentro, 0] >= 0, 1, -1) * vb[dentro]; V[:, 2] = np.minimum(V[:, 2], ze)      # el borde del escote sigue la linea, no los triangulos de la piel
    X = V[ids] + N[ids] * (.012 * h); cx = X[:, 0]; U = np.stack([.5 + np.where(X[:, 1] < J['Spine'][1], cx, np.sign(cx + 1e-6) * .28 * h - cx * .2) / (.9 * h), np.clip(.02 + (zt + .02 * h - X[:, 2]) / (.9 * h), 0, 1)], 1); pieza('Tops', X, U, TT, {b: w[ids] for b, w in W.items() if w[ids].any()}, img)
    V = V0
    # 2. cuello: una cinta blanca que baja por el escote y se cruza
    for s in (1, -1):
        pts = []; src = X
        for q in np.linspace(0, 1, 10):
            z = zt + .012 * h - q * (zt - zc + .01 * h); x = s * (.043 * h * (1 - q * 1.25)); near = np.argmin((src[:, 0] - x) ** 2 + (src[:, 2] - z) ** 2 + (src[:, 1] > J['Neck'][1] + .012 * h) * 9); pts.append([x, src[near, 1] - .004 * h - (.002 * h if s > 0 else 0), z])
        pts = np.array([[s * .020 * h, J['Neck'][1] + .046 * h, zt + .010 * h], [s * .044 * h, J['Neck'][1] + .016 * h, zt + .014 * h]] + pts)
        wd = np.array([s * .015 * h, 0, 0]); A = np.concatenate([pts - wd * .2, pts + wd]); n = len(pts); TT = np.array([t for i in range(n - 1) for t in ([i, i + 1, i + n], [i + 1, i + n + 1, i + n])]); pieza('Accessory', A, np.stack([np.repeat([.1, .9], n), np.tile(np.linspace(.05, .95, n), 2)], 1), TT, peso(A, torso), Image.new('RGBA', (16, 16), (246, 244, 240, 255)))
    # 3. mangas: anchas hacia atras, porque con el brazo bajo cuelgan para ese lado
    for s, a in ((1, 'L'), (-1, 'R')):
        R = []; yy, zz = J[f'{a} Forearm'][1], J[f'{a} Forearm'][2]
        for q in np.linspace(0, 1, 7):
            x = xs + (xe - xs) * .42 + (xw - xs - (xe - xs) * .42 - .012 * h) * q; g = smooth(.05, .75, q); an = np.arange(18) / 18 * 2 * np.pi; ry = np.where(np.sin(an) > 0, .036 * h + .098 * h * g, .034 * h); R.append(np.stack([np.full(18, s * x), yy + np.sin(an) * ry, zz + np.cos(an) * (.034 + .012 * g) * h], 1))
        B, U, TT = tubo(R, (.05, .75), np.linspace(.05, .45, 7)); q = np.clip((np.abs(B[:, 0]) - xe + .02 * h) / (.05 * h), 0, 1); pieza('Tops', B, U, TT, {f'{a} UpperArm': 1 - q, f'{a} Forearm': q}, img)
    # 4. falda recta
    b = V[torso & (V[:, 2] < zc + .05 * h)]; NA, NZ = 36, 13; zs = np.linspace(zc + .01 * h, .062 * h, NZ); an = np.arange(NA) / NA * 2 * np.pi + np.pi / 2; D = np.stack([np.cos(an), np.sin(an)], 1); R = []; ra = None; cy = b[np.abs(b[:, 2] - zc) < .03 * h][:, 1].mean()
    for i, z in enumerate(zs):
        q = b[np.abs(b[:, 2] - z) < .03 * h][:, :2]; r = ((q - [0, cy]) @ D.T).max(0); ra = r if ra is None else np.maximum(r, ra * (1.0 if z > .45 * h else .972)); k = np.array([min(ra[j] / max(D[j] @ D[m], 1e-3) for j in range(NA) if D[j] @ D[m] > .2) for m in range(NA)]) + .010 * h; R.append(np.column_stack([D * k[:, None] + [0, cy], np.full(NA, z)]))
    B, U, TT = tubo(R, (0, 1), np.linspace(.40, .99, NZ)); im2 = img; pieza('Falda', B, U, TT, {'Pelvis': np.ones(len(B))}, im2)
    # 5. faja y monio
    hi, lo = (zc + .062 * h, zc - .012 * h) if f else (zc + .022 * h, zc - .022 * h); bt = X; R = []; q = np.concatenate([bt[(bt[:, 2] > lo - .02 * h) & (bt[:, 2] < hi + .02 * h) & (np.abs(bt[:, 0]) < xs)][:, :2], R[0][:, :2] if R else B[:NA, :2]]); r = ((q - [0, cy]) @ D.T).max(0) + .009 * h; k = np.array([min(r[j] / max(D[j] @ D[m], 1e-3) for j in range(NA) if D[j] @ D[m] > .2) for m in range(NA)]); ring = np.column_stack([D * k[:, None] + [0, cy], np.zeros(NA)])
    R = [ring * [.93, .93, 1] + [0, cy * .07, hi], ring + [0, 0, hi - .003 * h], ring + [0, 0, (hi + lo) / 2], ring + [0, 0, lo + .003 * h], ring * [.93, .93, 1] + [0, cy * .07, lo]]; B, U, TT = tubo(R, (0, .7), np.array([.02, .08, .5, .92, .98])); ob = Image.new('RGBA', (128, 128), (206, 72, 84, 255) if f else (58, 60, 76, 255)); a_ = np.array(ob); a_[56:72, :, :3] = (236, 190, 110) if f else (110, 114, 140); ob = Image.fromarray(a_); one = 'Spine' if f else 'Pelvis'; pieza('Bottoms', B, U, TT, {one: np.ones(len(B))}, ob)
    if f:
        yb = ring[:, 1].max(); zm = (hi + lo) / 2 + .012 * h
        for x0, sx, sy, sz, tl in ((-.052 * h, .050 * h, .017 * h, .034 * h, .28), (.052 * h, .050 * h, .017 * h, .034 * h, -.28), (0, .016 * h, .022 * h, .020 * h, 0), (-.03 * h, .017 * h, .008 * h, .062 * h, -.16), (.03 * h, .017 * h, .008 * h, .062 * h, .16)):
            g = np.array([[math.cos(a) * math.cos(e), math.sin(a) * math.cos(e), math.sin(e)] for e in np.linspace(-1.5, 1.5, 6) for a in np.arange(9) / 8 * 2 * np.pi]); g = np.sign(g) * np.abs(g) ** .55; dz = -.055 * h if sz > .05 * h else 0
            G = g * [sx, sy, sz]; G = np.stack([G[:, 0] * math.cos(tl) - G[:, 2] * math.sin(tl) + x0, G[:, 1] + yb + sy * .9, G[:, 0] * math.sin(tl) + G[:, 2] * math.cos(tl) + zm + dz], 1); TT = np.array([t for i in range(5) for m in range(8) for t in ([i * 9 + m, i * 9 + m + 1, i * 9 + m + 9], [i * 9 + m + 1, i * 9 + m + 10, i * 9 + m + 9])]); pieza('Bottoms', G, np.stack([.1 + .5 * (g[:, 0] + 1) / 2, .1 + .25 * (g[:, 2] + 1) / 2], 1), TT, {one: np.ones(len(G))}, ob)
    # 6. sandalias de madera
    for a in 'LR':
        p = V[used & (V[:, 2] < .03 * h) & ((V[:, 0] > 0) == (a == 'L'))]; x0, x1, y0, y1, z0 = p[:, 0].min(), p[:, 0].max(), p[:, 1].min(), p[:, 1].max(), p[:, 2].min(); G = []; an = np.arange(12) / 12 * 2 * np.pi; e = np.stack([np.sign(np.cos(an)) * np.abs(np.cos(an)) ** .6 * (x1 - x0) / 2 * 1.02 + (x0 + x1) / 2, np.sign(np.sin(an)) * np.abs(np.sin(an)) ** .7 * (y1 - y0) / 2 * 1.06 + (y0 + y1) / 2], 1)
        o_ = lambda s, z: np.column_stack([(e - e.mean(0)) * s + e.mean(0), np.full(12, z)]); B, U, TT = tubo([o_(.02, z0 + .001), o_(1, z0 + .001), o_(1, z0 - .022 * h), o_(.02, z0 - .022 * h)], (.05, .95), np.array([.05, .4, .6, .95])); pieza('Shoes', B, U, TT, {f'{a} Foot': np.ones(len(B))}, Image.new('RGBA', (16, 16), (132, 84, 50, 255)))
    # lo tapado no se dibuja
    tr = c; ta = arm[T].mean(1); cu['T'] = T[((tr[:, 2] < .17 * h) | (np.abs(tr[:, 0]) > xw - .05 * h) & (ta > .5) | (tr[:, 2] > zv - .02 * h) & (ta < .3))]
    return O


def piel_lisa(cu):
    """Medias y breteles pintados en la textura pasan a tono de piel."""
    a = np.array(cu['im'].convert('RGB')).astype(float); mx, mn = a.max(2), a.min(2); bad = ((mx - mn) < .10 * mx) | (mx < 170); bad = np.array(Image.fromarray(np.uint8(bad * 255)).filter(ImageFilter.MaxFilter(13))) > 0; a[bad] = [244, 205, 184]
    cu['im'] = Image.fromarray(np.uint8(a)).convert('RGBA')


def calza(cu, h):
    """Short deportivo oscuro bajo la pollera."""
    arm = sum(w for b, w in cu['W'].items() if any(k in b for k in ('Arm', 'Hand', 'Finger', 'Forearm'))); T = cu['T']; z = cu['V'][T][..., 2]; k = (z.max(1) > .405 * h) & (z.mean(1) < .60 * h) & (arm[T].mean(1) < .1); u, inv = np.unique(T[k], return_inverse=True); cu['T'] = T[~k | (z.min(1) < .425 * h)]
    X = cu['V'][u] + cu['N'][u] * .003; X[:, 2] = np.maximum(X[:, 2], .405 * h)      # ruedo derecho
    return dict(kind='Calza', V=X, N=cu['N'][u], U=np.full((len(u), 2), .5), W={b: w[u] for b, w in cu['W'].items()}, sp=np.zeros(len(u)), T=inv.reshape(-1, 3), im=Image.new('RGBA', (16, 16), (34, 36, 46, 255)))


def cuerpo(id, cara=False):
    nb, nf, sex, h = CUERPOS[id]; vb = abre(nb); vf = abre(nf) if nf != nb else vb
    arm, P, par, order = donor(sex); bi = {b: i for i, b in enumerate(order)}
    raw = [(k, *p[1:]) for k, p in ((p[0], p) for p in vb.parts('Body'))]
    # la cara puede venir de otro avatar: se lleva a la cabeza de este
    kf = uni(vb) / uni(vf)
    face = [(k, m, (V - vf.J['Head']) * kf + vb.J['Head'], N, U, W, sp, T) for k, m, V, N, U, W, sp, T in vf.parts('Face') if 'EyeExtra' not in k]
    M = {}
    if cara:
        g = gestos(vf) if type(vf) is not Sk else None; M = {k: {n: d * kf for n, d in g[k][2].items()} for k in g} if g else {k: {n: d * kf for n, d in x.items()} for k, x in prestar(vf, vf.parts('Face'), sex).items()}
    top = max(p[2][np.unique(p[7])][:, 2].max() for p in face); z0 = min(p[2][:, 2].min() for p in raw); s = h * .955 / (top - z0)
    J = {b: (p - [0, 0, z0]) * s for b, p in vb.J.items()}
    # --- piezas y zonas
    P2 = []
    for k, m, V, N, U, W, sp, T in raw + face:
        kind = next((c for c in ('FaceMouth', 'EyeWhite', 'FaceEyeline', 'FaceEyelash', 'FaceBrow', 'EyeIris', 'EyeHighlight', 'Face_00', 'HairBack', 'Body', 'Tops', 'Onepice', 'Bottoms', 'Shoes', 'Accessory', 'Cinto', 'Bolsillos') if c in k), k)
        P2.append(dict(kind=kind, V=(V - [0, 0, z0]) * s, N=N, U=U, W=W, sp=sp, T=T, M=M.get(k), im=vb.img(m) if (k, m) in [(r[0], r[1]) for r in raw] else vf.img(m)))
    P2 = [p for p in P2 if p['kind'] != 'HairBack']; YU = id.endswith('_yukata') and '_toalla' not in id
    if id == 'f_akai': P2 = [p for p in P2 if p['kind'] not in ('Tops', 'Onepice', 'Bottoms', 'Accessory')]
    if id in ('f_colegio', 'f_blusa', 'f_marina', 'f_capa', 'f_noche', 'f_gala', 'f_miko'): P2.append(calza(next(p for p in P2 if p['kind'] == 'Body'), (top - z0) * s))
    if YU:
        P2 = [p for p in P2 if p['kind'] not in ('Tops', 'Onepice', 'Bottoms', 'Shoes', 'Accessory')]; piel_lisa(next(p for p in P2 if p['kind'] == 'Body')); P2 += yukata(next(p for p in P2 if p['kind'] == 'Body'), (top - z0) * s, sex, J)
    if '_toalla' in id:
        P2 = [p for p in P2 if p['kind'] not in ('Tops', 'Onepice', 'Bottoms', 'Shoes', 'Accessory')]; cu = next(p for p in P2 if p['kind'] == 'Body'); hh = (top - z0) * s; P2.append(toalla(cu, hh, sex))
        # bajo la toalla no hay cuerpo; lo que la textura trae pintado (medias, breteles) pasa a tono de piel
        z = cu['V'][cu['T']].mean(1)[:, 2]; bz = sum(w for b, w in cu['W'].items() if any(k in b for k in ('Arm', 'Hand', 'Finger', 'Forearm')))[cu['T']].mean(1); cu['T'] = cu['T'][~((z > .33 * hh) & (z < (.715 if sex == 'f' else .565) * hh) & (bz < .35))]
        piel_lisa(cu)
    if cara: YU = False; P2 = [p for p in P2 if p['kind'] in PIEZAS]
    # --- lo que la textura deja transparente (monios y puntillas que ese modelo no usa) no se dibuja
    for p in list(P2):
        if p['kind'] not in ('Tops', 'Onepice', 'Bottoms', 'Shoes', 'Accessory') or not p['im']: continue
        al = np.array(p['im'])[..., 3]; h_, w_ = al.shape; q = p['U'][p['T']]; bar = np.array([[1, 0, 0], [0, 1, 0], [0, 0, 1], [1, 1, 1], [2, 2, 1], [1, 2, 2], [2, 1, 2]], float); bar /= bar.sum(1, keepdims=True)
        c = np.einsum('bk,tkc->tbc', bar, q) % 1.0; a = al[np.clip((c[..., 1] * h_).astype(int), 0, h_ - 1), np.clip((c[..., 0] * w_).astype(int), 0, w_ - 1)]
        if id in RECORTE and not cara:      # borde de tela dibujado con transparencia: esos triangulos van con recorte, enteros
            p['T'] = p['T'][a.max(1) > 20]
            if not len(p['T']): continue
            u = p['U'][np.unique(p['T'])]; p['lohi'] = (np.clip(u.min(0) - .004, 0, 1), np.clip(u.max(0) + .004, 0, 1))
            if p['kind'] in ('Tops', 'Onepice', 'Bottoms', 'Shoes', 'Accessory'): p['kind'] += '_borde'
        else: p['T'] = p['T'][a.mean(1) > 96]
    P2 = [p for p in P2 if len(p['T'])]
    # --- piel tapada por la ropa: no se dibuja (ahorra y no asoma al moverse)
    cl = [p for p in P2 if p['kind'].split('_')[0] in ('Tops', 'Onepice', 'Bottoms', 'Shoes', 'Falda')]
    if cl:
        CV = np.concatenate([p['V'] for p in cl]); off = 0; CT_ = []
        for p in cl: CT_.append(p['T'] + off); off += len(p['V'])
        tree = BVHTree.FromPolygons(CV.tolist(), np.concatenate(CT_).tolist())
    for p in P2:
        if p['kind'] != 'Body': continue
        used = np.unique(p['T']); cov = np.zeros(len(p['V']), bool)
        for i in used if '_toalla' not in id else []:
            v, n = p['V'][i], p['N'][i]; hit = tree.ray_cast(Vector(v - n * .004), Vector(n), .05)
            if hit[0] is None and (.44 if any(q['kind'] == 'Calza' for q in P2) else .30) * h < v[2] < .60 * h: hit = tree.ray_cast(Vector(v), Vector((v[0] * .0 + n[0], n[1], 0)).normalized() if abs(n[2]) < .95 else Vector((0, 1, 0)), .30)
            cov[i] = hit[0] is not None and not (id == 'm_ren' and v[2] > J['Neck'][2] - .03 and abs(v[0]) < .13)      # bajo el cuello alto queda el cuello: con otra ropa se ve
        # se conserva una franja de un triangulo alrededor de lo visible
        T = p['T']; vis = ~cov[T].all(1); near = np.zeros(len(p['V']), bool); near[T[vis]] = True; p['T'] = T[near[T].any(1)]; print('   piel', len(T), '->', len(p['T']))
    if id == 'm_ren' and not cara:      # la cadenita, siempre por encima de la tela
        t = next(p for p in P2 if p['kind'] == 'Tops'); tr = BVHTree.FromPolygons(t['V'].tolist(), t['T'].tolist())
        for p in P2:
            if p['kind'] != 'Accessory': continue
            p['V'] = p['V'].copy(); q = p['V']; us = np.unique(p['T']); D = np.zeros(len(q)); D[:] = 9; NR = np.zeros_like(q)
            for i in us:
                c, n, _, dist = tr.find_nearest(Vector(q[i]), .05)
                if c is not None: D[i] = (Vector(q[i]) - c).dot(n); NR[i] = n
            d = np.array([D[us[((q[us] - x) ** 2).sum(1) < .0001]].min() for x in q[us]]); q[us] += NR[us] * np.where(d < 1, np.clip(.0035 - d, 0, .03), 0)[:, None]; print('   cadenita', int((d < .0035).sum()), 'de', len(us))
    if id == 'm_ren':      # los dientes, un poco atras: con la boca cerrada asomaban entre los labios
        for p in P2:
            if p['kind'] == 'FaceMouth': p['V'] = p['V'] + [0, .014, 0]
    # --- atlas
    cell = {'Body': (0, 0, 512), 'Tops': (512, 0, 512), 'Onepice': (512, 0, 512), 'Face_00': (0, 512, 512), 'Bottoms': (512, 512, 256), 'Shoes': (768, 512, 256), 'EyeIris': (512, 768, 128), 'EyeWhite': (640, 768, 128), 'EyeHighlight': (512, 896, 128), 'FaceMouth': (640, 896, 128), 'FaceEyelash': (768, 768, 128), 'FaceEyeline': (896, 768, 128), 'FaceBrow': (768, 896, 128), 'Accessory': (896, 896, 128), 'Falda': (512, 0, 512), 'Calza': (1016, 1016, 8)}
    zone = {'Body': 5, 'Face_00': 5, 'Tops': 1, 'Onepice': 1, 'Bottoms': 2, 'Shoes': 3, 'EyeIris': 7, 'EyeHighlight': 6, 'FaceEyelash': 8, 'FaceEyeline': 6, 'FaceBrow': 8, 'EyeWhite': 0, 'FaceMouth': 0, 'Accessory': 0, 'Falda': 1, 'Calza': 0}
    for k in ('Tops', 'Onepice', 'Bottoms', 'Shoes', 'Accessory'): cell[k + '_borde'] = cell[k]; zone[k + '_borde'] = zone[k] + .5      # media zona = con recorte
    L2 = 1024
    if id == 'f_hoshi': cell.update({'Bottoms': (0, 0, 512), 'Body': (512, 512, 256)}); cell = {k: tuple(2 * x for x in c) for k, c in cell.items()}; L2 = 2048      # su ropa tiene mucho dibujo: lamina doble y el jean en el lugar grande
    if id == 'm_ren': cell.update({'Bottoms': (512, 0, 512), 'Tops': (512, 512, 256), 'Accessory': (896, 896, 64), 'Cinto': (960, 896, 64), 'EyeHighlight': (960, 960, 64), 'Bolsillos': (512, 896, 128)}); zone.update({'Cinto': 0, 'Bolsillos': 2}); cell = {k: tuple(2 * x for x in c) for k, c in cell.items()}; L2 = 2048
    if id == 'm_ren':      # dos mallas con la misma lamina: el mismo recorte para las dos
        for k in {p['kind'] for p in P2}: q = np.concatenate([p['U'][np.unique(p['T'])] for p in P2 if p['kind'] == k]); [p.update(lohi=(np.clip(q.min(0) - .004, 0, 1), np.clip(q.max(0) + .004, 0, 1))) for p in P2 if p['kind'] == k]
    A = np.zeros((L2, L2, 4), np.uint8); ref = {}
    for p in P2:
        x, y, c = cell[p['kind']]; z = int(zone[p['kind']]); im = p['im'] or Image.new('RGBA', (8, 8), (255, 255, 255, 255))
        # el recorte usa el rectangulo de UV que de verdad se ve
        uv = p['U'][np.unique(p['T'])]; lo, hi = np.clip(uv.min(0) - .004, 0, 1), np.clip(uv.max(0) + .004, 0, 1); w_, h_ = im.size
        if 'lohi' in p: lo, hi = p['lohi']
        if YU and p['kind'].split('_')[0] in ('Tops', 'Falda', 'Bottoms', 'Accessory', 'Shoes'): lo, hi = np.zeros(2), np.ones(2)      # varias piezas comparten la tela
        a = np.array(im).astype(np.float32); al = a[..., 3:] / 255; blur = np.array(Image.fromarray(np.uint8(np.dstack([a[..., :3] * al, a[..., 3]]))).filter(ImageFilter.GaussianBlur(12))).astype(np.float32); fill = blur[..., :3] / np.maximum(blur[..., 3:] / 255, .02); rgb = np.where(al > .5, a[..., :3], np.clip(fill, 0, 255))      # el color sigue por debajo del borde
        corte = p['kind'].endswith('_borde')
        q = Image.fromarray(np.uint8(np.dstack([rgb, a[..., 3]]))).crop((int(lo[0] * w_), int(lo[1] * h_), max(int(math.ceil(hi[0] * w_)), int(lo[0] * w_) + 1), max(int(math.ceil(hi[1] * h_)), int(lo[1] * h_) + 1)))
        r, g, b_, aa = q.split(); q = np.dstack([np.array(k.resize((c, c), Image.LANCZOS)) for k in (r, g, b_, aa)])
        alfa = q[..., 3].copy()
        hsv = np.array(Image.fromarray(q[..., :3]).convert('HSV')).astype(float) / 255; H_, S_, L_ = hsv[..., 0], hsv[..., 1], hsv[..., 2]
        if z == 5: q[..., 3] = 255 * ((H_ < .11) | (H_ > .95)) * (S_ < .55) * smooth(.45, .62, L_)      # medias y ropa pintadas no toman el tono de la piel
        elif z == 1 and id == 'f_uni' or z == 1 and id == 'm_uni': q[..., 3] = 255 * smooth(.62, .45, L_) * (S_ > .08) * (S_ < .85) * ((H_ > .5) & (H_ < .8))
        elif z == 1 and id == 'f_verde': q[..., 3] = 255 * ((H_ > .15) & (H_ < .32)) * smooth(.25, .4, S_)
        elif z == 1 and id == 'f_rosa': q[..., 3] = 255 * ((H_ > .85) | (H_ < .14)) * smooth(.04, .16, S_)
        elif z == 1 and YU: q[..., 3] = 255 * smooth(.90, .55, L_)
        elif z == 1 and id in ('f_colegio', 'm_colegio', 'f_blusa'): q[..., 3] = 255 * smooth(.62, .42, L_)
        elif z == 1 and id == 'm_cardigan': q[..., 3] = 255 * (1 - (S_ > .5) * (L_ > .28)) * smooth(.75, .55, L_)
        elif z in (1, 2, 3, 0): q[..., 3] = 255
        if corte: q[..., 3] = np.where(alfa < 118, alfa * .9, 132 + q[..., 3] * (123 / 255))      # abajo de la mitad se recorta; arriba, cuanto toma el color
        A[y:y + c, x:x + c] = q
        p['uv2'] = np.stack([(x + .5 + (p['U'][:, 0] - lo[0]) / (hi[0] - lo[0]) * (c - 1)) / L2, 1 - (y + .5 + (p['U'][:, 1] - lo[1]) / (hi[1] - lo[1]) * (c - 1)) / L2], 1)
        if z in (1, 2, 3, 5, 7, 8):
            # tono medio de lo que se ve, pesado por superficie
            t = p['T']; c3 = p['uv2'][t].mean(1); px = A[np.clip(((1 - c3[:, 1]) * L2).astype(int), 0, L2 - 1), np.clip((c3[:, 0] * L2).astype(int), 0, L2 - 1)]; on = px[:, 3] > 128; ar = np.linalg.norm(np.cross(p['V'][t[:, 1]] - p['V'][t[:, 0]], p['V'][t[:, 2]] - p['V'][t[:, 0]]), axis=1)
            if on.sum() > 3: v = np.average(lin(px[on, :3] / 255.), axis=0, weights=ar[on] + 1e-9); ref.setdefault(str(z), []).append((v, ar[on].sum()))
    if cara:      # misma cuenta que rest(): la cabeza no gira, solo se corre; aca queda con origen en su articulacion
        V, T, U, Z, NN, off, D = [], [], [], [], [], 0, {g: [] for g in GESTOS}
        for p in P2:
            u, inv = np.unique(p['T'], return_inverse=True); V.append((p['V'] - (J['Head'] if 1 else 0))[u]); T.append(inv.reshape(-1, 3) + off); U.append(p['uv2'][u]); NN.append(p['N'][u]); Z.append(np.full(len(u), zone[p['kind']])); off += len(u)
            for g in GESTOS: D[g].append(p['M'][g][u] * s if p['M'] else np.zeros((len(u), 3)))
        V, T, U, Z, NN = (np.concatenate(x) for x in (V, T, U, Z, NN)); me = bpy.data.meshes.new('Cara'); me.from_pydata(V.tolist(), [], T.tolist()); me.uv_layers.new(name='UVMap').data.foreach_set('uv', U[T].reshape(-1))
        ca = me.color_attributes.new(name='Col', type='FLOAT_COLOR', domain='CORNER'); cc = np.zeros((T.size, 4)); cc[:, 0] = Z[T].reshape(-1) / 8.; cc[:, 3] = 1; ca.data.foreach_set('color', cc.reshape(-1)); me.color_attributes.active_color = ca; me.color_attributes.render_color_index = 0
        o = bpy.data.objects.new('Cara', me); bpy.context.scene.collection.objects.link(o)
        for f in me.polygons: f.use_smooth = True
        me.normals_split_custom_set_from_vertices((NN / np.maximum(np.linalg.norm(NN, axis=1, keepdims=True), 1e-9)).tolist()); o.shape_key_add(name='Basis')
        for g in GESTOS: o.shape_key_add(name=g).data.foreach_set('co', (V + np.concatenate(D[g])).reshape(-1))
        me.materials.append(bpy.data.materials.new('P_hero'))
        for q in list(bpy.data.objects):
            if q is not o: bpy.data.objects.remove(q)
        bpy.ops.export_scene.gltf(filepath=f'{OUT}/cara_{id}.glb', export_format='GLB', export_animations=False, export_yup=True, export_skins=False, export_morph=True, export_morph_normal=False, export_morph_tangent=False, export_materials='EXPORT', export_vertex_color='ACTIVE', export_image_format='NONE')
        print('OK cara', id, len(V), 'vertices', len(T), 'tri'); return
    ref = {k: [float(x) for x in sum(v * w for v, w in l) / sum(w for _, w in l)] for k, l in ref.items()}
    os.makedirs(OUT, exist_ok=True); Image.fromarray(A, 'RGBA').save(f'{OUT}/{id}.png', optimize=True)
    # --- pesos y pose de reposo del esqueleto comun, con los largos propios
    if id in PROPIOS:      # la punta de cada dedo tiene su articulacion, como en el modelo
        bpy.ops.object.select_all(action='DESELECT'); bpy.context.view_layer.objects.active = arm; bpy.ops.object.mode_set(mode='EDIT'); eb = arm.data.edit_bones; iv = arm.matrix_world.inverted()
        for b in [f'{a} Finger{f}' for a in 'LR' for f in range(5)]:
            m = eb['Bip01 ' + b + '1']; n = eb.new('Bip01 ' + b + '2'); P[b + '2'] = P[b + '1'] + (P[b + '1'] - P[b]) * .7; n.length = m.length; q = m.matrix.copy(); q.translation = iv @ Vector(P[b + '2']); n.matrix = q; n.parent = m; n.use_deform = True; par[b + '2'] = b + '1'; order.append(b + '2')
        bpy.ops.object.mode_set(mode='OBJECT'); bi = {b: i for i, b in enumerate(order)}
    MAIN = {'Pelvis': 'Spine', 'Spine': 'Spine1', 'Spine1': 'Spine2', 'Spine2': 'Neck', 'Neck': 'Head'}
    for a in 'LR':
        MAIN.update({f'{a} Clavicle': f'{a} UpperArm', f'{a} UpperArm': f'{a} Forearm', f'{a} Forearm': f'{a} Hand', f'{a} Hand': f'{a} Finger2', f'{a} Thigh': f'{a} Calf', f'{a} Calf': f'{a} Foot'})
        for f in range(5): MAIN[f'{a} Finger{f}'] = f'{a} Finger{f}1'; MAIN[f'{a} Finger{f}1'] = f'{a} Finger{f}2'
    R = {}
    for b in order:
        if b in MAIN and b in J and MAIN[b] in J and MAIN[b] in P: R[b] = np.array(Vector(P[MAIN[b]] - P[b]).rotation_difference(Vector(J[MAIN[b]] - J[b])).to_matrix())
        elif b == 'Head' or b.endswith('Foot') or b.endswith('Toe0'): R[b] = np.eye(3)
        else: R[b] = R[par[b]] if par[b] else np.eye(3)
        if b not in J: J[b] = J[par[b]] + R[b] @ (P[b] - P[par[b]])
    Q = {}
    for b in order: Q[b] = J[b].copy() if par[b] is None else Q[par[b]] + R[par[b]].T @ (J[b] - J[par[b]])
    def rest(V, W):
        X = np.zeros_like(V)
        for b in order: X += W[:, [bi[b]]] * ((V - J[b]) @ R[b] + Q[b])
        return X
    for p in P2:
        W = np.zeros((len(p['V']), len(order)))
        for b, w in p['W'].items():
            while b not in bi: b = b[:-1] if 'Finger' in b and len(b) > 9 else b[0] + ' Hand' if 'Finger' in b else 'Pelvis'
            W[:, bi[b]] += w
        if p['kind'].split('_')[0] in ('Onepice', 'Tops') and id in ('f_uni', 'f_verde', 'f_rosa', 'f_blanco') or p['kind'].split('_')[0] in ('Bottoms', 'Tops') and id in ('f_colegio', 'f_blusa', 'f_capa', 'f_noche', 'f_marina', 'f_gala', 'f_miko') and not (p['kind'].startswith('Tops') and id in ('f_colegio', 'f_blusa')) or '_toalla' in id:      # pollera: cuelga de la cadera y acompania a cada muslo hacia el ruedo
            v = p['V']; hip = J['Pelvis'][2]; sk = (v[:, 2] < hip + .02) & (np.abs(v[:, 0]) < .34) & ((W[:, bi['L Hand']] + W[:, bi['R Hand']] + W[:, bi['L Forearm']] + W[:, bi['R Forearm']]) < .01)
            low = v[sk][:, 2].min() if sk.any() else 0; dn = np.clip((hip + .02 - v[:, 2]) / max(hip + .02 - low, .05), 0, 1); lr = np.clip(.5 + v[:, 0] / .20, 0, 1); g = (dn * .72)[:, None]
            one = lambda b: np.eye(len(order))[bi[b]]; W = np.where(sk[:, None], one('Pelvis') * (1 - g) + g * (lr[:, None] * one('L Thigh') + (1 - lr[:, None]) * one('R Thigh')), W)
        if p['kind'] == 'Falda':      # hasta el tobillo: arriba la cadera, despues cada muslo y abajo la pantorrilla
            v = p['V']; hip, kn = J['Pelvis'][2], J['L Calf'][2]; one = lambda b: np.eye(len(order))[bi[b]]; q = np.clip((kn + .06 - v[:, 2]) / .14, 0, 1)[:, None]; lr = np.clip(.5 + v[:, 0] / .22, 0, 1)[:, None]; g = (np.clip((hip + .02 - v[:, 2]) / (hip - kn), 0, 1) * .85)[:, None]; g += (1 - g) * q; c = q      # de la rodilla para abajo manda la pantorrilla: arrodillada, la tela se dobla con la pierna
            leg = lambda a: one(f'{a} Thigh') * (1 - c) + one(f'{a} Calf') * c
            W = one('Pelvis') * (1 - g) + g * (lr * leg('L') + (1 - lr) * leg('R'))
        ix = np.argsort(-W, 1)[:, 4:]; np.put_along_axis(W, ix, 0, 1); W[W < .02] = 0; W /= np.maximum(W.sum(1, keepdims=True), 1e-6); p['Wm'] = W; p['X'] = rest(p['V'], W)
    lift = min(p['X'][np.unique(p['T'])][:, 2].min() for p in P2)
    for p in P2: p['X'][:, 2] -= lift
    for b in order: Q[b] = Q[b] - [0, 0, lift]
    # --- armazon con los largos propios
    bpy.ops.object.select_all(action='DESELECT'); bpy.context.view_layer.objects.active = arm; bpy.ops.object.mode_set(mode='EDIT'); inv = arm.matrix_world.inverted()
    for b in arm.data.edit_bones: b.use_connect = False
    mt4 = {b.name: b.matrix.copy() for b in arm.data.edit_bones}
    for b in arm.data.edit_bones: m = mt4[b.name]; m.translation = inv @ Vector(Q[b.name[6:]]); b.matrix = m
    bpy.ops.object.mode_set(mode='OBJECT')
    objs = []
    L0 = {'Body': 1., 'Shoes': 1., 'Face_00': 1., 'FaceMouth': .4} if id == 'f_akai' else {'Body': .7, 'Tops': .6, 'Bottoms': .42, 'Shoes': .45, 'Accessory': .6, 'Face_00': 1., 'FaceMouth': .5} if id == 'f_hoshi' else {'Body': .7, 'Tops': .5, 'Bottoms': .40, 'Shoes': .45, 'Accessory': .5, 'Cinto': .6, 'Bolsillos': .35, 'Face_00': 1., 'FaceMouth': .5} if id == 'm_ren' else {'Body': .55, 'Tops': .75, 'Onepice': .85, 'Bottoms': .6, 'Shoes': .55, 'Face_00': .85, 'FaceMouth': .25, 'Accessory': .5}; L1 = {'Body': .14 if id != 'f_akai' else .2, 'Tops': .24, 'Onepice': .28, 'Bottoms': .24, 'Shoes': .16, 'Tops_borde': .5, 'Onepice_borde': .5, 'Bottoms_borde': .5, 'Face_00': .22, 'FaceEyeline': .3, 'FaceEyelash': .3, 'FaceBrow': .3, 'EyeIris': .3, 'EyeWhite': 1., 'Accessory': .2, 'Falda': .35, 'Calza': .5}
    for lod, K in ((0, L0), (1, L1)):
        part = []
        for p in P2:
            if lod and p['kind'].replace('_borde', '') not in K: continue
            part.append(make('p', p['X'], p['T'], p['uv2'], np.full(len(p['X']), zone[p['kind']]), p['Wm'], order, max(int(len(p['T']) * K.get(p['kind'].replace('_borde', ''), 1.)), 12)))
        objs.append(join(f'Body_LOD{lod}', part, arm))
    arm.name = 'Skel'; export(f'{OUT}/{id}.glb', objs, arm)
    f = next(p for p in P2 if p['kind'] == 'Face_00')['X']; eye = Q['Head'][2] + ojo(vf)[2] * kf * s
    json.dump({'sex': sex, **({'propio': True} if id in PROPIOS else {}), 'ref': ref, 'eye_z': float(eye), 'eye_y': float(f[np.abs(f[:, 2] - eye) < .02][:, 1].min()), 'extra': False, 'height': h, 'k': s * uni(vb), 'top': float(max(p['X'][:, 2].max() for p in P2))}, open(f'{OUT}/{id}.json', 'w')); print('OK', id, {k: [round(x, 3) for x in v] for k, v in ref.items()})


def pelo(id):
    v = abre(PELOS[id]); bpy.ops.wm.read_factory_settings(use_empty=True); ps = [(v, *p) for p in v.parts('Hair') + [p for p in v.parts('Body') if 'HairBack' in p[0]]]
    if type(v) is Sk:
        if not any('HairBack' in p[1] for p in ps):      # sin casquete propio se veria la cabeza entre los mechones
            w = abre('arisa'); ps += [(w, q[0], q[1], (q[2] - w.J['Head']) * uni(v) / uni(w) * 1.01 + v.J['Head'], *q[3:]) for q in w.parts('Body') if 'HairBack' in q[0]]
    n = len(ps); g = 1 if n == 1 else 2; c = 512 // g; A = np.zeros((512, 512, 4), np.uint8)
    if id == 'colitas': ps = [p for p in ps if 'HAIR_02' not in p[1]]; n = 1; g = 1; c = 512      # sin las orejas de gato
    if id == 'largo_b': ps = [p for p in ps if 'HAIR_01' in p[1] or 'HAIR_02' in p[1]]      # sin broches
    if id == 'melena': ps = [p for p in ps if 'HAIR_03' not in p[1]]      # sin los cuernitos
    O = []; cols = []
    for i, (av, k, m, V, N, U, W, sp, T) in enumerate(ps):
        if i > 3: break
        a = np.array(av.img(m) or Image.new('RGBA', (8, 8), (226, 224, 230, 255))); f = m.get('pbrMetallicRoughness', {}).get('baseColorFactor', [1, 1, 1, 1]); im = Image.fromarray(a[..., :3]).resize((c, c), Image.LANCZOS); x, y = (i % g) * c, (i // g) * c
        A[y:y + c, x:x + c, :3] = np.array(im); A[y:y + c, x:x + c, 3] = 255
        u = np.clip(U - np.floor(U.min(0) + 1e-6), 0, 1); uv = np.stack([(x + 2 + u[:, 0] * (c - 4)) / 512, 1 - (y + 2 + u[:, 1] * (c - 4)) / 512], 1); X = (V - v.J['Head']) / uni(v); O.append((X, T, uv)); cols.append(np.array(im).reshape(-1, 3))
        # piezas sueltas y la altura donde nace cada una
        lab = np.unique(np.round(X, 5), axis=0, return_inverse=True)[1].ravel(); L = np.arange(lab.max() + 1)
        while True:
            M = L.copy()
            for a, b in ((0, 1), (1, 2), (2, 0)): np.minimum.at(M, lab[T[:, a]], L[lab[T[:, b]]]); np.minimum.at(M, lab[T[:, b]], L[lab[T[:, a]]])
            M = M[M]
            if (M == L).all(): break
            L = M
        comp = L[lab]; lo = np.full(len(L), 9.); np.minimum.at(lo, comp, X[:, 2])
        if id == 'melena': hi_ = np.full(len(L), -9.); np.maximum.at(hi_, comp, X[:, 2]); cen = np.bincount(comp, np.abs(X[:, 0]), len(L)) / np.maximum(np.bincount(comp, minlength=len(L)), 1); q = comp[T[:, 0]]; T = T[~((lo[q] > .125) & (hi_[q] > .215) & (cen[q] > .028))]; O[-1] = (X, T, uv)      # sin los cuernitos
    Image.fromarray(A, 'RGBA').save(f'{OUT}/pelo_{id}.png', optimize=True); tot = sum(len(t) for _, t, _ in O); objs = []
    for lod, want in ((0, 4200), (1, 1000)):
        objs.append(join(f'Hair_LOD{lod}', [make('p', X, T, uv, np.full(len(X), 4), want=max(int(want * len(T) / tot), 20), weld=1e-4) for X, T, uv in O], None))
    export(f'{OUT}/pelo_{id}.glb', objs, None); r = lin(np.concatenate(cols) / 255.).mean(0); X = np.concatenate([o[0] for o in O])
    json.dump({'ref': [float(x) for x in r], 'top': float(X[:, 2].max())}, open(f'{OUT}/pelo_{id}.json', 'w')); print('OK pelo', id, r)


os.makedirs(OUT, exist_ok=True)
for k, id in zip(sys.argv[3::2], sys.argv[4::2]): {'cuerpo': cuerpo, 'cara': lambda i: cuerpo(i, True), 'pelo': pelo}[k](id)
