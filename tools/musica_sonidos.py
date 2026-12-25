#!/usr/bin/env python3
"""Musica del menu y de las carreras, y sonidos de la interfaz, desde opengameart.org (autores en LICENCIAS.md).
Uso: python3 tools/musica_sonidos.py CARPETA   (dl/ con las musicas y ui/ con los paquetes abiertos; necesita ffmpeg y numpy)"""
import os, subprocess, sys, wave
import numpy as np
C = sys.argv[1]; R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + '/assets/audio/'; HZ = 44100
for n, f, bucle in (('music_menu', 'oath.wav', 0), ('music_menu_2', 'arukas_bloom_0.mp3', 0), ('music_menu_3', 'hot_spring_town_1.ogg', 0), ('music_menu_4', 'Shinrin-Yoku_0.ogg', 0), ('music_race', 'determination.wav', 1)):
    # mismo volumen percibido para todas; las que se repiten no se tocan en los bordes
    m = subprocess.run(['ffmpeg', '-hide_banner', '-i', f'{C}/dl/{f}', '-af', 'ebur128', '-f', 'null', '-'], capture_output=True, text=True).stderr
    i = float(m[m.rindex('I:') + 2:].split()[0]); g = -17.0 - i
    subprocess.run(['ffmpeg', '-y', '-v', 'error', '-i', f'{C}/dl/{f}', '-map', '0:a', '-map_metadata', '-1', '-af', f'volume={g:.2f}dB,alimiter=limit=0.89:level=0', '-ar', '44100', '-ac', '2', '-c:a', 'libvorbis', '-q:a', '2.5', f'{R}{n}.ogg'], check=True)
    print(n, f'{g:+.1f} dB', os.path.getsize(f'{R}{n}.ogg') // 1024, 'KB')

def leer(p):
    a = np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', f'{C}/ui/{p}', '-ac', '1', '-ar', str(HZ), '-f', 'f32le', '-'], capture_output=True, check=True).stdout, 'f4').astype(float)
    a = a[max(int(np.argmax(np.abs(a) > np.abs(a).max() * .03)) - 40, 0):]; return a / np.abs(a).max()
def corta(a, s, cola=.1): a = a[:int(s * HZ)].copy(); n = min(len(a), int(cola * HZ)); a[-n:] *= np.linspace(1, 0, n) ** 2; return a
def tono(a, k): return np.interp(np.arange(0, len(a) - 1, k), np.arange(len(a)), a)
def pon(*l):
    """(segundo, sonido, fuerza)"""
    o = np.zeros(max(int(t * HZ) + len(a) for t, a, _ in l))
    for t, a, v in l: o[int(t * HZ):int(t * HZ) + len(a)] += a * v
    return o
def guarda(n, a, nivel):
    a = a / np.abs(a).max() * nivel
    with wave.open(f'{R}{n}.wav', 'wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(HZ); w.writeframes((a * 32767).astype('<i2').tobytes())
K, G, P = 'z_kenney_interfaceSounds/', 'hjm-glass_bell_', 'z_RPGsounds_Kenney/'
gota, vidrio, agudo = leer(K + 'drop_002.ogg'), leer(K + 'glass_001.ogg'), leer(G + '6.wav')
guarda('ui_tap', pon((0, corta(gota, .06, .03), .55), (.004, corta(agudo, .26, .2), .5)), .5)
guarda('ui_back', pon((0, corta(tono(gota, .8), .07, .03), .6), (.004, corta(tono(agudo, .667), .26, .2), .45)), .5)
guarda('checkpoint', pon((0, corta(leer('Accept.mp3'), 1.5, .6), 1), (.10, corta(leer('shimmer_1.flac'), .66, .3), .16)), .7)
c = leer(G + '1.wav'); guarda('phone', pon((0, corta(c, .5, .3), .8), (.13, corta(tono(c, 1.335), .5, .3), .8), (.26, corta(tono(c, 1.498), 1.0, .6), 1)), .7)
guarda('bell', pon((0, corta(leer(G + '4.wav'), 1.3, .5), 1), (.16, corta(tono(leer(G + '4.wav'), .84), 1.3, .6), .8)), .7)
guarda('beep_low', corta(leer(K + 'question_004.ogg'), .3), .6); guarda('beep_high', corta(leer(K + 'confirmation_004.ogg'), .46), .7)
guarda('cash', pon((0, corta(leer(P + 'handleCoins.ogg'), .5, .2), .8), (.12, corta(tono(agudo, 1.25), .8, .5), .5)), .7)
guarda('lock', corta(leer(P + 'metalLatch.ogg'), .4), .6); guarda('door', corta(leer(P + 'doorOpen_1.ogg'), .7, .2), .7)
n = leer(G + '5.wav')
for i, q in enumerate((0, 2, 4, 7, 9, 12)): guarda(f'note_{i}', corta(tono(n, 2 ** (q / 12)), .9, .5), .65)
