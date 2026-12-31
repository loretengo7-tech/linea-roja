#!/usr/bin/env python3
"""Autos del transito y cabinas. Lee tools/models/fuente/traffic{,_pack}.glb y deja:
  assets/models/traffic_cars.glb   una malla por auto: todo lo opaco con cabina (asientos, tablero, volante) y los vidrios aparte.
                                   el segundo UV lleva el numero de rueda (1..4): giran en la placa, con los ejes en el material
  assets/models/cabinas.glb        solo la cabina de cada auto, para los modelos que maneja el jugador
  assets/models/traffic.json       + seat (asiento del conductor), eye (ojos) y scale
Uso: python3 tools/car_cabins.py"""
import json, os, struct
import numpy as np
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..') + '/'
CT = {5121: 'u1', 5123: '<u2', 5125: '<u4', 5126: '<f4'}; NC = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}
norm = lambda a: a / np.maximum(np.linalg.norm(a, axis=-1, keepdims=True), 1e-9)


def load(p):
    b = open(p, 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20 + n]); B = b[28 + n:]
    def acc(i):
        a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; c = NC[a['type']]; dt = np.dtype(CT[a['componentType']])
        r = np.frombuffer(B, dt, a['count'] * c, v.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, c)
        return r / np.iinfo(dt).max if a.get('normalized') else r
    out = {}
    for nd in j['nodes']:
        if 'mesh' in nd:
            q = j['meshes'][nd['mesh']]['primitives'][0]
            out[nd['name']] = ({k: acc(i).astype(float) for k, i in q['attributes'].items()}, acc(q['indices']).reshape(-1, 3).astype(int))
    return out


def save(p, nodes):
    """nodes: {nombre: [(material, {atributo: datos}, indices)]}"""
    B = bytearray(); j = dict(asset=dict(version='2.0'), scene=0, scenes=[dict(nodes=[])], nodes=[], meshes=[], materials=[], accessors=[], bufferViews=[])
    mats = {}
    def put(a, kind, ct, target):
        a = np.ascontiguousarray(a, CT[ct]); 
        while len(B) % 4: B.append(0)
        j['bufferViews'].append(dict(buffer=0, byteOffset=len(B), byteLength=a.nbytes, target=target)); B.extend(a.tobytes())
        d = dict(bufferView=len(j['bufferViews']) - 1, componentType=ct, count=a.size // NC[kind], type=kind)
        if kind == 'VEC3' and target == 34962: d['min'] = a.min(0).tolist(); d['max'] = a.max(0).tolist()
        j['accessors'].append(d); return len(j['accessors']) - 1
    for name, prims in nodes.items():
        ps = []
        for m, at, ix in prims:
            if m not in mats: mats[m] = len(j['materials']); j['materials'].append(dict(name=m))
            ps.append(dict(attributes={k: put(v, {2: 'VEC2', 3: 'VEC3', 4: 'VEC4'}[v.shape[1]], 5126, 34962) for k, v in at.items()}, indices=put(ix.ravel(), 'SCALAR', 5125, 34963), material=mats[m], mode=4))
        j['meshes'].append(dict(name=name, primitives=ps)); j['nodes'].append(dict(name=name, mesh=len(j['meshes']) - 1)); j['scenes'][0]['nodes'].append(len(j['nodes']) - 1)
    while len(B) % 4: B.append(0)
    j['buffers'] = [dict(byteLength=len(B))]; h = json.dumps(j, separators=(',', ':')).encode(); h += b' ' * (-len(h) % 4)
    open(p, 'wb').write(b'glTF' + struct.pack('<II', 2, 28 + len(h) + len(B)) + struct.pack('<I', len(h)) + b'JSON' + h + struct.pack('<I', len(B)) + b'BIN\0' + bytes(B))


def weld(at, ix):
    """Une los vertices repetidos."""
    q = np.concatenate([np.round(v * {'POSITION': 5e3, 'NORMAL': 60, 'COLOR_0': 250}.get(k, 4e3)) for k, v in at.items()], 1).astype(np.int64)
    _, first, inv = np.unique(q, axis=0, return_index=True, return_inverse=True); return {k: v[first] for k, v in at.items()}, inv.ravel()[ix]


class Geo:
    """Triangulos sueltos con normal y color (gris, calidez)."""
    def __init__(self): self.v, self.n, self.c = [], [], []
    def tri(self, a, b, c, col, n=None):
        a, b, c = map(np.asarray, (a, b, c)); k = norm(np.cross(b - a, c - a)) if n is None else None
        self.v += [a, b, c]; self.n += [k] * 3 if n is None else list(n); self.c += [col] * 3
    def quad(self, a, b, c, d, col, n=None): self.tri(a, b, c, col, None if n is None else n[:3]); self.tri(a, c, d, col, None if n is None else [n[0], n[2], n[3]])
    def cushion(self, size, at, col, tilt=0., ch=.28, taper=(1., 1.)):
        """Bloque con cantos redondeados: 44 triangulos con normales suaves."""
        s = np.array(size) / 2; c = min(s) * ch * 2; t = np.radians(tilt); M = np.array([[1, 0, 0], [0, np.cos(t), -np.sin(t)], [0, np.sin(t), np.cos(t)]])
        def P(sx, sy, sz, ax):
            q = np.array([sx * (s[0] - (0 if ax == 0 else c)), sy * (s[1] - (0 if ax == 1 else c)), sz * (s[2] - (0 if ax == 2 else c))]); k = np.interp(q[1], [-s[1], s[1]], taper); q[0] *= k
            return M @ q + at
        N = lambda sx, sy, sz, ax: M @ norm(np.array([sx * (2.2 if ax == 0 else .5), sy * (2.2 if ax == 1 else .5), sz * (2.2 if ax == 2 else .5)]))
        def f(pts):
            p = [P(*q) for q in pts]; n = [N(*q) for q in pts]
            if np.dot(np.cross(p[1] - p[0], p[2] - p[0]), sum(n)) < 0: p, n = p[::-1], n[::-1]
            for i in range(1, len(p) - 1): self.tri(p[0], p[i], p[i + 1], col, [n[0], n[i], n[i + 1]])
        for a in range(3):
            b, d = (a + 1) % 3, (a + 2) % 3
            for sg in (-1, 1):
                q = []
                for u, w in ((-1, -1), (1, -1), (1, 1), (-1, 1)): k = [0, 0, 0]; k[a], k[b], k[d] = sg, u, w; q.append((*k, a))
                f(q)
            for u in (-1, 1):
                for w in (-1, 1):
                    k = lambda e, ax: tuple({d: e, a: u, b: w}[i] for i in range(3)) + (ax,)
                    f([k(-1, a), k(1, a), k(1, b), k(-1, b)])
        for sx in (-1, 1):
            for sy in (-1, 1):
                for sz in (-1, 1): f([(sx, sy, sz, 0), (sx, sy, sz, 1), (sx, sy, sz, 2)])
    def ring(self, c, r, th, tilt, col, n=14):
        t = np.radians(tilt); M = np.array([[1, 0, 0], [0, np.cos(t), -np.sin(t)], [0, np.sin(t), np.cos(t)]])
        P = lambda i, k: (M @ np.array([np.cos(i * 2 * np.pi / n) * (r + th * np.cos(k * 2 * np.pi / 4)), np.sin(i * 2 * np.pi / n) * (r + th * np.cos(k * 2 * np.pi / 4)), th * np.sin(k * 2 * np.pi / 4)]) + c)
        for i in range(n):
            for k in range(4): self.quad(P(i, k), P(i + 1, k), P(i + 1, k + 1), P(i, k + 1), col)
        for a in (0, 180, 270):   # rayos
            d = np.radians(a); e = np.array([np.cos(d), np.sin(d), 0]); o = np.array([-np.sin(d), np.cos(d), 0]) * .018; q = [M @ x + c for x in (o, e * r + o, e * r - o, -o)]; self.quad(*q, col); self.quad(*q[::-1], col)
    def arrays(self): return np.array(self.v), np.array(self.n), np.array(self.c, float)


# gris del tapizado, calidez, gris de los paneles de puerta
BAR = np.random.RandomState(2).dirichlet((1, 1, 1), 12)
SEATS = {'akane_hatch': (.10, .2, .10), 'mori_mini': (.40, .5, .24), 'patrulla': (.20, .8, .10), 'sora_hatch': (.34, .4, .22), 'kumo_hatch': (.20, .1, .16), 'tsuki_coupe': (.36, .95, .10), 'koto_kei': (.48, .6, .34), 'hako_kei': (.12, 0, .16), 'miyako_bus': (.20, .1, .2),
         'hachi_86': (.14, .3, .10), 'raijin_vi': (.16, 0, .10), 'ryu_mk4': (.30, .9, .10), 'kaze_ns': (.10, 0, .07), 'oni_r': (.13, 0, .09), 'sakura_s': (.36, .4, .12), 'tsubame_2000': (.34, 1., .08), 'rota_7': (.12, 0, .08),
         'zeta_35': (.34, .8, .10), 'hana_5': (.30, .8, .10), 'savia_7': (.34, .7, .16), 'fuji_22': (.18, 0, .10), 'hakobu_van': (.24, .1, .18), 'aurora_sedan': (.30, .75, .22), 'aurora_wagon': (.10, 0, .16), 'brisa_hatch': (.12, 0, .10), 'centella_coupe': (.30, .95, .08), 'duna_4x4': (.14, .3, .12), 'kodiak_suv': (.42, .65, .20), 'nido_van': (.26, .2, .22), 'nimbo_hatch': (.13, 0, .12),
         'pampa_pickup': (.24, .8, .14), 'rayo_gt': (.06, 0, .05), 'taxi_neo': (.09, 0, .12), 'volta_ev': (.62, .1, .30), 'halcon_82': (.28, .9, .10), 'cargo_van': (.10, 0, .12), 'titan_truck': (.12, .2, .14), 'metro_bus': (.10, 0, .1)}
info = json.load(open(R + 'assets/models/traffic.json')); cars, cabs = {}, {}
own, pack = load(R + 'tools/models/fuente/traffic.glb'), load(R + 'tools/models/fuente/traffic_pack.glb')
if os.path.exists(R + 'tools/models/fuente/traffic_anime.glb'): pack.update(load(R + 'tools/models/fuente/traffic_anime.glb'))
if os.path.exists(R + 'tools/models/fuente/traffic_toon.glb'): pack.update(load(R + 'tools/models/fuente/traffic_toon.glb'))
for id in list(info):
    if info[id].get('moto'): continue      # las hace tools/motos.py, cada una con su archivo
    is_pack = id + '_T' in pack; at, T = (pack if is_pack else own)[id + '_T']; V, N = at['POSITION'], at['NORMAL']; I = info[id]
    code = at['TEXCOORD_1'][:, 0].round() if is_pack else np.floor(at['TEXCOORD_0'][:, 0]); G = code[T[:, 0]] == (1 if is_pack else 2)
    # --- ruedas
    W3 = np.zeros(len(V)); uv = at['TEXCOORD_0']; wh_role = ((uv[:, 0] >= 2 / 3 - 1e-3) & (code == 0)) if is_pack else np.isin(code, (5, 6))
    for k, (x, y, z) in enumerate(I['wheels']):
        r = I['r']
        on = wh_role & (np.hypot(V[:, 1] - y, V[:, 2] - z) < r * 1.04) & (abs(V[:, 0] - x) < .26)
        if id == 'raya_moto': on &= abs(V[:, 0]) < .075
        W3[on] = k + 1
    whole = (W3[T] > 0).sum(1); W3[np.unique(T[(whole > 0) & (whole < 3)])] = 0      # ningun triangulo a medias
    g = Geo(); wheel = Geo(); eye = None
    if id != 'raya_moto':
        # --- medidas de la cabina, de los propios vidrios
        gt = T[G]; hi = V[gt][:, :, 1].max(1); gt = gt[hi > I['H'] * (.60 if id != 'miyako_bus' else .45)]; gv = V[np.unique(gt)]
        y1 = gv[:, 1].max(); z0 = gv[abs(gv[:, 0]) < .45][:, 2].min(); z1 = gv[:, 2].max(); tall = id in ('titan_truck', 'metro_bus', 'cargo_van', 'miyako_bus'); y0 = max(gv[:, 1].min(), y1 - .62) if not tall else V[np.unique(T[G])][:, 1].min() + .03
        xs = abs(gv[gv[:, 1] < y0 + .12][:, 0]).max(); big = id in ('titan_truck', 'metro_bus', 'miyako_bus')
        roof = V[(abs(V[:, 0]) < .3) & (V[:, 2] > z0 + .5) & (V[:, 2] < z1) & (V[:, 1] > y1 - .1)][:, 1]; top = (roof.min() if len(roof) else y1) - .02
        s, wa, pn = SEATS[id]; seat, door, dark = (s, wa), (pn, wa * .5), (.035, 0)
        sy = max(top - 1.06, .20) if not tall else y0 - .30; sc = float(np.clip((top - sy) / 1.05, .84, 1.0)); sx = min(xs * .47, .40) if not big else (.55 if id == 'titan_truck' else .62)
        slope = gv[(gv[:, 1] > y1 - .08)][:, 2].min() - z0; hz = z0 + 1.02 + max(slope, 0) * .36
        if id in ('metro_bus', 'miyako_bus'): hz = z0 + 1.25
        if id == 'hako_kei': hz = z1 - .40
        if I.get('color'): xs = min(xs, I['W'] / 2 - .06)
        fl = max(sy - .27, .14 if not I.get('color') else .25); xw = xs - .035
        def ancho(z):      # hasta donde llega la carroceria a esa altura del largo
            q = np.einsum('bk,tkc->tbc', BAR, V[T[(W3[T].sum(1) == 0)]]).reshape(-1, 3); q = q[(q[:, 1] > fl + .05) & (q[:, 1] < y0) & (abs(q[:, 2] - z) < .09)]; return min(xw, np.percentile(abs(q[:, 0]), 90) - .05) if len(q) > 5 else xw
        def chair(x, z, w=.50, col=seat, y=None, h=.60):
            y = sy if y is None else y; g.cushion((w, .15, .52), (x, y - .075, z - .06), col, 4); g.cushion((w * .96, h, .13), (x, y + h / 2 - .02, z + .27), col, 14, taper=(1, .84))
            if h > .5: g.cushion((.27, .17, .09), (x, y + h + .10, z + .27 + h * .27), col, 10)
        chair(-sx, hz)
        if id not in ('metro_bus', 'miyako_bus'): chair(sx, hz)
        back = z1 - hz; zr = hz
        if not big and id != 'cargo_van':
            zz = hz + .86
            while zz < z1 - .12 and back > 1.0:
                zr = zz; lift = min(sy + .03, top - .90)
                g.cushion((xw * 2 - .16, .15, .50), (0, lift - .075, zz - .06), seat, 4); g.cushion((xw * 2 - .18, .54, .14), (0, lift + .25, zz + .25), seat, 16, taper=(1, .9))
                for x in (-sx, sx): g.cushion((.25, .13, .08), (x, lift + .57, zz + .36), seat, 12)
                zz += .88
                if zz + .25 > z1: break
        # tablero, consola, volante
        dy = y0 - .02
        g.cushion((xw * 2 - .02, .26, .44), (0, dy - .13, z0 + .30), dark, 0, .3); g.cushion((.34, .10, .24), (-sx, dy + .02, z0 + .44), dark, 0, .4); g.cushion((.27, .15, .05), (0, dy - .10, z0 + .53), (.10, 0), -12, .2)
        if not big: g.cushion((.20, .20, .90), (0, fl + .13, hz - .12), dark, 0, .25)
        wc = np.array((-sx, sy + .335 * sc, hz - .40 * sc)); wheel.ring(np.zeros(3), .185 if not big else .23, .015, -24 if not big else -50, (.03, 0)); wheel.cushion((.10, .10, .04), (0, 0, -.01), (.04, 0), -24, .3)
        g.cushion((.05, .05, .30), wc + (0, -.06, -.16), dark, 14, .3)
        # bandeja trasera, piso y paneles por dentro
        if not big:
            zb = z1 if id != 'pampa_pickup' else z1 - .02
            if zr > hz and zb - zr > .45: g.quad((-xw, y0 - .03, zr + .36), (-xw, y0 - .03, zb), (xw, y0 - .03, zb), (xw, y0 - .03, zr + .36), dark)
            if I.get('color'):      # paneles que siguen la chapa (los autos de tools/autos_anime.py se afinan en las puntas)
                zb = min(zb, I['L'] / 2 - .28); zs = np.linspace(z0 + .02, zb, 9); hs = [ancho(z) for z in zs]
                bajo = fl; tras = max(w[2] for w in I['wheels']) - I['r']
                for i in range(8):
                    a, b, c, d = zs[i], zs[i + 1], hs[i], hs[i + 1]; fl = bajo if b < tras else y0 - .22
                    for u in (-1, 1): q = [(u * c, fl, a), (u * c, y0 + .01, a), (u * d, y0 + .01, b), (u * d, fl, b)]; g.quad(*(q if u > 0 else q[::-1]), door)
                    g.quad((-c, fl, a), (-d, fl, b), (d, fl, b), (c, fl, a), (.05, 0))
                g.quad((-hs[-1], fl, zb), (-hs[-1], y0, zb), (hs[-1], y0, zb), (hs[-1], fl, zb), dark); fl = bajo
            for x in (-xw, xw) if not I.get('color') else ():
                q = [(x, fl, z0 + .02), (x, y0 + .01, z0 + .02), (x, y0 + .01, zb), (x, fl, zb)]; g.quad(*(q if x > 0 else q[::-1]), door)
                g.cushion((.07, .05, .62), (x - np.sign(x) * .04, y0 - .20, hz - .10), dark, 0, .3)
            if not I.get('color'): g.quad((-xw, fl, z0), (-xw, fl, zb), (xw, fl, zb), (xw, fl, z0), (.05, 0)); g.quad((-xw, fl, zb), (-xw, y0, zb), (xw, y0, zb), (xw, fl, zb), dark)
            # forro: el techo y los parantes por dentro, copia de la chapa dada vuelta
            C = V[T].mean(1); bodyt = ~G & (W3[T].sum(1) == 0) & (code[T[:, 0]] == 0) & (C[:, 1] > y0 + .03) & (C[:, 2] > z0 - .02) & (C[:, 2] < z1 + .06) & (abs(C[:, 0]) < xs + .02) & (V[T][:, :, 1].max(1) < I['H'] + .01)
            for t in T[bodyt]:
                p = V[t] - N[t] * .022; g.tri(p[0], p[2], p[1], (.34 if N[t][:, 1].mean() > .75 else .06, .2), [-N[t[0]], -N[t[2]], -N[t[1]]])
        else:
            g.quad((-xw, y0 - .75, z0 + .05), (-xw, y0 + .02, z0 + .05), (xw, y0 + .02, z0 + .05), (xw, y0 - .75, z0 + .05), dark)
        eye = [-sx, float(sy + .885 * sc), float(hz - .10)]; I['seat'] = [-float(sx), float(sy), float(hz)]; I['eye'] = eye; I['scale'] = sc; I['volante'] = [float(x) for x in wc] + [-24 if not big else -50]
        print('%-15s vidrio y %.2f-%.2f z %.2f/%.2f  asiento %.2f z %.2f esc %.2f  cabina %d tri' % (id, y0, y1, z0, z1, sy, hz, sc, len(g.v) // 3))
    # --- malla del transito
    O = T[~G]; use = np.unique(O); m = np.full(len(V), -1); m[use] = np.arange(len(use)); A = dict(POSITION=V[use], NORMAL=N[use], TEXCOORD_0=uv[use]); X = W3[use]
    if is_pack: A['TEXCOORD_1'] = np.c_[code[use], X]
    else: A['TEXCOORD_0'] = np.c_[code[use] + .5, np.zeros(len(use))]; A['TEXCOORD_1'] = np.c_[np.zeros(len(use)), X]
    ix = m[O]
    if g.v:
        both = Geo(); both.v = g.v + [p + wc for p in wheel.v]; both.n = g.n + wheel.n; both.c = g.c + wheel.c; v, n, c = both.arrays(); n0 = len(use); E = dict(POSITION=v, NORMAL=n)
        if is_pack: E['TEXCOORD_0'] = c; E['TEXCOORD_1'] = np.c_[np.full(len(v), 8.), np.zeros(len(v))]
        else: E['TEXCOORD_0'] = np.c_[np.full(len(v), 10.5), c[:, 0]]; E['TEXCOORD_1'] = np.c_[c[:, 1], np.zeros(len(v))]
        A = {k: np.r_[A[k], E[k]] for k in A}; ix = np.r_[ix, np.arange(len(v)).reshape(-1, 3) + n0]
        w = lambda c: np.c_[c[:, :1] * [1, 1, 1] * (1 - c[:, 1:] * (1 - np.array([1, .70, .48]))), np.ones(len(c))]
        def part(G_): a, b, c_ = G_.arrays(); return [('LR_trim', *weld(dict(POSITION=a, NORMAL=b, TEXCOORD_0=np.zeros((len(a), 2)), COLOR_0=w(c_)), np.arange(len(a)).reshape(-1, 3)))]
        cabs[id] = part(g); cabs[id + '_volante'] = part(wheel)
    prims = [('T_auto', *weld(A, ix))]
    gt = T[G]; use = np.unique(gt); m[use] = np.arange(len(use)); prims.append(('T_vidrio', *weld(dict(POSITION=V[use], NORMAL=N[use]), m[gt]))); cars[id] = prims
save(R + 'assets/models/traffic_cars.glb', cars); save(R + 'assets/models/cabinas.glb', cabs); json.dump(info, open(R + 'assets/models/traffic.json', 'w'), default=float)
import re
for id, I in info.items():      # la camara de adentro, a la altura de los ojos
    p = R + f'vehicles/{id}/vehicle.tres'
    if 'eye' in I: s = open(p).read(); s = re.sub(r'(?m)^cockpit_camera = .*$', 'cockpit_camera = Vector3(%.3f, %.3f, %.3f)' % tuple(I['eye']), s).replace('has_interior = false', 'has_interior = true'); open(p, 'w').write(s)
