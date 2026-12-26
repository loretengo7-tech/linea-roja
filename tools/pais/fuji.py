"""El monte Fuji de verdad: las alturas oficiales del GSI (un punto cada 31 m) puestas en el pais.   python3 tools/pais/fuji.py <fuji.npz>
fuji.npz: h (alturas en metros, norte arriba), m (metros por punto), c (columna y fila de la cumbre). Va despues de hornear.py. Es seguro repetirlo: guarda lo de antes en fuji_base.npz.
Cambia alto.bin y bioma.bin alrededor de la cumbre, y arma fuji.png: rojo y verde, para donde mira la ladera (con sus barrancos, mas fino que la malla); azul, nieve; transparencia, donde se corta el bosque.
fuji.bin: la misma montana en 64 x 64 para la ventanilla del tren."""
import json, os, sys
import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt, gaussian_filter, map_coordinates
from scipy.spatial import cKDTree

D = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/pais/'); A = sys.argv[1]; P = json.load(open(D + 'pais.json')); nx, nz, x0, z0 = P['nx'], P['nz'], P['x'], P['z']; cx, cz = P['fuji']; PASO = 16
ESC = 7.0            # metros de verdad por metro del juego
ALZA = 1.5          # un poco mas empinado que el real, que es como se lo recuerda
MIN, R = 1250., 1300.          # la altura real que queda al ras del campo; hasta donde llega el cambio
d = np.load(A); real, m, c = d['h'].astype(float), float(d['m']), d['c']; ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((np.asarray(x, float) - a) / (b - a), 0, 1))
f0 = os.path.join(os.path.dirname(A), 'fuji_base.npz')
if not os.path.exists(f0): np.savez_compressed(f0, a=np.fromfile(D + 'alto.bin', '<u2'), b=np.fromfile(D + 'bioma.bin', 'u1'))
b = np.load(f0); alto = b['a'].reshape(nz, nx).copy(); bio = b['b'].copy(); bz = (nz + 1) // 2; bx = bio.size // 4 // bz; bio = bio.reshape(bz, bx, 4)
suave = {s: gaussian_filter(real, s) for s in (.8, 2.2)}
def alt(x, z, s): return map_coordinates(suave[s], [c[1] + (z - cz) * ESC / m, c[0] + (x - cx) * ESC / m], order=1, mode='nearest')
# rutas y lugares: cerca de una calzada o de un pueblo queda el terreno de antes
T = np.array([(q[k], q[k + 2]) for t in P['tramos'] for q in [t['p']] for k in range(0, len(q) - 2, 3)]) if not isinstance(P['tramos'][0]['p'][0], list) else np.array([(q[0], q[2]) for t in P['tramos'] for q in t['p']])
T = T[np.hypot(T[:, 0] - cx, T[:, 1] - cz) < R + 400]; tk = cKDTree(T) if len(T) else None; print('puntos de ruta cerca', len(T), 'la mas cercana a', round(float(np.hypot(T[:, 0] - cx, T[:, 1] - cz).min())) if len(T) else '-')
def peso(x, z):
    w = 1 - ss(930, R - 40, np.hypot(x - cx, z - cz))
    if tk is not None: w = w * ss(30, 230, tk.query(np.column_stack((x.ravel(), z.ravel())))[0].reshape(x.shape))
    for a, q in P['pos'].items(): w = w * ss(20, 330, np.hypot(np.maximum(abs(x - q[0]) - 480, 0), np.maximum(abs(z - q[1]) - 420, 0)))
    for q in P['sitios']: w = w * ss(q['l'] * .5 + 40, q['l'] * .5 + 260, np.hypot(x - q['o'][0], z - q['o'][2]))
    w = w * ss(0, 420, map_coordinates(orilla, [(z - z0) / PASO, (x - x0) / PASO], order=1, mode='nearest'))      # hacia el mar baja suave: nada de barrancos
    return w
orilla = distance_transform_edt((alto & 1) == 0) * PASO
H = (alto & 0xFFFE) / 95. - 100; i0, i1, j0, j1 = int((cx - R - x0) // PASO), int((cx + R - x0) // PASO) + 1, int((cz - R - z0) // PASO), int((cz + R - z0) // PASO) + 1
X, Z = np.meshgrid(x0 + np.arange(i0, i1) * PASO, z0 + np.arange(j0, j1) * PASO); E = H[j0:j1, i0:i1]; w = peso(X, Z); campo = np.minimum(E, 26.)
sube = lambda q: np.maximum(q - MIN, 0) * ALZA / ESC
N = campo + sube(alt(X, Z, 2.2)); F = E * (1 - w) + N * w; agua = alto[j0:j1, i0:i1] & 1; F = np.where(agua == 1, E, F); print('cumbre', round(float(F.max())), 'antes', round(float(E.max())))
alto[j0:j1, i0:i1] = (np.clip(np.round((F + 100) * 95), 0, 65535).astype('<u2') & 0xFFFE) | agua; alto.tofile(D + 'alto.bin')
# la misma cuenta, fina, para el dibujo
n = 768; u = (np.arange(n) + .5) / n * 2 * R - R; XX, ZZ = np.meshgrid(cx + u, cz + u); W = peso(XX, ZZ); EE = map_coordinates(H, [(ZZ - z0) / PASO, (XX - x0) / PASO], order=1); r = alt(XX, ZZ, .8); FF = EE * (1 - W) + (np.minimum(EE, 26.) + sube(r)) * W
g = np.gradient(FF, 2 * R / n); no = np.dstack((-g[1], np.ones_like(FF), -g[0])); no /= np.linalg.norm(no, axis=2, keepdims=True)
px = 2 * R / n; barranco = gaussian_filter(FF, 26 / px) - gaussian_filter(FF, 5 / px); barranco /= barranco[r > 2300].std(); rng = np.random.default_rng(5); ru = lambda e: (lambda q: q / q.std())(gaussian_filter(rng.normal(size=(n, n)), e / px))
r2 = alt(XX, ZZ, 2.2); nieve = ss(-.05, .16, (r2 - 2620) / 900 + .24 * np.clip(barranco, -1.4, 2.2) + .035 * ru(40) + .03 * ru(9) + .10 * no[..., 2] * -1) * W; nieve = np.where(r2 > 3480, np.maximum(nieve, .92 - .5 * ss(1.0, 2.2, -barranco)), nieve)
corte = ss(-.12, .16, (r2 - 1880) / 700 - .10 * np.clip(barranco, -2, 2) + .07 * ru(30) + .05 * ru(8)) * W
Image.fromarray(np.dstack((no[..., 0] * .5 + .5, no[..., 2] * .5 + .5, nieve, corte)).__mul__(255).round().clip(0, 255).astype('u1'), 'RGBA').save(D + 'fuji.png', optimize=True)
# bosque hasta el corte, y la nieve de los arboles y del pasto ya no la decide la grilla gruesa
bi = np.round((XX - x0) / 32).astype(int); bj = np.round((ZZ - z0) / 32).astype(int); mx = lambda q: np.bincount((bj * bx + bi).ravel(), q.ravel(), bz * bx).reshape(bz, bx) / np.maximum(np.bincount((bj * bx + bi).ravel(), minlength=bz * bx).reshape(bz, bx), 1)
w_, c_ = mx(W), mx(corte); B = bio.astype(float); B[..., 0] = B[..., 0] * (1 - w_) + np.maximum(B[..., 0], 225) * (1 - c_) * w_; B[..., 1] *= 1 - w_; B[..., 2] *= 1 - w_; B[..., 3] *= 1 - w_; B.round().clip(0, 255).astype('u1').tofile(D + 'bioma.bin')
k = 64; q = gaussian_filter(FF, 5)[np.ix_(np.linspace(40, n - 41, k).astype(int), np.linspace(40, n - 41, k).astype(int))]; t = lambda M: gaussian_filter(M, 3)[np.ix_(np.linspace(40, n - 41, k).astype(int), np.linspace(40, n - 41, k).astype(int))]
bor = np.hypot(*np.meshgrid(np.linspace(-1, 1, k), np.linspace(-1, 1, k))); q = np.maximum(q - 20, 0) * (1 - ss(.72, .98, bor)); np.dstack((q / q.max(), t(nieve), t(corte))).__mul__(255).round().clip(0, 255).astype('u1').tofile(D + 'fuji.bin')
s = np.clip(no @ (np.array([-.6, .5, -.6]) / np.linalg.norm([-.6, .5, -.6])), 0, 1) * .8 + .2; co = np.array([.10, .24, .09]) * (1 - corte[..., None]) + np.array([.36, .25, .22]) * corte[..., None]; co = co * (1 - nieve[..., None]) + np.array([.92, .95, 1.]) * nieve[..., None]; Image.fromarray((np.clip(co * s[..., None], 0, 1) ** (1 / 1.6) * 255).astype('u1')).save(os.path.join(os.path.dirname(A), 'desde_arriba.png'))
# perfil desde el pueblo
v = np.array([FF[:, i].max() for i in range(n)]); print('perfil de lado', v[::48].round().tolist(), 'kB', os.path.getsize(D + 'fuji.png') // 1000)
