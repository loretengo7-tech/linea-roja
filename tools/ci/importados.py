#!/usr/bin/env python3
"""Godot no vuelve a importar un archivo si solo cambio su .import (calidad, tamaño, guion de importacion): con la cache de Actions
quedaba la version vieja y asi se publico la 2.1.7 con cinco autos sin volante aparte.

    python3 tools/ci/importados.py antes      antes de --import: borra la huella de lo que se importo con otros ajustes, para que se rehaga
    python3 tools/ci/importados.py despues    despues de --import: anota con que ajustes quedo cada uno (viaja dentro de la misma cache)
"""
import hashlib, json, re, subprocess, sys
from pathlib import Path
R = Path(__file__).resolve().parents[2]; I = R / '.godot/imported'; N = I / 'ajustes.json'
BASE = 'ff6e192f13b31ac08b76a7250007935579a5b664'      # commit de la app base 22


def ajustes():
    """{archivo: huella de lo que decide como se importa}"""
    o = {}
    for l in subprocess.run(['git', '-C', str(R), 'ls-files', '*.import'], check=True, capture_output=True, text=True).stdout.split('\n'):
        if not l: continue
        t = (R / l).read_text()
        q = t[t.index('[params]'):] if '[params]' in t else t
        g = re.search(r'^import_script/path="res://(.+)"', q, re.M)
        if g: q += (R / g[1]).read_text()      # si cambia el guion, tambien
        o[l[:-7]] = hashlib.md5((re.search(r'^importer=.*$', t, re.M)[0] + q).encode()).hexdigest()
    return o


if __name__ == '__main__':
    a = ajustes()
    if sys.argv[1] == 'despues': N.write_text(json.dumps(a)); print(len(a), 'archivos anotados'); sys.exit()
    n = 0
    if N.exists(): v = json.loads(N.read_text())
    else:      # cache de antes de este arreglo: se rehace todo lo que cambio de ajustes, o es nuevo, desde la app instalada
        subprocess.run(['git', '-C', str(R), 'fetch', '-q', '--depth', '1', 'origin', BASE], check=True)
        c = set(subprocess.run(['git', '-C', str(R), 'diff', '--name-only', BASE, 'HEAD', '--', '*.import'], check=True, capture_output=True, text=True).stdout.split('\n'))
        v = {k: h for k, h in a.items() if k + '.import' not in c}
    for k, h in a.items():
        m = I / f"{Path(k).name}-{hashlib.md5(('res://' + k).encode()).hexdigest()}.md5"
        if v.get(k) != h and m.exists(): m.unlink(); n += 1
    print(n, 'archivos se importan de nuevo por tener otros ajustes')
