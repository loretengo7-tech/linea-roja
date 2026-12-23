#!/usr/bin/env python3
"""Animé de licencia libre para el canal "Animé libre": recorta, adapta a 768x432 y saca la luz que tira la tele. A los dos cortos mudos les
compone musica propia (koto, shamisen, flauta y taiko sintetizados). Las fuentes, autores y licencias estan en FICHAS y en LICENCIAS.md.
Uso: python3 tools/anime/libre.py <carpeta con los .webm> [ids...]   (necesita numpy y ffmpeg con zscale)"""
import json, math, os, subprocess, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import musica as M
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))) + '/assets/tele/libre/'
HDR = 'scale=768:432:flags=lanczos,setparams=color_primaries=bt2020:color_trc=smpte2084:colorspace=bt2020nc,zscale=t=linear:npl=203,format=gbrpf32le,zscale=p=bt709,tonemap=mobius:param=0.4:desat=0,zscale=t=bt709:m=bt709:r=tv,format=yuv420p,'
# id: nombre, credito que se ve en el juego, desde, hasta (s), filtro previo, calidad, cuadros por segundo, musica propia (semilla, pulso)
FICHAS = {
    'sol': ('Sol Levante', 'Akira Saitoh, Production I.G y Netflix. CC BY 4.0', 0, 188, HDR + 'hqdn3d=2:1.5:4:4,', 3, '24', None),
    'heroina': ('Heroine Tarumono! (avance)', 'HoneyWorks OFFICIAL. CC BY 3.0', 0, 119, '', 4, '24000/1001', None),
    'iris': ('i☆Ris the Movie: Full Energy!! (avance)', 'i☆Ris, canal oficial. CC BY 3.0', 0, 64, '', 4, '24000/1001', None),
    'namakura': ('La espada sin filo (1917)', 'Jun\'ichi Kōuchi. Dominio público. Música de este juego', 0, 258.5, 'hqdn3d=4:3:9:9,', 2, '12', (3, 92)),
    'mono': ('La historia del Rey Mono (1926)', 'Noburō Ōfuji. Dominio público. Música de este juego', 0, 323.5, 'crop=640:480:106:0,hqdn3d=5:4:10:10,', 2, '12', (8, 76)),
}
ESC = (0, 1, 5, 7, 8, 12, 13, 17, 19, 20, 24)      # escala miyako-bushi


def cuerda(f, n, brillo, seed):      # cuerda pulsada: ruido que gira en un retardo con filtro
    r = np.random.default_rng(seed); p = max(2, int(round(M.SR / f))); b = r.uniform(-1, 1, p); b = brillo * b + (1 - brillo) * .5 * (b + np.roll(b, 1)); o = np.empty(n); k = 0
    while k < n: m = min(p, n - k); o[k:k + m] = b[:m]; k += m; b = .996 * (.5 * b + .5 * np.roll(b, 1))
    return o * np.minimum(1, np.arange(n) / 40)


def mudo(seg, seed, bpm):
    r = np.random.default_rng(seed); P = M.Pista(seg); b = 60 / bpm; k0 = 50 if seed == 3 else 55; pos = 5; t = 0; bar = 0
    while t < seg - 4:
        fr = bar % 16; dens = (.35, .55, .8, .65)[fr // 4]; quiet = fr in (7, 15)
        if fr % 2 == 0: P.put(t, cuerda(M.hz(k0 - 12 + ESC[(0, 3, 2, 3, 0, 4, 1, 0)[fr // 2]]), int(2.2 * M.SR), .3, bar), .55, -.15)
        for e in range(8):
            if e % 2 and r.random() > dens * .8 or e % 2 == 0 and r.random() > dens + .25 or quiet and e > 2: continue
            pos = int(np.clip(pos + r.choice((-2, -1, -1, 1, 1, 2)), 2, 10)); h = r.normal(0, .008)
            P.put(max(0, t + e * b / 2 + h), cuerda(M.hz(k0 + ESC[pos]), int(1.3 * M.SR), .75 if seed == 3 else .45, bar * 9 + e), .42 if e % 4 == 0 else .3, .25)
        if fr >= 4 and fr % 4 == 0:      # frase larga de flauta
            for j, d in enumerate((0, 2, 3)): f = M.hz(k0 + 12 + ESC[(pos + j * 2) % 6]); P.put(t + d * b * 2, M.lead(f, int((3.2 if j == 2 else 2.4) * b * M.SR), 1.7 * b, 'flauta'), .16, -.3)
        if fr >= 8 and not quiet: [P.put(t + q * b, M.kit('taiko'), g, 0) for q, g in ((0, .42), (2.5, .24), (3, .30))]
        elif fr % 4 == 3: P.put(t + 3 * b, M.kit('taiko'), .3, 0)
        t += 4 * b; bar += 1
    x = P.b[:P.n]; q = int(.23 * M.SR); y = x.copy(); y[q:] += .28 * x[:-q, ::-1]; y[2 * q:] += .12 * x[:-2 * q]
    e = np.minimum(1, np.arange(P.n)[::-1] / (3 * M.SR))[:, None]; y = np.tanh(y * e * 1.3); return y / np.abs(y).max() * .8


def main():
    src = sys.argv[1]; ids = sys.argv[2:] or list(FICHAS); os.makedirs(R, exist_ok=True); import wave
    for i in ids:
        nom, cred, a, z, pre, q, fps, mus = FICHAS[i]; o = R + i + '.ogv'; w = o + '.wav'; vf = pre + 'scale=768:432:force_original_aspect_ratio=decrease:flags=lanczos,pad=768:432:(ow-iw)/2:(oh-ih)/2,setsar=1,fps=' + fps + ',format=yuv420p'
        if mus:
            y = (mudo(z - a, *mus) * 32767).astype('<i2'); f = wave.open(w, 'wb'); f.setnchannels(2); f.setsampwidth(2); f.setframerate(M.SR); f.writeframes(y.tobytes()); f.close(); au = ['-i', w, '-map', '0:v', '-map', '1:a']; af = []
        else: au = []; af = ['-af', 'loudnorm=I=-15:TP=-1.5:LRA=11,afade=t=out:st=%g:d=1.2' % (z - a - 1.2)]
        subprocess.run(['ffmpeg', '-v', 'error', '-y', '-ss', str(a), '-t', str(z - a), '-i', '%s/%s.webm' % (src, i), *au, '-vf', vf, *af, '-c:v', 'libtheora', '-q:v', str(q), '-g', '48', '-c:a', 'libvorbis', '-q:a', '4', '-ar', '44100', '-ac', '2', '-shortest', o], check=True)
        if mus: os.remove(w)
        b = subprocess.run(['ffmpeg', '-v', 'error', '-i', o, '-vf', 'fps=4,scale=48:27', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-'], capture_output=True, check=True).stdout; v = np.frombuffer(b, np.uint8).reshape(-1, 27 * 48, 3).mean(1)
        json.dump({'s': round(z - a, 3), 'luz': ''.join('%02x%02x%02x' % tuple(int(c) for c in p) for p in v)}, open(R + i + '.json', 'w')); print(i, '%.0f s' % (z - a), '%.1f MB' % (os.path.getsize(o) / 1e6), flush=True)
    json.dump([{'id': i, 'nombre': f[0], 'credito': f[1]} for i, f in FICHAS.items()], open(R + 'indice.json', 'w'), ensure_ascii=False, indent=1)


if __name__ == '__main__': main()
