#!/usr/bin/env python3
"""Muebles y equipamiento de interiores -> assets/models/furniture.glb. Frente = +Z, origen en el piso."""
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/models/')
reset()
D, W_, OAK, WAL, WHT, STL, GRY = '#1c1e23', '#f0eee9', '#b98a58', '#5b3a24', '#e9e7e2', '#b9bdc3', '#6d7178'
CY, MG, OR, WM = '#00e5ff', '#ff2fd0', '#ff4a1c', '#ffd9a0'


def legs(m, w, d, h, r=.018, col=D, role='metal', inset=.05, splay=0):
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.tube([(sx * (w / 2 - inset), h, sz * (d / 2 - inset)), (sx * (w / 2 - inset + splay), 0, sz * (d / 2 - inset + splay))], [r, r * .7], col, role, 8)


def bed(n, w, l=2.05, frame=OAK, cloth='#51617a', head=.95, lux=False):
    m = M(n)
    m.box(w + .1, .26, l + .08, 0, .08, 0, frame, 'wood', .02)
    if lux:
        m.box(w + .6, head + .25, .1, 0, 0, -l / 2 - .06, WAL, 'wood', .01)
        k = 6
        for i in range(k):
            for j in range(2): m.cushion((w + .3) / k - .015, .36, .1, (-(k - 1) / 2 + i) * (w + .3) / k, .5 + j * .37, -l / 2 + .02, '#d8cdbd', 'leather', .5)
        m.box(w + .62, .012, .02, 0, head + .25, -l / 2 - .02, WM, 'emit', 0)
        m.box(w + .3, .015, l + .2, 0, .045, 0, CY, 'emit', 0)
    else:
        m.box(w + .1, head, .07, 0, 0, -l / 2 - .06, frame, 'wood', .02)
    m.cushion(w, .22, l, 0, .32, 0, W_, 'fabric', .1); q = int(w * 100)
    m.duvet(w, -l * .20, l * .5, .535, .19, cloth, seed=q); m.duvet(w, -l * .235, -l * .05, .555, .19, W_, seed=q + 1, foot=False, th=.034, amp=.006)
    if lux: m.duvet(w, l * .22, l * .42, .56, .21, '#b08d62', seed=q + 2, foot=False)
    k = 1 if w < 1.2 else 2
    for i in range(k):
        m.cushion(min(w / k * .85, .72), .17, .42, (i - (k - 1) / 2) * w / k, .54, -l * .375, WHT, 'fabric', 1.0, (-12, 0, 0))
        if lux: m.cushion(.46, .16, .36, (i - .5) * w / k, .60, -l * .29, '#b5532a', 'fabric', 1.0, (-35, 0, 0))


bed('bed_basic', .95, 1.95, '#8a8f96', '#6b7280', .55)
bed('bed_single', 1.0)
bed('bed_double', 1.55, frame=WAL, cloth='#33475b')
bed('bed_luxury', 1.95, 2.1, WAL, '#e6dfd2', 1.05, True)


def sofa(n, w, seats, col='#5d646e', role='fabric', corner=False, low=False):
    m = M(n)
    sh, d = .42, .92
    m.box(w, .2, d, 0, .1, 0, col, role, .04, 2)
    for s in (-1, 1):
        if not (corner and s > 0): m.cushion(.17, .52 if not low else .4, d, s * (w / 2 - .085), .1, 0, col, role, .4)
    m.cushion(w - .1, .62, .2, 0, .22, -d / 2 + .1, col, role, .4)
    iw = (w - .34) / seats
    for i in range(seats):
        x = -(seats - 1) / 2 * iw + i * iw
        m.cushion(iw - .01, .17, d - .24, x, .29, .1, col, role, .5)
        m.cushion(iw - .03, .42, .17, x, .44, -d / 2 + .25, col, role, .8, (-12, 0, 0))
    if corner:
        m.box(.95, .2, 1.75, w / 2 - .475, .1, .42, col, role, .04, 2)
        m.cushion(.93, .17, 1.45, w / 2 - .475, .29, .5, col, role, .4)
    m.cushion(.42, .15, .42, -w / 2 + .42, .5, .02, OR, role, 1.0, (-62, 20, 0))
    legs(m, w, d, .1)


sofa('sofa_2', 1.7, 2)
sofa('sofa_3', 2.3, 3, '#46505c')
sofa('sofa_leather', 2.3, 3, '#2a1c15', 'leather')
sofa('sofa_l', 3.0, 3, '#c9c3b8', corner=True)
sofa('armchair', 1.0, 1, '#7a4a32', 'leather')
m = M('sofa_out')
m.box(2.0, .08, .8, 0, .22, 0, '#8a8f96', 'metal', .01); m.box(2.0, .45, .06, 0, .25, -.38, '#8a8f96', 'metal', .02); legs(m, 2, .8, .24)
for x in (-.5, .5): m.cushion(.96, .15, .72, x, .3, .03, '#e6e1d6', 'fabric', .5); m.cushion(.9, .38, .14, x, .43, -.28, '#e6e1d6', 'fabric', .8, (-10, 0, 0))
m = M('chair')
m.box(.44, .035, .43, 0, .44, 0, OAK, 'wood', .015); m.box(.42, .24, .03, 0, .62, -.21, OAK, 'wood', .012, r=(-8, 0, 0)); legs(m, .44, .43, .45, .017, WAL, 'wood', .03, .02)
for s in (-1, 1): m.tube([(s * .18, .45, -.19), (s * .18, .85, -.235)], .015, WAL, 'wood', 8)
m = M('chair_modern')
m.cushion(.5, .1, .48, 0, .42, .02, '#3d6f73', 'fabric', .5); m.cushion(.48, .44, .09, 0, .48, -.21, '#3d6f73', 'fabric', .5, (-10, 0, 0)); legs(m, .46, .44, .44, .014, D, 'metal', .04, .04)
m = M('chair_gamer')
for i in range(5):
    a = math.radians(72 * i); m.tube([(0, .1, 0), (.31 * math.sin(a), .065, .31 * math.cos(a))], [.03, .018], D, 'gloss', 8); m.sph(.03, .31 * math.sin(a), .03, .31 * math.cos(a), D, 'rubber', 8)
m.cyl(.03, .32, 0, .1, 0, STL, 'metal', 12); m.cushion(.52, .13, .52, 0, .42, .02, D, 'leather', .4); m.cushion(.5, .82, .12, 0, .5, -.24, D, 'leather', .5, (-8, 0, 0))
for s in (-1, 1): m.cushion(.1, .7, .14, s * .2, .54, -.2, OR, 'leather', .6, (-8, 0, 0)); m.cushion(.09, .12, .48, s * .25, .47, .02, OR, 'leather', .5); m.box(.07, .03, .26, s * .32, .68, .02, D, 'rubber', .01); m.box(.03, .22, .05, s * .32, .47, 0, D, 'gloss', .01)
m = M('stool')
m.cyl(.18, .06, 0, .70, 0, '#8c2f22', 'leather', 22, b=.02); m.cyl(.025, .68, 0, .02, 0, STL, 'chrome', 12); m.cyl(.2, .025, 0, 0, 0, STL, 'chrome', 22, b=.01); m.tube([(.15 * math.cos(a), .28, .15 * math.sin(a)) for a in [math.pi * i / 8 for i in range(16)]], .01, STL, 'chrome', 6, closed=True)


def table(n, w, d, h, top=OAK, role='wood', leg=D, glass=False):
    m = M(n)
    m.box(w, .035, d, 0, h - .035, 0, top, 'glass' if glass else role, .008); legs(m, w, d, h - .035, .022, leg, 'metal', .07)
    m.box(w - .16, .04, .02, 0, h - .08, d / 2 - .07, leg, 'metal', .002); m.box(w - .16, .04, .02, 0, h - .08, -d / 2 + .07, leg, 'metal', .002)
    return m


table('table_small', .8, .8, .75)
table('table_dining', 1.7, .9, .75, WAL)
m = M('table_marble')
m.box(2.4, .045, 1.05, 0, .71, 0, '#ece8e1', 'marble', .012, 2)
for s in (-1, 1): m.box(.09, .71, .7, s * .75, 0, 0, '#a08040', 'chrome', .01)
m = M('table_coffee'); m.box(1.1, .04, .6, 0, .36, 0, WAL, 'wood', .012); m.box(1.0, .03, .5, 0, .14, 0, WAL, 'wood', .01); legs(m, 1.1, .6, .37, .02); m.box(.22, .03, .16, .2, .40, .05, '#27416e', 'matte', .003); m.lathe([(0, .4), (.05, .4), (.075, .46), (.07, .46), (0, .41)], '#e8e4da', 'gloss', 18, x=-.25)
m = M('table_neon'); m.box(1.2, .012, .65, 0, .388, 0, '#101318', 'glass', .004); m.box(1.16, .05, .61, 0, .33, 0, D, 'gloss', .01); m.box(1.21, .01, .66, 0, .352, 0, CY, 'emit', .002); m.box(.5, .33, .3, 0, 0, 0, D, 'gloss', .02)
m = M('desk'); m.box(1.4, .035, .7, 0, .715, 0, OAK, 'wood', .008); m.box(.4, .56, .6, .46, .15, 0, W_, 'matte', .008)
for i in range(3): m.box(.37, .165, .02, .46, .165 + i * .183, .305, WHT, 'matte', .004); m.box(.12, .012, .015, .46, .24 + i * .183, .322, D, 'metal', .003)
legs(m, 1.4, .7, .72)
m = M('desk_office'); m.box(1.7, .03, .8, 0, .72, 0, '#dcdcd8', 'matte', .006); m.box(1.7, .4, .02, 0, .3, -.33, '#8a9099', 'matte', .003); m.box(1.7, .3, .025, 0, .75, -.39, '#4a5a6a', 'fabric', .01)
for s in (-1, 1): m.box(.05, .72, .7, s * .8, 0, 0, STL, 'metal', .005)


def monitor(m, x, y, z, w=.56, h=.33, img='#1a6fa8', r=0):
    with m.at(x, y, z, (0, r, 0)):
        m.box(w, h, .025, 0, .12, 0, D, 'gloss', .006); m.panel(w - .02, h - .02, 0, .12 + h / 2, .0135, img, 'screen'); m.box(.04, .14, .03, 0, .01, -.03, D, 'gloss', .005); m.box(.22, .012, .16, 0, 0, -.02, D, 'gloss', .004)


m = M('computer'); monitor(m, 0, 0, -.1); m.box(.42, .018, .14, 0, 0, .14, D, 'gloss', .005)
for i in range(4): m.box(.39, .004, .02, 0, .018, .095 + i * .03, '#3a3f47', 'matte', .001)
m.box(.06, .025, .1, .3, 0, .14, D, 'gloss', .012); m.box(.18, .42, .42, .48, -.02, -.05, D, 'gloss', .01); m.box(.006, .38, .38, .575, 0, -.05, MG, 'emit', 0)
m = M('computer_gamer'); monitor(m, -.31, 0, -.08, .6, .34, '#7a1fa8', 12); monitor(m, .31, 0, -.08, .6, .34, '#0f8a9a', -12); m.box(.44, .02, .15, 0, 0, .16, D, 'gloss', .005); m.box(.42, .004, .13, 0, .02, .16, CY, 'emit', 0); m.box(.06, .028, .1, .32, 0, .16, D, 'gloss', .012)
m.box(.22, .46, .44, .76, 0, -.05, D, 'gloss', .01); m.box(.004, .4, .38, .648, .03, -.05, '#0a0c10', 'glass', 0)
for i in range(3): m.tube([(.655, .11 + i * .13 + .05 * math.sin(a), -.05 + .05 * math.cos(a)) for a in [math.pi * k / 8 for k in range(16)]], .004, (CY, MG, OR)[i], 'emit', 5, closed=True)


def tv(n, w, stand):
    m = M(n); h = w * .5625; y = .62 if stand else 1.1
    if stand:
        m.box(w + .5, .4, .42, 0, .08, 0, WAL, 'wood', .012); m.box(w + .48, .36, .02, 0, .10, .205, '#2b2320', 'gloss', .004); legs(m, w + .5, .42, .08); m.box(.4, .02, .22, 0, .48, 0, D, 'metal', .005); m.box(.06, .14, .05, 0, .49, -.02, D, 'metal', .005)
    m.box(w, h, .035, 0, y, 0 if stand else -.02, D, 'gloss', .008); m.panel(w - .025, h - .025, 0, y + h / 2, .019 if stand else -.001, '#2a6fc0', 'screen')


tv('tv_small', .9, True); tv('tv_large', 1.55, True); tv('tv_wall', 2.0, False)
random.seed(4)
BK = ['#7a1f2b', '#1b3a57', '#c9a227', '#2d4a34', '#d8d3c5', '#5b2a7a', '#b5532a', '#26262b']


def books(m, x0, x1, y, z, h=.24):
    x = x0
    while x < x1 - .04:
        w = random.uniform(.02, .05); hh = h * random.uniform(.75, 1); m.box(w - .002, hh, .17, x + w / 2, y, z, random.choice(BK), 'matte', .002); x += w
        if random.random() < .12: x += .09


m = M('bookcase'); m.box(.9, 1.95, .02, 0, 0, -.15, WAL, 'wood', .002)
for s in (-1, 1): m.box(.025, 1.95, .32, s * .44, 0, 0, WAL, 'wood', .004)
for i in range(6): m.box(.88, .025, .31, 0, .04 + i * .378, 0, WAL, 'wood', .003)
for i in range(5): books(m, -.42, .42 if i % 2 else .15, .065 + i * .378, -.02)
m.lathe([(0, 0), (.05, 0), (.075, .08), (.03, .18), (.035, .2)], '#3f7f8a', 'gloss', 16, x=.3, y=.065)
m = M('shelf_wall')
for i in range(2): m.box(1.1, .03, .24, 0, 1.25 + i * .42, 0, OAK, 'wood', .005)
books(m, -.5, .1, 1.28, 0); m.lathe([(0, 1.7), (.05, 1.7), (.06, 1.8), (.055, 1.8), (0, 1.72)], '#d9d4c8', 'gloss', 14, x=.2)
for i in range(6): a = i * 1.05; m.tube([(.2, 1.76, 0), (.2 + .06 * math.cos(a), 1.88, .06 * math.sin(a)), (.2 + .14 * math.cos(a), 1.84, .14 * math.sin(a))], [.006, .014, .002], '#3f8a3a', 'matte', 5)


def wardrobe(n, w, col, role, neon=False):
    m = M(n); m.box(w, 2.15, .6, 0, 0, 0, col, role, .006); k = max(int(w / .5), 2)
    for i in range(k):
        x = (i - (k - 1) / 2) * w / k; m.box(w / k - .008, 2.07, .022, x, .06, .31, col, role, .004); m.box(.012, .5, .02, x + (w / k / 2 - .05) * (1 if i % 2 == 0 else -1), .8, .33, STL if not neon else CY, 'chrome' if not neon else 'emit', .004)


wardrobe('wardrobe', 1.2, OAK, 'wood'); wardrobe('wardrobe_large', 2.4, '#e9e7e2', 'gloss', True)
m = M('nightstand'); m.box(.45, .42, .4, 0, .1, 0, OAK, 'wood', .008)
for i in range(2): m.box(.41, .18, .02, 0, .12 + i * .2, .2, OAK, 'wood', .005); m.sph(.012, 0, .21 + i * .2, .22, STL, 'metal', 8)
legs(m, .45, .4, .1)
m = M('dresser'); m.box(1.2, .72, .46, 0, .1, 0, WHT, 'gloss', .008); legs(m, 1.2, .46, .1)
for i in range(3):
    for s in (-1, 1): m.box(.57, .21, .02, s * .295, .13 + i * .228, .235, WHT, 'gloss', .005); m.box(.14, .012, .014, s * .295, .235 + i * .228, .25, '#a08040', 'chrome', .003)
m = M('fridge'); m.box(.75, 1.85, .68, 0, .03, 0, '#c4c8cd', 'metal', .02, 2)
m.box(.735, 1.12, .03, 0, .70, .345, '#cdd1d6', 'metal', .01); m.box(.735, .62, .03, 0, .06, .345, '#cdd1d6', 'metal', .01); m.box(.02, .7, .035, -.31, .85, .385, D, 'metal', .008); m.box(.02, .3, .035, -.31, .3, .385, D, 'metal', .008); m.panel(.16, .22, .18, 1.35, .362, '#0f6e78', 'screen')
m = M('fridge_small'); m.box(.55, .85, .55, 0, .02, 0, W_, 'gloss', .02, 2); m.box(.54, .8, .03, 0, .04, .28, WHT, 'gloss', .01); m.box(.018, .22, .03, -.22, .5, .31, STL, 'metal', .006)


def base_unit(m, w, x=0, z=0, col='#3b4048', top='#d9d5cc'):
    m.box(w, .08, .52, x, 0, z - .03, D, 'matte', 0); m.box(w, .78, .58, x, .08, z, col, 'gloss', .003); m.box(w + .02, .04, .63, x, .86, z + .01, top, 'marble', .006); k = max(int(w / .45), 1)
    for i in range(k): m.box(w / k - .008, .74, .02, x + (i - (k - 1) / 2) * w / k, .1, z + .295, col, 'gloss', .004); m.box(w / k * .5, .012, .015, x + (i - (k - 1) / 2) * w / k, .78, z + .312, STL, 'metal', .003)


m = M('counter'); base_unit(m, .9)
m = M('kitchen_sink'); base_unit(m, .9); m.box(.55, .005, .4, 0, .897, 0, STL, 'metal', 0); m.box(.48, .01, .34, 0, .896, 0, '#50555c', 'metal', .004); m.tube([(0, .9, -.24), (0, 1.18, -.24), (0, 1.22, -.18), (0, 1.17, -.1)], .013, STL, 'chrome', 10)
m = M('stove'); m.box(.6, .86, .6, 0, .02, 0, '#b8bcc2', 'metal', .006); m.box(.6, .02, .62, 0, .88, 0, '#08090b', 'gloss', .004); m.box(.5, .4, .02, 0, .2, .305, '#0a0b0e', 'gloss', .006); m.box(.46, .02, .03, 0, .64, .33, STL, 'chrome', .006); m.box(.6, .1, .03, 0, .75, .3, D, 'gloss', .004); m.panel(.12, .04, 0, .8, .317, CY, 'emit')
for x in (-.14, .14):
    for z in (-.14, .13): m.tube([(x + .085 * math.cos(a), .901, z + .085 * math.sin(a)) for a in [math.pi * i / 10 for i in range(20)]], .003, '#c0392b', 'gloss', 4, closed=True)
for i in range(4): m.cyl(.017, .02, -.24 + i * .06 + (.18 if i > 1 else 0), .8, .315, STL, 'chrome', 10, rot=(90, 0, 0))
m = M('kitchen_upper'); m.box(.9, .7, .35, 0, 1.45, -.1, '#3b4048', 'gloss', .004); m.box(.88, .012, .3, 0, 1.44, -.1, WM, 'emit', 0)
for s in (-1, 1): m.box(.44, .68, .02, s * .225, 1.46, .08, '#3b4048', 'gloss', .004)
m = M('hood'); m.lathe([(.3, 1.55), (.3, 1.6), (.12, 1.8), (.12, 2.5)], STL, 'metal', 4); m.box(.3, .01, .3, 0, 1.55, 0, WM, 'emit', 0)
m = M('island'); base_unit(m, 2.6, col='#22262c', top='#efece6'); m.box(2.62, .9, .03, 0, 0, -.33, '#efece6', 'marble', .005); m.box(2.66, .045, 1.05, 0, .86, -.14, '#efece6', 'marble', .008); m.box(2.5, .012, .02, 0, .84, -.6, WM, 'emit', 0)
for i in range(3): m.sph(.045, .7 + .07 * i, .945, -.05 + .05 * (i % 2), ('#c8281e', '#7fb52e', '#ff9a1f')[i], 'gloss', 12)
m = M('microwave'); m.box(.5, .28, .36, 0, 0, 0, D, 'gloss', .01); m.panel(.34, .2, -.06, .14, .182, '#0a0b0e', 'gloss'); m.panel(.09, .05, .18, .2, .183, CY, 'emit')
m = M('coffee_machine'); m.box(.26, .36, .34, 0, 0, 0, '#a8322a', 'gloss', .02, 2); m.box(.2, .13, .16, 0, .05, .12, D, 'metal', .01); m.tube([(0, .2, .16), (0, .16, .18)], .02, STL, 'chrome', 10); m.box(.2, .02, .16, 0, .03, .14, STL, 'metal', .004)
m = M('dining_plant'); m.lathe([(0, 0), (.06, 0), (.08, .1), (.07, .1), (0, .08)], '#e8e4da', 'gloss', 16)


def leafp(m, y, n, L, w, col, up=.6, seed=1, x=0, z=0):
    random.seed(seed)
    for i in range(n):
        a = i * 2.399; e = up * random.uniform(.6, 1.2); l = L * random.uniform(.7, 1.1); ca, sa = math.cos(a), math.sin(a); pts = []
        for k in range(7):
            t = k / 6; r_ = l * t * math.cos(e * (1 - t * .9)); h = l * math.sin(e) * t * (1.25 - .75 * t * t); ww = w * math.sin(math.pi * min(t * .92 + .08, 1)) ** .8; pts.append((x + ca * r_, y + h, z + sa * r_, ww))
        for s in (1, -1):
            rows = [[(p[0] - s * sa * p[3], p[1] + p[3] * .25, p[2] + s * ca * p[3]), (p[0], p[1], p[2]), (p[0] + s * sa * p[3], p[1] + p[3] * .25, p[2] - s * ca * p[3])] for p in pts]
            c = lin(col); f = random.uniform(.75, 1.2); m.loft(rows, tuple(q * f for q in c), 'gloss', closed=False, caps=False)


leafp(M.all[-1], .1, 9, .22, .03, '#3f8a3a', .9)
m = M('plant_large'); m.lathe([(0, 0), (.17, 0), (.22, .38), (.19, .38), (.18, .34), (0, .34)], '#d9d4c8', 'matte', 24); m.lathe([(0, .345), (.185, .345)][::-1], '#2a1c12', 'matte', 20); m.tube([(0, .3, 0), (.02, .7, .01), (-.01, 1.05, 0)], [.02, .015, .01], '#5a4326', 'wood', 7); leafp(m, .55, 9, .5, .085, '#2f7a35', .9, 2); leafp(m, 1.0, 10, .55, .09, '#3b8c3e', 1.05, 3)
m = M('plant_small'); m.lathe([(0, 0), (.1, 0), (.13, .2), (.11, .2), (0, .17)], '#b5532a', 'matte', 20); leafp(m, .18, 13, .34, .035, '#4a9a45', 1.1, 5)
m = M('plant_neon'); m.box(.34, .34, .34, 0, 0, 0, D, 'gloss', .02); m.box(.345, .015, .345, 0, .28, 0, MG, 'emit', .002); leafp(m, .32, 16, .75, .04, '#1f8a6a', 1.25, 6)
m = M('lamp_floor'); m.cyl(.15, .02, 0, 0, 0, D, 'metal', 24, b=.006); m.cyl(.011, 1.42, 0, .02, 0, D, 'metal', 10); m.lathe([(.15, 1.36), (.2, 1.36), (.15, 1.66)][1:], '#efe3cc', 'fabric', 24); m.sph(.055, 0, 1.47, 0, WM, 'emit', 12)
m = M('lamp_arc'); m.box(.34, .05, .34, 0, 0, 0, '#e9e6df', 'marble', .008); m.tube([(0, .05, 0)] + [(.95 * (1 - math.cos(a)), .05 + 1.95 * math.sin(a), 0) for a in [math.pi * .62 * i / 14 for i in range(1, 15)]], .012, STL, 'chrome', 8); m.lathe([(.19, 1.62), (.12, 1.78), (.02, 1.83)], STL, 'chrome', 24, x=1.28); m.sph(.06, 1.28, 1.68, 0, WM, 'emit', 12)
m = M('lamp_table'); m.lathe([(0, 0), (.07, 0), (.075, .015), (.02, .04), (.035, .13), (.015, .22), (.01, .3)], '#3f7f8a', 'gloss', 18); m.lathe([(.13, .26), (.085, .44)], '#efe3cc', 'fabric', 22); m.sph(.035, 0, .33, 0, WM, 'emit', 10)
m = M('lamp_ceiling'); m.cyl(.005, .5, 0, -.5, 0, D, 'metal', 6); m.lathe([(.22, -.68), (.17, -.55), (.03, -.5), (0, -.5)], D, 'metal', 26); m.lathe([(0, -.665), (.2, -.665)], WM, 'emit', 24)
m = M('chandelier'); m.cyl(.006, .5, 0, -.5, 0, '#a08040', 'chrome', 6)
for r_, y in ((.55, -.62), (.38, -.8), (.2, -.96)): m.tube([(r_ * math.cos(a), y, r_ * math.sin(a)) for a in [2 * math.pi * i / 36 for i in range(36)]], .014, '#a08040', 'chrome', 6, closed=True); m.tube([(r_ * math.cos(a), y - .018, r_ * math.sin(a)) for a in [2 * math.pi * i / 36 for i in range(36)]], .009, WM, 'emit', 5, closed=True)
for i in range(3): a = i * 2.09; m.tube([(0, -.5, 0), (.55 * math.cos(a), -.62, .55 * math.sin(a))], .003, '#a08040', 'metal', 4)
m = M('lamp_holo'); m.cyl(.16, .06, 0, 0, 0, D, 'gloss', 24, b=.015); m.cyl(.13, .01, 0, .06, 0, CY, 'emit', 24)
for i in range(4): m.tube([((.22 - .03 * i) * math.cos(a), .35 + i * .22 + .05 * math.sin(a * 2 + i), (.22 - .03 * i) * math.sin(a)) for a in [2 * math.pi * k / 28 for k in range(28)]], .006, (CY, MG)[i % 2], 'emit', 5, closed=True)
m = M('rug'); m.box(2.2, .014, 1.5, 0, 0, 0, '#7a2f2a', 'fabric', .005); m.box(1.9, .003, 1.2, 0, .014, 0, '#d9cdb5', 'fabric', 0); m.box(1.7, .003, 1.0, 0, .0165, 0, '#7a2f2a', 'fabric', 0)
m = M('rug_round'); m.cyl(1.0, .016, 0, 0, 0, '#c9c3b8', 'fabric', 40, b=.006); m.lathe([(.7, .0175), (.62, .0175)], '#46505c', 'fabric', 40)
m = M('rug_modern'); m.box(3.0, .016, 2.0, 0, 0, 0, '#b8b4ac', 'fabric', .006)
for i in range(5): m.box(.03, .003, 1.9, -1.2 + i * .6, .016, 0, '#5d646e', 'fabric', 0)
m = M('curtain')
for s in (-1, 1):
    v = [(s * (.45 + .55 * i / 24) if s > 0 else -(.45 + .55 * i / 24), .035 * math.sin(i * 1.55)) for i in range(25)]
    if s < 0: v = v[::-1]
    m.loft([[(p[0], y, p[1]) for p in v] for y in (.03, 1.2, 2.35)], '#8a8378', 'fabric', closed=False, caps=False); m.loft([[(p[0], y, p[1] - .006) for p in v][::-1] for y in (.03, 1.2, 2.35)], '#8a8378', 'fabric', closed=False, caps=False)
m.tube([(-1.1, 2.38, 0), (1.1, 2.38, 0)], .014, D, 'metal', 8)
ART = [('#e8573a', '#f2c14e', '#1b3a57'), ('#0f8a9a', '#ff2fd0', '#1a1030'), ('#d8d3c5', '#26262b', '#b5532a')]
for k, (a, b_, c) in enumerate(ART):
    m = M('picture_%d' % (k + 1)); w, h = ((.9, .65), (1.5, .8), (.6, .85))[k]; m.box(w, h, .03, 0, 1.3, 0, D if k else WAL, 'wood', .005); m.box(w - .06, h - .06, .004, 0, 1.33, .014, c, 'matte', 0); random.seed(k + 9)
    for i in range(7):
        ww = random.uniform(.08, w * .4); hh = random.uniform(.06, h * .4); m.box(ww, hh, .001 + .0004 * i, random.uniform(-.5, .5) * (w - .1 - ww), 1.33 + random.uniform(.03, h - .1 - hh), .0165, random.choice((a, b_, W_, a)), 'emit' if k == 1 and i % 3 == 0 else 'matte', 0)
m = M('mirror'); m.box(.7, 1.6, .03, 0, .15, 0, D, 'metal', .008); m.panel(.65, 1.55, 0, .95, .0165, '#e8eef2', 'chrome')
m = M('aquarium'); m.box(1.2, .7, .42, 0, 0, 0, D, 'gloss', .01); m.box(1.2, .05, .42, 0, 1.22, 0, D, 'gloss', .006); m.box(1.18, .52, .4, 0, .70, 0, '#1d8fb0', 'water', 0); m.box(1.16, .05, .38, 0, .70, 0, '#d9c79a', 'matte', .01); m.box(1.1, .008, .3, 0, 1.215, 0, '#bff4ff', 'emit', 0)
for i in range(7): random.seed(i); x, y, z = random.uniform(-.5, .5), random.uniform(.85, 1.1), random.uniform(-.12, .12); c = (OR, CY, '#ffd23a')[i % 3]; m.sph(.03, x, y, z, c, 'gloss', 8, (1.3, .8, .4)); m.add([(x + .035, y, z), (x + .07, y + .025, z), (x + .07, y - .025, z)], [[0, 1, 2], [2, 1, 0]], c, 'gloss')
leafp(m, .74, 7, .22, .012, '#3f9a4a', 1.35, 4, -.3); leafp(m, .74, 7, .28, .012, '#2f7a5a', 1.35, 8, .35)
m = M('console'); m.box(.3, .06, .24, 0, 0, 0, W_, 'gloss', .012, 2); m.box(.301, .006, .2, 0, .028, .01, CY, 'emit', 0); m.sph(.045, .26, .02, .05, D, 'gloss', 10, (1, .5, .8)); m.sph(.045, .34, .02, .05, D, 'gloss', 10, (1, .5, .8)); m.box(.08, .03, .06, .3, .005, .05, D, 'gloss', .01)
m = M('speaker'); m.box(.26, .95, .3, 0, .02, 0, WAL, 'wood', .015)
for y, r_ in ((.25, .1), (.52, .1), (.78, .045)): m.lathe([(0, .012), (r_ * .3, .02), (r_ * .85, .002), (r_, .012)], D, 'rubber', 20) if 0 else None; m.cyl(r_, .012, 0, y, .148, D, 'rubber', 22, rot=(90, 0, 0), b=.004); m.cyl(r_ * .35, .018, 0, y, .15, STL, 'metal', 14, rot=(90, 0, 0), b=.005)
m = M('bathtub')
def rr(w, d, y, e=.35, n=32): return [(math.copysign(abs(math.cos(a)) ** e, math.cos(a)) * w / 2, y, -math.copysign(abs(math.sin(a)) ** e, math.sin(a)) * d / 2) for a in [2 * math.pi * i / n for i in range(n)]]
m.loft([rr(1.5, .65, 0), rr(1.65, .75, .3), rr(1.7, .8, .58), rr(1.58, .68, .58), rr(1.45, .58, .3), rr(1.25, .45, .14)], '#f4f3ef', 'gloss'); m.loft([rr(1.52, .62, .44)], '#8fd3e0', 'water') if 0 else m.add(rr(1.5, .62, .44), [list(range(32))], '#8fd3e0', 'water'); m.tube([(-.7, .58, -.2), (-.7, .78, -.2), (-.58, .78, -.2)], .014, STL, 'chrome', 8)
m = M('shower'); m.box(1.0, .06, 1.0, 0, 0, 0, '#ecebe6', 'gloss', .01); m.box(1.0, 2.0, .012, 0, .06, .494, '#cfe6ea', 'glass', 0); m.box(.012, 2.0, 1.0, .494, .06, 0, '#cfe6ea', 'glass', 0); m.tube([(-.3, .9, -.47), (-.3, 2.12, -.47), (-.3, 2.15, -.1)], .012, STL, 'chrome', 8); m.cyl(.13, .015, -.3, 2.12, -.1, STL, 'chrome', 22); m.box(.12, .05, .05, -.3, 1.05, -.46, STL, 'chrome', .01)
for s in ((.494, .494), (-.494, .494), (.494, -.494)): m.box(.025, 2.02, .025, s[0], .05, s[1], STL, 'chrome', .004)
m = M('toilet'); m.loft([rr(.22, .35, 0, .7), rr(.2, .34, .2, .7), rr(.36, .5, .38, .75), rr(.37, .52, .41, .75), rr(.27, .38, .41, .8), rr(.2, .28, .3, .8)], '#f6f5f2', 'gloss'); m.box(.38, .36, .18, 0, .38, -.3, '#f6f5f2', 'gloss', .025, 2); m.loft([rr(.37, .46, .415, .75), rr(.37, .46, .435, .75)], '#ffffff', 'gloss'); m.box(.06, .01, .04, 0, .74, -.3, STL, 'chrome', .004)
m = M('sink_bath'); m.box(.8, .5, .46, 0, .3, 0, WAL, 'wood', .006); m.box(.82, .03, .48, 0, .8, 0, '#efece6', 'marble', .005); m.loft([rr(.3, .2, .83, .8), rr(.44, .32, .94, .8), rr(.42, .3, .94, .8), rr(.26, .17, .85, .8)], '#f6f5f2', 'gloss'); m.tube([(0, .83, -.18), (0, 1.08, -.18), (0, 1.1, -.12), (0, 1.07, -.06)], .012, STL, 'chrome', 8); m.box(.75, .85, .02, 0, 1.2, -.22, '#dfe8ee', 'chrome', .004); m.box(.78, .02, .03, 0, 2.06, -.2, WM, 'emit', .003)
m = M('washer'); m.box(.6, .85, .58, 0, .01, 0, W_, 'gloss', .015, 2); m.lathe([(.21, .0), (.2, .025), (.16, .025), (.15, .01), (0, .01)], STL, 'chrome', 26) if 0 else None; m.cyl(.2, .03, 0, .42, .285, STL, 'chrome', 26, rot=(90, 0, 0), b=.01); m.cyl(.15, .035, 0, .42, .285, '#1b2530', 'gloss', 24, rot=(90, 0, 0), b=.01); m.panel(.14, .05, .15, .78, .292, CY, 'emit'); m.cyl(.03, .02, -.05, .78, .285, STL, 'chrome', 14, rot=(90, 0, 0))
m = M('robot'); m.cyl(.17, .08, 0, .01, 0, W_, 'gloss', 28, b=.02); m.cyl(.05, .02, 0, .085, 0, D, 'gloss', 18); m.tube([(.172 * math.sin(a), .05, .172 * math.cos(a)) for a in [-.6 + 1.2 * i / 8 for i in range(9)]], .005, CY, 'emit', 5)
m = M('treadmill'); m.box(.75, .16, 1.6, 0, .02, 0, D, 'gloss', .02); m.box(.5, .012, 1.4, 0, .178, .05, '#0c0d0f', 'rubber', .002)
for s in (-1, 1): m.tube([(s * .33, .15, -.6), (s * .33, 1.25, -.75)], .025, STL, 'metal', 8); m.tube([(s * .33, 1.0, -.7), (s * .33, .98, -.25)], .018, D, 'rubber', 8)
m.box(.7, .3, .04, 0, 1.2, -.75, D, 'gloss', .015, r=(-20, 0, 0)); m.panel(.4, .2, 0, 1.36, -.715, '#0f8a9a', 'screen', (-20, 0, 0))
m = M('weights'); m.box(.4, .12, 1.2, 0, .4, 0, '#8c2f22', 'leather', .04, 2); m.box(.08, .4, .08, 0, 0, .45, D, 'metal', .005); m.box(.5, .06, .08, 0, 0, .45, D, 'metal', .005); m.box(.5, .06, .08, 0, 0, -.45, D, 'metal', .005)
for s in (-1, 1): m.box(.06, 1.15, .06, s * .5, 0, -.45, D, 'metal', .005); m.cyl(.2, .05, s * .68, 1.12, -.4, D, 'rubber', 24, rot=(0, 0, 90), b=.01, base=False); m.cyl(.16, .04, s * .73, 1.12, -.4, '#8c2f22', 'rubber', 24, rot=(0, 0, 90), b=.01, base=False)
m.tube([(-.85, 1.12, -.4), (.85, 1.12, -.4)], .014, STL, 'chrome', 8)
m = M('piano'); m.box(1.5, .12, 1.3, 0, .62, -.25, '#08090b', 'gloss', .02, 2); m.box(1.5, .03, .2, 0, .66, .48, '#08090b', 'gloss', .01); m.box(1.3, .02, .15, 0, .69, .48, '#f6f5f0', 'gloss', .003)
for i in range(24):
    if i % 7 not in (2, 6): m.box(.022, .018, .09, -.62 + i * .053, .705, .45, '#08090b', 'gloss', .003)
m.box(1.45, .02, 1.2, .1, 1.05, -.3, '#08090b', 'gloss', .008, r=(0, 0, 28)); legs(m, 1.5, 1.2, .62, .04, '#08090b', 'gloss', .12); m.box(.7, .06, .32, 0, .44, .95, '#08090b', 'leather', .02); legs2 = [m.box(.04, .44, .04, sx * .3, 0, .95 + sz * .12, '#08090b', 'gloss', .005) for sx in (-1, 1) for sz in (-1, 1)]
m = M('pool_table'); m.box(2.5, .2, 1.4, 0, .6, 0, WAL, 'wood', .03, 2); m.box(2.24, .012, 1.14, 0, .795, 0, '#146b4a', 'fabric', 0)
for s in (-1, 1): m.box(2.5, .06, .13, 0, .79, s * .635, WAL, 'wood', .02, 2); m.box(.13, .06, 1.4, s * 1.185, .79, 0, WAL, 'wood', .02, 2); [m.box(.16, .6, .16, s * 1.0, 0, q * .5, WAL, 'wood', .02) for q in (-1, 1)]
random.seed(2)
for i in range(11): m.sph(.029, random.uniform(-.9, .9), .835, random.uniform(-.45, .45), random.choice(('#c8281e', '#f2c14e', '#1b3a97', '#f6f5f0', '#0b0b0d', '#1f8a3a')), 'gloss', 12)
m = M('arcade'); m.loft([[(x, y, z) for y, z in ((0, .35), (.8, .35), (.95, .5), (1.05, .5), (1.12, .3), (1.55, .15), (1.62, .35), (1.85, .35), (1.85, -.35), (0, -.35))] for x in (-.36, .36)], '#171a21', 'gloss', smooth=False); m.recalc = True; m.panel(.6, .42, 0, 1.35, .245, '#7a1fa8', 'screen', (-19, 0, 0)); m.panel(.66, .17, 0, 1.735, .353, MG, 'emit'); m.box(.6, .01, .16, 0, 1.0, .42, '#2a2f3a', 'gloss', .002); m.tube([(-.18, 1.0, .42), (-.18, 1.09, .42)], .008, STL, 'chrome', 6); m.sph(.022, -.18, 1.1, .42, '#c8281e', 'gloss', 10)
for i in range(6): m.cyl(.014, .02, .02 + (i % 3) * .07, 1.005, .39 + (i // 3) * .06, (CY, OR, '#ffd23a')[i % 3], 'emit', 10)
for s in (-1, 1): m.box(.01, 1.8, .02, s * .366, .02, .34, CY, 'emit', 0)
m = M('led_strip'); m.box(2.0, .02, .015, 0, 2.45, 0, CY, 'emit', .003)
m = M('neon_sign')
m.tube([(-.4 + .8 * i / 16, 1.7 + .22 * math.sin(i * .8), .02) for i in range(17)], .012, MG, 'emit', 6); m.tube([(.42 * math.cos(a), 1.7 + .36 * math.sin(a), .0) for a in [2 * math.pi * i / 30 for i in range(30)]], .012, CY, 'emit', 6, closed=True)
m = M('cam_security'); m.box(.08, .1, .03, 0, 2.3, -.1, W_, 'gloss', .008); m.cyl(.035, .16, 0, 2.33, -.06, W_, 'gloss', 16, rot=(78, 0, 0), b=.008); m.cyl(.026, .012, 0, 2.3, .095, '#08090b', 'gloss', 14, rot=(78, 0, 0)); m.sph(.006, .02, 2.33, .1, '#ff2020', 'emit', 6)
m = M('alarm_panel'); m.box(.2, .28, .03, 0, 1.3, 0, D, 'gloss', .01); m.panel(.17, .14, 0, 1.49, .0165, '#0f8a5a', 'screen')
for i in range(12): m.box(.03, .018, .004, -.045 + (i % 3) * .045, 1.32 + (i // 3) * .024, .016, STL, 'matte', .002)
m = M('smart_hub'); m.cyl(.06, .16, 0, 0, 0, D, 'fabric', 22, b=.012); m.cyl(.05, .006, 0, .16, 0, CY, 'emit', 22)
m = M('heater'); m.box(.95, .3, .2, 0, 2.05, 0, W_, 'gloss', .03, 2); m.box(.85, .02, .04, 0, 2.06, .09, D, 'matte', .004); m.panel(.07, .03, .35, 2.25, .102, CY, 'emit')
m = M('pet_bed'); m.lathe([(0, .02), (.3, .02), (.42, 0), (.46, .1), (.4, .19), (.32, .14), (.28, .07), (0, .08)], '#8a6f52', 'fabric', 28)
m = M('pet_bowl'); [m.lathe([(0, 0), (.1, 0), (.12, .055), (.105, .055), (.085, .02), (0, .02)], ('#c81e2b', '#2d8fe0')[i], 'gloss', 20, x=-.14 + .28 * i) for i in (0, 1)]; m.lathe([(0, .045), (.098, .045)][::-1], '#6a3c1c', 'matte', 18, x=-.14); m.lathe([(0, .042), (.097, .042)][::-1], '#7fc4e0', 'water', 18, x=.14)
m = M('litter'); m.box(.5, .16, .4, 0, 0, 0, '#5b6f8a', 'gloss', .03, 2); m.box(.42, .01, .32, 0, .155, 0, '#cfc8ba', 'matte', 0)
m = M('cat_tree'); m.box(.6, .04, .5, 0, 0, 0, '#b8a88f', 'fabric', .01)
for x, h in ((-.18, 1.3), (.18, .7)): m.cyl(.045, h, x, .04, 0, '#c9b48a', 'fabric', 12); m.box(.4, .04, .4, x, h, 0, '#b8a88f', 'fabric', .015)
m = M('sunbed'); m.box(.7, .06, 1.35, 0, .28, .3, WAL, 'wood', .01); legs(m, .7, 1.8, .3, .025, WAL, 'wood'); m.cushion(.66, .09, 1.3, 0, .33, .3, W_, 'fabric', .4); m.cushion(.66, .09, .72, 0, .42, -.6, W_, 'fabric', .4, (35, 0, 0)); m.box(.7, .05, .75, 0, .42, -.62, WAL, 'wood', .01, r=(35, 0, 0))
m = M('parasol'); m.cyl(.25, .06, 0, 0, 0, GRY, 'matte', 20, b=.01); m.cyl(.022, 2.45, 0, .05, 0, WAL, 'wood', 10)
for i in range(8): a0, a1 = [2 * math.pi * k / 8 for k in (i, i + 1)]; T = (0, 2.55, 0); m.add([T, (1.4 * math.sin(a0), 2.1, 1.4 * math.cos(a0)), (1.4 * math.sin(a1), 2.1, 1.4 * math.cos(a1))], [[0, 1, 2], [2, 1, 0]], (OR, W_)[i % 2], 'fabric', False)
m = M('bbq'); m.box(1.2, .75, .55, 0, .1, 0, '#23262d', 'metal', .02); m.box(1.7, .035, .55, 0, .85, 0, STL, 'metal', .008); m.lathe([(0, 0), (.27, 0), (.27, .7), (0, .7)], '#23262d', 'metal', 20, 180) if 0 else m.cyl(.27, .75, 0, .92, -.03, '#23262d', 'metal', 24, rot=(0, 0, 90), base=False, b=.02); m.tube([(-.25, .98, .26), (.25, .98, .26)], .014, STL, 'chrome', 8)
m = M('jacuzzi'); m.loft([rr(2.2, 2.2, 0, .5), rr(2.2, 2.2, .85, .5), rr(2.0, 2.0, .87, .5), rr(1.8, 1.8, .5, .5), rr(1.3, 1.3, .3, .5)], '#3a2a20', 'wood'); m.add(rr(1.95, 1.95, .76, .5), [list(range(32))], '#3fc4d8', 'water'); m.tube(rr(1.96, 1.96, .8, .5), .01, CY, 'emit', 5, closed=True)
m = M('fountain'); m.lathe([(0, 0), (1.7, 0), (1.8, .45), (1.65, .5), (1.55, .42), (1.5, .2), (0, .2)], '#b8b2a6', 'marble', 36); m.lathe([(0, .38), (1.54, .38)][::-1], '#3fa4b8', 'water', 36); m.lathe([(.25, .2), (.15, .5), (.12, 1.1), (.75, 1.35), (.72, 1.42), (.1, 1.3), (.08, 1.8), (.3, 1.95), (0, 1.93)], '#b8b2a6', 'marble', 28)
# --- equipamiento de locales
PK = ['#c81e2b', '#f2c14e', '#2d8fe0', '#1f8a3a', '#ff9a1f', '#f3ead6', '#7a1fa8', '#0f8a9a', '#e86a9a', '#6a3c1c']


def goods(m, x0, x1, y, z, hmax, seed, depth=.22):
    random.seed(seed); x = x0
    while x < x1 - .1:
        w = random.uniform(.07, .15); h = hmax * random.uniform(.55, .95); c = random.choice(PK); c2 = random.choice(PK); k = random.randint(1, 3)
        for _ in range(k):
            if x > x1 - w: break
            if random.random() < .35: m.cyl(w * .42, h, x + w / 2, y, z, c, 'gloss', 10, b=.006); m.cyl(w * .43, h * .4, x + w / 2, y + h * .25, z, c2, 'gloss', 10)
            else: m.box(w - .006, h, depth, x + w / 2, y, z, c, 'gloss', .003); m.box(w * .6, h * .35, .002, x + w / 2, y + h * .4, z + depth / 2, c2, 'matte', 0)
            x += w


for v in range(2):
    m = M('market_shelf%d' % v); m.box(1.8, .12, .5, 0, 0, 0, '#c9ccd1', 'metal', .004); m.box(1.8, 1.8, .03, 0, 0, -.22, '#dfe1e4', 'matte', .002); m.box(1.8, .16, .06, 0, 1.75, -.18, OR if v else CY, 'emit', .004)
    for i in range(4): m.box(1.8, .025, .42, 0, .12 + i * .41, 0, '#dfe1e4', 'metal', .003); m.box(1.8, .035, .01, 0, .115 + i * .41, .213, W_, 'matte', 0); goods(m, -.88, .88, .145 + i * .41, .05, .33, v * 10 + i)
m = M('market_fridge'); m.box(1.8, 2.1, .7, 0, 0, 0, '#e4e6e9', 'gloss', .01); m.box(1.7, 1.75, .02, 0, .2, .33, '#dff3f8', 'emit', 0); m.box(1.8, .22, .72, 0, 1.92, 0, '#1a6fb0', 'emit', .01)
for i in range(4): m.box(1.7, .02, .1, 0, .24 + i * .42, .38, STL, 'metal', .002); goods(m, -.84, .84, .26 + i * .42, .38, .3, 40 + i, .08)
for s in (-1, 1): m.box(.84, 1.75, .012, s * .43, .2, .455, '#cfe6ea', 'glass', 0); m.box(.02, .5, .03, s * .05, .8, .475, STL, 'chrome', .006)
m = M('market_fruit'); m.box(1.6, .7, .9, 0, 0, 0, OAK, 'wood', .01)
for i in range(4):
    for j in range(2):
        x, z = -.6 + i * .4, -.2 + j * .42; m.box(.38, .12, .4, x, .7 + (1 - j) * .1, z, '#a87a48', 'wood', .005); random.seed(i * 3 + j); c = ('#c8281e', '#ff9a1f', '#f2d23a', '#7fb52e', '#5a2a6a', '#d8c39a', '#e8573a', '#2f7a35')[i * 2 + j]
        for q in range(14): m.sph(.045, x - .13 + (q % 4) * .087, .82 + (1 - j) * .1 + (.03 if q > 11 else 0), z - .13 + (q // 4) * .087, c, 'gloss', 8)
m = M('checkout'); m.box(2.2, .9, .7, 0, 0, 0, '#2a2f37', 'gloss', .02); m.box(2.24, .04, .74, 0, .9, 0, '#d9dbde', 'matte', .008); m.box(1.2, .01, .4, -.4, .938, 0, '#0c0d0f', 'rubber', 0); m.box(2.2, .03, .02, 0, .5, .355, OR, 'emit', .002); m.box(.34, .06, .3, .7, .94, 0, D, 'gloss', .01); monitor(m, .7, .98, -.02, .34, .24, '#0f8a9a', 180); m.box(.1, .15, .08, .35, .94, .2, D, 'gloss', .01); m.panel(.08, .06, .35, 1.05, .242, CY, 'emit')
m = M('shop_counter'); m.box(2.4, 1.0, .6, 0, 0, 0, WAL, 'wood', .01); m.box(2.5, .05, .72, 0, 1.0, 0, '#23262d', 'marble', .01); m.box(2.4, .02, .02, 0, .12, .31, OR, 'emit', 0); m.box(2.4, .02, .02, 0, .92, .31, OR, 'emit', 0); monitor(m, .8, 1.05, -.1, .34, .24, '#0f8a9a', 180)
m = M('reception'); n_ = 18
m.loft([[(1.6 * math.sin(a), y, 1.6 * math.cos(a) - 1.2) for a in [math.radians(-55 + 110 * i / n_) for i in range(n_ + 1)]] + [(1.2 * math.sin(a), y, 1.2 * math.cos(a) - 1.2) for a in [math.radians(55 - 110 * i / n_) for i in range(n_ + 1)]] for y in (0, 1.05)], '#efece6', 'marble', smooth=False); m.recalc = True; m.tube([(1.62 * math.sin(a), .3, 1.62 * math.cos(a) - 1.2) for a in [math.radians(-54 + 108 * i / n_) for i in range(n_ + 1)]], .012, CY, 'emit', 5); monitor(m, .3, 1.05, .15, .5, .3, '#1a6fa8', 180)
m = M('atm'); m.box(.8, 1.95, .6, 0, 0, 0, '#1b2028', 'gloss', .03, 2); m.box(.7, .28, .03, 0, 1.6, .3, '#1f8aff', 'emit', .008); m.panel(.5, .34, 0, 1.33, .312, '#0f5a9a', 'screen'); m.box(.6, .03, .22, 0, 1.0, .34, STL, 'metal', .008)
for i in range(12): m.box(.05, .012, .035, -.07 + (i % 3) * .07, 1.03, .28 + (i // 3) * .045, '#dfe1e4', 'matte', .003)
m.box(.22, .02, .02, .2, .86, .305, CY, 'emit', 0); m.box(.3, .05, .02, -.1, .8, .305, D, 'metal', .003)
m = M('clothes_rack')
for s in (-1, 1): m.tube([(s * .75, 0, -.25), (s * .75, .03, 0), (s * .75, 0, .25)], .016, STL, 'chrome', 8); m.cyl(.014, 1.5, s * .75, 0, 0, STL, 'chrome', 8)
m.tube([(-.75, 1.5, 0), (.75, 1.5, 0)], .014, STL, 'chrome', 8); random.seed(3)
for i in range(13):
    x = -.66 + i * .11; c = random.choice(PK + ['#26262b', '#d8d3c5', '#1b2a49']); L = random.choice((.65, .72, .95)); m.loft([[(x + dx, y, z * w) for dx, z in ((-.018, -1), (.018, -1), (.024, 0), (.018, 1), (-.018, 1), (-.024, 0))] for y, w in ((1.46, .05), (1.42, .2), (1.25, .23), (1.42 - L, .25))], c, 'fabric')
m = M('clothes_table'); m.box(1.5, .05, .9, 0, .75, 0, OAK, 'wood', .01); legs(m, 1.5, .9, .75, .03); random.seed(6)
for i in range(4):
    for j in range(2):
        for k in range(4): m.cushion(.28, .035, .32, -.54 + i * .36, .8 + k * .034, -.2 + j * .4, random.choice(PK + ['#26262b', '#d8d3c5']), 'fabric', .3)
m = M('mannequin'); m.cyl(.18, .02, 0, 0, 0, STL, 'chrome', 22); m.cyl(.012, .8, 0, 0, 0, STL, 'chrome', 8)
m.loft([[(a_ * math.sin(t), y, b_ * math.cos(t)) for t in [2 * math.pi * i / 18 for i in range(18)]] for y, a_, b_ in ((.78, .15, .11), (.95, .17, .12), (1.1, .135, .1), (1.3, .175, .12), (1.42, .19, .1), (1.47, .1, .07), (1.55, .05, .05))], '#26262b', 'fabric'); m.sph(.1, 0, 1.67, 0, '#e9e6df', 'gloss', 16, (.8, 1.1, .95))
m = M('podium'); m.cyl(3.0, .16, 0, 0, 0, '#1b2028', 'gloss', 56, b=.03); m.tube([(3.0 * math.cos(a), .09, 3.0 * math.sin(a)) for a in [2 * math.pi * i / 64 for i in range(64)]], .015, OR, 'emit', 5, closed=True); m.cyl(2.8, .004, 0, .16, 0, '#2a3038', 'gloss', 56)
m = M('gas_pump'); m.box(1.0, .15, .6, 0, 0, 0, GRY, 'matte', .02); m.box(.85, 1.9, .5, 0, .15, 0, '#20252d', 'gloss', .03, 2); m.box(.87, .3, .52, 0, 1.72, 0, OR, 'emit', .02)
for s in (-1, 1):
    with m.at(r=(0, 90 - 90 * s, 0)): m.panel(.5, .3, 0, 1.45, .253, '#0f8a9a', 'screen'); [(m.box(.1, .22, .05, x, .95, .26, c, 'gloss', .01), m.tube([(x, 1.0, .3), (x + .02, .6, .42), (x + .06, .45, .4), (x + .1, .9, .3)], .013, D, 'rubber', 6)) for x, c in ((-.27, '#1f8a3a'), (0, '#c81e2b'), (.27, '#f2c14e'))]
m = M('ev_charger'); m.box(.5, .1, .4, 0, 0, 0, GRY, 'matte', .02); m.box(.42, 1.7, .28, 0, .1, 0, W_, 'gloss', .05, 3); m.panel(.26, .36, 0, 1.4, .142, '#0f8a5a', 'screen'); m.box(.43, .02, .29, 0, 1.1, 0, '#36ff7a', 'emit', .003); m.tube([(.18, .95, .14), (.25, .5, .3), (.12, .35, .32), (.0, .9, .18)], .016, D, 'rubber', 7)
m = M('hospital_bed'); m.box(.95, .08, 2.0, 0, .5, 0, STL, 'metal', .01); m.cushion(.9, .14, 1.95, 0, .57, 0, '#e8f0f2', 'fabric', .3); m.cushion(.6, .12, .35, 0, .7, -.75, '#ffffff', 'fabric', .9); m.cushion(.92, .08, 1.2, 0, .67, .35, '#6fb0b8', 'fabric', .5); legs(m, .95, 2, .5, .025, STL)
for z in (-1.0, 1.0): m.box(.95, .5, .04, 0, .5, z, W_, 'gloss', .02)
m = M('monitor_med'); m.cyl(.02, 1.3, 0, .05, 0, STL, 'metal', 8); m.cyl(.25, .04, 0, 0, 0, D, 'gloss', 5); m.box(.4, .32, .08, 0, 1.25, 0, W_, 'gloss', .02); m.panel(.34, .24, 0, 1.42, .042, '#0f8a5a', 'screen')
m = M('car_lift')
for s in (-1, 1): m.box(.35, 2.6, .45, s * 1.6, 0, 0, OR, 'gloss', .02); m.box(.5, .03, .8, s * 1.6, 0, 0, D, 'metal', .005); m.box(1.0, .08, .1, s * 1.0, .12, .5, D, 'metal', .01, r=(0, s * 35, 0)); m.box(1.0, .08, .1, s * 1.0, .12, -.5, D, 'metal', .01, r=(0, -s * 35, 0))
m.box(3.5, .12, .3, 0, 2.6, 0, D, 'metal', .01)
m = M('tool_cabinet'); m.box(.75, .85, .5, 0, .12, 0, '#b3201c', 'gloss', .015); [m.box(.7, .11, .02, 0, .15 + i * .135, .25, '#c8281e', 'gloss', .004) for i in range(6)]; [m.box(.6, .012, .02, 0, .235 + i * .135, .265, STL, 'chrome', .003) for i in range(6)]; m.box(.76, .03, .52, 0, .97, 0, D, 'rubber', .005); [m.sph(.05, x, .06, z, D, 'rubber', 8) for x in (-.3, .3) for z in (-.18, .18)]
m = M('tyre_rack')
for y in (.35, 1.05):
    m.tube([(-.9, y - .2, .15), (.9, y - .2, .15)], .02, STL, 'metal', 6); m.tube([(-.9, y - .2, -.15), (.9, y - .2, -.15)], .02, STL, 'metal', 6)
    for i in range(7): m.cyl(.32, .2, -.75 + i * .25, y + .1, 0, '#131416', 'rubber', 22, rot=(0, 0, 90), b=.05, base=False); m.cyl(.18, .205, -.75 + i * .25, y + .1, 0, STL, 'metal', 16, rot=(0, 0, 90), b=.02, base=False)
for s in (-1, 1): m.box(.05, 1.6, .45, s * .95, 0, 0, D, 'metal', .005)
m = M('bar'); m.box(4.0, 1.08, .5, 0, 0, 0, '#191420', 'gloss', .02); m.box(4.2, .06, .75, 0, 1.08, .05, '#23202b', 'marble', .015); [m.box(4.0, .02, .02, 0, .15 + i * .3, .256, (MG, CY, MG)[i], 'emit', 0) for i in range(3)]
m = M('bar_shelf'); m.box(4.0, 2.3, .06, 0, .3, -.15, '#191420', 'gloss', .01); random.seed(8)
for i in range(4):
    m.box(3.9, .03, .28, 0, .9 + i * .42, 0, '#2a2433', 'gloss', .004); m.box(3.9, .008, .02, 0, .893 + i * .42, .13, (CY, MG)[i % 2], 'emit', 0)
    for k in range(24): x = -1.85 + k * .16; c = random.choice(('#4a2608', '#1f8a3a', '#d9a520', '#c8dfe4', '#7b1530', '#2d8fe0')); m.lathe([(0, 0), (.035, 0), (.035, .17), (.013, .22), (.013, .29), (0, .29)], c, 'gloss', 8, x=x, y=.93 + i * .42)
m = M('dj_booth'); m.box(2.2, 1.0, .7, 0, 0, 0, D, 'gloss', .02); [m.box(2.2, .02, .01, 0, .1 + i * .14, .355, (MG, CY)[i % 2], 'emit', 0) for i in range(6)]
for s in (-1, 1): m.cyl(.17, .03, s * .5, 1.0, 0, STL, 'metal', 26, b=.006); m.cyl(.15, .006, s * .5, 1.03, 0, D, 'gloss', 26)
m.box(.4, .04, .45, 0, 1.0, 0, '#2a2f37', 'gloss', .006); m.box(.5, .9, .5, 1.6, 0, 0, D, 'matte', .02); m.box(.5, .9, .5, -1.6, 0, 0, D, 'matte', .02)
m = M('booth_seat'); m.cushion(1.8, .22, .65, 0, .25, .05, '#8c1f3a', 'leather', .3); m.box(1.8, .26, .6, 0, 0, .05, D, 'gloss', .01); m.cushion(1.8, .75, .16, 0, .4, -.28, '#8c1f3a', 'leather', .4); m.box(1.8, .015, .02, 0, .05, .36, MG, 'emit', 0)
m = M('vending'); m.box(1.0, 1.95, .8, 0, 0, 0, '#c81e2b', 'gloss', .03, 2); m.box(.62, 1.35, .02, -.12, .45, .395, '#dff3f8', 'emit', 0); [goods(m, -.41, .17, .47 + i * .27, .425, .2, 60 + i, .03) for i in range(5)]; m.box(.64, 1.37, .01, -.12, .44, .447, '#cfe6ea', 'glass', 0); m.panel(.18, .3, .36, 1.35, .403, '#0f8a9a', 'screen'); m.box(.5, .16, .03, -.12, .18, .39, D, 'gloss', .01); m.box(1.0, .02, .81, 0, 1.88, 0, CY, 'emit', 0)
m = M('file_cabinet'); m.box(.45, 1.3, .55, 0, 0, 0, '#8a9099', 'metal', .008); [(m.box(.42, .29, .02, 0, .03 + i * .315, .275, '#969ca5', 'metal', .005), m.box(.14, .02, .025, 0, .22 + i * .315, .29, D, 'metal', .005)) for i in range(4)]
m = M('server'); m.box(.6, 2.0, .8, 0, 0, 0, D, 'metal', .01); [(m.box(.54, .055, .01, 0, .1 + i * .075, .4, '#23272e', 'metal', .002), m.box(.02, .012, .012, -.2 + (i * 7 % 5) * .03, .122 + i * .075, .405, (CY, '#36ff7a', OR)[i % 3], 'emit', 0)) for i in range(24)]
m = M('vault'); m.cyl(1.2, .3, 0, 1.4, 0, '#a8adb5', 'metal', 40, rot=(90, 0, 0), b=.05, base=False); m.cyl(.95, .36, 0, 1.4, 0, '#8d939c', 'metal', 40, rot=(90, 0, 0), b=.04, base=False); [m.tube([(0, 1.4, .24), (.42 * math.cos(a), 1.4 + .42 * math.sin(a), .24)], .025, STL, 'chrome', 8) for a in [2 * math.pi * i / 5 for i in range(5)]]; m.tube([(.42 * math.cos(a), 1.4 + .42 * math.sin(a), .24) for a in [2 * math.pi * i / 24 for i in range(24)]], .025, STL, 'chrome', 8, closed=True)
m = M('school_board'); m.box(3.0, 1.3, .04, 0, .9, 0, OAK, 'wood', .01); m.box(2.9, 1.2, .01, 0, .95, .02, '#1f4a3a', 'matte', 0)
m = M('crate'); m.box(1.0, 1.0, 1.0, 0, 0, 0, '#a87a48', 'wood', .01); [(m.box(1.04, .1, .04, 0, y, s * .5, '#8a6238', 'wood', .005), m.box(.04, .1, 1.04, s * .5, y, 0, '#8a6238', 'wood', .005)) for y in (.02, .88) for s in (-1, 1)]
m = M('pallet'); [m.box(1.2, .025, .14, 0, .12, -.42 + i * .21, OAK, 'wood', .003) for i in range(5)]; [m.box(.1, .1, 1.0, x, 0, 0, '#8a6238', 'wood', .003) for x in (-.5, 0, .5)]; [m.box(.36, .32, .44, -.38 + (i % 3) * .38, .15 + (i // 6) * .33, -.24 + (i // 3 % 2) * .47, '#b88a55', 'matte', .005) for i in range(11)]
m = M('forklift'); m.box(1.1, .8, 1.7, 0, .3, .2, '#f2a01f', 'gloss', .06, 2); m.box(.9, .5, .5, 0, 1.0, .75, '#23262d', 'gloss', .04); [m.box(.05, 1.2, .05, sx * .48, 1.0, z, D, 'metal', .005) for sx in (-1, 1) for z in (-.45, .6)]; m.box(1.1, .05, 1.2, 0, 2.15, .08, D, 'metal', .01); [m.box(.08, 2.2, .1, s * .3, .1, -.75, D, 'metal', .005) for s in (-1, 1)]; [m.box(.12, .05, 1.1, s * .25, .12, -1.3, STL, 'metal', .005) for s in (-1, 1)]; [m.cyl(.28, .2, sx * .5, .28, z, '#131416', 'rubber', 20, rot=(0, 0, 90), b=.04, base=False) for sx in (-1, 1) for z in (-.4, .75)]; m.cushion(.5, .1, .45, 0, 1.05, .2, D, 'leather')
m = M('elevator_panel'); m.box(.14, .3, .02, 0, 1.0, 0, STL, 'metal', .006); m.panel(.1, .06, 0, 1.24, .0115, OR, 'emit'); m.cyl(.018, .012, 0, 1.12, .008, CY, 'emit', 14, rot=(90, 0, 0))
m = M('door_int'); m.box(.92, 2.08, .045, .46, 0, 0, WHT, 'gloss', .004); [m.box(.7, .8, .006, .46, .15 + i * .95, s * .024, '#dcdad4', 'gloss', .003) for i in (0, 1) for s in (-1, 1)]; [m.tube([(.85, 1.0, s * .02), (.85, 1.0, s * .06), (.74, 1.0, s * .06)], .01, STL, 'chrome', 8) for s in (-1, 1)]
m = M('door_out'); m.box(.98, 2.1, .055, .49, 0, 0, '#23262d', 'metal', .005); m.box(.02, 1.7, .06, .2, .2, 0, OR, 'emit', 0); [m.box(.03, .5, .04, .88, .8, s * .05, STL, 'chrome', .008) for s in (-1, 1)]
m = M('stand_offer'); m.box(.5, 1.2, .03, 0, .3, 0, D, 'gloss', .01, r=(-8, 0, 0)); m.panel(.44, 1.1, 0, .9, .025, OR, 'emit', (-8, 0, 0)); m.box(.5, .03, .4, 0, 0, 0, D, 'metal', .005)
import json, furniture_more
import os, subprocess, sys, tempfile
GLB = os.path.join(os.environ.get('GLB_DIR', tempfile.gettempdir()), 'furniture.glb')      # intermedio: el juego lee furniture.bin
export(GLB)
subprocess.run([sys.executable, os.path.join(os.path.dirname(os.path.abspath(__file__)), '../bake_furniture.py'), GLB, OUT + 'furniture.bin'], check=True)
# Catalogo: suma los muebles nuevos sin tocar los que ya estaban
P = OUT + '../../data/life/furniture.json'
cat = json.load(open(P))
for k, (c, n, p, q) in furniture_more.INFO.items(): cat[k] = {'price': p, 'cat': c, 'name': n, 'comfort': q}
open(P, 'w').write('{\n' + ',\n'.join('  %s: %s' % (json.dumps(k), json.dumps(v, ensure_ascii=False)) for k, v in cat.items()) + '\n}\n')
