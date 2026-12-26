"""Rutas del pais: salen de las calles reales con que termina cada lugar y van por donde el terreno es mas suave, evitando el agua.
red(...) -> nodos y tramos de un grafo sin repetidos: donde dos rutas van juntas hay una sola, y donde se separan hay un cruce."""
import json, math, os
import numpy as np
from skimage.graph import MCP_Geometric
import japon as J
from sitios import PASOS, LAZOS
AUTOS = os.path.join(J.AQUI, '../shibuya/autos')
OBLIGAN = [('boca', 'fuji'), ('muelle', 'yokohama'), ('muelle', 'kamakura')]      # lo que une la isla de Ciudad Neon con el pais
CALLE = {}      # (lugar, salida) -> nombre de la calle
TODAS = {}      # todas las calles que llegan al borde, tambien las que no llevan una ruta
ANILLO = 56      # a cuantos metros del borde pasa el camino que rodea cada lugar y junta sus salidas
JUNTO = 30      # dos salidas que desembocan mas cerca que esto comparten el cruce


def salidas():
    """lugar -> [(nombre de la punta, x, z, ancho, rumbo del borde, principal, rumbo real de la calle)]"""
    o = {}
    for k, (a, b) in {**J.POS, **J.BARRIOS}.items():
        f = f'{J.AQUI}/../../assets/{k}/plano.json'; f = f if k in J.BARRIOS else (f'{os.environ["LUG"]}/{k}/o/plano.json' if 'LUG' in os.environ else f); P = json.load(open(f)); n = P['names']; o[k] = []; vis = set(); g = f'{AUTOS}/{k}.json'; nom = json.load(open(g)).get('NOMBRES', {}) if os.path.exists(g) else {}
        for e in P['edges']:
            for q, i, j in ((e['a'], 0, 8), (e['b'], -1, -9)):
                if not n[q].startswith('e_') or n[q] in vis: continue
                vis.add(n[q]); CALLE[k, n[q]] = nom.get(f"{n[e['a']]}-{n[e['b']]}", ''); x, z = e['p'][i]; j = j if abs(j) < len(e['p']) else (-1 if i == 0 else 0)
                if min(480 - abs(x), 420 - abs(z)) > 32 and k not in J.BARRIOS: continue      # una calle sin salida
                if abs(z) / 420 > abs(x) / 480 and (k == 'shibuya' or k == 'akihabara' and z > 0 or k == 'tokio' and z < 0): continue      # entre barrios vecinos se pasa por las avenidas
                d = np.array(e['p'][i], float) - e['p'][j]; d /= max(np.hypot(*d), 1e-6)      # hacia donde sale la calle
                lx, lz = (math.copysign(1, x), 0), (0, math.copysign(1, z)); esq = max(480 - abs(x), 420 - abs(z)) < 14 and k not in J.BARRIOS      # en una esquina, para el lado que apunta la calle
                lado = (lx if d[0] * lx[0] > d[1] * lz[1] else lz) if esq else lx if abs(x) / 480 > abs(z) / 420 else lz
                if min(abs(480 - abs(x)), 900) < 4 and 420 - abs(z) >= 4: lado = lx
                elif 420 - abs(z) < 4 and 480 - abs(x) >= 4: lado = lz
                c = float(d @ lado)
                if c < .5: t = np.array(lado[::-1], float); t *= math.copysign(1, d @ t); d = np.array(lado) * .5 + t * .866; c = .5      # corre casi pegada al borde: se la endereza afuera
                o[k].append((n[q], a + x, b + z, e['w'], lado, e['main'], tuple(d)))
        TODAS[k] = list(o[k])
    return o


def suave(p, n):
    p = np.array(p, float)
    for _ in range(n): p = np.vstack([p[:1], (p[:-2] + 2 * p[1:-1] + p[2:]) / 4, p[-1:]])
    return p


def parejo(p, d):
    p = np.asarray(p, float); s = np.r_[0, np.cumsum(np.hypot(*np.diff(p, axis=0).T))]; n = max(1, round(s[-1] / d)); u = np.linspace(0, s[-1], n + 1); return np.column_stack([np.interp(u, s, p[:, i]) for i in range(p.shape[1])])


def red(X, Z, T, H, rect, paso=32):
    s = int(paso / (X[0, 1] - X[0, 0])); t, h = T[::s, ::s], H[::s, ::s]; firme = t; x0, z0 = J.X[0], J.Z[0]; gy, gx = np.gradient(h, paso); C = 1 + (np.hypot(gx, gy) * 9) ** 1.6 + np.where(t, 0, 26.); XX, ZZ = X[::s, ::s], Z[::s, ::s]
    c = np.array(J.POS['fuji']) + J.CONO; C += np.clip(1.6 - np.hypot(XX - c[0], ZZ - c[1]) / 700, 0, 2) * 6; C += np.random.default_rng(3).random(C.shape) * .25
    for a, b, d, e in rect.values(): C[(XX > a - 90) & (XX < d + 90) & (ZZ > b - 90) & (ZZ < e + 90)] = np.maximum(C[(XX > a - 90) & (XX < d + 90) & (ZZ > b - 90) & (ZZ < e + 90)], 60.); C[(XX > a - 40) & (XX < d + 40) & (ZZ > b - 40) & (ZZ < e + 40)] = 900.
    cel = lambda x, z: (int(np.clip(round((z - z0) / paso), 0, C.shape[0] - 1)), int(np.clip(round((x - x0) / paso), 0, C.shape[1] - 1))); pt = lambda q: (x0 + q[1] * paso, z0 + q[0] * paso)
    SAL = salidas(); BO = {}; PIE, G = {}, {}      # BO: rectangulo; PIE: (lugar, salida) -> pie sobre el camino de ronda
    for k, v in SAL.items():
        R_ = rect[k]; por = {}
        for n, x, z, w, l, m, d in v:
            falta = ((R_[2] - x) if l[0] > 0 else (x - R_[0]) if l[0] < 0 else (R_[3] - z) if l[1] > 0 else (z - R_[1])) + ANILLO; u = falta / (d[0] * l[0] + d[1] * l[1]); por.setdefault(tuple(l), []).append([n, np.array([x + d[0] * u, z + d[1] * u]), w, z if l[0] else x])
        for l, q in por.items():
            e = 1 if l[0] else 0; q.sort(key=lambda t: t[3]); g_ = [[t] for t in q]; med_ = lambda g: np.average([t[1][e] for t in g], weights=[t[2] for t in g]); i = 0
            while i + 1 < len(g_):      # en el orden en que salen: si se cruzan o caen pegadas, desembocan juntas
                if med_(g_[i + 1]) - med_(g_[i]) < JUNTO: g_[i] += g_.pop(i + 1); i = max(i - 1, 0)
                else: i += 1
            for h_ in g_:
                c_ = np.average([t[1] for t in h_], axis=0, weights=[t[2] for t in h_])
                for t in h_: PIE[k, t[0]] = (k, l, tuple(np.round(c_, 2)))
        G[k] = list({p_: (p_, p_[2][0] + p_[1][0] * 24, p_[2][1] + p_[1][1] * 24) for p_ in (PIE[k, q[0]] for q in v)}.values())
    for k, q in J.FIJOS.items(): G[k] = [(k, *q)]
    G.update({'*' + k: [('*' + k, *J.crudo(*q))] for k, q in PASOS.items()}); LZ = [tuple('*' + q if q in PASOS else q for q in l) for l in LAZOS]
    # cada boca de lugar abre un corredor hasta salir de la zona cara
    for k, v in G.items():
        for n, x, z in v:
            l = n[1] if isinstance(n, tuple) else (0, 0)
            for u in (0, 24, 48): i, j = cel(x + l[0] * u, z + l[1] * u); C[max(i - 1, 0):i + 2, max(j - 1, 0):j + 2] = 1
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
        usa = lambda: {q[1] for p_, q in PUNTA.items() if q[0] == a and isinstance(q[1], tuple)}; lados = {q[1] for q in usa()}
        for n, x, z, w, l, m, d in sorted(L, key=lambda q: -q[3]):
            if tuple(l) in lados or w < 6: continue
            m_ = MCP_Geometric(C); P_ = PIE[a, n]; g = next(q for q in G[a] if q[0] == P_); i_ = cel(g[1], g[2]); cost, _ = m_.find_costs([i_]); e = min((q for q in V if q not in PUNTA), key=lambda q: cost[q])
            if cost[e] > 60 or i_ in V: continue
            ps = [tuple(q) for q in m_.traceback(e)]; PUNTA[i_] = (a, P_); abrir(ps); lados.add(tuple(l))
    # ---- camino de ronda: une los pies de las salidas vecinas de cada lugar, y de ahi salen las rutas
    seco = lambda p: all(firme[min(max(round((z - z0) / paso), 0), firme.shape[0] - 1), min(max(round((x - x0) / paso), 0), firme.shape[1] - 1)] for x, z in p); alto = lambda q: float(h[cel(*q)]); usados = set(); ronda = []
    for k in SAL:
        if k in J.BARRIOS: continue
        R_ = rect[k]; pies = {PIE[k, q[0]] for q in SAL[k]}; cx, cz = (R_[0] + R_[2]) / 2, (R_[1] + R_[3]) / 2; O = sorted(pies, key=lambda q: math.atan2((q[2][1] - cz) / 420, (q[2][0] - cx) / 480))
        for q, w in zip(O, O[1:] + O[:1]) if len(O) > 1 else ():
            A, B = np.array(q[2]), np.array(w[2])
            if q[1] == w[1]: p = [A, B]
            elif q[1][0] * w[1][0] + q[1][1] * w[1][1] == 0: e_ = np.array([A[0] if q[1][0] else B[0], A[1] if q[1][1] else B[1]]); p = [A, e_, B]      # da la vuelta a la esquina
            else: continue
            L = sum(np.hypot(*np.diff(np.array(p), axis=0).T)); 
            if L < 8 or L > (640 if len(p) == 2 else 700): continue
            pp = parejo(p, 8)
            if not seco(pp) or abs(alto(A) - alto(B)) / L > .14: continue
            if len(p) == 3: pp = suave(parejo(p, 6), 60)
            ronda.append((pp, None, None, q, w)); usados |= {q, w}
    # cada anillo (o salida suelta) que quedo sin ruta se engancha a la mas cercana
    com = {P_: P_ for P_ in set(PIE.values())}
    for _, _, _, q, w in ronda: com[r(q)] = r(w)
    con = {r(q[1]) for q in PUNTA.values() if isinstance(q[1], tuple)}; anc = {}
    for (k, n), P_ in PIE.items(): anc[P_] = max(anc.get(P_, 0), next(q[3] for q in SAL[k] if q[0] == n))
    for g_ in {r(P_) for P_ in PIE.values() if P_[0] not in J.BARRIOS} - con:
        for P_ in sorted([q for q in com if r(q) == g_], key=lambda q: -anc[q])[:3]:
            i_ = cel(P_[2][0] + P_[1][0] * 24, P_[2][1] + P_[1][1] * 24)
            if i_ in V: continue
            m_ = MCP_Geometric(C); cost, _ = m_.find_costs([i_]); e = min((q for q in V if q not in PUNTA), key=lambda q: cost[q])
            if cost[e] > 420: continue
            ps = [tuple(q) for q in m_.traceback(e)]; PUNTA[i_] = (P_[0], P_); abrir(ps); break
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
    tr = [([pt(q) for q in ps], PUNTA.get(ps[0]), PUNTA.get(ps[-1]), ps[0], ps[-1]) for ps in tramos]; tr = [(p, a, b, a[1] if a and isinstance(a[1], tuple) else ca, b[1] if b and isinstance(b[1], tuple) else cb) for p, a, b, ca, cb in tr]
    usados |= {c for q in tr for c in q[3:5] if isinstance(c[1], tuple)}
    # sobra lo que solo da otra vuelta al mismo lugar, en paralelo al camino de ronda
    lug_ = lambda c: r(c) if isinstance(c[1], tuple) and c in com else None; largo = lambda q: float(np.hypot(*np.diff(np.array(q[0]), axis=0).T).sum()); toca = True
    while toca:
        toca = False; nd = {}
        for q in tr:
            for c, o_ in ((q[3], q[4]), (q[4], q[3])): nd.setdefault(c, []).append((q, o_))
        for q in tr:
            if lug_(q[3]) is not None and lug_(q[3]) == lug_(q[4]): tr = [z_ for z_ in tr if z_ is not q]; toca = True; break
        if toca: continue
        for c, L in nd.items():
            if lug_(c) is not None: continue
            if len(L) == 1 and L[0][0][1 if L[0][0][3] == c else 2] is None: tr = [z_ for z_ in tr if z_ is not L[0][0]]; toca = True; break
            por = {}
            for q, o_ in L:
                if lug_(o_) is not None: por.setdefault(lug_(o_), []).append(q)
            m_ = next((sorted(v, key=largo) for v in por.values() if len(v) > 1), None)
            if m_: fuera = m_[1:]; tr = [z_ for z_ in tr if not any(z_ is f for f in fuera)]; toca = True; break
    usados = {c for q in tr + ronda for c in q[3:5] if isinstance(c[1], tuple)}
    boca = [(np.array([[x, z], (x + d[0] * 20, z + d[1] * 20), PIE[k, n][2]]), (k, n), None, (k, n), PIE[k, n]) for k, v in SAL.items() for n, x, z, w, l, m, d in v if PIE[k, n] in usados]
    print('rutas', len(tr), 'ronda', len(ronda), 'bocas', len(boca), 'calles que terminan en el borde', [(k, q[0]) for k, v in SAL.items() for q in v if PIE[k, q[0]] not in usados])
    return dict(tramos=tr, ronda=ronda, bocas=boca, sal={(k, n): (x, z, w, l, CALLE.get((k, n), '')) for k, v in SAL.items() for n, x, z, w, l, m, d in v}, par=par)
