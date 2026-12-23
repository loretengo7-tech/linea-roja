#!/usr/bin/env python3
"""Mide las superficies donde se apoyan cosas (mesas, estantes, cómodas) en los muebles ya horneados y las guarda en data/life/tops.json:
{id: [[altura, x0, x1, z0, z1, aire libre arriba], ...]} de abajo hacia arriba, ya con margen al borde."""
import json, os, struct, zlib
import numpy as np
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
# mueble: alturas aproximadas que se usan ('techo' = la mas alta)
T = 'techo'
USE = dict(ph_estanteria=[.60, .98, 1.20, 1.60, T], ph_estanteria_1=[.13, .64, 1.14, 1.65, T], ph_estanteria_2=[.14, .64, 1.14, 1.66, T], ph_exhibidor=[.06, .42, .78, 1.16, T], ph_estante_simple=[.14, .38, .66, .94, 1.22, 1.50, 1.78], ph_rack=[.44, .92, 1.42, T], ph_biblioteca=[.40, .68, .96, 1.28, 1.66, T],
  ph_aparador=[T], ph_comoda=[T], ph_comoda_china=[T], ph_comoda_gotica=[T], ph_consola_china=[T], ph_consola_clasica=[T], ph_escritorio_madera=[T], ph_escritorio_metal=[T], ph_mesa_campo=[T], ph_mesa_larga=[T], ph_mesa_madera=[T], ph_mesa_pintada=[T], ph_mesa_redonda=[T], ph_mesa_redonda_g=[T],
  ph_mesa_rustica=[T], ph_mesa_te=[T], ph_mesita=[T], ph_mesita_baja=[T], ph_mesita_cubo=[T], ph_mesita_pintada=[T], ph_mesa_comedor=[T], ph_ratona=[T], ph_ratona_clasica=[T], ph_ratona_gotica=[T], ph_auxiliar=[.36, T], ph_auxiliar_alta=[T], ph_carro_herr=[.20, .90], ph_carro_industrial=[1.30],
  ph_vitrina=[.92], ph_estante_pintado=[.46, .74], ph_ropero_pintado=[1.32, 1.58, 1.84], ph_alacena=[T], ph_cajonera=[1.14, 1.46], ph_otomana=[], dresser=[T], desk=[T], table_dining=[T], table_marble=[T], table_small=[T], 
  nightstand=[T], nightstand_round=[T], counter_b=[T], counter_g=[T], counter_n=[T], counter_w=[T], wine_rack=[T], shoe_rack=[T], bath_cabinet=[T], washer=[T], ph_mueble_chino=[T], jp_tansu=[T], jp_estante_cubos=[T], ph_cofre=[], ph_barril=[T], ph_banco=[], tool_cabinet=[T])
CUT = dict(ph_vitrina={2: .06}, ph_carro_industrial={0: -.60, 1: .60})      # muebles con algo fijo encima: donde queda libre
PARTS = dict(ph_exhibidor=3); FREE = {'ph_exhibidor': .33, ('ph_mesa_comedor', T): 1.2}      # con divisiones verticales
out, bad = {}, []
for f in ('furniture', 'furniture_libs', 'furniture_japan'):
    b = open(f'{R}/assets/models/{f}.bin', 'rb').read(); n = struct.unpack('<I', b[:4])[0]; idx = json.loads(b[4:4 + n]); base = 4 + n
    for k, (at, z, raw, info, bb) in idx.items():
        if not USE.get(k): continue
        d = zlib.decompress(b[base + at:base + at + z]); o = 0; tri = []
        for role, nv, ni in info: v = np.frombuffer(d, '<f4', nv * 3, o).reshape(-1, 3); o += nv * 48; tri.append(v[np.frombuffer(d, '<i4', ni, o).reshape(-1, 3)]); o += ni * 4
        t = np.concatenate(tri).astype(float); c = -np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]); ar = np.linalg.norm(c, axis=1) / 2; up = c[:, 1] / np.maximum(2 * ar, 1e-12) > .94; ym = t[:, :, 1].mean(1); foot = bb[3] * bb[5]
        # puntos repartidos por toda la malla, para saber que hay arriba de cada superficie
        m = np.clip((ar / 4e-5).astype(int) + 1, 1, 4000); i = np.repeat(np.arange(len(t)), m); r = np.random.default_rng(3); u, w = r.random(len(i)), r.random(len(i)); s = u + w > 1; u[s], w[s] = 1 - u[s], 1 - w[s]; P = t[i, 0] + (t[i, 1] - t[i, 0]) * u[:, None] + (t[i, 2] - t[i, 0]) * w[:, None]
        L = []
        for want in USE[k]:
            q = up & (ar > 0) & (np.abs(ym - want) < .035 if want != T else ym > bb[1] + bb[4] - .06)
            if ar[q].sum() < .12 * foot: bad.append((k, want, 'sin superficie', round(float(ar[q].sum() / foot), 2))); continue
            h, e = np.histogram(ym[q], 40, weights=ar[q]); j = h.argmax(); y = float(np.average(ym[q], weights=ar[q] * ((ym[q] >= e[j] - .002) & (ym[q] <= e[j + 1] + .002)))); q &= np.abs(ym - y) < .014; y = min(y + .012, max(y, float(np.quantile(ym[q], .7))))
            x0, x1, z0, z1 = t[q, :, 0].min(), t[q, :, 0].max(), t[q, :, 2].min(), t[q, :, 2].max(); g = .035 if want == T else .025; rc = [x0 + g, x1 - g, z0 + g * .7, z1 - g * .7]
            if 'redonda' in k or k in ('table_round', 'ph_auxiliar_alta', 'nightstand_round', 'jp_chabudai', 'ph_barril', 'ph_barril_vino', 'ph_mesita_cubo'): cx, cz, a, b_ = (x0 + x1) / 2, (z0 + z1) / 2, (x1 - x0) * .36, (z1 - z0) * .36; rc = [cx - a, cx + a, cz - b_, cz + b_]
            rc = [CUT.get(k, {}).get(j, v) for j, v in enumerate(rc)]; inn = (P[:, 0] > rc[0]) & (P[:, 0] < rc[1]) & (P[:, 2] > rc[2]) & (P[:, 2] < rc[3]) & (P[:, 1] > y + .045); q_ = P[inn]; free = 9.
            nx, nz = max(1, int((rc[1] - rc[0]) / .04)), max(1, int((rc[3] - rc[2]) / .04)); cell = (np.clip(((q_[:, 0] - rc[0]) / (rc[1] - rc[0]) * nx).astype(int), 0, nx - 1) * nz + np.clip(((q_[:, 2] - rc[2]) / (rc[3] - rc[2]) * nz).astype(int), 0, nz - 1))
            low = np.full(nx * nz, 9.); np.minimum.at(low, cell, q_[:, 1]); free = float(np.sort(low)[int(nx * nz * .07)] - y)      # se perdona lo que ocupa menos del 7 % (parantes, bordes)
            if free < .12 and k not in ('ph_exhibidor', 'ph_mesa_comedor'): bad.append((k, want, 'algo encima', round(free, 3)))
            w = (rc[1] - rc[0]) / PARTS.get(k, 1)
            for j in range(PARTS.get(k, 1) if want != T else 1): r4 = rc if want == T else [rc[0] + w * j + (.02 if j else 0), rc[0] + w * (j + 1) - (.02 if j < PARTS.get(k, 1) - 1 else 0), rc[2], rc[3]]; L.append([round(float(v), 3) for v in (y, *r4)] + [round(min(FREE.get((k, want), FREE.get(k, free) if want != T else free), 1.2), 2)])
        if L: out[k] = L
open(R + '/data/life/tops.json', 'w').write('{\n' + ',\n'.join(json.dumps(k) + ': ' + json.dumps(v, separators=(',', ':')) for k, v in sorted(out.items())) + '\n}\n')
print(len(out), 'muebles con apoyo; revisar:', bad)
