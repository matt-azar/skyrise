#!/usr/bin/env python3
"""Shapes three fossils in their field jackets of plaster and burlap, stacked and tied down.

  tools/assets/plaster_jackets.py [--sketch DIR]

Works as soft_toys.py does, with the same scale: 1.0 is 10 cm.
"""
from soft_toys import *


def jacket(at, size, seed, faces, tint):
    """Strips of burlap laid across each other in wet plaster."""
    dice = np.random.default_rng(seed)
    at, size = np.array(at, float), np.array(size, float) / 2
    t = Toy(at - size * 1.25, at + size * 1.25, max(size) / 38)
    x, y, z = ((t.p[..., k] - at[k]) / size[k] for k in range(3))
    around = np.arctan2(z, x)
    wide = 1 + 0.07 * np.sin(around * 2 + seed) + 0.05 * np.sin(around * 3 + 2 * seed) + 0.04 * np.sin(around * 5 + seed * 3)
    r = (np.abs(x / wide) ** 2.5 + np.abs(z / wide) ** 2.5 + np.abs(y * 1.02) ** 2.3) ** (1 / 2.4)
    f = (r - 1) * size[1]
    f += 0.05 * np.sin(x * 5 + seed) * np.sin(z * 6 + 1) * size[1]
    strips = []
    for k in range(11): # Each strip's edge stands up a little
        a = dice.uniform(0, math.pi)
        off, w = dice.uniform(-0.85, 0.85), dice.uniform(0.16, 0.26)
        where = np.abs(x * math.cos(a) + z * math.sin(a) + 0.12 * y - off) - w
        f = f - 0.055 * np.clip(-where / 0.05, 0, 1) * (0.7 + 0.3 * math.sin(k * 2))
        strips.append((a, off, w))
    t.clay.field = f.astype(np.float32)
    unitless = lambda p, k: (p - at[k]) / size[k]
    for a, off, w in strips[::2]:
        t.mark(lambda x, y, z: 0.03 - np.abs(np.abs(unitless(x, 0) * math.cos(a) + unitless(z, 2) * math.sin(a) + 0.12 * unitless(y, 1) - off) - w), "b5aa90", 0.05)
    t.mark(lambda x, y, z: -0.75 - unitless(y, 1), "9a8a6c", 0.4) # Field dirt
    t.skin(tint, faces, 1.0)
    return t


def plaster_jackets():
    out = Mesh()
    one = jacket((-4.0, 3.6, 0.2), (10, 5.2, 7), 1, 1500, "d9d2c0")
    two = jacket((5.0, 3.1, 1.2), (7.5, 4.2, 6), 2, 1100, "cfc7b2")
    three = jacket((0.7, 6.75, -0.3), (6, 3.6, 5), 5, 900, "ddd6c6")
    for t in (one, two, three):
        out.place(t.out)
    rope = tone("a8925e")
    for x, k in ((-6.0, 0.8), (-2.6, 0.95)): # Tied to the pallet
        over = [(x + 0.1 * math.sin(a * 3), 1.25 if a in (0, math.pi) else 3.0 + 2.9 * math.sin(a), 0.2 + 4.3 * math.cos(a)) for a in np.linspace(0, math.pi, 13)]
        line = curve(over, 3)
        for _ in range(3):
            line = one.clay.hug(line, 0.06)
        line[0], line[-1] = over[0], over[-1]
        out.tube(line, [0.11], rope, 0.95, 6)
        knot = line[len(line) // 3]
        out.ball(knot, 0.24, rope, 0.95, 7)
        out.tube(curve([knot, knot + (0.3, 0.05, 0.35), knot + (0.45, -0.6, 0.5)], 3), [0.09, 0.06], rope, 0.95, 5)
    # The number the field crew inked on
    for t, words in ((two, [((-1.0, 0), (-1.0, 1.0)), ((-0.4, 1.0), (0.2, 1.0), (0.2, 0.5), (-0.4, 0.5), (-0.4, 0), (0.2, 0)), ((0.7, 1.0), (0.7, 0.45), (1.3, 0.45)), ((1.15, 1.0), (1.15, 0))]),):
        for stroke in words:
            points = curve([(5.0 + a, 3.2 + b * 0.9, 4.3) for a, b in stroke], 3)
            out.tube(t.clay.hug(points, 0.02), [0.055], tone("2b2a30"), 0.8, 4)
    # A pallet
    for z in (-4.1, -2.05, 0, 2.05, 4.1):
        out.box((19, 0.32, 1.6), (0, 1.04, z), tone("a5814f") * (0.92 + 0.04 * (z % 3)), 0.9, 0.05)
    for x in (-8.6, 0, 8.6):
        out.box((1.1, 0.88, 9.8), (x, 0.44, 0), tone("8c6b40"), 0.95, 0.05)
    return out


SETS = {"jackets": ("museum_lab_jackets", "Three plaster field jackets on a pallet", {"plaster_jackets": plaster_jackets})}

if __name__ == "__main__":
    main(SETS, "tools/assets/plaster_jackets.py")
