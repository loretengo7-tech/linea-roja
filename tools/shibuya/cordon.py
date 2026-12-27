"""Perfil de Shibuya. Medidas en metros, en el plano este/norte."""
import numpy as np
from shapely.geometry import LineString
from shapely.ops import unary_union


def separar(contorno, zona):
    """Sólo completar LOD1 junto a ejes con ancho conocido. No inventar carriles."""
    bandas = []
    for a, b, via in zona.E:
        ancho = zona.WIDTH.get((a, b))
        if ancho:
            eje = LineString([zona.N[a], *via, zona.N[b]])
            bandas.append(eje.buffer(ancho / 2, cap_style='flat'))
    calzada = contorno.intersection(unary_union(bandas))
    margen = contorno.difference(calzada).intersection(calzada.buffer(4))
    # Apertura de 1,5 m. El sobrante angosto sigue siendo calzada.
    vereda = margen.buffer(-0.75).buffer(0.75).intersection(margen)
    return calzada.union(margen).difference(vereda), vereda


def perfil(distancias, medio):
    """Suavizar el muestreo cada 2 m y no seguir bocacalles ni huecos."""
    d = np.asarray(distancias, dtype=float)
    d = np.where((d < medio * .65) | (d > medio * 1.25), medio, d)
    return np.convolve(np.pad(d, 1, mode='edge'), [.25, .5, .25], 'valid') - .45


def franjas(largo):
    """Centrar la cebra entre cordones, reservando al menos 30 cm por lado."""
    cantidad = max(0, int((largo - .15) / .9))
    return (np.arange(cantidad) - (cantidad - 1) / 2) * .9 + largo / 2


def aproximaciones(edges):
    """Pavimento de aviso en la mano que llega al cruce. Coordenadas este/norte."""
    from shapely.geometry import Polygon
    from shapely.ops import unary_union
    bandas = []
    for e in edges:
        if not e['main'] or not 9 <= e['w'] <= 20:
            continue
        for sentido, extremo, lado in [(1, 'ini', 'r'), (-1, 'fin', 'l')]:
            if e[extremo] <= 0:
                continue
            p = np.asarray(e['p'])[::sentido, :2]
            inicio = int(e[extremo] / 2)
            fin = min(inicio + 8, len(p) - 1 - int((e['fin'] if sentido == 1 else e['ini']) / 2))
            if fin - inicio < 5:
                continue
            u = np.gradient(p, axis=0)
            normal = np.column_stack((u[:, 1], -u[:, 0])) / np.maximum(.001, np.linalg.norm(u, axis=1)[:, None])
            ancho = np.minimum(perfil(e[lado], e['w'] / 2), e['w'] / 2 - .45)
            interior = p + normal * .10
            exterior = p + normal * (ancho - .10)[:, None]
            tramo = slice(inicio, fin + 1)
            banda = Polygon(np.vstack([interior[tramo], exterior[tramo][::-1]]))
            if banda.is_valid:
                bandas.append(banda)
    return unary_union(bandas)
