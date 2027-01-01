#!/usr/bin/env python3
"""Deportivos del transito con la misma chapa que los que se manejan: en assets/models/traffic_cars.glb cambia la carroceria y las ruedas de los autos de
tools/autos_toon.py por las de vehicles/<id>/model.glb. La version de 3.000 caras tenia agujeros y el capo roto; de lejos alcanzan los niveles de
detalle que arma Godot al importar. Las ruedas quedan marcadas (UV2.y = 1 a 4) para que giren. La cabina y los vidrios no cambian.
Uso: python3 tools/autos_calle.py      Se puede correr mas de una vez; va despues de car_cabins.py."""
import json, os, struct
import numpy as np
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..') + '/'
TOON = "hachi_86 sakura_s hana_5 rota_7 raijin_vi zeta_35 savia_7 tsubame_2000 oni_r ryu_mk4 kaze_ns fuji_22 hakobu_van".split()
T = {5126: '<f4', 5123: '<u2', 5125: '<u4', 5121: 'u1'}; C = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}


def abrir(p):
    b = open(p, 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20 + n]); d = b[28 + n:]
    def ac(i):
        a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; k = C[a['type']]; t = np.dtype(T[a['componentType']])
        return np.ndarray((a['count'], k), t, d, v.get('byteOffset', 0) + a.get('byteOffset', 0), (v.get('byteStride', 0) or t.itemsize * k, t.itemsize)).copy()
    return j, {n['name']: [({k: ac(i) for k, i in p['attributes'].items()}, ac(p['indices']).ravel().astype('<u4'), p['material']) for p in j['meshes'][n['mesh']]['primitives']] for n in j['nodes'] if 'mesh' in n}


def guardar(p, j, nodos):
    B = bytearray(); o = {k: v for k, v in j.items() if k not in ('accessors', 'bufferViews', 'buffers', 'meshes')}; o.update(accessors=[], bufferViews=[], meshes=[])
    def pon(a, tipo, ct, meta):
        a = np.ascontiguousarray(a); B.extend(b'\0' * (-len(B) % 4)); o['bufferViews'].append(dict(buffer=0, byteOffset=len(B), byteLength=a.nbytes, target=meta)); B.extend(a.tobytes())
        q = dict(bufferView=len(o['bufferViews']) - 1, componentType=ct, count=len(a), type=tipo)
        if meta == 34962 and tipo == 'VEC3': q.update(min=a.min(0).tolist(), max=a.max(0).tolist())
        o['accessors'].append(q); return len(o['accessors']) - 1
    for n in o['nodes']:
        if 'mesh' not in n: continue
        ps = [dict(attributes={k: pon(v.astype('<f4'), 'VEC%d' % v.shape[1], 5126, 34962) for k, v in a.items()}, indices=pon(t, 'SCALAR', 5125, 34963), material=m, mode=4) for a, t, m in nodos[n['name']]]
        n['mesh'] = len(o['meshes']); o['meshes'].append(dict(name=n['name'], primitives=ps))
    B.extend(b'\0' * (-len(B) % 4)); o['buffers'] = [dict(byteLength=len(B))]; h = json.dumps(o, separators=(',', ':')).encode(); h += b' ' * (-len(h) % 4)
    open(p, 'wb').write(b'glTF' + struct.pack('<II', 2, 28 + len(h) + len(B)) + struct.pack('<I', len(h)) + b'JSON' + h + struct.pack('<I', len(B)) + b'BIN\0' + bytes(B))


if __name__ == '__main__':
    F = R + 'assets/models/traffic_cars.glb'; j, N = abrir(F)
    for id in TOON:
        _, M = abrir(R + f'vehicles/{id}/model.glb'); a, t, m = N[id][0]; antes = len(t) // 3
        cab = a['TEXCOORD_1'][t.reshape(-1, 3)[:, 0], 0] > 7.5; partes = [(a, t.reshape(-1, 3)[cab], 0)]
        partes += [(M['body'][0][0], M['body'][0][1].reshape(-1, 3), 0)] + [(M['wheel_' + q][0][0], M['wheel_' + q][0][1].reshape(-1, 3), i + 1) for i, q in enumerate(('fl', 'fr', 'rl', 'rr'))]
        A, I, n = {k: [] for k in ('POSITION', 'NORMAL', 'TEXCOORD_0', 'TEXCOORD_1')}, [], 0
        for b, tr, rueda in partes:
            u, inv = np.unique(tr, return_inverse=True); b = {k: b[k][u].copy() for k in A}
            if rueda: b['TEXCOORD_1'][:, 1] = rueda
            for k in A: A[k].append(b[k])
            I.append(inv.reshape(-1) + n); n += len(u)
        N[id][0] = ({k: np.concatenate(v) for k, v in A.items()}, np.concatenate(I).astype('<u4'), m); print('%-13s %5d -> %5d caras' % (id, antes, len(N[id][0][1]) // 3))
    guardar(F, j, N)
