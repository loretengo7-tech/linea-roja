"""Audita las placas horneadas. Nunca borra ni mueve un cartel.

godot --headless -s tools/shibuya/exportar_carteles.gd -- shibuya akihabara
python tools/shibuya/revisar_carteles.py /ruta/impresa/shibuya_cartel.bin > candidatos.csv

Mide si hay edificio de cualquier lado de cada placa vertical grande. Un poste,
un telón lateral o una azotea requieren inspección visual antes de intervenir.
"""
import csv
import json
from pathlib import Path
import sys

import numpy as np
from embreex import rtcore_scene
from embreex.mesh_construction import TriangleMesh
from scipy.spatial import cKDTree


def placas(archivo):
    zona = archivo.name.removesuffix('_cartel.bin')
    plano = Path(__file__).resolve().parents[2] / 'assets' / zona / 'plano.json'
    locales = json.loads(plano.read_text())['venues']
    puertas = cKDTree([(v['x'], v['z']) for v in locales])
    caras = np.fromfile(archivo, '<f4').reshape(-1, 2, 3, 3)
    muros = np.fromfile(archivo.with_name(archivo.name.replace('_cartel.bin', '_edif.bin')), '<f4').reshape(-1, 3, 3)
    escena = rtcore_scene.EmbreeScene()
    TriangleMesh(escena, muros)
    a, b, c = caras[:, 0].transpose(1, 0, 2)
    normal = np.cross(b - a, c - a)
    area = np.linalg.norm(normal, axis=1)
    normal /= np.maximum(area[:, None], .0001)
    centros = caras.mean((1, 2))
    vertical = (abs(normal[:, 1]) < .1) & (area >= 1)
    # La segunda cara del mismo rectángulo tiene el mismo centro de diagonal.
    validas = np.linalg.norm((a + c) / 2 - centros, axis=1) < .02
    indices = np.where(vertical & validas)[0]
    puntos = centros[indices]
    n = normal[indices]
    distancias = []
    for dx, dy in [(0, 0), (-1, -1), (-1, 1), (1, -1), (1, 1)]:
        origen = puntos + .40 * (dx * (b - a) + dy * (c - b))[indices]
        distancias.append(np.minimum(*[escena.run(origen.copy(), (n * signo).copy(),
                                                   query='DISTANCE') for signo in (1, -1)]))
    # Revisar placas de canto y puntales angostos aparte.
    arbol = cKDTree(centros)
    for i in indices[(np.array(distancias) > 1.1).sum(axis=0) >= 2]:
        p = centros[i]
        base = caras[i, :, :, 1].min()
        vecinos = arbol.query_ball_point(p, np.linalg.norm(a[i] - c[i]) / 2 + 1.5)
        apoyo = any(area[j] < .6 and abs(caras[j, :, :, 1].max() - base) < .12
                    and np.ptp(caras[j, :, :, 1]) > .3 for j in vecinos)
        doble = any(j != i and abs(area[j] - area[i]) < .05 and normal[i] @ normal[j] < -.98
                    for j in arbol.query_ball_point(p, .40))
        distancia, _ = puertas.query(p[[0, 2]])
        if doble:
            pista = 'doble cara'
        elif apoyo:
            pista = 'posible puntal'
        elif distancia < .65:
            pista = 'entrada de local'
        else:
            pista = 'revisar'
        yield [i, *p.round(2), round(float(area[i]), 2), pista]


if __name__ == '__main__':
    salida = csv.writer(sys.stdout)
    salida.writerow(['placa', 'x', 'y', 'z', 'm2', 'indicio'])
    salida.writerows(placas(Path(sys.argv[1])))
