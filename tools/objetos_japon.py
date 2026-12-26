#!/usr/bin/env python3
"""Objetos de la cultura japonesa bajados de Sketchfab (CC BY, creditos en LICENCIAS.md), livianos y pintados, todos en una sola hoja de textura.
Uso: python3 -I tools/objetos_japon.py CARPETA [lugares]    (CARPETA/<id>/m.glb; necesita bpy). Sale assets/anime/japon/japon.glb + japon.webp; con `lugares`, los animales y edificios de los lugares famosos.
Miran a +Z, apoyados en y = 0. COLOR.a = 0: da luz de noche."""
import sys, os, json, re
import numpy as np
from PIL import Image
AQ = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [AQ, AQ + '/estilo']; ARG = sys.argv[1]; CUAL = (sys.argv + ['japon'])[2] if len(sys.argv) > 2 else 'japon'; sys.argv = sys.argv[:1] + ['']
import pueblito_modelos as pm
from leer_glb import leer
R = os.path.dirname(AQ) + '/assets/anime/japon/'
# id: alto en metros, triangulos, giro en grados, saturacion, piezas del original que no van
D = {'daruma': (1.1, 900, 0, 1.2, ''), 'neko': (1.5, 2600, 0, 1.15, ''), 'kitsune': (2.1, 2600, 0, 1.15, ''), 'toro': (1.9, 1500, 0, 1.1, ''), 'koinobori': (9.5, 3000, 0, 1.15, ''),
     'gacha': (1.45, 2400, 0, 1.1, ''), 'oden': (2.7, 4200, 0, 1.15, ''), 'carrito': (2.4, 4600, 0, 1.15, ''), 'kakigori': (2.45, 4200, 0, 1.15, ''),
     'buzon': (1.45, 1500, 0, 1.15, ''), 'sake': (1.9, 2600, 0, 1.2, 'SUELTO'), 'taiko': (1.25, 1000, 0, 1.2, ''), 'tanuki': (.95, 1500, 0, 1.2, ''), 'jizo': (.9, 1800, 0, 1.1, ''), 'tengu': (.5, 1400, 0, 1.2, ''), 'sombrilla': (2.6, 1500, 0, 1.2, ''), 'cabina': (2.25, 1500, 0, 1.1, ''), 'bonsai': (.7, 2000, 0, 1.2, ''), 'bici': (1.1, 2600, 0, 1.15, '')}
# Lo que se les suma, en metros: banco con tela roja bajo la sombrilla y mastil de las carpas (centro, tamaño, color)
EXTRA = {'sombrilla': [((0, .40, .75), (1.8, .10, .84), 'c8202c'), ((0, .33, .75), (1.84, .05, .88), 'a81824'), ((-.75, .17, .75), (.09, .34, .7), '5a3a24'), ((.75, .17, .75), (.09, .34, .7), '5a3a24')],
         'koinobori': [((0, 4.4, -4.62), (.13, 12.4, .13), 'c8ccd0'), ((0, 10.7, -4.62), (.42, .42, .42), 'e8b020')]}
PAG, LADO = 400, 5
if CUAL == 'lugares':
    D = {'ciervo': (1.45, 1076, 0, 1.25, ''), 'macaco': (.62, 686, 0, 1.1, ''), 'carpa': (1.7, 553, 0, 1.25, ''), 'remo': (.95, 1500, 0, 1.2, ''), 'bote': (4.4, 3200, 0, 1.2, 'Water'), 'molino': (7.2, 5200, 0, 1.2, ''), 'castillo': (30., 6000, 0, 1.1, ''), 'castillo_verde': (34., 7000, 0, 1.15, '')}; EXTRA = {}; PAG, LADO = 512, 3
if CUAL == 'fiesta':      # el festival de verano y la nieve
    D = {'puesto_a': (2.75, 3600, 0, 1.2, ''), 'puesto_b': (2.75, 3600, 0, 1.2, ''), 'carro_ramen': (3.1, 5200, 0, 1.25, ''), 'mascara': (.34, 700, 0, 1.2, ''), 'muneco': (1.75, 1500, 0, 1.1, ''), 'banco_jp': (1.0, 900, 0, 1.2, ''), 'toro_musgo': (2.6, 1500, 0, 1.15, '')}; EXTRA = {}; PAG, LADO = 512, 3
def main():
    os.makedirs(R, exist_ok=True); hoja = Image.new('RGBA', (PAG * LADO, PAG * LADO), (255, 255, 255, 255)); sup = []; info = {}
    for ip, (id, (alto, n, giro, sat, fuera)) in enumerate(D.items()):
        P, imgs, tex, j = leer(f'{ARG}/{id}/m.glb'); P = [p for p in P if not (fuera and re.search(fuera, p[0] + ' ' + j['materials'][p[1]].get('name', '')))]; P = [p for p in P if fuera != 'SUELTO' or np.ptp(p[2][:, 1]) > .12 * np.ptp(p[2][:, 0])]; tot = sum(len(p[5]) for p in P)
        T_ = sorted({j['textures'][t['index']]['source'] for p in P for t in [j['materials'][p[1]].get('pbrMetallicRoughness', {}).get('baseColorTexture')] if t}); k = int(np.ceil(np.sqrt(max(1, len(T_))))); q = PAG // k; px, py = ip % LADO * PAG, ip // LADO * PAG
        for i, t in enumerate(T_): hoja.paste(pm.pintada(imgs[t], q, sat).resize((q, q)), (px + i % k * q, py + i // k * q))
        if id == 'macaco':      # tenia planos de pelo con transparencia
            A_ = np.asarray(imgs[T_[0]].getchannel('A'), float); P = [(a, m, V, N, U, np.array([f for f in T if A_[tuple((np.clip(np.mean(np.asarray(U)[f], 0) % 1, 0, .999)[::-1] * A_.shape).astype(int))] > 200])) for a, m, V, N, U, T in P]; tot = sum(len(p[5]) for p in P)
        V_, U_, C_ = [], [], []
        for _, m, V, N, U, T in P:
            mt = j['materials'][m]; pb = mt.get('pbrMetallicRoughness', {}); t = pb.get('baseColorTexture'); f = np.array(pb.get('baseColorFactor', [1, 1, 1, 1]), float); luz = max(mt.get('emissiveFactor', [0])) > .05 and 'emissiveTexture' not in mt
            C = np.tile([*np.clip(f[:3], 0, 1) ** (1 / 2.2), 0. if luz else 1.], (len(V), 1)); U = np.asarray(U if U is not None and len(U) else np.zeros((len(V), 2)), float)
            v, u, c = pm.simplificar(np.asarray(V, float), U, C, T, max(24, n * len(T) / tot)); u = u.reshape(-1, 3, 2); u = u - np.floor(u.min(1, keepdims=True) + 1e-4); u = np.clip(u, .004, .996).reshape(-1, 2)
            if t: i = T_.index(j['textures'][t['index']]['source']); u = (u * q + [px + i % k * q, py + i // k * q]) / (PAG * LADO)
            else: u = np.full_like(u, 1 - 8 / (PAG * LADO))      # la ultima pagina queda en blanco: solo cuenta el color
            V_.append(v.reshape(-1, 3)); U_.append(u); C_.append(c.reshape(-1, 4))
        V, U, C = map(np.concatenate, (V_, U_, C_)); a = np.radians(giro); V = V @ np.array([[np.cos(a), 0, -np.sin(a)], [0, 1, 0], [np.sin(a), 0, np.cos(a)]]); lo, hi = V.min(0), V.max(0); e = alto / (hi[1] - lo[1]); V = (V - [(lo[0] + hi[0]) / 2, lo[1], (lo[2] + hi[2]) / 2]) * e
        if id in EXTRA:
            for (cx, cy, cz), (sx, sy, sz), col in EXTRA[id]:
                q = np.array([[x, y, z] for x in (-.5, .5) for y in (-.5, .5) for z in (-.5, .5)]) * [sx, sy, sz] + [cx, cy, cz]; f = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]; v = np.concatenate([q[[a_, b_, c_, a_, c_, d_]] for a_, b_, c_, d_ in f])
                V = np.concatenate([V, v]); U = np.concatenate([U, np.full((len(v), 2), 1 - 8 / (PAG * LADO))]); C = np.concatenate([C, np.tile([*(np.array([int(col[i:i + 2], 16) for i in (0, 2, 4)]) / 255), 1.], (len(v), 1))])
        sup.append((id, V, pm.normales(V), U, C)); info[id] = [round(float(x), 2) for x in (hi - lo) * e]; print(id, 'tri', len(V) // 3, 'tamaño', info[id], 'texturas', len(T_))
    pm.guardar(R + CUAL + '.glb', sup); hoja.convert('RGB').save(R + CUAL + '.webp', quality=88); print('KB', os.path.getsize(R + CUAL + '.glb') // 1024, os.path.getsize(R + CUAL + '.webp') // 1024)
main()
