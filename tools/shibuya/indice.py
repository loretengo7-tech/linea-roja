"""Indice liviano de los lugares de lugares.py -> assets/lugares/indice.json: lo que el juego necesita saber de todos sin cargar ninguno
(locales, viviendas, estacion, nombres de calles). El plano completo se lee recien al viajar.   Uso: python3 tools/shibuya/indice.py"""
import json, math, os, sys
sys.path[:0] = ['tools/shibuya', 'tools/pais']
from lugares import L
from japon import POS
TXT = {
    'osaka': ('Dōtonbori, el canal, takoyaki y neones a toda hora', [['Dōtonbori', 0, -8], ['Canal Dōtonbori', 60, -40]]),
    'kioto': ('Gion: casas de té, faroles y la pagoda de Yasaka', []), 'sapporo': ('Nieve, ramen de miso y la torre del parque Odori', []),
    'yokohama': ('El barrio chino, el puerto y la torre del faro', []), 'nagoya': ('Sakae: la torre de televisión y el óvalo de vidrio', []),
    'fukuoka': ('Los puestos de ramen a la orilla del río', []), 'hiroshima': ('El parque de la paz, los ríos y los tranvías', []),
    'kanazawa': ('Higashi Chaya: madera, oro y té', []), 'furukawa': ('El pueblo de Hida: canal con carpas y almacenes blancos', []),
    'shirakawa': ('Casas de paja entre arrozales y montañas', []), 'fuji': ('La pagoda Chūreito y el Monte Fuji de frente', []),
    'takayama': ('Sanmachi: calles de madera, sake y el puente rojo', []), 'ginzan': ('Ryokan de madera, río y faroles de gas en la nieve', []),
    'kinosaki': ('Siete baños termales y un canal con sauces', []), 'onomichi': ('Templos, escaleras, gatos y el mar de Seto', []),
    'otaru': ('El canal, los depósitos de ladrillo y la nieve', []), 'kamakura': ('El cruce de tren frente al mar', []),
    'yotsuya': ('La escalera roja del santuario Suga', []), 'suwa': ('El lago visto desde el mirador', []),
    'oze': ('El gran humedal: pasarelas de madera, lirios y montañas', []), 'miyajima': ('La puerta roja en el mar, ciervos y pagodas', []),
    'arashiyama': ('El bosque de bambú, el río y el puente Togetsukyō', []), 'kamikochi': ('El valle de los Alpes: río turquesa y puente colgante', []),
    'ine': ('Casas de pescadores construidas sobre el mar', []), 'magome': ('Calle de piedra en la montaña, molinos y casas de madera', []),
    'ouchi': ('El pueblo de posta con techos de paja', []), 'miyama': ('Casas de paja entre los campos y el río', []),
}
# Vereda abierta elegida a mano donde la automatica cae dentro de un edificio (sin piso)
MOVER = {'fuji': (66.1, 89.9), 'miyajima': (-22.1, -67.6)}
out = []
for n, (ID, C) in enumerate(L.items()):
    f = f'assets/{ID}/plano.json'
    if not os.path.exists(f): print('falta', ID); continue
    J = json.load(open(f)); A = json.load(open(f'tools/shibuya/autos/{ID}.json')); R = J['relief']
    def alt(x, z):
        gx = min(max((x - R['x']) / R['g'], 0), R['nx'] - 1.001); gz = min(max((-z - R['n']) / R['g'], 0), R['ny'] - 1.001); i, j = int(gx), int(gz); u, v = gx - i, gz - j; h = lambda a, b: R['h'][b * R['nx'] + a]
        return (h(i, j) * (1 - u) + h(i + 1, j) * u) * (1 - v) + (h(i, j + 1) * (1 - u) + h(i + 1, j + 1) * u) * v
    nm = J['names']; NOM = A['NOMBRES']; fondo = C['palabra'][0] + '-chō'
    eje = [(q[0], q[1], e.get('n') or NOM.get(f"{nm[e['a']]}-{nm[e['b']]}", fondo)) for e in J['edges'] for q in e['p'][::2]]
    def dire(x, z):
        d, s = min(((a - x) ** 2 + (b - z) ** 2, s) for a, b, s in eje); return f"{s if d < 45 ** 2 else 'Callejones de ' + C['palabra'][0]} {1 + abs(int(x * .5) + int(z * .3)) % 40}, {C['nombre']}"
    for v in J['venues']:
        if 'out' in v: v['oy'] = round(alt(*v['out']), 2); v['dir'] = dire(*v['out'])
    for h in J['houses']: x, z = h['out'][0] + h['ox'] * .6, h['out'][1] + h['oz'] * .6; h['oy'] = round(alt(x, z), 2); h['dir'] = dire(x, z)
    ex, en = A['estacion']; x, z = ex, -en
    # la estacion es un punto de llegada: el tramo de vereda con mas lugar cerca de ahi
    d, q, e = min(((q[0] - x) ** 2 + (q[1] - z) ** 2, i, k) for k, e_ in enumerate(J['edges']) for i, q in enumerate(e_['p'][3:-3]) if max(abs(q[0]) / 440, abs(q[1]) / 380) < 1)
    E = J['edges'][e]; a, b = E['p'][q + 2], E['p'][q + 4]; ux, uz = b[0] - a[0], b[1] - a[1]; m = math.hypot(ux, uz) or 1; c = E['p'][q + 3]; w = E['w'] / 2 + 1.0; x, z = c[0] - uz / m * w, c[1] + ux / m * w
    P = J['play']; calles = {}
    for a_, b_, s in eje: calles.setdefault(s, []).append((a_, b_))
    rot = [[s, round(sum(p[0] for p in q) / len(q)), round(sum(p[1] for p in q) / len(q))] for s, q in sorted(calles.items(), key=lambda t: -len(t[1])) if s != fondo][:7]
    mira = (A.get('LLEGADA') or [0, 0, 0, 0])[2:] or [0, 0]
    if 'LLEGADA' in A: x, z = A['LLEGADA'][:2]      # vereda libre con vista al lugar mas conocido: [x, z, hacia_x, hacia_z]
    if ID in MOVER: x, z = MOVER[ID]
    out.append(dict(id=ID, name=C['nombre'], jp=C['jp'], clase=C['clase'], nieve=C.get('nieve', 0), sub=TXT[ID][0], origin=list(POS[ID]), ids=[ID + 'L', ID + 'D', ID + 'C'], tower=100000 + n * 10000,
        station=[round(x, 1), round(alt(x, z), 2), round(z, 1)], mira=[round(float(t), 1) for t in mira], back=fondo, alley='Callejones de ' + C['palabra'][0], dear=1.0 if C['clase'] == 'ciudad' else .45, streets=NOM, labels=rot, alto=J.get('alto', [-24, 64]), play=P, hitos=A.get('HITOS', []), orilla=A.get('ORILLA', []), koi=A.get('KOI', []), vias=A.get('VIAS', []),
        brief={k: J[k] for k in ('venues', 'homes', 'houses')}))
    print(ID, len(J['venues']), 'locales', sum(len(h['pisos']) for h in J['homes']), 'deptos', len(J['houses']), 'casas')
os.makedirs('assets/lugares', exist_ok=True); json.dump(out, open('assets/lugares/indice.json', 'w'), ensure_ascii=False, separators=(',', ':')); print(os.path.getsize('assets/lugares/indice.json') // 1024, 'KB')
