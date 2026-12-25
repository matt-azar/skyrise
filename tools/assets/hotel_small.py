#!/usr/bin/env python3
"""Shapes things for the hotel: polished shoes, staff uniforms, a cut loaf, a slice of bread, a cake and firewood."""
from tint_kit import *

WANT = sys.argv[1:]


def want(name):
    if WANT and name not in WANT:
        return False
    start(6)
    return True


def between(table, x):
    for (a, *p), (b, *q) in zip(table, table[1:]):
        if x <= b:
            t = max(0, min(1, (x - a) / (b - a)))
            t = t * t * (3 - 2 * t)
            return [u + (v - u) * t for u, v in zip(p, q)]
    return list(table[-1][1:])


def oxford(side, color="#15110e", lace="#0b0908"):
    """One polished shoe, 0.29 long with its toe toward +z. `side` is 1 for the wearer's left."""
    # Along the shoe: half width, how far the middle leans in, and the height of the top.
    shape = [(-0.142, 0.012, 0.0, 0.05), (-0.13, 0.027, 0.0, 0.068), (-0.1, 0.0335, 0.0, 0.074), (-0.05, 0.033, 0.0, 0.071), (-0.01, 0.034, 0.001, 0.076), (0.03, 0.041, 0.003, 0.058), (0.07, 0.046, 0.003, 0.042), (0.105, 0.041, 0.0, 0.034), (0.13, 0.028, -0.003, 0.028), (0.146, 0.008, -0.005, 0.018)]
    rings = []
    steps = [-0.142, -0.137, -0.125, -0.105, -0.08, -0.05, -0.025, -0.005, 0.015, 0.035, 0.055, 0.075, 0.095, 0.11, 0.123, 0.134, 0.141, 0.146]
    for z in steps:
        w, x, h = between(shape, z)
        ring = []
        for k in range(14):
            a = math.pi * k / 13
            up = max(0.0, math.sin(a)) ** (0.62 if z < 0.02 else 0.8)
            ring.append([-side * x + w * math.cos(a) * (1 - (0.38 if z < 0.0 else 0.16) * up ** 3), 0.013 + (h - 0.013) * up, z])
        rings.append(ring)
    upper = loft(rings, smooth=70)

    def leather(p, n):
        crease = ease(0.4, 0.8, speck((p.x * 0.4, p.y, p.z * 2), 0.014)) * ease(0.02, 0.045, p.z) * (1 - ease(0.06, 0.09, p.z))
        cap = 1 if abs(p.z - 0.088 + 6 * p.x * p.x) < 0.0045 else 0
        return mix(mix(color, "#4a3f38", 0.12 * max(0, n.y)), "#000000", 0.45 * crease + 0.5 * cap)
    tint(upper, leather, 0.2)

    def outline(grow, y, low=-0.143, high=0.147):
        points = []
        zs = [low + (high - low) * (1 - math.cos(math.pi * k / 11)) / 2 for k in range(12)]
        for s, order in ((1, zs), (-1, zs[::-1])):
            for z in order[:-1] if s == 1 else order[:-1]:
                w, x, _ = between(shape, z)
                points.append([-side * x + s * (max(w, 0.012) + grow), y, z])
        return points
    sole = tint(loft([outline(0.001, 0.004), outline(0.004, 0.005), outline(0.0045, 0.013), outline(0.0025, 0.0145)], smooth=40), "#1b120c", 0.55)
    heel = [[p[0], p[1], p[2]] for p in outline(0.002, 0)]
    block = tint(loft([outline(0.001, 0, -0.142, -0.07), outline(0.002, 0.012, -0.142, -0.066)], smooth=30), "#0e0a08", 0.6)
    # The mouth, its rim, the tongue and the laces.
    mouth = [[0.021 * math.sin(math.tau * k / 14), 0.0745 + 0.002 * math.cos(math.tau * k / 14 * 2) - 0.003 * abs(math.sin(math.tau * k / 14)), -0.063 + 0.057 * math.cos(math.tau * k / 14)] for k in range(14)]
    dark = tint(loft([[[x * 0.98, y - 0.001, z] for x, y, z in mouth], [[x * 0.8, y + 0.0012, z * 0.92 - 0.005] for x, y, z in mouth]], smooth=30), "#6a5038", 0.9)
    rim = tint(tube(mouth, 0.0027, 5, closed=True, steps=1), color, 0.3)
    out = [upper, sole, block, dark, rim]
    for i in range(4):
        z = 0.002 + i * 0.0115
        _, x, h = between(shape, z)
        out.append(tint(tube([[-side * x - 0.0135, h - 0.0035, z - 0.002], [-side * x, h + 0.0022, z], [-side * x + 0.0135, h - 0.0035, z + 0.002]], 0.0014, 4, steps=2), lace, 0.7))
    _, x, h = between(shape, 0.0)
    for s in (1, -1):
        out.append(tint(tube([[-side * x, h + 0.003, 0.0], [-side * x + s * 0.016, h + 0.004, 0.006], [-side * x + s * 0.022, h - 0.004, -0.004], [-side * x + s * 0.006, h + 0.003, -0.002]], 0.0012, 4, steps=2), lace, 0.7))
        out.append(tint(tube([[-side * x, h + 0.003, 0.0], [-side * x + s * 0.012, h + 0.001, 0.014], [-side * x + s * 0.02, h - 0.013, 0.024]], 0.0012, 4, steps=2), lace, 0.7))
    return out


if want("clothes_oxfords"):
    # A pair, toes toward +z, 0.1 apart.
    for s in (1, -1):
        for thing in oxford(s):
            place(thing, [s * 0.052, 0, 0])
    save("clothes_oxfords", "A pair of polished black shoes", shade=0.6)

if want("clothes_uniform"):
    from hotel_garment import Garment, named
    # The hook's top is 0.06 above the origin. Trousers hang inside, below the coat.
    coat = Garment([[-0.745, 0.185, 0.048], [-0.5, 0.168, 0.05], [-0.36, 0.172, 0.055], [-0.2, 0.192, 0.055], [-0.13, 0.188, 0.05], [-0.085, 0.15, 0.045], [-0.055, 0.09, 0.041], [-0.03, 0.06, 0.038], [-0.005, 0.058, 0.036]], folds=0.006, waves=4, seed=2)
    parts = [coat.body(9)]
    for s in (1, -1):
        parts.append(coat.sleeve(s, [[0.212, -0.63, 0.012], [0.222, -0.48, 0.008], [0.224, -0.33, 0.0], [0.21, -0.2, 0], [0.192, -0.135, 0], [0.17, -0.1, 0], [0.145, -0.088, 0]], [0.04, 0.043, 0.047, 0.049, 0.043, 0.03, 0.01], 0.75))
        parts.append(tint(coat.sleeve(s, [[0.212, -0.636, 0.012], [0.2165, -0.565, 0.0105]], [0.043, 0.045], 0.75), "#c4c4c4", 0.9))
        parts.append(coat.strip([[s * 0.03, -0.42], [s * 0.2, -0.3], [s * 0.36, -0.2], [s * 0.5, -0.12], [s * 0.7, -0.07]], [0.004, 0.022, 0.036, 0.04, 0.026], 0.008, 0.004, "#dcdcdc", 2))
        parts.append(coat.strip([[s * 0.6, -0.565], [s * 0.6, -0.54]], [0.045, 0.047], 0.006, 0.005, "#cfcfcf", 2))
    collar = loft([[coat.at(-math.tau * k / 20, y, off) for k in range(20)] for y, off in ((-0.045, 0.006), (-0.008, 0.007), (0.012, 0.002))], caps=False)
    parts.append(tint(collar, "#cccccc", 0.9))
    named(parts, "cloth")
    legs = []
    for s in (1, -1):
        rings = [[[s * 0.064 + 0.058 * math.copysign(abs(math.cos(a)) ** 0.7, math.cos(a)), y, -0.006 + d * math.copysign(abs(math.sin(a)) ** 0.8, math.sin(a)) * (1 + 0.12 * math.sin(3 * a + y * 9))] for a in [-math.tau * k / 14 for k in range(14)]] for y, d in ((-1.15, 0.021), (-1.0, 0.022), (-0.85, 0.021), (-0.72, 0.018))]
        legs.append(tint(loft(rings, smooth=60), lambda p, n: mix("#121318", "#24262e", speck((p.x, p.y * 0.3, p.z), 0.03)), 0.85))
    legs.append(tint(tube([[0, -0.02, 0], [0, 0.02, 0], [0.004, 0.032, 0], [0.018, 0.045, 0], [0.012, 0.058, 0], [0, 0.061, 0], [-0.013, 0.052, 0]], 0.0024, 5, steps=2), "#c8cacc", 0.25, 0.95))
    for i in range(4):
        for s in (1, -1):
            legs.append(tint(ball([0.015, 0.015, 0.009], coat.at(s * 0.26, -0.33 - 0.09 * i, 0.007), 8, 5), "#d0a850", 0.3, 0.9))
    save("clothes_uniform", "A pressed uniform on a hanger, its coat colored by the game", shade=0.6)

BREAD = [[-0.047, 0.0], [0.047, 0.0], [0.049, 0.004], [0.048, 0.03], [0.048, 0.062], [0.054, 0.071], [0.055, 0.082], [0.046, 0.094], [0.03, 0.101], [0.012, 0.1035], [-0.012, 0.103], [-0.03, 0.1005], [-0.047, 0.093], [-0.0555, 0.081], [-0.0535, 0.07], [-0.048, 0.061], [-0.0485, 0.03], [-0.049, 0.004]]


def slice_of(thick, name=None):
    """A slice in x and y, its foot at the origin. The crumb and the crust are apart, for toasting."""
    ring = lambda f, z, jig=0.0: [[x * f, 0.05 + (y - 0.05) * f, z] for x, y in BREAD]
    crust = loft([ring(0.955, -thick / 2), ring(1, -thick / 2 + 0.0015), ring(1, thick / 2 - 0.0015), ring(0.955, thick / 2)], caps=False, smooth=60)
    faces = []
    for s in (1, -1):
        rings = [ring(f, s * (thick / 2 - (0.0002 if f > 0.9 else 0.0008 * (1 - f)))) for f in (0.956, 0.8, 0.6, 0.4, 0.2, 0.004)]
        crumb = loft(rings if s > 0 else [r[::-1] for r in rings], caps=False, smooth=80)
        bend(crumb, lambda x, y, z: [x, y, z + s * 0.0006 * noise.noise(Vector((x, y, 0)) / 0.006)])
        faces.append(crumb)
    return crust, faces


def bake(crust, faces, colors=True):
    if colors:
        tint(crust, lambda p, n: mix("#7a3f18", "#b87836", speck(p, 0.03) * 0.6 + 0.3 * (p.y < 0.05)), 0.75)
        for f in faces:
            tint(f, lambda p, n: mix("#d8c08e", "#f0e2c0", ease(0.2, 0.7, speck(p, 0.0045))), 0.95)
    else:
        tint(crust, lambda p, n: mix("#c8b8a8", "#ffffff", speck(p, 0.025)), 0.8)
        for f in faces:
            tint(f, lambda p, n: mix("#c9bda8", "#ffffff", ease(0.2, 0.65, speck(p, 0.0045))), 0.95)
    return [crust, *faces]


if want("food_bread_slice"):
    crust, faces = slice_of(0.0136)
    bake(crust, faces, False)
    crust.data.materials[0] = crust.data.materials[0].copy()
    crust.data.materials[0].name = "crust"
    for f in faces:
        f.data.materials[0].name = "crumb"
    save("food_bread_slice", "A slice of bread, toasted by the game", shade=0.3)

if want("food_cut_loaf"):
    # Lies along x as in hotel_kit_bread: the loaf from -0.16 to 0.04, then three slices leaning against it.
    rings = []
    for z, f in ((-0.1, 0.55), (-0.1, 0.8), (-0.096, 0.93), (-0.086, 0.99), (-0.05, 1.01), (0.0, 1.03), (0.06, 1.01), (0.1, 1.0)):
        rings.append([[x * f, 0.0 if y == 0 else 0.052 + (y - 0.052) * f, z] for x, y in BREAD])
    loaf = finer(loft(rings, smooth=70), 1)
    bend(loaf, lambda x, y, z: [x, y + (0.004 * noise.noise(Vector((x, 0, z)) / 0.035) if y > 0.06 else 0), z])
    tint(loaf, lambda p, n: mix("#d8c08e", "#f0e2c0", ease(0.2, 0.7, speck(p, 0.005))) if n.z > 0.8 and p.z > 0.09 else mix(mix("#8a4a1c", "#5e2c10", ease(0.075, 0.11, p.y)), "#c88a44", 0.45 * speck(p, 0.028)), 0.75)
    ring, end = slice_of(0.004)
    bpy.data.objects.remove(ring)
    remove = end.pop()
    bpy.data.objects.remove(remove)
    for f in end:
        tint(f, lambda p, n: mix("#d8c08e", "#f0e2c0", ease(0.2, 0.7, speck(p, 0.0045))), 0.95)
        place(f, [0, 0, 0.0995])
    for thing in (loaf, *end):
        place(thing, [-0.06, 0, 0], [0, 90, 0])
    cut = []
    for i, (x, lean) in enumerate(((0.062, 9), (0.088, 15), (0.117, 22))):
        for thing in bake(*slice_of(0.013)):
            place(thing, [0, 0, 0], [-lean, 0, 0])
            place(thing, [x, 0, 0.003 * (i - 1)], [0, 90 + 3 * (i - 1), 0])
            cut.append(thing)
    for i in range(16):
        a = i * 2.4
        cut.append(ball([0.004, 0.0022, 0.003], [0.07 + 0.075 * math.cos(a) * (i / 16) ** 0.5, 0.0008, 0.07 * math.sin(a) * (i / 16) ** 0.5 + 0.03], 5, 3))
        tint(cut[-1], "#d8b070", 0.9)
    save("food_cut_loaf", "A white loaf with three slices cut", shade=0.6, parts={"Loaf": [loaf, *end], "Slices": cut})

if want("food_cake_slice"):
    # An eighth of a cake 0.25 wide. Its point is at the origin and it reaches +x.
    size, half = 0.125, math.pi / 8
    arc = [-half + 2 * half * k / 6 for k in range(7)]

    def wedge(y0, y1, grow=0.0, soft=0.0):
        ring = lambda y, g: [[0.0015 - g * 0.5, y, 0]] + [[(size + g) * math.cos(a), y, -(size + g) * math.sin(a)] for a in arc]
        return loft([ring(y0, grow - soft), ring(y0 + soft, grow), ring(y1 - soft, grow), ring(y1, grow - soft)] if soft else [ring(y0, grow), ring(y1, grow)], smooth=35)
    crumb = lambda p, n: mix("#2e160c", "#5e3420", ease(0.25, 0.7, speck(p, 0.004)))
    for y0, y1 in ((0, 0.024), (0.032, 0.056)):
        layer = finer(wedge(y0, y1), 2)
        tint(layer, crumb, 0.95)
    tint(wedge(0.024, 0.032, 0.0008), lambda p, n: mix("#e6d0ae", "#f8ecd6", speck(p, 0.008)), 0.6)
    ice = lambda p, n: mix("#1e0d07", "#3c1c10", 0.7 * speck(p, 0.02) + 0.3 * max(0, n.y))
    tint(wedge(0.056, 0.064, 0.0015, 0.0015), ice, 0.32)
    # Icing down the back.
    back = loft([[[r * math.cos(a), y, -r * math.sin(a)] for a, r in [(a, size + 0.005) for a in arc] + [(a, size - 0.001) for a in arc[::-1]]] for y in (0, 0.03, 0.062, 0.0645)], smooth=45)
    bend(back, lambda x, y, z: [x + 0.0012 * noise.noise(Vector((y, z, 0)) / 0.012), y, z])
    tint(back, ice, 0.32)
    # Piped rosettes along the edge, and a cherry.
    for a in (-half * 0.62, half * 0.62):
        x, z = 0.108 * math.cos(a), -0.108 * math.sin(a)
        swirl = [[x + 0.0095 * (1 - t) * math.cos(t * 13), 0.066 + 0.013 * t, z + 0.0095 * (1 - t) * math.sin(t * 13)] for t in [k / 16 for k in range(17)]]
        tint(tube(swirl, [0.0052 * (1 - 0.65 * k / 16) for k in range(17)], 6, steps=1), "#341609", 0.35)
    cherry = ball([0.021, 0.019, 0.021], [0.098, 0.072, 0], 14, 9, change=lambda w: 1 - 0.13 * max(0, w.y) ** 8)
    tint(cherry, lambda p, n: mix("#5e0610", "#b8142a", 0.5 + 0.5 * n.y), 0.12)
    tint(tube([[0.098, 0.079, 0], [0.1, 0.09, 0.002], [0.106, 0.1, 0.005]], 0.0009, 4, steps=2), "#5a6a24", 0.6)
    for i in range(14):
        x = 0.03 + 0.05 * ((i * 0.618) % 1)
        z = (((i * 0.382) % 1) - 0.5) * x * 0.62
        tint(box([0.007, 0.0012, 0.0022], [x, 0.0642, z], 0.0004, 1, [0, i * 67, 8]), "#4e2a18", 0.4)
    save("food_cake_slice", "A slice of chocolate cake with a cherry", shade=0.55)

if want("firewood_stack"):
    # Six split logs along z, 0.34 long, where the logs of hotel_library_logs lay.
    for i, (x, y) in enumerate(((-0.125, 0.092), (-0.02, 0.094), (0.088, 0.092), (-0.072, 0.176), (0.038, 0.178), (-0.014, 0.258))):
        half = i in (1, 4) # Split in two, with the flat side up or down.
        n = 16
        angle = i * 1.7
        rings = []
        for k in range(8):
            z = -0.17 + 0.34 * k / 7 + 0.006 * math.sin(i * 5 + k * 0.1)
            ring = []
            for j in range(n):
                a = math.tau * j / n
                r = 0.049 * (1 + 0.1 * noise.noise(Vector((math.cos(a) * 1.4 + i * 9, math.sin(a) * 1.4, z * 7))) + 0.05 * noise.noise(Vector((math.cos(a) * 5 + i * 9, math.sin(a) * 5, z * 5))))
                px, py = r * math.cos(a), r * math.sin(a)
                if half:
                    c, s = math.cos(angle), math.sin(angle)
                    d = px * c + py * s
                    if d > 0.017:
                        px, py = px - (d - 0.017) * c, py - (d - 0.017) * s
                ring.append([px, py, z])
            rings.append(ring)
        log = loft(rings, caps=False, smooth=45)

        def bark(p, m, i=i, half=half, angle=angle):
            if half and m.x * math.cos(angle) + m.y * math.sin(angle) > 0.85:
                return mix("#a87848", "#d2aa74", speck((p.x, p.y, p.z * 0.12), 0.006, i))
            return mix("#2c2018", "#77614c", ease(0.25, 0.75, speck((p.x, p.y, p.z * 0.25), 0.012, i)))
        tint(log, bark, 0.95)
        place(log, [x, y, 0], [0, 0, 0])
        for s, ring in ((1, rings[-1]), (-1, rings[0])):
            # The cut end, with its rings.
            flat = [[[px * f, py * f, z + s * 0.001 * (1 - f)] for px, py, z in ring] for f in (0.985, 0.88, 0.72, 0.56, 0.4, 0.24, 0.08, 0.004)]
            end = loft(flat if s > 0 else [r[::-1] for r in flat], caps=False, smooth=30)
            tint(end, lambda p, m, i=i: mix("#d6b27c", "#a6783f", 0.5 + 0.5 * math.sin(math.hypot(p.x, p.y) * 900 + i) if math.hypot(p.x, p.y) < 0.043 else 1), 0.9)
            place(end, [x, y, 0])
    save("firewood_stack", "Six logs for the fire", shade=0.75)
