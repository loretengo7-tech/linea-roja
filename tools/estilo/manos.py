#!/usr/bin/env python3
"""Movimiento de dedos sacado de Handcraft (MIT, Kevin Ngo): para cada gesto, hacia donde apunta cada falange vista desde la palma.

    python3 tools/estilo/manos.py CARPETA_DE_HANDCRAFT      # -> assets/anime/manos.json, que usa src/people/dedos.gd

Se guarda solo la mano derecha a 12 cuadros por segundo; la izquierda es el espejo. Ejes: hacia los dedos, hacia el indice y hacia donde se cierra la mano.
"""
import json, struct, sys
from pathlib import Path
import numpy as np
from scipy.spatial.transform import Rotation as Ro
TOMAS = ['Rest', 'Chill', 'Fidget', 'Easy', 'Gather', 'Wave', 'Two', 'Point', 'Approve', 'Beckon', 'Ripple', 'Fan', 'Halt', 'Circle']; DEDOS = ['thumb', 'index', 'middle', 'ring', 'pinky']; FPS = 12

b = (Path(sys.argv[1]) / 'library/hands.glb').read_bytes(); k = struct.unpack('<I', b[12:16])[0]; g = json.loads(b[20:20 + k]); B = b[28 + k:]; ix = {n.get('name'): i for i, n in enumerate(g['nodes'])}


def lee(i):
    a = g['accessors'][i]; v = g['bufferViews'][a['bufferView']]; t, d = {5126: ('<f4', 1), 5122: ('<i2', 32767), 5120: ('i1', 127)}[a['componentType']]; c = {'SCALAR': 1, 'VEC3': 3, 'VEC4': 4}[a['type']]; assert v.get('byteStride', 0) in (0, c * np.dtype(t).itemsize); return np.frombuffer(B, t, a['count'] * c, v.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, c) / d


pos = lambda n: np.array(g['nodes'][ix[n + '_r']].get('translation', [0, 0, 0.])); uni = lambda a: a / np.linalg.norm(a, axis=-1, keepdims=True)
f = uni(pos('middle_01')); s = pos('index_01') - pos('pinky_01'); s = uni(s - f * (s @ f)); p = np.cross(s, f); M = np.stack([f, s, p]); sal = {}
for n in TOMAS:
    an = next(a for a in g['animations'] if a['name'] == n + '_r'); rot = {}
    for c in an['channels']:
        q = an['samplers'][c['sampler']]; assert c['target']['path'] == 'rotation' and q.get('interpolation', 'LINEAR') == 'LINEAR'; t = lee(q['input'])[:, 0]; v = lee(q['output']).copy(); v *= np.sign((v * np.roll(v, 1, 0)).sum(1, keepdims=True)).cumprod(0) if len(v) > 1 else 1; T = np.arange(0, t[-1], 1 / FPS); T = T if len(T) > 1 else np.array([0, t[-1]]); rot[g['nodes'][c['target']['node']]['name'][:-2]] = Ro.from_quat(np.stack([np.interp(T, t, v[:, i]) for i in range(4)], 1))
    o = []
    for d in DEDOS:
        r1 = rot[d + '_01']; r2 = r1 * rot[d + '_02']; r3 = r2 * rot[d + '_03']; a, e = pos(d + '_02'), pos(d + '_03'); o += [uni(r1.apply(a)), uni(uni(r2.apply(e)) + .8 * uni(r3.apply(e)))]
    o = np.stack(o, 1) @ M.T; sal[n] = {'n': len(o), 'd': np.round(o * 100).astype(int).reshape(-1).tolist()}; print(n, len(o), 'indice', o[0, 2].round(2), o[0, 3].round(2), 'pulgar', o[0, 0].round(2))
f_ = Path(__file__).resolve().parents[2] / 'assets/anime/manos.json'; f_.write_text(json.dumps({'fps': FPS, 'tomas': sal}, separators=(',', ':'))); print(f_.stat().st_size // 1024, 'KB')
