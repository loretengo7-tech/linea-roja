"""Lee el indice de un .pck de Godot 4: python3 -I tools/pck.py a.pck [b.pck]   -> tamaños por carpeta, o diferencias entre dos."""
import struct, sys


def indice(p):
    with open(p, 'rb') as f:
        assert f.read(4) == b'GDPC'
        ver, a, b, c = struct.unpack('<4I', f.read(16)); fl, base = struct.unpack('<IQ', f.read(12))
        if ver >= 3: d, = struct.unpack('<Q', f.read(8)); f.seek(d)
        else: f.read(64)
        n, = struct.unpack('<I', f.read(4)); o = {}
        for _ in range(n):
            k, = struct.unpack('<I', f.read(4)); s = f.read(k).rstrip(b'\0').decode(); off, sz = struct.unpack('<QQ', f.read(16)); md = f.read(16).hex(); q, = struct.unpack('<I', f.read(4)); o[s] = (sz, md, q)
    return o


if __name__ == '__main__':
    A = indice(sys.argv[1])
    if len(sys.argv) > 2:
        B = indice(sys.argv[2]); d = sorted(k for k in A.keys() | B.keys() if A.get(k, (0, 0))[:2] != B.get(k, (0, 0))[:2])
        print(len(A), len(B), 'distintos:', len(d), sum(B.get(k, (0,))[0] for k in d) / 1e6, 'MB'); [print(' ', k, A.get(k), B.get(k)) for k in d[:40]]
    else:
        g = {}
        for k, v in A.items(): e = k.rsplit('.', 1)[-1]; g[e] = g.get(e, 0) + v[0]
        print(len(A), 'archivos', sum(v[0] for v in A.values()) / 1e6, 'MB'); [print('  %8.1f MB .%s' % (v / 1e6, k)) for k, v in sorted(g.items(), key=lambda x: -x[1])[:10]]
        [print('  %8.1f MB %s' % (v[0] / 1e6, k)) for k, v in sorted(A.items(), key=lambda x: -x[1][0])[:45]]
