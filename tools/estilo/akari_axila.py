"""Suaviza el pliegue de la axila del cuerpo que va debajo del sueter de Akari (ropa/f_tejido.glb): con el hombro caido, la sombra dura de ese pliegue
asomaba por el escote como una mancha. Cambia normales (la forma queda igual) y aclara esa sombra pintada en f_akai.png. Va despues de sueter_akari.py; repetirlo no cambia nada mas.
    python3 tools/estilo/akari_axila.py"""
import json, struct
from pathlib import Path
import numpy as np
from PIL import Image, ImageFilter
p = Path(__file__).resolve().parents[2] / 'assets/anime/ropa/f_tejido.glb'
b = bytearray(p.read_bytes()); n = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20 + n]); ini = 28 + n
def leer(i):
    a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; o = ini + v.get('byteOffset', 0) + a.get('byteOffset', 0); s = v.get('byteStride') or 12
    assert a['componentType'] == 5126 and a['type'] == 'VEC3'
    return o, s, np.array([struct.unpack_from('<3f', b, o + k * s) for k in range(a['count'])])
for m in j['meshes']:
    if not m['name'].startswith('Body'): continue
    at = m['primitives'][0]['attributes']; P = leer(at['POSITION'])[2]; o, s, N = leer(at['NORMAL'])
    x, y, z = np.abs(P[:, 0]), P[:, 1], P[:, 2]
    k = np.clip((x - .055) / .025, 0, 1) * np.clip((.185 - x) / .02, 0, 1) * np.clip((y - 1.10) / .03, 0, 1) * np.clip((1.275 - y) / .025, 0, 1) * np.clip((z + .035) / .02, 0, 1)
    meta = np.stack([np.sign(P[:, 0]) * .30, np.full(len(P), .25), np.full(len(P), .92)], 1); meta /= np.linalg.norm(meta, axis=1, keepdims=True)
    R = N * (1 - k[:, None]) + meta * k[:, None]; R /= np.linalg.norm(R, axis=1, keepdims=True); c = np.flatnonzero(k > 0)
    for i in c: struct.pack_into('<3f', b, o + i * s, *R[i])
    print(m['name'], len(c), 'de', len(P))
p.write_bytes(b)
q = Path(__file__).resolve().parents[2] / 'assets/anime/f_akai.png'; im = Image.open(q); o = np.asarray(im).copy()
z = o[62:150, 122:391, :3].astype(float); oscuro = (z[..., 0] > 190) & (z[..., 1] < 196)      # el top negro queda como esta
k = np.asarray(Image.fromarray((oscuro * 255).astype('uint8')).filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(1.5)))[..., None] / 255. * (z[..., :1] > 150)
o[62:150, 122:391, :3] = np.round(z * (1 - k) + np.maximum(z, [241., 203., 184.]) * k); Image.fromarray(o, im.mode).save(q, optimize=True)
