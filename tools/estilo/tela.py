#!/usr/bin/env python3
"""Tela de los noren: simula cuatro paños colgados con viento y guarda el movimiento en assets/real/tela.bin.

    python3 tools/estilo/tela.py CARPETA_DE_NEDO_BLENDER

La simulacion la hace https://github.com/Ni-zav/nedo-blender (GPL-3.0), que NO esta en este repositorio ni viaja con el juego: se baja aparte y solo
se usa aca, en la computadora de quien arma los recursos. Al juego llega el resultado: posiciones de una grilla, como una animacion cualquiera.

Formato: int32 ancho, alto, cuadros; despues, por cuadro, fila (0 = arriba) y columna, tres float16: corrimiento en metros (x, y, z). Los cuatro paños
van uno al lado del otro (NX columnas cada uno). La vuelta cierra: los ultimos cuadros se funden con los de antes del comienzo.
"""
import sys
from multiprocessing import Pool
from pathlib import Path
import numpy as np

sys.path.insert(0, sys.argv[1])
from nedo_sim.core import LearnedOptimizer, NedoSolver, SimConfig, SimControl, build_cloth_model, load_weights  # noqa: E402

NX, NY, W, H = 7, 13, 0.328, 0.66
FPS, CUADROS, FUNDE, SUB = 16, 80, 24, 6
SAL = Path(__file__).resolve().parents[2] / 'assets/real/tela.bin'


def pano(semilla):
    x, y = np.meshgrid(np.linspace(-W / 2, W / 2, NX), np.linspace(0, -H, NY), indexing='xy')
    v = np.stack([x.ravel(), y.ravel(), 0.004 * np.sin(x.ravel() / W * 9)], -1).astype(np.float32)
    f = []
    for j in range(NY - 1):
        for i in range(NX - 1):
            a = j * NX + i; f += [[a, a + NX, a + 1], [a + 1, a + NX, a + NX + 1]]
    pin = np.zeros(len(v), bool); pin[:NX] = True
    cfg = SimConfig(dt=1 / (FPS * SUB), iterations=8, density=0.25, tri_ke=60.0, tri_ka=60.0, edge_ke=2e-3, damping_rate=1.2, enable_self_collision=False, use_native=True)
    s = NedoSolver(build_cloth_model(v, np.array(f, np.int32), pinned=pin), RED, cfg); st = s.create_state(); ct = SimControl(pin_targets=v[pin].copy())
    rng = np.random.default_rng(semilla); ph = rng.uniform(0, 6.28, 5); out = []
    for q in range(FPS * 2 + CUADROS + FUNDE):
        for k in range(SUB):
            t = (q + k / SUB) / FPS
            r = 0.75 + 0.55 * np.sin(t * 1.25 + ph[0]) + 0.4 * np.sin(t * 2.9 + ph[1]) + 0.2 * np.sin(t * 6.1 + ph[2])      # rachas
            s.config.wind_velocity = (float(0.5 * np.sin(t * 0.9 + ph[3])), 0.0, float(0.75 * r)); s.config.wind_strength = 1.0
            s.step(st, ct)
        out.append(np.array(st.positions).reshape(NY, NX, 3) - v.reshape(NY, NX, 3) * [1, 1, 0])
    print('paño', semilla, s.backend_name, 'estira hasta', round(float(st.max_edge_ratio), 3), 'sale', np.array(out)[FPS * 2:, -1, :, 2].min().round(3), np.array(out)[FPS * 2:, -1, :, 2].max().round(3), flush=True)
    a = np.array(out)[FPS * 2:]
    k = np.linspace(0, 1, FUNDE)[:, None, None, None]; k = k * k * (3 - 2 * k)
    r = a[FUNDE:].copy(); r[-FUNDE:] = r[-FUNDE:] * (1 - k) + a[:FUNDE] * k      # el final desemboca en lo que venia antes del comienzo
    return r


RED = load_weights(Path(sys.argv[1]) / 'nedo_sim/weights/nedo_2026_12_05.npz')
if isinstance(RED, tuple): RED = LearnedOptimizer(*RED)
with Pool(4) as pool: d = np.concatenate(pool.map(pano, range(1, 5)), axis=2)
assert np.isfinite(d).all()
SAL.write_bytes(np.array([d.shape[2], d.shape[1], d.shape[0]], np.int32).tobytes() + d.astype(np.float16).tobytes())
print(SAL.name, d.shape, SAL.stat().st_size, 'bytes; salto al cerrar', np.abs(d[0] - d[-1]).max().round(4), 'paso normal', np.abs(np.diff(d, axis=0)).max().round(4))
