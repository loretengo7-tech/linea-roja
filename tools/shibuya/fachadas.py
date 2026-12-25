"""Etapa 5b. Redibuja en estilo anime la fachada real de cada edificio a partir de las fotos de PLATEAU -> <salida>/fachadas.png y <trabajo>/fachadas.pkl
Uso: ZONA=<z> python3 fachadas.py <trabajo> <carpeta de fotos> <salida> [x n radio: solo muestra esos edificios en <salida>/muestra.png]
Cada pared se endereza, se tapa lo que el avion no pudo ver (con los pisos de arriba), se separan vidrio y muro, se aplanan los colores y se sacan
los carteles con marca: queda su lugar y su tamano, y ahi malla.py cuelga uno inventado. RGB = muro, A = vidrio (0.5 es el borde exacto).
Datos: 3D Model Project PLATEAU, MLIT, CC BY 4.0."""
import math, os, pickle, sys, warnings
import numpy as np, shapely
from multiprocessing import Pool
from PIL import Image, ImageDraw
from scipy import ndimage as nd
from scipy.spatial import cKDTree
from shapely.geometry import Point
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import suelo
from zona import Z
warnings.simplefilter('ignore')
W, FOTOS, OUT = sys.argv[1:4]
class B: pass
sys.modules['__main__'].B = B
BASE = suelo.BASE; PPM = 8.0; AT = 4096
bld = pickle.load(open(f'{W}/datos.pkl', 'rb'))[0]; E = pickle.load(open(f'{W}/edif.pkl', 'rb')); all_b = E['all_b']
d = pickle.load(open(f'{W}/calle.pkl', 'rb')); H = d['H']
foot = shapely.union_all([o.f for o in all_b]); shapely.prepare(foot)
calle = shapely.union_all([d['walk'], d['alley'], d['asphalt']]).buffer(.3); shapely.prepare(calle)


# ------------------------------------------------ alturas de todo lo edificado, para saber que tapaba la vista del avion
def alturas():
    im = Image.new('F', (1300, 1300), -99.0); dr = ImageDraw.Draw(im); L = []
    for x in bld:
        for r, _ in (x['roof'] or [q for q in x['lod1'] if np.ptp(np.asarray(q[0])[:, 2]) < .1]):
            r = np.asarray(r, float); L.append((r[:, 2].max() - BASE, r))
    for z, r in sorted(L, key=lambda q: q[0]): dr.polygon([(a + 650, 650 - b) for a, b in r[:, :2]], fill=float(z))
    return np.asarray(im)
DSM = alturas()


def tapado(gx, gy, gz, n, az, el, sube=0.0):
    a = math.atan2(n[1], n[0]) + az; dx, dy, k = math.cos(a), math.sin(a), math.tan(el); m = np.zeros(gx.shape, bool)
    for s in np.concatenate([np.arange(2.0, 30, 1.0), np.arange(30, 130, 2.5)]):
        i = np.clip((gx + dx * s + 650).astype(int), 0, 1299); j = np.clip((650 - gy - dy * s).astype(int), 0, 1299); m |= DSM[j, i] + sube > gz + s * k + .5
    return m


def grupos():
    """Paredes de un mismo plano, juntas: el dibujo sigue de una a la otra."""
    F = [(a if not np.allclose(a[0], a[-1]) else a[:-1], a, uv, im) for k, g, im, a, uv in pickle.load(open(f'{W}/fotos.pkl', 'rb')) if k == 'W']; T = cKDTree(np.array([q[0].mean(0) for q in F]))
    G = []
    for bi, o in enumerate(all_b):
        mine = []
        for wi, (r, hs, n) in enumerate(o.faces):
            if abs(n[2]) > .35: continue
            q = next((int(j) for e, j in zip(*T.query(r.mean(0), 4)) if e < .06 and len(F[j][0]) == len(r)), None)
            if q is None: continue
            nn = n[:2] / np.linalg.norm(n[:2]); of = r[:, :2].mean(0) @ nn
            for g in mine:
                if g['n'] @ nn > .9985 and abs(g['o'] - of) < .6: g['f'].append((wi, F[q])); break
            else: mine.append(dict(b=bi, n=nn, o=of, f=[(wi, F[q])]))
        G += mine
    for g in G:
        t = g['t'] = np.array([-g['n'][1], g['n'][0]]); P = np.vstack([q[1] for _, q in g['f']]); u = P[:, :2] @ t
        g['u0'], g['u1'], g['z0'], g['z1'] = float(u.min()), float(u.max()), float(P[:, 2].min() - BASE), float(P[:, 2].max() - BASE)
        c = P[:, :2].mean(0); g['c'] = c; e = [c + g['n'] * 1.3 + t * k * (g['u1'] - g['u0']) * .5 for k in (-.6, 0, .6)]
        g['calle'] = bool(calle.contains(Point(c + g['n'] * 1.6))) or bool(calle.contains(Point(c + g['n'] * 4)))
        g['med'] = sum(foot.contains(Point(q)) for q in e) >= 2 and g['z1'] - g['z0'] < 14
    return [g for g in G if g['u1'] - g['u0'] > 1.5 and g['z1'] - g['z0'] > 2.4 and not g['med']]


lum = lambda a: a @ np.array([.3, .55, .15])
def endereza(g):
    w, h = int((g['u1'] - g['u0']) * PPM) + 2, int((g['z1'] - g['z0']) * PPM) + 2; im = np.zeros((h, w, 3), np.float32); ok = np.zeros((h, w), bool)
    for wi, (_, a, uv, f) in g['f']:
        p = f'{FOTOS}/{f.replace("/", "__")}'
        try: I = np.asarray(Image.open(p).convert('RGB'), np.float32) / 255
        except Exception: continue
        x = (a[:, :2] @ g['t'] - g['u0']) * PPM; y = (g['z1'] - a[:, 2] + BASE) * PPM; c, *_ = np.linalg.lstsq(np.column_stack([x, y, np.ones(len(x))]), uv, rcond=None)
        m = Image.new('L', (w, h)); ImageDraw.Draw(m).polygon(list(map(tuple, np.column_stack([x, y]))), fill=1, outline=1); yy, xx = np.nonzero(np.asarray(m)); q = np.column_stack([xx, yy, np.ones(len(xx))]) @ c
        co = [np.clip((1 - q[:, 1]) * I.shape[0] - .5, 0, I.shape[0] - 1), np.clip(q[:, 0] * I.shape[1] - .5, 0, I.shape[1] - 1)]
        im[yy, xx] = np.stack([nd.map_coordinates(I[..., k], co, order=1) for k in range(3)], -1); ok[yy, xx] = True
    return im, ok


def piso(L, ok):
    """Alto de piso que mejor se repite, en puntos."""
    f = np.where(ok, L, np.nan); r = np.nanmean(f, 1) if ok.any() else np.zeros(len(L)); r = np.where(np.isfinite(r), r, np.nanmean(r)); r = r - nd.gaussian_filter1d(r, PPM * 2.5); n = len(r); best = (0.12, 3.5 * PPM)
    for k in range(int(2.7 * PPM), int(min(5.0 * PPM, n * .6)) + 1):
        a, b = r[:-k], r[k:]; c = (a * b).sum() / max(math.sqrt((a * a).sum() * (b * b).sum()), 1e-9)
        if c > best[0]: best = (c, k)
    return int(round(best[1])), best[0]


def modelo(im, bad, p, y0):
    """Piso modelo: la mediana de los pisos que se ven, columna por columna. Las columnas sin dato copian en espejo el tramo mas cercano que si tiene."""
    h, w = bad.shape; n = (h - y0) // p
    if n < 1 or w < 4: return None
    q = np.where(bad[..., None], np.nan, im)[y0:y0 + n * p].reshape(n, p, w, 3)[:max(3, min(n, 9))]
    with np.errstate(all='ignore'): c = np.nanmedian(q, 0)
    hay = np.isfinite(c[..., 0]).mean(0) > .93
    if hay.sum() < 1.6 * PPM: return None
    c = np.where(np.isfinite(c), c, 0); ii = nd.distance_transform_edt(~np.isfinite(np.nanmedian(np.where(np.isfinite(q), q, np.nan), 0)[..., 0]) & hay, return_distances=False, return_indices=True, sampling=(1, 9)) if hay.any() else None
    if ii is not None: c = c[ii[0], ii[1]]
    return c, hay


def ancho(c, hay, w):
    """Estira el piso modelo al ancho pedido, en espejo."""
    lb, n = nd.label(hay); a, b = max(((q[0].start, q[0].stop) for q in nd.find_objects(lb)), key=lambda q: q[1] - q[0]); L = b - a; x = np.arange(w)
    if len(hay) == w and hay.mean() > .97: return c[:, np.where(hay, x, nd.distance_transform_edt(~hay, return_distances=False, return_indices=True)[0])]
    k = np.mod(x - a, 2 * L); r = a + np.where(k < L, k, 2 * L - 1 - k); return c[:, np.where(hay, x, r)] if len(hay) == w else c[:, r]


def vivo(c, s): l = lum(c)[..., None]; return np.clip(l + (c - l) * s, 0, 1)


def mira(g):
    """Endereza, equilibra la luz y separa lo que se ve de lo tapado."""
    im, ok = endereza(g); h, w = ok.shape; g['vis'] = 0.0
    if ok.sum() < 200: return None
    s = 6; yy, xx = np.mgrid[0:h:s, 0:w:s]; u = g['u0'] + xx / PPM; z = g['z1'] - yy / PPM; px = g['t'][0] * u + g['n'][0] * g['o']; py = g['t'][1] * u + g['n'][1] * g['o']; r = math.radians
    crece = lambda T: np.kron(T, np.ones((s, s), bool))[:h, :w]
    firme = crece(np.mean([tapado(px, py, z, g['n'], az, r(el)) for az in (-.35, 0, .35) for el in (42, 50)], 0) > .34); quiza = crece(np.any([tapado(px, py, z, g['n'], az, r(40), 7.0) for az in (-.5, -.25, 0, .25, .5)], 0))
    bad = firme | ~ok; bad = nd.binary_dilation(bad, iterations=4)
    if (~bad).sum() < 300: return None
    c0 = im[~bad]; l0 = lum(c0); q = np.percentile(l0, [4, 50, 80, 97]); bl = c0[l0 >= q[2]].mean(0); f = 1.0 if bl[2] > bl[0] else .35      # la sombra de la foto es azul: se quita entera; un muro calido se respeta
    im = np.clip((im * (bl.mean() / np.maximum(bl, .05)) ** f - q[0] * .75) / max(q[3] - q[0] * .75, .12), 0, 1); im = nd.median_filter(vivo(im, 1.5), (3, 3, 1)); L = lum(im); p, fz = piso(L, ~bad)
    y0 = int(1.0 * PPM); M = modelo(im, bad, p, y0)
    if M:      # lo dudoso se compara con el piso modelo: si no se parece, estaba tapado; y de ahi para abajo tambien
        c = ancho(*M, w); T = c[(np.arange(h) - y0) % p]; e = nd.uniform_filter(np.abs(T - im).sum(-1), (int(2 * PPM), int(1.5 * PPM))); bad |= quiza & (e > .42)
        top = np.maximum.accumulate(nd.binary_opening(bad & ok, np.ones((5, 5))), 0); bad |= top & quiza; bad = nd.binary_dilation(bad, iterations=3)
        if (~bad).sum() > 300: M = modelo(im, bad, p, y0) or M
    g['vis'] = 1 - bad.mean(); return dict(im=im, bad=bad, p=p, y0=y0, M=M, base=np.median(im[~bad], 0) if (~bad).any() else np.median(im, 0), nota=(M[1].sum() / PPM if M else 0) * (.4 + fz))


def pinta(g, R, otro):
    h, w = int((g['z1'] - g['z0']) * PPM) + 2, int((g['u1'] - g['u0']) * PPM) + 2; Q = R if R and R['M'] and R['M'][1].sum() > min(.35 * w, 6 * PPM) else otro
    if Q is None: return dict(solo=R['base']) if R else None
    c = ancho(*Q['M'], w); T = c[(np.arange(h) - Q['y0']) % Q['p']]; p = Q['p']
    if R and Q is R: im, bad = np.where(R['bad'][..., None], T, R['im']), R['bad']
    else: im, bad = T, np.ones((h, w), bool)
    L = lum(im)
    # carteles: manchas grandes de color fuerte, distintas del muro
    mx, mn = im.max(-1), im.min(-1); sat = np.where(mx > .12, (mx - mn) / np.maximum(mx, .12), 0); col = np.median(im.reshape(-1, 3), 0); dist = np.abs(im - col).sum(-1)
    azul = (im[..., 2] > im[..., 0] * 1.15) & (im[..., 2] >= im[..., 1]); m = nd.binary_opening((sat > np.where(azul, .72, .48)) & (dist > .45) & (mx > np.where(azul, .6, .3)) & ~bad, np.ones((5, 5))); m = nd.binary_closing(m, np.ones((7, 7))); lb, n = nd.label(m); boards = []; tapa = np.zeros((h, w), bool)
    for i, sl in enumerate(nd.find_objects(lb)):
        hh, ww = sl[0].stop - sl[0].start, sl[1].stop - sl[1].start; ar = (lb[sl] == i + 1).sum()
        if ar > 2.0 * PPM ** 2 and ar > .5 * hh * ww and hh > .8 * PPM and ww > .8 * PPM and ar < .5 * h * w:
            boards.append((g['u0'] + (sl[1].start + ww / 2) / PPM, g['z1'] - (sl[0].start + hh / 2) / PPM, ww / PPM, hh / PPM, im[sl][lb[sl] == i + 1].mean(0))); tapa[max(sl[0].start - 2, 0):sl[0].stop + 2, max(sl[1].start - 2, 0):sl[1].stop + 2] = True
    # vidrio: lo oscuro respecto del muro que tiene alrededor
    ref = nd.percentile_filter(L[::3, ::3], 78, size=(int(4.2 * PPM / 3), int(5 * PPM / 3))); ref = nd.zoom(nd.gaussian_filter(ref, 2), (h / ref.shape[0], w / ref.shape[1]), order=1)[:h, :w]
    k = L / np.maximum(ref, .08); hi = np.histogram(k[~tapa], 48, (0, 1.2))[0].astype(float); c = np.arange(48) + .5; w0 = np.cumsum(hi); m0 = np.cumsum(hi * c); tot, mt = w0[-1], m0[-1]
    v = (mt * w0 / max(tot, 1) - m0) ** 2 / np.maximum(w0 * (tot - w0), 1); um = float(np.clip((v.argmax() + 1) / 40, .55, .80)); vid = (k < um) & ~tapa
    # rectas de anime: se quedan los rectangulos, se van las manchas
    a = max(3, int(.45 * PPM)); vid = nd.binary_closing(vid, np.ones((3, 3))); vid = nd.binary_opening(vid, np.ones((a, int(.7 * PPM)))) | nd.binary_opening(vid, np.ones((int(1.2 * PPM), 3))); vid = nd.binary_closing(vid, np.ones((3, a)))
    junto = nd.binary_closing(np.pad(vid.mean(0) > .06, 20), np.ones(int(.9 * PPM)))[20:-20]; lb, n = nd.label(junto); v2 = np.zeros_like(vid)
    for sl in nd.find_objects(lb): v2[:, sl[0]] = ordena(vid[:, sl[0]], p, Q['y0'])      # cada sector de la fachada tiene su propio renglon de ventanas
    vid = v2 & ~tapa
    # muro: paños verticales lisos con su color, como los pinta un fondo de anime
    f = nd.binary_erosion(~vid, iterations=2, border_value=1) & ~tapa; f = f if f.sum() > 60 else ~tapa
    gl = np.median(im[f], 0) if f.any() else np.array([.6, .6, .6]); c = np.where(f[..., None], im, np.nan)[::3]; hay = np.isfinite(c[..., 0]).sum(0) > 4
    with np.errstate(all='ignore'): c = np.nanmedian(c, 0)
    c = np.where(hay[:, None], c, gl); c = nd.median_filter(c, (max(3, int(1.6 * PPM)), 1)); K = [c[np.argsort(lum(c))[int(q * (w - 1))]] for q in (.12, .5, .9)]
    for _ in range(6):
        e = np.abs(c[:, None] - np.array(K)[None]).sum(-1).argmin(1); K = [np.median(c[e == q], 0) if (e == q).any() else K[q] for q in range(3)]
    e = nd.median_filter(e, max(3, int(1.2 * PPM))); l = lum(np.array(K))[:, None]; m = np.array(K) - l; K = np.clip(l + m * np.where(m[:, 2:] > m[:, :1], .22, 1.35) + np.array([.012, .004, -.008]), .05, .97) ** .86
    mu = np.broadcast_to(K[e][None], (h, w, 3)).copy()
    if tapa.any(): mu[tapa] = K[1]
    ch = lambda q: nd.distance_transform_cdt(q, 'chessboard').astype(float); A = np.where(vid, ch(vid) - .5, .5 - ch(~vid))      # distancia por ejes: las esquinas de las ventanas quedan en punta; A = np.clip(.5 + A / 6.0, 0, 1)
    return dict(rgb=mu.astype(np.float32), a=A.astype(np.float32), vid=float(vid.mean()), boards=boards, piso=p / PPM, base=np.median(mu.reshape(-1, 3), 0), crudo=None)


def ordena(v, p, y0):
    """Ventanas prolijas: rectangulos alineados por piso, con el alto que mas se repite y el ancho que muestra la foto."""
    h, w = v.shape; out = np.zeros_like(v); p = min(p, max(4, h - 2))
    if v.mean() < .02: return out
    fila = v.mean(1); n = max(1, h // p); r = np.nan_to_num(np.array([fila[j::p].mean() for j in range(p)])); r = nd.uniform_filter1d(r, 3, mode='wrap'); s = int(r.argmin()); r = np.roll(r, -s); m = r.max()
    if m <= 0: return out
    if r.min() > .62 * m: a, b = int(.45 * PPM), p
    else:
        on = r > (m + r.min()) * .5; lb, k = nd.label(on); a, b = max(((q[0].start, q[0].stop) for q in nd.find_objects(lb)), key=lambda q: r[q[0]:q[1]].sum())
        if b - a < .9 * PPM: c = (a + b) / 2; a, b = int(c - .6 * PPM), int(c + .6 * PPM)
        a, b = max(a, int(.3 * PPM)), min(b, p - 1)
    for k in range(-1, n + 1):
        y = s + k * p; A, B_ = max(y + a, 0), min(y + b, h - 2)
        if B_ - A < .5 * PPM: continue
        q = np.pad(v[A:B_].mean(0) > .5, 9, 'edge'); q = nd.binary_opening(nd.binary_closing(q, np.ones(int(.35 * PPM) | 1)), np.ones(int(.75 * PPM)))[9:-9]; out[A:B_, q] = True
    return out


def edificio(L):
    R = [mira(g) for g in L]; B_ = [r for r in R if r and r['M']]; mejor = max(B_, key=lambda r: r['nota']) if B_ else None
    return [pinta(g, r, mejor) for g, r in zip(L, R)]


if __name__ == '__main__':
    G = grupos(); print('planos', len(G), 'a la calle', sum(g['calle'] for g in G), 'm2', round(sum((g['u1'] - g['u0']) * (g['z1'] - g['z0']) for g in G)))
    if len(sys.argv) > 6:
        x, n, r = map(float, sys.argv[4:7]); L = sorted([g for g in G if np.hypot(*(g['c'] - (x, n))) < r], key=lambda g: -(g['u1'] - g['u0']) * (g['z1'] - g['z0']))[:12]; C = Image.new('RGB', (6 * 400, 4 * 400)); V = {}
        for b in {g['b'] for g in L}: q = [g for g in G if g['b'] == b]; V.update({id(g): r for g, r in zip(q, edificio(q))})
        for i, g in enumerate(L):
            q = V[id(g)]; a, ok = endereza(g); I = Image.fromarray((a * 255).astype('u1')); I.thumbnail((395, 395)); C.paste(I, (i % 6 * 400, i // 6 * 800)); print(i, [round(float(v)) for v in (*g['c'], g['u1'] - g['u0'], g['z1'] - g['z0'])], 'vis', round(g.get('vis', 0), 2), q and ({k: q[k] for k in ('vid', 'piso')} if 'rgb' in q else 'solo color'), len(q.get('boards', [])) if q else '')
            if q and 'rgb' in q:
                gl = np.array([.16, .34, .52]); m = np.clip((q['a'] - .5) * 6 + .5, 0, 1)[..., None]; I = q['rgb'] * (1 - m) + gl * m
                for b in q['boards']: x0, y0 = (b[0] - g['u0'] - b[2] / 2) * PPM, (g['z1'] - b[1] - b[3] / 2) * PPM; I[int(y0):int(y0 + b[3] * PPM), int(x0):int(x0 + b[2] * PPM)] = b[4]
            else: I = np.ones((60, 60, 3)) * (q['solo'] if q else 0)
            I = Image.fromarray((np.clip(I, 0, 1) * 255).astype('u1')); I.thumbnail((395, 395)); C.paste(I, (i % 6 * 400, i // 6 * 800 + 400))
        C.save(f'{OUT}/muestra.png'); sys.exit()
    # ------------------------------------------------ todo el barrio a un solo atlas
    P = Z.P; dentro = lambda g: P[0] - 60 < g['c'][0] < P[2] + 60 and P[1] - 60 < g['c'][1] < P[3] + 60; G = [g for g in G if dentro(g)]
    por = {}
    for g in G: por.setdefault(g['b'], []).append(g)
    por = list(por.values())
    with Pool(4) as pool: R = pool.map(edificio, por, chunksize=4)
    items = [(g, r) for L, Q in zip(por, R) for g, r in zip(L, Q) if r]; con = [(g, r) for g, r in items if 'rgb' in r]
    def acomoda(e):
        x = y = alto = 0; out = []
        for i in sorted(range(len(con)), key=lambda i: -con[i][1]['a'].shape[0] * esc(con[i][0], e)):
            h, w = con[i][1]['a'].shape; k = esc(con[i][0], e); h2, w2 = max(4, math.ceil(h * k)) + 4, max(4, math.ceil(w * k)) + 4
            if w2 > AT: return None
            if x + w2 > AT: x = 0; y += alto; alto = 0
            alto = max(alto, h2)
            if y + h2 > AT: return None
            out.append((i, x + 2, y + 2, w2 - 4, h2 - 4)); x += w2
        return out
    esc = lambda g, e: min(1.0, e * (1.0 if g['calle'] else .5))
    lo, hi = .05, 1.0
    for _ in range(12):
        m = (lo + hi) / 2
        if acomoda(m): lo = m
        else: hi = m
    at = np.zeros((AT, AT, 4), np.uint8); at[..., :3] = 150; mapa = {}; tablas = []
    for i, x, y, w, h in acomoda(lo):
        g, r = con[i]; I = np.dstack((np.power(np.clip(r['rgb'], 0, 1), .92), r['a'])); I = np.stack([np.asarray(Image.fromarray(I[..., k].astype(np.float32)).resize((w, h), Image.BOX if w < I.shape[1] else Image.BILINEAR)) for k in range(4)], -1); I = np.pad(I, ((2, 2), (2, 2), (0, 0)), 'edge'); at[y - 2:y + h + 2, x - 2:x + w + 2] = np.clip(I * 255 + .5, 0, 255)
        kx, ky = w / (r['a'].shape[1] / PPM), h / (r['a'].shape[0] / PPM)
        for wi, _ in g['f']: mapa[(g['b'], wi)] = (x, y, g['u0'], g['z1'], kx, ky, g['t'][0], g['t'][1])
        tablas += [dict(b=g['b'], wi=g['f'][0][0], n=g['n'].tolist(), t=g['t'].tolist(), o=g['o'], u=b[0], z=b[1], w=b[2], h=b[3], c=[float(v) for v in b[4]], calle=g['calle']) for b in r['boards']]
    base = {}
    for g, r in items: base.setdefault(g['b'], r.get('base', r.get('solo')))
    Image.fromarray(at, 'RGBA').save(f'{OUT}/fachadas.webp', quality=88, method=4, exact=True)
    pickle.dump(dict(mapa=mapa, tablas=tablas, base=base, at=AT), open(f'{W}/fachadas.pkl', 'wb'))
    print('fachadas', len(con), 'paredes', len(mapa), 'edificios', len({g['b'] for g, _ in con}), 'de', len(all_b), 'puntos por metro', round(lo * PPM, 1), 'carteles', len(tablas), 'MB', round(os.path.getsize(f'{OUT}/fachadas.webp') / 2 ** 20, 1))
