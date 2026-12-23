"""Envases de los productos de las tiendas: dibuja frente, costado y tapa de cada uno con fotos propias (tools/fotos_comida.py).
Marcas inventadas; texto grande en japones y chico en español. Lo usa tools/productos.py. Prueba: python3 tools/etiquetas.py hoja.png"""
import math, os, random, sys
import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); FO = R + '/tools/models/fuente/fotos/'; Q = 3
_N = '/usr/share/fonts/opentype/noto/'; _I = '/usr/share/fonts/opentype/inter/InterDisplay-'; _C = '/usr/share/fonts/truetype/crosextra/Caladea-'
FONT = {'jp': (_N + 'NotoSansCJK-Bold.ttc', 0), 'jps': (_N + 'NotoSerifCJK-Bold.ttc', 0), 'es': (_I + 'Bold.otf', 0), 'bl': (_I + 'Black.otf', 0), 'bi': (_I + 'BlackItalic.otf', 0), 'se': (_C + 'Bold.ttf', 0), 'si': (_C + 'BoldItalic.ttf', 0)}
_f, _p = {}, {}
WH, BK = (255, 255, 255), (22, 22, 26)


def font(k, s):
    s = max(6, int(s))
    if (k, s) not in _f: _f[k, s] = ImageFont.truetype(FONT[k][0], s, index=FONT[k][1])
    return _f[k, s]


def mix(a, b, t): return tuple(int(x * (1 - t) + y * t) for x, y in zip(a, b))
def lum(c): return (c[0] * .3 + c[1] * .59 + c[2] * .11) / 255
def on(c): return WH if lum(c) < .62 else mix(c, BK, .85)


def photo(n):
    """Foto recortada: se aclara la sombra del estudio y se ajusta a lo visible."""
    if n not in _p:
        if not os.path.exists(FO + n + '.webp'): print('falta foto', n); n = 'manzana'
        a = np.asarray(Image.open(FO + n + '.webp').convert('RGBA')).astype(float) / 255; k = np.clip((a[..., 3] - .62) / .34, 0, 1); k = k * k * (3 - 2 * k); a[..., :3] = np.clip(a[..., :3] * 1.04, 0, 1); a[..., 3] = k; y, x = np.nonzero(k > .3)
        _p[n] = Image.fromarray((a * 255).astype('u1'), 'RGBA').crop((max(0, x.min() - 4), max(0, y.min() - 4), x.max() + 5, y.max() + 5))
    return _p[n]


class C:
    """Lienzo en milimetros-ish: todo se da en fraccion del ancho/alto."""
    def __init__(s, w, h, bg): s.w, s.h = int(w * Q), int(h * Q); s.im = Image.new('RGB', (s.w, s.h), bg); s.d = ImageDraw.Draw(s.im)
    def grad(s, a, b, y0=0., y1=1., diag=0.):
        yy, xx = np.mgrid[0:s.h, 0:s.w]; t = np.clip(((yy / s.h + diag * (xx / s.w - .5)) - y0) / (y1 - y0), 0, 1)[..., None]; s.im = Image.fromarray((np.array(a) * (1 - t) + np.array(b) * t).astype('u1')); s.d = ImageDraw.Draw(s.im)
    def rays(s, c, x=.5, y=.6, n=22, k=.5):
        o = s.im.copy(); d = ImageDraw.Draw(o); X, Y, L = x * s.w, y * s.h, max(s.w, s.h) * 1.6
        for i in range(n): a = i * math.tau / n; d.polygon([(X, Y), (X + L * math.cos(a), Y + L * math.sin(a)), (X + L * math.cos(a + math.pi / n), Y + L * math.sin(a + math.pi / n))], fill=c)
        s.im = Image.blend(s.im, o, k); s.d = ImageDraw.Draw(s.im)
    def r(s, x0, y0, x1, y1, c, rad=0., out=None, wd=0.): s.d.rounded_rectangle((x0 * s.w, y0 * s.h, x1 * s.w, y1 * s.h), rad * s.w, fill=c, outline=out, width=int(wd * s.w))
    def e(s, x, y, rx, ry, c, out=None, wd=0.): s.d.ellipse((x * s.w - rx * s.w, y * s.h - ry * s.w, x * s.w + rx * s.w, y * s.h + ry * s.w), fill=c, outline=out, width=int(wd * s.w))
    def g(s, pts, c): s.d.polygon([(x * s.w, y * s.h) for x, y in pts], fill=c)
    def t(s, x, y, txt, k, size, c, width=None, out=None, ow=.0, anchor='mm', rot=0, sh=None):
        """Texto que se achica hasta entrar en `width`; size es fraccion del alto."""
        z = size * s.h; f = font(k, z)
        if width:
            l = f.getlength(txt)
            if l > width * s.w: z *= width * s.w / l; f = font(k, z)
        o = int(ow * z)
        if rot or sh:
            la = Image.new('RGBA', s.im.size, (0, 0, 0, 0)); d = ImageDraw.Draw(la)
            if sh: d.text((x * s.w + z * .05, y * s.h + z * .07), txt, font=f, fill=sh + (255,), anchor=anchor, stroke_width=o, stroke_fill=sh + (255,))
            d.text((x * s.w, y * s.h), txt, font=f, fill=c + (255,), anchor=anchor, stroke_width=o, stroke_fill=(out + (255,)) if out else None)
            if rot: la = la.rotate(rot, Image.BICUBIC, center=(x * s.w, y * s.h))
            s.im.paste(la, (0, 0), la); s.d = ImageDraw.Draw(s.im)
        else: s.d.text((x * s.w, y * s.h), txt, font=f, fill=c, anchor=anchor, stroke_width=o, stroke_fill=out)
        return z / s.h
    def v(s, x, y, txt, k, size, c, step=1.04, out=None, ow=0.):
        f = font(k, size * s.h)
        for i, ch in enumerate(txt): s.d.text((x * s.w, y * s.h + i * size * s.h * step), ch, font=f, fill=c, anchor='mm', stroke_width=int(ow * size * s.h), stroke_fill=out)
    def ph(s, n, x, y, w, h=None, sh=.35, rot=0):
        """Foto centrada en (x, y), lo mas grande que entre en w x h (fracciones)."""
        if not n:      # sin foto: un rayo grafico
            q = [(.08, -.5), (-.34, .08), (-.04, .08), (-.14, .5), (.34, -.12), (.04, -.12), (.20, -.5)]; X, Y, z = x * s.w, y * s.h, min(w * s.w, (h or .5) * s.h); [s.d.polygon([(X + a * z + o, Y + b * z + o) for a, b in q], fill=c) for o, c in ((z * .03, (20, 16, 20)), (0, (255, 236, 90)))]; return
        p = photo(n); k = w * s.w / p.width
        if h: k = min(k, h * s.h / p.height)
        p = p.resize((max(2, int(p.width * k)), max(2, int(p.height * k))), Image.LANCZOS)
        if rot: p = p.rotate(rot, Image.BICUBIC, expand=True)
        X, Y = int(x * s.w - p.width / 2), int(y * s.h - p.height / 2)
        if sh: m = Image.new('L', s.im.size, 0); m.paste(p.getchannel('A').point(lambda v: int(v * sh)), (X + int(.012 * s.w), Y + int(.02 * s.w))); m = m.filter(ImageFilter.GaussianBlur(.018 * s.w)); s.im.paste((20, 10, 8), (0, 0), m)
        s.im.paste(p, (X, Y), p); s.d = ImageDraw.Draw(s.im)
    def star(s, x, y, r, c, n=14, k=.8, txt='', tc=WH, ts=.0):
        P = []
        for i in range(n * 2): a = i * math.pi / n; q = r if i % 2 == 0 else r * k; P.append((x * s.w + q * s.w * math.cos(a), y * s.h + q * s.w * math.sin(a)))
        s.d.polygon(P, fill=c)
        for i, l in enumerate(txt.split('\n') if txt else []): m = len(txt.split('\n')); s.t(x, y + (i - (m - 1) / 2) * r * .62 * s.w / s.h, l, 'jp', r * .58 * s.w / s.h, tc, r * 1.45)
    def bars(s, x0, y0, x1, y1, seed=1):
        s.r(x0, y0, x1, y1, WH); r = random.Random(seed); x = x0 + .03 * (x1 - x0)
        while x < x1 - .05 * (x1 - x0): w = r.choice((1, 1, 2, 3)) * (x1 - x0) * .010; s.d.rectangle((x * s.w, (y0 + .1 * (y1 - y0)) * s.h, (x + w) * s.w, (y1 - .24 * (y1 - y0)) * s.h), fill=BK); x += w + r.choice((1, 1, 2)) * (x1 - x0) * .010
        s.d.rectangle((x0 * s.w + 2, (y1 - .17 * (y1 - y0)) * s.h, x1 * s.w - 2, (y1 - .08 * (y1 - y0)) * s.h), fill=(120, 120, 120))
    def done(s): return s.im.resize((s.w // Q, s.h // Q), Image.LANCZOS)


BR = {'aka': ('赤夜食品', 'AKAIYO'), 'tsuki': ('月見堂', 'TSUKIMI'), 'kumo': ('くも屋', 'KUMOYA'), 'neko': ('ねこ印', 'NEKO'), 'yama': ('やまと農園', 'YAMATO'), 'umi': ('うみの幸', 'UMI'), 'hana': ('花雫', 'HANA'), 'raku': ('らくらく', 'RAKU'), 'mina': ('みなと', 'MINATO'), 'den': ('電光', 'DENKO'), 'koe': ('こえだ', 'KOEDA')}


def pill(s, br, c, x=.5, y=.075, w=.44, h=.075, tc=None):
    s.r(x - w / 2, y - h / 2, x + w / 2, y + h / 2, c, h * s.h / s.w / 2); s.t(x, y - .001, BR[br][0], 'jp', h * .66, tc or on(c), w * .86)


# ------------------------------------------------ frentes
def st_foto(s, p):      # foto grande abajo, titulo arriba
    a, b = p['c1'], p['c2']; s.grad(a, mix(a, b, .75), .15, 1.); s.g([(0, .50), (1, .40), (1, 1), (0, 1)], b); s.g([(0, .50), (1, .40), (1, .425), (0, .525)], mix(b, WH, .7)); s.ph(p['ph'], .5, .685, .92, .44); pill(s, p['br'], WH, tc=mix(a, BK, .2))
    s.t(.5, .235, p['jp'], 'jp', .17, WH, .90, mix(a, BK, .45), .09, sh=mix(a, BK, .6)); s.t(.5, .365, p['es'], 'bi', .058, on(mix(a, b, .3)), .86); s.star(.84, .535, .13, p.get('c3', (236, 60, 50)), txt=p.get('tag', 'NEW'), k=.84); s.t(.06, .955, p.get('net', '200 g'), 'es', .040, on(b), .4, anchor='lm'); s.t(.94, .955, BR[p['br']][1], 'bl', .036, on(b), .4, anchor='rm')
def st_pop(s, p):       # golosinas y papas: rayos y titulo inclinado
    a, b = p['c1'], p['c2']; s.grad(b, a, 0, 1); s.rays(mix(b, WH, .35), .5, .62, 20, .55); s.ph(p['ph'], .5, .70, .98, .46, .45); pill(s, p['br'], mix(a, BK, .25), y=.095, w=.5)
    s.t(.5, .30, p['jp'], 'jp', .22, WH, .94, mix(a, BK, .5), .12, rot=5, sh=mix(a, BK, .7)); s.t(.5, .455, p['es'], 'bi', .062, WH, .8, mix(a, BK, .5), .10, rot=5); s.t(.93, .925, p.get('net', '60 g'), 'es', .038, WH, .4, anchor='rm'); s.star(.17, .54, .13, (255, 226, 60), txt=p.get('tag', '旨い'), tc=(200, 30, 30))
def st_premium(s, p):   # oscuro con filete dorado y titulo vertical
    a, b = p['c1'], p['c2']; s.grad(a, mix(a, BK, .55), 0, 1, .3); s.r(.05, .03, .95, .97, None, .02, b, .012); s.r(.075, .045, .925, .955, None, .015, mix(b, a, .5), .004); 
    if s.h < s.w * 1.2 or not p.get('ph'):      # etiqueta apaisada: todo centrado
        if p.get('ph'): s.ph(p['ph'], .5, .50, .60, .50, .5)
        y = .30 if p.get('ph') else .42; s.t(.5, .13, BR[p['br']][0], 'jps', .075, mix(b, a, .15), .6); s.t(.5, y, p['jp'], 'jps', .26 * min(1, s.w / s.h * 1.1) if not p.get('ph') else .19, b, .80, a if p.get('ph') else None, .06); s.r(.22, .635 if not p.get('ph') else .755, .78, .643 if not p.get('ph') else .763, b); s.t(.5, .73 if not p.get('ph') else .82, p['es'], 'si', .10 * min(1, s.w / s.h) if not p.get('ph') else .085, mix(b, WH, .4) if lum(a) < .5 else mix(b, BK, .2), .80); s.t(.5, .89, (p.get('sub', '') + '  ' + p.get('net', '')).strip(), 'se', .06 * min(1, s.w / s.h), b, .84); return
    k = min(.70 / max(1, len(p['jp'])) * .9, .15); s.v(.80, .13 + k / 2, p['jp'], 'jps', k, b); s.ph(p['ph'], .44, .70, .72, .38, .5)
    s.t(.36, .17, BR[p['br']][0], 'jps', .055, b, .5); s.r(.14, .215, .58, .219, b); s.t(.36, .27, p['es'], 'si', .062, mix(b, WH, .5), .56); s.t(.36, .335, p.get('sub', 'Selección especial'), 'se', .032, mix(b, WH, .2), .5); s.t(.36, .92, p.get('net', '200 g'), 'se', .034, b, .4)
def st_natural(s, p):   # crema con foto al centro
    a, b = p['c1'], p['c2']
    if s.h < s.w * 1.15:
        s.grad(b, mix(b, WH, .35), 0, 1); s.r(0, 0, 1, .17, a); s.t(.5, .085, BR[p['br']][0] + '  ' + BR[p['br']][1], 'jp', .085, on(a), .84); s.ph(p['ph'], .73, .60, .50, .66, .35); s.t(.29, .42, p['jp'], 'jps', .22, mix(a, BK, .35), .50); s.r(.08, .56, .50, .568, a); s.t(.29, .66, p['es'], 'si', .10, mix(a, BK, .15), .50); s.t(.29, .84, p.get('net', '250 g'), 'se', .08, a, .4); return
    s.grad(b, mix(b, WH, .35), 0, 1); r = random.Random(p['jp']); [s.e(r.random(), r.random(), .003, .003, mix(b, a, .25)) for _ in range(240)]; s.r(0, 0, 1, .13, a); s.t(.5, .065, BR[p['br']][0] + '  ' + BR[p['br']][1], 'jp', .055, on(a), .84); s.t(.5, .235, p['jp'], 'jps', .125, mix(a, BK, .35), .88); s.r(.30, .315, .70, .319, a); s.t(.5, .36, p['es'], 'si', .062, mix(a, BK, .15), .86)
    s.e(.5, .645, .40, .40, mix(b, a, .16)); s.ph(p['ph'], .5, .645, .84, .42, .35); s.r(0, .925, 1, 1, a); s.t(.06, .962, p.get('net', '250 g'), 'se', .036, on(a), .4, anchor='lm'); s.t(.94, .962, p.get('sub', '100% natural'), 'se', .034, on(a), .5, anchor='rm')
def st_banda(s, p):     # blanco con banda de color
    a, b = p['c1'], p['c2']; s.r(0, 0, 1, 1, WH); s.g([(0, 0), (1, 0), (1, .40), (0, .52)], a); s.g([(0, .52), (1, .40), (1, .43), (0, .55)], b); s.t(.5, .10, BR[p['br']][1], 'bl', .060, on(a), .7); s.t(.5, .245, p['jp'], 'jp', .15, on(a), .90); s.t(.5, .375, p['es'], 'es', .050, mix(on(a), a, .1), .84); s.ph(p['ph'], .5, .725, .84, .40, .3) if p.get('ph') else [s.e(.2 + i * .12, .76, .10, .10, c) for i, c in enumerate(((230, 60, 50), (250, 170, 40), (250, 226, 90), (90, 180, 90), (50, 130, 210), (110, 70, 170)))]; s.t(.94, .955, p.get('net', '300 g'), 'es', .038, (90, 90, 96), .4, anchor='rm')
def st_farma(s, p):     # remedios: bloques limpios
    a, b = p['c1'], p['c2']; s.r(0, 0, 1, 1, WH); s.r(0, 0, .20, 1, a); s.g([(.20, .68), (1, .50), (1, 1), (.20, 1)], b); s.e(.10, .16, .06, .06, WH); s.r(.085, .12, .115, .20, a) if s.h > s.w else s.r(.092, .06, .108, .26, a); s.t(.60, .22, p['jp'], 'jp', .21, a, .72); s.t(.60, .41, p['es'], 'es', .095, (70, 74, 84), .72); s.t(.62, .80, p.get('net', '24 comp.'), 'es', .10, on(b), .6) if not p.get('ph') else (s.ph(p['ph'], .62, .70, .62, .32, .25), s.t(.62, .93, p.get('net', ''), 'es', .06, on(b), .6))

def st_cosm(s, p):      # cosmetica: degrade suave y tipografia fina
    a, b = p['c1'], p['c2']; s.grad(a, b, 0, 1, .4)
    if s.h < s.w * .95: q = .36 * s.h / s.w; s.e(.24, .5, q, q, mix(a, WH, .35)); s.t(.24, .49, p['jp'][:1], 'jps', .42, mix(b, BK, .35), .3); s.t(.68, .26, BR[p['br']][1], 'se', .15, mix(on(b), b, .1), .5); s.t(.68, .50, p['jp'], 'jps', .19, on(b), .52); s.t(.68, .73, p['es'], 'si', .13, on(b), .52); return
    s.e(.5, .34, .30, .30, mix(a, WH, .35)); s.t(.5, .33, p['jp'][:1], 'jps', .20, mix(b, BK, .35), .5); s.t(.5, .60, BR[p['br']][1], 'se', .07, on(b), .8); s.t(.5, .70, p['jp'], 'jps', .06, on(b), .8); s.r(.32, .765, .68, .769, on(b)); s.t(.5, .82, p['es'], 'si', .046, on(b), .84); s.t(.5, .93, p.get('net', '50 ml'), 'se', .034, on(b), .5)
def st_tech(s, p):      # electronica: fondo liso, producto grande
    a, b = p['c1'], p['c2']; s.grad(mix(a, WH, .10), mix(a, BK, .25), 0, 1, .5); s.g([(0, .80), (1, .68), (1, 1), (0, 1)], b); s.ph(p['ph'], .52, .47, .86, .50, .5); s.t(.06, .09, BR[p['br']][1], 'bl', .085, on(a), .6, anchor='lm'); s.t(.06, .885, p['jp'], 'jp', .105, on(b), .60, anchor='lm'); s.t(.94, .90, p['es'], 'es', .055, on(b), .32, anchor='rm'); s.t(.94, .09, p.get('tag', '4K'), 'bi', .075, b, .25, anchor='rm')
def st_limp(s, p):      # limpieza: burbujas y brillo
    a, b = p['c1'], p['c2']; s.grad(a, b, .1, 1); r = random.Random(p['jp']); s.rays(mix(b, WH, .5), .5, .75, 16, .35)
    for _ in range(26): x, y, q = r.random(), .45 + r.random() * .55, r.uniform(.015, .075); s.e(x, y, q, q, None, mix(b, WH, .7), .006); s.e(x - q * .35, y - q * .3 * s.w / s.h, q * .2, q * .2, WH)
    pill(s, p['br'], WH, y=.10, w=.56, h=.09, tc=a); s.t(.5, .33, p['jp'], 'jp', .23, WH, .92, mix(a, BK, .4), .10, sh=mix(a, BK, .55)); s.t(.5, .51, p['es'], 'bi', .075, WH, .86, mix(a, BK, .4), .08); s.star(.5, .77, .20, (255, 226, 50), 16, .82, p.get('tag', '除菌\n99%'), (210, 30, 40))
def st_fresco(s, p):    # bandeja con film: se ve la comida desde arriba y la etiqueta en la esquina
    a, b = p['c1'], p['c2']; s.im.paste(b, (0, 0, s.w, s.h)); s.d = ImageDraw.Draw(s.im); s.r(.03, .04, .97, .96, mix(b, BK, .10), .03); s.ph(p['ph'], .5, .5, 1.02, 1.0, .5); s.g([(.10, .04), (.20, .04), (.02, .96), (-.08, .96)], mix(b, WH, .9)) if False else None
    s.r(.62, .62, .985, .97, WH, .02); s.r(.62, .62, .985, .73, a, .02); s.t(.80, .675, p['jp'], 'jp', .10, on(a), .34); s.t(.80, .775, p['es'], 'es', .055, BK, .33); s.bars(.64, .82, .80, .95, 5); s.t(.89, .885, '¥%d' % (298 + hash(p['jp']) % 6 * 100), 'bl', .085, (200, 20, 30), .15)
def st_retrato(s, p):   # arte propio de animé (revistas, muñecos)
    a = Image.open(R + '/assets/textures/art_jp.webp').convert('RGB'); x, y, w, h = p['art']; k = max(s.w / w, s.h * .80 / h); q = a.crop((x, y, x + w, y + h)).resize((int(w * k) + 1, int(h * k) + 1), Image.LANCZOS); s.im.paste(q.crop(((q.width - s.w) // 2, 0, (q.width - s.w) // 2 + s.w, int(s.h * .80))), (0, int(s.h * .20))); s.d = ImageDraw.Draw(s.im); s.r(0, 0, 1, .20, p['c1']); s.t(.5, .10, p['jp'], 'jp', .15, p['c2'], .92, mix(p['c1'], BK, .5), .06); s.r(0, .92, 1, 1, p['c1']); s.t(.5, .958, p['es'], 'es', .05, on(p['c1']), .9)
ST = {k[3:]: v for k, v in list(globals().items()) if k.startswith('st_')}


def side(w, h, p):
    a, b = p['c1'], p['c2']; bg = a if p['st'] in ('foto', 'pop', 'premium', 'limp', 'tech') else (WH if p['st'] in ('banda', 'farma') else b); s = C(w, h, bg); fg = on(bg); s.t(.5, .10, p['jp'], 'jp', min(.08, .16 * w / h), fg, .86); s.t(.5, .17, p['es'], 'es', min(.045, .09 * w / h), fg, .86); s.r(.12, .24, .88, .56, WH); s.r(.12, .24, .88, .28, BK)
    for i in range(6): y = .305 + i * .042; s.r(.18, y, .18 + .28 + .1 * (i * 7 % 3), y + .012, (90, 90, 96)); s.r(.68, y, .82, y + .012, (90, 90, 96)); s.r(.16, y + .024, .84, y + .026, (190, 190, 194))
    for i in range(6): s.r(.12, .60 + i * .026, .88 - .12 * (i * 5 % 4) / 3, .608 + i * .026, mix(bg, fg, .55))
    s.bars(.16, .80, .84, .94, sum(map(ord, p['jp'])) % 999); return s.done()
def top(w, d, p):
    a, b = p['c1'], p['c2']; bg = a if p['st'] not in ('banda', 'natural', 'farma') else (WH if p['st'] != 'natural' else b); s = C(w, d, bg); s.r(0, .72, 1, .80, p['c2'] if bg != p['c2'] else a); s.t(.5, .38, p['jp'], 'jp', .42, on(bg), .8); return s.done()
def front(w, h, p): s = C(w, h, p['c1']); ST[p['st']](s, p); return s.done()


def foil(im, crimp=.045, k=.16, seed=1):
    """Brillo y arrugas de bolsa metalizada, con los sellos dentados arriba y abajo."""
    w, h = im.size; a = np.asarray(im).astype(float); r = np.random.default_rng(seed); yy, xx = np.mgrid[0:h, 0:w]; x, y = xx / w, yy / h; f = np.zeros((h, w))
    for _ in range(12): cx, cy, an, L = r.random(), r.random(), r.uniform(-.6, .6), r.uniform(.05, .22); u = (x - cx) * math.cos(an) + (y - cy) * math.sin(an) * h / w; v = -(x - cx) * math.sin(an) + (y - cy) * math.cos(an) * h / w; f += r.choice((-1, 1)) * np.exp(-(v / .018) ** 2 - (u / L) ** 2)
    f += .9 * np.exp(-((x - .22) / .055) ** 2) * (.6 + .4 * np.sin(y * 9)) - .6 * np.exp(-((x - .95) / .06) ** 2) - .6 * np.exp(-((x - .03) / .04) ** 2); f += .5 * np.exp(-((y - .10) / .03) ** 2) - .5 * np.exp(-((y - .92) / .04) ** 2); f = f if f.ndim == 3 else f[..., None]; a = np.clip(a * (1 + k * np.minimum(f, 0)) + 255 * k * .8 * np.maximum(f, 0), 0, 255)
    e = (y < crimp) | (y > 1 - crimp); a[e] = a[e] * .55 + 255 * (.10 + .22 * (np.sin(xx[e] / w * math.pi * 46) > 0))[:, None]; return Image.fromarray(a.astype('u1'))
def twice(im): o = Image.new('RGB', (im.width * 2, im.height)); o.paste(im, (0, 0)); o.paste(im, (im.width, 0)); return o
def cyl(im, k=.10):
    """Pequeño oscurecido en los bordes de cada repeticion: da vuelta al cilindro."""
    return im
def rim(im, top_, bot, frac=.05):
    """Aros metalicos de una lata."""
    w, h = im.size; a = np.asarray(im).astype(float); n = max(2, int(h * frac)); g = 150 + 90 * np.sin(np.linspace(.3, 2.9, n))[:, None, None]; a[:n] = g * np.array(top_) ; a[-n:] = g * np.array(bot); return Image.fromarray(np.clip(a, 0, 255).astype('u1'))


def bottle(w, h, p):
    """Tira completa de una botella: tapa, cuello, liquido y etiqueta. `bands` = [(desde, hasta, que)] en fraccion desde arriba."""
    s = C(w, h, p['liq']); L = p['liq']; cap, l0, l1 = p.get('cap', (240, 240, 240)), p.get('l0', .40), p.get('l1', .85); yy = np.linspace(0, 1, s.h)[:, None]; xx = np.linspace(0, 1, s.w)[None, :]; T = p.get('trans', .4); sh = 1 + T * (.55 * np.cos(xx * math.tau * 2) * .5 + .30 * np.sin(yy * 30 + 3 * np.sin(yy * 7)) * .3); a = np.clip(np.array(L)[None, None] * sh[..., None] + 255 * T * .35 * (np.abs(np.sin(xx * math.tau + .6)) > .975)[..., None], 0, 255); fill = p.get('fill', .16)
    if fill: a[: int(s.h * fill)] = np.clip(a[: int(s.h * fill)] * .4 + np.array(mix(L, WH, .8)) * .6, 0, 255)
    s.im = Image.fromarray(a.astype('u1')); s.d = ImageDraw.Draw(s.im); hc = p.get('caph', .075); s.r(0, 0, 1, hc, cap); [s.r(i / 60, .004, i / 60 + .006, hc - .006, mix(cap, BK, .16)) for i in range(60)] if p.get('grip', True) else None; s.r(0, hc, 1, hc + .010, mix(cap, BK, .25))
    f = C(w / 2, h * (l1 - l0), p['c1']); ST[p['st']](f, p); q = twice(f.im); s.im.paste(q.resize((s.w, int(s.h * (l1 - l0)))), (0, int(s.h * l0))); return s.done()


if __name__ == '__main__':
    import productos_lista as P
    ims = []
    for k, p in P.L.items():
        if p.get('ph') and not os.path.exists(FO + p['ph'] + '.webp'): continue
        try: ims.append((k, front(int(p['s'][0] * 1500), int(p['s'][1] * 1500), p) if p['k'] in ('box', 'bag', 'tray', 'book') else front(200, int(200 * p['s'][1] / (p['s'][0] * 1.57)), p) if p['k'] != 'bot' else bottle(260, 420, p)))
        except (FileNotFoundError, OSError) as e: print('falta foto', p.get('ph'))
    W = 1700; o = Image.new('RGB', (W, 3000), (128, 128, 130)); x = y = m = 8
    for k, i in ims:
        i = i.resize((int(i.width * 230 / i.height), 230)) if i.height > 230 else i
        if x + i.width > W - 8: x = 8; y += 240
        o.paste(i, (x, y)); x += i.width + 8
    o.crop((0, 0, W, y + 246)).save(sys.argv[1]); print(len(ims))
