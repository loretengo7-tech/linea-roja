"""Junta las capturas de tools/vitrinas.gd en un atlas de 4 x 8 locales (assets/textures/vitrinas_<estilo>.webp): RGB color, A distancia al vidrio / 5,5 m.
Uso: python3 tools/vitrinas.py <carpeta> <estilo>"""
import os, sys
import numpy as np
from scipy.ndimage import minimum_filter, maximum_filter, median_filter
from PIL import Image
CW, CH = 768, 336
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."); dir_, est = sys.argv[1:3]
A = np.zeros((CH * 8, CW * 4, 4), np.uint8)
for k in range(32):
    c = Image.open(f"{dir_}/v{k:02d}.png").convert("RGB"); z = Image.open(f"{dir_}/z{k:02d}.png").convert("L")
    w, h = c.size
    a = np.asarray(c.crop((6, 0, w - 6, h)).resize((CW, CH), Image.LANCZOS)).astype(float) / 255.0
    l = a @ [.3, .55, .15]; p = np.percentile(l, 90); g = np.clip(np.log(.74) / np.log(np.clip(p, .05, .98)), .68, 1.1); a = a ** g      # un local oscuro casi no se lee desde la calle
    y = np.asarray(z.crop((6, 0, w - 6, h)).resize((CW, CH), Image.NEAREST)).astype(float) / 255.0
    y = np.where(y <= .04045, y / 12.92, ((y + .055) / 1.055) ** 2.4) + .22 / 5.5      # la captura sale en sRGB; la camara estaba 22 cm adentro
    y *= 5.5      # en los bordes habia distancias a mitad de camino entre la persona y la pared: el rayo chocaba ahi, en el aire. Cada punto va con uno de los dos
    for r in (5, 3):
        mi, ma = minimum_filter(y, r), maximum_filter(y, r); y = np.where(ma - mi > .22, np.where(y - mi < ma - y, mi, ma), y)
    y = median_filter(y, 3) / 5.5
    j, i = divmod(k, 4); A[j * CH:(j + 1) * CH, i * CW:(i + 1) * CW, :3] = np.clip(a * 255 + .5, 0, 255); A[j * CH:(j + 1) * CH, i * CW:(i + 1) * CW, 3] = np.clip(y * 255 + .5, 1, 255)
p = f"{R}/assets/textures/vitrinas_{est}.webp"; Image.fromarray(A).save(p, quality=88, method=6, exact=True); print(est, os.path.getsize(p) // 1024, "KB")
