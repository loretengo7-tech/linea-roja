"""Dibujos compartidos por las replicas de los tres barrios: placas, afiches, pantallas animadas. Los nombres son inventados."""
import functools, math
import numpy as np
import afiches, anime
from replicas import arco
from replica_arte import Lienzo, mez, rgb, INK, fuente
P = functools.partial


@functools.lru_cache(None)
def poster(i): return afiches.poster(i) if i in (5, 8) else anime.foto(i)      # el plato de ramen y la lata siguen dibujados; lo demas es anime de verdad
def cara(i, x=.19, y=.04, w=.62, h=.66): return anime.rostro(i, 1.12 if w > .7 else 1.)


def lets(w, h, t, fondo, c, f='sans', alto=.6, luz=.9, base=.05, **k):
    """Letras corporeas sobre el color del muro: de noche solo brillan las letras."""
    L = Lienzo(w, h, fondo, base); L.txt(t, .5, .5, alto, c, f, luz=luz, **k); return L


def placa(w, h, t, fondo, c, f='sans', alto=.55, sub=None, luz=.85, borde=None, **k):
    L = Lienzo(w, h, fondo, luz)
    if borde: L.marco(borde, .06)
    L.txt(t, .5, .5 if not sub else .4, alto, c, f, **k)
    if sub: L.txt(sub, .5, .82, alto * .36, c)
    return L


def verti(w, h, t, fondo, c, f='sans', luz=.85, borde=None, ancho=.72, y0=.04, y1=.96, **k):
    L = Lienzo(w, h, fondo, luz)
    if borde: L.marco(borde, .07)
    return L.col(t, .5, y0, y1, ancho, c, f, **k)


def retratos(w, h, nx, ny, sem, fondo=('3a4a7a', '141a34'), pie=None):
    L = Lienzo(w, h, fondo, .75); a = .86 if pie else 1
    for j in range(ny):
        for i in range(nx): L.pega(cara((sem + j * nx + i) * 5 % 12), i / nx + .01, j / ny * a + .004, (i + 1) / nx - .01, (j + 1) / ny * a - .004)
    if pie: L.txt(pie, .5, .93, .08, 'ffffff', 'reggae')
    return L


def cuadros(w, h, *fs):
    """Pantalla curva: cuatro cuadros apilados que el sombreador va pasando."""
    L = Lienzo(w, h, luz=1.); k = h // 4
    for i, f in enumerate(fs): q = f(w, k); L.im.paste(q.im, (0, i * k))
    return L


def anuncio(w, h, i, t, fondo, c, f='dela', lado=1, sub=None):
    L = Lienzo(w, h, fondo, 1.); k = min(.5, h / w * 1.05)
    L.pega(cara(i), (1 - k) if lado > 0 else 0, 0, 1 if lado > 0 else k, 1); x = (1 - k) / 2 if lado > 0 else k + (1 - k) / 2
    L.txt(t, x, .42, .34, c, f, ancho=(1 - k) * .9, borde=INK, g=.05)
    if sub: L.txt(sub, x, .76, .13, c, ancho=(1 - k) * .85)
    return L


def concierto(w, h):
    L = Lienzo(w, h, ('101a48', '3a1a5a'), 1.); r = np.random.default_rng(3)
    for k in range(9): x = .1 + .1 * k; L.poli([(x, 0), (x + r.uniform(-.25, .2), .75), (x + r.uniform(-.1, .3), .75)], mez('2a4a9a', ['6ad0ff', 'ff7ad0', 'ffe08a'][k % 3], .35))
    L.caja(.32, .3, .68, .62, 'bfeaff'); L.pega(cara(4), .42, .3, .58, .62); L.caja(0, .72, 1, 1, '0c0c22')
    for k in range(140): x, y = r.random(), r.uniform(.7, 1); L.disco(x, y, .012, ['7ae0ff', 'ff8ae0', 'fff0a0'][k % 3])
    return L.txt('LIVE 2026', .16, .16, .13, 'ffffff', 'righteous')


# ---------------------------------------------------------------- los edificios
def PANTALLA(w, h):
    """Cuatro cuadros apilados de 256 px para las pantallas gigantes."""
    f = P(anuncio, i=0, t='ヤクット', fondo=('f2fbf6', 'bfe8dc'), c='e0202c', sub='人も地球も元気に'), P(anuncio, i=6, t='赤い夜 第二章', fondo=('3a0a1e', 'c01a3a'), c='ffffff', f='reggae', lado=-1, sub='今夜、渋谷で。'), concierto, P(anuncio, i=11, t='夏祭り', fondo=('1a2a6a', 'ff8a5a'), c='fff0a0', f='pincel', sub='花火 8.1')
    return cuadros(w, h, *f)


def enumerate_(q): return [(i, *x) for i, x in enumerate(q)]
