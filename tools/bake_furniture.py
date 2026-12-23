"""Pasa furniture.glb a furniture.bin: cada mueble por separado, listo para leer sin cargar el catalogo entero.

El juego junta los muebles de cada ambiente en una sola malla (HomePack), y para eso necesita los vertices en memoria:
pedirselos a la placa de video en pleno juego cuesta una pausa por mueble. Formato:
  int32 largo del indice, indice JSON {id: [desde, comprimido, crudo, [[rol, vertices, indices], ...], [aabb x6]]}, datos zlib.
  Por superficie: posicion f32x3, normal f32x3, color f32x4, uv f32x2, indices i32 (frente horario, como Godot).
"""
import json, struct, sys, zlib
import numpy as np

SRC, DST = (sys.argv[1:] + ['assets/models/furniture.glb', 'assets/models/furniture.bin'])[:2]
raw = open(SRC, 'rb').read()
n = struct.unpack('<I', raw[12:16])[0]
g = json.loads(raw[20:20 + n])
b = raw[20 + n + 8:]
T = {5120: 'i1', 5121: 'u1', 5122: '<i2', 5123: '<u2', 5125: '<u4', 5126: '<f4'}
C = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}


def acc(i):
    a = g['accessors'][i]
    v = g['bufferViews'][a['bufferView']]
    k = C[a['type']]
    o = v.get('byteOffset', 0) + a.get('byteOffset', 0)
    d = np.dtype(T[a['componentType']])
    st = v.get('byteStride', d.itemsize * k)
    r = np.ndarray((a['count'], k), d, b, o, (st, d.itemsize))
    r = r.astype('f4') / {'u1': 255., 'u2': 65535.}.get(d.str[1:], 1.) if a.get('normalized') else r.copy()
    return r


idx, blob, at = {}, [], 0
for nd in g['nodes']:
    if 'mesh' not in nd:
        continue
    assert not any(k in nd for k in ('translation', 'rotation', 'scale', 'matrix')), nd['name']
    parts, info, lo, hi = [], [], np.full(3, 1e9), np.full(3, -1e9)
    for p in g['meshes'][nd['mesh']]['primitives']:
        a = p['attributes']
        q = lambda x, s: (np.round(x * s) / s).astype('<f4')
        v = q(acc(a['POSITION']).astype('f8'), 8192.)
        nr = q(acc(a['NORMAL']).astype('f8'), 512.)
        c = np.ones((len(v), 4), 'f4') if 'COLOR_0' not in a else acc(a['COLOR_0']).astype('f4')
        c = c if c.shape[1] == 4 else np.hstack([c, np.ones((len(c), 1), 'f4')])
        uv = q(acc(a['TEXCOORD_0']).astype('f8'), 4096.) if 'TEXCOORD_0' in a else np.zeros((len(v), 2), '<f4')
        ix = acc(p['indices']).reshape(-1, 3).astype('<i4')[:, [0, 2, 1]]
        parts += [v.tobytes(), nr.tobytes(), q(c.astype('f8'), 1024.).tobytes(), uv.tobytes(), ix.tobytes()]
        info.append([g['materials'][p['material']]['name'][2:], len(v), ix.size])
        lo, hi = np.minimum(lo, v.min(0)), np.maximum(hi, v.max(0))
    d = b''.join(parts)
    z = zlib.compress(d, 9)
    idx[nd['name']] = [at, len(z), len(d), info, [round(float(x), 5) for x in (*lo, *(hi - lo))]]
    blob.append(z)
    at += len(z)
h = json.dumps(idx, separators=(',', ':')).encode()
open(DST, 'wb').write(struct.pack('<I', len(h)) + h + b''.join(blob))
print('BIN', len(idx), 'muebles', at // 1024, 'KB', sum(i[1] for e in idx.values() for i in e[3]), 'vertices')
