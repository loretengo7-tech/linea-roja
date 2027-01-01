#!/usr/bin/env python3
"""Recomprime los .res y los modelos ya importados (.godot/imported/*.scn) de Godot sin cambiar su contenido: el motor los guarda en bloques de 4 KB, que casi no comprimen; el formato admite bloques mas grandes.

    python3 tools/recomprime.py [--ver] [archivo.res ...]      # sin archivos: todos los de assets/ de mas de 100 KB y los importados

Lo corre la compilacion de iPhone antes de exportar: en el repositorio quedan como los guarda el motor. Lo que se lee es identico byte por byte; lo comprueba antes de escribir. Necesita `pip install zstandard`.
"""
import hashlib, struct, sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import zstandard as z

BLOQUE = 1 << 20


def abre(b):
    assert b[:4] == b'RSCC'
    modo, bs, total = struct.unpack('<3I', b[4:16])
    assert modo == 2, 'no es zstd'
    n = total // bs + 1
    t = struct.unpack('<%dI' % n, b[16:16 + 4 * n]); i = 16 + 4 * n; o = []
    for k, c in enumerate(t):
        q = bs if k < n - 1 else total % bs
        if q: o.append(z.ZstdDecompressor().decompress(b[i:i + c], max_output_size=bs))
        i += c
    r = b''.join(o); assert len(r) == total
    return bs, r


def cierra(r, bs=BLOQUE, nivel=19):
    c = [z.ZstdCompressor(level=nivel).compress(r[i:i + bs]) for i in range(0, len(r), bs)]
    if len(r) % bs == 0: c.append(b'')
    return b'RSCC' + struct.pack('<3I', 2, bs, len(r)) + struct.pack('<%dI' % len(c), *map(len, c)) + b''.join(c) + b'RSCC'


def uno(p):
    b = p.read_bytes()
    if b[:4] != b'RSCC': return p, len(b), len(b)
    bs, r = abre(b)
    if bs == BLOQUE: return p, len(b), len(b)
    o = cierra(r); assert abre(o)[1] == r
    if len(o) < len(b) and '--ver' not in sys.argv:
        p.write_bytes(o); m = p.with_suffix('.md5')      # la huella que mira Godot para no reimportar
        if m.exists():
            t = m.read_text(); v, w = hashlib.md5(b).hexdigest(), hashlib.md5(o).hexdigest()
            if v in t: m.write_text(t.replace(v, w))
            else: p.write_bytes(b); return p, len(b), len(b)
    return p, len(b), min(len(o), len(b))


if __name__ == '__main__':
    l = [Path(x) for x in sys.argv[1:] if x != '--ver'] or [p for p in Path('assets').rglob('*.res') if p.stat().st_size > 100000] + [p for e in ('scn', 'res') for p in Path('.godot/imported').glob('*.' + e)]
    a = d = 0
    with ThreadPoolExecutor(2) as e:
        for p, x, y in e.map(uno, l): a += x; d += y
    print('%d archivos: %.1f -> %.1f MB' % (len(l), a / 1e6, d / 1e6))
