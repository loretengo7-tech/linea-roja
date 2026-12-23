"""Dibuja la mascara de la cara de los chicos: R lineas, G iris, B blanco del ojo, A rubor y boca.
Mitad izquierda con los ojos abiertos, mitad derecha con los ojos cerrados. Uso: python3 kid_face.py salida.png"""
import sys
from PIL import Image, ImageDraw, ImageFilter
N, Q = 256, 4
W = N * Q


def layer(f, blur=0.0):
    im = Image.new("L", (W, W), 0)
    f(ImageDraw.Draw(im))
    if blur:
        im = im.filter(ImageFilter.GaussianBlur(blur * Q))
    return im.resize((N, N), Image.LANCZOS)


def el(d, x, y, rx, ry, v=255):
    d.ellipse([(x - rx) * W, (y - ry) * W, (x + rx) * W, (y + ry) * W], fill=v)


def arc(d, pts, w, v=255):
    p = [(x * W, y * W) for x, y in pts]
    d.line(p, fill=v, width=int(w * W), joint="curve")
    for x, y in (p[0], p[-1]):
        d.ellipse([x - w * W / 2, y - w * W / 2, x + w * W / 2, y + w * W / 2], fill=v)


def curve(x0, x1, y, h, n=16):
    return [(x0 + (x1 - x0) * i / n, y - h * (1 - (2 * i / n - 1) ** 2)) for i in range(n + 1)]


def face(open_):
    EX, EY = 0.205, 0.545

    def lines(d):
        for s in (-1, 1):
            c = 0.5 + s * EX
            arc(d, [(x, y - 0.0) for x, y in curve(c - 0.075, c + 0.075, 0.375, 0.018)], 0.013, 190)      # ceja
            if open_:
                el(d, c, EY, 0.030, 0.052)                                             # pupila
                arc(d, curve(c - 0.088, c + 0.088, EY - 0.045, 0.058), 0.021)          # parpado
                arc(d, [(c + s * 0.088, EY - 0.045), (c + s * 0.108, EY - 0.066)], 0.014)
            else:
                arc(d, curve(c - 0.082, c + 0.082, EY + 0.010, 0.040), 0.018)
        arc(d, curve(0.5 - 0.050, 0.5 + 0.050, 0.775, -0.022), 0.010, 150)             # boca

    def iris(d):
        if open_:
            for s in (-1, 1):
                el(d, 0.5 + s * EX, EY, 0.060, 0.082)

    def white(d):
        if open_:
            for s in (-1, 1):
                c = 0.5 + s * EX
                el(d, c, EY + 0.002, 0.082, 0.090)
        return

    def shine(d):
        if open_:
            for s in (-1, 1):
                c = 0.5 + s * EX
                el(d, c + 0.022, EY - 0.034, 0.018, 0.022)
                el(d, c - 0.024, EY + 0.040, 0.009, 0.010)

    def blush(d):
        for s in (-1, 1):
            el(d, 0.5 + s * 0.300, 0.665, 0.070, 0.042, 150)
        el(d, 0.5, 0.668, 0.020, 0.010, 110)

    li, ir, wh, sh = layer(lines), layer(iris), layer(white), layer(shine)
    # los brillos van sobre todo lo demas: borran lineas e iris y dejan blanco
    from PIL import ImageChops
    inv = ImageChops.invert(sh)
    li, ir, wh = ImageChops.multiply(li, inv), ImageChops.multiply(ir, inv), ImageChops.lighter(wh, sh)
    return Image.merge("RGBA", (li, ir, wh, layer(blush, 5.0)))


out = Image.new("RGBA", (N * 2, N))
out.paste(face(True), (0, 0))
out.paste(face(False), (N, 0))
out.save(sys.argv[1])
