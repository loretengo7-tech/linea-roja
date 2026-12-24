#!/usr/bin/env python3
"""Muebles de estilo anime bajados de Sketchfab (autores en LICENCIAS.md) -> assets/models/furniture_anime.bin + assets/textures/muebles.webp.
Mismo formato que tools/bake_furniture.py. Un id que ya existe reemplaza al mueble propio y se ajusta a su caja, asi las casas guardadas no cambian de lugar.
Uso: python3 tools/muebles_anime.py CARPETA      (CARPETA/<modelo>/m.glb; necesita bpy)"""
import sys, os, re, json, struct, zlib
import numpy as np
from PIL import Image
C = sys.argv[1]; sys.argv = [sys.argv[0], C]
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pueblito_modelos import leer, simplificar, normales, pintada
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
AT, CEL = 1024, 256; atlas = Image.new('RGB', (AT, AT), (150, 140, 130)); usado = {}; MOD = {}
LIN = lambda c: np.where(np.asarray(c, float) <= .04045, np.asarray(c, float) / 12.92, ((np.asarray(c, float) + .055) / 1.055) ** 2.4)
# colores por material para los modelos que vienen en gris (como se ven)
MADERA, CREMA, BLANCO, METAL = (.72, .50, .36), (.93, .89, .80), (.93, .95, .97), (.72, .76, .82)
G = lambda **k: k
# id: piezas [(modelo, nodos o caja, colores por material)], giro, triangulos, rol, ajustar a la caja del mueble propio
P_ = r'^(?!Fabric_Blanket|Clothes Drawer|Cardboard Box.00[89]|Cardboard Box.010|Wardrobe Door)'
D = {
 'wardrobe': ([('placard', P_, {})], 0, 3600),
 'wardrobe_large': ([('placard', P_, {}), ('placard', P_, {}, (1.42, 0, 0))], 0, 6400),
 'wardrobe_open': ([('placard', P_, {}), ('placard', P_, {}, (1.42, 0, 0))], 0, 6400),
 'toilet': ([('y_inodoro', r'^Object_(59|55|57|53|49|51)$', {'color-white': BLANCO, 'metal': METAL})], 'inodoro', 2600),
 'bathtub': ([('y_bano', r'^Object_57$', {'material': BLANCO, 'metal': METAL, 'color-white': BLANCO})], 0, 1500),
 'bed_basic': ([('y_cama', None, {'color-lightGrey': (.80, .87, .96), 'color-brown': MADERA})], 'cama', 3200),
 'bed_single': ([('y_cama', None, {'color-lightGrey': (.98, .84, .86), 'color-brown': (.90, .82, .72)})], 'cama', 3200),
 'chair': ([('y_silla2', None, {'color-brown': MADERA})], 'silla', 700),
}
GIRO = {'inodoro': -90, 'cama': 90, 'silla': -90}


def modelo(n):
    if n not in MOD: MOD[n] = leer(f'{C}/{n}/m.glb')
    return MOD[n]


def celda(n, i, im):
    if (n, i) not in usado:
        k = len(usado); usado[n, i] = k; q = pintada(im, CEL, 1.12).convert('RGB').resize((CEL, CEL), Image.LANCZOS); atlas.paste(q, (k % (AT // CEL) * CEL, k // (AT // CEL) * CEL))
    k = usado[n, i]; return k % (AT // CEL), k // (AT // CEL)


def cajas():
    f = open(R + '/assets/models/furniture.bin', 'rb'); n = struct.unpack('<I', f.read(4))[0]; d = json.loads(f.read(n)); return {k: v[4] for k, v in d.items()}


CAJA = cajas(); idx, blob, at = {}, [], 0
for id, (piezas, giro, tri) in D.items():
    por = {}
    for z in piezas:
        n, sel, col = z[:3]; off = np.array(z[3] if len(z) > 3 else (0, 0, 0), float); Q, imgs, _, j = modelo(n)
        for nom, m, V, _, U, T in Q:
            c = (V.min(0) + V.max(0)) / 2
            if isinstance(sel, str) and not re.search(sel, nom) or callable(sel) and not sel(c): continue
            V = V + off
            if 'Drawer' in nom: V = V - [0, 0, .62 if 'Drawer 2' in nom else .25]      # cajones cerrados
            mt = j['materials'][m]; pb = mt.get('pbrMetallicRoughness', {}); t = pb.get('baseColorTexture'); f = pb.get('baseColorFactor', [1, 1, 1, 1])
            if t:
                i = j['textures'][t['index']]['source']; x, y = celda(n, i, imgs[i]); q = U[T]; q = q - np.floor(q.mean(1, keepdims=True)); q = np.clip(q, 0, 1); p = 3 / CEL
                uv = np.stack([(x + p + q[..., 0] * (1 - 2 * p)) * CEL / AT, (y + p + q[..., 1] * (1 - 2 * p)) * CEL / AT], -1).reshape(-1, 2); por.setdefault('muebles', []).append((V[T].reshape(-1, 3), uv, np.tile([.7, 0, 1, 1.], (T.size, 1))))
            else:
                k = LIN(col[mt['name']]) if mt['name'] in col else np.asarray(f[:3], float); por.setdefault('metal' if 'metal' in mt['name'] else 'matte', []).append((V[T].reshape(-1, 3), np.zeros((T.size, 2)), np.tile([*(k * .85), 1.], (T.size, 1))))
    tot = sum(len(x[0]) for l in por.values() for x in l) // 3; sal = []
    for rol, l in sorted(por.items()):
        V, U, K = (np.concatenate([x[i] for x in l]) for i in range(3)); q = np.round(V / 1e-4).astype(int); _, f, inv = np.unique(np.concatenate([q, np.round(U * 4096), np.round(K * 255)], 1).astype(np.int64), axis=0, return_index=True, return_inverse=True)
        v, u, k = simplificar(V[f], U[f], K[f], inv.reshape(-1, 3), max(60, tri * len(V) // 3 / tot)); v = v.reshape(-1, 3); sal.append([rol, v, u.reshape(-1, 2), k.reshape(-1, 4)])
    a = np.radians(GIRO.get(giro, 0)); M = np.array([[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]]); allv = np.concatenate([s[1] for s in sal]) @ M.T; lo, hi = allv.min(0), allv.max(0); b = np.array(CAJA[id]); b[4] = {'bathtub': .60}.get(id, b[4]); e = b[3:] / (hi - lo)
    print(id, 'original', (hi - lo).round(2), 'caja', b[3:].round(2), 'escala', e.round(2)); parts, info = [], []; L, H = np.full(3, 1e9), np.full(3, -1e9)
    for rol, v, u, k in sal:
        v = (v @ M.T - lo) * e + b[:3]; nr = normales(v); Z = np.concatenate([np.round(v * 8192), np.round(nr * 64), np.round(u * 4096), np.round(k * 1024)], 1).astype(np.int64); _, f, inv = np.unique(Z, axis=0, return_index=True, return_inverse=True); ix = inv.reshape(-1, 3).astype('<i4')[:, [0, 2, 1]]
        parts += [v[f].astype('<f4').tobytes(), nr[f].astype('<f4').tobytes(), k[f].astype('<f4').tobytes(), u[f].astype('<f4').tobytes(), ix.tobytes()]; info.append([rol, len(f), ix.size]); L, H = np.minimum(L, v.min(0)), np.maximum(H, v.max(0))
    d = b''.join(parts); z = zlib.compress(d, 9); idx[id] = [at, len(z), len(d), info, [round(float(x), 5) for x in (*L, *(H - L))]]; blob.append(z); at += len(z); print('   ', sum(i[2] for i in info) // 3, 'tri', [i[0] for i in info])
h = json.dumps(idx, separators=(',', ':')).encode(); open(R + '/assets/models/furniture_anime.bin', 'wb').write(struct.pack('<I', len(h)) + h + b''.join(blob)); atlas.save(R + '/assets/textures/muebles.webp', quality=92, method=6)
print('muebles', len(idx), at // 1024, 'KB, texturas usadas', len(usado))
