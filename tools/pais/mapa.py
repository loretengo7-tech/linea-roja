"""El pais visto en el mapa del telefono: python3 tools/pais/mapa.py  ->  assets/pais/mapa.png (oscuro, como el resto del mapa)"""
import json, os
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, distance_transform_edt, zoom
D = os.path.join(os.path.dirname(__file__), '../../assets/pais/'); d = json.load(open(D + 'pais.json')); nx, nz = d['nx'], d['nz']
q = np.fromfile(D + 'alto.bin', '<u2').reshape(nz, nx); agua = (q & 1).astype(bool); h = (q & 0xFFFE) / 95. - 100
b = np.fromfile(D + 'bioma.bin', 'u1').reshape((nz + 1) // 2, (nx + 1) // 2, 4) / 255.
b = np.dstack([zoom(b[..., i], 2, order=1)[:nz, :nx] for i in range(4)]); h2 = gaussian_filter(h, 1.0); gz, gx = np.gradient(h2, 16.)
luz = np.clip(1 - 1.1 * gx - 1.3 * gz, .55, 1.5)[..., None]; C = lambda s: np.array([int(s[i:i + 2], 16) for i in (0, 2, 4)], float)
t = np.ones((nz, nx, 3)) * C('24332d')
for i, c in enumerate(('1b3026', '34402a', '3a3f46', '7d8794')): t = t * (1 - b[..., i:i + 1] * .85) + C(c) * b[..., i:i + 1] * .85
alto = np.clip((h2 - 150) / 250, 0, 1)[..., None]; t = (t * (1 - alto) + C('4c4a4e') * alto) * luz
lejos = distance_transform_edt(agua)[..., None]; mar = C('17404f') * np.exp(-lejos / 14) + C('0d2836') * (1 - np.exp(-lejos / 14))
a = gaussian_filter(agua.astype(float), .7)[..., None]; im = t * (1 - a) + mar * a; borde = (a * (1 - a) * 4) ** 2; im = im * (1 - borde * .5) + C('8a9a8c') * borde * .5
im = Image.fromarray(np.clip(im, 0, 255).astype('u1')); im = im.resize((nx * 2048 // max(nx, nz), nz * 2048 // max(nx, nz)), Image.LANCZOS); im.quantize(200).save(D + 'mapa.png', optimize=True); print(im.size, os.path.getsize(D + 'mapa.png') // 1024, 'KB')
