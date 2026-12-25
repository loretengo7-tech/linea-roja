"""Relieve y costa del pais: alturas del GSI (mosaico de zoom 7) llevadas al reparto de japon.py, mas el Fuji en su lugar.   costa(paso) -> X, Z, tierra (bool), altura"""
import math, glob, os, sys
import numpy as np
from PIL import Image
from scipy.interpolate import RBFInterpolator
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
    """Punto del juego -> (lat, lon) de verdad, estirando el mapa para que cada lugar caiga en el suyo."""
    k = list(J.POS); P = np.array([J.POS[q] for q in k], float); C = np.array([J.crudo(J.L[q]['lat'], J.L[q]['lon']) for q in k])
    f = RBFInterpolator(P / 1000, (C - P) / 1000, kernel='linear', smoothing=.02, degree=0); Q = np.column_stack((X.ravel(), Z.ravel())); D = np.vstack([f(q / 1000) for q in np.array_split(Q, 40)]) * 1000; C_ = Q + D
    x, n = (C_[:, 0] - 2040) / J.ESC, -(C_[:, 1] + 3300) / J.ESC; c, s = math.cos(J.GIRO), math.sin(J.GIRO); e, no = x * c - n * s, x * s + n * c
    la = J.TOKIO[0] + no / 110.95; return la.reshape(X.shape), (J.TOKIO[1] + e / (111.32 * np.cos(np.radians((la + J.TOKIO[0]) / 2)))).reshape(X.shape)

def base(paso, dirt):
    X, Z = np.meshgrid(np.arange(J.X[0], J.X[1] + 1, paso, float), np.arange(J.Z[0], J.Z[1] + 1, paso, float)); la, lo = real(X, Z); A, x0, y0 = mosaico(dirt)
    px = ((lo + 180) / 360 * 128 - x0) * 256 - .5; py = ((1 - np.arcsinh(np.tan(np.radians(la))) / math.pi) / 2 * 128 - y0) * 256 - .5
    m = np.isfinite(A).astype(float); H = np.where(m > 0, A, 0); t = map_coordinates(gaussian_filter(m, .8), [py, px], order=1, cval=0); h = map_coordinates(gaussian_filter(H, 1.3), [py, px], order=1, cval=0)
    rng = np.random.default_rng(7)
    def ruido(e): q = gaussian_filter(rng.normal(size=X.shape), e / paso, mode='wrap'); return q / q.std()
    t = t + .10 * ruido(90) + .05 * ruido(40)
    for i, (a, b) in J.POS.items():      # cada lugar pisa tierra firme, con campo alrededor
        d = np.hypot(np.maximum(abs(X - a) - 480, 0), np.maximum(abs(Z - b) - 420, 0)); t += .75 * np.clip(1 - d / 620, 0, 1)
    a, b = J.FIJOS['boca']; t += .8 * np.clip(1 - np.hypot(X - a, Z - b) / 420, 0, 1)
    c = np.array(J.POS['fuji']) + J.CONO; r = np.hypot(X - c[0], Z - c[1]); t += np.clip(1.3 - r / 1300, 0, 1)
    bor = np.minimum.reduce([X - J.X[0], J.X[1] - X, Z - J.Z[0], J.Z[1] - Z]); t -= np.clip(1 - bor / 330, 0, 1) * 2
    ka = J.POS['kamakura']; t -= np.clip((690 - np.hypot((X - ka[0]) * .72, Z - ka[1] - 1070) + 25 * ruido(60)) / 90, 0, 2)      # la bahia de Kamakura mira al mar abierto
    T = t > .5; l, n = label(T); c_ = np.bincount(l.ravel()); T &= c_[l] > 60000 / paso ** 2; l, n = label(~T); c_ = np.bincount(l.ravel()); T |= c_[l] < 90000 / paso ** 2
    orilla = distance_transform_edt(T) * paso; h = np.clip(h, 0, None) * .085 * (1 + .30 * ruido(170) + .16 * ruido(70)) + 5 + 4 * ruido(120); h = np.maximum(h, 2) * np.clip(orilla / 260, 0, 1) ** .7
    for i, (a, b) in J.POS.items(): d = np.hypot(np.maximum(abs(X - a) - 480, 0), np.maximum(abs(Z - b) - 420, 0)); h *= np.clip(d / 460, 0, 1) ** 1.2 * .92 + .08
    fu = 560 * np.clip(1 - r / 1400, 0, 1) ** 1.75; h = np.where(r < 1400, np.maximum(h * np.clip((r - 500) / 900, 0, 1), fu), h)
    return X, Z, T, np.where(T, np.maximum(h, 1.2), -8 * np.clip(distance_transform_edt(~T) * paso / 60, .3, 1))
