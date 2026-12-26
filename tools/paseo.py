#!/usr/bin/env python3
"""Botes de cisne, globos aerostaticos, veleros y gaviotas de Sketchfab (creditos en LICENCIAS.md), livianos y con color por vertice.
Uso: python3 tools/paseo.py CARPETA      (CARPETA/{cisne3,globo,vel2,gav3}/m.glb; necesita bpy) -> assets/models/paseo.bin
Formato: largo del encabezado (u32), json {id: [primer vertice, cantidad, material]}, y por vertice 9 float32: lugar, normal, color sRGB."""
import sys, os, json, struct
import numpy as np
C = sys.argv[1]; sys.argv = sys.argv[:1]
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pueblito_modelos import leer, simplificar, normales
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
S = lambda c: np.where(c <= .0031308, c * 12.92, 1.055 * np.maximum(c, 1e-9) ** (1 / 2.4) - .055)
idx, blob, at = {}, [], 0
for id, (n, tri, alto) in {'cisne': ('cisne3', 5200, 2.75), 'globo': ('globo', 2600, 21.0), 'velero': ('vel2', 1500, 13.5), 'gaviota': ('gav3', 400, .19)}.items():
    Q, imgs, tex, j = leer(f'{C}/{n}/m.glb'); P = []
    tot = sum(len(q[5]) for q in Q)
    for nom, m, V, N, U, T in Q:
        pb = j['materials'][m].get('pbrMetallicRoughness', {}); c = S(np.array(pb.get('baseColorFactor', [1, 1, 1, 1])[:3], float)); K = np.tile([*c, 1.], (len(V), 1))
        if 'baseColorTexture' in pb:
            im = np.asarray(tex(m).convert('RGB'), float) / 255; h, w = im.shape[:2]; q = U - np.floor(U); K[:, :3] = im[np.minimum((q[:, 1] * h).astype(int), h - 1), np.minimum((q[:, 0] * w).astype(int), w - 1)]
        k = max(int(tri * len(T) / tot), min(len(T), 40)); v, _, c = simplificar(V, U, K, T, k); P.append((v, c[:, :3]))
    V = np.concatenate([p[0] for p in P]); K = np.concatenate([p[1] for p in P])
    if id == 'gaviota': V = V[:, [0, 2, 1]].reshape(-1, 3, 3)[:, ::-1].reshape(-1, 3); K = K.reshape(-1, 3, 3)[:, ::-1].reshape(-1, 3)      # pico hacia -Z, espalda hacia +Y
    lo, hi = V.min(0), V.max(0); e = alto / (hi[1] - lo[1]); V = (V - [(lo[0] + hi[0]) / 2, lo[1], (lo[2] + hi[2]) / 2]) * e
    N = normales(V) if id == 'gaviota' else np.concatenate([normales(p[0]) for p in P]); print(id, len(V) // 3, 'triangulos', np.round(np.ptp(V, 0), 2)); idx[id] = [at, len(V)]; at += len(V)
    if id == 'gaviota':      # cada mitad por separado: el aleteo es girar una contra la otra
        for lado, sg in (('gaviota_d', 1), ('gaviota_i', -1)):
            q = (V[:, 0] * sg).reshape(-1, 3).mean(1) >= 0; q = np.repeat(q, 3); W = V[q].copy(); W[:, 0] = np.where(W[:, 0] * sg < 0, 0, W[:, 0]); idx[lado] = [sum(len(b) for b in blob), len(W)]; blob.append(np.concatenate([W, N[q], np.clip(K[q], 0, 1)], 1).astype('<f4'))
        del idx['gaviota']; at = sum(len(b) for b in blob); continue
    blob.append(np.concatenate([V, N, np.clip(K, 0, 1)], 1).astype('<f4'))
h = json.dumps(idx).encode(); h += b' ' * (-len(h) % 4)
open(R + '/assets/models/paseo.bin', 'wb').write(struct.pack('<I', len(h)) + h + np.concatenate(blob).tobytes())
