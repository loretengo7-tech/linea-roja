"""Cuadros del menu y de la carga: fondo (captura del juego, apenas fuera de foco) y figura recortada -> assets/cine/*.webp
   python3 tools/cine.py <carpeta con fondos .png> <carpeta con figuras .png (con transparencia)> [anime]"""
import os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
ANIME = 'anime' in sys.argv[3:]
O = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'assets/anime/cine/' if ANIME else 'assets/cine/'); W, H = 1600, 738
FIG = {'shibuya': 'kiku', 'puente': 'laferrari', 'akihabara': 'yo', 'ciudad': 'ren', 'tokio': 'akari', 'isla': 'bmw', 'roja': 'farolero', 'hoshimi': 'akari'}


def grade(a, red=False):
    if ANIME: y, x = np.mgrid[0:H, 0:W]; return np.clip(a * (1 - 0.35 * np.clip(((x / W - .5) * 1.1) ** 2 + ((y / H - .5)) ** 2 - .12, 0, 1))[..., None], 0, 1)
    a = np.clip(a, 0, 1); l = a.mean(axis=2, keepdims=True)
    a = l + (a - l) * 1.06; a = np.clip(a, 0, 1)
    a = a * 0.72 + 0.28 * (a * a * (3 - 2 * a))                                      # curva en S suave
    sh = np.array([0.012, 0.010, 0.030]) if not red else np.array([0.03, 0.004, 0.008]); a = a + sh * (1 - l) ** 3      # sombras tenidas
    y, x = np.mgrid[0:H, 0:W]; r = ((x / W - 0.5) * 1.15) ** 2 + ((y / H - 0.46) * 1.05) ** 2
    return np.clip(a * (1 - 0.55 * np.clip(r - 0.10, 0, 1) * 1.6)[..., None], 0, 1)


if __name__ == '__main__':
    os.makedirs(O, exist_ok=True)
    for f in sorted(os.listdir(sys.argv[1])):
        n = f[:-4]
        if not f.endswith('.png'): continue
        im = Image.open(os.path.join(sys.argv[1], f)).convert('RGB').resize((W, H), Image.LANCZOS)
        if n in FIG: im = im.filter(ImageFilter.GaussianBlur(2.0 if FIG[n] not in ('laferrari', 'bmw') else 0.9))      # el foco esta en la figura
        a = grade(np.asarray(im, float) / 255, n == 'roja'); Image.fromarray((a * 255 + 0.5).astype('u1')).save(O + n + '.webp', quality=86, method=6)
    for f in sorted(os.listdir(sys.argv[2])):
        n = f[:-4]
        if not f.endswith('.png') or n not in FIG.values(): continue
        im = Image.open(os.path.join(sys.argv[2], f)).convert('RGBA')
        a = np.asarray(im, float) / 255
        if n in ('laferrari', 'bmw'):      # sombra en el piso
            ys, xs = np.nonzero(a[..., 3] > 0.5); x0, x1, y1 = xs.min(), xs.max(), ys.max()
            s = Image.new('L', im.size, 0); ImageDraw.Draw(s).ellipse((x0 - 10, y1 - 74, x1 + 10, y1 + 26), fill=235); s = np.asarray(s.filter(ImageFilter.GaussianBlur(17)), float) / 255
            al = a[..., 3] + s * (1 - a[..., 3]); a[..., :3] = a[..., :3] * (a[..., 3] / np.maximum(al, 1e-4))[..., None]; a[..., 3] = al
        c = np.clip(a[..., :3], 0, 1); c = c if ANIME else c * 0.7 + 0.3 * (c * c * (3 - 2 * c)); a[..., :3] = c
        Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype('u1'), 'RGBA').save(O + n + '.webp', quality=88, alpha_quality=92, method=6, exact=False)
    print({f: os.path.getsize(O + f) // 1024 for f in sorted(os.listdir(O)) if f.endswith('.webp')})
