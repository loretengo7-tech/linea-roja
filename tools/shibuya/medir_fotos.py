"""Mide fotos de edificios de Project PLATEAU (MLIT, CC BY 4.0) sin copiarlas al juego.

python medir_fotos.py archivo.gml sur oeste norte este
Conservar el directorio de fotos junto al archivo. Requiere lxml y Pillow.
"""
import argparse
from collections import defaultdict
from pathlib import Path

from lxml import etree
from PIL import Image


def mipmaps_rgba(ancho, alto):
    total = 0
    while True:
        total += ancho * alto * 4
        if ancho == alto == 1:
            return total
        ancho, alto = max(1, ancho // 2), max(1, alto // 2)


def medir(archivo, limites):
    sur, oeste, norte, este = limites
    caras = defaultdict(set)
    fotos = {}
    base = archivo.resolve().parent
    for _, nodo in etree.iterparse(str(archivo), tag=['{*}Building', '{*}ParameterizedTexture'],
                                   no_network=True, resolve_entities=False):
        if etree.QName(nodo).localname == 'Building':
            for tipo in ('WallSurface', 'RoofSurface'):
                for superficie in nodo.iter('{*}' + tipo):
                    for geo in superficie:
                        if not isinstance(geo.tag, str):
                            continue
                        nombre = etree.QName(geo).localname
                        if not nombre.startswith('lod'):
                            continue
                        for pol in geo.iter('{*}Polygon'):
                            texto = pol.findtext('.//{*}posList')
                            if not texto:
                                continue
                            lat, lon = map(float, texto.split()[:2])
                            if sur <= lat <= norte and oeste <= lon <= este:
                                caras[nombre[:4], tipo].add(pol.get('{http://www.opengis.net/gml}id'))
        else:
            uri = nodo.findtext('{*}imageURI')
            if uri:
                ruta = (base / uri).resolve()
                if not ruta.is_relative_to(base):
                    raise ValueError('Foto fuera del directorio del GML')
                for destino in nodo.iter('{*}target'):
                    fotos[destino.get('uri', '').lstrip('#')] = ruta
        nodo.clear()
        while nodo.getprevious() is not None:
            del nodo.getparent()[0]
    por_nivel = defaultdict(set)
    for clave, ids in sorted(caras.items()):
        con_foto = ids.intersection(fotos)
        rutas = {fotos[i] for i in con_foto}
        por_nivel[clave[0]].update(rutas)
        print(*clave, len(ids), 'polígonos,', len(con_foto), 'con foto,', len(rutas), 'archivos')
    for nivel, unicas in sorted(por_nivel.items()):
        print(nivel, *peso(unicas))
    print('Total sin duplicados', *peso(set().union(*por_nivel.values())))


def peso(unicas):
    descarga = memoria = 0
    for ruta in unicas:
        descarga += ruta.stat().st_size
        with Image.open(ruta) as im:
            memoria += mipmaps_rgba(*im.size)
    return (len(unicas), 'fotos únicas,', descarga, 'bytes de archivos,', memoria, 'bytes RGBA8 con mipmaps')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('archivo', type=Path)
    parser.add_argument('limites', nargs=4, type=float)
    args = parser.parse_args()
    medir(args.archivo, args.limites)
