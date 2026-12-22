#!/usr/bin/env python3
"""Mobiliario urbano, remates de edificios, naves y objetos de exterior -> assets/models/street.glb, craft.glb"""
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/models/')
D, STL, GRY, CY, MG, OR, WM, YL = '#1c1e23', '#b9bdc3', '#6d7178', '#00e5ff', '#ff2fd0', '#ff4a1c', '#ffd9a0', '#ffd23a'
reset()
m = M('lamp'); m.cyl(.16, .5, 0, 0, 0, D, 'metal', 10, b=.02); m.tube([(0, .3, 0), (0, 7.2, 0), (0, 7.75, .35), (0, 7.9, 1.0), (0, 7.92, 2.3)], [.085, .06, .05, .045, .04], D, 'metal', 8); m.box(.26, .07, 1.3, 0, 7.84, 1.9, D, 'metal', .02); m.box(.18, .012, 1.15, 0, 7.83, 1.9, '#e6f0ff', 'emit', 0); m.box(.03, 2.2, .03, 0, 2.6, .085, CY, 'emit', .004)
m = M('lamp_park'); m.cyl(.09, .3, 0, 0, 0, D, 'metal', 10, b=.02); m.tube([(0, .2, 0), (0, 3.3, 0)], .04, D, 'metal', 8); m.lathe([(.05, 3.3), (.2, 3.38), (.2, 3.42), (.05, 3.5)], WM, 'emit', 18); m.lathe([(0, 3.48), (.3, 3.5), (.05, 3.62), (0, 3.62)][::-1][::-1], D, 'metal', 18)
m = M('traffic_pole'); m.cyl(.15, .4, 0, 0, 0, D, 'metal', 10, b=.02); m.tube([(0, .3, 0), (0, 5.9, 0), (0, 6.1, .3), (0, 6.15, 5.2)], [.09, .07, .06, .05], D, 'metal', 8)
for y, z in ((5.45, 5.0), (3.0, .0)): m.box(.34, 1.0, .2, 0 if z else .22, y, z, '#101216', 'gloss', .03); m.box(.5, 1.16, .02, 0 if z else .22, y - .08, z, '#101216', 'matte', .01)
m = M('signal_pole_small'); m.tube([(0, 0, 0), (0, 2.6, 0)], .045, D, 'metal', 8); m.box(.24, .5, .16, 0, 2.2, .1, '#101216', 'gloss', .02)
m = M('bench')
for i in range(5): m.box(1.8, .03, .085, 0, .43, -.18 + i * .1, '#8a6238', 'wood', .006)
for i in range(3): m.box(1.8, .085, .03, 0, .55 + i * .12, -.27 - i * .03, '#8a6238', 'wood', .006)
for s in (-1, 1): m.tube([(s * .75, 0, .2), (s * .75, .42, .22), (s * .75, .42, -.22), (s * .75, .9, -.34)], .022, D, 'metal', 6); m.tube([(s * .75, 0, -.25), (s * .75, .42, -.22)], .022, D, 'metal', 6)
m.box(1.7, .02, .02, 0, .39, .2, CY, 'emit', .003)
m = M('bin'); m.lathe([(0, 0), (.22, 0), (.25, .08), (.25, .85), (.2, .95), (0, .97)], '#2b3036', 'metal', 18); m.box(.3, .1, .06, 0, .72, .22, '#050506', 'matte', .01); m.lathe([(.253, .6), (.253, .63)], '#36ff7a', 'emit', 18)
m = M('dumpster'); m.box(1.8, 1.1, 1.0, 0, .15, 0, '#1f4a3a', 'metal', .04); m.box(1.85, .08, 1.05, 0, 1.25, 0, '#15181c', 'gloss', .02, r=(6, 0, 0)); [m.sph(.07, x, .07, z, '#15181c', 'rubber', 8) for x in (-.75, .75) for z in (-.4, .4)]
m = M('hydrant'); m.lathe([(0, 0), (.17, 0), (.17, .05), (.11, .06), (.11, .5), (.15, .52), (.15, .56), (.1, .68), (.03, .75), (0, .75)], '#c8281e', 'gloss', 16); [m.cyl(.055, .12, s * .13, .4, 0, '#d9a520', 'gloss', 10, rot=(0, 0, 90), base=False) for s in (-1, 1)]
m = M('bus_stop'); m.box(4.2, .08, 1.6, 0, 2.6, 0, D, 'metal', .02); m.box(4.0, .02, 1.4, 0, 2.58, 0, '#dff6ff', 'emit', 0); [m.box(.08, 2.6, .08, x, 0, -.7, D, 'metal', .01) for x in (-2, 0, 2)]; [m.box(1.88, 2.1, .015, x, .3, -.7, '#cfe6ea', 'glass', 0) for x in (-1, 1)]; m.box(.12, 2.3, 1.3, 2.05, .2, 0, D, 'gloss', .02)
with m.at(r=(0, -90, 0)): m.panel(1.1, 2.0, 0, 1.35, -1.98, MG, 'emit') if 0 else None
m.panel(1.1, 2.0, 1.985, 1.35, 0, '#ff5a8a', 'emit', (0, -90, 0)); m.panel(1.1, 2.0, 2.115, 1.35, 0, '#2fa8ff', 'emit', (0, 90, 0)); m.box(2.6, .05, .4, -.4, .45, -.4, '#8a6238', 'wood', .01); [m.box(.05, .45, .3, x, 0, -.4, D, 'metal', .005) for x in (-1.5, .7)]; m.box(1.6, .3, .06, -.8, 2.75, .6, D, 'gloss', .01); m.panel(1.5, .24, -.8, 2.9, .632, YL, 'emit')
m = M('bollard'); m.cyl(.09, .9, 0, 0, 0, D, 'metal', 12, b=.02); m.cyl(.092, .04, 0, .74, 0, OR, 'emit', 12)
m = M('planter'); m.box(1.8, .55, .8, 0, 0, 0, '#3a3e45', 'matte', .03); m.box(1.7, .03, .7, 0, .53, 0, '#2a1c12', 'matte', 0); m.box(1.81, .02, .81, 0, .1, 0, CY, 'emit', 0); random.seed(5)
for i in range(26):
    x, z = random.uniform(-.75, .75), random.uniform(-.28, .28); h = random.uniform(.3, .75); a = random.uniform(0, 6.3); c = random.choice(('#2f7a35', '#3f9a4a', '#1f6a4a', '#5aa53a'))
    for s in (1, -1): dx, dz = .07 * math.cos(a) * s, .07 * math.sin(a) * s; m.add([(x - dx, .54, z - dz), (x + dx, .54, z + dz), (x + math.sin(a) * .15, .54 + h, z + .1 * math.cos(a))], [[0, 1, 2]], c, 'gloss', False)
m = M('fence'); [m.box(.03, 1.1, .03, -1.45 + i * .1812, .08, 0, D, 'metal', .003) for i in range(17)]; [m.box(3.0, .04, .05, 0, y, 0, D, 'metal', .005) for y in (.12, 1.08)]
m = M('fence_mesh'); [m.tube([(x, 0, 0), (x, 2.6, 0)], .035, GRY, 'metal', 6) for x in (-1.5, 1.5)]; [m.box(3, .012, .012, 0, .1 + i * .16, 0, GRY, 'metal', 0) for i in range(16)]; [m.box(.012, 2.5, .012, -1.4 + i * .2, .05, 0, GRY, 'metal', 0) for i in range(15)]
m = M('rail_glass'); m.box(2.0, 1.0, .02, 0, .05, 0, '#cfe6ea', 'glass', 0); m.box(2.0, .05, .06, 0, 1.05, 0, STL, 'chrome', .01); m.box(2.0, .05, .06, 0, 0, 0, STL, 'metal', .01)
m = M('ac_unit'); m.box(.95, .7, .4, 0, 0, 0, '#aeb2b8', 'metal', .02); m.cyl(.27, .02, -.12, .35, .2, D, 'metal', 20, rot=(90, 0, 0)); [m.box(.5, .012, .01, -.12, .15 + i * .1, .222, GRY, 'metal', 0) for i in range(5)]
m = M('ac_big'); m.box(3.2, 1.7, 2.0, 0, .2, 0, '#8f949b', 'metal', .03); [(m.cyl(.65, .15, x, 1.9, 0, D, 'metal', 22, b=.02), m.cyl(.12, .17, x, 1.9, 0, STL, 'metal', 10)) for x in (-.8, .8)]; [m.box(3.0, .05, .03, 0, .4 + i * .18, 1.0, D, 'metal', 0) for i in range(7)]; m.tube([(1.6, .8, 0), (2.4, .8, 0), (2.4, 0, 0)], .18, STL, 'metal', 10)
m = M('water_tank'); [m.tube([(1.0 * math.cos(a), 0, 1.0 * math.sin(a)), (.9 * math.cos(a), 1.8, .9 * math.sin(a))], .06, D, 'metal', 6) for a in [math.pi / 4 + math.pi / 2 * i for i in range(4)]]; m.lathe([(0, 1.8), (1.25, 1.8), (1.25, 4.0), (0, 4.9)], '#6b4a30', 'wood', 20); [m.lathe([(1.27, y), (1.27, y + .06)], D, 'metal', 20) for y in (2.1, 2.9, 3.7)]
m = M('antenna'); m.tube([(0, 0, 0), (0, 14, 0)], [.22, .04], STL, 'metal', 6); [m.box(1.2 - i * .2, .05, .05, 0, 4 + i * 2.2, 0, STL, 'metal', 0) for i in range(4)]; [m.box(.05, .05, 1.2 - i * .2, 0, 4 + i * 2.2, 0, STL, 'metal', 0) for i in range(4)]; m.sph(.16, 0, 14.1, 0, '#ff2020', 'emit', 8)
m = M('dish'); m.tube([(0, 0, 0), (0, 1.2, 0)], .08, D, 'metal', 8)
with m.at(0, 1.5, 0, (55, 0, 0)): m.lathe([(0, 0), (.5, .08), (.95, .3), (.97, .3), (.5, .04), (0, -.04)][::-1], '#d9dcdf', 'metal', 22); m.tube([(0, 0, 0), (0, .7, 0)], .025, D, 'metal', 6); m.sph(.07, 0, .72, 0, D, 'gloss', 8)
m = M('helipad'); m.cyl(7, .25, 0, 0, 0, '#3a3e45', 'matte', 40, b=.05); m.lathe([(6.3, .256), (5.9, .256)], YL, 'emit', 40); [m.box(.6, .008, 4.4, s * 1.4, .25, 0, '#f2f2f2', 'emit', 0) for s in (-1, 1)]; m.box(2.4, .008, .6, 0, .25, 0, '#f2f2f2', 'emit', 0); [m.sph(.1, 6.7 * math.cos(a), .3, 6.7 * math.sin(a), '#36ff7a', 'emit', 6) for a in [2 * math.pi * i / 12 for i in range(12)]]
m = M('manhole'); m.cyl(.36, .012, 0, 0, 0, '#2a2c30', 'metal', 24); m.lathe([(.3, .013), (.27, .013)], '#4a4e55', 'metal', 24)
m = M('vent_steam'); m.box(1.2, .02, .6, 0, 0, 0, '#15171a', 'metal', 0); [m.box(1.1, .03, .03, 0, .01, -.24 + i * .08, GRY, 'metal', 0) for i in range(7)]
def stall(n, c1, c2, sign):
    m = M(n); m.box(3.2, 1.0, 1.2, 0, 0, 0, '#2a2230', 'gloss', .02); m.box(3.4, .06, 1.5, 0, 1.0, .1, '#8a6238', 'wood', .01); [m.box(.07, 2.7, .07, x, 0, z, D, 'metal', .005) for x in (-1.6, 1.6) for z in (-.6, .9)]
    for i in range(8): x0 = -1.8 + i * .45; c = (c1, c2)[i % 2]; m.add([(x0, 2.5, 1.3), (x0 + .45, 2.5, 1.3), (x0 + .45, 2.95, -.7), (x0, 2.95, -.7)], [[0, 1, 2, 3], [3, 2, 1, 0]], c, 'fabric', False); m.add([(x0, 2.5, 1.3), (x0 + .45, 2.5, 1.3), (x0 + .45, 2.3, 1.32), (x0, 2.3, 1.32)], [[3, 2, 1, 0], [0, 1, 2, 3]], c, 'fabric', False)
    m.box(2.6, .55, .08, 0, 2.95, .9, D, 'gloss', .02); m.panel(2.5, .45, 0, 3.225, .945, sign, 'emit'); [m.sph(.13, -1.2 + i * .6, 2.15, 1.1, c1, 'emit', 10, (1, 1.2, 1)) for i in range(5)]; m.cyl(.2, .22, -.8, 1.06, -.1, STL, 'metal', 14, b=.02); m.cyl(.2, .22, -.3, 1.06, -.1, STL, 'metal', 14, b=.02); m.box(.6, .3, .4, .7, 1.06, 0, '#cfe6ea', 'glass', 0)
stall('stall_ramen', '#c81e2b', '#f3ead6', '#ff5a2a'); stall('stall_food', '#0f8a9a', '#f3ead6', CY)
m = M('kiosk'); m.box(2.6, 2.7, 2.0, 0, 0, 0, '#20252d', 'gloss', .04); m.box(2.9, .16, 2.4, 0, 2.7, .1, D, 'metal', .03); m.panel(2.2, 1.0, 0, 1.6, 1.01, '#fff0c8', 'emit'); m.box(2.4, .06, .4, 0, 1.0, 1.1, STL, 'metal', .01); m.box(2.4, .5, .06, 0, 2.95, .9, MG, 'emit', .01); [m.box(.16, .24, .02, -1 + i * .22, 1.12, 1.05, c, 'gloss', 0) for i, c in enumerate(['#c81e2b', '#f2c14e', '#2d8fe0', '#1f8a3a', '#ff9a1f', '#7a1fa8', '#e86a9a', '#0f8a9a', '#c81e2b', '#f2c14e'])]
m = M('container')
for (x, c) in ((0, '#ffffff'),):
    m.box(2.44, 2.6, 6.06, 0, 0, 0, c, 'tint', .03)
    for s in (-1, 1):
        for i in range(19): m.box(.05, 2.3, .16, s * 1.23, .15, -2.8 + i * .31, c, 'tint', .01)
    [m.box(.05, 2.4, .05, x_, .1, 3.05, STL, 'metal', .005) for x_ in (-.7, -.3, .3, .7)]
m = M('crane'); [m.box(.6, 26, .6, x, 0, z, YL, 'metal', .02) for x in (-5, 5) for z in (-3, 3)]; m.box(11, 1.2, .8, 0, 26, -3, YL, 'metal', .03); m.box(11, 1.2, .8, 0, 26, 3, YL, 'metal', .03); m.box(1.4, 1.6, 44, -2, 27.2, -8, YL, 'metal', .03); m.box(1.4, 1.6, 44, 2, 27.2, -8, YL, 'metal', .03); m.box(4.5, 2.6, 5, 0, 28, 6, '#d9dcdf', 'metal', .1); m.box(3, 1, 3, 0, 26, -20, D, 'metal', .05); [m.tube([(x, 26, -20), (x, 12, -20)], .05, D, 'metal', 4) for x in (-1, 1)]; m.sph(.35, 0, 31, 6, '#ff2020', 'emit', 8)
m = M('gas_canopy'); [m.box(.6, 5.2, .6, x, 0, 0, D, 'metal', .04) for x in (-6, 6)]; m.box(18, .8, 9, 0, 5.2, 0, '#20252d', 'metal', .06); m.box(18.1, .3, 9.1, 0, 5.45, 0, OR, 'emit', 0); [m.box(1.4, .03, 1.4, x, 5.18, z, '#eef6ff', 'emit', 0) for x in (-6, -2, 2, 6) for z in (-2.5, 2.5)]
m = M('totem'); m.box(1.7, 7, .4, 0, 0, 0, D, 'gloss', .05); [m.panel(1.5, 1.4, 0, 6.1, s * .205, OR, 'emit', (0, 0 if s > 0 else 180, 0)) for s in (-1, 1)]; [m.panel(1.3, .6, 0, 4.6 - i * .85, s * .205, c, 'emit', (0, 0 if s > 0 else 180, 0)) for s in (-1, 1) for i, c in enumerate((CY, '#36ff7a', YL))]
m = M('sign_stop'); m.tube([(0, 0, 0), (0, 2.8, 0)], .035, GRY, 'metal', 8); m.cyl(.36, .02, 0, 2.55, .04, '#c81e2b', 'gloss', 8, rot=(90, 22.5, 0)); m.box(.5, .09, .005, 0, 2.5, .065, '#f2f2f2', 'gloss', 0)
m = M('sign_speed'); m.tube([(0, 0, 0), (0, 2.8, 0)], .035, GRY, 'metal', 8); m.cyl(.34, .02, 0, 2.55, .04, '#f2f2f2', 'gloss', 24, rot=(90, 0, 0)); m.lathe([(0, 0)], '#000000') if 0 else m.tube([(.31 * math.cos(a), 2.55 + .31 * math.sin(a), .065) for a in [2 * math.pi * i / 24 for i in range(24)]], .022, '#c81e2b', 'gloss', 5, closed=True); m.box(.05, .24, .005, -.09, 2.43, .064, D, 'gloss', 0); m.box(.14, .05, .005, -.09, 2.52, .066, D, 'gloss', 0); m.tube([(.09 + .055 * math.cos(a), 2.55 + .11 * math.sin(a), .066) for a in [2 * math.pi * i / 12 for i in range(12)]], .02, D, 'gloss', 4, closed=True)
m = M('sign_parking'); m.tube([(0, 0, 0), (0, 2.9, 0)], .035, GRY, 'metal', 8); m.box(.6, .6, .03, 0, 2.3, .04, '#1a5fd0', 'emit', .02); m.box(.07, .4, .01, -.1, 2.4, .058, '#ffffff', 'emit', 0); m.tube([(-.08, 2.77, .06), (.06, 2.77, .06), (.12, 2.69, .06), (.06, 2.6, .06), (-.08, 2.6, .06)], .03, '#ffffff', 'emit', 4)
m = M('parasol_beach'); m.cyl(.03, 2.3, 0, 0, 0, '#f0eee9', 'wood', 8, rot=(8, 0, 0))
for i in range(8): a0, a1 = [2 * math.pi * k / 8 for k in (i, i + 1)]; m.add([(0, 2.45, .3), (1.5 * math.sin(a0), 2.0, .3 + 1.5 * math.cos(a0)), (1.5 * math.sin(a1), 2.0, .3 + 1.5 * math.cos(a1))], [[0, 1, 2], [2, 1, 0]], ('#ff4a1c', '#f3ead6', '#0f8a9a', '#f3ead6')[i % 4], 'fabric', False)
m = M('towel'); m.box(.9, .02, 1.9, 0, 0, 0, '#0f8a9a', 'fabric', .005); [m.box(.9, .004, .12, 0, .02, -.7 + i * .45, '#f3ead6', 'fabric', 0) for i in range(4)]
m = M('lifeguard'); [m.tube([(sx * .9, 0, sz * .9), (sx * .6, 2.2, sz * .6)], .06, '#d9c7a0', 'wood', 6) for sx in (-1, 1) for sz in (-1, 1)]; m.box(1.7, .1, 1.7, 0, 2.2, 0, '#d9c7a0', 'wood', .02); m.box(1.5, 1.5, 1.4, 0, 2.3, -.1, '#c81e2b', 'wood', .02); m.box(1.9, .1, 1.9, 0, 3.8, 0, '#f0eee9', 'wood', .02)
m = M('playground'); [m.tube([(s * 1.4, 0, z), (0, 2.4, 0)][::1] if 0 else [(s * 1.6, 0, z), (s * 1.6, 2.5, 0)], .05, c, 'gloss', 6) for s in (-1, 1) for z, c in ((-.9, OR), (.9, OR))]; m.tube([(-1.6, 2.5, 0), (1.6, 2.5, 0)], .05, CY, 'gloss', 8)
for x in (-.7, .7): [m.tube([(x + d, 2.5, 0), (x + d, .6, 0)], .012, GRY, 'metal', 4) for d in (-.2, .2)]; m.box(.5, .04, .22, x, .56, 0, D, 'rubber', .01)
m.box(.7, .08, 3.4, 4, 1.1, 0, YL, 'gloss', .02, r=(32, 0, 0)); [m.box(.05, 2.1, .05, 4 + s * .35, 0, -1.5, OR, 'gloss', .005) for s in (-1, 1)]; m.box(.8, .06, .9, 4, 2.05, -1.9, OR, 'gloss', .01); [m.box(.7, .05, .06, 4, .3 + i * .35, -2.35, OR, 'gloss', .005) for i in range(5)]
m = M('goal'); m.tube([(-2.4, 0, 0), (-2.4, 2.2, 0), (2.4, 2.2, 0), (2.4, 0, 0)], .05, '#f2f2f2', 'gloss', 8)
m = M('hoop'); m.tube([(0, 0, -.8), (0, 3.2, -.8), (0, 3.4, -.3)], .07, D, 'metal', 8); m.box(1.8, 1.05, .04, 0, 3.0, 0, '#f2f2f2', 'gloss', .01); m.tube([(.23 * math.cos(a), 3.05, .28 + .23 * math.sin(a)) for a in [2 * math.pi * i / 18 for i in range(18)]], .012, OR, 'gloss', 6, closed=True)
m = M('tent'); m.add([(-2, 0, 2), (2, 0, 2), (2, 0, -2), (-2, 0, -2), (0, 3.4, 0)], [[0, 1, 4], [1, 2, 4], [2, 3, 4], [3, 0, 4], [4, 1, 0], [4, 2, 1], [4, 3, 2], [4, 0, 3]], '#ff4a1c', 'fabric', False)
with m.at(0, 0, 0): [m.box(.06, 2.3, .06, sx * 1.95, 0, sz * 1.95, D, 'metal', .005) for sx in (-1, 1) for sz in (-1, 1)]
m = M('stage_event'); m.box(12, 1.2, 7, 0, 0, 0, D, 'matte', .03); m.box(12.02, .06, .04, 0, .9, 3.5, MG, 'emit', 0); [m.box(.4, 7, .4, x, 1.2, z, STL, 'metal', .02) for x in (-5.8, 5.8) for z in (-3.2, 3.2)]; m.box(12.4, .5, .5, 0, 8.2, 3.2, STL, 'metal', .02); m.box(12.4, .5, .5, 0, 8.2, -3.2, STL, 'metal', .02); m.panel(10, 5, 0, 5, -3.0, '#7a1fa8', 'emit'); [m.box(1.2, 2.6, 1, x, 1.2, 2.6, D, 'matte', .03) for x in (-4.8, 4.8)]; [m.cyl(.18, .4, -4.5 + i * 1.8, 7.8, 3.2, (MG, CY)[i % 2], 'emit', 10) for i in range(6)]
m = M('tractor'); m.box(.9, .7, 1.9, 0, .8, -.8, '#1f8a3a', 'gloss', .08, 2); m.box(1.3, 1.5, 1.3, 0, 1.0, .8, '#cfe6ea', 'glass', .05); m.box(1.4, .1, 1.45, 0, 2.5, .8, '#1f8a3a', 'gloss', .04); [m.cyl(.8, .4, s * .95, .8, .9, '#131416', 'rubber', 22, rot=(0, 0, 90), b=.08, base=False) for s in (-1, 1)]; [m.cyl(.42, .4, s * .95, .8, .9, YL, 'metal', 16, rot=(0, 0, 90), b=.02, base=False) for s in (-1, 1)]; [m.cyl(.45, .25, s * .7, .45, -1.3, '#131416', 'rubber', 18, rot=(0, 0, 90), b=.05, base=False) for s in (-1, 1)]; m.tube([(.3, 1.4, -1.2), (.3, 2.3, -1.2)], .05, D, 'metal', 8)
m = M('hay'); m.cyl(.75, 1.2, 0, .75, 0, '#c9a24a', 'fabric', 22, rot=(0, 0, 90), base=False, b=.04)
m = M('windmill'); m.tube([(0, 0, 0), (0, 40, 0)], [1.4, .7], '#e9e9e6', 'gloss', 16); m.cushion(2.2, 2.2, 5, 0, 39.4, 0, '#e9e9e6', 'gloss', .8); m.sph(1.1, 0, 40.5, 2.8, '#e9e9e6', 'gloss', 14)
m = M('windmill_rotor')
for i in range(3):
    with m.at(0, 0, 0, (0, 0, 120 * i)): m.loft([[(x, y, z) for x, z in ((-w, 0), (0, .15), (w * .6, 0), (0, -.1))] for y, w in ((.8, .5), (4, 1.1), (18, .25))], '#e9e9e6', 'gloss')
m = M('drone'); m.cushion(.5, .16, .5, 0, 0, 0, D, 'gloss', .8); [(m.tube([(0, .08, 0), (sx * .45, .12, sz * .45)], .02, D, 'metal', 6), m.cyl(.2, .012, sx * .45, .15, sz * .45, '#3a3e45', 'glass', 14)) for sx in (-1, 1) for sz in (-1, 1)]; m.sph(.05, 0, .03, .25, CY, 'emit', 8); m.box(.3, .2, .3, 0, -.2, 0, '#b88a55', 'matte', .01)
m = M('chest'); m.box(1.1, .55, .7, 0, 0, 0, '#5b6f8a', 'gloss', .04, 2)
export(OUT + 'street.glb')
# ---------------------------------------------------- naves (frente = -Z)
reset()
m = M('helicopter')
m.loft([[(w * math.sin(a), y + h * math.cos(a), z) for a in [2 * math.pi * i / 20 for i in range(20)]] for z, y, w, h in ((-3.0, 1.35, .12, .1), (-2.8, 1.4, .5, .42), (-2.2, 1.55, .85, .78), (-1.2, 1.7, 1.02, 1.0), (.2, 1.75, 1.02, 1.02), (1.2, 1.85, .8, .8), (2.0, 2.0, .42, .42), (3.6, 2.15, .24, .24), (6.2, 2.3, .14, .14))][::-1], '#ffffff', 'paint')
g = [[(w * math.sin(a), y + h * math.cos(a), z - .02) for a in [math.radians(-100 + 200 * i / 16) for i in range(17)]] for z, y, w, h in ((-2.93, 1.42, .30, .24), (-2.8, 1.42, .53, .45), (-2.2, 1.57, .88, .81), (-1.25, 1.72, 1.04, 1.02))]; m.loft(g[::-1], '#ffffff', 'glass', closed=False, caps=False)
for s in (-1, 1): m.box(.03, .75, 1.2, s * 1.02, 1.75, -.1, '#ffffff', 'glass', 0); m.tube([(s * 1.05, .1, -2.4), (s * 1.05, .02, -2.0), (s * 1.05, .02, 1.3), (s * 1.05, .1, 1.5)], .05, D, 'metal', 8); [m.tube([(s * 1.05, .03, z), (s * .7, 1.0, z)], .035, D, 'metal', 6) for z in (-1.4, .7)]; m.box(.04, .04, 5.0, s * .75, 1.2, .5, OR, 'emit', 0)
m.box(1.3, .5, 2.0, 0, 2.6, .2, D, 'gloss', .15, 2); m.tube([(0, 3.0, 0), (0, 3.45, 0)], .09, STL, 'metal', 10); m.box(.08, 1.3, .7, 0, 2.0, 6.2, '#ffffff', 'paint', .03, r=(-20, 0, 0)); m.box(1.7, .05, .4, 0, 2.3, 5.4, '#ffffff', 'paint', .02); m.sph(.06, 0, 3.3, 6.5, '#ff2020', 'emit', 6)
for s in (-1, 1): m.cushion(.5, .15, .5, s * .42, 1.0, -1.2, D, 'leather', .5); m.cushion(.5, .65, .12, s * .42, 1.1, -.92, D, 'leather', .5, (-8, 0, 0))
m.box(1.3, .35, .3, 0, 1.05, -2.05, D, 'matte', .08)
m = M('heli_rotor'); m.cyl(.25, .12, 0, 0, 0, D, 'metal', 14, b=.02)
for i in range(4):
    with m.at(r=(0, 90 * i, 0)): m.box(5.2, .025, .28, 2.7, .04, 0, '#23262d', 'metal', .008)
m = M('heli_tail'); [m.box(.03, 1.3, .1, 0, 0, 0, '#23262d', 'metal', .005, r=(a, 0, 0), base=False) for a in (0, 90)]
def hull(L, W, H, deck, n=16):
    r = []
    for i in range(n + 1):
        t = i / n; z = -L / 2 + L * t; w = W / 2 * min(1, (math.sin(min(t / .55, 1) * math.pi / 2)) ** .75) + .01; k = -H * (.25 + .75 * min(1, t / .3)); y = deck + .35 * (1 - min(t / .5, 1)) ** 2
        r.append([(-w, y, z), (-w * .82, k * .35, z), (0, k, z), (w * .82, k * .35, z), (w, y, z), (w * .9, y + .02, z), (w * .88, y - .22, z), (-w * .88, y - .22, z), (-w * .9, y + .02, z)])
    return r
m = M('speedboat'); m.loft(hull(7.2, 2.4, .7, .75), '#ffffff', 'paint'); m.recalc = True; m.box(2.0, .05, 4.6, 0, .48, 1.0, '#8a6238', 'wood', 0); m.loft([[(x * .95, .8 + (1 - abs(x)) * .1, -1.0 - .5 * (1 - x * x)) for x in (1, .5, 0, -.5, -1)], [(x * .85, 1.45, -.55 - .4 * (1 - x * x)) for x in (1, .5, 0, -.5, -1)]], '#ffffff', 'glass', closed=False, caps=False); m.box(1.9, .5, .4, 0, .5, -.7, D, 'gloss', .06); [(m.cushion(.6, .3, .6, x, .5, .2, '#f0eee9', 'leather', .5), m.cushion(.6, .55, .15, x, .7, .5, '#f0eee9', 'leather', .5)) for x in (-.5, .5)]; m.cushion(1.9, .4, .6, 0, .5, 2.4, '#f0eee9', 'leather', .4); m.cushion(.6, .9, .7, 0, .4, 3.6, D, 'gloss', .6); m.box(2.2, .03, .03, 0, .72, 3.2, CY, 'emit', 0)
m = M('yacht'); m.loft(hull(26, 6.4, 2.2, 2.2, 22), '#ffffff', 'paint'); m.recalc = True; m.box(5.6, .06, 21, 0, 2.0, 1.8, '#a87a48', 'wood', 0)
def cab(w, h, z0, z1, y, s=.8): m.loft([[(x * w / 2 * k, y + yy, z) for x in (1, -1) for _ in (0,)] for k, yy, z in ()], '#fff') if 0 else m.loft([[(-w / 2 * k, y + yy, z0 + dz), (w / 2 * k, y + yy, z0 + dz), (w / 2 * k, y + yy, z1), (-w / 2 * k, y + yy, z1)][::-1] for k, yy, dz in ((1, 0, 0), (1, h * .3, h * .3), (.94, h * .95, h * 1.3), (.96, h, h * 1.2))], '#ffffff', 'paint', smooth=False)
cab(4.9, 2.5, -5, 7, 2.2); cab(4.2, 2.2, -1.5, 6, 4.7)
for s in (-1, 1): m.box(.04, 1.0, 9.5, s * 2.42, 3.2, 1.9, '#0a0c10', 'glass', 0); m.box(.04, .9, 5.8, s * 2.06, 5.6, 2.6, '#0a0c10', 'glass', 0); m.box(.05, .05, 20, s * 3.05, 1.5, 2, CY, 'emit', 0); m.tube([(s * 2.9, 3.1, -8 + i * 2) for i in range(10)], .03, STL, 'chrome', 6); [m.tube([(s * 2.9, 2.2, -8 + i * 2), (s * 2.9, 3.1, -8 + i * 2)], .025, STL, 'chrome', 6) for i in range(10)]
m.loft([[(x * 2.2, 3.1, -4.2) for x in (1, -1)], [(x * 2.0, 4.45, -2.2) for x in (1, -1)]], '#0a0c10', 'glass', closed=False, caps=False); m.loft([[(x * 1.9, 5.45, -.8) for x in (1, -1)], [(x * 1.8, 6.6, .9) for x in (1, -1)]], '#0a0c10', 'glass', closed=False, caps=False)
[m.cushion(1.8, .4, .9, x, 2.25, 9, '#f0eee9', 'fabric', .4) for x in (-1.3, 1.3)]; m.box(1.2, .4, 1.2, 0, 2.2, 10.4, '#a87a48', 'wood', .02); m.tube([(0, 6.9, 3), (0, 9.5, 3.5)], .08, STL, 'metal', 6); m.sph(.35, 0, 7.4, 4, '#f0eee9', 'gloss', 12)
m = M('airliner'); L = 34; R_ = 1.95
m.loft([[(w * math.sin(a), 3.6 + y + w * math.cos(a), z) for a in [2 * math.pi * i / 22 for i in range(22)]] for z, y, w in ((-17, -.3, .1), (-16.4, -.25, .8), (-15, -.1, 1.45), (-13, 0, 1.9), (-9, 0, R_), (8, 0, R_), (13, .5, 1.4), (17, 1.0, .3))][::-1], '#f2f3f5', 'gloss')
for s in (-1, 1):
    m.loft([[(s * x, y + d, z + zz) for zz, d in ((-c / 2, 0), (0, .2 * c / 5), (c / 2, 0), (0, -.1))] for x, y, z, c in ((1.6, 2.7, 0, 6.5), (6, 3.0, 2.0, 4.0), (16, 3.9, 6.0, 1.6))][::s], '#d5d8dc', 'metal'); m.loft([[(s * x, y + d, z + zz) for zz, d in ((-c / 2, 0), (0, .1), (c / 2, 0), (0, -.08))] for x, y, z, c in ((.6, 5.0, 14.5, 3), (6, 5.4, 16.5, 1.3))][::s], '#d5d8dc', 'metal'); m.lathe([(.0, -.1), (.85, 0), (1.0, .5), (.95, 2.6), (.6, 3.6), (0, 3.6)], '#ff4a1c', 'gloss', 20) if 0 else None
    with m.at(s * 5.2, 1.75, -1.2, (90, 0, 0)): m.lathe([(0, .4), (.8, .3), (.95, 0), (1.05, .4), (1.0, 2.6), (.6, 3.8), (0, 3.8)], '#ff4a1c', 'gloss', 20)
    [m.box(.03, .34, .24, s * R_ * .985, 3.9, -12 + i * .62, '#10141a', 'gloss', .02) for i in range(34)]; m.box(.03, .35, 24, s * R_ * .97, 3.0, -1, OR, 'gloss', 0); m.sph(.15, s * 16, 3.95, 6, ('#ff2020', '#36ff7a')[s > 0], 'emit', 6)
m.loft([[(d, y, z + zz) for zz, d in ((-c / 2, 0), (0, .14), (c / 2, 0), (0, -.14))] for y, z, c in ((5.0, 13.5, 5), (10.5, 17.2, 2.2))], '#ff4a1c', 'gloss'); m.recalc = True
for x, z in ((0, -12.5), (-2.4, 1.5), (2.4, 1.5)): m.tube([(x, .5, z), (x, 2.4, z)], .12, STL, 'metal', 8); [m.cyl(.5, .3, x + d, .5, z, '#131416', 'rubber', 18, rot=(0, 0, 90), base=False, b=.05) for d in (-.3, .3)]
m = M('flyer_a'); m.loft([[(w * math.sin(a), h * math.cos(a) * .6, z) for a in [2 * math.pi * i / 10 for i in range(10)]] for z, w, h in ((-2.4, .3, .3), (-1.4, .95, .8), (.8, 1.05, 1.0), (2.3, .8, .7))][::-1], '#ffffff', 'traffic'); m.box(1.6, .06, .1, 0, 0, -2.35, '#ffffff', 'emit', 0); m.box(1.5, .08, .1, 0, .05, 2.3, '#ff2020', 'emit', 0); [m.cyl(.35, .12, sx * 1.0, -.45, z, CY, 'emit', 10) for sx in (-1, 1) for z in (-1.4, 1.4)]
m = M('flyer_b'); m.box(2.2, 1.6, 5.5, 0, -.8, 0, '#ffffff', 'traffic', .3, 2); m.box(1.8, .1, .1, 0, -.3, -2.75, '#ffffff', 'emit', 0); m.box(1.8, .12, .1, 0, -.2, 2.75, '#ff2020', 'emit', 0); m.box(2.25, .1, 5, 0, -.5, 0, MG, 'emit', 0)
m = M('monorail'); m.loft([[(x * w, y * h + 1.7, z) for x, y in ((-.8, -1), (-1, -.7), (-1, .55), (-.75, .95), (.75, .95), (1, .55), (1, -.7), (.8, -1))] for z, w, h in ((-9, .5, .6), (-8.4, 1.0, 1.1), (-6.5, 1.35, 1.6), (6.5, 1.35, 1.6), (8.4, 1.0, 1.1), (9, .5, .6))][::-1], '#e9edf2', 'paint', smooth=False); m.recalc = True
for s in (-1, 1): m.box(.03, .85, 12.6, s * 1.355, 1.7, 0, '#fff0c8', 'emit', 0); m.box(.04, .12, 13, s * 1.36, 1.1, 0, CY, 'emit', 0); [m.box(.05, .9, .2, s * 1.36, 1.68, -5.6 + i * 1.6, '#e9edf2', 'gloss', 0) for i in range(8)]
export(OUT + 'craft.glb')
