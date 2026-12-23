"""Logo de Akai Yoru: icono (iOS y Android), titulo del menu y pantalla de arranque.
Todo es dibujo vectorial propio (SVG) convertido a PNG con Chromium. Uso: python3 tools/gen_logo.py"""
import base64, io, os, random, subprocess, sys, tempfile
from fontTools import subset
from fontTools.ttLib import TTFont
from PIL import Image

R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CHROME = os.environ.get('CHROME', '/opt/pw-browsers/chromium')
CJK = '/usr/share/fonts/opentype/noto/NotoSansCJK-Black.ttc'
if not os.path.exists(CJK): CJK = CJK.replace('Black', 'Bold')


def fonts():
    f = TTFont(CJK, fontNumber=0); s = subset.Subsetter(); s.populate(text='赤い夜'); s.subset(f)
    o = io.BytesIO(); f.save(o); j = base64.b64encode(o.getvalue()).decode()
    b = base64.b64encode(open(R + '/assets/fonts/barlow-condensed-latin-700-italic.woff2', 'rb').read()).decode()
    m = base64.b64encode(open(R + '/assets/fonts/barlow-condensed-latin-600-normal.woff2', 'rb').read()).decode()
    return '''<style>@font-face{font-family:J;src:url(data:font/otf;base64,%s)}@font-face{font-family:B;src:url(data:font/woff2;base64,%s)}
@font-face{font-family:M;src:url(data:font/woff2;base64,%s)}</style>''' % (j, b, m)


def render(svg, w, h, out, clear=False):
    with tempfile.TemporaryDirectory() as t:
        open(t + '/a.html', 'w').write('<!doctype html><meta charset=utf-8><body style="margin:0;background:transparent">' + svg)
        subprocess.run([CHROME, '--headless', '--no-sandbox', '--hide-scrollbars', '--force-device-scale-factor=2', '--default-background-color=00000000',
                        '--window-size=%d,%d' % (w, h), '--screenshot=' + t + '/a.png', 'file://' + t + '/a.html'], check=True, stderr=subprocess.DEVNULL)
        im = Image.open(t + '/a.png').convert('RGBA').crop((0, 0, w * 2, h * 2)).resize((w, h), Image.LANCZOS)
    (im if clear else im.convert('RGB')).save(out, optimize=True)


DEFS = '''<defs>
<linearGradient id="sky" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#07060f"/><stop offset=".45" stop-color="#1d0a2c"/><stop offset=".68" stop-color="#5a0c33"/><stop offset="1" stop-color="#12040c"/></linearGradient>
<linearGradient id="sun" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ff6a2b"/><stop offset=".55" stop-color="#ff2a1f"/><stop offset="1" stop-color="#d3083a"/></linearGradient>
<linearGradient id="body" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#2a2030"/><stop offset=".35" stop-color="#120d18"/><stop offset="1" stop-color="#050408"/></linearGradient>
<linearGradient id="glass" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#4b1330"/><stop offset="1" stop-color="#0c0710"/></linearGradient>
<linearGradient id="road" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#2b0817"/><stop offset="1" stop-color="#060409"/></linearGradient>
<linearGradient id="beam" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#ff1a1a" stop-opacity="0"/><stop offset=".25" stop-color="#ff2a22"/><stop offset=".75" stop-color="#ff2a22"/><stop offset="1" stop-color="#ff1a1a" stop-opacity="0"/></linearGradient>
<filter id="b8" x="-50%" y="-200%" width="200%" height="500%"><feGaussianBlur stdDeviation="8"/></filter>
<filter id="b22" x="-50%" y="-600%" width="200%" height="1300%"><feGaussianBlur stdDeviation="22"/></filter>
<filter id="b50" x="-60%" y="-1000%" width="220%" height="2100%"><feGaussianBlur stdDeviation="50"/></filter>
</defs>'''


def skyline(seed=7):
    """Torres a los costados, con el sol libre en el medio."""
    rnd = random.Random(seed); s = ''; neon = ['#2ff3e0', '#ff3d9a', '#ffb347', '#7a6bff']
    for side in (0, 1):
        x = -300
        while x < 330:
            w = rnd.choice([62, 74, 88]); h = 470 - max(x, -40) * 0.95 + rnd.uniform(-50, 50); X = x if side == 0 else 1024 - x - w; top = 690 - h; c = rnd.choice(neon)
            s += '<rect x="%.0f" y="%.0f" width="%d" height="%.0f" fill="#0b0714"/>' % (X - 5, top + 3, w + 10, h + 10)
            s += '<rect x="%.0f" y="%.0f" width="%d" height="7" fill="%s"/><rect x="%.0f" y="%.0f" width="%d" height="7" fill="%s" filter="url(#b8)"/>' % (X, top, w, c, X, top, w, c)
            for r in range(int(h // 34)):
                for k in range(3):
                    if rnd.random() < .55:
                        s += '<rect x="%.1f" y="%.1f" width="%.1f" height="13" fill="%s" opacity="%.2f"/>' % (X + 10 + k * (w - 16) / 3, top + 24 + r * 34, (w - 34) / 3, rnd.choice([c, '#ffd9a0', '#ffd9a0']), rnd.uniform(.35, .95))
            x += w + 5
    return s


def car():
    """Coupe bajo visto de atras. La barra de luz es la linea roja."""
    body = 'M512 470 C 610 470 664 478 694 500 L 748 590 C 800 598 836 612 846 640 L 858 742 C 860 786 846 812 826 816 L 198 816 C 178 812 164 786 166 742 L 178 640 C 188 612 224 598 276 590 L 330 500 C 360 478 414 470 512 470 Z'
    return '''<ellipse cx="512" cy="842" rx="400" ry="34" fill="#000" opacity=".75" filter="url(#b22)"/>
<rect x="190" y="730" width="118" height="128" rx="26" fill="#040306"/><rect x="716" y="730" width="118" height="128" rx="26" fill="#040306"/>
<path d="%s" fill="url(#body)"/><path d="%s" fill="none" stroke="#ff5a46" stroke-opacity=".55" stroke-width="5"/>
<path d="M512 492 C 600 492 650 498 672 514 L 716 588 C 640 580 384 580 308 588 L 352 514 C 374 498 424 492 512 492 Z" fill="url(#glass)"/>
<path d="M232 606 C 380 584 644 584 792 606 L 786 620 C 640 602 384 602 238 620 Z" fill="#3a2a3e"/>
<path d="M262 762 L 762 762 L 730 816 L 294 816 Z" fill="#030204"/>
<g fill="#2b2130"><rect x="376" y="766" width="8" height="46"/><rect x="466" y="766" width="8" height="46"/><rect x="550" y="766" width="8" height="46"/><rect x="640" y="766" width="8" height="46"/></g>
<g fill="none" stroke="#8d8491" stroke-width="7"><circle cx="318" cy="784" r="20"/><circle cx="706" cy="784" r="20"/></g>''' % (body, body)


def line(y=668):
    bar = 'M196 %d L 330 %d C 440 %d 584 %d 694 %d L 828 %d L 812 %d L 700 %d C 588 %d 436 %d 324 %d L 212 %d Z' % (y - 16, y - 8, y - 2, y - 2, y - 8, y - 16, y + 24, y + 16, y + 12, y + 12, y + 16, y + 24)
    return '''<rect x="0" y="%d" width="1024" height="16" fill="url(#beam)" opacity=".9" filter="url(#b22)"/>
<path d="%s" fill="#ff1c14" filter="url(#b50)"/><path d="%s" fill="#ff2a1c" filter="url(#b22)"/><path d="%s" fill="#ff3a26"/>
<path d="M214 %d L 330 %d C 440 %d 584 %d 694 %d L 810 %d" fill="none" stroke="#ffe9df" stroke-width="9" stroke-linecap="round"/>''' % (y - 4, bar, bar, bar, y + 2, y + 4, y + 6, y + 6, y + 4, y + 2)


def road():
    return '''<rect x="-300" y="690" width="1624" height="700" fill="url(#road)"/>
<ellipse cx="512" cy="930" rx="330" ry="70" fill="#ff2418" opacity=".55" filter="url(#b50)"/>
<g fill="#ff3a26" opacity=".6" filter="url(#b8)"><path d="M250 870 L 290 870 L 146 1290 L 10 1290 Z"/><path d="M774 870 L 734 870 L 878 1290 L 1014 1290 Z"/></g>
<rect x="-300" y="684" width="1624" height="8" fill="#ff5a3a" opacity=".5" filter="url(#b8)"/>'''


def sun(r=318, cy=418):
    return '<circle cx="512" cy="%d" r="%d" fill="#ff2a1f" opacity=".55" filter="url(#b50)"/><circle cx="512" cy="%d" r="%d" fill="url(#sun)"/>' % (cy, r + 14, cy, r)


def kanji(y=420, s=252):
    return '<text x="512" y="%d" font-family="J" font-size="%d" text-anchor="middle" fill="#fff4ea">赤</text>' % (y, s)


def svg(inner, w=1024, h=1024, vb='0 0 1024 1024'):
    return '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="%s">%s%s%s</svg>' % (w, h, vb, fonts(), DEFS, inner)


SKY = '<rect x="-300" y="-300" width="1624" height="1624" fill="#07060f"/><rect x="-300" width="1624" height="1024" fill="url(#sky)"/>'


def icon():
    fondo = SKY + sun() + skyline() + kanji() + road()
    render(svg(fondo + car() + line(), vb='72 66 880 880'), 1024, 1024, R + '/assets/icon.png')
    # Android recorta el icono con su propia forma: solo se ve el centro (2/3), por eso el dibujo sigue hacia afuera
    vb = '-218 -214 1460 1460'
    render(svg(fondo, 432, 432, vb), 432, 432, R + '/assets/icon_android_fondo.png')
    render(svg(car() + line(), 432, 432, vb), 432, 432, R + '/assets/icon_android.png', True)


NOMBRE = ('AKAI', 'YORU')      # blanco y rojo
LEMA = '赤い夜', 'NOCHE ROJA'


def ancho(t, s, sp=0.0):
    f = TTFont(R + '/assets/fonts/barlow-condensed-latin-700-italic.woff2'); m = f.getBestCmap()
    return sum(f['hmtx'][m[ord(c)]][0] for c in t) * s / f['head'].unitsPerEm + sp * len(t)


def rotulo(x, y, k=1.0, medio=False):
    """El nombre con la barra de luz debajo y el lema chico."""
    a, b = NOMBRE; w = ancho(a + ' ' + b, 232, 2)
    bar = 'M6 214 L %g 206 L %g 226 L 0 230 Z' % (w, w - 8)
    if medio: x -= w * k / 2
    return '''<g transform="translate(%g %g) scale(%g)"><text x="0" y="178" font-family="B" font-size="232" letter-spacing="2" fill="#f7f1ea" xml:space="preserve">%s <tspan fill="#ff3a26">%s</tspan></text>
<path d="%s" fill="#ff1c14" opacity=".9" filter="url(#b22)"/><path d="%s" fill="#ff3a26"/><path d="M12 221 L %g 215" stroke="#ffe9df" stroke-width="5" stroke-linecap="round"/>
<text x="4" y="286" font-family="J" font-size="50" fill="#f7f1ea">%s</text><text x="176" y="284" font-family="M" font-size="44" letter-spacing="5" fill="#b9b2ae">%s</text></g>''' % (x, y, k, a, b, bar, bar, w - 12, *LEMA)


def titulo():
    """Titulo del menu: el sol con el kanji y el nombre."""
    s = '<circle cx="150" cy="180" r="126" fill="#ff2a1f" opacity=".6" filter="url(#b22)"/><circle cx="150" cy="180" r="124" fill="url(#sun)"/>'
    s += '<text x="150" y="239" font-family="J" font-size="164" text-anchor="middle" fill="#fff4ea">赤</text>'
    render(svg(s + rotulo(306, 26), 1200, 340, '0 0 1200 340'), 1200, 340, R + '/assets/logo.png', True)


def arranque():
    """Pantalla de arranque: se ve mientras el telefono carga el juego. El fondo es el mismo color liso que pone el sistema."""
    s = '<rect width="1560" height="720" fill="#0e0f11"/><g transform="translate(494 4) scale(.56)">' + sun() + kanji() + car() + line() + '</g>'
    s += rotulo(780, 496, .56, True)
    render(svg(s, 1560, 720, '0 0 1560 720'), 1560, 720, R + '/assets/splash.png')


if __name__ == '__main__':
    icon(); titulo(); arranque()
