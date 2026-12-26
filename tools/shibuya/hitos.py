"""Monumentos y detalles propios de cada lugar de lugares.py, en su sitio real (metros desde el centro: x = este, z = sur).
[que es, x, z, hacia donde mira (x, z), radio que se despeja, modo]. Modo: '' suelo, 'muro' colgado de la fachada mas cercana que mira a ese lado,
'techo' sobre el edificio, 'eje' apoyado en la linea de OpenStreetMap mas cercana con esa etiqueta."""
import math
import numpy as np
from shapely.geometry import LineString, Point, Polygon, box
from shapely.ops import linemerge, unary_union

H = {
    'osaka': [['corredor', -22, -27, 0, -1, 0, 'muro'], ['cangrejo', 10, -13, 0, 1, 0, 'muro'], ['noria_oval', 92, -60, 0, 1, 0, 'muro'], ['pulpo', 62, -14, 0, 1, 0, 'muro'], ['fugu', 128, 8, 0, -1, 0, 'muro'], ['santuario', 104, 78, 0, 1, 9, '']],
    'kioto': [['pagoda_oscura', 127, 75, 0, 1, 9, ''], ['templo', -337, -79, .16, .99, 24, ''], ['puerta_chica', -411, -60, .16, .99, 8, ''], ['toriis', 430, -12, -1, 0, 5, ''], ['santuario', 330, -335, 0, 1, 9, '']],
    'sapporo': [['torre_tv', 236, -510, 0, 1, 18, ''], ['noria', -200, 34, 0, 1, 0, 'techo'], ['neon', 9, 122, 0, -1, 0, 'muro'], ['santuario', 312, 230, 0, 1, 9, '']],
    'yokohama': [['paifang', 155, 201, .29, .96, 0, ''], ['paifang', -367, 228, .55, -.83, 0, ''], ['paifang', -218, 14, .99, -.16, 0, ''], ['paifang', -187, 127, -.99, .17, 0, ''], ['paifang', -384, -88, .84, .55, 0, ''], ['paifang', 117, 75, -.99, .16, 0, ''], ['paifang', 125, -90, -.73, .68, 0, ''], ['torre_faro', 399, -82, 0, 1, 15, ''], ['templo_chino', -116, 83, -.16, -.99, 9, ''], ['templo_chino', 101, 121, .16, .99, 9, ''], ['barco', 425, -376, 0, 1, 0, 'casco']],
    'nagoya': [['torre_tv', 27, -202, 0, 1, 18, ''], ['ovalo', 140, -45, 1, 0, 30, ''], ['noria', -156, 94, 0, -1, 0, 'muro'], ['santuario', -373, 151, 0, 1, 9, '']],
    'fukuoka': [['myojin', 409, -166, -.29, .96, 17, ''], ['puerta_chica', 419, -122, -.29, .96, 8, ''], ['torii', -373, -72, -.96, .27, 0, '']],
    'hiroshima': [['domo', -220, -222, -.95, .3, 17, ''], ['arco', -315, 59, -.14, .99, 0, ''], ['llama', -299, 6, -.14, .99, 0, '']],
    'kanazawa': [['santuario', 191, -94, 0, 1, 9, ''], ['torii', 180, -72, 0, 1, 0, ''], ['santuario', -269, 39, 0, 1, 9, '']],
    'furukawa': [['templo_chico', 30, 211, 0, -1, 13, ''], ['campana', 6, 226, 0, -1, 6, '']],
    'shirakawa': [['campana', -20, 216, .63, -.78, 6, ''], ['santuario', -73, 325, 0, 1, 9, ''], ['torii', -80, 300, 0, 1, 0, ''], ['colgante', -244, 141, 0, 1, 0, 'eje', 'highway']],
    'fuji': [['pagoda', -150, -309, .35, .94, 9, ''], ['santuario', -260, -201, 0, 1, 9, ''], ['torii', -262, -170, 0, 1, 0, ''], ['mirador', -144.3, -345.9, -.41, .91, 0, '']],
    'takayama': [['puente_rojo', 0, 170, 0, 1, 0, 'eje', 'highway'], ['pagoda_chica', -450, -226, 0, 1, 8, ''], ['santuario', -109, -70, 1, 0, 8, '']],
    'ginzan': [['santuario', 88, 20, 0, -1, 8, ''], ['torii', 80, 6, 0, -1, 0, '']],
    'kinosaki': [['santuario', -267, 19, 0, 1, 9, ''], ['torii', -267, 36, 0, 1, 0, ''], ['santuario', 192, -80, 0, 1, 8, '']],
    'onomichi': [['pagoda_chica', 100, -22, .3, .95, 7, ''], ['templo_chico', -75, -63, .2, .98, 11, ''], ['torii', 98, -90, 0, 1, 0, ''], ['cable', 0, -60, 0, 1, 0, 'eje', 'aerialway'], ['campana', -53, -104, 0, 1, 5, '']],
    'otaru': [['reloj', 109, 262, 0, -1, 0, ''], ['santuario', -200, 300, 0, 1, 9, '']],
    'kamakura': [['santuario', 300, -60, 0, 1, 9, '']],
    'yotsuya': [['santuario', -89, -38, 1, 0, 9, ''], ['torii', -62, -38, 1, 0, 0, ''], ['baranda', -15, -8, 1, 0, 0, 'eje', 'steps'], ['templo_chico', 74, -60, 0, 1, 12, '']],
    'suwa': [['locomotora', -311, 143, 1, 0, 0, ''], ['santuario', -360, -177, 0, 1, 0, ''], ['torii', -350, -168, 1, 0, 0, ''], ['mirador', 408, -212, -.95, -.31, 0, '']],
    'oze': [['humedal', 0, 0, 0, 1, 0, ''], ['mirador', -120, 92, 0, -1, 0, ''], ['cartel_parque', -173, 314, 0, 1, 0, '']],
    'miyajima': [['torii_mar', -313, 22, -.62, -.78, 0, ''], ['santuario_mar', -150, 152, -.775, -.632, 60, ''], ['pagoda', -72, 44, 0, 1, 7, ''], ['ciervos', -85, 74, 0, 1, 0, ''], ['torii', -128, -12, -.6, -.8, 0, ''], ['campana', -210, 262, 0, -1, 5, '']],
    'arashiyama': [['templo', -74, -92, 1, 0, 24, ''], ['puente_madera', 288, 235, 0, 1, 0, 'eje', 'highway'], ['bambu_senda', -150, -240, 0, 1, 0, ''], ['kimonos', 327, -71, .966, .259, 0, ''], ['santuario', -30, -300, 0, 1, 8, ''], ['torii', -30, -284, 0, 1, 0, ''], ['botes_rio', 60, 232, 0, 1, 0, '']],
    'kamikochi': [['colgante', 88, 108, 0, 1, 0, 'eje', 'highway'], ['cartel_parque', 44, 192, 0, 1, 0, ''], ['monos', 150, 40, 0, 1, 0, ''], ['carpas_camping', 300, -60, 0, 1, 0, '']],
    'ine': [['botes', -86, -120, 0, 1, 0, ''], ['botes', 120, -96, 0, 1, 0, ''], ['santuario', 262, -76, 0, 1, 8, ''], ['torii', 250, -58, 0, 1, 0, '']],
    'magome': [['molino', -84, 214, 1, 0, 6, ''], ['mirador', 292, -196, .7, .7, 0, ''], ['santuario', -290, -95, 0, 1, 8, ''], ['torii', -290, -78, 0, 1, 0, '']],
    'ouchi': [['mirador', 28, -222, -.35, .94, 0, ''], ['torii', -72, 18, 1, 0, 0, ''], ['santuario', -128, -92, 1, 0, 9, ''], ['campana', 60, -190, 0, 1, 5, '']],
    'miyama': [['molino', 60, 120, 0, 1, 6, ''], ['santuario', 190, -8, 0, 1, 9, ''], ['torii', 190, 12, 0, 1, 0, ''], ['mirador', -70, -150, 0, 1, 0, '']],
}
ORILLA = {'arashiyama': ['sauce_gas', 16], 'miyajima': ['toro_mar', 11], 'osaka': ['bonbori', 7], 'kioto': ['sauce', 12], 'fukuoka': ['bonbori', 14], 'kanazawa': ['sauce_gas', 11], 'ginzan': ['gas', 9], 'kinosaki': ['sauce_gas', 9], 'otaru': ['gas', 12], 'takayama': ['sauce', 14], 'furukawa': ['', 0], 'nagoya': ['', 0]}
KOI = ('furukawa', 'kinosaki', 'takayama')
R = lambda *q: [round(float(x), 2) for x in q]


def despeja(ID):
    """Lo que tiene que quedar libre de edificios (este, norte)."""
    o = [Point(h[1], -h[2]).buffer(h[5]) for h in H.get(ID, []) if h[5]]
    if ID == 'nagoya': o.append(box(140 - 56, 45 - 22, 140 + 56, 45 + 22))
    return unary_union(o)


def vias(WAY, V):
    """Vias de tren y tranvia a la vista, unidas: [tipo, [[x, z], ...]]."""
    o = []; b = box(*V)
    for tipo, ks in (('tren', ('rail', 'light_rail', 'narrow_gauge')), ('tranvia', ('tram',))):
        q = [LineString(p) for p, t in WAY.values() if t.get('railway') in ks and len(p) > 1 and not t.get('tunnel') and (t.get('layer') or '0')[:1] in '01' and t.get('service') not in ('yard', 'crossover', 'siding', 'spur') and not (tipo == 'tren' and (t.get('layer') or '0')[:1] == '1' and LineString(p).length > 60)]
        if not q: continue
        q = [LineString(l) for l in q]; g = unary_union(q).intersection(b); g = linemerge(g) if g.geom_type == 'MultiLineString' else g
        for l in (g.geoms if hasattr(g, 'geoms') else [g]):
            if l.geom_type == 'LineString' and l.length > 40: o.append([tipo, [R(x, -y) for x, y in l.simplify(.15).coords]])
    return sorted(o, key=lambda v: -LineString(v[1]).length)


def resuelve(ID, WAY, edif, rio, pisable, V):
    """Lista final para el juego: [que es, x, z, fx, fz, alto de apoyo, ancho, linea]."""
    o = []
    for h in H.get(ID, []):
        k, x, z, fx, fz, r, modo = h[:7]; p = Point(x, -z); f = np.array([fx, -fz]); f = f / np.linalg.norm(f)
        if modo in ('muro', 'techo'):
            m = None
            for b in edif:
                if b[0].distance(p) > 34: continue
                if modo == 'techo':
                    s = b[0].distance(p) - b[1] * .2
                    if m is None or s < m[0]: c = b[0].centroid; m = (s, c.x, c.y, *f, b[1], 0)
                    continue
                c = np.array(b[0].exterior.coords); c = c if b[0].exterior.is_ccw else c[::-1]
                for a, d in zip(c, c[1:]):
                    e = d - a; n = np.linalg.norm(e)
                    if n < 5: continue
                    nn = np.array([e[1], -e[0]]) / n; al = nn @ f
                    if al < .75: continue
                    q = (a + d) / 2; s = LineString([a, d]).distance(p) - min(n, 20) * .4 - min(b[1], 30) * .5
                    if m is None or s < m[0]: m = (s, *(q + nn * .15), *nn, b[1], n)
            if m is None: print('sin fachada para', k); continue
            o.append([k, *R(m[1], -m[2], m[3], -m[4], m[5], m[6]), []]); continue
        if modo in ('eje', 'casco'):
            m = None
            for q, t in WAY.values():
                if len(q) < 2 or modo == 'eje' and h[7] not in t and t.get('highway') != h[7] or modo == 'casco' and 'ship' not in t.values(): continue
                d = LineString(q).distance(p) - (6 if k in ('colgante', 'puente_rojo') and t.get('bridge') else 0)
                if m is None or d < m[0]: m = (d, q)
            if m is None: print('sin eje para', k); continue
            q = np.array(m[1]); l = LineString(q)
            if modo == 'casco':
                c = np.array(Polygon(q).minimum_rotated_rectangle.exterior.coords); e = max((c[1] - c[0], c[2] - c[1]), key=np.linalg.norm); u = e / np.linalg.norm(e); g = Polygon(q).centroid; o.append([k, *R(g.x, -g.y, u[0], -u[1], 0, np.linalg.norm(e)), []]); continue
            if k == 'puente_rojo': l = linemerge([l]) if False else l
            o.append([k, *R(x, z, fx, fz, 0, l.length), [R(a, -b) for a, b in l.simplify(.1).coords]]); continue
        o.append([k, *R(x, z, fx, fz, 0, r), []])
    # orillas: faroles de gas, sauces o faroles de papel donde se camina junto al agua
    ko, paso = ORILLA.get(ID, ['', 0]); pts = []
    if ko:
        ba = rio.buffer(.9); lim = box(V[0] + 25, V[1] + 25, V[2] - 25, V[3] - 25); otra = 0
        for g in getattr(ba, 'geoms', [ba]):
            for an in [g.exterior, *g.interiors]:
                for s in np.arange(2, an.length, paso):
                    q = an.interpolate(s)
                    if not lim.contains(q) or not pisable.contains(q) or any(np.hypot(q.x - a[0], q.y + a[1]) < paso * .7 for a in pts): continue
                    n = np.array(an.interpolate(s + .5).coords[0]) - np.array(q.coords[0]); n /= max(np.linalg.norm(n), 1e-6); v = np.array([-n[1], n[0]]); v = v if not rio.contains(Point(q.x + v[0] * 1.4, q.y + v[1] * 1.4)) else -v
                    pts.append([*R(q.x, -q.y, v[0], -v[1]), ko if ko != 'sauce_gas' else ('sauce', 'gas')[otra % 2]]); otra += 1
    koi = []
    if ID in KOI:
        for p_, t in WAY.values():
            if t.get('waterway') in ('stream', 'canal', 'ditch', 'drain') + (('river',) if ID == 'kinosaki' else ()) and len(p_) > 1 and not t.get('tunnel'):
                l = LineString(p_).intersection(rio.buffer(-.5))
                for g in getattr(l, 'geoms', [l]):
                    if g.geom_type == 'LineString' and g.length > 14: koi.append([R(a, -b) for a, b in g.simplify(.3).coords])
    return o, pts[:260], koi
