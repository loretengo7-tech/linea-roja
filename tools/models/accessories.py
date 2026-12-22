#!/usr/bin/env python3
"""Accesorios de personaje y objetos de mano -> assets/models/accessories.glb, items.glb"""
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/models/')
reset()
# Origen: punto medio entre los ojos, +Z hacia delante. Craneo: ~0.155 ancho, coronilla a +0.135, nuca en z=-0.19
def head_ring(y, k=1.0, zc=-.085, a=.083, b=.108, n=28):
    return [(a * k * math.sin(2 * math.pi * i / n), y, zc + b * k * math.cos(2 * math.pi * i / n)) for i in range(n)]
m = M('cap')
m.loft([head_ring(.035, 1.0), head_ring(.05, 1.03), head_ring(.085, 1.0), head_ring(.115, .84), head_ring(.137, .55), head_ring(.146, .18)], '#1c1f26', 'fabric')
v = []
for j in range(5):
    t = j / 4
    v.append([((-1 + 2 * i / 12) * .078 * (1 - .15 * t), .042 - .018 * t * t - .012 * abs(-1 + 2 * i / 12) ** 2, .012 + (.012 + .075 * t) * math.sqrt(max(1 - ((-1 + 2 * i / 12) * .92) ** 2, 0))) for i in range(13)])
m.loft(v, '#ff4a1c', 'fabric', closed=False, caps=False)
m.loft([[(p[0], p[1] - .003, p[2]) for p in r][::-1] for r in v], '#14161b', 'fabric', closed=False, caps=False)
m = M('beanie')
m.loft([head_ring(.03, 1.05), head_ring(.032, 1.10), head_ring(.065, 1.10), head_ring(.067, 1.04), head_ring(.11, .93), head_ring(.142, .6), head_ring(.155, .2)], '#a33b2a', 'fabric')
def frame(w, h, e, z=.018):
    return [(w * math.copysign(abs(math.cos(a)) ** e, math.cos(a)), h * math.copysign(abs(math.sin(a)) ** e, math.sin(a)), z - .010 * abs(math.cos(a))) for a in [2 * math.pi * i / 20 for i in range(20)]]
m = M('glasses')
for s in (-1, 1):
    f = [(p[0] + s * .033, p[1] - .004, p[2] + .012) for p in frame(.0255, .019, .75)]
    m.tube(f, .0017, '#15161a', 'gloss', 6, closed=True)
    m.add(f, [list(range(20))], '#0c0f14', 'glass')
    m.tube([(s * .058, .003, .022), (s * .072, .002, -.01), (s * .078, -.002, -.085), (s * .077, -.018, -.1)], .0017, '#15161a', 'gloss', 5)
m.tube([(-.009, .002, .031), (0, .005, .033), (.009, .002, .031)], .0016, '#15161a', 'gloss', 5)
m = M('visor')
arc = [(.078 * math.sin(a), .034 * math.cos(a) + .001) for a in [math.radians(-95 + 190 * i / 20) for i in range(21)]]
m.loft([[(x, y0, z + dz) for x, z in arc] for y0, dz in ((-.021, -.004), (-.016, .002), (.012, .003), (.018, -.002))], '#061018', 'glass', closed=False, caps=False)
m.tube([(x, .0195, z) for x, z in arc], .0022, '#00e5ff', 'emit', 6)
m.tube([(x, -.0215, z - .003) for x, z in arc], .0018, '#ff2fd0', 'emit', 6)
for s in (-1, 1):
    m.box(.007, .026, .085, s * .08, -.012, -.05, '#1a1d24', 'gloss', .003)
m = M('headphones')
m.tube([(.092 * math.cos(a), .125 * math.sin(a) + .02, -.075) for a in [math.pi * i / 14 for i in range(15)]], .006, '#1b1d22', 'gloss', 8)
for s in (-1, 1):
    m.cyl(.034, .026, s * .078, -.01, -.075, '#23262d', 'gloss', 20, b=.007, rot=(0, 0, 90), base=False)
    m.cyl(.022, .004, s * .0925, -.01, -.075, '#00e5ff', 'emit', 18, rot=(0, 0, 90), base=False)
m = M('backpack')
m.cushion(.30, .40, .13, 0, -.27, -.185, '#2b3036', 'fabric', .6)
m.cushion(.24, .19, .07, 0, -.24, -.265, '#373d45', 'fabric', .6)
m.box(.20, .012, .012, 0, -.02, -.262, '#ff4a1c', 'emit', .004)
for s in (-1, 1):
    m.tube([(s * .10, .10, -.14), (s * .125, .135, -.03), (s * .13, .06, .115), (s * .14, -.10, .125), (s * .15, -.2, -.02), (s * .13, -.22, -.13)], .013, '#23272d', 'fabric', 6)
m = M('watch')
m.tube([(.029 * math.cos(a), 0, .023 * math.sin(a)) for a in [2 * math.pi * i / 20 for i in range(20)]], .0055, '#17181c', 'rubber', 6, closed=True)
m.box(.012, .032, .032, .031, 0, 0, '#c8ccd2', 'metal', .004, base=False)
m.panel(.026, .026, .0375, 0, 0, '#08323a', 'emit', (0, 90, 0))
m = M('bun')
m.sph(.045, 0, .085, -.185, '#ffffff', 'tint', 16, (1, .95, .9))
m.tube([(.03 * math.cos(a), .07 + .02 * math.sin(a), -.165 + .02 * math.sin(a)) for a in [2 * math.pi * i / 12 for i in range(12)]], .007, '#ff4a1c', 'fabric', 6, closed=True)
m = M('ponytail')
m.tube([(0, .06, -.175), (0, .055, -.215), (.004, .01, -.245), (.008, -.07, -.25), (.006, -.16, -.24), (.004, -.23, -.235), (0, -.27, -.232)], [.016, .026, .036, .036, .029, .017, .003], '#ffffff', 'tint', 12)
export(OUT + 'accessories.glb')

# ---- objetos de mano y productos (origen = donde se agarra)
def can(n, c1, c2):
    m = M(n); m.lathe([(0, -.06), (.026, -.06), (.032, -.052), (.032, .05), (.026, .06), (0, .058)], c1, 'metal', 20); m.lathe([(.0325, -.02), (.0325, .025)], c2, 'gloss', 20)
def bottle(n, c, liquid, role='glass'):
    m = M(n); m.lathe([(0, -.1), (.03, -.1), (.033, -.09), (.033, .04), (.013, .085), (.013, .1), (0, .1)], liquid, role, 18); m.lathe([(.034, -.05), (.034, .02)], c, 'gloss', 18); m.cyl(.015, .018, 0, .098, 0, c, 'gloss', 14)
can('can_cola', '#b8bcc2', '#c81e2b'); can('can_energy', '#1a1c22', '#36ff7a'); can('can_juice', '#e9e4d8', '#ff9a1f')
bottle('water', '#2d8fe0', '#bfe4f5'); bottle('beer', '#d9a520', '#4a2608', 'gloss'); bottle('milk', '#2760c4', '#f5f4ee', 'gloss'); bottle('wine', '#7b1530', '#10160f', 'gloss')
m = M('burger')
m.lathe([(0, -.035), (.05, -.035), (.055, -.022), (.052, -.012), (0, -.012)], '#c98a42', 'matte', 22); m.lathe([(0, -.012), (.056, -.012), (.057, .003), (0, .003)], '#4a2413', 'matte', 22)
m.box(.1, .004, .1, 0, .002, 0, '#f4b322', 'gloss', .001, r=(0, 20, 0)); m.lathe([(.03, .006), (.063, .004), (.059, .013), (0, .013)], '#5da130', 'matte', 26)
m.lathe([(0, .013), (.055, .013), (.057, .024), (.045, .045), (.02, .055), (0, .056)], '#d1914a', 'matte', 22)
for i in range(16): a = i * 2.4; r = .009 * math.sqrt(i + 1); m.sph(.0025, r * math.cos(a), .055 - r * r * 6, r * math.sin(a), '#f1e2bd', n=6)
m = M('sandwich')
for y, c in ((-.03, '#e2b878'), (-.012, '#c5503f'), (-.004, '#f0c23c'), (.004, '#69a83c'), (.014, '#e2b878')):
    m.add([(-.06, y, .04), (.06, y, .04), (0, y, -.05), (-.06, y + .016, .04), (.06, y + .016, .04), (0, y + .016, -.05)], [[0, 2, 1], [3, 4, 5], [0, 1, 4, 3], [1, 2, 5, 4], [2, 0, 3, 5]], c, 'matte', False)
m = M('cup'); m.lathe([(0, -.05), (.028, -.05), (.037, .05), (.038, .052), (0, .052)], '#f2efe8', 'matte', 20); m.lathe([(.031, -.025), (.0355, .02)], '#ff4a1c', 'gloss', 20); m.lathe([(0, .06), (.035, .06), (.039, .05)][::-1], '#1b1c20', 'gloss', 20)
m = M('noodles'); m.lathe([(0, -.045), (.04, -.045), (.062, .035), (.058, .035), (.05, .015), (0, .018)], '#c81e2b', 'gloss', 22); m.lathe([(0, .026), (.03, .024), (.055, .018)][::-1], '#e8c56a', 'matte', 22)
for s in (0, 1): m.tube([(.0 + .01 * s, .02, 0), (.07 + .01 * s, .13, .02)], .0025, '#5a2d14', 'wood', 5)
m = M('pizza'); m.lathe([(0, .0), (.14, 0), (.15, .008), (.147, .016), (.135, .01), (0, .01)], '#d79a4c', 'matte', 28); m.lathe([(0, .013), (.134, .011)][::-1], '#e8ad35', 'matte', 28)
for i in range(11): a = i * 2.4; r = .035 * math.sqrt(i + .3); m.cyl(.016, .003, r * math.cos(a), .012, r * math.sin(a), '#a52a1c', 'gloss', 10)
m = M('plate'); m.lathe([(0, 0), (.07, 0), (.12, .015), (.12, .019), (.07, .006), (0, .006)], '#f1f0ec', 'gloss', 28)
m = M('meal'); m.lathe([(0, 0), (.07, 0), (.12, .015), (.12, .019), (.07, .006), (0, .006)], '#23262d', 'gloss', 28); m.sph(.05, -.02, .008, 0, '#e8c56a', s=(1, .5, 1)); m.sph(.035, .045, .01, .02, '#7a3b1c', s=(1.2, .5, .8)); m.sph(.03, .03, .01, -.04, '#4f9a35', s=(1, .6, 1))
m = M('parcel'); m.box(.34, .26, .28, 0, -.13, .12, '#b88a55', 'matte', .004); m.box(.05, .262, .282, 0, -.131, .12, '#d8c39a', 'gloss', .001); m.box(.09, .002, .06, .1, .13, .16, '#f2f2f2', 'matte', 0)
m = M('bag'); m.box(.26, .3, .14, 0, -.36, 0, '#c9a06a', 'matte', .004)
for i, c in enumerate(('#5da130', '#d04a2a', '#e8c56a')): m.sph(.045, -.07 + .07 * i, -.05, .0, c)
m = M('wrench'); m.box(.018, .2, .007, 0, -.02, 0, '#c4c8ce', 'metal', .003); m.lathe([(.012, -.005), (.024, -.005), (.024, .005), (.012, .005)], '#c4c8ce', 'metal', 14, 300, 0, .19, 0)
m = M('jerrycan'); m.box(.26, .32, .14, 0, -.36, 0, '#b3201c', 'gloss', .03, 2); m.tube([(-.08, -.05, 0), (-.08, 0, 0), (.06, 0, 0), (.06, -.05, 0)], .012, '#b3201c', 'gloss', 8); m.cyl(.025, .06, .1, -.05, 0, '#1a1a1c', 'gloss', 12, rot=(0, 0, -25))
m = M('nozzle'); m.box(.035, .11, .05, 0, -.07, 0, '#1a1c20', 'gloss', .01); m.tube([(0, .03, .0), (0, .05, .08), (0, .03, .2)], .011, '#c4c8ce', 'metal', 8); m.box(.04, .05, .1, 0, .02, .02, '#ff4a1c', 'gloss', .01)
m = M('phone'); m.box(.072, .15, .008, 0, 0, 0, '#101114', 'gloss', .006, 2, base=False); m.panel(.066, .142, 0, 0, .0045, '#1f6fae', 'emit')
m = M('tray'); m.lathe([(0, 0), (.17, 0), (.18, .015), (.175, .015), (.168, .005), (0, .005)], '#2a2d33', 'gloss', 28); m.lathe([(0, .005), (.03, .005), (.034, .09)], '#d9eef5', 'glass', 14, x=.06); m.sph(.05, -.05, .02, .02, '#c98a42', s=(1, .6, 1))
m = M('pets_food'); m.box(.2, .32, .1, 0, -.3, 0, '#c8791f', 'gloss', .02); m.box(.16, .12, .102, 0, -.2, 0, '#f3ead6', 'matte', .005)
m = M('ball'); m.sph(.05, 0, 0, 0, '#c9e34a', 'fabric', 18)
m = M('box_shoes'); m.box(.33, .12, .2, 0, 0, 0, '#1b1d24', 'matte', .004); m.box(.335, .03, .205, 0, .1, 0, '#ff4a1c', 'matte', .003)
m = M('medkit'); m.box(.26, .18, .1, 0, -.18, 0, '#f0f0ee', 'gloss', .02, 2); m.box(.1, .03, .102, 0, -.105, 0, '#d2202a', 'gloss', 0); m.box(.03, .1, .102, 0, -.14, 0, '#d2202a', 'gloss', 0)
m = M('tool'); m.cyl(.018, .11, 0, -.05, 0, '#ff4a1c', 'rubber', 12, b=.004); m.cyl(.004, .14, 0, .06, 0, '#c4c8ce', 'metal', 8)
m = M('book'); m.box(.15, .21, .025, 0, 0, 0, '#27416e', 'matte', .003); m.box(.146, .2, .019, .004, .005, 0, '#efe9da', 'matte', 0)
m = M('fruit'); m.sph(.04, 0, 0, 0, '#c8281e', 'gloss', 14, (1, .92, 1)); m.tube([(0, .03, 0), (.004, .055, 0)], .003, '#4a2f14', 'wood', 5)
export(OUT + 'items.glb')
