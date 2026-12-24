#!/usr/bin/env python3
"""Autos: triangulos cuyas coordenadas de textura cruzaron el borde de la hoja y quedaron estirados de punta a punta.
Les da vertices propios y lleva el que se paso al borde del que venia.
Uso: coser_uv.py modelo.glb nodo ANCHO [--ver]     ANCHO = parte de la hoja que ocupa la carroceria (0 a 1)"""
import json, struct, sys
import numpy as np
F = {5126: '<f4', 5123: '<u2', 5125: '<u4', 5121: 'u1', 5122: '<i2', 5120: 'i1'}; K = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}


def main(f, nodo, ancho, ver):
    b = open(f, 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20 + n]); bin_ = bytearray(b[20 + n + 8:]); hechos = 0

    def leer(i):
        a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; d = np.dtype(F[a['componentType']]); c = K[a['type']]; paso = v.get('byteStride', 0) or d.itemsize * c
        return np.ndarray((a['count'], c), d, bytes(bin_), v.get('byteOffset', 0) + a.get('byteOffset', 0), (paso, d.itemsize)).copy()

    def guardar(i, x, blanco):      # datos nuevos al final; los viejos quedan para quien los comparta
        while len(bin_) % 4: bin_.append(0)
        c = x.shape[1] * x.itemsize; lleno = (-c) % 4 if blanco == 34962 else 0; crudo = np.hstack([np.ascontiguousarray(x).view('u1').reshape(len(x), -1), np.zeros((len(x), lleno), 'u1')])
        v = {'buffer': 0, 'byteOffset': len(bin_), 'byteLength': crudo.size, 'target': blanco}
        if blanco == 34962: v['byteStride'] = c + lleno
        bin_.extend(crudo.tobytes()); j['bufferViews'].append(v); a = dict(j['accessors'][i], bufferView=len(j['bufferViews']) - 1, count=len(x)); a.pop('byteOffset', 0); j['accessors'].append(a); return len(j['accessors']) - 1
    for nd in j['nodes']:
        if nd.get('name') != nodo or 'mesh' not in nd: continue
        for p in j['meshes'][nd['mesh']]['primitives']:
            if 'TEXCOORD_0' not in p['attributes']: continue
            at = {k: leer(i) for k, i in p['attributes'].items()}; u = at['TEXCOORD_0']; k = 65535. if u.dtype == np.uint16 else 1.; t = leer(p['indices']); ti = t.reshape(-1, 3).copy()
            x = u[:, 0] / k / ancho; mal = np.flatnonzero((np.ptp(x[ti], axis=1) > .6) & (x[ti].max(1) <= 1.001))
            if not len(mal): continue
            m = len(u); at = {q: np.vstack([y, y[ti[mal].ravel()]]) for q, y in at.items()}
            for e, q in enumerate(mal):
                y = x[ti[q]]; izq = y < .5; a = izq if y[izq].sum() < (1 - y[~izq]).sum() else ~izq; z = .998 if a is izq else .001
                for r in range(3):
                    if a[r]: at['TEXCOORD_0'][m + e * 3 + r, 0] = np.round(z * ancho * k) if k > 1 else z * ancho
                ti[q] = [m + e * 3 + r for r in range(3)]
            hechos += len(mal)
            if len(u) + len(mal) * 3 > 65535 and t.dtype == np.uint16: raise SystemExit('demasiados vertices')
            p['attributes'] = {q: guardar(p['attributes'][q], y, 34962) for q, y in at.items()}; p['indices'] = guardar(p['indices'], ti.reshape(-1, 1).astype(t.dtype), 34963)
    print(f, nodo, 'corregidos', hechos)
    if hechos and not ver:
        while len(bin_) % 4: bin_.append(0)
        j['buffers'][0]['byteLength'] = len(bin_); s = json.dumps(j, separators=(',', ':')).encode(); s += b' ' * (-len(s) % 4)
        open(f, 'wb').write(struct.pack('<III', 0x46546C67, 2, 28 + len(s) + len(bin_)) + struct.pack('<II', len(s), 0x4E4F534A) + s + struct.pack('<II', len(bin_), 0x004E4942) + bytes(bin_))


if __name__ == '__main__': main(sys.argv[1], sys.argv[2], float(sys.argv[3]), '--ver' in sys.argv)
