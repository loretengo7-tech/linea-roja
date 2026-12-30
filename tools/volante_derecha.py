#!/usr/bin/env python3
"""Pasa el volante a la derecha, como en Japon, en todos los autos con cabina propia: espeja la cabina en assets/models/cabinas.glb y traffic_cars.glb,
el asiento y el volante en traffic.json y los ojos en vehicles/<id>/vehicle.tres. Los importados que traen interior de fabrica quedan como son.
Si ya esta a la derecha no hace nada. Uso: python3 tools/volante_derecha.py (despues de car_cabins.py o ajustar_cabinas.py)"""
import json, os, re, struct
import numpy as np
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
T = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}; C = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}

def abrir(p):
    d = bytearray(open(p, 'rb').read()); n = struct.unpack('<I', d[12:16])[0]
    return d, json.loads(d[20:20 + n].decode()), 28 + n

def cols(d, j, base, i):
    a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; o = base + v.get('byteOffset', 0) + a.get('byteOffset', 0); t = T[a['componentType']]; c = C[a['type']]
    st = v.get('byteStride', 0) or c * np.dtype(t).itemsize
    return [np.ndarray((a['count'],), t, d, o + k * np.dtype(t).itemsize, (st,)) for k in range(c)]

def espeja(d, j, b, p, cual):
    """cual(uv) -> que vertices son de la cabina (None: todos)."""
    at = p['attributes']; X = cols(d, j, b, at['POSITION'])[0]; m = np.ones(len(X), bool) if cual is None else cual
    X[m] = -X[m]
    if 'NORMAL' in at: N = cols(d, j, b, at['NORMAL'])[0]; N[m] = -N[m]
    if 'TANGENT' in at: G = cols(d, j, b, at['TANGENT']); G[0][m] = -G[0][m]; G[3][m] = -G[3][m]
    I = cols(d, j, b, p['indices'])[0]; tri = I.reshape(-1, 3).copy() if I.flags['C_CONTIGUOUS'] else np.array(I).reshape(-1, 3)
    k = m[tri[:, 0].astype(int)]; tri[k] = tri[k][:, ::-1]; I[:] = tri.ravel()
    return int(m.sum())

fj = R + '/assets/models/traffic.json'; info = json.load(open(fj)); van = [k for k, v in info.items() if 'seat' in v and v['seat'][0] < 0]
if not van: print('ya esta a la derecha'); raise SystemExit
fc = R + '/assets/models/cabinas.glb'; dc, jc, bc = abrir(fc); hechas = set()
for nd in jc['nodes']:
    if 'mesh' not in nd or nd['name'] not in van or nd['mesh'] in hechas: continue      # la malla del volante es simetrica: solo cambia de lugar
    hechas.add(nd['mesh']); print('cabina', nd['name'], sum(espeja(dc, jc, bc, p, None) for p in jc['meshes'][nd['mesh']]['primitives']))
ft = R + '/assets/models/traffic_cars.glb'; dt, jt, bt = abrir(ft)
for nd in jt['nodes']:
    if 'mesh' not in nd or nd['name'] not in van: continue
    p = jt['meshes'][nd['mesh']]['primitives'][0]; con = os.path.exists(R + '/vehicles/%s/atlas.png' % nd['name'])
    U = np.array(cols(dt, jt, bt, p['attributes']['TEXCOORD_1' if con else 'TEXCOORD_0'])[0]); cab = U > 7.5 if con else (U > 9.9) & (U < 11.0)
    print('transito', nd['name'], espeja(dt, jt, bt, p, cab))
for k in van:
    info[k]['seat'][0] *= -1; info[k]['volante'][0] *= -1
    if 'eye' in info[k]: info[k]['eye'][0] *= -1
    f = R + '/vehicles/%s/vehicle.tres' % k
    if os.path.exists(f):
        s = open(f).read(); n = re.sub(r'(?m)^(cockpit_camera = Vector3\()-', r'\1', s); print(k, 'ojos' if n != s else 'SIN OJOS'); open(f, 'w').write(n)
open(fc, 'wb').write(dc); open(ft, 'wb').write(dt); json.dump(info, open(fj, 'w'))
