"""Etapa 1. CityGML de Project PLATEAU (Shibuya-ku 2025) -> pickle en metros locales (x este, y norte, z altura).
Uso: [ZONA=akihabara|tokio] python3 -I leer.py <carpeta con *_bldg*.gml, *_tran*.gml, *_brid*.gml> <trabajo>
Datos: 3D Model Project PLATEAU, MLIT (https://www.mlit.go.jp/plateau/), CC BY 4.0. Se recortan y simplifican."""
import sys, pickle, os, glob
from multiprocessing import Pool
from lxml import etree
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from zona import Z

SRC, OUT = sys.argv[1], sys.argv[2]
LON, LAT, R, FAR = Z.LON, Z.LAT, 560.0, 1050.0
MX, MY = Z.MX, Z.MY                                       # metros por grado a esa latitud
G = '{http://www.opengis.net/gml}'
B = '{http://www.opengis.net/citygml/building/2.0}'
T = '{http://www.opengis.net/citygml/transportation/2.0}'
P = '{http://www.opengis.net/citygml/bridge/2.0}'


def ring(e):
    a = np.array(e.text.split(), float).reshape(-1, 3)
    a = np.column_stack(((a[:, 1] - LON) * MX, (a[:, 0] - LAT) * MY, a[:, 2]))
    return a[:-1] if len(a) > 1 and np.allclose(a[0], a[-1]) else a


def polys(e):
    o = []
    for p in e.iter(G + 'Polygon'):
        x = p.find(f'{G}exterior/{G}LinearRing/{G}posList')
        if x is not None and x.text:
            r = ring(x)
            if len(r) > 2:
                o.append((r, [ring(h) for h in p.iterfind(f'{G}interior/{G}LinearRing/{G}posList')]))
    return o


def near(q, r=R):
    return any((np.abs(x[:, :2]).max(axis=1) < r).any() for x, _ in q)


def text(e, tag):
    x = e.find(tag)
    return (x.text or '') if x is not None else ''


def path(m, k):
    f = sorted(glob.glob(f'{SRC}/*{m}_{k}*.gml'))
    return f[0] if f else ''


def tile(m):
    bld, road, bridge, far, seen = [], [], [], [], set()
    for _, e in etree.iterparse(path(m, 'bldg'), tag=B + 'Building', huge_tree=True):
        l0 = e.find(B + 'lod0RoofEdge')
        l0 = e.find(B + 'lod0FootPrint') if l0 is None else l0
        gid = e.get(G + 'id')
        if l0 is not None and gid not in seen:
            seen.add(gid)
            f = polys(l0)
            h = text(e, B + 'measuredHeight')
            if near(f):
                d = {'foot': f, 'h': float(h or 5), 'use': text(e, B + 'usage'), 'roof': [], 'wall': [], 'under': [], 'id': gid}
                s = e.find(B + 'lod1Solid')
                d['lod1'] = polys(s) if s is not None else []
                for b in e.iter(B + 'RoofSurface', B + 'WallSurface', B + 'OuterCeilingSurface', B + 'OuterFloorSurface', B + 'ClosureSurface'):
                    l2 = b.find(B + 'lod2MultiSurface')
                    if l2 is not None:
                        k = etree.QName(b).localname
                        d['roof' if k == 'RoofSurface' else 'wall' if k == 'WallSurface' else 'under'] += polys(l2)
                bld.append(d)
            elif near(f, FAR) and float(h or 0) > 18:
                s = e.find(B + 'lod1Solid')
                far.append((f[0][0], float(h), min(r[:, 2].min() for r, _ in polys(s)) if s is not None else 16.0, gid))
        e.clear()
        while e.getprevious() is not None:
            del e.getparent()[0]
    for e in etree.parse(path(m, 'tran'), etree.XMLParser(huge_tree=True)).getroot().iter(T + 'TrafficArea', T + 'AuxiliaryTrafficArea', T + 'Road'):
        for lod in ((3, 2) if not e.tag.endswith('Road') else (1,)):
            l = e.find(T + f'lod{lod}MultiSurface')
            q = polys(l) if l is not None else []
            if q and near(q, 640):
                road.append((lod, text(e, T + 'function'), q))
    if path(m, 'brid'):
        for e in etree.parse(path(m, 'brid'), etree.XMLParser(huge_tree=True)).getroot().iter(P + 'Bridge'):
            q = []
            for x in e.iter():
                if isinstance(x.tag, str) and etree.QName(x).localname == 'lod2MultiSurface':
                    q += polys(x)
            if q and near(q, 640):
                bridge.append(q)
    return bld, road, bridge, far


if __name__ == '__main__':
    bld, road, bridge, far, seen = [], [], [], [], set()
    with Pool(2) as pool:
        for b, r, g, f in pool.imap(tile, Z.TILES or os.environ['TESELAS'].split()):
            bld += [x for x in b if x['id'] not in seen]; far += [x[:3] for x in f if x[3] not in seen]
            seen |= {x['id'] for x in b} | {x[3] for x in f}; road += r; bridge += g
    os.makedirs(OUT, exist_ok=True)
    pickle.dump((bld, road, bridge, far), open(f'{OUT}/datos.pkl', 'wb'))
    print('edificios', len(bld), 'con detalle', sum(1 for b in bld if b['wall']), 'lejanos', len(far), 'calles', len(road), 'puentes', len(bridge))
