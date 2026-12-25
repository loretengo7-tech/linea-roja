#!/usr/bin/env python3
"""Musica original de «Las luces de Akari»: piano grabado (Salamander Grand Piano, Alexander Holm, CC BY 3.0), orquesta de cuerdas grabada
(VSCO 2 Community Edition, Versilian Studios, CC0) y caja de musica sintetizada; todas las piezas usan el mismo tema.
uso: PIANO=carpeta CUERDAS=carpeta python3 tools/musica_historia.py [pieza ...]   -> assets/audio/hist_<pieza>.ogg
PIANO: los mp3 de https://github.com/Tonejs/audio/tree/master/salamander
CUERDAS: los wav susvib v1 de https://github.com/sgossner/VSCO-2-CE, con nombre Seccion__archivo.wav (Violin, Viola, Cello, Bajo; # -> s)"""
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
def caja(f, d, v):
    n = int(SR * 2.6); t = np.arange(n) / SR; f *= 2
    return sum(a * np.sin(2 * np.pi * f * m * t) * np.exp(-t * q) for m, a, q in ((1, 1, 2.2), (2.76, .35, 5), (5.4, .16, 11))) * v * .16

def grabado(ruta):
    r = subprocess.run(['ffmpeg', '-v', 'error', '-i', ruta, '-ac', '2', '-ar', str(SR), '-f', 'f32le', '-'], capture_output=True, check=True).stdout
    x = np.frombuffer(r, '<f4').astype(float).reshape(-1, 2).T; m = np.abs(x).max(0); return x[:, max(int(np.argmax(m > .02 * m.max())) - 60, 0):] / m.max()

def tecla_de(x, clase):
    """tecla real (con decimales) de una nota grabada: el nombre da la nota y el sonido la octava y la afinacion"""
    y = x.mean(0)[SR:SR + 32768] if x.shape[1] > SR + 32768 else x.mean(0)[-32768:]
    e = np.abs(np.fft.rfft(y * np.hanning(len(y)), 1 << 18)); pr = e.copy()
    for h in (2, 3, 4): q = e[::h]; pr[:len(q)] *= q ** .7
    def pt(k): f = 440 * 2 ** ((k - 69) / 12); i = int(f * (1 << 18) / SR); w = max(int(i * .025), 2); j = i - w + int(np.argmax(pr[i - w:i + w])); return pr[j], j
    k = max(range(clase + 24, 108, 12), key=lambda k: pt(k)[0]); return 69 + 12 * np.log2(pt(k)[1] * SR / (1 << 18) / 440)

_gran, _arco = {}, {}
def gran(k):
    if not _gran:
        for f in os.listdir(os.environ['PIANO']):
            if f.endswith('.mp3'): _gran[12 * (int(f[-5]) + 1) + {'A': 9, 'C': 0, 'Ds': 3, 'Fs': 6}[f[:-5]]] = grabado(os.path.join(os.environ['PIANO'], f))
    m = min(_gran, key=lambda q: abs(q - k)); return _gran[m], m

def cola_piano(f, d, v):
    """el mismo piano en estereo, con el pedal puesto y el brillo segun la fuerza"""
    k = 69 + 12 * np.log2(f / 440); x, m = gran(k); r = 2 ** ((k - m) / 12); n = min(int(x.shape[1] / r) - 1, int(SR * (d + 2.2))); q = np.arange(n) * r; t = np.arange(n) / SR
    y = np.array([np.interp(q, np.arange(x.shape[1]), c) for c in x]); y = sosfilt(butter(1, 700 + 6500 * v ** 1.6, fs=SR, output='sos'), y)
    return y * np.where(t > d, np.exp(-(t - d) * 3), 1) * np.minimum(t / .004, 1) * v * .8

def arco(sec):
    def toca(f, d, v):
        if sec not in _arco:
            _arco[sec] = {}
            for a in os.listdir(os.environ['CUERDAS']):
                if a.startswith(sec + '__'):
                    n = [q for q in a[:-4].split('__')[1].split('_') if len(q) in (2, 3) and q[0] in N and q[-1].isdigit()][0]; x = grabado(os.path.join(os.environ['CUERDAS'], a)); _arco[sec][float(tecla_de(x, N[n[0]] + ('s' in n)))] = x / np.sqrt((x ** 2).mean()) * .12
        k = 69 + 12 * np.log2(f / 440); m = min(_arco[sec], key=lambda q: abs(q - k)); x = _arco[sec][m]; r = 2 ** ((k - m) / 12); n = int(SR * (d + 1.6)); t = np.arange(n) / SR
        a0, b0 = int(SR * .5), x.shape[1] - int(SR * .7); q = np.arange(n) * r + SR * .12; c = int(SR * .5)      # si la nota es mas larga que la grabacion, vuelve al medio con un fundido
        o = np.zeros((2, n)); L = b0 - a0 - c; v0 = np.where(q < b0, 0, 1 + (q - b0) // max(L, 1)); p = q - v0 * L; idx = np.arange(x.shape[1])
        g = np.clip((b0 - p) / c, 0, 1); g = np.where(p > b0 - c, g, 1)
        for h in range(2): o[h] = np.interp(p, idx, x[h]) * np.sin(g * np.pi / 2) + np.interp(p - L, idx, x[h]) * np.cos(g * np.pi / 2) * (g < 1)
        e = np.minimum(t / min(1.1, d * .45), 1) ** 1.3 * np.where(t > d, np.exp(-(t - d) * 2.8), 1); return sosfilt(butter(1, 1200 + 5000 * v, fs=SR, output='sos'), o) * e * v
    return toca

INS = {'p': cola_piano, 'c': caja, 'g': cola_piano, 'vn': arco('Violin'), 'va': arco('Viola'), 'vc': arco('Cello'), 'cb': arco('Bajo')}
INS['s'] = lambda f, d, v: INS['cb' if f < 80 else 'vc' if f < 200 else 'va' if f < 420 else 'vn'](f, d, v * .8)      # la seccion que toca esa altura
def sala(x, seg, mojado):
    n = int(SR * seg); t = np.arange(n) / SR; o = []
    for c in range(2):
        ir = rng.normal(0, 1, n) * np.exp(-t * 6.9 / seg); ir = sosfilt(butter(1, 3200, fs=SR, output='sos'), ir); ir /= np.sqrt((ir ** 2).sum())
        o.append(x[c] + fftconvolve(x[c], ir)[:len(x[c])] * mojado)
    return np.array(o)

def rinde(nombre, eventos, bpm, compases, mojado=.42, cola=0, seg=2.8, tono=0, respira=0):
    """cada evento: instrumento, pulso, nota, pulsos, fuerza. Cierra en bucle: la cola vuelve al principio"""
    s = 60 / bpm; L = int(compases * 4 * s * SR) if not cola else int((compases * 4 * s + cola) * SR); x = np.zeros((2, L + SR * 9))
    q = np.arange(0, compases * 4 + 8, .25); f = 1 + respira * (.35 * np.sin(2 * np.pi * (q % 16) / 16 - np.pi / 2) + 1.3 * np.clip((q % 32 - 28) / 4, 0, 1) ** 2); f /= f[q < compases * 4].mean()
    pulso = lambda p: float(np.interp(p, q + .25, np.cumsum(f) * .25)) if p > 0 else 0.0      # el tiempo se estira al final de cada frase
    for ins, p, nota, d, v in eventos:
        y = INS[ins](hz(nota) * 2 ** (tono / 12), (pulso(p + d) - pulso(p)) * s, v); i = int((pulso(p) * s + rng.normal(0, .006 + .006 * (respira > 0))) * SR); i = max(i, 0)
        if y.ndim == 2: y = y[:, :x.shape[1] - i]; x[:, i:i + y.shape[1]] += y; continue
        pan = np.clip((hz(nota) - 300) / 1400, -.35, .45)
        y = y[:x.shape[1] - i]; x[0, i:i + len(y)] += y * (1 - pan); x[1, i:i + len(y)] += y * (1 + pan)
    x = sala(x, seg, mojado)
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
    """piano que no para de moverse, calido y agridulce; crece despacio, entran las cuerdas, y al final queda solo otra vez"""
    e = []; C = {'C': 'C2 G2 E3 G3 D4', 'GB': 'B1 G2 D3 G3 B3', 'Am': 'A1 E2 C3 G3 B3', 'EmG': 'G1 E2 B2 G3 B3', 'F': 'F1 C2 A2 E3 G3', 'CE': 'E2 C3 G3 C4 E4', 'Dm': 'D2 A2 F3 C4 E4',
        'Gs': 'G1 D2 C3 F3 A3', 'G': 'G1 D2 B2 F3 G3', 'Fm': 'F1 C2 Ab2 D3 F3', 'CG': 'G1 G2 E3 G3 C4', 'Em': 'E2 B2 G3 B3 D4', 'Fa': 'F2 C3 A3 C4 G4', 'Fma': 'F2 C3 Ab3 C4 D4'}
    def izq(c, ac, v, dib=(0, 1, 2, 3, 4, 3, 2, 3)):
        a = C[ac].split()
        for k, q in enumerate(dib):
            if q >= 0: p = k * 4 / len(dib); e.append(('g', c * 4 + p, a[q], 4 - p + .15, v * (1.12 if k == 0 else .72 + .16 * (q == 4)) * rng.uniform(.92, 1.08)))
    def der(c, fr, v, octava=0):
        for i, f in enumerate(fr.split('|')):
            p = 0
            for x in f.split():
                n, d = x.split(':'); d = float(d)
                if n != '-':
                    u = v * (1.06 if p == 0 else .94 if d >= 1 else .82) * rng.uniform(.96, 1.04); e.append(('g', (c + i) * 4 + p + .012, n, d + .5, u))
                    if octava: e.append(('g', (c + i) * 4 + p, n[:-1] + str(int(n[-1]) - 1), d + .3, u * octava))
                p += d
    def cuerdas(c, voces, v):
        for ins, f, k in voces:
            for i, x in enumerate(f.split()):
                if x != '-': e.append((ins, (c + i) * 4, x, 4.1, v[i] * k))
    def canta(c, ins, fr, v, oct=0):
        for i, f in enumerate(fr.split('|')):
            p = 0
            for x in f.split():
                n, d = x.split(':'); d = float(d); e.append((ins, (c + i) * 4 + p, n[:-1] + str(int(n[-1]) + oct), d + .12, v)); p += d
    for i, a in enumerate('Fa CE Fma C'.split()): izq(i, a, .30 + .02 * i, (0, 1, 2, 3, 4, 3, 2, -1))
    der(0, '-:2 G5:2|-:2.5 E5:1.5|-:2 D5:2|C5:3 -:1', .36)
    A = 'C GB Am EmG F CE Dm Gs'.split(); A2 = 'C GB Am EmG F Fm CG G'.split(); B = 'F Em Dm G Am F G Gs'.split(); D = 'F G Em Am F Fm CG G'.split()
    for i, a in enumerate(A): izq(4 + i, a, .33)
    der(4, 'E5:1.5 D5:.5 C5:1 G4:1|A4:1 B4:.5 G4:2.5|C5:1.5 B4:.5 A4:1 E5:1|D5:3 B4:1|C5:1.5 D5:.5 E5:1 G5:1|G5:1 E5:3|F5:1.5 E5:.5 D5:1 C5:1|D5:2.5 G4:.5 C5:.5 D5:.5', .50)
    for i, a in enumerate(A2): izq(12 + i, a, .36)
    t2 = 'E5:1.5 D5:.5 C5:1 G5:1|D5:3 E5:.5 F5:.5|G5:1.5 E5:.5 C5:1 B4:1|B4:1 D5:3|A5:1.5 G5:.5 E5:1 C5:1|D5:1 C5:1 Ab4:2|G4:1 C5:1 E5:1 D5:1|D5:1 B4:3'
    der(12, t2, .54, .35); cuerdas(16, [('vc', 'F2 F2 G2 G2', 1), ('va', 'C4 C4 C4 B3', .8)], [.16, .2, .24, .26])
    for i, a in enumerate(B): izq(20 + i, a, .39 + .008 * i)
    der(20, 'A5:2 G5:1 E5:1|G5:3 E5:1|F5:1.5 E5:.5 D5:1 A4:1|B4:2 D5:2|C5:1 D5:1 E5:1 G5:1|A5:1.5 B5:.5 C6:2|B5:1 G5:1 D5:1 E5:1|D5:3 G5:1', .57, .5)
    cuerdas(20, [('cb', 'F2 E2 D2 G2 A2 F2 G2 G2', .8), ('vc', 'C3 B2 A2 D3 E3 C3 D3 D3', 1), ('va', 'A3 G3 F3 B3 C4 A3 B3 C4', .9), ('vn', 'E4 D4 C4 F4 G4 E4 G4 A4', .7)], [.26, .28, .30, .32, .34, .38, .42, .46])
    for i, a in enumerate(D): izq(28 + i, a, .44 if i < 5 else .38, (0, 1, 2, 3, 4, 3, 2, 3, 1, 2, 3, 4, 3, 4, 3, 2) if i < 5 else (0, 1, 2, 3, 4, 3, 2, 3))
    cl = 'C6:2 B5:1 A5:1|B5:1.5 A5:.5 G5:2|G5:1 A5:1 B5:1 D6:1|C6:3 E5:1|A5:1.5 G5:.5 E5:1 C5:1|Ab5:2 G5:1 F5:1|E5:3 D5:1|D5:4'
    der(28, cl, .66, .6); canta(28, 'vn', cl, .50); canta(28, 'va', cl, .30, -1)
    cuerdas(28, [('cb', 'F2 G2 E2 A2 F2 F2 G2 G2', .9), ('vc', 'C3 D3 B2 E3 C3 C3 C3 D3', 1), ('vc', 'A3 B3 G3 C4 A3 Ab3 G3 F3', .8), ('va', 'E4 D4 D4 G4 E4 D4 E4 B3', .6)], [.5, .52, .54, .56, .5, .42, .34, .24])
    for i, a in enumerate('C GB Am EmG Fa Fma C C'.split()): izq(36 + i, a, .30 - .012 * i, (0, 1, 2, 3, 4, 3, 2, -1) if i < 6 else (0, 1, 2, 3, 4, -1, -1, -1))
    der(36, 'E5:1.5 D5:.5 C5:1 G4:1|A4:1 B4:.5 G4:2.5|C5:1.5 B4:.5 A4:1 E5:1|D5:4|C5:1.5 D5:.5 E5:2|D5:2 C5:2|-:1 G5:3|-:1 C6:3', .42)
    cuerdas(40, [('va', 'C4 C4 C4 C4', .7), ('vn', 'E4 D4 E4 E4', .5)], [.16, .16, .14, .10])
    rinde('triste', e, 70, 44, .34, seg=3.6, tono=2, respira=.09)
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

if __name__ == '__main__':
    for q in sys.argv[1:] or ['akari', 'misterio', 'triste', 'alegre', 'peligro', 'final']: globals()[q]()
