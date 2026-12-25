#!/usr/bin/env python3
"""Level 91, Mars: a crater with a stepped bowl, and in it a crag with a stair up to where the two
beams meet. See docs/divine_comedy.md.

  d91.py [rock | stairs | crown | things]    Only one part

The middle of everything is at x 0, z -4. Seen from the gate the lower beam, which lies along the stair, is
as long as the other three, so that the four arms look equal. The numbers are also in tools/floors/paradiso_91.py
and game/props/finale/paradiso/d91.gd.
"""
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from rock import *
from rock import _hash, _march

AXIS = -4.0
TOP, DAIS = 18.0, 5.2 # Where the beams meet: how high the ground is, and how wide.
RISE, TREAD, STEPS, RESTS = 0.18, 0.27, 100, {33: 1.2, 66: 1.2}
BOWL, RIM, BENCH, BENCHES = 37.0, 61.5, 0.68, 28 # The bowl's flat bottom, its wall, and the long steps between.
GATE = (0.0, 56.0)
COLOSSI = [46, 78, 112, 148, -46, -78, -112, -148] # Degrees round the bowl from the south.
OUT, DRUM, DRUM_TOP = 40.5, 4.3, 2.5
CROWN = 68.0
KEYS = [Key((0, 27, AXIS), 118, 0.3), Key((-0.4, 0.3, -1), 0, 0.1, True)]


def stair_profile():
    """(distance from the axis, height) at the edge of each step, going out and down."""
    r, y, edges = DAIS, TOP, []
    for i in range(1, STEPS + 1):
        edges.append((r, y))
        y -= RISE
        r += TREAD + RESTS.get(i, 0)
    return edges, r


EDGES, FOOT = stair_profile()
_r = np.array([DAIS] + [e[0] for e in EDGES[1:]] + [FOOT])
_y = np.array([TOP] + [e[1] - RISE / 2 for e in EDGES[1:]] + [0.0])


def ramp(r):
    return np.interp(r, _r, _y)


def wide(r):
    """Half the width of the stair."""
    return 3.4 + 0.3 * (np.asarray(r) - DAIS)


def bench(r):
    """The bowl's own height as a smooth slope."""
    return np.interp(r, [BOWL, BOWL + BENCH * BENCHES], [0, RISE * BENCHES])


def polar(p):
    z = p[:, 2] - AXIS
    return np.hypot(p[:, 0], z), np.arctan2(p[:, 0], z)


def on(degrees, out):
    a = np.radians(degrees)
    return np.sin(a) * out, np.cos(a) * out + AXIS


def built(p):
    """The stairs, the bowl and the dais, for their shade."""
    r, a = polar(p)
    y = p[:, 1]
    d = (y - bench(r)) * 0.95
    fan = np.maximum((y - ramp(r)) * 0.84, np.abs(p[:, 0]) - wide(r) - 0.4)
    fan = np.where((p[:, 2] > AXIS) & (r < FOOT + 1), fan, 9.0)
    return np.minimum(np.minimum(d, fan), np.maximum(r - DAIS, y - TOP))


def giants(p):
    d = np.full(len(p), 99.0)
    for degrees in COLOSSI:
        x, z = on(degrees, OUT)
        d = np.minimum(d, column(p, x, z, DRUM, -1, DRUM_TOP))
        flat = np.hypot(p[:, 0] - x, p[:, 2] - z)
        d = np.minimum(d, np.maximum(flat - np.interp(p[:, 1], [2.5, 7, 9.5, 11], [3.3, 2.0, 1.2, 0.3]), p[:, 1] - 11) * 0.85)
    return d


def crest(a):
    """How high the crater's wall is. It is low in the north, where the light of the horizon comes in."""
    return 13.5 + 4.5 * np.sin(a * 3 + 0.8) + 2.6 * np.sin(a * 7 + 2) + 1.7 * np.sin(a * 17) - 8.0 * np.exp(-((np.abs(a) - np.pi) / 0.75) ** 2)


def rock(p):
    x, y, z = p.T
    r, a = polar(p)
    ground = y - bench(r) + 0.35
    # The crag: broken columns of rock with flat sides, stacked under the dais, each block out a little from the next.
    lean = lambda y: 5.7 + (TOP - y) * 0.36 + 1.3 * np.exp(-((y - 2) / 2.5) ** 2)
    chance = lambda i, j, s: _hash(np.column_stack([i, j, i * 0]).astype(np.int64), s)
    crag = np.full(len(p), 99.0)
    for count, turned in ((34, 0.0), (21, 0.35)): # Two rings of them, one through the other.
        k = np.floor((a + turned) / (2 * np.pi) * count)
        da = a + turned - (k + 0.5) * 2 * np.pi / count
        block = 1.5 + 2.6 * chance(k, k, 3 + count)
        shift = chance(k, k, 5 + count)
        level = np.floor(y / block + shift)
        top = np.minimum((level + 1 - shift) * block, TOP)
        out = lean(top) + 1.3 * chance(k, level, 7 + count) - (0.3 if turned else 0.0)
        crag = np.minimum(crag, r * np.cos(da) - out)
    crag = np.maximum(crag * 0.75, y - TOP + 0.22 + 0.5 * np.clip(r - DAIS - 0.9, 0, 9))
    # The stair's flanks, built of the same.
    k = np.floor(r / 1.45)
    level = np.floor(y / 1.9 + chance(k, k, 21))
    flank = np.abs(x) - wide((k + 0.5) * 1.45) - 0.75 - np.clip(ramp(r) - y, 0, 20) * 0.08 - 0.75 * chance(k, level, 23)
    flank = np.maximum(flank * 0.9, (y - ramp(r) + 0.32) * 0.84)
    flank = np.where((z > AXIS) & (r < FOOT + 1.2), flank, 9.0)
    hill = np.minimum(crag, flank)
    hill = np.where(np.abs(hill) < 3, rough(p, hill, 0.22, 1.1, 5, 3), hill)
    # Nothing may stick out into the stair or over the dais.
    clear = np.maximum(np.abs(x) - wide(r) - 0.42, -(y - ramp(r) + 0.3))
    clear = np.where((z > AXIS) & (r < FOOT + 2), clear, 9.0)
    clear = np.minimum(clear, np.maximum(r - DAIS - 0.35, TOP - 0.3 - y))
    hill = np.maximum(hill, -clear)
    # The wall of the crater, in tall broken faces.
    wall = RIM + 0.34 * np.clip(y - 5, 0, 99) + 2.2 * np.abs(np.sin(a * 13 + 0.5 * np.sin(y * 0.35))) - r
    wall = np.maximum(wall * 0.85, (y - crest(a) - 2.0 * noise(np.column_stack([a * 14, a * 0, a * 0]), 1.0, 3, 3)) * 0.6)
    wall = np.where(np.abs(wall) < 6, rough(p, wall, 1.5, 6.0, 8, 4, beds=3.1), wall)
    d = np.minimum(np.minimum(ground, hill), np.maximum(wall, 57.6 - r))
    return gate_rock(p, d, GATE, 180, 5.04, seed=4)


def everything(p):
    return np.minimum(np.minimum(rock(p), built(p)), giants(p))


def light(v, n, place, keys=KEYS, cell=0.3):
    """The points' colors, as carve() makes them."""
    open_ = np.ones(len(v))
    for reach, amount in ((0.25, 0.14), (0.7, 0.2), (1.8, 0.28), (4.5, 0.24)):
        open_ -= amount * np.clip(1 - place(v + n * reach) / reach, 0, 1)
    color = np.zeros((len(v), 4))
    color[:, 0] = np.clip(open_, 0.02, 1)
    for i, key in enumerate(keys):
        at = np.array(key.at, float)
        way = np.broadcast_to(at / np.linalg.norm(at), v.shape) if key.sun else at - v
        far = np.full(len(v), 60.0) if key.sun else np.linalg.norm(way, axis=1)
        way = way if key.sun else way / far[:, None]
        toward = (n * way).sum(1) > -0.25
        seen = np.zeros(len(v))
        seen[toward] = _march(place, v[toward] + n[toward] * cell, way[toward], far[toward] - 0.3, key.size)
        color[:, 1 + i] = seen
    return color


def sweep(profile, angles, limit=None):
    """Spins [(r, y, gold)] about the axis. Each piece of the profile gets points of its own, so edges are sharp.
    `limit(r)` gives the widest angle at a distance: then `angles` run from -1 to 1."""
    points, normals, gold, faces = [], [], [], []
    count = 0
    for (r0, y0, _), (r1, y1, g) in zip(profile[:-1], profile[1:]):
        flat = np.array([r1 - r0, y1 - y0])
        size = np.linalg.norm(flat)
        if size < 1e-6:
            continue
        nr, ny = -flat[1] / size, flat[0] / size # Outward and up, for a profile that goes out.
        for r, y in ((r0, y0), (r1, y1)):
            a = angles if limit is None else angles * limit(r)
            points.append(np.column_stack([np.sin(a) * r, np.full(len(a), y), np.cos(a) * r + AXIS]))
            normals.append(np.column_stack([np.sin(a) * nr, np.full(len(a), ny), np.cos(a) * nr]))
            gold.append(np.full(len(a), g))
        m = len(angles)
        i = np.arange(m - 1)
        lo, hi = count + i, count + m + i
        faces += [np.column_stack([lo, hi, hi + 1]), np.column_stack([lo, hi + 1, lo + 1])]
        count += 2 * m
    return np.concatenate(points), np.concatenate(normals), np.concatenate(gold), np.concatenate(faces)


def merge(parts):
    v, n, g, f, count = [], [], [], [], 0
    for a, b, c, d in parts:
        v.append(a), n.append(b), g.append(c), f.append(d + count)
        count += len(a)
    v, n, g, f = np.concatenate(v), np.concatenate(n), np.concatenate(g), np.concatenate(f)
    cross = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    wrong = (cross * n[f[:, 0]]).sum(1) < 0
    f[wrong] = f[wrong][:, ::-1]
    return v, n, g, f


def fan(r):
    """How far round the stair goes at a distance from the axis."""
    return np.arcsin(np.clip(wide(r) / r, 0, 0.98))


def coping(side):
    """The low wall along the stair, with a gold line on it."""
    r = np.linspace(DAIS + 0.05, FOOT + 0.5, 70)
    out = [(-0.02, -0.4, 0), (-0.02, 0.40, 0), (0.05, 0.47, 0), (0.16, 0.47, 1), (0.24, 0.47, 0), (0.40, 0.47, 0), (0.47, 0.40, 0), (0.47, -1.0, 0)]
    points, normals, gold, faces, count = [], [], [], [], 0
    for (x0, y0, _), (x1, y1, g) in zip(out[:-1], out[1:]):
        nx, ny = -(y1 - y0), x1 - x0
        size = np.hypot(nx, ny)
        for x, y in ((x0, y0), (x1, y1)):
            across = wide(r) + x
            points.append(np.column_stack([side * across, ramp(r) + 0.09 + y, np.sqrt(np.maximum(r * r - across ** 2, 0.1)) + AXIS]))
            normals.append(np.tile([side * nx / size, ny / size, 0], (len(r), 1)))
            gold.append(np.full(len(r), float(g)))
        i = np.arange(len(r) - 1)
        lo, hi = count + i, count + len(r) + i
        faces += [np.column_stack([lo, hi, hi + 1]), np.column_stack([lo, hi + 1, lo + 1])]
        count += 2 * len(r)
    return np.concatenate(points), np.concatenate(normals), np.concatenate(gold), np.concatenate(faces)


def carve_rock(coarse):
    carve("d91", rock, ((-74, -0.8, -78), (74, 24, 66)), cell=0.8 if coarse else 0.42, keys=KEYS, faces=130000, solid=46000, chunk=30.0,
          paint=lambda p, n: np.zeros(len(p)), stands=lambda p: np.minimum(built(p), giants(p)))


def carve_stairs():
    parts = []
    # The stair, with a rounded lip on each step, and gold on every eleventh and at the rests.
    line = []
    for i, (r, y) in enumerate(EDGES):
        g = 1.0 if i % 11 == 0 or i in RESTS else 0.0
        next_ = EDGES[i + 1][0] if i + 1 < STEPS else FOOT
        line += [(r - 0.035, y, 0), (r, y - 0.025, g), (r - 0.02, y - RISE, 0)] + ([(next_ - 0.12, y - RISE, 0)] if i + 1 < STEPS else [])
    parts.append(sweep(line, np.linspace(-1, 1, 33), fan))
    parts += [coping(-1), coping(1)]
    # The dais, and the low wall round it where there is no stair.
    parts.append(sweep([(0.0, TOP, 0), (1.2, TOP, 0), (2.4, TOP, 0), (3.6, TOP, 0), (4.6, TOP, 0), (DAIS - 0.035, TOP, 0)], np.linspace(0, 2 * np.pi, 73)))
    open_ = fan(DAIS) + 0.02
    kerb = [(DAIS - 0.42, TOP - 0.1, 0), (DAIS - 0.42, TOP + 0.4, 0), (DAIS - 0.36, TOP + 0.47, 0), (DAIS - 0.28, TOP + 0.47, 0), (DAIS - 0.17, TOP + 0.47, 1), (DAIS + 0.02, TOP + 0.47, 0), (DAIS + 0.08, TOP + 0.4, 0),
            (DAIS + 0.08, TOP - 0.15, 0), (DAIS + 0.3, TOP - 0.3, 0), (DAIS + 0.3, TOP - 0.9, 0)]
    parts.append(sweep(kerb, np.linspace(open_, 2 * np.pi - open_, 70)))
    # The floor of the bowl, and the long steps round it.
    parts.append(sweep([(6.0, 0, 0), (12, 0, 0), (18, 0, 0), (24, 0, 0), (30, 0, 0), (34, 0, 0), (BOWL, 0, 0)], np.linspace(0, 2 * np.pi, 145)))
    line, r, y = [(BOWL, 0.0, 0)], BOWL, 0.0
    for i in range(BENCHES):
        line += [(r + 0.02, y + RISE - 0.03, 0), (r + 0.055, y + RISE, 1.0 if i % 9 == 0 else 0.0), (r + BENCH, y + RISE, 0)]
        r, y = r + BENCH, y + RISE
    line.append((64.0, y, 0))
    parts.append(sweep(line, np.linspace(0, 2 * np.pi, 241)))
    v, n, g, f = merge(parts)
    print(len(f), "triangles; the stair ends at z", FOOT + AXIS)
    # The slopes that stand for the steps lie a little lower here, or half of each step would be inside.
    sunk = lambda p: np.minimum(np.minimum(rock(p), built(p + [0, 0.24, 0])), giants(p))
    color = light(v, n, sunk)
    color[:, 0] = (0.5 + 0.5 * color[:, 0]) * np.where(n[:, 1] < 0.4, 0.8, 1.0)
    color[:, 3] = g
    # What the player walks on is smooth.
    a, wall = np.linspace(-1, 1, 25), lambda r: fan(r)
    walk = [sweep(list(zip(_r, _y, _y * 0)), a, wall), sweep([(0, TOP, 0), (DAIS, TOP, 0)], np.linspace(0, 2 * np.pi, 49)),
            sweep([(6, 0, 0), (BOWL, 0, 0), (BOWL + BENCH * BENCHES, RISE * BENCHES, 0), (64, RISE * BENCHES, 0)], np.linspace(0, 2 * np.pi, 121)), sweep(kerb, np.linspace(open_, 2 * np.pi - open_, 40)), coping(-1), coping(1)]
    sv, _, _, sf = merge(walk)
    write("d91_steps", [("part_0", v, n, color, f), ("solid", sv, None, None, sf)])


def gild(inside, wide):
    """Gold where `inside`, a distance in meters, is above 0. It grades over `wide`, which should be about twice as
    long as an edge: then the shader finds an even border between the points."""
    return np.clip(0.5 + inside / wide, 0, 1)


def loft(at, us, vs, gold=0.0, out=None):
    """A sheet through at(u, v), for two rows of numbers. `out` is a point that its front looks away from, or a function."""
    u, v = [x.ravel() for x in np.meshgrid(us, vs, indexing="ij")]
    p = at(u, v)
    e = 1e-4
    n = np.cross(at(u + e, v) - at(u - e, v), at(u, v + e) - at(u, v - e))
    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)
    away = out(p) if callable(out) else p - np.asarray(out)
    n *= np.where((n * away).sum(1) < 0, -1.0, 1.0)[:, None]
    a, b = len(us), len(vs)
    i = (np.arange(a - 1)[:, None] * b + np.arange(b - 1)).ravel()
    f = np.concatenate([np.column_stack([i, i + b, i + b + 1]), np.column_stack([i, i + b + 1, i + 1])])
    return p, n, np.full(len(p), float(gold)), f


def bar(path, thick, gold=1.0, sides=8):
    """A round bar along points, tapered if `thick` is a row."""
    path = np.asarray(path, float)
    thick = np.broadcast_to(thick, len(path))
    way = np.gradient(path, axis=0)
    way /= np.linalg.norm(way, axis=1, keepdims=True)
    side = np.cross(way, [0.123, 0.98, 0.21])
    side /= np.linalg.norm(side, axis=1, keepdims=True)
    over = np.cross(side, way)
    turn = np.linspace(0, 2 * np.pi, sides + 1)
    n = (side[:, None] * np.cos(turn)[None, :, None] + over[:, None] * np.sin(turn)[None, :, None])
    p = path[:, None] + n * thick[:, None, None]
    a, b = len(path), sides + 1
    i = (np.arange(a - 1)[:, None] * b + np.arange(b - 1)).ravel()
    f = np.concatenate([np.column_stack([i, i + b, i + b + 1]), np.column_stack([i, i + b + 1, i + 1])])
    return p.reshape(-1, 3), n.reshape(-1, 3), np.full(a * b, float(gold)), f


def spun(r, y):
    return lambda a: np.column_stack([np.sin(a) * r, np.full(len(a), y), np.cos(a) * r + AXIS])


def carve_crown():
    """The crown at the top of the upright beam: a gold ring of rays, open in the middle for the light, over a
    flower that opens from below. The floor goes round the opening, with a disk of rays behind the gate."""
    keys = [Key((0, 27, AXIS), 118, 0.3), Key((-0.4, 0.3, -1), 0, 0.1, True)]
    flower = lambda y: 1.75 + 5.0 * np.clip((y + 4.6) / 4.3, 0, 1) ** 1.8

    def petals(a, y):
        r = flower(y) + 0.3 * np.abs(np.sin(a * 8)) ** 0.8
        foot = -0.4 * np.abs(np.sin(a * 8)) * np.clip((-3.6 - y) / 1.0, 0, 1) # Each ends in a round lobe.
        return np.column_stack([np.sin(a) * r, CROWN + y + foot, np.cos(a) * r + AXIS])

    def gate_disk(p):
        x, y, z = p[:, 0], p[:, 1] - CROWN, p[:, 2] - AXIS
        h, zz = y - 1.75, z + 6.6
        rr, aa = np.hypot(x, h), np.arctan2(x, h)
        cut = 0.05 * np.cos(aa * 24) * np.clip((rr - 1.9) / 0.4, 0, 1) * np.clip((3.02 - rr) / 0.14, 0, 1)
        halo = np.maximum(rr - 3.45, np.abs(zz) - 0.13 - cut)
        halo = np.minimum(halo, np.hypot(rr - 3.45, zz) - 0.1)
        halo = np.minimum(halo, np.hypot(rr - 3.08, np.abs(zz) - 0.13) - 0.045)
        return np.maximum(halo, -y - 0.2)

    def gilded(p, n):
        x, h = p[:, 0], p[:, 1] - CROWN - 1.75
        rr, aa = np.hypot(x, h), np.arctan2(x, h)
        return gild(np.maximum((np.cos(aa * 24) + 0.1) * np.maximum(rr, 0.3) / 24, rr - 2.98), 0.17)

    carve("d91_crown", gate_disk, ((-3.8, CROWN - 0.4, AXIS - 7.0), (3.8, CROWN + 5.6, AXIS - 6.2)), cell=0.04, keys=keys, faces=40000, solid=800, chunk=1000, paint=gilded, longest=0.115)

    round_ = np.linspace(0, 2 * np.pi, 193)
    parts = [sweep([(1.62, CROWN, 0)] + [(out, CROWN, g) for out, g in ((1.95, 0), (2.0, 1), (2.1, 0), (2.13, 1), (4.0, 0), (6.1, 0), (6.18, 1), (6.4, 0), (6.44, 1), (6.9, 0))], round_)]
    parts.append(sweep([(1.6, CROWN - 0.34, 0), (6.9, CROWN - 0.34, 0)][::-1], round_))
    for r, y, thick in ((1.58, 0.03, 0.09), (1.6, -0.2, 0.05), (1.6, -0.34, 0.07), (6.95, -0.06, 0.17), (6.95, -0.34, 0.1), (6.72, -0.52, 0.07), (1.74, -4.55, 0.1), (1.9, -4.1, 0.05)):
        parts.append(bar(spun(r, CROWN + y)(round_), thick))
    fine, tall = np.linspace(0, 2 * np.pi, 16 * 12 + 1), np.linspace(-4.6, -0.3, 26)
    around = lambda p: np.column_stack([p[:, 0], np.full(len(p), -0.5), p[:, 2] - AXIS])
    parts.append(loft(petals, fine, tall, 0, around))
    parts.append(loft(lambda a, y: petals(a, y) - 0.05 * np.column_stack([np.sin(a), a * 0, np.cos(a)]), fine, tall, 0, lambda p: -around(p)))
    for i in range(16):
        a = np.full(26, i * np.pi / 8)
        parts.append(bar(petals(a, tall), 0.065))
        a = a + np.pi / 16
        parts.append(bar(petals(a, tall), 0.022))
    # The rays: a long straight one, then a shorter one that waves. Each has a ridge along it.
    for i in range(48):
        long_ = i % 2 == 0
        out = 10.6 if long_ else 9.1
        t = np.linspace(0, 1, 16)
        r = 6.9 + (out - 6.9) * t
        aside = 0 * t if long_ else 0.09 * np.sin((r - 6.9) * 5.5)
        half = (0.23 if long_ else 0.17) * (1 - t) ** 0.8 + 0.004
        high = CROWN - 0.12 + 0.1 * (r - 6.9) ** 1.5
        a = i * 2 * np.pi / 48
        def point(across, up):
            x = aside + across
            return np.column_stack([np.sin(a) * r + np.cos(a) * x, high + up, np.cos(a) * r - np.sin(a) * x + AXIS])
        edge = [point(-half, 0 * t), point(0 * t, half * 0.45), point(half, 0 * t), point(0 * t, -half * 0.45), point(-half, 0 * t)]
        for q0, q1 in zip(edge[:-1], edge[1:]):
            q = np.concatenate([q0, q1])
            k = np.arange(15)
            f = np.concatenate([np.column_stack([k, k + 1, k + 17]), np.column_stack([k, k + 17, k + 16])])
            n = np.cross(q1 - q0, np.gradient(q0, axis=0))
            n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
            n *= np.sign(((q0 + q1) / 2 - point(0 * t, 0 * t)) @ np.eye(3) * n).sum(1, keepdims=True).clip(-1, 1)
            parts.append((q, np.concatenate([n, n]), np.ones(32), f))
    v, n, g, f = merge(parts)

    def solid_things(p):
        y = p[:, 1] - CROWN
        r = np.hypot(p[:, 0], p[:, 2] - AXIS)
        floor = np.maximum(np.maximum(r - 6.9, 1.6 - r), np.maximum(y, -0.34 - y))
        return np.minimum(np.minimum(floor, gate_disk(p)), np.maximum(np.abs(r - flower(y) - 0.15) * 0.5 - 0.03, np.maximum(y + 0.3, -4.6 - y)))

    color = light(v, n, solid_things, keys, 0.12)
    color[:, 0] = 0.45 + 0.55 * color[:, 0]
    color[:, 3] = g
    walk = merge([sweep([(1.6, CROWN, 0), (6.95, CROWN, 0), (7.0, CROWN - 0.4, 0)], np.linspace(0, 2 * np.pi, 49)), sweep([(6.95, CROWN - 0.4, 0), (1.6, CROWN - 0.4, 0)], np.linspace(0, 2 * np.pi, 49))])
    print(len(f), "triangles in the crown")
    write("d91_crown_top", [("part_0", v, n, color, f), ("solid", walk[0], None, None, walk[3])])


def carve_drum():
    """What the kneeling stand on: a drum with gold moldings and pillars round it, and a place for a name on its front, +Z."""
    line = [(4.42, -0.3, 0), (4.42, 0.42, 0), (4.36, 0.5, 0), (4.24, 0.55, 0), (4.2, 0.62, 1), (4.14, 0.68, 1), (4.0, 0.74, 0), (3.92, 0.86, 0), (3.9, 1.0, 0), (3.9, 1.92, 0), (3.95, 2.0, 0), (4.05, 2.06, 0), (4.14, 2.1, 1), (4.18, 2.17, 1),
            (4.22, 2.2, 0), (4.34, 2.24, 0), (4.34, 2.44, 0), (4.28, 2.5, 0), (0.0, 2.5, 0)]
    v, n, g, f = sweep(line, np.linspace(0, 2 * np.pi, 97))
    v[:, 2] -= AXIS
    parts = [(v, -n, g, f)] # This outline goes up and in, so what sweep() calls out is in.

    def slab(low, high, gold, degrees=0.0):
        low, high = np.array(low, float), np.array(high, float)
        q, m, h, t = [], [], [], []
        for axis in range(3):
            for side in (0, 1):
                u, w = (axis + 1) % 3, (axis + 2) % 3
                c = np.zeros((4, 3))
                c[:, axis] = high[axis] if side else low[axis]
                c[:, u], c[:, w] = [low[u], high[u], high[u], low[u]], [low[w], low[w], high[w], high[w]]
                k = len(q) * 4
                q.append(c), m.append(np.tile(np.eye(3)[axis] * (1 if side else -1), (4, 1))), h.append(np.full(4, float(gold)))
                t += [[k, k + 1, k + 2], [k, k + 2, k + 3]]
        a = np.radians(degrees)
        turn = np.array([[np.cos(a), 0, -np.sin(a)], [0, 1, 0], [np.sin(a), 0, np.cos(a)]])
        return np.concatenate(q) @ turn, np.concatenate(m) @ turn, np.concatenate(h), np.array(t)

    for i in range(20):
        a = 18 * i + 9
        if 24 < a < 336:
            parts += [slab((-0.13, 0.95, 3.8), (0.13, 1.95, 4.0), 0, a), slab((-0.17, 0.86, 3.8), (0.17, 0.97, 4.05), 1, a), slab((-0.17, 1.9, 3.8), (0.17, 2.0, 4.05), 1, a)]
    parts += [slab((-1.62, 1.02, 3.5), (1.62, 1.98, 3.98), 1), slab((-1.54, 1.1, 3.5), (1.54, 1.9, 4.0), 0)]
    v, n, g, f = merge(parts)
    color = np.ones((len(v), 4))
    color[:, 0] = np.clip(0.55 + 0.45 * np.clip(np.hypot(v[:, 0], v[:, 2]) - 3.85, 0, 0.3) / 0.3 + (v[:, 1] > 2.4), 0, 1)
    color[:, 3] = g
    write("d91_drum", [("part_0", v, n, color, f)])


def carve_stele():
    """A standing stone with the sign of the place cut in it: a cross of equal arms in a circle."""
    def shape(p):
        x, y, z = p.T
        q = np.column_stack([x, y, z])
        half = 0.62 - 0.03 * y
        d = np.maximum(np.maximum(np.abs(x) - half, np.abs(z) - 0.2 + 0.012 * y), np.maximum(y - 3.5 - 0.35 * np.cos(x * 2.2), -0.6 - y))
        d = rough(q, d + 0.03, 0.05, 0.6, 4, 3)
        r = np.hypot(x, y - 2.75)
        sign = np.minimum(np.abs(r - 0.42), np.where(r < 0.42, np.minimum(np.abs(x), np.abs(y - 2.75)), 9.0)) - 0.035
        line = np.minimum(np.abs(np.abs(x) - half + 0.1), np.abs(y - 0.35)) - 0.012
        return np.maximum(d, -np.maximum(np.minimum(sign, np.where((y > 0.3) & (y < 3.4), line, 9.0)), 0.155 - 0.012 * y - np.abs(z)))

    def gilded(p, n):
        x, y, z = p.T
        r = np.hypot(x, y - 2.75)
        sign = np.minimum(np.abs(r - 0.42), np.where(r < 0.42, np.minimum(np.abs(x), np.abs(y - 2.75)), 9.0))
        return ((sign < 0.045) & (np.abs(z) < 0.2) & (np.abs(z) > 0.1)).astype(float)

    carve("d91_stele", shape, ((-0.85, -0.65, -0.4), (0.85, 4.1, 0.4)), cell=0.022, faces=7000, solid=60, chunk=1000, paint=gilded)


def carve_florence():
    """Old Florence, round, within her first walls, on a stone table. The river runs past on the south."""
    dice = np.random.default_rng(15)
    houses = []
    for _ in range(900):
        x, z = dice.uniform(-0.95, 0.95, 2)
        w, l = dice.uniform(0.03, 0.055, 2)
        if np.hypot(x, z) > 0.9 or np.hypot(x - 0.05, z + 0.25) < 0.2 or abs(x) < 0.035 or abs(z - 0.05) < 0.035 or any(abs(x - h[0]) < w + h[2] + 0.012 and abs(z - h[1]) < l + h[3] + 0.012 for h in houses):
            continue
        tower = dice.random() < 0.13
        houses.append((x, z, 0.026 if tower else w, 0.026 if tower else l, dice.uniform(0.24, 0.42) if tower else dice.uniform(0.06, 0.12), tower))
    base = 0.98

    def shape(p):
        x, y, z = p[:, 0], p[:, 1] - base, p[:, 2]
        r, a = np.hypot(x, z), np.arctan2(x, z)
        table = np.maximum(r - np.interp(y, [-0.16, -0.1, -0.03, 0], [1.2, 1.34, 1.36, 1.33]), np.maximum(y, -0.16 - y))
        leg = np.maximum(r - np.interp(y, [-1, -0.9, -0.78, -0.4, -0.2, -0.1], [0.8, 0.8, 0.5, 0.42, 0.55, 1.1]) - 0.02 * np.cos(a * 16), np.maximum(y + 0.1, -1.0 - y))
        river = np.abs(z - 1.13 - 0.05 * np.sin(x * 4)) - 0.055
        table = np.maximum(table, -np.maximum(river, -0.03 - y))
        # The wall, with a tower every tenth of the way and four gates.
        crenel = 0.012 * (np.cos(a * 90) > 0)
        wall = np.maximum(np.abs(r - 0.98) - 0.018, np.maximum(y - 0.11 - crenel, -y))
        t = (a * 12 / (2 * np.pi)) % 1.0 - 0.5
        towers = np.maximum(np.maximum(np.abs(t * 2 * np.pi * 0.98 / 12) - 0.035, np.abs(r - 0.98) - 0.035), np.maximum(y - 0.2, -y))
        gates = np.maximum(np.minimum(np.abs(x), np.abs(z - 0.05)) - 0.022, y - 0.06)
        wall = np.minimum(np.maximum(wall, -gates), towers)
        d = np.minimum(np.minimum(table, leg), wall)
        near = (r < 1.02) & (y > -0.05) & (y < 0.5)
        if near.any():
            q, city = np.column_stack([x, y, z])[near], np.full(near.sum(), 9.0)
            for hx, hz, w, l, h, tower in houses:
                dx, dz = np.abs(q[:, 0] - hx), np.abs(q[:, 2] - hz)
                roof = h + (0 if tower else 0.7 * (np.minimum(w, l) - (dx if w < l else dz)))
                city = np.minimum(city, np.maximum(np.maximum(dx - w, dz - l), np.maximum((q[:, 1] - roof) * 0.8, -q[:, 1])))
            # The Baptistery with its eight sides, and the Badia's tower, which strikes the hours.
            dx, dz = q[:, 0] - 0.05, q[:, 2] + 0.25
            eight = np.maximum.reduce([np.abs(dx * np.cos(k * np.pi / 4) + dz * np.sin(k * np.pi / 4)) for k in range(4)])
            city = np.minimum(city, np.maximum(eight - 0.11, np.maximum(q[:, 1] - 0.13, -q[:, 1])))
            city = np.minimum(city, np.maximum((eight - 0.115 + (q[:, 1] - 0.13) * 1.05) * 0.7, 0.12 - q[:, 1]))
            six = np.maximum.reduce([np.abs((q[:, 0] - 0.4) * np.cos(k * np.pi / 3) + (q[:, 2] + 0.12) * np.sin(k * np.pi / 3)) for k in range(3)])
            city = np.minimum(city, np.maximum(six - 0.036, np.maximum(q[:, 1] - 0.46, -q[:, 1])))
            city = np.minimum(city, np.maximum((six - 0.045 + (q[:, 1] - 0.46) * 0.3) * 0.95, 0.455 - q[:, 1]))
            d[near] = np.minimum(d[near], city)
        return d

    def gilded(p, n):
        x, y, z = p[:, 0], p[:, 1] - base, p[:, 2]
        r = np.hypot(x, z)
        parts = [np.minimum.reduce([r - 0.93, 1.05 - r, y - 0.008]), # The wall, the river, the Baptistery's roof, the Badia's top and the table's edge.
                 np.minimum.reduce([0.06 - np.abs(z - 1.13 - 0.05 * np.sin(x * 4)), -0.012 - y, y + 0.06]),
                 np.minimum(0.14 - np.hypot(x - 0.05, z + 0.25), y - 0.125),
                 np.minimum(0.07 - np.hypot(x - 0.4, z + 0.12), y - 0.4),
                 np.minimum.reduce([r - 1.31, -0.006 - y, y + 0.08])]
        return gild(np.maximum.reduce(parts), 0.05)

    carve("d91_florence", shape, ((-1.42, -0.05, -1.42), (1.42, 1.72, 1.42)), cell=0.0125, faces=85000, solid=600, chunk=1000, paint=gilded, longest=0.075)
    import json
    lights = [[round(h[0], 3), round(base + h[4] * 0.55, 3), round(h[1], 3), round(h[2], 3), round(h[3], 3)] for h in houses]
    path = ROOT / "data/finale/d91.json"
    made = json.loads(path.read_text()) if path.exists() else {}
    made["windows"] = lights
    path.write_text(json.dumps(made) + "\n")


def carve_others_stair():
    """Another's stair: narrow, steep and worn, once round a pillar. Each step is a thin slab let into the
    pillar. The bread is on top."""
    high, turn, count = 3.0, np.radians(315), 17
    under = lambda r: 0.075 + 0.16 * np.clip((1.85 - r) / 1.45, 0, 1) ** 2.2 # The slabs are thick only where they are held.
    parts = []
    out_ = np.array([0.36, 0.5, 0.7, 0.9, 1.05, 1.15, 1.25, 1.4, 1.6, 1.8, 1.85])
    for k in range(count):
        a0, a1, top = k / count * turn - 0.035, (k + 1) / count * turn, (k + 1) * high / count
        spin = lambda r, a, y: np.column_stack([np.sin(a) * r, y, np.cos(a) * r])
        # Hollowed where feet have gone, and more at the front edge.
        worn = lambda r, a: top - 0.035 * np.exp(-((r - 1.15) / 0.26) ** 2) * (1.0 - 0.5 * (a - a0) / (a1 - a0))
        turns, b = np.linspace(a0 + 0.016, a1, 7), 0.018
        parts.append(loft(lambda r, a: spin(r, a, worn(r, a)), out_, turns, 0, lambda p: np.tile([0, 1.0, 0], (len(p), 1))))
        parts.append(loft(lambda r, a: spin(r, a, top - under(r)), out_, np.linspace(a0, a1, 7), 0, lambda p: np.tile([0, -1.0, 0], (len(p), 1))))
        front, back_ = np.array([-np.cos(a0), 0.0, np.sin(a0)]), np.array([np.cos(a1), 0.0, -np.sin(a1)])
        rows = np.linspace(0, 1, 2)
        parts.append(loft(lambda r, t: spin(r, a0 + 0.016 * t ** 1, worn(r, np.full(len(r), a0)) - b * (1 - t)), out_, rows, 0, lambda p: np.tile(front + [0, 0.6, 0], (len(p), 1)))) # The rounded lip.
        parts.append(loft(lambda r, t: spin(r, np.full(len(r), a0), (top - under(r)) * (1 - t) + (worn(r, np.full(len(r), a0)) - b) * t), out_, rows, 0, lambda p: np.tile(front, (len(p), 1))))
        parts.append(loft(lambda r, t: spin(r, np.full(len(r), a1), (top - under(r)) * (1 - t) + worn(r, np.full(len(r), a1)) * t), out_, rows, 0, lambda p: np.tile(back_, (len(p), 1))))
        parts.append(loft(lambda a, t: spin(np.full(len(a), 1.85), a, top - 0.075 * (1 - t)), np.linspace(a0, a1, 7), rows, 0, lambda p: p * [1, 0, 1]))
        parts.append(bar(spin(np.full(7, 1.852), np.linspace(a0, a1, 7), np.full(7, top - 0.045)), 0.012, 1, 6))
    # The pillar: a fluted shaft, with a capital that opens as a flower does.
    flute = lambda a, y: 0.028 * np.abs(np.sin(a * 8)) * np.clip((y - 0.42) / 0.08, 0, 1) * np.clip((3.3 - y) / 0.08, 0, 1)
    shaft = lambda a, y: (lambda r: np.column_stack([np.sin(a) * r, y, np.cos(a) * r]))(0.42 - 0.012 * y - flute(a, y))
    parts.append(loft(shaft, np.linspace(0, 2 * np.pi, 97), np.array([0.3, 0.42, 0.46, 0.5, 1.2, 2, 2.8, 3.22, 3.26, 3.3, 3.36]), 0, lambda p: p * [1, 0, 1]))
    cap = lambda a, t: (lambda r: np.column_stack([np.sin(a) * r, 3.36 + 0.46 * t, np.cos(a) * r]))(0.39 + 0.27 * t ** 2.4 + 0.035 * np.abs(np.sin(a * 6)) * np.sin(np.clip(t, 0, 1) * np.pi))
    parts.append(loft(cap, np.linspace(0, 2 * np.pi, 97), np.linspace(0, 1, 9), 0, lambda p: p * [1, 0, 1] - [0, 0.2, 0]))
    ringed = lambda line: (lambda q: (q[0] - [0, 0, AXIS], -q[1], *q[2:]))(sweep(line, np.linspace(0, 2 * np.pi, 65)))
    parts.append(ringed([(0.66, 3.82, 0), (0.7, 3.84, 0), (0.7, 3.93, 0), (0.68, 3.95, 0), (0.0, 3.95, 0)]))
    parts.append(ringed([(2.02, -0.3, 0), (2.02, 0.0, 0), (2.0, 0.02, 0), (1.94, 0.02, 0), (1.9, 0.02, 1), (0.66, 0.02, 0), (0.64, 0.16, 0), (0.58, 0.18, 0)]))
    circle = np.linspace(0, 2 * np.pi, 65)
    for r, y, thick, g in ((0.7, 3.885, 0.022, 1), (0.4, 3.35, 0.03, 1), (0.385, 3.27, 0.012, 1), (0.5, 0.24, 0.075, 0), (0.43, 0.34, 0.03, 1)):
        parts.append(bar(np.column_stack([np.sin(circle) * r, circle * 0 + y, np.cos(circle) * r]), thick, g))
    v, n, g, f = merge(parts)
    dark = np.clip(np.hypot(v[:, 0], v[:, 2]) - 0.36, 0, 0.5) / 0.5
    color = np.ones((len(v), 4))
    color[:, 0] = np.where((n[:, 1] < -0.5), 0.62, 0.78 + 0.22 * dark)
    color[:, 3] = g
    print(len(f), "triangles in the other's stair")
    write("d91_others", [("part_0", v, n, color, f)])
    # A smooth way up for the feet, 1.3 m wide.
    a = np.linspace(-0.12, 2 * np.pi - 0.1, 80)
    y = np.clip(a / turn, 0, 1) * high
    v, f = [], []
    for r in (0.5, 1.9):
        v.append(np.column_stack([np.sin(a) * r, y, np.cos(a) * r]))
    v = np.concatenate(v)
    i = np.arange(79)
    f = np.concatenate([np.column_stack([i, i + 80, i + 81]), np.column_stack([i, i + 81, i + 1])])
    write("d91_others_way", [("solid", v, None, None, np.concatenate([f, f[:, ::-1]]))])


def carve_loaf():
    """A quarter of a round loaf, scored across as such loaves were, and the plate it lies on, with salt."""
    def quarter(p):
        x, y, z = p.T
        body = np.linalg.norm(np.column_stack([x, (y - 0.035) / 0.62, z]), axis=1) - 0.17
        score = np.minimum(np.abs(x), np.abs(z)) - 0.012
        body = np.maximum(body, -np.maximum(score, 0.1 - y)) * 0.6
        body = rough(p, body, 0.008, 0.05, 2, 3)
        return np.maximum(np.maximum(body, 0.012 - y), np.maximum(-x - 0.001, -z - 0.001) + 0.004 * noise(p, 0.03, 4, 2))
    carve("d91_bread", quarter, ((-0.02, -0.02, -0.02), (0.2, 0.18, 0.2)), cell=0.0035, faces=4000, solid=40, chunk=1000, paint=lambda p, n: ((n[:, 0] > -0.6) & (n[:, 2] > -0.6)).astype(float))

    def plate(p):
        x, y, z = p.T
        r = np.hypot(x, z)
        d = np.maximum(np.abs(y - 0.0 - 0.09 * np.clip(r - 0.2, 0, 1) ** 1.3) - 0.008, r - 0.27)
        return np.minimum(d, np.linalg.norm(np.column_stack([x - 0.17, (y - 0.0) * 1.6, z - 0.12]), axis=1) - 0.05)
    carve("d91_plate", plate, ((-0.3, -0.03, -0.3), (0.3, 0.08, 0.3)), cell=0.005, faces=5000, solid=40, chunk=1000, paint=lambda p, n: ((np.hypot(p[:, 0], p[:, 2]) > 0.24)).astype(float))


def carve_arms():
    """The horn on its stone, and the stone with a sword in it. The sword is made apart, because it rings."""
    t = np.linspace(0, 1, 40)
    path = np.column_stack([0.62 * np.cos(0.35 + t * 2.1), 1.02 + 0.13 * np.sin(t * 3.1), -0.42 + 0.52 * np.sin(0.35 + t * 2.1)])
    thick = 0.022 + 0.078 * t ** 1.3

    def horn_(p):
        far = np.full(len(p), 9.0)
        for i in range(39):
            ab = path[i + 1] - path[i]
            k = np.clip((p - path[i]) @ ab / (ab @ ab), 0, 1)
            w = t[i] + k / 39
            band = 0.009 * ((np.abs(w - 0.12) < 0.02) | (np.abs(w - 0.55) < 0.035) | (np.abs(w - 0.94) < 0.05))
            far = np.minimum(far, np.linalg.norm(p - path[i] - k[:, None] * ab, axis=1) - thick[i] - (thick[i + 1] - thick[i]) * k - band)
        end, way = path[-1], path[-1] - path[-2]
        way = way / np.linalg.norm(way)
        q = p - end
        bore = np.maximum(np.linalg.norm(q - (q @ way)[:, None] * way, axis=1) - 0.08, np.maximum(-(q @ way) - 0.16, q @ way - 0.2))
        return np.maximum(np.maximum(far, q @ way), -bore)

    def gold_horn(p, n):
        best, w = np.full(len(p), 9.0), np.zeros(len(p))
        for i in range(39):
            d = np.linalg.norm(p - path[i], axis=1)
            w = np.where(d < best, t[i], w)
            best = np.minimum(best, d)
        return gild(np.maximum.reduce([0.03 - np.abs(w - 0.12), 0.04 - np.abs(w - 0.55), w - 0.88]) * 0.9, 0.03)

    carve("d91_horn", horn_, ((-0.6, 0.85, -0.6), (0.8, 1.35, 0.3)), cell=0.008, faces=16000, solid=200, chunk=1000, paint=gold_horn)

    def block(p):
        d = box(p, (-0.85, -0.5, -0.5), (0.85, 0.96, 0.4), 0.05)
        d = rough(p, d, 0.06, 0.7, 9, 4)
        band = np.maximum(box(p, (-0.86, -0.5, -0.51), (0.86, 0.96, 0.41), 0.05), np.abs(p[:, 1] - 0.72) - 0.035) # A straight band of gold let into the rough stone.
        return np.minimum(np.maximum(d, p[:, 1] - 0.935), band)
    carve("d91_block", block, ((-1.1, -0.55, -0.8), (1.1, 1.05, 0.7)), cell=0.02, faces=12000, solid=300, chunk=1000, paint=lambda p, n: gild(0.036 - np.abs(p[:, 1] - 0.72), 0.08), longest=0.09)

    sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "figures"))
    import importlib.util
    spec = importlib.util.spec_from_file_location("figures_d91", Path(__file__).resolve().parents[1] / "figures/d91.py")
    figures = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(figures)
    sword = figures._sword(1.0, 0.03)
    n_ = sword.vertex_normals.copy()
    c_ = np.ones((len(sword.vertices), 4))
    c_[:, 3] = sword.vertices[:, 1] > -0.03
    write("d91_sword", [("part_0", sword.vertices + [0, 0, 0], n_, c_, sword.faces)])

    def stone(p):
        x, y, z = p.T
        d = np.linalg.norm(p / np.array([1.0, 0.72, 0.85]), axis=1) - 0.95
        return np.maximum(rough(p, d * 0.75, 0.3, 1.0, 12, 4), -0.4 - y)
    carve("d91_boulder", stone, ((-1.5, -0.5, -1.4), (1.5, 1.4, 1.4)), cell=0.045, faces=9000, solid=400, chunk=1000, paint=lambda p, n: np.zeros(len(p)))


def place_garnets():
    """Finds places for the garnets: grown into the crag and the crater's wall, and fallen below them."""
    import json
    own = np.random.default_rng(12)
    rows = []

    def hit(start, way):
        at = start.copy()
        gone = np.zeros(len(at), bool)
        for _ in range(90):
            d = everything(at)
            at += way * np.clip(d, 0, 2)[:, None] * 0.8
            gone |= d < 0.02
        return at, gone

    def put(at, gone, low, high):
        e = 0.3
        n = np.column_stack([everything(at + np.eye(3)[i] * e) - everything(at - np.eye(3)[i] * e) for i in range(3)])
        n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-6)
        for p, w, ok in zip(at, n, gone):
            r = np.hypot(p[0], p[2] - AXIS)
            in_way = p[2] > AXIS and abs(p[0]) < wide(min(r, FOOT + 3)) + 1.2 or abs(p[0]) < 4 and p[2] > 30 or r < DAIS + 0.8 and p[1] > 15
            if not ok or in_way or min(np.hypot(p[0] - x, p[2] - z) for x, z in (on(a, OUT) for a in COLOSSI)) < DRUM + 0.6:
                continue
            middle = low * (high / low) ** (own.random() ** 1.7)
            for k in range(own.integers(2, 6)): # They grow in groups, one large and some small.
                size = middle * (1 if k == 0 else own.uniform(0.25, 0.6))
                off = own.normal(size=3) * middle * (0 if k == 0 else 0.75)
                off -= w * (off @ w)
                q = p + off + w * size * own.uniform(0.0, 0.35)
                rows.append([round(float(c), 3) for c in (*q, size, *own.uniform(0, 6.28, 3))])

    a = own.uniform(-np.pi, np.pi, 90)
    y = own.uniform(0.3, 15, 90) ** 1.0
    start = np.column_stack([np.sin(a) * 34, y, np.cos(a) * 34 + AXIS])
    way = np.column_stack([-np.sin(a), np.full(90, -0.12), -np.cos(a)])
    put(*hit(start, way / np.linalg.norm(way, axis=1, keepdims=True)), 0.22, 1.5)
    a = own.uniform(-np.pi, np.pi, 60)
    start = np.column_stack([np.sin(a) * 52, own.uniform(6, 13, 60), np.cos(a) * 52 + AXIS])
    way = np.column_stack([np.sin(a), np.full(60, -0.1), np.cos(a)])
    put(*hit(start, way / np.linalg.norm(way, axis=1, keepdims=True)), 0.3, 1.9)
    path = ROOT / "data/finale/d91.json"
    made = json.loads(path.read_text()) if path.exists() else {}
    made["garnets"] = rows
    path.write_text(json.dumps(made) + "\n")
    print(len(rows), "garnets")


def paint_dust():
    """A cloud that repeats without a seam, for the dust in the beams: coarse, fine and finest in red, green and blue."""
    from PIL import Image
    n, own = 512, np.random.default_rng(91)
    f = np.hypot(*np.meshgrid(np.fft.fftfreq(n) * n, np.fft.fftfreq(n) * n))
    layers = []
    for middle in (6, 22, 70):
        loud = np.exp(-np.log(np.maximum(f, 0.5) / middle) ** 2 / 0.7) / np.maximum(f, 1)
        x = np.real(np.fft.ifft2(np.fft.fft2(own.normal(size=(n, n))) * loud))
        layers.append(np.clip(0.5 + (x - x.mean()) / x.std() * 0.19, 0, 1))
    folder = ROOT / "art/textures/d91"
    folder.mkdir(parents=True, exist_ok=True)
    Image.fromarray((np.stack(layers, -1) * 255).astype(np.uint8)).save(folder / "dust.webp", quality=92)


if __name__ == "__main__":
    asked = sys.argv[1:]
    if not asked or "rock" in asked:
        carve_rock("coarse" in asked)
    if not asked or "stairs" in asked:
        carve_stairs()
    if not asked or "crown" in asked:
        carve_crown()
    for name, make in (("drum", carve_drum), ("stele", carve_stele), ("florence", carve_florence), ("others", carve_others_stair), ("loaf", carve_loaf), ("arms", carve_arms), ("dust", paint_dust), ("garnets", place_garnets)):
        if not asked or name in asked or "things" in asked:
            make()
