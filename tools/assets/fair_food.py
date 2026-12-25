#!/usr/bin/env python3
"""Shapes the food and the goods on the shelves of Cloud Pier's stands.

  tools/assets/fair_food.py [NAME ...] [--sketch DIR]

Works as soft_toys.py does, with the same scale: 1.0 is 10 cm.
"""
from soft_toys import *

PEEL = "d0ac38"


def lemon():
    """On its side, 9 cm long."""
    t = Toy((-0.55, -0.4, -0.4), (0.55, 0.4, 0.4), 0.016)
    t.clay.egg((0, 0, 0), (0.37, 0.31, 0.31), 0.02)
    t.clay.bone((0.3, 0, 0), (0.45, 0.01, 0), 0.11, 0.05, 0.09)
    t.clay.bone((-0.3, 0, 0), (-0.41, 0, 0.01), 0.1, 0.06, 0.07)
    t.clay.field += (0.004 * np.sin(t.p[..., 0] * 70) * np.sin(t.p[..., 1] * 70) * np.sin(t.p[..., 2] * 70)).astype(np.float32)
    t.mark(lambda x, y, z: x - 0.38, "8f9440", 0.1)
    t.mark(lambda x, y, z: -0.03 + 0.06 * np.sin(x * 9 + 1) * np.sin(y * 8) - 0.02, "dcc064", 0.08)
    t.skin(PEEL, 420, 0.5)
    t.out.ball((-0.415, 0, 0.01), 0.035, tone("6b5a34"), 0.9, 6)
    return t.out


def lemon_half():
    """Cut side up at 0, its end below."""
    out, n = Mesh(), 40
    peel = [[(r * math.sin(a), y, r * math.cos(a)) for a in np.arange(n // 2) / (n // 2) * math.tau] for r, y in ((0.035, -0.36), (0.06, -0.31), (0.17, -0.25), (0.265, -0.13), (0.31, 0.0))]
    out.grid(peel, tone(PEEL), 0.5, ring=True)
    rows, tones = [], []
    for r in (0.31, 0.283, 0.262, 0.2, 0.1, 0.03, 0.0):
        row, line = [], []
        for i in range(n):
            a = math.tau * i / n
            wall = i % 5 == 0 # Eight parts
            row.append((r * math.sin(a), 0.0 if r > 0.27 or wall else -0.012, r * math.cos(a)))
            line.append(tone(PEEL) if r > 0.3 else tone("ece4c8") if r > 0.27 or wall or r < 0.05 else tone("d9bf5c") if r > 0.15 else tone("e2cd78"))
        rows.append(row)
        tones.append(line)
    out.grid(rows, np.array(tones), 0.3, ring=True)
    return out


def stick_apple():
    """A green apple, bottom at 0, waiting for its candy."""
    t = Toy((-0.5, -0.05, -0.5), (0.5, 0.8, 0.5), 0.017)
    x, y, z = t.p[..., 0], t.p[..., 1], t.p[..., 2]
    r, a = np.hypot(x, z), np.arctan2(z, x)
    wide = 0.375 * (1 + 0.025 * np.cos(a * 5)) * (0.94 + 0.16 * np.clip(y / 0.7, 0, 1))
    body = np.sqrt((r / wide) ** 2 + ((y - 0.35) / 0.35) ** 2) - 1
    dip = 0.16 * np.exp(-(r / 0.13) ** 2) * (y > 0.35) + 0.1 * np.exp(-(r / 0.1) ** 2) * (y < 0.35)
    t.clay.field = (body * 0.35 + dip).astype(np.float32)
    t.mark(lambda x, y, z: 0.5 * np.sin(np.arctan2(z, x) + 0.6) - 0.34 + 0.05 * np.sin(np.arctan2(z, x) * 13), "b3834a", 0.25)
    t.mark(lambda x, y, z: 0.1 - np.hypot(x, z), "7a6a34", 0.08)
    t.mark(lambda x, y, z: np.sin(np.arctan2(z, x) * 11 + y * 30) * np.sin(y * 37) - 0.93, "c4c878", 0.1)
    t.skin("8d9a45", 460, 0.4)
    t.out.turned([[0.036, 0.5], [0.036, 1.8], [0.03, 1.84], [0.0, 1.84]], tone("d8cba8"), 0.85, 7)
    return t.out


def bun():
    """A hot dog bun, split along its top. 16 cm long, bottom at 0."""
    t = Toy((-0.95, -0.05, -0.42), (0.95, 0.62, 0.42), 0.02)
    t.clay.chain([[-0.6, 0.23, 0, 0.27], [0, 0.25, 0, 0.29], [0.6, 0.23, 0, 0.27]], 0.05)
    t.clay.field = np.maximum(t.clay.field, 0.02 - t.p[..., 1]).astype(np.float32)
    t.seam(lambda x, y, z: z + 0.015 * np.sin(x * 5), 0.05, 0.09, only=lambda x, y, z: (y - 0.3) * (np.abs(x) < 0.72))
    t.mark(lambda x, y, z: 0.27 - y, "e3c48c", 0.16)
    t.mark(lambda x, y, z: (0.035 - np.abs(z + 0.015 * np.sin(x * 5))) * (y > 0.3) - 0.004, "ecd9ae", 0.03)
    t.mark(lambda x, y, z: y - 0.44 + 0.04 * np.sin(x * 6), "a9682e", 0.12)
    t.skin("bd8242", 380, 0.7)
    return t.out


def label(out, r, low, high, color, mark, sides, across=2):
    """Paper glued on, with printed bands. Its corners stand over those of a round thing with these `sides`."""
    ways = [k * math.tau / sides for k in range(-across, across + 1)]
    levels = [0, 0.16, 0.16, 0.44, 0.44, 0.7, 0.7, 1]
    rows = [[(math.sin(a) * r, low + (high - low) * y, math.cos(a) * r) for a in ways] for y in levels]
    tones = [[tone(c)] * len(ways) for c in (mark, mark, color, color, mark, mark, color, color)]
    out.grid(rows, np.array(tones), 0.85)


def bottle(color, tall):
    """Syrup, with a pouring cap."""
    def made():
        out, h = Mesh(), tall
        dark, glass = tone(color) * 0.55, tone(color)
        out.turned([[0.0, 0.03], [0.24, 0.0], [0.34, 0.02], [0.375, 0.09], [0.375, h * 0.14]], dark, 0.12, 14, sharp=False)
        out.turned([[0.375, h * 0.14], [0.355, h * 0.17], [0.355, h * 0.5], [0.375, h * 0.53], [0.365, h * 0.6], [0.29, h * 0.69], [0.18, h * 0.77], [0.135, h * 0.84], [0.13, h * 0.9]], glass, 0.12, 14, sharp=False)
        out.turned([[0.165, h * 0.895], [0.17, h * 0.905], [0.17, h * 0.955], [0.13, h * 0.975], [0.05, h * 0.98], [0.035, h * 1.05], [0.0, h * 1.055]], tone("a08a5a"), 0.4, 10, sharp=False)
        label(out, 0.362, h * 0.2, h * 0.48, "d3c6a4", color, 14)
        return out
    return made


def tin(color, tall, wide):
    """A canister with a pressed lid. Its paint is chipped at the rims."""
    def made():
        out, h, r = Mesh(), tall, wide / 2
        paint, steel = tone(color), tone("9a968c")
        out.turned([[r * 0.96, 0.0], [r * 1.02, 0.02], [r * 1.02, 0.05], [r * 0.985, 0.07]], tone("7d6a55"), 0.5, 18, sharp=False)
        out.turned([[r * 0.985, 0.07], [r * 0.985, h * 0.3], [r * 1.0, h * 0.32], [r * 0.985, h * 0.34], [r * 0.985, h * 0.8], [r * 1.0, h * 0.82], [r * 0.985, h * 0.84], [r * 0.985, h * 0.97]], paint, 0.5, 18, sharp=False)
        out.turned([[r * 1.03, h * 0.94], [r * 1.05, h * 0.95], [r * 1.05, h * 1.03], [r * 0.99, h * 1.06], [r * 0.93, h * 1.045], [r * 0.6, h * 1.06], [0, h * 1.07]], steel, 0.38, 18, sharp=False)
        out.turned([[0.05, h * 1.06], [0.05, h * 1.1], [0.11, h * 1.13], [0.1, h * 1.18], [0.0, h * 1.19]], steel, 0.35, 9, sharp=False)
        label(out, r * 1.005, h * 0.36, h * 0.78, "cfc0a0", color if color != "cfc0a0" else "a8503f", 18)
        return out
    return made


RED, TEAL, BUTTER, CREAM = "a0503f", "4b7f79", "c9a05a", "cfc0a0"
THINGS = {f.__name__: f for f in (lemon, lemon_half, stick_apple, bun)}
THINGS |= {f"bottle_{id}": bottle(color, 2.2) for id, color in (("coral", RED), ("teal", TEAL), ("butter", BUTTER))}
THINGS |= {f"tin_{id}": tin(color, 1.6, 1.2) for id, color in (("coral", RED), ("teal", TEAL), ("butter", BUTTER), ("cream", CREAM))}
SETS = {"fair": ("pier_food_things", "Fruit, buns, bottles and tins of Cloud Pier's stands", THINGS)}

if __name__ == "__main__":
    main(SETS, "tools/assets/fair_food.py")
