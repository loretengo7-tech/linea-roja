"""Relieve de las casas: balcones, toldos, postigos, rejas, ventanas salientes, aires, caños, ropa tendida y macetas.
Cada pieza cae justo donde shaders/shib_facade.gdshaderinc dibuja la ventana o la puerta: `uh` y `celda` son la misma cuenta de alla.
Uso: godot --headless --path . -s tools/shibuya/muros.gd -- <carpeta> <barrio>   y despues   python3 tools/shibuya/relieves.py <carpeta> <barrio>
Sale assets/<barrio>/relieve.bin: gzip de [cantidad de celdas] y por celda de 48 m [x, z, piezas, 20 numeros por pieza (formato de MultiMesh)]."""
import gzip, json, math, os, struct, sys
import numpy as np, shapely
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."); M32 = 0xFFFFFFFF; LADO = 48.0
# piezas: las mismas de shaders/relieve.gdshader
LISO, BARROTES, VIDRIO, AIRE, TEJA, REJA, SALIENTE, ROPA, CANO, FAROL, FUTON, POSTIGO, MACETA, TOLDO, BUZON, MEDIDOR, ROTULO = range(17)
VACIO, BALCON, PUERTA, BANO, RENDIJA, CUADRADA, MIRADOR, FRANJA, VENTANAL, CORREDIZA = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9]


def uh(*k):
    u = [(int(x) + 1000) & M32 for x in k]; h = (u[0] * 374761393 + u[1] * 668265263 + u[2] * 2246822519 + u[3] * 3266489917) & M32
    h = ((h ^ (h >> 13)) * 1274126177) & M32; h ^= h >> 16; h = ((h ^ (h >> 11)) * 2654435761) & M32
    return ((h ^ (h >> 15)) & 65535) / 65536.0
fr = lambda x: x - math.floor(x)


def celda(cx, cy, sx, sz, casa, W, H):
    bal = 1 <= cy <= 2 and uh(cy, sz, int(W * 2.0), 77) >= (.72 if casa in (2, 3, 8) else .45) and W >= 4.2 and H >= cy * 2.9 + 3.0
    c = uh(cx, cy, sx, sz)
    if bal: return BALCON, c
    t = VACIO if c < .13 else (PUERTA if cy == 0 else BANO) if c < .27 else RENDIJA if c < .37 else CUADRADA if c < .48 else MIRADOR if c < .56 else FRANJA if c < .64 else VENTANAL if c > .86 and cy == 0 else CORREDIZA
    if casa == 8 and t in (CORREDIZA, MIRADOR): t = RENDIJA if c < .74 else FRANJA
    return t, c
MED = {BALCON: (1.95, 2.00, .08), BANO: (.62, .55, 1.45), RENDIJA: (.42, 1.70, .55), CUADRADA: (1.15, 1.15, .90), MIRADOR: (1.50, 1.15, .85), FRANJA: (1.70, .42, 1.75), VENTANAL: (1.85, 1.95, .12), CORREDIZA: (1.65, 1.10, .90)}
BLANCO, GRIS, NEGRO, MARRON, BEIGE = (.80, .80, .78), (.48, .49, .50), (.10, .10, .11), (.25, .15, .09), (.68, .60, .48)
TELAS = [(.62, .10, .09), (.08, .20, .42), (.10, .34, .20), (.80, .52, .12), (.45, .16, .34), (.70, .66, .58), (.16, .42, .46)]


class Barrio:
    def __init__(s, dir_, z):
        s.q = np.fromfile(f"{dir_}/{z}.muros", "<f4").reshape(-1, 34); s.z = z; s.J = json.load(open(f"{R}/assets/{z}/plano.json")); q = s.q
        P = q[:, :12].reshape(-1, 4, 3); U = q[:, 12:20].reshape(-1, 4, 2); i = np.arange(len(q)); a = U[:, :, 0].argmin(1); b = U[:, :, 0].argmax(1)
        s.ymin = P[:, :, 1].min(1); s.ymax = P[:, :, 1].max(1); lin = np.stack([P[i, a][:, [0, 2]], P[i, b][:, [0, 2]]], 1)
        t = np.fromfile(f"{dir_}/{z}.otros", "<f4").reshape(-1, 3, 3)
        if len(t):      # de cada triangulo de cartel alcanza con su lado mas largo visto de arriba
            e = [(0, 1), (1, 2), (0, 2)]; L = np.stack([np.hypot(*(t[:, j][:, [0, 2]] - t[:, k][:, [0, 2]]).T) for j, k in e], 1); m = L.argmax(1); n = np.arange(len(t)); J, K = np.array(e)[m].T
            s.ob = len(lin); lin = np.concatenate([lin, np.stack([t[n, J][:, [0, 2]], t[n, K][:, [0, 2]]], 1)]); s.ymin = np.concatenate([s.ymin, t[:, :, 1].min(1)]); s.ymax = np.concatenate([s.ymax, t[:, :, 1].max(1)])
        puntos = []      # lo que esta parado en la calle: que un balcon no lo atraviese
        for k, v in s.J.get("props", {}).items():
            if k in ("pole", "lamp", "arbol", "farol") and v and not isinstance(v[0], list): puntos += [(v[j], v[j + 1]) for j in range(0, len(v) - 3, 4)]
        if puntos:
            p = np.array(puntos); lin = np.concatenate([lin, np.stack([p - .12, p + .12], 1)]); s.ymin = np.concatenate([s.ymin, np.full(len(p), -99.)]); s.ymax = np.concatenate([s.ymax, np.full(len(p), 99.)])
        s.arbol = shapely.STRtree(shapely.linestrings(lin)); s.P, s.U = P, U
        s.puertas = np.array([(v["x"], v["z"]) for v in s.J["venues"] + s.J["houses"] + [p for h in s.J["homes"] for p in [h] + h.get("pisos", []) if "x" in p]] + [(1e6, 1e6)])
        s.cand = []; s.n = {}
    def pieza(s, w, k, u, y, an, al, ho, c, d=.03, libre=None, az=0.0):
        """w = pared; u = centro a lo largo; y = alto del borde de abajo; an, al, ho = medidas; d = separada de la pared; libre = cuanto lugar pide adelante"""
        s.cand.append((w, k, u, y, an, al, ho, c, d, libre if libre is not None else d + ho + .25, az))
    def armar(s):
        q = s.q; cod = np.round(q[:, 23] * 32).astype(int); paredes = np.nonzero(np.isin(cod, [8, 24, 3, 19]))[0]; hechas = set(); s.w = {}
        for i in np.nonzero(cod >= 16)[0]: s.local(int(i))
        for i in paredes:
            P, U = s.P[i], s.U[i]; W, H = float(q[i, 20]), float(q[i, 21]); a, b = int(U[:, 0].argmin()), int(U[:, 0].argmax()); vmin, vmax = U[:, 1].min(), U[:, 1].max()
            if W < 2.2 or vmax - vmin < 2.2 or U[b, 0] - U[a, 0] < W - .3: continue
            t = P[b] - P[a]; t[1] = 0; L = np.linalg.norm(t)
            if L < 2: continue
            t /= L; n = q[i, 30:33].copy(); n[1] = 0; n /= np.linalg.norm(n); o = P[a] - t * U[a, 0]; o[1] = P[a][1] - U[a, 1]      # donde u = 0 y v = 0
            k = (round(float(o[0]), 1), round(float(o[2]), 1), round(float(n[0]), 1), round(float(n[2]), 1))
            if k in hechas: continue
            hechas.add(k); m = o + t * W * .5
            if np.hypot(s.puertas[:, 0] - m[0], s.puertas[:, 1] - m[2]).min() < W * .5 + 1.5: continue
            st = int(cod[i]); loc = st >= 16; st %= 16; sx, sy, sz, sw = [float(x) for x in q[i, 22:26]]; ix, iz = int(sx * 255 + .5), int(sz * 255 + .5); ves = float(q[i, 29]) * 16 - 8
            s.w[int(i)] = (o, t, n); (s.casa if st == 8 else s.depto)(int(i), W, H, ix, iz, sx, sz, ves, loc, float(vmax), q[i, 33] > 0)
        return s
    def local(s, i):
        """Frente de negocio (casas, oficinas y torres por igual): toldo de tela y faroles donde el sombreador deja el lugar"""
        q = s.q[i]; P, U = s.P[i], s.U[i]; W = float(q[20]); a, b = int(U[:, 0].argmin()), int(U[:, 0].argmax()); ves = float(q[29]) * 16 - 8
        if W < 2.4 or q[23] * 32 > 31.5 or U[b, 0] - U[a, 0] < W - .3 or U[:, 1].max() < ves + 3.4 or U[:, 1].min() > ves + 2.0: return
        t = P[b] - P[a]; t[1] = 0
        if np.linalg.norm(t) < 1.5: return
        t /= np.linalg.norm(t); n = q[30:33].copy(); n[1] = 0; n /= np.linalg.norm(n); o = P[a] - t * U[a, 0]; o[1] = P[a][1] - U[a, 1]; m = o + t * W * .5
        if np.hypot(s.puertas[:, 0] - m[0], s.puertas[:, 1] - m[2]).min() < W * .5 + 1.5: return
        s.w[i] = (o, t, n); ix, iz = int(q[22] * 255 + .5), int(q[24] * 255 + .5); N = max(math.floor(W / 3.4 + .5), 1); cx = W / N
        for par in range((N + 1) // 2):
            u0, u1 = par * 2 * cx, min((par * 2 + 2) * cx, W); e = uh(par, ix, iz, 52)
            if uh(par, ix, iz, 51) <= .5: s.pieza(i, TOLDO, (u0 + u1) / 2, ves + 2.42, u1 - u0 - .24, .62, 1.15, TELAS[int(e * 7)], 0, 1.3, fr(e * 13))
            elif e < .5:
                for u in ([u0 + .25, u1 - .25] if u1 - u0 > 4 else [u0 + .25]): s.pieza(i, FAROL, u, ves + 2.05, .20, .42, .22, (1., .74, .44), .03)
            an = min(4.2, u1 - u0 - .5); rub = math.floor(min(max(uh(par, ix, iz, 53), 0), .999) * 32)
            if U[:, 1].max() > ves + 3.3 + an / 5.0: s.pieza(i, ROTULO, (u0 + u1) / 2, ves + 3.16, an, an / 5.0, .11, GRIS, 0, .3, (rub + .5) / 32)
            if e > .55: s.pieza(i, MACETA, u0 + .30, ves + .02, .42, .95, .42, [(.30, .32, .30), (.50, .24, .15), BLANCO][int(e * 17) % 3], .10, None, e)
    def baranda(s, w, u0, u1, y, r, col, ix, iz, cy):
        """Balcon de u0 a u1 con el piso en y"""
        an = u1 - u0; u = (u0 + u1) / 2; ho = .95; x = uh(ix, iz, 9, cy); lib = ho + .9
        s.pieza(w, LISO, u, y - .10, an, .14, ho, tuple(c * .9 for c in col) if r == LISO else GRIS, 0, lib); tono = {LISO: col, BARROTES: NEGRO if x < .5 else MARRON if x < .7 else BLANCO, VIDRIO: (.55, .68, .72) if x < .6 else (.46, .50, .54)}[r]
        s.pieza(w, r, u, y + .04, an, 1.06, ho, tono, 0, lib); s.pieza(w, LISO, u, y + 1.10, an, .05, ho, None, 0, lib, 1.0)      # pasamanos: solo el borde
        k = 0; p = u0 + .5
        while p < u1 - .5:
            z = uh(ix * 3 + k, iz, cy, 41); k += 1
            if z < .17: s.pieza(w, ROPA, p + .5, y + 1.12, 1.5, .95, .05, TELAS[int(z * 97) % 7], .62, lib, z * 3); p += 1.9
            elif z < .24: s.pieza(w, FUTON, p + .2, y + .42, .95, .74, .09, [(.86, .84, .80), (.70, .78, .86), (.88, .72, .70), (.84, .80, .62)][int(z * 211) % 4], ho - .005, lib); p += 1.5
            elif z < .42: s.pieza(w, AIRE, p + .1, y + .05, .80, .60, .30, BLANCO, .10, lib, z); p += 1.4
            elif z < .52: s.pieza(w, MACETA, p, y + .05, .55, .55 + z * .5, .32, (.55, .26, .16), .55, lib, z); p += 1.2
            else: p += 1.5
    def casa(s, w, W, H, ix, iz, sx, sz, ves, loc, tope, foto):
        cb, cd = fr(sx * 7.1 + sz * 17.9), fr(sz * 31.3 + sx * 3.7); casa = min(int(uh(ix, iz, 1, 5) * 12), 11); cx = 2.3 + 1.3 * uh(ix, iz, 2, 5); n = max(math.floor(W / cx + .5), 1); cx = W / n; viejo = casa in (2, 6, 9, 5) or casa == 4 and cb < .5
        col = [BLANCO, BEIGE, (.56, .57, .58), (.38, .25, .17), (.60, .52, .46), (.30, .32, .35)][int(uh(ix, iz, 11, 5) * 6)]; r = [LISO, LISO, BARROTES, BARROTES, VIDRIO][int(uh(ix, iz, 4, 5) * 5)]
        tela = TELAS[int(uh(ix, iz, 6, 5) * 7)]; teja = [(.13, .15, .20), (.30, .15, .10), (.20, .20, .21), (.10, .20, .19)][int(uh(ix, iz, 7, 5) * 4)]; con_post = uh(ix, iz, 8, 5) < .55; con_reja = uh(ix, iz, 10, 5)
        for cy in range(0, 5):
            y0 = cy * 2.9
            if y0 + 2.6 > H - 1.0 or y0 + 2.6 > tope: break
            if loc and y0 - ves < 4.4: continue
            C = [celda(i, cy, ix, iz, casa, W, H) for i in range(n)]
            if C[0][0] == BALCON:
                todo = uh(ix, iz, cy, 21) < .55; u0, u1 = (.20, W - .20) if todo or n < 2 else (.20, math.ceil(n / 2) * cx)
                s.baranda(w, u0, u1, y0, r, col, ix, iz, cy)
                if uh(ix, iz, cy, 22) < .5: s.pieza(w, LISO, (u0 + u1) / 2, y0 + 2.45, u1 - u0, .08, 1.0, GRIS, 0, 1.9)
                continue
            for i, (t, c) in enumerate(C):
                u = (i + .5) * cx; e = uh(i, cy, iz, ix); f = uh(i + 50, cy, iz, ix)
                if y0 + 1.2 < ves: continue
                if t == VACIO:
                    if e < .55 and cy == 0: s.pieza(w, AIRE, u, max(ves, 0) + .12, .80, .58, .30, BLANCO, .08, None, e); s.pieza(w, CANO, u + .30, max(ves, 0) + .68, .07, 1.7, .07, BEIGE, .01)
                    elif e < .75 and cy > 0: s.pieza(w, AIRE, u, y0 + .55, .80, .58, .30, BLANCO, .08, None, e); s.pieza(w, LISO, u, y0 + .49, .86, .05, .42, GRIS, 0)
                    elif cy == 0: s.pieza(w, MEDIDOR, u, max(ves, 0) + 1.0, .34, .50, .17, BLANCO, .01)
                    continue
                if t == PUERTA:
                    k = TEJA if viejo else TOLDO if f < .22 else LISO; s.pieza(w, k, u, y0 + 2.36, 1.7, .34 if k != LISO else .09, .85, teja if k == TEJA else tela if k == TOLDO else [NEGRO, BLANCO, MARRON][int(f * 9) % 3], 0, 1.3)
                    s.pieza(w, FAROL, u + .72, y0 + 1.82, .13, .24, .12, (1., .78, .48), .01)
                    if e < .7: s.pieza(w, BUZON, u - .74, y0 + 1.02, .32, .30, .14, [(.60, .08, .07), GRIS, NEGRO, (.10, .22, .16)][int(e * 13) % 4], .01)
                    if f > .45: s.pieza(w, MACETA, u + .85, max(ves, 0) + .02, .36, .75, .36, (.50, .24, .15), .08, None, f)
                    continue
                an, al, y = MED[t]; an = min(an, cx - .35); y += y0
                if t == BANO: 
                    if con_reja < .6: s.pieza(w, REJA, u, y - .06, an + .14, al + .12, .09, GRIS if e < .6 else NEGRO, .01)
                elif t == MIRADOR:
                    s.pieza(w, SALIENTE, u, y - .10, an + .16, al + .24, .38, NEGRO if e < .4 else BLANCO if e < .75 else MARRON, 0, None, e)
                    if t == MIRADOR and y + al + .4 < min(H, tope) - .6: s.pieza(w, TEJA if viejo else LISO, u, y + al + .14, an + .30, .18 if viejo else .05, .48, teja if viejo else GRIS, 0)
                elif t in (CORREDIZA, CUADRADA, VENTANAL):
                    if (viejo or f < .22) and y + al + .5 < min(H, tope) - .7: s.pieza(w, TEJA if viejo else TOLDO if f < .09 else LISO, u, y + al + .10, an + .36, .24 if viejo else .30 if f < .09 else .05, .50 if viejo or f < .09 else .36, teja if viejo else tela if f < .09 else GRIS, 0)
                    if t == CORREDIZA and con_post and u + an / 2 + .62 < (i + 1) * cx + .1: s.pieza(w, POSTIGO, u + an / 2 + .33, y - .05, .56, al + .10, .13, [(.50, .48, .44), GRIS, MARRON, BLANCO][int(con_reja * 31) % 4], 0)
                    if cy == 0 and t != VENTANAL and e < .42: s.pieza(w, REJA, u, y - .06, an + .12, al + .12, .11, [NEGRO, GRIS, BLANCO][int(con_reja * 17) % 3], .01)
                    elif t != VENTANAL and e > .78: s.pieza(w, MACETA, u, y - .24, an * .8, .46, .24, [(.42, .26, .16), BLANCO, (.30, .32, .30)][int(f * 7) % 3], .02, None, e)
                    elif cy > 0 and t == CORREDIZA and e > .62: s.pieza(w, BARROTES, u, y - .05, an + .10, .46, .26, NEGRO if con_reja < .5 else BLANCO, 0)
        alto = min(H, tope)
        if W > 3.0 and alto > 2.5: s.pieza(w, CANO, W - .22, max(ves, 0) + .05, .09, alto - max(ves, 0) - .30, .09, [BLANCO, GRIS, MARRON, BEIGE][int(cb * 4)], .02)
    def depto(s, w, W, H, ix, iz, sx, sz, ves, loc, tope, foto):
        if foto: return
        va = fr(sx * 5.9 + sz * 11.3); cx = 3.3 * (.82 + .46 * va); n = max(math.floor(W / cx + .5), 1); cx = W / n; r = [LISO, LISO, BARROTES, VIDRIO][int(uh(ix, iz, 4, 5) * 4)]; col = [BLANCO, BEIGE, (.54, .55, .56), (.42, .30, .22)][int(uh(ix, iz, 11, 5) * 4)]
        nada = [uh(i // 2, ix, iz, 31) >= .90 for i in range(n)]
        for cy in range(1, 14):
            y0 = cy * 2.95
            if y0 + 2.9 > H - 1.1 or y0 + 2.9 > tope: break
            if loc and y0 - ves < 4.4: continue
            i = 0
            while i < n:
                if nada[i]: i += 1; continue
                j = i
                while j < n and not nada[j]: j += 1
                s.baranda(w, i * cx + .15, j * cx - .15, y0, r, col, ix + i, iz, cy)
                for k in range(i + 1, j): s.pieza(w, LISO, k * cx, y0 + .05, .04, 1.75, .90, BLANCO, 0, 1.85)
                i = j
    def salir(s):
        c = s.cand; w = np.array([x[0] for x in c]); O = np.array([s.w[i][0] for i in w]); T = np.array([s.w[i][1] for i in w]); N = np.array([s.w[i][2] for i in w]); u, y, an, al, ho, d, lib = [np.array([x[j] for x in c], float) for j in (2, 3, 4, 5, 6, 8, 9)]
        g = lambda uu, dd: (O + T * uu[:, None] + N * dd[:, None])[:, [0, 2]]; m = an / 2 - .02; z0 = np.full(len(c), .06)
        caj = shapely.polygons(np.stack([g(u - m, z0), g(u + m, z0), g(u + m, lib), g(u - m, lib)], 1)); a, b = s.arbol.query(caj, predicate="intersects"); y0 = O[:, 1] + y
        # Lo que se cruza de verdad en altura; sin contar su propia pared ni el zocalo
        cho = (s.ymin[b] < y0[a] + al[a] - .05) & (s.ymax[b] > y0[a] + .05) & (b != w[a]); mal = np.zeros(len(c), bool); mal[a[cho]] = True
        cel = {}; tot = {}
        for i, x in enumerate(c):
            if mal[i]: continue
            k = x[1]; col = x[7]; modo = 0.0
            if col is None: col, modo = (.42, .42, .42), 1.0
            p = O[i] + T[i] * u[i] + N[i] * d[i]; p[1] = y0[i]; t, n = T[i], N[i]
            # ejes: x a lo largo, y para arriba, z hacia la calle; si quedan al reves (mano izquierda) se da vuelta x
            if np.dot(np.cross(t, [0, 1, 0]), n) < 0: t = -t
            reg = [t[0] * an[i], 0, n[0] * ho[i], p[0], 0, al[i], 0, p[1], t[2] * an[i], 0, n[2] * ho[i], p[2], *col, modo, k / 32.0, x[10] if k == ROTULO else fr(x[10] * 7.77 + i * .6180339), 0, 0]
            cel.setdefault((math.floor(p[0] / LADO), math.floor(p[2] / LADO)), []).append(reg); tot[k] = tot.get(k, 0) + 1
        o = struct.pack("<i", len(cel)) + b"".join(struct.pack("<3i", *k, len(v)) + np.array(v, "<f4").tobytes() for k, v in sorted(cel.items()))
        p = f"{R}/assets/{s.z}/relieve.bin"; open(p, "wb").write(struct.pack("<i", len(o)) + gzip.compress(o, 9, mtime=0)); print(s.z, "paredes", len(s.w), "piezas", sum(tot.values()), "sin lugar", int(mal.sum()), "celdas", len(cel), "la mas llena", max(map(len, cel.values())), os.path.getsize(p) // 1024, "KB", dict(sorted(tot.items())))


if __name__ == "__main__":
    for z in sys.argv[2:]:
        try: Barrio(sys.argv[1], z).armar().salir()
        except (ValueError, IndexError) as e: print(z, "sin casas" if not len(Barrio(sys.argv[1], z).armar().cand) else e)
