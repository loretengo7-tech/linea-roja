"""Lee un .glb sin dependencias: [(nodo, material, posiciones, normales, uv, triangulos)], imagenes, textura de un material y el json."""
import json, struct, io
import numpy as np
from PIL import Image
CT = {5121: 'u1', 5123: '<u2', 5125: '<u4', 5126: '<f4'}; NC = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}


def leer(p):
    b = open(p, 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20 + n]); B = b[28 + n:]; out = []
    def acc(i):
        a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; c = NC[a['type']]; dt = np.dtype(CT[a['componentType']]); o = v.get('byteOffset', 0) + a.get('byteOffset', 0); st = v.get('byteStride', 0) or dt.itemsize * c
        return np.lib.stride_tricks.as_strided(np.frombuffer(B, 'u1', offset=o), (a['count'], dt.itemsize * c), (st, 1)).copy().view(dt).reshape(-1, c)
    def mat(nd):
        if 'matrix' in nd: return np.array(nd['matrix'], float).reshape(4, 4).T
        T = np.eye(4); T[:3, 3] = nd.get('translation', (0, 0, 0)); x, y, z, w = nd.get('rotation', (0, 0, 0, 1)); R = np.eye(4)
        R[:3, :3] = [[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]
        return T @ R @ np.diag([*nd.get('scale', (1, 1, 1)), 1])
    def walk(i, P):
        nd = j['nodes'][i]; W = P @ mat(nd)
        if 'mesh' in nd:
            for q in j['meshes'][nd['mesh']]['primitives']:
                if q.get('mode', 4) != 4: continue      # lineas y puntos
                A = q['attributes']; V = acc(A['POSITION']).astype(float) @ W[:3, :3].T + W[:3, 3]; N = (acc(A['NORMAL']).astype(float) if 'NORMAL' in A else np.tile([0., 1., 0.], (len(V), 1))) @ np.linalg.inv(W[:3, :3]); N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
                T = acc(q['indices']).reshape(-1, 3).astype(int); T = T[:, ::-1] if np.linalg.det(W[:3, :3]) < 0 else T; out.append((nd.get('name', ''), q.get('material'), V, N, acc(A['TEXCOORD_0']).astype(float) if 'TEXCOORD_0' in A else np.zeros((len(V), 2)), T))
        for k in nd.get('children', []): walk(k, W)
    for r in j['scenes'][0]['nodes']: walk(r, np.eye(4))
    imgs = []
    for m in j.get('images', []): v = j['bufferViews'][m['bufferView']]; o = v.get('byteOffset', 0); imgs.append(Image.open(io.BytesIO(B[o:o + v['byteLength']])).convert('RGBA'))
    def tex(m): return imgs[j['textures'][j['materials'][m]['pbrMetallicRoughness']['baseColorTexture']['index']]['source']]
    return out, imgs, tex, j
