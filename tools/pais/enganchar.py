"""Suma a assets/pais/pais.json los enganches que calculo enganchar.gd. Los cruces y tramos que ya estaban conservan su numero:
el tramo al que se llega queda cortado en el cruce nuevo y su segunda mitad va al final de la lista.   python3 tools/pais/enganchar.py <salida.json>"""
import json, os, sys
F = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/pais/pais.json')
P = json.load(open(F)); E = json.load(open(sys.argv[1])); N, T = P['nodos'], P['tramos']; hay = {n[3] for n in N if n[3]}
for e in E:      # rutas que ya estaban: se corren los primeros puntos, antes de partir nada
    if 'corre' in e:
        t = T[e['i']]; n = len(e['l']); l = e['l'][::-1] if e['atras'] else e['l']; a = len(t['p']) // 3 - n if e['atras'] else 0
        t['p'][a * 3:(a + n) * 3] = [v for q in l for v in q]; N[t['b' if e['atras'] else 'a']][:3] = e['l'][0]
        assert N[t['b' if e['atras'] else 'a']][3] == e['corre']
P['canteros'] = next(e['canteros'] for e in E if 'canteros' in e); E = [e for e in E if 'nodo' in e and e['nodo'] not in hay]; por = {}
for e in E: por.setdefault(int(e['i']), []).append(e)
def parte(t, a, b): return {**t, 'p': t['p'][a * 3:b * 3 + 3], 'ag': t['ag'][a:b + 1], **{k: t[k][a:b + 1] for k in 'hvc' if k in t}}
for i, l in por.items():
    t = T[i]; fin = t['b']; cortes = sorted({int(e['j']) for e in l}); m = len(t['p']) // 3; nod = {}
    for a, b in zip(cortes, cortes[1:]): assert b - a > 5, ('cruces pegados', i, a, b)
    for j in cortes: nod[j] = len(N); N.append([*t['p'][j * 3:j * 3 + 3], ''])
    ps = [0, *cortes, m - 1]; ex = [t['a'], *(nod[j] for j in cortes), fin]
    trozos = [{**parte(t, a, b), 'a': x, 'b': y} for a, b, x, y in zip(ps, ps[1:], ex, ex[1:])]
    T[i] = trozos[0]; T.extend(trozos[1:])
    for e in l:
        q = e['l']; s = len(N); N.append([*q[:3], e['nodo']]); x = nod[int(e['j'])]; q[-3:] = N[x][:3]
        lug = e['nodo'].split('/')[0].capitalize()
        T.append({'a': s, 'b': x, 'n': e['calle'] if not e['calle'].startswith('e_') and '-' not in e['calle'] else 'Salida de ' + lug, 'p': q, 'ag': '0' * (len(q) // 3), 'h': e['h'], 'v': e['v'], 'c': e['c']})
json.dump(P, open(F, 'w'), separators=(',', ':'), ensure_ascii=False); print(len(E), 'enganches,', len(N), 'cruces,', len(T), 'tramos')
