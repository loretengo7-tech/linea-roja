"""El mapa del telefono, todo de una pieza: python3 tools/pais/mapa.py <carpeta con los planos de cada barrio: <id>.png> <posiciones.json>
Salida: assets/pais/mapa.png (tierra, mar y mancha urbana) y assets/<barrio>/mapa.png CON TRANSPARENCIA: calles, edificios y agua se
funden sobre la tierra del pais, sin el rectangulo gris de antes. Los planos los dibuja tools/shibuya/mapa.py (opacos; los ultimos estan en
git: `git show 48308be:assets/<id>/mapa.png`). posiciones.json: {x0, z0, nx, nz, paso, w: {id: [x, z, ancho, largo]}} en metros del pais."""
import json, os, struct, sys
from concurrent.futures import ThreadPoolExecutor
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter as G, distance_transform_edt as edt, zoom, binary_opening, binary_dilation, binary_closing
O, W = sys.argv[1], json.load(open(sys.argv[2])); A_ = os.path.join(os.path.dirname(__file__), '../../assets/'); D = A_ + 'pais/'
d = json.load(open(D + 'pais.json')); nx, nz = d['nx'], d['nz']; P = float(W['paso'])
C = lambda s: np.array([int(s[i:i + 2], 16) for i in (0, 2, 4)], 'f4')
paso = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
PASTO, BOSQUE, CAMPO, URBANO, NIEVE, ROCA = map(C, ('3a5040', '294233', '4f583e', '474d57', '98a5b2', '5d5b5c'))
BAJO, HONDO, ORILLA = map(C, ('235468', '14323f', '8fa39a'))
mar = lambda m: BAJO * np.exp(-m / 190)[..., None] + HONDO * (1 - np.exp(-m / 190))[..., None]      # m: metros hasta la costa


def barrio(i):
    """RGBA del barrio y, en cuadros de 16 m, su agua y su mancha urbana."""
    x, z, w, l = W['w'][i]; im = np.asarray(Image.open(f'{O}/{i}.png').convert('RGB')).astype('f4'); H, V = im.shape[:2]; k = V / w
    de = lambda c: np.abs(im - C(c)).max(-1)
    agua = de('24506e') < 14; agua = binary_dilation(binary_opening(agua, iterations=1), iterations=2) & (im[..., 2] - im[..., 0] > 30) | agua
    fondo = binary_opening(de('20242b') < 8, np.ones((5, 5))); fondo = binary_dilation(fondo, iterations=2) & (de('20242b') < 14)
    lote = ((de('31363f') < 6) | (de('2b3038') < 6)) & ~fondo & ~agua; verde = de('2f4a38') < 8
    calle = (de('737a87') < 20) | (de('c8ccd2') < 24) | (de('545a65') < 5) | (de('4b505a') < 5)
    linea = (im.max(-1) < 46) & ~fondo & ~lote & ~agua                     # el contorno negro de los edificios
    casa = ~(agua | fondo | lote | verde | calle | linea)
    dens = G(casa.astype('f4') + linea * .8 + calle * .25, 26 * k); urb = paso(.05, .42, dens)
    a = np.zeros((H, V), 'f4'); a[lote] = (.80 * urb)[lote]; a[fondo] = (.55 * paso(.25, .55, dens))[fondo]; a[casa] = .94; a[linea] = .80; a[calle] = 1; a[verde] = .5; a[agua] = 1
    c = im.copy(); c[fondo | lote] = URBANO * .90; c[verde] = PASTO * 1.05
    c[casa] = im[casa] * .92 + 22; c[linea] = URBANO * 1.02                 # el borde de cada edificio, apenas mas oscuro que el y no negro
    hondo = edt(agua) / k; c[agua] = BAJO; a[agua] = (1 - paso(4, 34, hondo))[agua]      # mar adentro lo pinta el pais: asi es un solo mar
    c = np.dstack([G(c[..., j], .55) for j in range(3)]); a = G(a, .6)
    yy, xx = np.mgrid[0:H, 0:V]; borde = np.minimum(np.minimum(xx, V - 1 - xx), np.minimum(yy, H - 1 - yy)) / k
    ruido = G(np.random.default_rng(7).standard_normal((H, V)), 16 * k); ruido = ruido / ruido.std() * 9      # que el borde no sea una regla
    a *= np.where(calle, paso(0, 14, borde), paso(6, 78, borde + ruido * paso(0, 40, borde)))
    n = Image.fromarray(np.dstack([np.clip(c, 0, 255), np.clip(a, 0, 1) * 255]).astype('u1'), 'RGBA'); n.quantize(256, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE).save(f'{A_}{i}/mapa.png', optimize=True)
    chico = lambda m: np.asarray(Image.fromarray((m * 255).astype('u1')).resize((round(w / P), round(l / P)), Image.BOX)) / 255.
    return i, chico(agua.astype('f4')), chico(urb)


q = np.fromfile(D + 'alto.bin', '<u2').reshape(nz, nx); agua = (q & 1).astype('f4'); h = (q & 0xFFFE) / 95. - 100
b = np.fromfile(D + 'bioma.bin', 'u1').reshape((nz + 1) // 2, (nx + 1) // 2, 4) / 255.
b = np.dstack([zoom(b[..., i], 2, order=1)[:nz, :nx] for i in range(4)]).astype('f4')
libre = np.ones((nz, nx), 'f4'); aro = np.zeros((nz, nx), bool); urb = np.zeros((nz, nx), 'f4')
with ThreadPoolExecutor(4) as ex: R = list(ex.map(barrio, W['w']))
for i, ag, u in R:
    x, z, w, l = W['w'][i]; X, Z = round((x - W['x0']) / P), round((z - W['z0']) / P); H, V = ag.shape; m = 12
    agua[Z:Z + H, X:X + V] = (ag > .5); aro[Z - 4:Z + H + 4, X - 4:X + V + 4] = True; aro[Z + 3:Z + H - 3, X + 3:X + V - 3] = False; urb[Z:Z + H, X:X + V] = np.maximum(urb[Z:Z + H, X:X + V], u)
    libre[max(Z - m, 0):Z + H + m, max(X - m, 0):X + V + m] = 0
# la base del pais marca tierra justo en el borde de cada barrio: donde hay agua de los dos lados, es agua
agua = np.where(aro, np.maximum(agua, binary_closing(np.pad(agua > .5, 8), np.ones((3, 3)), iterations=4)[8:-8, 8:-8]), agua)
# alrededor de cada barrio el bosque estaba recortado en cuadrado: se rellena con lo que hay cerca
peso = G(libre * (1 - agua), 16) + 1e-4
for i in (0, 1): b[..., i] = b[..., i] * libre + (G(b[..., i] * libre * (1 - agua), 16) / peso) * (1 - libre)
libre = G(libre, 6); b = np.dstack([G(b[..., 0], 1.6), G(b[..., 1], 1.6), G(b[..., 2], 7), G(b[..., 3], 9)]); urb = np.maximum(G(urb, 5) * 1.15, b[..., 2] * .85).clip(0, 1)
h2 = G(h, 1.6); gz, gx = np.gradient(h2, P); luz = np.clip(1 - .75 * gx - .9 * gz, .66, 1.38)[..., None]
t = np.ones((nz, nx, 3), 'f4') * PASTO; t = t + (BOSQUE - t) * b[..., 0:1] * .9; t = t + (CAMPO - t) * b[..., 1:2] * .75
al = np.clip((h2 - 150) / 260, 0, 1)[..., None]; t = t + (ROCA - t) * al; t = t + (NIEVE - t) * (b[..., 3:4] * .62 + paso(.75, 1, al) * .5).clip(0, .85)
luz = luz + (1 - luz) * al * .55; t *= luz; t = t + (URBANO * (.75 + .25 * luz) - t) * urb[..., None] * .80
E = 3072 / nz; T = (round(nx * E), 3072)                                    # la costa se decide ya agrandada: sin escalones de 16 m
gr = lambda m: np.asarray(Image.fromarray(m.astype('f4')).resize(T, Image.BICUBIC))
ag = G(gr(G(agua, 1.0)), .8); m = np.dstack([gr(m) for m in np.moveaxis(mar(edt(agua > .5) * P), 2, 0)]); t = np.dstack([gr(t[..., i]) for i in range(3)])
a = paso(.40, .60, ag)[..., None]; im = t * (1 - a) + m * a; o = np.exp(-((ag - .46) / .10) ** 2)[..., None] * .30; im = im * (1 - o) + ORILLA * o
yy, xx = np.mgrid[0:T[1], 0:T[0]]; im = HONDO + (im - HONDO) * np.maximum(paso(0, 60, np.minimum(np.minimum(xx, T[0] - 1 - xx), np.minimum(yy, T[1] - 1 - yy)).astype('f4')), 1 - a[..., 0])[..., None]      # el mar llega al borde del dibujo ya con el tono de afuera
im = Image.fromarray(np.clip(im, 0, 255).astype('u1'))
if os.path.exists(D + 'arroyos.bin'):
    k = E / P; c = open(D + 'arroyos.bin', 'rb').read(); n = struct.unpack('<I', c[:4])[0]; J = json.loads(c[4:4 + n]); A = np.frombuffer(c[4 + n:], '<f4').reshape(-1, 4); q = im.resize((T[0] * 2, T[1] * 2), Image.BICUBIC); w = ImageDraw.Draw(q); f = tuple(int(v) for v in BAJO)
    for a, m in J['arroyos']: w.line([((x - d['x']) * k * 2, (z - d['z']) * k * 2) for x, z in A[a:a + m, :2].tolist()], fill=f, width=2 if A[a:a + m, 3].max() < 6 else 4, joint='curve')
    for x, z, r, _, _ in J['pantanos']: x, z, r = (x - d['x']) * k * 2, (z - d['z']) * k * 2, max(r * k * 2, 2.5); w.ellipse((x - r, z - r, x + r, z + r), fill=f)
    im = q.resize(im.size, Image.LANCZOS)
im.save(D + 'mapa.png', optimize=True); print(im.size, os.path.getsize(D + 'mapa.png') // 1024, 'KB')
