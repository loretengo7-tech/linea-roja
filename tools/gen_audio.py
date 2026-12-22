#!/usr/bin/env python3
"""Sintetiza todos los sonidos del juego (originales, sin muestras de terceros)."""
import os, wave, sys
import numpy as np
from scipy import signal as sg
O = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'assets', 'audio')
SR = 44100
rng = np.random.default_rng(3)


def save(name, x, peak=.85, sr=SR):
    x = np.asarray(x, float)
    x = x / (np.abs(x).max() + 1e-9) * peak
    if x.ndim == 1:
        x = x[:, None]
    with wave.open(f'{O}/{name}.wav', 'wb') as w:
        w.setnchannels(x.shape[1]); w.setsampwidth(2); w.setframerate(sr)
        w.writeframes((x * 32767).astype('<i2').tobytes())


def loopfft(n, shape):
    """Ruido coloreado perfectamente ciclico."""
    f = np.fft.rfftfreq(n, 1 / SR)
    return np.fft.irfft(shape(f) * np.exp(1j * rng.uniform(0, 2 * np.pi, len(f))), n)


def bands(*b):
    return lambda f: sum(g * np.exp(-((np.log2(np.maximum(f, 1) / c)) / w) ** 2) for c, w, g in b) / np.sqrt(np.maximum(f, 20))


def engine(name, cyl, rpm, pattern, res, rough, bright, load):
    """Tren de pulsos de escape -> resonancias del colector. El bucle dura un numero entero de ciclos de 720 grados."""
    cyc = 120. / rpm
    ncyc = max(8, int(round(.9 / cyc)))
    n = int(round(cyc * ncyc * SR))
    t = np.arange(n) / SR
    x = np.zeros(n)
    amp_c = 1 + rough * np.array([.5, -.35, .2, -.5, .4, -.1, .3, -.45, .1, -.3, .25, -.15])[:cyl]
    for k in range(ncyc):
        for c in range(cyl):
            t0 = (k + pattern[c]) * cyc + rng.normal() * cyc * .0016
            a = amp_c[c] * (1 + rng.normal() * .05)
            dt = (t - t0 + t[-1] / 2) % (n / SR) - t[-1] / 2
            w = cyc / cyl * (.38 if load else .5)
            m = dt > -w * .1
            pulse = np.where(m, np.maximum(dt + w * .1, 0) / w * np.exp(1 - np.maximum(dt + w * .1, 0) / w * (3.2 if load else 2.2)), 0)
            x += a * pulse
    X = np.fft.rfft(x - x.mean())
    f = np.fft.rfftfreq(n, 1 / SR)
    H = .25 + sum(g / (1 + 1j * q * (f / c - c / np.maximum(f, 1))) for c, q, g in res)
    H *= 1 / (1 + (f / (bright * (1.5 if load else .7))) ** 2) ** .8 * (f / (f + 45))
    y = np.fft.irfft(X * H, n)
    y /= np.abs(y).max()
    y = np.tanh(y * (2.6 if load else 1.3))
    mech = loopfft(n, bands((rpm / 60 * cyl * 2.5, .5, 1), (3200, .6, .5)))
    env = 1 + .6 * np.sin(2 * np.pi * t / cyc * cyl / 2)
    y += mech / mech.std() * (.035 if load else .05) * env
    save(f'engine_{name}_{rpm}_{"on" if load else "off"}', y, .8)


def engines():
    even = lambda n: [i / n for i in range(n)]
    # Cruce de ciguenal en V8: pares irregulares por bancada
    v8 = [0, .125 * 1.12, .25, .375 * 1.06, .5, .625 * 1.05, .75, .875 * 1.02]
    E = {'v12': (12, even(12), [(420, 3, 1.), (1150, 4, .8), (2300, 5, .55)], .10, 5200), 'v8': (8, v8, [(130, 2.2, 1.3), (380, 3, .9), (900, 4, .45)], .32, 2900),
         'i6': (6, even(6), [(210, 2.6, 1.1), (620, 3.5, .8), (1500, 5, .4)], .16, 3500), 'gt3': (8, v8, [(150, 2, 1.4), (520, 3, 1.), (1250, 4, .7)], .28, 4300)}
    for nm, (c, p, r, rg, br) in E.items():
        for rpm in (1000, 2600, 4600, 7000):
            for ld in (True, False):
                engine(nm, c, rpm, p, r, rg, br, ld)


def env(n, a, d):
    t = np.arange(n) / SR
    return np.minimum(1, t / a) * np.exp(-t / d)


def fx():
    n = int(SR * 2)
    sq = loopfft(n, bands((880, .10, 1), (1320, .12, .6), (1900, .2, .35), (600, .5, .25)))
    t = np.arange(n) / SR
    save('skid', sq * (1 + .25 * np.sin(2 * np.pi * 9 * t) + .2 * np.sin(2 * np.pi * 23 * t)), .7)
    save('gravel', loopfft(n, bands((400, 1.2, 1), (2500, 1, .8))) * (1 + .7 * np.abs(loopfft(n, bands((14, .6, 1)))) * 40), .6)
    save('roll', loopfft(n, bands((160, 1.1, 1), (700, 1, .25))), .6)
    save('wind', loopfft(SR * 4, bands((420, 1.4, 1), (1400, 1, .4))) * (1 + .3 * np.sin(2 * np.pi * np.arange(SR * 4) / SR / 2)), .6)
    st = np.stack([loopfft(SR * 4, bands((2600, 1.4, 1), (7000, 1, 1.2), (500, 1, .25))) for _ in range(2)], 1)
    save('rain', st, .5)
    n = int(SR * 1.5)
    save('nitro', loopfft(n, bands((900, .9, 1), (3800, 1.2, 1.4), (140, .5, .8))), .7)
    n = int(SR * .5)
    wh = rng.standard_normal(n)
    save('nitro_start', sg.sosfilt(sg.butter(2, [300, 6000], 'bp', fs=SR, output='sos'), wh) * env(n, .03, .15), .7)
    for i in range(3):
        n = int(SR * .7)
        t = np.arange(n) / SR
        b = sum(np.sin(2 * np.pi * f * t + p) * np.exp(-t * d) for f, p, d in [(70 + 14 * i, 0, 16), (183 + 30 * i, 1, 22), (412, 2, 26), (947 + 60 * i, .5, 34), (1710, 1.2, 40), (2630 - 200 * i, 0, 48)])
        cr = sg.sosfilt(sg.butter(2, [500, 7000], 'bp', fs=SR, output='sos'), rng.standard_normal(n)) * np.exp(-t * 18)
        save(f'crash_{i}', b + .8 * cr, .9)
    n = int(SR * .9)
    t = np.arange(n) / SR
    save('scrape', loopfft(n, bands((1700, .5, 1), (3300, .4, .8), (420, .4, .4))) * (1 + .4 * np.sin(2 * np.pi * 31.1 * t)), .6)
    n = int(SR * .16)
    t = np.arange(n) / SR
    save('shift', (np.sin(2 * np.pi * 95 * t) * np.exp(-t * 45) + .5 * sg.sosfilt(sg.butter(2, [900, 4000], 'bp', fs=SR, output='sos'), rng.standard_normal(n)) * np.exp(-t * 70)), .7)
    n = int(SR * .3)
    pop = np.zeros(n)
    for k in range(3):
        s = int(rng.uniform(0, .13) * SR)
        m = n - s
        pop[s:] += sg.sosfilt(sg.butter(2, [70, 1500], 'bp', fs=SR, output='sos'), rng.standard_normal(m)) * np.exp(-np.arange(m) / SR * 55) * rng.uniform(.5, 1)
    save('backfire', pop, .8)
    for nm, f, d in (('beep_low', 523.25, .22), ('beep_high', 1046.5, .6)):
        n = int(SR * (d + .1)); t = np.arange(n) / SR
        save(nm, (np.sin(2 * np.pi * f * t) + .25 * np.sin(4 * np.pi * f * t)) * np.clip(t / .004, 0, 1) * np.clip((d - t) / .06, 0, 1), .6)
    n = int(SR * .09); t = np.arange(n) / SR
    save('ui_tap', np.sin(2 * np.pi * (900 - 2500 * t) * t) * np.exp(-t * 60), .45)
    save('ui_back', np.sin(2 * np.pi * (520 - 1500 * t) * t) * np.exp(-t * 50), .45)
    n = int(SR * .5); t = np.arange(n) / SR
    save('checkpoint', sum(np.where(t > d, np.sin(2 * np.pi * f * (t - d)) * np.exp(-(t - d) * 9), 0) for f, d in ((784, 0), (1174.7, .09))), .45)


def ambient():
    n = SR * 8
    t = np.arange(n) / SR
    st = lambda f: np.stack([f() for _ in range(2)], 1)
    sw = lambda p, k: .45 + .55 * (.5 + .5 * np.sin(2 * np.pi * t * k / 8 + p)) ** 2
    save('amb_coast', st(lambda: loopfft(n, bands((500, 1.6, 1), (2600, 1.2, .7))) * sw(rng.uniform(0, 1), 1)) , .5)
    save('amb_city', st(lambda: loopfft(n, bands((90, .9, 1.3), (340, 1, .5), (1500, 1.2, .12)))), .5)
    b = np.zeros((n, 2))
    for _ in range(26):   # Pajaros: silbidos cortos con glissando
        s, d, f = int(rng.uniform(0, 7.4) * SR), rng.uniform(.06, .16), rng.uniform(2800, 5200)
        m = int(d * SR); tt = np.arange(m) / SR
        c = np.sin(2 * np.pi * (f * tt + rng.uniform(-6000, 6000) * tt ** 2)) * np.sin(np.pi * tt / d) ** 2
        g = rng.uniform(.2, 1); p = rng.random()
        b[s:s + m, 0] += c * g * p; b[s:s + m, 1] += c * g * (1 - p)
    w = st(lambda: loopfft(n, bands((500, 1.5, 1), (1800, 1, .4))) * sw(rng.uniform(0, 6), 1))
    save('amb_forest', w / w.std() * .06 + b * .16, .4)
    save('amb_desert', st(lambda: loopfft(n, bands((300, 1.1, 1), (900, .5, .35))) * sw(rng.uniform(0, 6), 1)), .45)
    cr = st(lambda: loopfft(n, bands((520, .8, 1), (1100, .7, .7), (2300, .8, .25))) * (1 + .3 * np.sin(2 * np.pi * t * 5 / 8)))
    save('amb_crowd', cr, .45)


def music(name, bpm, prog, drive, seed):
    """Synthwave cinematografico: pad, bajo, arpegio y bateria. 16 compases en bucle."""
    r = np.random.default_rng(seed)
    sr = 32000
    beat = 60 / bpm
    bars = 16
    n = int(round(bars * 4 * beat * sr))
    L = np.zeros((n, 2))
    hz = lambda m: 440 * 2 ** ((m - 69) / 12)

    def add(s, x, pan=.5, g=1.):
        i = np.arange(len(x)) + int(s * sr)
        L[i % n, 0] += x * g * np.sqrt(1 - pan); L[i % n, 1] += x * g * np.sqrt(pan)

    def saw(f, d, cut, a=.01, rel=.1, det=.004):
        t = np.arange(int((d + rel) * sr)) / sr
        x = sum(sg.sawtooth(2 * np.pi * f * (1 + k * det) * t + r.uniform(0, 6)) for k in (-1, 0, 1)) / 3
        x = sg.sosfilt(sg.butter(2, min(cut, sr * .45), fs=sr, output='sos'), x)
        return x * np.minimum(1, t / a) * np.clip((d + rel - t) / rel, 0, 1)
    for b in range(bars):
        root, ch = prog[b % len(prog)]
        t0 = b * 4 * beat
        cut = 700 + 900 * (.5 - .5 * np.cos(2 * np.pi * b / bars))
        for j, m in enumerate(ch):
            add(t0, saw(hz(m), 4 * beat, cut, .5, .9, .006), .25 + .5 * j / len(ch), .11)
        for k in range(8):
            if drive or k % 2 == 0:
                add(t0 + k * beat / 2, saw(hz(root), beat * .38, 420 + 500 * drive, .005, .05, .002) , .5, .34)
        for k in range(16):
            if b >= 4 and (drive or k % 2 == 0):
                m = ch[[0, 2, 1, 3, 2, 1, 3, 2][k % 8] % len(ch)] + 12
                add(t0 + k * beat / 4, saw(hz(m), beat * .12, 2600, .003, .16), .3 + .4 * (k % 2), .07 if b < 8 else .1)
        for k in range(4):
            if drive or b >= 8:
                t = np.arange(int(.3 * sr)) / sr
                add(t0 + k * beat, np.sin(2 * np.pi * (48 * t + 9 * (1 - np.exp(-t * 32)))) * np.exp(-t * 13), .5, .6)
                h = rng.standard_normal(int(.05 * sr)); h = np.diff(h, prepend=0) * np.exp(-np.arange(len(h)) / sr * 90)
                add(t0 + (k + .5) * beat, h, .6, .09)
                if k % 2:
                    s = rng.standard_normal(int(.25 * sr)); s = sg.sosfilt(sg.butter(1, [400, 6500], 'bp', fs=sr, output='sos'), s) * np.exp(-np.arange(len(s)) / sr * 17)
                    add(t0 + k * beat, s, .5, .24)
    # Reverberacion ciclica
    ir = rng.standard_normal((int(1.8 * sr), 2)) * np.exp(-np.arange(int(1.8 * sr)) / sr * 3.2)[:, None]
    wet = np.stack([np.fft.irfft(np.fft.rfft(L[:, c]) * np.fft.rfft(ir[:, c], n), n) for c in range(2)], 1)
    save(name, np.tanh((L + wet / np.abs(wet).max() * np.abs(L).max() * .33) * .9), .7, sr)


os.makedirs(O, exist_ok=True)
engines(); fx(); ambient()
music('music_menu', 92, [(33, [57, 60, 64, 67]), (29, [57, 60, 65, 69]), (36, [55, 60, 64, 67]), (31, [55, 59, 62, 67])], 0, 1)
music('music_race', 128, [(33, [57, 60, 64, 69]), (33, [57, 60, 64, 67]), (29, [53, 57, 60, 65]), (31, [55, 59, 62, 67])], 1, 2)
print(len(os.listdir(O)), 'archivos')
