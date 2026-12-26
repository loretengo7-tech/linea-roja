"""Logo de Akai Yoru: icono (iOS y Android) y pantalla de arranque, con el titulo del cartel. El del menu se escribe con la misma letra (src/ui/hilo_menu.gd).
Todo es dibujo vectorial propio (SVG) convertido a PNG con Chromium. Uso: python3 tools/gen_logo.py"""
import base64, io, math, os, random, subprocess, sys, tempfile
from PIL import Image

R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CHROME = os.environ.get('CHROME', '/opt/pw-browsers/chromium')


def fonts():
    j = base64.b64encode(open(R + '/assets/fonts/shippori-mincho-600.woff2', 'rb').read()).decode()
    m = base64.b64encode(open(R + '/assets/fonts/barlow-condensed-latin-600-normal.woff2', 'rb').read()).decode()
    return '''<style>@font-face{font-family:J;src:url(data:font/woff2;base64,%s)}
@font-face{font-family:M;src:url(data:font/woff2;base64,%s)}</style>''' % (j, m)


def render(svg, w, h, out, clear=False):
    with tempfile.TemporaryDirectory() as t:
        open(t + '/a.html', 'w').write('<!doctype html><meta charset=utf-8><body style="margin:0;background:transparent">' + svg)
        subprocess.run([CHROME, '--headless', '--no-sandbox', '--hide-scrollbars', '--force-device-scale-factor=2', '--default-background-color=00000000',
                        '--window-size=%d,%d' % (w, h), '--screenshot=' + t + '/a.png', 'file://' + t + '/a.html'], check=True, stderr=subprocess.DEVNULL)
        im = Image.open(t + '/a.png').convert('RGBA').crop((0, 0, w * 2, h * 2)).resize((w, h), Image.LANCZOS)
    (im if clear else im.convert('RGB')).save(out, optimize=True)


DEFS = '''<defs>
<linearGradient id="noche" gradientUnits="userSpaceOnUse" x1="0" y1="-300" x2="0" y2="742"><stop offset="0" stop-color="#1c0716"/><stop offset=".45" stop-color="#5a1230"/><stop offset=".8" stop-color="#a32c4c"/><stop offset="1" stop-color="#e0566a"/></linearGradient>
<linearGradient id="luna" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ff5a4c"/><stop offset="1" stop-color="#f32440"/></linearGradient>
<linearGradient id="mar" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#7a1c42"/><stop offset=".25" stop-color="#331035"/><stop offset="1" stop-color="#120616"/></linearGradient>
<filter id="b8" x="-50%" y="-200%" width="200%" height="500%"><feGaussianBlur stdDeviation="8"/></filter>
<filter id="b22" x="-50%" y="-600%" width="200%" height="1300%"><feGaussianBlur stdDeviation="22"/></filter>
<filter id="b50" x="-60%" y="-1000%" width="220%" height="2100%"><feGaussianBlur stdDeviation="50"/></filter>
</defs>'''


def torii(x, y, k, c='#4a0612'):
    """Portal: dos postes, viga curva y tablita. `x`,`y`: pie, en el medio."""
    return '''<g transform="translate(%g %g) scale(%g)" fill="%s"><path d="M-172 -262 Q 0 -232 172 -262 L 180 -238 Q 0 -206 -180 -238 Z"/><path d="M-160 -232 Q 0 -202 160 -232 L 156 -212 Q 0 -184 -156 -212 Z" fill="#7d0b1a"/>
<path d="M-112 -216 L -88 -216 L -96 0 L -128 0 Z M112 -216 L 88 -216 L 96 0 L 128 0 Z"/><rect x="-140" y="-164" width="280" height="20"/><rect x="-14" y="-206" width="28" height="44"/></g>''' % (x, y, k, c)


def fondo(luna=300, cy=430, mar=742):
    """Cielo rojo, luna, sierras con el Fuji y el mar con el camino de luz."""
    r = random.Random(4); s = '<rect x="-600" y="-600" width="2224" height="2224" fill="url(#noche)"/>'
    for _ in range(70): s += '<circle cx="%.0f" cy="%.0f" r="%.1f" fill="#ffe1d6" opacity="%.2f"/>' % (r.uniform(-500, 1524), r.uniform(-500, 560), r.uniform(1, 3.2), r.uniform(.25, .8))
    s += '<circle cx="512" cy="%d" r="%d" fill="#ff3040" opacity=".55" filter="url(#b50)"/><circle cx="512" cy="%d" r="%d" fill="url(#luna)"/><clipPath id="cl"><circle cx="512" cy="%d" r="%d"/></clipPath><g clip-path="url(#cl)" fill="#e01f36" opacity=".42" filter="url(#b8)">' % (cy, luna + 20, cy, luna, cy, luna)
    for _ in range(16):
        a, d = r.uniform(0, 6.283), r.uniform(.25, .95) * luna; s += '<ellipse cx="%.0f" cy="%.0f" rx="%.0f" ry="%.0f" transform="rotate(%.0f %.0f %.0f)"/>' % (512 + d * math.cos(a), cy + d * math.sin(a), r.uniform(20, 74), r.uniform(12, 34), r.uniform(-30, 30), 512 + d * math.cos(a), cy + d * math.sin(a))
    s += '</g><path d="M-600 %d L -300 %d L -120 %d L 60 %d L 150 %d L 250 %d L 420 %d L 640 %d L 800 %d L 960 %d L 1130 %d L 1624 %d Z" fill="#5b1f47"/>' % tuple(mar - v for v in (0, 60, 40, 118, 176, 98, 34, 26, 78, 40, 90, 0))
    s += '<rect x="-600" y="%d" width="2224" height="900" fill="url(#mar)"/>' % mar
    for i in range(46):
        u = i / 46.; w = 250 - 90 * u + r.uniform(-60, 60); s += '<rect x="%.0f" y="%.0f" width="%.0f" height="%.1f" rx="3" fill="#ff5a50" opacity="%.2f"/>' % (512 - w / 2 + r.uniform(-50, 50), mar + 4 + u * 290, w, 2.5 + 5 * u, .75 - .5 * u)
    return s


def titulo(y, k=1.0, rom=True, brillo=True):
    """赤い夜 grande y AKAI YORU abajo, bien separado: el del cartel."""
    a = '<text x="512" y="%g" font-family="J" font-size="%g" letter-spacing="%g" text-anchor="middle" dx="%g"' % (y, 236 * k, 26 * k, 13 * k)
    s = (a + ' fill="#8e0018" opacity=".85" filter="url(#b8)">赤い夜</text>' if brillo else '') + a + ' fill="#fff3ea">赤い夜</text>'
    if rom: s += '<text x="512" y="%g" font-family="M" font-size="%g" letter-spacing="%g" text-anchor="middle" dx="%g" fill="#ffe9de">AKAI YORU</text>' % (y + 104 * k, 74 * k, 40 * k, 20 * k)
    return s


def hilo(y=850):
    p = 'M-600 %d C -200 %d 60 %d 300 %d C 420 %d 470 %d 512 %d C 560 %d 640 %d 760 %d C 1000 %d 1200 %d 1624 %d' % tuple(y + v for v in (-30, 50, 40, 8, -8, -6, 0, 6, 34, 26, 8, -60, 10))
    m = '<g fill="none" stroke="#ff3b38" stroke-width="9" stroke-linecap="round"><path d="M512 %d C 470 %d 420 %d 428 %d C 434 %d 480 %d 512 %d M512 %d C 554 %d 604 %d 596 %d C 590 %d 544 %d 512 %d M512 %d L 478 %d M512 %d L 548 %d"/></g><circle cx="512" cy="%d" r="11" fill="#ff5a4e"/>' % tuple(y + v for v in (0, -56, -50, -14, 14, 10, 0, 0, -56, -50, -14, 14, 10, 0, 0, 66, 0, 62, 0))
    return '<path d="%s" fill="none" stroke="#ff2a30" stroke-width="22" opacity=".5" filter="url(#b8)"/><path d="%s" fill="none" stroke="#ff3b38" stroke-width="8"/>%s' % (p, p, m)


def svg(inner, w=1024, h=1024, vb='0 0 1024 1024'):
    return '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="%s">%s%s%s</svg>' % (w, h, vb, fonts(), DEFS, inner)


def icon():
    """Akari delante de la luna roja: foto de tests/dev/icono.tscn."""
    foto = base64.b64encode(open(R + '/tools/icono/cara.webp', 'rb').read()).decode()
    im = '<image href="data:image/webp;base64,%s" x="%g" y="%g" width="%g" height="%g"/>'
    sombra = '<linearGradient id="so" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#2a0618" stop-opacity="0"/><stop offset="1" stop-color="#2a0618" stop-opacity=".92"/></linearGradient><rect x="-300" y="640" width="1624" height="700" fill="url(#so)"/>'
    render(svg(im % (foto, -190, -170, 1404, 1404) + sombra + titulo(936, .92, False)), 1024, 1024, R + '/assets/icon.png')
    render(svg(im % (foto, 0, 0, 1024, 1024), 432, 432), 432, 432, R + '/assets/icon_android_fondo.png')
    render(svg(titulo(800, .56, False), 432, 432), 432, 432, R + '/assets/icon_android.png', True)


def arranque():
    """Pantalla de arranque: se ve mientras el telefono carga el juego. El fondo es el mismo color liso que pone el sistema."""
    s = '<rect x="-600" y="-600" width="2224" height="2224" fill="#0e0f11"/><circle cx="512" cy="320" r="190" fill="#ff3040" opacity=".5" filter="url(#b50)"/><circle cx="512" cy="320" r="176" fill="url(#luna)"/>' + titulo(388, .82)
    render(svg(s, 1560, 720, '-268 0 1560 720'), 1560, 720, R + '/assets/splash.png')


if __name__ == '__main__':
    icon(); arranque()
