#!/usr/bin/env python3
"""Mide en cada grabacion japonesa cuando suena cada vocal y cuando se cierran los labios -> assets/voces/labios.json (lo usa Rostro).
Alineacion forzada hecha aca, sin servicios: la lectura en kana se pasa a fonemas y un modelo oculto de Markov, entrenado con las propias
grabaciones, encuentra a que instante corresponde cada uno. Necesita numpy, pykakasi y ffmpeg. Uso: labios.py [vueltas] [--ver=<clave>]"""
import json, os, re, subprocess, sys
from concurrent.futures import ProcessPoolExecutor
import numpy as np
AQUI = os.path.dirname(os.path.abspath(__file__)); DEST = os.path.join(AQUI, "..", "..", "assets", "voces")
SR, HOP, WIN = 16000, 160, 400
FILAS = {"": "あいうえお", "k": "かきくけこ", "s": "さ す せそ", "t": "た  てと", "n": "なにぬねの", "h": "はひ へほ", "m": "まみむめも", "r": "らりるれろ", "g": "がぎぐげご",
         "z": "ざ ずぜぞ", "d": "だ  でど", "b": "ばびぶべぼ", "p": "ぱぴぷぺぽ", "y": "や ゆ よ"}
KANA = {c: ([f] if f else []) + [v] for f, l in FILAS.items() for c, v in zip(l, "aiueo") if c != " "}
KANA |= {"し": ["sh", "i"], "ち": ["ch", "i"], "つ": ["ts", "u"], "ふ": ["f", "u"], "じ": ["j", "i"], "ぢ": ["j", "i"], "づ": ["z", "u"], "わ": ["w", "a"], "を": ["o"], "ん": ["N"], "っ": ["cl"], "ゔ": ["b", "u"]}
CHICA = dict(zip("ゃゅょぁぃぅぇぉ", "auoaiueo"))
VOC = set("aiueo")


def fonemas(hira):
    """Kana -> fonemas; '_' = pausa posible."""
    o = []
    for c in hira:
        if c in KANA: o += KANA[c]
        elif c in CHICA:
            if o and o[-1] in VOC:
                if c in "ゃゅょ" and len(o) > 1 and o[-1] == "i" and o[-2] not in ("sh", "ch", "j"): o[-1] = "y"; o.append(CHICA[c])
                elif len(o) > 1 and o[-2] not in VOC: o[-1] = CHICA[c]
                else: o.append(CHICA[c])
            else: o.append(CHICA[c])
        elif c in "ー～〜":
            if o and o[-1] in VOC: o.append(o[-1])
        elif not o or o[-1] != "_": o.append("_")
    for i in range(1, len(o)):      # おう suena oo, えい suena ee
        if (o[i - 1], o[i]) in (("o", "u"), ("e", "i")): o[i] = o[i - 1]
    return ["_"] + [p for i, p in enumerate(o) if p != "_" or 0 < i < len(o) - 1] + ["_"]


def mel():
    m = np.linspace(2595 * np.log10(1 + 80 / 700), 2595 * np.log10(1 + 7600 / 700), 28); f = (700 * (10 ** (m / 2595) - 1)) * 512 / SR; k = np.arange(257)
    return np.stack([np.clip(np.minimum((k - a) / (b - a), (c - k) / (c - b)), 0, None) for a, b, c in zip(f, f[1:], f[2:])])
MEL = mel(); DCT = np.cos(np.pi / 26 * np.outer(np.arange(13), np.arange(26) + .5)); HAM = np.hamming(WIN)


def oir(k):
    r = subprocess.run(["ffmpeg", "-v", "error", "-i", f"{DEST}/{k}.ogg", "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"], capture_output=True).stdout
    x = np.frombuffer(r, np.float32).astype(float); x = np.pad(x, WIN // 2); n = 1 + (len(x) - WIN) // HOP; j = np.arange(WIN) + HOP * np.arange(n)[:, None]
    e = np.sqrt((x[j] ** 2).mean(1)); y = np.append(x[0], x[1:] - .97 * x[:-1]); S = np.abs(np.fft.rfft(y[j] * HAM, 512)) ** 2
    c = np.log(S @ MEL.T + 1e-8) @ DCT.T; c[:, 1:] -= c[e > e.max() * .03, 1:].mean(0); c[:, 0] -= np.percentile(c[:, 0], 95)
    d = np.gradient(c, axis=0); d[1:-1] = (c[2:] - c[:-2]) / 2; dd = np.gradient(d, axis=0); return np.hstack([c, d * 2.5, dd * 3]).astype(np.float32), e.astype(np.float32)


def cadena(f):
    """Estados: tres por fonema, uno por pausa (que se puede saltear)."""
    s = []; opc = []; de = []
    for i, p in enumerate(f):
        for q in range(1 if p == "_" else 3): s.append((p, q)); opc.append(p == "_" and 0 < i < len(f) - 1); de.append(i)
    return s, np.array(opc), np.array(de)


def camino(B, opc):
    """Viterbi de izquierda a derecha. B: tiempo x estado."""
    T, S = B.shape; D = np.full(S, -1e9); D[0] = B[0, 0]; D[1] = B[0, 1]; atras = np.zeros((T, S), np.int8); sal = np.zeros(S, bool); sal[2:] = opc[1:-1]; idx = np.arange(S)
    for t in range(1, T):
        a = np.stack([D, np.r_[-1e9, D[:-1]], np.where(sal, np.r_[-1e9, -1e9, D[:-2]], -1e9)]); b = a.argmax(0); atras[t] = b; D = a[b, idx] + B[t]
    s = S - 1 if D[-1] > D[-2] else S - 2; r = np.empty(T, int)
    for t in range(T - 1, -1, -1): r[t] = s; s -= int(atras[t, s])
    return r


def puntos(X, M, s):
    """Log-verosimilitud con mezcla de gaussianas diagonales."""
    U = {q: i for i, q in enumerate(dict.fromkeys(s))}; L = np.empty((len(X), len(U)), np.float32)
    for q, i in U.items():
        w, mu, iv, c = M[q]; L[:, i] = np.logaddexp.reduce(w + c - .5 * ((X[:, None] - mu) ** 2 * iv).sum(2), axis=1)
    return L[:, [U[q] for q in s]]


def paso(a):
    M, L = a; o = []
    for k, f in L:
        X, e = DATOS[k]; s, opc, de = cadena(f)
        if len(s) - opc.sum() > len(X): o.append((k, None)); continue
        o.append((k, camino(puntos(X, M, s), opc)))
    return o


def aprende(F, R, nm):
    J = {}
    for k, r in R.items():
        if r is None: continue
        s = cadena(F[k])[0]; X = DATOS[k][0]
        for i in np.unique(r): J.setdefault(s[i], []).append(X[r == i])
    todo = np.vstack([x for l in J.values() for x in l[:40]]); piso = todo.var(0) * .06; M = {}
    for q, l in J.items():
        x = np.vstack(l); n = max(1, min(nm, len(x) // 90)); rng = np.random.default_rng(1); mu = x.mean(0) + (rng.normal(0, .5, (n, x.shape[1])) * x.std(0) if n > 1 else 0); v = np.tile(np.maximum(x.var(0), piso), (n, 1)); w = np.full(n, -np.log(n))
        if len(x) > 9000: x = x[rng.choice(len(x), 9000, False)]
        for _ in range(7 if n > 1 else 1):
            c = -.5 * np.log(v).sum(1); l_ = w + c - .5 * ((x[:, None] - mu) ** 2 / v).sum(2); g = np.exp(l_ - np.logaddexp.reduce(l_, axis=1)[:, None]); N = g.sum(0) + 1e-3
            if n > 1: mu = g.T @ x / N[:, None]; v = np.maximum(g.T @ x ** 2 / N[:, None] - mu ** 2, piso); w = np.log(N / N.sum())
        M[q] = (w.astype(np.float32), mu.astype(np.float32), (1 / v).astype(np.float32), (-.5 * np.log(v).sum(1)).astype(np.float32))
    return M


FORMA = {"m": "-", "b": "-", "p": "-", "N": "n", "w": "u", "f": "u", "y": "i", "sh": "i", "ch": "i", "j": "i", "_": "-"}
def pista(k, f, r):
    """[milesimas, boca, apertura 0-9, ...]. Boca: a i u e o, n = casi cerrada, - = cerrada."""
    X, e = DATOS[k]; de = cadena(f)[2][r]; ref = np.percentile(e[e > e.max() * .05], 90); o = []; corte = np.r_[0, np.nonzero(np.diff(de))[0] + 1, len(de)]
    for a, b in zip(corte, corte[1:]):
        p = f[de[a]]; m = min(1., float(e[a:b].max() / ref)); v = FORMA.get(p, p)
        if v in VOC: q = (.42 + .5 * m) if p in VOC else .3; q = 0 if m < .06 else q
        elif v == "n": q = .1
        elif v == "-": q = 0
        else: continue      # las demas consonantes no cambian la boca: va de una vocal a la otra
        if q == 0: v = "-"
        if o and o[-1][1] == v and p == "_": continue
        o.append([int(a * 10), v, int(round(q * 9))])
    return "".join(f"{t:x}{v}{q}," if False else f"{t}{v}{q} " for t, v, q in o).strip()


if __name__ == "__main__":
    import pykakasi
    kk = pykakasi.kakasi(); vueltas = int(next((a for a in sys.argv[1:] if a.isdigit()), 9)); F = {}
    for x in json.load(open(os.path.join(AQUI, "ja.json"), encoding="utf-8")):
        h = "".join(q["hira"] if re.search(r"[ぁ-んァ-ヶ一-龥々]", q["orig"]) else q["orig"] for q in kk.convert(re.sub(r"\[[^\]]*\]", "", x["ja"])))
        for s in ("", "f"):
            if os.path.exists(f"{DEST}/{x['k']}{s}.ogg"): F[x["k"] + s] = fonemas(h)
    K = sorted(F)
    with ProcessPoolExecutor(4) as p: DATOS = dict(zip(K, p.map(oir, K, chunksize=20)))
    print("grabaciones", len(K), "minutos", round(sum(len(d[0]) for d in DATOS.values()) / 6000, 1), flush=True)
    R = {}
    for k in K:      # arranque: reparto parejo entre lo que suena; lo callado es pausa
        X, e = DATOS[k]; s, opc, de = cadena(F[k]); son = e > e.max() * .04; n = np.array([i for i in range(len(s)) if s[i][0] != "_"]); c = np.cumsum(son); r = n[np.minimum((c * len(n) / (c[-1] + 1)).astype(int), len(n) - 1)] if len(n) else np.zeros(len(X), int)
        r = r.copy(); r[~son] = 0; R[k] = r
    for v in range(vueltas):
        M = aprende(F, R, [1, 1, 1, 2, 2, 4, 4][min(v, 6)])
        L = [(k, F[k]) for k in K]; T = [(M, L[i::16]) for i in range(16)]
        with ProcessPoolExecutor(4) as p: R = dict(q for l in p.map(paso, T) for q in l)
        print("vuelta", v + 1, "sin alinear", sum(r is None for r in R.values()), flush=True)
    J = {k: pista(k, F[k], R[k]) for k in K if R[k] is not None}
    json.dump(J, open(os.path.join(DEST, "labios.json"), "w"), separators=(",", ":"), sort_keys=True); print("labios", len(J), os.path.getsize(os.path.join(DEST, "labios.json")) // 1024, "KB")
    import pickle; pickle.dump((F, R), open(os.environ.get("REVISAR", os.devnull), "wb"))
