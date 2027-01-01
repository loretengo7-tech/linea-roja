#!/usr/bin/env python3
"""Achica la actualizacion sin cambiar nada de lo que se ve: se corre despues de importar y antes de exportar el parche.

    python3 tools/ci/aligera.py <base.pck> <commit de la base>

1. Un .glb que no cambio se importa con otros bytes cada vez, y entraba igual en el paquete: se repone el importado que ya tiene la app.
2. Las mallas y escenas que si cambiaron se recomprimen en bloques grandes (tools/recomprime.py): al leerlas son identicas byte por byte.
"""
import hashlib, re, struct, subprocess, sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
R = Path(__file__).resolve().parents[2]; sys.path.insert(0, str(R / 'tools'))


def lugares(p):
    """{ruta: (posicion, tamaño, md5)} de un .pck."""
    with open(p, 'rb') as f:
        assert f.read(4) == b'GDPC'
        ver, *_ = struct.unpack('<4I', f.read(16)); fl, base = struct.unpack('<IQ', f.read(12))
        if ver >= 3: d, = struct.unpack('<Q', f.read(8)); f.seek(d)
        else: f.read(64)
        n, = struct.unpack('<I', f.read(4)); o = {}
        for _ in range(n):
            k, = struct.unpack('<I', f.read(4)); s = f.read(k).rstrip(b'\0').decode(); off, sz = struct.unpack('<QQ', f.read(16)); md = f.read(16).hex(); f.read(4)
            o[s.removeprefix('res://')] = (off + (base if fl & 2 else 0), sz, md)
    return o


def repone(base, commit):
    git = lambda *a: subprocess.run(['git', '-C', str(R), *a], check=True, capture_output=True, text=True).stdout.split('\n')
    cambio = set(git('diff', '--name-only', commit, 'HEAD')) | {x[3:] for x in git('status', '--porcelain')}
    de = {hashlib.md5(('res://' + l).encode()).hexdigest(): l for l in git('ls-files')}; n = mb = 0
    with open(base, 'rb') as f:
        for k, (off, sz, md) in lugares(base).items():
            m = re.match(r'\.godot/imported/.*-([0-9a-f]{32})\.(scn|res)$', k); p = R / k
            if not m or not p.exists() or m[1] not in de or {de[m[1]], de[m[1]] + '.import'} & cambio: continue
            hoy = p.read_bytes(); h = hashlib.md5(hoy).hexdigest(); nota = p.with_name(re.sub(r'\.(scn|res)$', '.md5', p.name))
            if h == md or not nota.exists() or h not in nota.read_text(): continue
            f.seek(off); b = f.read(sz); assert hashlib.md5(b).hexdigest() == md, k
            p.write_bytes(b); nota.write_text(nota.read_text().replace(h, md)); n += 1; mb += sz / 1e6
    print(f'repuestos de la base: {n} archivos, {mb:.1f} MB que ya no viajan')


def distintas(base):
    b = lugares(base); o = []
    for p in [*(R / 'assets').rglob('*.res'), *(R / '.godot/imported').glob('*.scn'), *(R / '.godot/imported').glob('*.res')]:
        k = str(p.relative_to(R))
        if p.stat().st_size > 50000 and (k not in b or b[k][2] != hashlib.md5(p.read_bytes()).hexdigest()): o.append(p)
    return o


if __name__ == '__main__':
    import os
    os.chdir(R); repone(sys.argv[1], sys.argv[2])
    from recomprime import uno
    l = distintas(sys.argv[1]); a = d = 0
    with ProcessPoolExecutor(int(os.environ.get('NUCLEOS', os.cpu_count()))) as e:
        for p, x, y in e.map(uno, l, chunksize=4): a += x; d += y
    print(f'recomprimidos: {len(l)} archivos, {a / 1e6:.1f} -> {d / 1e6:.1f} MB')
