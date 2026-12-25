"""Etapa 1b. Que foto de fachada de PLATEAU le toca a cada pared -> <trabajo>/fotos.pkl y la lista de fotos a bajar.
Uso: ZONA=<z> python3 fotos.py <carpeta con *_bldg*.gml> <trabajo> <url base de udx/bldg/>
Datos: 3D Model Project PLATEAU, MLIT, CC BY 4.0. Las fotos no van al juego: de ahi salen los colores y el dibujo de cada fachada."""
import sys, os, glob, pickle
from multiprocessing import Pool
from lxml import etree
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from zona import Z
SRC, OUT, URL = sys.argv[1:4]
LON, LAT, MX, MY = Z.LON, Z.LAT, Z.MX, Z.MY
R = 470.0
G = '{http://www.opengis.net/gml}'; A = '{http://www.opengis.net/citygml/appearance/2.0}'; B = '{http://www.opengis.net/citygml/building/2.0}'

def one(f):
    uv = {}; walls = []
    for ev, e in etree.iterparse(f, tag=[A + 'ParameterizedTexture', B + 'Building'], huge_tree=True):
        if e.tag == A + 'ParameterizedTexture':
            im = e.findtext(A + 'imageURI')
            for t in e.iter(A + 'textureCoordinates'): uv[t.get('ring').lstrip('#')] = (im, np.array(t.text.split(), np.float32).reshape(-1, 2))
        else:
            gid = e.get(G + 'id'); got = []
            for kind in ('WallSurface', 'RoofSurface'):
                for s in e.iter(B + kind):
                    for p in s.iter(G + 'Polygon'):
                        r = p.find(f'{G}exterior/{G}LinearRing')
                        if r is None: continue
                        a = np.array(r.findtext(G + 'posList').split(), float).reshape(-1, 3)
                        a = np.column_stack(((a[:, 1] - LON) * MX, (a[:, 0] - LAT) * MY, a[:, 2]))
                        if np.abs(a[:, :2]).max() > R + 60: break
                        got.append((kind[0], gid, r.get(G + 'id'), a))
            walls += got
        e.clear()
        while e.getprevious() is not None: del e.getparent()[0]
    out = [(k, g, uv[r][0], a, uv[r][1]) for k, g, r, a in walls if r in uv and len(uv[r][1]) == len(a) and np.abs(a[:, :2].mean(0)).max() < R]
    return out, len(walls)

if __name__ == '__main__':
    fs = sorted(glob.glob(SRC + '/*bldg*.gml')); res = []; tot = 0
    with Pool(4) as p:
        for o, n in p.imap(one, fs): res += o; tot += n
    pickle.dump(res, open(OUT + '/fotos.pkl', 'wb'))
    ims = sorted({r[2] for r in res if r[0] == 'W'})
    open(OUT + '/fotos.txt', 'w').write('\n'.join(URL.rstrip('/') + '/' + i for i in ims) + '\n')
    print('caras', tot, 'con foto', len(res), 'paredes', sum(r[0] == 'W' for r in res), 'edificios', len({r[1] for r in res}), 'fotos', len(ims))
