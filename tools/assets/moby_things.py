#!/usr/bin/env python3
"""Shapes what sailors wear, carry and eat, for the Pequod: oilskins, boots, hats, folded clothes, biscuits, oakum and sails.

    python3 tools/assets/moby_things.py              all of them
    python3 tools/assets/moby_things.py moby_clothes  only this one
"""
from garment_kit import *

WANT = sys.argv[1:]


def want(name):
    if WANT and name not in WANT:
        return False
    start(7)
    return True


def gather(name):
    """Brings parts that were made apart, so that they don't shade each other, back to one origin."""
    path = ROOT / f"art/models/{name}/{name}.gltf"
    model = json.loads(path.read_text())
    for node in model["nodes"]:
        node.pop("translation", None)
    path.write_text(json.dumps(model, separators=(",", ":")))


def save_set(name, about, parts, shade=0.55):
    """Every part has its origin at 0. Data shows one with `only`."""
    save(name, about, shade=shade, parts={title: stand(things, [i * 3, 0, 0]) for i, (title, things) in enumerate(parts.items())})
    gather(name)


def solid(thing, thick, offset=0.0):
    skin = thing.modifiers.new("t", "SOLIDIFY")
    skin.thickness, skin.offset = thick, offset
    return apply(thing)


# Oilskins, each hanging by its collar from a peg at the origin, with its back to the wall at z = -0.1.

def oilskin(color, long, seed, rough=0.42):
    dark = mix(color, "#000000", 0.55)
    pale = mix(color, "#fff4d0", 0.08)
    coat = Garment([[-long, 0.225, 0.09], [-long * 0.7, 0.2, 0.088], [-0.6, 0.182, 0.088], [-0.4, 0.18, 0.09], [-0.24, 0.168, 0.082], [-0.15, 0.132, 0.066], [-0.08, 0.075, 0.052], [-0.02, 0.052, 0.043]],
                   folds=0.021, waves=5, color=color, dark=dark, rough=rough, seed=seed, count=26)
    parts = [coat.body(9)]
    for s in (1, -1):
        path = [[0.222, -0.76 - 0.01 * seed, 0.05], [0.226, -0.62, 0.045], [0.216, -0.46, 0.03], [0.2, -0.31, 0.012], [0.172, -0.2, 0.0], [0.12, -0.12, 0.0]]
        parts.append(coat.sleeve(s, path, [0.052, 0.05, 0.053, 0.056, 0.057, 0.04], 0.72))
    parts.append(coat.strip([[0.1, -long + 0.03], [0.1, -long * 0.75], [0.1, -0.6], [0.1, -0.35], [0.12, -0.16], [0.14, -0.06]], [0.034] * 6, 0.008, 0.005, pale, 2))
    collar = loft([[coat.at(-math.tau * k / 20, y, off) for k in range(20)] for y, off in ((-0.075, 0.006), (-0.03, 0.012), (0.004, 0.016), (0.0, 0.006), (-0.04, 0.002))], caps=False, smooth=60)
    parts.append(tint(collar, pale, rough))
    for y in (-0.2, -0.36, -0.52, -0.68):
        x_, y_, z_ = coat.at(0.1, y, 0.018)
        parts.append(tint(lathe([[0, 0], [0.011, 0], [0.012, 0.003], [0, 0.005]], [x_, y_, z_], 7, [90, 0, 0]), "#2a2018", rough))
    parts.append(tint(tube([[-0.022, -0.03, -0.045], [0, 0.012, -0.018], [0.022, -0.03, -0.045]], 0.003, 4, steps=2), dark, rough))
    for thing in parts:
        bend(thing, lambda x, y, z: [x, y, -0.05 + (z + 0.05) * 0.15 if z < -0.05 else z])
    return parts


def brimmed(rows, color, band, rough, warp, seed=1, sides=28):
    """A hat standing on its brim. `rows` are [radius, height] from under the brim's edge up to the crown. `warp(a, r)` lifts the brim."""
    rings = [[[r * 0.92 * math.sin(math.tau * k / sides), y + warp(math.tau * k / sides, r), r * 1.06 * math.cos(math.tau * k / sides)] for k in range(sides)][::-1] for r, y in rows]
    hat = loft(rings, caps=True, smooth=60)
    kit._outward(hat)
    dark = mix(color, "#000000", 0.45)
    return [tint(hat, lambda p, n: band[0] if band and band[1] < p.y - warp(math.atan2(p.x, p.z), 0) < band[2] and math.hypot(p.x, p.z) < band[3] else mix(dark, color, 0.3 + 0.7 * speck(p, 0.035, seed)), rough)]


def souwester(color):
    # Long behind, short in front, with a seamed crown.
    warp = lambda a, r: -0.045 * max(0, (r - 0.09) / 0.1) * (0.35 - 0.65 * math.cos(a))
    rows = [[0.085, 0.004], [0.13, -0.002], [0.165, -0.006], [0.172, -0.002], [0.13, 0.008], [0.1, 0.018], [0.096, 0.05], [0.085, 0.085], [0.055, 0.108], [0.012, 0.114]]
    hat = brimmed(rows, color, None, 0.42, warp)
    bend(hat[0], lambda x, y, z: [x, y, z - 0.3 * max(0, math.hypot(x, z) - 0.09) * (z < 0)])
    for i in range(6):
        a = math.tau * i / 6
        hat.append(tint(tube([[r * 0.93 * math.sin(a), y + 0.001, r * 1.07 * math.cos(a)] for r, y in rows[6:]], 0.0028, 4, steps=1), mix(color, "#000000", 0.4), 0.42))
    return hat


if want("moby_oilskins"):
    hung_hat = souwester("#7a6430")
    for thing in hung_hat: # By its brim, crown outward, from a peg at the origin.
        place(thing, [0, -0.13, 0.03], [78, 0, 0])
    save_set("moby_oilskins", "Oilskin coats and a sou'wester, on pegs", {"Yellow": oilskin("#7a642c", 1.0, 1), "Ochre": oilskin("#64531f", 0.94, 2), "Black": oilskin("#34322c", 0.98, 3), "Hat": hung_hat})


# Footwear, toes to +z.

def shoe(s, shaft, color, kind, sides=16):
    """One shoe or boot. `s` is the side it is for."""
    def foot(k, w, z0, z1, y, toe=0.0):
        a = math.tau * k / sides
        c, sn = math.cos(a), math.sin(a)
        narrow = 1 - 0.16 * ease(-0.2, -1, c) + 0.05 * math.sin(max(0, c) * math.pi) - 0.06 * ease(0.5, 1, c)
        x = w * math.copysign(abs(sn) ** 0.86, sn) * narrow - 0.007 * s * ease(0, 1, c)
        return [x, y + toe * ease(0.3, 1, c), (z0 + z1) / 2 + c * (z1 - z0) / 2]
    rows = [(0.040, -0.098, 0.142, 0.018, 0.004), (0.044, -0.101, 0.146, 0.034, 0.002), (0.043, -0.099, 0.14, 0.054, -0.006), (0.039, -0.096, 0.1, 0.076, 0.0)]
    if shaft:
        rows += [(0.037, -0.094, 0.05, 0.1, 0), (0.039, -0.092, 0.026, 0.13, 0), (0.044, -0.096, 0.022, 0.13 + (shaft - 0.13) * 0.45, 0), (0.05, -0.103, 0.026, shaft - 0.02, 0), (0.051, -0.104, 0.027, shaft, 0)]
    else:
        rows += [(0.036, -0.094, 0.052, 0.088, -0.004)]
    slump = 0.006 if shaft else 0
    upper = [[[p[0] + slump * math.sin(p[1] * 30 + s), p[1], p[2] + slump * math.sin(p[1] * 24 + s * 2)] for p in (foot(k, *row) for k in range(sides))] for row in rows]
    rim = upper[-1]
    cx, cz = sum(p[0] for p in rim) / sides, sum(p[2] for p in rim) / sides
    upper += [[[cx + (p[0] - cx) * 0.88, p[1] - 0.003, cz + (p[2] - cz) * 0.92] for p in rim], [[cx + (p[0] - cx) * 0.8, max(0.045, p[1] - 0.09 if shaft else 0.045), cz + (p[2] - cz) * 0.85] for p in rim]]
    top = rim[0][1]
    dark = mix(color, "#000000", 0.6)
    leather = lambda p, n: dark if p.y < top - 0.004 and math.hypot(p.x - cx, (p.z - cz) * 0.6) < 0.033 and p.y > 0.04 and n.y > -0.2 and not shaft and p.z < 0.045 else mix(mix(color, "#000000", 0.35), mix(color, "#c8a878", 0.12), speck((p.x, p.y * 1.4, p.z), 0.022, s))
    parts = [tint(loft(upper, smooth=70), leather, 0.55)]
    sole = [[foot(k, *row) for k in range(sides)] for row in ((0.043, -0.102, 0.147, 0.0105, 0.006), (0.047, -0.106, 0.151, 0.013, 0.006), (0.046, -0.105, 0.15, 0.0205, 0.005))]
    parts.append(tint(loft(sole), mix(color, "#000000", 0.7), 0.55))
    parts.append(tint(loft([[foot(k, *row) for k in range(sides)] for row in ((0.033, -0.092, -0.036, 0, 0), (0.036, -0.097, -0.034, 0.013, 0))]), mix(color, "#000000", 0.7), 0.55))
    if kind == "buckle":
        parts.append(tint(tube([[-0.018, 0.078, 0.052], [0.018, 0.078, 0.052], [0.019, 0.064, 0.078], [-0.019, 0.064, 0.078]], 0.0028, 4, closed=True, steps=1), "#a08a50", 0.55))
        parts.append(tint(tube([[-0.043, 0.05, 0.05], [-0.02, 0.077, 0.063], [0, 0.0795, 0.063], [0.02, 0.077, 0.063], [0.043, 0.05, 0.05]], 0.006, 4, steps=1), color, 0.55))
    elif kind == "lace":
        for i in range(3):
            z, y = 0.053 + i * 0.015, 0.0905 - i * 0.0045
            parts.append(tint(tube([[-0.017, y - 0.005, z], [0, y, z + 0.003], [0.017, y - 0.005, z]], 0.0018, 3, steps=1), "#6a5c48", 0.55))
    elif shaft: # Pull straps and a seam.
        for q in (-1, 1):
            parts.append(tint(tube([[q * 0.048, shaft - 0.035, -0.038], [q * 0.055, shaft + 0.012, -0.038], [q * 0.047, shaft + 0.018, -0.038], [q * 0.042, shaft - 0.02, -0.038]], 0.0045, 4, steps=1), color, 0.55))
    return parts


def pair(shaft, color, kind, apart=0.055, turns=(5, -5)):
    out = []
    for s, turn in zip((1, -1), turns):
        for thing in shoe(s, shaft, color, kind):
            out.append(place(thing, [s * apart, 0, 0], [0, turn, 0]))
    return out


if want("moby_shoes"):
    kicked = [*(place(t, [-0.09, 0, 0], [0, 14, 0]) for t in shoe(-1, 0, "#2c2520", "lace")), *(place(t, [0.1, 0, 0], [0, -38, 0]) for t in shoe(1, 0, "#2c2520", "lace"))]
    save_set("moby_shoes", "Sailors' boots and shoes", {"Boots": pair(0.29, "#4a3a2c", "boot"), "TallBoots": pair(0.36, "#28221d", "boot", 0.065), "Boot": shoe(1, 0.29, "#3c2c20", "boot"), "Kicked": kicked, "Shoes": pair(0, "#ffffff", "lace"), "Buckled": pair(0, "#ffffff", "buckle")}, 0.5)


# Hats, standing on their brims.

if want("moby_hats"):
    slouch = lambda a, r: (0.026 * math.sin(a * 2 + 0.6) + 0.012 * math.sin(a * 3)) * max(0, (r - 0.085) / 0.09)
    felt = brimmed([[0.082, 0.004], [0.13, 0.0], [0.176, 0.002], [0.18, 0.006], [0.13, 0.007], [0.092, 0.01], [0.086, 0.05], [0.082, 0.09], [0.062, 0.112], [0.02, 0.104]], "#3e352c", ("#16120e", 0.011, 0.034, 0.1), 0.95, slouch)
    bend(felt[0], lambda x, y, z: [x, y - 0.022 * ease(0.09, 0.115, y) * math.exp(-(x / 0.03) ** 2), z])
    curl = lambda a, r: 0.018 * abs(math.sin(a)) ** 2 * max(0, (r - 0.095) / 0.05)
    tall = brimmed([[0.088, 0.003], [0.12, 0.0], [0.15, 0.001], [0.153, 0.006], [0.12, 0.006], [0.094, 0.01], [0.09, 0.06], [0.092, 0.115], [0.099, 0.142], [0.096, 0.148], [0.05, 0.15]], "#22201f", ("#0b0a0a", 0.011, 0.04, 0.1), 0.95, curl)
    # A knitted sailor's cap: a deep turned-up edge under a full, flat crown.
    n = 32
    knit = lambda k, r: r * (1 + (0.012 if k % 2 else -0.008))
    cap_rows = [(0.084, 0.0), (0.098, 0.004), (0.1, 0.028), (0.096, 0.04), (0.09, 0.042), (0.098, 0.056), (0.106, 0.075), (0.096, 0.098), (0.062, 0.112), (0.012, 0.115)]

    def capped(low, high, tuft):
        cap = loft([[[knit(k, r) * math.cos(math.tau * k / n), y + 0.004 * math.sin(math.tau * k / n * 2), -knit(k, r) * math.sin(math.tau * k / n)] for k in range(n)] for r, y in cap_rows], smooth=80)
        return [tint(cap, lambda p, m: mix(low, high, 0.45 * (p.y > 0.041) + 0.5 * speck(p, 0.01)), 0.95), tint(ball([0.036, 0.03, 0.036], [0, 0.12, 0], 9, 6, change=lambda w: 1 + 0.12 * math.sin(w.x * 14) * math.sin(w.z * 13)), tuft, 0.95)]
    broad = brimmed([[0.082, 0.004], [0.14, 0.0], [0.198, 0.002], [0.203, 0.007], [0.14, 0.008], [0.094, 0.011], [0.09, 0.06], [0.086, 0.1], [0.066, 0.118], [0.02, 0.122]], "#4b463d", ("#2a2620", 0.012, 0.036, 0.1), 0.95, lambda a, r: 0.016 * math.sin(a) ** 2 * max(0, (r - 0.1) / 0.1), 3)
    save_set("moby_hats", "Slouched, broad and tall hats and a knitted cap", {"Broad": broad, "Slouched": felt, "Tall": tall, "Cap": capped("#141a22", "#3a4654", "#5a2a26"), "Plain": capped("#8a8a8a", "#ffffff", "#2a2624")}, 0.45)

if want("moby_nightcap"):
    # It hangs from a peg at the origin by its point, which bends over with a tassel.
    n = 30
    rows = [(0.0, 0.0, 0.008), (-0.012, 0.0, 0.017), (-0.05, 0.004, 0.032), (-0.09, 0.006, 0.047), (-0.13, 0.004, 0.061), (-0.17, 0.0, 0.074), (-0.21, 0.0, 0.082), (-0.225, 0.0, 0.085), (-0.228, 0, 0.094), (-0.25, 0, 0.097), (-0.272, 0, 0.096), (-0.276, 0, 0.088), (-0.24, 0, 0.078)]
    side = lambda y: next(r0 + (r1 - r0) * (y0 - y) / (y0 - y1) for (y0, _, r0), (y1, _, r1) in zip(rows, rows[1:]) if y1 <= y <= y0)
    rows = [*rows[:2], *[(-0.03 - 0.01 * i + e, 0.0, side(-0.03 - 0.01 * i + e)) for i in range(19) for e in ((0.0008, -0.0008) if i % 6 in (0, 2) else (0,))], *rows[7:]] # A row of points on each side of a stripe's edge keeps it clean.
    rings = []
    for y, x, r in rows:
        ring = []
        for k in range(n):
            a = math.tau * k / n
            fold = 1 + (0.012 if k % 2 else -0.012) + 0.1 * math.sin(a * 3 + 1) * ease(-0.02, -0.08, y) * ease(-0.23, -0.12, y)
            ring.append([x + r * fold * math.cos(a), y, 0.05 - r * 0.62 * fold * math.sin(a)])
        rings.append(ring)
    sock = loft(rings[::-1], smooth=80)
    stripes = lambda p, m: mix(("#7d3a34" if (int((-p.y - 0.03) / 0.02) % 3 == 0 and -0.215 < p.y < -0.03) else "#5a6872") if p.y > -0.222 else "#434d57", "#000000", 0.3 * speck(p, 0.008) + (0.25 if m.y < -0.6 else 0))
    parts = [tint(sock, stripes, 0.95)]
    parts.append(tint(tube([[0, -0.004, 0.05], [0.004, 0.018, 0.055], [0.022, 0.02, 0.07], [0.034, -0.004, 0.086], [0.036, -0.03, 0.094]], [0.008, 0.007, 0.004, 0.003, 0.003], 7, steps=3), "#5a6872", 0.95))
    parts.append(tint(ball(0.017, [0.036, -0.036, 0.095], 8, 6), "#7d3a34", 0.95))
    for i in range(12):
        a = i * 2.4
        parts.append(tint(tube([[0.036, -0.04, 0.095], [0.036 + 0.008 * math.cos(a), -0.06, 0.095 + 0.008 * math.sin(a)], [0.036 + 0.012 * math.cos(a), -0.088 - 0.004 * (i % 3), 0.095 + 0.011 * math.sin(a)]], 0.0028, 3, steps=1), mix("#7d3a34", "#4a1e1a", (i % 3) / 2), 0.95))
    save("moby_nightcap", "Striped nightcap with a tassel, on a peg", shade=0.5)


# Folded clothes, lying on their backs with the last fold to the front.

def folded(w, d, layers, thick, color, seed, stripe=None, collar=False):
    dice = random.Random(seed)
    parts = []
    y = 0
    dark = mix(color, "#000000", 0.45)

    def cloth(p, n):
        c = mix(dark, color, 0.35 + 0.65 * speck((p.x, p.y * 3, p.z), 0.05, seed))
        if stripe and abs((p.x / 0.03) % 1 - 0.5) > 0.36:
            c = mix(c, stripe, 0.7)
        return c
    for layer in range(layers):
        # A sheet doubled over: a rounded fold in front, two loose edges behind.
        t = thick * dice.uniform(0.85, 1.15)
        n, m = 9, 5
        half = t / 2
        ww, dd, sx, sz = w * dice.uniform(0.95, 1.0), d * dice.uniform(0.95, 1.0), dice.uniform(-0.006, 0.006), dice.uniform(-0.006, 0.004)
        # Around the section: along the bottom to the front, round the fold and back along the top.
        section = [(-0.5, 0.06), (-0.2, 0.0), (0.2, 0.0), (0.44, 0.02), (0.5, 0.3), (0.5, 0.7), (0.44, 0.98), (0.2, 1.0), (-0.2, 1.0), (-0.5, 0.94), (-0.49, 0.56), (-0.44, 0.5), (-0.49, 0.44)]
        rings = []
        for i in range(n):
            u = i / (n - 1) * 2 - 1
            edge = 1 - 0.25 * abs(u) ** 8
            ring = []
            for sz_, sy in section:
                sag = 0.004 * math.sin(u * 5 + seed + layer) + 0.003 * math.sin(sz_ * 9 + layer * 2)
                ring.append([sx + u * ww / 2, y + half + (sy - 0.5) * t * edge + sag * (layer > 0 or sy > 0.5) * (1 if sy > 0.5 else 0.6), sz + sz_ * dd * (1 - 0.02 * abs(u) ** 6)])
            rings.append(ring)
        sheet = loft(rings, smooth=75)
        kit._outward(sheet)
        parts.append(tint(sheet, cloth, 0.95))
        y += t * 0.97
    if collar:
        top = y + 0.002
        points = [[-0.05, 0, 0.0], [-0.075, 0.008, -0.05], [-0.04, 0.02, -0.095], [0, 0.024, -0.105], [0.04, 0.02, -0.095], [0.075, 0.008, -0.05], [0.05, 0, 0.0]]
        parts.append(tint(bend(tube([[p[0], top + p[1] * 0.6, p[2] + 0.02] for p in points], [0.004, 0.011, 0.013, 0.013, 0.013, 0.011, 0.004], 6, steps=2), lambda a, b, c: [a, top + (b - top) * 0.75, c]), mix(color, "#ffffff", 0.08), 0.95))
        parts += [tint(ball([0.01, 0.005, 0.01], [0.0, top + 0.003, 0.03 + i * 0.045], 7, 4), "#d8ccb0", 0.95) for i in range(2)]
        parts.append(tint(slab([[-0.014, -0.1], [0.014, -0.1], [0.014, 0.02], [-0.014, 0.02]], 0.004, [0, top - 0.001, 0.01], 0.001, [-90, 0, 0], 1), mix(color, "#ffffff", 0.06), 0.95))
    return parts


def rolled(r, long, color, seed):
    """A shirt rolled up as sailors stow them, along z, with its spiral at the front."""
    dark = mix(color, "#000000", 0.5)
    rings = []
    for z, k in ((-long / 2, 0.8), (-long / 2 + 0.012, 0.96), (-long * 0.2, 1.0), (0, 1.02), (long * 0.25, 0.99), (long / 2 - 0.012, 0.97), (long / 2, 0.84)):
        rings.append([[r * k * (1 + 0.03 * math.sin(a * 3 + z * 20 + seed)) * math.cos(a), r * 0.94 + r * k * 0.94 * (1 + 0.03 * math.sin(a * 2 + z * 14 + seed)) * math.sin(a), z] for a in (math.tau * i / 18 for i in range(18))])
    body = loft(rings, smooth=70)
    kit._outward(body)
    out = [tint(body, lambda p, n: mix(dark, color, 0.35 + 0.65 * speck((p.x, p.y, p.z * 0.4), 0.03, seed)) if abs(n.z) < 0.7 else dark, 0.95)]
    turns = [[(r * 0.84 - 0.0) * (0.12 + 0.88 * i / 40) * math.cos(i * 0.47 + seed), r * 0.94 + r * 0.8 * (0.12 + 0.88 * i / 40) * math.sin(i * 0.47 + seed), long / 2 - 0.002] for i in range(41)]
    out.append(tint(tube(turns, r * 0.075, 4, steps=1), color, 0.95))
    for z in (-long * 0.22, long * 0.22):
        out.append(tint(tube([[r * 1.03 * math.cos(math.tau * i / 14), r * 0.94 + r * 0.99 * math.sin(math.tau * i / 14), z] for i in range(14)], 0.003, 3, closed=True, steps=1), "#8a7650", 0.95))
    return out


if want("moby_clothes"):
    save_set("moby_clothes", "Clothes folded and rolled for a ship's shelves", {
        "Shirts": folded(0.3, 0.23, 4, 0.03, "#c2b698", 1, collar=True), "Red": folded(0.3, 0.23, 4, 0.03, "#7a4034", 2, collar=True), "Blue": folded(0.3, 0.23, 4, 0.03, "#54687c", 3, "#a8a890"),
        "Coat": folded(0.42, 0.3, 3, 0.042, "#343a46", 4), "Blanket": folded(0.23, 0.3, 3, 0.031, "#ffffff", 5),
        "RolledLinen": rolled(0.052, 0.22, "#b4a688", 1), "RolledBrown": rolled(0.055, 0.21, "#77624c", 2)}, 0.5)


# Food and stores.

def biscuit(at, turn, seed):
    n = 18
    rows = [(0.040, 0.0), (0.047, 0.004), (0.047, 0.010), (0.041, 0.0135)]
    rings = [[[r * (1 + 0.03 * math.sin(3 * math.tau * k / n + seed)) * math.cos(math.tau * k / n), y, -r * (1 + 0.03 * math.sin(3 * math.tau * k / n + seed)) * math.sin(math.tau * k / n)] for k in range(n)] for r, y in rows]
    bread = loft(rings, smooth=70)
    baked = lambda p, m: mix(mix("#7a5630", "#b8935c", speck(p, 0.02, seed)), "#c8aa74", ease(0.044, 0.02, math.hypot(p.x, p.z)) * 0.5)
    things = [tint(bread, baked, 0.95)]
    pricks = [(0, 0)] + [(0.022 * math.cos(math.tau * i / 6), 0.022 * math.sin(math.tau * i / 6)) for i in range(6)]
    for x, z in pricks: # Docked, so that it bakes flat.
        things.append(tint(mesh([(x + 0.0028 * math.cos(math.tau * i / 5), 0.0138, z - 0.0028 * math.sin(math.tau * i / 5)) for i in range(5)], [tuple(range(5))]), "#4a3018", 0.95))
    for thing in things:
        place(thing, at, turn)
    return things


if want("moby_biscuits"):
    def heap(count, w, d, seed):
        dice = random.Random(seed)
        out = []
        for i in range(count):
            level = i * 3 // count
            q = i * 2.4
            out += biscuit([w * (1 - level * 0.27) * math.cos(q) * dice.uniform(0.35, 1), 0.004 + level * 0.017 + dice.uniform(0, 0.008), d * (1 - level * 0.2) * math.sin(q) * dice.uniform(0.3, 1)], [dice.uniform(-14, 14), dice.uniform(0, 360), dice.uniform(-12, 12)], i)
        return out
    save_set("moby_biscuits", "Ship's biscuit", {"Heap": heap(16, 0.13, 0.035, 2), "Round": heap(22, 0.15, 0.15, 4)}, 0.6)

if want("moby_oakum"):
    # Picked rope: a soft heap with loose strands all over it.
    dice = random.Random(4)
    parts = []
    lumps = [([-0.08, 0.03, 0.02], [0.17, 0.12, 0.15]), ([0.06, 0.035, -0.02], [0.18, 0.13, 0.16]), ([0.0, 0.075, 0.01], [0.16, 0.11, 0.14]), ([0.12, 0.02, 0.05], [0.11, 0.08, 0.1])]
    for i, (at, size) in enumerate(lumps):
        lump = ball(size, at, 14, 9, change=lambda w, i=i: 1 + 0.2 * (speck(w, 0.35, i) - 0.5) + 0.12 * math.sin(w.x * 11 + w.y * 7 + i))
        parts.append(tint(lump, lambda p, n: mix("#5e4c30", "#ab946a", speck((p.x * 1.0, p.y * 3, p.z), 0.012, 3)), 1.0))
    for i in range(70):
        at, size = lumps[i % 4]
        q, h = dice.uniform(0, math.tau), dice.uniform(-0.1, 1.2)
        path = []
        for k in range(5):
            b, e = q + (k - 2) * dice.uniform(0.25, 0.5), h + (k - 2) * dice.uniform(-0.25, 0.25)
            out = 1.04 + dice.uniform(0, 0.14)
            path.append([at[0] + size[0] / 2 * out * math.cos(b) * math.cos(e), max(0.0, at[1] + size[1] / 2 * out * math.sin(e)), at[2] + size[2] / 2 * out * math.sin(b) * math.cos(e)])
        parts.append(tint(tube(path, [0.001, 0.0032, 0.0036, 0.003, 0.0008], 3, steps=2, caps=False), mix("#7d683f", "#c4ae82", dice.random()), 1.0))
    save("moby_oakum", "A heap of picked oakum", shade=0.7)

if want("moby_sails"):
    # A sail made up into a long bundle with gaskets, and a smaller one thrown on top.
    def bundle(long, r, color, seed, ties):
        n, m = 20, 17
        rings = []
        for j in range(m):
            t = j / (m - 1) * 2 - 1
            near = min(abs(t - q) for q in ties)
            fat = (1 - abs(t) ** 5 * 0.55) * (0.8 + 0.2 * ease(0.0, 0.16, near))
            rings.append([[t * long / 2, max(0, r * 0.72 + r * 0.75 * fat * math.sin(a) * (1 + 0.1 * math.sin(a * 5 + t * 4 + seed))), r * fat * math.cos(a) * (1 + 0.1 * math.sin(a * 4 + t * 5 + seed))] for a in (math.tau * k / n for k in range(n))])
        body = loft(rings, smooth=70)
        kit._outward(body)
        out = [tint(body, lambda p, q: mix(mix(color, "#000000", 0.5), color, 0.25 + 0.75 * (0.5 + 0.5 * math.sin(math.atan2(p.y - r * 0.72, p.z) * 5 + p.x * 6 + seed)) * speck(p, 0.09) ** 0.3), 0.95)]
        for q in ties:
            out.append(tint(tube([[q * long / 2 + 0.008 * math.sin(a * 2), max(0.004, r * 0.72 + r * 0.66 * math.sin(a)), r * 0.87 * math.cos(a)] for a in (math.tau * k / 14 for k in range(14))], 0.008, 4, closed=True, steps=1), "#8f7a55", 0.95))
        return out
    big = bundle(0.66, 0.17, "#aba188", 1, (-0.5, 0, 0.5))
    small = [place(t, [-0.05, 0.215, 0.02], [0, 24, 3]) for t in bundle(0.46, 0.11, "#9b9178", 2, (-0.4, 0.4))]
    save("moby_sails", "Two small sails, made up and tied", shade=0.6)


# The library.

if want("moby_wing_chair"):
    hide, wood = "#5e2c20", "#2c1a10"

    def leather(p, n):
        worn = ease(0.5, 0.8, speck(p, 0.05, 2)) * 0.4 + 0.35 * ease(0.5, 1, n.y)
        return mix(mix(hide, "#000000", 0.4), mix(hide, "#a86a48", 0.4), 0.35 + worn * 0.8 + 0.2 * (speck(p, 0.012) - 0.5))
    parts = []

    def soft(size, at, plump, turn=(0, 0, 0), cuts=5):
        parts.append(tint(cushion(size, at, plump, turn, cuts), leather, 0.5))
        return parts[-1]
    parts.append(tint(box([0.7, 0.17, 0.66], [0, 0.17, 0.0], 0.03, 2), leather, 0.5))
    soft([0.55, 0.17, 0.6], [0, 0.31, 0.06], 0.32, cuts=6)
    # The back leans, with a rolled top and deep buttons.
    back = soft([0.6, 0.74, 0.17], [0, 0.38, -0.27], 0.28, (-9, 0, 0), 8)
    for bx in (-0.15, 0, 0.15):
        for by in ((0.62, 0.84) if bx else (0.54, 0.74, 0.92)):
            lean = -0.27 - (by - 0.38) * math.tan(math.radians(9))
            bend(back, lambda x, y, z, bx=bx, by=by: [x, y, z - 0.03 * math.exp(-((x - bx) ** 2 + (y - by) ** 2) / 0.0022) * (z > -0.28 - (y - 0.38) * 0.158)])
            parts.append(tint(ball([0.022, 0.022, 0.012], [bx, by, lean + 0.062], 8, 5), hide, 0.5))
    for s in (-1, 1):
        # A wing flows down into each arm.
        outline = [[-0.3, 0.42], [0.0, 0.42], [0.0, 0.62], [-0.06, 0.7], [-0.09, 0.84], [-0.1, 0.98], [-0.17, 1.06], [-0.34, 1.07], [-0.38, 1.02]]
        wing = slab([[-x, y] for x, y in outline][::-1], 0.075, round=0.032, steps=3)
        place(wing, [s * 0.325, 0, 0.0], [0, 90, 0])
        parts.append(tint(finer(wing, 0), leather, 0.5))
        arm = loft([[[s * 0.335 + (0.052 + 0.02 * ease(0.52, 0.6, y)) * math.copysign(abs(math.cos(a)) ** 0.6, math.cos(a)), y, z0 + (z1 - z0) * (0.5 - 0.5 * math.copysign(abs(math.sin(a)) ** 0.3, math.sin(a)))] for a in (math.tau * k / 16 for k in range(16))] for y, z0, z1 in ((0.17, -0.3, 0.33), (0.3, -0.3, 0.335), (0.48, -0.3, 0.335), (0.56, -0.3, 0.35), (0.6, -0.3, 0.355), (0.625, -0.28, 0.33))], smooth=70)
        kit._outward(arm)
        parts.append(tint(arm, leather, 0.5))
        parts.append(tint(cylinder(0.056, 0.03, [s * 0.335, 0.58, 0.33], 0.012, 16, [90, 0, 0]), leather, 0.5))
        for i in range(9): # Brass nails down the arm's face.
            parts.append(tint(ball([0.011, 0.011, 0.006], [s * 0.335 + 0.024, 0.2 + i * 0.038, 0.333], 6, 4), "#9a7a3e", 0.5))
            parts.append(tint(ball([0.011, 0.011, 0.006], [s * 0.335 - 0.024, 0.2 + i * 0.038, 0.333], 6, 4), "#9a7a3e", 0.5))
        for z, tilt in ((0.28, 0), (-0.28, 14)):
            leg = lathe([[0, 0], [0.018, 0], [0.024, 0.014], [0.014, 0.035], [0.022, 0.07], [0.028, 0.11], [0.022, 0.13], [0.032, 0.15], [0.034, 0.18]], sides=12)
            parts.append(tint(place(leg, [s * 0.29, 0, z], [tilt, 0, 0]), wood, 0.5))
    save("moby_wing_chair", "Buttoned leather wing chair", shade=0.6)

if want("moby_vertebra"):
    # A whale's backbone, standing on its flat face: a drum, an arch and three long wings.
    bone = lambda p, n: mix(mix("#8f8468", "#ddd2b8", 0.3 + 0.7 * speck(p, 0.03, 1)), "#6a5f48", 0.6 * ease(0.62, 0.8, speck(p, 0.012, 5)))

    def worn(thing, by=0.004):
        return tint(rough_up(thing, by, 0.03, 2), bone, 0.75)
    n = 28
    rows = [(0.012, 0.03), (0.0, 0.09), (0.004, 0.135), (0.022, 0.146), (0.05, 0.13), (0.1, 0.116), (0.15, 0.13), (0.178, 0.146), (0.196, 0.135), (0.2, 0.09), (0.188, 0.03)]
    worn(loft([[[(r + 0.007 * math.sin(a * 2 + 1)) * math.cos(a), y, -(r + 0.005 * math.sin(a * 3)) * 0.93 * math.sin(a)] for a in (math.tau * k / n for k in range(n))] for y, r in rows], smooth=70), 0.003)

    def blade(path, wide, thick, across):
        """A flat bone along a path: `across` is the way it is wide."""
        rings = []
        across = Vector(across).normalized()
        for i, point in enumerate(path):
            ahead = (Vector(path[min(i + 1, len(path) - 1)]) - Vector(path[max(i - 1, 0)])).normalized()
            up = ahead.cross(across).normalized()
            rings.append([list(Vector(point) + across * wide[i] * math.cos(a) + up * thick[i] * math.sin(a)) for a in (math.tau * k / 12 for k in range(12))])
        thing = loft(rings, smooth=70)
        kit._outward(thing)
        return worn(finer(thing, 1), 0.003)
    for s in (-1, 1):
        blade([[s * 0.09, 0.1, 0.01], [s * 0.17, 0.1, 0.012], [s * 0.24, 0.105, 0.02], [s * 0.3, 0.11, 0.03]], [0.05, 0.036, 0.045, 0.058], [0.03, 0.016, 0.013, 0.01], [0, 1, 0])
        blade([[s * 0.055, 0.11, -0.1], [s * 0.066, 0.115, -0.15], [s * 0.05, 0.12, -0.2], [0.0, 0.122, -0.228]], [0.05, 0.045, 0.05, 0.055], [0.022, 0.016, 0.016, 0.02], [0, 1, 0])
        blade([[s * 0.045, 0.14, -0.19], [s * 0.06, 0.2, -0.2], [s * 0.066, 0.235, -0.215]], [0.024, 0.02, 0.014], [0.014, 0.012, 0.009], [0, 0, 1])
    blade([[0, 0.12, -0.2], [0, 0.13, -0.28], [0, 0.145, -0.37], [0, 0.16, -0.46]], [0.055, 0.044, 0.05, 0.062], [0.026, 0.013, 0.012, 0.014], [0, 1, 0])
    save("moby_vertebra", "Backbone of a whale", shade=0.65)


# The town.

if want("moby_flannel"):
    # A checked woolen shirt on a peg at the origin.
    color, dark = "#5a3a5e", "#2c1a30"
    shirt = Garment([[-0.72, 0.215, 0.07], [-0.55, 0.205, 0.075], [-0.36, 0.19, 0.08], [-0.24, 0.178, 0.078], [-0.15, 0.14, 0.064], [-0.08, 0.078, 0.05], [-0.03, 0.054, 0.042]], folds=0.018, waves=6, color=color, dark=dark, rough=0.95, count=48)

    def check(p, n):
        wool = mix(dark, color, 0.35 + 0.65 * speck((p.x, p.y * 0.4, p.z), 0.03, 2))
        lines = max(ease(0.36, 0.42, abs((p.y / 0.06) % 1 - 0.5)), ease(0.3, 0.42, abs((math.atan2(p.x, p.z) * 0.2 / 0.055) % 1 - 0.5)))
        return mix(wool, "#8a6a7c", 0.35 * lines)
    body = shirt.body(24)
    tint(body, check, 0.95)
    parts = [body]
    for s in (1, -1):
        arm = shirt.sleeve(s, [[0.226, -0.66, 0.045], [0.23, -0.54, 0.04], [0.218, -0.4, 0.028], [0.2, -0.28, 0.01], [0.17, -0.18, 0.0], [0.12, -0.11, 0.0]], [0.036, 0.044, 0.049, 0.053, 0.056, 0.04], 0.7)
        parts.append(tint(arm, lambda p, n: mix(dark, color, 0.3 + 0.7 * speck((p.x, p.y * 0.5, p.z), 0.03, s)), 0.95))
        parts.append(tint(shirt.sleeve(s, [[0.226, -0.665, 0.045], [0.229, -0.605, 0.043]], [0.039, 0.042], 0.75), mix(color, "#ffffff", 0.06), 0.95))
        parts.append(shirt.strip([[s * 0.35, -0.1], [s * 0.8, -0.065], [s * 1.5, -0.045], [s * 2.5, -0.04], [s * 3.12, -0.04]], [0.03, 0.026, 0.024, 0.024, 0.024], 0.012, 0.005, mix(color, "#ffffff", 0.06), 2))
    parts.append(shirt.strip([[0.02, -0.42], [0.02, -0.3], [0.02, -0.18], [0.02, -0.09]], [0.022] * 4, 0.006, 0.004, mix(color, "#ffffff", 0.06), 2))
    for y in (-0.14, -0.24, -0.34):
        parts.append(tint(ball([0.012, 0.012, 0.005], shirt.at(0.02, y, 0.013), 7, 4), "#d0c4a8", 0.95))
    parts.append(tint(tube([[-0.02, -0.035, -0.044], [0, 0.012, -0.018], [0.02, -0.035, -0.044]], 0.003, 4, steps=2), dark, 0.95))
    for thing in parts:
        bend(thing, lambda x, y, z: [x, y, -0.05 + (z + 0.05) * 0.15 if z < -0.05 else z])
    save("moby_flannel", "Checked woolen shirt on a peg", shade=0.55)

if want("moby_basket"):
    # Aunt Charity's: a jar of pickles, a roll of flannel and a bunch of quills in a willow basket.
    willow = lambda k: mix("#6b4e2a", "#a07c48", k)
    side = lambda y: 0.19 + 0.05 * (y / 0.22) ** 0.8
    n = 26
    for j in range(11): # Woven round and round, over and under the stakes.
        y = 0.012 + j * 0.0198
        tint(tube([[(side(y) + 0.006 * (1 if (i + j) % 2 else -1)) * math.cos(math.tau * i / n), y, (side(y) + 0.006 * (1 if (i + j) % 2 else -1)) * math.sin(math.tau * i / n)] for i in range(n)], 0.0098, 4, closed=True, steps=1), willow(0.35 + 0.5 * ((j * 7) % 5) / 5), 0.9)
    tint(cylinder(0.186, 0.012, [0, 0.004, 0], 0.003, 24), willow(0.2), 0.9)
    for q in (0, 1): # A plaited rim.
        tint(tube([[(0.243 + 0.007 * math.cos(i * math.pi / 2 + q * math.pi)) * math.cos(math.tau * i / 48), 0.226 + 0.008 * math.sin(i * math.pi / 2 + q * math.pi), (0.243 + 0.007 * math.cos(i * math.pi / 2 + q * math.pi)) * math.sin(math.tau * i / 48)] for i in range(48)], 0.0085, 4, closed=True, steps=1), willow(0.55 + 0.25 * q), 0.9)
    for q in (0, math.pi): # The handle, two willows twisted.
        tint(tube([[-0.24 * math.cos(math.pi * i / 24), 0.16 + 0.27 * math.sin(math.pi * i / 24) + 0.007 * math.sin(i * 1.3 + q), 0.009 * math.cos(i * 1.3 + q)] for i in range(25)], 0.0085, 5, steps=1), willow(0.6), 0.9)
    jar = [[0, 0], [0.05, 0], [0.056, 0.008], [0.057, 0.14], [0.05, 0.16], [0.04, 0.17], [0.043, 0.178], [0.043, 0.188]]
    tint(lathe(jar, [-0.09, 0.05, 0.04], 18), lambda p, m: mix("#38481f", "#7c8a42", 0.8 * ease(0.35, 0.75, speck((p.x, p.y * 0.5, p.z), 0.02, 3))), 0.2)
    cloth = tint(lathe([[0.049, 0.155], [0.058, 0.158], [0.05, 0.18], [0.046, 0.194], [0.02, 0.2], [0, 0.2]], [-0.09, 0.05, 0.04], 18), lambda p, m: mix("#a89468", "#d8caa4", speck(p, 0.012)), 0.9)
    bend(cloth, lambda x, y, z: [x + (x + 0.09) * 0.12 * math.sin(math.atan2(z - 0.04, x + 0.09) * 7) * (y < 0.22), y, z + (z - 0.04) * 0.12 * math.sin(math.atan2(z - 0.04, x + 0.09) * 7) * (y < 0.22)])
    tint(tube([[-0.09 + 0.05 * math.cos(math.tau * i / 14), 0.222, 0.04 + 0.05 * math.sin(math.tau * i / 14)] for i in range(14)], 0.003, 4, closed=True, steps=1), "#6b5030", 0.9)
    for thing in rolled(0.062, 0.3, "#a05a4c", 3):
        place(place(thing, [0, 0, 0], [0, 78, 0]), [0.06, 0.13, -0.09], [0, 0, 7])
    dice = random.Random(3)
    for k in range(7): # Goose quills, tied, points down.
        x, lean, twist = 0.05 + 0.007 * (k % 4), 0.1 + 0.035 * k, k * 0.7
        top = [x + 0.02 + (k - 3) * 0.016, 0.43 + 0.012 * (k % 3), 0.17 - 0.012 * k]
        foot = [x, 0.12, 0.1 + 0.004 * (k % 3)]
        point = lambda t: [foot[i] + (top[i] - foot[i]) * t + (0.02 * math.sin(t * math.pi) if i == 0 else 0) for i in range(3)]
        tint(tube([point(t / 5) for t in range(6)], [0.0028, 0.0028, 0.0024, 0.0018, 0.0012, 0.0006], 4, steps=1), "#d6cdb4", 0.9)
        vane = grid(2, 8, lambda u, v: [a + b for a, b in zip(point(0.42 + 0.58 * v), [(u - 0.4) * 0.036 * math.sin(math.pi * min(1, 0.12 + v * 0.93)) ** 0.6 * math.cos(twist), -abs(u - 0.4) * 0.03 * (1 if v < 0.95 else 0.4), (u - 0.4) * 0.036 * math.sin(math.pi * min(1, 0.12 + v * 0.93)) ** 0.6 * math.sin(twist)])])
        tint(solid(vane, 0.0012), lambda p, m, k=k: mix("#9c9278", "#e6dfcb", 0.4 + 0.6 * speck((p.x, p.y * 3, p.z), 0.01, k)), 0.9)
    tint(tube([[0.066 + 0.018 * math.cos(math.tau * i / 10), 0.2, 0.117 + 0.016 * math.sin(math.tau * i / 10)] for i in range(10)], 0.003, 4, closed=True, steps=1), "#7a2c26", 0.9)
    save("moby_basket", "Willow basket with pickles, flannel and quills", 4200, shade=0.65)

if want("moby_herring"):
    # A smoked herring on a string from the origin, head up.
    rows = [(-0.040, 0.004, 0.003), (-0.05, 0.010, 0.007), (-0.066, 0.0165, 0.010), (-0.09, 0.022, 0.0115), (-0.13, 0.0235, 0.011), (-0.17, 0.018, 0.0085), (-0.2, 0.009, 0.005), (-0.212, 0.0065, 0.003)]
    fish = loft([[[w * math.cos(math.tau * k / 10), y, -d * math.sin(math.tau * k / 10)] for k in range(10)] for y, w, d in rows[::-1]], smooth=80)

    def smoked(p, n):
        c = mix("#5a3c18", "#b8892f", ease(0.012, -0.014, p.x) * 0.8 + 0.3 * speck(p, 0.008))
        return mix(c, "#2c1c0c", 0.6 * ease(-0.066, -0.06, p.y) * ease(-0.05, -0.066, p.y) + 0.35 * ease(0.013, 0.02, p.x))
    tint(fish, smoked, 0.35)
    tint(slab([[0, 0.012], [-0.03, -0.034], [-0.006, -0.016], [0, -0.014], [0.006, -0.016], [0.03, -0.034]], 0.003, [0, -0.212, 0], 0, steps=1), "#6a4a1c", 0.35)
    tint(slab([[0, 0], [0.02, -0.012], [0.004, -0.034]], 0.0025, [0.018, -0.115, 0], 0, steps=1), "#6a4a1c", 0.35)
    tint(slab([[-0.004, 0], [-0.012, -0.024], [0.004, -0.016]][::-1], 0.0025, [-0.018, -0.13, 0], 0, steps=1), "#6a4a1c", 0.35)
    for s in (-1, 1):
        tint(ball([0.007, 0.007, 0.004], [-0.004, -0.056, s * 0.0078], 7, 4), "#141008", 0.35)
    tint(tube([[0, 0.0, 0], [0.001, -0.025, 0], [0.0, -0.046, 0.001]], 0.0018, 4, steps=1), "#8f7a55", 0.35)
    save("moby_herring", "A smoked herring on a string", shade=0.3)
