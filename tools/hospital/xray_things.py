#!/usr/bin/env python3
"""Writes data/hospital/xray_things.json: the outsides of what can be X-rayed.

Each is written in boxes like a prop, in meters, standing on its underside and facing +Z.
Their insides are in xray_objects.py. Run this after changing it; nothing else is needed.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "floors"))
from hospital_kit import *

WALNUT, PINE, RED, PLUSH = "#5a3420 r0.4", "#b98f58 r0.6", "#8c2018 r0.35", "#a8743c r0.95"
GOLD, TIN = "#c79a48 r0.28 m0.9", "#c4c8c8 r0.25 m0.9"
SIDE = [0, 0, 90]
things = {}


def thing(name, title, size, boxes, words=(), lies=True):
    things[name] = {"title": title, "size": size, "boxes": boxes, **({"words": list(words)} if words else {})}


def word(text, high, x, y, z, color="2a2420", font="sign", turn=(0, 0, 0)):
    return {"text": text, "height": high, "at": [x, y, z], "color": color, "font": font, "turn": list(turn)}


def ringed(r, tube_, x, y, z, mat, n=24, a0=0, a1=360, flat=True):
    pts = [[r * math.cos(math.radians(a0 + (a1 - a0) * i / n)), r * math.sin(math.radians(a0 + (a1 - a0) * i / n)), 0] for i in range(n + 1)]
    low = min(p[1] for p in pts)
    return tube([[p[0], p[1] - low, p[2]] for p in pts], tube_, mat, x, y + low, z, 6)


# Alarm clock
thing("clock", "Alarm clock", [.15, .21, .09], [
    cyl(.122, .062, 0, .046, 0, COBALT, turn=FLAT), cyl(.128, .010, 0, .072, .031, TIN, turn=FLAT), cyl(.110, .004, 0, .075, .036, "#f3edda r0.5", turn=FLAT), cyl(.128, .008, 0, .073, -.031, TIN, turn=FLAT),
    *[b(.003, .010, .001, .046 * math.sin(math.radians(a)), .072 + .046 * math.cos(math.radians(a)), .0385, IRON, turn=[0, 0, -a]) for a in range(0, 360, 30)],
    b(.005, .034, .001, -.0135, .068, .0395, IRON, turn=[0, 0, 62]), b(.004, .042, .001, .017, .043, .0395, IRON, turn=[0, 0, 128]), cyl(.009, .003, 0, .0755, .041, TIN, turn=FLAT),
    *[lathe([[.021, 0], [.0205, .004], [.0165, .010], [.008, .014], [0, .015]], sx * .037, .135, 0, TIN, turn=[0, 0, -sx * 32]) for sx in (-1, 1)], *[cyl(.004, .03, sx * .031, .122, 0, TIN, turn=[0, 0, -sx * 32]) for sx in (-1, 1)],
    *[sph(.007, .007, .007, sx * .0455, .150, 0, TIN, 8) for sx in (-1, 1)], tube([[0, 0, 0], [0, .012, 0], [.007, .022, 0]], .0014, TIN, 0, .137, 0), sph(.010, .008, .008, .007, .157, 0, TIN, 8),
    ringed(.015, .0018, 0, .177, 0, TIN), *[lathe([[.003, 0], [.005, .004], [.005, .010], [.0035, .024], [0, .024]], sx * .033, 0, 0, TIN, turn=[0, 0, sx * 20]) for sx in (-1, 1)],
], [word("QUIET", .008, 0, .098, .0392, font="serif_bold")])
# Locked box
thing("box", "Locked box", [.24, .165, .16], [
    b(.235, .108, .155, 0, .005, 0, WALNUT, .006), b(.24, .045, .16, 0, .116, 0, WALNUT, .008), b(.236, .003, .156, 0, .113, 0, IRON),
    *[b(.034, .034, .002, sx * .101, y, .0785, GOLD, .001) for sx in (-1, 1) for y in (.008, .124)], *[b(.03, .003, .16, sx * .07, .1605, 0, GOLD, .001) for sx in (-1, 1)],
    b(.034, .044, .004, 0, .088, .0795, GOLD, .002), cyl(.007, .003, 0, .1035, .0825, IRON, turn=FLAT), b(.003, .012, .003, 0, .092, .0815, IRON), *[cyl(.014, .006, sx * .10, 0, z, IRON) for sx in (-1, 1) for z in (-.06, .06)],
    b(.05, .004, .012, 0, .163, 0, GOLD, .002)])
# Teddy bear
bear = [sph(.125, .145, .11, 0, .035, 0, PLUSH, 18), sph(.11, .10, .095, 0, .16, 0, PLUSH, 18), sph(.045, .036, .04, 0, .182, .04, "#c89858 r0.95", 14), sph(.014, .010, .010, 0, .203, .056, IRON, 8),
        *[q for sx in (-1, 1) for q in (sph(.042, .042, .022, sx * .044, .235, 0, PLUSH, 12), sph(.026, .026, .012, sx * .044, .243, .008, "#c89858 r0.95", 10), sph(.045, .095, .045, sx * .074, .085, .008, PLUSH, 14) | {"turn": [0, 0, sx * 36]}, sph(.055, .06, .10, sx * .05, .0, .045, PLUSH, 14), sph(.042, .044, .012, sx * .053, .008, .091, "#c89858 r0.95", 10), sph(.009, .009, .006, sx * .02, .211, .043, IRON, 8))],
        b(.05, .02, .016, 0, .150, .044, COBALT, .006), b(.016, .02, .02, 0, .150, .047, "#0f2260 r0.3", .005), *[b(.007, .0012, .001, .018, .075 + i * .008, .0545 - abs(i - 3) * .0009, IRON) for i in range(6)]]
thing("bear", "Teddy bear", [.2, .275, .16], bear)
# Violin case
def outline(k): return [[x * k, z * k] for x, z in ((-.085, 0), (.085, 0), (.125, .03), (.135, .12), (.11, .24), (.095, .32), (.07, .56), (.05, .60), (-.05, .60), (-.07, .56), (-.095, .32), (-.11, .24), (-.135, .12), (-.125, .03))]
thing("violin", "Violin case", [.27, .6, .1], [prism(outline(1), .078, 0, 0, 0, "#2c1712 r0.55"), prism([[p[0] * 1.02, p[1] * 1.005] for p in outline(1)], .008, 0, 0, .004, "#6a4a28 r0.5"),
    *[b(.012, .024, .02, sx * x, y, .012, GOLD, .003) for sx in (-1, 1) for x, y in ((.128, .13), (.088, .36))], tube([[.128, .17, 0], [.15, .18, 0], [.15, .24, 0], [.106, .27, 0]], .006, "#1c0f0b r0.5", 0, 0, .02),
    b(.06, .036, .001, 0, .30, .0392, PAPER)], [word("NOT AN\nACCORDION", .010, 0, .318, .0402, font="typed")])
# Loaf
thing("loaf", "Loaf of bread", [.25, .1, .12], [sph(.25, .10, .115, 0, -.004, 0, "#b8742c r0.85", 24), sph(.235, .09, .105, 0, .009, 0, "#d2944a r0.85", 24), b(.19, .006, .08, 0, 0, 0, "#c08038 r0.9", .003),
    *[b(.008, .006, .072, -.072 + i * .036, .0965 - abs(i - 2) * .0055 - .006, 0, "#ecd09a r0.9", .003, [0, 18, (2 - i) * 7]) for i in range(5)]])
# Music box
thing("musicbox", "Music box", [.17, .19, .09], [b(.15, .004, .075, 0, .008, 0, GOLD), b(.15, .085, .078, 0, .012, 0, "#6d1f1a r0.25", .004), b(.158, .012, .084, 0, .098, 0, "#6d1f1a r0.25", .004), b(.13, .06, .001, 0, .024, .0392, "#8c2f22 r0.25"), *[sph(.012, .012, .012, sx * .066, 0, z, GOLD, 8) for sx in (-1, 1) for z in (-.03, .03)],
    ringed(.02, .0014, 0, .036, .0398, GOLD), b(.05, .003, .05, 0, .11, 0, GOLD), cyl(.002, .02, 0, .113, 0, TIN), lathe([[.021, 0], [.019, .003], [.008, .009], [.004, .012], [.0055, .02], [.004, .028], [0, .03]], 0, .131, 0, "#f3dfe0 r0.6"), sph(.010, .012, .010, 0, .158, 0, "#ecc6a4 r0.6", 10), sph(.006, .006, .006, 0, .168, -.001, IRON, 8),
    *[tube([[0, 0, 0], [sx * .012, .009, 0], [sx * .008, .021, 0], [0, .029, 0]], .0014, "#ecc6a4 r0.6", 0, .15, 0) for sx in (-1, 1)],
    cyl(.004, .02, -.085, .042, 0, GOLD, turn=SIDE), b(.012, .034, .003, -.098, .035, 0, GOLD, .001)])
# Ship in a bottle
bottle = [[.0, 0], [.044, 0], [.051, .008], [.0525, .02], [.0525, .137], [.047, .165], [.030, .185], [.0175, .2], [.015, .21], [.0145, .238], [.0185, .24], [.0185, .249], [.012, .25], [0, .25]]
ship = [lathe(bottle, -.125, .067, 0, "#d8ecf0 r0.05 a0.22", 28, turn=[0, 0, -90]) | {"at": [0, -.058, 0]}, cyl(.022, .028, .131, .053, 0, "#b08a58 r0.9", turn=SIDE),
        b(.15, .012, .058, -.03, .034, 0, "#1d3f78 r0.25", .005), prism([[-.04, .012], [-.034, .002], [.016, 0], [.028, .008], [.034, .021], [-.04, .019]], .017, -.018, .040, 0, WALNUT),
        *[q for x, h in ((-.045, .036), (-.022, .045), (.001, .037)) for q in (cyl(.0014, h, x, .056, 0, PINE), b(.022, .011, .001, x, .06, .001, LINEN), b(.017, .010, .001, x, .073, .001, LINEN))], tube([[.0, 0, 0], [.02, .009, 0]], .0009, PINE, .012, .058, 0),
        b(.16, .009, .06, -.01, 0, 0, WALNUT, .003), *[b(.012, .014, .05, x, .008, 0, WALNUT, .003) for x in (-.07, .04)]]
thing("ship", "Ship in a bottle", [.27, .125, .105], ship)
# Suitcase
thing("suitcase", "Suitcase", [.46, .36, .15], [b(.45, .325, .14, 0, 0, 0, "#7a4a28 r0.6", .02), b(.454, .329, .006, 0, -.002, 0, "#4a2a16 r0.5", .003), *[b(.05, .05, .144, sx * .202, y, 0, "#4a2a16 r0.5", .016) for sx in (-1, 1) for y in (-.002, .277)],
    *[b(.03, .036, .006, sx * .13, .29, .071, GOLD, .002) for sx in (-1, 1)], tube([[-.055, 0, 0], [-.05, .022, 0], [0, .03, 0], [.05, .022, 0], [.055, 0, 0]], .008, "#4a2a16 r0.5", 0, .325, 0), *[b(.018, .012, .02, sx * .055, .32, 0, GOLD, .003) for sx in (-1, 1)],
    b(.09, .06, .001, -.11, .19, .0705, COBALT, turn=[0, 0, 8]), cyl(.075, .001, .1, .12, .0705, RED, turn=FLAT), b(.11, .045, .001, -.05, .06, .0705, "#c89a38 r0.6", turn=[0, 0, -5])],
    [word("39", .028, -.11, .22, .0722, "ece9de", "bold", (0, 0, 8)), word("GRAND\nHOTEL", .016, .1, .12, .0722, "ece9de", "deco"), word("VIA NOWHERE", .012, -.05, .083, .0722, "2a2420", "sign", (0, 0, -5))])
# Radio
arch = [[-.115, 0], [.115, 0], [.115, .20]] + [[.115 * math.cos(a), .20 + .12 * math.sin(a)] for a in [math.pi * i / 16 for i in range(1, 16)]] + [[-.115, .20]]
thing("radio", "Radio", [.25, .33, .17], [prism(arch, .15, 0, .008, 0, WALNUT), b(.25, .014, .17, 0, 0, 0, "#3a2014 r0.4", .004), prism([[p[0] * .88, p[1] * .93 + .01] for p in arch], .003, 0, .008, .0755, "#7a4a28 r0.35"),
    cyl(.145, .002, 0, .217 - .001, .0775, "#c8a468 r0.9", turn=FLAT), *[b(.006, .15, .004, x, .143, .0785, WALNUT) for x in (-.045, 0, .045)], b(.15, .006, .004, 0, .215, .0785, WALNUT), b(.09, .034, .003, 0, .083, .0775, "#f2d890 r0.4 g0.5", .001),
    b(.001, .03, .001, .014, .085, .0795, RED), *[cyl(.032, .016, sx * .073, .038, .084, IRON, turn=FLAT) for sx in (-1, 1)], cyl(.018, .012, 0, .042, .082, IRON, turn=FLAT)], [word("PARIS  OSLO  UPSTAIRS", .0052, 0, .107, .0795, font="sign"), word("55 70 90 120 160", .006, 0, .094, .0795, font="sign")])
# Pineapple
eyes = []
for i in range(84):
    t = -1.18 + 2.36 * (i + .5) / 84
    a = i * 2.39996
    eyes.append(sph(.0165, .0165, .0165, .054 * math.cos(t) * math.sin(a), .078 + .071 * math.sin(t) - .008, .054 * math.cos(t) * math.cos(a), ["#b8801c r0.7", "#a06a18 r0.7", "#c8942c r0.7"][i % 3], 6))
leaves = [prism([[-.008, 0], [.008, 0], [.006, .05], [0, .095 - i * .0015]], .0018, .012 * math.sin(i * 2.4), .142, .012 * math.cos(i * 2.4), ["#3f6a34 r0.6", "#55803c r0.6", "#2f5530 r0.6"][i % 3], turn=[18 + (i % 4) * 9, math.degrees(i * 2.4), 0]) for i in range(20)]
thing("pineapple", "Pineapple", [.13, .24, .13], [sph(.112, .148, .112, 0, .004, 0, "#8a5a14 r0.8", 18), *eyes, *leaves])
# Doll's house
roof = [[-.118, 0], [.118, 0], [0, .115]]
house = [b(.21, .155, .13, 0, .008, 0, "#e8dcc0 r0.7"), b(.24, .008, .16, 0, 0, 0, "#4a6a3a r0.9", .002), prism(roof, .15, 0, .162, 0, COBALT), prism([[p[0] * .84, p[1] * .84] for p in roof], .134, 0, .163, .009, "#e8dcc0 r0.7"), b(.026, .05, .03, .062, .205, -.02, RED), b(.212, .003, .132, 0, .086, 0, "#8a6a48 r0.6"),
         *[q for x in (-.062, .062) for y in (.028, .108) for q in (b(.036, .042, .002, x, y, .0655, "#ece9de r0.5"), b(.03, .036, .002, x, y + .003, .0665, "#f6cf80 r0.4 g0.7"), b(.002, .036, .002, x, y + .003, .0675, "#ece9de r0.5"), b(.03, .002, .002, x, y + .02, .0675, "#ece9de r0.5"))],
         b(.03, .058, .003, 0, .008, .0655, RED), sph(.004, .004, .004, .01, .034, .068, GOLD, 6), b(.05, .003, .016, 0, .068, .073, COBALT), cyl(.022, .002, 0, .196, .0765, "#f6cf80 r0.4 g0.7", turn=FLAT)]
thing("dollhouse", "Doll's house", [.24, .28, .16], house)
# The tower
def block(w, y0, y1): return [b(w, y1 - y0, w, 0, y0, 0, GOLD, .001), *[b(w + .0012, .0012, w + .0012, 0, y0 + .004 + i * .0052, 0, "#7a5a24 r0.4 m0.8") for i in range(int((y1 - y0) / .0052))], *[b(.0016, y1 - y0, w + .0022, -w / 2 + w * (i + .5) / 6, y0, 0, "#d8b060 r0.25 m0.9") for i in range(6)], *[b(w + .0022, y1 - y0, .0016, 0, y0, -w / 2 + w * (i + .5) / 6, "#d8b060 r0.25 m0.9") for i in range(6)]]
thing("tower", "Brass model of this tower", [.1, .27, .1], [b(.095, .012, .095, 0, 0, 0, WALNUT, .003), b(.084, .008, .084, 0, .012, 0, IRON, .002), *block(.054, .02, .042), *block(.042, .042, .122), *block(.032, .122, .182), *block(.02, .182, .208), cyl(.0024, .036, 0, .208, 0, GOLD), sph(.004, .004, .004, 0, .243, 0, GOLD, 8), b(.036, .008, .001, 0, .0035, .0477, GOLD)],
      [word("39 OF 81", .006, 0, .0078, .0486)])

# What is in the ten boxes. These lie on their backs, about 8 cm high.
thing("watch", "Pocket watch", [.05, .075, .012], [cyl(.05, .010, 0, .020, 0, GOLD, turn=FLAT), cyl(.044, .003, 0, .0235, .0055, "#f3edda r0.4", turn=FLAT), *[b(.0014, .004, .0006, .0185 * math.sin(math.radians(a)), .023 + .0185 * math.cos(math.radians(a)), .0072, IRON, turn=[0, 0, -a]) for a in range(0, 360, 30)], b(.0014, .017, .0006, -.0055, .0235, .0076, IRON, turn=[0, 0, 40]), b(.0018, .012, .0006, .0042, .023, .0076, IRON, turn=[0, 0, -45]), cyl(.007, .007, 0, .050, 0, GOLD), ringed(.008, .0012, 0, .064, 0, GOLD),
    tube([[0, .035, 0], [.012, .045, 0], [.028, .04, 0], [.034, .02, 0], [.03, 0, 0]], .0014, GOLD, 0, .028, 0)])
thing("bulb", "Light bulb", [.06, .1, .06], [lathe([[0, 0], [.0125, .002], [.013, .022], [.018, .034], [.028, .052], [.0315, .068], [.028, .084], [.017, .097], [0, .1]], 0, 0, 0, "#e8f0f4 r0.05 a0.3", 24), lathe([[0, 0], [.006, 0], [.0125, .004], [.0132, .008], [.0125, .010], [.0132, .013], [.0125, .015], [.0132, .018], [.013, .024], [0, .024]], 0, 0, 0, TIN), cyl(.012, .026, 0, .024, 0, "#e8f0f4 r0.1 a0.5"), *[tube([[0, 0, 0], [sx * .012, .026, 0]], .0006, TIN, sx * .002, .048, 0) for sx in (-1, 1)], tube([[-.014, 0, 0], [-.005, .002, 0], [.005, 0, 0], [.014, .002, 0]], .0008, "#ffc060 g2.5", 0, .074, 0)])
def key(x, y, lean, k, mat):
    r = math.radians(lean)
    def at(u, v): return [x + (u * math.cos(r) - v * math.sin(r)) * k, y + (u * math.sin(r) + v * math.cos(r)) * k]
    c, e = at(0, -.007), at(0, -.032)
    o = [ringed(.007 * k, .0015 * k, c[0], c[1], 0, mat, 14)]
    m = at(0, -.028)
    o.append(b(.003 * k, .032 * k, .003 * k, m[0], m[1] - .016 * k, 0, mat, turn=[0, 0, lean]))
    for q in (-.036, -.041):
        t = at(.004, q)
        o.append(b(.007 * k, .003 * k, .0018 * k, t[0], t[1] - .0015 * k, 0, mat, turn=[0, 0, lean]))
    return o
thing("keys", "Bunch of keys", [.08, .08, .01], [ringed(.015, .0014, 0, .064, 0, TIN), *key(-.008, .054, -28, .9, TIN), *key(0, .05, 2, 1.05, GOLD), *key(.009, .053, 32, .85, TIN), cyl(.018, .0016, .02, .068, 0, GOLD, turn=FLAT)], [word("39", .009, .02, .069, .0012)])
thing("glasses", "Dr. Farrow's glasses", [.115, .05, .03], [*[q for sx in (-1, 1) for q in (ringed(.0205, .0014, sx * .029, .022, .008, GOLD), cyl(.040, .001, sx * .029, .0215, .008, "#dfeef4 r0.05 a0.3", turn=FLAT), tube([[sx * .0505, .004, .008], [sx * .054, .004, .004], [sx * .02, 0, -.006], [-sx * .03, -.0, -.006], [-sx * .04, -.008, -.006]], .0012, GOLD, 0, .024, 0))], tube([[-.009, 0, 0], [-.004, .005, 0], [.004, .005, 0], [.009, 0, 0]], .0014, GOLD, 0, .026, .008)])
thing("scissors", "Scissors", [.06, .1, .01], [*[q for sx in (-1, 1) for q in (prism([[-.005, 0], [.005, 0], [.0045, .012], [.001, .056], [-.001, .056], [-.004, .012]], .0018, sx * .0065, .042, sx * .001, TIN, turn=[0, 0, -sx * 13]), b(.006, .02, .003, -sx * .008, .025, sx * .001, TIN, .001, [0, 0, -sx * 20]), ringed(.0115, .0024, -sx * .0165, .0145, sx * .001, "#1c1a19 r0.4", 18))], cyl(.007, .005, 0, .0425, 0, GOLD, turn=FLAT)])
thing("harmonica", "Harmonica", [.108, .032, .024], [b(.106, .012, .022, 0, .009, 0, IRON, .002), b(.108, .011, .024, 0, .019, 0, TIN, .004), b(.108, .011, .024, 0, 0, 0, TIN, .004), *[b(.0065, .007, .001, -.045 + i * .01, .0115, .0112, "#0c0b0a r0.9") for i in range(10)]], [word("LULLABY", .006, 0, .0245, .0122, "4a4438", "serif_italic")])
spiral = []
for i in range(46):
    a = i * .34
    r = .0026 * math.exp(.0715 * i * .92)
    spiral.append((r * math.cos(-a), r * math.sin(-a), r))
top_y = -min(y - r * .52 for _, y, r in spiral)
thing("shell", "Nautilus shell", [.08, .07, .035], [sph(r * 1.12, r * 1.12, max(.006, r * .92), x, top_y + y - r * .56, 0, "#efe2cc r0.3" if (i // 3) % 2 or i < 20 else "#a4502a r0.35", 14) for i, (x, y, r) in enumerate(spiral)])
screw = [[.0042 * math.cos(i * .55) * min(1, (64 - i) / 8), .045 - i * .0007, .0042 * math.sin(i * .55) * min(1, (64 - i) / 8)] for i in range(64)]
thing("corkscrew", "Corkscrew", [.075, .09, .018], [lathe([[0, 0], [.006, 0], [.0085, .01], [.0065, .026], [.0085, .035], [.0065, .044], [.0085, .06], [.006, .07], [0, .07]], 0, .044, 0, WALNUT, 16, turn=SIDE), cyl(.0044, .034, 0, .044, 0, TIN), tube(screw, .0014, TIN, 0, 0, 0, 6)])
thing("top", "Humming top", [.066, .085, .066], [lathe([[0, 0], [.0025, .002], [.013, .016], [.026, .028], [.033, .039], [.03, .048], [.014, .057], [.004, .061], [0, .061]], 0, 0, 0, RED, 28), *[lathe([[r - .002, y - .002], [r + .0006, y], [r - .002, y + .002]], 0, 0, 0, m, 28) for r, y, m in ((.026, .028, GOLD), (.033, .039, "#ece9de r0.3"), (.0245, .052, COBALT))], cyl(.003, .024, 0, .058, 0, TIN), sph(.010, .008, .010, 0, .080, 0, PINE, 10)])
thing("padlock", "Padlock", [.05, .08, .018], [prism([[-.013, 0], [.013, 0], [.024, .016], [.025, .036], [.022, .043], [-.022, .043], [-.025, .036], [-.024, .016]], .015, 0, 0, 0, GOLD), tube([[-.015, 0, 0]] + [[-.015 * math.cos(a), .016 + .015 * math.sin(a), 0] for a in [math.pi * i / 10 for i in range(11)]] + [[.015, 0, 0]], .0036, TIN, 0, .042, 0), cyl(.011, .002, 0, .0135, .0078, "#7a5a24 r0.4 m0.8", turn=FLAT), b(.003, .010, .002, 0, .009, .0085, IRON)], [word("NO", .009, 0, .032, .0085)])

(R / "data/hospital/xray_things.json").write_text('{\n  "about": "The outsides of what can be X-rayed. Written by tools/hospital/xray_things.py, which is the thing to edit.",\n  "things": {\n' + ",\n".join(f'    "{k}": {json.dumps(v)}' for k, v in things.items()) + "\n  }\n}\n")
print(len(things), "things")
