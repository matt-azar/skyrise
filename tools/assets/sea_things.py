#!/usr/bin/env python3
"""Shapes what the aquarium feeds to its animals, sells in jars and keeps in spirit.

  tools/assets/sea_things.py [NAME ...] [--sketch DIR]

Works as soft_toys.py does, with the same scale: 1.0 is 10 cm.
"""
from soft_toys import *


def flat(t, up=0.0):
    """Lays the finished thing down so that its lowest point is at `up`."""
    low = min(p[:, 1].min() for p in t.out.p)
    t.out.p = [p + (0, up - low, 0) for p in t.out.p]
    return t.out


def shrimp():
    t = Toy((-0.5, -0.1, -0.5), (0.6, 0.35, 0.5), 0.0085)
    path = []
    for i in range(9): # From the tail round to the head
        a = -0.45 + 4.0 * i / 8
        path.append([math.cos(a) * 0.27, 0.1, math.sin(a) * 0.27, 0.035 + 0.075 * (i / 8) ** 0.8])
    t.clay.chain(path, 0.01, steps=4)
    end = path[-1]
    t.clay.chain([[end[0], 0.11, end[2], 0.105], [end[0] + 0.12, 0.12, end[2] - 0.1, 0.075], [end[0] + 0.25, 0.14, end[2] - 0.17, 0.012]], 0.03)
    x, z = t.p[..., 0], t.p[..., 2]
    way = np.arctan2(z, x)
    way = np.where(way < -1.2, way + math.tau, way)
    for k in range(6): # Where one plate of shell slides under the next
        a = 0.05 + 0.44 * k
        t.clay.field += (np.clip((way - a + 0.02) / 0.12, 0, 1) * (np.abs(way - a) < 0.13) * 0.014).astype(np.float32) * (np.hypot(x, z) > 0.12)
        t.mark(lambda x, y, z: 0.035 - np.abs(np.where(np.arctan2(z, x) < -1.2, np.arctan2(z, x) + math.tau, np.arctan2(z, x)) - a), "d8755a", 0.03)
    t.skin("f0ac94", 300, 0.3)
    for s in (-0.55, 0.0, 0.55): # The fan of its tail
        a = np.array(path[0][:3])
        w = np.array([math.sin(0.15 + s), 0.12, -math.cos(0.15 + s)])
        side = np.array([math.cos(0.15 + s), 0, math.sin(0.15 + s)])
        for flip in (False, True):
            t.out.grid([[a - side * 0.012, a + side * 0.012], [a + w * 0.11 - side * 0.042, a + w * 0.11 + side * 0.042], [a + w * 0.17 - side * 0.018, a + w * 0.17 + side * 0.018]], tone("d8603c"), 0.35, flip=flip)
    for i in range(6): # Legs on the inside of the curl
        a = 0.7 + 0.42 * i
        t.out.tube([(math.cos(a) * 0.22, 0.09, math.sin(a) * 0.22), (math.cos(a + 0.2) * 0.13, 0.05, math.sin(a + 0.2) * 0.13)], [0.013, 0.005], tone("e5907a"), 0.35, 4)
    head = np.array([end[0] + 0.12, 0.15, end[2] - 0.1])
    for s in (-1, 1):
        t.out.ball(head + (0.03, 0.02 * s + 0.02, 0.06 * s), 0.02, tone(INK), 0.15, 6)
        t.out.tube(curve([head + (0.08, 0, 0.02 * s), head + (0.2, 0.05, 0.12 * s - 0.08), head + (0.12, 0.0, 0.3 * s - 0.05)], 3), [0.007, 0.003], tone("c9563a"), 0.4, 3)
    return flat(t)


def squid():
    t = Toy((-0.4, -0.05, -0.65), (0.4, 0.4, 0.85), 0.011)
    c = t.clay
    c.chain([[0, 0.13, -0.55, 0.02], [0, 0.14, -0.4, 0.09], [0, 0.145, -0.1, 0.14], [0, 0.135, 0.2, 0.125]], 0.02)
    c.egg((0, 0.12, 0.29), (0.095, 0.085, 0.1), 0.03)
    for s in (-1, 1): # Fins
        c.chain([[0.06 * s, 0.17, -0.48, 0.05], [0.2 * s, 0.17, -0.38, 0.09], [0.08 * s, 0.17, -0.2, 0.05]], 0.03, 0.22, (0, 1, 0))
    for i in range(8):
        x = (i % 4 - 1.5) * 0.045
        wave = 0.04 * math.sin(i * 2.1)
        c.chain([[x, 0.12 - 0.05 * (i // 4), 0.35, 0.032], [x * 1.7 + wave, 0.075 - 0.02 * (i // 4), 0.5, 0.026], [x * 2.4 - wave, 0.05, 0.66 + 0.03 * (i % 3), 0.012]], 0.012)
    t.seam(lambda x, y, z: z - 0.215, 0.02, 0.02)
    for i in range(46):
        a, z0 = i * 2.4, -0.5 + 0.7 * ((i * 0.618) % 1)
        t.mark(lambda x, y, z: 0.016 - np.sqrt((x - 0.12 * math.sin(a)) ** 2 + (y - 0.145 - 0.12 * abs(math.cos(a))) ** 2 + (z - z0) ** 2), "a3607c", 0.02)
    t.mark(lambda x, y, z: (y - 0.2) * 0.6, "c793ac", 0.12)
    t.skin("ecdce0", 380, 0.22)
    for s in (-1, 1):
        t.eye((0.09 * s, 0.13, 0.29), 0.028, ring="d9e0dc", rough=0.1, sides=6, out=-0.25)
    return flat(t)


def fish_shape(back="2c4c66", side="b4c5ce", belly="eef2f0", spots=True, faces=300):
    """A sardine swimming along +Z, upright, its middle at the origin."""
    t = Toy((-0.12, -0.24, -0.62), (0.12, 0.24, 0.55), 0.0075)
    c = t.clay
    c.chain([[0, 0.0, 0.46, 0.025], [0, 0.0, 0.32, 0.085], [0, 0.0, 0.1, 0.12], [0, 0.0, -0.15, 0.1], [0, 0.005, -0.36, 0.04], [0, 0.005, -0.42, 0.032]], 0.02, 0.62, (1, 0, 0), 4)
    t.seam(lambda x, y, z: z - 0.25 + y * y * 3.5, 0.016, 0.014) # Gill cover
    t.seam(lambda x, y, z: y + 0.005 + (z - 0.45) * 0.12, 0.012, 0.012, only=lambda x, y, z: z - 0.4)
    t.mark(lambda x, y, z: y - 0.03, back, 0.03)
    t.mark(lambda x, y, z: -0.05 - y, belly, 0.03)
    if spots:
        for k in range(7):
            t.mark(lambda x, y, z: 0.013 - np.hypot(y - 0.012, z - 0.19 + 0.075 * k), back, 0.012)
    t.skin(side, faces, 0.2)
    fin = tone(back) * 0.6 + tone(side) * 0.4
    def blade(points):
        for flip in (False, True):
            t.out.grid(points, fin, 0.35, flip=flip)
    for s in (-1, 1): # Forked tail
        blade([[(0, 0.004, -0.4), (0, 0.004 + 0.03 * s, -0.41)], [(0, 0.004 + 0.06 * s, -0.47), (0, 0.004 + 0.13 * s, -0.5)], [(0.006, 0.004 + 0.15 * s, -0.58), (0.006, 0.004 + 0.17 * s, -0.6)]])
        blade([[(0.055 * s, -0.045, 0.21), (0.05 * s, -0.075, 0.2)], [(0.085 * s, -0.08, 0.08), (0.07 * s, -0.1, 0.09)]])
        t.eye((0.05 * s, 0.022, 0.36), 0.021, ring="e9e4c4", rough=0.1, sides=6, out=-0.25)
    blade([[(0, 0.105, 0.06), (0, 0.1, -0.06)], [(0, 0.17, 0.0), (0, 0.12, -0.08)]])
    blade([[(0, -0.085, -0.16), (0, -0.055, -0.28)], [(0, -0.115, -0.2), (0, -0.075, -0.3)]])
    return t


def sardine():
    """Lying on its side."""
    t = fish_shape()
    t.out.p = [np.stack([p[:, 1], -p[:, 0], p[:, 2]], 1) for p in t.out.p]
    t.out.n = [np.stack([p[:, 1], -p[:, 0], p[:, 2]], 1) for p in t.out.n]
    return flat(t)


def small_fish(): # Pale from years in spirit
    return fish_shape("c4ab80", "e6d8b4", "f0e8d0", False).out


def greens():
    """A handful of romaine and kelp."""
    out = Mesh()
    for i in range(6):
        a, long = i * 2.4, 0.5 - 0.035 * i
        lift = 0.05 + 0.055 * i
        dark, light, rib = tone(["4a7f30", "5e9a3a", "7db04c"][i % 3]), tone("9cc466"), tone("d6e3a8")
        rows, tones = [], []
        for j in range(7):
            v = j / 6
            wide = 0.2 * math.sin(math.pi * min(0.12 + 0.86 * v, 1)) ** 0.75
            row, line = [], []
            for k in range(-3, 4):
                u = k / 3
                ruffle = 0.035 * abs(u) ** 1.5 * math.sin(v * 15 + i + (2 if u > 0 else 0))
                f, x = (v - 0.45) * long * 1.5, u * wide
                y = lift + 0.2 * (v - 0.35) ** 2 + 0.07 * u * u + ruffle
                row.append((x * math.cos(a) + f * math.sin(a), y, -x * math.sin(a) + f * math.cos(a)))
                line.append(rib * (1 - v * 0.5) + dark * v * 0.5 if k == 0 else dark * (1 - 0.4 * abs(u)) + light * 0.4 * abs(u))
            rows.append(row)
            tones.append(line)
        for flip in (False, True):
            out.grid(np.array(rows) - (0, 0.004 * flip, 0), np.array(tones), 0.5, flip=flip, open_=0.95 - 0.1 * flip)
    low = min(p[:, 1].min() for p in out.p)
    out.p = [p - (0, low, 0) for p in out.p]
    return out


# --- Shells

def coil(t, turns, wide, tall, grow, ribs, mouth):
    """A tube that winds down and out as it grows. Its tip is up."""
    n = 60
    last = None
    for i in range(n + 1):
        u = i / n
        big = 0.012 + wide * u ** grow
        a = u * turns * math.tau
        at = np.array([math.cos(a) * big * 0.9, tall * (1 - u ** (grow * 0.8)) + big * 0.9, math.sin(a) * big * 0.9])
        r = big * (0.95 + ribs * max(0, math.sin(a * 7)) ** 3)
        if last is not None:
            t.clay.bone(last[0], at, last[1], r, 0.008)
        last = (at, r)
    at, r = last
    ahead = np.array([-math.sin(turns * math.tau), 0, math.cos(turns * math.tau)])
    t.clay.egg(at + ahead * r * 0.75 + (0, -0.1 * r, 0), (r * 0.72, r * mouth, r * 0.95), 0.03, carve=True)
    return at, r, ahead


def whelk():
    t = Toy((-0.65, -0.65, -0.65), (0.65, 1.15, 0.65), 0.013)
    at, r, ahead = coil(t, 4.2, 0.26, 0.75, 1.9, 0.12, 0.9)
    t.clay.chain([[at[0] * 0.6, 0.2, at[2] * 0.6 + 0.0, 0.2], [0.05, -0.12, 0.04, 0.12], [0.02, -0.4, 0.09, 0.055]], 0.1)
    t.clay.bone((0.12, -0.1, 0.2), (0.07, -0.4, 0.17), 0.05, 0.028, 0.03, carve=True)
    for k in range(22):
        t.seam(lambda x, y, z: y + 0.3 - 0.06 * k, 0.012, 0.006)
    t.mark(lambda x, y, z: np.sin(np.arctan2(z, x) * 3 + y * 9) * 0.06 - 0.03 + 0 * y, "c08a58", 0.06)
    t.mark(lambda x, y, z: r * 0.9 - np.sqrt(((np.stack([x, y, z], -1) - (at + ahead * r * 0.55)) ** 2).sum(-1)), "e9a68a", 0.05)
    t.skin("eeddc2", 1100, 0.35)
    return t.out


def moon_snail():
    t = Toy((-0.75, -0.15, -0.75), (0.75, 0.85, 0.75), 0.013)
    at, r, ahead = coil(t, 3.3, 0.31, 0.5, 1.9, 0.0, 1.0)
    t.clay.chain([[-0.03, 0.3, 0, 0.25], [0, 0.47, 0, 0.13], [0.01, 0.6, 0, 0.05]], 0.08) # Its low spire
    t.mark(lambda x, y, z: 0.5 * np.sin(np.hypot(x, z) * 34) * 0.05 - 0.02 - np.clip(0.15 - y, 0, 1), "9c8878", 0.05)
    t.mark(lambda x, y, z: r * 0.85 - np.sqrt(((np.stack([x, y, z], -1) - (at + ahead * r * 0.6)) ** 2).sum(-1)), "7a5648", 0.05)
    t.skin("d5cabd", 900, 0.22)
    return t.out


def scallop(m=36, steps=3):
    out, ribs = Mesh(), 9
    top = curve([(0, 0.0, 0.0), (0, 0.2, 0.13), (0, 0.42, 0.13), (0, 0.6, 0.03)], steps)
    for side, thick in ((1, 0.0), (-1, 0.02)):
        rows, tones = [], []
        for at in top:
            v = at[1] / 0.6
            row, line = [], []
            for k in range(m + 1):
                a = (k / m - 0.5) * 2.35 * (0.55 + 0.45 * min(v * 2.2, 1))
                wave = math.cos(k / m * ribs * math.tau + math.pi)
                far = at[1] * (1 + 0.018 * wave * v)
                h = at[2] * math.cos(a * 0.62) + 0.017 * wave * v ** 0.6
                row.append((math.sin(a) * far, math.cos(a) * far, h - thick))
                band = 0.5 + 0.5 * math.sin(v * 19 + 0.6 * wave)
                outside = tone("e09a80") * (0.72 + 0.28 * band) + tone("fbe9d6") * 0.22 * (1 - band)
                line.append(np.clip(outside * (0.86 + 0.14 * wave), 0, 1) if side > 0 else tone("f6e6da") * (0.9 + 0.1 * wave))
            rows.append(row)
            tones.append(line)
        out.grid(rows, np.array(tones), 0.4 if side > 0 else 0.2, flip=side < 0)
    for s in (-1, 1): # The ears beside the hinge
        out.box((0.13, 0.1, 0.02), (0.075 * s, 0.045, 0.012), tone("d98e74"), 0.4, 0.006, [[1, 0, 0], [0, 1, 0.1], [0, -0.1, 1]])
    return out


def cowrie(around=34, along=22):
    out, dice = Mesh(), np.random.default_rng(3)
    spots = [(dice.uniform(-2.0, 2.0), dice.uniform(-0.85, 0.85), dice.uniform(0.09, 0.2)) for _ in range(46)]
    rows, tones = [], []
    for j in range(along + 1):
        b = -math.cos(math.pi * j / along)
        ring = math.sqrt(max(1 - b * b, 0)) ** 0.8
        row, line = [], []
        for i in range(around):
            a = math.tau * i / around # 0 is up
            x, y = math.sin(a) * ring, math.cos(a) * ring
            slit = abs(math.atan2(math.sin(a - math.pi), math.cos(a - math.pi)))
            low = max(0, -y)
            up = 0.17 * y if y > 0 else 0.075 * y
            if slit < 0.12 and abs(b) < 0.93:
                up += 0.05 # The mouth, with teeth along it
            elif slit < 0.32 and abs(b) < 0.85:
                up += 0.012 * (j % 2)
            row.append((x * 0.21, up + 0.075, b * 0.31))
            u = math.atan2(math.sin(a), math.cos(a))
            c = tone("a06a38") * (0.8 + 0.2 * math.sin(b * 7 + a))
            if any(math.hypot((u - m) * ring, (b - n) * 1.4) < r for m, n, r in spots):
                c = tone("f0dcb6")
            c = c * (1 - min(low * 1.8, 1)) + tone("f3e6d2") * min(low * 1.8, 1)
            line.append(tone("7a4a34") if slit < 0.12 and abs(b) < 0.93 else c)
        rows.append(row)
        tones.append(line)
    out.grid(rows, np.array(tones), 0.1, ring=True, flip=True)
    return out


def plainer(make, share):
    """The same thing with fewer triangles, for a heap in a jar."""
    def made():
        Mesh.detail = share
        out = make()
        Mesh.detail = 1.0
        return out
    return made


HEAPED = {"whelk_small": plainer(whelk, 0.3), "moon_snail_small": plainer(moon_snail, 0.33), "scallop_small": lambda: scallop(18, 1), "cowrie_small": lambda: cowrie(18, 9)}


# --- In spirit, looking toward +Z

def crab():
    """Seen from above when it stands against the glass."""
    t = Toy((-0.75, -0.5, -0.22), (0.75, 0.75, 0.22), 0.012)
    c = t.clay
    c.egg((0, 0, 0), (0.29, 0.21, 0.09), 0.02)
    c.egg((0, 0.09, 0.0), (0.24, 0.13, 0.085), 0.05)
    for s in (-1, 1):
        for i in range(4):
            y = 0.06 - i * 0.075
            c.chain([[0.24 * s, y, -0.01, 0.036], [0.42 * s, y + 0.1 - 0.05 * i, 0.03, 0.032], [0.56 * s, y - 0.02 - 0.07 * i, 0.0, 0.024], [0.6 * s, y - 0.16 - 0.06 * i, -0.02, 0.008]], 0.012)
        c.chain([[0.2 * s, 0.13, 0, 0.045], [0.36 * s, 0.28, 0.03, 0.05], [0.33 * s, 0.4, 0.04, 0.06]], 0.015)
        c.chain([[0.33 * s, 0.42, 0.04, 0.08], [0.25 * s, 0.56, 0.05, 0.05], [0.15 * s, 0.64, 0.05, 0.015]], 0.015, 0.75, (0, 0, 1))
        c.chain([[0.31 * s, 0.45, 0.04, 0.05], [0.33 * s, 0.6, 0.05, 0.035], [0.24 * s, 0.68, 0.05, 0.012]], 0.004, 0.75, (0, 0, 1))
        c.ball((0.09 * s, 0.22, 0.03), 0.03, 0.015)
    t.seam(lambda x, y, z: np.hypot(x * 0.8, y + 0.12) - 0.2, 0.02, 0.012, only=lambda x, y, z: z)
    t.mark(lambda x, y, z: np.sin(x * 60) * np.sin(y * 55) * 0.05 - 0.02 - (np.hypot(x, y) > 0.25) * 1, "8f4428", 0.05)
    t.mark(lambda x, y, z: np.hypot(x, y) - 0.62, "e6c0a0", 0.08)
    t.skin("c4704a", 900, 0.45)
    return t.out


def seahorse():
    t = Toy((-0.35, -0.75, -0.16), (0.45, 0.65, 0.16), 0.0095)
    c = t.clay
    body = [[0.0, 0.34, 0, 0.055], [-0.035, 0.24, 0, 0.055], [-0.01, 0.1, 0, 0.085], [0.05, -0.05, 0, 0.115], [0.03, -0.2, 0, 0.08], [-0.05, -0.36, 0, 0.05], [-0.08, -0.5, 0, 0.036], [-0.01, -0.61, 0, 0.028], [0.08, -0.59, 0, 0.022], [0.09, -0.51, 0, 0.018], [0.04, -0.5, 0, 0.012]]
    c.chain(body, 0.012, 0.8, (0, 0, 1), 4)
    c.egg((0.03, 0.42, 0), (0.095, 0.075, 0.062), 0.03, turned(0, 0, -20))
    c.chain([[0.09, 0.39, 0, 0.045], [0.2, 0.32, 0, 0.026], [0.27, 0.285, 0, 0.032]], 0.03)
    c.bone((-0.02, 0.48, 0), (-0.045, 0.56, 0), 0.025, 0.012, 0.02)
    for k in range(17): # Rings of plate
        t.seam(lambda x, y, z: y - 0.26 + 0.05 * k, 0.014, 0.012, only=lambda x, y, z: 0.29 - y)
    t.mark(lambda x, y, z: np.sin(y * 62) * 0.03 - 0.012, "c0a87a", 0.03)
    t.skin("ead9b2", 900, 0.6)
    for flip in (False, True): # The fin on its back
        t.out.grid([[(-0.06, 0.08, 0), (-0.05, -0.03, 0), (-0.05, -0.12, 0)], [(-0.15, 0.09, 0), (-0.18, -0.02, 0.01), (-0.13, -0.13, 0)]], tone("f3e8cc"), 0.5, flip=flip)
    for s in (-1, 1):
        t.eye((0.06, 0.43, 0.06 * s), 0.02, ring="d6c090")
    return t.out


def sea_star():
    t = Toy((-0.85, -0.85, -0.2), (0.85, 0.85, 0.2), 0.016)
    for i in range(5):
        a = math.tau * i / 5
        w = np.array([math.sin(a), math.cos(a), 0])
        side = np.array([math.cos(a), -math.sin(a), 0]) * 0.05 * math.sin(i * 2)
        t.clay.chain([[0, 0, 0, 0.17], [*(w * 0.4 + side), 0.115], [*(w * 0.78), 0.035]], 0.06, 0.62, (0, 0, 1))
    r = lambda x, y: np.hypot(x, y)
    t.mark(lambda x, y, z: np.sin(x * 48) * np.sin(y * 48) * 0.05 - 0.018 - (z < 0) * 1, "f0c89a", 0.03)
    t.skin("c9834f", 800, 0.75)
    return t.out


SETS = {"sea": ("aquarium_sea_things", "Fish food, shells and specimens of the aquarium", {f.__name__: f for f in (shrimp, squid, sardine, greens, whelk, moon_snail, scallop, cowrie, small_fish, crab, seahorse, sea_star)} | HEAPED)}

if __name__ == "__main__":
    main(SETS, "tools/assets/sea_things.py")
