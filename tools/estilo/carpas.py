#!/usr/bin/env python3
"""Koinobori: simula cuatro mangas de tela atadas por la boca con viento a rachas y guarda como se mueven en assets/real/carpas.bin.

    python3 tools/estilo/carpas.py CARPETA_DE_NEDO_BLENDER

Igual que tela.py: la cuenta la hace nedo-blender (GPL-3.0), que no esta en el repositorio ni viaja con el juego.
Formato: int32 columnas, filas, cuadros; por cuadro, fila (dos por carpa: borde de arriba y de abajo, la de mas arriba primero) y columna (desde el mastil),
tres float16: corrimiento en metros (costado, alto, largo). La vuelta cierra.
"""
import sys
from multiprocessing import Pool
import os
for q in ("OMP_NUM_THREADS", "OPENBLAS_NUM_THREADS"): os.environ[q] = "1"      # con mas hilos los procesos se traban entre si
from pathlib import Path
import numpy as np

sys.path.insert(0, sys.argv[1])
from nedo_sim.core import LearnedOptimizer, NedoSolver, SimConfig, SimControl, build_cloth_model, load_weights  # noqa: E402

NX, NY, LARGO, ALTO = 19, 4, 9.0, 1.4
FPS, CUADROS, FUNDE, SUB = 12, 84, 24, 6
SAL = Path(__file__).resolve().parents[2] / 'assets/real/carpas.bin'


def manga(semilla):
    z, y = np.meshgrid(np.linspace(0, LARGO, NX), np.linspace(ALTO / 2, -ALTO / 2, NY), indexing='xy')
    # se simula a un tercio de tamaño: los pesos aprendidos son para ropa
    E = 1 / 3
    v = np.stack([0.02 * np.sin(z.ravel() * 1.3 + semilla), y.ravel() * E, z.ravel() * E], -1).astype(np.float32)
    f = []
    for j in range(NY - 1):
        for i in range(NX - 1):
            a = j * NX + i; f += [[a, a + NX, a + 1], [a + 1, a + NX, a + NX + 1]]
    pin = np.zeros(len(v), bool); pin[::NX] = True
    cfg = SimConfig(dt=1 / (FPS * SUB), iterations=10, density=0.16, tri_ke=90.0, tri_ka=90.0, edge_ke=4e-2, damping_rate=2.2, enable_self_collision=False, use_native=True)
    s = NedoSolver(build_cloth_model(v, np.array(f, np.int32), pinned=pin), RED, cfg); st = s.create_state(); ct = SimControl(pin_targets=v[pin].copy())
    rng = np.random.default_rng(semilla); ph = rng.uniform(0, 6.28, 6); out = []
    for q in range(FPS * 4 + CUADROS + FUNDE):
        for k in range(SUB):
            t = (q + k / SUB) / FPS
            r = 1.0 + 0.28 * np.sin(t * 0.9 + ph[0]) + 0.16 * np.sin(t * 2.3 + ph[1])
            # nedo solo empuja de frente a la tela: el arrastre a lo largo de la manga inflada va como un peso hacia atras
            g = np.array((float(0.5 * np.sin(t * 1.6 + ph[2])), float(-2.0 + 0.9 * np.sin(t * 1.3 + ph[4])), float(8.5 * r))); s.config.gravity = float(np.linalg.norm(g)); s.config.gravity_dir = tuple(float(q) for q in g / np.linalg.norm(g))
            s.config.wind_velocity = (float(0.30 * np.sin(t * 2.6 + ph[3]) + 0.22 * np.sin(t * 5.3 + ph[5])), 0.0, 0.0); s.config.wind_strength = 1.0
            s.step(st, ct)
        out.append((np.array(st.positions) - np.stack([0 * z.ravel(), y.ravel() * E, z.ravel() * E], -1)).reshape(NY, NX, 3)[[0, -1]] / E)
    a = np.array(out)[FPS * 4:]
    k = np.linspace(0, 1, FUNDE)[:, None, None, None]; k = k * k * (3 - 2 * k)
    r = a[FUNDE:].copy(); r[-FUNDE:] = r[-FUNDE:] * (1 - k) + a[:FUNDE] * k
    print('manga', semilla, 'estira', round(float(st.max_edge_ratio), 3), 'cola: costado', r[:, :, -1, 0].min().round(2), r[:, :, -1, 0].max().round(2), 'alto', r[:, :, -1, 1].min().round(2), r[:, :, -1, 1].max().round(2), 'largo', r[:, :, -1, 2].min().round(2))
    return r


RED = load_weights(Path(sys.argv[1]) / 'nedo_sim/weights/nedo_2026_12_05.npz')
if isinstance(RED, tuple): RED = LearnedOptimizer(*RED)
with Pool(4) as pool: d = np.concatenate(pool.map(manga, range(1, 5)), axis=1)
assert np.isfinite(d).all()
SAL.write_bytes(np.array([d.shape[2], d.shape[1], d.shape[0]], np.int32).tobytes() + d.astype(np.float16).tobytes())
print(SAL.name, d.shape, SAL.stat().st_size, 'bytes; salto al cerrar', np.abs(d[0] - d[-1]).max().round(3), 'paso normal', np.abs(np.diff(d, axis=0)).max().round(3))
