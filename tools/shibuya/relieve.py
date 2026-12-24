"""Etapa 1b. Relieve de PLATEAU (dem) -> dem.npy: puntos del terreno en metros locales. Solo hace falta en las zonas cuyas calles no traen altura en todos lados.
Uso: [ZONA=...] python3 -I relieve.py <carpeta con *_dem*.gml> <trabajo>"""
import sys, os, re, glob
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from zona import Z
SRC, OUT = sys.argv[1:3]
R = 760.0
lo = (Z.LAT - R / Z.MY, Z.LON - R / Z.MX); hi = (Z.LAT + R / Z.MY, Z.LON + R / Z.MX)
pat = re.compile(rb'<gml:posList>([^<]+)</gml:posList>'); out = []
for f in sorted(glob.glob(f'{SRC}/*_dem*.gml')):
    with open(f, 'rb') as h:
        rest = b''
        while True:
            b = h.read(1 << 24)
            if not b: break
            b = rest + b; k = b.rfind(b'</gml:posList>'); k = 0 if k < 0 else k + 14
            m = pat.findall(b[:k]); rest = b[k:]
            if m:
                a = np.array(b' '.join(m).split(), 'f8').reshape(-1, 3)
                a = a[(a[:, 0] > lo[0]) & (a[:, 0] < hi[0]) & (a[:, 1] > lo[1]) & (a[:, 1] < hi[1])]
                if len(a): out.append(np.unique(a, axis=0))
P = np.unique(np.vstack(out), axis=0)
P = np.column_stack(((P[:, 1] - Z.LON) * Z.MX, (P[:, 0] - Z.LAT) * Z.MY, P[:, 2]))
np.save(f'{OUT}/dem.npy', P.astype('f4')); print('puntos', len(P), P.min(0).round(1), P.max(0).round(1))
