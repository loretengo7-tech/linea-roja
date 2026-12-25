#!/usr/bin/env python3
"""Autos comunes japoneses para el transito, a partir de modelos de Sketchfab (creditos en LICENCIAS.md).
Uso: python3 -I tools/autos_anime.py CARPETA   (CARPETA/<nombre>/m.glb: trafico, move, carry, toei) ; despues python3 tools/car_cabins.py
Deja vehicles/<id>/{model.glb,atlas.png,vehicle.tres}, tools/models/fuente/traffic_anime.glb y las medidas en traffic.json.
Atlas: dos tercios carroceria, un tercio rueda (arriba). RGB = color; alfa = pintura (ahi RGB es el tono). Todo aplanado: lineas y manchas de color, sin foto."""
import sys, json, struct, io, os, re, math
import numpy as np
from PIL import Image, ImageFilter, ImageDraw
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), 'estilo'))
from leer_glb import leer as leer_, CT, NC
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + '/'; SRC = sys.argv[1] + '/'


def leer(p): P, im, tex, _ = leer_(p); return P, [i.convert('RGB') for i in im], lambda m: tex(m).convert('RGB')


def comps(V, T):
    k = np.unique(np.round(V / np.ptp(V, 0).max(), 4), axis=0, return_inverse=True)[1].ravel(); L = np.arange(k.max() + 1); F = k[T]
    while True:
        m = L[F].min(1); Z = L.copy()
        for c in range(3): np.minimum.at(Z, F[:, c], m)
        Z = Z[Z]
        if (Z == L).all(): return L[F[:, 0]]
        L = Z


def hsv(a): return np.asarray(Image.fromarray(np.uint8(np.clip(a, 0, 1) * 255)).convert('HSV'), float) / 255


def patente(a, r, kei=False):
    """Patente inventada (los numeros no se leen): placa clara con borde y barras."""
    x0, y0, x1, y1 = r; s = 8; w, h = (x1 - x0) * s, (y1 - y0) * s; im = Image.new('RGB', (w, h), (236, 196, 40) if kei else (238, 240, 236)); d = ImageDraw.Draw(im); c = (30, 30, 34) if kei else (28, 96, 62)
    if w > h:
        for i in range(4): d.rectangle((w * (.24 + i * .17), h * .22, w * (.33 + i * .17), h * .62), fill=c)
        d.rectangle((w * .30, h * .75, w * .70, h * .88), fill=c)
    else:
        for i in range(4): d.rectangle((w * .22, h * (.24 + i * .17), w * .62, h * (.33 + i * .17)), fill=c)
        d.rectangle((w * .75, h * .30, w * .88, h * .70), fill=c)
    a[y0:y1, x0:x1] = np.asarray(im.resize((x1 - x0, y1 - y0), Image.LANCZOS), float) / 255


def tapar(im, rects):
    """Borra marcas y textos: rellena con el color que mas se repite en el borde del recorte."""
    a = np.array(im)
    for x0, y0, x1, y1 in rects:
        b = np.concatenate([a[y0, x0:x1], a[y1 - 1, x0:x1], a[y0:y1, x0], a[y0:y1, x1 - 1]]); u, n = np.unique(b // 12, axis=0, return_counts=True); a[y0:y1, x0:x1] = np.median(b[(b // 12 == u[n.argmax()]).all(1)], 0)
    return Image.fromarray(a)


def aplanar(im, es_pintura, placas=(), emblemas=(), kei=False, piso=.30):
    """-> RGBA: pintura en gris (alfa 1) con las lineas de las puertas; el resto en manchas planas."""
    a = np.asarray(im, float) / 255; soft = np.asarray(im.filter(ImageFilter.MedianFilter(5)), float) / 255
    H, S, V = (hsv(soft)[..., k] for k in range(3)); m = es_pintura(H, S, V).astype(float)
    for x0, y0, x1, y1 in emblemas: m[y0:y1, x0:x1] = 1
    m = np.asarray(Image.fromarray(np.uint8(m * 255)).filter(ImageFilter.MedianFilter(5)), float) / 255
    fondo = a.max(-1) < .02; ex = np.asarray(Image.fromarray(np.uint8(m * 255)).filter(ImageFilter.MaxFilter(7)), float) / 255; borde = fondo & (ex > .5) & (m < .5); m = np.where(borde, 1, m)      # la pintura se estira sobre el fondo negro: sin esto asoman puntitos en las uniones
    lum = a.max(-1); big = np.asarray(Image.fromarray(np.uint8(np.where(m > .5, soft.max(-1), np.median(soft.max(-1)[m > .5])) * 255)).filter(ImageFilter.GaussianBlur(9)), float) / 255
    line = np.clip((lum / np.maximum(big, .05) - .62) / .22, 0, 1); shade = .94 * (piso + (1 - piso) * line)      # solo quedan las lineas oscuras del dibujo
    shade[borde] = .94
    for x0, y0, x1, y1 in emblemas: shade[y0:y1, x0:x1] = .94
    q = np.clip(np.round(soft * 7) / 7 * .7 + soft * .3, 0, 1); rgb = np.where((m > .5)[..., None], shade[..., None], q)
    for r in placas: patente(rgb, r, kei); m[r[1]:r[3], r[0]:r[2]] = 0
    return np.dstack([rgb, m])


def save(p, nodes):
    B = bytearray(); j = dict(asset=dict(version='2.0'), scene=0, scenes=[dict(nodes=[])], nodes=[], meshes=[], materials=[], accessors=[], bufferViews=[]); mats = {}
    def put(a, kind, ct, target):
        a = np.ascontiguousarray(a, CT[ct])
        while len(B) % 4: B.append(0)
        j['bufferViews'].append(dict(buffer=0, byteOffset=len(B), byteLength=a.nbytes, target=target)); B.extend(a.tobytes()); d = dict(bufferView=len(j['bufferViews']) - 1, componentType=ct, count=a.size // NC[kind], type=kind)
        if kind == 'VEC3' and target == 34962: d['min'] = a.min(0).tolist(); d['max'] = a.max(0).tolist()
        j['accessors'].append(d); return len(j['accessors']) - 1
    for name, prims in nodes.items():
        ps = []
        for m, V, N, U, C, T in prims:
            if not len(T): continue
            q = np.concatenate([np.round(V * 5e3), np.round(N * 60), np.round(U * 8e3), C[:, None]], 1).astype(np.int64); u = np.unique(T); m_ = np.full(len(V), -1); m_[u] = np.arange(len(u)); _, f, inv = np.unique(q[u], axis=0, return_index=True, return_inverse=True); V, N, U, C, T = V[u][f], N[u][f], U[u][f], C[u][f], inv.ravel()[m_[T]]
            if m not in mats: mats[m] = len(j['materials']); j['materials'].append(dict(name=m))
            at = dict(POSITION=put(V, 'VEC3', 5126, 34962), NORMAL=put(N, 'VEC3', 5126, 34962), TEXCOORD_0=put(U, 'VEC2', 5126, 34962), TEXCOORD_1=put(np.c_[C, C * 0], 'VEC2', 5126, 34962)); ps.append(dict(attributes=at, indices=put(T.ravel(), 'SCALAR', 5125, 34963), material=mats[m], mode=4))
        j['meshes'].append(dict(name=name, primitives=ps)); j['nodes'].append(dict(name=name, mesh=len(j['meshes']) - 1)); j['scenes'][0]['nodes'].append(len(j['nodes']) - 1)
    while len(B) % 4: B.append(0)
    j['buffers'] = [dict(byteLength=len(B))]; h = json.dumps(j, separators=(',', ':')).encode(); h += b' ' * (-len(h) % 4); os.makedirs(os.path.dirname(p), exist_ok=True)
    open(p, 'wb').write(b'glTF' + struct.pack('<II', 2, 28 + len(h) + len(B)) + struct.pack('<I', len(h)) + b'JSON' + h + struct.pack('<I', len(B)) + b'BIN\0' + bytes(B))


# id: nombre, marca, anio, texto, pintura, kW, kg, km/h, 0-100, traccion, agarre, freno, largo, voz grave
FICHA = {
 'akane_hatch': ('Akane 3', 'Hoshi', 2036, 'Compacto deportivo japonés: dobla lindo y gasta poco.', '#C8283C', 110, 1290, 205, 8.6, 2, 1.0, 9.8, 4.46),
 'mori_mini': ('Mori 2', 'Hoshi', 2034, 'Chiquito y simpático: entra en cualquier callecita.', '#7CC98A', 75, 1030, 178, 10.9, 2, .97, 9.4, 3.92),
 'sora_hatch': ('Sora', 'Kitano', 2037, 'El auto de media Tokio: cómodo, silencioso y durable.', '#5E9CC4', 103, 1250, 204, 8.9, 2, .99, 9.7, 4.28),
 'kumo_hatch': ('Kumo', 'Kitano', 2035, 'Cinco puertas para la familia, con buen baúl.', '#E6E8EC', 98, 1280, 195, 9.8, 2, .97, 9.5, 4.31),
 'tsuki_coupe': ('Tsuki C', 'Hoshi', 2039, 'Cupé elegante de tracción trasera para salir de noche.', '#2B2F42', 225, 1540, 250, 5.4, 0, 1.06, 10.6, 4.64),
 'koto_kei': ('Koto', 'Mame', 2033, 'Kei car cuadradito: más grande por dentro que por fuera.', '#F2C6CF', 47, 830, 142, 15.8, 2, .92, 8.8, 3.395),
 'hako_kei': ('Hako', 'Mame', 2029, 'Camioncito kei de reparto, con lona. Los hay en cada mercado de Japón.', '#F1F2EE', 37, 700, 120, 19.5, 0, .88, 8.2, 3.395),
 'patrulla': ('Patrulla', 'Kitano', 2035, 'Patrullero de la policía de la ciudad. No debería estar en tus manos.', '#F2F4F6', 190, 1650, 235, 7.0, 0, 1.08, 11.0, 4.72),
 'miyako_bus': ('Miyako', 'Kitano', 2032, 'Colectivo urbano de piso bajo.', '#1E9A5A', 185, 9800, 95, 24.0, 0, .82, 7.0, 10.5)}
info = json.load(open(ROOT + 'assets/models/traffic.json')); TPL = open(ROOT + 'vehicles/volta_ev/vehicle.tres').read(); nodos = {}


def hacer(id, cuerpo, ruedas, atlas, ry, vidrio, alto_vidrio=.55, base=512, cod=None, lejos=None):
    """cuerpo: (V, N, UV, T); ruedas: 4 de lo mismo, sin orden; ry: giro para que la trompa quede hacia -Z.
    cod: codigo de pieza por vertice (1 vidrio, 2 faro, 3 stop, 4 giro) para los modelos sin textura; lejos: (cuerpo, ruedas, cod) livianos para el transito."""
    nom, marca, anio, txt, col, kw, kg, top, z100, drive, grip, brake, largo = FICHA[id]
    c, s = round(math.cos(math.radians(ry))), round(math.sin(math.radians(ry))); R = np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]], float)
    todo = [cuerpo] + ruedas; todo = [(V @ R.T, N @ R.T, U, T) for V, N, U, T in todo]; bv = todo[0][0][np.unique(todo[0][3])]
    k = largo / np.ptp(bv[:, 2]); low = min(w[0][np.unique(w[3])][:, 1].min() for w in todo[1:]); cen = np.array([(bv[:, 0].min() + bv[:, 0].max()) / 2, low, (bv[:, 2].min() + bv[:, 2].max()) / 2]); todo = [((V - cen) * k, N, U, T) for V, N, U, T in todo]
    V, N, U, T = todo[0]; W = todo[1:]; ce = [(w[0][np.unique(w[3])].min(0) + w[0][np.unique(w[3])].max(0)) / 2 for w in W]; ra = [np.ptp(w[0][np.unique(w[3])][:, 1]) / 2 for w in W]
    W = [W[i] for i in sorted(range(4), key=lambda i: (ce[i][2] > 0, ce[i][0] > 0))]; ce = [(w[0][np.unique(w[3])].min(0) + w[0][np.unique(w[3])].max(0)) / 2 for w in W]; ra = [np.ptp(w[0][np.unique(w[3])][:, 1]) / 2 for w in W]
    im = Image.fromarray(np.uint8(np.clip(atlas, 0, 1) * 255), 'RGBA')
    # vidrios: triangulos de arriba que en la textura son vidrio
    H = V[np.unique(T)][:, 1].max(); b = np.random.RandomState(1).dirichlet((1, 1, 1), 24); q = np.einsum('bk,tkc->tbc', b, U[T]); px = vidrio[np.clip((q[..., 1] % 1 * vidrio.shape[0]).astype(int), 0, vidrio.shape[0] - 1), np.clip((q[..., 0] % 1 * vidrio.shape[1]).astype(int), 0, vidrio.shape[1] - 1)].mean(1)
    m3 = V[T].mean(1); G = (px > .5) & (m3[:, 1] > H * alto_vidrio) & (abs(m3[:, 0]) < np.percentile(np.abs(bv[:, 0] - cen[0]) * k, 92) * .97)      # los espejos no son ventanas
    if id == 'miyako_bus': G &= m3[:, 2] < -largo / 2 + .55      # solo el parabrisas: las otras ventanas van pintadas
    sc = lambda U: np.c_[np.clip(U[:, 0], .002, .998) * 2 / 3, np.clip(U[:, 1], .002, .998)]; Z = np.zeros(len(V)) if cod is None else cod.astype(float); ub = sc(U)
    if cod is not None: G = cod[T[:, 0]] == 1; Z = np.where(Z == 1, 0, Z)
    f = ROOT + f'vehicles/{id}/'; os.makedirs(f, exist_ok=True); im.save(f + 'atlas.png', optimize=True)
    model = {'body': [('LR_pack', V, N, ub, Z, T[~G]), ('LR_glass', V, N, ub, Z + 1, T[G])]}
    for t, w in zip(('fl', 'fr', 'rl', 'rr'), W): model['wheel_' + t] = [('LR_pack', w[0], w[1], w[2], np.zeros(len(w[0])), w[3])]
    save(f + 'model.glb', model)
    AV, AN, AU, AC, AT = [], [], [], [], []; n = 0
    for v, nn, u, cc, t in [(V, N, ub, Z, T[~G]), (V, N, ub, Z + 1, T[G])] + [(w[0], w[1], w[2], np.zeros(len(w[0])), w[3]) for w in W]: AV.append(v); AN.append(nn); AU.append(u); AC.append(cc); AT.append(t + n); n += len(v)
    if lejos:
        (v_, n_, u_, t_), rs, cd = lejos; mv = lambda x: (x @ R.T - cen) * k; g_ = cd[t_[:, 0]] == 1; AV, AN, AU, AC, AT = [], [], [], [], []; n = 0
        rs = [(mv(w[0]), w[1] @ R.T, w[2], w[3]) for w in rs]; rs = sorted(rs, key=lambda w: (w[0][w[3]].mean((0, 1))[2] > 0, w[0][w[3]].mean((0, 1))[0] > 0))
        for v, nn, u, cc, t in [(mv(v_), n_ @ R.T, sc(u_), np.zeros(len(v_)), t_[~g_]), (mv(v_), n_ @ R.T, sc(u_), np.ones(len(v_)), t_[g_])] + [(w[0], w[1], w[2], np.zeros(len(w[0])), w[3]) for w in rs]: AV.append(v); AN.append(nn); AU.append(u); AC.append(cc); AT.append(t + n); n += len(v)
    nodos[id + '_T'] = [('W_pack_' + id, *map(np.concatenate, (AV, AN, AU, AC, AT)))]
    L, An = float(np.ptp(V[np.unique(T)][:, 2])), float(np.percentile(np.abs(V[np.unique(T)][:, 0]), 92) * 2); rr = ra[2]; y1 = L / 2; mt = top * 1.02 / 3.6
    info[id] = dict(L=L, W=An, H=float(H), r=float(ra[0]), wheels=[[float(x) for x in c] for c in ce], pack=True, color=True)
    c3 = [int(col[i:i + 2], 16) / 255 for i in (1, 3, 5)]
    D = dict(id=f'"{id}"', model_path=f'"res://vehicles/{id}/model.glb"', category='"work"' if id in ('miyako_bus', 'hako_kei') else '"civil"', half_track_f=f'{abs(ce[0][0]):.3f}', half_track_r=f'{abs(ce[2][0]):.3f}', axle_f=f'{ce[0][2]:.3f}', axle_r=f'{ce[2][2]:.3f}', radius_f=f'{ra[0]:.3f}', radius_r=f'{rr:.3f}', size=f'Vector3({An:.2f}, {H:.2f}, {L:.2f})',
             display_name=f'"{nom}"', brand=f'"{marca}"', year=anio, description=f'"{txt}"', default_paint='Color(%.4f, %.4f, %.4f, 1)' % tuple(c3), default_metallic=.2, default_gloss=.7, mass=kg, cg_height=f'{min(.36 * H, 1.0):.2f}', weight_front=.6 if drive == 2 else .52, power_kw=kw, power_rpm=6000, torque_nm=round(kw * 1.62), torque_rpm=3200, idle_rpm=800, redline=6600,
             gears='PackedFloat32Array(3.6, 2.1, 1.45, 1.1, 0.86, 0.7)', final_drive=f'{6500 * 2 * math.pi / 60 * rr / mt / .7:.3f}', shift_time=.18, top_speed_kmh=top, zero_to_100=z100, drive=drive, grip=grip, brake_decel=brake, spring_hz=1.6, damping=.6, suspension_travel=.15, anti_roll=.5, max_steer_deg=40 if L < 5 else 46, downforce=.2,
             engine_voice='"i6"', engine_pitch=1.0 if L > 5 else 1.3 if kw < 60 else 1.1, cockpit_camera=f'Vector3(-0.36, {H * .79:.2f}, 0.1)', hood_camera=f'Vector3(0, {H * .8:.2f}, {-(y1 * .55):.2f})', bumper_camera=f'Vector3(0, 0.6, {-(y1 + .08):.2f})', has_interior='false', headlights=f'Vector3({An * .38:.2f}, {H * .45:.2f}, {-(y1 - .03):.2f})', exhausts=f'PackedVector3Array(-0.4, 0.28, {y1 - .05:.2f})')
    t = TPL
    for a, v in D.items(): t, n = re.subn(rf'(?m)^{a} = .*$', lambda m: f'{a} = {v}', t); t = t if n else t.rstrip() + f'\n{a} = {v}\n'
    open(f + 'vehicle.tres', 'w').write(t); print('OK %-12s L%.2f W%.2f H%.2f r%.2f caras %d vidrio %d ruedas %d' % (id, L, An, H, ra[0], len(T), G.sum(), sum(len(w[3]) for w in W)))


def hoja(cuerpo, rueda, base):
    A = np.zeros((base, base * 3 // 2, 4)); A[:, :base] = np.dstack([np.asarray(Image.fromarray(np.uint8(np.clip(cuerpo[..., k], 0, 1) * 255)).resize((base, base), Image.LANCZOS), float) / 255 for k in range(4)])
    h = base // 2; A[:h, base:, :3] = np.asarray(rueda.resize((h, h), Image.LANCZOS), float) / 255; return A


def rueda_uv(w, rect):      # el recorte de textura de la rueda pasa al tercio derecho del atlas
    V, N, U, T = w; x0, y0, x1, y1 = rect; return V, N, np.c_[2 / 3 + .003 + np.clip((U[:, 0] - x0) / (x1 - x0), 0, 1) * (1 / 3 - .006), .003 + np.clip((U[:, 1] - y0) / (y1 - y0), 0, 1) * .494], T


def llanta(im):
    a = np.asarray(im.filter(ImageFilter.MedianFilter(3)), float) / 255; l = a.max(-1); l = np.where(l > .42, .70, np.where(l > .22, .38, .09)); return Image.fromarray(np.uint8(np.dstack([l, l, l * 1.04]).clip(0, 1) * 255)).filter(ImageFilter.GaussianBlur(.6))


def rect_de(ws): u = np.concatenate([w[2][np.unique(w[3])] for w in ws]); return (*u.min(0), *u.max(0))



def principal():
    global P, imgs, tex
    # ---- cinco compactos (JUSTGAME)
    P, imgs, tex = leer(SRC + 'trafico/m.glb')
    claro = lambda H, S, V: (S < .22) & (V > .40)
    DEF = {'Car_1': ('tsuki_coupe', claro, [(378, 227, 432, 243), (373, 298, 427, 312)], [(398, 246, 412, 260), (85, 134, 100, 149)]),
           'Car_2': ('sora_hatch', lambda H, S, V: (H > .50) & (H < .64) & (S > .18) & (V > .20), [(467, 132, 480, 190), (470, 354, 484, 412)], [(440, 153, 462, 172), (424, 376, 438, 392)]),
           'Car_3': ('kumo_hatch', lambda H, S, V: ((S < .20) & (V > .42)) | ((H > .55) & (H < .68) & (S < .32) & (V > .24) & (V < .6)), [(74, 388, 134, 402), (468, 184, 482, 238)], [(94, 443, 112, 458), (76, 236, 92, 246)]),
           'Car_4': ('mori_mini', lambda H, S, V: (H > .22) & (H < .45) & (S > .10) & (V > .22), [(438, 70, 458, 104)], [(204, 340, 230, 350), (470, 238, 482, 250), (98, 300, 119, 324)]),
           'Car_5': ('akane_hatch', lambda H, S, V: ((H > .92) | (H < .03)) & (S > .42) & (V > .24), [(338, 132, 370, 148)], [(346, 152, 364, 168)])}
    for n, (id, pin, pl, em) in DEF.items():
        i = next(i for i, p in enumerate(P) if p[0].startswith(n + '_')); name, m, V, N, U, T = P[i]; R = []
        for q in P[i + 1:i + 3]:
            x = q[2][:, 2] - q[2][:, 2].mean(); side = x[q[5]].mean(1) > 0; R += [(q[2], q[3], q[4], q[5][side]), (q[2], q[3], q[4], q[5][~side])]
        im = tex(m); U = U % 1.0; r = rect_de(R); wi = imgs[1]; w, h = wi.size
        ru = wi.crop((int(r[0] * w), int(r[1] * h), int(math.ceil(r[2] * w)), int(math.ceil(r[3] * h)))); R = [rueda_uv(q, r) for q in R]; im = tapar(im, {'Car_5': [(449, 148, 467, 170)]}.get(n, [])); a = np.asarray(im.filter(ImageFilter.MedianFilter(5)), float) / 255
        hacer(id, (V, N, U, T), R, hoja(aplanar(im, pin, pl, em), llanta(ru), 512), -90, (a.max(-1) < .20).astype(float))
    # ---- kei cuadradito (NNXST): la textura pinta vidrios con gris oscuro
    P, imgs, tex = leer(SRC + 'move/m.glb'); _, m, V, N, U, T = P[0]; C = comps(V, T); U = U % 1.0; R = []; keep = np.ones(len(T), bool)
    for k in np.unique(C):
        q = V[T[C == k]].reshape(-1, 3); s = np.ptp(q, 0)
        if abs(s[1] - s[2]) < .01 and .4 < s[1] < .7: R.append((V, N, U, T[C == k])); keep[C == k] = False
    r = rect_de(R); im = tex(m); w, h = im.size; ru = im.crop((int(r[0] * w), int(r[1] * h), int(r[2] * w), int(r[3] * h))); a = np.asarray(im, float) / 255; vid = (abs(a.max(-1) - .235) < .035) & (np.ptp(a, axis=-1) < .02)
    at = aplanar(im, lambda H, S, V: (S < .05) & (V > .965), [(int(.815 * w), int(.51 * h), int(.99 * w), int(.60 * h))], [(0, int(.265 * h), int(.62 * w), int(.51 * h)), (int(.26 * w), int(.10 * h) + 9, int(.51 * w), int(.24 * h))], True)
    hacer('koto_kei', (V, N, U, T[keep]), [rueda_uv(q, r) for q in R], hoja(at, llanta(ru), 512), 180, vid.astype(float))
    # ---- camioncito kei con lona (alwayshasbean)
    P, imgs, tex = leer(SRC + 'carry/m.glb'); _, m, V, N, U, T = P[0]; C = comps(V, T); U = U % 1.0; R = []; keep = np.ones(len(T), bool)
    for k in np.unique(C):
        q = V[T[C == k]].reshape(-1, 3); s = np.ptp(q, 0)
        if abs(s[1] - s[2]) < .02 and 1. < s[1] < 1.4: R.append((V, N, U, T[C == k])); keep[C == k] = False
    r = rect_de(R); im = imgs[0]; w, h = im.size; ru = im.crop((int(r[0] * w), int(r[1] * h), int(r[2] * w), int(r[3] * h))); br = np.asarray(imgs[1].convert('L').resize((w, h)), float) / 255; V01 = np.asarray(im.convert('L'), float) / 255
    at = aplanar(im, lambda H, S, V: (S < .22) & (V > .36), [(int(.325 * w), int(.02 * h), int(.445 * w), int(.185 * h))], [(int(.865 * w), int(.46 * h), int(.905 * w), int(.53 * h))], True)
    yy, xx = np.mgrid[0:h, 0:w]; lona = (xx < .47 * w) & (yy > .43 * h) & (yy < .80 * h) & (at[..., 3] > .5); at[lona, 3] = 0; at[lona, :3] = at[lona, :3] * [.42, .60, .74]      # lona celeste
    hacer('hako_kei', (V, N, U, T[keep]), [rueda_uv(q, r) for q in R], hoja(at, llanta(ru), 512), 180, ((br > .62) & (V01 < .30)).astype(float))
    # ---- colectivo (Toei Bus): la franja naranja toma la pintura
    P, imgs, tex = leer(SRC + 'toei/m.glb'); _, m, V, N, U, T = P[0]; C = comps(V, T); U = U % 1.0; R = {}; keep = np.ones(len(T), bool)
    for k in np.unique(C):
        q = V[T[C == k]].reshape(-1, 3); s = np.ptp(q, 0); c = (q.min(0) + q.max(0)) / 2
        if abs(s[0] - s[1]) < 1 and 90 < s[0] < 110: R.setdefault((c[0] > 0, c[2] > -50), []).append(T[C == k]); keep[C == k] = False
    R = [(V, N, U, np.concatenate(t)) for t in R.values()]; r = rect_de(R); im = imgs[0]; w, h = im.size; ru = im.crop((int(r[0] * w), int(r[1] * h), int(r[2] * w), int(r[3] * h))); vi = np.asarray(imgs[1].convert('RGB').resize((w, h)), float) / 255
    im = tapar(im, [(int(x * w / 1024), int(y * h / 1024), int(X * w / 1024), int(Y * h / 1024)) for x, y, X, Y in ((146, 593, 236, 613), (170, 614, 210, 644), (434, 685, 522, 707), (496, 645, 556, 669), (526, 90, 650, 114), (392, 352, 484, 376), (120, 114, 266, 138), (706, 378, 896, 404))])
    at = aplanar(im, lambda H, S, V: (H > .30) & (H < .45) & (S > .6) & (V > .35), [], []); e = (slice(int(.86 * h), int(.985 * h)), slice(int(.27 * w), int(.45 * w))); at[e] = [.82, .77, .74, 0]
    hacer('miyako_bus', (V, N, U, T[keep]), [rueda_uv(q, r) for q in R], hoja(at, ru, 1024), -90, ((vi[..., 0] > .8) & (vi[..., 1] < .3)).astype(float), .35)
    # ---- patrullero (julian.minblocks): sin la marca del auto ni el escudo real; las letras son inventadas
    P, imgs, tex = leer(SRC + 'poli2/m.glb'); g = lambda *n: [p for p in P if p[0].startswith(n)]
    def junta(L):
        o = [[], [], [], []]; n = 0
        for p in L:
            for k, i in enumerate((2, 3, 4)): o[k].append(p[i])
            o[3].append(p[5] + n); n += len(p[2])
        return tuple(map(np.concatenate, o))
    im = imgs[0].convert('RGB'); d = ImageDraw.Draw(im); w, h = im.size
    from PIL import ImageFont, ImageOps
    fj = '/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc'
    def letra(x0, y0, x1, y1, t, fondo, tinta, k):
        d.rectangle((x0, y0, x1, y1), fill=fondo); q = Image.new('RGB', (x1 - x0, y1 - y0), fondo); ImageDraw.Draw(q).text((q.width / 2, q.height / 2), t, font=ImageFont.truetype(fj, k), fill=tinta, anchor='mm'); im.paste(ImageOps.flip(q), (x0, y0))
    N_, B_ = (0, 0, 0), (255, 255, 255)
    for x in (80, 690): d.rectangle((x, 400, x + 250, 429), fill=N_); d.rectangle((x, 430, x + 250, 462), fill=B_); letra(x + 20, 432, x + 230, 462, '星 見 警 察', B_, (24, 28, 60), 26); letra(x + 40, 403, x + 210, 428, 'POLICE', N_, B_, 20)
    d.rectangle((270, 8, 335, 66), fill=N_); letra(836, 790, 972, 822, '星見警察', B_, (24, 28, 60), 28)
    a = np.asarray(im, float) / 255; vid = (np.abs(a - .25).max(-1) < .03).astype(float); at = np.dstack([a * .97, np.zeros((h, w))]); R = [junta(g(n)) for n in ('Cylinder.003', 'Cylinder.006', 'Cylinder.010', 'Cylinder.011')]; C = junta(g('Vert.005', 'Vert.001', 'Cube.001'))
    C = (C[0], C[1], C[2] % 1.0, C[3]); R = [(v, n, u % 1.0, t) for v, n, u, t in R]; r = rect_de(R); ru = im.crop((int(r[0] * w), int(r[1] * h), int(r[2] * w) + 1, int(r[3] * h) + 1))
    hacer('patrulla', C, [rueda_uv(q, r) for q in R], hoja(at, ru, 512), 0, vid, .5)
    save(ROOT + 'tools/models/fuente/traffic_anime.glb', nodos); json.dump(info, open(ROOT + 'assets/models/traffic.json', 'w'), default=float)


if __name__ == '__main__': principal()
