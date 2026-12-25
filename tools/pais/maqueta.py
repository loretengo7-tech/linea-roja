"""Maqueta de cada lugar, para verlo desde la ruta antes de que se cargue: una caja por edificio.  LUG=<carpeta> python3 -I tools/pais/maqueta.py  -> assets/pais/maquetas.bin
Largo del indice (uint32), indice JSON {lugar: [desde, cuantas]} y las cajas: x, z, base, ancho, fondo, alto, giro (int16: decimetros, el giro en milesimas de radian) y 1 si lleva techo a dos aguas."""
import json, os, pickle, struct, sys
import numpy as np, shapely
from shapely.geometry import Polygon
class B: pass
class U(pickle.Unpickler):
    def find_class(self, m, n): return B if n == 'B' else super().find_class(m, n)
LUG = os.environ['LUG']; R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets'); ind, sal, n = {}, [], 0
for k in sorted(os.listdir(LUG)):
    f = f'{LUG}/{k}/w/edif.pkl'
    if not os.path.exists(f): continue
    E = U(open(f, 'rb')).load(); P = json.load(open(f'{LUG}/{k}/o/plano.json'))['relief']; H = np.array(P['h']).reshape(P['ny'], P['nx']); o = []
    for b in E['all_b']:
        g = b.f
        if g.is_empty or g.area < 34: continue
        q = np.array(g.minimum_rotated_rectangle.exterior.coords)[:4]; e0, e1 = q[1] - q[0], q[2] - q[1]; l0, l1 = np.hypot(*e0), np.hypot(*e1)
        if l0 < l1: e0, l0, l1 = e1, l1, l0
        c = q.mean(0); s = min(1, (g.area / max(l0 * l1, 1)) ** .5 * 1.05); hb = float(b.g0); alto = float(b.top - hb)
        if abs(c[0]) > 480 or abs(c[1]) > 420 or not alto > 2.2: continue
        o.append((c[0] * 10, -c[1] * 10, hb * 10 - 8, l0 * s * 10, l1 * s * 10, alto * 10 + 8, np.arctan2(e0[1], e0[0]) * 1000, 1 if alto < 11 and l1 < 17 else 0))
    ind[k] = [n, len(o)]; n += len(o); sal.append(np.clip(np.array(o), -32000, 32000).astype('<i2')); print(k, len(o), 'alto', np.array(o)[:, 5].max() / 10)
h = json.dumps(ind).encode(); h += b' ' * (-len(h) % 4); open(f'{R}/pais/maquetas.bin', 'wb').write(struct.pack('<I', len(h)) + h + np.vstack(sal).tobytes()); print(n, 'edificios', os.path.getsize(f'{R}/pais/maquetas.bin') // 1024, 'KB')
