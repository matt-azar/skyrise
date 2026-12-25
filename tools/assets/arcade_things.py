#!/usr/bin/env python3
"""Shapes small things of the arcade: a birthday cake, a stool, a set table and a mug of tools.

  tools/assets/arcade_things.py [NAME ...] [--sketch DIR]

Works as soft_toys.py does, with the same scale: 1.0 is 10 cm.
"""
from soft_toys import *


def swirl(out, at, size, color, outward=0.0, way=0.0, turns=7):
    """A dab of piped cream with ridges, leaning outward."""
    rows = []
    for t, r, h in ((0, 0.75, 0.0), (0.25, 1.0, 0.25), (0.55, 0.72, 0.62), (0.8, 0.36, 0.9), (1, 0.02, 1.15)):
        lean = np.array([math.sin(way), 0, math.cos(way)]) * outward * t
        rows.append([np.array(at) + lean * size + np.array([math.sin(a) * r * (1 if k % 2 else 0.78), h, math.cos(a) * r * (1 if k % 2 else 0.78)]) * size
                     for k, a in enumerate(np.arange(turns * 2) / (turns * 2) * math.tau + t * 0.9)])
    out.grid(rows, tone(color), 0.55, ring=True)


def birthday_cake():
    out, dice = Mesh(), np.random.default_rng(4)
    out.turned([[0.0, 0.0], [1.0, 0.0], [1.45, 0.04], [1.7, 0.12], [1.74, 0.12], [1.72, 0.16], [1.42, 0.1], [0.0, 0.1]], tone("b9bcbf"), 0.3, 36, sharp=False)
    n = 48
    side = []
    for y in np.linspace(0.1, 1.24, 9): # Spread by hand
        side.append([(math.sin(a) * r, y, math.cos(a) * r) for a in np.arange(n) / n * math.tau for r in [1.36 + 0.012 * math.sin(a * 5 + y * 9) + 0.014 * math.sin(y * 26 + math.sin(a * 3))]])
    out.grid(side, tone("f0e3c8"), 0.6, ring=True)
    drips = 0.16 + 0.17 * np.abs(np.sin(np.arange(n) * 1.9)) * dice.uniform(0.3, 1.2, n)
    drips = (drips + np.roll(drips, 1)) / 2
    icing = []
    for k in range(6): # Red icing that ran over the edge
        row = []
        for i, a in enumerate(np.arange(n) / n * math.tau):
            r, y = [(1.38, 1.23 - drips[i]), (1.44, 1.25 - drips[i]), (1.43, 1.22), (1.36, 1.31), (1.2, 1.335), (0.0, 1.33 + 0.0)][k]
            row.append((math.sin(a) * r, y, math.cos(a) * r))
        icing.append(row)
    out.grid(icing, tone("b8323a"), 0.22, ring=True)
    for i in range(20):
        a = math.tau * i / 20
        swirl(out, (math.sin(a) * 1.4, 0.08, math.cos(a) * 1.4), 0.17, "f4ead4", 0.2, a, 5)
    for i in range(16):
        a = math.tau * (i + 0.5) / 16
        swirl(out, (math.sin(a) * 1.2, 1.31, math.cos(a) * 1.2), 0.15, "f7efdd", 0.0, a, 6)
    for i in range(46): # Sprinkles
        a, r = dice.uniform(0, math.tau), 1.0 * math.sqrt(dice.uniform(0, 1))
        turn = dice.uniform(0, math.pi)
        d = np.array([math.sin(turn), 0, math.cos(turn)]) * 0.03
        at = np.array([math.sin(a) * r, 1.34, math.cos(a) * r])
        out.tube([at - d, at + d], [0.01], tone(["e7c84a", "4f9bd0", "f2efe6", "6fb35a"][i % 4]), 0.4, 3, caps=True)
    for i in range(8): # Where the eight candles always stood
        a = math.tau * i / 8
        x, z = math.cos(a) * 1.0, math.sin(a) * 1.0
        rows, tones = [], []
        for j in range(9):
            y = 1.32 + 0.62 * j / 8
            rows.append([(x + math.sin(b) * 0.042, y, z + math.cos(b) * 0.042) for b in np.arange(6) / 6 * math.tau])
            tones.append([tone("f3efe4") if (k + j) % 3 == 0 else tone("4a86c8" if i % 2 == 0 else "e8c23c") for k in range(6)])
        rows.append([(x, 1.955, z)] * 6)
        tones.append([tone("f3efe4")] * 6)
        out.grid(rows, np.array(tones), 0.45, ring=True)
        out.tube([(x, 1.94, z), (x + 0.008, 2.03, z)], [0.008], tone("2a2320"), 0.9, 4, caps=True)
    return out


def stool():
    """A pedestal stool with a red vinyl cushion, 70 cm high."""
    out, chrome, n = Mesh(), tone("c4c7ca"), 40
    out.turned([[1.75, 0.0], [1.78, 0.03], [1.74, 0.1], [1.4, 0.18], [0.9, 0.3], [0.5, 0.55], [0.36, 0.95], [0.32, 1.4]], chrome, 0.18, n, sharp=False, rub=1.0)
    out.turned([[0.29, 1.4], [0.29, 5.9]], chrome, 0.15, 16, sharp=False, rub=1.0)
    out.turned([[0.36, 3.3], [0.38, 3.33], [0.38, 3.6], [0.29, 3.68]], chrome, 0.2, 16, sharp=False, rub=1.0)
    out.turned([[0.29, 5.75], [0.8, 5.95], [1.5, 6.02], [1.7, 6.06]], tone("2c2d30"), 0.5, n, sharp=False)
    ring = [(1.35 * math.sin(a), 2.3, 1.35 * math.cos(a)) for a in np.arange(33) / 32 * math.tau]
    out.tube(ring, [0.085], chrome, 0.18, 8)
    for i in range(3):
        a = math.tau * i / 3
        out.tube([(0.25 * math.sin(a), 2.12, 0.25 * math.cos(a)), (1.33 * math.sin(a), 2.29, 1.33 * math.cos(a))], [0.06], chrome, 0.18, 6)
    out.turned([[1.7, 6.04], [1.83, 6.05], [1.86, 6.1], [1.84, 6.15], [1.86, 6.2], [1.84, 6.25], [1.86, 6.3], [1.82, 6.36], [1.76, 6.37]], chrome, 0.16, n, sharp=False, rub=1.0)
    red, rows, tones = tone("b3322c"), [], []
    for r, y in ((1.8, 6.35), (1.86, 6.44), (1.85, 6.6), (1.78, 6.76), (1.7, 6.82), (1.66, 6.8), (1.4, 6.9), (0.9, 6.96), (0.4, 6.95), (0.14, 6.9), (0.0, 6.89)):
        rows.append([(r * math.sin(a), y - 0.02 * abs(math.sin(a * 4)) * (0.3 < r < 1.6), r * math.cos(a)) for a in np.arange(n) / n * math.tau])
        tones.append([red * (0.72 if r in (1.66, 0.14) else 1.0)] * n)
    out.grid(rows, np.array(tones), 0.32, ring=True)
    return out


def tool_mug():
    """A red enamel mug with a chipped rim. Screwdrivers and a pencil stand in it."""
    out = Mesh()
    red, dark = tone("a8342c"), tone("2a2320")
    out.turned([[0.0, 0.0], [0.36, 0.0], [0.42, 0.04], [0.44, 0.15], [0.44, 0.9], [0.455, 0.94]], red, 0.25, 22, sharp=False)
    out.turned([[0.455, 0.94], [0.45, 0.965], [0.425, 0.96], [0.42, 0.9]], dark, 0.3, 22, sharp=False)
    out.turned([[0.42, 0.9], [0.41, 0.2], [0.0, 0.2]], tone("d8d2c4"), 0.3, 22, sharp=False)
    out.tube(curve([(0.43, 0.78, 0), (0.62, 0.8, 0), (0.72, 0.6, 0), (0.66, 0.34, 0), (0.44, 0.24, 0)], 4), [0.05], red, 0.25, 7)
    for x, z, lean, color in ((0.1, 0.08, (0.22, 0.05), "d8a032"), (-0.12, 0.1, (-0.2, 0.14), "2f5f9a"), (0.02, -0.14, (0.05, -0.24), "a03a2a")):
        foot, tip = np.array([x * 0.4, 0.22, z * 0.4]), np.array([x + lean[0], 1.15, z + lean[1]])
        way = unit(tip - foot)
        out.tube([foot, tip], [0.032], tone("b4b7ba"), 0.25, 6)
        out.tube([tip, tip + way * 0.06, tip + way * 0.12, tip + way * 0.55, tip + way * 0.72, tip + way * 0.76], [0.035, 0.09, 0.075, 0.1, 0.095, 0.05], tone(color), 0.3, 6, caps=True)
    out.tube([(-0.05, 0.2, 0.0), (-0.3, 1.5, -0.2)], [0.035], tone("d9a63a"), 0.6, 6)
    out.tube([(-0.3, 1.5, -0.2), (-0.322, 1.62, -0.218)], [0.035, 0.004], tone("dcc39a"), 0.7, 6)
    return out


def party_places():
    """Eight paper plates and cups, with forks and napkins, around a table of 2.8 by 0.85 m."""
    out, dice = Mesh(), np.random.default_rng(8)
    for i in range(8):
        x, w = (-10, -3.5, 3.5, 10)[i // 2], -1 if i % 2 == 0 else 1
        z = 2.8 * w
        plate = Mesh()
        plate.turned([[0.72, 0.0], [1.0, 0.11], [1.0, 0.13], [0.98, 0.122], [0.72, 0.045], [0.66, 0.03], [0.0, 0.03]], tone("f1ead9"), 0.85, 24, sharp=False)
        plate.turned([[0.95, 0.123], [0.86, 0.1]], tone("4f86b8"), 0.8, 24, sharp=False)
        out.place(plate, (x, 0, z), dice.uniform(0, 90))
        cup = Mesh()
        cup.turned([[0.0, 0.06], [0.245, 0.05], [0.25, 0.0], [0.262, 0.0], [0.34, 0.86], [0.362, 0.87], [0.362, 0.9], [0.335, 0.895], [0.33, 0.84]], tone("b23a34"), 0.6, 16, sharp=False)
        cup.turned([[0.33, 0.84], [0.32, 0.6], [0.0, 0.6]], tone("6b3a22" if i % 3 else "f1ead9"), 0.25, 16, sharp=False)
        cup.turned([[0.296, 0.34], [0.323, 0.62]], tone("f1ead9"), 0.6, 16, sharp=False)
        for part in cup.p[-1:]: # The band stands off the paper
            part[:, [0, 2]] *= 1.012
        out.place(cup, (x + 1.7 + dice.uniform(-0.1, 0.1), 0, 2.24 * w + dice.uniform(-0.1, 0.1)), dice.uniform(0, 360))
        napkin = Mesh()
        napkin.box((0.62, 0.035, 0.62), (0, 0.018, 0), tone("e3c04a" if i % 2 else "4f86b8"), 0.95, 0.008)
        fork = Mesh()
        fork.box((0.07, 0.02, 0.75), (0, 0.05, 0.2), tone("f4f2ea"), 0.35, 0.006)
        fork.box((0.15, 0.02, 0.2), (0, 0.05, -0.25), tone("f4f2ea"), 0.35, 0.006)
        for k in (-1, 0, 1):
            fork.box((0.03, 0.018, 0.2), (0.055 * k, 0.05, -0.42), tone("f4f2ea"), 0.35, 0.004)
        if i != 5: # Somebody took theirs
            yaw = dice.uniform(-14, 14) + (0 if w > 0 else 180)
            out.place(napkin, (x - 1.42, 0, z), yaw)
            out.place(fork, (x - 1.42, 0, z), yaw + 4)
    return out


SETS = {"arcade": ("arcade_things", "A birthday cake, a stool, a set table and a mug of tools of the arcade", {f.__name__: f for f in (birthday_cake, stool, tool_mug, party_places)})}

if __name__ == "__main__":
    main(SETS, "tools/assets/arcade_things.py")
