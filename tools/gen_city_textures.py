#!/usr/bin/env python3
"""Texturas urbanas de Ciudad Neon (todo original). Los carteles salen de gen_signs.py."""
import os
import numpy as np
from PIL import Image
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); O = R + '/assets/textures/'
# Placas de megaestructura: R = altura, G = suciedad, B = luces
n = 1024; h = np.full((n, n), .5, np.float32); lt = np.zeros((n, n), np.float32); rng = np.random.default_rng(5)
for _ in range(900):
    w_, h_ = rng.integers(10, 150), rng.integers(8, 90); x, y = rng.integers(0, n), rng.integers(0, n); v = rng.uniform(.25, .95); ix = np.arange(x, x + w_) % n; iy = np.arange(y, y + h_) % n; h[np.ix_(iy, ix)] = v
    if rng.random() < .22: h[np.ix_(iy[::6], ix)] = v * .6
    if rng.random() < .16: lt[np.ix_(iy[h_ // 2:h_ // 2 + 3], ix[4:-4:9])] = 1
for _ in range(60): y = rng.integers(0, n); h[y:y + 5, :] = .9
for _ in range(40): x = rng.integers(0, n); h[:, x:x + 6] = .95
f = np.hypot(*np.meshgrid(np.fft.fftfreq(n) * n, np.fft.fftfreq(n) * n)); f[0, 0] = 1; g = np.fft.ifft2(np.fft.fft2(rng.standard_normal((n, n))) * f ** -1.3).real; g = (g - g.min()) / np.ptp(g)
Image.fromarray((np.dstack([h, g, lt]) * 255).astype(np.uint8)).save(O + 'greeble.png')
