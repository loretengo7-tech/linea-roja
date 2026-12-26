#!/usr/bin/env python3
"""Sonido de arroyo por sintesis, en bucle sin costura: python3 tools/pais/sonido_arroyo.py -> assets/audio/arroyo.ogg"""
import os, subprocess, numpy as np
R = 32000; T = 12.0; N = int(R * T); g = np.random.default_rng(3); f = np.fft.rfftfreq(N, 1 / R)
def ruido(lo, hi, pend):      # ruido con forma, periodico en N: por eso empalma solo
    a = np.where((f > lo) & (f < hi), np.maximum(f, 1.) ** pend, 0) * np.exp(-((np.log(np.maximum(f, 1)) - np.log((lo * hi) ** .5)) / 1.1) ** 2)
    y = np.fft.irfft(a * np.exp(1j * g.uniform(0, 6.283, len(f))), N); return y / np.abs(y).std()
def lento(h, k):      # ondulacion lenta, tambien periodica
    y = sum(g.normal() * np.sin(2 * np.pi * i * np.arange(N) / N + g.uniform(0, 6.28)) for i in range(1, h)); return 1 + k * y / np.abs(y).max()
y = .30 * ruido(180, 1400, -.4) * lento(14, .35) + .13 * ruido(1200, 7000, -.3) * lento(40, .5)
for _ in range(900):      # burbujas: un tono corto que sube un poco y se apaga
    d = g.uniform(.012, .055); n = int(d * R); t = np.arange(n) / R; f0 = np.exp(g.normal(np.log(780), .45)); s = np.sin(2 * np.pi * (f0 * t + f0 * g.uniform(1, 5) * t * t)) * np.exp(-t / d * 5) * np.minimum(1, t / .002)
    i = (g.integers(N) + np.arange(n)) % N; y[i] += s * g.uniform(.05, .34)
y = np.tanh(y / np.abs(y).max() * 1.6) * .72
D = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))) + '/assets/audio/arroyo.ogg'
subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-f', 's16le', '-ar', str(R), '-ac', '1', '-i', '-', '-c:a', 'libvorbis', '-q:a', '3', D], input=(y * 32767).astype('<i2').tobytes(), check=True); print(os.path.getsize(D) // 1024, 'KB')
