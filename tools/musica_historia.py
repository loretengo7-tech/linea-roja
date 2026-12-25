#!/usr/bin/env python3
"""Musica original de «Las luces de Akari»: piano, cuerdas y caja de musica sintetizados; todas las piezas usan el mismo tema.
uso: python3 tools/musica_historia.py [pieza ...]   -> assets/audio/hist_<pieza>.ogg"""
import os, subprocess, sys, wave
import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve

SR = 32000
RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
N = {'C': 0, 'D': 2, 'E': 4, 'F': 5, 'G': 7, 'A': 9, 'B': 11}
def hz(n):
    k = N[n[0]] + (1 if '#' in n else -1 if 'b' in n else 0) + 12 * (int(n[-1]) + 1)
    return 440 * 2 ** ((k - 69) / 12)

rng = np.random.default_rng(7)
def piano(f, d, v):
    """cuerdas algo desafinadas entre si, armonicos que se apagan antes cuanto mas agudos, y el martillo"""
    n = int(SR * min(d + 1.6, 7)); t = np.arange(n) / SR; o = np.zeros(n)
    b = 0.00035 * (f / 261) ** 1.1; dur = 3.4 * (261 / f) ** 0.55
    for k in range(1, 15):
        fk = f * k * np.sqrt(1 + b * k * k)
        if fk > SR * .45: break
        a = np.exp(-k * (0.62 - 0.30 * v)) * (1 if k % 7 else .3)
        for c in (-.35, .3):
            o += a * np.sin(2 * np.pi * (fk + c * k * .35) * t + rng.uniform(0, 6)) * (.62 * np.exp(-t * (1 + .55 * k) / dur * 1.9) + .38 * np.exp(-t * (1 + .3 * k) / dur * .55))
    h = rng.normal(0, 1, n) * np.exp(-t * 140); o += sosfilt(butter(2, min(f * 5, 6000), fs=SR, output='sos'), h) * .10 * v
    s = np.minimum(t / .004, 1); r = np.where(t > d, np.exp(-(t - d) * 5), 1)
    return o * s * r * v * .30

def cuerda(f, d, v):
    n = int(SR * (d + 1.4)); t = np.arange(n) / SR; o = np.zeros(n)
    for c, p in ((-.0035, 0), (.0, 2), (.004, 4), (.0018, 1)):
        ph = 2 * np.pi * np.cumsum(f * (1 + c + .0028 * np.sin(2 * np.pi * 4.9 * t + p))) / SR
        for k in range(1, 11):
            if f * k < SR * .4: o += np.sin(k * ph + p * k) / k ** 1.45
    e = np.minimum(t / .9, 1) ** 1.5 * np.where(t > d, np.exp(-(t - d) * 2.6), 1)
    return sosfilt(butter(2, min(2600, f * 6), fs=SR, output='sos'), o) * e * v * .055

def caja(f, d, v):
    n = int(SR * 2.6); t = np.arange(n) / SR; f *= 2
    return sum(a * np.sin(2 * np.pi * f * m * t) * np.exp(-t * q) for m, a, q in ((1, 1, 2.2), (2.76, .35, 5), (5.4, .16, 11))) * v * .16

INS = {'p': piano, 's': cuerda, 'c': caja}
def sala(x, seg, mojado):
    n = int(SR * seg); t = np.arange(n) / SR; o = []
    for c in range(2):
        ir = rng.normal(0, 1, n) * np.exp(-t * 6.9 / seg); ir = sosfilt(butter(1, 3200, fs=SR, output='sos'), ir); ir /= np.sqrt((ir ** 2).sum())
        o.append(x[c] + fftconvolve(x[c], ir)[:len(x[c])] * mojado)
    return np.array(o)

def rinde(nombre, eventos, bpm, compases, mojado=.42, cola=0):
    """cada evento: instrumento, pulso, nota, pulsos, fuerza. Cierra en bucle: la cola vuelve al principio"""
    s = 60 / bpm; L = int(compases * 4 * s * SR) if not cola else int((compases * 4 * s + cola) * SR); x = np.zeros((2, L + SR * 9))
    for ins, p, nota, d, v in eventos:
        y = INS[ins](hz(nota), d * s, v); i = int((p * s + rng.normal(0, .006)) * SR); i = max(i, 0)
        pan = np.clip((hz(nota) - 300) / 1400, -.35, .45) if ins != 's' else rng.uniform(-.3, .3)
        y = y[:x.shape[1] - i]; x[0, i:i + len(y)] += y * (1 - pan); x[1, i:i + len(y)] += y * (1 + pan)
    x = sala(x, 2.8, mojado)
    if not cola: x[:, :SR * 9] += x[:, L:L + SR * 9]
    x = x[:, :L]; x = np.tanh(x / np.abs(x).max() * 1.15) * .74
    if cola: x[:, -SR * 3:] *= np.linspace(1, 0, SR * 3) ** 1.5
    w = f'/tmp/hist_{nombre}.wav'
    with wave.open(w, 'wb') as f: f.setnchannels(2); f.setsampwidth(2); f.setframerate(SR); f.writeframes((x.T * 32767).astype('<i2').tobytes())
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', w, '-c:a', 'libvorbis', '-q:a', '3', f'{RAIZ}/assets/audio/hist_{nombre}.ogg'], check=True); os.remove(w)
    print(nombre, round(L / SR, 1), 's')

# ---- el tema: dos frases que preguntan y dos que contestan. (nota, pulsos); '-' es silencio
TEMA = [[('E5', 1.5), ('D5', .5), ('C5', 1), ('G4', 1)], [('A4', 3), ('-', .5), ('G4', .5)], [('F5', 1.5), ('E5', .5), ('D5', 1), ('C5', 1)], [('D5', 3), ('-', 1)],
        [('E5', 1.5), ('D5', .5), ('C5', 1), ('G5', 1)], [('A5', 2), ('G5', 1), ('E5', 1)], [('F5', 1), ('E5', 1), ('D5', 1.5), ('C5', .5)], [('C5', 4)]]
OTRA = [[('A5', 2), ('G5', 1), ('E5', 1)], [('G5', 3), ('E5', 1)], [('F5', 1.5), ('E5', .5), ('D5', 1), ('A4', 1)], [('B4', 2), ('D5', 2)],
        [('C5', 1), ('D5', 1), ('E5', 1), ('G5', 1)], [('A5', 1.5), ('B5', .5), ('C6', 2)], [('B5', 1), ('G5', 1), ('D5', 1), ('E5', 1)], [('D5', 1), ('C5', 3)]]
MAYOR = [('C3', 'E4', 'G4', 'C4'), ('A2', 'C4', 'E4', 'A3'), ('F2', 'A3', 'C4', 'F3'), ('G2', 'B3', 'D4', 'G3'), ('C3', 'E4', 'G4', 'C4'), ('F2', 'A3', 'C4', 'F3'), ('G2', 'B3', 'F4', 'G3'), ('C3', 'E4', 'G4', 'C4')]
VUELTA = [('F2', 'A3', 'C4', 'F3'), ('E2', 'G3', 'B3', 'E3'), ('D3', 'F4', 'A4', 'D4'), ('G2', 'B3', 'D4', 'G3'), ('A2', 'C4', 'E4', 'A3'), ('F2', 'A3', 'C4', 'F3'), ('G2', 'B3', 'D4', 'G3'), ('C3', 'E4', 'G4', 'C4')]
GRIS = [('A2', 'C4', 'E4', 'A3'), ('F2', 'A3', 'C4', 'F3'), ('D3', 'F4', 'A4', 'D4'), ('E2', 'B3', 'D4', 'E3'), ('A2', 'C4', 'E4', 'A3'), ('F2', 'A3', 'C4', 'F3'), ('E2', 'G#3', 'D4', 'E3'), ('A2', 'C4', 'E4', 'A3')]

def melodia(ins, fr, c0, v, ev, oct=0):
    for i, c in enumerate(fr):
        p = (c0 + i) * 4
        for n, d in c:
            if n != '-': ev.append((ins, p, n[:-1] + str(int(n[-1]) + oct), d * 1.08, v * (1.0 if p % 4 == 0 else .88)))
            p += d
def arpegio(ac, c0, v, ev, dib=(0, 3, 1, 2, 1, 3, 1, 2)):
    for i, a in enumerate(ac):
        for k, q in enumerate(dib):
            if q >= 0: ev.append(('p', (c0 + i) * 4 + k * 4 / len(dib), a[q], 2.2 if k else 3.8, v * (1.15 if k == 0 else .8)))
def colchon(ac, c0, v, ev):
    for i, a in enumerate(ac):
        for n in (a[0], a[1], a[2]): ev.append(('s', (c0 + i) * 4, n, 4, v))
def menor(fr):
    m = {'E5': 'C5', 'D5': 'B4', 'C5': 'A4', 'G4': 'E4', 'A4': 'F4', 'F5': 'D5', 'G5': 'E5', 'A5': 'F5', 'B4': 'G#4'}
    return [[(m.get(n, n), d) for n, d in c] for c in fr]

def akari():
    e = []; arpegio(MAYOR, 0, .34, e); melodia('p', TEMA, 0, .62, e); arpegio(VUELTA, 8, .36, e); melodia('p', OTRA, 8, .64, e); colchon(VUELTA, 8, .5, e)
    arpegio(MAYOR, 16, .32, e); melodia('c', TEMA, 16, .6, e); colchon(MAYOR, 16, .4, e); rinde('akari', e, 72, 24)
def misterio():
    e = []; colchon(GRIS, 0, .75, e); arpegio(GRIS, 0, .22, e, (0, -1, -1, 1, -1, -1, 2, -1)); m = menor(TEMA)
    melodia('c', [m[0], [('-', 4)], m[2], [('-', 4)], m[4], [('-', 4)], m[6], [('-', 4)]], 0, .42, e); rinde('misterio', e, 60, 8, .6)
def triste():
    e = []; arpegio(GRIS, 0, .26, e, (0, 3, 1, 2)); melodia('p', menor(TEMA), 0, .52, e); colchon(GRIS, 8, .7, e); arpegio(GRIS, 8, .26, e, (0, 3, 1, 2)); melodia('p', menor(OTRA), 8, .56, e)
    melodia('s', menor(OTRA), 8, 1.1, e); rinde('triste', e, 58, 16, .55)
def alegre():
    e = []
    for v, f, c in ((MAYOR, TEMA, 0), (VUELTA, OTRA, 8)):
        for i, a in enumerate(v):
            for k in range(4):
                e.append(('p', (c + i) * 4 + k, a[0] if k % 2 == 0 else a[3], .5, .34))
                for n in a[1:3]: e.append(('p', (c + i) * 4 + k + .5, n, .35, .26))
        melodia('p', f, c, .66, e); melodia('c', f, c, .3, e)
    rinde('alegre', e, 112, 16, .28)
def peligro():
    e = []
    for i, a in enumerate(GRIS):
        for k in range(8): e.append(('p', i * 4 + k * .5, a[0] if k % 2 == 0 else a[3], .45, .55 if k in (0, 3, 6) else .36))
        for n in a: e.append(('s', i * 4, n, 3.6, .9))
        e.append(('s', i * 4 + 2, a[2][:-1] + '5', 1.8, 1.0))
    melodia('p', menor(TEMA), 0, .7, e); rinde('peligro', e, 128, 8, .3)
def final():
    """de una sola nota a todas las cuerdas, y vuelve a quedar sola la caja de musica"""
    e = []; melodia('p', TEMA, 0, .42, e); arpegio(MAYOR, 8, .30, e); melodia('p', TEMA, 8, .55, e); colchon(MAYOR, 8, .45, e)
    arpegio(VUELTA, 16, .42, e); melodia('p', OTRA, 16, .74, e); melodia('s', OTRA, 16, 1.7, e); colchon(VUELTA, 16, .95, e)
    arpegio(MAYOR, 24, .44, e); melodia('p', TEMA, 24, .78, e); melodia('p', TEMA, 24, .4, e, 1); melodia('s', TEMA, 24, 1.8, e); colchon(MAYOR, 24, 1.0, e)
    melodia('c', TEMA, 32, .55, e); arpegio(MAYOR, 32, .16, e, (0, 3, 1, 2)); rinde('final', e, 66, 40, .5)

for q in sys.argv[1:] or ['akari', 'misterio', 'triste', 'alegre', 'peligro', 'final']: globals()[q]()
