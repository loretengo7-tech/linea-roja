"""Musica original de los cortos, sintetizada: progresiones propias, bateria, bajo, guitarras con saturacion, cuerdas y melodia."""
import wave, numpy as np
SR = 44100
N = lambda s: {'c': 0, 'd': 2, 'e': 4, 'f': 5, 'g': 7, 'a': 9, 'b': 11}[s[0]] + (1 if '#' in s else -1 if 'b' in s[1:] else 0)
hz = lambda m: 440.0 * 2 ** ((m - 69) / 12)


def env(n, a, d, s, r, g):
    t = np.arange(n) / SR; e = np.minimum(1, t / max(a, 1e-4)) * (s + (1 - s) * np.exp(-np.maximum(0, t - a) / max(d, 1e-4))); return e * np.where(t > g, np.exp(-(t - g) / max(r, 1e-4)), 1)
def saw(f, n, ph=0.0, vib=0.0):
    t = np.arange(n) / SR; p = f * t + ph + (vib * np.sin(2 * np.pi * 5.6 * t) * np.minimum(1, t * 4) if vib else 0); x = 2 * (p % 1) - 1; dt = f / SR; q = p % 1; b = np.where(q < dt, 2 * (q / dt) - (q / dt) ** 2 - 1, np.where(q > 1 - dt, ((q - 1) / dt) ** 2 + 2 * ((q - 1) / dt) + 1, 0)); return x - b
def sqr(f, n, w=.5, vib=0.0): return saw(f, n, 0, vib) - saw(f, n, w, vib)
def lp(x, fc, q=2):
    X = np.fft.rfft(x, len(x) + 2048); f = np.fft.rfftfreq(len(x) + 2048, 1 / SR); return np.fft.irfft(X / np.sqrt(1 + (f / fc) ** (2 * q)))[:len(x)]
def hp(x, fc, q=2): X = np.fft.rfft(x, len(x) + 2048); f = np.fft.rfftfreq(len(x) + 2048, 1 / SR); return np.fft.irfft(X * (f / fc) ** q / np.sqrt(1 + (f / fc) ** (2 * q)))[:len(x)]
def voice(f, n, v='a', vib=.10):
    """Voz sintetica: diente de sierra por formantes."""
    x = saw(f, n, 0, vib) + .05 * np.random.default_rng(1).standard_normal(n); X = np.fft.rfft(x); q = np.fft.rfftfreq(n, 1 / SR); F = {'a': ((850, 1), (1400, .6), (2900, .30)), 'i': ((320, 1), (2500, .5), (3300, .35)), 'u': ((380, 1), (1250, .35), (2600, .12)), 'e': ((560, 1), (2100, .55), (2900, .3)), 'o': ((500, 1), (950, .6), (2700, .15))}[v]
    return np.fft.irfft(X * sum(a / (1 + ((q - fo) / (90 + fo * .05)) ** 2) for fo, a in F), n) * 2.2


class Pista:
    def __init__(s, seg): s.n = int(seg * SR); s.b = np.zeros((s.n + SR * 3, 2))
    def put(s, t, x, g=1.0, pan=0.0):
        i = int(t * SR)
        if i >= s.n: return
        x = x[:len(s.b) - i]; s.b[i:i + len(x), 0] += x * g * np.sqrt(.5 - pan / 2) * 1.414; s.b[i:i + len(x), 1] += x * g * np.sqrt(.5 + pan / 2) * 1.414


_r = np.random.default_rng(7); K = {}
def kit(k):
    if k in K: return K[k]
    if k == 'bombo': n = int(.32 * SR); t = np.arange(n) / SR; x = np.sin(2 * np.pi * (52 * t + 26 * (1 - np.exp(-t * 34)) / 34 * 6)) * np.exp(-t * 11) + .4 * np.exp(-t * 300) * _r.standard_normal(n)
    elif k == 'caja': n = int(.26 * SR); t = np.arange(n) / SR; x = .7 * np.sin(2 * np.pi * 195 * t) * np.exp(-t * 26) + hp(_r.standard_normal(n), 1600) * np.exp(-t * 17) * .62
    elif k == 'palma': n = int(.22 * SR); t = np.arange(n) / SR; x = hp(lp(_r.standard_normal(n), 5000), 900) * (np.exp(-t * 26) + .7 * np.exp(-((t - .012) * 260) ** 2) + .7 * np.exp(-((t - .024) * 260) ** 2))
    elif k == 'hh': n = int(.07 * SR); t = np.arange(n) / SR; x = hp(_r.standard_normal(n), 7500) * np.exp(-t * 75)
    elif k == 'ho': n = int(.30 * SR); t = np.arange(n) / SR; x = hp(_r.standard_normal(n), 6500) * np.exp(-t * 12)
    elif k == 'plato': n = int(1.8 * SR); t = np.arange(n) / SR; x = hp(_r.standard_normal(n), 3800) * np.exp(-t * 2.6)
    elif k.startswith('tom'): n = int(.36 * SR); t = np.arange(n) / SR; f = {'1': 170, '2': 130, '3': 95}[k[3]]; x = np.sin(2 * np.pi * (f * t + f * .02 * (1 - np.exp(-t * 20)))) * np.exp(-t * 9)
    elif k == 'taiko': n = int(.8 * SR); t = np.arange(n) / SR; x = np.sin(2 * np.pi * (66 * t + 1.4 * (1 - np.exp(-t * 22)))) * np.exp(-t * 5.5) + lp(_r.standard_normal(n), 900) * np.exp(-t * 30)
    K[k] = x / np.abs(x).max(); return K[k]


def bend(x, g): return np.tanh(x * g)
def power(f, n, g, mute=False):      # guitarra electrica: quinta saturada con filtro de parlante
    k = env(n, .003, .10 if mute else 1.4, .12 if mute else .75, .05, g); x = sum(saw(f * r * d, n, p) for r, a in ((1, 1), (1.498, .9), (2, .7)) for d, p in ((1.0, 0), (1.004, .3))) * k; return hp(lp(bend(x * .8, 3.2), 3900, 3), 110) * (k ** .35)
def pluck(f, n, g, br=3500): k = env(n, .002, .22, .15, .10, g); return lp((sqr(f, n, .35) + .6 * saw(f * 1.003, n)) * .5, br) * k
def piano(f, n, g): t = np.arange(n) / SR; return sum(np.sin(2 * np.pi * f * h * (1 + .0004 * h * h) * t) * a * np.exp(-t * (1.2 + .9 * h)) for h, a in ((1, 1), (2, .55), (3, .32), (4, .18), (5, .10), (6, .06))) * env(n, .002, 9, 1, .12, g)
def epiano(f, n, g): t = np.arange(n) / SR; return np.sin(2 * np.pi * f * t + 1.3 * np.exp(-t * 3) * np.sin(2 * np.pi * f * t) + .25 * np.exp(-t * 14) * np.sin(2 * np.pi * f * 14 * t)) * env(n, .004, 1.3, .22, .18, g) * (1 + .12 * np.sin(2 * np.pi * 4.6 * t))
def strings(f, n, g): return lp(sum(saw(f * d, n, p, .02) for d, p in ((1, 0), (1.005, .4), (.995, .7), (2.003, .2))) * .3, 3200) * env(n, .10, 1, .9, .30, g)
def lead(f, n, g, kind='sinte'):
    if kind == 'voz': return (voice(f, n, 'aoiue'[int(f) % 5]) * .85 + .18 * lp(saw(f, n, 0, .06), 3000)) * env(n, .03, .3, .85, .10, g)
    if kind == 'flauta': t = np.arange(n) / SR; v = .006 * np.sin(2 * np.pi * 5.3 * t) * np.minimum(1, t * 3); p = 2 * np.pi * f * (t + np.cumsum(v) / SR); return (np.sin(p) + .32 * np.sin(2 * p) + .10 * np.sin(3 * p) + .04 * lp(_r.standard_normal(n), 4000)) * env(n, .05, .5, .85, .12, g) * .8
    if kind == 'bronce': return lp(sum(saw(f * d, n, p, .05) for d, p in ((1, 0), (1.004, .5), (.996, .2))) * .45, 2600) * env(n, .035, .2, .8, .08, g)
    return lp((sqr(f, n, .5, .07) * .5 + saw(f * 1.005, n, .2, .07) * .5 + saw(f * .995, n, .6, .07) * .5), 5200) * env(n, .008, .3, .75, .09, g)


# nombre: tono, acordes por compas (semitonos desde la tonica y tipo), melodia por compas (grado en escala mayor de la tonica en semitonos; '-' sigue, '.' silencio; 8 corcheas)
T = {
    'noche_roja': dict(k=57, st='rock', ld='sinte', ch='0m 0m 8M 10M 0m 8M 3M 10M 5m 8M 10M 0m 0m 8M 3M 10M 5m 7m 8M 10M 8M 10M 0m'.split(), mel=['. . . . . . . .', '. . 12 15 17 - 15 17', '19 - - 17 15 - 12 -', '14 - 15 - 17 - 14 -', '12 - - 15 - - 19 -', '20 - 19 - 17 - 15 -', '19 - - - 22 - 19 -', '17 - 15 - 14 - 10 -', '12 12 - 15 - 17 - 19', '20 - 20 19 - 17 - 15', '17 - 17 15 - 14 - 17', '19 - - - 24 - - -', '19 - 22 - 24 - 22 19', '20 - 19 20 - 24 - 20', '22 - - 19 - - 15 -', '17 - 19 - 22 - 17 -', '20 - - 17 - 20 - 24', '22 - - 19 - 22 - 26', '27 - 26 24 - 22 - 20', '22 - 24 - 26 - 22 -', '27 - - 24 - 20 24 27', '26 - 22 - 26 - 29 -', '31 - - - - - - -']),
    'hoshino': dict(k=60, st='idol', ld='voz', ch='5M 7M 4m 9m 5M 7M 0M 0M 5M 7M 4m 9m 2m 7M 5M 7M 0M 5M 0M'.split(), mel=['. . . . . . . .', '. . . . 7 9 11 12', '16 - 14 12 - 14 16 -', '12 - - 9 - - 7 9', '17 - 16 17 - 19 - 16', '14 - 14 16 - 14 - 11', '12 - - 16 19 - - -', '24 - 23 - 19 - 16 -', '21 21 - 19 - 17 - 19', '23 23 - 21 - 19 - 14', '19 - 16 - 12 - 16 19', '21 - - 19 - - 16 -', '17 - 17 19 - 21 - 17', '19 - 21 - 23 - - -', '24 - 21 - 24 - 26 24', '23 - 19 - 23 - 26 23', '28 - - 26 24 - - -', '29 - 28 - 26 - 24 -', '24 - - - - - - -']),
    'raiden': dict(k=52, st='epico', ld='bronce', ch='0m 0m 8M 10M 0m 5m 8M 10M 0m 8M 5m 7M 0m 3M 8M 10M 8M 10M 0M 0M 0M'.split(), mel=['. . . . . . . .', '12 - - 19 - - - -', '20 - - 19 - 15 - 12', '17 - - 14 - - 10 -', '12 - 12 12 19 - 19 -', '20 - 19 17 - - 15 17', '15 - - 12 - 15 - 20', '22 - - 17 - - 22 -', '24 - - 19 24 - 26 27', '27 - 26 24 - 20 - 24', '29 - - 27 - 24 - 20', '26 - - - 23 - - -', '19 - - - 24 - - -', '22 - - - 19 - - -', '20 - 24 - 27 - 24 -', '26 - 22 - 26 - 29 -', '32 - 31 - 27 - 24 -', '29 - 26 - 29 - 34 -', '36 - - 31 - - 28 -', '31 - - - 36 - - -', '36 - - - - - - -']),
    'cerezos': dict(k=62, st='balada', ld='flauta', ch='5M 7M 4m 9m 5M 7M 0M 0M 2m 7M 5m 0M'.split(), mel=['. . . . 12 - 14 16', '17 - - 16 14 - 12 14', '16 - - - 11 - 12 -', '14 - 12 - 9 - - -', '12 - 14 - 17 - 21 -', '19 - - 17 16 - 14 -', '16 - - - - - 7 9', '12 - 16 - 19 - 24 -', '21 - - 19 17 - 14 17', '19 - - - 23 - 21 19', '20 - - 17 - - 12 -', '12 - - - - - - -']),
    'isla': dict(k=55, st='aventura', ld='bronce', ch='0M 0M 5M 7M 0M 9m 5M 7M 0M 0M 5M 5M 2m 7M 0M 4m 5M 7M 9m 5M 7M 7M 0M'.split(), mel=['. . . . 7 - 7 -', '12 - - 7 12 - 16 -', '17 - 16 14 12 - 14 -', '14 - - 11 - - 7 -', '12 - 12 14 16 - 12 -', '21 - - 19 16 - 12 -', '17 - 17 19 21 - 17 -', '19 - - - 23 - - -', '24 - - 19 - - 16 -', '24 - 26 - 28 - 24 -', '29 - - 28 26 - 24 -', '21 - - - 17 - 21 -', '26 - - 24 21 - 17 -', '23 - - 21 19 - 14 -', '19 - 16 - 12 - 16 -', '19 - 23 - 28 - 23 -', '29 - 28 - 26 - 24 -', '26 - 23 - 19 - 23 -', '28 - - 24 - - 21 -', '29 - - 26 - - 21 -', '26 - - 23 26 - 29 -', '31 - - - - - - -', '36 - - - - - - -']),
    'ramen': dict(k=57, st='rock', ld='bronce', ch='0m 0m 0m 0m 8M 10M 0m 0m 5m 5m 3M 10M 8M 10M 0m 8M 10M 0m 8M 10M 0M'.split(), mel=['. . . . . . . .', '. . . . 7 10 12 -', '12 12 - 12 15 - 12 10', '12 - - - 7 10 12 -', '15 15 - 15 17 - 15 12', '14 - 14 - 17 - 14 -', '19 - 17 15 - 12 - 15', '12 - - - . . 12 15', '17 17 - 15 17 - 20 -', '17 - 15 12 - - - -', '19 19 - 17 19 - 22 -', '22 - 19 - 17 - 14 -', '20 - 20 19 - 15 - 20', '22 - 22 20 - 17 - 22', '24 - - 22 19 - 15 -', '20 - 24 - 27 - 24 -', '26 - 22 - 26 - 29 -', '24 - 27 - 31 - - -', '32 - 31 - 27 - 24 -', '29 - 26 - 22 - 26 -', '28 - - - - - - -']),
    'lofi': dict(k=60, st='lofi', ld='epiano', ch='5M7 4m7 2m7 0M7 5M7 4m7 9m7 7M'.split(), mel=['. . 16 - - 12 - .', '. 14 - 11 - . 7 -', '. . 12 - 9 - 5 -', '7 - - . . . . .', '. . 16 - 19 - 16 12', '14 - - 11 - - . .', '12 - 9 - 7 - 4 -', '2 - - - . . . .']),
    'noticias': dict(bpm=104, k=57, st='lofi', ld='epiano', ch='0m7 8M7 3M7 10M7 0m7 8M7 5m7 10M7'.split(), mel=['12 - - 12 15 - 12 -', '. . 8 - 12 - . .', '15 - - 15 19 - 15 -', '. . 14 - 10 - . .', '12 - 15 - 19 - 15 -', '20 - 19 - 15 - . .', '17 - 15 - 12 - 8 -', '10 - - - 14 - - -']),
    'avisos': dict(k=60, st='idol', ld='sinte', ch='0M 5M 5M 7M 0M 9m 5M'.split(), mel=['12 - 16 - 19 - 24 -', '21 - 19 - 24 - - -', '17 - 17 - 21 - 24 -', '23 - 21 - 19 - 23 -', '24 - - - 28 - - -', '. . 12 - 16 - 21 -', '24 - - - - - - -']),
}


def musica(n, seg):
    import cortos; q = T[n]; bpm = q.get('bpm') or cortos.CORTOS[n][0]; b = 60 / bpm; bar = 4 * b; P = Pista(seg); W = Pista(seg); nb = round(seg / bar); k = q['k']; st = q['st']; loop = st == 'lofi'
    for i in range(nb):
        t = i * bar; I = -1 if i == nb - 1 and st != 'lofi' else i % len(q['ch']); c = q['ch'][I]; root = int(''.join(x for x in c if x.isdigit() and not c.endswith('7') or x.isdigit())[:(-1 if c.endswith('7') else None)]); mn = 'm' in c; ch = [0, 3 if mn else 4, 7] + ([10 if mn else 11] if c.endswith('7') else []); last = i == nb - 1; intro = i < 2 and st in ('rock', 'epico'); r = k + root; r -= 12 if root > 6 else 0
        nl = lambda d: int((d + .5) * SR)
        if st in ('rock', 'aventura', 'epico'):
            for j in range(8):
                if last and j: break
                g = bar * .95 if last else b * .46; P.put(t + j * b / 2, lp(saw(hz(r - 24), nl(g)) + .5 * sqr(hz(r - 24), nl(g)), 900) * env(nl(g), .004, .3, .6, .05, g), .30)
                if st == 'rock' or st == 'epico' and i >= 4: G = bar * .9 if last else (b * 1.4 if j in (0, 3) else b * .42); (j in (0, 3, 6) or not intro) and [P.put(t + j * b / 2, power(hz(r - 12), nl(G), G, mute=j not in (0, 3, 6) and not last), .105, pn) for pn in (-.75, .75)]
            if st != 'rock': [W.put(t, strings(hz(r + d), nl(bar), bar * .96), .085, pn) for d, pn in zip(ch, (-.5, .0, .5))]
            if st == 'aventura': [W.put(t + j * b / 2, pluck(hz(r + 12 + ch[(0, 1, 2, 1)[j % 4]]), nl(.2), .16, 4200), .10, .4 * (-1) ** j) for j in range(8)]
        elif st == 'idol':
            for j in range(16):
                if last and j: break
                W.put(t + j * b / 4, pluck(hz(r + 12 + (ch + [12])[(0, 2, 1, 3)[j % 4]]), nl(.2), .10, 5000), .085, .6 * (-1) ** j)
            [P.put(t + j * b / 2, lp(saw(hz(r - 12 - (0 if j % 2 else 12)), nl(b * .4)), 1100) * env(nl(b * .4), .004, .2, .6, .04, b * .4), .30) for j in range(1 if last else 8)]
            [W.put(t + j * b, sum(lp(saw(hz(r + d) * u, nl(.4), v), 4200) for u, v in ((1, 0), (1.006, .3), (.994, .6))) * env(nl(.4), .004, .16, .4, .06, b * .5), .05, pn) for j in ((0,) if last else (0.5, 1.5, 2.5, 3.5)) for d, pn in zip(ch, (-.6, .0, .6))]
        elif st == 'balada':
            [W.put(t + j * b / 2, piano(hz(r + d), nl(b * 2), b * 1.8), .16, .3 * (-1) ** j) for j, d in enumerate([-12, ch[0], ch[2], 12, ch[1] + 12, 12, ch[2], ch[1]][:2 if last else 8])]; [W.put(t, strings(hz(r + d), nl(bar), bar * .98), .05 if i > 1 else .025, pn) for d, pn in zip(ch, (-.6, 0, .6))]; P.put(t, piano(hz(r - 24), nl(bar), bar), .16)
        elif st == 'lofi':
            [W.put(t + o * b + .012 * z, lp(epiano(hz(r + d), nl(b * 1.9), b * 1.7), 2600), .085, .4 * (z / 1.5 - 1)) for o in (0, 2.5) for z, d in enumerate(ch)]; [P.put(t + o * b, lp(np.sin(2 * np.pi * hz(r - 24) * np.arange(nl(b * 1.2)) / SR) * 1.2, 700) * env(nl(b * 1.2), .01, .5, .7, .08, b), .30) for o in (0, 1.5, 2.5)]
        # bateria
        if st == 'lofi': D = [('bombo', 0, .5), ('caja', 1, .22), ('bombo', 1.75, .3), ('bombo', 2.5, .42), ('caja', 3, .22)] + [('hh', j / 2 + (.09 if j % 2 else 0), .07) for j in range(8)]
        elif st == 'balada': D = [('bombo', 0, .32), ('caja', 2, .14), ('hh', 1, .05), ('hh', 3, .05), ('bombo', 2.5, .2)] if 3 < i < nb - 1 else ([('plato', 0, .12)] if i in (3, nb - 1) else [])
        elif last: D = [('bombo', 0, .7), ('plato', 0, .32), ('caja', 0, .3)]
        elif intro: D = [('plato', 0, .22)] * (i == 0) + ([('taiko', j, .5) for j in (0, 1.5, 3)] if st == 'epico' else [('hh', j, .12) for j in range(4)]) + ([('tom1', 3, .4), ('tom2', 3.25, .4), ('tom2', 3.5, .42), ('tom3', 3.75, .46)] if i == 1 else [])
        elif st == 'idol': D = [('bombo', j, .62) for j in range(4)] + [('palma', 1, .28), ('palma', 3, .28), ('caja', 1, .22), ('caja', 3, .22)] + [('ho', j + .5, .11) for j in range(4)] + [('hh', j / 4, .06) for j in range(16)]
        else: D = [('bombo', 0, .62), ('bombo', 1.5, .5), ('bombo', 2, .56), ('caja', 1, .46), ('caja', 3, .46)] + [('hh' if j % 2 == 0 else 'ho', j / 2, .10) for j in range(8)] + ([('taiko', 0, .4), ('taiko', 2.5, .35)] if st == 'epico' else [])
        if not last and not intro and st not in ('lofi', 'balada') and i % 4 == 0: D.append(('plato', 0, .22))
        if not last and not intro and st not in ('lofi', 'balada') and i % 4 == 3: D += [('caja', 3.25, .3), ('tom1', 3.5, .4), ('tom3', 3.75, .44)]
        [P.put(t + o * b, kit(d), g, {'hh': .3, 'ho': .3, 'tom1': -.3, 'tom3': .3}.get(d, 0)) for d, o, g in D]
        # melodia
        m = q['mel'][I].split(); j = 0
        while j < 8:
            if m[j] in '.-' and not m[j].isdigit(): j += 1; continue
            e = j + 1
            while e < 8 and m[e] == '-': e += 1
            d = (e - j) * b / 2 * (.96 if not last else 1.5); f = hz(k + int(m[j]) + (12 if q['ld'] in ('sinte', 'voz') and k < 60 else 0)); x = lp(epiano(f, nl(d), d), 3500) * .9 if q['ld'] == 'epiano' else lead(f, nl(d), d, q['ld']); W.put(t + j * b / 2, x, {'voz': .16, 'flauta': .17, 'epiano': .13, 'bronce': .17}.get(q['ld'], .12), .05)
            if q['ld'] in ('sinte', 'bronce') and i >= nb * .55: W.put(t + j * b / 2, lead(f / 2, nl(d), d, q['ld']), .06, -.3)
            j = e
    if loop:      # lluvia y crepitar de disco; la cola vuelve al principio para que no se note el corte
        r = np.random.default_rng(3); n_ = P.n; z = r.standard_normal((n_, 2)); X = np.fft.rfft(z, axis=0); f = np.fft.rfftfreq(n_, 1 / SR)[:, None]; W.b[:n_] += np.fft.irfft(X / (1 + (f / 1400) ** 1.4) * (f / (f + 200)), n_, axis=0) * .035; [W.b.__setitem__((slice(a, a + 40), slice(None)), W.b[a:a + 40] + r.uniform(-.05, .05) * np.exp(-np.arange(40) / 8)[:, None]) for a in r.integers(0, n_ - 50, 160)]
    # sala: ecos cortos y largos
    d = W.b; w = d.copy(); r = np.random.default_rng(5); ir = r.standard_normal((int(1.5 * SR), 2)) * np.exp(-np.arange(int(1.5 * SR)) / SR * 4.2)[:, None]; ir[:int(.012 * SR)] = 0; L_ = len(d) + len(ir); w += .032 * np.fft.irfft(np.fft.rfft(d, L_, axis=0) * np.fft.rfft(ir, L_, axis=0), L_, axis=0)[:len(d)] * .6; e = int(b * .75 * SR); w[e:] += d[:-e, ::-1] * .16
    m = P.b + w
    if loop: m[:len(m) - P.n] += m[P.n:]; m = m[:P.n]
    else: m = m[:P.n]; f = int(.35 * SR); m[-f:] *= np.linspace(1, 0, f)[:, None] ** 1.5
    m = np.tanh(m / np.percentile(np.abs(m), 99.7) * .95) * .86; return m


def escribir(n, ruta, seg):
    m = (musica(n, seg) * 32767).astype('<i2')
    with wave.open(ruta, 'wb') as f: f.setnchannels(2); f.setsampwidth(2); f.setframerate(SR); f.writeframes(m.tobytes())
