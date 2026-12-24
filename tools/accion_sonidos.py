#!/usr/bin/env python3
"""Sonidos de accion (golpes, armas, poderes) desde grabaciones libres; la sirena se sintetiza. Autores en LICENCIAS.md.
Uso: python3 tools/accion_sonidos.py CARPETA   (carpeta con los paquetes de opengameart.org abiertos; necesita ffmpeg y numpy)"""
import sys, os, subprocess, wave, glob
import numpy as np
C = sys.argv[1]; R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + '/assets/audio/'; HZ = 32000
def leer(p):
    f = glob.glob(f'{C}/{p}', recursive=True); f = [x for x in f if 'MACOSX' not in x]
    return np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', f[0], '-ac', '1', '-ar', str(HZ), '-f', 'f32le', '-'], capture_output=True, check=True).stdout, 'f4').astype(float)
def recorte(a, largo, cola=.12):
    e = np.convolve(np.abs(a), np.ones(160) / 160, 'same'); i = max(int(np.argmax(e > e.max() * .10)) - 200, 0); a = a[i:i + int(largo * HZ)].copy(); n = min(len(a), int(cola * HZ)); a[-n:] *= np.linspace(1, 0, n) ** 2; a[:48] *= np.linspace(0, 1, 48); return a
def guardar(n, a, nivel=.8):
    a = a / np.abs(a).max() * nivel; w = wave.open(f'{R}{n}.wav', 'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(HZ); w.writeframes((np.clip(a, -.98, .98) * 32767).astype('<i2').tobytes()); w.close(); print(n, '%.2f s' % (len(a) / HZ))
def tono(a, k): return np.interp(np.arange(0, len(a) - 1, k), np.arange(len(a)), a)
def mezcla(*l):
    o = np.zeros(max(len(a) for a in l))
    for a in l: o[:len(a)] += a
    return o
for i, k in enumerate((4, 9, 14, 21, 28)): guardar(f'golpe_{i}', recorte(leer(f'independent*/**/hit{k:02d}.mp3.flac'), .45), .75)
for i, k in enumerate((1, 4, 8, 12)): guardar(f'silbido_{i}', recorte(leer(f'swishes/swishes/swish-{k}.wav'), .5), .6)
B = 'rpg_sound_pack/RPG Sound Pack/'
guardar('espada_saca', recorte(leer(B + 'battle/sword-unsheathe.wav'), .9)); guardar('golpe_metal', recorte(leer(B + 'inventory/metal-small1.wav'), .4)); guardar('recarga', mezcla(recorte(leer(B + 'inventory/metal-small2.wav'), .35), np.r_[np.zeros(int(.38 * HZ)), recorte(leer(B + 'inventory/metal-small3.wav'), .35)]), .7)
p = leer('shots/shots/pistol.wav'); guardar('tiro_pistola', recorte(p, .8), .92); guardar('tiro_rifle', recorte(leer('shots/shots/rifle.wav'), 1.0), .95); guardar('tiro_escopeta', recorte(leer('shots/shots/shotgun.wav'), 1.3), .95); guardar('tiro_sub', recorte(tono(p, 1.22), .38, .2), .85)
guardar('explosion', recorte(leer('explosions/explosions/explode.wav'), 2.0, .6), .95); guardar('explosion_chica', recorte(leer('explosions/explosions/explodemini.wav'), 1.0, .3), .9)
guardar('magia_luz', recorte(leer(B + 'battle/magic1.wav'), 1.2, .4), .8); guardar('magia_carga', recorte(leer(B + 'battle/spell.wav'), 1.4, .4), .7)
guardar('magia_rayo', recorte(leer('qubodup*/**/qubodupElectricityDamage01.flac'), 1.2, .4), .8); guardar('magia_hielo', recorte(leer('qubodup*/**/qubodupIceDamage02.flac'), 1.2, .4), .8)
# sirena: sube y baja despacio, con armonicos y sin salto en la vuelta
T = 4.0; t = np.arange(int(T * HZ)) / HZ; f = 640 + 210 * (.5 - .5 * np.cos(2 * np.pi * t / T)) ** .8; f *= round(f.sum() / HZ) / (f.sum() / HZ); ph = 2 * np.pi * np.cumsum(f) / HZ
a = np.sin(ph) + .42 * np.sin(2 * ph) + .28 * np.sin(3 * ph) + .10 * np.sin(5 * ph); guardar('sirena', np.tanh(a * 1.1), .6)
t = np.arange(int(.62 * HZ)) / HZ; f = 520 + 420 * np.minimum(t / .22, 1) - 330 * np.clip((t - .34) / .28, 0, 1); ph = 2 * np.pi * np.cumsum(f) / HZ; guardar('sirena_corta', np.tanh(np.sin(ph) + .4 * np.sin(2 * ph) + .2 * np.sin(3 * ph)) * np.minimum(1, (.62 - t) / .15) * np.minimum(1, t / .01), .55)
