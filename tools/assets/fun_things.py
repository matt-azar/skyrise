#!/usr/bin/env python3
"""Shapes small things that scripts of the gym, the theater, the pier and the mall draw or hand over.

  tools/assets/fun_things.py [goods] [gym] [coats] [foley] [magic] [pier] [arcade]    Makes mall_goods, gym_things, gym_coats, theater_noisemakers,
                                                                        mall_magic_things pier_fun_things and arcade_cover
  tools/assets/fun_things.py gym --look    Only draws them, to out/look/

Each thing is one part of a file. `Pieces.of(file, part)` takes it, and `Pieces.paint` dyes the parts that are white.
"""
from jazz_things import *

WHITE, WOOD, DARKWOOD = "#ffffff", "#b98a58", "#6a4429"


def worn(color, by=0.2, grain=0.02):
    return lambda p, n: mix(color, "#000000", by * (1 - speck(p, grain)))


def ring_of(count, at):
    """One ring of a loft, counterclockwise from above."""
    return [at(-math.tau * k / count) for k in range(count)]


def blob(lumps, faces, grain=0.004, passes=5):
    """One smooth skin round some eggs: (size, at, turn)."""
    from mall_kit import kit as _ # The same shape_kit
    things = [ball(size, at, 20, 14, turn) for size, at, turn in lumps]
    whole = things[0]
    for other in things[1:]:
        union = whole.modifiers.new("add", "BOOLEAN")
        union.operation, union.solver, union.object = "UNION", "EXACT", other
        apply(whole)
        bpy.data.objects.remove(other)
    cells = whole.modifiers.new("cells", "REMESH")
    cells.mode, cells.voxel_size = "VOXEL", grain
    soft = whole.modifiers.new("soft", "SMOOTH")
    soft.factor, soft.iterations = 0.6, passes
    apply(whole)
    thin(whole, faces)
    whole["smooth"] = 80
    return whole


# --- Fruit, about its middle

def fruit():
    def orange(way):
        return 1 - 0.09 * max(0, way.y - 0.9) * 10 - 0.03 * max(0, -way.y - 0.9) * 10
    part("Orange", tint(ball([0.075, 0.073, 0.075], (0, 0, 0), 18, 13, change=orange), lambda p, n: mix(mix("#e9820f", "#f6a02c", speck(p, 0.006)), "#8a5a10", 0.5 * ease(0.0335, 0.0362, p.y)), 0.55),
         tint(lathe([[0.0, 0], [0.0045, 0], [0.004, 0.0022], [0, 0.003]], (0, 0.0322, 0), 6), "#6b7f34", 0.55))

    def lime(way):
        return 1 + 0.16 * max(0, abs(way.y) - 0.86) / 0.14 * (1 if way.y < 0 else 0.6)
    part("Lime", tint(ball([0.053, 0.056, 0.053], (0, 0, 0), 16, 13, change=lime), lambda p, n: mix(mix("#4f8a24", "#7db33c", speck(p, 0.008)), "#a9b64a", 0.7 * ease(0.02, 0.031, abs(p.y))), 0.45))
    path = [[0, 0.03 * (t * t) + 0.004 * t, 0.082 * t] for t in (-1, -0.93, -0.8, -0.55, -0.2, 0.2, 0.55, 0.8, 0.9, 1.0, 1.12)]
    fat = [0.004, 0.0068, 0.0115, 0.0158, 0.0178, 0.0178, 0.0158, 0.0112, 0.0068, 0.0046, 0.0052]
    fruit_ = tube(path, fat, 6, steps=2)

    def ripe(p, n):
        base = mix("#e2b41f", "#f4d14a", speck(p, 0.02))
        base = mix(base, "#a8b43c", 0.55 * ease(0.058, 0.082, p.z))
        base = mix(base, "#8a6420", 0.7 * ease(0.62, 0.7, speck((p.x * 1.6, p.y * 1.6, p.z), 0.007, 3)))
        return mix(base, "#4a3416", max(ease(-0.073, -0.081, p.z), 0.75 * ease(0.087, 0.0915, p.z)))
    part("Banana", tint(fruit_, ripe, 0.5))

    def berry(way):
        return (1.06 if way.y > 0 else 1) * (1 - 0.2 * max(0, -way.y) ** 1.5 * (1 - way.y * way.y) ** 0.5 * 1.6) * (1 - 0.12 * max(0, way.y - 0.85) * 6)
    made = [tint(ball([0.036, 0.044, 0.036], (0, 0, 0), 10, 8, change=berry), lambda p, n: mix(mix("#b3101f", "#dc2b34", speck(p, 0.008)), "#f0a08c", 0.6 * ease(0.013, 0.02, p.y)), 0.35)]
    for i in range(16):
        y = 0.72 - 1.55 * (i + 0.5) / 16
        a = i * 2.39996
        way = Vector((math.sqrt(1 - y * y) * math.cos(a), y, math.sqrt(1 - y * y) * math.sin(a)))
        far = berry(way) * 0.985
        made.append(tint(ball([0.0022, 0.0034, 0.0022], [way.x * 0.018 * far, way.y * 0.022 * far, way.z * 0.018 * far], 3, 2), "#e9c65c", 0.35))
    for i in range(7):
        a = math.tau * i / 7
        s, c = math.sin(a), math.cos(a)
        leaf_ = grid(2, 3, lambda u, v, s=s, c=c: [s * (0.002 + 0.0145 * v) + c * (u - 0.5) * 0.011 * (1 - v * 0.96), 0.0205 + 0.003 * math.sin(v * 3) - 0.004 * v * v - 0.001 * abs(2 * u - 1), c * (0.002 + 0.0145 * v) - s * (u - 0.5) * 0.011 * (1 - v * 0.96)])
        thick = leaf_.modifiers.new("t", "SOLIDIFY")
        thick.thickness = 0.0009
        apply(leaf_)
        made.append(tint(leaf_, "#4f8c34", 0.35))
    made.append(tint(tube([[0, 0.02, 0], [0.002, 0.027, 0.001], [0.005, 0.031, 0.001]], 0.0012, 5), "#6a9a48", 0.35))
    part("Strawberry", *made)
    part("Blueberry", tint(ball(0.018, (0, 0, 0), 8, 5), lambda p, n: mix("#2f3d74", "#6c7cb4", speck(p, 0.006)), 0.6),
         tint(lathe([[0.0015, -0.001], [0.004, 0.0002], [0.0042, 0.0014], [0.003, 0.0012], [0.001, 0.0]], (0, 0.0082, 0), 5), "#28305a", 0.6))


# --- What people leave in lockers

def sole_at(a, z0=-0.137, z1=0.143, wide=1.0):
    """The outline of a foot, `a` radians round from the toe. Returns x and z."""
    middle, half = (z0 + z1) / 2, (z1 - z0) / 2
    c, s = math.cos(a), math.sin(a)
    z = middle + half * math.copysign(abs(c) ** 0.92, c)
    t = (z + 0.137) / 0.28
    w = 0.029 + 0.0135 * ease(0.35, 0.72, t) - 0.003 * math.sin(max(0, min(1, (t - 0.2) / 0.3)) * math.pi)
    return s * abs(s) ** -0.18 * w * wide if s else 0, z


def sneakers():
    upper, trim = [], []
    for side in (-1, 1):
        tops = [(0.02, -0.136, 0.141, 1.0), (0.036, -0.137, 0.139, 1.02), (0.048, -0.136, 0.128, 1.0), (0.057, -0.134, 0.108, 0.95), (0.066, -0.131, 0.08, 0.88), (0.077, -0.128, 0.05, 0.82), (0.089, -0.126, 0.02, 0.78), (0.098, -0.127, -0.004, 0.77), (0.103, -0.128, -0.02, 0.78)]
        rings = [ring_of(26, lambda a, r=r: (lambda q: [q[0], r[0] + (0.008 * ease(-0.05, -0.13, q[1]) if r[0] > 0.09 else 0), q[1]])(sole_at(a, r[1], r[2], r[3]))) for r in tops]
        shoe = [tint(loft(rings, caps=False, smooth=75), worn("#ffffff", 0.16, 0.03), 0.6)]
        inside = [ring_of(26, lambda a, r=r: (lambda q: [q[0], r[0] + (0.008 * ease(-0.05, -0.13, q[1]) if r[0] > 0.09 else 0), q[1]])(sole_at(a, r[1], r[2], r[3]))) for r in ((0.05, -0.12, 0.03, 0.62), (0.095, -0.122, -0.014, 0.7), (0.1045, -0.1255, -0.018, 0.755), (0.103, -0.128, -0.02, 0.78))]
        lining = loft(inside, caps=False, smooth=75)
        for f in lining.data.polygons:
            f.flip()
        floor = mesh(inside[0], [tuple(range(26))], "floor", 60)
        shoe_trim = [tint(lining, "#8f8a80", 0.8), tint(floor, "#5f5b55", 0.8)]
        base = [ring_of(26, lambda a, r=r: (lambda q: [q[0], r[0] + r[4] * ease(0.07, 0.135, q[1]) + (0.006 * ease(-0.06, -0.13, q[1]) if r[4] else 0), q[1]])(sole_at(a, r[1], r[2], r[3]))) for r in ((0, -0.134, 0.138, 0.96, 0), (0.003, -0.139, 0.145, 1.06, 0), (0.024, -0.14, 0.146, 1.09, 0.012), (0.027, -0.137, 0.142, 1.03, 0.012))]
        shoe_trim.append(tint(loft(base, smooth=40), lambda p, n: mix("#f3efe6", "#a89a88", 0.5 * (1 - speck(p, 0.02)) + (0.5 if p.y < 0.002 else 0)), 0.8))
        line = [ring_of(26, lambda a, y=y: (lambda q: [q[0], y + 0.012 * ease(0.07, 0.135, q[1]), q[1]])(sole_at(a, -0.1405, 0.1467, 1.103))) for y in (0.013, 0.0165)]
        shoe_trim.append(tint(loft(line, caps=False, smooth=60), "#1f2d52", 0.8))
        tongue = grid(4, 6, lambda u, v: [(u - 0.5) * 0.036, 0.068 + 0.05 * v + 0.004 * math.cos((u - 0.5) * 3), 0.066 - 0.082 * v])
        thick = tongue.modifiers.new("t", "SOLIDIFY")
        thick.thickness = 0.005
        apply(tongue)
        shoe.append(tint(tongue, worn("#ffffff", 0.12), 0.6))
        for i in range(5):
            z, y = 0.066 - i * 0.0155, 0.0755 + i * 0.0075
            w = 0.0205 - i * 0.0008
            shoe_trim.append(tint(tube([[-w, y - 0.006, z], [-w * 0.5, y + 0.0015, z - 0.002], [w * 0.5, y + 0.003, z - 0.007], [w, y - 0.003, z - 0.011]], 0.0021, 5, steps=2), "#f6f3ea", 0.8))
        for s in (-1, 1): # A bow
            shoe_trim.append(tint(tube([[0, 0.112, -0.004], [s * 0.014, 0.118, 0.002], [s * 0.03, 0.112, 0.008], [s * 0.022, 0.106, 0.007], [0, 0.11, -0.002]], 0.0018, 5, steps=2), "#f6f3ea", 0.8))
        for stripe in range(2):
            for s in (-1, 1):
                points = []
                for k in range(5):
                    y = 0.03 + 0.011 * k
                    z = 0.005 - stripe * 0.02 - k * 0.006
                    row = min(range(len(tops)), key=lambda i: abs(tops[i][0] - y))
                    x = max(q[0] for q in (sole_at(math.pi * j / 60, *tops[row][1:]) for j in range(1, 60)) if abs(q[1] - z) < 0.012)
                    points.append([s * (x + 0.0012), y, z])
                shoe_trim.append(tint(tube(points, 0.0028, 4, steps=1), "#f3efe6", 0.8))
        for thing in shoe + shoe_trim:
            place(thing, [side * 0.056, 0, side * 0.006], [0, side * 5, 0])
        upper += shoe
        trim += shoe_trim
    part("Sneakers", *upper)
    part("SneakersTrim", *trim)


def hanger(wide=0.17, drop=0.17, low=0.02):
    wood = tube([[-wide, -drop, 0], [-wide * 0.55, -drop * 0.7, 0], [0, -0.045 - low, 0], [wide * 0.55, -drop * 0.7, 0], [wide, -drop, 0]], [0.007, 0.009, 0.011, 0.009, 0.007], 7, steps=2)
    hook = tube([[0, -0.05, 0], [0, -0.022, 0], [0.004, -0.01, 0], [0.018, 0.004, 0], [0.011, 0.021, 0], [-0.004, 0.024, 0], [-0.016, 0.013, 0]], 0.0024, 5, steps=2)
    return [tint(wood, worn("#c89a62", 0.3), 0.85), tint(hook, "#b9bcc0", 0.85)]


def band(coat, low, high, off, color, sides=30, rough=None):
    """A strip all round the body."""
    rings = [[coat.at(-math.tau * k / sides, y, o) for k in range(sides)] for y, o in ((low, 0), (low + 0.002, off), ((low + high) / 2, off * 1.25), (high - 0.002, off), (high, 0))]
    return tint(loft(rings, caps=False, smooth=70), color, rough or coat.rough)


SLEEVE = [[0.238, -0.68, 0.045], [0.246, -0.56, 0.035], [0.248, -0.44, 0.015], [0.238, -0.32, 0.0], [0.222, -0.235, -0.004], [0.205, -0.175, -0.005], [0.18, -0.145, -0.005], [0.158, -0.132, -0.005]]
THICK = [0.043, 0.045, 0.049, 0.053, 0.054, 0.048, 0.033, 0.01]


def zip_jacket(color, trim, rough, chest=None, name=""):
    """A warm-up jacket, 0.66 long. Returns what is dyed and the rest."""
    coat = Garment([[-0.66, 0.178, 0.08], [-0.625, 0.186, 0.09], [-0.58, 0.206, 0.102], [-0.46, 0.202, 0.098], [-0.32, 0.204, 0.1], [-0.2, 0.21, 0.092], [-0.15, 0.195, 0.078], [-0.115, 0.15, 0.066], [-0.085, 0.08, 0.056], [-0.055, 0.058, 0.05]],
                   folds=0.009, waves=5, color=color, dark=mix(color, "#000000", 0.42), rough=rough, seed=2)
    main, rest = [coat.body(10)], []
    for s in (1, -1):
        main.append(coat.sleeve(s, [[0.236, -0.6, 0.043]] + [[x, y * 0.9 - 0.012, z] for x, y, z in SLEEVE[1:]], [0.045] + THICK[1:]))
        rest.append(tint(coat.sleeve(s, [[0.234, -0.65, 0.047], [0.236, -0.625, 0.045], [0.237, -0.592, 0.043]], [0.034, 0.0365, 0.042]), trim, rough))
        for k in (0, 1): # Stripes down the sleeve, laid on its outer side
            path = [[x, y * 0.9 - 0.012, z] for x, y, z in SLEEVE[1:6]]
            stripe = [[s * (x + r * 0.985 * math.cos(q)), y, z - r * 0.8 * math.sin(q) * 0.985] for (x, y, z), r in zip(path, THICK[1:6]) for q in [-0.2 + k * 0.45]]
            rest.append(tint(tube(stripe, 0.0058, 5, steps=2), trim, rough))
    rest.append(band(coat, -0.662, -0.618, 0.004, trim))
    teeth = [coat.at(0.0, y, 0.004) for y in (-0.655, -0.5, -0.35, -0.2, -0.13, -0.09)]
    rest.append(tint(tube(teeth, 0.0038, 5, steps=2), "#c4c8ca", rough))
    rest.append(tint(box([0.008, 0.024, 0.004], [teeth[-1][0], teeth[-1][1] - 0.022, teeth[-1][2] + 0.007], 0.001, 1), "#c4c8ca", rough))
    neck = [[[0.06 * k2 * math.sin(-math.tau * k / 24), y, 0.052 * k2 * math.cos(-math.tau * k / 24)] for k in range(24)] for y, k2 in ((-0.075, 1.2), (-0.06, 1.08), (-0.022, 0.98), (-0.018, 0.94), (-0.022, 0.89), (-0.06, 0.92))]
    rest.append(tint(loft(neck, caps=False, smooth=60), trim, rough))
    for s in (1, -1):
        rest.append(coat.strip([[s * 0.72, -0.53], [s * 0.6, -0.47], [s * 0.48, -0.41]], [0.007, 0.008, 0.007], 0.006, 0.003, trim, 1))
    if chest:
        for y, c in chest:
            main.append(band(coat, y - 0.014, y + 0.014, 0.0025, c))
    return main, rest, coat


def long_coat(rows, color, rough, seed, folds_=0.017):
    return Garment(rows, folds=folds_, waves=5, color=color, dark=mix(color, "#000000", 0.45), rough=rough, seed=seed)


ROBE = [[-1.05, 0.225, 0.1], [-0.8, 0.205, 0.096], [-0.6, 0.186, 0.088], [-0.52, 0.18, 0.084], [-0.36, 0.192, 0.094], [-0.22, 0.2, 0.09], [-0.16, 0.19, 0.078], [-0.115, 0.15, 0.066], [-0.085, 0.08, 0.056], [-0.055, 0.058, 0.05]]


def robe():
    coat = long_coat(ROBE, WHITE, 0.95, 3)
    main, trim = [coat.body(12)], []
    for s in (1, -1):
        main.append(coat.sleeve(s, SLEEVE, [r * 1.18 for r in THICK]))
        trim.append(tint(coat.sleeve(s, [[0.2365, -0.69, 0.046], [0.241, -0.63, 0.042]], [0.054, 0.0555]), "#efe8d8", 0.95))
        trim.append(coat.strip([[s * -0.1, -1.03], [s * -0.03, -0.75], [s * 0.05, -0.54], [s * 0.2, -0.38], [s * 0.4, -0.25], [s * 0.6, -0.165], [s * 0.95, -0.11], [s * 1.7, -0.082], [s * 3.12, -0.078]], [0.014, 0.017, 0.02, 0.026, 0.028, 0.028, 0.026, 0.024, 0.024], 0.012, 0.007, "#efe8d8", 2))
        main.append(coat.strip([[s * 0.68, -0.72], [s * 0.68, -0.67], [s * 0.68, -0.62], [s * 0.68, -0.6]], [0.056, 0.057, 0.057, 0.057], 0.008, 0.005, "#e4e4e4", 2))
    trim.append(band(coat, -0.565, -0.52, 0.011, "#e4dccb"))
    x, y, z = coat.at(0.12, -0.54, 0.02)
    trim.append(tint(ball([0.05, 0.04, 0.026], [x, y, z], 8, 6), "#e4dccb", 0.95))
    for s, long in ((-1, 0.26), (1, 0.3)):
        tail = grid(2, 6, lambda u, v, s=s, long=long: [x + s * (0.008 + 0.022 * v) + (u - 0.5) * 0.034, y - long * v, z + 0.004 - 0.006 * math.sin(v * 5)])
        thick = tail.modifiers.new("t", "SOLIDIFY")
        thick.thickness = 0.005
        apply(tail)
        kit._outward(tail)
        trim.append(tint(tail, "#e4dccb", 0.95))
    trim += hanger()
    for thing in main + trim: # Lockers are half as high as a person.
        place(thing, [0, 0, 0], [0, 0, 0], [0.62, 0.55, 0.62])
    part("Robe", *main)
    part("RobeTrim", *trim)


def locker_jacket():
    main, trim, _ = zip_jacket(WHITE, "#f1ece0", 0.65)
    trim += hanger()
    for thing in main + trim:
        place(thing, [0, 0, 0], [0, 0, 0], [0.62, 0.78, 0.66])
    part("Jacket", *main)
    part("JacketTrim", *trim)


def umbrella():
    """Shut: its point down at y = 0 and its handle up. Open: its handle down and its canopy above, 1.04 wide."""
    rings = []
    for y, r in ((0.052, 0.0055), (0.07, 0.014), (0.14, 0.0185), (0.26, 0.023), (0.38, 0.0275), (0.48, 0.033), (0.545, 0.036), (0.565, 0.028), (0.575, 0.012), (0.6, 0.0075)):
        fold = 0.0 if y < 0.06 or y > 0.59 else 0.24
        rings.append(ring_of(40, lambda a, y=y, r=r, fold=fold: (lambda k: [r * k * math.sin(a), y + (0.012 * math.cos(8 * a) if 0.54 < y < 0.57 else 0), r * k * math.cos(a)])(1 + fold * (abs(math.cos(4 * (a + y * 2.2))) * 2 - 1.2))))
    shut = loft(rings, smooth=50)
    part("UmbrellaShut", tint(shut, lambda p, n: mix("#7a7a7a", "#ffffff", ease(0.72, 1.12, math.hypot(p.x, p.z) / (0.0145 + 0.036 * max(0, p.y - 0.07)))), 0.75))
    bamboo = tube([[0, 0.72, 0], [0, 0.83, 0], [0.012, 0.862, 0], [0.036, 0.87, 0], [0.056, 0.852, 0], [0.06, 0.815, 0]], [0.0095, 0.0105, 0.011, 0.011, 0.011, 0.0115], 10, steps=3)
    part("UmbrellaRod", tint(lathe([[0, 0], [0.003, 0.0], [0.0042, 0.02], [0.0058, 0.055], [0.0, 0.056]], (0, 0, 0), 10), "#c9ccd0", 0.4), tint(cylinder(0.0055, 0.15, (0, 0.585, 0), sides=10), "#c9ccd0", 0.4),
         tint(bamboo, worn("#b5803f", 0.3, 0.02), 0.4), tint(lathe([[0.0098, 0], [0.0118, 0.002], [0.0118, 0.014], [0.0098, 0.016]], (0, 0.722, 0), 14), "#d8b25a", 0.4),
         tint(lathe([[0.0305, 0.0], [0.0345, 0.002], [0.0355, 0.017], [0.031, 0.019]], (0, 0.4, 0), 20), "#26282c", 0.4), tint(ball([0.012, 0.012, 0.006], (0, 0.41, 0.0355), 8, 5), "#c9ccd0", 0.4))
    high = lambda out: 0.86 - 0.2 * out * out - 0.02 * out ** 5
    rows, across = 6, 5
    for name, first in (("CanopyA", 0), ("CanopyB", 1)):
        made = []
        for panel in range(first, 8, 2):
            def at(u, v):
                a = math.tau * (panel + u) / 8
                sag = math.sin(math.pi * u)
                r = 0.52 * v * (1 - 0.075 * sag * v)
                return [math.sin(a) * r, high(v) + 0.006 * sag * v * v, math.cos(a) * r]
            sheet = grid(across, rows, lambda u, v: at(u, 0.03 + 0.97 * v))
            for f in sheet.data.polygons:
                if f.normal.y < 0:
                    f.flip()
            thick = sheet.modifiers.new("t", "SOLIDIFY")
            thick.thickness = 0.0016
            apply(sheet)
            made.append(tint(sheet, lambda p, n: mix("#ffffff", "#8c8c8c", 0.55 if n.y < 0 else 0.25 * (1 - speck(p, 0.08))), 0.75))
        part(name, *made)
    ribs = []
    for k in range(8):
        s, c = math.sin(math.tau * k / 8), math.cos(math.tau * k / 8)
        ribs.append(tube([[s * r, high(r / 0.52) - 0.005, c * r] for r in (0.012, 0.15, 0.3, 0.42, 0.527)], 0.0019, 4, steps=1))
        ribs.append(tube([[s * 0.012, 0.64, c * 0.012], [s * 0.27, high(0.27 / 0.52) - 0.008, c * 0.27]], 0.0016, 4, steps=1))
        ribs.append(ball([0.008, 0.008, 0.008], [s * 0.529, high(1.017) - 0.004, c * 0.529], 5, 4))
    ribs += [cylinder(0.0052, 0.82, (0, 0.09, 0), sides=10), lathe([[0.006, 0], [0.013, 0.004], [0.013, 0.016], [0.006, 0.02]], (0, 0.628, 0), 12), lathe([[0.012, 0], [0.014, 0.004], [0.006, 0.012], [0.004, 0.06], [0, 0.062]], (0, 0.856, 0), 10)]
    for rib in ribs:
        tint(rib, "#b9bdc2", 0.4)
    handle = tint(tube([[0.06, 0.055, 0], [0.056, 0.018, 0], [0.036, 0.0, 0], [0.012, 0.008, 0], [0, 0.04, 0], [0, 0.15, 0]], [0.0115, 0.011, 0.011, 0.011, 0.0105, 0.0095], 10, steps=3), worn("#b5803f", 0.3, 0.02), 0.4)
    part("UmbrellaFrame", *ribs, handle)


def duck():
    body = blob([([0.072, 0.052, 0.085], [0, 0.028, 0], [0, 0, 0]), ([0.046, 0.044, 0.046], [0, 0.068, 0.02], [0, 0, 0]), ([0.03, 0.04, 0.03], [0, 0.05, 0.014], [0, 0, 0]),
                 ([0.03, 0.026, 0.04], [0, 0.05, -0.04], [48, 0, 0]), ([0.014, 0.03, 0.052], [0.034, 0.034, -0.008], [14, 8, -8]), ([0.014, 0.03, 0.052], [-0.034, 0.034, -0.008], [14, -8, 8])], 900, 0.0022, 4)
    for v in body.data.vertices:
        v.co.y = max(v.co.y, 0.001)
    part("Duck", tint(body, lambda p, n: mix("#ffffff", "#b8b8b8", 0.5 * ease(0.012, 0.001, p.y)), 0.35))
    bill = [tint(ball([0.026, 0.008, 0.024], [0, 0.0665, 0.047], 12, 7, [-10, 0, 0], lambda w: 1 - 0.12 * abs(w.x)), "#e8742c", 0.35), tint(ball([0.021, 0.006, 0.018], [0, 0.0605, 0.045], 10, 6, [8, 0, 0]), "#c85a1e", 0.35)]
    for s in (-1, 1):
        bill += [tint(ball([0.0085, 0.011, 0.006], [s * 0.0125, 0.0765, 0.0385], 8, 6, [0, s * 25, 0]), "#f7f4ec", 0.35), tint(ball([0.005, 0.0068, 0.004], [s * 0.0135, 0.0762, 0.0412], 7, 5, [0, s * 25, 0]), "#121110", 0.35)]
    part("DuckFace", *bill)


def palm():
    """A parlor palm in a clay pot, 0.24 high."""
    pot = tint(lathe([[0, 0], [0.034, 0], [0.036, 0.003], [0.046, 0.055], [0.052, 0.056], [0.053, 0.072], [0.049, 0.074], [0.046, 0.071], [0.044, 0.063], [0, 0.066]], (0, 0, 0), 24), lambda p, n: "#3a2a1e" if p.y > 0.06 and math.hypot(p.x, p.z) < 0.0455 else mix("#b8603a", "#d08a60", speck(p, 0.02)), 0.8)
    made = [pot]
    for i in range(9):
        a = i * 2.39996 + 0.3
        lean = 0.35 + 0.65 * (i / 8)
        tall = 0.15 - 0.035 * (i / 8)
        stem = [[math.sin(a) * lean * 0.1 * t ** 1.7, 0.063 + tall * (t - 0.42 * lean * t ** 3), math.cos(a) * lean * 0.1 * t ** 1.7] for t in [k / 7 for k in range(8)]]
        made.append(tint(tube(stem, [0.0018] * 5 + [0.0012, 0.0009, 0.0006], 4, steps=1), "#6f9a4a", 0.8))
        for k in range(2, 8):
            here, before = Vector(stem[k]), Vector(stem[k - 1])
            along = (here - before).normalized()
            out = along.cross(Vector((0, 1, 0))).normalized()
            for s in (-1, 1):
                way = (out * s * 0.85 + along * 0.6).normalized()
                long = 0.042 * math.sin(math.pi * (0.25 + 0.62 * (k - 1) / 7)) + 0.008
                across = along * 0.0055
                tip = here + way * long - Vector((0, 0.35 * long, 0))
                mid = here + way * long * 0.5
                up = Vector((0, 0.0012, 0))
                blade = mesh([tuple(here), tuple(mid + across), tuple(tip), tuple(mid - across), tuple(mid + up * 2.5)], [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4), (1, 0, 3), (2, 1, 3)], "leaflet", 80)
                kit._outward(blade)
                made.append(tint(blade, mix("#3f7a34", "#6ea648", 0.3 + 0.7 * R(0, 1)), 0.8))
    part("Palm", *made)


def sandwich():
    def slab_of(shape, thick, y, color, rough_=0.004, seed=0, grow=1.0):
        thing = slab([[x * grow, z * grow] for x, z in shape], thick, [0, y, 0], min(0.004, thick * 0.4), [-90, 0, 0], 2)
        rough_up(finer(thing, 1), rough_ * 0.3, 0.02, seed)
        thin(thing, 300 if thick > 0.01 else 160)
        return tint(thing, color, 0.8)
    outline = []
    for (x, z), (nx, nz) in zip([(-0.066, -0.055), (0.066, -0.055), (-0.066, 0.066)], [(0.066, -0.055), (-0.066, 0.066), (-0.066, -0.055)]):
        outline += [[x + (nx - x) * t, z + (nz - z) * t] for t in (0.06, 0.35, 0.65, 0.94)]

    def bread(p, n):
        cut_side = (p.x + 0.066) / 0.132 + (-p.z + 0.055) / 0.121 # 1 along the cut
        if abs(n.y) > 0.6 or cut_side > 0.97:
            return mix("#ecd9b0", "#d2b27c", speck(p, 0.006))
        return mix("#a8662c", "#c98a48", speck(p, 0.012))
    made = [tint(box([0.2, 0.0014, 0.19], [0, 0, 0], 0, 1, [0, 12, 0]), "#f4f1ea", 0.8)]
    made.append(slab_of(outline, 0.017, 0.011, bread, seed=1))
    ruffle = []
    n = 44
    for k in range(n):
        f = k / n * 3
        i = int(f)
        a, b_ = [(-0.066, -0.055), (0.066, -0.055), (-0.066, 0.066)][i], [(0.066, -0.055), (-0.066, 0.066), (-0.066, -0.055)][i]
        ruffle.append((a[0] + (b_[0] - a[0]) * (f - i), a[1] + (b_[1] - a[1]) * (f - i)))
    points = [(-0.02, 0.024, 0.015)]
    for grow, up in ((0.8, 0.0), (1.05, 1.0)):
        for k, (x, z) in enumerate(ruffle):
            points.append(((x + 0.022) * grow - 0.022, 0.0235 + up * 0.004 * math.sin(k * 1.9), (-z + 0.015 - 0.015) * grow))
    lettuce = mesh(points, [(0, 1 + k, 1 + (k + 1) % n) for k in range(n)] + [(1 + k, 1 + n + k, 1 + n + (k + 1) % n, 1 + (k + 1) % n) for k in range(n)], "lettuce", 80)
    thick = lettuce.modifiers.new("t", "SOLIDIFY")
    thick.thickness = 0.0022
    apply(lettuce)
    kit._outward(lettuce)
    made.append(tint(lettuce, lambda p, n: mix("#4f8c30", "#9cc25a", speck(p, 0.01)), 0.8))
    for x, z in ((-0.035, -0.012), (0.012, 0.03), (-0.04, 0.032)):
        made.append(tint(cylinder(0.021, 0.006, (x, 0.0265, z), 0.002, 18), lambda p, n: mix("#c8382c", "#e8705a", speck(p, 0.006)), 0.8))
    for k in range(2):
        made.append(slab_of(outline, 0.0035, 0.0345 + k * 0.0036, lambda p, n: mix("#e08a86", "#f2b8b0", speck(p, 0.008)), 0.012, 4 + k, 1.03 - k * 0.02))
    made.append(slab_of(outline, 0.0035, 0.0415, "#f0bf48", 0.004, 7, 1.02))
    made.append(slab_of(outline, 0.018, 0.053, bread, seed=9))
    part("Sandwich", *made)


def clock():
    """An alarm clock with two bells, 0.15 high. Its case is to be dyed."""
    case = [tint(lathe([[0.0, -0.022], [0.046, -0.022], [0.054, -0.018], [0.056, -0.012], [0.056, 0.012], [0.054, 0.019], [0.0495, 0.022], [0.0475, 0.0215], [0.0465, 0.018]], (0, 0.069, 0), 32, (90, 0, 0)), "#ffffff", 0.3)]
    for s in (-1, 1):
        case.append(tint(lathe([[0.023, 0], [0.0225, 0.004], [0.018, 0.012], [0.009, 0.0175], [0, 0.0185]], (s * 0.0305, 0.1215, 0), 18, (0, 0, -s * 30)), "#f4f4f4", 0.3))
    part("ClockCase", *case)
    trim = [tint(lathe([[0, 0], [0.047, 0], [0.047, 0.001], [0, 0.0012]], (0, 0.069, 0.0165), 32, (90, 0, 0)), "#f4efdf", 0.45)]
    for k in range(60):
        if k % 5:
            continue
        a = math.tau * k / 60
        big = k % 15 == 0
        trim.append(tint(box([0.0032 if big else 0.0016, 0.0085 if big else 0.005, 0.0008], [math.sin(a) * 0.039, 0.069 + math.cos(a) * 0.039 - (0.00425 if big else 0.0025) * 1, 0.0181], 0, 1), "#1c1a18", 0.45))
        thing = trim[-1]
        middle = Vector((math.sin(a) * 0.039, 0.069 + math.cos(a) * 0.039, 0))
        for v in thing.data.vertices:
            d = v.co - middle
            v.co = (middle.x + d.x * math.cos(-a) - d.y * math.sin(-a), middle.y + d.x * math.sin(-a) + d.y * math.cos(-a), v.co.z)
    for turn, long, wide in ((-52, 0.024, 0.0042), (28, 0.034, 0.003)):
        a = math.radians(turn)
        s, c = math.sin(a), math.cos(a)
        trim.append(tint(slab([[-wide / 2, -0.007], [wide / 2, -0.007], [wide / 2, long * 0.8], [0, long], [-wide / 2, long * 0.8]], 0.0008, (0, 0.069, 0.0193), 0, (0, 0, -turn), 1), "#1c1a18", 0.45))
    trim.append(tint(cylinder(0.0035, 0.003, (0, 0.069, 0.0185), 0.001, 12, (90, 0, 0)), "#c9ccd0", 0.45))
    for s in (-1, 1):
        trim.append(tint(tube([[s * 0.022, 0.104, 0], [s * 0.0305, 0.1215, 0], [s * 0.0405, 0.1435, 0]], [0.0035, 0.0028, 0.003], 8, steps=1), "#c9ccd0", 0.45))
        trim.append(tint(ball(0.008, [s * 0.0408, 0.1445, 0], 8, 6), "#c9ccd0", 0.45))
        trim.append(tint(tube([[s * 0.03, 0.024, 0], [s * 0.042, 0.002, 0]], [0.0045, 0.006], 8, steps=1), "#c9ccd0", 0.45))
    trim.append(tint(tube([[0, 0.122, 0], [0, 0.138, 0]], 0.0018, 6, steps=1), "#c9ccd0", 0.45))
    trim.append(tint(cylinder(0.0045, 0.016, (-0.008, 0.139, 0), 0.0015, 10, (0, 0, -90)), "#c9ccd0", 0.45))
    trim.append(tint(tube([[-0.0265, 0.1465, 0], [-0.022, 0.166, 0], [0, 0.175, 0], [0.022, 0.166, 0], [0.0265, 0.1465, 0]], 0.0028, 7, steps=3), "#c9ccd0", 0.45))
    part("ClockTrim", *trim)


def gym():
    fruit()
    sneakers()
    shoes("DressShoes", "#ffffff")
    robe()
    locker_jacket()
    umbrella()
    duck()
    palm()
    sandwich()
    fedora("Hat", "#ffffff", "#50535c")
    clock()


# --- Coats on the gym's hooks

def coats():
    yellow, navy = "#e3b53a", "#1f57b8"
    coat = long_coat([[-0.97, 0.235, 0.105], [-0.7, 0.21, 0.1], [-0.5, 0.2, 0.097], [-0.34, 0.2, 0.097], [-0.22, 0.2, 0.09], [-0.165, 0.182, 0.078], [-0.115, 0.13, 0.064], [-0.07, 0.07, 0.05], [-0.02, 0.05, 0.042]], yellow, 0.42, 4)
    made = [coat.body(12)]
    dull = mix(yellow, "#5a3a00", 0.22)
    for s in (1, -1):
        made.append(coat.sleeve(s, [[x - 0.008, y * 0.98, z] for x, y, z in SLEEVE], [r * 1.1 for r in THICK]))
        made.append(tint(coat.sleeve(s, [[0.229, -0.675, 0.046], [0.233, -0.61, 0.042]], [0.0495, 0.0515]), dull, 0.42))
        made.append(coat.strip([[s * 0.62, -0.61], [s * 0.62, -0.585], [s * 0.62, -0.56]], [0.062, 0.064, 0.064], 0.01, 0.006, dull, 2))
        made.append(coat.strip([[s * 0.03, -0.18], [s * 0.35, -0.12], [s * 0.9, -0.085], [s * 1.8, -0.062], [s * 3.12, -0.058]], [0.012, 0.028, 0.032, 0.032, 0.032], 0.012, 0.006, dull, 2))
    made.append(coat.strip([[0.02, -0.95], [0.02, -0.7], [0.02, -0.45], [0.02, -0.18]], [0.026] * 4, 0.006, 0.004, dull, 2))
    for k in range(5):
        x, y, z = coat.at(0.02, -0.24 - k * 0.145, 0.012)
        made.append(tint(lathe([[0, 0], [0.011, 0], [0.012, 0.003], [0.008, 0.005], [0, 0.004]], [x, y, z], 10, [90, 0, 0]), "#2a2620", 0.42))
    def hood(u, v): # Fallen back behind the collar
        a = math.pi * (u - 0.5) * 1.15 + math.pi
        r = 0.075 + 0.055 * math.sin(math.pi * min(1, v * 1.05))
        return [math.sin(a) * r, -0.035 - 0.19 * v - 0.02 * math.cos(a) * v, math.cos(a) * r * 0.72 + 0.012]
    fallen = grid(12, 7, hood)
    thick = fallen.modifiers.new("t", "SOLIDIFY")
    thick.thickness = 0.009
    apply(fallen)
    kit._outward(fallen)
    made.append(tint(fallen, worn(dull, 0.25, 0.05), 0.42))
    made.append(tint(tube([[-0.012, -0.03, -0.035], [0, 0.004, -0.02], [0.012, -0.03, -0.035]], 0.0025, 5, steps=2), "#2a2620", 0.42))
    part("Raincoat", *made)
    main, rest, top = zip_jacket(navy, "#f1ece0", 0.8, [(-0.3, "#f1ece0"), (-0.335, "#e4572e")])
    part("TrackTop", *main, *rest, tint(tube([[-0.012, -0.03, -0.045], [0, 0.004, -0.02], [0.012, -0.03, -0.045]], 0.0025, 5, steps=2), "#12336a", 0.8))
    folded("RaincoatFolded", 0.34, 0.25, 4, 0.024, yellow)
    folded("TrackTopFolded", 0.32, 0.25, 3, 0.022, navy)
    for name in ("RaincoatFolded", "TrackTopFolded"): # A strip with buttons lies on top.
        stood(name)
        high = max(v.co.y for t in PARTS[name] for v in t.data.vertices)
        collar = dull if name[0] == "R" else "#f1ece0"
        top = PARTS[name][-1] # The uppermost layer
        bpy.context.view_layer.update()
        on = lambda x, z: next((hit.y for ok, hit, *_ in [top.ray_cast(Vector((x, 1, z)), Vector((0, -1, 0)))] if ok), high)
        more = [tint(ball([0.009, 0.004, 0.009], [x, on(x, 0) + 0.002, 0], 8, 4), "#2a2620" if name[0] == "R" else "#c4c8ca", 0.98) for x in (-0.09, -0.01, 0.07)]
        strip_ = grid(3, 14, lambda u, v: (lambda x, z: [x, on(x, z) + 0.0016, z])(-0.137 + 0.277 * v, (u - 0.5) * 0.03))
        for f in strip_.data.polygons:
            if f.normal.y < 0:
                f.flip()
        more.append(tint(strip_, collar, 0.98))
        part(name, *PARTS[name], *more)


# --- The foley room

def foley():
    # A narrow door in a frame, 0.5 by 0.85, about its middle.
    paint_ = "#6f8a80"
    door = [tint(box([0.042, 0.85, 0.07], [s * 0.229, -0.425, 0], 0.003, 1), worn(DARKWOOD, 0.35, 0.05), 0.6) for s in (-1, 1)]
    door += [tint(box([0.416, 0.042, 0.07], [0, y, 0], 0.003, 1), worn(DARKWOOD, 0.35, 0.05), 0.6) for y in (0.383, -0.425)]
    leaf_ = box([0.408, 0.758, 0.032], [0, -0.379, 0], 0.002, 1)
    door.append(tint(leaf_, worn(paint_, 0.2, 0.04), 0.6))
    for x in (-0.09, 0.09):
        for y, high in ((-0.325, 0.27), (0.005, 0.33)):
            for z in (0.016, -0.016):
                for w, h, d, c in ((0.128, high, 0.012, mix(paint_, "#000000", 0.25)), (0.092, high - 0.036, 0.02, paint_)):
                    door.append(tint(box([w, h, d], [x, y + (high - h) / 2, z - 0.0 * d], 0.005, 2), worn(c, 0.15, 0.05), 0.6))
    part("Door", *door)
    brass = [tint(box([0.03, 0.12, 0.004], [0.168, -0.08, 0.018], 0.0015, 1), "#c99a48", 0.35, 0.8)]
    for z in (0.019, -0.019):
        brass.append(tint(lathe([[0.0, 0], [0.013, 0], [0.012, 0.004], [0.006, 0.008], [0.006, 0.018], [0.014, 0.024], [0.018, 0.034], [0.0155, 0.043], [0.007, 0.047], [0, 0.0475]], [0.168, 0.0, z], 18, [90 if z > 0 else -90, 0, 0]), "#d8a850", 0.35, 0.8))
    for y in (-0.27, 0.23):
        brass.append(tint(cylinder(0.006, 0.07, [-0.205, y, 0.02], 0.002, 10), "#b98c42", 0.35, 0.8))
    brass.append(tint(tube([[0.168, -0.045, 0.0205], [0.168, -0.06, 0.0205]], [0.004, 0.002], 6, steps=1), "#1a1410", 0.35, 0.2))
    brass.append(tint(box([0.1, 0.022, 0.006], [0.1, 0.13, 0.019], 0.002, 1), "#c99a48", 0.35, 0.8)) # A bolt
    brass.append(tint(tube([[0.02, 0.141, 0.0245], [0.2, 0.141, 0.0245]], 0.0045, 8, steps=1), "#c99a48", 0.35, 0.8))
    brass.append(tint(ball(0.013, [0.06, 0.141, 0.034], 8, 6), "#c99a48", 0.35, 0.8))
    part("DoorBrass", *brass)
    # A wooden whistle with four square pipes. Its mouth end is to +Z.
    pipes = []
    grain = lambda p, n: mix(mix("#c08a4e", "#8a5628", 0.6 * (1 - speck((p.x * 3, p.y * 3, p.z * 0.3), 0.02))), "#e0b070", 0.25 * speck(p, 0.004))
    for i, long in enumerate((0.23, 0.2, 0.175, 0.15)):
        x = -0.0405 + i * 0.027
        pipes.append(tint(box([0.026, 0.034, long], [x, 0.003, 0.115 - long / 2], 0.002, 1), grain, 0.6))
        pipes.append(tint(box([0.016, 0.001, 0.016], [x, 0.0366, 0.062], 0, 1), "#1c120a", 0.6))
        pipes.append(tint(slab([[0, 0], [0.012, 0], [0, 0.0062]], 0.016, [x, 0.0368, 0.05], 0, [0, 90, 0], 1), "#a06a38", 0.6))
        pipes.append(tint(box([0.0165, 0.02, 0.001], [x, 0.01, 0.115 - long - 0.0004], 0, 1), "#1c120a", 0.6))
    mouth = [[[x * w, 0.02 + y * h, z] for x, y in [(math.copysign(abs(math.sin(-math.tau * k / 16)) ** 0.5, math.sin(-math.tau * k / 16)), math.copysign(abs(math.cos(-math.tau * k / 16)) ** 0.6, math.cos(-math.tau * k / 16))) for k in range(16)]] for z, w, h in ((0.112, 0.054, 0.0165), (0.122, 0.053, 0.0165), (0.15, 0.03, 0.01), (0.165, 0.027, 0.0075))]
    piece = loft(mouth, smooth=50)
    kit._outward(piece)
    pipes.append(tint(piece, worn("#7a4a26", 0.3, 0.01), 0.6))
    pipes.append(tint(box([0.036, 0.004, 0.001], [0, 0.018, 0.1654], 0, 1), "#140d08", 0.6))
    for z in (0.09, 0.03):
        pipes.append(tint(box([0.112, 0.0375, 0.009], [0, 0.0014, z], 0.001, 1), "#caa04e", 0.6))
    part("TrainWhistle", *pipes)
    # A siren blown by mouth: a slotted drum with a rotor inside. It lies along Z.
    steel = [tint(lathe([[0.0, -0.03], [0.012, -0.03], [0.03, -0.028], [0.034, -0.024], [0.034, 0.024], [0.03, 0.028], [0.0125, 0.03], [0.0125, 0.034], [0.0095, 0.045], [0.0095, 0.082], [0.0125, 0.088], [0.0125, 0.092], [0.0085, 0.092], [0.0085, 0.06]], [0, 0.036, 0], 30, [90, 0, 0]), "#c9cdd2", 0.25, 0.75)]
    for k in range(12):
        a = math.tau * k / 12
        for z in (0.0,):
            steel.append(tint(box([0.0075, 0.0012, 0.03], [math.sin(a) * 0.0338, 0.036 + math.cos(a) * 0.0338, z], 0, 1), "#15161a", 0.25, 0.2))
            for v in steel[-1].data.vertices:
                d = v.co - Vector((math.sin(a) * 0.0338, 0.036 + math.cos(a) * 0.0338, v.co.z))
                v.co = (math.sin(a) * 0.0338 + d.x * math.cos(a) + d.y * math.sin(a), 0.036 + math.cos(a) * 0.0338 - d.x * math.sin(a) + d.y * math.cos(a), v.co.z)
    for k in range(8):
        a = math.tau * k / 8
        steel.append(tint(ball([0.006, 0.006, 0.0016], [math.sin(a) * 0.022, 0.036 + math.cos(a) * 0.022, -0.0295], 6, 4), "#15161a", 0.25, 0.2))
    steel.append(tint(tube([[0.0, 0.07, -0.0], [-0.012, 0.079, 0], [0, 0.09, 0], [0.012, 0.079, 0], [0.0, 0.07, 0]], 0.0016, 5, steps=3), "#c9cdd2", 0.25, 0.75))
    part("Siren", *steel)
    # Two boards on a hinge. The upper one stands a little open.
    def paddle(y, tip, tone):
        shape = [[-0.018, -0.21], [0.018, -0.21], [0.02, -0.19], [0.0165, -0.13], [0.02, -0.105], [0.035, -0.085], [0.037, 0.19], [0.03, 0.208], [-0.03, 0.208], [-0.037, 0.19], [-0.035, -0.085], [-0.02, -0.105], [-0.0165, -0.13], [-0.02, -0.19]]
        board = slab(shape, 0.011, [0, 0, 0], 0.003, [0, 0, 0], 2)
        bend(board, lambda x, z, d: [x, y + d + max(0, z + 0.1) * tip, z])
        kit._outward(board)
        return tint(board, lambda p, n: mix(mix(tone, "#5a3416", 0.55 * (1 - speck((p.x * 4, p.y, p.z * 0.35), 0.018))), "#e8c490", 0.2), 0.55)
    boards = [paddle(0.0075, 0.0, "#c8965a"), paddle(0.0195, 0.075, "#c08a4c")]
    boards.append(tint(box([0.05, 0.017, 0.003], [0, 0.004, -0.086], 0.001, 1), "#c9a04c", 0.55))
    for x in (-0.024, 0.024):
        boards.append(tint(box([0.018, 0.0016, 0.03], [x * 0.85, 0.0255, -0.07], 0.0006, 1, [-4.2, 0, 0]), "#c9a04c", 0.55))
        for z in (-0.078, -0.062):
            boards.append(tint(ball([0.004, 0.002, 0.004], [x * 0.85, 0.0275 + (z + 0.085) * 0.07, z], 6, 4), "#7a5a20", 0.55))
    wrap_ = [tube([[0.0185 * math.cos(k * 0.9), 0.0135 + 0.0135 * math.sin(k * 0.9), -0.196 + k * 0.0011] for k in range(56)], 0.0026, 5, steps=1)]
    boards.append(tint(wrap_[0], "#3a2a20", 0.55))
    part("Slapstick", *boards)
    # A ratchet: a cog on the handle, and a frame with a springy tongue that swings about it.
    rat = [tint(lathe([[0, -0.03], [0.009, -0.03], [0.0135, -0.02], [0.0145, 0.01], [0.0105, 0.03], [0.0105, 0.105], [0.013, 0.11], [0.013, 0.118], [0, 0.12]], [0, 0.0, 0.055], 16), worn("#8a5228", 0.3, 0.02), 0.6)]
    teeth = []
    for k in range(12):
        a = math.tau * k / 12
        teeth += [[math.sin(a) * 0.017, math.cos(a) * 0.017], [math.sin(a + 0.1) * 0.027, math.cos(a + 0.1) * 0.027], [math.sin(a + 0.2) * 0.025, math.cos(a + 0.2) * 0.025]]
    rat.append(tint(slab(teeth[::-1], 0.028, [0, 0.07, 0.055], 0.001, [90, 0, 0], 1), "#d8ac68", 0.6))
    for y in (0.044, 0.09):
        rat.append(tint(slab([[-0.02, -0.095], [0.02, -0.095], [0.021, 0.05], [0.013, 0.068], [0, 0.073], [-0.013, 0.068], [-0.021, 0.05]], 0.007, [0, y + 0.0035, 0.0 - 0.015 + 0.012], 0.0015, [90, 0, 0], 1), grain, 0.6))
        # `slab` stands in x-y: turned flat, its y runs along z.
    rat.append(tint(box([0.04, 0.046, 0.032], [0, 0.047, -0.093], 0.003, 1), grain, 0.6))
    tongue = box([0.0035, 0.026, 0.125], [0.0, 0.057, -0.022], 0.0008, 1)
    bend(tongue, lambda x, y, z: [x + 0.021 * ease(-0.08, 0.04, z) ** 1.5, y, z])
    rat.append(tint(tongue, "#e2be84", 0.6))
    rat.append(tint(ball([0.012, 0.004, 0.012], [0, 0.0965, -0.092], 8, 5), "#7a6a4a", 0.6))
    part("Ratchet", *rat)
    # A flexatone: a springy blade in a wire frame, with two balls that beat it. Its handle is to +Z.
    wire = [tint(tube([[-0.027, 0.022, -0.085], [-0.03, 0.02, 0.02], [-0.022, 0.016, 0.06], [-0.004, 0.014, 0.08], [-0.004, 0.014, 0.175]], 0.0036, 7, steps=3), "#b8bcc2", 0.28, 0.75), tint(tube([[0.027, 0.022, -0.085], [0.03, 0.02, 0.02], [0.022, 0.016, 0.06], [0.004, 0.014, 0.08], [0.004, 0.014, 0.175]], 0.0036, 7, steps=3), "#b8bcc2", 0.28, 0.75),
            tint(tube([[-0.027, 0.022, -0.085], [0, 0.023, -0.093], [0.027, 0.022, -0.085]], 0.0036, 7, steps=3), "#b8bcc2", 0.28, 0.75)]
    blade = grid(6, 14, lambda u, v: [(u - 0.5) * (0.05 - 0.03 * v), 0.0225 + 0.034 * max(0, v - 0.25) ** 1.6 + 0.003 * math.cos((u - 0.5) * 3), -0.09 + 0.165 * v])
    for f in blade.data.polygons:
        if f.normal.y < 0:
            f.flip()
    thick = blade.modifiers.new("t", "SOLIDIFY")
    thick.thickness = 0.0014
    apply(blade)
    kit._outward(blade)
    wire.append(tint(blade, lambda p, n: mix("#d4d8dd", "#8c9198", 0.5 * (1 - speck((p.x, p.y, p.z * 0.4), 0.02))), 0.28, 0.75))
    part("Flexatone", *wire)
    knobs = []
    for y, low in ((0.063, 1), (0.004, -1)):
        knobs.append(tint(ball(0.0165, [0, 0.0225 + low * 0.0185 + (0.009 if low > 0 else -0.0045), 0.022], 12, 8), "#b3402c", 0.5))
        knobs.append(tint(tube([[0, 0.0225, -0.086], [0, 0.0225 + low * 0.014, -0.05], [0, 0.0225 + low * 0.019 + (0.009 if low > 0 else -0.0045), 0.016]], 0.0011, 5, steps=2), "#8c9198", 0.5))
    knobs.append(tint(lathe([[0, 0], [0.008, 0], [0.0105, 0.006], [0.0095, 0.05], [0.0115, 0.085], [0.0085, 0.098], [0, 0.1]], [0, 0.0145, 0.085], 14, [90, 0, 0]), worn("#2a211c", 0.3, 0.01), 0.5))
    part("FlexatoneKnobs", *knobs)
    # The rain drum: a shallow drum with dry peas in it, about its middle and facing +Z.
    hoop = [tint(lathe([[0.284, -0.045], [0.296, -0.045], [0.3, -0.041], [0.3, 0.041], [0.296, 0.045], [0.284, 0.045]], (0, 0, 0), 48, [90, 0, 0]), lambda p, n: mix("#a8703a", "#6a3f1c", 0.75 * (1 - speck((p.x, p.y, p.z * 5), 0.05))), 0.6)]
    for z in (-0.034, 0.034):
        hoop.append(tint(lathe([[0.3, -0.008], [0.306, -0.0075], [0.3065, 0.0075], [0.3, 0.008]], [0, 0, z], 48, [90, 0, 0]), "#7a2c22", 0.6))
    skin_color = lambda p, n: mix(mix("#dccaa0", "#b59868", 0.7 * (1 - speck(p, 0.09))), "#8a6a40", 0.6 * ease(0.26, 0.287, math.hypot(p.x, p.y)))
    for s in (-1, 1):
        hide = lathe([[0.0, 0.0], [0.09, 0.0008], [0.18, 0.0025], [0.26, 0.0045], [0.282, 0.0062], [0.292, 0.006]], [0, 0, s * 0.0405], 48, [90 if s > 0 else -90, 0, 0])
        for f in hide.data.polygons:
            if f.normal.z * s < 0:
                f.flip()
        hoop.append(tint(hide, skin_color, 0.6))
        for k in range(24):
            a = math.tau * (k + 0.5) / 24
            hoop.append(tint(ball([0.009, 0.009, 0.005], [math.sin(a) * 0.2915, math.cos(a) * 0.2915, s * 0.0462], 6, 4), "#c9a04c", 0.6))
    for s in (-1, 1): # Rope to hang it and hold it by
        hoop.append(tint(tube([[s * 0.301, 0.05, 0], [s * 0.325, 0.02, 0], [s * 0.33, -0.02, 0], [s * 0.301, -0.055, 0]], 0.006, 6, steps=3), worn("#b59a68", 0.4, 0.01), 0.6))
    part("RainDrum", *hoop)


# --- The magic shop and the other stores

def magic():
    # A rubber chicken along Z, its head to -Z. It hangs limp.
    lumps = [([0.088, 0.078, 0.17], [0, 0.043, 0.01], [0, 0, 0]), ([0.07, 0.066, 0.09], [0, 0.041, 0.07], [0, 0, 0]), ([0.06, 0.056, 0.08], [0, 0.047, -0.06], [0, 0, 0]),
             ([0.036, 0.036, 0.07], [0, 0.047, -0.105], [0, 0, 0]), ([0.031, 0.032, 0.06], [0.004, 0.046, -0.145], [0, 5, 0]), ([0.03, 0.031, 0.05], [0.004, 0.044, -0.175], [0, 0, 0]), ([0.042, 0.043, 0.05], [0.002, 0.045, -0.203], [0, 0, 0]),
             ([0.026, 0.05, 0.1], [0.045, 0.05, -0.005], [0, 8, -14]), ([0.026, 0.05, 0.1], [-0.045, 0.05, -0.005], [0, -8, 14]), ([0.02, 0.03, 0.05], [0.046, 0.042, 0.045], [12, 0, -10]), ([0.02, 0.03, 0.05], [-0.046, 0.042, 0.045], [12, 0, 10]),
             ([0.036, 0.038, 0.075], [0.026, 0.036, 0.105], [0, 8, 0]), ([0.036, 0.038, 0.075], [-0.026, 0.036, 0.105], [0, -8, 0]), ([0.03, 0.024, 0.04], [0, 0.066, 0.1], [-35, 0, 0])]
    skin_ = blob(lumps, 2000, 0.0035, 5)

    def rubber(p, n):
        base = mix("#e2b450", "#f0cf7c", speck(p, 0.03))
        base = mix(base, "#e89a70", 0.45 * ease(0.03, 0.01, p.y))
        return mix(base, "#b98230", 0.45 * ease(0.62, 0.72, speck(p, 0.0075, 5)))
    made = [tint(skin_, rubber, 0.35)]
    comb = slab([[-0.024, 0], [0.026, 0], [0.027, 0.012], [0.021, 0.02], [0.015, 0.0135], [0.008, 0.026], [0.001, 0.0165], [-0.007, 0.026], [-0.013, 0.014], [-0.021, 0.019]], 0.008, [0.002, 0.062, -0.205], 0.0025, [0, 90, 0], 2)
    made.append(tint(comb, "#c2281f", 0.35))
    for s in (-1, 1):
        made.append(tint(ball([0.008, 0.024, 0.013], [0.002 + s * 0.008, 0.021, -0.219], 8, 6, [14, 0, s * 14]), "#c2281f", 0.35))
        made.append(tint(ball([0.012, 0.013, 0.012], [0.002 + s * 0.0165, 0.052, -0.213], 9, 7), "#f6f2e2", 0.35))
        made.append(tint(ball([0.0055, 0.0065, 0.006], [0.002 + s * 0.0218, 0.0522, -0.2155], 7, 5), "#141210", 0.35))
        leg = [[s * 0.029, 0.034, 0.13], [s * 0.034, 0.03, 0.155], [s * 0.031, 0.026, 0.18], [s * 0.034, 0.02, 0.2]]
        made.append(tint(tube(leg, [0.0105, 0.007, 0.006, 0.0065], 8, steps=3), "#e07a28", 0.35))
        for spread_ in (-32, 0, 32, 180):
            a = math.radians(spread_)
            long = 0.03 if abs(spread_) < 90 else 0.014
            x, y, z = leg[-1]
            made.append(tint(tube([[x, y, z - 0.002], [x + math.sin(a) * long * 0.6, y + 0.002, z + math.cos(a) * long * 0.6], [x + math.sin(a) * long, y - 0.006, z + math.cos(a) * long]], [0.0052, 0.0042, 0.002], 6, steps=2), "#e07a28", 0.35))
    for y, turn, long in ((0.047, 6, 0.036), (0.0385, -16, 0.031)): # An open beak
        beak = lathe([[0, 0], [0.0095, 0], [0.0088, 0.008], [0.005, long * 0.7], [0, long]], [0, 0, 0], 10)
        place(beak, [0.002, y, -0.218], [-90 + turn, 0, 0], [1, 1, 0.5])
        made.append(tint(beak, "#e8862c", 0.35))
    part("Chicken", *made)

    # A carrot with a bite out of its thin end, along Z with its leaves to +Z.
    body = lathe([[0.0, 0.0], [0.0085, 0.0], [0.0125, 0.03], [0.0165, 0.075], [0.0195, 0.115], [0.019, 0.13], [0.013, 0.1375], [0.005, 0.1385], [0, 0.137]], [0, 0, 0], 16)
    finer(body, 1)
    bend(body, lambda x, y, z: [x * (1 + 0.035 * math.sin(y * 420) + 0.03 * math.sin(y * 150 + 1)) + 0.0035 * math.sin(y * 20), y, z * (1 + 0.035 * math.sin(y * 420) + 0.03 * math.sin(y * 150 + 1))])
    cut(body, ball(0.02, [0.009, -0.003, 0.003], 10, 7), ball(0.017, [-0.007, -0.0035, -0.004], 10, 7))
    place(body, [0, 0.02, -0.07], [90, 0, 0])
    carrot = [tint(body, lambda p, n: mix("#f0a04a", "#f6bd74", speck(p, 0.004)) if n.z < -0.45 and p.z < -0.055 else mix(mix("#e2691c", "#f08a34", speck((p.x, p.y, p.z * 2), 0.012)), "#a8481a", 0.5 * ease(0.62, 0.7, speck((p.x * 0.4, p.y * 0.4, p.z * 3), 0.012, 2))), 0.55)]
    for i in range(9):
        a = i * 2.4
        out = 0.008 + 0.016 * (i % 3) / 2
        tip = Vector((math.cos(a) * out * 1.6, 0.02 + math.sin(a) * out * 1.6, 0.125 + 0.012 * (i % 4)))
        root = Vector((math.cos(a) * 0.004, 0.02 + math.sin(a) * 0.004, 0.064))
        carrot.append(tint(tube([tuple(root), tuple(root.lerp(tip, 0.5) + Vector((0, 0.002, 0))), tuple(tip)], [0.0021, 0.0015, 0.0008], 5, steps=2), "#7aa24a", 0.55))
        for k in range(4): # Feathery leaves
            t = 0.45 + 0.17 * k
            here = root.lerp(tip, t)
            for s in (-1, 1):
                q = a + s * 1.2
                end = here + Vector((math.cos(q) * 0.012, math.sin(q) * 0.012, 0.009)) * (1.15 - 0.5 * abs(t - 0.6))
                side = Vector((0, 0, 0.0042))
                leaf_ = mesh([tuple(here), tuple(here.lerp(end, 0.55) + side), tuple(end), tuple(here.lerp(end, 0.55) - side), tuple(here.lerp(end, 0.55) + Vector((-math.sin(q), math.cos(q), 0)) * 0.0014)], [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4), (1, 0, 3), (2, 1, 3)], "leaf", 80)
                kit._outward(leaf_)
                carrot.append(tint(leaf_, mix("#3f7a2c", "#69a03e", R(0, 1)), 0.55))
    part("Carrot", *carrot)

    # Paper flowers in a tube, 0.28 high.
    flowers = [tint(lathe([[0, 0], [0.0115, 0], [0.0125, 0.002], [0.0125, 0.088], [0.0135, 0.09], [0.011, 0.09], [0.0105, 0.07], [0, 0.07]], (0, 0, 0), 16), "#1f8a86", 0.85)]
    dyes = ["#c03038", "#f0b040", "#2a9c94", "#d86c9c", "#4a6ab8", "#e8662c", "#f2ead8"]
    for i in range(7):
        a = math.tau * i / 6
        lean = 0.0 if i == 6 else 0.075
        top = Vector((math.sin(a) * lean, 0.24 + 0.02 * (i % 2), math.cos(a) * lean))
        flowers.append(tint(tube([[0, 0.05, 0], [top.x * 0.35, 0.14, top.z * 0.35], tuple(top)], 0.0018, 5, steps=2), "#3a7a44", 0.85))
        axis = Vector((math.sin(a) * (0.7 if i < 6 else 0), 1, math.cos(a) * (0.7 if i < 6 else 0))).normalized()
        one = axis.orthogonal().normalized()
        two = axis.cross(one)
        for ring, (count, long, wide, up) in enumerate(((7, 0.038, 0.024, 0.32), (5, 0.024, 0.018, 0.75))):
            for k in range(count):
                q = math.tau * (k + 0.5 * ring) / count
                out = one * math.cos(q) + two * math.sin(q)
                across = axis.cross(out)
                def at(u, v):
                    w = wide * math.sin(math.pi * (0.12 + 0.8 * v) ** 0.8)
                    curl = up * long * math.sin(v * 1.9) + (0.004 * math.cos((u - 0.5) * 6) - 0.002) * v
                    return tuple(top + out * (0.003 + long * v) + across * (u - 0.5) * w + axis * curl)
                petal_ = grid(2, 3, at)
                thick = petal_.modifiers.new("t", "SOLIDIFY")
                thick.thickness = 0.0009
                apply(petal_)
                kit._outward(petal_)
                flowers.append(tint(petal_, lambda p, n, i=i, top=top: mix(mix(dyes[i], "#000000", 0.35), mix(dyes[i], "#ffffff", 0.12), ease(0.004, 0.026, (p - top).length)), 0.85))
        flowers.append(tint(ball(0.0125, tuple(top + axis * 0.009), 8, 6), lambda p, n: mix("#e8c24a", "#a8741c", speck(p, 0.003)), 0.85))
    part("Flowers", *flowers)

    # A bear in a sitting pose, 0.27 high.
    fur = [([0.13, 0.15, 0.115], [0, 0.085, 0], [0, 0, 0]), ([0.12, 0.112, 0.108], [0, 0.198, 0.008], [0, 0, 0]), ([0.058, 0.044, 0.05], [0, 0.184, 0.056], [0, 0, 0])]
    for s in (-1, 1):
        fur += [([0.046, 0.048, 0.026], [s * 0.047, 0.248, 0.0], [0, 0, 0]), ([0.044, 0.105, 0.048], [s * 0.074, 0.112, 0.026], [-28, 0, s * 26]), ([0.05, 0.052, 0.11], [s * 0.05, 0.028, 0.07], [0, s * 14, 0]), ([0.048, 0.058, 0.032], [s * 0.063, 0.034, 0.122], [0, s * 14, 0])]

    def plush(p, n):
        base = mix("#8a5628", "#b9803f", 0.25 + 0.75 * speck(p, 0.007))
        light = mix("#cfa468", "#e6c48c", speck(p, 0.006))
        muzzle = ease(0.032, 0.022, (p - Vector((0, 0.181, 0.07))).length)
        soles = 1 if p.z > 0.126 and n.z > 0.55 and p.y < 0.07 else 0
        ears = 1 if n.z > 0.5 and p.y > 0.232 and abs(abs(p.x) - 0.047) < 0.014 and p.z > 0.006 else 0
        belly = ease(0.05, 0.03, math.hypot(p.x, (p.y - 0.085) * 0.8)) * (n.z > 0.3)
        return mix(base, light, max(muzzle, soles, ears, belly * 0.7))
    bear = [tint(blob(fur, 2300, 0.0045, 4), plush, 0.95)]
    bear.append(tint(ball([0.019, 0.013, 0.011], [0, 0.194, 0.0805], 10, 7), "#1d1410", 0.95))
    bear.append(tint(tube([[0, 0.188, 0.0825], [0, 0.176, 0.0815], [-0.012, 0.1775, 0.0755]], 0.0011, 4, steps=2), "#1d1410", 0.95))
    bear.append(tint(tube([[0, 0.176, 0.0815], [0.012, 0.1775, 0.0755]], 0.0011, 4, steps=2), "#1d1410", 0.95))
    for s in (-1, 1):
        bear.append(tint(ball([0.0115, 0.0125, 0.008], [s * 0.026, 0.213, 0.0585], 9, 7, [0, s * 20, 0]), "#15100c", 0.95))
        bear.append(tint(ball(0.0028, [s * 0.026 + 0.002, 0.2162, 0.0628], 5, 4), "#f4f0e8", 0.95))
        loop_ = tube([[0, 0.142, 0.064], [s * 0.016, 0.151, 0.066], [s * 0.03, 0.147, 0.06], [s * 0.026, 0.135, 0.06], [0, 0.142, 0.064]], [0.004, 0.0055, 0.0055, 0.005, 0.004], 6, steps=2)
        bear.append(tint(loop_, "#a8282c", 0.95))
    bear.append(tint(ball(0.013, [0, 0.142, 0.066], 8, 6), "#8a1c22", 0.95))
    bear.append(tint(tube([[0.054 * math.sin(q), 0.147 - 0.006 * math.cos(q), 0.054 * math.cos(q) + 0.006] for q in [math.tau * k / 16 for k in range(16)]], 0.0055, 6, True, steps=1), "#a8282c", 0.95))
    tag = [tint(box([0.044, 0.026, 0.0016], [0.047, 0.088, 0.066], 0.0004, 1, [-12, 14, -5]), "#f6ead0", 0.95), tint(tube([[0.02, 0.134, 0.063], [0.034, 0.12, 0.068], [0.04, 0.112, 0.066]], 0.0008, 4, steps=2), "#c9b890", 0.95)]
    part("Bear", *bear, *tag)

    # The turning half of an office chair: its origin is under the seat, and its padding is to be dyed.
    seat_ = cushion([0.5, 0.095, 0.48], [0, 0, 0], 0.32, cuts=7)
    bend(seat_, lambda x, y, z: [x * (1 - 0.05 * ease(0.05, -0.24, z)), y + 0.012 * (2 * abs(x) / 0.5) ** 3 * (y > 0.05) - 0.03 * max(0, (z - 0.12) / 0.12) ** 2, z])
    back = cushion([0.46, 0.5, 0.085], [0, 0, 0], 0.3, cuts=7)
    bend(back, lambda x, y, z: [x * (1 - 0.1 * ease(0.3, 0.5, y)), y, z + 0.045 * (2 * x / 0.46) ** 2 + 0.018 * math.exp(-((y - 0.13) / 0.1) ** 2)])
    place(back, [0, 0.17, -0.24], [-9, 0, 0])
    woven_ = lambda p, n: mix("#ffffff", "#b4b4b4", 0.6 * (1 - speck(p, 0.006)))
    part("SwivelPads", tint(seat_, woven_, 0.85), tint(back, woven_, 0.85))
    frame = [tint(box([0.42, 0.014, 0.4], [0, -0.012, 0], 0.006, 2), "#1d1f24", 0.5), tint(box([0.16, 0.035, 0.2], [0, -0.04, 0], 0.01, 2), "#1d1f24", 0.5)]
    frame.append(tint(tube([[0, -0.03, -0.12], [0, -0.03, -0.27], [0, 0.02, -0.305], [0, 0.2, -0.305], [0, 0.42, -0.335]], 0.016, 8, steps=4), "#1d1f24", 0.5))
    shell_ = cushion([0.4, 0.42, 0.03], [0, 0, 0], 0.15, cuts=4)
    bend(shell_, lambda x, y, z: [x, y, z + 0.045 * (2 * x / 0.46) ** 2])
    frame.append(tint(place(shell_, [0, 0.2, -0.292], [-9, 0, 0]), "#1d1f24", 0.5))
    for s in (-1, 1):
        frame.append(tint(tube([[s * 0.2, -0.018, -0.01], [s * 0.268, -0.012, -0.01], [s * 0.29, 0.03, -0.015], [s * 0.288, 0.2, -0.03], [s * 0.283, 0.236, -0.02]], [0.012, 0.013, 0.013, 0.013, 0.012], 8, steps=4), "#1d1f24", 0.5))
        rest = cushion([0.058, 0.032, 0.27], [s * 0.283, 0.232, 0.0], 0.35, cuts=4)
        frame.append(tint(rest, "#26282e", 0.5))
    frame.append(tint(tube([[0.12, -0.03, 0.02], [0.24, -0.035, 0.03], [0.27, -0.03, 0.03]], [0.004, 0.004, 0.009], 6, steps=2), "#1d1f24", 0.5))
    part("SwivelFrame", *frame)
    # What it turns on: five legs with casters and a post, from the floor up to 0.38.
    base = [tint(lathe([[0, 0.062], [0.034, 0.062], [0.036, 0.07], [0.036, 0.105], [0.028, 0.118], [0.0245, 0.12], [0.0245, 0.24], [0.019, 0.243], [0.019, 0.38], [0, 0.38]], (0, 0, 0), 18), "#2a2b30", 0.4)]
    for k in range(5):
        turn = 72 * k
        leg = box([0.27, 0.026, 0.044], [0.15, 0.082, 0], 0.008, 2)
        bend(leg, lambda x, y, z: [x, y - 0.022 * ease(0.03, 0.285, x), z * (1.05 - 0.45 * ease(0.03, 0.285, x))])
        wheels = [tint(lathe([[0, -0.0085], [0.02, -0.0085], [0.0245, -0.005], [0.0245, 0.005], [0.02, 0.0085], [0, 0.0085]], [0.272, 0.0245, s * 0.0125], 14, [90, 0, 0]), "#1a1a1d", 0.5) for s in (-1, 1)]
        hood = tint(box([0.034, 0.03, 0.012], [0.268, 0.024, 0], 0.005, 1), "#2a2b30", 0.4)
        legs = [tint(leg, "#2a2b30", 0.4), *wheels, hood]
        for thing in legs:
            place(thing, [0, 0, 0], [0, turn, 0])
        base += legs
    part("SwivelBase", *base)
    # Tied silk scarves: one hangs from its own knot at the origin and is 0.08 long.
    def silk(u, v):
        a = math.tau * u
        t = v
        r = 0.006 + 0.022 * math.sin(math.pi * t) ** 0.8
        k = 1 + 0.42 * math.sin(a * 5 + t * 2.5) * math.sin(math.pi * t) ** 0.6
        return [math.cos(a) * r * k * 1.1, -0.075 * t, math.sin(a) * r * k * 0.62]
    cloth_ = grid(30, 9, silk)
    kit._outward(cloth_)
    knot = [tint(ball([0.021, 0.015, 0.018], [0, 0, 0], 10, 7, [0, 0, 20]), "#f2f2f2", 0.6)]
    for s, q in ((-1, 0.5), (1, -0.3)): # The corners that stick out of the knot
        ear = grid(3, 3, lambda u, v: [s * (0.006 + 0.024 * v), 0.004 + 0.01 * v - 0.012 * v * v + 0.003 * math.sin(u * 6), (u - 0.5) * (0.008 + 0.02 * v) + q * 0.01 * v])
        thick = ear.modifiers.new("t", "SOLIDIFY")
        thick.thickness = 0.0012
        apply(ear)
        kit._outward(ear)
        knot.append(tint(ear, "#e8e8e8", 0.6))
    part("Silk", tint(cloth_, lambda p, n: mix("#7c7c7c", "#ffffff", ease(0.35, 1.25, math.hypot(p.x / 1.1, p.z / 0.62) / (0.006 + 0.022 * max(0.01, math.sin(math.pi * min(1, max(0, -p.y / 0.075)))) ** 0.8))), 0.6), *knot)


# --- The pier's taffy

def small_chair():
    """A child's wooden chair, painted coral long ago, 0.62 high, facing +Z."""
    def old(color, bare="#8f7350"):
        def at(p, n):
            chip = ease(0.6, 0.7, speck((p.x * 1.3, p.y * 0.7, p.z * 1.3), 0.018, 3))
            return mix(mix(color, "#000000", 0.22 * (1 - speck(p, 0.05))), bare, 0.85 * chip)
        return at
    coral, wood_ = old("#b0604c"), lambda p, n: mix("#6f5636", "#94774c", speck((p.x * 3, p.y * 0.4, p.z * 3), 0.02))
    seat_ = slab([[-0.128, -0.135], [0.128, -0.135], [0.142, -0.12], [0.155, 0.12], [0.135, 0.145], [0.06, 0.153], [-0.06, 0.153], [-0.135, 0.145], [-0.155, 0.12], [-0.142, -0.12]], 0.022, [0, 0.314, 0], 0.006, [-90, 0, 0], 2)
    finer(seat_, 1)
    bend(seat_, lambda x, y, z: [x, y - 0.007 * max(0, 1 - (x / 0.13) ** 2) * max(0, 1 - ((z + 0.01) / 0.13) ** 2) * (y > 0.31), z])
    made = [tint(seat_, coral, 0.7)]
    leg = lambda foot, top: tube([foot, [f + (t - f) * 0.12 for f, t in zip(foot, top)], [f + (t - f) * 0.45 for f, t in zip(foot, top)], [f + (t - f) * 0.75 for f, t in zip(foot, top)], top], [0.0095, 0.0125, 0.0155, 0.0125, 0.0115], 9, steps=2)
    for s in (-1, 1):
        made.append(tint(leg([s * 0.142, 0, 0.132], [s * 0.118, 0.307, 0.108]), wood_, 0.75))
        made.append(tint(leg([s * 0.136, 0, -0.142], [s * 0.112, 0.307, -0.105]), wood_, 0.75))
        made.append(tint(tube([[s * 0.108, 0.31, -0.118], [s * 0.113, 0.42, -0.128], [s * 0.118, 0.53, -0.146], [s * 0.12, 0.6, -0.16], [s * 0.12, 0.62, -0.164]], [0.0105, 0.012, 0.0115, 0.0105, 0.006], 9, steps=3), wood_, 0.75))
        made.append(tint(tube([[s * 0.136, 0.13, 0.12], [s * 0.13, 0.135, -0.126]], 0.0065, 7, steps=1), wood_, 0.75))
    made.append(tint(tube([[-0.133, 0.133, 0], [0.133, 0.133, 0]], 0.0065, 7, steps=1), wood_, 0.75))
    for y, z, high in ((0.405, -0.127, 0.036), (0.485, -0.139, 0.036), (0.572, -0.155, 0.062)):
        rail = box([0.235, high, 0.011], [0, y, z], 0.004, 2)
        finer(rail, 1)
        bend(rail, lambda x, y_, z_: [x, y_ + (0.01 * (1 - (x / 0.12) ** 2) if high > 0.05 and y_ > y else 0), z_ - 0.022 * (1 - (x / 0.118) ** 2)])
        made.append(tint(rail, coral, 0.7))
    part("SmallChair", *made)


def tin_box():
    """A blue tin with a loose lid, 0.24 by 0.115 by 0.17, its clasp to +Z."""
    def paint(p, n):
        near = max(abs(p.x) / 0.12, abs(p.z) / 0.085)
        rust = ease(0.62, 0.72, speck((p.x, p.y, p.z), 0.02, 3)) * (0.4 + 0.6 * ease(0.93, 1.0, near))
        return mix(mix("#3b5a78", "#2a4258", 1 - speck(p, 0.05)), "#7a5236", rust)
    made = [tint(box([0.236, 0.092, 0.166], [0, 0, 0], 0.012, 3), paint, 0.45)]
    lid = box([0.243, 0.03, 0.173], [0, 0.083, 0], 0.012, 3)
    finer(lid, 1)
    bend(lid, lambda x, y, z: [x, y + (0.004 * max(0, 1 - (x / 0.12) ** 2) * max(0, 1 - (z / 0.085) ** 2) if y > 0.1 else 0), z])
    made.append(tint(lid, paint, 0.45))
    for y, high in ((0.083, 0.02), (0.066, 0.012)):
        made.append(tint(box([0.026, high, 0.003], [0, y, 0.0885], 0.001, 1), worn("#a89468", 0.4, 0.004), 0.45))
    part("MittenBox", *made)


def pier():
    small_chair()
    batch()
    tin_box()
    for name, color, cuff in (("Coral", "#a8503f", "#8a3c30"), ("Teal", "#3f7a74", "#2f5c58"), ("Buff", "#b9a878", "#8f8058"), ("Navy", "#2c3a4c", "#1f2a38")):
        mitten("Mitten" + name, color, cuff)


def batch():
    """A batch of taffy, pulled and folded over itself, about the middle of a slab 0.115 by 0.045 by 0.13. To be dyed."""
    path = []
    for k in range(4): # Four runs beside each other, joined by round ends
        s, x = (1 if k % 2 == 0 else -1), -0.039 + 0.026 * k
        path += [[x + 0.002 * math.sin(k * 2 + i), 0.003 * math.sin(k * 1.7 + i * 0.8), s * (0.042 - 0.0105 * i)] for i in range(9)]
        if k < 3:
            path += [[x + 0.013 - 0.013 * math.cos(q), 0.002, s * (-0.042 - 0.013 * math.sin(q))] for q in [math.pi * j / 5 for j in range(1, 5)]]
    spots = [Vector(p) for p in path]
    rings = []
    for j, spot in enumerate(spots):
        along = (spots[min(j + 1, len(spots) - 1)] - spots[max(j - 1, 0)]).normalized()
        side = along.cross(Vector((0, 1, 0))).normalized()
        up = side.cross(along)
        fat = 0.0155 * (1 if 1 < j < len(spots) - 2 else 0.75)
        rings.append([tuple(spot + (side * math.cos(q) * 0.95 + up * math.sin(q) * 1.2) * fat * (1 + 0.17 * math.cos(3 * q + j * 0.42))) for q in [math.tau * k / 14 for k in range(14)]])
    rope = loft(rings, smooth=70)
    kit._outward(rope)
    batch = [tint(rope, lambda p, n_: mix("#d2d2d2", "#ffffff", ease(0.3, 0.7, speck((p.x * 2, p.y, p.z), 0.012))), 0.35)]
    end = tube([[-0.045, 0.014, 0.03], [-0.015, 0.024, 0.014], [0.018, 0.024, -0.01], [0.046, 0.015, -0.034]], [0.007, 0.0125, 0.0125, 0.006], 10, steps=6)
    batch.append(tint(end, lambda p, n_: mix("#dadada", "#ffffff", speck((p.x, p.y, p.z), 0.01)), 0.35))
    part("Batch", *batch)


# --- Goods and seats that the floors' data places. A second finish is a part of its own, called NAME__2.

GOLD, STEEL = "#d8a848", "#c4c8cd"


def throw_pillow(name, color, piping):
    """A square cushion standing on its edge, 0.38 wide and 0.35 high, its front to +Z."""
    pillow(name, 0.4, 0.13, 0.37, color)
    for thing, way in zip(PARTS[name], (1, -1)): # A little apart, or both sides lie in one plane at the corners
        bend(thing, lambda x, y, z: [x, y + way * 0.002, z])
    rim = []
    for u, v in [(k / 14, 0) for k in range(14)] + [(1, k / 14) for k in range(14)] + [(1 - k / 14, 1) for k in range(14)] + [(0, 1 - k / 14) for k in range(14)]:
        a, c = 2 * u - 1, 2 * v - 1
        rim.append([a * 0.2 * (1 - 0.07 * (1 - c * c) * a ** 6), 0.065, -c * 0.185 * (1 - 0.07 * (1 - a * a) * c ** 6)])
    PARTS[name].append(tint(tube(rim, 0.005, 5, True, steps=1), piping, 0.95))
    for thing in PARTS[name]:
        bend(thing, lambda x, y, z: [x, -z + 0.18 - 0.012 * (1 - abs(z) / 0.185) * (abs(x) / 0.2) ** 2, y - 0.065])
        kit._outward(thing)
    stood(name)


def camera(name, body, top):
    """A 35 mm camera, 0.145 wide, its lens to +Z."""
    skin_ = [tint(box([0.145, 0.058, 0.04], [0, 0.014, 0], 0.012, 3), worn(body, 0.35, 0.003), 0.55)]
    skin_.append(tint(box([0.008, 0.05, 0.012], [-0.058, 0.018, 0.022], 0.004, 2), worn(body, 0.35, 0.003), 0.55))
    ring_ = lambda outline, z, color: tint(lathe(outline, [0.004, 0.044, z], 26, [90, 0, 0]), color, 0.55)
    skin_ += [ring_([[0.0, 0.01], [0.012, 0.0095], [0.0185, 0.012], [0.0205, 0.02], [0.0225, 0.0205]], 0.034, "#0d0f16"), ring_([[0.0285, 0], [0.0295, 0.001], [0.0295, 0.009], [0.0285, 0.01]], 0.03, "#1a1a1c")]
    for k in range(9):
        a = math.tau * k / 9
        skin_.append(tint(box([0.0015, 0.0034, 0.0004], [0.004 + 0.0264 * math.sin(a), 0.042 + 0.0264 * math.cos(a), 0.0553], 0, 1), "#efece2", 0.55))
    skin_.append(tint(box([0.018, 0.009, 0.0012], [0.004, 0.0895, 0.0215], 0.0004, 1), "#141a22", 0.55))
    skin_.append(tint(box([0.01, 0.007, 0.0012], [0.046, 0.0785, 0.0175], 0.0004, 1), "#141a22", 0.55))
    part(name, *skin_)
    steel = [tint(box([0.147, 0.0145, 0.041], [0, 0, 0], 0.006, 2), top, 0.32, 0.55), tint(box([0.147, 0.017, 0.041], [0, 0.071, 0], 0.006, 2), top, 0.32, 0.55)]
    prism_ = slab([[-0.022, 0], [0.022, 0], [0.0135, 0.02], [0.009, 0.0225], [-0.009, 0.0225], [-0.0135, 0.02]], 0.042, [0.004, 0.087, 0], 0.003)
    steel.append(tint(prism_, top, 0.32, 0.55))
    steel.append(tint(lathe([[0.031, 0], [0.033, 0.002], [0.033, 0.012], [0.0295, 0.014], [0.0285, 0.034], [0.026, 0.036], [0.0225, 0.0345], [0.0225, 0.03]], [0.004, 0.044, 0.019], 26, [90, 0, 0]), top, 0.32, 0.55))
    for x, r, h in ((-0.052, 0.0125, 0.009), (0.045, 0.0115, 0.0075), (0.0635, 0.0055, 0.006)):
        steel.append(tint(lathe([[0, 0], [r, 0], [r * 1.02, 0.0015], [r * 0.98, h - 0.001], [r * 0.9, h], [0, h]], [x, 0.088, 0], 18), top, 0.32, 0.55))
    steel.append(tint(slab([[0, -0.003], [0.024, -0.002], [0.025, 0.002], [0, 0.003]], 0.0022, [0.045, 0.0965, 0.002], 0, [90, -25, 0], 1), top, 0.32, 0.55))
    for s in (-1, 1):
        steel.append(tint(tube([[s * 0.0725, 0.074, 0], [s * 0.078, 0.071, 0.002], [s * 0.0775, 0.065, 0.001], [s * 0.0725, 0.067, 0]], 0.0011, 5, steps=2), top, 0.32, 0.55))
    part(name + "__2", *steel)


def folding_camera(name, color):
    """An old folding camera, open and standing, 0.13 high, its lens to +Z."""
    hide = [tint(box([0.092, 0.128, 0.03], [0, 0, -0.03], 0.007, 2), worn(color, 0.35, 0.004), 0.6)]
    hide.append(tint(box([0.074, 0.005, 0.082], [0, 0.0, 0.02], 0.002, 1), worn(color, 0.35, 0.004), 0.6))
    folds_ = []
    for k in range(13): # Bellows
        t = k / 12
        w, h = 0.036 - 0.014 * t - (0.0035 if k % 2 else 0), 0.047 - 0.022 * t - (0.0035 if k % 2 else 0)
        folds_.append([[x * w, 0.063 + y * h - 0.004 * t, -0.016 + 0.052 * t] for x, y in ((-1, -0.88), (-0.88, -1), (0.88, -1), (1, -0.88), (1, 0.88), (0.88, 1), (-0.88, 1), (-1, 0.88))])
    bellows = loft(folds_, smooth=20)
    kit._outward(bellows)
    hide.append(tint(bellows, "#201a18", 0.6))
    hide.append(tint(tube([[-0.026, 0.128, -0.03], [-0.02, 0.139, -0.03], [0.02, 0.139, -0.03], [0.026, 0.128, -0.03]], 0.0035, 6, steps=2), worn(color, 0.35, 0.004), 0.6))
    hide.append(tint(lathe([[0, 0.002], [0.0075, 0.0015], [0.0105, 0.004]], [0, 0.059, 0.0435], 18, [90, 0, 0]), "#0c0e14", 0.6))
    part(name, *hide)
    brass = [tint(box([0.044, 0.05, 0.004], [0, 0.034, 0.036], 0.003, 1), STEEL, 0.32, 0.6), tint(lathe([[0.0225, 0], [0.023, 0.002], [0.021, 0.006], [0.0135, 0.007], [0.0125, 0.0115], [0.0105, 0.0115], [0.0105, 0.004]], [0, 0.059, 0.039], 24, [90, 0, 0]), GOLD, 0.32, 0.6)]
    for s in (-1, 1):
        brass.append(tint(tube([[s * 0.036, 0.09, -0.016], [s * 0.034, 0.045, 0.012], [s * 0.028, 0.006, 0.037]], 0.0018, 5, steps=1), STEEL, 0.32, 0.6))
        brass.append(tint(tube([[s * 0.0365, 0.006, -0.012], [s * 0.032, 0.012, 0.036], [s * 0.022, 0.034, 0.038]], 0.0016, 5, steps=1), STEEL, 0.32, 0.6))
    brass.append(tint(box([0.012, 0.012, 0.012], [0.017, 0.084, 0.037], 0.002, 1), STEEL, 0.32, 0.6))
    brass.append(tint(box([0.09, 0.004, 0.0315], [0, 0.0615, -0.03], 0.001, 1), STEEL, 0.32, 0.6))
    part(name + "__2", *brass)


def mitten(name, color, cuff):
    """One wool mitten lying down, 0.2 long, its fingers to +Z."""
    def body(points, thick):
        thing = tube(points, thick, 14, steps=4)
        bend(thing, lambda x, y, z: [x, y * 0.36, z])
        return thing
    rib = lambda p, n: mix(color, "#000000", 0.3 * (1 - speck((p.x, p.y, p.z * 2.4), 0.006)))
    made = [tint(body([[0, 0, -0.045], [0, 0, 0.0], [0, 0, 0.05], [0.001, 0, 0.09], [0.002, 0, 0.112], [0.002, 0, 0.121]], [0.029, 0.036, 0.038, 0.034, 0.02, 0.008]), rib, 0.95),
            tint(body([[0.018, 0, -0.008], [0.042, 0, 0.018], [0.053, 0, 0.045], [0.056, 0, 0.056]], [0.017, 0.016, 0.0135, 0.006]), rib, 0.95)]
    knit = [[[(0.0335 + 0.0022 * (k % 2)) * wide * math.sin(-math.tau * k / 36), (0.0335 + 0.0022 * (k % 2)) * 0.42 * wide * math.cos(-math.tau * k / 36), z] for k in range(36)] for z, wide in ((-0.092, 0.8), (-0.095, 1.0), (-0.07, 0.98), (-0.042, 0.94), (-0.039, 0.8))]
    band_ = loft(knit, smooth=60)
    kit._outward(band_)
    made.append(tint(band_, cuff, 0.95))
    part(name, *made)
    stood(name)


def bag(name, wide, high, deep, color, trim, strap):
    """A canvas or leather bag with a flap, two straps and a handle. Its front is to +Z."""
    body = cushion([wide, high * 0.93, deep], [0, 0, 0], 0.22, cuts=8)
    bend(body, lambda x, y, z: [x * (1 + 0.04 * math.sin(math.pi * y / high)), y - 0.012 * math.cos(x / wide * math.pi) * ease(high * 0.7, high * 0.9, y), z * (1.08 - 0.25 * ease(high * 0.3, high * 0.95, y))])
    rough_up(body, 0.004, 0.07, wide * 9)
    made = [tint(body, worn(color, 0.3, 0.02), 0.8)]
    def flap(u, v, off=0.0):
        a = math.pi * 0.5 * min(1, v / 0.4)
        x = (u - 0.5) * wide * (0.96 - 0.1 * ease(0.75, 1, v))
        reach = deep * (0.44 if v < 0.4 else 0.46)
        if v < 0.4:
            y, z = high * 0.9 + 0.022 * math.sin(a) + 0.004, -reach + (reach * 2) * v / 0.4
        else:
            t = (v - 0.4) / 0.6
            y, z = high * 0.9 + 0.022 - 0.004 - high * 0.55 * t - 0.012 * t * math.cos((u - 0.5) * 3), reach + 0.006 * math.sin(t * 3) + deep * 0.1 * t
        return [x, y - 0.01 * abs(2 * u - 1) ** 4, z + off]
    lid = grid(12, 14, flap)
    thick = lid.modifiers.new("t", "SOLIDIFY")
    thick.thickness = 0.005
    apply(lid)
    kit._outward(lid)
    made.append(tint(lid, worn(mix(color, "#ffffff", 0.06), 0.25, 0.03), 0.8))
    for s in (-1, 1):
        band_ = grid(1, 14, lambda u, v: flap(0.5 + s * 0.26 + (u - 0.5) * 0.028 / wide, 0.02 + 0.96 * v, 0.0045))
        for v in band_.data.vertices:
            v.co.y += 0.0035 if v.co.z < deep * 0.4 else 0
        thick = band_.modifiers.new("t", "SOLIDIFY")
        thick.thickness = 0.004
        apply(band_)
        kit._outward(band_)
        made.append(tint(band_, trim, 0.8))
        x, y, z = flap(0.5 + s * 0.26, 0.84, 0.009)
        made.append(tint(tube([[x - 0.017, y - 0.012, z], [x + 0.017, y - 0.012, z + 0.001], [x + 0.017, y + 0.012, z - 0.001], [x - 0.017, y + 0.012, z - 0.001], [x - 0.017, y - 0.012, z]], 0.0022, 5, steps=1), GOLD, 0.8))
    made.append(tint(tube([[-wide * 0.15, high * 0.92, 0], [-wide * 0.14, high + 0.015, 0], [0, high + 0.03, 0], [wide * 0.14, high + 0.015, 0], [wide * 0.15, high * 0.92, 0]], 0.0075, 8, steps=3), trim, 0.8))
    if strap: # A long strap lies slack in front of it
        made.append(tint(tube([[-wide * 0.49, high * 0.75, 0], [-wide * 0.54, high * 0.4, 0.02], [-wide * 0.5, 0.01, deep * 0.4], [-wide * 0.2, 0.006, deep * 0.72], [wide * 0.2, 0.006, deep * 0.66], [wide * 0.5, 0.01, deep * 0.4], [wide * 0.54, high * 0.45, 0.01], [wide * 0.49, high * 0.75, 0]], 0.0065, 6, steps=3), trim, 0.8))
    part(name, *made)
    stood(name)


def coffee_things():
    """Paper cups in a stack, a canister and a box of tea, for a coffee corner."""
    cups = []
    for k in range(6):
        y = k * 0.0105
        cups.append(tint(lathe([[0.024, y], [0.0265, y], [0.0375, y + 0.086], [0.0395, y + 0.0865], [0.0398, y + 0.0895], [0.0375, y + 0.0905], [0.0362, y + 0.088], [0.034, y + 0.07]], (0, 0, 0), 24), lambda p, n, y=y: "#d86c9c" if 0.03 < p.y - y < 0.045 and k == 0 else "#f6f0e4", 0.7))
    part("PaperCups", *cups)
    jar = [tint(lathe([[0, 0], [0.041, 0], [0.0445, 0.004], [0.045, 0.012], [0.045, 0.096], [0.0435, 0.102], [0.04, 0.104]], (0, 0, 0), 28), "#d0608f", 0.4)]
    jar.append(tint(lathe([[0.0425, 0.1], [0.0465, 0.101], [0.047, 0.112], [0.043, 0.117], [0.016, 0.119], [0.0125, 0.121], [0.0115, 0.128], [0.0155, 0.134], [0.012, 0.14], [0, 0.1415]], (0, 0, 0), 28), "#b8bcc2", 0.4))
    jar.append(tint(lathe([[0.0452, 0.04], [0.0456, 0.0405], [0.0456, 0.0665], [0.0452, 0.067]], (0, 0, 0), 28), "#f6f0e4", 0.4))
    part("SugarJar", *jar)
    tea = [tint(box([0.16, 0.074, 0.12], [0, 0, 0], 0.003, 1), "#e0a030", 0.7), tint(box([0.166, 0.03, 0.126], [0, 0.0735, 0], 0.003, 1), "#eab64c", 0.7)]
    for z in (0.0605,):
        tea.append(tint(box([0.08, 0.036, 0.001], [0, 0.018, z], 0, 1), "#f6f0e4", 0.7))
        tea.append(tint(slab([[-0.012, 0], [0, -0.01], [0.014, 0.002], [0.002, 0.011]], 0.0008, [0, 0.036, z + 0.001], 0, (0, 0, 0), 1), "#3f7a3c", 0.7))
    for k in range(5): # The tags of the bags hang out
        tea.append(tint(box([0.014, 0.017, 0.0006], [-0.05 + k * 0.024, 0.052, 0.0645 + 0.0004 * k], 0, 1, [4, 0, -8 + k * 5]), "#c8383c" if k % 2 else "#f6f0e4", 0.7))
    part("TeaBox", *tea)


def suitcase():
    """A molded suitcase lying down, 0.66 by 0.42: the half that stays, the lid with its hinge at the origin, and what is packed."""
    shell_color, inside = "#b8583a", "#e8c0a8"
    def half(high, ribs, at_y):
        outer = [[[x, y, z] for x, z in rim] for y, rim in [(at_y(t), kit_rim(0.66 - grow, 0.42 - grow, 0.05)) for t, grow in ((0, 0.05), (0.05, 0.018), (0.14, 0.004), (0.3, 0.0), (1, 0.0))]]
        thing = loft(outer, caps=True, smooth=60)
        kit._outward(thing)
        return tint(thing, worn(shell_color, 0.22, 0.05), 0.5)
    def kit_rim(w, d, r):
        ring = []
        for cx, cz, first in ((w / 2 - r, d / 2 - r, 0), (-w / 2 + r, d / 2 - r, 90), (-w / 2 + r, -d / 2 + r, 180), (w / 2 - r, -d / 2 + r, 270)):
            for k in range(7):
                a = math.radians(first + 15 * k)
                ring.append((cx + r * math.cos(a), cz + r * math.sin(a)))
        return ring[::-1]
    def rim_band(y, high, out, color):
        rings = [[[x, y_, z] for x, z in kit_rim(0.66 + o, 0.42 + o, 0.05)] for y_, o in ((y, -0.004), (y, out), (y + high, out), (y + high, -0.004))]
        thing = loft(rings, caps=False, smooth=30)
        kit._outward(thing)
        return tint(thing, color, 0.5)
    tub = [half(0.166, 0, lambda t: 0.166 * t), rim_band(0.153, 0.015, 0.006, STEEL)]
    tub.append(tint(box([0.622, 0.003, 0.382], [0, 0.1665, 0], 0.001, 1), worn(inside, 0.15, 0.03), 0.5))
    for x in (-0.19, 0.19): # Latches
        tub.append(tint(box([0.046, 0.034, 0.01], [x, 0.128, 0.213], 0.003, 1), STEEL, 0.5))
        tub.append(tint(box([0.018, 0.02, 0.008], [x, 0.135, 0.22], 0.002, 1), "#8c9096", 0.5))
    tub.append(tint(tube([[-0.07, 0.115, 0.21], [-0.068, 0.112, 0.238], [-0.045, 0.108, 0.25], [0.045, 0.108, 0.25], [0.068, 0.112, 0.238], [0.07, 0.115, 0.21]], [0.007, 0.0085, 0.011, 0.011, 0.0085, 0.007], 8, steps=3), "#3a2018", 0.5))
    for x in (-0.07, 0.07):
        tub.append(tint(box([0.024, 0.026, 0.008], [x, 0.102, 0.211], 0.002, 1), STEEL, 0.5))
    for x in (-0.24, 0.24):
        for z in (-0.13, 0.13):
            tub.append(tint(lathe([[0, 0], [0.013, 0], [0.015, 0.004], [0.015, 0.01]], [x, -0.001, z], 12), "#26201c", 0.5))
    part("CaseTub", *tub)
    lid = [half(0.09, 0, lambda t: 0.09 * (1 - t)), rim_band(-0.0, 0.012, 0.006, STEEL)]
    lid.append(tint(box([0.622, 0.002, 0.382], [0, -0.0012, 0], 0.0005, 1), worn(inside, 0.15, 0.03), 0.5))
    for x in (-0.2, 0.2): # Leather straps right round
        path = [[x, 0.012, 0.214], [x, 0.07, 0.2125], [x, 0.0895, 0.195], [x, 0.0925, 0.17], [x, 0.0925, 0], [x, 0.0925, -0.17], [x, 0.0895, -0.195], [x, 0.07, -0.2125], [x, 0.012, -0.214]]
        belt = grid(2, 8, lambda u, v: [path[round(v * 8)][0] + (u - 0.5) * 0.034, path[round(v * 8)][1] + (0.002 if 0 < round(v * 8) < 8 else 0), path[round(v * 8)][2] * 1.012])
        thick = belt.modifiers.new("t", "SOLIDIFY")
        thick.thickness = 0.004
        apply(belt)
        kit._outward(belt)
        lid.append(tint(belt, worn("#7a3420", 0.3, 0.02), 0.5))
        lid.append(tint(tube([[x - 0.02, 0.0975, 0.12], [x + 0.02, 0.0975, 0.12], [x + 0.02, 0.0975, 0.155], [x - 0.02, 0.0975, 0.155], [x - 0.02, 0.0975, 0.12]], 0.0024, 5, steps=1), GOLD, 0.5))
        lid.append(tint(tube([[x, 0.098, 0.155], [x, 0.099, 0.122]], 0.0018, 5, steps=1), GOLD, 0.5))
    for x, z, w, d, turn, color, mark in ((0.03, -0.02, 0.11, 0.075, 12, "#1f8a86", "#f4ecd8"), (-0.1, 0.07, 0.085, 0.085, -18, "#f0b040", "#b8383c"), (0.11, 0.11, 0.08, 0.055, 6, "#f4ecd8", "#30589a"), (-0.07, -0.12, 0.1, 0.06, -7, "#d86c9c", "#f4ecd8")):
        lid.append(tint(box([w, 0.0012, d], [x, 0.0901, z], 0, 1, [0, turn, 0]), color, 0.5))
        lid.append(tint(box([w * 0.7, 0.0006, d * 0.22], [x, 0.0912, z], 0, 1, [0, turn, 0]), mark, 0.5))
    for thing in lid: # About the hinge, at the back
        place(thing, [0, 0, 0.21])
    part("CaseLid", *lid)
    def shirt(x, z, wide, deep, color, button, turn):
        """A folded shirt with its collar to the back."""
        made = []
        for k in range(3):
            thing = cushion([wide - 0.006 * k, 0.018, deep - 0.004 * k], [0, 0.0105 * k, 0], 0.35, cuts=4)
            made.append(tint(thing, worn(color, 0.22, 0.02), 0.85))
        for s in (-1, 1):
            made.append(tint(slab([[0, 0], [s * 0.05, 0.004], [s * 0.034, -0.045]][::s], 0.004, [0, 0.041, -deep * 0.38], 0.001, [-84, 0, 0], 1), mix(color, "#ffffff", 0.12), 0.85))
        for k in range(3):
            made.append(tint(ball([0.008, 0.003, 0.008], [0, 0.0405, -deep * 0.1 + k * deep * 0.2], 7, 4), button, 0.85))
        for thing in made:
            place(thing, [x, 0.169, z], [0, turn, 0])
        return made
    packed = shirt(-0.185, -0.01, 0.2, 0.28, "#2c3a5c", "#e8e0d0", 3) + shirt(0.03, 0.0, 0.19, 0.28, "#f0e6d2", "#8a6a4c", -4)
    street = []
    for k in range(5): # The map, folded like a fan
        street.append(tint(box([0.03, 0.001, 0.16], [0.158 + k * 0.0 + 0.014 * k, 0.1705 + 0.0035 * (k % 2), -0.07], 0, 1, [0, 0, 13 if k % 2 else -13]), "#9cc4b4" if k % 3 else "#e8dcb8", 0.85))
    bottle = lathe([[0, 0], [0.017, 0], [0.02, 0.004], [0.0205, 0.085], [0.018, 0.1], [0.0115, 0.104], [0.0115, 0.125], [0, 0.127]], [0, 0, 0], 16)
    place(bottle, [0.155, 0.188, 0.09], [0, 0, 0])
    bend(bottle, lambda x, y, z: [0.17 + (y - 0.188) * 0.94 + 0.0, 0.1885 + (x - 0.155), z + (y - 0.188) * 0.2])
    kit._outward(bottle)
    packed += street + [tint(bottle, lambda p, n: "#f4f0e4" if p.x > 0.272 else ("#e8622c" if 0.2 < p.x < 0.245 else "#f0b040"), 0.85)]
    part("Packed", *packed)


def seats():
    # A banquet chair for an audience: a gilt frame and red velvet, 0.93 high, facing +Z.
    gilt = []
    for s in (-1, 1):
        gilt.append(tube([[s * 0.205, 0.0, 0.2], [s * 0.198, 0.2, 0.185], [s * 0.196, 0.42, 0.172]], [0.0095, 0.0115, 0.0125], 8, steps=3))
        gilt.append(tube([[s * 0.21, 0.0, -0.225], [s * 0.202, 0.22, -0.193], [s * 0.198, 0.43, -0.18], [s * 0.196, 0.65, -0.2], [s * 0.186, 0.82, -0.232], [s * 0.14, 0.905, -0.25], [0, 0.928, -0.256]], [0.0095, 0.0115, 0.0125, 0.0125, 0.012, 0.012, 0.012], 8, steps=3))
        gilt.append(tube([[s * 0.2, 0.2, 0.185], [s * 0.203, 0.21, -0.19]], 0.007, 6, steps=1))
        for z in (0.2, -0.225):
            gilt.append(tint(lathe([[0, 0], [0.012, 0], [0.0135, 0.004], [0.012, 0.02], [0.0095, 0.022]], [s * (0.205 if z > 0 else 0.21), 0, z], 10), "#26221c", 0.35))
    gilt += [tube([[-0.198, 0.23, 0.1865], [0.198, 0.23, 0.1865]], 0.007, 6, steps=1), tube([[-0.2, 0.25, -0.19], [0.2, 0.25, -0.19]], 0.007, 6, steps=1)]
    gilt.append(box([0.4, 0.022, 0.37], [0, 0.413, -0.003], 0.006, 2))
    gilt = [g if g.data.attributes.get("tint") else tint(g, worn("#c8963c", 0.25, 0.03), 0.35) for g in gilt]
    part("BanquetChair__2", *gilt)
    red = worn("#7c1a22", 0.35, 0.02)
    pad = cushion([0.425, 0.062, 0.405], [0, 0.43, 0.0], 0.3, cuts=7)
    bend(pad, lambda x, y, z: [x * (1 - 0.05 * (0.2 - z) / 0.4), y - 0.014 * max(0, z / 0.2) ** 3 + 0.004 * math.cos(z * 60) * (y > 0.47) * (abs(x) < 0.17), z])
    back = cushion([0.352, 0.33, 0.045], [0, 0, 0], 0.3, cuts=7)
    bend(back, lambda x, y, z: [x * (1 - 0.16 * ease(0.2, 0.34, y)), y, z - 0.03 * (1 - (2 * x / 0.36) ** 2) + (0.004 * math.cos(x * 95) if z > 0 else 0)])
    place(back, [0, 0.545, -0.183], [-9, 0, 0])
    part("BanquetChair", tint(pad, red, 0.92), tint(back, red, 0.92))
    # A stool with a back for a counter, on a round foot, 0.92 high.
    peach = worn("#eaa888", 0.16, 0.03)
    pad = cushion([0.46, 0.095, 0.45], [0, 0.42, 0], 0.4, cuts=7)
    bend(pad, lambda x, y, z: [x * (1 - 0.06 * (0.22 - z) / 0.44), y - 0.02 * max(0, z / 0.22) ** 3, z])
    back = cushion([0.44, 0.35, 0.07], [0, 0, 0], 0.32, cuts=7)
    bend(back, lambda x, y, z: [x * (1 - 0.12 * ease(0.2, 0.36, y)), y, z + 0.05 * (2 * x / 0.44) ** 2])
    place(back, [0, 0.575, -0.215], [-8, 0, 0])
    part("CounterStool", tint(pad, peach, 0.7), tint(back, peach, 0.7))
    steel = [lathe([[0, 0], [0.198, 0], [0.202, 0.006], [0.196, 0.014], [0.08, 0.026], [0.036, 0.04], [0.027, 0.07], [0.0235, 0.09], [0.0235, 0.26], [0.03, 0.262], [0.03, 0.4], [0.06, 0.415], [0.0, 0.418]], (0, 0, 0), 32),
             box([0.3, 0.012, 0.3], [0, 0.412, 0], 0.005, 1), tube([[0, 0.415, -0.1], [0, 0.42, -0.23], [0, 0.47, -0.268], [0, 0.7, -0.283]], 0.012, 8, steps=4), tube([[0.03, 0.4, 0], [0.17, 0.395, 0.03], [0.21, 0.39, 0.03]], [0.004, 0.004, 0.0075], 6, steps=2)]
    part("CounterStool__2", *[tint(t, "#c4c8cd", 0.28, 0.7) for t in steel])


def goods():
    throw_pillow("CushionPink", "#d86c9c", "#a8486f")
    throw_pillow("CushionGold", "#f0b040", "#b97c22")
    throw_pillow("CushionPlum", "#6a3a62", "#43223e")
    camera("CameraBlack", "#1d1f24", "#2c2e34")
    camera("CameraBrown", "#5a3a28", STEEL)
    camera("CameraSilver", "#26282c", STEEL)
    folding_camera("FoldingTan", "#7a5236")
    folding_camera("FoldingBlack", "#1d1f24")
    folding_camera("FoldingWine", "#7a1c3c")
    mitten("Mitten", "#c8383c", "#a02830")
    bag("Satchel", 0.42, 0.26, 0.15, "#4a6a3a", "#5a3a22", True)
    bag("Handbag", 0.29, 0.19, 0.15, "#7a5236", "#4a2e1c", False)
    coffee_things()
    suitcase()
    seats()


def arcade():
    """An arcade machine under a cloth cover, 0.82 by 1.95 by 0.88, its front to +Z. The cloth is tight over the sign and
    the controls, and hangs in folds below them."""
    rows = [1.95, 1.94, 1.915, 1.87, 1.78, 1.64, 1.48, 1.3, 1.16, 1.08, 1.02, 0.95, 0.84, 0.68, 0.5, 0.32, 0.17, 0.06]
    around = 96

    def front(y): # How far out the cloth is over the sign, the glass and the controls
        side = ((1.95, 0.27), (1.88, 0.37), (1.72, 0.35), (1.56, 0.245), (1.36, 0.24), (1.12, 0.29), (1.05, 0.432), (0.94, 0.436), (0.8, 0.37), (0.0, 0.395))
        for (a, za), (b, zb) in zip(side, side[1:] + ((-1, 0.39),)):
            if a >= y >= b:
                return za + (zb - za) * ease(0, 1, (a - y) / (a - b))
        return za

    def square(wide, deep_f, deep_b, turn):
        """Points at even steps round a square with soft corners, counterclockwise from the middle of the front."""
        fine = []
        for k in range(721):
            a = -math.tau * k / 720
            c, s_ = math.cos(a), math.sin(a)
            fine.append(Vector((math.copysign(abs(s_) ** 0.24, s_) * wide, 0, math.copysign(abs(c) ** 0.24, c) * (deep_f if c > 0 else deep_b))))
        far = [0.0]
        for a, b in zip(fine, fine[1:]):
            far.append(far[-1] + (b - a).length)
        out, at = [], 0
        for k in range(around):
            want = far[-1] * k / around
            while far[at + 1] < want:
                at += 1
            out.append(fine[at].lerp(fine[at + 1], (want - far[at]) / max(1e-9, far[at + 1] - far[at])))
        return out

    def ring(j, y):
        shrink = {0: 0.0, 1: 0.9, 2: 0.975}.get(j, 1.0)
        tie = max(0.0, 1.0 - abs(y - 0.8) / 0.16) # Drawn in where the cord goes round
        spots = square((0.365 - 0.022 * tie) * max(shrink, 0.001), front(y) * max(shrink, 0.001), 0.38 * max(shrink, 0.001), 0)
        low = ease(1.05, 0.05, y)
        out = []
        for k, spot in enumerate(spots):
            u = math.tau * k / around
            near = min(1, abs(abs(spot.x) / 0.365 - 1) + abs(abs(spot.z) / (front(y) if spot.z > 0 else 0.38) - 1)) # 0 at a corner
            wave = math.sin(u * 9 + 1.6 * math.sin(u * 3 + 0.7) + 0.5 * math.sin(y * 2.1 + u * 2))
            fold = (1 - abs(wave) ** 0.8 * 1.5) * (0.45 + 0.8 * speck((spot.x, 0.3, spot.z), 0.16))
            push = low * (0.042 * fold + 0.008 + 0.024 * (1 - ease(0, 0.4, near))) * (1 - 0.85 * tie)
            if j > 2:
                drag = math.sin((near * 1.0 + (1.95 - y) * 1.6) * 16) * ease(0.55, 0.1, near) * ease(1.2, 1.7, y) # Creases down from the top corners
                push += 0.005 * drag + 0.012 * (speck((spot.x, y * 0.7, spot.z), 0.17, 5) - 0.5)
                push -= 0.016 * ease(0.1, 0.9, near) * math.sin(math.pi * min(1, max(0, (1.9 - y) / 0.85))) # Slack between its edges
            way = spot.normalized() if spot.length > 0.01 else Vector((0, 0, 0))
            hem = 0.02 * math.sin(u * 3 + 0.5) + 0.003 * fold if j == len(rows) - 1 else 0
            top = -0.012 * (1 - shrink) if j < 3 else 0
            out.append([spot.x + way.x * push, y + hem + top, spot.z + way.z * push])
        return out
    cloth = loft([ring(j, y) for j, y in enumerate(rows)][::-1], smooth=70)
    kit._outward(cloth)
    thin(cloth, 2600)

    def dust(p, n):
        base = mix("#949186", "#7f7c70", speck(p, 0.12))
        base = mix(base, "#a8a59a", 0.6 * ease(0.5, 1.0, n.y))
        u = math.atan2(p.x, p.z)
        deep = math.sin(u * 9 + 1.6 * math.sin(u * 3 + 0.7) + 0.5 * math.sin(p.y * 2.1 + u * 2))
        base = mix(base, "#4e4b43", 0.45 * ease(1.1, 0.3, p.y) * ease(0.5, 0.0, abs(deep))) # Shade in the folds
        return mix(base, "#57544a", 0.55 * ease(0.35, 0.0, p.y) * (0.6 + 0.4 * speck(p, 0.05)))
    cord = loft([[[spot.x * k, 0.8 + h + 0.012 * math.sin(n / around * math.tau * 2), spot.z * k] for n, spot in enumerate(square(0.355, front(0.8) + 0.012, 0.392, 0))]
                  for h, k in ((-0.016, 0.99), (-0.008, 1.02), (0.008, 1.02), (0.016, 0.99))], smooth=60)
    kit._outward(cord)
    part("Covered", tint(cloth, dust, 0.95), tint(cord, "#5d4a30", 0.85), tint(box([0.66, 0.12, 0.7], [0, 0, 0], 0.01, 1), "#131210", 0.8))


SETS = {
    "arcade": (arcade, "arcade_cover", "An arcade machine under a cloth cover"),
    "goods": (goods, "mall_goods", "Cushions, cameras, a mitten, bags, paper cups, a suitcase with its clothes, a banquet chair and a counter stool"),
    "gym": (gym, "gym_things", "Fruit, shoes, a robe, a jacket, umbrellas, a duck, a palm, a sandwich, a hat and an alarm clock"),
    "coats": (coats, "gym_coats", "A yellow raincoat and a blue track top, hanging from hooks, and both folded"),
    "foley": (foley, "theater_noisemakers", "A small door, a train whistle, a siren, a slapstick, a ratchet, a flexatone and a rain drum"),
    "magic": (magic, "mall_magic_things", "A rubber chicken, a bitten carrot, paper flowers, a bear, tied silk and the seat of an office chair"),
    "pier": (pier, "pier_fun_things", "A batch of pulled taffy, a small painted chair, a blue tin and mittens"),
}

if __name__ == "__main__":
    asked = [a for a in sys.argv[1:] if a in SETS] or list(SETS)
    for key in asked:
        start(3)
        make_, name, about = SETS[key]
        make_()
        for title, things in PARTS.items():
            print(title, sum(len(f.vertices) - 2 for t in things for f in t.data.polygons))
        save(name, about, shade=0.6, parts=dict(PARTS))
        PARTS.clear()
