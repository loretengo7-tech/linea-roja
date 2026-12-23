"""Dibujante de animé vectorial (skia) para los cortos de la tele. Personajes, naves y paisajes propios; nada copiado de obras existentes.
Todo se dibuja en un lienzo de 1280 x 720. Una cara mide `s` pixeles de alto y sus medidas van en fracciones de `s`."""
import math, os, sys
import numpy as np, skia
W, H = 1280, 720
INK = (42, 26, 46); WHITE = (255, 253, 250)
sin, cos, pi = math.sin, math.cos, math.pi
R_ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def hx(c): return tuple(int(c[i:i + 2], 16) for i in (0, 2, 4)) if isinstance(c, str) else c
def mix(a, b, k): a, b = hx(a), hx(b); return tuple(a[i] + (b[i] - a[i]) * k for i in range(3))
def col(c, a=1.0): c = hx(c); return skia.Color(*(int(max(0, min(255, v))) for v in c), int(255 * max(0, min(1, a))))
def lerp(a, b, k): return a + (b - a) * k
def cl(x, a=0.0, b=1.0): return max(a, min(b, x))
def ease(x): x = cl(x); return x * x * (3 - 2 * x)
def out(x): return 1 - (1 - cl(x)) ** 3
def back(x): x = cl(x) - 1; return 1 + 2.7 * x ** 3 + 1.7 * x ** 2
def twos(t, n=12): return math.floor(t * n + 1e-6) / n      # los personajes se mueven a 12 cuadros, como en la tele
def rnd(k, a=0.0, b=1.0): v = sin(k * 127.1 + 11.7) * 43758.5453; return a + (v - math.floor(v)) * (b - a)


def fill(c, a=1.0, blur=0, mode=None, shader=None):
    p = skia.Paint(AntiAlias=True, Color=col(c, a))
    if shader is not None: p.setShader(shader)
    if blur > .05: p.setMaskFilter(skia.MaskFilter.MakeBlur(skia.kNormal_BlurStyle, blur))
    if mode: p.setBlendMode({'add': skia.BlendMode.kPlus, 'screen': skia.BlendMode.kScreen, 'mul': skia.BlendMode.kMultiply, 'over': skia.BlendMode.kOverlay, 'soft': skia.BlendMode.kSoftLight}[mode])
    return p
def pen(c, w, a=1.0, blur=0, mode=None): p = fill(c, a, blur, mode); p.setStyle(skia.Paint.kStroke_Style); p.setStrokeWidth(w); p.setStrokeJoin(skia.Paint.kRound_Join); p.setStrokeCap(skia.Paint.kRound_Cap); return p
def lin(x0, y0, x1, y1, *cs): n = len(cs); return skia.GradientShader.MakeLinear([skia.Point(x0, y0), skia.Point(x1, y1)], [col(*(c if isinstance(c[0], (str, tuple)) and len(c) == 2 else (c,))) for c in cs], [i / (n - 1) for i in range(n)])
def rad(x, y, r, *cs): n = len(cs); return skia.GradientShader.MakeRadial(skia.Point(x, y), r, [col(*(c if isinstance(c[0], (str, tuple)) and len(c) == 2 else (c,))) for c in cs], [i / (n - 1) for i in range(n)])


def S(pts, close=True, k=.5):
    """Curva suave por los puntos. Un punto con tercer valor 1 queda en punta."""
    p = skia.Path(); n = len(pts); P = [np.array(q[:2], float) for q in pts]; sh = [len(q) > 2 and q[2] for q in pts]
    def tan(i, side):
        a, b = (i - 1) % n if close or i > 0 else i, (i + 1) % n if close or i < n - 1 else i
        if sh[i]: return (P[b] - P[i]) * .6 if side > 0 else (P[i] - P[a]) * .6
        return (P[b] - P[a]) * k
    p.moveTo(*P[0])
    for i in range(n if close else n - 1):
        j = (i + 1) % n; d = np.linalg.norm(P[j] - P[i]) + 1e-9; a, b = tan(i, 1), tan(j, -1); la, lb = np.linalg.norm(a) + 1e-9, np.linalg.norm(b) + 1e-9
        a, b = a / la * min(la, d * .9) * .62, b / lb * min(lb, d * .9) * .62; p.cubicTo(*(P[i] + a), *(P[j] - b), *P[j])
    if close: p.close()
    return p
def L(pts, close=True):
    p = skia.Path(); p.moveTo(*pts[0][:2]); [p.lineTo(*q[:2]) for q in pts[1:]]; close and p.close(); return p
def oval(x, y, rx, ry=None): p = skia.Path(); ry = rx if ry is None else ry; p.addOval(skia.Rect(x - rx, y - ry, x + rx, y + ry)); return p
def rect(x, y, w, h, r=0): p = skia.Path(); p.addRoundRect(skia.Rect(x, y, x + w, y + h), r, r); return p
def tr(p, m): q = skia.Path(); p.transform(m, q); return q


def shape(c, p, f, w=0, shade=None, ink=INK, clip=()):
    """Relleno con sombra de celuloide (`shade`: [(camino, color)]) y linea de tinta."""
    c.drawPath(p, fill(f) if not isinstance(f, skia.Paint) else f)
    if shade or clip:
        c.save(); c.clipPath(p, True)
        for q, s in (shade or []): c.drawPath(q, fill(s) if not isinstance(s, skia.Paint) else s)
        c.restore()
    if w: c.drawPath(p, pen(ink, w))


def strand(root, wd, tip, bend=0.0, a0=None):
    """Mechon: nace en `root` con ancho `wd` y termina en punta en `tip`."""
    r, t = np.array(root, float), np.array(tip, float); d = t - r; n = np.array([-d[1], d[0]]) / (np.linalg.norm(d) + 1e-9); a = n if a0 is None else np.array([cos(a0), sin(a0)]); m = (r + t) / 2 + n * bend
    return S([(*(r - a * wd / 2),), (*(m - n * wd * .42),), (*t, 1), (*(m + n * wd * .30),), (*(r + a * wd / 2),)])


# ---------------------------------------------------------------- personajes
def who(hair, eye, style='corto', cloth='3a4a7a', kind='uniforme', skin='ffe3d0', extra='', trim='ffffff', accent='e8364e', male=False, legs=None): return dict(hair=hx(hair), eye=hx(eye), style=style, cloth=hx(cloth), kind=kind, skin=hx(skin), extra=extra, trim=hx(trim), accent=hx(accent), male=male, legs=hx(legs) if legs else None)


CAST = {
    'kaito': who('e23a2c', 'f0a81e', 'puas', '23222e', 'campera', male=True, accent='ff5a2a', trim='e8e8ee'),
    'rei': who('2c3a68', '5aa0ff', 'corto', 'e8ecf4', 'campera', male=True, accent='3a8cff', trim='2a3350'),
    'hoshino': who('ffd768', '4a9cff', 'colitas', 'ff5c9e', 'idola', accent='ffe46a', trim='ffffff'),
    'mirai': who('5fe0e6', 'e65ad0', 'bob', '2c2c56', 'campera', extra='auris', accent='5fe0e6', trim='f4f4ff'),
    'sakura': who('5a3040', 'b45a4a', 'largo', '2b3c66', 'uniforme', accent='e8364e'),
    'haru': who('8a5a3c', '5a8a5a', 'revuelto', '2a3350', 'uniforme', male=True, accent='2a3350'),
    'yuki': who('dfe6f6', '6a8cf0', 'largo', 'f4f6ff', 'mecha', accent='4ad0ff', trim='3a4a8a'),
    'gen': who('2a2430', '3ac08a', 'puas', '2a5a8a', 'mecha', male=True, accent='ffb52a', trim='e8eef6'),
    'momo': who('ff8a5a', '3aa86a', 'cola', 'f6f0e4', 'chef', extra='vincha', accent='e02a30'),
    'ken': who('3a3a44', 'c8783a', 'puas', '2a2a30', 'chef', male=True, extra='vincha', accent='ffcf3a'),
    'nami': who('ffb04a', '2ab0b0', 'bob', 'ffffff', 'marinera', extra='gorro', accent='2a7ad0'),
    'riku': who('3a5a4a', 'd8a03a', 'revuelto', 'd83a3a', 'marinera', male=True, extra='panuelo', accent='ffd24a'),
    'lofi': who('6a4a6a', '9a6ab0', 'cola', 'e8a86a', 'buzo', extra='auris', accent='d86a7a'),
}


def eye(c, x, y, s, k, e, w, blink, look, male, far, mood):
    """Ojo centrado en (x, y); k = lado, far = achique por perspectiva."""
    hw, hh = .112 * s * far, (.088 if male else .118) * s; op = 1 - blink
    if mood == 'feliz' or op < .12:
        up = -1 if mood == 'feliz' else 1; c.drawPath(S([(x - hw, y + .02 * s), (x, y + (.05 * up) * s), (x + hw, y + .02 * s)], False), pen(INK, w * 2.2)); return
    top = y - hh * op * (.8 if mood == 'serio' else 1.0); bot = y + hh * .92; o, i = x + hw * k, x - hw * k
    sh = S([(i, y + .012 * s, 1), (lerp(i, o, .3), top + .012 * s), (lerp(i, o, .72), top + (.0 if mood != 'serio' else .012) * s), (o, y - .012 * s, 1), (lerp(i, o, .8), bot - .018 * s), (lerp(i, o, .35), bot - .008 * s)])
    c.drawPath(sh, fill(WHITE)); c.save(); c.clipPath(sh, True); c.drawRect(skia.Rect(x - hw * 1.5, top - .05 * s, x + hw * 1.5, top + .045 * s), fill('b9b0cc', .75))
    ix, iy = x + look[0] * .035 * s - k * .008 * s, y + .012 * s + look[1] * .03 * s; rx, ry = .070 * s * far, (.082 if male else .102) * s
    ir = oval(ix, iy, rx, ry); c.drawPath(ir, fill(e, shader=lin(ix, iy - ry, ix, iy + ry, mix(e, INK, .78), mix(e, INK, .25), e, mix(e, WHITE, .55)))); c.drawPath(ir, pen(mix(e, INK, .75), w * .9))
    c.drawPath(oval(ix, iy - .005 * s, rx * .42, ry * .46), fill(mix(e, INK, .88)))
    c.save(); c.clipPath(ir, True); c.drawPath(oval(ix, iy + ry * .9, rx * .8, ry * .42), fill(mix(e, WHITE, .75), .8)); c.restore()
    c.drawPath(oval(ix - rx * .42, iy - ry * .42, rx * .42, ry * .30), fill(WHITE)); c.drawPath(oval(ix + rx * .45, iy + ry * .40, rx * .20, ry * .14), fill(WHITE, .95)); c.restore()
    c.drawPath(S([(i, y + .010 * s, 1), (lerp(i, o, .3), top + .004 * s), (lerp(i, o, .72), top - .004 * s), (o + .012 * s * k, y - .030 * s, 1), (lerp(i, o, .74), top + .030 * s), (lerp(i, o, .32), top + .026 * s)]), fill(INK))
    if not male: [c.drawPath(L([(o - .012 * s * k, y - .035 * s - q * .022 * s), (o + (.034 - q * .012) * s * k, y - .062 * s - q * .026 * s), (o - .03 * s * k, y - .05 * s - q * .03 * s)]), fill(INK)) for q in (0, 1)]
    c.drawPath(S([(lerp(i, o, .55), bot - .006 * s), (lerp(i, o, .8), bot - .016 * s), (o - .006 * s * k, y + .028 * s)], False), pen(INK, w * .8, .8))
    c.drawPath(S([(lerp(i, o, .2), top - .026 * s), (lerp(i, o, .6), top - .036 * s), (lerp(i, o, .95), top - .012 * s)], False), pen(INK, w * .6, .55))


def head(c, x, y, s, q, t=0.0, yaw=0.0, tilt=0.0, blink=None, mouth=0.0, look=(0, 0), wind=1.0, mood='', bust=True, lit=None, arms=None, flat=None):
    """Cabeza (y busto). `mouth`: 0 sonrisa cerrada, >0 abierta, <0 seria. `lit`: color de luz de borde. `flat`: silueta de un color."""
    if isinstance(q, str): q = CAST[q]
    if flat is not None:
        c.saveLayer(None, skia.Paint(ColorFilter=skia.ColorFilters.Blend(col(flat), skia.BlendMode.kSrcIn))); head(c, x, y, s, q, t, yaw, tilt, blink, mouth, look, wind, mood, bust, None, arms); c.restore(); return
    w = max(1.6, s * .0085); sk, hr = q['skin'], q['hair']; sk2 = mix(mix(sk, 'e8848a', .42), 'a070b0', .12); h2 = mix(hr, mix(INK, '4a3a9a', .45), .40); h3 = mix(hr, WHITE, .55)
    if blink is None: b = (t * .37 + rnd(s) * 3) % 1.0; blink = cl(1 - abs(b - .5) * 22)
    sw = lambda k, a=1.0: wind * a * (sin(t * 5.2 + k * 1.7) * .035 + sin(t * 3.1 + k) * .025)
    dx = yaw * .10; P = lambda pts: [((a[0]) * s, a[1] * s, *a[2:]) for a in pts]
    c.save(); c.translate(x, y)
    st = q['style']; c.save(); c.rotate(math.degrees(tilt)); 
    def locks(ls, base=hr, lines=True, dark=False):
        ps = [strand((a[0] * s, a[1] * s), a[2] * s, (a[3] * s, a[4] * s), a[5] * s, a[6] if len(a) > 6 else None) for a in ls]
        for p in ps: c.drawPath(p, pen(INK, w * 2))
        for p in ps: c.drawPath(p, fill(h2 if dark else base))
        if lines and not dark:
            for p, a in zip(ps, ls):
                c.save(); c.clipPath(p, True); c.drawPath(strand(((a[0] + a[2] * .32) * s, a[1] * s), a[2] * .5 * s, ((a[3] + .012) * s, a[4] * s), a[5] * s, a[6] if len(a) > 6 else None), fill(h2, .85)); c.restore(); c.drawPath(p, pen(INK, w * .55, .45))
    # pelo de atras
    B = []
    if st == 'largo': B = [(-.40, -.1, .34, -.62 + sw(1, 2), 1.42, .10), (.40, -.1, .34, .62 + sw(2, 2), 1.42, -.10), (-.20, 0, .5, -.34 + sw(3, 2), 1.62, .05), (.20, 0, .5, .34 + sw(4, 2), 1.62, -.05), (0, 0, .6, sw(5, 2), 1.70, 0)]
    elif st in ('corto', 'revuelto'): B = [(-.36, -.1, .34, -.50 + sw(1), .42, .08), (.36, -.1, .34, .50 + sw(2), .42, -.08), (-.18, 0, .4, -.22 + sw(3), .56, .04), (.18, 0, .4, .22 + sw(4), .56, -.04)]
    elif st == 'bob': B = [(-.38, -.1, .40, -.48 + sw(1), .66, .14), (.38, -.1, .40, .48 + sw(2), .66, -.14), (-.15, 0, .5, -.2 + sw(3), .68, .02), (.15, 0, .5, .2 + sw(4), .68, -.02)]
    elif st == 'puas': B = [(-.36, -.1, .34, -.62 + sw(1), .34, .06), (.36, -.1, .34, .62 + sw(2), .34, -.06), (-.2, 0, .3, -.3 + sw(3), .52, 0), (.2, 0, .3, .3 + sw(4), .52, 0)]
    elif st in ('colitas', 'cola'): B = [(-.34, -.1, .36, -.42 + sw(1), .40, .08), (.34, -.1, .36, .42 + sw(2), .40, -.08)]
    if st == 'colitas':
        for k in (-1, 1): B += [(k * .50, -.34, .26, k * (.98 + sw(6 + k, 2.4)), .95, -k * .34), (k * .50, -.34, .28, k * (.80 + sw(8 + k, 2.4)), 1.18, -k * .26), (k * .50, -.34, .20, k * (.64 + sw(9 + k, 2)), .98, -k * .12)]
    if st == 'cola': k = 1 if yaw <= 0 else -1; B += [(k * .30, -.50, .30, k * (.98 + sw(6, 3)), .55, -k * .30), (k * .30, -.50, .28, k * (.80 + sw(7, 3)), .86, -k * .28), (k * .28, -.5, .2, k * (1.06 + sw(8, 3)), .22, -k * .22)]
    locks(B, dark=st not in ('colitas', 'cola'))
    if st in ('colitas', 'cola'):
        locks(B[:2], dark=True)
        for k in ((-1, 1) if st == 'colitas' else (1 if yaw <= 0 else -1,)):
            X, Y = (k * .47, -.36) if st == 'colitas' else (k * .30, -.50); [shape(c, S(P([(X, Y, 1), (X + d * .15, Y - .11), (X + d * .17, Y + .05)])), q['accent'], w) for d in (-1, 1)]; shape(c, oval(X * s, Y * s, .035 * s), mix(q['accent'], WHITE, .4), w)
    c.restore()
    if bust: torso(c, s, q, w, t, arms)
    c.rotate(math.degrees(tilt))
    if bust:
        shape(c, S(P([(-.105, .30, 1), (-.105, .56), (-.17, .68, 1), (0, .78), (.17, .68, 1), (.105, .56), (.105, .30, 1)])), sk, 0, [(S(P([(-.2, .28), (.2, .28), (.16, .52), (.02, .60), (-.13, .50)])), sk2)]); [c.drawPath(S(P([(k * .105, .42), (k * .108, .58), (k * .16, .67)]), False), pen(INK, w)) for k in (-1, 1)]
    # orejas y cara
    for k in (-1, 1): shape(c, S(P([(k * .40, -.03), (k * .475, -.05), (k * .46, .08), (k * .39, .13)])), sk2 if k * yaw > 0 else sk, w)
    y2 = yaw * .05; face = S(P([(-.41, -.30), (-.415, .02), (-.375 + y2, .22), (-.20 + y2, .425), (0 + yaw * .07, .505), (.20 + y2, .425), (.375 + y2, .22), (.415, .02), (.41, -.30), (0, -.52)]), k=.42)
    fr_sh = S(P([(-.5, -.5), (-.42, .10, 1), (-.30, -.02), (-.18, .03, 1), (-.02, -.07), (.10, .02, 1), (.24, -.04), (.34, .05, 1), (.42, .12), (.5, -.5)]))
    shape(c, face, sk, w, [(tr(fr_sh, skia.Matrix.Translate(dx * s * .5, .02 * s)), mix(sk, sk2, .75))])
    e = q['eye']; f = lambda k: 1 - .20 * max(0, k * yaw)
    for k in (-1, 1):
        c.drawPath(oval((k * .245 + dx) * s, .205 * s, .075 * s * f(k), .032 * s), fill('ff7a7a', .30 if mood != 'rubor' else .65, blur=.016 * s))
        if mood == 'rubor': [c.drawPath(L(P([(k * .245 + dx - .03 + i * .03, .225), (k * .245 + dx - .015 + i * .03, .185)]), False), pen('e85a6a', w * .7, .6)) for i in range(3)]
        eye(c, (k * .195 + dx) * s, .065 * s, s, k, e, w, blink, look, q['male'], f(k), mood)
        by = {'serio': (.03, -.035), 'triste': (-.045, .012), 'furia': (.045, -.05)}.get(mood, (-.004, .0)); X = k * .195 + dx
        c.drawPath(S(P([(X - k * .10, -.115 + by[0]), (X + k * .02, -.155 + (by[0] + by[1]) / 2), (X + k * .125, -.118 + by[1])]), False), pen(mix(h2, INK, .35), w * (2.0 if q['male'] else 1.35)))
    c.drawPath(L(P([(dx * 1.5 - .004, .185), (dx * 1.5 + .020, .222), (dx * 1.5 - .012, .226)])), fill(sk2)); c.drawPath(L(P([(dx * 1.5 + .018, .214), (dx * 1.5 - .006, .228)]), False), pen(INK, w * .7, .7))
    mx, my = dx * 1.25, .325
    if mouth > .06:
        mw, mh = .055 + .05 * min(1, mouth), .035 + .10 * mouth; m = S(P([(mx - mw, my - .02, 1), (mx, my - .008), (mx + mw, my - .02, 1), (mx + mw * .62, my + mh * .8), (mx, my + mh), (mx - mw * .62, my + mh * .8)]))
        shape(c, m, '8a2238', w, [(oval(mx * s, (my + mh * 1.05) * s, mw * .75 * s, mh * .55 * s), 'ff7a80'), (rect((mx - mw) * s, (my - .03) * s, mw * 2 * s, .034 * s), WHITE)])
    elif mouth < 0: c.drawPath(S(P([(mx - .045, my + .012), (mx, my), (mx + .045, my + .012)]), False), pen(INK, w))
    else: c.drawPath(S(P([(mx - .062, my - .014), (mx, my + .018), (mx + .062, my - .014)]), False), pen(INK, w * 1.1))
    # pelo de adelante: patillas, y arriba una sola pieza que nace de la coronilla
    if st == 'puas':
        locks([(-.34, -.30, .32, -.78 + sw(1), -.34, .02), (-.26, -.42, .32, -.66 + sw(2), -.76, .02), (-.08, -.50, .32, -.24 + sw(3), -1.02, .02), (.12, -.50, .32, .20 + sw(4), -1.06, 0), (.28, -.42, .32, .60 + sw(5), -.86, -.02), (.36, -.28, .32, .80 + sw(6), -.44, -.02), (-.40, -.14, .24, -.70 + sw(7), .02, .02), (.40, -.14, .24, .72 + sw(8), -.02, -.02)])
    if st == 'revuelto': locks([(-.30, -.40, .28, -.60 + sw(1), -.58, .04), (-.05, -.54, .26, -.16 + sw(2), -.82, .04), (.14, -.54, .26, .34 + sw(3), -.80, -.02), (.34, -.34, .28, .66 + sw(4), -.42, -.02), (-.40, -.12, .22, -.60 + sw(5), .14, .02), (.40, -.12, .22, .60 + sw(6), .14, -.02)])
    if st in ('largo', 'colitas', 'cola'): locks([(-.41, -.34, .17, -.45 + sw(1, 1.4), .62, .05), (.41, -.34, .17, .45 + sw(2, 1.4), .62, -.05), (-.36, -.30, .12, -.35 + sw(3, 1.2), .36, .03), (.36, -.30, .12, .35 + sw(4, 1.2), .36, -.03)])
    elif st == 'bob': locks([(-.40, -.34, .24, -.40 + sw(1), .54, .10), (.40, -.34, .24, .40 + sw(2), .54, -.10)])
    else: locks([(-.42, -.32, .16, -.43 + sw(1), .22, .03), (.42, -.32, .16, .43 + sw(2), .22, -.03)])
    TN = {'puas': ([(-.40, .12), (-.27, .00), (-.10, .10), (.10, -.02), (.26, .06), (.42, .13)], [-.33, -.19, -.01, .18, .34]),
          'bob': ([(-.38, .06), (-.22, .00), (-.06, .015), (.10, .015), (.25, .00), (.39, .06)], [-.30, -.14, .02, .18, .32]),
          'revuelto': ([(-.41, .10), (-.27, .03), (-.13, -.02), (.02, .09), (.21, -.01), (.41, .11)], [-.34, -.20, -.06, .12, .31])}.get(st) or ([(-.43, .16), (-.29, .05), (-.14, .00), (.03, .08), (.24, .00), (.43, .16)], [-.36, -.215, -.055, .135, .335])
    tips, nt = TN; q_ = lambda X: X + dx * .8 * (1 - abs(X) * 1.4); tips = [(q_(a) + sw(i, .45), b) for i, (a, b) in enumerate(tips)]; nt = [(q_(a), -.145 - .05 * (1 - abs(a) * 2)) for a in nt]
    pts = [(-.475, -.02, 1), (-.492, -.22), (-.40, -.50), (-.18, -.655), (.06, -.672), (.30, -.60), (.46, -.36), (.488, -.18), (.475, -.02, 1)]
    for i in range(5, -1, -1):
        X, Y = tips[i]; r = nt[i][0] if i < 5 else .475; ry = nt[i][1] if i < 5 else -.02; l = nt[i - 1][0] if i else -.475; ly = nt[i - 1][1] if i else -.02
        if i < 5: pts += [((r * .45 + X * .55) + .022, (ry + Y) / 2 - .012)]
        pts += [(X, Y, 1), ((l * .55 + X * .45) - .012, (ly + Y) / 2 - .03)] + ([(l, ly, 1)] if i else [])
    cap = S(P(pts), k=.45); cr = (.03 + dx * .5, -.62); hs = lin(0, -.62 * s, 0, .10 * s, mix(hr, h2, .25), hr, mix(hr, h3, .30)); c.drawPath(cap, pen(INK, w * 2)); c.drawPath(cap, fill(hr, shader=hs)); c.save(); c.clipPath(cap, True)
    for i in range(6):      # sombra de cada mechon, del lado contrario a la luz
        X, Y = tips[i]; r = nt[i] if i < 5 else (.47, -.05); c.drawPath(S(P([(r[0] + .01, r[1] - .20), (r[0] + .02, r[1]), (X + .004, Y + .01, 1), (X * .4 + r[0] * .6 - .012, (Y + r[1]) / 2 - .05), (r[0] - .035, r[1] - .09)])), fill(h2, .8))
    for i, (X, Y) in enumerate(nt): c.drawPath(S(P([(X, Y), (X * .92 + cr[0] * .08, Y - .16), (X * .55 + cr[0] * .45, Y * .35 + cr[1] * .65)]), False), pen(INK, w * .62, .55))
    ring = []      # brillo en arco: borde de arriba liso, abajo en puntas
    for k in range(17): X = -.39 + k * .0488; ring.append((q_(X), -.425 - .085 * (1 - (X / .42) ** 2)))
    for k in range(16, -1, -1): X = -.39 + k * .0488; ring.append((q_(X), -.385 - .085 * (1 - (X / .42) ** 2) + (.062 + .02 * (k % 3)) * (k % 2) * (1 - abs(X) * 1.2)))
    c.drawPath(L(P(ring)), fill(h3, .72))
    c.restore()
    if st == 'largo': c.drawPath(strand((.05 * s, -.655 * s), .05 * s, ((.20 + sw(9, 3)) * s, -.80 * s), .05 * s), fill(INK))
    ex = q['extra']
    if ex == 'auris':
        c.drawPath(S(P([(-.50, -.05), (-.46, -.48), (0, -.76), (.46, -.48), (.50, -.05)]), False), pen(INK, .085 * s)); c.drawPath(S(P([(-.50, -.05), (-.46, -.48), (0, -.76), (.46, -.48), (.50, -.05)]), False), pen('e8e8f2', .060 * s))
        for k in (-1, 1): shape(c, S(P([(k * .43, -.16), (k * .60, -.14), (k * .62, .06), (k * .58, .17), (k * .43, .16)])), '3a3a52', w, [(S(P([(k * .54, -.2), (k * .7, -.2), (k * .7, .2), (k * .54, .2)])), q['accent'])])
    elif ex == 'vincha':
        shape(c, S(P([(-.47, -.24, 1), (-.25, -.36), (0, -.395), (.25, -.36), (.47, -.24, 1), (.465, -.14, 1), (.25, -.26), (0, -.295), (-.25, -.26), (-.465, -.14, 1)])), WHITE, w); c.drawPath(oval(dx * s, -.345 * s, .042 * s), fill('e02a30')); 
        for i in (0, 1): shape(c, strand((.46 * s, -.2 * s), .07 * s, ((.86 + sw(3 + i, 3)) * s, (-.12 + i * .16) * s), .06 * s), WHITE, w)
    elif ex == 'gorro':
        shape(c, S(P([(-.52, -.34), (-.60, -.62), (-.20, -.86), (.30, -.84), (.62, -.60), (.52, -.34)])), WHITE, w, [(S(P([(.1, -.95), (.7, -.8), (.7, -.3), (.2, -.36), (.36, -.6)])), 'd4dcee')]); shape(c, S(P([(-.50, -.42, 1), (0, -.54), (.50, -.42, 1), (.50, -.30, 1), (0, -.41), (-.50, -.30, 1)])), q['accent'], w)
    elif ex == 'panuelo':
        shape(c, S(P([(-.49, -.22, 1), (-.45, -.50), (-.15, -.72), (.2, -.71), (.46, -.46), (.49, -.22, 1), (.2, -.36), (-.2, -.36)])), q['accent'], w, [(S(P([(.1, -.8), (.6, -.6), (.6, -.1), (.3, -.3), (.3, -.5)])), mix(q['accent'], INK, .25))]); [shape(c, strand((.46 * s, -.28 * s), .09 * s, ((.84 + sw(3 + i, 3)) * s, (-.30 + i * .20) * s), .05 * s), q['accent'], w) for i in (0, 1)]
    if lit: 
        c.drawPath(S(P([(.47, -.05), (.485, -.24), (.40, -.49), (.2, -.64)]), False), pen(lit, .022 * s, .95, blur=.006 * s, mode='screen'))
    c.restore()


def torso(c, s, q, w, t=0, arms=None):
    P = lambda pts: [(a[0] * s, a[1] * s, *a[2:]) for a in pts]; k_, cl_, tm, ac = q['kind'], q['cloth'], q['trim'], q['accent']; d2 = mix(cl_, mix(INK, '3a3a8a', .4), .34); m = 1.12 if q['male'] else 1.0
    body = S(P([(-.17, .60, 1), (-.34 * m, .70), (-.62 * m, .82), (-.74 * m, 1.10), (-.80 * m, 2.6, 1), (.80 * m, 2.6, 1), (.74 * m, 1.10), (.62 * m, .82), (.34 * m, .70), (.17, .60, 1), (0, .74)]))
    sh = [(S(P([(.30, .6), (.9, .7), (.95, 2.6), (.40, 2.6), (.52, 1.5), (.46, 1.0)])), d2), (S(P([(-.14, .6), (.18, .6), (.12, .96), (-.05, .9)])), mix(d2, INK, .1))]
    if k_ == 'idola':
        shape(c, S(P([(-.17, .60, 1), (-.40, .72), (-.60, .84), (-.62, 1.0), (-.44, 1.06), (-.48, 2.6, 1), (.48, 2.6, 1), (.44, 1.06), (.62, 1.0), (.60, .84), (.40, .72), (.17, .60, 1)])), q['skin'], w)
        shape(c, S(P([(-.44, .98, 1), (-.20, .90), (0, .98, 1), (.20, .90), (.44, .98, 1), (.42, 1.5), (.50, 2.6, 1), (-.50, 2.6, 1), (-.42, 1.5)])), cl_, w, [(S(P([(.1, .9), (.6, .9), (.6, 2.6), (.2, 2.6)])), d2), (rect(-.6 * s, 1.36 * s, 1.2 * s, .05 * s), tm)])
        for k in (-1, 1): shape(c, S(P([(k * .40, .74), (k * .62, .74), (k * .78, .92), (k * .70, 1.08), (k * .48, 1.02)])), mix(cl_, WHITE, .45), w)
        shape(c, S(P([(-.17, .63, 1), (0, .72), (.17, .63, 1), (.17, .70, 1), (0, .80), (-.17, .70, 1)])), ac, w); [shape(c, S(P([(0, 1.02, 1), (k * .20, .92), (k * .22, 1.14)])), ac, w) for k in (-1, 1)]; shape(c, oval(0, 1.02 * s, .045 * s), mix(ac, WHITE, .5), w)
    elif k_ == 'mecha':
        shape(c, body, cl_, w, sh); shape(c, S(P([(-.20, .58, 1), (-.24, .74), (0, .92), (.24, .74), (.20, .58, 1), (.13, .74), (0, .80), (-.13, .74)])), tm, w); shape(c, L(P([(-.30, .96), (0, 1.12), (.30, .96), (.26, 1.36), (0, 1.52), (-.26, 1.36)])), mix(tm, WHITE, .15), w, [(oval(0, 1.24 * s, .10 * s), ac)])
        [shape(c, S(P([(k * .40, .74), (k * .74, .80), (k * .90, 1.10), (k * .60, 1.14)])), tm, w, [(S(P([(k * .6, .7), (k * 1, .9), (k * .95, 1.2), (k * .7, 1.1)])), mix(tm, INK, .3))]) for k in (-1, 1)]
    elif k_ == 'campera':
        shape(c, body, cl_, w, sh); shape(c, S(P([(-.16, .62, 1), (0, .72), (.16, .62, 1), (.12, 2.6, 1), (-.12, 2.6, 1)])), tm, w); [shape(c, S(P([(k * .16, .56, 1), (k * .34, .68), (k * .30, .98, 1), (k * .10, .84)])), mix(cl_, WHITE, .16), w) for k in (-1, 1)]; [c.drawPath(S(P([(k * .50 * m, .80), (k * .60 * m, 1.3), (k * .60 * m, 2.6)]), False), pen(ac, .045 * s)) for k in (-1, 1)]
    elif k_ == 'chef':
        shape(c, body, cl_, w, sh); [c.drawPath(L(P([(k * .04, .74), (-k * .30, 1.5)]), False), pen(INK, w)) for k in (1,)]; shape(c, L(P([(-.17, .60), (0, .98), (.17, .60), (.25, .64), (.02, 1.10), (-.02, 1.10), (-.25, .64)])), ac, w); shape(c, L(P([(-.46, 1.55), (.46, 1.55), (.52, 2.6), (-.52, 2.6)])), mix(ac, INK, .35), w)
    elif k_ == 'marinera':
        shape(c, body, cl_, w, sh); shape(c, L(P([(-.18, .60), (-.46, .74), (-.36, 1.10), (0, 1.22), (.36, 1.10), (.46, .74), (.18, .60), (0, 1.0)])), ac if not q['male'] else mix(cl_, INK, .3), w); shape(c, L(P([(0, 1.16), (-.10, 1.5), (.0, 1.42), (.10, 1.5)])), 'ffd24a' if not q['male'] else WHITE, w)
    elif k_ == 'buzo':
        shape(c, body, cl_, w, sh); shape(c, S(P([(-.30, .60), (-.34, .78), (0, .98), (.34, .78), (.30, .60), (.14, .76), (0, .80), (-.14, .76)])), mix(cl_, INK, .18), w); [c.drawPath(L(P([(k * .07, .92), (k * .08, 1.24)]), False), pen(WHITE, .02 * s)) for k in (-1, 1)]
    else:      # uniforme
        shape(c, body, cl_, w, sh)
        if q['male']: shape(c, L(P([(-.16, .60), (0, .92), (.16, .60), (.12, 1.3), (-.12, 1.3)])), WHITE, w); [shape(c, L(P([(k * .17, .60), (k * .30, .70), (k * .20, 1.1), (0, 1.36)])), mix(cl_, WHITE, .12), w) for k in (-1, 1)]; shape(c, L(P([(-.03, .84), (.03, .84), (.05, 1.24), (0, 1.32), (-.05, 1.24)])), 'b03040', w)
        else: shape(c, L(P([(-.17, .60), (-.40, .72), (-.30, 1.02), (0, 1.20), (.30, 1.02), (.40, .72), (.17, .60), (0, 1.0)])), WHITE, w); [shape(c, S(P([(0, 1.10, 1), (k * .20, 1.02), (k * .22, 1.22)])), ac, w) for k in (-1, 1)]; [shape(c, L(P([(0, 1.12), (k * .05, 1.45), (k * .14, 1.42)])), ac, w) for k in (-1, 1)]


# ---------------------------------------------------------------- cuerpo entero
def limb(c, a, b, r0, r1, f, w, sh=None):
    a, b = np.array(a, float), np.array(b, float); d = b - a; n = np.array([-d[1], d[0]]) / (np.linalg.norm(d) + 1e-9); m = (a + b) / 2
    p = S([(*(a + n * r0),), (*(m + n * (r0 * .55 + r1 * .5)),), (*(b + n * r1),), (*(b + d / (np.linalg.norm(d) + 1e-9) * r1 * .7),), (*(b - n * r1),), (*(m - n * (r0 * .55 + r1 * .5)),), (*(a - n * r0),), (*(a - d / (np.linalg.norm(d) + 1e-9) * r0 * .7),)])
    shape(c, p, f, w, [(S([(*(a - n * r0 * .2),), (*(b - n * r1 * .2),), (*(b - n * r1 * 2),), (*(a - n * r0 * 2),)]), sh)] if sh else None)


def figure(c, x, y, h, q, ps, t=0, face=1, yaw=None, mouth=0, mood='', wind=1, flat=None, prop=None):
    """Cuerpo entero: (x, y) = cadera, `h` alto total. ps: lean, a1/a2 (hombro, codo), l1/l2 (cadera, rodilla), en radianes desde abajo hacia adelante."""
    if isinstance(q, str): q = CAST[q]
    if flat is not None: c.saveLayer(None, skia.Paint(ColorFilter=skia.ColorFilters.Blend(col(flat), skia.BlendMode.kSrcIn))); figure(c, x, y, h, q, ps, t, face, yaw, mouth, mood, wind, None, prop); c.restore(); return
    s = h * .20; w = max(1.4, h * .0042); lean = ps.get('lean', 0); c.save(); c.translate(x, y); c.scale(face, 1); cl_, sk = q['cloth'], q['skin']; d2 = mix(cl_, INK, .3); sk2 = mix(sk, 'd8848a', .45)
    male, k_ = q['male'], q['kind']; leg = q['legs'] or (mix(cl_, INK, .15) if male or k_ in ('mecha', 'campera', 'buzo') else ('4a3038' if k_ == 'chef' else sk)); up = np.array([sin(lean), -cos(lean)]); neck = up * h * .285; sho = up * h * .255; go = lambda o, a, l: np.array(o) + np.array([sin(a), cos(a)]) * l
    def arm(a, near):
        o = sho + np.array([(-.022 if near else .036) * h, 0]); e = go(o, a[0], h * .135); n = go(e, a[0] + a[1], h * .125); c1 = q['cloth'] if k_ not in ('idola',) else sk; c1 = c1 if near else mix(c1, INK, .14)
        limb(c, e, n, h * .020, h * .015, c1 if k_ in ('uniforme', 'mecha', 'buzo') or male and k_ != 'marinera' else (sk if near else sk2), w); limb(c, o, e, h * .029, h * .021, c1, w); shape(c, oval(*(n + (n - e) / (np.linalg.norm(n - e) + 1e-9) * h * .012), h * .019), sk if k_ != 'mecha' else q['trim'], w); return n
    def lg(a, near):
        o = np.array([(-.006 if near else .02) * h, 0]); kn = go(o, a[0], h * .235); an = go(kn, a[0] + a[1], h * .235); f = leg if near else mix(leg, INK, .16); shoe = '3a2a30' if k_ == 'uniforme' else (q['trim'] if k_ != 'idola' else q['accent'])
        limb(c, kn, an, h * .034, h * .021, f, w); limb(c, o, kn, h * .052, h * .035, f, w)
        if k_ in ('uniforme', 'marinera', 'idola') and not male: limb(c, lerp(kn, an, .35 if k_ != 'uniforme' else .1), an, h * .033, h * .023, WHITE if k_ == 'idola' else mix('2a2a3a', INK, .2), w)
        g = a[0] + a[1] + ps.get('foot', 0); fw = np.array([cos(g), -sin(g)]); dn = np.array([sin(g), cos(g)]); shape(c, S([(*(an - fw * h * .024),), (*(an + dn * h * .028 - fw * h * .026), 1), (*(an + dn * h * .030 + fw * h * .070),), (*(an + fw * h * .06 + dn * h * .008),), (*(an + fw * h * .02 - dn * h * .008),)]), shoe, w); return an
    hb = arm(ps['a2'], False); lg(ps['l2'], False)
    lg(ps['l1'], True); u, v = up, np.array([-up[1], up[0]]); B = lambda a, b: (*(v * a * h + u * b * h),)
    if k_ in ('uniforme', 'marinera', 'idola') and not male:
        f = .12 + .02 * sin(t * 7); sw = ps.get('skirt', 0) * .05; shape(c, S([(*B(-.05, .07), 1), (*B(-.115 - sw, -.045),), (*B(-f - sw, -.085), 1), (*B(-.06 - sw, -.100),), (*B(0, -.092),), (*B(.07, -.100),), (*B(f - .01, -.080), 1), (*B(.05, .07), 1)]), cl_ if k_ != 'marinera' else q['accent'], w, [(S([(*B(-.02 + i * .05, .06),), (*B(-.06 + i * .07, -.12),), (*B(-.035 + i * .07, -.12),)]), mix(cl_ if k_ != 'marinera' else q['accent'], INK, .3)) for i in range(3)])
    shape(c, S([(*B(-.055, -.02),), (*B(-.050, .08),), (*B(-.078, .20),), (*B(-.060, .262),), (*B(0, .285),), (*B(.062, .262),), (*B(.078, .20),), (*B(.052, .08),), (*B(.058, -.02),)]), cl_ if k_ != 'uniforme' or male else WHITE, w, [(S([(*B(-.1, -.05),), (*B(-.02, -.05),), (*B(-.03, .3),), (*B(-.1, .3),)]), d2 if k_ != 'uniforme' or male else 'cfd4e8')])
    if k_ in ('campera', 'chef', 'mecha'): c.drawPath(L([B(.02, .28), B(.026, 0)], False), pen(q['accent'], h * .012))
    if k_ in ('uniforme', 'idola', 'marinera'): shape(c, S([(*B(.02, .235), 1), (*B(-.03, .255),), (*B(-.03, .20),)]), q['accent'], w); shape(c, S([(*B(.02, .235), 1), (*B(.07, .255),), (*B(.07, .20),)]), q['accent'], w)
    hi_ = ps['a1'][0] > 1.9; ha = arm(ps['a1'], True) if hi_ else None
    hd = neck + up * h * .070 + np.array([.012 * h, 0]); limb(c, neck - up * h * .02, neck + up * h * .03, h * .020, h * .018, sk2, w * .7)
    head(c, hd[0], hd[1], s, q, t, .8 if yaw is None else yaw, lean * .5 + ps.get('nod', 0), mouth=mouth, mood=mood, wind=wind * 1.6, bust=False)
    ha = ha if hi_ else arm(ps['a1'], True)
    if prop: prop(c, ha, hb, h, w)
    c.restore(); return ha, hb


def run_pose(p, k=1.0):
    """Ciclo de carrera; p en vueltas."""
    a = 2 * pi * p; g = lambda f: (sin(f) * .95 * k + .10, -(.25 + 1.15 * max(0, sin(f + 1.9)) ** 1.2) * k); return dict(lean=.26 * k, a1=(-sin(a) * 1.05 * k, 1.35), a2=(sin(a) * 1.05 * k, 1.35), l1=g(a), l2=g(a + pi), skirt=1, bob=abs(cos(a)) * .03)


# ---------------------------------------------------------------- escenarios y efectos
def sky(c, *cs): c.drawRect(skia.Rect(0, 0, W, H), fill(WHITE, shader=lin(0, 0, 0, H, *cs)))
def moon(c, x, y, r, a='ff3a2a', b='ffb08a'):
    c.drawCircle(x, y, r * 2.6, fill(a, 1, shader=rad(x, y, r * 2.6, (a, .55), (a, .16), (a, 0)))); c.drawCircle(x, y, r, fill(b, shader=rad(x - r * .3, y - r * .3, r * 1.5, b, mix(a, b, .4), a)))
    [c.drawCircle(x + r * u, y + r * v, r * q, fill(mix(a, INK, .2), .28)) for u, v, q in ((-.3, .2, .2), (.35, -.25, .14), (.2, .45, .17), (-.45, -.35, .1), (.55, .2, .08))]
def stars(c, n, t, seed=0, dy=0, a=1.0):
    for i in range(n): r = rnd(i + seed, .8, 2.6); c.drawCircle(rnd(i * 3 + seed, 0, W), (rnd(i * 7 + seed, 0, H) + dy) % H, r, fill(WHITE, a * (.45 + .55 * abs(sin(t * 2.4 + i)))))
def cloud(c, x, y, s, base='ffffff', sh='b8c8ee', seed=0, n=9):
    """Cumulo pintado: tres pasadas de circulos (sombra, medio, luz)."""
    pts = [((i / (n - 1) - .5) * 2.1, -(.42 + .34 * rnd(i + seed)) * (1 - (abs(i / (n - 1) - .5) * 1.9) ** 2), rnd(i * 5 + seed, .28, .44)) for i in range(n)]
    for k, (f, d) in enumerate(((sh, 0), (mix(base, sh, .35), .07), (base, .14))):
        p = skia.Path()
        for a, b, r in pts: p.addCircle(x + a * s - d * s * .6, y + b * s - d * s * .8, max(1, r * s * (1 - d * 1.2)))
        if k == 0: p.addRect(skia.Rect(x - s * 1.05, y - .28 * s, x + s * 1.05, y + .1 * s))
        c.save(); c.clipRect(skia.Rect(-W, -H, 2 * W, y + .1 * s)); c.drawPath(p, fill(f)); c.restore()
def city(c, off, base, h0, h1, f, win=None, seed=0, w0=60, w1=150, lit=.4, glow=None):
    x, i = -200.0 - (off % 4000), 0; c.save()
    while x < W + 50:
        w = rnd(i + seed, w0, w1); h = rnd(i * 3 + seed, h0, h1)
        if x + w > -20:
            c.drawRect(skia.Rect(x, base - h, x + w + 1, H), fill(f, shader=lin(0, base - h, 0, base, mix(f, INK, .1), f if glow is None else mix(f, glow, .4))))
            if rnd(i * 11 + seed) < .4: c.drawRect(skia.Rect(x + w * .4, base - h - rnd(i, 14, 50), x + w * .4 + 4, base - h), fill(mix(f, INK, .1)))
            if win:
                for yy in np.arange(base - h + 12, min(H, base), 17):
                    for k, xx in enumerate(np.arange(x + 8, x + w - 10, 14)):
                        z = rnd(i * 101 + k * 7 + int((yy - base) / 17) * 13 + seed)
                        if z < lit: c.drawRect(skia.Rect(xx, yy, xx + 7, yy + 9), fill(win[int(z * 997) % len(win)], .5 + .5 * rnd(z * 91)))
        x += w; i += 1
    c.restore()
def focus(c, t, col_=WHITE, n=90, r0=300, a=.9, cx=W / 2, cy=H / 2, w=.018):
    k = int(t * 12)
    for i in range(n):
        g = 2 * pi * i / n + rnd(i + k * 17, -.03, .03); r = r0 * rnd(i * 3 + k * 5, .85, 1.7); b = w * rnd(i + k, .3, 1.2); c.drawPath(L([(cx + cos(g) * r * 1.5, cy + sin(g) * r), (cx + cos(g - b) * 1500, cy + sin(g - b) * 1500), (cx + cos(g + b) * 1500, cy + sin(g + b) * 1500)]), fill(col_, a))
def speed(c, t, col_=WHITE, n=40, a=.7, y0=0, y1=H, v=5200, dirn=-1):
    for i in range(n): y = rnd(i * 5 + int(t * 12) * 3, y0, y1); L_ = rnd(i, 160, 700); x = (rnd(i * 9, 0, 2600) + dirn * t * v * rnd(i, .7, 1.3)) % 2600 - 700; c.drawPath(L([(x, y), (x + L_, y - rnd(i, 1, 4)), (x + L_, y + rnd(i, 1, 4))]) if dirn < 0 else L([(x + L_, y), (x, y - rnd(i, 1, 4)), (x, y + rnd(i, 1, 4))]), fill(col_, a * rnd(i * 2, .4, 1)))
def petals(c, t, n=40, f='ffb8cc', v=120, s=11, seed=0, a=.95):
    for i in range(n):
        x = (rnd(i + seed, 0, W + 200) + t * v * rnd(i, .8, 1.6) + 30 * sin(t * 2 + i)) % (W + 200) - 100; y = (rnd(i * 3 + seed, 0, H + 100) + t * v * .6 * rnd(i * 2, .7, 1.5)) % (H + 100) - 50; r = s * rnd(i * 7, .6, 1.7)
        c.save(); c.translate(x, y); c.rotate(math.degrees(t * 3 * rnd(i, .5, 1.5) + i)); c.scale(1, .35 + .65 * abs(sin(t * 2.6 + i * 2))); c.drawPath(S([(0, -r, 1), (r * .7, -r * .2), (r * .35, r * .9), (0, r * .65, 1), (-r * .35, r * .9), (-r * .7, -r * .2)]), fill(mix(f, WHITE, rnd(i, 0, .5)), a)); c.restore()
def sparkle(c, x, y, r, f=WHITE, a=1.0, g=0): c.save(); c.translate(x, y); c.rotate(g); c.drawPath(L([(0, -r), (r * .12, -r * .12), (r, 0), (r * .12, r * .12), (0, r), (-r * .12, r * .12), (-r, 0), (-r * .12, -r * .12)]), fill(f, a)); c.drawCircle(0, 0, r * .55, fill(f, a * .5, blur=r * .25, mode='screen')); c.restore()
def star5(r, k=.45): return L([((r if i % 2 == 0 else r * k) * sin(i * pi / 5), -(r if i % 2 == 0 else r * k) * cos(i * pi / 5)) for i in range(10)])
def flash(c, a, f=WHITE): a > 0 and c.drawRect(skia.Rect(0, 0, W, H), fill(f, a))
def glow(c, x, y, r, f, a=.8): c.drawCircle(x, y, r, fill(f, 1, mode='screen', shader=rad(x, y, r, (f, a), (f, a * .35), (f, 0))))
def boom(c, x, y, r, u, seed=0, hot='ffd24a', mid='ff7a2a', smoke='5a3a4a'):
    """Explosion de celuloide: bolas que crecen y se enfrian."""
    if u <= 0 or u >= 1: return
    if u < .16: c.drawCircle(x, y, r * (1.6 - u * 3), fill(WHITE)); glow(c, x, y, r * 3, hot, 1); return
    for k, (f, d) in enumerate(((mix(smoke, INK, .3), 1.0), (mix(mid, smoke, cl(u * 1.4 - .3)), .86), (mix(hot, mix(mid, smoke, .5), cl(u * 1.7 - .3)), .62), (mix(WHITE, mid, cl(u * 2)), .30 * (1 - u)))):
        p = skia.Path()
        for i in range(13): g = i * 2.4 + seed; q = r * out(u * 1.3) * rnd(i + seed, .25, .95); p.addCircle(x + cos(g) * q, y + sin(g) * q * .85 - u * r * .3, max(.1, r * rnd(i * 3 + seed, .24, .5) * d * (1 - max(0, u - .5) * 1.8)))
        c.drawPath(p, fill(f, 1 - cl((u - .75) * 4)))
    for i in range(10): g = i * .63 + seed; q = r * (1 + 2.2 * out(u)) * rnd(i, .7, 1.2); c.drawPath(L([(x + cos(g) * q, y + sin(g) * q), (x + cos(g) * q * .8 - sin(g) * 4, y + sin(g) * q * .8 + cos(g) * 4), (x + cos(g) * q * .8 + sin(g) * 4, y + sin(g) * q * .8 - cos(g) * 4)]), fill(hot, 1 - u))
def halftone(c, f, a=.5, s=26, y0=0, y1=H, up=True):
    for j in range(int((y1 - y0) / (s * .5))):
        y = y0 + j * s * .5; k = (y - y0) / (y1 - y0); r = s * .36 * (k if up else 1 - k)
        if r > .8: [c.drawCircle(x, y, r, fill(f, a)) for x in np.arange((j % 2) * s * .5, W + s, s)]


_f = {}
def font(size, kind='jp'):
    k = (kind, round(size))
    if k not in _f:
        n = {'jp': '/usr/share/fonts/opentype/noto/NotoSansCJK-Black.ttc', 'serif': '/usr/share/fonts/opentype/noto/NotoSerifCJK-Bold.ttc'}.get(kind); n = n if n is None or os.path.exists(n) else n.replace('Black', 'Bold')
        if kind == 'es': n = _barlow()
        _f[k] = skia.Font(skia.Typeface.MakeFromFile(n), size); _f[k].setEdging(skia.Font.Edging.kAntiAlias)
    return _f[k]
def _barlow():
    from fontTools.ttLib import TTFont
    p = '/tmp/barlow700.ttf'
    if not os.path.exists(p): t = TTFont(R_ + '/assets/fonts/barlow-condensed-latin-700-normal.woff2'); t.flavor = None; t.save(p)
    return p
def text(c, x, y, s, size, f=WHITE, kind='jp', edge=INK, ew=0, a=1.0, align=.5, track=0, glow_=None):
    F = font(size, kind); w = F.measureText(s) + track * (len(s) - 1); x0 = x - w * align
    for ps in ([pen(glow_, size * .12, .9 * a, blur=size * .14)] if glow_ else []) + ([pen(edge, ew, a)] if ew else []) + [f if isinstance(f, skia.Paint) else fill(f, a)]:
        X = x0
        if track == 0: c.drawString(s, X, y, F, ps)
        else:
            for ch in s: c.drawString(ch, X, y, F, ps); X += F.measureText(ch) + track
    return w
def sub(c, a, b, k=1.0):
    """Letra de la cancion: japones y español."""
    text(c, W / 2, H - 62, a, 34, WHITE, 'jp', INK, 7, k); text(c, W / 2, H - 28, b, 27, 'ffe9a8', 'es', INK, 6, k)
