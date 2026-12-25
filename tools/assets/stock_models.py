#!/usr/bin/env python3
"""Makes stock and small gear: crates and cases in the theater, cartons at the bowling alley and in the mall,
the dog wash and the cat's bed there, and the coconuts and shoes of the foley room.

  tools/assets/stock_models.py [NAME ...]
"""
from mall_kit import *
from mall_goods_models import carton

MODELS.clear() # Only those below.

WOOD, BROWN, RED = "#9a7048", "#5b4a36", "#7b2a24"


def crate(size, at, turn=0, seed=0):
    """A nailed packing crate of planks, with a rope handle on its front."""
    w, h, d = size
    dark = lambda n: mottled(mix(WOOD, "#d8b080", 0.16 * ((n * 7 + seed) % 3)), mix(WOOD, "#3a2412", 0.35), 0.05, n + seed)
    out = [tint(box([w - 0.012, h - 0.012, d - 0.012], (0, 0.004, 0), 0.001, 1), "#2a1a0e", 0.95)]
    rows = max(2, round_(h / 0.085))
    for r in range(rows):
        tall = h / rows
        for z in (-1, 1):
            out.append(tint(box([w, tall - 0.005, 0.011], (0, r * tall + 0.002, z * (d / 2 - 0.0055)), 0.0015, 1), dark(r + z), 0.88))
        for x in (-1, 1):
            out.append(tint(box([0.011, tall - 0.005, d - 0.022], (x * (w / 2 - 0.0055), r * tall + 0.002, 0), 0.0015, 1), dark(r + x + 4), 0.88))
    for i in range(3):
        out.append(tint(box([w, 0.011, d / 3 - 0.004], (0, h - 0.004, (i - 1) * d / 3), 0.0015, 1), dark(i + 9), 0.88))
    for x in (-1, 1):
        out.append(tint(box([0.04, h - 0.004, 0.01], (x * (w / 2 - 0.022), 0.002, d / 2 + 0.004), 0.0015, 1), dark(x + 20), 0.88))
        for y in (0.03, h - 0.035):
            out.append(tint(ball([0.008, 0.008, 0.004], (x * (w / 2 - 0.022), y, d / 2 + 0.0095), 6, 4), "#4a4640", 0.5, 0.6))
    out.append(tint(tube([(-0.05, h * 0.62, d / 2), (-0.045, h * 0.52, d / 2 + 0.014), (0, h * 0.45, d / 2 + 0.018), (0.045, h * 0.52, d / 2 + 0.014), (0.05, h * 0.62, d / 2)], 0.0055, 5, steps=2), "#b79a68", 0.95))
    return [place(thing, at, (0, turn, 0)) for thing in out]


def case(size, at, color, turn=0, straps=True, seed=0):
    """A leather traveling case with corners, straps and a handle on the front."""
    w, h, d = size
    out = [tint(box([w, h * 0.62, d], round=0.014, steps=2), mottled(color, mix(color, "#000000", 0.28), 0.06, seed), 0.6),
           tint(box([w * 1.004, h * 0.4, d * 1.006], (0, h * 0.6, 0), 0.014, 2), mottled(mix(color, "#ffffff", 0.04), mix(color, "#000000", 0.28), 0.06, seed + 3), 0.6),
           tint(box([w * 1.006, 0.006, d * 1.01], (0, h * 0.6, 0), 0.001, 1), "#b08a4c", 0.35, 0.8)]
    trim = mix(color, "#000000", 0.45)
    for x in (-1, 1):
        for y in (0, 1):
            out.append(tint(box([0.046, 0.046, 0.014], (x * (w / 2 - 0.02), y * (h - 0.044) - 0.001, d / 2 - 0.004), 0.006, 1), trim, 0.5))
        if straps:
            out.append(tint(box([0.026, h + 0.004, 0.008], (x * w * 0.27, 0, d / 2 + 0.001), 0.002, 1), trim, 0.6))
            out.append(tint(box([0.026, 0.006, d], (x * w * 0.27, h - 0.001, 0), 0.002, 1), trim, 0.6))
        out.append(tint(box([0.034, 0.03, 0.007], (x * w * 0.27, h * 0.52, d / 2 + 0.006), 0.002, 1), "#b08a4c", 0.35, 0.8))
    out.append(tint(tube([(-0.055, h * 0.44, d / 2), (-0.05, h * 0.44, d / 2 + 0.018), (0, h * 0.42, d / 2 + 0.024), (0.05, h * 0.44, d / 2 + 0.018), (0.055, h * 0.44, d / 2)], 0.007, 6, steps=2), trim, 0.6))
    return [place(thing, at, (0, turn, 0)) for thing in out]


def hat_box(radius, height, at, color, band):
    out = [tint(lathe([[0, 0], [radius * 0.97, 0], [radius * 0.98, 0.004], [radius * 0.98, height - 0.03]], sides=24), color, 0.85),
           tint(lathe([[radius, height - 0.05], [radius * 1.01, height - 0.048], [radius * 1.01, height - 0.004], [radius * 0.98, height], [0, height + 0.002]], sides=24), band, 0.8),
           tint(tube([(-radius * 0.99, height - 0.06, 0), (-radius * 0.5, height + 0.012, 0), (0, height + 0.02, 0.01), (radius * 0.5, height + 0.012, 0), (radius * 0.99, height - 0.06, 0)], 0.003, 5, steps=2), "#d8caa4", 0.9)]
    return [place(thing, at) for thing in out]


@model("Crates, cases and hat boxes for the shelves and the bench of a trick film workshop", 0.8)
def theater_trick_stock():
    shelf = crate([0.46, 0.3, 0.28], (-0.62, 0.121, 0), 0, 1) + case([0.44, 0.21, 0.28], (-0.1, 0.121, 0), BROWN) + case([0.36, 0.14, 0.26], (-0.1, 0.336, 0), RED, 4, False, 2)
    shelf += crate([0.34, 0.33, 0.28], (0.37, 0.121, 0), 0, 5) + crate([0.24, 0.18, 0.26], (0.67, 0.121, 0), -4, 8) + hat_box(0.1, 0.13, (0.67, 0.303, 0), "#8a7a5c", BROWN)
    shelf += case([0.5, 0.23, 0.3], (-0.6, 1.811, 0), BROWN, 0, True, 4) + hat_box(0.145, 0.17, (0.0, 1.811, 0), RED, "#4a1814") + hat_box(0.105, 0.14, (0.26, 1.811, 0.02), "#c8b890", RED) + crate([0.4, 0.27, 0.3], (0.62, 1.811, 0), 3, 3)
    bench = case([0.4, 0.24, 0.34], (-0.6, 0.211, 0), BROWN, 0, True, 6) + crate([0.36, 0.31, 0.34], (-0.16, 0.211, 0), 0, 2) + case([0.4, 0.21, 0.34], (0.3, 0.211, 0), BROWN, 0, False, 7) + crate([0.3, 0.13, 0.32], (0.3, 0.424, 0), 3, 4)
    return {"Shelf": shelf, "Bench": bench}


@model("Taped cartons for the parts shelves of a bowling alley", 0.8)
def bowling_cartons():
    carton([0.3, 0.2, 0.29], (-0.2, 1.551, 0.0), seed=1)
    carton([0.42, 0.14, 0.31], (0.36, 1.551, 0.0), color="#b99566", seed=2)
    carton([0.24, 0.12, 0.26], (0.3, 1.692, 0.0), 12, seed=3)
    carton([0.5, 0.3, 0.33], (-0.42, 0.121, 0.0), seed=4)


def rim(rows, count, half, corner=0.5):
    """A closed shape through outlines of (height, inset), each a box with round corners seen from above."""
    def at(j, i):
        k = j * (len(rows) - 1)
        y, inset = rows[min(len(rows) - 1, round_(k))]
        a = math.tau * i
        c, s = math.cos(a), math.sin(a)
        far = (abs(c) ** 5 + abs(s) ** 5) ** (-1 / 5)
        return (s * far * (half[0] - inset), y, c * far * (half[1] - inset))
    points = [at(j / (len(rows) - 1), i / count) for j in range(len(rows)) for i in range(count)]
    faces = [(j * count + i, j * count + (i + 1) % count, (j + 1) * count + (i + 1) % count, (j + 1) * count + i) for j in range(len(rows) - 1) for i in range(count)]
    faces += [tuple(range(count - 1, -1, -1)), tuple(range((len(rows) - 1) * count, len(rows) * count))]
    thing = mesh(points, faces, "rim", 50)
    kit._outward(thing)
    return thing


@model("A taped stack of cartons with tinsel and holly, a dog wash full of suds, and a cat's round bed", 0.8)
def mall_storeroom():
    stack = carton([0.8, 0.6, 0.6], (-0.5, 0, 0), 0, seed=1) + carton([0.7, 0.498, 0.6], (0.4, 0, 0.05), 4, "#c89a68", seed=2)
    stack += carton([0.66, 0.45, 0.5], (-0.42, 0.605, 0), -5, "#a87848", seed=3) + carton([0.6, 0.48, 0.5], (0.38, 0.502, 0), 3, "#2f6e4c", tape="#e8d8b0", seed=4)
    for n, (color, start_) in enumerate((("#e8c050", 0.0), ("#d03038", 2.1), ("#e8c050", 4.0))): # Tinsel, lying over the lid.
        path = [(-0.42 + (0.07 + 0.026 * k) * math.cos(start_ + k * 0.95), 1.075 + 0.018 * (k % 2) + n * 0.012, (0.05 + 0.02 * k) * math.sin(start_ + k * 0.95)) for k in range(7)]
        path.append((path[-1][0] * 0.8 - 0.09, 1.066, 0.262))
        path.append((path[-1][0] + 0.01, 0.93 - n * 0.05, 0.278))
        stack.append(tint(tube(path, 0.007, 5, steps=3), color, 0.3, 0.6))
        import random as dice_
        dice = dice_.Random(n)
        spots, leaves = [], []
        for k in range(len(path) - 1):
            for m in range(9):
                p = [a + (b - a) * m / 9 for a, b in zip(path[k], path[k + 1])]
                way = Vector((dice.uniform(-1, 1), dice.uniform(-0.3, 1), dice.uniform(-1, 1))).normalized() * 0.026
                side = way.cross(Vector((0.3, 1, 0.2))).normalized() * 0.0035
                q = len(spots)
                spots += [tuple(Vector(p) + side), tuple(Vector(p) - side), tuple(Vector(p) + way)]
                leaves += [(q, q + 1, q + 2), (q + 2, q + 1, q)]
        spikes = mesh([s for s in spots for _ in (0,)], [f for f in leaves if f[0] < f[2]], "tinsel", 80)
        thick = spikes.modifiers.new("thick", "SOLIDIFY")
        thick.thickness = 0.0008
        apply(spikes)
        stack.append(tint(spikes, color, 0.3, 0.6))
    pink = "#d86c9c"
    tub = [tint(rim([(0.0, 0.07), (0.015, 0.045), (0.09, 0.035), (0.5, 0.012), (0.585, 0.004), (0.592, -0.012), (0.612, -0.018), (0.626, -0.008), (0.622, 0.02), (0.6, 0.034), (0.4, 0.05), (0.38, 0.06)], 32, (0.418, 0.288)),
                lambda p, n: mix(pink, "#ffffff", 0.75 * step(0.58, 0.6, p.y)), 0.32)]
    tub.append(tint(rim([(0.555, 0.05), (0.57, 0.046)], 28, (0.418, 0.288)), "#bfe6ec", 0.06))
    for i in range(34): # Suds, in two drifts.
        a, d = i * 2.4, math.sqrt((i % 17 + 0.5) / 17)
        size = R(0.05, 0.115) * (1.1 - 0.45 * d)
        tub.append(tint(ball([size, size * 0.8, size], ((-0.17 if i < 17 else 0.19) + 0.15 * d * math.cos(a), 0.578 + 0.03 * (1 - d), (0.02 if i < 17 else -0.05) + 0.13 * d * math.sin(a)), 9, 6), mottled("#ffffff", "#e6f2f6", 0.05, i), 0.3))
    red = "#a83c50"

    def round_bed(j, i):
        a, b = math.tau * i, math.tau * j
        fat = 1 + 0.07 * math.cos(a * 12) + 0.03 * math.sin(a * 5)
        out = 0.222 + 0.066 * math.cos(b) * fat
        return (out * math.sin(a), 0.07 + 0.066 * math.sin(b) * fat, out * math.cos(a))
    ring = skin(11, 48, round_bed)
    bed = [tint(ring, lambda p, n: mix(mix(red, "#000000", 0.25), red, step(-0.6, 0.4, n.y)), 0.97)]
    pad = lathe([[0, 0.012], [0.19, 0.012], [0.195, 0.05], [0.16, 0.074], [0.08, 0.07], [0.012, 0.062], [0, 0.062]], sides=28, sharp=80)
    bed.append(tint(rough_up(pad, 0.007, 0.06), mottled("#eaa888", "#d8906e", 0.03), 0.98))
    return {"Crates": stack, "Tub": tub, "CatBed": bed}


@model("Two halves of a coconut and a pair of black shoes, for making noises", 0.9)
def theater_foley_gear():
    nuts, shoes = [], []
    for side in (-1, 1):
        r = 0.077
        half = lathe([[r * 0.84, 0.006], [r * 0.9, 0.0], [r, 0.002], [r * 1.02, 0.02], [r * 0.9, 0.05], [r * 0.6, 0.072], [r * 0.25, 0.079], [0, 0.08]], sides=22, sharp=80)
        rough_up(half, 0.004, 0.018, side)
        nuts.append(place(tint(half, lambda p, n: "#efe6d2" if p.y < 0.0035 and math.hypot(p.x, p.z) < r * 0.93 else mix("#6b4527", "#2f1c0f", speck((p.x * 3, p.y * 0.5, p.z * 3), 0.02, side)), 0.95), (side * 0.092, 0, 0), (0, side * 40, 0)))
        for k in range(26): # Hairs.
            a, up = R(0, math.tau), R(0.1, 0.85)
            at_ = Vector((math.cos(a) * math.sqrt(1 - up * up) * r, up * r, math.sin(a) * math.sqrt(1 - up * up) * r))
            end = at_ * 1.13 + Vector((math.sin(a) * 0.014, 0.004, -math.cos(a) * 0.014))
            nuts.append(place(tint(tube([tuple(at_ * 0.98), tuple(end)], 0.0011, 4, steps=1, caps=False), "#8a6238", 0.95), (side * 0.092, 0, 0)))
        black = "#17100d"

        def upper(j, i, side=side):
            j = 0.5 - 0.5 * math.cos(math.pi * j) # Closer rows at the toe and the heel.
            z = -0.13 + 0.262 * j
            a = math.pi * i
            wide = 0.031 + 0.013 * step(0.25, 0.7, j) - 0.004 * step(0.0, 0.3, j)
            end = max(0, 1 - abs(2 * j - 1) ** 5) ** 0.4
            tall = 0.078 - 0.022 * step(0.42, 0.62, j) - 0.013 * step(0.65, 0.95, j)
            x = -math.cos(a) * wide * end - side * 0.007 * step(0.5, 1.0, j)
            return (x, 0.022 + 0.008 * step(0.45, 0.0, j) + tall * end * math.sin(a) ** 0.62, z)
        top = skin(18, 12, upper, False)
        one = [tint(top, black, 0.24)]
        outline = [(math.copysign(0.031 + 0.0155 * step(0.25, 0.7, j) - 0.003 * step(0.0, 0.3, j), s) * max(0.12, 1 - abs(2 * j - 1) ** 5) ** 0.4 - side * 0.007 * step(0.5, 1.0, j), 0.014 + 0.008 * step(0.45, 0.0, j), -0.134 + 0.272 * j) for s, js in ((-1, [k / 9 for k in range(10)]), (1, [k / 9 for k in range(9, -1, -1)])) for j in [0.5 - 0.5 * math.cos(math.pi * v) for v in js]]
        count = len(outline)
        sole = mesh([(x, y - 0.004, z) for x, y, z in outline] + [(x, y + 0.009, z) for x, y, z in outline], [(k, (k + 1) % count, count + (k + 1) % count, count + k) for k in range(count)] + [tuple(range(count - 1, -1, -1)), tuple(range(count, 2 * count))], "sole", 40)
        kit._outward(sole)
        one.append(tint(sole, "#2a1c14", 0.55))
        one.append(tint(box([0.054, 0.02, 0.062], (0, 0, -0.098), 0.003, 1), "#120d0b", 0.5))
        one.append(tint(ball([0.046, 0.012, 0.092], (0, 0.1035, -0.072), 12, 4), "#8a6a48", 0.85)) # The opening.
        one.append(tint(tube([(0.026 * math.sin(math.tau * k / 14), 0.1055 - 0.004 * math.cos(math.tau * k / 14), -0.072 + 0.05 * math.cos(math.tau * k / 14)) for k in range(14)], 0.0032, 4, closed=True, steps=1), "#0f0b09", 0.35))
        for k in range(4):
            z = -0.018 + k * 0.013
            one.append(tint(tube([(-0.017, 0.0955 - k * 0.0052, z), (0, 0.1025 - k * 0.0054, z + 0.002), (0.017, 0.0955 - k * 0.0052, z)], 0.0019, 4, steps=1), "#2c2623", 0.8))
        one.append(tint(tube([(-0.041 - side * 0.004, 0.035, 0.062), (-0.026 - side * 0.004, 0.065, 0.07), (-side * 0.004, 0.0765, 0.072), (0.026 - side * 0.004, 0.065, 0.07), (0.041 - side * 0.004, 0.035, 0.062)], 0.0014, 4, steps=1), "#0c0908", 0.3)) # The toe cap's seam.
        shoes += [place(thing, (side * 0.08, 0.004, 0), (0, side * 4, 0)) for thing in one]
    return {"Coconuts": nuts, "Shoes": shoes}


if __name__ == "__main__":
    make()
