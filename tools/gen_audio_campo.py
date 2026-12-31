#!/usr/bin/env python3
"""Bichos y lluvia sobre superficies, sintetizados (originales, sin muestras de terceros). python3 tools/gen_audio_campo.py"""
import os, wave
import numpy as np
from scipy import signal as sg
O = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'assets', 'audio')
SR = 24000
R = np.random.default_rng(23)
T = lambda s: np.arange(int(s * SR)) / SR
TAU = 2 * np.pi

def save(n, x, peak=.7, rulo=False):
    x = np.asarray(x, float)
    if rulo:      # el final se funde con el principio
        k = int(.5 * SR); u = np.sqrt(np.linspace(0, 1, k)); y = x[:-k].copy(); y[:k] = x[:k] * u + x[-k:] * u[::-1]; x = y
    x = x - x.mean(); x *= peak / (np.abs(x).max() + 1e-9)
    if not rulo: x[:200] *= np.linspace(0, 1, 200); x[-900:] *= np.linspace(1, 0, 900)
    with wave.open(f'{O}/{n}.wav', 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype('<i2').tobytes())

def bp(x, a, b, o=2): return sg.sosfilt(sg.butter(o, [a, min(b, SR * .49)], 'bp', fs=SR, output='sos'), x)
def ruido(s, a, b): x = bp(R.standard_normal(int(s * SR)), a, b); return x / x.std()
def put(L, x, t, g=1.):
    i = int(t * SR); n = min(len(x), len(L) - i)
    if n > 0: L[i:i + n] += x[:n] * g
def fase(f): return np.cumsum(f) * TAU / SR

# cigarra parda: chirrido parejo, como aceite friendose
s = 6.5; t = T(s)
save('cigarra_0', ruido(s, 4200, 7600) * (.55 + .45 * np.sin(TAU * 47 * t) ** 2) * (.85 + .15 * np.sin(TAU * .31 * t)), .5, True)
# cigarra "miin miin miin mii"
L = np.zeros(int(6.4 * SR)); p = .1
for k in range(8):
    d = .46 if k < 7 else 1.3; u = T(d); e = np.sin(np.pi * np.clip(u / d, 0, 1)) ** .6
    f = 4050 + 260 * np.sin(np.pi * u / d) - (250 * u / d if k == 7 else 0)
    put(L, np.sin(fase(f)) * e * (.55 + .45 * np.sin(TAU * 105 * u)), p); put(L, ruido(d, 3500, 6500) * e * .22, p); p += d + .13
save('cigarra_1', L, .5)
# higurashi, al caer el sol: "kana kana kana", baja de a poco
L = np.zeros(int(4.6 * SR)); p = .05
for k in range(24):
    d = .115 + .0022 * k; u = T(d); f = 4650 - 26 * k + 180 * np.exp(-u * 45)
    put(L, np.sin(fase(f)) * np.minimum(u / .006, 1) * np.exp(-u * 17), p, np.sin(np.pi * min((k + 2) / 24, 1)) ** .5 + .1); p += d + .035 + .0012 * k
save('higurashi', L, .5)
# grillo campanilla: "riiin riiin"
L = np.zeros(int(4.2 * SR))
for p0 in (.1, 1.45, 2.8):
    d = 1.1; u = T(d); e = np.sin(np.pi * u / d) ** .7
    put(L, (np.sin(TAU * 4180 * u) + .4 * np.sin(TAU * 4228 * u)) * e * (.35 + .65 * np.maximum(np.sin(TAU * 27 * u), 0)), p0)
save('grillo_0', L, .4)
# grillo comun: tandas cortas
L = np.zeros(int(4.0 * SR))
for p0 in np.arange(.1, 3.7, .52):
    for j in range(4): u = T(.032); put(L, np.sin(TAU * 4720 * u) * np.sin(np.pi * u / .032), p0 + j * .055, .7 + .1 * j)
save('grillo_1', L, .4)
# ranas de arrozal: cada una con su ritmo
def croa(f, n):
    x = np.zeros(int((n * .024 + .05) * SR))
    for j in range(n): u = T(.022); put(x, np.exp(-u * 150) * (np.sin(TAU * f * u) + .55 * np.sin(TAU * f * 2.02 * u) + .3 * np.sin(TAU * f * 3.1 * u)), j * .024, np.sin(np.pi * (j + 1) / (n + 1)))
    return x
L = np.zeros(int(7.5 * SR))
for _ in range(9):
    f = R.uniform(900, 1700); n = int(R.integers(5, 10)); p = R.uniform(0, .8); paso = R.uniform(.34, .62); g = R.uniform(.2, 1)
    while p < 7.2: put(L, croa(f * R.uniform(.98, 1.02), n), p, g); p += paso * R.uniform(.92, 1.1) * (4 if R.random() < .07 else 1)
save('ranas', L, .5, True)
# uguisu: una nota larga y tenue y el "hokekyo"
L = np.zeros(int(2.2 * SR)); u = T(.95); put(L, np.sin(TAU * 1950 * u) * np.sin(np.pi * np.clip(u / .95, 0, 1)) ** .8 * (.3 + .7 * u), .05)
for p0, d, a, b in ((1.06, .10, 2300, 3900), (1.18, .09, 3700, 2600), (1.29, .20, 4100, 2100)):
    u = T(d); put(L, np.sin(fase(np.linspace(a, b, len(u)))) * np.sin(np.pi * u / d) ** .6, p0)
L += .16 * np.convolve(L, np.exp(-T(.35) * 11) * R.standard_normal(len(T(.35))) / 60, 'full')[:len(L)]
save('uguisu', L, .5)
# milano: "piiiihyororo"
L = np.zeros(int(2.3 * SR)); u = T(2.0); f = 2900 - 420 * np.clip((u - .1) / .7, 0, 1) + 230 * np.sin(TAU * 8.5 * u) * np.clip((u - .75) / .25, 0, 1) - 330 * np.clip((u - .9) / 1.1, 0, 1)
put(L, np.sin(fase(f)) * np.sin(np.pi * u / 2.0) ** .5 * (1 - .35 * u / 2), .1); save('milano', L, .5)
# lluvia sobre chapa (techo del auto) y sobre tela tirante (paraguas): golpecitos sueltos con el tono de cada cosa
def golpes(s, por_s, f0, f1, dec, fondo, a, b):
    L = ruido(s, a, b) * fondo
    for _ in range(int(s * por_s)):
        u = T(.05); f = R.uniform(f0, f1); put(L, np.sin(TAU * f * u + R.uniform(0, 6)) * np.exp(-u * dec * R.uniform(.7, 1.4)), R.uniform(0, s - .06), R.exponential(.5))
    return L
save('lluvia_chapa', golpes(6.5, 260, 260, 900, 120, .10, 300, 2600), .6, True)
save('lluvia_paraguas', golpes(6.5, 190, 480, 1500, 210, .09, 900, 5200), .6, True)
# gotera despues de llover
L = np.zeros(int(.5 * SR)); u = T(.09); put(L, np.sin(fase(900 + 2600 * (u / .09) ** 2)) * np.sin(np.pi * u / .09), .02); u = T(.2); put(L, np.sin(TAU * 1500 * u) * np.exp(-u * 40), .10, .4); save('gota', L, .4)

# señales de los cruces: dos notas de cuclillo y un piar corto, con timbre de parlante chico
def nota(L, t0, d, f0, f1, g=1.):
    u = T(d); f = f0 + (f1 - f0) * u / d; e = np.minimum(u / .012, 1) * np.exp(-u * 5.5 / d) ** .55 * np.minimum((d - u) / .03, 1)
    put(L, (np.sin(fase(f)) + .28 * np.sin(2 * fase(f)) + .10 * np.sin(3 * fase(f))) * e, t0, g)
L = np.zeros(int(.72 * SR)); nota(L, .0, .20, 1210, 1190); nota(L, .27, .36, 960, 945); save('cruce_kakko', bp(L, 500, 5000, 1), .55)
L = np.zeros(int(.46 * SR)); nota(L, .0, .15, 2050, 2900); nota(L, .17, .20, 2750, 1950, .85); save('cruce_piyo', bp(L, 900, 7000, 1), .5)
