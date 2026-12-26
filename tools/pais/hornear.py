"""Arma los datos del pais para el juego:  LUG=<carpeta de lugares> python3 tools/pais/hornear.py <dem> <cache.pkl>  -> assets/pais/{alto,nivel,bioma}.bin y pais.json
alto.bin: alturas cada 16 m (uint16, (altura + 100) * 95; el bit mas bajo dice si hay agua). nivel.bin: cada 32 m, nivel del agua (int16, /50). bioma.bin: cada 32 m, bosque, cultivo, edificado y nieve (0..255).
pais.json: bordes exactos de cada lugar (altura y nivel del agua cada 8 m), cruces y tramos de ruta (un punto cada 6 m)."""
import json, math, os, pickle, sys
import numpy as np, scipy.sparse as sp, scipy.sparse.linalg as sl
from scipy.ndimage import gaussian_filter, map_coordinates, distance_transform_edt, label
from scipy.spatial import cKDTree
import shapely
from shapely.geometry import Polygon
import japon as J, costa, rutas, sitios
SAL = os.environ.get('PSAL') or os.path.join(J.AQUI, '../../assets/pais'); LUG = os.environ['LUG']; os.makedirs(SAL, exist_ok=True); PASO = 16; MAR = -1.6
if not os.path.exists(sys.argv[2]): X, Z, T, H = costa.base(PASO, sys.argv[1]); pickle.dump((X, Z, T, H), open(sys.argv[2], 'wb'))
X, Z, T, H = pickle.load(open(sys.argv[2], 'rb'))[:4]; T = T.copy(); ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((np.asarray(x, float) - a) / (b - a), 0, 1))
TODOS = {**J.POS, **J.BARRIOS}; COSTA = {'kamakura', 'onomichi', 'miyajima', 'ine', 'otaru', 'yokohama', 'hiroshima', 'fukuoka', 'kinosaki'}; rng = np.random.default_rng(11)
def ruido(e, f=X.shape, p=PASO): q = gaussian_filter(rng.normal(size=f), e / p, mode='wrap'); return q / q.std()


class Lugar:
    def __init__(s, k):
        s.k = k; s.a, s.b = TODOS[k]; s.trio = k in J.BARRIOS; P = json.load(open(f'{J.AQUI}/../../assets/{k}/plano.json' if s.trio else f'{LUG}/{k}/o/plano.json')); R = P['relief']; s.h = np.array(R['h'], float).reshape(R['ny'], R['nx']); s.R = R; s.ciudad = s.trio or J.L[k]['clase'] == 'ciudad'; s.nieve = 0 if s.trio else J.L[k].get('nieve', 0)
        s.r = (s.a - 480, s.b - 420, s.a + 480, s.b + 420)
        if s.trio: x1 = 460 if k == 'tokio' else 428; z0, z1 = {'akihabara': (-478, 555), 'shibuya': (-445, 450), 'tokio': (-550, 450)}[k]; s.r = (s.a - 500, s.b + z0 + (2 if k == 'akihabara' else 0), s.a + x1, s.b + z1)
        s.ag = [] if s.trio else [q for q in (Polygon(a).buffer(0) for a in P.get('agua') or [] if len(a) > 2) if q.area > 30]; s.hon = [float(np.clip(q.area / q.length * .32, .75, 2.8)) for q in s.ag]
        s.pol = None if s.trio else pickle.load(open(f'{LUG}/{k}/w/horizonte.pkl', 'rb'))
        s.lados = {}
        for l in 'noes':      # norte y sur de oeste a este; oeste y este de norte a sur
            n = round((s.r[2] - s.r[0] if l in 'ns' else s.r[3] - s.r[1]) / 8); u = np.arange(n + 1) * 8.; x = s.r[0] + u if l in 'ns' else np.full(n + 1, s.r[0] if l == 'o' else s.r[2]); z = s.r[1] + u if l in 'oe' else np.full(n + 1, s.r[1] if l == 'n' else s.r[3]); h = s.alt(x, z); w = np.full(n + 1, np.nan)
            for q, d in zip(s.ag, s.hon):
                m = shapely.contains_xy(q.buffer(1.5), x - s.a, z - s.b); m &= shapely.contains_xy(q.buffer(1.5), np.clip(x - s.a, -478, 478), np.clip(z - s.b, -418, 418)); w = np.where(m & np.isnan(w), h - d, w)
            lar = np.zeros(n + 1); i = 0
            while i <= n:
                if np.isnan(w[i]): i += 1; continue
                j = i
                while j < n and not np.isnan(w[j + 1]): j += 1
                lar[i:j + 1] = (j - i + 1) * 8; w[i:j + 1] = gaussian_filter(w[i:j + 1], 3, mode='nearest') if j - i > 14 else w[i:j + 1]; i = j + 1
            s.lados[l] = (h, w, lar)
    def alt(s, x, z): R = s.R; q = map_coordinates(s.h, [np.atleast_1d(-(np.asarray(z) - s.b) - R['n']) / R['g'], np.atleast_1d(np.asarray(x) - s.a - R['x']) / R['g']], order=1, mode='nearest'); return q if np.ndim(x) else float(q[0])
    def real(s, x, z):      # el terreno de verdad alrededor
        d = s.pol; a = np.arctan2(-(z - s.b), x - s.a) % (2 * math.pi) / (2 * math.pi) * len(d['ang']); r = np.hypot(x - s.a, z - s.b); Zp = d['z'].copy()
        for i in range(len(Zp)): m = np.isnan(Zp[i]); Zp[i][m] = (Zp[i - 1][m] if i else 0)
        Zp = np.column_stack((Zp, Zp[:, 0])); return map_coordinates(Zp, [np.interp(r, d['rad'], np.arange(len(d['rad']))), a], order=1, mode='nearest')
    def borde(s, x, z, c):      # valor `c` (0 altura, 1 nivel del agua, 2 largo del agua) en el punto del borde mas cercano
        cx, cz = np.clip(x, s.r[0], s.r[2]), np.clip(z, s.r[1], s.r[3]); o = np.full(x.shape, np.nan); m0 = abs(z - cz) >= abs(x - cx)
        for l, m in (('n', m0 & (z <= s.r[1])), ('s', m0 & (z >= s.r[3])), ('o', ~m0 & (x <= s.r[0])), ('e', ~m0 & (x >= s.r[2]))): v = s.lados[l][c]; u = (cx - s.r[0] if l in 'ns' else cz - s.r[1]) / 8; o[m] = v[np.clip(np.round(u[m]).astype(int), 0, len(v) - 1)] if c else np.interp(u[m], np.arange(len(v)), v)
        return o


L_ = {k: Lugar(k) for k in TODOS}; rect = {k: l.r for k, l in L_.items()}; NIV = np.full(X.shape, MAR)
num = np.zeros(X.shape); den = np.zeros(X.shape); dmin = np.full(X.shape, 1e9); K = np.ones(X.shape); AG = np.zeros(X.shape, bool); U = np.zeros(X.shape); N = np.zeros(X.shape); on = 1 + .16 * ruido(70)
for k, l in L_.items():
    x0, z0, x1, z1 = l.r; m = (X > x0 - 1300) & (X < x1 + 1300) & (Z > z0 - 1300) & (Z < z1 + 1300); x, z = X[m], Z[m]; d = np.hypot(x - np.clip(x, x0, x1), z - np.clip(z, z0, z1)); E = l.alt(np.clip(x, x0, x1), np.clip(z, z0, z1))
    if not l.trio: w = np.clip(d / 260, 0, 1); E = E * (1 - w) + np.minimum(l.real(x, z), E + 1.1 * d) * w
    w = 1 / (d + 1) ** 2 * np.clip(1 - d / 800, 0, 1); num[m] += w * E; den[m] += w; cerca = d < dmin[m]; dmin[m] = np.minimum(dmin[m], d); K[m] = np.minimum(K[m], ss(200, 640, d) if l.ciudad else ss(70, 560, d))
    lw, la = l.borde(x, z, 1), l.borde(x, z, 2); D = np.where(la >= 110, 270 if k == 'suwa' else 170, 90) * on[m]; hay = (d > 0) & np.isfinite(lw) & (d < D); gran = hay & (la >= 110); q = np.zeros(X.shape, bool); q[m] = hay; AG |= q; NIV[m] = np.where(hay & cerca, np.where((la >= 110) & (k in COSTA), lw + (MAR - lw) * ss(8, D * .9, d), lw), NIV[m])
    U[m] = np.maximum(U[m], np.clip(1.25 - d / 430, 0, 1) * (1. if l.ciudad else 0)); N[m] = np.maximum(N[m], l.nieve * np.clip(1.5 - d / 260, 0, 1))
for k, l in L_.items():      # los suburbios de una ciudad no llegan hasta el paisaje de un pueblo: alrededor quedan bosque y campo
    if not l.ciudad: x0, z0, x1, z1 = l.r; U *= ss(420, 780, np.hypot(X - np.clip(X, x0, x1), Z - np.clip(Z, z0, z1)))
dentro = dmin <= 0; H = np.where(den > 0, num / np.maximum(den, 1e-12) * (1 - K) + H * K, H); T |= dentro; T &= ~AG      # la costa es la del mapa aprobado: solo cambia pegado a los lugares que dan al agua

T[(abs(X - J.FIJOS['muelle'][0]) < 120 + 34 * on) & (Z < J.FIJOS['muelle'][1] + 40) & (Z > J.FIJOS['muelle'][1] - 400)] = True      # la lengua de tierra donde toca el puente
l_, n_ = label(T); c_ = np.bincount(l_.ravel()); T &= (c_[l_] > 200) | dentro
orilla = distance_transform_edt(T) * PASO; mar_d = distance_transform_edt(~T) * PASO; seco = np.maximum(H, NIV + .9 + np.clip(orilla / 60, 0, 1) * .8); H = np.where(T | dentro, np.where(dentro, H, np.where((dmin < 60) & ~AG, H, seco)), NIV - np.clip(mar_d / 14, .9, 7)); T |= dentro
print('tierra', round(T.mean(), 3), 'altura', H.min().round(1), H.max().round(1), file=sys.stderr)

# ---- rutas
G = rutas.red(X, Z, T, H, rect); cota = lambda x, z: map_coordinates(H, [(np.asarray(z) - J.Z[0]) / PASO, (np.asarray(x) - J.X[0]) / PASO], order=1, mode='nearest'); tierra = lambda x, z: map_coordinates(T.astype(float), [(np.asarray(z) - J.Z[0]) / PASO, (np.asarray(x) - J.X[0]) / PASO], order=1) > .5
P, idx, ref, pin, nod = [], {}, [], {}, []      # puntos unicos; los cruces se comparten
def punto(q): P.append(q); return len(P) - 1
TR = []
CALZ = 4.6; doble = lambda c: isinstance(c, tuple) and isinstance(c[1], tuple); acera = lambda w: 0. if w < 6.7 else float(np.clip(.17 * w / .66, 1.6, 4.6)); LIN = []      # LIN: linea, medio ancho, vereda y cuanto se parece a la calle de la ciudad, en cada punto
def linea(p, ca, cb, pa=None, pb=None, n='', h=None, v=None, c=None, fijo=None):
    m = len(p); LIN.append(dict(p=np.asarray(p, float), ca=ca, cb=cb, pa=pa, pb=pb, n=n, h=np.full(m, CALZ) if h is None else h, v=np.zeros(m) if v is None else v, c=np.zeros(m) if c is None else c, fijo=np.zeros(m, bool) if fijo is None else fijo))
for ps, pa, pb, ca, cb in G['tramos']:
    p = rutas.suave(ps, 10)
    for e, i in ((ca, 0), (cb, -1)):      # del cruce con el camino de ronda sale derecho y despues dobla
        if not doble(e): continue
        ext = [np.array(e[2]) + np.array(e[1]) * u for u in (0, 12, 24, 36)]; r = (p[2:] if len(p) > 2 else p[-1:]) if i == 0 else p[:-2] if len(p) > 2 else p[:1]; p = np.vstack(ext + [r]) if i == 0 else np.vstack([r] + ext[::-1])
    linea(rutas.suave(rutas.parejo(p, 6), 14), ca, cb, pa, pb)
for p, _, _, ca, cb in G['ronda']: linea(rutas.parejo(p, 6), ca, cb, n='Circunvalación de ' + J.L[ca[0]]['nombre'])
for p, pa, _, ca, cb in G['bocas']:
    w = G['sal'][pa][2]; p = rutas.parejo(p, 6); q_ = p.copy(); f = np.r_[True, True, True, np.zeros(len(p) - 4, bool), True] if len(p) > 4 else np.ones(len(p), bool)
    for _ in range(12): p[1:-1] = np.where(f[1:-1, None], q_[1:-1], (p[:-2] + 2 * p[1:-1] + p[2:]) / 4)
    p = rutas.parejo(p, 6); u = np.r_[0, np.cumsum(np.hypot(*np.diff(p, axis=0).T))]; L = u[-1]; k_ = np.minimum(1, L / 40)
    linea(p, ca, cb, pa, None, G['sal'][pa][4] or 'Salida de ' + (J.L[ca[0]]['nombre'] if ca[0] in J.L else ca[0].capitalize()), w / 2 + (CALZ - w / 2) * ss(6 * k_, L - 6 * k_, u), acera(w) * (1 - ss(L * .45, L - 8 * k_, u)), 1 - ss(L * .3, L, u), u < 19)
gr = {}
for l in LIN:
    for q in (l['ca'], l['cb']): gr[q] = gr.get(q, 0) + 1
def reves(l): return {**l, 'p': l['p'][::-1], 'h': l['h'][::-1], 'v': l['v'][::-1], 'c': l['c'][::-1], 'fijo': l['fijo'][::-1], 'ca': l['cb'], 'cb': l['ca'], 'pa': l['pb'], 'pb': l['pa']}
for q in [q for q in gr if doble(q) and gr[q] == 2]:      # donde no hay cruce, la salida y la ruta son una sola curva
    a, b = [i for i, l in enumerate(LIN) if q in (l['ca'], l['cb'])][:2] if sum(q in (l['ca'], l['cb']) for l in LIN) == 2 else (0, 0)
    if a == b: continue
    A, B = LIN[a], LIN[b]; A = A if A['cb'] == q else reves(A); B = B if B['ca'] == q else reves(B); m = {k: np.concatenate([A[k], B[k][1:]]) for k in ('p', 'h', 'v', 'c', 'fijo')}; p = m['p']; f = m['fijo'].copy(); f[0] = f[-1] = True; i_ = len(A['p']) - 1; f |= abs(np.arange(len(p)) - i_) > 14
    for _ in range(60): p = np.where(f[:, None], p, np.vstack([p[:1], (p[:-2] + 2 * p[1:-1] + p[2:]) / 4, p[-1:]]))
    nm = B['n'] if A['n'].startswith('Salida') or not A['n'] else A['n']; LIN[a] = {**m, 'p': p, 'ca': A['ca'], 'cb': B['cb'], 'pa': A['pa'], 'pb': B['pb'], 'n': '' if not (A['n'] and B['n']) else nm}; LIN.pop(b)
EXT = []
for l in LIN:
    ca, cb, p = l['ca'], l['cb'], l['p']; n = len(p); ids = []
    for j, q in enumerate(p):
        c = ca if j == 0 else cb if j == n - 1 else None
        if c is not None:
            if c not in idx: idx[c] = punto(np.array(c[2]) if doble(c) else q)
            ids.append(idx[c])
        else: ids.append(punto(q))
    for i, e in ((0, l['pa']), (-1, l['pb'])):
        if e and e in G['sal'] and (ca if i == 0 else cb) == e: x, z, w, _, _ = G['sal'][e]; P[ids[i]] = np.array((x, z)); pin[ids[i]] = (float(L_[e[0]].alt(x, z)), e, w)
    TR.append((ids, l['pa'] if not (l['pa'] and isinstance(l['pa'][1], tuple)) else (l['pa'][0], ''), l['pb'] if not (l['pb'] and isinstance(l['pb'][1], tuple)) else (l['pb'][0], ''))); EXT.append(l)
P = np.array(P); n = len(P); ter = cota(P[:, 0], P[:, 1]); agua = ~tierra(P[:, 0], P[:, 1]); wt = np.full(n, 1.); obj = np.where(agua, 9.0, np.maximum(ter, 1.5)); wt[agua] = .35
for i, (y, e, w) in pin.items(): obj[i] = y; wt[i] = 1e5
for k, q in J.FIJOS.items(): i = idx[next(l['ca'] if l['pa'] == (k, k) else l['cb'] for l in LIN if (k, k) in (l['pa'], l['pb']))]; pin[i] = (float(np.clip(ter[i], 2.5, 42)), (k, k), 9.0); obj[i] = pin[i][0]; wt[i] = 1e5
F = []
for ids, _, _ in TR:
    for a, b, c in zip(ids, ids[1:], ids[2:]): F.append(((a, 1), (b, -2), (c, 1)))
vec = {}
for t, (ids, _, _) in enumerate(TR):
    for a, b in ((ids[0], ids[1]), (ids[-1], ids[-2])): vec.setdefault(a, []).append(b)
for a, v in vec.items():
    for i in range(len(v)):
        for j in range(i + 1, len(v)): F.append(((v[i], 1), (a, -2), (v[j], 1)))
D2 = sp.csr_matrix((np.array([c for f in F for _, c in f], float), (np.repeat(np.arange(len(F)), 3), [i for f in F for i, _ in f])), shape=(len(F), n)); lam = 3e4
Y = sl.spsolve((sp.diags(wt) + lam * D2.T @ D2).tocsc(), wt * obj); pend = []
DE = np.full(n, -1)
for i_, (ids, _, _) in enumerate(TR): DE[ids] = i_
JUN = [(a, b) for a, b in cKDTree(P).query_pairs(11.5) if DE[a] != DE[b]]      # dos rutas que van pegadas llevan la misma altura
for v_ in range(900):      # rasante manejable: 11 % como mucho
    mx = 0
    for a, b in JUN:
        e = (Y[b] - Y[a]) * (.5 if a not in pin and b not in pin else 1.); Y[a] += 0 if a in pin else e; Y[b] -= 0 if b in pin else e; mx = max(mx, abs(e))
    for ids, _, _ in TR:
        for a, b in zip(ids, ids[1:]):
            L = max(math.dist(P[a], P[b]), .1); g = Y[b] - Y[a]
            if abs(g) > .11 * L: e = (abs(g) - .11 * L) * math.copysign(.5, g); Y[a] += 0 if a in pin else e; Y[b] -= 0 if b in pin else e; mx = max(mx, abs(e))
    if mx < .02: break
pend = [abs(Y[b] - Y[a]) / max(math.dist(P[a], P[b]), .1) for ids, _, _ in TR for a, b in zip(ids, ids[1:])]
print('rutas', len(TR), 'tramos', n, 'puntos', round(n * 6 / 1000), 'km  pendiente', np.percentile(pend, [50, 95, 99.5, 100]).round(3), 'sobre agua', int(agua.sum()) * 6, 'm', file=sys.stderr)
ar = cKDTree(P); d, j = ar.query(np.column_stack((X.ravel(), Z.ravel())), distance_upper_bound=140); d = d.reshape(X.shape); j = np.minimum(j, n - 1).reshape(X.shape); ok = np.isfinite(d) & T & ~dentro; dy = abs(Y[j] - H)
H = np.where(ok, Y[j] - .3 + (H - Y[j] + .3) * ss(9, 9 + np.maximum(26, np.minimum(dy * 2.6, 110)), d), H)

puente = agua | (Y - cota(P[:, 0], P[:, 1]) > 1.7)      # donde el suelo queda abajo, la ruta va sobre pilares
for i in pin: puente[i] = False

SI = sitios.elegir(P, Y, TR, puente, H, T, X, Z, dmin); print({k: e['lejos'] for k, e in SI.items()}, file=sys.stderr); sitios.moldear(SI, H, T, NIV, X, Z, np.where(np.isfinite(d), d, 999.))
# ---- que hay en cada parte
g2 = lambda A: A[::2, ::2]; h2 = gaussian_filter(H, 1.2)[::2, ::2]; gy, gx = np.gradient(h2, 32); pen = np.hypot(gx, gy); f = h2.shape; mancha = ruido(150, f, 32); fina = ruido(60, f, 32); t2 = g2(T); dr = g2(np.where(np.isfinite(d), d, 999.)); u2 = g2(U) * (1 + .18 * fina)
for ids, _, _ in TR:      # caserios a la vera de la ruta
    for i in range(130, len(ids) - 100, 260): c = P[ids[i]] + rng.normal(0, 25, 2); r = np.hypot(X[::2, ::2] - c[0], Z[::2, ::2] - c[1]); u2 = np.maximum(u2, .42 * np.clip(1.5 - r / rng.uniform(70, 130), 0, 1) * (pen < .14))
bos = np.clip(ss(.10, .24, pen) + ss(24, 60, h2 + 9 * fina) + ss(.55, 1.15, mancha + .3 * fina), 0, 1) * (1 - ss(380, 450, h2)) * (1 - ss(.10, .32, u2)); cul = (1 - bos) * ss(.10, .045, pen) * ss(-.9, .1, mancha) * (1 - ss(.10, .3, u2)) * ss(34, 22, h2); nie = np.maximum(g2(N), np.maximum(ss(-12300, -13600, Z[::2, ::2]) * (.75 + .1 * fina), ss(330, 420, h2 + 12 * fina))); playa = distance_transform_edt(t2) * 32 < 40
bos *= ~playa; cul *= ~playa; B = np.dstack([bos, cul, np.clip(u2, 0, 1), np.clip(nie, 0, 1)]) * t2[..., None]; sitios.cambia_bioma(SI, B, X[::2, ::2], Z[::2, ::2]); (np.clip(B, 0, 1) * 255).round().astype('u1').tofile(f'{SAL}/bioma.bin')
q = np.clip(np.round((H + 100) * 95), 0, 65535).astype('<u2'); q = (q & 0xFFFE) | (~T).astype('<u2'); q.tofile(f'{SAL}/alto.bin'); nv = -gaussian_filter(-NIV, .8)[::2, ::2]; np.clip(np.round(nv * 50), -32000, 32000).astype('<i2').tofile(f'{SAL}/nivel.bin')

# ---- salida
NOM = {'kioto-osaka': 'Tōkaidō', 'kioto-nagoya': 'Tōkaidō', 'fuji-magome': 'Tōkaidō', 'fukuoka-miyajima': "San'yōdō", 'hiroshima-onomichi': "San'yōdō", 'miyajima-onomichi': "San'yōdō", 'kinosaki-onomichi': "San'indō", 'ine-kinosaki': "San'indō", 'arashiyama-kinosaki': 'Ruta del Mar de Japón', 'kinosaki-miyama': 'Ruta del Mar de Japón', 'ine-kanazawa': 'Hokurikudō', 'ginzan-sapporo': 'Gran Ruta del Norte', 'ginzan-ouchi': 'Ōshū Kaidō', 'akihabara-ouchi': 'Ōshū Kaidō', 'kamikochi-suwa': 'Ruta de los Alpes', 'kamikochi-takayama': 'Ruta de los Alpes', 'furukawa-kamikochi': 'Ruta de los Alpes', 'fuji-suwa': 'Kōshū Kaidō', 'fuji-yotsuya': 'Kōshū Kaidō', 'suwa-yotsuya': 'Kōshū Kaidō', 'magome-nagoya': 'Nakasendō', 'magome-takayama': 'Hida Kaidō', 'furukawa-takayama': 'Hida Kaidō', 'kanazawa-shirakawa': 'Hida Kaidō', 'boca-fuji': 'Ruta del Fuji', 'fuji-kamakura': 'Ruta de Shōnan', 'muelle-yokohama': 'Ruta de la Bahía'}
def cerca(p): return min(((math.dist(p, TODOS[k]), k) for k in TODOS))[1]
nodos, vis, tramos = [], {}, []
def nodo(i):
    if i not in vis: vis[i] = len(nodos); nodos.append([round(float(P[i][0]), 2), round(float(Y[i]), 2), round(float(P[i][1]), 2), '/'.join(pin[i][1]) if i in pin else ''])
    return vis[i]
for (ids, pa, pb), ex in zip(TR, EXT):
    a = pa[0] if pa else cerca(P[ids[0]]); b = pb[0] if pb else cerca(P[ids[-1]]); nom = NOM.get('-'.join(sorted((a, b)))) or (f'Ruta {1 + sum(map(ord, a + b)) % 480}'); nom = nom if not nom.startswith('Ruta ') or not nom[5:].isdigit() else next((sitios.NOMBRES[q] for q in sitios.NOMBRES if np.hypot(*(P[ids] - J.crudo(*sitios.PASOS[q])).T).min() < 120), nom); m = max(1, math.ceil(len(ids) / 240)); c = np.linspace(0, len(ids) - 1, m + 1).round().astype(int)
    nom = ex['n'] or nom; ex_ = {q: np.round(ex[q], 2).tolist() for q in 'hvc'} if abs(ex['h'] - CALZ).max() > .01 or ex['c'].max() > 0 else None
    for u, v in zip(c, c[1:]):
        w = [pin[i][2] for i in (ids[u], ids[v]) if i in pin and pin[i][1][0] not in J.FIJOS]; tramos.append(dict(a=nodo(ids[u]), b=nodo(ids[v]), n=nom, p=[round(float(q), 2) for i in ids[u:v + 1] for q in (P[i][0], Y[i], P[i][1])], ag=''.join('1' if puente[i] else '0' for i in ids[u:v + 1]), **({q: ex_[q][u:v + 1] for q in 'hvc'} if ex_ else {})))
lug = {k: dict(rect=[float(v) for v in l.r], ciudad=int(l.ciudad), lados={s: [[round(float(v), 2) for v in l.lados[s][0]], [None if np.isnan(v) else round(float(v), 2) for v in l.lados[s][1]]] for s in 'noes'}) for k, l in L_.items()}
json.dump(dict(x=J.X[0], z=J.Z[0], paso=PASO, nx=X.shape[1], nz=X.shape[0], mar=MAR, fijos={k: nodos[i][:3] for i, k in ((vis[i], v[1][0]) for i, v in pin.items() if v[1][0] in J.FIJOS)}, fuji=[float(J.POS['fuji'][0] + J.CONO[0]), float(J.POS['fuji'][1] + J.CONO[1])], pos={k: list(map(float, v)) for k, v in TODOS.items()}, lugares=lug, sitios=sitios.salida(SI), nodos=nodos, tramos=tramos), open(f'{SAL}/pais.json', 'w'), ensure_ascii=False, separators=(',', ':')); pickle.dump((X, Z, T, H, B, P, Y, TR, agua), open(sys.argv[2] + '.fin', 'wb'))
con = {q.split('/')[0] for _, _, _, q in nodos if q}; print('sin ruta:', [k for k in TODOS if k not in con], 'nodos', len(nodos), 'tramos', len(tramos), {f: os.path.getsize(f'{SAL}/{f}') // 1024 for f in os.listdir(SAL)}, file=sys.stderr)
