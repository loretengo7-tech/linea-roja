#!/usr/bin/env python3
"""Sonidos del barrio hechos por sintesis, sin ninguna grabacion: la melodia de las cinco de los altavoces municipales (melodia propia),
la campana del templo, el furin y los ruidos de casa que se oyen desde la calle.
Uso: python3 tools/sonidos_barrio.py    (necesita ffmpeg, numpy y scipy; escribe assets/audio/*.ogg)"""
import os, subprocess
import numpy as np
from scipy.signal import butter, sosfilt
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + '/assets/audio/'; HZ = 32000
az = np.random.default_rng(17)
def seg(s): return np.arange(int(s * HZ)) / HZ
def banda(a, lo, hi, n=2): return sosfilt(butter(n, [lo, hi], 'band', fs=HZ, output='sos'), a)
def bajo(a, hi, n=2): return sosfilt(butter(n, hi, 'low', fs=HZ, output='sos'), a)
def pon(o, t, a, v=1.0):
    i = int(t * HZ); n = min(len(a), len(o) - i)
    if n > 0: o[i:i + n] += a[:n] * v
def golpe(f, s, parciales, ataque=.002):
    t = seg(s); a = sum(v * np.sin(2 * np.pi * f * k * t + p) * np.exp(-t / d) for k, v, d, p in parciales); n = int(ataque * HZ); a[:n] *= np.linspace(0, 1, n); m = int(.05 * HZ); a[-m:] *= np.linspace(1, 0, m); return a
def ruido(s): return az.standard_normal(int(s * HZ))
def guarda(n, a, nivel, q=3):
    a = a / np.abs(a).max() * nivel; b = (a * 32767).astype('<i2').tobytes()
    subprocess.run(['ffmpeg', '-y', '-v', 'error', '-f', 's16le', '-ar', str(HZ), '-ac', '1', '-i', '-', '-map_metadata', '-1', '-c:a', 'libvorbis', '-q:a', str(q), f'{R}{n}.ogg'], input=b, check=True)
    print(n, round(len(a) / HZ, 1), 's', os.path.getsize(f'{R}{n}.ogg') // 1024, 'KB')

# ---- las cinco: carillon por un altavoz de bocina, y los otros altavoces del pueblo que llegan tarde
MI = {'sol': 392.0, 'la': 440.0, 'si': 493.88, 're': 587.33, 'mi': 659.26, 'sol2': 783.99, 'la2': 880.0}
MELODIA = [('re', 1), ('mi', 1), ('sol2', 2), ('mi', 1), ('re', 1), ('si', 2), ('la', 1), ('si', 1), ('re', 1.5), ('mi', .5), ('la', 3),
           ('re', 1), ('mi', 1), ('la2', 2), ('sol2', 1), ('mi', 1), ('re', 2), ('si', 1), ('la', 1), ('si', 1), ('re', 1), ('sol', 4)]
T = .46; o = np.zeros(int((sum(d for _, d in MELODIA) * T + 5) * HZ)); t = .2
for n, d in MELODIA:
    pon(o, t, golpe(MI[n], 3.2, [(1, 1, 1.1, 0), (2, .45, .7, .4), (3.01, .22, .4, 1), (4.2, .12, .22, 2), (5.4, .06, .12, 0)]))
    if d >= 2: pon(o, t, golpe(MI[n] / 2, 3.2, [(1, .5, 1.4, 0), (2, .15, .8, 0)]))
    t += d * T
bocina = np.tanh(banda(o, 420, 3000, 2) * 1.6); lejos = np.zeros(len(o))
for s, v, f in ((0, 1, 3000), (.37, .42, 2000), (.81, .30, 1500), (1.32, .17, 1100)): pon(lejos, s, bajo(bocina, f), v)
guarda('melodia_cinco', lejos, .8)
# ---- campana grande de templo: golpe de tronco, cuerpo grave que late y dura
guarda('campana_templo', golpe(98, 11, [(1, 1, 4.2, 0), (1.012, .8, 4.0, 1), (2.02, .5, 2.4, .3), (2.76, .42, 1.6, 0), (4.1, .2, .8, 0), (5.43, .12, .4, 1), (6.8, .06, .2, 0)], .012) + np.pad(bajo(ruido(.12), 500) * np.exp(-seg(.12) / .03) * 1.5, (0, 11 * HZ - int(.12 * HZ))), .85)
# ---- furin: el badajo de vidrio que toca de a dos o tres
o = np.zeros(4 * HZ)
for t, v in ((.05, 1), (.21, .5), (.72, .8), (.81, .35), (1.9, .55), (2.02, .7)): pon(o, t, golpe(2350 * (1 + az.uniform(-.004, .004)), 1.8, [(1, 1, .55, 0), (1.52, .5, .3, 0), (2.71, .3, .18, 0), (4.3, .12, .07, 0)], .0006), v)
guarda('furin', o, .6)
# ---- casa: platos, cuchillo en la tabla, aspiradora, television y puerta corrediza
o = np.zeros(6 * HZ); t = .1
while t < 5.4:
    f = az.uniform(1500, 3600); pon(o, t, golpe(f, .5, [(1, 1, .09, 0), (1.73, .6, .06, 0), (2.9, .4, .03, 0)], .0005), az.uniform(.25, 1)); t += az.choice([.09, .16, .4, .8], p=[.3, .3, .25, .15])
guarda('casa_vajilla', o + bajo(ruido(6), 900) * .02, .6)
o = np.zeros(5 * HZ); t = .1
for _ in range(17):
    n = ruido(.09) * np.exp(-seg(.09) / .012); pon(o, t, banda(n, 220, 1700) + golpe(210, .09, [(1, .5, .03, 0)])[:len(n)], az.uniform(.6, 1)); t += .19 + az.uniform(-.015, .02) + (.7 if _ in (6, 12) else 0)
guarda('casa_cuchillo', o, .6)
t = seg(9); giro = 1 + .025 * np.sin(2 * np.pi * .43 * t) + .015 * np.sin(2 * np.pi * .9 * t); f = np.cumsum(187 * giro) / HZ
o = banda(ruido(9), 260, 3200) * .30 * (1 + .35 * np.sin(2 * np.pi * .43 * t)) + sum(v * np.sin(2 * np.pi * k * f) for k, v in ((1, .5), (2, .35), (3, .2), (6, .1)))
e = np.clip(np.minimum(t / 1.0, (9 - t) / 1.1), 0, 1); guarda('casa_aspiradora', o * e, .5)
# television: silabeo sin palabras (formantes que saltan) y una cortina de tres notas
o = np.zeros(10 * HZ); t = .1
while t < 7.6:
    s = az.uniform(.09, .2); q = seg(s); f0 = az.uniform(105, 215); fuente = np.sign(np.sin(2 * np.pi * f0 * q)) * .4 + ruido(s)[:len(q)] * .15
    c = az.uniform(380, 800); pon(o, t, (banda(fuente, c * .8, c * 1.25, 1) + .5 * banda(fuente, c * 2.3, c * 3, 1)) * np.sin(np.pi * q / s) ** .7, az.uniform(.5, 1)); t += s + az.choice([.01, .05, .35], p=[.6, .28, .12])
for i, k in enumerate((523.25, 659.26, 783.99, 1046.5)): pon(o, 7.9 + i * .17, golpe(k, 1.3, [(1, .3, .35, 0), (2, .12, .2, 0)], .01))
guarda('casa_tele', bajo(o, 1900), .5)
t = seg(1.1); e = np.interp(t, [0, .08, .62, .70, 1.1], [0, 1, .8, 0, 0]); o = banda(ruido(1.1), 300, 2100) * e * (1 + .6 * np.sin(2 * np.pi * 31 * t)); pon(o, .70, golpe(160, .3, [(1, 3, .05, 0), (2.3, 1.6, .03, 0)])); guarda('casa_puerta', o, .6)
# Obra: tandas de martillo sobre madera, cada una con su compas, y una sierra circular a lo lejos
o = np.zeros(int(9 * HZ)); t0 = .2
for n, paso, f in [(5, .34, 420), (4, .31, 455), (6, .36, 405)]:
    for i in range(n):
        g = golpe(f * (1 + .02 * i), .22, [(1, 1, .035, 0), (2.7, .6, .018, 1), (5.3, .4, .010, 0)], .001); pon(o, t0, g, .7 + .3 * (i % 2)); t0 += paso
    t0 += .75
s_ = 2.2; e = np.interp(seg(s_), [0, .35, 1.7, 2.2], [0, 1, .85, 0]); f = 620 + 260 * np.interp(seg(s_), [0, .4, .8, 1.7, 2.2], [0, 1, .7, .75, 0])
si = np.sign(np.sin(2 * np.pi * np.cumsum(f) / HZ)) * .25 + banda(ruido(s_), 1800, 5200) * .3; pon(o, 6.6, bajo(si, 3800) * e, .35)
guarda('obra', o, .7)
