#!/usr/bin/env python3
"""Pasos por superficie a partir de grabaciones libres (autores en LICENCIAS.md) -> assets/audio/paso_<superficie>_<n>.wav
Uso: python3 tools/pasos.py CARPETA   (CARPETA/f1 Fantozzi, f2 congusbongus, f3 HaelDB; necesita ffmpeg y numpy)"""
import sys, os, subprocess, wave, glob
import numpy as np
C = sys.argv[1]; R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + '/assets/audio/'; HZ = 32000
def leer(p): return np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', p, '-ac', '1', '-ar', str(HZ), '-f', 'f32le', '-'], capture_output=True, check=True).stdout, 'f4').astype(float)
def g(p): return sorted(glob.glob(f'{C}/{p}'))
def recorte(a, largo):
    e = np.convolve(np.abs(a), np.ones(160) / 160, 'same'); i = max(int(np.argmax(e > e.max() * .12)) - 160, 0); a = a[i:i + int(largo * HZ)].copy(); n = min(len(a), int(.09 * HZ)); a[-n:] *= np.linspace(1, 0, n) ** 2; m = min(48, len(a)); a[:m] *= np.linspace(0, 1, m); return a
def filtro(a, lo, hi, grave=0.):
    F = np.fft.rfft(a, len(a) + 2048); f = np.fft.rfftfreq(len(a) + 2048, 1 / HZ); k = 1 / (1 + (lo / np.maximum(f, 1)) ** 4) / (1 + (f / hi) ** 4) * (1 + grave / (1 + ((f - 130) / 70) ** 2)); return np.fft.irfft(F * k)[:len(a)]
tela = [recorte(leer(p), .26) for p in g('f3/footsteps/step_cloth*.ogg')]
#          fuente, largo, corte bajo, corte alto, cuerpo grave, nivel, tela
S = {'asfalto': (g('f1/*/flac/*Stone*.flac'), .30, 70, 6500, 1.2, .55, .10), 'piso': (g('f2/footsteps/tile/[0-5].ogg'), .28, 80, 7500, .8, .50, .08), 'madera': (g('f3/footsteps/step_lth*.ogg'), .30, 60, 5200, 1.8, .55, .10),
     'pasto': (g('f2/footsteps/grass/[0-5].ogg'), .34, 90, 8000, .4, .48, .06), 'arena': (g('f1/*/flac/*Sand*.flac'), .36, 80, 6500, .5, .50, .05), 'tierra': (g('f2/footsteps/gravel/[0-5].ogg'), .34, 80, 6500, .7, .50, .05),
     'metal': (g('f2/footsteps/metal/[0-5].ogg'), .34, 90, 7500, .6, .45, .06), 'agua': (g('f2/footsteps/water/*.ogg'), .45, 70, 8500, .6, .50, 0)}
for n, (fs, largo, lo, hi, gr, lv, tl) in S.items():
    for i, p in enumerate(fs[:6]):
        a = filtro(recorte(leer(p), largo), lo, hi, gr); a *= lv / max(np.sqrt((a ** 2).mean()) * 7, np.abs(a).max())
        if tl: t = tela[i % len(tela)]; m = min(len(a), len(t)); a[:m] += t[:m] / np.abs(t).max() * tl
        a = np.clip(a, -.98, .98); w = wave.open(f'{R}paso_{n}_{i}.wav', 'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(HZ); w.writeframes((a * 32767).astype('<i2').tobytes()); w.close()
    print(n, len(fs[:6]))
