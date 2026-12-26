"""Dibujos de las replicas (replicas.py): materiales de fachada y carteles, todos hechos por codigo, y el atlas que los junta.
RGB = color; A = cuanto brilla de noche. Los nombres de los negocios son inventados: del lugar real se copian el sitio, el tamano, la forma y los colores.
Las tipografias son de Google Fonts (OFL) y se bajan solas la primera vez a $FUENTES (por defecto ~/.cache/akai_fuentes)."""
import math, os, subprocess, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageChops
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
FD = os.environ.get('FUENTES', os.path.expanduser('~/.cache/akai_fuentes')); N = '/usr/share/fonts/opentype/noto/'
OFL = dict(gorda='mplus1p/MPLUS1p-Black', dela='delagothicone/DelaGothicOne-Regular', pincel='yujiboku/YujiBoku-Regular', rock='rocknrollone/RocknRollOne-Regular', reggae='reggaeone/ReggaeOne-Regular', pop='mochiypopone/MochiyPopOne-Regular',
           kaisei='kaiseidecol/KaiseiDecol-Bold', zen='zenantiquesoft/ZenAntiqueSoft-Regular', anton='anton/Anton-Regular', lobster='lobster/Lobster-Regular', pacifico='pacifico/Pacifico-Regular', righteous='righteous/Righteous-Regular',
           potta='pottaone/PottaOne-Regular', redonda='mplusrounded1c/MPLUSRounded1c-ExtraBold', bungee='bungee/Bungee-Regular', negra='archivoblack/ArchivoBlack-Regular', maru='hachimarupop/HachiMaruPop-Regular', punto='dotgothic16/DotGothic16-Regular')
_f = {}


def fuente(k, s):
    s = max(6, int(s))
    if (k, s) not in _f:
        if k in OFL:
            p = f'{FD}/{OFL[k].split("/")[1]}.ttf'
            if not os.path.exists(p): os.makedirs(FD, exist_ok=True); subprocess.run(['curl', '-sfL', '-m', '60', '-o', p, f'https://raw.githubusercontent.com/google/fonts/main/ofl/{OFL[k]}.ttf'], check=True)
            _f[k, s] = ImageFont.truetype(p, s)
        else: _f[k, s] = ImageFont.truetype(N + ('NotoSerifCJK-Bold.ttc' if k == 'serif' else 'NotoSansCJK-Bold.ttc'), s, index=0)
    return _f[k, s]


def rgb(c):
    if isinstance(c, str): c = c.lstrip('#'); return tuple(int(c[i:i + 2], 16) for i in (0, 2, 4))
    return tuple(int(q) for q in c)


mez = lambda a, b, k: tuple(int(x + (y - x) * k) for x, y in zip(rgb(a), rgb(b)))
INK = (26, 22, 34)


def grad(w, h, a, b, eje='y'):
    t = np.linspace(0, 1, h if eje == 'y' else w); t = t[:, None, None] if eje == 'y' else t[None, :, None]
    return Image.fromarray(np.broadcast_to(np.array(rgb(a)) * (1 - t) + np.array(rgb(b)) * t, (h, w, 3)).astype(np.uint8).copy())


LATINA = ('negra', 'righteous', 'anton')
def apta(t, f):
    """Las letras latinas de cartel no tienen kana ni kanji: ahi va la japonesa gruesa."""
    f = 'gorda' if f in LATINA and any(ord(q) > 0x2000 for q in t) else f
    return f if f not in OFL or all(ord(q) in _letras(f) or q.isspace() for q in t) else 'sans'      # a esta letra le falta algun signo


_l = {}
def _letras(f):
    if f not in _l:
        from fontTools.ttLib import TTFont
        fuente(f, 20); _l[f] = set(TTFont(f'{FD}/{OFL[f].split("/")[1]}.ttf').getBestCmap())
    return _l[f]


class Lienzo:
    """Un cartel: `luz` es el brillo de noche de todo lo que no se marque aparte."""
    def __init__(s, w, h, fondo='ffffff', luz=.8):
        s.w, s.h = w, h; s.im = grad(w, h, *fondo) if isinstance(fondo, (tuple, list)) and len(fondo) == 2 else Image.new('RGB', (w, h), rgb(fondo)); s.a = Image.new('L', (w, h), int(luz * 255)); s.d = ImageDraw.Draw(s.im); s.da = ImageDraw.Draw(s.a)

    def caja(s, x0, y0, x1, y1, c, luz=None, r=0, borde=None, g=0):
        q = (x0 * s.w, y0 * s.h, x1 * s.w - 1, y1 * s.h - 1); r = r * min(s.w, s.h)
        s.d.rounded_rectangle(q, r, fill=rgb(c) if c is not None else None, outline=rgb(borde) if borde else None, width=max(1, int(g * min(s.w, s.h))))
        if luz is not None: s.da.rounded_rectangle(q, r, fill=int(luz * 255))
        return s

    def disco(s, x, y, r, c, borde=None, g=0, luz=None, ey=1.):
        R = r * min(s.w, s.h); q = (x * s.w - R, y * s.h - R * ey, x * s.w + R, y * s.h + R * ey); s.d.ellipse(q, fill=rgb(c) if c is not None else None, outline=rgb(borde) if borde else None, width=max(1, int(g * min(s.w, s.h))))
        if luz is not None: s.da.ellipse(q, fill=int(luz * 255))
        return s

    def poli(s, pts, c, luz=None):
        q = [(x * s.w, y * s.h) for x, y in pts]; s.d.polygon(q, fill=rgb(c))
        if luz is not None: s.da.polygon(q, fill=int(luz * 255))
        return s

    def linea(s, pts, c, g): s.d.line([(x * s.w, y * s.h) for x, y in pts], fill=rgb(c), width=max(1, int(g * min(s.w, s.h))), joint='curve'); return s

    def txt(s, t, x=.5, y=.5, alto=.6, c='ffffff', f='sans', ancho=.92, borde=None, g=.0, luz=None, sombra=None, estira=1., giro=0):
        f = apta(t, f)
        """Texto horizontal centrado en (x, y): `alto` en fraccion del cartel; se achica para entrar en `ancho`. `estira` lo ensancha."""
        z = alto * s.h; F = fuente(f, z * 1.25); G = int(g * z); b = F.getbbox(t, stroke_width=G); W, H = b[2] - b[0], b[3] - b[1]
        m = Image.new('L', (W + 4, H + 4), 0); ImageDraw.Draw(m).text((2 - b[0], 2 - b[1]), t, font=F, fill=255, stroke_width=G); n = Image.new('L', m.size, 0); ImageDraw.Draw(n).text((2 - b[0], 2 - b[1]), t, font=F, fill=255)
        k = z / H; w = W * k * estira; w = min(w, ancho * s.w); hh = z if W * k * estira <= ancho * s.w * 1.6 else z * ancho * s.w / (W * k * estira) * 1.5; tam = (max(1, int(w)), max(1, int(hh)))
        m, n = m.resize(tam, Image.LANCZOS), n.resize(tam, Image.LANCZOS)
        if giro: m, n = m.rotate(giro, expand=True, resample=Image.BICUBIC), n.rotate(giro, expand=True, resample=Image.BICUBIC)
        p = (int(x * s.w - m.width / 2), int(y * s.h - m.height / 2))
        if sombra: o = max(2, int(z * .05)); s.im.paste(rgb(sombra), (p[0] + o, p[1] + o), m)
        if borde: s.im.paste(rgb(borde), p, m)
        s.im.paste(rgb(c), p, n)
        if luz is not None: s.a.paste(int(luz * 255), p, m)
        return s

    def col(s, t, x=.5, y0=.05, y1=.95, ancho=.7, c='ffffff', f='sans', borde=None, g=.0, luz=None):
        f = apta(t, f)
        """Texto vertical: un caracter por casilla, entre y0 e y1."""
        n = len(t); paso = (y1 - y0) * s.h / n; z = min(paso * .98, ancho * s.w); F = fuente(f, z * .98)
        for i, ch in enumerate(t):
            G = int(g * z); rot = ch in 'ー〜-~—('; b = F.getbbox(ch, stroke_width=G); m = Image.new('L', (int(z * 1.3), int(z * 1.3)), 0); q = Image.new('L', m.size, 0); o = ((m.width - b[2] - b[0]) / 2, (m.height - b[3] - b[1]) / 2)
            if ch in 'ゃゅょっャュョッァィゥェォ': o = ((m.width - b[2] - b[0]) / 2 + z * .1, (m.height - b[3] - b[1]) / 2 - z * .08)
            ImageDraw.Draw(m).text(o, ch, font=F, fill=255, stroke_width=G); ImageDraw.Draw(q).text(o, ch, font=F, fill=255)
            if rot: m, q = (v.transpose(Image.ROTATE_270) for v in (m, q))
            sy = min(1.25, paso / z) if paso > z else 1
            if sy > 1.02: m, q = (v.resize((v.width, int(v.height * sy)), Image.BICUBIC) for v in (m, q))
            p = (int(x * s.w - m.width / 2), int(y0 * s.h + paso * (i + .5) - m.height / 2))
            if borde: s.im.paste(rgb(borde), p, m)
            s.im.paste(rgb(c), p, q)
            if luz is not None: s.a.paste(int(luz * 255), p, m)
        return s

    def pega(s, im, x0, y0, x1, y1, luz=None):
        """Imagen recortada para llenar la caja."""
        q = (int(x0 * s.w), int(y0 * s.h), int(x1 * s.w), int(y1 * s.h)); w, h = q[2] - q[0], q[3] - q[1]; k = max(w / im.width, h / im.height); b = im.resize((math.ceil(im.width * k), math.ceil(im.height * k)), Image.LANCZOS); o = ((b.width - w) // 2, int((b.height - h) * .25))
        s.im.paste(b.crop((o[0], o[1], o[0] + w, o[1] + h)).convert('RGB'), q[:2])
        if luz is not None: s.da.rectangle((*q[:2], q[2] - 1, q[3] - 1), fill=int(luz * 255))
        return s

    def marco(s, c='30323a', g=.012): s.d.rectangle((0, 0, s.w - 1, s.h - 1), outline=rgb(c), width=max(2, int(g * min(s.w, s.h)))); return s


# ------------------------------------------------ materiales: mosaicos que se repiten (256 px)
MAT = {}
def mat(w=256, h=256):
    def f(g): MAT[g.__name__] = (w, h, g); return g
    return f


def ruido(w, h, a, b, seed=1, k=8):
    r = np.random.default_rng(seed); n = np.asarray(Image.fromarray((r.random((h // k + 1, w // k + 1)) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC), float) / 255; return Image.fromarray((np.array(rgb(a)) * (1 - n[..., None]) + np.array(rgb(b)) * n[..., None]).astype(np.uint8))


@mat(64, 64)
def liso(): L = Lienzo(64, 64, luz=0); L.im.paste(ruido(64, 64, 'f2f2f2', 'ffffff')); return L
@mat(64, 64)
def luz(): return Lienzo(64, 64, 'ffffff', 1.)
@mat()
def panel():      # placas cuadradas con junta: 4 x 4
    L = Lienzo(256, 256, luz=0); r = np.random.default_rng(3)
    for i in range(4):
        for j in range(4): v = int(r.integers(232, 252)); L.d.rectangle((i * 64, j * 64, i * 64 + 63, j * 64 + 63), fill=(v, v, v)); L.d.line((i * 64 + 2, j * 64 + 2, i * 64 + 61, j * 64 + 2), fill=(255, 255, 255), width=2)
    for i in range(0, 256, 64): L.d.line((i, 0, i, 255), fill=(150, 150, 160), width=3); L.d.line((0, i, 255, i), fill=(150, 150, 160), width=3)
    return L
@mat()
def chapa():      # nervada vertical
    L = Lienzo(256, 256, luz=0)
    for i in range(0, 256, 16): L.d.rectangle((i, 0, i + 15, 255), fill=(236, 236, 238)); L.d.rectangle((i, 0, i + 4, 255), fill=(188, 190, 200)); L.d.line((i + 6, 0, i + 6, 255), fill=(255, 255, 255), width=2)
    L.d.line((0, 1, 255, 1), fill=(170, 172, 182), width=3); return L
@mat()
def celosia():      # tablas horizontales
    L = Lienzo(256, 256, luz=0)
    for j in range(0, 256, 21): L.d.rectangle((0, j, 255, j + 13), fill=(238, 238, 240)); L.d.line((0, j + 1, 255, j + 1), fill=(255, 255, 255), width=2); L.d.rectangle((0, j + 13, 255, j + 20), fill=(96, 98, 112))
    return L
@mat()
def azulejo():
    L = Lienzo(256, 256, 'c4c4ca', luz=0); r = np.random.default_rng(4)
    for j in range(16):
        for i in range(-1, 9): v = int(r.integers(222, 254)); x = i * 32 + (16 if j % 2 else 0); L.d.rectangle((x + 1, j * 16 + 1, x + 29, j * 16 + 13), fill=(v, v, v))
    return L
def _cielo(L, x0, y0, x1, y1, a, b, seed, r=None):
    L.im.paste(grad(max(1, int(x1 - x0)), max(1, int(y1 - y0)), a, b), (int(x0), int(y0)))
def _brillo(L, k=.16):
    """Reflejo diagonal unico para todo el panio (y no uno por vidrio, que de lejos era puro ruido)."""
    y, x = np.mgrid[0:L.h, 0:L.w]; q = (x + y * .5) % 256; m = (((q > 40) & (q < 96)) | ((q > 112) & (q < 124))) * k; im = np.asarray(L.im, float); L.im.paste(Image.fromarray((im + (255 - im) * m[..., None]).astype(np.uint8))); return L
@mat(512, 512)
def vidrio():      # muro cortina gris azulado con parantes claros: 8 modulos x 4 pisos
    L = Lienzo(512, 512, '8f97a3', luz=.05); r = np.random.default_rng(5)
    for j in range(4):
        for i in range(8):
            lit = r.random() < .45; a, b = ('6d8296', 'a9c0d2'); _cielo(L, i * 64 + 4, j * 128 + 18, i * 64 + 61, j * 128 + 126, a, b, int(r.integers(1e6)))
            if lit: L.da.rectangle((i * 64 + 4, j * 128 + 22, i * 64 + 60, j * 128 + 90), fill=150); L.d.rectangle((i * 64 + 4, j * 128 + 18, i * 64 + 60, j * 128 + 30), fill=(222, 230, 224))
        L.d.rectangle((0, j * 128, 511, j * 128 + 16), fill=(168, 174, 184)); L.d.line((0, j * 128 + 16, 511, j * 128 + 16), fill=(92, 98, 112), width=3)
    _brillo(L)
    for i in range(8): L.d.rectangle((i * 64 - 3, 0, i * 64 + 3, 511), fill=(216, 220, 226)); L.da.rectangle((i * 64 - 3, 0, i * 64 + 3, 511), fill=8)
    return L
@mat(512, 512)
def vidrio_azul():      # torre azul espejada
    L = Lienzo(512, 512, '20344e', luz=.03); r = np.random.default_rng(6)
    for j in range(8):
        for i in range(8):
            v = r.random(); _cielo(L, i * 64 + 2, j * 64 + 2, i * 64 + 62, j * 64 + 62, mez('24425f', '1b2f4a', v), mez('5f8fb8', '3c6488', v), int(r.integers(1e6)))
            if r.random() < .2: L.da.rectangle((i * 64 + 2, j * 64 + 2, i * 64 + 61, j * 64 + 61), fill=90)
    _brillo(L, .10)
    for i in range(0, 512, 64): L.d.line((i, 0, i, 511), fill=(16, 26, 44), width=5); L.d.line((0, i, 511, i), fill=(16, 26, 44), width=5)
    return L
@mat(512, 512)
def vidrio_negro():      # vidrio oscuro con parantes finos claros
    L = Lienzo(512, 512, '262b38', luz=.03); r = np.random.default_rng(7)
    for j in range(4):
        for i in range(8):
            v = r.random(); _cielo(L, i * 64 + 2, j * 128 + 2, i * 64 + 62, j * 128 + 126, mez('2a3040', '343b4d', v), mez('5b667c', '465066', v), int(r.integers(1e6)))
            if r.random() < .15: L.da.rectangle((i * 64 + 4, j * 128 + 8, i * 64 + 60, j * 128 + 80), fill=80)
        L.d.line((0, j * 128, 511, j * 128), fill=(24, 28, 40), width=6)
    _brillo(L, .08)
    for i in range(8): L.d.rectangle((i * 64 - 2, 0, i * 64 + 2, 511), fill=(190, 196, 206))
    return L
def _cuarto(L, x0, y0, x1, y1, r, calido=.5):
    lit = r.random() < .7; w = x1 - x0; h = y1 - y0
    a = ('8c6a4a', 'ffe6b4') if r.random() < calido else ('6c7c88', 'eaf6ff'); a = a if lit else ('2c3c54', '6a8cae'); L.im.paste(grad(int(w), int(h), a[1], a[0]), (int(x0), int(y0))); L.da.rectangle((x0, y0, x1 - 1, y1 - 1), fill=215 if lit else 14)
    if lit:
        for _ in range(3): x = r.integers(int(x0), int(x1)); e = int(r.integers(6, max(7, int(w * .3)))); k = h * r.uniform(.15, .4); L.d.rectangle((x, y1 - k, min(x + e, x1 - 1), y1 - 1), fill=mez(a[0], INK, .45))
        for x in np.arange(x0 + 6, x1 - 10, 26): L.d.rectangle((x, y0 + 4, x + 14, y0 + 7), fill=(255, 255, 250))
    if r.random() < .4: k = int(h * r.uniform(.2, .7)); L.d.rectangle((x0, y0, x1 - 1, y0 + k), fill=mez(a[1], 'f4f0e4', .5)); [L.d.line((x0, y, x1 - 1, y), fill=mez(a[1], INK, .35)) for y in range(int(y0), int(y0) + k, 6)]
    L.d.line((x0, y0 + 1, x1 - 1, y0 + 1), fill=mez(a[0], INK, .5), width=3)
def _franja(n, w, h, marco, calido, seed):
    L = Lienzo(w, h, marco, luz=0); r = np.random.default_rng(seed); m = w / n
    for i in range(n): _cuarto(L, i * m + 3, 5, (i + 1) * m - 3, h - 5, r, calido)
    return L
@mat(512, 128)
def ventanas(): return _franja(6, 512, 128, 'c9ccd2', .5, 11)
@mat(512, 128)
def ventanas2(): return _franja(4, 512, 128, '3a3f4a', .75, 12)
@mat(512, 64)
def tira(): return _franja(4, 512, 64, '23252d', .3, 13)      # raja larga y oscura
@mat(256, 256)
def ventanita():      # muro con una ventana al medio
    L = Lienzo(256, 256, 'f2f2f2', luz=0); L.d.rectangle((66, 58, 190, 206), fill=(150, 154, 166)); _cuarto(L, 74, 66, 182, 198, np.random.default_rng(14), .6); L.d.line((128, 66, 128, 198), fill=(170, 174, 184), width=5); L.d.rectangle((60, 206, 196, 214), fill=(255, 255, 255)); L.d.rectangle((60, 214, 196, 220), fill=(170, 172, 186)); return L
@mat(512, 192)
def cafe():      # salon con gente detras del vidrio
    L = Lienzo(512, 192, luz=.85); L.im.paste(grad(512, 192, 'ffdf9e', '8a5530')); r = np.random.default_rng(15)
    for x in range(20, 512, 74): L.d.line((x, 0, x, 34), fill=(70, 46, 34), width=3); L.d.ellipse((x - 11, 30, x + 11, 48), fill=(255, 250, 220))
    for _ in range(7): x = int(r.integers(0, 480)); L.d.rectangle((x, 66, x + 34, 100), fill=mez('5b3a28', 'c98d4e', r.random()))
    for x in range(8, 512, 36):
        c = [(52, 58, 84), (196, 70, 66), (236, 226, 208), (70, 118, 128), (92, 62, 98), (214, 158, 70)][int(r.integers(6))]; y = 118 + int(r.integers(-8, 8)); L.d.ellipse((x, y - 24, x + 18, y - 2), fill=mez('2c1e1c', 'a8703e', r.random() * .6)); L.d.ellipse((x + 3, y - 18, x + 15, y - 2), fill=(250, 214, 184)); L.d.rounded_rectangle((x - 5, y - 2, x + 23, 180), 8, fill=c)
    L.d.rectangle((0, 158, 511, 191), fill=(96, 58, 38)); L.d.rectangle((0, 156, 511, 161), fill=(190, 130, 78))
    for x in range(0, 512, 128): L.d.rectangle((x - 3, 0, x + 3, 191), fill=(220, 224, 228)); L.da.rectangle((x - 3, 0, x + 3, 191), fill=10)
    return L
@mat(256, 256)
def persiana(): 
    L = Lienzo(256, 256, luz=0)
    for j in range(0, 256, 11): L.d.rectangle((0, j, 255, j + 8), fill=(206, 210, 216)); L.d.line((0, j + 9, 255, j + 9), fill=(120, 124, 136), width=2)
    return L
@mat(256, 128)
def cercha():      # celosia de reticulado sobre oscuro
    L = Lienzo(256, 128, '4c5260', luz=0)
    for x in range(-128, 256, 64): L.d.line((x, 127, x + 64, 0), fill=(206, 210, 218), width=7); L.d.line((x + 64, 0, x + 128, 127), fill=(206, 210, 218), width=7)
    L.d.rectangle((0, 0, 255, 9), fill=(226, 228, 234)); L.d.rectangle((0, 118, 255, 127), fill=(190, 194, 204)); return L
@mat(256, 256)
def balcon():      # balcones con baranda, uno por piso (2 pisos)
    L = Lienzo(256, 256, 'ece8e0', luz=0); r = np.random.default_rng(16)
    for j in (0, 128): _cuarto(L, 18, j + 22, 238, j + 96, r, .7); L.d.line((128, j + 22, 128, j + 96), fill=(200, 200, 206), width=5); L.d.rectangle((0, j + 72, 255, j + 116), fill=(216, 214, 214)); L.d.rectangle((0, j + 70, 255, j + 76), fill=(250, 250, 250)); L.d.rectangle((0, j + 116, 255, j + 127), fill=(150, 148, 158)); L.da.rectangle((0, j + 72, 255, j + 127), fill=0)
    return L


# ------------------------------------------------ atlas
class Atlas:
    def __init__(s, w=4096): s.w = w; s.tope = 4096; s.c = {}; s.uv = {}
    def pide(s, k, w=None, h=None, fn=None):
        if k not in s.c:
            if k in MAT: w, h, fn = MAT[k]
            s.c[k] = (int(w), int(h), fn)
        return k
    def arma(s, ruta):
        M = 3; k0 = 1.
        while True:      # si no entran, se achican todos los carteles por igual (los mosaicos y las pantallas animadas no)
            x = y = fila = 0; tam = {k: (w, h) if k in MAT or h == 1024 else (max(24, round(w * k0)), max(20, round(h * k0))) for k, (w, h, fn) in s.c.items()}
            for k, (w, h) in sorted(tam.items(), key=lambda q: (-q[1][1], q[0])):
                if x + w + 2 * M > s.w: x = 0; y += fila; fila = 0
                s.uv[k] = [x + M, y + M, w, h]; x += w + 2 * M; fila = max(fila, h + 2 * M)
            if y + fila <= s.tope: break
            k0 *= .97
        s.escala = k0
        H = next(q for q in (256, 512, 1024, 2048, 4096) if q >= y + fila); im = Image.new('RGBA', (s.w, H), (128, 128, 128, 0)); usado = 0
        for k, (_, _, fn) in s.c.items():
            w, h = tam[k]; L = fn() if k in MAT else fn(w, h); q = L.im.convert('RGBA'); q.putalpha(L.a); assert q.size == (w, h), (k, q.size, w, h); X, Y, _, _ = s.uv[k]; usado += w * h
            for dx, dy in ((-M, 0), (M, 0), (0, -M), (0, M)): im.paste(q, (X + dx, Y + dy))
            im.paste(q, (X, Y))
        im.save(ruta, quality=93, method=4, exact=True)
        for k, (X, Y, w, h) in s.uv.items(): s.uv[k] = ((X + .7) / s.w, (Y + .7) / H, (w - 1.4) / s.w, (h - 1.4) / H)
        return im, usado / (s.w * H)
