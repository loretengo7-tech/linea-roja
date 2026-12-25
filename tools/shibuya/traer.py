"""Baja lo que hace falta para armar un lugar nuevo, a una carpeta de trabajo que NO va al repositorio:
CityGML de PLATEAU (si la ciudad lo tiene), recorte de OpenStreetMap y relieve del GSI (Instituto Geografico de Japon).
Uso: python3 -I traer.py <lugar> <lat> <lon> <carpeta> [medio lado en metros]"""
import json, math, os, subprocess, sys, time, io
import numpy as np
from PIL import Image
ID, LAT, LON, DIR = sys.argv[1], float(sys.argv[2]), float(sys.argv[3]), sys.argv[4]
R = float(sys.argv[5]) if len(sys.argv) > 5 else 560.0
MY, MX = 110950.0, 111320.0 * math.cos(math.radians(LAT))
os.makedirs(f'{DIR}/gml', exist_ok=True)
box = (LON - R / MX, LAT - R / MY, LON + R / MX, LAT + R / MY)


def baja(url, to, data=None, veces=6):
    if os.path.exists(to) and os.path.getsize(to) > 200: return True
    for k in range(veces):
        c = ['curl', '-s', '-L', '--max-time', '900', '-A', 'game-map-builder/1.0', '-o', to + '.p', '-w', '%{http_code}', url] + (['--data-urlencode', f'data={data}'] if data else [])
        r = subprocess.run(c, capture_output=True, text=True).stdout
        if r == '200' and os.path.getsize(to + '.p') > 200: os.replace(to + '.p', to); return True
        if r == '404': return False
        time.sleep(8 * (k + 1))
    print('NO BAJO', url, r); return False


# --- maqueta oficial
cat = f'{DIR}/catalogo.json'
if baja('https://api.plateauview.mlit.go.jp/datacatalog/citygml/r:%f,%f,%f,%f' % box, cat, veces=2):
    for c in json.load(open(cat)).get('cities', []):
        for k in ('bldg', 'tran', 'brid'):
            for q in c.get('files', {}).get(k, []):
                baja(q['url'], f"{DIR}/gml/{c.get('cityCode', '')}_{q['code']}_{k}.gml")
                open(f'{DIR}/urls.txt', 'a').write(q['url'] + '\n')
# --- OpenStreetMap
baja('https://api.openstreetmap.org/api/0.6/map?bbox=%f,%f,%f,%f' % box, f'{DIR}/mapa.osm')
# --- relieve: baldosas de 5 m (y de 10 m donde no hay)
def tile(la, lo, z): n = 2 ** z; return (lo + 180) / 360 * n, (1 - math.asinh(math.tan(math.radians(la))) / math.pi) / 2 * n
P = []
FAR = 9000.0 if len(sys.argv) > 6 else 0
for z, sets, rr in ((15, ('dem5a_png', 'dem5b_png', 'dem5c_png'), R + 60), (14, ('dem_png',), R + 60), (12, ('dem_png',), 9000.0)):
    x0, y1 = tile(LAT - rr / MY, LON - rr / MX, z); x1, y0 = tile(LAT + rr / MY, LON + rr / MX, z)
    for x in range(int(x0), int(x1) + 1):
        for y in range(int(y0), int(y1) + 1):
            for s in sets:
                f = f'{DIR}/dem_{z}_{s}_{x}_{y}.png'
                if not baja(f'https://cyberjapandata.gsi.go.jp/xyz/{s}/{z}/{x}/{y}.png', f, veces=3): continue
                a = np.asarray(Image.open(f).convert('RGB')).astype(int); v = a[..., 0] * 65536 + a[..., 1] * 256 + a[..., 2]
                h = np.where(v < 2 ** 23, v, v - 2 ** 24) * .01; ok = v != 2 ** 23
                j, i = np.nonzero(ok); n = 2 ** z
                lo = (x + (i + .5) / 256) / n * 360 - 180; la = np.degrees(np.arctan(np.sinh(math.pi * (1 - 2 * (y + (j + .5) / 256) / n))))
                P.append(np.column_stack(((lo - LON) * MX, (la - LAT) * MY, h[j, i], np.full(len(i), z))))
P = np.vstack(P)
near = P[P[:, 3] == 15]; mid = P[P[:, 3] == 14]; far = P[P[:, 3] == 12]
if len(near):      # los de 10 m solo donde falta el de 5
    k = set(map(tuple, np.floor(near[:, :2] / 12).astype(int))); mid = mid[[tuple(q) not in k for q in np.floor(mid[:, :2] / 12).astype(int)]]
np.save(f'{DIR}/dem.npy', np.vstack([near, mid])[:, :3]); np.save(f'{DIR}/lejos.npy', far[:, :3])
print(ID, 'relieve', len(near), len(mid), len(far), 'cotas', np.vstack([near, mid])[:, 2].min().round(1), np.vstack([near, mid])[:, 2].max().round(1), 'gml', len(os.listdir(f'{DIR}/gml')), 'osm KB', os.path.getsize(f'{DIR}/mapa.osm') // 1024 if os.path.exists(f'{DIR}/mapa.osm') else 0, flush=True)
