#!/usr/bin/env python3
"""Shapes soft and living things for the haunted house: coats, sacks, washing, a rat, a canary, hats, boots and a trunk.

    python3 tools/assets/haunted_things.py            all of them
    python3 tools/assets/haunted_things.py haunted_rat only this one
"""
from garment_kit import *

WANT = sys.argv[1:]


def want(name):
    if WANT and name not in WANT:
        return False
    start(5)
    return True


def gather(name):
    """Brings a set's parts, made apart so that they don't shade each other, back to one origin. Data shows one with `only`."""
    path = ROOT / f"art/models/{name}/{name}.gltf"
    model = json.loads(path.read_text())
    for node in model["nodes"]:
        node.pop("translation", None)
    path.write_text(json.dumps(model, separators=(",", ":")))


# Coats. Each hangs by its collar from a peg at the origin, with its back to the wall at z = -0.1.

def peg_coat(color, long, buttons, cape=False, lapels=True, rough=0.95):
    dark = mix(color, "#000000", 0.5)
    pale = mix(color, "#ffffff", 0.05)
    coat = Garment([[-long, 0.215, 0.085], [-long * 0.7, 0.195, 0.085], [-0.6, 0.175, 0.085], [-0.4, 0.178, 0.088], [-0.24, 0.165, 0.08], [-0.15, 0.13, 0.065], [-0.08, 0.075, 0.052], [-0.03, 0.05, 0.042]],
                   folds=0.018, waves=5, color=color, dark=dark, rough=rough)
    parts = [coat.body(11)]
    for s in (1, -1):
        # Empty sleeves hang straight from drooping shoulders.
        path = [[0.212, -0.80, 0.05], [0.218, -0.66, 0.045], [0.214, -0.48, 0.03], [0.2, -0.32, 0.012], [0.172, -0.2, 0.0], [0.12, -0.12, 0.0]]
        parts.append(coat.sleeve(s, path, [0.046, 0.046, 0.05, 0.054, 0.056, 0.04], 0.72))
        parts.append(tint(coat.sleeve(s, [[0.212, -0.805, 0.05], [0.216, -0.735, 0.047]], [0.05, 0.051], 0.74), pale, rough))
        if lapels:
            parts.append(coat.strip([[s * 0.05, -0.5], [s * 0.22, -0.38], [s * 0.42, -0.26], [s * 0.6, -0.15], [s * 0.7, -0.08]], [0.006, 0.026, 0.04, 0.045, 0.025], 0.011, 0.005, pale, 2))
        parts.append(coat.strip([[s * 0.45, -0.11], [s * 0.8, -0.065], [s * 1.5, -0.04], [s * 2.5, -0.035], [s * 3.12, -0.035]], [0.018, 0.024, 0.026, 0.026, 0.026], 0.012, 0.006, pale, 2))
        parts.append(coat.strip([[s * 0.62, -0.7], [s * 0.62, -0.67], [s * 0.62, -0.645]], [0.05, 0.053, 0.053], 0.01, 0.006, pale, 2))
    parts.append(coat.strip([[0.02, -long + 0.03], [0.02, -long * 0.75], [0.02, -0.62], [0.02, -0.48]], [0.026] * 4, 0.006, 0.004, pale, 2))
    if cape: # A shoulder cape, open at the front.
        cloak = Garment([[-0.56, 0.262, 0.135], [-0.4, 0.25, 0.128], [-0.26, 0.21, 0.108], [-0.15, 0.15, 0.08], [-0.08, 0.085, 0.06]], folds=0.016, waves=7, color=pale, dark=dark, rough=rough, seed=4)
        rings = [[cloak.at(0.16 + (math.tau - 0.32) * k / 30, y) for k in range(31)] for y in (-0.56, -0.47, -0.36, -0.26, -0.15, -0.08)]
        sheet = mesh([p for ring in rings for p in ring], [(j * 31 + i, j * 31 + i + 1, (j + 1) * 31 + i + 1, (j + 1) * 31 + i) for j in range(5) for i in range(30)], "cape", 70)
        thick = sheet.modifiers.new("t", "SOLIDIFY")
        thick.thickness = 0.006
        apply(sheet)
        parts.append(cloak.cloth(sheet))
    for i in range(3 if not cape else 2):
        x, y, z = coat.at(0.05, -0.56 - i * 0.13 - (0.06 if cape else 0), 0.014)
        parts.append(tint(lathe([[0, 0], [0.012, 0], [0.013, 0.002], [0.011, 0.004], [0.007, 0.0028], [0, 0.0028]], [x, y, z], 9, [90, 0, 0]), buttons, 0.4))
    parts.append(tint(tube([[-0.022, -0.035, -0.045], [-0.012, 0.0, -0.03], [0, 0.012, -0.018], [0.012, 0.0, -0.03], [0.022, -0.035, -0.045]], 0.003, 5, steps=2), dark, 0.8))
    for thing in parts:
        # What lies against the wall is flat.
        bend(thing, lambda x, y, z: [x, y, max(z, -0.05 + (z + 0.05) * 0.15 if z < -0.05 else z)])
    return parts


if want("haunted_coats"):
    save("haunted_coats", "Four coats hanging by the collar", parts={
        "Black": stand(peg_coat("#26262c", 1.16, "#0c0c0e"), [0, 0, 0]), "Brown": stand(peg_coat("#4a3826", 1.0, "#2a1c10"), [2, 0, 0]),
        "Caped": stand(peg_coat("#2c3038", 1.26, "#8a6c3c", cape=True), [4, 0, 0]), "Laboratory": stand(peg_coat("#d8d0bc", 1.06, "#8a806c", rough=0.9), [6, 0, 0])}, shade=0.6)
    gather("haunted_coats")


# Sacks.

def sack(high, wide, seed, color):
    dice = random.Random(seed)
    neck = high * 0.86
    rows = [[0, 0.74], [0.02, 0.9], [0.07, 1.0], [0.2, 1.04], [0.36, 1.02], [0.52, 0.97], [0.66, 0.84], [0.76, 0.62], [0.83, 0.36], [0.86, 0.24], [0.89, 0.27], [0.94, 0.42], [1.0, 0.5]]
    count = 36
    rings = []
    for t, r in rows:
        ring = []
        for k in range(count):
            a = math.tau * k / count
            # Folds run down from the tie and die out where the flour fills the bag.
            fold = ease(0.42, 0.84, t) * (0.05 + 0.1 * ease(0.8, 0.88, t)) * math.sin(a * 9 + seed)
            sag = 0.05 * math.sin(a * 2 + seed) * ease(0, 0.3, t) + 0.025 * math.sin(a * 5 + t * 9 + seed * 2)
            grow = r * (1 + sag + fold * 1.4) * wide / 2 / 1.06
            ears = 0.05 * high * ease(0.9, 1, t) * math.sin(a * 2 + seed)
            ring.append([grow * math.cos(a), t * high + ears, -grow * math.sin(a) * 0.94])
        rings.append(ring)
    rings.append([[p[0] * 0.8, p[1] - 0.02, p[2] * 0.8] for p in rings[-1]])
    rings.append([[p[0] * 0.35, neck, p[2] * 0.35] for p in rings[-1]])
    bag = loft(rings, smooth=80)

    def cloth(p, n):
        a = math.atan2(p.z, p.x)
        weave = 0.5 + 0.25 * math.sin(p.y * 260) * math.sin(a * 60) + 0.4 * (speck(p, 0.05, seed) - 0.5)
        crease = ease(0.42, 0.84, p.y / high) * (0.5 - 0.5 * math.sin(-a * 9 + seed))
        dusty = 0.35 * ease(0.5, 1, speck(p, 0.12, seed + 2)) + 0.25 * ease(0.12, 0, p.y / high)
        return mix(mix(mix(color, "#000000", 0.18), color, weave), "#2a2218", crease * 0.35 + dusty * 0.4)
    tint(bag, cloth, 1.0)
    twine = tint(tube([[0.128 * wide * math.cos(math.tau * i / 14), neck + 0.004 * math.sin(i * 2), 0.125 * wide * math.sin(math.tau * i / 14)] for i in range(14)], 0.007, 5, closed=True, steps=1), "#8a7448", 0.95)
    knot = [tint(tube([[0.02, neck, 0.125 * wide], [0.03 + s * 0.03, neck - 0.03, 0.17 * wide], [0.03 + s * 0.05, neck - 0.1, 0.2 * wide]], 0.0045, 4, steps=2), "#8a7448", 0.95) for s in (-1, 1)]
    return [bag, twine, *knot]


if want("haunted_sack"):
    sack(0.84, 0.54, 3, "#8c7c5c")
    save("haunted_sack", "Sack of flour, tied at the neck", shade=0.6)


# Washing, pegged to a line at the origin's height. Each piece faces +z.

def hung(outline, color, seed, folds=0.012, waves=9.0, cells=(16, 14), hem=None, thin_=0.004):
    """Cloth between two sides: outline(v) gives the left and right edge at v from 0 (top) to 1."""
    high = outline(None)

    def at(u, v):
        down = 1 - v
        left, right = outline(down)
        x = left + (right - left) * u
        sag = 0.018 * math.sin(math.pi * u) * (1 - down) # Between its pegs.
        z = folds * (0.25 + down) * (math.sin(x * waves * 5 + seed) + 0.5 * math.sin(x * waves * 11 + seed * 2 + down * 2))
        return [x, -down * high - sag + 0.006 * math.sin(x * 20 + seed) * down, z]
    sheet = grid(cells[0], cells[1], at)
    solid = sheet.modifiers.new("t", "SOLIDIFY")
    solid.thickness = thin_
    solid.offset = 0
    apply(sheet)

    def shade(p, n):
        z = p.z / max(folds, 0.001)
        c = mix(mix(color, "#000000", 0.38), color, 0.35 + 0.65 * ease(-1.3, 0.9, z))
        down = -p.y / high
        left, right = outline(max(0, min(1, down)))
        down -= 0.018 * math.sin(math.pi * max(0, min(1, (p.x - left) / (right - left)))) * (1 - down) / high
        if hem and any(abs(down - h) < w for h, w in hem[1:]):
            c = mix(c, hem[0], 0.85)
        return c
    return tint(sheet, shade, 0.95)


def peg(x, y=0.0):
    return [tint(box([0.011, 0.075, 0.009], [x, y - 0.05, s * 0.008], 0.003, 1, [s * 5, 0, 0]), "#a08458", 0.8) for s in (-1, 1)]


def shirt(at, color):
    """A nightshirt, hung by its hem edge the right way up, with its sleeves down."""
    def body(v):
        if v is None:
            return 0.78
        half = 0.075 + 0.1 * ease(0, 0.12, v) + 0.075 * v
        return -half, half
    parts = [hung(body, color, 1.0, 0.012, 7, (18, 14))]
    for s in (-1, 1):
        rings = []
        for (x, y, z), r in zip([[0.27, -0.6, 0.01], [0.262, -0.45, 0.005], [0.235, -0.27, 0], [0.18, -0.12, 0], [0.12, -0.05, 0]], [0.034, 0.045, 0.053, 0.06, 0.045]):
            rings.append([[s * x + r * math.cos(math.tau * k / 10) * (1 + 0.08 * math.sin(k * 3 + y * 20)), y, z - 0.4 * r * math.sin(math.tau * k / 10)] for k in range(10)])
        parts.append(tint(loft(rings, smooth=70), lambda p, n: mix(mix(color, "#000000", 0.3), color, 0.3 + 0.7 * speck((p.x, p.y * 0.3, p.z), 0.03, s)), 0.95))
        parts.append(tint(tube([[0, -0.02, 0.012], [s * 0.05, -0.0, 0.008], [s * 0.075, 0.0, 0.0]], 0.009, 5, steps=2), color, 0.95))
    parts += [tint(ball(0.009, [0, -0.08 - i * 0.07, 0.014], 6, 4), "#e8e0cc", 0.4) for i in range(3)]
    return stand(parts + peg(-0.06) + peg(0.06), at)


def towel(at, w, h, color, stripe):
    return stand([hung(lambda v: h if v is None else (-w / 2, w / 2), color, at[0] * 3, 0.012, 8, (16, 12), [stripe, (0.8333, 0.03), (0.9167, 0.03)])] + peg(-w / 2 + 0.03) + peg(w / 2 - 0.03), at)


def pinafore(at, w, h, color, seed=2.0):
    """A bodice, a gathered waist and a wide skirt with a frill."""
    def cut_(v):
        if v is None:
            return h
        half = w * (0.33 + 0.03 * v) if v < 0.36 else w * (0.36 + 0.24 * ease(0.36, 1, v))
        return -half, half
    parts = [hung(cut_, color, seed, 0.016, 8, (20, 16), [mix(color, "#000000", 0.4), (0.37, 0.02), (0.88, 0.006)])]
    for s in (-1, 1):
        parts.append(tint(ball([w * 0.3, h * 0.2, 0.05], [s * w * 0.37, -h * 0.09, 0], 10, 6, change=lambda q: 1 + 0.08 * math.sin(math.atan2(q.y, q.x) * 7)), lambda p, n: mix(mix(color, "#000000", 0.35), color, speck(p, 0.02)), 0.95))
        parts.append(tint(tube([[s * w * 0.1, -h * 0.36, -0.012], [s * w * 0.2, -h * 0.6, -0.03], [s * w * 0.14, -h * 0.8, -0.03]], 0.008, 4, steps=3), color, 0.95))
    return stand(parts + peg(-w * 0.25) + peg(w * 0.25), at)


def stocking(at, color):
    path, radii = [[0, 0, 0], [0.004, -0.14, 0.004], [0, -0.28, 0], [0.004, -0.36, 0.012], [0.01, -0.4, 0.045], [0.012, -0.42, 0.1]], [0.046, 0.043, 0.032, 0.034, 0.032, 0.02]
    leg = tube(path, radii, 9, steps=2)
    bend(leg, lambda x, y, z: [x + 0.004 * math.sin(y * 40), y, z * 1.0 if y < -0.3 else z * 0.4])
    return stand([tint(leg, lambda p, n: mix(mix(color, "#000000", 0.35), color, speck((p.x, p.y * 0.4, p.z), 0.03)), 0.95)] + peg(0), at)


def drawers(at, w, h, color):
    parts = []
    for s in (-1, 1):
        rings = []
        for y, r, x in ((-h, w * 0.17, 0.29), (-h * 0.94, w * 0.2, 0.29), (-h * 0.86, w * 0.19, 0.28), (-h * 0.4, w * 0.24, 0.25), (0, w * 0.25, 0.25)):
            rings.append([[s * w * x + r * math.cos(math.tau * k / 14) * (1 + 0.05 * math.sin(k * 2.5 + y * 9)), y, -0.22 * r * math.sin(math.tau * k / 14) + 0.006 * math.sin(k * 2)] for k in range(14)])
        parts.append(tint(loft(rings, smooth=70), lambda p, n: mix(mix(color, "#000000", 0.35), color, 0.2 + 0.8 * speck((p.x, p.y * 0.3, p.z), 0.03, s)), 0.95))
    return stand(parts + peg(-w * 0.3) + peg(w * 0.3), at)


def on_line(x):
    """The kitchen's line sags to the middle."""
    return 0.092 * abs(x) ** 1.1


if want("haunted_washing"):
    linen = "#c4b89c"
    shirt([-1.05, on_line(1.05), 0], linen)
    towel([-0.45, on_line(0.45), 0], 0.32, 0.44, "#7a4038", "#c4b89c")
    towel([0.1, on_line(0.1), 0], 0.48, 0.64, linen, "#7a4038")
    drawers([0.75, on_line(0.75), 0], 0.38, 0.5, "#a8b0a6")
    save("haunted_washing", "Washing on a kitchen line", shade=0.55)

if want("haunted_nursery_washing"):
    # The four bars of the nursery's drying rack, at its height.
    linen, black = "#d0c8b6", "#24222a"
    y = 2.325
    pinafore([-0.55, y, -0.27], 0.3, 0.52, linen, 1)
    pinafore([0.42, y, -0.27], 0.34, 0.62, linen, 4)
    pinafore([-0.1, y, 0.09], 0.32, 0.58, black, 2)
    stocking([0.33, y, 0.27], black)
    stocking([0.47, y, 0.27], black)
    drawers([-0.5, y, 0.27], 0.42, 0.3, linen)
    save("haunted_nursery_washing", "A child's washing on a drying rack", shade=0.55)


# Living things and one that only sings.

if want("haunted_rat"):
    fur, pale, skin = "#4a3f36", "#7a6c5e", "#a8786e"
    # Nose to rump: [z, height of the middle, half width, half height].
    rows = [[-0.095, 0.034, 0.006, 0.006], [-0.088, 0.036, 0.022, 0.024], [-0.07, 0.041, 0.034, 0.036], [-0.045, 0.045, 0.039, 0.041], [-0.015, 0.045, 0.036, 0.038], [0.012, 0.043, 0.029, 0.032], [0.034, 0.044, 0.024, 0.028],
            [0.052, 0.047, 0.022, 0.024], [0.07, 0.047, 0.018, 0.02], [0.088, 0.043, 0.012, 0.014], [0.102, 0.040, 0.007, 0.0085], [0.108, 0.039, 0.003, 0.004]]
    rings = [[[w * math.cos(math.tau * k / 14), y + h * math.sin(math.tau * k / 14) * (0.8 if math.sin(math.tau * k / 14) < 0 else 1), z] for k in range(14)] for z, y, w, h in rows]
    body = finer(loft(rings, smooth=80), 1, True)
    rough_up(body, 0.0016, 0.007)

    def hair(p, n):
        streak = speck((p.x * 3, p.y * 3, p.z * 0.7), 0.012)
        c = mix(mix(fur, "#1e1814", 0.6), mix(fur, "#8a7a66", 0.35), streak)
        c = mix(c, pale, 0.7 * ease(0.02, 0.008, p.y - 0.004))
        return mix(c, skin, ease(0.099, 0.106, p.z))
    animal = [tint(body, hair, 0.9)]
    for s in (-1, 1):
        ear = ball([0.024, 0.026, 0.005], [0, 0.011, 0], 10, 6, change=lambda q: 1)
        bend(ear, lambda x, y, z: [x, y, z - 6 * x * x])
        place(ear, [s * 0.017, 0.062, 0.05], [-18, s * 38, -s * 22])
        animal.append(tint(ear, lambda p, n: mix(skin, fur, 0.75 if n.z < 0 else 0.15), 0.8))
        animal.append(tint(ball(0.0085, [s * 0.0165, 0.053, 0.078], 8, 6), "#080606", 0.1))
        animal += [tint(tube([[s * 0.006, 0.040, 0.098], [s * (0.02 + 0.004 * i), 0.043 + 0.006 * (i - 1), 0.098], [s * 0.04, 0.042 + 0.012 * (i - 1), 0.088]], [0.0005, 0.0004, 0.0002], 3, steps=1, caps=False), "#b8a890", 0.7) for i in range(3)]
        animal += [tint(box([0.0025, 0.004, 0.001], [s * 0.0013, 0.029, 0.102], 0), "#d8c890", 0.4)]
        haunch = ball([0.03, 0.044, 0.056], [s * 0.028, 0.03, -0.052], 10, 7, [20, 0, 0])
        animal.append(tint(haunch, hair, 0.9))
    parts = {"Body": animal}
    parts["Body"][0]["origin"] = [0, 0, 0]
    spine = [[0, 0.036, -0.088], [0.006, 0.022, -0.115], [-0.008, 0.010, -0.15], [-0.012, 0.006, -0.19], [0.008, 0.005, -0.23], [0.014, 0.004, -0.262]]
    tail = tube(spine, [0.0058, 0.0048, 0.004, 0.0032, 0.0023, 0.0008], 7, steps=3)
    tail["origin"] = [0, 0.036, -0.088]
    parts["Tail"] = [tint(tail, lambda p, n: mix(skin, "#6a4a44", 0.5 + 0.5 * math.sin(p.z * 900)), 0.7)]
    for name, x, z, back in (("LegA", -0.024, 0.026, False), ("LegB", -0.03, -0.045, True), ("LegC", 0.024, 0.026, False), ("LegD", 0.03, -0.045, True)):
        long = 0.036 if back else 0.022
        leg = tint(tube([[x, 0.026, z], [x * 1.08, 0.012, z - (0.006 if back else 0.002)], [x * 1.08, 0.004, z]], [0.009, 0.0055, 0.0042], 6, steps=2), lambda p, n: mix(skin, fur, ease(0.008, 0.018, p.y)), 0.85)
        leg["origin"] = [x, 0.026, z]
        toes = [tint(tube([[x * 1.08, 0.0045, z - 0.004], [x * 1.08 + (i - 1) * 0.003, 0.003, z + long * 0.6], [x * 1.08 + (i - 1) * 0.006, 0.0018, z + long]], [0.0045, 0.0032, 0.0012], 5, steps=1), skin, 0.75) for i in range(3)]
        parts[name] = [leg, *toes]
    save("haunted_rat", "Brown rat, with a tail and legs that move", shade=0.45, parts=parts)

if want("haunted_canary"):
    # A tin toy: two pressed halves with a seam, painted feathers, a key in its back. Its feet stand on the origin.
    gold, deep = "#dcb436", "#a87a1c"
    rows = [[-0.034, 0.018, 0.005, 0.005], [-0.028, 0.02, 0.012, 0.011], [-0.016, 0.027, 0.02, 0.019], [-0.002, 0.034, 0.0235, 0.0235], [0.011, 0.043, 0.0215, 0.023], [0.018, 0.053, 0.017, 0.02], [0.0225, 0.0625, 0.0165, 0.0165], [0.0265, 0.071, 0.0145, 0.0135], [0.031, 0.0775, 0.009, 0.0085], [0.034, 0.081, 0.003, 0.003]]
    turns = [70, 60, 35, 20, 35, 55, 65, 60, 50, 45]
    rings = []
    for (z, y, w, h), tilt in zip(rows, turns): # Each ring leans along the back.
        t = math.radians(tilt if z > 0 else -tilt * 0.2)
        rings.append([[w * math.cos(math.tau * k / 16), y + h * math.sin(math.tau * k / 16) * math.cos(t if z > 0 else 0.3), z - h * math.sin(math.tau * k / 16) * math.sin(t if z > 0 else -0.3)] for k in range(16)])
    body = loft(rings, smooth=80)

    def paintwork(p, n):
        scale = abs(math.sin(p.y * 420 + 1.2 * math.sin(math.atan2(p.x, p.z) * 9)))
        c = mix(gold, "#f0d470", ease(0.03, 0.06, p.y) * 0.5)
        c = mix(c, deep, 0.45 * ease(0.8, 1, scale) * ease(0.06, 0.045, p.y))
        return mix(c, "#6a4a20", 0.7 * ease(0.62, 0.8, speck(p, 0.008, 3))) # Worn through in spots.
    bird = [tint(body, paintwork, 0.35, 0.35)]
    seam = tint(tube([[0, y + h * 0.9, z - (0.006 if z > 0.005 else 0)] for z, y, w, h in rows[1:8]], 0.0008, 4, steps=1), deep, 0.35, 0.35)
    for s in (-1, 1):
        wing = slab([[0.02, 0.012], [0.008, 0.017], [-0.01, 0.012], [-0.03, -0.002], [-0.042, -0.012], [-0.024, -0.01], [-0.006, -0.008], [0.012, -0.002]], 0.003, round=0.0012, steps=1)
        finer(wing, 1)
        bend(wing, lambda x, y, z: [x, y, z - 14 * x * x * 0.4 - 30 * y * y * 0.4])
        place(wing, [s * 0.0235, 0.037, -0.002], [0, -s * 90 + (180 if s > 0 else 0), 0] if False else [0, 90, 0])
        bend(wing, lambda x, y, z, s=s: [x if s > 0 else -(x - 0.0235) - 0.0235 if x > 0 else x, y, -z])
        bird.append(tint(wing, lambda p, n: mix(deep, gold, 0.35 + 0.65 * abs(math.sin((p.z * 0.9 + p.y) * 260))), 0.35, 0.35))
        bird.append(tint(ball(0.0062, [s * 0.0135, 0.0725, 0.0315], 8, 6), "#0a0808", 0.1))
        bird.append(tint(tube([[s * 0.009, 0.016, 0.0], [s * 0.0095, 0.004, 0.003]], 0.0014, 5, steps=1), "#b08a48", 0.35, 0.8))
        for a in (-0.5, 0, 0.5):
            bird.append(tint(tube([[s * 0.0095, 0.004, 0.003], [s * 0.0095 + 0.006 * math.sin(a), 0.004, 0.003 + 0.008 * math.cos(a)], [s * 0.0095 + 0.009 * math.sin(a), -0.004, 0.003 + 0.011 * math.cos(a)]], 0.0011, 4, steps=1), "#b08a48", 0.35, 0.8))
    bird.append(seam)
    key = [tint(tube([[0, 0.043, -0.012], [0, 0.05, -0.045]], 0.0028, 7, steps=1), "#b08a48", 0.35, 0.8)]
    for s in (-1, 1):
        key.append(tint(tube([[0, 0.05, -0.044], [s * 0.012, 0.052 + 0.007, -0.0455], [s * 0.017, 0.0515, -0.046], [s * 0.012, 0.0445, -0.046], [0, 0.049, -0.045]], 0.0019, 5, steps=2), "#b08a48", 0.35, 0.8))
    bird += key
    beak = lathe([[0, 0], [0.0062, 0], [0.0045, 0.006], [0.0018, 0.012], [0, 0.0145]], sides=8)
    place(beak, [0, 0.071, 0.0375], [98, 0, 0])
    beak["origin"] = [0, 0.071, 0.0375]
    tail = slab([[-0.007, 0], [0.007, 0], [0.012, 0.05], [0.004, 0.046], [0, 0.052], [-0.004, 0.046], [-0.012, 0.05]], 0.0022, round=0.0008, steps=1)
    place(tail, [0, 0.019, -0.03], [-104, 0, 0])
    tail["origin"] = [0, 0.019, -0.03]
    save("haunted_canary", "Clockwork canary of painted tin", shade=0.35, parts={"Body": bird, "Beak": [tint(beak, "#c86a20", 0.4)],
         "Tail": [tint(tail, lambda p, n: mix(deep, gold, 0.3 + 0.7 * abs(math.sin(p.x * 500))), 0.35, 0.35)]})


# Mourning.

if want("haunted_wreath"):
    # Flat against a wall, its middle at the origin: bay leaves wired to a hoop, and a crepe bow.
    dice = random.Random(2)
    r = 0.27
    tint(tube([[r * math.cos(math.tau * i / 24), r * math.sin(math.tau * i / 24), 0.03] for i in range(24)], 0.022, 6, closed=True, steps=1), "#1e2418", 0.95)
    leaves = []
    points, faces, shades = [], [], []
    for i in range(150):
        a = math.tau * (i + dice.uniform(-0.4, 0.4)) / 150
        side = dice.uniform(-1, 1)
        lift = 0.035 + 0.03 * math.sqrt(1 - side * side)
        base = Vector(((r + side * 0.03) * math.cos(a), (r + side * 0.03) * math.sin(a), lift))
        way = Vector((-math.sin(a), math.cos(a), 0)) * 0.8 + Vector((math.cos(a), math.sin(a), 0)) * (side * 0.85) + Vector((0, 0, dice.uniform(0.1, 0.45)))
        way.normalize()
        across = way.cross(Vector((0, 0, 1))).normalized()
        up = across.cross(way).normalized()
        long, wide = dice.uniform(0.075, 0.105), dice.uniform(0.014, 0.019)
        n = len(points)
        c = mix(mix("#27331f", "#46542e", dice.random()), "#5e5636", 0.6 * (dice.random() > 0.8))
        for t, w in ((0.3, 1.0), (0.68, 0.85)):
            mid = base + way * long * t - up * (0.012 * t * t)
            points += [mid - across * wide * w + up * 0.005, mid - up * 0.002, mid + across * wide * w + up * 0.005]
        points += [base, base + way * long - up * 0.014]
        faces += [(n + 6, n + 1, n), (n + 6, n + 2, n + 1), (n, n + 1, n + 4, n + 3), (n + 1, n + 2, n + 5, n + 4), (n + 3, n + 4, n + 7), (n + 4, n + 5, n + 7)]
        shades += [mix(c, "#000000", 0.0), mix(c, "#8a9060", 0.35), c, c, mix(c, "#8a9060", 0.35), c, mix(c, "#000000", 0.3), c]
    foliage = mesh(points, faces, "leaves", 80)
    if foliage.data.polygons[0].normal.z < 0:
        for f in foliage.data.polygons:
            f.flip()
    near = {tuple(round_(v, 5) for v in p): c for p, c in zip(points, shades)}
    tint(foliage, lambda p, n: near.get(tuple(round_(v, 5) for v in p), rgb("#2c3626")), 0.7)
    crepe = lambda p, n: mix("#0c0b0f", "#2a2730", speck((p.x, p.y, p.z), 0.012))
    for s in (-1, 1):
        # A loop and a tail, each a folded ribbon.
        loop = [[0, 0, 0.07], [s * 0.05, 0.035, 0.105], [s * 0.115, 0.03, 0.1], [s * 0.125, -0.005, 0.085], [s * 0.07, -0.02, 0.078], [0, -0.004, 0.072]]
        band = tube(loop, [0.012, 0.024, 0.032, 0.032, 0.026, 0.012], 6, steps=3)
        tint(place(bend(band, lambda x, y, z: [x, y, 0.085 + (z - 0.085) * 0.55]), [0, -r - 0.01, 0]), crepe, 0.6)
        tail = grid(3, 10, lambda u, v, s=s: [s * (0.012 + 0.075 * (1 - v)) + (u - 0.5) * (0.035 + 0.045 * (1 - v)), -0.33 * (1 - v) + (0.03 * abs(u - 0.5) * -2 + 0.03 if v == 0 else 0), 0.072 + 0.01 * math.sin(v * 8 + u * 4 + s)])
        thick = tail.modifiers.new("t", "SOLIDIFY")
        thick.thickness = 0.003
        apply(tail)
        tint(place(tail, [0, -r - 0.015, 0]), crepe, 0.6)
    tint(ball([0.04, 0.036, 0.034], [0, -r - 0.01, 0.085], 9, 6), crepe, 0.6)
    save("haunted_wreath", "Mourning wreath of bay leaves with a crepe bow", shade=0.6)

if want("haunted_bonnets"):
    # Each hangs by its crown from a peg at the origin, and faces +z.
    def bonnet(color, ribbon, seed):
        n = 28
        rings = []
        # The crown is a gathered cap at the back, the brim a deep scoop around the face.
        for z, w, h, y, gather in ((0.0, 0.03, 0.03, 0.0, 0), (0.004, 0.07, 0.07, 0.0, 0.05), (0.03, 0.092, 0.095, -0.004, 0.05), (0.07, 0.1, 0.102, -0.008, 0.025), (0.082, 0.102, 0.104, -0.008, 0), (0.12, 0.115, 0.118, -0.006, 0), (0.17, 0.142, 0.142, 0.004, 0), (0.185, 0.146, 0.146, 0.007, 0)):
            ring = []
            for k in range(n):
                a = math.tau * k / n
                g = 1 + gather * math.sin(k * math.pi)
                g += gather * (0.8 if k % 2 else -0.4)
                back = 0.6 * z * ease(0.2, -0.9, math.sin(a)) # Cut away under the chin.
                ring.append([w * g * math.cos(a), y + h * g * math.sin(a) * (0.86 if math.sin(a) < 0 else 1), z - back])
            rings.append(ring)
        shell = mesh([p for ring in rings for p in ring], [(j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i) for j in range(len(rings) - 1) for i in range(n)] + [tuple(range(n))[::-1]], "bonnet", 70)
        kit._outward(shell)
        solid = shell.modifiers.new("t", "SOLIDIFY")
        solid.thickness = 0.004
        apply(shell)
        dark = mix(color, "#000000", 0.5)
        parts = [tint(shell, lambda p, m: mix(dark, color, 0.35 + 0.65 * speck((p.x * 2, p.y * 2, p.z * 0.6), 0.02, seed)) if m.x * p.x + m.y * p.y > -0.002 else mix(dark, "#8a8272", 0.4), 0.9)]
        rim = rings[-1]
        parts.append(tint(tube([p for p in rim[::2]], 0.005, 5, closed=True, steps=2), ribbon, 0.6))
        band = tint(tube([[0.106 * math.cos(math.tau * i / 18), -0.008 + 0.108 * math.sin(math.tau * i / 18) * (0.86 if i > 9 else 1), 0.08 - 0.048 * ease(0.2, -0.9, math.sin(math.tau * i / 18))] for i in range(18)], 0.009, 5, closed=True, steps=1), ribbon, 0.6)
        parts.append(band)
        for s in (-1, 1): # The ties hang down, and a bow sits on one side.
            long = 0.34 + 0.05 * s
            tie = grid(2, 10, lambda u, v, s=s: [s * (0.095 - 0.03 * (1 - v)) + (u - 0.5) * 0.026 + 0.008 * math.sin(v * 9 + seed), -0.05 - long * (1 - v), 0.035 + 0.012 * math.sin(v * 7 + s) + 0.01 * v])
            thick = tie.modifiers.new("t", "SOLIDIFY")
            thick.thickness = 0.002
            apply(tie)
            parts.append(tint(tie, lambda p, m: mix(ribbon, "#000000", 0.4 * speck(p, 0.03)), 0.6))
            loop = tube([[0, 0, 0], [s * 0.022, 0.016, 0.01], [s * 0.044, 0.006, 0.008], [s * 0.034, -0.012, 0.004], [0, 0, 0]], [0.006, 0.011, 0.013, 0.011, 0.006], 5, steps=2)
            parts.append(tint(place(loop, [0.088, 0.062, 0.09], [0, 40, -40]), ribbon, 0.6))
        for i in range(4):
            q = 0.9 + i * 0.28
            parts.append(tint(ball([0.034, 0.03, 0.026], [-0.095 * math.cos(q) - 0.012, 0.1 * math.sin(q), 0.085], 8, 5, change=lambda w: 1 + 0.15 * math.sin(w.x * 9) * math.sin(w.y * 8)), lambda p, m: mix(ribbon, color, speck(p, 0.008)), 0.8))
        for thing in parts: # Tipped forward on the peg.
            place(thing, turn=[14, 0, 0])
        return parts
    save("haunted_bonnets", "Three mourning bonnets with ribbons", shade=0.55, parts={
        "Gray": stand(bonnet("#5a5466", "#141217", 1), [0, 0, 0]), "Lilac": stand(bonnet("#7a7286", "#1a181e", 2), [1, 0, 0]), "Violet": stand(bonnet("#64426a", "#141217", 3), [2, 0, 0])})
    gather("haunted_bonnets")

if want("haunted_boots"):
    # A pair of laced ankle boots 0.25 m high, toes to +z. The game colors the leather.
    def boot(s):
        def foot(k, w, z0, z1, y, toe=0.0):
            a = math.tau * k / 20
            c = math.cos(a)
            z = (z0 + z1) / 2 + c * (z1 - z0) / 2
            narrow = 1 - 0.16 * ease(-0.2, -1, c) + 0.05 * math.sin(max(0, c) * math.pi) - 0.1 * ease(0.5, 1, c)
            return [w * math.sin(a) * abs(math.sin(a)) ** -0.12 * narrow + 0.006 * s * -ease(0, 1, c) if abs(math.sin(a)) > 1e-6 else 0.006 * s * -ease(0, 1, c), y + toe * ease(0.3, 1, c), z]
        upper = [[foot(k, *row) for k in range(20)] for row in ((0.036, -0.096, 0.148, 0.022, 0.004), (0.041, -0.099, 0.152, 0.034, 0.002), (0.04, -0.097, 0.146, 0.052, -0.004), (0.037, -0.094, 0.115, 0.072, 0.0), (0.034, -0.092, 0.068, 0.092, 0.004), (0.033, -0.09, 0.036, 0.115, 0.004),
                (0.034, -0.09, 0.018, 0.145, 0), (0.037, -0.094, 0.014, 0.185, 0), (0.041, -0.1, 0.018, 0.225, 0), (0.043, -0.102, 0.022, 0.25, 0))]
        upper += [[[p[0] * 0.88, p[1] - 0.002, -0.04 + (p[2] + 0.04) * 0.9] for p in upper[-1]], [[p[0] * 0.75, 0.13, -0.04 + (p[2] + 0.04) * 0.75] for p in upper[-1]]]
        leather = lambda p, n: mix("#6c6c6c", "#ffffff", 0.75 * speck((p.x, p.y * 2, p.z), 0.02, s) + 0.25 * ease(0.03, 0.06, p.y)) if n.y > -0.5 or p.y < 0.12 else rgb("#383430")
        parts = [tint(loft(upper, smooth=70), leather, 0.42)]
        sole = [[foot(k, *row) for k in range(20)] for row in ((0.038, -0.1, 0.152, 0.012, 0.007), (0.043, -0.104, 0.158, 0.014, 0.007), (0.043, -0.104, 0.158, 0.021, 0.006), (0.04, -0.1, 0.154, 0.024, 0.005))]
        parts.append(tint(loft(sole), "#1c1814", 0.42))
        heel = [[foot(k, *row) for k in range(20)] for row in ((0.033, -0.1, -0.034, 0, 0), (0.036, -0.103, -0.03, 0.014, 0))]
        parts.append(tint(loft(heel), "#1c1814", 0.42))
        for i in range(6): # Laces, over a tongue.
            y = 0.095 + i * 0.025
            z = [0.066, 0.042, 0.029, 0.021, 0.02, 0.022][i]
            parts.append(tint(tube([[-0.018, y - 0.004, z - 0.01], [0, y + 0.004, z + 0.007], [0.018, y - 0.004 + 0.008, z - 0.01]], 0.0022, 4, steps=2), "#5a544c", 0.42))
        for q in (-1, 1):
            parts.append(tint(tube([[0, 0.222, 0.029], [q * 0.016, 0.232, 0.04], [q * 0.03, 0.22, 0.036], [q * 0.016, 0.214, 0.034], [0, 0.222, 0.029]], 0.002, 4, steps=2), "#5a544c", 0.42))
        named(parts[:1], "leather")
        for thing in parts:
            place(thing, [s * 0.056, 0, 0], [0, s * 4, 0])
    boot(1)
    boot(-1)
    save("haunted_boots", "A pair of laced ankle boots, colored by the game", shade=0.55)

if want("haunted_sheeted_chair"):
    # An armchair, only for the sheet to fall on.
    chair = [box([0.72, 0.36, 0.68], [0, 0.06, 0.02], 0.04), cushion([0.5, 0.16, 0.54], [0, 0.4, 0.06], 0.35), box([0.66, 0.62, 0.14], [0, 0.38, -0.27], 0.06, 3, [-8, 0, 0]),
             tube([[-0.33, 0.6, -0.26], [-0.33, 0.62, 0.1], [-0.33, 0.58, 0.32]], 0.075, 10), tube([[0.33, 0.6, -0.26], [0.33, 0.62, 0.1], [0.33, 0.58, 0.32]], 0.075, 10), box([0.12, 0.5, 0.56], [-0.33, 0.08, 0.02], 0.03), box([0.12, 0.5, 0.56], [0.33, 0.08, 0.02], 0.03)]
    ground = box([4, 0.04, 4], [0, -0.04, 0], 0)
    sheet = cloth([2.25, 2.6], [0, 1.12, -0.04], [*chair, ground], cells=56, frames=110, stiff=0.12, thick=0)
    for thing in [*chair, ground]:
        bpy.data.objects.remove(thing)
    # What spreads on the floor is drawn in, so that it keeps to the chair's own space.
    bend(sheet, lambda x, y, z: [math.copysign(min(abs(x), 0.44 + (abs(x) - 0.44) * 0.3), x), y, math.copysign(min(abs(z), 0.44 + (abs(z) - 0.44) * 0.3), z)])
    thin(sheet, 2400)
    solid = sheet.modifiers.new("t", "SOLIDIFY")
    solid.thickness = -0.004
    solid.use_rim_only = True
    sheet["smooth"] = 80
    tint(sheet, lambda p, n: mix("#a39c8c", "#cfc8b8", 0.4 * speck(p, 0.2) + 0.6 * max(0, n.y)), 0.95)
    save("haunted_sheeted_chair", "Armchair under a dust sheet", shade=0.6)

if want("haunted_cushions"):
    # Square cushions with a corded edge, standing on their lower side, and a bed pillow lying down. Colors that suit old velvet.
    def pillow(w, h, d, color, cord, seed, rough=0.85, dent=0.0):
        n = 12
        sides = []
        for front in (1, -1):
            points = []
            for j in range(n + 1):
                for i in range(n + 1):
                    u, v = i / n * 2 - 1, j / n * 2 - 1
                    pinch = 1 - 0.07 * (1 - u * u) * abs(v) ** 3 - 0.0
                    pinch2 = 1 - 0.07 * (1 - v * v) * abs(u) ** 3
                    puff = ((1 - u ** 4) * (1 - v ** 4)) ** 0.55
                    crease = 0.06 * math.sin(math.atan2(v, u) * 8 + seed) * ease(0.45, 0.95, max(abs(u), abs(v))) * puff
                    hollow = 1 - dent * math.exp(-(u * u + (v + 0.1) ** 2) * 3)
                    points.append([u * w / 2 * pinch2, h / 2 + v * h / 2 * pinch, front * d / 2 * (puff * hollow + crease)])
            faces = [(j * (n + 1) + i, j * (n + 1) + i + 1, (j + 1) * (n + 1) + i + 1, (j + 1) * (n + 1) + i)[::front] for j in range(n) for i in range(n)]
            half = mesh(points, faces, "pillow", 85)
            sides.append(tint(half, lambda p, m: mix(mix(color, "#000000", 0.35), color, 0.3 + 0.7 * speck(p, 0.05, seed)), rough))
            edge = [points[k] for k in [*range(0, n), *[j * (n + 1) + n for j in range(0, n)], *[n * (n + 1) + i for i in range(n, 0, -1)], *[j * (n + 1) for j in range(n, 0, -1)]]]
        if cord:
            sides.append(tint(tube([[p[0], p[1], 0] for p in edge[::2]], 0.0065, 5, closed=True, steps=1), cord, 0.6))
            for x, y in ((-1, 0), (1, 0), (-1, 1), (1, 1)):
                sides.append(tint(lathe([[0, 0], [0.013, 0.002], [0.011, 0.03], [0.006, 0.038], [0.008, 0.046], [0, 0.05]], [x * (w / 2 + 0.006), y * h - (0.02 if y else 0.03), 0], 7, [0, 0, -x * 25]), cord, 0.6))
        return sides
    flat = pillow(0.68, 0.44, 0.2, "#d6cdba", None, 6, 0.95, 0.35)
    for thing in flat: # Lying, with its middle at the origin.
        place(thing, [0, -0.22, 0])
        place(thing, [0, 0, 0], [-90, 0, 0])
    save("haunted_cushions", "Velvet cushions with corded edges, and a bed pillow", shade=0.35, parts={
        "Green": stand(pillow(0.4, 0.38, 0.17, "#3a5040", "#a08048", 1), [0, 0, 0]), "Gold": stand(pillow(0.38, 0.36, 0.16, "#8a6c3c", "#5a2a28", 2), [1, 0, 0]),
        "Khaki": stand(pillow(0.36, 0.32, 0.15, "#8a7c54", "#4c5c6a", 3), [2, 0, 0]), "Blue": stand(pillow(0.34, 0.3, 0.14, "#4c5e70", "#c0b490", 4), [3, 0, 0]), "Pillow": stand(flat, [4, 0, 0])})
    gather("haunted_cushions")


# A traveling trunk, 0.94 m wide and 0.46 m high without its lid. The game colors the leather.

if want("haunted_trunk"):
    wood, brass, iron, inside = "#6a4a2c", "#9a7a40", "#2c2826", "#7a6a50"
    deep, wide, wall = 0.27, 0.47, 0.46

    def leather(p, n):
        scuff = ease(0.62, 0.78, speck(p, 0.03, 4)) + 0.6 * ease(0.1, 0.0, min(abs(abs(p.x) - wide), 0.2)) * speck(p, 0.02)
        return mix(mix("#a8a8a8", "#d8d8d8", speck(p, 0.09)), "#ffffff", min(1, scuff))
    base = []
    skins = [box([wide * 2, 0.43, 0.02], [0, 0.03, s * (deep - 0.01)], 0.004, 1) for s in (-1, 1)] + [box([0.02, 0.43, deep * 2 - 0.04], [s * (wide - 0.01), 0.03, 0], 0) for s in (-1, 1)] + [box([wide * 2 - 0.04, 0.02, deep * 2 - 0.04], [0, 0.03, 0], 0)]
    for skin in skins:
        base.append(tint(finer(skin, 2), leather, 0.7))
    named(base, "hide")
    trim = []

    def slat(size, at, color=wood, round=0.005):
        trim.append(tint(box(size, at, round, 1), (lambda p, n: mix(mix(wood, "#2a1a0e", 0.55), wood, speck((p.x * 0.4, p.y * 0.4, p.z * 0.4) if color == wood else p, 0.02))) if color == wood else color, 0.55 if color == wood else 0.4, 0 if color == wood else 0.75))
    for s in (-1, 1):
        for x in (-0.3, 0, 0.3):
            if not (s > 0 and x == 0):
                slat([0.045, 0.41, 0.014], [x, 0.035, s * (deep + 0.006)])
        slat([wide * 2 + 0.01, 0.045, 0.014], [0, 0.2, s * (deep + 0.004)])
        slat([wide * 2 + 0.024, 0.035, 0.016], [0, 0.42, s * (deep + 0.004)], iron, 0.003)
        slat([wide * 2 + 0.024, 0.035, 0.016], [0, 0.022, s * (deep + 0.004)], iron, 0.003)
        slat([0.014, 0.035, deep * 2 + 0.02], [s * (wide + 0.005), 0.42, 0], iron, 0.003)
        slat([0.014, 0.035, deep * 2 + 0.02], [s * (wide + 0.005), 0.022, 0], iron, 0.003)
        for z in (-1, 1): # Corner caps and feet.
            slat([0.07, 0.07, 0.07], [s * (wide - 0.02), 0.012, z * (deep - 0.02)], brass, 0.012)
            slat([0.045, 0.02, 0.045], [s * (wide - 0.05), 0, z * (deep - 0.05)], wood)
            slat([0.026, 0.35, 0.026], [s * (wide - 0.002), 0.06, z * (deep - 0.002)], iron, 0.005)
        # A leather handle between two loops.
        trim.append(tint(tube([[s * (wide + 0.012), 0.27, -0.1], [s * (wide + 0.026), 0.255, -0.05], [s * (wide + 0.03), 0.245, 0], [s * (wide + 0.026), 0.255, 0.05], [s * (wide + 0.012), 0.27, 0.1]], 0.012, 6, steps=2), "#3a2416", 0.55))
        for z in (-0.1, 0.1):
            slat([0.02, 0.05, 0.034], [s * (wide + 0.008), 0.245, z], brass)
    slat([0.13, 0.12, 0.012], [0, 0.31, deep + 0.006], brass)
    trim.append(tint(cylinder(0.02, 0.012, [0, 0.36, deep + 0.012], 0.003, 12, [90, 0, 0]), brass, 0.4, 0.75))
    trim.append(tint(box([0.006, 0.018, 0.004], [0, 0.35, deep + 0.0225], 0), "#0a0806", 0.55))
    paper = [box([wide * 2 - 0.042, 0.4, 0.003], [0, 0.055, s * (deep - 0.022)], 0) for s in (-1, 1)] + [box([0.003, 0.4, deep * 2 - 0.045], [s * (wide - 0.022), 0.055, 0], 0) for s in (-1, 1)] + [box([wide * 2 - 0.044, 0.003, deep * 2 - 0.044], [0, 0.051, 0], 0)]
    base += trim + [tint(finer(p_, 1), lambda p, n: mix("#5c4c38", "#8a7a5c", speck(p, 0.08)), 0.95) for p_ in paper]
    hinge = [0, wall, -deep]

    def arch(grow, x0, x1, steps=10):
        rings = []
        for x in (x0, x1):
            ring = [[x, wall, -deep - grow]]
            ring += [[x, wall + 0.035 + grow * 0.4 + math.sin(math.pi * i / steps) * (0.115 + grow), -math.cos(math.pi * i / steps) * (deep + grow)] for i in range(steps + 1)]
            ring += [[x, wall, deep + grow]]
            rings.append(ring)
        n = len(rings[0])
        thing = mesh([p for r in rings for p in r], [(i, i + 1, n + i + 1, n + i) for i in range(n - 1)] + [tuple(range(n)), tuple(range(n, 2 * n))] + [(0, n, 2 * n - 1, n - 1)], "arch", 35)
        kit._outward(thing)
        return thing
    lid = []
    for i in range(6): # In pieces, so that wear shows between the slats.
        x = -wide + i * wide / 3
        lid.append(arch(0, x, x + wide / 3))
    whole = arch(0, -wide, wide)
    for piece in lid:
        bpy.data.objects.remove(piece)
    finer(whole, 1)
    whole["origin"] = hinge
    lid = [tint(whole, leather, 0.7)]
    named(lid, "hide")
    for x in (-0.3, 0, 0.3):
        strap = arch(0.011, x - 0.0225, x + 0.0225)
        lid.append(tint(strap, lambda p, n: mix(mix(wood, "#2a1a0e", 0.55), wood, speck(p, 0.02)), 0.55))
    for s in (-1, 1):
        band = arch(0.007, s * wide - 0.016, s * wide + 0.016)
        lid.append(tint(band, iron, 0.4, 0.75))
        lid.append(tint(box([wide * 2 + 0.02, 0.028, 0.014], [0, wall + 0.002, s * (deep + 0.005)], 0.003, 1), iron, 0.4, 0.75))
    lid.append(tint(slab([[-0.035, -0.055], [0.035, -0.055], [0.05, 0.05], [-0.05, 0.05]], 0.01, [0, wall + 0.0, deep + 0.021], 0.004), brass, 0.4, 0.75))
    lid.append(tint(box([0.86, 0.003, 0.48], [0, wall - 0.0045, 0], 0), "#6a4a3c", 0.95))
    save("haunted_trunk", "Traveling trunk with a rounded lid, colored by the game", shade=0.45, parts={"Base": base, "Lid": lid})
