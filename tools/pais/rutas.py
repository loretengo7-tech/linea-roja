"""Rutas del pais: salen de las calles reales con que termina cada lugar y van por donde el terreno es mas suave, evitando el agua.
red(...) -> nodos y tramos de un grafo sin repetidos: donde dos rutas van juntas hay una sola, y donde se separan hay un cruce."""
import json, math, os
import numpy as np
from skimage.graph import MCP_Geometric
import japon as J
from sitios import PASOS, LAZOS
AUTOS = os.path.join(J.AQUI, '../shibuya/autos')
OBLIGAN = [('boca', 'fuji'), ('muelle', 'yokohama'), ('muelle', 'kamakura')]      # lo que une la isla de Ciudad Neon con el pais
MALAS = {'magome': ['e_9']}      # salidas con una casa encima del empalme
TODAS, RECTAS_NO = {}, {k: v for k, v in MALAS.items()}      # todas las calles que llegan al borde, tambien las que no llevan una ruta
FUERA = 46      # metros que cada salida sigue derecho antes de doblar


def salidas():
    """lugar -> [(nombre de la punta, x, z, ancho, rumbo hacia afuera)]"""
    o = {}
    for k, (a, b) in {**J.POS, **J.BARRIOS}.items():
        f = f'{J.AQUI}/../../assets/{k}/plano.json'; f = f if k in J.BARRIOS else (f'{os.environ["LUG"]}/{k}/o/plano.json' if 'LUG' in os.environ else f); P = json.load(open(f)); n = P['names']; o[k] = []; vis = set(); mal = []
        for e in P['edges']:
            for q, i, j in ((e['a'], 0, 8), (e['b'], -1, -9)):
                if not n[q].startswith('e_') or n[q] in vis: continue
                vis.add(n[q]); x, z = e['p'][i]; j = j if abs(j) < len(e['p']) else (-1 if i == 0 else 0)
                if min(480 - abs(x), 420 - abs(z)) > 32 and k not in J.BARRIOS: continue      # una calle sin salida
                if abs(z) / 420 > abs(x) / 480 and (k == 'shibuya' or k == 'akihabara' and z > 0 or k == 'tokio' and z < 0): continue      # entre barrios vecinos se pasa por las avenidas
                d = np.array(e['p'][i], float) - e['p'][j]; d /= max(np.hypot(*d), 1e-6)      # hacia donde sale la calle
                lx, lz = (math.copysign(1, x), 0), (0, math.copysign(1, z)); esq = max(480 - abs(x), 420 - abs(z)) < 14 and k not in J.BARRIOS      # en una esquina, para el lado que apunta la calle
                lado = (lx if d[0] * lx[0] > d[1] * lz[1] else lz) if esq else lx if abs(x) / 480 > abs(z) / 420 else lz
                if min(abs(480 - abs(x)), 900) < 4 and 420 - abs(z) >= 4: lado = lx
                elif 420 - abs(z) < 4 and 480 - abs(x) >= 4: lado = lz
                if k not in J.BARRIOS and (d @ lado < .35 or esq or n[q] in MALAS.get(k, ())): mal.append(n[q])      # corre pegada al borde: el empalme queda torcido
                o[k].append((n[q], a + x, b + z, e['w'], lado, e['main']))
        TODAS[k] = [q for q in o[k] if q[0] not in RECTAS_NO.get(k, ())]
        bien = [q for q in o[k] if q[0] not in mal]
        if len(bien) > 1: o[k] = bien
        elif mal: print('salidas torcidas que hacen falta', k, mal)
    return o


def suave(p, n):
    p = np.array(p, float)
    for _ in range(n): p = np.vstack([p[:1], (p[:-2] + 2 * p[1:-1] + p[2:]) / 4, p[-1:]])
    return p


def parejo(p, d):
    p = np.asarray(p, float); s = np.r_[0, np.cumsum(np.hypot(*np.diff(p, axis=0).T))]; n = max(1, round(s[-1] / d)); u = np.linspace(0, s[-1], n + 1); return np.column_stack([np.interp(u, s, p[:, i]) for i in range(p.shape[1])])


def red(X, Z, T, H, rect, paso=32):
    s = int(paso / (X[0, 1] - X[0, 0])); t, h = T[::s, ::s], H[::s, ::s]; x0, z0 = J.X[0], J.Z[0]; gy, gx = np.gradient(h, paso); C = 1 + (np.hypot(gx, gy) * 9) ** 1.6 + np.where(t, 0, 26.); XX, ZZ = X[::s, ::s], Z[::s, ::s]
    c = np.array(J.POS['fuji']) + J.CONO; C += np.clip(1.6 - np.hypot(XX - c[0], ZZ - c[1]) / 700, 0, 2) * 6; C += np.random.default_rng(3).random(C.shape) * .25
    for a, b, d, e in rect.values(): C[(XX > a - 40) & (XX < d + 40) & (ZZ > b - 40) & (ZZ < e + 40)] = 900.
    cel = lambda x, z: (int(np.clip(round((z - z0) / paso), 0, C.shape[0] - 1)), int(np.clip(round((x - x0) / paso), 0, C.shape[1] - 1))); pt = lambda q: (x0 + q[1] * paso, z0 + q[0] * paso)
    SAL = salidas(); G = {k: [(n, x + l[0] * (FUERA + max(0, (480 - abs(x - {**J.POS, **J.BARRIOS}[k][0])) if l[0] else 0)), z + l[1] * (FUERA + max(0, (420 - abs(z - {**J.POS, **J.BARRIOS}[k][1])) if l[1] else 0))) for n, x, z, w, l, m in v] for k, v in SAL.items()}
    for k, q in J.FIJOS.items(): G[k] = [(k, *q)]
    G.update({'*' + k: [('*' + k, *J.crudo(*q))] for k, q in PASOS.items()}); LZ = [tuple('*' + q if q in PASOS else q for q in l) for l in LAZOS]
    # cada boca de lugar abre un corredor hasta salir de la zona cara
    for k, v in G.items():
        for n, x, z in v: i, j = cel(x, z); C[max(i - 1, 0):i + 2, max(j - 1, 0):j + 2] = 1
    pos = {**J.POS, **J.BARRIOS, **J.FIJOS}; k = [q for q in G if q[0] != '*']; D = sorted((math.dist(pos[a], pos[b]), a, b) for i, a in enumerate(k) for b in k[i + 1:]); com = {q: q for q in k}; par = []
    def r(q):
        while com[q] != q: q = com[q]
        return q
    com['shibuya'] = com['tokio'] = 'akihabara'; JUN = set(J.BARRIOS)
    for a, b in OBLIGAN: com[r(a)] = r(b); par.append((a, b))
    for d, a, b in D:
        if r(a) != r(b): com[r(a)] = r(b); par.append((a, b))
    for d, a, b in D:      # vueltas: que no haya una sola manera de llegar
        if (a, b) not in par and not {a, b} <= JUN and d < 2700 and not {a, b} & set(J.FIJOS) and sum(a in p for p in par) < 4 and sum(b in p for p in par) < 4 and len(par) < 50: par.append((a, b))
    par += LZ
    V = {}      # celda -> vecinas (el grafo)
    PUNTA = {}      # celda -> (lugar, salida)
    def abrir(ps):
        for p, q in zip(ps, ps[1:]): V.setdefault(p, set()).add(q); V.setdefault(q, set()).add(p)
        for q in ps[2:-2]:      # lo ya abierto conviene reusarlo; ir pegado al lado, no
            for i in range(-2, 3):
                for j in range(-2, 3):
                    e = (q[0] + i, q[1] + j)
                    if (i or j) and e not in V and 0 <= e[0] < C.shape[0] and 0 <= e[1] < C.shape[1]: C[e] = min(C[e] * 1.6, 1200)
        for q in ps: C[q] = min(C[q], .32)
    usados = {}
    def camino(A, B, vuelta=False):
        K = C
        if vuelta:      # la vuelta no repite la ida
            K = C.copy()
            for q in V: K[q] = 14.
        m = MCP_Geometric(K); ini = {cel(x, z): n for n, x, z in A}; fin = {cel(x, z): n for n, x, z in B}; cost, _ = m.find_costs(list(ini), list(fin)); e = min(fin, key=lambda q: cost[q]); p = m.traceback(e); return [tuple(q) for q in p], ini[tuple(p[0])], fin[e]
    for a, b in par:
        ps, na, nb = camino(G[a], G[b], (a, b) in LZ); PUNTA.update({c: q for c, q in ((ps[0], (a, na)), (ps[-1], (b, nb))) if q[0][0] != '*'}); abrir(ps); usados.setdefault((a, b), (na, nb))
    for a, L in SAL.items():      # las demas calles principales que llegan al borde se enganchan a la red, una por lado
        lados = {tuple(l) for n, x, z, w, l, m in L if any(PUNTA.get(q) == (a, n) for q in PUNTA)}
        for n, x, z, w, l, m in sorted(L, key=lambda q: -q[3]):
            if tuple(l) in lados or w < 6: continue
            m_ = MCP_Geometric(C); g = next(q for q in G[a] if q[0] == n); i_ = cel(g[1], g[2]); cost, _ = m_.find_costs([i_]); e = min((q for q in V if q not in PUNTA), key=lambda q: cost[q])
            if cost[e] > 60 or i_ in V: continue
            ps = [tuple(q) for q in m_.traceback(e)]; PUNTA[i_] = (a, n); abrir(ps); lados.add(tuple(l))
    base = {q: set(v) for q, v in V.items()};
    # calles de borde: las que quedaban cortadas se unen con la de al lado y con la ruta que ya sale por ahi
    EX = {}
    for a, L in TODAS.items():
        if a in J.BARRIOS: continue
        cx, cz = J.POS[a]; fuera = lambda q: (q[1] + q[4][0] * (FUERA + (480 - abs(q[1] - cx) if q[4][0] else 0)), q[2] + q[4][1] * (FUERA + (420 - abs(q[2] - cz) if q[4][1] else 0)))
        ang = lambda q: math.atan2((q[2] - cz) / 420, (q[1] - cx) / 480); O = sorted(L, key=ang)
        for q in O:
            i, j = cel(*fuera(q)); C[max(i - 1, 0):i + 2, max(j - 1, 0):j + 2] = np.minimum(C[max(i - 1, 0):i + 2, max(j - 1, 0):j + 2], 1)
        for q, w in zip(O, O[1:] + O[:1]):
            A, B = fuera(q), fuera(w); ca, cb = cel(*A), cel(*B)
            if ca == cb or math.dist(A, B) > 520 or q[4] != w[4] and math.dist(A, B) > 330: continue
            m_ = MCP_Geometric(C); cost, _ = m_.find_costs([ca], [cb])
            if cost[cb] > 34: continue      # habria que cruzar agua o trepar un cerro
            ps = [tuple(t_) for t_ in m_.traceback(cb)]
            for z_, e_ in ((ca, q), (cb, w)):
                if z_ not in PUNTA: PUNTA[z_] = (a, e_[0]); EX[z_] = e_
            for t_, u_ in zip(ps, ps[1:]): V.setdefault(t_, set()).add(u_); V.setdefault(u_, set()).add(t_)
            for t_ in ps: C[t_] = min(C[t_], .32)
    # triangulitos de la grilla: si a-b, b-c y a-c se tocan, sobra la diagonal
    for a in list(V):
        for b in list(V[a]):
            if a[0] != b[0] and a[1] != b[1]:
                for c_ in ((a[0], b[1]), (b[0], a[1])):
                    if c_ in V.get(a, ()) and c_ in V.get(b, ()): V[a].discard(b); V[b].discard(a); break
    while True:      # puntas que no llevan a ningun lado
        f = [q for q, v in V.items() if len(v) < 2 and q not in PUNTA]
        if not f: break
        for q in f:
            for b in V.pop(q): V.get(b, set()).discard(q)
    nodo = {q for q, v in V.items() if len(v) != 2 or q in PUNTA}; tramos = []; vis = set()
    for a in nodo:
        for b in V[a]:
            if (a, b) in vis: continue
            ps = [a, b]; vis.add((a, b))
            while ps[-1] not in nodo: q = next(x for x in V[ps[-1]] if x != ps[-2]); ps.append(q)
            vis.add((ps[-1], ps[-2])); tramos.append(ps)
    # muñones: puntas que no llevan a ningun lado
    nueva = lambda ps: any(q not in base or w not in base[q] for q, w in zip(ps, ps[1:]))
    return dict(tramos=[([pt(q) for q in ps], PUNTA.get(ps[0]), PUNTA.get(ps[-1]), ps[0], ps[-1]) for ps in tramos], sal={(k, n): (x, z, w, l) for D_ in (TODAS, SAL) for k, v in D_.items() for n, x, z, w, l, m in v}, par=par, nuevas=[nueva(ps) for ps in tramos])
