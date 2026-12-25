"""Rutas del pais: salen de las calles reales con que termina cada lugar y van por donde el terreno es mas suave, evitando el agua."""
import json, math, os
import numpy as np
from skimage.graph import MCP_Geometric
import japon as J
AUTOS = os.path.join(J.AQUI, '../shibuya/autos')

def salidas():
    o = {}
    for k, (a, b) in J.POS.items(): N = json.load(open(f'{AUTOS}/{k}.json'))['N']; o[k] = [(n, a + c[0], b - c[1]) for n, c in N.items() if n.startswith('e_')]
    for k, (a, b) in J.BARRIOS.items(): o[k] = [('oeste', a - 480, b)] + ([('norte', a, b - 420)] if k == 'akihabara' else [('sur', a, b + 420)] if k == 'tokio' else []) + [('este', a + 480, b)]
    return o

def red(X, Z, T, H, paso=32, todas=True):
    s = int(paso / (X[0, 1] - X[0, 0])); t, h = T[::s, ::s], H[::s, ::s]; x0, z0 = J.X[0], J.Z[0]; gy, gx = np.gradient(h, paso); C = 1 + (np.hypot(gx, gy) * 9) ** 1.6 + np.where(t, 0, 22.); XX, ZZ = X[::s, ::s], Z[::s, ::s]
    c = np.array(J.POS['fuji']) + J.CONO; C += np.clip(1.6 - np.hypot(XX - c[0], ZZ - c[1]) / 700, 0, 2) * 6
    POS = {**J.POS, **J.BARRIOS}
    for a, b in POS.values(): C[(abs(XX - a) < 500) & (abs(ZZ - b) < 440)] = 400.
    cel = lambda x, z: (int(np.clip(round((z - z0) / paso), 0, C.shape[0] - 1)), int(np.clip(round((x - x0) / paso), 0, C.shape[1] - 1)))
    def fuera(k, x, z):      # primer punto libre delante de la salida
        a, b = POS[k]; dx, dz = x - a, z - b; lado = abs(dx) / 480 > abs(dz) / 420; return (a + math.copysign(530, dx), z) if lado else (x, b + math.copysign(470, dz))
    SAL = salidas(); G = {'boca': [('boca', *J.FIJOS['boca'])], **SAL}; k = list(G); pos = {**POS, 'boca': J.FIJOS['boca']}
    D = sorted((math.dist(pos[a], pos[b]), a, b) for i, a in enumerate(k) for b in k[i + 1:]); com = {q: q for q in k}; par = []; com['shibuya'] = com['tokio'] = 'akihabara'; JUNTOS = set(J.BARRIOS)
    def r(q):
        while com[q] != q: q = com[q]
        return q
    for d, a, b in D:
        if r(a) != r(b): com[r(a)] = r(b); par.append((a, b))
    for d, a, b in D:      # vueltas: que no haya una sola manera de llegar
        if (a, b) not in par and not {a, b} <= JUNTOS and d < 2700 and sum(a in p for p in par) < 4 and sum(b in p for p in par) < 4 and len(par) < 46: par.append((a, b))
    R = []; uso = set()
    for a, b in par:
        m = MCP_Geometric(C); ini = {cel(*(fuera(a, x, z) if a != 'boca' else (x, z))): (n, x, z) for n, x, z in G[a]}; fin = {cel(*(fuera(b, x, z) if b != 'boca' else (x, z))): (n, x, z) for n, x, z in G[b]}
        cost, _ = m.find_costs(list(ini), list(fin)); e = min(fin, key=lambda q: cost[q]); p = m.traceback(e); C2 = [(x0 + q[1] * paso, z0 + q[0] * paso) for q in p]; i_, f_ = ini[p[0]], fin[e]; uso |= {(a, i_[0]), (b, f_[0])}
        R.append((a, i_[0], b, f_[0], [i_[1:]] + C2 + [f_[1:]]))
        for q in p: C[max(q[0] - 1, 0):q[0] + 2, max(q[1] - 1, 0):q[1] + 2] *= .45      # lo ya abierto conviene reusarlo
    for a, L in (SAL.items() if todas else ()):      # las demas calles que llegan al borde se enganchan a la red
        for n, x, z in L:
            if (a, n) in uso or not R: continue
            fin = {cel(*q) for r_ in R for q in r_[4][2:-2]}; m = MCP_Geometric(C); i_ = cel(*fuera(a, x, z)); cost, _ = m.find_costs([i_], find_all_ends=True) if False else m.find_costs([i_]); e = min(fin, key=lambda q: cost[q]); p = m.traceback(e); R.append((a, n, '', '', [(x, z)] + [(x0 + q[1] * paso, z0 + q[0] * paso) for q in p]))
            for q in p: C[q] *= .5
    return R
