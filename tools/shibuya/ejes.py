"""Pasa a plano.json los ejes centrados que calculo ejes.gd. Solo cambia puntos y anchos de esas calles: ni cantidad ni orden de nada.
Uso: python3 tools/shibuya/ejes.py <salida.json>"""
import json, os, sys
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets')
for id, calles in json.load(open(sys.argv[1])).items():
    f = f'{R}/{id}/plano.json'; d = json.load(open(f))
    for i, q in calles.items():
        e = d['edges'][int(i)]; assert len(e['p']) == len(q['p'])
        e['p'] = [[round(a, 2) for a in p] for p in q['p']]; e['l'], e['r'] = ([round(a, 1) for a in q[k]] for k in 'lr')
        if q['a']: d['nodes'][e['a']] = list(e['p'][0])
        if q['b']: d['nodes'][e['b']] = list(e['p'][-1])
    open(f, 'w').write(json.dumps(d, separators=(',', ':'), ensure_ascii=False)); print(id, len(calles), 'calles')
