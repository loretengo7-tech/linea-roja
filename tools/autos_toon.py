#!/usr/bin/env python3
"""Deportivos japoneses de dibujo plano, a partir de los modelos toon de LePointBAT en Sketchfab (CC BY, creditos en LICENCIAS.md).
Uso: python3 tools/autos_toon.py CARPETA   (CARPETA/<clave>/m.glb ; hace falta bpy) ; despues python3 tools/car_cabins.py
Los modelos no traen textura: cada material es un color. Se arma un atlas de casilleros, se aligera la malla (una version para manejar y otra
para el transito) y se saca el interior original: la cabina es la misma que la de los demas autos. Nombres inventados, sin marcas."""
import os, sys, json, math
import numpy as np, bpy
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), 'estilo'))
import autos_anime as A
from leer_glb import leer
SRC = sys.argv[1] + '/'; LIM = (9000, 3000); LIMR = (620, 150)      # caras de carroceria y de cada rueda: de cerca y en el transito
# clave: id, (nombre, marca, anio, texto, pintura, kW, kg, km/h, 0-100, traccion, agarre, freno, largo)
AUTOS = {
 'ae': ('hachi_86', ('Hachi 86', 'Kitano', 1986, 'Liviano, de tracción trasera y con faros que se levantan. Dicen que uno igual reparte tofu en la montaña.', '#F2F2EE', 96, 940, 190, 8.3, 0, 1.0, 9.8, 4.20)),
 'evo': ('raijin_vi', ('Raijin VI', 'Hoshi', 1999, 'Sedán de rally para la calle: turbo, tracción integral y alerón enorme.', '#D8DCE2', 206, 1360, 245, 4.8, 1, 1.12, 11.0, 4.35)),
 'supra': ('ryu_mk4', ('Ryū 4', 'Kitano', 1996, 'Gran turismo de seis cilindros. Le sobra motor en cualquier recta.', '#C8201C', 240, 1510, 270, 5.0, 0, 1.08, 10.8, 4.52)),
 'nsx': ('kaze_ns', ('Kaze NS', 'Tsubame', 1992, 'Motor central y carrocería de aluminio: el samurái de los superdeportivos.', '#B0161A', 206, 1350, 270, 5.2, 0, 1.12, 11.2, 4.43)),
 'r34': ('oni_r', ('Oni R', 'Kurogane', 1999, 'Biturbo y tracción integral que piensa sola. La leyenda de la autopista de la bahía.', '#2A56C8', 206, 1540, 255, 4.9, 1, 1.12, 11.2, 4.60)),
 's13': ('sakura_s', ('Sakura S', 'Kurogane', 1990, 'La cupé preferida para derrapar: liviana, noble y barata de arreglar.', '#E890A8', 129, 1180, 225, 7.2, 0, 1.0, 10.0, 4.47)),
 's2k': ('tsubame_2000', ('Tsubame 2000', 'Tsubame', 2001, 'Dos asientos y un motor que canta hasta las nueve mil vueltas.', '#2450A8', 184, 1240, 241, 6.0, 0, 1.08, 10.6, 4.14)),
 'rx7': ('rota_7', ('Rota 7', 'Akane', 1995, 'Motor rotativo biturbo en una carrocería de gota de agua.', '#F0B81E', 206, 1270, 250, 5.1, 0, 1.10, 10.8, 4.29)),
 'z350': ('zeta_35', ('Zeta 35', 'Kurogane', 2004, 'Cupé musculosa de seis cilindros, fácil de querer.', '#E8742A', 206, 1450, 250, 5.7, 0, 1.06, 10.5, 4.31)),
 'miata': ('hana_5', ('Hana 5', 'Akane', 1993, 'Chiquito, descapotable y feliz en cada curva.', '#D83A3A', 85, 960, 185, 8.6, 0, 1.02, 10.0, 3.95)),
 'savanna': ('savia_7', ('Savia 7', 'Akane', 1984, 'Cupé clásica de motor rotativo y faros escamoteables.', '#7CB8A8', 100, 1010, 195, 8.4, 0, .98, 9.6, 4.32)),
 'impreza': ('fuji_22', ('Fuji 22', 'Subarashi', 1998, 'Dos puertas anchas nacidas en el barro de los rallys. Hicieron muy pocas.', '#2038A0', 206, 1270, 248, 4.7, 1, 1.12, 11.0, 4.37)),
 'hiace': ('hakobu_van', ('Hakobu', 'Kitano', 2013, 'La furgoneta que mueve a medio Japón.', '#EEF0EE', 100, 1750, 165, 13.5, 0, .92, 8.8, 4.70))}
A.FICHA = {i: f for i, f in AUTOS.values()}
RUEDA = ('Rims', 'Tire', 'Disk', 'Caliper', 'Calipers', 'rubber', 'wheel', 'hubcaps')
COD = {'Windows': 1, 'window': 1, 'White_Lights': 2, 'White_Light': 2, 'headlight': 2, 'Red_Lights': 3, 'Red_Light': 3, 'brake_lights': 3, 'tail_light_glass': 3, 'third_brake_light_glass': 3, 'Orange_Lights': 4, 'indicator_light': 4}
FUERA = ('Interior', 'glass', 'glass_with_squares', 'tail_light_glass_white', 'BADGE_CHROME', 'reverse_lights')


def liviana(V, T, M, tope):
    """Une vertices, aligera hasta `tope` caras y devuelve (V, N, T, material) con las normales partidas en los cantos."""
    k, inv = np.unique(np.round(V / np.ptp(V, 0).max(), 4), axis=0, return_inverse=True); p = np.zeros((len(k), 3)); p[inv.ravel()] = V; F = inv.ravel()[T]; ok = (F[:, 0] != F[:, 1]) & (F[:, 1] != F[:, 2]) & (F[:, 0] != F[:, 2]); F, M = F[ok], M[ok]
    me = bpy.data.meshes.new('m'); me.from_pydata(p.tolist(), [], F.tolist()); [me.materials.append(bpy.data.materials.new(str(i))) for i in range(int(M.max()) + 1)]; me.polygons.foreach_set('material_index', M.astype('i4')); me.update()
    o = bpy.data.objects.new('m', me); bpy.context.scene.collection.objects.link(o)
    if len(F) > tope: d = o.modifiers.new('d', 'DECIMATE'); d.ratio = tope / len(F)
    e = o.evaluated_get(bpy.context.evaluated_depsgraph_get()); r = bpy.data.meshes.new_from_object(e); r.polygons.foreach_set('use_smooth', np.ones(len(r.polygons), bool)); r.set_sharp_from_angle(angle=math.radians(38)); r.calc_loop_triangles()
    lt = np.zeros(len(r.loop_triangles) * 3, 'i4'); r.loop_triangles.foreach_get('loops', lt); vi = np.zeros(len(r.loops), 'i4'); r.loops.foreach_get('vertex_index', vi); co = np.zeros(len(r.vertices) * 3); r.vertices.foreach_get('co', co)
    no = np.zeros(len(r.loops) * 3); r.corner_normals.foreach_get('vector', no); mi = np.zeros(len(r.loop_triangles), 'i4'); r.loop_triangles.foreach_get('material_index', mi)
    V2, N2 = co.reshape(-1, 3)[vi[lt]], no.reshape(-1, 3)[lt]; bpy.data.objects.remove(o); return V2, N2, np.arange(len(lt)).reshape(-1, 3), np.repeat(mi, 3)


for clave, (id, ficha) in AUTOS.items():
    if len(sys.argv) > 2 and id not in sys.argv[2:]: continue
    P, _, _, j = leer(SRC + clave + '/m.glb'); mats = j['materials']; nom = [m['name'].split('.')[0] for m in mats]
    lin = [np.array((m.get('pbrMetallicRoughness', {}).get('baseColorFactor') or [1, 1, 1, 1])[:3]) for m in mats]
    PINT = [i for i, n in enumerate(nom) if n in ('Paint', 'base')]; VID = [i for i, n in enumerate(nom) if COD.get(n) == 1]
    todoV = np.concatenate([p[2] for p in P]); T_, M_, n = [], [], 0
    if np.ptp(todoV[:, 0]) > np.ptp(todoV[:, 2]): todoV = np.c_[-todoV[:, 2], todoV[:, 1], todoV[:, 0]]      # venia mirando de costado
    for p in P: T_.append(p[5] + n); M_.append(np.full(len(p[5]), p[1])); n += len(p[2])
    T, M = np.concatenate(T_), np.concatenate(M_); keep = ~np.isin(M, [i for i, q in enumerate(nom) if q in FUERA]); T, M = T[keep], M[keep]; c = todoV[T].mean(1); alto = todoV[T[np.isin(M, VID)]][..., 1].max(); baja = c[:, 1] < alto * 1.16; T, M, c = T[baja], M[baja], c[baja]      # sin la antena
    # las cuatro ruedas: cilindros alrededor de las llantas
    disco = 'Disk' in nom; ri = np.isin(M, [i for i, q in enumerate(nom) if q in (('Disk',) if disco else ('Rims', 'wheel'))]); f1, f2 = (2.35, 2.9) if disco else (1.62, 2.1); zc = (c[ri][:, 2].min() + c[ri][:, 2].max()) / 2; xc = (c[:, 0].min() + c[:, 0].max()) / 2; W = []; es = np.zeros(len(T), bool)
    for a in (0, 1):
        for b in (0, 1):
            m = ri & ((c[:, 2] > zc) == b) & ((c[:, 0] > xc) == a); q = todoV[T[m]].reshape(-1, 3); lo, hi = q.min(0), q.max(0); ce = (lo + hi) / 2; rr = np.ptp(q[:, 1]) / 2
            otro = np.isin(M, [i for i, z in enumerate(nom) if z in RUEDA]) if 'Tire' in nom or 'rubber' in nom else np.isin(M, [i for i, z in enumerate(nom) if z in RUEDA + ('Black',)])
            d = np.hypot(c[:, 1] - ce[1], c[:, 2] - ce[2]) < rr * f1; d &= (np.linalg.norm(todoV[T] - ce, axis=2)[:, :].max(1) < rr * f2); d &= otro & ((c[:, 0] > xc) == a)
            W.append(d); es |= d
    es |= np.isin(M, [i for i, z in enumerate(nom) if z in RUEDA]) & (c[:, 1] < alto * .55); body = ~es      # los espejos a veces usan el color de la llanta
    # atlas: casilleros de color de 32 px; la patente ocupa dos
    at = np.zeros((128, 192, 4)); uvs = {}
    for i, q in enumerate(nom):
        x, y = i % 4, i // 4; col = np.sqrt(np.clip(lin[i], 0, 1)); alfa = 0.
        if i in PINT: col, alfa = np.full(3, .94), 1.
        elif COD.get(q) == 2: col = np.array([1., .98, .94])
        elif COD.get(q) == 3: col = np.array([.86, .06, .07])
        elif COD.get(q) == 4: col = np.array([1., .55, .12])
        elif q in ('Chrome', 'chrome', 'Rims', 'hubcaps', 'Mirrors', 'Mirror', 'Exhaust'): col = np.maximum(col, .5)
        elif q in ('Tire', 'Black', 'rubber', 'SecondPaint', 'secondary', 'bottom_black'): col = np.array([.13, .13, .155])
        elif 'Plate' in q: col = np.array([.94, .95, .92])
        if id == 'fuji_22' and q == 'Rims': col = np.array([.86, .68, .30])
        at[y * 32:y * 32 + 32, x * 32:x * 32 + 32] = [*col, alfa]; uvs[i] = np.array([(x * 32 + 16) / 128, (y * 32 + 16) / 128])
    def parte(sel, tope, rueda=False):
        """-> V, N, UV, T, codigo"""
        g = sel & ~np.isin(M, VID); v, n_, t, m = liviana(todoV, T[g], M[g], tope); s = sel & np.isin(M, VID)
        if s.any(): v2, n2, t2, m2 = liviana(todoV, T[s], M[s], 10 ** 6); t = np.concatenate([t, t2 + len(v)]); v, n_, m = np.concatenate([v, v2]), np.concatenate([n_, n2]), np.concatenate([m, m2])
        u = np.array([uvs[i] for i in m]); cd = np.array([COD.get(nom[i], 0) for i in m])
        if rueda: u = u * [2 / 3, 1]
        return v, n_, u, t, cd
    B, R = parte(body, LIM[0]), [parte(w, LIMR[0], True)[:4] for w in W]; B2, R2 = parte(body, LIM[1]), [parte(w, LIMR[1], True)[:4] for w in W]
    bl = np.isin(M, [i for i, q in enumerate(nom) if COD.get(q) == 2]) & body; ru = 0 if c[bl][:, 2].mean() < zc else 180
    A.hacer(id, B[:4], R, at, ru, np.zeros((4, 4)), cod=B[4], lejos=(B2[:4], R2, B2[4]))
A.save(A.ROOT + 'tools/models/fuente/traffic_toon.glb', A.nodos); json.dump(A.info, open(A.ROOT + 'assets/models/traffic.json', 'w'), default=float)
