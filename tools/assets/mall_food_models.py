#!/usr/bin/env python3
"""Shapes the food of the mall's food court, all in art/models/mall_food/ with a node for each piece.

  tools/assets/mall_food_models.py

`FoodCourt.piece("BunTop")` gives one. Burger layers are as high as `HEIGHTS` in burger_line.gd says.
"""
from tint_kit import *


def disk(radius, height, at=(0, 0, 0), sides=20, wobble=0.0, dome=0.0, seed=0, rings=4):
    """A soft-edged round slice."""
    sides, rings = fewer(sides, 8), fewer(rings, 2)
    points, faces = [(0, 0, 0)], []
    outline = [(radius * 0.94, 0), (radius, height * 0.35), (radius * 0.985, height * 0.75)]
    outline += [(radius * (1 - k / rings) * 0.95, height + dome * (1 - (1 - k / rings) ** 2)) for k in range(rings)]
    for r, y in outline:
        for i in range(sides):
            a = math.tau * i / sides
            far = r * (1 + wobble * (speck((math.cos(a), math.sin(a), 0), 0.5, seed) - 0.5) * 2)
            points.append((far * math.sin(a), y, far * math.cos(a)))
    points.append((0, height + dome, 0))
    for i in range(sides):
        n = (i + 1) % sides
        faces.append((0, 1 + n, 1 + i))
        for j in range(len(outline) - 1):
            a = 1 + j * sides
            faces.append((a + i, a + n, a + sides + n, a + sides + i))
        last = 1 + (len(outline) - 1) * sides
        faces.append((last + i, last + n, len(points) - 1))
    return place(mesh(points, faces, "disk", 70), at)


def bun(top):
    if not top:
        body = lathe([[0, 0], [0.044, 0], [0.05, 0.003], [0.0535, 0.009], [0.053, 0.015], [0.05, 0.0195], [0, 0.02]], sides=26, sharp=80)
        rough_up(body, 0.0012, 0.03)
        return [tint(body, lambda p, n: mix("#f6e2b4", mix("#b9702a", "#d99a4c", speck(p, 0.02)), step(0.0195, 0.014, p.y)) if n.y > -0.5 else "#c98a40", 0.7)]
    dome = [[0, 0.0], [0.049, 0.0], [0.053, 0.004], [0.0545, 0.011], [0.051, 0.02], [0.043, 0.0285], [0.031, 0.0335], [0.016, 0.036], [0, 0.0365]]
    body = lathe(dome, sides=28, sharp=80)
    rough_up(body, 0.0014, 0.035, 2)
    tint(body, lambda p, n: mix("#e2ab5c", mix("#a4561c", "#c0722c", speck(p, 0.018)), step(0.005, 0.022, p.y)) if n.y > -0.5 else "#f6e2b4", 0.42)
    seeds = []
    for i in range(34):
        out = math.sqrt((i + 0.4) / 34) * 0.045
        y = next(b[1] + (a[1] - b[1]) * (b[0] - out) / (b[0] - a[0]) for a, b in zip(dome[::-1], dome[-2::-1]) if a[0] <= out <= b[0]) + 0.0004
        a = i * 2.39996 + R(-0.2, 0.2)
        one = ball([0.0034, 0.0016, 0.0024], (0, 0, 0), 6, 4)
        place(one, (math.cos(a) * out, y, math.sin(a) * out), (math.degrees(math.sin(a) * out * 14), R(0, 180), math.degrees(-math.cos(a) * out * 14)))
        seeds.append(tint(one, "#f3e3bb", 0.42))
    return [body, *seeds]


def patty():
    body = disk(0.0565, 0.0145, sides=30, wobble=0.035, dome=0.0015, seed=3, rings=5)
    finer(body, 1)
    rough_up(body, 0.0022, 0.007, 1)
    return [tint(body, lambda p, n: mix("#2c150a", "#6d3c20", step(0.25, 0.8, speck(p, 0.006))) if n.y < 0.6 or abs(math.sin(p.x * 210)) > 0.25 else "#1d0d06", 0.55)]


def cheese():
    n = 12
    def at(j, i):
        x, z = (i - 0.5) * 0.112, (j - 0.5) * 0.112
        out = math.hypot(x, z)
        return (x, 0.0035 - max(0, out - 0.05) ** 1.25 * 0.85, z)
    sheet = skin(n, n, at, False)
    solid = sheet.modifiers.new("thick", "SOLIDIFY")
    solid.thickness = 0.0026
    kit.apply(sheet)
    sheet["smooth"] = 80
    place(sheet, (0, 0, 0), (0, 29, 0))
    return [tint(sheet, lambda p, n: mix("#f2a51c", "#ffc648", speck(p, 0.03)), 0.3)]


def lettuce():
    made = []
    for k in range(2):
        def at(j, i, k=k):
            a = math.tau * i
            r = 0.008 + j * (0.052 + 0.006 * math.sin(a * 3 + k * 2))
            wave = j * j * (0.0042 * math.sin(a * 11 + k * 1.7) + 0.0026 * math.sin(a * 19 + k))
            return (r * math.cos(a), 0.0035 + k * 0.0018 + wave - 0.002 * j, r * math.sin(a))
        sheet = skin(5, 56, at)
        solid = sheet.modifiers.new("thick", "SOLIDIFY")
        solid.thickness = 0.0009
        kit.apply(sheet)
        sheet["smooth"] = 80
        made.append(tint(sheet, lambda p, n: mix("#d2e59a", "#4f9a2c", step(0.02, 0.058, math.hypot(p.x, p.z)) * (0.7 + 0.5 * speck(p, 0.01))), 0.45))
    return made


def tomato_slice(at, turn=0):
    thing = disk(0.027, 0.0058, sides=24, wobble=0.03, rings=5, seed=turn)
    finer(thing, 1)
    def color(p, n):
        r, a = math.hypot(p.x, p.z) / 0.027, math.atan2(p.z, p.x)
        pocket = abs(math.sin(a * 2.5)) > 0.45 and 0.32 < r < 0.78
        return "#e8682c" if pocket else mix("#e0402a", "#b81a10", step(0.8, 0.97, r))
    tint(thing, color, 0.2)
    return place(thing, at, (R(-2, 2), turn * 47, R(-2, 2)))


def tomato():
    return [tomato_slice((math.cos(i * 2.1) * 0.0235, 0.0007 + i * 0.0006, math.sin(i * 2.1) * 0.0235), i) for i in range(3)]


def onion():
    made = []
    for i, r in enumerate([0.044, 0.035, 0.026, 0.016]):
        ring = lathe([[r - 0.0028, 0.0], [r, 0.0004], [r + 0.0004, 0.0028], [r - 0.0006, 0.0052], [r - 0.0032, 0.005], [r - 0.0034, 0.0004]], sides=24, sharp=70)
        bend(ring, lambda x, y, z, i=i: [x * (1 + 0.05 * math.sin(i * 3)), y, z * (1 - 0.06 * math.sin(i * 2 + 1))])
        place(ring, (0.002 * math.sin(i * 2), 0.0002 * i, 0.002 * math.cos(i * 3)), (0, i * 70, 0))
        made.append(tint(ring, lambda p, n, r=r: "#8a3a78" if math.hypot(p.x, p.z) > r - 0.0004 and n.y < 0.6 else mix("#f5eef2", "#dcc6dc", speck(p, 0.02)), 0.3))
    return made


def pickle():
    made = []
    for i in range(5):
        chip = disk(0.0145, 0.0038, sides=20, wobble=0.0, rings=4)
        bend(chip, lambda x, y, z: [x * (1 + 0.045 * math.sin(math.atan2(z, x) * 10)), y + 0.0016 * math.sin(x * 160 + i), z * (1 + 0.045 * math.sin(math.atan2(z, x) * 10))])
        tint(chip, lambda p, n: mix("#c8cf72", "#567018", step(0.009, 0.0142, math.hypot(p.x, p.z))), 0.3)
        a = i * 1.257
        made.append(place(chip, (math.cos(a) * 0.027, 0.0006 + 0.0007 * (i % 2), math.sin(a) * 0.027), (0, i * 40, 0)))
    return made


def bowl():
    body = lathe([[0, 0], [0.042, 0], [0.045, 0.004], [0.044, 0.012], [0.052, 0.018], [0.076, 0.038], [0.09, 0.062], [0.0955, 0.0745], [0.0935, 0.0755], [0.087, 0.062], [0.073, 0.04], [0.05, 0.022], [0, 0.017]], sides=32, sharp=60)
    def color(p, n):
        r = math.hypot(p.x, p.z)
        wave = 0.066 + 0.002 * math.sin(math.atan2(p.z, p.x) * 8)
        if p.y > 0.07 or (n.x * p.x + n.z * p.z > 0 and 0.004 < p.y < 0.014):
            return "#2f5f9a"
        return "#f1ede2"
    finer(body, 1)
    return [tint(body, color, 0.18)]


def strand(points, radius, color, rough=0.35, sides=5, steps=2):
    return tint(tube(points, radius, sides, steps=steps), color, rough)


def broth():
    pool = disk(0.0835, 0.004, sides=30, rings=5)
    finer(pool, 1)
    spots = [(R(-0.06, 0.06), R(-0.06, 0.06), R(0.004, 0.011)) for _ in range(12)]
    def color(p, n):
        fat = any((p.x - x) ** 2 + (p.z - z) ** 2 < r * r for x, z, r in spots)
        return "#dc9a3a" if fat else mix("#8a4a16", "#b46c24", speck(p, 0.03))
    return [place(tint(pool, color, 0.06), (0, 0.055, 0))]


def noodles(seed):
    """A third of a bowl of noodles, folded over on itself."""
    made = []
    middle = (0.026 * math.cos(seed * 2.1), 0.026 * math.sin(seed * 2.1))
    for i in range(8):
        path = []
        way = seed * 1.05 + 0.35
        for j in range(15):
            t = j / 14
            side = (i - 3.5) * 0.0046
            along = 0.036 * math.sin(t * math.tau * 1.25 + i * 0.09)
            across = side + 0.012 * math.sin(t * math.tau * 0.6 + seed)
            x = middle[0] + along * math.cos(way) - across * math.sin(way)
            z = middle[1] + along * math.sin(way) + across * math.cos(way)
            out = math.hypot(x, z)
            if out > 0.074:
                x, z = x * 0.074 / out, z * 0.074 / out
            path.append((x, 0.0585 + 0.0095 * t + 0.004 * math.sin(t * 9 + i * 0.8), z))
        made.append(strand(path, 0.0021, mix("#eccf82", "#f8e6b0", i / 7), 0.3))
    return made


def soup_top():
    """What floats on it: half an egg, two slices of pork, scallions and a sheet of seaweed."""
    made = []
    egg = ball([0.046, 0.034, 0.036], (0, 0, 0), 16, 10)
    bend(egg, lambda x, y, z: [x, min(y, 0.002), z])
    finer(egg, 1)
    def eggy(p, n):
        d = math.hypot(p.x - 0.002, p.z)
        return "#f08a1c" if p.y > 0.0015 and d < 0.0105 else "#fbf6ea"
    made.append(place(tint(egg, eggy, 0.25), (0.036, 0.0755, -0.028), (6, 30, -8)))
    for i in range(2):
        pork = disk(0.026, 0.005, sides=22, wobble=0.09, rings=5, seed=i + 5)
        finer(pork, 1)
        tint(pork, lambda p, n: "#7a3418" if math.hypot(p.x, p.z) > 0.0235 else mix("#e8c4a4", "#b5714c", step(0.35, 0.62, speck((p.x, 0, p.z), 0.011, 4))), 0.4)
        made.append(place(pork, (-0.034 + i * 0.016, 0.071 + i * 0.005, -0.022 - i * 0.014), (10, i * 60, 6)))
    for i in range(16):
        ring = lathe([[0.0022, 0], [0.0036, 0], [0.0038, 0.0028], [0.0022, 0.0028], [0.002, 0.0002]], sides=8)
        a, d = i * 2.4, 0.008 + 0.0024 * (i % 7)
        made.append(tint(place(ring, (0.012 + math.cos(a) * d, 0.0735 + 0.001 * (i % 3), 0.036 + math.sin(a) * d * 0.7), (R(-40, 40), 0, R(-40, 40))), mix("#4f9a30", "#a8d070", R(0, 1)), 0.4))
    return made


def rice():
    made = []
    heap = ball([0.158, 0.08, 0.158], (0, 0, 0), 26, 12)
    rough_up(heap, 0.004, 0.012)
    bend(heap, lambda x, y, z: [x, max(y, -0.004), z])
    made.append(place(tint(heap, mottled("#d9b468", "#f0dca2", 0.008), 0.7), (0, 0.058, 0)))
    for i in range(150):
        d = math.sqrt((i + 0.3) / 150) * 0.074
        a = i * 2.39996
        y = 0.0585 + 0.04 * math.sqrt(max(0, 1 - (d / 0.079) ** 2))
        kind = i % 9
        spot = (d * math.cos(a), y, d * math.sin(a))
        turn = (R(-35, 35), R(0, 360), R(-35, 35))
        if kind == 1:
            made.append(tint(ball(0.0078, spot, 7, 5), "#5a9a34", 0.4))
        elif kind == 4:
            made.append(tint(box([0.007, 0.0055, 0.007], spot, 0.001, 1, turn), "#e87a24", 0.45))
        elif kind == 7:
            made.append(tint(place(cushion([0.014, 0.005, 0.01], (0, 0, 0), 0.7, cuts=1), spot, turn), "#f6cf4c", 0.5))
        else:
            made.append(tint(ball([0.0032, 0.003, 0.0088], spot, 5, 4, turn), mix("#f4e4b4", "#e2c680", R(0, 1)), 0.6))
    for i in range(3):
        a = i * 2.1 + 0.5
        shrimp = tube([(0.014 * math.cos(t), 0.004 * math.sin(t), 0.012 * math.sin(t)) for t in [0.2, 1.0, 1.9, 2.8, 3.6]], [0.0062, 0.007, 0.0064, 0.005, 0.0024], 9, steps=3)
        tint(shrimp, lambda p, n: mix("#fbe0d0", "#ee8658", step(0.45, 0.6, abs(math.sin(math.atan2(p.z, p.x) * 6)))), 0.35)
        made.append(place(shrimp, (0.03 * math.cos(a), 0.097, 0.03 * math.sin(a)), (R(-15, 15), i * 95, R(-15, 15))))
    return made


def dumpling():
    """A half moon with a pleated edge, browned beneath."""
    rows, columns = 12, 18
    def at(j, i):
        t = j * 2 - 1
        half = math.sqrt(max(0, 1 - t * t))
        a = i * math.tau
        x = t * 0.031 
        lift = 0.0145 * half ** 0.7
        z = 0.0135 * half ** 0.8 * math.cos(a) + 0.007 * (1 - t * t) - 0.004
        y = lift + lift * math.sin(a)
        if math.sin(a) > 0.5:
            ridge = (math.sin(a) - 0.5) * 2
            y += ridge * 0.007 * half
            z = z * (1 - 0.72 * ridge) + ridge * 0.0022 * math.sin(t * 24)
        return (x, max(y, 0.0004), z)
    body = skin(rows * 2, columns, at)
    return [tint(body, lambda p, n: mix("#a65f22", mix("#efdcb4", "#fbf1d8", speck(p, 0.012)), step(0.001, 0.009, p.y)), 0.32)]


def slice_(olives):
    n = 12
    made = []
    def edge(j):
        return -0.082 + j * 0.142 # Its tip is at -z.
    def top(j, i):
        z = edge(j)
        w = 0.004 + (z + 0.082) * 0.39
        x = (i - 0.5) * 2 * w
        return (x, 0.0105 + 0.0018 * speck((x, 0, z), 0.014, 2) - 0.004 * step(0.12, 0.0, j), z)
    cheese_ = skin(n, 10, top, False)
    solid = cheese_.modifiers.new("thick", "SOLIDIFY")
    solid.thickness = 0.0075
    kit.apply(cheese_)
    def color(p, normal):
        if normal.y < 0.4:
            return mix("#c88438", "#e6be78", speck(p, 0.008))
        w = 0.004 + (p.z + 0.082) * 0.39
        rim = max(abs(p.x) / max(w, 0.004), 0)
        sauce = step(0.60, 0.72, speck((p.x, 0, p.z), 0.017, 8)) + 0.7 * step(0.90, 0.99, rim)
        brown = step(0.66, 0.8, speck((p.x, 0, p.z), 0.011, 3))
        return mix(mix("#f6d070", "#c43c18", sauce), "#b06a22", brown * 0.7)
    cheese_["smooth"] = 50
    made.append(tint(cheese_, color, 0.33))
    rim = tube([(-0.058, 0.0125, 0.056), (-0.031, 0.0145, 0.066), (0, 0.015, 0.070), (0.031, 0.0145, 0.066), (0.058, 0.0125, 0.056)], [0.0095, 0.0118, 0.0108, 0.0122, 0.0092], 11, steps=4)
    rough_up(rim, 0.0022, 0.014, 4)
    made.append(tint(rim, lambda p, n: mix(mix("#c4782e", "#e4b068", speck(p, 0.014)), "#5a2c10", step(0.68, 0.8, speck(p, 0.012, 5))), 0.7))
    return made


def pepperoni(radius=0.0135):
    cup = lathe([[0, 0.0], [radius * 0.9, 0.0], [radius, 0.0016], [radius * 1.02, 0.0036], [radius * 0.93, 0.0034], [radius * 0.75, 0.0018], [0, 0.0014]], sides=18, sharp=70)
    finer(cup, 1)
    return [tint(cup, lambda p, n: "#5e140a" if math.hypot(p.x, p.z) > radius * 0.92 else mix("#a62a16", "#e07a58", step(0.62, 0.72, speck((p.x, 0, p.z), 0.004, 6))), 0.22)]


def olive():
    ring = lathe([[0.0026, 0], [0.0062, 0.0004], [0.0068, 0.0022], [0.0062, 0.0042], [0.003, 0.0044], [0.0026, 0.0004]], sides=14, sharp=70)
    return [tint(ring, lambda p, n: "#141016" if math.hypot(p.x, p.z) > 0.0055 else "#5c5238", 0.15)]


def mushroom():
    cap = [(0.0135 * math.cos(a), 0.0045 + 0.0085 * math.sin(a)) for a in [math.pi * i / 9 for i in range(10)]]
    outline = cap + [(-0.0105, 0.0022), (-0.0042, 0.003), (-0.0036, -0.0085), (0.0036, -0.0085), (0.0042, 0.003), (0.0105, 0.0022)]
    one = slab(outline, 0.0026, (0, 0, 0), 0.0006, steps=1)
    tint(one, lambda p, n: "#8a6644" if p.y > 0.0045 and abs(n.z) < 0.6 else "#6d4a30" if 0.001 < p.y < 0.004 and abs(p.x) < 0.0095 and abs(p.x) > 0.0035 else mix("#e8d8bc", "#d2b88e", speck(p, 0.006)), 0.5)
    return [place(one, (0, 0.0014, 0), (-90, 0, 0))]


def basil():
    return [tint(leaf(0.034, 0.02, (0, 0.0012, 0.015), (0, 0, 0), curl=0.18, cup=0.35, ruffle=0.0006, rows=7, thick=0.0007),
                 lambda p, n: "#7ab04a" if abs(p.x) < 0.0009 else mix("#2f7a26", "#4c9a34", speck(p, 0.008)), 0.35)]


def dough():
    body = lathe([[0, 0], [0.138, 0], [0.15, 0.003], [0.1555, 0.0105], [0.152, 0.019], [0.143, 0.0225], [0.133, 0.018], [0.126, 0.0105], [0.09, 0.0095], [0, 0.009]], sides=40, sharp=80)
    finer(body, 1)
    rough_up(body, 0.003, 0.03)
    return [tint(body, lambda p, n: mix("#fff4dc", "#d9b888", 0.8 * step(0.55, 0.8, speck(p, 0.02, 2)) + 0.25 * speck(p, 0.05)), 0.8)]


def sauce():
    spread = disk(0.1325, 0.0024, sides=40, wobble=0.045, rings=8, seed=11)
    rough_up(spread, 0.0011, 0.012)
    return [tint(spread, lambda p, n: mix("#a82410", "#d2491c", speck(p, 0.02)), 0.22)]


def melted():
    spread = disk(0.127, 0.0036, sides=40, wobble=0.07, rings=10, seed=21)
    finer(spread, 1)
    rough_up(spread, 0.0022, 0.014)
    return [tint(spread, lambda p, n: mix(mix("#f2cf74", "#fbe9b4", speck(p, 0.02)), "#c8842e", 0.85 * step(0.62, 0.78, speck((p.x, 0, p.z), 0.022, 5))), 0.34)]


def knot():
    path = [(0.0, 0.006, 0.021), (0.017, 0.010, 0.012), (0.017, 0.013, -0.009), (-0.002, 0.021, -0.014), (-0.018, 0.015, -0.003), (-0.009, 0.010, 0.013), (0.009, 0.0235, 0.007), (0.012, 0.012, -0.019)]
    body = tube(path, [0.006, 0.0092, 0.0098, 0.0098, 0.0098, 0.0095, 0.0092, 0.005], 10, steps=5)
    rough_up(body, 0.0012, 0.014)
    tint(body, lambda p, n: mix(mix("#efc880", "#c67c2c", step(-0.3, 0.8, n.y) * (0.55 + 0.6 * speck(p, 0.014))), "#3e7a24", step(0.74, 0.76, speck(p, 0.0032, 7)) * step(0, 0.3, n.y)), 0.3)
    return [body]


def fry():
    way = lambda y: (0.0045 * math.sin(y * 38), y, 0.0016 * math.sin(y * 70))
    bar = kit.tube([way(y) for y in (0, 0.01, 0.04, 0.071, 0.082)], 0.006, 4, steps=1)
    bar["smooth"] = 30
    return [tint(bar, lambda p, n: mix("#fff0c0", "#d59a3c", max(step(0.012, 0.0, p.y), step(0.07, 0.082, p.y), 0.5 * speck(p, 0.012))), 0.5)]


def carton():
    """A folded card scoop with a high back and a dip in front."""
    made = []
    def wall(j, i):
        a = i * math.tau
        sx, sz = math.copysign(abs(math.cos(a)) ** 0.35, math.cos(a)), math.copysign(abs(math.sin(a)) ** 0.35, math.sin(a))
        back = (1 - sz) / 2
        high = 0.052 + 0.038 * back - 0.012 * (1 - abs(sx)) * (1 - back)
        w, d = 0.031 + 0.013 * j, 0.0165 + 0.0125 * j
        return (sx * w, j * high, sz * d)
    side = skin(6, 40, wall)
    solid = side.modifiers.new("thick", "SOLIDIFY")
    solid.thickness = 0.0012
    kit.apply(side)
    side["smooth"] = 60
    made.append(tint(side, lambda p, n: "#f4efe2" if n.x * p.x + n.z * p.z < 0 else "#f6f0e0" if abs(math.sin(p.x * 260)) < 0.42 and p.y > 0.012 else "#c4281e", 0.55))
    made.append(tint(box([0.056, 0.0015, 0.028], (0, 0, 0), 0.0004, 1), "#c4281e", 0.6))
    return made


def scoop():
    """A ball of ice cream with the ragged skirt the scoop leaves."""
    body = ball([0.056, 0.05, 0.056], (0, 0.027, 0), 22, 14)
    rough_up(body, 0.0018, 0.009)
    rough_up(body, 0.0012, 0.004, 3)
    skirt = lathe([[0.02, 0.004], [0.029, 0.003], [0.0325, 0.0065], [0.030, 0.0115], [0.026, 0.0135], [0.02, 0.012]], sides=26, sharp=80)
    rough_up(skirt, 0.0034, 0.009, 6)
    shade_of = lambda p, n: mix("#ffffff", "#d8d0c4", 0.6 * step(0.4, 0.75, speck(p, 0.006)))
    return [tint(body, shade_of, 0.5), tint(skirt, shade_of, 0.5)]


def cream():
    """Whipped cream from a star nozzle."""
    def at(j, i):
        a = i * math.tau
        turn = j * 5.2
        r = 0.0235 * (1 - j) ** 0.75 * (1 + 0.2 * abs(math.cos((a + turn) * 3.5))) * (0.86 + 0.14 * math.sin(j * 26))
        return (r * math.cos(a), 0.004 + j * 0.033, r * math.sin(a))
    body = skin(20, 28, at)
    drip = [tint(tube([(0.004 * math.cos(a), 0.0335, 0.004 * math.sin(a)), (0.015 * math.cos(a), 0.0235, 0.015 * math.sin(a)), (0.024 * math.cos(a), 0.009, 0.024 * math.sin(a))], [0.002, 0.0026, 0.0032], 7, steps=3), "#3c1c0e", 0.12) for a in [0.4, 1.7, 2.9, 4.1, 5.3]]
    return [tint(body, lambda p, n: mix("#fffaf0", "#e8dcc8", speck(p, 0.01)), 0.5), *drip]


def cherry():
    fruit = ball([0.0185, 0.0175, 0.0185], (0, 0.0088, 0), 16, 10, change=lambda w: 1 - 0.18 * step(0.86, 1.0, w.y))
    stem = tube([(0, 0.0155, 0), (0.002, 0.026, 0.001), (0.0075, 0.036, 0.003)], [0.0007, 0.0006, 0.0009], 5, steps=3)
    return [tint(fruit, lambda p, n: mix("#7a0410", "#d0122a", speck(p, 0.02)), 0.08), tint(stem, "#7a5a28", 0.6)]


def fortune_cookie():
    """A round wafer folded twice."""
    rows, columns = 10, 20
    def at(j, i):
        # Half of a fat ring, pinched shut along its outer edge and bent over a rim.
        t = j * 2 - 1
        a = i * math.tau
        r = 0.0115 * math.sqrt(max(0.0, 1 - t * t * 0.86))
        mouth = math.sin(a)
        x = t * 0.027
        y = 0.013 + r * mouth * (1.15 if mouth > 0 else 0.6)
        z = r * math.cos(a) * 0.95
        bent = t * 1.05
        y2 = 0.006 + (y + 0.011) * math.cos(bent)
        x2 = (y + 0.011) * math.sin(bent) + t * 0.006
        if mouth < -0.55:
            y2 += 0.006 * (1 - t * t) * (-mouth - 0.55) * 2
        return (x2, y2, z)
    body = skin(rows * 2, columns, at)
    rough_up(body, 0.0006, 0.01)
    low = min(v.co.y for v in body.data.vertices)
    place(body, (0, -low, 0))
    return [tint(body, lambda p, n: mix(mix("#e8b45c", "#d1903a", speck(p, 0.02)), "#a8601c", step(0.019, 0.027, math.hypot(p.x, p.z))), 0.38)]


@model("Food court dishes in pieces: burger layers, noodle soup, fried rice, dumplings, pizza, fries, ice cream and cookies", 0.74)
def mall_food():
    return {"Bun": bun(False), "BunTop": bun(True), "Patty": patty(), "Cheese": cheese(), "Lettuce": lettuce(), "Tomato": tomato(),
            "Onion": onion(), "Pickle": pickle(), "Bowl": bowl(), "Broth": broth(), "Noodles0": noodles(0), "Noodles1": noodles(1),
            "Noodles2": noodles(2), "SoupTop": soup_top(), "Rice": rice(), "Dumpling": dumpling(), "Slice": slice_(False),
            "Pepperoni": pepperoni(), "Olive": olive(), "Mushroom": mushroom(), "Basil": basil(), "Dough": dough(), "Sauce": sauce(),
            "Melted": melted(), "Knot": knot(), "Fry": fry(), "Carton": carton(), "Scoop": scoop(), "Cream": cream(), "Cherry": cherry(),
            "FortuneCookie": fortune_cookie()}


make()
