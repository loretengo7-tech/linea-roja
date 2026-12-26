#!/usr/bin/env python3
"""Pasa el guion de tools/historia/*.txt a data/life/story.json y avisa de todo lo que este mal escrito.

  @ id | Nombre | sexo | cuerpo pelo hN eN | clave=valor ...          personaje
  == id | Zona | Nombre | 日本語 | lugar de inicio | premio | fama      episodio (con id cNN: cronica, `tras=aNN`)
  ~ resumen que se ve al elegirlo
  > quien: adelanto del proximo episodio
  [tipo clave=valor ...] objetivo                                     paso
      quien (animo gesto plano): texto                                renglon (narra = sin nombre)
      * accion datos                                                  accion de la escena
      ? respuesta =marca => quien (animo): replica || quien: otra     opcion
      {marca} quien: texto      {!marca} quien: texto                 solo si se eligio (o no)
      - lugar | texto                                                 algo para encontrar
      {adulto} quien: texto                                       solo si quien juega tiene 18 o mas
  %% zona   y renglones                                               comentarios de Akari en ese lugar (d:zona = despues del final)
"""
import glob, json, os, re, sys

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
lee = lambda p: open(os.path.join(RAIZ, p), encoding='utf8').read()
ANIMOS = set(re.findall(r'^\t"(\w+)": \{', lee('src/people/rostro.gd'), re.M))
GESTOS = set(re.findall(r'"(\w+)": \["', lee('src/people/pose_drama.gd') + lee('src/people/pose_more.gd') + lee('src/people/pose_move.gd')))
GESTOS |= set('idle idle2 wait yawn sit sit_relax talk talk2 listen wave phone call drink work dance dance2 clap hold photo cheer cheer2 laugh shrug think warmup knock groove tale umbrella news stretch hug sleep crouch eat sip cook pet fix'.split())
PLANOS = set('cara ojos hombro medio perfil dos mano grupo lejos alto abajo espalda paisaje cielo'.split())
ACCION = {'camina': (3, 4), 'corre': (3, 4), 'va': (2, 3), 'abraza': (2, 3), 'suelta': (1, 1), 'separa': (1, 1), 'mira': (2, 2), 'vista': (0, 0), 'gesto': (2, 2), 'animo': (2, 2),
          'lleva': (2, 2), 'vase': (1, 2), 'aparece': (1, 3), 'desvanece': (1, 1), 'destello': (0, 1), 'negro': (0, 1), 'blanco': (0, 1), 'abre': (0, 1), 'hora': (1, 1), 'clima': (1, 1),
          'da': (3, 3), 'junta': (2, 2), 'mira_cosa': (1, 2), 'guarda': (1, 1), 'sienta': (3, 5), 'para': (1, 1), 'roja': (1, 1), 'musica': (0, 1), 'sonido': (1, 2), 'espera': (1, 1), 'toma': (1, 3), 'luces': (0, 1), 'flota': (0, 0), 'zorros': (0, 1), 'titulo': (0, 0), 'foto': (0, 99), 'marca': (1, 1)}
UTIL = lee('src/open/utileria.gd')
COSAS = set(re.findall(r'"(\w+)": \["', UTIL.split('const PUESTAS')[0])) | set(re.findall(r'"(\w+)": "', UTIL.split('const SUELTAS')[1].split('}')[0])) | {'farol', 'luz', 'papel', 'plato'}
PUESTAS = set(re.findall(r'^\t"(\w+)": \{"cosas"', UTIL, re.M))
PASOS = {'escena': 'talk', 'busca': 'find', 'luz': 'luz', 'guia': 'guia', 've': 've', 'sigue': 'tail', 'contrarreloj': 'dash', 'carrera': 'race', 'pelea': 'fight', 'juego': 'game', 'foto': 'foto', 'haz': 'deed', 'usa': 'use', 'telefono': 'phone', 'cine': 'cine', 'cielo': 'sky'}
MINI = set('scan fuel memory order beat claw pachinko arcade wrench'.split())
QUE = set('luz hilo papel boleto cinta grulla flor farol caja huella luna zorro'.split())
LUGARES = {e['id'] for e in json.loads(lee('assets/lugares/indice.json'))} | {'shibuya', 'akihabara', 'tokio'}
CLIMAS = set(re.findall(r'^\t"(\w+)": \{"name"', lee('src/world/world_sky.gd'), re.M)) | {'no'}
AUDIO = {f.rsplit('.', 2)[0] for f in os.listdir(os.path.join(RAIZ, 'assets/audio')) if f.endswith('.import')}

mal = []
donde = ''
def error(q): mal.append(f'{donde}: {q}')
def num(v):
    try: return int(v) if re.fullmatch(r'-?\d+', v) else float(v)
    except ValueError: return v


def lugar(k):
    p = k.split(':')
    if p[0] in 'tykmwp' and (len(p) < 2 or p[1] not in LUGARES) or p[0] not in ['v', 't', 'y', 'k', 'm', 'w', 'p', 's', 'c', 'i', 'b']: error('lugar ' + k)
    if p[0] == 'p' and len(p) != 4: error('lugar p: ' + k)
    return k


reparto = {}
def renglon(s):
    """quien (tokens): texto"""
    m = re.match(r'(\w+|\?)\s*(?:\(([^)]*)\))?:\s*(.+)$', s)
    if not m: error('renglon ' + s[:60]); return ['narra', s]
    q, tk, tx = m.groups()
    if q not in reparto and q not in ('yo', 'yo2', 'narra', 'voz', '?'): error('personaje ' + q)
    a = g = c = ''
    for w in (tk or '').split():
        if w in ANIMOS: a = w
        elif w in PLANOS: c = w
        elif w in GESTOS: g = w
        else: error(f'no existe «{w}» en: {s[:50]}')
    tx = tx.strip()
    if len(tx) > 190: error(f'largo ({len(tx)}): {tx[:50]}…')
    r = [q, tx, a, g, c]
    while r[-1] == '': r.pop()
    return r


def cuerpo(l, paso):
    """un renglon adentro de un paso -> elemento de lines"""
    m = re.match(r'\{(!?)(\w+)\}\s*(.+)$', l)
    if m: return {'si': m[2], 'l': cuerpo(m[3], paso), **({'no': True} if m[1] else {})}
    if l.startswith('*'):
        p = l[1:].split()
        if p[0] not in ACCION: error('accion ' + l); return {'do': ['espera', 0]}
        a, b = ACCION[p[0]]
        if not a <= len(p) - 1 <= b: error('datos de ' + l)
        if p[0] in ('foto',): return {'do': ['foto', ' '.join(p[1:])]}
        if p[0] == 'gesto' and p[2] not in GESTOS or p[0] == 'animo' and p[2] not in ANIMOS or p[0] == 'toma' and p[1] not in PLANOS or p[0] == 'clima' and p[1] not in CLIMAS: error(l)
        if p[0] in ('lleva', 'junta', 'da', 'mira_cosa') and len(p) > (3 if p[0] == 'da' else 2) and p[-1] not in COSAS: error('no existe la cosa ' + p[-1])
        if p[0] in ('da', 'lleva', 'junta', 'guarda', 'sienta', 'mira_cosa') and any(q not in reparto and q not in ('yo', 'yo2') for q in p[1:3 if p[0] == 'da' else 2]): error('personaje ' + l)
        if p[0] == 'musica' and len(p) > 1 and p[1] != 'no' and 'hist_' + p[1] not in AUDIO: error('musica ' + p[1])
        if p[0] == 'roja' and p[1] not in ('si', 'no'): error(l)
        if p[0] == 'sonido' and p[1] not in AUDIO: error('sonido ' + p[1])
        return {'do': [num(x) for x in p]}
    return renglon(l)


def opcion(l):
    q, _, r = l[1:].partition('=>')
    m = re.search(r'\s=(\w+)\s*$', q)
    marca = m[1] if m else ''
    q = (q[:m.start()] if m else q).strip()
    return [q, [cuerpo(x.strip(), None) for x in r.split('||') if x.strip()], marca]


def main():
    global donde
    libro = {'cast': reparto, 'chapters': [], 'side': [], 'charla': {}}
    ep = paso = zona = None
    con = True
    textos = 0
    for f in sorted(glob.glob(os.path.join(RAIZ, 'tools/historia/*.txt'))):
        ep = paso = zona = None
        for i, l in enumerate(open(f, encoding='utf8').read().split('\n'), 1):
            donde = f'{os.path.basename(f)}:{i}'
            l = l.strip()
            if not l or l.startswith('#'): continue
            if l.startswith('@'):
                c = [x.strip() for x in l[1:].split('|')]
                d = {'name': c[1], 'sex': c[2]}
                for w in c[3].split():
                    if w == 'gato': d['gato'] = True
                    elif re.fullmatch(r'h\d+', w): d['hair'] = int(w[1:])
                    elif re.fullmatch(r'e\d+', w): d['eyes'] = int(w[1:])
                    elif re.fullmatch(r'[fm]_\w+', w) and os.path.exists(f'{RAIZ}/assets/anime/{w}.glb'): d['a_body'] = w
                    elif os.path.exists(f'{RAIZ}/assets/anime/pelo_{w}.glb'): d['a_hair'] = w
                    else: error('aspecto ' + w)
                for kv in (c[4] if len(c) > 4 else '').split():
                    k, v = kv.split('=')
                    d[k] = v.split(',') if k == 'acc' else (v if k in ('top', 'bottom', 'mechon', 'shoes', 'a_tex') else num(v))
                reparto[c[0]] = d
            elif l.startswith('=='):
                c = [x.strip() for x in l[2:].split('|')]
                ep = {'id': c[0], 'name': c[2], 'jp': c[3], 'zone': c[1], 'at': lugar(c[4]), 'text': '', 'reward': int(c[5]), 'rep': int(c[6]), 'steps': [], 'next': []}
                if c[0][0] == 'a':
                    libro['chapters'].append(ep); ep['n'] = len(libro['chapters'])
                    if ep['id'] != 'a%02d' % ep['n']: error('orden de episodios')
                else:
                    ep['after'] = c[7]; libro['side'].append(ep)
                paso = zona = None; con = True
            elif l.startswith('~'): ep['text'] = l[1:].strip()
            elif l.startswith('>'): ep['next'].append(renglon(l[1:].strip()))
            elif l.startswith('%%'):
                zona = libro['charla'].setdefault(l[2:].strip(), []); ep = paso = None
            elif l.startswith('['):
                m = re.match(r'\[(\w+)([^\]]*)\]\s*(.*)$', l)
                if m[1] == 'akari': con = m[2].strip() != 'no'; continue
                if m[1] not in PASOS: error('paso ' + m[1]); continue
                a = {}
                for kv in m[2].split():
                    k, _, v = kv.partition('=')
                    a[k] = num(v) if v else True
                paso = {'t': PASOS[m[1]], 'text': m[3], **a}
                for k in ('at', 'to', 'from'):
                    if k in paso: lugar(str(paso[k]))
                if not con or paso.pop('espera', False) or paso['t'] == 'tail' and paso.get('who') == 'akari': paso['akari'] = False
                if 'con' in paso:
                    paso['con'] = [[num(x) for x in q.split(':')] for q in paso['con'].split(',')]
                    for q in paso['con']:
                        if q[0] not in reparto and q[0] not in ('yo', 'yo2'): error('personaje ' + q[0])
                        if len(q) > 3 and q[3] and q[3] not in ANIMOS: error('animo ' + q[3])
                        if len(q) > 4 and q[4] and q[4] not in GESTOS: error('gesto ' + q[4])
                if 'puesta' in paso and paso['puesta'] not in PUESTAS: error('puesta ' + paso['puesta'])
                if 'pose' in paso and paso['pose'] not in GESTOS: error('pose ' + paso['pose'])
                if 'who' in paso and paso['who'] not in reparto and paso['who'] != 'yo': error('personaje ' + str(paso['who']))
                for k in ('act', 'name', 'pie', 'do'):
                    if k in paso: paso[k] = str(paso[k]).replace('_', ' ')
                t = paso['t']
                falta = {'talk': ['at', 'who'], 'find': ['que', 'act'], 'luz': ['from', 'to'], 'guia': ['from', 'to'], 've': ['to'], 'tail': ['who', 'from', 'to'], 'dash': ['to', 'secs'], 'race': ['to', 'rivals'], 'fight': ['at', 'n'], 'game': ['kind', 'min', 'act', 'at'], 'foto': ['at'], 'deed': ['on'], 'use': ['act', 'wait'], 'sky': ['on']}.get(t, [])
                for k in falta:
                    if k not in paso: error(f'a {m[1]} le falta {k}')
                if not m[3] and t not in ('phone', 'cine', 'sky'): error('falta el objetivo')
                if t == 'find':
                    paso['what'] = paso.pop('que', ''); paso['spots'] = []; paso.setdefault('anim', 'take')
                    if paso['what'] not in QUE: error('cosa ' + paso['what'])
                if t == 'game':
                    if paso['kind'] not in MINI: error('juego ' + paso['kind'])
                    paso['args'] = {k: paso.pop(k) for k in ('rounds', 'set', 'do') if k in paso}
                if t == 'race':
                    paso['rivals'] = [[num(x) for x in q.split(':')] + [''] for q in paso['rivals'].split(',')]; paso.setdefault('need', 1)
                if t == 'sky': paso['on'] = bool(paso['on'])
                if t in ('talk', 'fight', 'phone', 've', 'luz', 'guia', 'foto'): paso['lines'] = []
                if t == 'cine': paso['shots'] = []; paso['title'] = 'titulo' in paso; paso.pop('titulo', 0)
                ep['steps'].append(paso)
            elif zona is not None: zona.append(l); textos += 1
            elif paso is None: error('suelto: ' + l[:40])
            elif l.startswith('- '):
                k, _, tx = l[2:].partition('|'); paso['spots'].append([lugar(k.strip()), tx.strip()]); textos += 1
            elif paso['t'] == 'cine':
                k, s, tx = l.split(' ', 2)
                if k not in ('rise', 'orbit', 'push'): error('toma ' + k)
                paso['shots'].append([k, num(s), tx]); textos += 1
            elif l.startswith('?'):
                o = opcion(l)
                if paso['lines'] and isinstance(paso['lines'][-1], dict) and 'op' in paso['lines'][-1]: paso['lines'][-1]['op'].append(o)
                else: paso['lines'].append({'op': [o]})
                textos += 1
            else:
                paso['lines'].append(cuerpo(l, paso)); textos += not l.startswith('*')
    marcas = set(re.findall(r"'marca', '(\w+)'", str(libro))) | {o[2] for e in libro['chapters'] + libro['side'] for s in e['steps'] for x in s.get('lines', []) if isinstance(x, dict) for o in x.get('op', [])}
    for q in set(re.findall(r"'si': '(\w+)'", str(libro))) - marcas - {'adulto'}: mal.append(f'nadie pone la marca «{q}»')
    for e in libro['chapters'] + libro['side']:
        if not e['steps'] or not e['text']: mal.append(e['id'] + ' vacio')
        for s in e['steps']:
            if s['t'] in ('talk', 'find') and not (s.get('lines') or s.get('spots')): mal.append(e['id'] + ' paso vacio: ' + s['text'])
    if mal:
        print('\n'.join(mal)); sys.exit(1)
    json.dump(libro, open(os.path.join(RAIZ, 'data/life/story.json'), 'w', encoding='utf8'), ensure_ascii=False, separators=(',', ':'))
    print(len(libro['chapters']), 'episodios,', len(libro['side']), 'cronicas,', sum(len(e['steps']) for e in libro['chapters'] + libro['side']), 'pasos,', textos, 'renglones,', len(reparto), 'personajes')


main()
