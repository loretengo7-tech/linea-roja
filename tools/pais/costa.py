"""Relieve y costa del pais: alturas del GSI (mosaico de zoom 7) llevadas al reparto de japon.py, mas el Fuji en su lugar.   costa(paso) -> X, Z, tierra (bool), altura"""
import math, glob, os, sys
import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt, gaussian_filter, label, map_coordinates
import japon as J

def mosaico(dirt):
    x0, x1, y0, y1 = 109, 116, 44, 53; A = np.full(((y1 - y0 + 1) * 256, (x1 - x0 + 1) * 256), np.nan)
    for f in glob.glob(f'{dirt}/7-*.png'):
        x, y = map(int, os.path.basename(f)[2:-4].split('-'))
        try: a = np.asarray(Image.open(f).convert('RGB')).astype(int)
        except Exception: continue
        v = a[..., 0] * 65536 + a[..., 1] * 256 + a[..., 2]; h = np.where(v < 2 ** 23, v, v - 2 ** 24) * .01
        A[(y - y0) * 256:(y - y0 + 1) * 256, (x - x0) * 256:(x - x0 + 1) * 256] = np.where(v == 2 ** 23, np.nan, h)
    return A, x0, y0

def real(X, Z):
    """Punto del juego -> (lat, lon) de verdad. Lejos de los lugares el mapa es exacto; cerca de uno corrido, el terreno se corre con el."""
    P = {**J.POS, **J.BARRIOS}; O = {k: J.crudo(J.L[k]['lat'], J.L[k]['lon']) for k in J.POS}; O.update({k: (a, b + 1300) for k, (a, b) in J.BARRIOS.items()}); W = np.full(X.shape, .25); DX = np.zeros(X.shape); DZ = np.zeros(X.shape)
    for k, (a, b) in P.items(): w = np.exp(-((X - a) ** 2 + (Z - b) ** 2) / 1300. ** 2); W += w; DX += w * (O[k][0] - a); DZ += w * (O[k][1] - b)
    return J.latlon(X + DX / W, Z + DZ / W)

def base(paso, dirt):
    X, Z = np.meshgrid(np.arange(J.X[0], J.X[1] + 1, paso, float), np.arange(J.Z[0], J.Z[1] + 1, paso, float)); la, lo = real(X, Z); A, x0, y0 = mosaico(dirt)
    px = ((lo + 180) / 360 * 128 - x0) * 256 - .5; py = ((1 - np.arcsinh(np.tan(np.radians(la))) / math.pi) / 2 * 128 - y0) * 256 - .5
    m = np.isfinite(A).astype(float); H = np.where(m > 0, A, 0); t = map_coordinates(gaussian_filter(m, .8), [py, px], order=1, cval=0); h = map_coordinates(gaussian_filter(H, 1.3), [py, px], order=1, cval=0)
    t[(lo > 145.35) & (la > 43.55)] = 0      # el mapa llega hasta Hokkaido
    rng = np.random.default_rng(7)
    def ruido(e): q = gaussian_filter(rng.normal(size=X.shape), e / paso, mode='wrap'); return q / q.std()
    t = t + .07 * ruido(90) + .04 * ruido(40)
    L_ = {**J.POS, **J.BARRIOS}; lej = lambda a, b: np.hypot(np.maximum(abs(X - a) - 480, 0), np.maximum(abs(Z - b) - 420, 0))
    for a, b in L_.values(): t += .75 * np.clip(1 - lej(a, b) / 330, 0, 1)      # cada lugar pisa tierra firme
    c = np.array(J.POS['fuji']) + J.CONO; r = np.hypot(X - c[0], Z - c[1]); t += np.clip(1.2 - r / 1100, 0, 1)
    bor = np.minimum.reduce([X - J.X[0], J.X[1] - X, Z - J.Z[0], J.Z[1] - Z]); t -= np.clip(1 - bor / 330, 0, 1) * 2
    T = t > .5; l, n = label(T); c_ = np.bincount(l.ravel()); T &= c_[l] > 40000 / paso ** 2; l, n = label(~T); c_ = np.bincount(l.ravel()); T |= c_[l] < 90000 / paso ** 2
    orilla = distance_transform_edt(T) * paso; h = np.clip(h, 0, None) * .085 * (1 + .30 * ruido(170) + .16 * ruido(70)) + 5 + 4 * ruido(120); h = np.maximum(h, 2) * np.clip(orilla / 260, 0, 1) ** .7
    for a, b in L_.values(): d = lej(a, b); h *= np.clip(d / 460, 0, 1) ** 1.2 * .92 + .08
    fu = 560 * np.clip(1 - r / 1250, 0, 1) ** 1.75; h = np.where(r < 1250, np.maximum(h * np.clip((r - 500) / 900, 0, 1), fu), h)
    return X, Z, T, np.where(T, np.maximum(h, 1.2), -8 * np.clip(distance_transform_edt(~T) * paso / 60, .3, 1))
