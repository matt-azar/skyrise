#!/usr/bin/env python3
"""Makes furniture and other household things: the vault shelter's range, couch and crib, the lobby's club chair.

  tools/assets/house_things.py [NAME...]    All of them, or some, as art/models/NAME/
"""
from stock_kit import *

MADE = {}


def model(description: str, **more):
    def keep(make):
        MADE[make.__name__] = (make, description, more)
        return make
    return keep


ENAMEL = "#c9ccc4"


@model("An enameled electric range from the 1950s with a pot on it, 0.9 wide. Its kettle is apart, with the spout at +X")
def shelter_range():
    enamel = worn(ENAMEL, "#b3b5a8", 0.09, 1, 0.55, 0.85)

    def white(thing, color=enamel, rough=0.3):
        return tint(thing, color, rough)
    tint(box([0.84, 0.07, 0.6], [0, 0, -0.02], 0.004), "#1c1e1e", 0.6)
    white(box([0.9, 0.83, 0.655], [0, 0.065, -0.0225], 0.018, 2))
    top = box([0.92, 0.03, 0.71], [0, 0.888, 0], 0.012, 2)
    white(top, "#d4d6ce")
    white(box([0.92, 0.27, 0.05], [0, 0.915, -0.325], 0.02, 3))
    white(box([0.62, 0.11, 0.008], [0, 1.02, -0.299], 0.004), "#3a423a", 0.5)
    steel(box([0.64, 0.13, 0.004], [0, 1.01, -0.3005], 0.002), "#b8bab8")
    clock = lathe([[0.036, 0], [0.04, 0.0], [0.041, 0.005], [0.036, 0.007]], [0, 1.075, -0.295], 28, [90, 0, 0])
    steel(clock)
    tint(cylinder(0.037, 0.003, [0, 1.075, -0.296], 0, 28, [90, 0, 0]), "#ece8d8", 0.5)
    for a, long, wide in ((-50, 0.021, 0.004), (60, 0.03, 0.0028)):
        tint(place(box([wide, long, 0.001], [0, 0, 0], 0), [0, 1.075, -0.292], [0, 0, a]), "#1c1e1e", 0.5)
    for i in range(12):
        a = math.tau * i / 12
        tint(place(box([0.002, 0.006, 0.0008], [0, 0.028, 0], 0), [0, 1.075, -0.2925], [0, 0, math.degrees(a)]), "#1c1e1e", 0.5)
    for x in (-0.2, 0.2): # Salt and flour lamps, as such ranges had: two small covers.
        steel(box([0.09, 0.05, 0.004], [x, 1.05, -0.293], 0.002), "#8d908c")
    for x, z in ((-0.22, -0.16), (-0.22, 0.08), (0.22, -0.16), (0.22, 0.08)):
        steel(lathe([[0.107, 0], [0.121, 0], [0.12, 0.004], [0.11, 0.005], [0.105, -0.002]], [x, 0.917, z], 28))
        tint(cylinder(0.106, 0.002, [x, 0.9165, z], 0, 24), "#202222", 0.6)
        coil = [((0.018 + 0.0128 * k / 12) * math.cos(math.tau * k / 12), 0, (0.018 + 0.0128 * k / 12) * math.sin(math.tau * k / 12)) for k in range(12 * 6 + 1)]
        tint(tube(coil, 0.0046, 3, steps=1), "#2a2624", 0.6).data.transform(Matrix.Translation((x, 0.923, z)))
    for x in (-0.3, -0.1, 0.1, 0.3):
        steel(cylinder(0.034, 0.004, [x, 0.8, 0.305], 0.001, 20, [90, 0, 0]))
        tint(place(lathe([[0, 0], [0.027, 0], [0.026, 0.012], [0.02, 0.018], [0.018, 0.024], [0, 0.026]], sides=16), [x, 0.8, 0.308], [90, 0, 0]), "#1c1e1e", 0.35)
        tint(box([0.009, 0.046, 0.018], [x, 0.777, 0.33], 0.003), "#1c1e1e", 0.35)
        tint(box([0.0025, 0.012, 0.001], [x, 0.808, 0.3485], 0), "#ece8d8", 0.5)
    steel(box([0.9, 0.006, 0.006], [0, 0.735, 0.307], 0.002))
    door = box([0.8, 0.45, 0.032], [0, 0.225, 0.318], 0.014, 3)
    white(door)
    white(box([0.7, 0.35, 0.006], [0, 0.25, 0.334], 0.005, 2), "#bfc2b8")
    steel(box([0.34, 0.16, 0.006], [0, 0.35, 0.336], 0.004, 2))
    tint(box([0.31, 0.13, 0.004], [0, 0.365, 0.339], 0.002), "#121414", 0.12)
    white(box([0.8, 0.12, 0.03], [0, 0.092, 0.317], 0.012, 2)) # The drawer below.
    for y in (0.633, 0.165):
        steel(tube([(-0.25, y, 0.33), (-0.25, y, 0.362), (-0.235, y, 0.372), (0.235, y, 0.372), (0.25, y, 0.362), (0.25, y, 0.33)], 0.0085, 8, steps=1))
    pot = lathe([[0, 0], [0.128, 0.0], [0.138, 0.008], [0.14, 0.02], [0.142, 0.19], [0.148, 0.194], [0.149, 0.2], [0.144, 0.2], [0.137, 0.19], [0.134, 0.02], [0, 0.014]], [0.22, 0.927, 0], 32)
    dull = worn("#9aa29a", "#70766e", 0.04, 2, 0.45, 0.8)
    steel(pot, dull, 0.4)
    for side in (-1, 1):
        steel(tube([(0.22 + side * 0.14, 1.075, -0.035), (0.22 + side * 0.175, 1.085, -0.03), (0.22 + side * 0.18, 1.087, 0), (0.22 + side * 0.175, 1.085, 0.03), (0.22 + side * 0.14, 1.075, 0.035)], 0.006, 6, steps=2), "#8b938a")
    lid = lathe([[0.15, 0.0], [0.15, 0.005], [0.12, 0.018], [0.06, 0.028], [0.0, 0.03]], [0.22, 1.127, 0], 32)
    steel(lid, dull, 0.4)
    tint(lathe([[0.008, 0], [0.009, 0.01], [0.019, 0.017], [0.019, 0.026], [0.01, 0.031], [0, 0.032]], [0.22, 1.155, 0], 14), "#1c1e1e", 0.4)
    kettle = [tint(lathe([[0, 0], [0.1, 0], [0.113, 0.008], [0.117, 0.03], [0.112, 0.065], [0.095, 0.1], [0.066, 0.124], [0.054, 0.13], [0.054, 0.134], [0, 0.134]], sides=28), "#7f8a80", 0.3)]
    kettle.append(tint(lathe([[0.052, 0.133], [0.052, 0.138], [0.035, 0.147], [0, 0.151]], sides=22), "#8c978d", 0.3))
    kettle.append(tint(lathe([[0.006, 0.148], [0.007, 0.156], [0.014, 0.162], [0.012, 0.172], [0, 0.175]], sides=12), "#16171a", 0.35))
    kettle.append(tint(tube([(0.085, 0.045, 0), (0.118, 0.062, 0), (0.138, 0.098, 0), (0.158, 0.13, 0)], [0.024, 0.019, 0.0125, 0.0105], 12, steps=3), "#7f8a80", 0.3))
    kettle.append(steel(tube([(0, 0.108, -0.088), (0, 0.17, -0.1), (0, 0.212, -0.07), (0, 0.222, -0.035)], 0.004, 6, steps=2)))
    kettle.append(steel(tube([(0, 0.108, 0.088), (0, 0.17, 0.1), (0, 0.212, 0.07), (0, 0.222, 0.035)], 0.004, 6, steps=2)))
    kettle.append(tint(tube([(0, 0.219, -0.047), (0, 0.226, 0), (0, 0.219, 0.047)], 0.011, 9, steps=3), "#16171a", 0.4))
    for thing in kettle:
        place(thing, [-0.22, 0.925, 0.08])
    return {"Kettle": kettle}


@model("A doctor's examination couch with paper on it, 1.9 long with its head at -Z")
def examination_couch():
    white = "#c9ccc4"
    for x in (-0.29, 0.29):
        for z in (-0.84, 0.84):
            tint(tube([(x, 0.02, z), (x, 0.62, z)], 0.019, 12, steps=1), white, 0.35)
            tint(lathe([[0.0, 0], [0.024, 0], [0.026, 0.008], [0.022, 0.03], [0.019, 0.034]], [x, 0, z], 12), "#1c1e1e", 0.7)
        tint(tube([(x, 0.2, -0.84), (x, 0.2, 0.84)], 0.013, 10, steps=1), white, 0.35)
        tint(box([0.03, 0.05, 1.84], [x, 0.595, 0], 0.006), white, 0.35)
    for z in (-0.84, 0.0, 0.84):
        tint(tube([(-0.29, 0.2, z), (0.29, 0.2, z)], 0.013, 10, steps=1), white, 0.35)
        tint(box([0.58, 0.05, 0.03], [0, 0.595, z], 0.006), white, 0.35)
    hide = lambda p, n: mix("#3f5a50", "#2b4038", ease(0.45, 0.8, speck(p, 0.12, 2)))

    def pad(size, at, turn=(0, 0, 0), dents=0.004):
        thing = kit.box(size, [0, 0, 0], 0.028, 3)
        thing = grain(thing, hide, "leather", 0.45, 0.14)
        for side in (0.012, size[1] - 0.012): # Piping round both edges.
            w, d = size[0] / 2 - 0.004, size[2] / 2 - 0.004
            r = 0.03
            path = []
            for cx, cz, first in ((w - r, d - r, 0), (-w + r, d - r, 1), (-w + r, -d + r, 2), (w - r, -d + r, 3)):
                for k in range(4):
                    a = math.pi / 2 * (first + k / 3)
                    path.append((cx + r * math.cos(a), side, cz + r * math.sin(a)))
            grain(place(tube(path, 0.0045, 5, closed=True, steps=1), at, turn), "#2f463e", "leather", 0.45, 0.14)
        return place(thing, at, turn)
    pad([0.68, 0.1, 1.33], [0, 0.642, 0.28])
    pad([0.68, 0.1, 0.55], [0, 0.648, -0.665], [8, 0, 0])
    tint(tube([(-0.25, 0.61, -0.5), (-0.25, 0.64, -0.7)], 0.008, 6, steps=1), white, 0.35)
    pillow = cushion([0.46, 0.085, 0.3], [0, 0.765, -0.76], 0.42, [8, 0, 0], 6)
    grain(pillow, "#e4e2d8", "cloth", 0.9, 0.1)
    # The paper, off a roll at the head.
    paper = grid(4, 22, lambda u, v: [(u - 0.5) * 0.5, 0.7445 + 0.0025 * math.sin(v * 46) * math.sin(u * 5 + v * 9), 0.93 - 1.31 * v])
    tint(paper, "#eceae0", 0.9)
    fall = grid(4, 4, lambda u, v: [(u - 0.5) * 0.5, 0.744 - 0.12 * (1 - v), 0.948 - 0.018 * v ** 2])
    tint(fall, "#e2e0d6", 0.9)
    for x in (-0.28, 0.28):
        steel(slab([(-0.02, 0), (0.02, 0), (0.012, 0.09), (-0.012, 0.09)], 0.005, [x, 0.62, -0.972], 0.001, [0, 90, 0]))
    tint(cylinder(0.034, 0.5, [-0.25, 0.69, -0.972], 0.002, 18, [0, 0, -90]), "#eceae0", 0.9)
    steel(cylinder(0.006, 0.58, [-0.29, 0.69, -0.972], 0.001, 8, [0, 0, -90]))
    # A step to climb up by.
    tint(box([0.6, 0.022, 0.24], [0, 0.21, 0.64], 0.006), "#3a423a", 0.7)


@model("A white iron hospital crib with bedding, 1.1 long")
def hospital_crib():
    white = worn("#c9ccc4", "#a9aa9e", 0.05, 4, 0.6, 0.85)

    def bar(points, thick=0.013, sides=8, steps=1):
        return tint(tube(points, thick, sides, steps=steps), white, 0.35)
    for z in (-0.53, 0.53): # Each end is one bent tube.
        bar([(-0.295, 0.07, z), (-0.295, 0.5, z), (-0.295, 0.86, z), (-0.28, 0.925, z), (-0.23, 0.95, z), (0, 0.955, z), (0.23, 0.95, z), (0.28, 0.925, z), (0.295, 0.86, z), (0.295, 0.5, z), (0.295, 0.07, z)], 0.0155, 10, 2)
        bar([(-0.295, 0.33, z), (0.295, 0.33, z)])
        for i in range(5):
            x = -0.2 + i * 0.1
            bar([(x, 0.33, z), (x, 0.953, z)], 0.006, 6)
    for x in (-0.295, 0.295):
        for y, thick in ((0.35, 0.011), (0.945, 0.014)):
            bar([(x, y, -0.515), (x, y, 0.515)], thick)
        for i in range(10):
            z = -0.459 + i * 0.102
            bar([(x, 0.35, z), (x, 0.945, z)], 0.006, 6)
        bar([(x, 0.3, -0.53), (x, 0.3, 0.53)], 0.012)
        for z in (-0.49, 0.49): # The rods the side slides on.
            steel(tube([(x * 1.06, 0.3, z), (x * 1.06, 0.97, z)], 0.0045, 6, steps=1))
            steel(box([0.03, 0.03, 0.03], [x * 1.03, 0.91, z], 0.005))
        for z in (-0.53, 0.53):
            steel(cylinder(0.012, 0.05, [x, 0.035, z], 0.002, 8))
            tint(lathe([[0, -0.011], [0.026, -0.011], [0.031, -0.006], [0.031, 0.006], [0.026, 0.011], [0, 0.011]], [x + 0.012, 0.031, z], 14, [90, 0, 0]), "#1b1b1b", 0.7)
            for s in (-1, 1):
                steel(box([0.022, 0.04, 0.003], [x + 0.008, 0.03, z + s * 0.016], 0.001))
    tint(box([0.56, 0.02, 1.03], [0, 0.31, 0], 0.004), white, 0.35)
    grain(cushion([0.555, 0.1, 1.03], [0, 0.325, 0], 0.12, cuts=6), "#dcdacd", "cloth", 0.9, 0.1)
    grain(cushion([0.36, 0.07, 0.24], [0, 0.415, -0.36], 0.4, cuts=5), "#eceae2", "cloth", 0.9, 0.1)

    def wool(u, v):
        x = (u - 0.5) * 0.6
        side = max(0, abs(x) - 0.255)
        z = 0.52 - 0.72 * v
        return [math.copysign(min(abs(x), 0.255 + side * 0.35), x), 0.436 - side * 1.5 + 0.006 * math.sin(v * 13 + u * 4) * math.sin(u * 7) + 0.008 * ease(0.9, 1.0, v), z]
    blue = lambda p, n: mix("#8a9ab0", "#74849a", speck(p, 0.05, 3))
    cover = grid(12, 14, wool)
    grain(cover, blue, "knit", 0.95, 0.08)
    fold = grid(12, 4, lambda u, v: [wool(u, 1)[0] * 1.004, wool(u, 1)[1] + 0.008 * math.sin(v * math.pi) + 0.007, -0.2 + 0.13 * v])
    grain(fold, "#e6e6de", "cloth", 0.9, 0.1)


@model("A club chair with a walnut frame and leather cushions, seat 0.46 high")
def walnut_club_chair():
    wood = lambda p, n: mix("#5e3c24", "#3a2415", ease(0.4, 0.75, speck((p.x * 2, p.y * 0.5, p.z * 0.5), 0.07, 5)))

    def timber(thing):
        return grain(thing, wood, rough=0.4)
    for side in (-1, 1):
        x = side * 0.285
        timber(tube([(x, 0.0, 0.265), (x, 0.3, 0.25), (x, 0.6, 0.235)], [0.011, 0.019, 0.016], 10, steps=3))
        timber(tube([(x, 0.0, -0.31), (x, 0.3, -0.255), (x, 0.55, -0.265), (x, 0.62, -0.28)], [0.011, 0.019, 0.017, 0.015], 10, steps=3))
        for z in (0.265, -0.31):
            brass(lathe([[0, 0], [0.0125, 0], [0.0155, 0.03], [0.014, 0.032]], [x, 0, z], 10))
        # The arm: a paddle, wider at the front.
        rings = []
        for k in range(9):
            t = k / 8
            z = 0.315 - 0.64 * t
            wide = 0.036 - 0.014 * ease(0.1, 0.8, t) - 0.012 * (k == 0)
            thick = 0.013 - 0.004 * (k == 0)
            y = 0.625 - 0.012 * ease(0.0, 0.25, 0.25 - t) - 0.012 * ease(0.6, 1, t)
            rings.append([(x + side * 0.004 + wide * math.copysign(abs(math.cos(a)) ** 0.7, math.cos(a)), y + thick * math.copysign(abs(math.sin(a)) ** 0.8, math.sin(a)), z) for a in (math.tau * i / 12 for i in range(12))])
        timber(loft(rings, smooth=60))
        timber(box([0.022, 0.05, 0.52], [x, 0.31, -0.005], 0.007))
    for z, y in ((0.245, 0.31), (-0.26, 0.31)):
        timber(box([0.57, 0.05, 0.024], [0, y, z], 0.007))
    timber(place(box([0.56, 0.045, 0.02], [0, 0.4, 0], 0.007), [0, 0.445, -0.255], [-12, 0, 0]))
    for x in (-0.2, 0, 0.2):
        timber(place(box([0.03, 0.42, 0.012], [0, 0, 0], 0.004), [x, 0.43, -0.262], [-12, 0, 0]))
    hide = lambda p, n: mix("#74401f", "#60331a", ease(0.35, 0.8, speck(p, 0.09, 3)))

    def pad(wide, high, deep, at, turn, tufts):
        nx, nz = 14, 12

        def top(u, v):
            x, z = (u - 0.5) * 2, (v - 0.5) * 2
            edge = (1 - abs(x) ** 7) * (1 - abs(z) ** 7)
            y = high * (0.6 + 0.4 * edge ** 0.5)
            for tx, tz in tufts:
                y -= 0.02 * math.exp(-(((x - tx) * wide / 2) ** 2 + ((z - tz) * deep / 2) ** 2) / 0.0011)
            corner = 0.028 * (abs(x) ** 6) * (abs(z) ** 6)
            return [x * (wide / 2 - corner), y, z * (deep / 2 - corner)]
        upper = grid(nx, nz, lambda u, v: top(u, 1 - v))
        rim = [top(i / nx, 0) for i in range(nx)] + [top(1, j / nz) for j in range(nz)] + [top(1 - i / nx, 1) for i in range(nx)] + [top(0, 1 - j / nz) for j in range(nz)]
        rows = []
        for y, out in ((0.0, -0.02), (0.012, 0.0), (0.035, 0.005), (high * 0.6, 0.0)):
            rows.append([(p[0] * (1 + out / wide * 2), y if y < high * 0.55 else p[1], p[2] * (1 + out / deep * 2)) for p in rim])
        wall = loft([row[::-1] for row in rows], caps=False, smooth=70)
        under = mesh([(p[0] * (1 - 0.04 / wide), 0, p[2] * (1 - 0.04 / deep)) for p in rim], [tuple(range(len(rim)))], "under")
        kit._outward(under)
        made = [grain(t, hide, "leather", 0.42, 0.12) for t in (upper, wall, under)]
        for y in (0.012, high * 0.6):
            path = [(p[0] * (1 + 0.003 / wide), y if y < 0.02 else p[1], p[2] * (1 + 0.003 / deep)) for p in rim[::2]]
            made.append(grain(tube(path, 0.0045, 5, closed=True, steps=1), "#4c2512", "leather", 0.42, 0.12))
        for tx, tz in tufts:
            made.append(grain(ball((0.02, 0.01, 0.02), (tx * wide / 2, top((tx + 1) / 2, (tz + 1) / 2)[1] + 0.002, tz * deep / 2), 8, 5), "#6a3518", "leather", 0.42, 0.12))
        for thing in made:
            place(thing, at, turn)
    pad(0.53, 0.125, 0.52, [0, 0.342, 0.01], [-2, 0, 0], [(-0.45, 0), (0.45, 0)])
    pad(0.53, 0.115, 0.46, [0, 0.665, -0.305], [78, 0, 0], [(-0.45, -0.35), (0.45, -0.35), (0, 0.15)])


TONIC = ["#2f6a58", "#8a4a1c", "#5a3a78", "#b8862c", "#a8c4c8", "#201c22"]


@model("Six barbers' bottles of colored glass with stoppers and blank labels, each a part standing at the origin", shade=0.35)
def barber_bottles():
    """Tonic0 to Tonic5. Each label's front is `wide` from the middle, and 0.44 of `tall` is its middle: see barber_tonics.gd."""
    parts = {}
    for i, color in enumerate(TONIC):
        w, h = 0.036 + 0.004 * (i % 3), 0.13 + 0.02 * (i % 2)
        # The body stays `w` wide behind the label. What changes is the foot, the shoulder, the neck and the sides.
        foot = [[(0, 0.004), (w * 0.8, 0.0), (w * 0.92, 0.004), (w * 0.84, 0.012), (w, h * 0.17)],
                [(0, 0.004), (w * 0.9, 0.0), (w, 0.006), (w, h * 0.17)],
                [(0, 0.004), (w * 1.12, 0.0), (w * 1.18, 0.006), (w * 1.1, 0.016), (w, h * 0.19)],
                [(0, 0.004), (w * 0.95, 0.0), (w * 1.08, 0.004), (w * 1.08, 0.011), (w, 0.017)],
                [(0, 0.004), (w * 0.92, 0.0), (w, 0.005), (w, h * 0.17)],
                [(0, 0.004), (w * 0.9, 0.0), (w * 1.05, 0.006), (w * 0.98, 0.012), (w * 1.05, 0.018), (w, 0.025)]][i]
        top = [[(w, h * 0.7), (w * 0.95, h * 0.82), (w * 0.72, h * 0.95), (w * 0.42, h * 1.03), (0.0125, h * 1.12), (0.0115, h + 0.04), (0.0165, h + 0.043), (0.0165, h + 0.05), (0, h + 0.05)],
               [(w, h * 0.74), (w * 0.98, h * 0.8), (w * 0.55, h * 0.88), (0.0145, h * 0.93), (0.0135, h + 0.036), (0.018, h + 0.039), (0.018, h + 0.05), (0, h + 0.05)],
               [(w, h * 0.7), (w * 0.88, h * 0.78), (w * 0.6, h * 0.86), (w * 0.52, h * 0.93), (w * 0.36, h * 1.02), (0.0125, h + 0.025), (0.0125, h + 0.043), (0.017, h + 0.045), (0.017, h + 0.05), (0, h + 0.05)],
               [(w, h * 0.7), (w, h * 0.78), (w * 1.05, h * 0.8), (w * 1.05, h * 0.84), (w * 0.8, h * 0.87), (w * 0.42, h * 0.93), (0.0125, h), (0.012, h + 0.04), (0.017, h + 0.044), (0.017, h + 0.05), (0, h + 0.05)],
               [(w, h * 0.72), (w * 0.99, h * 0.78), (w * 0.7, h * 0.9), (w * 0.45, h * 0.95), (0.0135, h), (0.013, h + 0.042), (0.018, h + 0.044), (0.018, h + 0.05), (0, h + 0.05)],
               [(w, h * 0.7), (w * 1.05, h * 0.73), (w * 0.98, h * 0.77), (w * 1.04, h * 0.8), (w * 0.85, h * 0.88), (w * 0.5, h * 0.95), (0.013, h), (0.013, h + 0.04), (0.0185, h + 0.043), (0.0185, h + 0.05), (0, h + 0.05)]][i]
        sides = 24
        glass = lathe(foot + top, sides=sides, sharp=50)

        def shape(x, y, z, i=i, w=w, h=h):
            far = math.hypot(x, z)
            if far < 1e-5 or y > h * 0.98:
                return [x, y, z]
            a = math.atan2(x, z)
            by = 1.0
            body = 1 - ease(h * 0.82, h * 0.98, y)
            if i == 1: # Square with cut corners.
                c = max(abs(math.sin(a)), abs(math.cos(a)))
                by = min(1 / c, 1.16) * body + 1 - body
            elif i == 4: # Eight flat sides.
                c = math.cos((a + math.pi / 8) % (math.pi / 4) - math.pi / 8)
                by = 1 / c * body + 1 - body
            elif i in (0, 3) and abs(a) > 0.95: # Ribs, but not behind the label.
                by = 1 + 0.035 * math.cos(a * 12) * body
            return [x * by, y, z * by]
        bend(glass, shape)
        tint(glass, lambda p, n, c=color, h=h: mix(c, "#ffffff", 0.18 * ease(h * 0.86, h * 0.92, p.y)), 0.1)
        surface = bpy.data.materials.get("bottle_glass")
        if surface is None:
            paint(glass, "#ffffff", 0.1, clear=0.13, fit="keep")
            surface = glass.data.materials[0]
            surface.name = "bottle_glass"
        glass.data.materials.clear()
        glass.data.materials.append(surface)
        whole = [glass]
        if i == 4: # Across three of the flat sides.
            corner = lambda u: (round_(u * 6) - 3) * math.pi / 8
            far = lambda u: (w + 0.0009) / (math.cos(math.pi / 8) if round_(u * 6) % 2 == 0 else 1)
            label = grid(6, 1, lambda u, v: [far(u) * math.sin(corner(u)), h * (0.2 + 0.48 * v), far(u) * math.cos(corner(u))])
        elif i == 1:
            label = grid(1, 1, lambda u, v: [(u - 0.5) * 1.6 * w, h * (0.2 + 0.48 * v), w + 0.0009])
        else:
            label = grid(10, 1, lambda u, v: [(w + 0.0009) * math.sin((u - 0.5) * 1.9), h * (0.2 + 0.48 * v), (w + 0.0009) * math.cos((u - 0.5) * 1.9)])
        whole.append(tint(label, "#e9dcb8", 0.8))
        y = h + 0.048
        caps = [[(0.0, 0), (0.012, 0.0), (0.014, 0.004), (0.009, 0.008), (0.017, 0.017), (0.019, 0.024), (0.014, 0.033), (0, 0.036)],
                [(0, -0.012), (0.02, -0.012), (0.0205, -0.01), (0.0205, 0.018), (0.018, 0.021), (0, 0.022)],
                [(0, 0), (0.013, 0), (0.0145, 0.004), (0.008, 0.01), (0.013, 0.016), (0.009, 0.03), (0.004, 0.036), (0, 0.037)],
                [(0, 0), (0.016, 0), (0.018, 0.004), (0.01, 0.009), (0.008, 0.013), (0.014, 0.02), (0.0145, 0.026), (0.01, 0.032), (0, 0.035)],
                [(0, 0), (0.0165, 0), (0.017, 0.004), (0.012, 0.012), (0.006, 0.018), (0.006, 0.03), (0.003, 0.034), (0, 0.035)],
                [(0, 0), (0.017, 0), (0.0185, 0.003), (0.0185, 0.01), (0.011, 0.013), (0.015, 0.022), (0.011, 0.031), (0, 0.034)]][i]
        cap = lathe(caps, [0, y, 0], 14)
        whole.append(brass(cap, "#b89048", 0.3) if i != 1 else tint(cap, "#1c1917", 0.4))
        whole.append(brass(lathe([[0.0125, 0], [0.0145, 0], [0.0145, 0.004], [0.0125, 0.004]], [0, h + 0.028, 0], 14), "#b89048", 0.3))
        parts[f"Tonic{i}"] = whole
    return parts


@model("Three sandbags for a stage, tied at the neck, 0.3 high")
def stage_sandbags():
    dice = random.Random(4)
    for k, (x, z, yaw, lean) in enumerate(((-0.0, 0.15, 10, 4), (-0.09, -0.15, 70, -6), (-0.31, 0.03, 130, 8))):
        bag = lathe([[0, 0.0], [0.09, 0.0], [0.13, 0.012], [0.148, 0.05], [0.147, 0.1], [0.125, 0.155], [0.08, 0.195], [0.042, 0.215], [0.03, 0.226], [0.034, 0.238], [0.056, 0.262], [0.062, 0.275], [0.04, 0.268], [0.0, 0.25]], sides=22)

        def slump(x_, y, z_, k=k):
            a, r = math.atan2(z_, x_), math.hypot(x_, z_)
            low = 1 - ease(0.02, 0.16, y)
            fold = 0.05 * math.sin(a * 9 + k) * ease(0.1, 0.2, y) + 0.16 * math.sin(a * 7 + 2 * k) * ease(0.225, 0.26, y)
            by = 1 + fold + 0.07 * math.sin(a * 2 + k) * low
            return [x_ * by * 1.06, y, z_ * by * 0.94]
        bend(bag, slump)
        rough_up(bag, 0.006, 0.07, k)
        for v in bag.data.vertices:
            v.co.y = max(0.0, v.co.y)
        canvas = lambda p, n, k=k: mix("#a08a62", "#6a5a40", ease(0.4, 0.8, speck(p, 0.08, k)) + 0.4 * (1 - ease(0, 0.05, p.y)))
        made = [grain(bag, canvas, "cloth", 0.9, 0.08)]
        for y in (0.223, 0.2295):
            made.append(grain(ring(0.036, 0.005, (0, y, 0), sides=14, around=5), "#c6b48a", "rope", 0.9, 0.05))
        made.append(grain(tube([(0.034, 0.225, 0), (0.06, 0.2, 0.01), (0.1, 0.17, 0.0), (0.115, 0.12, 0.015)], 0.0045, 5, steps=2), "#c6b48a", "rope", 0.9, 0.05))
        made.append(tint(slab([(-0.022, 0), (0.022, 0), (0.022, 0.032), (-0.022, 0.032)], 0.002, [0, 0.075, 0.1415], 0, [-4, 0, 0]), "#e3dcc6", 0.8))
        for thing in made:
            place(thing, [x, 0, z], [0, yaw - 80, 0])


@model("Two rolls of painted scenery standing on end, tied with tape, 2.1 m high")
def scenery_rolls():
    for x, z, r, high, color, inner, turns in ((-0.12, 0.035, 0.11, 1.9, "#7a2430", "#c9b48c", 5), (0.12, -0.035, 0.09, 2.1, "#2a4a5a", "#d3c7a6", 4)):
        n = turns * 18
        outer = []
        for k in range(n + 1):
            a = math.tau * k / 18
            far = 0.018 + (r - 0.018) * k / n
            outer.append((far * math.cos(a), far * math.sin(a)))
        rows = [[(px * f, y, pz * f) for px, pz in outer] for y, f in ((0.0, 1.0), (0.03, 0.99), (high * 0.5, 1.0), (high - 0.03, 0.995), (high, 1.02))]
        # Only the last turn is seen from outside, so the turns inside show on the top alone.
        count = len(outer)
        last = count - 19
        body = mesh([p for row in rows for p in row[last:]], [(j * 19 + i, j * 19 + i + 1, (j + 1) * 19 + i + 1, (j + 1) * 19 + i)[::-1] for j in range(4) for i in range(18)], "roll", 60)
        made = [grain(body, lambda p, nn, c=color: mix(c, "#1c1a1a", 0.35 * ease(0.45, 0.8, speck((p.x, p.y * 0.25, p.z), 0.06, 3))), "cloth", 0.9, 0.12)]
        strip = mesh([(px * f, high + dy, pz * f) for px, pz in outer for f, dy in ((1.0, 0.0), (max(0.2, 1 - 0.004 / max(0.004, math.hypot(px, pz))), 0.0))], [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(n)], "edge", 60)
        made.append(grain(strip, inner, "cloth", 0.9, 0.12))
        made.append(tint(lathe([[0, high - 0.03], [r * 0.99, high - 0.03]][::-1], sides=18), "#2a2320", 0.95))
        made.append(grain(cylinder(0.016, high + 0.12, [0, 0.01, 0], 0.003, 10), "#7a5a34"))
        for y in (high * 0.2, high * 0.55, high * 0.86):
            made.append(tint(lathe([[r * 1.0, -0.012], [r * 1.025, -0.011], [r * 1.025, 0.011], [r * 1.0, 0.012]], [0, y, 0], 18), "#e9ddc2", 0.8))
            made.append(tint(ball((0.03, 0.022, 0.016), (0, y, r * 1.04), 8, 5), "#ddd0b2", 0.8))
            for s in (-1, 1):
                made.append(tint(tube([(0, y, r * 1.05), (s * 0.03, y + 0.012, r * 1.07), (s * 0.028, y - 0.012, r * 1.06), (0, y, r * 1.05)], 0.003, 4, steps=2), "#e9ddc2", 0.8))
        for thing in made:
            place(thing, [x, 0, z])


@model("A keeper's dresser of old dark wood with plates, cups and a jug, 2.05 high")
def cellar_dresser():
    old = lambda p, n: mix("#5e4a34", "#33271b", ease(0.35, 0.75, speck((p.x * 0.4, p.y, p.z), 0.08, 4)) * 0.9 + 0.3 * (1 - ease(0, 0.12, p.y)))
    dark = lambda p, n: mix("#4c3b29", "#2b2118", ease(0.35, 0.75, speck(p, 0.07, 9)))

    def timber(thing, color=old):
        return grain(thing, color, rough=0.7, tile=0.3)
    timber(box([1.56, 0.76, 0.42], [0, 0.08, 0], 0.004))
    timber(box([1.6, 0.09, 0.46], [0, 0, 0.0], 0.006), dark)
    timber(box([1.66, 0.035, 0.52], [0, 0.855, 0], 0.009))
    for x in (-0.79, -0.265, 0.265, 0.79):
        timber(box([0.05, 0.765, 0.03], [x if abs(x) < 0.5 else x * 0.985, 0.09, 0.225], 0.004), dark)
    timber(box([1.6, 0.04, 0.03], [0, 0.815, 0.225], 0.004), dark)
    for k, x in enumerate((-0.52, 0, 0.52)):
        w = 0.455
        timber(box([w, 0.13, 0.022], [x, 0.68, 0.23], 0.006)) # A drawer.
        iron(tube([(x - 0.045, 0.752, 0.24), (x - 0.045, 0.74, 0.262), (x + 0.045, 0.74, 0.262), (x + 0.045, 0.752, 0.24)], 0.005, 6, steps=2), "#2b3131")
        for sx in (-1, 1):
            timber(box([0.062, 0.56, 0.022], [x + sx * (w / 2 - 0.031), 0.105, 0.23], 0.005))
            iron(box([0.012, 0.055, 0.008], [x - (w / 2 + 0.004) * (1 if k < 2 else -1), 0.2 if sx < 0 else 0.53, 0.243], 0.002), "#2b3131")
        for y, h in ((0.105, 0.075), (0.605, 0.06)):
            timber(box([w - 0.12, h, 0.0215], [x, y, 0.23], 0.005))
        timber(box([w - 0.12, 0.44, 0.01], [x, 0.17, 0.222], 0.002), dark)
        side = 1 if k < 2 else -1
        iron(lathe([[0, 0], [0.008, 0], [0.007, 0.01], [0.015, 0.018], [0.014, 0.027], [0, 0.03]], [x + side * (w / 2 - 0.032), 0.43, 0.241], 10, [90, 0, 0]), "#2b3131")
    # Boards at the back, each a little apart, and the shelves.
    timber(box([1.56, 1.1, 0.01], [0, 0.89, -0.215], 0), dark)
    for i in range(9):
        timber(box([0.166, 1.1, 0.016], [-0.688 + i * 0.172, 0.89, -0.205], 0.003))
    for x in (-0.78, 0.78):
        side = slab([(-0.2, 0.89), (0.03, 0.89), (0.05, 1.1), (0.045, 1.95), (0.01, 2.02), (-0.2, 2.02)], 0.03, [x, 0, 0], 0.004, [0, -90, 0])
        timber(side)
    for y in (1.27, 1.63):
        timber(box([1.535, 0.026, 0.23], [0, y, -0.085], 0.004))
        timber(box([1.535, 0.012, 0.012], [0, y + 0.024, 0.005], 0.003), dark)
    timber(box([1.6, 0.03, 0.29], [0, 2.0, -0.07], 0.007))
    timber(box([1.54, 0.07, 0.02], [0, 1.935, 0.035], 0.004), dark)
    glaze, line = "#cdc8ba", "#4a6a78"
    for r in range(2):
        for i in range(6):
            if r and i == 4:
                continue
            blue = not r and i == 3
            size = 1.0 - 0.08 * ((i + r) % 3 == 1)
            plate = lathe([[0, 0.0], [0.062, 0.0], [0.07, 0.004], [0.1, 0.012], [0.122, 0.02], [0.123, 0.0225], [0.12, 0.0235], [0.099, 0.0165], [0.072, 0.009], [0, 0.0065]], sides=24)
            tint(plate, lambda p, n, b=blue: line if (b and math.hypot(p.x, p.z) > 0.085) or (not b and 0.115 < math.hypot(p.x, p.z) < 0.1225) else glaze, 0.3)
            place(plate, [-0.6 + i * 0.24, 1.302 + r * 0.36 + 0.112 * size, -0.15], [76, 0, 0], size)
    for i, x in enumerate((-0.62, -0.46, -0.3)):
        y, dents = 0.89, 0.0
        cup = lathe([[0, 0.003], [0.026, 0.0], [0.029, 0.006], [0.037, 0.03], [0.041, 0.07], [0.0385, 0.07], [0.034, 0.03], [0.025, 0.01], [0, 0.008]], [x, y, 0.06 + 0.02 * (i % 2)], 18)
        tint(cup, "#b9b7a6", 0.3)
        grip = tube([(0.037, 0.055, 0), (0.06, 0.056, 0), (0.063, 0.035, 0), (0.034, 0.018, 0)], 0.0045, 6, steps=3)
        tint(place(grip, [x, y, 0.06 + 0.02 * (i % 2)], [0, 35 + 40 * i, 0]), "#b9b7a6", 0.3)
    jug = lathe([[0, 0.004], [0.075, 0.0], [0.082, 0.008], [0.108, 0.07], [0.112, 0.11], [0.096, 0.16], [0.063, 0.2], [0.053, 0.225], [0.06, 0.25], [0.056, 0.25], [0.047, 0.225], [0.05, 0.2], [0, 0.19]], sides=26)
    bend(jug, lambda x, y, z: [x + 0.02 * ease(0.21, 0.25, y) * max(0, x) / 0.06 * (1 if abs(z) < 0.03 else 0.3), y, z])
    tint(place(jug, [0.45, 0.89, 0.02], [0, 200, 0]), lambda p, n: mix("#6a5238", "#3f2f20", ease(0.99, 1.07, p.y + 0.02 * speck(p, 0.03, 2))), 0.35)
    grip = tube([(-0.055, 0.235, 0), (-0.1, 0.235, 0), (-0.125, 0.19, 0), (-0.103, 0.12, 0)], [0.009, 0.009, 0.008, 0.01], 8, steps=3)
    tint(place(grip, [0.45, 0.89, 0.02], [0, 200, 0]), "#5a4632", 0.35)
    crock = lathe([[0, 0], [0.07, 0], [0.076, 0.008], [0.076, 0.12], [0.07, 0.128], [0.07, 0.14], [0.075, 0.142], [0.075, 0.15], [0.066, 0.158], [0.012, 0.162], [0.012, 0.17], [0.018, 0.176], [0.01, 0.186], [0, 0.187]], [0.14, 0.89, -0.03], 22)
    tint(crock, lambda p, n: mix("#c2b795", "#8c6f48", ease(1.0, 1.03, p.y)), 0.35)
    grain(box([0.24, 0.02, 0.17], [-0.05 - 0.01, 0.89, 0.09], 0.006, turn=(0, 12, 0)), "#7d5f3c", rough=0.8)


def steamer_trunk(w, h, d, hide, at, turn, slats="#6b4a2c"):
    """A flat trunk with wooden slats, caps on its corners and a lock."""
    made = [grain(box([w - 0.012, h * 0.68, d - 0.012], [0, 0.0, 0], 0.006), worn(hide, "#241c16", 0.1, w * 9, 0.45, 0.85), "leather", 0.6, 0.18)]
    made.append(grain(box([w - 0.008, h * 0.3, d - 0.008], [0, h * 0.695, 0], 0.012, 2), worn(hide, "#241c16", 0.1, h * 9, 0.45, 0.85), "leather", 0.6, 0.18))
    seam = h * 0.6875
    for y in (seam - 0.021, seam + 0.003):
        made.append(brass(box([w + 0.002, 0.018, d + 0.002], [0, y, 0], 0.003), "#6e5a34", 0.5))
    wood_ = lambda p, n: mix(slats, "#3a2818", ease(0.35, 0.8, speck(p, 0.06, 2)))
    for x in (-w * 0.32, w * 0.32) if w < 0.7 else (-w * 0.36, -w * 0.12, w * 0.12, w * 0.36):
        for y, high in ((0.012, seam - 0.035), (seam + 0.022, h - seam - 0.03)):
            for z in (-1, 1):
                made.append(grain(box([0.044, high, 0.012], [x, y, z * (d / 2 + 0.001)], 0.003), wood_))
        made.append(grain(box([0.044, 0.012, d - 0.03], [x, h - 0.008, 0], 0.003), wood_))
        for z in (-1, 1):
            made.append(brass(box([0.05, 0.022, 0.024], [x, h - 0.018, z * (d / 2 - 0.006)], 0.004), "#8a7040", 0.45))
    for x in (-1, 1):
        for z in (-1, 1):
            for y in (0, h - 0.052):
                made.append(brass(box([0.056, 0.054, 0.056], [x * (w / 2 - 0.024), y, z * (d / 2 - 0.024)], 0.01, 2), "#8a7040", 0.45))
        strap = tube([(x * (w / 2 - 0.002), h * 0.42, -0.07), (x * (w / 2 + 0.018), h * 0.42, -0.05), (x * (w / 2 + 0.02), h * 0.38, 0), (x * (w / 2 + 0.018), h * 0.42, 0.05), (x * (w / 2 - 0.002), h * 0.42, 0.07)], [0.008, 0.009, 0.011, 0.009, 0.008], 6, steps=2)
        made.append(grain(strap, "#4a2c18", "leather", 0.6, 0.08))
        for z in (-0.07, 0.07):
            made.append(brass(box([0.012, 0.034, 0.026], [x * (w / 2 + 0.001), h * 0.42 - 0.017, z], 0.004), "#8a7040", 0.45))
    front = d / 2
    made.append(brass(box([0.075, 0.085, 0.008], [0, seam - 0.075, front + 0.003], 0.004), "#9a7c44", 0.4))
    made.append(brass(box([0.045, 0.06, 0.012], [0, seam - 0.025, front + 0.008], 0.005), "#a98a4c", 0.4))
    made.append(tint(cylinder(0.006, 0.002, [0, seam - 0.052, front + 0.0065], 0, 8, [90, 0, 0]), "#1a1512", 0.5))
    for x in (-w * 0.24, w * 0.24):
        made.append(brass(box([0.03, 0.055, 0.01], [x, seam - 0.03, front + 0.006], 0.003), "#9a7c44", 0.4))
    return [place(thing, at, turn) for thing in made]


@model("Three old trunks and a case, one on another, 1 m wide and high. Their backs are at z = 0.02")
def trunk_stack():
    steamer_trunk(1.0, 0.48, 0.55, "#4a382b", [0, 0, 0.3], [0, 0, 0])
    steamer_trunk(0.8, 0.34, 0.46, "#33463e", [0.05, 0.486, 0.3], [0, 7, 0], "#7a5a38")
    steamer_trunk(0.56, 0.2, 0.38, "#6a3d28", [-0.04, 0.832, 0.3], [0, -9, 0])
    for x, y, z, turn, w, h, color, roll in ((0.24, 0.13, 0.578, 0, 0.1, 0.07, "#cdbb92", 6), (-0.13, 0.55, 0.552, 7, 0.07, 0.09, "#b9a680", -9)): # Labels.
        label = grid(1, 1, lambda u, v: [(u - 0.5) * w, (v - 0.5) * h, 0])
        tint(place(place(label, turn=[0, 0, roll]), [x, y + h / 2, z + 0.004], [0, turn, 0]), color, 0.85)


@model("A crate and a hamper with a coil of rope on it, for a stage's stores, 0.9 high")
def stage_crates():
    pine = lambda p, n: mix("#8a6238", "#5a3f24", ease(0.35, 0.8, speck((p.x * 0.3, p.y * 2, p.z), 0.1, 3)))
    for y in range(4):
        for z in (-1, 1):
            grain(box([0.68, 0.112, 0.018], [0, 0.012 + y * 0.12, z * 0.232], 0.004), pine, rough=0.7, tile=0.35)
        for x in (-1, 1):
            grain(box([0.018, 0.112, 0.45], [x * 0.33, 0.012 + y * 0.12, 0], 0.004), pine, rough=0.7, tile=0.35)
    for i in range(4):
        grain(box([0.7, 0.018, 0.12], [0, 0.488, -0.1875 + i * 0.125], 0.004), pine, rough=0.7, tile=0.35)
    tint(box([0.64, 0.46, 0.44], [0, 0.015, 0], 0), "#1c1510", 0.9)
    for x in (-1, 1):
        for z in (-1, 1):
            grain(box([0.07, 0.486, 0.018], [x * 0.313, 0, z * 0.25], 0.004), "#6f4d2c", rough=0.7, tile=0.35)
            for y in (0.06, 0.19, 0.31, 0.43):
                iron(ball(0.012, (x * 0.313, y, z * 0.2595), 6, 4), "#3a332c", 0.5)
        strap = tube([(x * 0.341, 0.34, -0.08), (x * 0.36, 0.33, -0.07), (x * 0.368, 0.28, 0), (x * 0.36, 0.33, 0.07), (x * 0.341, 0.34, 0.08)], 0.009, 6, steps=2)
        grain(strap, "#b9a06a", "rope", 0.9, 0.05)
    # The hamper: woven sides that bulge, a lid and two straps.
    cane = lambda p, n: mix("#a98a55", "#6d5430", ease(0.3, 0.75, 0.5 + 0.5 * math.sin(p.y * 330) * math.sin((p.x + p.z) * 150)))
    rows = []
    for y, out in ((0.51, 0.0), (0.56, 0.006), (0.68, 0.014), (0.8, 0.008), (0.815, 0.004)):
        rows.append([[q[0] + 0.03, y, q[2] + 0.02] for q in rounded(0.48 + out * 2, 0.42 + out * 2, 0.035, y, 3)])
    wicker = loft(rows, smooth=60)
    finer(wicker, 1)
    grain(wicker, cane, "rope", 0.85, 0.05)
    lid = loft([[[q[0] + 0.03, y, q[2] + 0.02] for q in rounded(w, d, 0.04, y, 3)] for y, w, d in ((0.818, 0.505, 0.445), (0.85, 0.51, 0.45), (0.872, 0.48, 0.42), (0.878, 0.3, 0.26))], smooth=60)
    grain(lid, cane, "rope", 0.85, 0.05)
    for y, w, d in ((0.515, 0.49, 0.43), (0.812, 0.505, 0.445), (0.824, 0.512, 0.452)):
        grain(place(tube([(q[0], y, q[2]) for q in rounded(w, d, 0.04, y, 3)], 0.008, 6, closed=True, steps=1), [0.03, 0, 0.02]), "#8c6d40", "rope", 0.85, 0.03)
    for x in (-0.13, 0.13):
        grain(tube([(x + 0.03, 0.62, 0.262), (x + 0.03, 0.83, 0.252), (x + 0.03, 0.872, 0.225), (x + 0.03, 0.887, 0.02)], 0.011, 4, steps=1), "#4a2c18", "leather", 0.6, 0.08)
        brass(box([0.034, 0.04, 0.01], [x + 0.03, 0.72, 0.258], 0.003), "#9a7c44")
    coil = [((0.082 + 0.028 * (k / 90 % 1)) * math.cos(math.tau * k / 18), 0.892 + 0.017 * (k / 18) + 0.004 * math.sin(k * 1.7), (0.082 + 0.028 * (k / 90 % 1)) * math.sin(math.tau * k / 18)) for k in range(18 * 5)]
    grain(place(tube(coil, 0.0105, 6, steps=1), [0.02, 0, 0.02]), lambda p, n: mix("#c6b083", "#8f7a52", speck(p, 0.02, 1)), "rope", 0.9, 0.04)


@model("A pair of polished lace-up boots, 0.2 high with their toes at +Z", faces=1500)
def laced_boots():
    leather_ = lambda p, n: mix("#231e1b", "#15110f", ease(0.4, 0.8, speck(p, 0.05, 2)))
    for side in (-1, 1):
        rings = []
        for z, w, low, high in ((-0.118, 0.022, 0.024, 0.05), (-0.112, 0.031, 0.02, 0.085), (-0.09, 0.036, 0.018, 0.1), (-0.04, 0.036, 0.018, 0.1), (0.0, 0.036, 0.017, 0.088), (0.04, 0.041, 0.016, 0.07), (0.08, 0.044, 0.016, 0.057), (0.11, 0.041, 0.016, 0.051), (0.13, 0.032, 0.017, 0.045), (0.141, 0.018, 0.02, 0.035)):
            shift = side * 0.006 * ease(-0.02, 0.12, z)
            row = []
            for i in range(14):
                a = math.tau * i / 14
                c, s_ = math.cos(a), math.sin(a)
                row.append((shift + w * math.copysign(abs(c) ** 0.8, c), (low + high) / 2 + (high - low) / 2 * math.copysign(abs(s_) ** (0.55 if s_ < 0 else 1.0), s_), z))
            rings.append(row)
        foot = loft(rings, smooth=70)
        shaft = loft([[(rx * math.cos(-math.tau * i / 14), y, zc + rz * math.sin(-math.tau * i / 14)) for i in range(14)] for y, rx, rz, zc in ((0.05, 0.034, 0.05, -0.062), (0.095, 0.0335, 0.047, -0.062), (0.12, 0.034, 0.042, -0.068), (0.16, 0.039, 0.045, -0.07), (0.196, 0.041, 0.047, -0.07), (0.202, 0.039, 0.045, -0.07), (0.196, 0.036, 0.042, -0.07), (0.17, 0.034, 0.04, -0.07))], caps=False, smooth=70)
        hole = tint(lathe([[0, 0], [0.034, 0]][::-1], [0, 0.172, -0.07], 12), "#0c0a09", 0.9)
        parts = [tint(foot, leather_, 0.22), tint(shaft, leather_, 0.22), hole]
        sole = [(0.0, 0.147), (0.022, 0.14), (0.039, 0.118), (0.0475, 0.08), (0.044, 0.035), (0.036, 0.0), (0.036, -0.06), (0.036, -0.1), (0.022, -0.123), (0.0, -0.126)]
        outline = sole + [(-x, z) for x, z in sole[-2:0:-1]]
        flat = slab([(x + side * 0.006 * ease(-0.02, 0.12, z), -z) for x, z in outline][::1], 0.009, round=0)
        parts.append(tint(place(flat, [0, 0.0145, 0], [-90, 0, 0]), "#0e0c0b", 0.6))
        parts.append(tint(box([0.07, 0.013, 0.062], [0, 0, -0.09], 0.004), "#0e0c0b", 0.6))
        for k in range(6): # Laces up the front.
            t = k / 5
            y, z = 0.082 + 0.108 * t, 0.022 - 0.042 * ease(0, 0.6, t) - 0.003 * t
            lean = 0.007 if k % 2 else -0.007
            parts.append(tint(tube([(-0.0155, y + lean, z - 0.004), (0, y, z + 0.004), (0.0155, y - lean, z - 0.004)], 0.0022, 4, steps=1), "#2c2622", 0.7))
        for thing in parts:
            place(thing, [side * 0.062, 0, 0], [0, side * 4, 0])


@model("A snow globe with a tower in it, on a turned base. Its glass is up to the script. The tower stands on y = 0.032")
def tower_globe():
    wood = lambda p, n: mix("#4e2f1c", "#2c190e", ease(0.35, 0.8, speck((p.x, p.y * 3, p.z), 0.02, 3)))
    grain(lathe([[0, 0], [0.0395, 0], [0.0425, 0.0015], [0.0425, 0.006], [0.04, 0.0085], [0.0385, 0.012], [0.0365, 0.019], [0.0375, 0.0225], [0.0385, 0.0255], [0.037, 0.029], [0.034, 0.03], [0, 0.03]], sides=36), wood, rough=0.35, tile=0.1)
    brass(lathe([[0.034, 0.029], [0.0365, 0.0295], [0.0365, 0.0325], [0.0345, 0.034], [0.032, 0.034]], sides=36), "#b08a44", 0.35)
    plate = grid(6, 1, lambda u, v: [0.0392 * math.sin((u - 0.5) * 0.62), 0.0105 + 0.009 * v, 0.0392 * math.cos((u - 0.5) * 0.62) - 0.0006 * v])
    brass(plate, "#b08a44", 0.35)
    inside = [tint(lathe([[0.0335, 0.0], [0.031, 0.0035], [0.022, 0.0055], [0.011, 0.0075], [0, 0.0078]], sides=28), "#eef1f2", 0.9)]
    rough_up(inside[0], 0.0007, 0.012, 2)
    stone, dark = "#6b6058", "#3d3733"
    for w, low, high in ((0.0145, 0.004, 0.018), (0.0125, 0.018, 0.041), (0.0098, 0.041, 0.05), (0.0068, 0.05, 0.0555), (0.004, 0.0555, 0.0588)):
        inside.append(tint(box([w, high - low, w], [0, low, 0], 0.0003), stone, 0.7))
        inside.append(tint(box([w + 0.0011, 0.0007, w + 0.0011], [0, high - 0.0004, 0], 0), "#e8ecee", 0.9)) # Snow on each ledge.
        if w > 0.006:
            n = int(w / 0.0024)
            for i in range(n): # Windows in dark stripes.
                x = (i - (n - 1) / 2) * w / n
                for turn in (0, 90, 180, 270):
                    inside.append(tint(place(box([w / n * 0.4, (high - low) * 0.86, 0.0003], [x, low + (high - low) * 0.05, w / 2], 0), turn=[0, turn, 0]), dark, 0.4))
    inside.append(steel(tube([(0, 0.058, 0), (0, 0.0655, 0)], [0.0007, 0.0002], 5, steps=1), "#8d8a86"))
    for x, z, h in ((0.016, 0.012, 0.013), (-0.018, 0.008, 0.016), (0.012, -0.017, 0.014), (-0.011, -0.018, 0.011), (0.022, -0.004, 0.01), (-0.008, 0.021, 0.009)): # Firs with snow on them.
        for k in range(3):
            r, y = 0.0042 * (1 - k * 0.26) * h / 0.013, 0.004 + h * (0.12 + 0.27 * k)
            inside.append(tint(lathe([[r * 0.2, 0.0006], [r, 0], [r * 0.45, h * 0.2], [0, h * 0.36]], [x, y, z], 8), lambda p, n: "#e4eaec" if n.y > 0.35 and speck(p, 0.0016, 3) > 0.42 else "#2f4a38", 0.9))
    for thing in inside:
        place(thing, [0, 0.032, 0])
    return {"Inside": inside}


@model("A sailor's fiddle and its bow, thinned from the hotel's violin. Its lowest point is y = 0", faces=3400, shade=0.01)
def sailors_fiddle():
    bpy.ops.import_scene.gltf(filepath=str(ROOT / "art/models/hotel_violin/hotel_violin.gltf"))
    for whole in [t for t in bpy.context.scene.objects if t.type == "MESH"]:
        if whole.name.startswith("colors"):
            bpy.data.objects.remove(whole)
            continue
        whole.data.transform(Matrix.Translation((0, -0.4425, -0.008)) @ TO_BLENDER.inverted() @ whole.matrix_world)
        whole.parent = None
        whole.matrix_world = Matrix.Identity(4)
        data = whole.data
        colors = data.color_attributes[0]
        for number, surface in enumerate(data.materials): # One shape for each finish, with its color in the points.
            shader = surface.node_tree.nodes["Principled BSDF"]
            base = shader.inputs["Base Color"].default_value[:3] if not shader.inputs["Base Color"].links else (1, 1, 1)
            faces = [face for face in data.polygons if face.material_index == number]
            points = sorted({v for face in faces for v in face.vertices})
            place_of = {v: i for i, v in enumerate(points)}
            shown = {}
            for face in faces:
                for loop in face.loop_indices:
                    v = data.loops[loop].vertex_index
                    shown[v] = colors.data[loop if colors.domain == "CORNER" else v].color[:3]
            part = mesh([data.vertices[v].co for v in points], [[place_of[v] for v in face.vertices] for face in faces], "part", 45)
            tint(part, "#ffffff", round_(shader.inputs["Roughness"].default_value, 2), round_(shader.inputs["Metallic"].default_value, 1))
            for i, v in enumerate(points):
                part.data.attributes["tint"].data[i].vector = [c * b * 0.62 for c, b in zip(shown[v], base)] # Darker, as it has been to sea.
        bpy.data.objects.remove(whole)


def main() -> None:
    for name in sys.argv[1:] or list(MADE):
        start()
        make, description, more = MADE[name]
        save(name, description, parts=make(), **more)


if __name__ == "__main__":
    main()
