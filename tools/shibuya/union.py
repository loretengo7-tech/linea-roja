"""Une los barrios vecinos con una avenida. La franja entre Akihabara y Shibuya la lleva Akihabara; la de Shibuya y Tokio, Tokio.
En la realidad no se tocan: el largo que falta se achica a una avenida, y donde las alturas no coinciden hay un muro de contencion.
`malla.py` llama a `mallas`; `python3 union.py <plano.json>` (despues de revisar.py) suma calles, veredas y mobiliario al plano."""
import json, math, os, sys
import numpy as np, shapely
from shapely.geometry import LineString, Point, Polygon, box
from shapely.ops import unary_union
AQUI = os.path.dirname(os.path.abspath(__file__)); RAIZ = os.path.dirname(os.path.dirname(AQUI))
OZ = {'akihabara': -360., 'shibuya': 640., 'tokio': 1640.}
ANCHO, VEREDA = 13.6, 3.4
# Todo en metros del mundo respecto de x = 3400: (x, z). `orilla`: donde termina el suelo de cada barrio
UNION = {
    'akihabara': dict(vecino='shibuya', orilla=(90., 195.), muro=146.2, liso=(46., 215.), nombre='Kyōkai-dori',
        avenida=[(-106, 79.5), (-98, 95), (-92, 110), (-90, 122), (-80, 133), (-66, 135.5), (97, 135.5), (151, 135.5), (322, 135.5), (336, 131), (343, 118), (346, 100), (347.5, 79.5)],
        cruces=[(97, 135.5), (151, 135.5)], puntas=('e_cs', 'e_ss'),
        ramas=[[(97, 135.5), (97, 150), (96.5, 172), (92, 192), (84, 201)], [(151, 135.5), (151, 170), (150.5, 203.5)]], corta=[(0, 1)],
        abre=(-128., 372.), muros=[(-128, 60, -128, 146), (372, 60, 372, 146), (55, 146, 55, 244), (163, 146, 163, 244), (-128, 147, 55, 147), (163, 147, 372, 147)], verde=box(112, 153, 138, 190)),
    'tokio': dict(vecino='shibuya', orilla=(1194., 1090.), muro=1122.6, liso=(318., 420.), nombre='Shin-Meiji-dori',
        avenida=[(76.5, 1203.5), (80, 1184), (83, 1164), (86, 1148), (96, 1137), (112, 1133), (293, 1133)],
        cruces=[(293, 1133)], puntas=('e_np', None),
        ramas=[[(293, 1133), (291, 1160), (286, 1185), (278, 1206), (271, 1224.5)], [(293, 1133), (338, 1133), (354, 1127), (363, 1113), (366.5, 1098), (366, 1088)]], corta=[(0, 0)],
        abre=(64., 377.), muros=[(64, 1122, 64, 1215), (377, 1040, 377, 1215), (64, 1122, 330, 1122), (330, 1040, 330, 1122)], verde=Polygon()),
}
# Lo que se abre en las paredes de Shibuya, y el camino del GPS de un barrio al otro
ABRE = {'shibuya': [('n', 55., 163.), ('s', 330., 377.)], 'akihabara': [('s', -128., 372.)], 'tokio': [('n', 64., 377.)]}
PUENTES = [dict(a='akihabara', b='shibuya', p=[(97, 135.5), (97, 150), (96.5, 172), (92, 192), (82, 202), (74, 212)]), dict(a='akihabara', b='shibuya', p=[(151, 135.5), (151, 170), (150.5, 203.5), (149, 222)]),
           dict(a='tokio', b='shibuya', p=[(293, 1133), (338, 1133), (354, 1127), (363, 1113), (366.5, 1098), (360, 1078), (340, 1045), (327, 1027), (314, 1010), (302, 993), (290.5, 977), (281.5, 961), (279, 953), (284, 949), (297, 944.5), (317, 933), (330, 922)])]


def curva(P, paso=2.0):
    q = np.array(P, float)
    for _ in range(3):
        a, b = q[:-1], q[1:]; m = np.empty((2 * len(a), 2)); m[::2] = a * .75 + b * .25; m[1::2] = a * .25 + b * .75; q = np.vstack([q[:1], m[1:-1], q[-1:]])
    l = LineString(q); n = max(4, int(round(l.length / paso))); return np.array([l.interpolate(i / n, normalized=True).coords[0] for i in range(n + 1)])


def formas(u):
    """Calzada, vereda y pintura, en (x, z) del mundo."""
    av = curva(u['avenida']); L = [av] + [curva(r) for r in u['ramas']]
    ls = [LineString(p) for p in L]; cz = unary_union([l.buffer(ANCHO / 2, cap_style='flat') for l in ls]); cz = cz.buffer(4).buffer(-8).buffer(4)
    cz = unary_union([cz] + [l.buffer(ANCHO / 2 - .4, cap_style='flat') for l in ls])
    ver = unary_union([l.buffer(ANCHO / 2 + VEREDA, cap_style='flat') for l in ls]).union(cz.buffer(VEREDA * .6)).buffer(3).buffer(-3).difference(cz)
    z0, z1 = sorted(u['orilla']); franja = box(-560, z0, 520, z1)
    sendas = []
    for c in u['cruces']:
        for l in ls:
            if l.distance(Point(c)) > 2: continue
            s = l.project(Point(c))
            for d in (-1, 1):
                t = s + d * (ANCHO / 2 + 5.2)
                if 0 < t < l.length:
                    p, q = l.interpolate(t), l.interpolate(t + .5); a = np.array([q.x - p.x, q.y - p.y]); a /= np.linalg.norm(a); r = np.array([-a[1], a[0]]); m = np.array([p.x, p.y])
                    if any(math.dist(m, k[0]) < 3 for k in sendas): continue
                    sendas.append((m, a, r, c, d))
    blanco, W2 = [], ANCHO / 2
    for m, a, r, c, d in sendas:
        for k in np.arange(-W2 + .7, W2 - .3, .95): o = m + r * k; blanco.append(LineString([o - a * 1.9, o + a * 1.9]).buffer(.24, cap_style='flat'))
        e = m + a * d * 3.6; blanco.append(LineString([e, e + r * (W2 - .4) * d * 1]).buffer(.2, cap_style='flat'))
    zona = unary_union([Point(c).buffer(ANCHO / 2 + 9.4) for c in u['cruces']]); amar = []
    for l in ls:
        amar += [l.buffer(.24, cap_style='flat').difference(l.buffer(.1, cap_style='flat')).difference(zona)]
        for sg in (1, -1):
            o = l.parallel_offset(3.35, 'left' if sg > 0 else 'right'); 
            for t in np.arange(2, o.length - 5, 10): blanco.append(shapely.ops.substring(o, t, t + 5).buffer(.07, cap_style='flat').difference(zona))
            o = l.parallel_offset(W2 - .35, 'left' if sg > 0 else 'right'); blanco.append(o.buffer(.07, cap_style='flat').difference(zona))
    return dict(lineas=L, calzada=cz, vereda=ver, blanco=unary_union(blanco).intersection(cz), amarillo=unary_union(amar).intersection(cz), franja=franja, sendas=sendas)


def relieve(zona, u, H, V):
    """Alarga la grilla del relieve sobre la franja: del lado de la avenida, la altura propia; pasando el muro, la del vecino."""
    r = json.load(open(f'{RAIZ}/assets/{u["vecino"]}/plano.json'))['relief']; hv = np.array(r['h']).reshape(r['ny'], r['nx']); sur = u['orilla'][1] > u['orilla'][0]
    x = V[0] + np.arange(H.shape[1]) * 8.; A = H[0] if sur else H[-1]; B = np.interp(x, r['x'] + np.arange(r['nx']) * 8., hv[-1] if sur else hv[0])
    k = 14; propia, otra = u['orilla']; largo = abs(otra - propia); tm = abs(u['muro'] - propia); rows = []
    lx = np.clip(np.minimum((x - u['liso'][0]) / 10 + .5, (u['liso'][1] - x) / 10 + .5), 0, 1)
    for i in range(1, k + 1):
        t = i * 8.; s = np.clip((t - tm) / (largo - tm), 0, 1); s = s * s * (3 - 2 * s); rows.append(A + (B - A) * (lx * s + (1 - lx) * (1. if t > tm else 0.)))
    R = np.array(rows); return (np.vstack([R[::-1], H]), V[1] - 8. * k, np.array(A), np.array(B)) if sur else (np.vstack([H, R]), V[1], np.array(A), np.array(B))


def corredor(zona):
    """Lo que tiene que quedar sin edificios, en (este, norte) del barrio."""
    g = []
    for k, u in UNION.items():
        if zona in (k, u['vecino']):
            f = formas(u); g.append(local(unary_union([f['calzada'], f['vereda']]), zona))
    return unary_union(g) if g else Polygon()


def bandas(zona):
    """Franjas del lado propio de cada limite: [(n0, n1, sentido hacia el vecino)]."""
    if zona not in OZ: return []      # las ciudades y los pueblos sueltos no tienen vecino
    o = OZ[zona]; b = []
    for lim, sur, norte in ((140., 'akihabara', 'shibuya'), (1140., 'shibuya', 'tokio')):
        if zona == sur: b.append((o - lim, o - lim + 75, -1))        # el limite queda al sur
        if zona == norte: b.append((o - lim - 75, o - lim, 1))
    return b


def ajeno(zona, x, n):
    """Lado del vecino cuyo suelo y horizonte ocupan ese punto: 'N', 'S' o ''."""
    for a, b, s in bandas(zona):
        if (n < a if s < 0 else n > b): return 'S' if s < 0 else 'N'
    return ''


def campo(zona, V, x, n):
    """Terreno lejano: None si ahi va la franja, 'N' o 'S' si se apaga cuando el vecino esta a la vista."""
    for lim, sur, norte in ((140., 'akihabara', 'shibuya'), (1140., 'shibuya', 'tokio')):
        if zona not in (sur, norte): continue
        k = sur if sur == 'akihabara' else norte; a, b = sorted(OZ[zona] - np.array(UNION[k]['orilla'])); lado = 'S' if zona == sur else 'N'
        if zona == k and a < n < b and V[0] < x < V[2]: return None
        if (n < (a if zona == k else b)) if lado == 'S' else (n > (b if zona == k else a)): return lado
    return ''


def cerca(zona, V, FARB, BASE, ht, face, glow, PAL):
    """Los edificios reales de la franja, con la misma fachada que los del barrio y negocios pintados sobre la avenida. Devuelve cuales uso."""
    co = corredor(zona); rng = np.random.default_rng(11); usados = set(); ba = bandas(zona); nt = 0
    for i, (f, h, z) in enumerate(FARB):
        pg = Polygon(f[:, :2]).buffer(0); pg = max(getattr(pg, 'geoms', [pg]), key=lambda q: q.area) if not pg.is_empty else pg
        if pg.is_empty or pg.area < 12 or h < 2.5: continue
        c = pg.centroid
        if not any(a <= c.y <= b for a, b, _ in ba) or not -300 < c.x < 500: continue      # mas lejos no se ve desde las avenidas, y molestaria en la salida de la autopista
        usados.add(i)
        if co.intersection(pg).area > 1.5: continue
        pg = shapely.geometry.polygon.orient(pg.simplify(.35)); r = np.array(pg.exterior.coords)[:-1]; g = min(float(z) - BASE, float(np.min(ht(r[:, 0], r[:, 1])))); top = max(float(z) - BASE, g) + float(h); H_ = top - g; pie = 1.2
        if any(abs(OZ[zona] - UNION[k]['muro'] - y) < 14 or abs(OZ[zona] - UNION[k]['muro'] - q) < 14 or q < OZ[zona] - UNION[k]['muro'] < y for k in UNION if zona in (k, UNION[k]['vecino']) for q, y in [(pg.bounds[1], pg.bounds[3])]): pie = 14.      # al borde del muro: que no quede en el aire
        st = 8 if h < 8.5 and co.distance(pg) > 16 else int(rng.choice([1, 2, 3, 4, 4, 2])); sd, s2, hu = rng.random(3); ac = PAL[rng.integers(len(PAL))]; at = (c.x, c.y)
        for a, b in zip(r, np.roll(r, -1, 0)):
            e = b - a; L = float(np.hypot(*e))
            if L < .3: continue
            t = e / L; n = np.array([t[1], -t[0]]); m = (a + b) / 2 + n * 9; tienda = st != 8 and co.distance(Point(m)) < 9 and L > 2.5
            Q = np.array([(*a, g - pie), (*b, g - pie), (*b, top), (*a, top)])
            if tienda:
                for k in range(max(1, int(L / 3))): glow.append((*(a + e * (k + .5) / max(1, int(L / 3)) + n * 1.2), np.array(ac) * .9 + .1, .55, 3.2))
            face('edif', at, Q, np.array([[0, 1, 2], [0, 2, 3]]), np.array([*n, 0.]), [(0, -pie), (L, -pie), (L, H_), (0, H_)], (L, H_), (*ac, .5), (sd, ((st if L > 1.6 else 7) + 16 * tienda) / 32, s2, hu)); nt += 2
        import mapbox_earcut
        ix = mapbox_earcut.triangulate_float64(r.astype(float), np.array([len(r)], np.uint32)).reshape(-1, 3); Q = np.column_stack((r, np.full(len(r), top)))
        face('edif', at, Q, ix, np.array([0, 0, 1.]), Q[:, :2], (30, H_), (*ac, .5), (sd, 7 / 32, s2, hu)); nt += len(ix)
    print('edificios de la franja', len(usados), 'triangulos', nt); return usados


def murales(zona, H, V):
    """Afiches gigantes sobre el muro de contencion: [(punto, t, n, z, ancho, alto)] en el barrio duenio."""
    if zona not in UNION: return []
    u = UNION[zona]; o = OZ[zona]; _, _, A, B = relieve(zona, u, H, V); sur = u['orilla'][1] > u['orilla'][0]; ym = o - u['muro']; past = -1. if sur else 1.; out = []
    x = V[0] + np.arange(len(A)) * 8.; co = corredor(zona)
    for c in np.arange(u['abre'][0] + 9, u['abre'][1] - 9, 12.):
        if min(abs(c - q) for q in u['liso']) < 13 or u['liso'][0] < c < u['liso'][1]: continue
        a, b = float(np.interp(c, x, A)), float(np.interp(c, x, B)); n = np.array([0., -past if b > a else past]); alto = abs(b - a)
        p = np.array([c, ym]) + n * .22
        if alto < 5.2 or co.distance(Point(p)) > 12: continue
        h = min(alto - 1.8, 7.2); out.append((p, np.array([-n[1], n[0]]), n, min(a, b) + 1. + h / 2, h * 512 / 480, h))
    return out


def piso(zona, suelo, H, V):
    """Suelo de la franja: {celda: (vertices, tipo, normales)} y triangulos de choque."""
    if zona not in UNION: return {}
    u = UNION[zona]; f = formas(u); r = relieve(zona, u, H, V); sur = u['orilla'][1] > u['orilla'][0]; L = lambda g: local(g, zona); o = OZ[zona]
    x = V[0] + np.arange(H.shape[1]) * 8.; lx = np.clip(np.minimum((x - u['liso'][0]) / 10 + .5, (u['liso'][1] - x) / 10 + .5), 0, 1); propia, otra = u['orilla']; largo, tm = abs(otra - propia), abs(u['muro'] - propia)
    def filas(alta):
        R = []
        for i in range(0, 15):
            s = np.clip((i * 8. - tm) / (largo - tm), 0, 1); s = s * s * (3 - 2 * s); R.append(r[2] + (r[3] - r[2]) * (lx * s + (1 - lx) * alta))
        R = np.array(R); return R[::-1] if sur else R
    y0 = V[1] - 112. if sur else V[3]; G0 = suelo.V; suelo.V = (V[0], y0, V[0] + 8 * (H.shape[1] - 1), y0 + 112.); GR = [filas(0.), filas(1.)]
    ym = o - u['muro']; z0, z1 = o - max(u['orilla']), o - min(u['orilla']); fr = box(V[0], z0 - .15, V[2], z1 + .15); baja = (box(-999, ym, 999, 9999) if sur else box(-999, -9999, 999, ym)).intersection(fr); alta = fr.difference(baja)
    cz, ve, vd = L(f['calzada']), L(f['vereda']), L(u['verde']) if not u['verde'].is_empty else Polygon(); lots = fr.difference(unary_union([cz, ve, vd])); out = {}
    capas = [(cz, 0, 0.), (ve, 2, .14), (lots, 3, .10), (vd, 14, .10), (L(f['blanco']), 7, .012), (L(f['amarillo']), 8, .012)]
    nx = int((V[2] - V[0]) / 120 + .999)
    for cx in range(nx):
        a = V[0] + cx * 120; cell = box(a, y0, a + 120, y0 + 120); m = suelo.Mesh()
        for Hk, zona_ in ((GR[0], baja), (GR[1], alta)):
            for g, k, dy in capas:
                for q in suelo.parts(g.intersection(zona_).intersection(cell)):
                    if q.area > .02: suelo.drape(Hk, m, q, k, dy, a, y0)
            for g, dy in ((ve, .14), (lots, .10)):      # cordones
                for q in suelo.parts(g.intersection(zona_).intersection(cell)):
                    for rg in [q.exterior, *q.interiors]:
                        s = np.array(rg.segmentize(4.).coords)
                        for A1, B1 in zip(s[:-1], s[1:]):
                            e = B1 - A1; ln = np.hypot(*e)
                            if ln < .03: continue
                            N1 = np.array([e[1], -e[0]]) / ln * (1 if rg.is_ccw else -1) * (1 if rg is q.exterior else -1)
                            if not cz.contains(Point((A1 + B1) / 2 + N1 * .12)): continue
                            za, zb = float(suelo.height(Hk, *A1)), float(suelo.height(Hk, *B1)); q4 = np.array([(*A1, za - .06), (*B1, zb - .06), (*B1, zb + dy), (*A1, za + dy)])
                            if (q4[1] - q4[0])[:2] @ np.array([-N1[1], N1[0]]) < 0: q4 = q4[[1, 0, 3, 2]]
                            m.v.append(q4[[0, 1, 2, 0, 2, 3]]); m.c.append(np.full(6, 6)); m.n.append(np.tile([*N1, 0], (6, 1)))
        for xa in np.arange(a, min(a + 120, V[2]), 4.):      # muro de contencion, con su remate
            xb = xa + 4.; e_ = .02 if sur else -.02
            ha, hb, ka, kb = (float(suelo.height(GR[j], q, ym)) for j in (0, 1) for q in (xa, xb))
            if max(abs(ka - ha), abs(kb - hb)) < .12: continue
            sube = ka + kb > ha + hb; ny = (1. if sur else -1.) * (1 if sube else -1); N1 = np.array([0, ny]); re = .9 if abs(ka - ha) > 1.2 else .1
            lo, hi = ((ha, hb), (ka, kb)) if sube else ((ka, kb), (ha, hb))
            for y, n1, w4 in ((ym, ny, ((xa, lo[0] - .5), (xb, lo[1] - .5), (xb, hi[1] + re), (xa, hi[0] + re))), (ym - ny * .4, -ny, ((xa, hi[0] - .3), (xb, hi[1] - .3), (xb, hi[1] + re), (xa, hi[0] + re)))):
                q4 = np.array([(px, y, pz) for px, pz in w4])
                if (q4[1] - q4[0])[0] * -n1 < 0: q4 = q4[[1, 0, 3, 2]]
                m.v.append(q4[[0, 1, 2, 0, 2, 3]]); m.c.append(np.full(6, 13)); m.n.append(np.tile([0, n1, 0.], (6, 1)))
            q4 = np.array([(xa, ym, hi[0] + re), (xb, ym, hi[1] + re), (xb, ym - ny * .4, hi[1] + re), (xa, ym - ny * .4, hi[0] + re)]); q4 = q4 if np.cross(q4[1] - q4[0], q4[2] - q4[0])[2] > 0 else q4[::-1]
            m.v.append(q4[[0, 1, 2, 0, 2, 3]]); m.c.append(np.full(6, 13)); m.n.append(np.tile([0, 0, 1.], (6, 1)))
        if m.v: out[(40 + cx, 0 if sur else 1)] = (np.vstack(m.v), np.concatenate(m.c), np.vstack(m.n))
    suelo.V = G0; suelo.TRI.clear(); print('franja', zona, 'triangulos', sum(len(v[0]) // 3 for v in out.values())); return out


def local(g, zona): return shapely.transform(g, lambda c: np.column_stack((c[:, 0], OZ[zona] - c[:, 1])))


def sumar(zona, J):
    """Calles, veredas y mobiliario de la union, siempre al final de cada lista."""
    o = OZ[zona]; J['abre'] = [list(a) for a in ABRE[zona]]
    if zona not in UNION: return
    u = UNION[zona]; f = formas(u); r = J['relief']; V = (r['x'], r['n'], r['x'] + 8 * (r['nx'] - 1), r['n'] + 8 * (r['ny'] - 1))
    H, n0, A_, B_ = relieve(zona, u, np.array(r['h'], float).reshape(r['ny'], r['nx']), V); r['n'], r['ny'], r['h'] = float(n0), H.shape[0], [round(float(q), 2) for q in H.ravel()]
    x = V[0] + np.arange(H.shape[1]) * 8.; lx = np.clip(np.minimum((x - u['liso'][0]) / 10 + .5, (u['liso'][1] - x) / 10 + .5), 0, 1)      # escalon del muro: ahi no se promedia lo de abajo con lo de arriba
    r['salto'] = dict(n=round(o - u['muro'], 2), lado=-1 if u['orilla'][1] > u['orilla'][0] else 1, d=[round(float(q), 2) for q in (1 - lx) * (B_ - A_)])
    names = J['names']; N = J['nodes']; R = lambda v: round(float(v), 2)
    for e in J['edges']:      # los nombres de calle se buscan por el nombre de las puntas: se fijan antes de renombrarlas
        for p in u['puntas']:
            if p and p in (names[e['a']], names[e['b']]): e['nn'] = f"{names[e['a']]}-{names[e['b']]}"
    pi = [names.index(p) if p else None for p in u['puntas']]
    for i in pi:
        if i is not None: names[i] = 'u' + names[i][1:]
    def nodo(x, z, nm): N.append([R(x), R(z - o)]); names.append(nm); return len(N) - 1
    ck = [nodo(*c, f'K{i}') for i, c in enumerate(u['cruces'])]
    def tramo(P, a, b, main, ini, fin):
        J['edges'].append(dict(a=a, b=b, p=[[R(x), R(z - o)] for x, z in P], w=ANCHO, main=main, ini=ini, fin=fin, lanes=2, lw=3.2, l=[R(ANCHO / 2)] * len(P), r=[R(ANCHO / 2)] * len(P), med=0, n=u['nombre'])); return len(J['edges']) - 1
    P = curva(u['avenida']); cor = [0] + [int(np.argmin(np.hypot(*(P - c).T))) for c in u['cruces']]; ids = [pi[0]] + ck; FIN = ANCHO / 2 + 9.5
    if pi[1] is not None: cor.append(len(P) - 1); ids.append(pi[1])
    por = {}
    for i in range(len(cor) - 1):
        if cor[i + 1] - cor[i] < 3: continue
        q = LineString(P[cor[i]:cor[i + 1] + 1]); m = max(4, int(round(q.length / 2))); q = [q.interpolate(k / m, normalized=True).coords[0] for k in range(m + 1)]
        e = tramo(q, ids[i], ids[i + 1], True, FIN if ids[i] in ck else 0., FIN if ids[i + 1] in ck else 0.); por.setdefault(ids[i], []).append((e, 1, q[0], q[4])); por.setdefault(ids[i + 1], []).append((e, 0, q[-1], q[-5]))
    for k, ram in enumerate(u['ramas']):
        a = ck[int(np.argmin([math.dist(ram[0], c) for c in u['cruces']]))]; q = curva(ram); z = q[-1]
        d = [math.dist((z[0], z[1] - o), n) for n in N]; b = int(np.argmin(d)); suelto = d[b] > 4
        if suelto: b = nodo(z[0], z[1], f'u_{k}')
        e = tramo(q, a, b, not suelto, FIN, 0. if suelto else 14.); por.setdefault(a, []).append((e, 1, q[0], q[4]))
    pr = J['props']; cz, ver = f['calzada'], f['vereda']; fr = f['franja'].buffer(1.5)      # afuera de la franja ya hay vereda propia
    sendas = []
    for m, a, rr, c, d in f['sendas']:
        n = ck[u['cruces'].index(c)]; p, q = m - rr * (ANCHO / 2 + 1.2), m + rr * (ANCHO / 2 + 1.2); sendas.append((len(J['cross']), p, q)); J['cross'].append([R(p[0]), R(p[1] - o), R(q[0]), R(q[1] - o), 4.0, n, J['cross'][0][6]])
        for (e, s, near, back) in por[n]:      # semaforo a la izquierda del que llega
            w = np.array(back) - np.array(near); w /= np.linalg.norm(w)
            if w @ (a * d) > .9:
                h = -w; iz = np.array([h[1], -h[0]]); at = m + w * -.2 + iz * (ANCHO / 2 + .9); J['signals'].append([R(at[0]), R(at[1] - o), round(math.atan2(w[1], w[0]), 3), n, e * 2 + (1 if s == 0 else 0), 5.0])
    # Veredas: dos filas de puntos por lado, atadas a las que ya estaban
    ped = J['ped']; k0 = len(ped) // 2; old = np.array(ped, float).reshape(-1, 2); pts, ed = [], []
    for off in (ANCHO / 2 + 1.1, ANCHO / 2 + 2.4):
        for l in f['lineas']:
            for sg in ('left', 'right'):
                g = LineString(l).parallel_offset(off, sg)
                if g.geom_type != 'LineString': continue
                last = None
                for t in np.arange(1, g.length, 5.0):
                    p = g.interpolate(t)
                    if not ver.buffer(.1).contains(p) or not fr.contains(p): last = None; continue
                    pts.append((p.x, p.y - o)); i = k0 + len(pts) - 1
                    if last is not None: ed.append((last, i, -1))
                    last = i
    A = np.array(pts); C = []
    for ci, p, q in sendas:
        for s in (p, q): pts.append((s[0], s[1] - o))
        ed.append((k0 + len(pts) - 2, k0 + len(pts) - 1, ci)); C += [len(pts) - 2, len(pts) - 1]
    A = np.array(pts); cr = shapely.transform(cz, lambda c: c - [0, o]).buffer(-.4); shapely.prepare(cr)
    def libre(a, b): return not cr.intersects(LineString([a, b]))
    for i in range(len(A)):      # entre filas, en las esquinas y con las sendas
        d = np.hypot(*(A - A[i]).T); 
        for j in np.argsort(d)[1:6]:
            if j > i and d[j] < (7 if i in C or j in C else 5.5) and libre(A[i], A[j]): ed.append((k0 + i, k0 + int(j), -1))
        q = np.hypot(*(old - A[i]).T); j = int(np.argmin(q))
        if q[j] < 9 and libre(A[i], old[j]): ed.append((k0 + i, j, -1))
    J['ped'] = ped + [R(v) for p in pts for v in p]; J['pedw'] += '1' * len(pts); J['pede'] += [int(v) for e in ed for v in e]
    # Mobiliario
    malo = unary_union([LineString([p, q]).buffer(3.6) for _, p, q in sendas] + [Point(c).buffer(ANCHO / 2 + 4) for c in u['cruces']]); ok = lambda p, m=.25: fr.contains(p) and ver.buffer(-m).contains(p) and not malo.contains(p); n_ = {}
    def prop(k, p, a, s=1.0): pr.setdefault(k, []).extend([R(p.x), R(p.y - o), round(a, 3), round(s, 2)]); n_[k] = n_.get(k, 0) + 1
    rng = np.random.default_rng(7)
    for l in f['lineas']:
        ln = LineString(l)
        for sg in ('left', 'right'):
            g = ln.parallel_offset(ANCHO / 2 + .55, sg); g = g if g.geom_type == 'LineString' else max(g.geoms, key=lambda q: q.length); w = 0
            for t in np.arange(3, g.length - 2, 2.0):
                p = g.interpolate(t); q = ln.interpolate(ln.project(p)); a = math.atan2(q.y - p.y, q.x - p.x); w += 1; h = w + (6 if sg == 'left' else 0)
                if not ok(p): continue
                if h % 13 == 0: prop('lamp', p, a)
                elif h % 13 in (4, 9): prop('tree', p, rng.uniform(0, 6.28), rng.uniform(.75, 1.0))
                elif h % 13 not in (12, 1, 6): prop('rail', p, a)
        # maquinas expendedoras, de a dos o tres, al fondo de la vereda
        for sg, t0 in (('left', 14.), ('right', 31.)):
            g = ln.parallel_offset(ANCHO / 2 + VEREDA - .55, sg); g = g if g.geom_type == 'LineString' else max(g.geoms, key=lambda q: q.length)
            for t in np.arange(t0, g.length - 8, 46.):
                gr = [g.interpolate(t + k * 1.12) for k in range(2 + int(rng.integers(2)))]
                if not all(ok(p, .3) for p in gr): continue
                for p in gr: q = ln.interpolate(ln.project(p)); J['vend'].append([R(p.x), R(p.y - o), round(math.atan2(q.y - p.y, q.x - p.x), 3), int(rng.integers(3))]); n_['vend'] = n_.get('vend', 0) + 1
    if not u['verde'].is_empty:
        x0, z0, x1, z1 = u['verde'].bounds
        for i in range(14):
            p = Point(rng.uniform(x0 + 2, x1 - 2), rng.uniform(z0 + 2, z1 - 2)); prop('arbol', p, rng.uniform(0, 6.28), rng.uniform(.8, 1.15))
    J['faroles_union'] = n_.get('lamp', 0)
    J['mas'] = [[R(u['abre'][0]), R(min(u['orilla'][0], u['muro']) - 30 - o), R(u['abre'][1]), R(max(u['orilla'][0], u['muro']) + 30 - o)]] + ([[45., R(140 - o), 175., R(200 - o)]] if zona == 'akihabara' else [[325., R(1085 - o), 380., R(1130 - o)]])
    J['muros'] = [[R(a), R(b - o), R(c), R(d - o)] for a, b, c, d in u['muros']]
    J['puentes'] = [dict(a=p['a'], b=p['b'], p=[[R(x), R(z - o)] for x, z in p['p']]) for p in PUENTES if p['a'] == zona]
    print('union', zona, 'cruces', len(ck), 'sendas', len(sendas), 'puntos de vereda', len(pts), 'objetos', n_)


if __name__ == '__main__':
    p = sys.argv[1]; J = json.load(open(p)); sumar(os.environ['ZONA'], J); json.dump(J, open(p, 'w'), ensure_ascii=False, separators=(',', ':'))
