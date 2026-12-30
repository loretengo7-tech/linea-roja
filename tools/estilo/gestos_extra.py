#!/usr/bin/env python3
"""Mas controles para una cara: separa por lado las cejas, la sonrisa y los ojos que venian pegados, y agrega parpado de abajo, puchero, labios apretados y cachetes.
Sale todo de las formas que la cara ya trae (las 24 de build_vroid.py), que no se tocan. Se puede correr de nuevo: rehace las agregadas.

    python3 tools/estilo/gestos_extra.py f_akai      # -> assets/anime/cara_f_akai.glb
"""
import json, struct, sys
from pathlib import Path
import numpy as np
R = Path(__file__).resolve().parents[2] / 'assets/anime'; PROPIAS = 24; T = {5126: '<f4', 5123: '<u2', 5125: '<u4', 5121: 'u1'}; NC = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}
suave = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))


def leer(p):
    d = p.read_bytes(); n = struct.unpack('<I', d[12:16])[0]; return json.loads(d[20:20 + n]), d[28 + n:]


def dato(g, B, i):
    a = g['accessors'][i]; c = NC[a['type']]; o = np.zeros((a['count'], c)); vista = lambda s, t, n: np.frombuffer(B, T[t], n, g['bufferViews'][s['bufferView']].get('byteOffset', 0) + s.get('byteOffset', 0))
    if 'bufferView' in a: o = vista(a, a['componentType'], a['count'] * c).reshape(-1, c).astype(float)
    if 'sparse' in a:
        s = a['sparse']; o = o.copy(); o[vista(s['indices'], s['indices']['componentType'], s['count'])] = vista(s['values'], 5126, s['count'] * 3).reshape(-1, 3)
    return o


def nuevas(P, C, F):
    x, y, z = P.T; zona = np.round(C[:, 0] / C.max() * 8 if C[:, 0].max() > 1 else C[:, 0] * 8); o = {}
    # el lado izquierdo de ella es x > 0; en el medio de la boca una mitad se funde con la otra
    lado = {'i': lambda a: suave(-a, a, x)[:, None], 'd': lambda a: suave(-a, a, -x)[:, None]}
    for l in 'id':
        ceja = lado[l](.002); boca = lado[l](.016)
        o['c_sube_' + l] = ceja * (.55 * F['c_sorpresa'] + .45 * F['c_alegre']); o['c_baja_' + l] = ceja * F['c_enojo']; o['c_pena_' + l] = ceja * F['c_triste']
        o['o_alegre_' + l] = ceja * F['o_alegre']
        # parpado de abajo: solo lo que en el ojo contento sube desde abajo
        d = F['o_alegre'] * [0, 1, .6]; o['o_bajo_' + l] = ceja * d * ((d[:, 1] > 0) & (y < .066))[:, None] * .8
        d = F['o_cierra'] * (F['o_cierra'][:, 1] < 0)[:, None]; o['o_grande_' + l] = ceja * d * -.17      # al reves de cerrar: el parpado sube
        o['b_sonrie_' + l] = boca * F['b_dulce']; o['b_cae_' + l] = boca * F['b_baja']
    # la boca cerrada en reposo: su linea y cuanto pertenece a los labios cada punto
    q = np.exp(-(x / .030) ** 2 - ((y - .001) / .013) ** 2) * (z > .06); q = np.where(zona == 0, np.where(y < .03, 1.0, 0.0), q); q = np.where(y < .03, q, 0)[:, None]
    # puchero: mas angosta, las comisuras caen, el labio de abajo empuja hacia arriba y afuera
    corre = np.zeros_like(P); corre[:, 0] = -x * .38; corre[:, 1] = -.0042 * np.clip(np.abs(x) / .016, 0, 1.3) ** 2 + .0022 * np.exp(-(x / .010) ** 2); corre[:, 2] = .0030 * np.exp(-(x / .014) ** 2)
    o['b_puchero'] = corre * q
    corre = np.zeros_like(P); corre[:, 0] = x * .10; corre[:, 2] = -.0015; o['b_aprieta'] = corre * q
    # cachetes: la piel (y nada mas) sale hacia afuera desde la muela
    n = np.stack([np.sign(x) * .80, np.zeros_like(x) + .05, np.full_like(x, .60)], 1)
    for l in 'id': o['m_infla_' + l] = lado[l](.004) * n * (.0125 * np.exp(-((np.abs(x) - .052) / .024) ** 2 - ((y - .012) / .021) ** 2) * (zona == 5) * (z > .02))[:, None]
    return o


for n in sys.argv[1:] or ['f_akai']:
    p = R / f'cara_{n}.glb'; g, B = leer(p); m = g['meshes'][0]; pr = m['primitives'][0]; ex = m.get('extras') or pr['extras']; N = ex['targetNames'][:PROPIAS]; tg = pr['targets'][:PROPIAS]
    usa = sorted({i for t in tg for i in t.values()} | set(pr['attributes'].values()) | {pr['indices']}); mapa = {i: k for k, i in enumerate(usa)}; vistas = []; nb = bytearray(); acs = []
    def guarda(b):
        while len(nb) % 4: nb.append(0)
        vistas.append({'buffer': 0, 'byteOffset': len(nb), 'byteLength': len(b)}); nb.extend(b); return len(vistas) - 1
    def copia(v): v = g['bufferViews'][v]; o = v.get('byteOffset', 0); k = guarda(B[o:o + v['byteLength']]); vistas[k].update({q: v[q] for q in ('target', 'byteStride') if q in v}); return k
    P = dato(g, B, pr['attributes']['POSITION']); C = dato(g, B, pr['attributes']['COLOR_0']); C = C / {5126: 1, 5121: 255, 5123: 65535}[g['accessors'][pr['attributes']['COLOR_0']]['componentType']]; F = {k: dato(g, B, t['POSITION']) for k, t in zip(N, tg)}
    for i in usa:
        a = json.loads(json.dumps(g['accessors'][i]))
        if 'bufferView' in a: a['bufferView'] = copia(a['bufferView'])
        if 'sparse' in a:
            for q in ('indices', 'values'): a['sparse'][q]['bufferView'] = copia(a['sparse'][q]['bufferView'])
        acs.append(a)
    pr['attributes'] = {k: mapa[v] for k, v in pr['attributes'].items()}; pr['indices'] = mapa[pr['indices']]; tg = [{k: mapa[v] for k, v in t.items()} for t in tg]
    for k, D in nuevas(P, C, F).items():
        D = D.astype('<f4'); ix = np.where(np.linalg.norm(D, axis=1) > 2e-5)[0]; e = {'componentType': 5126, 'type': 'VEC3', 'count': len(P), 'min': D.min(0).tolist(), 'max': D.max(0).tolist()}
        e['sparse'] = {'count': len(ix), 'indices': {'bufferView': guarda(ix.astype('<u2').tobytes()), 'componentType': 5123}, 'values': {'bufferView': guarda(D[ix].tobytes())}}; acs.append(e); tg.append({'POSITION': len(acs) - 1}); N.append(k); print(f'{k:12s} {len(ix):4d} puntos, hasta {np.linalg.norm(D, axis=1).max() * 1000:.1f} mm')
    pr['targets'] = tg; ex['targetNames'] = N; m['weights'] = [0.0] * len(N); g['accessors'] = acs; g['bufferViews'] = vistas; g['buffers'] = [{'byteLength': len(nb)}]
    js = json.dumps(g, separators=(',', ':')).encode(); js += b' ' * (-len(js) % 4); nb += b'\0' * (-len(nb) % 4); p.write_bytes(struct.pack('<III', 0x46546C67, 2, 28 + len(js) + len(nb)) + struct.pack('<II', len(js), 0x4E4F534A) + js + struct.pack('<II', len(nb), 0x004E4942) + bytes(nb)); print(p.name, len(N), 'formas,', p.stat().st_size // 1024, 'KB')
