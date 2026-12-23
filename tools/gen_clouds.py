#!/usr/bin/env python3
"""Textura de nubes (repetible): R masa de cumulos, G bordes algodonosos, B cirros. Sale en assets/textures/clouds.png"""
import numpy as np
from PIL import Image
from scipy.spatial import cKDTree
N = 1024
rng = np.random.default_rng(77)
yy, xx = np.mgrid[0:N, 0:N] / N
P = np.stack([xx.ravel(), yy.ravel()], 1)


def worley(n):
    g = np.stack(np.meshgrid(np.arange(n), np.arange(n)), -1).reshape(-1, 2)
    p = (g + rng.random((n * n, 2)) * .92) / n
    q = np.concatenate([p + (i, j) for i in (-1, 0, 1) for j in (-1, 0, 1)])
    d, _ = cKDTree(q).query(P, workers=-1)
    return 1 - np.clip(d.reshape(N, N) * n / .95, 0, 1)


def fbm(lo, hi, beta, sx=1.0, sy=1.0):
    fy = np.fft.fftfreq(N)[:, None] * N * sy
    fx = np.fft.rfftfreq(N)[None, :] * N * sx
    f = np.hypot(fx, fy)
    a = np.where((f >= lo) & (f <= hi), 1 / np.maximum(f, 1e-6) ** beta, 0)
    z = np.fft.irfft2(a * np.exp(2j * np.pi * rng.random(a.shape)), s=(N, N))
    return (z - z.mean()) / z.std()


def norm(a, s=.17):
    return np.clip((a - a.mean()) / a.std() * s + .5, 0, 1)


big = fbm(1.5, 6, 1.0)
puff = .72 * worley(7) + .28 * worley(15)
puff = (puff - puff.mean()) / puff.std()
base = big * .80 + puff * .50 + fbm(5, 200, 1.75) * .34
lump = .62 * worley(10) + .38 * worley(21)
edge = (lump - lump.mean()) / lump.std() * .62 + fbm(8, 420, 1.55) * .62
cir = fbm(2, 200, 1.55, .35, 1.6) + .5 * fbm(2, 60, 1.3)
Image.fromarray((np.dstack([norm(base), norm(edge), norm(cir)]) * 255 + .5).astype(np.uint8)).save(__import__('os').path.join(__import__('os').path.dirname(__file__), '..', 'assets', 'textures', 'clouds.png'))
