#!/usr/bin/env python3
"""El avion de Akai Yoru Air y su cabina. Uso: python3 -I tools/avion.py CARPETA   (CARPETA/avion2/m.glb y CARPETA/cabina/m.glb, de Sketchfab, CC BY; creditos en LICENCIAS.md; necesita bpy)
Sale assets/anime/avion/avion.glb (cuerpo, alas, tren, cabina) + avion.webp. Mira a -Z; el piso de la cabina queda en y = PISO. La pintura es propia: el hilo rojo a lo largo y la luna en la cola.
COLOR.a = 0: da luz de noche."""
import sys, os
import numpy as np
from PIL import Image, ImageDraw, ImageFont
AQ = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [AQ, AQ + '/estilo']; ARG = sys.argv[1]; sys.argv = sys.argv[:1] + ['']
import pueblito_modelos as pm
from leer_glb import leer
R = os.path.dirname(AQ) + '/assets/anime/avion/'; W, H = 2048, 1024
PISO, CZ = 3.45, 7.0      # altura del piso de la cabina y donde queda su centro a lo largo
hexa = lambda h: np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)]) / 255


def pintura(imgs):
    a = np.asarray(imgs[0].convert('RGB').resize((1024, 1024)), float); r, g, b = a[..., 0], a[..., 1], a[..., 2]
    for y0, y1, x0, x1 in ((180, 222, 130, 285), (180, 222, 640, 850), (515, 552, 130, 285), (515, 552, 640, 850), (815, 870, 350, 490)):      # marcas del fabricante: afuera
        z = a[y0:y1, x0:x1]; az = z[..., 2] > z[..., 0] + 60; vivo = az & (z[..., 1] > 90); z[~vivo] = 222
    a[(a.min(-1) > 205)] = (250, 249, 246); az = b > r + 40; a[az] = (214, 36, 40)      # lo celeste pasa a ser el hilo rojo
    os_ = (a.max(-1) < 150) & ~az; a[os_] = a[os_] * .55 + np.array([18, 26, 48]) * .45
    f = Image.fromarray(np.uint8(a.clip(0, 255)))
    for sx in range(2):      # el hilo, mas grueso
        c = np.asarray(f, float).copy(); m = (c[..., 0] > 190) & (c[..., 1] < 90)
        for dy, dx in ((1, 0), (-1, 0), (2, 0), (-2, 0)): m = m | np.roll(np.roll(m, dy, 0), dx, 1)
        c[m] = (214, 36, 40); f = Image.fromarray(np.uint8(c))
    o = Image.new('RGB', (W, H), (250, 249, 246)); o.paste(f, (0, 0)); al = np.asarray(imgs[9].convert('RGB').resize((512, 512)), float); al[al.min(-1) > 205] = (236, 238, 242); o.paste(Image.fromarray(np.uint8(al)), (1024, 0))
    c = np.asarray(imgs[1].convert('RGB').resize((512, 512)), float); d = np.full_like(c, (204, 28, 36)); d[c.min(-1) > 205] = (204, 28, 36); d[(abs(c - 155).max(-1) < 14)] = (150, 18, 28); cola = Image.fromarray(np.uint8(d)); D = ImageDraw.Draw(cola)
    for x, y in ((118, 330), (394, 178)): D.ellipse((x - 58, y - 58, x + 58, y + 58), fill=(255, 246, 228)); D.ellipse((x - 58 + 22, y - 58 - 12, x + 58 + 22, y + 58 - 12), fill=(204, 28, 36))
    o.paste(cola, (1536, 0)); return o


def cabina():
    """tubo por dentro: paredes con ventanillas de verdad (agujeros), portaequipajes, techo con luz, piso, mamparas"""
    V, C = [], []; q = lambda a, b, c, d, col, luz=1.: (V.extend([a, b, c, a, c, d]), C.extend([[*(hexa(col) if isinstance(col, str) else col), luz]] * 6))
    def caja(c, s, col, luz=1.):
        x, y, z = c; a, b, d = np.array(s) / 2; P = lambda i, j, k: (x + i * a, y + j * b, z + k * d)
        for f in (((-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1)), ((1, -1, -1), (-1, -1, -1), (-1, 1, -1), (1, 1, -1)), ((1, -1, 1), (1, -1, -1), (1, 1, -1), (1, 1, 1)), ((-1, -1, -1), (-1, -1, 1), (-1, 1, 1), (-1, 1, -1)), ((-1, 1, 1), (1, 1, 1), (1, 1, -1), (-1, 1, -1)), ((-1, -1, -1), (1, -1, -1), (1, -1, 1), (-1, -1, 1))): q(*[P(*k) for k in f], col, luz)
    RA, CY, P, N = 2.32, .98, .86, 13; L = P * N; Z0 = -L / 2; pared = lambda s, t, r=RA: (np.sqrt(max(r * r - (t - CY) ** 2, .01)) * s, t)
    for s in (-1, 1):
        for i in range(N):
            zc = Z0 + (i + .5) * P; y0, y1 = 0., 1.80; yc = 1.13; M = 32; an = np.linspace(0, 2 * np.pi, M + 1); se = lambda v: np.sign(v) * abs(v) ** .62
            ho = [(zc + .175 * se(np.cos(k)), yc + .265 * se(np.sin(k))) for k in an]; mo = [(zc + .225 * se(np.cos(k)), yc + .315 * se(np.sin(k))) for k in an]; bo = []
            for k in an: c, d = np.cos(k), np.sin(k); e = max(abs(c), abs(d)); bo.append((zc + c / e * P / 2, yc + (d / e * (y1 - yc) if d > 0 else d / e * (yc - y0))))
            W3 = lambda z, y, r=RA: (*pared(s, y, r), z)
            for k in range(M):
                q(W3(*bo[k]), W3(*bo[k + 1]), W3(*mo[k + 1]), W3(*mo[k]), 'eceae6'); q(W3(*mo[k], RA - .012), W3(*mo[k + 1], RA - .012), W3(*ho[k + 1], RA + .02), W3(*ho[k], RA + .02), 'd3d6dc'); q(W3(*ho[k], RA + .02), W3(*ho[k + 1], RA + .02), W3(*ho[k + 1], RA + .14), W3(*ho[k], RA + .14), 'b4b8c2')
            caja((s * 1.55, 1.985, zc), (1.02, .34, P - .02), 'f6f4f0'); caja((s * 1.03, 1.93, zc), (.03, .04, .2), 'a9adb8'); caja((s * 1.45, 1.79, zc), (.62, .05, .30), 'cfd3da'); caja((s * 1.30, 1.76, zc), (.06, .02, .06), 'fff1cf', 0.)
        for k, (a, b) in enumerate((((1.06, 2.15), (.62, 2.28)), ((.62, 2.28), (0, 2.32)))): q((s * a[0], a[1], Z0), (s * a[0], a[1], -Z0), (s * b[0], b[1], -Z0), (s * b[0], b[1], Z0), 'fbf9f4' if k else 'ffd9b8', 1. if k else 0.)
        q((s * 2.05, .001, Z0), (s * .34, .001, Z0), (s * .34, .001, -Z0), (s * 2.05, .001, -Z0), '46506a')
    q((-.34, .004, Z0), (.34, .004, Z0), (.34, .004, -Z0), (-.34, .004, -Z0), '2f3750')
    for s in (-1, 1): q((s * .33, .008, Z0), (s * .30, .008, Z0), (s * .30, .008, -Z0), (s * .33, .008, -Z0), 'ffe2b0', 0.)
    for e in (-1, 1):      # mamparas: cortina roja al medio, pantalla y cartel
        z = Z0 * -e; caja((-1.42, 1.15, z), (2.0, 2.4, .08), 'efece6'); caja((1.42, 1.15, z), (2.0, 2.4, .08), 'efece6'); caja((0, 2.22, z), (.9, .3, .08), 'efece6')
        for k in range(9): caja((-.36 + k * .09, 1.04, z + e * .02 + (.02 if k % 2 else 0)), (.092, 2.06, .03), 'b8242e' if k % 2 else 'a01c28')
        caja((0, 2.22, z - e * .06), (.62, .16, .02), 'ffd36b', 0.)
        for s in (-1, 1): caja((s * 1.3, 1.55, z - e * .06), (.86, .5, .03), '1b2036'); caja((s * 1.3, 1.55, z - e * .078), (.8, .44, .01), '6f8fd8', 0.)
    return np.array(V, float), np.array(C, float), P, N, Z0


def main():
    os.makedirs(R, exist_ok=True); P, imgs, tex, j = leer(ARG + '/avion2/m.glb'); hoja = pintura(imgs); LUG = {0: (0, 0, 1024), 10: (1024, 0, 512), 1: (1536, 0, 512)}; x = 1024; y = 512
    for m, im in {2: 2, 4: 4, 3: 3, 25: 21, 26: 22, 23: 20, 7: 7, 17: 16, 11: 10, 22: 6}.items():
        hoja.paste(pm.pintada(imgs[im].convert('RGBA'), 200, 1.).convert('RGB').resize((200, 200)), (x + 2, y + 2)); LUG[m] = (x + 2, y + 2, 200); x += 204
        if x > W - 204: x = 1024; y += 204
    GR = {'cuerpo': {0: 1500, 1: 400, 2: 500, 4: 420, 11: 60}, 'alas': {10: 1480, 3: 300, 25: 420, 26: 420, 23: 420, 7: 500, 17: 520, 21: 120, 20: 120}, 'tren': {15: 520, 5: 420, 16: 220, 14: 100, 6: 90}}; sup = []
    for g, ms in GR.items():
        V_, U_, C_ = [], [], []
        for m, n in ms.items():
            Q = [p for p in P if p[1] == m]; tot = sum(len(p[5]) for p in Q)
            for _, _, V, N, U, T in Q:
                V = np.asarray(V, float); U = np.asarray(U if U is not None and len(U) else np.zeros((len(V), 2)), float); f = np.array(j['materials'][m].get('pbrMetallicRoughness', {}).get('baseColorFactor', [1, 1, 1, 1]), float); C = np.tile([1., 1., 1., 1.] if m in LUG else [.16, .17, .2, 1.] if m in (15, 6) else [.62, .64, .68, 1.], (len(V), 1))
                v, u, c = pm.simplificar(V, U, C, T, max(12, n * len(T) / tot)); u = u.reshape(-1, 3, 2); u = u - np.floor(u.min(1, keepdims=True) + 1e-4); u = np.clip(u, .003, .997).reshape(-1, 2)
                if m in LUG: a, b, k = LUG[m]; u = (u * k + [a, b]) / [W, H]
                else: u = np.full_like(u, .5) * 0 + [(W - 6) / W, (H - 6) / H]
                V_.append(v.reshape(-1, 3)); U_.append(u); C_.append(c.reshape(-1, 4))
        V, U, C = map(np.concatenate, (V_, U_, C_)); V = np.column_stack([-(V[:, 2] + 4.04), V[:, 1], V[:, 0]]); sup.append((g, V, pm.normales(V), U, C)); print(g, len(V) // 3, V.min(0).round(1), V.max(0).round(1))
    hoja.paste((255, 255, 255), (W - 24, H - 24, W, H)); bl = [(W - 6) / W, (H - 6) / H]
    V, C, PA, N, Z0 = cabina(); As, Ac = [], []; Pc, _, _, jc = leer(ARG + '/cabina/m.glb')
    for nom, m, v, n, u, t in Pc:      # un asiento triple del modelo, repintado
        v = np.asarray(v, float)
        if v[:, 2].max() > 30 or v[:, 2].min() < -50 or abs(v[:, 0]).max() > 82 or v[:, 1].max() > 125 or 'UnderSeat' in nom: continue
        col = 'c62a34' if 'HeadBack' in nom else 'c9ccd4' if m == 1 or 'Latch' in nom else 'dcdee4' if 'Tray' in nom or 'BackCover' in nom else '26345c' if 'Pocket' not in nom else '1c2746'
        k, _, _ = pm.simplificar(v / 100, np.zeros((len(v), 2)), np.ones((len(v), 4)), t, max(8, len(t) * (.04 if 'Tray' in nom else .10 if 'Head' in nom else .4 if len(t) < 100 else .20))); k = k.reshape(-1, 3); As.append(np.column_stack([-k[:, 0], k[:, 1], -k[:, 2]])); Ac.append(np.tile([*hexa(col), 1.], (len(k), 1)))
    As, Ac = np.concatenate(As), np.concatenate(Ac); print('asiento', len(As) // 3)
    nr = [pm.normales(V)]; As_n = pm.normales(As); VV, CC = [V], [C]
    for i in range(N):
        for s in (-1, 1): VV.append(As + [s * 1.18, 0, Z0 + (i + .62) * PA]); CC.append(Ac); nr.append(As_n)
    V, C, Nn = np.concatenate(VV), np.concatenate(CC), np.concatenate(nr); V = V + [0, PISO, CZ]; sup.append(('cabina', V, Nn, np.tile(bl, (len(V), 1)), C)); print('cabina', len(V) // 3)
    pm.guardar(R + 'avion.glb', sup); hoja.save(R + 'avion.webp', quality=88); print('KB', os.path.getsize(R + 'avion.glb') // 1024, os.path.getsize(R + 'avion.webp') // 1024)
main()
