#!/usr/bin/env python3
"""Sonidos del mundo abierto, sintetizados (originales, sin muestras de terceros). python3 tools/gen_audio_world.py"""
import os, wave
import numpy as np
from scipy import signal as sg
O = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'assets', 'audio')
SR = 32000
R = np.random.default_rng(11)
T = lambda s: np.arange(int(s * SR)) / SR
def save(n, x, peak=.85):
    x = np.asarray(x, float); x = x - x.mean(); x = x / (np.abs(x).max() + 1e-9) * peak
    k = min(64, len(x) // 8)
    if n not in LOOPS: x[:k] *= np.linspace(0, 1, k); x[-k:] *= np.linspace(1, 0, k)
    with wave.open(f'{O}/{n}.wav', 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype('<i2').tobytes())
LOOPS = {'heli', 'boat'}
def bp(x, a, b, o=2): return sg.sosfilt(sg.butter(o, [a, min(b, SR * .49)], 'bp', fs=SR, output='sos'), x)
def noise(s, a, b, o=2): x = bp(R.standard_normal(int(s * SR)), a, b, o); return x / x.std()
def env(s, at, dec): t = T(s); return np.minimum(t / at, 1) * np.exp(-np.maximum(t - at, 0) * dec)
def tone(f, s, dec, h=(1,)): t = T(s); return sum(a * np.sin(2 * np.pi * f * (i + 1) * t) for i, a in enumerate(h)) * np.exp(-t * dec)
def put(L, x, t, g=1.):
    i = int(t * SR); n = min(len(x), len(L) - i)
    if n > 0: L[i:i + n] += x[:n] * g
def thud(f, s, dec, sweep=.5): t = T(s); return np.sin(2 * np.pi * f * (t + sweep * (1 - np.exp(-t * 30)) / 30)) * np.exp(-t * dec)
def Z(s): return np.zeros(int(s * SR))
def loopn(n, shape):
    f = np.fft.rfftfreq(n, 1 / SR); return np.fft.irfft(shape(f) * np.exp(1j * R.uniform(0, 6.283, len(f))), n)

# Puertas y pasos
L = Z(.9); put(L, noise(.05, 1500, 6000) * env(.05, .001, 90), 0, .25); put(L, noise(.35, 200, 900) * np.hanning(int(.35 * SR)), .06, .06); put(L, thud(95, .3, 16) , .5, .9); put(L, noise(.12, 300, 2500) * env(.12, .001, 45), .5, .22); save('door', L)
L = Z(.6); put(L, thud(80, .35, 15), .02, 1); put(L, noise(.2, 180, 1600) * env(.2, .001, 28), .02, .35); put(L, noise(.04, 2500, 8000) * env(.04, .001, 120), .05, .15); save('car_door', L)
L = Z(1.4); put(L, noise(1.0, 1800, 9000) * env(1.0, .03, 4.2), 0, .4); put(L, thud(110, .3, 18), .95, .8); save('bus_door', L)
L = Z(.5)
for t in (0, .13): put(L, noise(.03, 1800, 7000) * env(.03, .0005, 160), t, .5); put(L, tone(2300, .06, 60), t, .3)
save('lock', L, .6)
save('step', noise(.13, 250, 3200) * env(.13, .003, 38) * .5 + np.pad(thud(110, .1, 40), (0, len(T(.13)) - len(T(.1)))) * .9, .5)
save('step_soft', noise(.2, 500, 6500) * np.hanning(len(T(.2))) * (1 + .6 * noise(.2, 20, 90)), .4)
L = Z(.4); put(L, thud(70, .3, 17), 0, 1); put(L, noise(.18, 200, 2400) * env(.18, .002, 24), 0, .35); save('land', L)
L = noise(1.3, 300, 5500) * env(1.3, .02, 4.5)
for k in range(26): f = R.uniform(350, 1300); put(L, np.sin(2 * np.pi * (f * T(.09) + 1800 * T(.09) ** 2)) * np.hanning(len(T(.09))), R.uniform(.1, 1.1), .45)
save('splash', L)
# Vehiculos
t = T(1.5); crank = (sg.sawtooth(2 * np.pi * 46 * t) + .5 * noise(1.5, 300, 2500)) * (.55 + .45 * np.sin(2 * np.pi * 8.5 * t)) * (t < .8); vr = sg.sawtooth(2 * np.pi * np.cumsum(np.interp(t, [0, .75, .95, 1.5], [40, 40, 120, 62])) / SR) * np.interp(t, [0, .75, .9, 1.3, 1.5], [0, 0, 1, .5, 0]); save('engine_start', bp(crank * .5 + vr, 60, 2600))
def horn(n, fs, s): t = T(s); x = sum(np.tanh(3 * np.sin(2 * np.pi * f * t + .4 * np.sin(2 * np.pi * f * t))) for f in fs); save(n, bp(x, 180, 4200) * np.minimum(1, np.minimum(t / .015, (s - t) / .04)), .8)
horn('horn', (415, 523), .55); horn('horn_big', (146, 185, 220), .95)
n = int(1.0 * SR); t = np.arange(n) / SR; b = sum(np.exp(-(((t - k / 12) % 1.) * 26)) for k in range(12)); save('heli', loopn(n, lambda f: np.exp(-((f - 160) / 260) ** 2)) * 30 * b * np.sqrt(n) / 60 + .10 * sg.sawtooth(2 * np.pi * 96 * t) * b, .8)
t = np.arange(n) / SR; save('boat', sum(np.sin(2 * np.pi * 38 * k * t + k) / k for k in range(1, 14)) * (1 + .3 * np.sin(2 * np.pi * 19 * t)) + loopn(n, lambda f: np.exp(-((np.log2(np.maximum(f, 1) / 700)) / 1.3) ** 2)) * np.sqrt(n) * .12, .8)
save('pump', noise(1.6, 90, 700) * .5 * np.minimum(1, T(1.6) * 6) + .35 * np.sin(2 * np.pi * 58 * T(1.6)), .5)
# Clima
t = T(4.5); r = noise(4.5, 28, 260); save('thunder', r * np.interp(t, [0, .05, .4, .9, 1.4, 4.5], [0, 1, .55, .8, .4, 0]) + noise(4.5, 300, 3000) * np.exp(-t * 7) * .5)
# Interfaz y objetos
L = Z(.7); put(L, noise(.05, 2000, 9000) * env(.05, .001, 70), 0, .3); put(L, tone(1960, .55, 8, (1, .3, .2)), .08, .5); put(L, tone(2637, .5, 9, (1, .25)), .15, .5); save('cash', L, .6)
L = Z(1.1)
for k, f in enumerate((880, 1109, 1319, 1109)): put(L, tone(f, .3, 11, (1, .2, .08)), k * .13)
save('phone', L, .55)
save('bell', tone(1245, 1.3, 4.5, (1, .4, .25, .12)), .5)
L = Z(1.6); put(L, tone(659, .9, 5, (1, .2)), 0); put(L, tone(523, 1.0, 4.5, (1, .2)), .4); save('lift', L, .5)
save('shutter', np.concatenate([noise(.04, 1500, 9000) * env(.04, .001, 90), Z(.05), noise(.05, 1200, 7000) * env(.05, .001, 80)]), .6)
save('shower', noise(2.4, 900, 11000) * np.minimum(1, np.minimum(T(2.4) * 4, (2.4 - T(2.4)) * 3)), .45)
t = T(2.8); save('flush', noise(2.8, 200, 3800) * np.interp(t, [0, .2, 1.2, 2.0, 2.8], [0, 1, .8, .25, 0]) + noise(2.8, 90, 400) * np.interp(t, [0, 1, 1.7, 2.3], [0, .5, .7, 0]), .5)
L = Z(.9)
for k in (0, .3, .58): put(L, noise(.12, 700, 6000) * env(.12, .005, 32) * (1 + .8 * noise(.12, 30, 120)), k, 1)
save('eat', L, .4)
L = Z(1.1)
for k in (0, .36, .72): f = np.interp(T(.2), [0, .09, .2], [260, 420, 210]); put(L, np.sin(2 * np.pi * np.cumsum(f) / SR) * np.hanning(len(T(.2))), k)
save('drink', L, .4)
save('sizzle', noise(2.0, 2500, 13000) * (.5 + .5 * np.clip(noise(2.0, 8, 60), -1, 2)) * np.minimum(1, np.minimum(T(2.) * 5, (2. - T(2.)) * 2)), .4)
for k, f in enumerate((262, 330, 392, 523, 659, 784)): save(f'note_{k}', tone(f, .5, 7, (1, .35, .15, .06)), .6)
# Voces: tren glotal por formantes
def formant(x, F): return sum(g * sg.lfilter(*sg.iirpeak(f, f / bw, fs=SR), x) for f, bw, g in F)
V = {'a': ((750, 90, 1), (1250, 110, .6), (2600, 160, .3)), 'e': ((450, 70, 1), (1900, 120, .5), (2600, 160, .3)), 'o': ((480, 70, 1), (900, 90, .6), (2500, 160, .15)), 'i': ((300, 60, 1), (2250, 130, .4), (3000, 170, .3))}
def say(f0, k, syl):
    out = []
    for v, d, a in syl:
        t = T(d); f = f0 * a * (1 + .02 * np.sin(2 * np.pi * 5.5 * t)) * np.linspace(1.04, .94, len(t)); src = sg.sawtooth(2 * np.pi * np.cumsum(f) / SR) + .06 * R.standard_normal(len(t))
        out += [formant(src, [(q * k, b, g) for q, b, g in V[v]]) * np.minimum(1, np.minimum(t / .025, (d - t) / .05)), Z(.035)]
    return np.concatenate(out)
save('voice_m', say(118, 1, (('o', .12, 1), ('a', .16, 1.12), ('e', .12, .95), ('a', .2, .88))), .5)
save('voice_f', say(212, 1.16, (('o', .11, 1), ('a', .15, 1.14), ('i', .11, 1.02), ('a', .2, .9))), .5)
t = T(.5); save('gasp', formant(R.standard_normal(len(t)) * .5 + sg.sawtooth(2 * np.pi * np.cumsum(np.linspace(300, 430, len(t))) / SR) * .5, V['a']) * np.interp(t, [0, .06, .3, .5], [0, 1, .5, 0]), .5)
def bark(f, d): t = T(d); return formant(sg.sawtooth(2 * np.pi * np.cumsum(np.interp(t, [0, d * .3, d], [f, f * 1.5, f * .75])) / SR) + .5 * R.standard_normal(len(t)), ((700, 160, 1), (1500, 260, .7), (2700, 400, .3))) * np.interp(t, [0, .012, d * .5, d], [0, 1, .6, 0])
L = Z(.75); put(L, bark(300, .17), 0); put(L, bark(330, .19), .33); save('dog', L, .7)
t = T(.75); save('cat', formant(sg.sawtooth(2 * np.pi * np.cumsum(np.interp(t, [0, .2, .45, .75], [480, 700, 640, 430])) / SR), ((900, 200, 1), (1700, 260, .8), (3300, 400, .4))) * np.interp(t, [0, .08, .45, .75], [0, 1, .8, 0]), .5)
L = Z(1.0)
for k in range(5): f = np.interp(T(.1), [0, .05, .1], [3000 + 500 * (k % 2), 4600, 3500]); put(L, np.sin(2 * np.pi * np.cumsum(f) / SR) * np.hanning(len(T(.1))), k * .17)
save('bird', L, .35)
print('listo')
