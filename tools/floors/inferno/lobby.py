"""The lobby that B10 and B18 have in common, in two sets of materials: LIMBO, and the same under FROST.

Everything stands in the same place on both. A wall is made for the length it covers, with its face at z 0 and the
room before it (+z). Its bays are about 4 m wide between pilasters, up to the cornice at 6.05 m, as in B10; on B18 a
plain upper wall goes on above it.
"""
from floor_kit import *

LIMBO = {"stone": "travertine", "black": "marble_black", "green": "marble_green", "brass": "#b78a49 r0.34 m0.5", "wood": "inferno_b10_walnut", "steel": "steel", "cloth": "#1f3a33 r0.95",
         "glass": "#c98f4c r0.12 g0.45", "lit": "#ffb868 r0.4 g2.2", "low": "#d99a55 r0.3 g0.55", "gold": "#a98343 r0.42 m0.75", "dial": "#eccf96 r0.5 g0.5", "hand": "#1a1612 r0.4", "shade": "#e0a055 r0.6 g1.1"}
FROST = {"stone": "inferno_b18_travertine", "black": "inferno_b18_black", "green": "inferno_b18_green", "brass": "inferno_b18_brass", "wood": "inferno_b18_wood", "steel": "inferno_b18_steel",
         "cloth": "inferno_b18_cloth", "glass": "inferno_b18_glass", "lit": "inferno_b18_glass", "low": "inferno_b18_glass", "gold": "inferno_b18_brass", "dial": "inferno_b18_glass", "hand": "inferno_b18_steel", "shade": "inferno_b18_glass"}
ORDER = 6.05


def fan(x, y, z, r, m, rays=7, deep=.03):
    """Half a sunburst, the lobby's sign."""
    made = [cylinder_half(x, y, z, r * .30, deep + .02, m["brass"])]
    for i in range(rays):
        a = math.pi * (i + .5) / rays
        long = r * (1.0 if i % 2 == rays // 2 % 2 else .78)
        w = r * .10
        pts = [(-w * .35, 0), (w * .35, 0), (w, long * .62), (0, long * .66), (-w, long * .62)]
        q = prism(pts, deep, x + math.cos(a) * r * .66, y + math.sin(a) * r * .66 - long * .33, z + deep / 2, m["brass"], turn=[0, 0, math.degrees(a) - 90])
        made.append(q)
    return made


def cylinder_half(x, y, z, r, deep, mat):
    return prism([(r * math.cos(math.pi * i / 10), r * math.sin(math.pi * i / 10)) for i in range(11)], deep, x, y, z + deep / 2, mat)


def sconce(x, y, z, m, lit=True):
    """A stepped shell of glass on a brass bracket."""
    glow = m["lit"] if lit else m["glass"]
    made = [b(.16, .52, .05, x, y - .1, z + .025, m["brass"], r=.01)]
    for i, (w, d) in enumerate(((.20, .10), (.27, .135), (.34, .17))):
        made.append(b(w, .15, d, x, y + .03 + i * .155, z + .05 + d / 2, glow, r=.012))
        made.append(b(w + .02, .014, d + .012, x, y + .018 + i * .155, z + .05 + d / 2, m["brass"]))
    return made


def pilaster(x, m, high, lit=None, w=.62):
    z = .0
    made = [s(w, ORDER, .15, x, 0, .075, m["stone"]), s(w + .1, .34, .21, x, 0, .105, m["black"]), b(w + .06, .045, .19, x, .34, .095, m["brass"])]
    made += [b(.12, ORDER - 1.75, .04, x + dx, .62, .165, m["stone"], r=.016) for dx in (-.19, 0, .19)]
    # Capital: three steps outward and a fan.
    for i, (add, tall) in enumerate(((.04, .16), (.12, .16), (.20, .2))):
        made.append(b(w + add, tall, .17 + add * .45, x, ORDER - .52 + i * .17, (.17 + add * .45) / 2, m["black"] if i == 2 else m["stone"]))
    made.append(b(w + .05, .03, .185, x, ORDER - .56, .0925, m["brass"]))
    made += fan(x, ORDER - .98, .15, .30, m, 5)
    if lit is not None:
        made += sconce(x, 2.55, .183, m, lit)
    return made


def bay(x, w, m, kind="green"):
    """What is between two pilasters: a dado of black marble, and a tall panel with a border of brass."""
    made = [s(w, .82, .07, x, 0, .035, m["black"]), b(w, .05, .1, x, .82, .05, m["brass"])]
    inner = w - .5
    made += [b(inner, 3.62, .05, x, 1.12, .025, m["green"] if kind == "green" else m["wood"])]
    for dx in (-1, 1):
        made += [b(.05, 3.72, .075, x + dx * (inner / 2 + .025), 1.07, .0375, m["brass"]), b(.02, 3.3, .062, x + dx * (inner / 2 - .16), 1.28, .031, m["brass"])]
    for y in (1.07, 4.74):
        made.append(b(inner + .1, .05, .076, x, y, .038, m["brass"]))
    made += [b(inner - .32, .02, .063, x, y, .0315, m["brass"]) for y in (1.27, 4.57)]
    # A stepped head over the panel.
    made += [b(inner * f, .13, .06 + .025 * i, x, 4.86 + i * .13, (.06 + .025 * i) / 2, m["stone"]) for i, f in enumerate((.86, .6, .34))]
    if kind == "wood":
        # Reeds of walnut round a sunburst in brass, over a line of steps.
        made += [b(.09, 3.42, .075, x + side * (inner / 2 - .26 - .11 * i), 1.22, .0375, m["wood"], r=.03) for side in (-1, 1) for i in range(3)]
        made += [b(inner - 1.15, .035, .066, x, 1.95 + .11 * i, .033, m["brass"]) for i in range(3)]
        made += fan(x, 2.35, .05, min(1.25, (inner - 1.2) / 2), m, 11, .035)
        made += [b(.03, 1.1 - .16 * abs(i), .062, x + i * .14, 1.95 - (1.1 - .16 * abs(i)) + .35, .031, m["gold"]) for i in range(-2, 3)]
    return made


def cornice(long, m, y=ORDER, x=0):
    return [b(long, .16, .26, x, y, .13, m["stone"]), b(long, .05, .30, x, y + .16, .15, m["brass"]), b(long, .18, .40, x, y + .21, .20, m["stone"]), b(long, .16, .52, x, y + .39, .26, m["black"])]


def run(long, m, high, ends=(True, True), kinds="gw", lamps=None, skip=(), plain=()):
    """A wall. skip: numbers of bays left open, for what stands there."""
    n = max(1, round(long / 4.0))
    step = long / n
    made = []
    for i in range(n + 1):
        if (i == 0 and not ends[0]) or (i == n and not ends[1]):
            continue
        x = -long / 2 + i * step
        x += .36 if i == 0 else -.36 if i == n else 0
        made += pilaster(x, m, high, None if lamps is None else i in lamps)
    for i in range(n):
        x = -long / 2 + (i + .5) * step
        if i not in skip:
            made += bay(x, step - .62, m, "green" if kinds[i % len(kinds)] == "g" else "wood")
    made += cornice(long, m)
    if high > 7: # The upper wall of B18.
        for i in range(n):
            x = -long / 2 + (i + .5) * step
            made += [b(step - 1.0, .06, .10, x, 7.05, .05, m["brass"]), b(step - 1.0, .06, .10, x, 9.0, .05, m["brass"])]
            made += [b(.06, 1.95, .10, x + d * (step - 1.0) / 2, 7.05, .05, m["brass"]) for d in (-1, 1)] + [b(step - 1.1, 1.9, .05, x, 7.1, .025, m["green"])]
            made += fan(x, 7.2, .05, .8, m, 9)
        for i in range(n + 1):
            x = -long / 2 + i * step + (.36 if i == 0 else -.36 if i == n else 0)
            made.append(b(.5, high - 6.6, .12, x, 6.6, .06, m["stone"]))
    return prop(made, merge=True)


def column(m, high):
    """The lobby's square columns of travertine, with their collars."""
    made = [s(.9, high, .9, 0, 0, 0, m["stone"]), s(1.04, .26, 1.04, 0, 0, 0, m["black"]), b(.98, .05, .98, 0, .26, 0, m["brass"])]
    for t in (-.24, 0, .24):
        for d in (-1, 1):
            made += [b(.15, high - 1.35, .05, t, .5, d * .455, m["stone"], r=.02), b(.05, high - 1.35, .15, d * .455, .5, t, m["stone"], r=.02)]
    for i, (w, y, tall, mat) in enumerate(((.99, .82, .05, "brass"), (1.02, .77, .2, "stone"), (1.14, .57, .2, "stone"), (1.28, .37, .37, "black"))):
        made.append(b(w, tall, w, 0, high - y, 0, m[mat]))
    return prop(made, merge=True)


def casing(m, high):
    """Dresses one of the building's piers, which goes on through every level, in the lobby's stone."""
    made = [s(1.0, high, 1.0, 0, 0, 0, m["stone"]), s(1.2, .36, 1.2, 0, 0, 0, m["black"]), b(1.12, .05, 1.12, 0, .36, 0, m["brass"]), b(1.24, .30, 1.24, 0, high - .30, 0, m["black"]), b(1.16, .06, 1.16, 0, high - .36, 0, m["brass"]), b(1.12, .24, 1.12, 0, high - .60, 0, m["stone"])]
    for d in (-1, 1):
        for t in (-.26, .26):
            made += [b(.22, high - 1.5, .05, t, .6, d * .505, m["stone"], r=.02), b(.05, high - 1.5, .22, d * .505, .6, t, m["stone"], r=.02)]
        made += [b(.06, high - 1.5, .045, 0, .6, d * .50, m["green"]), b(.045, high - 1.5, .06, d * .50, .6, 0, m["green"])]
    return prop(made, merge=True)


PIERS = ((-7.75, 7.25), (7.75, 7.25), (-7.75, 22.75), (7.75, 22.75), (0, 22.75)) # As in shell.py. B18 has no fifth.


def beams(m, high, shaft_open):
    """The ceiling over the galleries: beams on a grid of about 4.5 m, with coffers between, open over the shaft."""
    made, y = [], high
    xs, zs = (-13.2, -7.75, 7.75, 13.2), (7.25, 12.5, 17.6, 22.75)
    def bar(x0, z0, x1, z1, drop=.42, w=.5):
        lx, lz = abs(x1 - x0) or w, abs(z1 - z0) or w
        cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
        along = lx > lz
        a = .012 if along else 0 # So that crossing beams don't share a plane.
        made.append(b(lx, drop + a, lz, cx, y - drop - a, cz, m["stone"]))
        made.append(b(lx + (0 if along else .2), .16 + a, lz + (.2 if along else 0), cx, y - .16 - a, cz, m["stone"]))
        made.append(b(lx - (0 if along else w * .5), .03, lz - (w * .5 if along else 0), cx, y - drop - a - .03, cz, m["brass"]))
    for x in xs:
        bar(x, 1.4, x, 28.9)
    for z in zs:
        if 8 < z < 22:
            bar(-17.9, z, -7.75, z); bar(7.75, z, 17.9, z)
        else:
            bar(-17.9, z, 17.9, z)
    bar(0, 1.4, 0, 7.25); bar(0, 22.75, 0, 28.9)
    for x0, x1 in ((-17.9, -8.1), (8.1, 17.9)):
        bar(x0, -1.8, x1, -1.8); bar(x0, 1.4, x1, 1.4); bar((x0 + x1) / 2, -4.9, (x0 + x1) / 2, 1.4)
    # A step inside every coffer, and a boss.
    cells = []
    def coffers(edges_x, edges_z):
        for x0, x1 in zip(edges_x, edges_x[1:]):
            for z0, z1 in zip(edges_z, edges_z[1:]):
                if x0 >= -7.8 and x1 <= 7.8 and z0 >= 7.2 and z1 <= 22.8:
                    continue
                cells.append((x0, x1, z0, z1))
    coffers((-17.9, -13.2, -7.75, 0, 7.75, 13.2, 17.9), (1.4, 7.25, 12.5, 17.6, 22.75, 28.9))
    for a, c in ((-17.9, -13), (-13, -8.1), (8.1, 13), (13, 17.9)):
        cells += [(a, c, -4.9, -1.8), (a, c, -1.8, 1.4)]
    for x0, x1, z0, z1 in cells:
        cx, cz, w, d = (x0 + x1) / 2, (z0 + z1) / 2, x1 - x0 - .9, z1 - z0 - .9
        for sx in (-1, 1):
            made.append(b(.14, .10, d + .28, cx + sx * (w / 2 + .07), y - .10, cz, m["gold"]))
        for sz in (-1, 1):
            made.append(b(w, .098, .14, cx, y - .098, cz + sz * (d / 2 + .07), m["gold"]))
        r = min(w, d) * .16
        made += [cyl(r * 2, .05, cx, y - .05, cz, m["stone"]), cyl(r * 1.3, .09, cx, y - .09, cz, m["brass"])]
    if not shaft_open: # Over the shaft it rises in steps of gilt to a sun, where the chandelier hangs.
        for i, (w, h) in enumerate(((13.9, .40), (12.6, .30), (11.2, .20), (9.8, .11))):
            t = .7
            for sx in (-1, 1):
                made.append(b(t, h, w + .5, sx * (w / 2 - .1), y - h, 15, m["stone"] if i % 2 == 0 else m["gold"]))
                made.append(b(w - .9, h - .004, t, 0, y - h + .004, 15 + sx * (w / 2 - .1 + .25), m["stone"] if i % 2 == 0 else m["gold"]))
        for i in range(24):
            a = 2 * math.pi * i / 24
            long = 3.1 if i % 2 else 2.1
            r0 = .75
            made.append(b(.30 if i % 2 else .18, .05, long, math.sin(a) * (r0 + long / 2), y - .05 - (i % 2) * .006, 15 + math.cos(a) * (r0 + long / 2), m["gold"], turn=[0, math.degrees(a), 0]))
        made += [cyl(1.7, .12, 0, y - .12, 15, m["gold"]), cyl(1.0, .22, 0, y - .22, 15, m["brass"])]
    return prop(made, merge=True)


def desk(m):
    """The reception desk: its front to the north, and the clerk's side south."""
    made = [s(4.4, 1.06, .34, 0, 0, -.45, m["wood"]), s(.34, 1.06, 1.1, -2.03, 0, .1, m["wood"]), s(.34, 1.06, 1.1, 2.03, 0, .1, m["wood"]),
            s(4.6, .06, .52, 0, 1.06, -.45, m["black"]), s(.5, .058, 1.12, -2.05, 1.06, .28, m["black"]), s(.5, .058, 1.12, 2.05, 1.06, .28, m["black"]),
            b(4.5, .16, .44, 0, 0, -.45, m["black"]), b(4.46, .03, .41, 0, .16, -.45, m["brass"]), b(4.46, .03, .41, 0, .98, -.45, m["brass"]),
            s(3.7, .05, .62, 0, .72, -.02, m["wood"]), b(3.7, .1, .03, 0, .62, .275, m["wood"])]
    for i in range(23):
        made.append(b(.10, .76, .06, -2.02 + i * .1836, .2, -.63, m["wood"], r=.028))
    for x in (-1.1, 1.1):
        made.append(s(.42, .70, .5, x, 0, .02, m["wood"]))
        made += [b(.36, .19, .02, x, .06 + i * .215, .275, m["wood"], r=.006) for i in range(3)] + [b(.12, .02, .025, x, .16 + i * .215, .29, m["brass"]) for i in range(3)]
    made += fan(0, .44, 0, .34, m, 9) and [dict(q, at=[q["at"][0], q["at"][1], rn(-.66 - .015)]) for q in fan(0, .42, 0, .4, m, 9)]
    # Pigeonholes for keys and letters stand on the clerk's side of the ledge.
    made += [b(1.5, .02, .16, 0, .77, -.19, m["wood"]), b(1.5, .02, .16, 0, 1.0, -.19, m["wood"])] + [b(.014, .23, .15, -.75 + i * .1875, .78, -.19, m["wood"]) for i in range(9)]
    return prop(made, merge=True)


def clock(m, hour=(6, 0)):
    """The great clock over the elevator. Its face is .95 m in radius and its middle at height 0."""
    ring = lambda r, d, z, mat: cyl(2 * r, d, 0, -d / 2, z, m[mat], turn=[90, 0, 0])
    made = [ring(1.12, .10, .05, "black"), ring(1.03, .14, .07, "brass"), ring(.94, .15, .08, "dial"), ring(.36, .155, .083, "brass"), ring(.34, .16, .085, "dial")]
    for i in range(12):
        a = math.radians(i * 30)
        long = .22 if i % 3 == 0 else .13
        r = .87 - long / 2
        made.append(b(.05 if i % 3 == 0 else .03, long, .012, math.sin(a) * r, math.cos(a) * r - long / 2, .16, m["hand"], turn=[0, 0, -i * 30]))
    for i in range(16):
        a = math.radians(i * 22.5)
        long = .85 if i % 2 == 0 else .5
        r = 1.10 + long / 2
        if math.cos(a) * (1.1 + long) < -1.15 or math.cos(a) * (1.1 + long) > 1.75:
            continue
        made.append(b(.11 if i % 2 == 0 else .07, long, .05, math.sin(a) * r, math.cos(a) * r - long / 2, .03 + .002 * (i % 3), m["gold"], turn=[0, 0, -i * 22.5]))
    h, mn = hour
    for angle, long, w, z in ((h * 30 + mn / 2, .50, .055, .17), (mn * 6, .76, .038, .184)):
        a = math.radians(angle)
        r = long / 2 - .08
        made.append(b(w, long, .012, math.sin(a) * r, math.cos(a) * r - long / 2, z, m["hand"], turn=[0, 0, -angle]))
    made.append(cyl(.10, .03, 0, -.015, .185, m["brass"], turn=[90, 0, 0]))
    return prop(made, merge=True)


def surround(m, real=False):
    """Marble and brass round an elevator's doors. The real one's doorway stays free."""
    made = []
    for sx in (-1, 1):
        made += [s(.34, 2.75, .10, sx * .93, 0, .05, m["black"]), b(.05, 2.62, .13, sx * .79, 0, .065, m["brass"]), b(.05, 2.75, .13, sx * 1.075, 0, .065, m["brass"])]
    made += [b(2.2, .40, .11, 0, 2.42, .055, m["black"]), b(2.3, .05, .16, 0, 2.82, .08, m["brass"]), b(1.6, .16, .12, 0, 2.87, .06, m["black"]), b(1.0, .14, .11, 0, 3.03, .055, m["black"])]
    if not real:
        made += [b(1.5, .05, .13, 0, 2.38, .065, m["brass"])] + fan(0, 2.47, .11, .33, m, 7)
        for sx in (-1, 1): # Doors with the lobby's lines of brass.
            made += [s(.74, 2.38, .03, sx * .375, 0, .015, m["steel"])]
            made += [b(.02, 2.0, .012, sx * (.10 + i * .13), .2, .036, m["brass"]) for i in range(5)]
            made += [b(.6, .02, .014, sx * .375, y, .036, m["brass"]) for y in (.2, 1.18, 2.2)]
            made += [b(.018, .62, .016, sx * .36, .9 + i * .0, .037, m["brass"], turn=[0, 0, sx * a]) for i, a in enumerate((-35, 0, 35))]
    return prop(made, merge=True)


def ring_of(r, y, mat, thick, n=36):
    return tube([[r * math.cos(2 * math.pi * i / n), 0, r * math.sin(2 * math.pi * i / n)] for i in range(n + 1)], thick, mat, y=y, sides=6)


def chandelier(m, lit=None, broken=False, stem=0):
    """Three tiers of glass rods on rings of brass, hanging from height 0 down to -4.6, and 4.6 m wide."""
    glass = m["glass"]
    made = [cyl(.09, 1.5 + stem, 0, -1.5, 0, m["brass"]), cyl(.5, .10, 0, -.12, 0, m["brass"]), cyl(.62, .3, 0, -1.72, 0, m["brass"])]
    r2 = 0
    for k, (r, top, long, count) in enumerate(((2.25, -2.1, .95, 60), (1.62, -2.75, .95, 44), (.98, -3.4, .85, 28))):
        made += [ring_of(r, top, m["brass"], .045), ring_of(r, top - .11, m["brass"], .02), ring_of(r - .13, top - .02, m["brass"], .02)]
        for i in range(count):
            if broken and math.sin(i * 12.9898 + k * 7.1) > .25:
                continue
            a = 2 * math.pi * i / count
            tall = long * (1.0 if i % 2 else .8)
            made.append(cyl(.075, tall, r * math.cos(a), top - .06 - tall, r * math.sin(a), glass if i % 2 else (lit or glass)))
        if k < 2: # The glass between two rings.
            made += [b(.05, .035, .62, (r - .33) * math.sin(2 * math.pi * i / 12), top - .06, (r - .33) * math.cos(2 * math.pi * i / 12), m["brass"], turn=[0, 360 * i / 12, 0]) for i in range(12)]
    for i in range(6):
        a = 2 * math.pi * i / 6
        made.append(tube([[.28 * math.cos(a), 0, .28 * math.sin(a)], [1.3 * math.cos(a), -.12, 1.3 * math.sin(a)], [2.25 * math.cos(a), -.5, 2.25 * math.sin(a)]], .035, m["brass"], y=-1.6, sides=6))
        made.append(tube([[.28 * math.cos(a), 0, .28 * math.sin(a)], [.98 * math.cos(a), -1.75, .98 * math.sin(a)]], .025, m["brass"], y=-1.65, sides=6))
    # A bowl in steps below, where the light is.
    for i, r in enumerate((.72, .54, .36, .18)):
        made += [cyl(2 * r, .16, 0, -4.14 - i * .165, 0, lit or glass), cyl(2 * r + .05, .02, 0, -3.99 - i * .165, 0, m["brass"])]
    made += [cyl(.14, 2.4, 0, -4.0, 0, m["brass"]), sph(.16, .16, .16, 0, -4.88, 0, m["brass"])]
    return prop(made, merge=True, lods=True)


def lintel(m, long=14.6):
    """The beam over the way to the stairs, which carries the words. Its underside is at height 0."""
    made = [s(long, 1.10, .62, 0, .012, 0, m["black"]), b(long, .06, .70, 0, 0, 0, m["brass"]), b(long, .06, .70, 0, 1.06, 0, m["brass"]), b(long, .18, .78, 0, 1.12, 0, m["stone"]), b(long * .72, .16, .66, 0, 1.30, 0, m["stone"]),
            b(long * .44, .15, .56, 0, 1.46, 0, m["stone"])]
    made += [b(.05, .8, .66, sx * (long / 2 - .4), .16, 0, m["brass"]) for sx in (-1, 1)]
    return prop(made, merge=True)


def inlay(m):
    """Bands of green marble and brass in the floor, along the shaft and across the galleries."""
    made = []
    def band(x0, z0, x1, z1, w=.42):
        lx, lz = abs(x1 - x0) or w, abs(z1 - z0) or w
        cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
        t = .0 if lx > lz else .002
        made.append(b(lx, .008 + t, lz, cx, 0, cz, m["green"]))
        for e in (-1, 1):
            made.append(b(lx if lx > lz else .035, .011 + t, .035 if lx > lz else lz, cx + (0 if lx > lz else e * w / 2), 0, cz + (e * w / 2 if lx > lz else 0), m["brass"]))
    for x in (-10.4, 10.4, -16.2, 16.2):
        band(x, 1.5, x, 28.6)
    for z in (4.4, 25.6):
        band(-16.0, z, 16.0, z)
    for i in range(16): # A star before the elevator.
        a = 2 * math.pi * i / 16
        long = 1.9 if i % 2 == 0 else 1.2
        made.append(b(.16 if i % 2 == 0 else .10, .014 + (i % 2) * .002, long, math.sin(a) * (long / 2 + .3), 0, 4.4 + math.cos(a) * (long / 2 + .3), m["brass"] if i % 2 == 0 else m["black"], turn=[0, 360 * i / 16, 0]))
    made += [cyl(.9, .018, 0, 0, 4.4, m["green"]), cyl(.5, .021, 0, 0, 4.4, m["brass"])]
    return prop(made, merge=True)


def walls(number, name, m, high, lamps):
    """The runs along every wall. Returns props and places."""
    top = f"inferno_b{number}_"
    props = {top + "wall_long": run(33.8, m, high, lamps=lamps, kinds="gw"), top + "wall_wide": run(35.8, m, high, lamps=lamps, kinds="wg"),
             top + "wall_room": run(9.8, m, high, kinds="w"), top + "wall_core": run(6.2, m, high, kinds="w", ends=(True, True))}
    places = [P(f"b{number}_wall_west", top + "wall_long", -17.9, 12, 90), P(f"b{number}_wall_east", top + "wall_long", 17.9, 12, -90), P(f"b{number}_wall_south", top + "wall_wide", 0, 28.9, 180),
              P(f"b{number}_wall_room_west", top + "wall_room", -13, -4.9), P(f"b{number}_wall_room_east", top + "wall_room", 13, -4.9),
              P(f"b{number}_wall_core_west", top + "wall_core", -8.1, -1.8, -90), P(f"b{number}_wall_core_east", top + "wall_core", 8.1, -1.8, 90)]
    return props, places


def front(m, high):
    """The wall round the elevators: pilasters, a frieze for the clock, and green marble."""
    made = []
    for x in (-7.6, -3.8, -1.55, 1.55, 3.8, 7.6):
        made += pilaster(x, m, high, True if abs(x) in (1.55, 7.6) else None, w=.5)
    for x0, x1 in ((-7.35, -4.05), (4.05, 7.35)):
        w, x = x1 - x0, (x0 + x1) / 2
        made += [b(w, 1.6, .05, x, 3.55, .025, m["green"]), b(w, .05, .07, x, 3.5, .035, m["brass"]), b(w, .05, .07, x, 5.15, .035, m["brass"])]
    for x in (-2.68, 2.68):
        made += [b(1.7, 3.9, .05, x, 1.12, .025, m["green"]), b(1.8, .82, .07, x, 0, .035, m["black"]), b(1.8, .05, .1, x, .82, .05, m["brass"])]
        made += [b(.04, 3.9, .07, x + d * .83, 1.12, .035, m["brass"]) for d in (-1, 1)]
    made += [b(2.6, 2.2, .05, 0, 3.35, .025, m["black"])]
    made += cornice(15.8, m)
    if high > 7:
        for x in (-5.7, 0, 5.7):
            made += [b(4.6, 1.9, .05, x, 7.1, .025, m["green"]), b(4.7, .06, .10, x, 7.04, .05, m["brass"]), b(4.7, .06, .10, x, 9.0, .05, m["brass"])] + fan(x, 7.2, .05, .9, m, 9)
    return prop(made, merge=True)
