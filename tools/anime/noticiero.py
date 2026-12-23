"""Cuadros del noticiero de Canal 9 Neón (conductora original): PYTHONPATH=<skia> python3 tools/anime/noticiero.py assets/tele
Cuatro imagenes 768x432: boca cerrada, media, abierta y parpadeo. El juego las alterna y dibuja encima los titulares reales."""
import sys, os
import skia
from PIL import Image
from dibujo import *

ELLA = who('b03a5c', '58c0b4', 'bob', '22263e', 'uniforme', accent='ff4a1c', trim='f2f2f6')


def escena(boca, ojos):
    sf = skia.Surface(1280, 720); c = sf.getCanvas()
    sky(c, '0b1030', '2a1a4e', '7a2a5c'); moon(c, 250, 170, 74); stars(c, 90, 1.0, 3)
    city(c, 40, 620, 160, 330, '141a3c', ('ffd27a', '6fe3ff', 'ff7ab0'), 5); city(c, 90, 700, 120, 300, '0b0f26', ('ffcf6a', '7ae0ff', 'ff6a9a'), 9)
    glow(c, 900, 520, 420, 'ff4a6a', .35)
    for x in (0, 610, 1240): c.drawPath(rect(x, 0, 26, 720), fill('10142c')); c.drawPath(rect(x + 26, 0, 4, 720), fill('ff4a1c', .7))
    c.drawPath(rect(0, 0, 1280, 30), fill('10142c')); c.drawPath(rect(0, 30, 1280, 4), fill('ff4a1c', .7))
    head(c, 380, 318, 206, ELLA, 0.4, yaw=.12, blink=ojos, mouth=boca, wind=.15)
    c.drawPath(L([(0, 612), (1280, 612), (1280, 720), (0, 720)]), fill('1a2046', shader=lin(0, 612, 0, 720, '2c3566', '121634')))
    c.drawPath(rect(0, 606, 1280, 8), fill('ff6a3a'))
    c.drawPath(rect(1010, 52, 206, 70, 10), fill('ff4a1c')); text(c, 1048, 108, '9', 66, WHITE, 'es'); text(c, 1144, 88, '第九ネオン', 25, WHITE); text(c, 1144, 113, 'CANAL NEÓN', 21, WHITE, 'es')
    return Image.fromarray(sf.toarray(colorType=skia.kRGBA_8888_ColorType)[..., :3]).resize((768, 432), Image.LANCZOS)


def ajuste():
    """Señal de ajuste del canal Mis GIF."""
    sf = skia.Surface(1280, 720); c = sf.getCanvas(); sky(c, '1a1430', '2a1a44')
    for i, f in enumerate(('f2efe8', 'ffcf4a', '4ad8d0', '5ad07a', 'e05ab0', 'ff4a1c', '3a5ae0')): c.drawPath(rect(i * 1280 / 7, 0, 1280 / 7 + 1, 400), fill(f))
    head(c, 640, 290, 200, 'mirai', .3, yaw=.1, tilt=.06, blink=0, mouth=.5, wind=.2); c.drawPath(rect(0, 470, 1280, 250), fill('140f26'))
    text(c, 640, 560, 'あなたのGIF', 74, 'ffd24a'); text(c, 640, 622, 'MIS GIF', 54, WHITE, 'es', track=3); text(c, 640, 676, 'Cargá los tuyos desde el control remoto', 34, 'c8c4e0', 'es')
    return Image.fromarray(sf.toarray(colorType=skia.kRGBA_8888_ColorType)[..., :3]).resize((768, 432), Image.LANCZOS)


if __name__ == '__main__':
    ajuste().save(os.path.join(sys.argv[1], 'ajuste.webp'), quality=86, method=6)
    for k, (b, o) in enumerate([(0, 0), (.45, 0), (.95, 0), (0, 1)]):
        escena(b, o).save(os.path.join(sys.argv[1], 'noticias_%d.webp' % k), quality=84, method=6)
