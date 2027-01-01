#!/usr/bin/env python3
"""Piezas del aeropuerto hechas de modelos libres (CC BY, ver LICENCIAS.md): las aligera y pasa textura y brillo al color del vertice,
con el alfa que entiende shaders/terminal.gdshader (6 acero, 1 pintado, 10 cuero). Asi van en un solo material y sin texturas.

    python3 tools/pais/aeropuerto_piezas.py <carpeta con los .glb>      # deja assets/pais/aeropuerto.glb

Los .glb originales no van en el repositorio de `main`: se bajan de los enlaces de LICENCIAS.md. Necesita trimesh, fast-simplification, scipy, rtree y pillow.
"""
import sys
from pathlib import Path
import fast_simplification as fs, numpy as np, trimesh
from scipy.spatial import cKDTree

SAL = Path(__file__).resolve().parents[2] / 'assets/pais/aeropuerto.glb'
# nombre: (archivo, partes que van o None, partes que no, triangulos, escala, (centra x, centra z), cuero)
PIEZAS = {
    'mostrador': ('mostrador_checkin', None, {'Object_12', 'Object_11', 'Object_10', 'Object_9'}, 5200, 1.0, None, False),
    'asientos': ('asientos_azules_x4', None, set(), 1900, 0.042, 'base', True),
    'carrito': ('carrito_equipaje', None, set(), 2600, 1.0, 'base', False),
    'manga': ('manga_embarque', None, set(), 6000, 1.0, None, False),
    'tractor': ('tractor_y_carro_valijas', {'Object_14', 'Object_13', 'Object_12', 'Object_11', 'Object_10', 'Object_9', 'Object_8', 'Object_7'}, set(), 6500, 1.0, None, False),
    'carro': ('tractor_y_carro_valijas', {'Object_6', 'Object_5', 'Object_4', 'Object_3', 'Object_2', 'Object_1', 'Object_0'}, set(), 3600, 1.0, 'base', False),
}


def muestra(tex, uv):
    a = np.asarray(tex.convert('RGB'), np.float32); h, w = a.shape[:2]
    return a[(((1 - uv[:, 1]) % 1) * (h - 1)).astype(int), ((uv[:, 0] % 1) * (w - 1)).astype(int)]


def junta(carpeta, arch, van, no):
    s = trimesh.load(carpeta / (arch + '.glb'), process=False); V, F, P, C, M = [], [], [], [], []; n = 0
    for nodo in s.graph.nodes_geometry:
        T, k = s.graph[nodo]
        if k in no or van is not None and k not in van: continue
        m = s.geometry[k]; mt = m.visual.material; v = trimesh.transform_points(m.vertices, T); f = m.faces
        if np.linalg.det(T[:3, :3]) < 0: f = f[:, ::-1]
        # cuatro muestras por cara: el color de la zona y no el de una rayita
        for w in ((1/3, 1/3, 1/3), (.6, .2, .2), (.2, .6, .2), (.2, .2, .6)):
            w = np.array(w); P.append((v[f] * w[:, None]).sum(1))
            if getattr(mt, 'baseColorTexture', None) is not None:
                uv = (np.asarray(m.visual.uv)[f] * w[:, None]).sum(1); C.append(muestra(mt.baseColorTexture, uv)); M.append(muestra(mt.metallicRoughnessTexture, uv)[:, 2])
            else:
                b = np.asarray(mt.baseColorFactor if mt.baseColorFactor is not None else (200, 200, 200, 255), np.float32)[:3]
                C.append(np.tile(b, (len(f), 1))); M.append(np.zeros(len(f)))
        V.append(v); F.append(f + n); n += len(v)
    return np.vstack(V), np.vstack(F), np.vstack(P), np.vstack(C), np.concatenate(M)


def hace(carpeta, nombre):
    arch, van, no, tris, esc, centro, cuero = PIEZAS[nombre]
    v, f, p, c, met = junta(carpeta, arch, van, no); tam = np.ptp(v, 0).max()
    q = trimesh.Trimesh(v, f, process=False); q.merge_vertices(merge_tex=True, merge_norm=True, digits_vertex=int(np.ceil(-np.log10(tam * 2e-5))))
    q.update_faces(q.nondegenerate_faces())
    vs, fa = np.asarray(q.vertices), np.asarray(q.faces)
    if len(fa) > tris: vs, fa = fs.simplify(vs.astype(np.float32), fa.astype(np.int32), target_count=tris, agg=5)
    r = trimesh.Trimesh(vs, fa, process=False); r.update_faces(r.nondegenerate_faces()); vs, fa = np.asarray(r.vertices, float), np.asarray(r.faces)
    # color de cada cara: la mediana de las muestras mas cercanas
    _, i = cKDTree(p).query(vs[fa].mean(1), k=7); col = np.median(c[i], 1); me = np.median(met[i], 1)
    nf = r.face_normals
    # normales suaves salvo en los cantos (35 grados)
    inc = [[] for _ in vs]
    for k, t in enumerate(fa):
        for x in t: inc[x].append(k)
    ar = r.area_faces; no_ = np.zeros((len(fa), 3, 3))
    for k, t in enumerate(fa):
        for j, x in enumerate(t):
            g = np.array(inc[x]); g = g[nf[g] @ nf[k] > 0.82]; z = (nf[g] * ar[g, None]).sum(0) if len(g) else nf[k]; no_[k, j] = z / max(np.linalg.norm(z), 1e-12)
    vs = vs * esc; lo, hi = vs.min(0), vs.max(0)
    if centro == 'base': vs = vs - [(lo[0] + hi[0]) / 2, lo[1], (lo[2] + hi[2]) / 2]
    lum = col.mean(1); azul = (np.ptp(col, 1) > 38)
    cod = np.where((me > 110) & (lum > 70) & ~azul, 6, 10 if cuero else 1); cod = np.where((cod == 10) & ~azul, 6 if cuero else 1, cod)
    if nombre == 'tractor': cod[:] = 1
    a = np.concatenate([np.clip(col, 0, 255), (cod / 16 * 255)[:, None]], 1).round().astype(np.uint8)
    print(f'{nombre:10} {len(f):6} -> {len(fa):5} triangulos, {np.ptp(vs, 0).round(2)} m, acero {np.mean(cod == 6):.0%}, color medio {col.mean(0).round()}')
    m = trimesh.Trimesh(vs[fa].reshape(-1, 3), np.arange(len(fa) * 3).reshape(-1, 3), vertex_normals=no_.reshape(-1, 3), vertex_colors=np.repeat(a, 3, 0), process=False)
    return m


if __name__ == '__main__':
    e = trimesh.Scene()
    for n in PIEZAS: e.add_geometry(hace(Path(sys.argv[1]), n), node_name=n, geom_name=n)
    SAL.write_bytes(e.export(file_type='glb')); print(SAL.name, SAL.stat().st_size // 1024, 'KB')
