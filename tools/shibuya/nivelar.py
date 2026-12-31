"""Reduce la pendiente transversal de accesos de montaña. Luego ejecutar despejar.gd.
Uso desde la raíz: python3 tools/shibuya/nivelar.py onomichi 40
Los índices corresponden a edges del plano. No mueve el eje ni los cruces.
"""
import json
import sys
from pathlib import Path

import numpy as np
from scipy.sparse import coo_matrix, vstack
from scipy.sparse.linalg import lsqr


def nivelar(lugar, calles):
    archivo = Path('assets') / lugar / 'plano.json'
    plano = json.loads(archivo.read_text())
    r = plano['relief']
    h = np.array(r['h'], float)
    for i, altura in r.get('anterior', []):
        h[i] = altura
    nx = r['nx']

    def pesos(p):
        # Los mismos dos triángulos por celda que en Ward.height.
        x, z = (p * [1, -1] - [r['x'], r['n']]).T / r['g']
        x, z = x.clip(0, nx - 1.001), z.clip(0, r['ny'] - 1.001)
        i = z.astype(int) * nx + x.astype(int)
        u, v = x % 1, z % 1
        val = np.array([1-np.maximum(u,v), (u-v).clip(0), (v-u).clip(0), np.minimum(u,v)])
        return coo_matrix((val.ravel(), (np.tile(np.arange(len(p)), 4),
                          np.array([i, i+1, i+nx, i+nx+1]).ravel())), shape=(len(p), len(h))).tocsr()

    sistemas, objetivos = [], []
    for j in calles:
        e = plano['edges'][j]
        p = np.array(e['p'], float)
        cerca = np.minimum(480 - abs(p[:, 0]), 420 - abs(p[:, 1])) < 90
        f = np.gradient(p, axis=0)
        normal = f[:, ::-1] * [-1, 1] / np.linalg.norm(f, axis=1)[:, None]
        ancho = e['w'] / 2
        lado = pesos(p + normal * ancho) - pesos(p - normal * ancho)
        m = cerca & (abs(lado @ h) > ancho * .20)
        if not m.any():
            continue
        # Conservar la rasante longitudinal y reducir el desnivel entre cordones.
        sistemas.extend([pesos(p[m]), lado[m] * 2])
        objetivos.extend([np.zeros(m.sum()), -1.65 * (lado[m] @ h)])
    if not sistemas:
        return
    a = vstack(sistemas).tocsr()
    # Las entradas y las puntas de ruta mantienen su cota.
    fijos = [v['out'][:2] for v in plano['venues'] + plano['houses']]
    fijos.extend(p for n, p in zip(plano['names'], plano['nodes']) if n.startswith('e_'))
    b = pesos(np.asarray(fijos)) * 50
    d = lsqr(vstack([a, b]), np.r_[np.concatenate(objetivos), np.zeros(len(fijos))],
             damp=1.0, atol=1e-8, btol=1e-8)[0]
    borde = d.reshape(r['ny'], nx)
    borde[[0, 1, -2, -1], :] = 0
    borde[:, [0, 1, -2, -1]] = 0
    nuevo = np.round(h + d, 2)
    # En e_31 la ladera cae hacia la ruta. Dar al borde y a la primera
    # fila del barrio la pendiente de entrada, sin escalón entre ambas mallas.
    if lugar == 'onomichi' and 40 in calles:
        lado = Path('assets/pais/pais.json')
        pais = json.loads(lado.read_text())
        oeste = pais['lugares'][lugar]['lados']['o'][0]
        for j, cota in [(81, 99.35), (82, 96.45), (83, 94.85), (84, 94.65), (85, 95.25)]:
            oeste[len(oeste) - 1 - j] = cota
            nuevo[j * nx] = cota
            nuevo[j * nx + 1] = cota + 0.85
        # La ruta llega desde abajo. Repartir el ascenso en los 60 m
        # anteriores para llegar a nivel en los últimos seis metros.
        tramo = next(t for t in pais['tramos'] if pais['nodos'][t['b']][3] == 'onomichi/e_31')
        tramo['p'][-29:-3:3] = [80.45, 82.18, 83.93, 85.67, 87.43, 89.18, 90.94, 92.68, 94.32]
        lado.write_text(json.dumps(pais, ensure_ascii=False, separators=(',', ':')))
    # e_59 y e_61 entran por el este, casi a nivel en los últimos metros.
    if lugar == 'kanazawa' and {41, 53}.issubset(calles):
        lado = Path('assets/pais/pais.json')
        pais = json.loads(lado.read_text())
        este = pais['lugares'][lugar]['lados']['e'][0]
        for j, cota, interior in [(23, 42.3, 41.4), (24, 40.15, 39.65), (25, 39.55, 38.6),
                                  (26, 36.5, 35.1), (29, 35.5, 35.0), (30, 37.1, 36.95),
                                  (31, 37.65, 37.85), (32, 41.6, 42.0)]:
            este[len(este) - 1 - j] = cota
            nuevo[(j + 1)*nx - 1] = cota
            nuevo[(j + 1)*nx - 2] = interior
        lado.write_text(json.dumps(pais, ensure_ascii=False, separators=(',', ':')))
    r['anterior'] = [[int(i), h[i]] for i in np.flatnonzero(h != nuevo)]
    r['h'] = nuevo.tolist()
    archivo.write_text(json.dumps(plano, ensure_ascii=False, separators=(',', ':')))
    print(lugar, len(r['anterior']), 'cotas ajustadas')


if __name__ == '__main__':
    nivelar(sys.argv[1], list(map(int, sys.argv[2:])))
