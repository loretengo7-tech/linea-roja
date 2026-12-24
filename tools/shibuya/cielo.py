"""Cuanto cielo se ve desde cada punto del suelo de una zona -> assets/<zona>/cielo.png (2 m por punto)
R: raiz de la parte visible del cielo (sombra ambiente de calles y fachadas). G: que tan cerca hay una pared (rincon oscuro al pie).
Barrios:  ZONA=<zona> python3 tools/shibuya/cielo.py <trabajo>                 misma esquina que luz.png (1024 x 1024 m)
Ciudad:   python3 tools/shibuya/cielo.py ciudad <edificios.json>              desde (-760, -560), 1520 x 1024 m (tests/dev/edificios.gd)"""
import json, pickle, sys
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import distance_transform_edt, gaussian_filter

def hornear(H, out):
    h, w = H.shape; free = H <= 0; sky = np.zeros((h, w), 'f4'); D = 24
    for k in range(D):
        a = 2 * np.pi * k / D; best = np.zeros((h, w), 'f4')
        for r in (1.5, 3, 5, 8, 12, 17, 24, 33, 45, 60, 80):
            q = np.roll(H, (int(round(np.sin(a) * r)), int(round(np.cos(a) * r))), (0, 1)); best = np.maximum(best, (q - 1.5) / r)
        sky += 1 - best ** 2 / (1 + best ** 2)      # coseno: lo de arriba pesa mas
    sky /= D
    # Dentro de los edificios se rellena con lo que hay en la vereda, para que la fachada lea bien
    i = distance_transform_edt(~free, return_distances=False, return_indices=True); sky = gaussian_filter(sky[tuple(i)], 1.4)
    near = np.where(free, np.exp(-distance_transform_edt(free) / 1.6), 1.0)
    print(out, 'edificado %.2f' % (~free).mean(), 'cielo pct', np.percentile(sky[free], [5, 25, 50, 75, 95]).round(2))
    o = np.dstack((np.sqrt(np.clip(sky, 0, 1)), np.clip(near, 0, 1), np.zeros((h, w)))).reshape(h // 2, 2, w // 2, 2, 3).mean((1, 3))
    Image.fromarray(np.round(o * 255).astype('u1')).save(out, optimize=True)

def main():
    if sys.argv[1] == 'ciudad':
        H = np.zeros((1024, 1520), 'f4')
        for x, z, w, d, h in json.load(open(sys.argv[2])):
            s = np.s_[max(int(z - d / 2 + 560), 0):int(z + d / 2 + 560), max(int(x - w / 2 + 760), 0):int(x + w / 2 + 760)]; H[s] = np.maximum(H[s], h)
        return hornear(H, 'assets/ciudad/cielo.png')
    sys.path.insert(0, 'tools/shibuya')
    from zona import ID
    class B: pass
    class U(pickle.Unpickler):
        def find_class(self, m, n):
            return B if n == 'B' else super().find_class(m, n)
    E = U(open(sys.argv[1] + '/edif.pkl', 'rb')).load(); N, X0, Y1 = 1024, -544., 512.; H = np.zeros((N, N), 'f4')
    def alto(o):
        v = float(o.top) - float(o.g0); return v if v > 0 else 10.0      # sin medir o NaN
    for o in sorted(E['all_b'], key=alto):
        im = Image.new('L', (N, N)); d = ImageDraw.Draw(im)
        for p in getattr(o.f, 'geoms', [o.f]):
            if not p.is_empty: d.polygon([(q[0] - X0, Y1 - q[1]) for q in p.exterior.coords], fill=255)
        m = np.asarray(im) > 0; H[m] = np.maximum(H[m], alto(o))
    hornear(H, f'assets/{ID}/cielo.png')
main()
