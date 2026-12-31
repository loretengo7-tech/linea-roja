"""Escribe un .glb con posicion, normal, UV y codigo de pieza (UV2). Lo usa tools/motos.py."""
import json, struct, os
import numpy as np
from leer_glb import CT, NC


def save(p, nodes):
    B = bytearray(); j = dict(asset=dict(version='2.0'), scene=0, scenes=[dict(nodes=[])], nodes=[], meshes=[], materials=[], accessors=[], bufferViews=[]); mats = {}
    def put(a, kind, ct, target):
        a = np.ascontiguousarray(a, CT[ct])
        while len(B) % 4: B.append(0)
        j['bufferViews'].append(dict(buffer=0, byteOffset=len(B), byteLength=a.nbytes, target=target)); B.extend(a.tobytes()); d = dict(bufferView=len(j['bufferViews']) - 1, componentType=ct, count=a.size // NC[kind], type=kind)
        if kind == 'VEC3' and target == 34962: d['min'] = a.min(0).tolist(); d['max'] = a.max(0).tolist()
        j['accessors'].append(d); return len(j['accessors']) - 1
    for name, prims in nodes.items():
        ps = []
        for m, V, N, U, C, T in prims:
            if not len(T): continue
            q = np.concatenate([np.round(V * 5e3), np.round(N * 60), np.round(U * 8e3), C.reshape(len(V), -1)], 1).astype(np.int64); u = np.unique(T); m_ = np.full(len(V), -1); m_[u] = np.arange(len(u)); _, f, inv = np.unique(q[u], axis=0, return_index=True, return_inverse=True); V, N, U, C, T = V[u][f], N[u][f], U[u][f], C[u][f], inv.ravel()[m_[T]]
            if m not in mats: mats[m] = len(j['materials']); j['materials'].append(dict(name=m))
            at = dict(POSITION=put(V, 'VEC3', 5126, 34962), NORMAL=put(N, 'VEC3', 5126, 34962), TEXCOORD_0=put(U, 'VEC2', 5126, 34962), TEXCOORD_1=put((np.c_[C, C * 0] if C.ndim == 1 else C), 'VEC2', 5126, 34962)); ps.append(dict(attributes=at, indices=put(T.ravel(), 'SCALAR', 5125, 34963), material=mats[m], mode=4))
        j['meshes'].append(dict(name=name, primitives=ps)); j['nodes'].append(dict(name=name, mesh=len(j['meshes']) - 1)); j['scenes'][0]['nodes'].append(len(j['nodes']) - 1)
    while len(B) % 4: B.append(0)
    j['buffers'] = [dict(byteLength=len(B))]; h = json.dumps(j, separators=(',', ':')).encode(); h += b' ' * (-len(h) % 4); os.makedirs(os.path.dirname(p), exist_ok=True)
    open(p, 'wb').write(b'glTF' + struct.pack('<II', 2, 28 + len(h) + len(B)) + struct.pack('<I', len(h)) + b'JSON' + h + struct.pack('<I', len(B)) + b'BIN\0' + bytes(B))
