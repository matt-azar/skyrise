#!/usr/bin/env python3
"""Builds the great organ's case, the chair organ on the loft's front, and the parts its other pipes are made of.

  python3 tools/cathedral/pipes_case.py      Writes art/models/cathedral_pipes/{case,chair,parts}.glb

The case faces +z with y = 0 on the loft's floor and x = 0 on the nave's middle line. Its towers stand either
side of the rose window, whose middle is 6.0 m up and whose radius is 2.25 m, on the wall 1.9 m behind. Seen from
the nave the rose looks a little smaller and lower, so the front dips under it along CREST.
"""
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent / "floors")]
from mesh import *

OAK, COBALT = "cathedral_oak", "cathedral_pipes_blue"
TIN, GILT, DARK, FLAME = "cathedral_pipes_tin", "cathedral_pipes_gilt", "cathedral_pipes_dark", "cathedral_pipes_flame"
dice = np.random.default_rng(1911)


def crest(u, middle=5.2, r=2.3):
    """The height of the front's upper edge: a hollow that the rose sits in."""
    return middle - math.sqrt(max(0.05, r * r - u * u))


def around(m, outline, at, material, sides=12, sweep=(-90, 90), sharp=35):
    """Part of a lathe: spins [radius, height] points through some degrees, where 0 is +z."""
    o = np.asarray(outline, float)
    a = np.radians(np.linspace(*sweep, sides + 1))
    runs, run = [], [o[0]]
    for i in range(1, len(o)):
        run.append(o[i])
        if i < len(o) - 1:
            p, q = o[i] - o[i - 1], o[i + 1] - o[i]
            if p @ q < math.cos(math.radians(sharp)) * np.linalg.norm(p) * np.linalg.norm(q):
                runs.append(run)
                run = [o[i]]
    for run in runs + [run]:
        m.grid(np.array([[(r * math.sin(q), y, r * math.cos(q)) for q in a] for r, y in run]) + np.asarray(at, float), material, flip=True)


def pipe(m, at, d, foot, body, metal=TIN, lip=None, sides=8, yaw=0.0, ears=False, mouth=0.72, cut=0.27, open_top=True, slide=False):
    """An organ pipe. The mouth's flats are where a leaning plane cuts the round, which is how a real one looks.
    `foot` is the length below the mouth, `body` above it. `sides` counts the round part behind the flats."""
    lip = lip or metal
    seed = float(dice.uniform())
    r = d / 2
    own = Mesh()
    w = mouth * r # Half the mouth's width
    flat = math.sqrt(r * r - w * w)
    low, up = min(foot * 0.8, d * 1.5), min(body * 0.6, d * 2.0)
    gap = 2 * w * cut

    def ring(y, radius, plane):
        """Points round the back from one edge of the flat to the other."""
        a = math.acos(min(1, plane / radius)) if plane < radius else 0.0
        t = np.linspace(a, 2 * math.pi - a, sides + 1)
        return np.stack([radius * np.sin(t), np.full(sides + 1, y), radius * np.cos(t)], 1), np.stack([np.sin(t), np.zeros(sides + 1), np.cos(t)], 1)

    def sheet(rows):
        p = np.array([q[0] for q in rows])
        n = np.array([q[1] for q in rows])
        k, c = p.shape[:2]
        i, j = np.meshgrid(np.arange(k - 1), np.arange(c - 1), indexing="ij")
        s = (i * c + j).ravel()
        t = np.stack([s, s + c + 1, s + c, s, s + 1, s + c + 1], 1).reshape(-1, 3)
        own.add(metal, p.reshape(-1, 3), t, n.reshape(-1, 3), np.full((k * c, 2), seed))

    def plate(edge): # The flat, as a fan of rows [half width, y, z]
        e = np.array(edge)
        p = np.concatenate([np.stack([-e[:, 0], e[:, 1], e[:, 2]], 1), e])
        c = len(e)
        t = [q for i in range(c - 1) for q in ((i, c + i, c + i + 1), (i, c + i + 1, i + 1))]
        own.add(lip, p, t, None, np.full((len(p), 2), seed))

    tip = r * 0.22
    size = lambda y: tip + (r - tip) * min(1, y / foot) # The foot's cone
    half = lambda radius, plane: math.sqrt(max(0, radius ** 2 - plane ** 2))
    lows = [foot - low, foot - low * 0.45, foot]
    planes = [size(lows[0]), size(lows[1]) * 0.91, flat]
    sheet([ring(0, tip, 9)] + [ring(y, size(y), q) for y, q in zip(lows, planes)])
    plate([(half(size(y), q), y, q) for y, q in zip(lows, planes)])
    ups = [foot + gap, foot + gap + (up - gap) * 0.5, foot + up]
    planes = [flat, r * 0.9, r]
    sheet([ring(foot, r, flat)] + [ring(y, r, q) for y, q in zip(ups, planes)] + [ring(foot + body, r, 9)])
    plate([(half(r, q), y, q) for y, q in zip(ups, planes)])
    # Dark behind the mouth, and down inside the top
    own.add(DARK, [(-w, foot, flat * 0.93), (w, foot, flat * 0.93), (w, foot + gap, flat * 0.6), (-w, foot + gap, flat * 0.6)], [(0, 1, 2), (0, 2, 3)])
    if open_top:
        ends, _ = ring(foot + body - 0.004, r * 0.96, 9)
        own.add(DARK, np.vstack([ends, [[0, foot + body - 0.02, 0]]]), [(i, i + 1, sides + 1) for i in range(sides)], np.tile([0, 1, 0], (sides + 2, 1)))
    if ears:
        for side in (-1, 1):
            own.box((d * 0.035, gap * 1.9, d * 0.2), (side * (w + d * 0.02), foot + gap * 0.5, flat + d * 0.07), lip)
    if slide: # A tuning slide, a sleeve sprung round the top
        own.lathe([[r * 1.0, foot + body - d * 0.9], [r * 1.05, foot + body - d * 0.9], [r * 1.05, foot + body + 0.01]], (0, 0, 0), GILT, 10)
    m.placed(own, at, turn(y=yaw))


def molding(m, path, profile, material=OAK, up=(0, 0, 1), **k):
    m.sweep(path, profile, material, up=up, **k)


# Moldings as [down, out] on a path toward +x whose `up` is +z
CORNICE = [(0.10, 0), (0.10, 0.035), (0.07, 0.045), (0.04, 0.09), (0.0, 0.105), (0.0, 0.13), (-0.03, 0.13), (-0.03, 0.0)]
IMPOST = [(0.16, 0), (0.16, 0.03), (0.12, 0.04), (0.07, 0.085), (0.04, 0.1), (0.04, 0.12), (0.0, 0.12), (0.0, -0.18), (0.03, -0.18)]


def leaf(h, w):
    """A carved leaf with three points, standing on y = 0."""
    right = [(0.14, 0), (0.12, 0.14), (0.42, 0.22), (0.5, 0.42), (0.34, 0.5), (0.2, 0.46), (0.26, 0.7), (0, 1)]
    return Polygon([(x * w, y * h) for x, y in right] + [(-x * w, y * h) for x, y in right[-2::-1]])


def wave(w, h):
    """One breaking wave."""
    return Polygon([(0, 0), (w, 0), (w, h * 0.16), (w * 0.86, h * 0.3), (w * 0.8, h * 0.55), (w * 0.9, h * 0.72), (w * 1.02, h * 0.66), (w * 0.96, h * 0.92), (w * 0.78, h), (w * 0.52, h * 0.86), (w * 0.28, h * 0.48), (0, h * 0.18)])


def boat(m, at, size, lean=0.0, sail=True, material=GILT, hull=OAK):
    """A small fishing boat, side on. Eleven have sails."""
    b = Mesh()
    s = size
    b.slab(Polygon([(-0.5 * s, 0.24 * s), (-0.36 * s, 0.03 * s), (-0.2 * s, 0), (0.24 * s, 0), (0.4 * s, 0.06 * s), (0.56 * s, 0.3 * s), (0.3 * s, 0.2 * s), (-0.2 * s, 0.17 * s)]), 0.2 * s, hull)
    b.box((0.035 * s, 0.85 * s, 0.035 * s), (0.04 * s, 0.55 * s, 0), hull)
    if sail:
        b.slab(Polygon([(0.0, 0.3 * s), (0.0, 0.95 * s), (-0.22 * s, 0.68 * s), (-0.4 * s, 0.32 * s)]), 0.03 * s, material)
        b.slab(Polygon([(0.08 * s, 0.3 * s), (0.42 * s, 0.34 * s), (0.08 * s, 0.86 * s)]), 0.03 * s, material)
    m.placed(b, at, turn(z=lean))


def blind(m, x0, x1, y0, y1, z, count):
    """Paneling cut into pairs of pointed lights with a round over each pair."""
    w = (x1 - x0) / count
    holes = []
    for i in range(count):
        c = x0 + (i + 0.5) * w
        half = (w - 0.13) / 4
        for side in (-1, 1):
            holes.append(opening(half - 0.012, y1 - 0.44, half * 1.35, y0 + 0.13, c + side * half * 1.02, 4))
        holes.append(foil(c, y1 - 0.17, min(half * 0.72, 0.085), 4, 0, 2))
    m.slab(rect(x0, y0, x1, y1).difference(unary_union(holes)), 0.05, OAK, z=z, faces="front")
    m.add(OAK, [(x0, y0, z - 0.02), (x1, y0, z - 0.02), (x1, y1, z - 0.02), (x0, y1, z - 0.02)], [(0, 1, 2), (0, 2, 3)])
    for i in range(count + 1): # Buttresses between them
        c = min(max(x0 + i * w, x0 + 0.03), x1 - 0.03)
        m.box((0.05, y1 - y0, 0.05), (c, (y0 + y1) / 2, z + 0.035), OAK)
        m.box((0.075, 0.3, 0.085), (c, y0 + 0.15, z + 0.04), OAK)
    m.box((x1 - x0, 0.12, 0.09), ((x0 + x1) / 2, y0 + 0.06, z + 0.03), OAK)


def lantern(m, at, h):
    """Saint Maren's lamp."""
    r = h * 0.2
    m.lathe([[r * 1.3, 0], [r * 1.3, h * 0.05], [r * 0.6, h * 0.1], [r * 0.6, h * 0.16], [r * 1.15, h * 0.2], [r * 1.15, h * 0.25], [0, h * 0.25]], at, GILT, 8)
    for i in range(4):
        a = math.pi / 4 + i * math.pi / 2
        m.box((r * 0.16, h * 0.38, r * 0.16), np.add(at, (r * 0.95 * math.sin(a), h * 0.43, r * 0.95 * math.cos(a))), GILT)
    m.lathe([[0, h * 0.26], [r * 0.42, h * 0.33], [r * 0.38, h * 0.42], [0, h * 0.58]], at, FLAME, 8, sharp=180)
    m.lathe([[r * 1.25, h * 0.62], [r * 1.3, h * 0.66], [r * 0.7, h * 0.78], [r * 0.16, h * 0.9], [r * 0.16, h], [0, h]], at, GILT, 8)
    m.add(GILT, [np.add(at, (r * 1.25 * math.sin(k), h * 0.62, r * 1.25 * math.cos(k))) for k in np.arange(8) * math.pi / 4], [(0, i + 1, i) for i in range(1, 7)])


def bell(m, at, h):
    """And her bell, hung in a little arch."""
    m.lathe([[h * 0.24, 0], [h * 0.24, h * 0.06], [h * 0.12, h * 0.1], [0, h * 0.1]], at, GILT, 8)
    for side in (-1, 1):
        m.box((h * 0.05, h * 0.62, h * 0.06), np.add(at, (side * h * 0.24, h * 0.41, 0)), OAK)
    m.slab(Polygon(arch(h * 0.29, h * 0.26, (0, h * 0.7), 4)), h * 0.08, OAK, at=at)
    m.lathe([[h * 0.18, h * 0.22], [h * 0.165, h * 0.27], [h * 0.115, h * 0.38], [h * 0.09, h * 0.56], [h * 0.03, h * 0.64], [0, h * 0.64]], at, GILT, 10)
    m.ball(h * 0.035, np.add(at, (0, h * 0.2, 0)), DARK, 6)
    m.lathe([[h * 0.035, h * 0.9], [h * 0.06, h * 0.96], [0, h * 1.06]], at, GILT, 6)


def tower(m, x, z, r, base, top, pipes, d, finial, scale=1.0, culot=0.85, foot=0.42, sides=8, ears=True):
    """A round tower of pipes. `base` is where they stand, `top` where the carving over them begins."""
    s = scale
    at = (x, 0, z)
    steps = 14 if s > 0.7 else 10
    # The corbel under it, swelling like a bud, with leaves lapping up it
    around(m, [[0.02 * s, base - culot], [0.07 * s, base - culot + 0.04 * s], [0.05 * s, base - culot + 0.09 * s], [r * 0.34, base - culot * 0.72], [r * 0.7, base - culot * 0.45], [r * 0.98, base - 0.2 * s], [r * 1.0, base - 0.15 * s],
               [r * 1.08, base - 0.13 * s], [r * 1.16, base - 0.07 * s], [r * 1.16, base - 0.02 * s], [r * 1.05, base], [0, base]], at, OAK, steps)
    for i in range(5):
        a = -72 + 36 * i
        tilt = 38
        way = turn(y=a) @ turn(x=tilt)
        m.slab(leaf(culot * 0.62, r * 0.62), 0.02 * s, GILT if i % 2 == 0 else OAK, at=(x + r * 0.42 * math.sin(math.radians(a)), base - culot * 0.68, z + r * 0.42 * math.cos(math.radians(a))), basis=way, faces="front")
    # Behind the pipes and at their sides
    m.box((r * 2.02, top - base + 0.3 * s, 0.04), (x, (base + top) / 2 + 0.1 * s, z - 0.03), OAK)
    m.add(DARK, [(x - r * 0.95, base, z), (x + r * 0.95, base, z), (x + r * 0.95, top, z), (x - r * 0.95, top, z)], [(0, 1, 2), (0, 2, 3)])
    for side in (-1, 1):
        m.box((0.05 * s, top - base, 0.09 * s), (x + side * (r * 1.0), (base + top) / 2, z + 0.03 * s), OAK)
    ring = r * 0.99 - d / 2
    n = len(pipes)
    for i, high in enumerate(pipes):
        a = math.radians(-74 + 148 * i / (n - 1))
        pipe(m, (x + ring * math.sin(a), base + 0.01, z + ring * math.cos(a)), d, foot + 0.35 * foot * (1 - abs(2 * i / (n - 1) - 1)), high, lip=GILT, sides=sides, yaw=math.degrees(a), ears=ears)
    # Pierced carving that hides the tops
    drop = 0.36 * s
    wide = math.radians(168) * r
    cells = n * 2 if s > 0.7 else n
    round_ = 2
    scallops = unary_union([Point(-wide / 2 + (i + 0.5) * wide / cells, -drop).buffer(wide / cells * 0.44, round_) for i in range(cells)])
    eyes = unary_union([foil(-wide / 2 + (i + 0.5) * wide / cells, -drop * 0.42, wide / cells * 0.33, 3, math.pi / 2, 1) for i in range(cells)])
    flat = Mesh().slab(rect(-wide / 2, -drop, wide / 2, 0.02).difference(scallops).difference(eyes), 0.018 * s, GILT, faces="both")
    for material, ps in flat.parts.items(): # Bend it round the tower
        for p, normal, uv, t in ps:
            a = p[:, 0] / r
            rr = r * 1.02 + p[:, 2]
            q = np.stack([x + rr * np.sin(a), top + p[:, 1], z + rr * np.cos(a)], 1)
            nn = np.stack([normal[:, 0] * np.cos(a) + normal[:, 2] * np.sin(a), normal[:, 1], normal[:, 2] * np.cos(a) - normal[:, 0] * np.sin(a)], 1)
            m.add(material, q, t, nn, uv)
    # Entablature: a blue frieze with gilt studs between two moldings
    around(m, [[r * 1.0, top - 0.02 * s], [r * 1.12, top], [r * 1.12, top + 0.05 * s], [r * 1.04, top + 0.07 * s]], at, OAK, steps)
    around(m, [[r * 1.04, top + 0.07 * s], [r * 1.04, top + 0.27 * s]], at, COBALT, steps)
    around(m, [[r * 1.04, top + 0.27 * s], [r * 1.1, top + 0.29 * s], [r * 1.24, top + 0.36 * s], [r * 1.24, top + 0.41 * s], [0, top + 0.41 * s]], at, OAK, steps)
    m.box((r * 2.3, 0.43 * s, 0.05), (x, top + 0.195 * s, z - 0.03), OAK)
    for i in range(7):
        a = math.radians(-75 + 25 * i)
        m.ball(0.035 * s, (x + r * 1.05 * math.sin(a), top + 0.17 * s, z + r * 1.05 * math.cos(a)), GILT, 6)
    # A crown of leaves, a small dome and what stands on it
    for i in range(7):
        a = -84 + 28 * i
        m.slab(leaf(0.3 * s, 0.24 * s), 0.025 * s, GILT, at=(x + r * 1.13 * math.sin(math.radians(a)), top + 0.4 * s, z + r * 1.13 * math.cos(math.radians(a))), basis=turn(y=a) @ turn(x=8))
    m.lathe([[r * 0.95, top + 0.41 * s], [r * 0.9, top + 0.52 * s], [r * 0.6, top + 0.68 * s], [r * 0.32, top + 0.76 * s], [r * 0.3, top + 0.84 * s], [r * 0.36, top + 0.86 * s], [0, top + 0.88 * s]], at, OAK, 10)
    finial(m, (x, top + 0.87 * s, z), 0.62 * s)


def flats(m, depth, line, edge, sizes, base, gap=0.012, shade=0.2, sides=8):
    """Pipes side by side along x, their feet on `base` and their tops following `line` under the carving."""
    total = sum(sizes) + gap * (len(sizes) - 1)
    x = -total / 2
    scale = (2 * edge) / total
    middle = (len(sizes) - 1) / 2
    for i, d in enumerate(sizes):
        c = (x + d / 2) * scale
        x += d + gap
        foot = 0.2 + 0.16 * abs(((abs(i - middle) / middle) * 2) % 1 * 2 - 1)
        pipe(m, (c, base + 0.005, depth(c)), d * scale * 0.97, foot, line(c) - shade * 0.45 - base - foot, lip=GILT if i % 2 == 0 else None, sides=sides)


def carving(m, depth, line, edge, count, drop, material=GILT, corners=3):
    """The pierced strip under the crest, bent along the front."""
    w = 2 * edge / count
    for i in range(count):
        c = -edge + (i + 0.5) * w
        cell = unary_union([Point(-w / 4, -drop).buffer(w * 0.2, corners), Point(w / 4, -drop).buffer(w * 0.2, corners), foil(0, -drop * 0.42, min(w * 0.26, drop * 0.3), 4, 0, 1)])
        shape = rect(-w / 2, -drop, w / 2, 0.03).difference(cell)
        own = Mesh().slab(shape, 0.016, material, faces="both")
        for ps in own.parts.values():
            for p, normal, uv, t in ps:
                u = c + p[:, 0]
                q = np.stack([u, np.array([line(a) for a in u]) + p[:, 1], np.array([depth(a) for a in u]) + p[:, 2]], 1)
                m.add(material, q, t, None if abs(depth(c + w / 2) - depth(c - w / 2)) > 0.01 else normal, uv)


def case():
    m = Mesh()
    side_x, side_r = 2.45, 0.37 # The towers
    edge = side_x - side_r - 0.05
    bow = 0.62
    depth = lambda u: 0.04 + 0.30 * math.cos(math.pi / 2 * u / bow) if abs(u) < bow else 0.04
    base = 1.32
    # Below: paneling the whole width, with the bow's own front
    for a, c in ((-2.98, -bow), (bow, 2.98)):
        blind(m, a, c, 0, base - 0.12, 0.0, 6)
    ends = np.linspace(-bow, bow, 7)
    for a, c in zip(ends, ends[1:]):
        p, q = np.array([a, 0, depth(a)]), np.array([c, 0, depth(c)])
        m.add(OAK, [p, q, q + [0, base - 0.12, 0], p + [0, base - 0.12, 0]], [(0, 1, 2), (0, 2, 3)])
        m.box((0.045, base - 0.12, 0.045), p + [0, (base - 0.12) / 2, 0.005], OAK)
        long = np.linalg.norm(q - p)
        way = turn(y=-math.degrees(math.atan2((q - p)[2], (q - p)[0])))
        m.slab(rect(-long / 2, 0, long / 2, base - 0.14).difference(opening(long / 2 - 0.045, base - 0.42, 0.14, 0.16, 0, 3)), 0.03, OAK, at=(p + q) / 2 + way @ np.array([0, 0, 0.012]), basis=way, faces="front")
    along = [-2.98, -side_x, *np.linspace(-edge, -bow, 5), *np.linspace(-bow, bow, 13)[1:-1], *np.linspace(bow, edge, 5), side_x, 2.98]
    front = np.array([(u, 0, depth(u)) for u in along])
    molding(m, front + [0, base, 0.02], IMPOST)
    # A rope under the impost: strands laid over each other
    long = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(front, axis=0), axis=1))])
    for s in np.arange(0.03, long[-1], 0.1):
        p = np.array([np.interp(s, long, front[:, k]) for k in range(3)])
        q = np.array([np.interp(s + 0.02, long, front[:, k]) for k in range(3)])
        way = turn(y=-math.degrees(math.atan2((q - p)[2], (q - p)[0]))) @ turn(z=38)
        m.lathe([[0, -0.066], [0.021, -0.03], [0.021, 0.03], [0, 0.066]], p + [0, base - 0.155, 0.055], GILT, 4, basis=way @ turn(z=90), sharp=10)
    # The flats and the bow, dipping under the rose
    sizes = [0.135, 0.128, 0.122, 0.116, 0.11, 0.105, 0.1, 0.096, 0.092, 0.09, 0.088, 0.09, 0.094, 0.1, 0.108]
    flats(m, lambda u: depth(u) - 0.05, crest, edge, sizes + [0.115] + sizes[::-1], base)
    carving(m, lambda u: depth(u) + 0.035, lambda u: crest(u) - 0.02, edge, 20, 0.2)
    us = np.concatenate([np.linspace(-edge, -bow, 9), np.linspace(-bow, bow, 11)[1:-1], np.linspace(bow, edge, 9)])
    top = np.array([(u, crest(u) + 0.03, depth(u) + 0.02) for u in us])
    molding(m, top, CORNICE)
    # Boards from the crest back, and down behind
    back = np.array([(u, crest(u) + 0.03, -0.55) for u in us])
    m.grid(np.array([top + [0, 0.03, 0], back]), OAK, flip=True)
    m.grid(np.array([back, [(u, base - 0.2, -0.55) for u in us]]), OAK, flip=True)
    m.grid(np.array([[(u, base, depth(u) - 0.14) for u in us], [(u, crest(u), depth(u) - 0.14) for u in us]]), DARK, flip=True)
    # Waves run along the crest toward the middle, and eleven boats ride them home
    for i in range(24):
        u = -edge + (i + 0.5) * 2 * edge / 24
        slope = math.degrees(math.atan2(crest(u + 0.05) - crest(u - 0.05), 0.1))
        own = Mesh().slab(wave(0.175, 0.1), 0.03, OAK, faces="front")
        m.placed(own, (u - math.copysign(0.085, -u), crest(u) + 0.055, depth(u) + 0.1), turn(z=slope) @ np.diag([-1.0 if u > 0 else 1.0, 1, 1]))
    for i in range(11):
        u = (i - 5) * 0.36
        slope = math.degrees(math.atan2(crest(u + 0.05) - crest(u - 0.05), 0.1))
        boat(m, (u, crest(u) + 0.09, depth(u) + 0.03), 0.2, slope * 0.6 + (5 if i % 2 else -4))
    for side, finial in ((-1, bell), (1, lantern)):
        tower(m, side * side_x, 0.0, side_r, 2.28, 6.72, [3.55, 3.85, 4.0, 3.85, 3.55], 0.2, finial, sides=10)
        # The case behind the tower, plain
        m.box((side_r * 2 + 0.1, 5.0, 0.02), (side * side_x, 4.5, -0.5), OAK)
        for q in (-1, 1):
            m.box((0.03, 5.4, 0.5), (side * side_x + q * (side_r + 0.03), 4.3, -0.27), OAK)
        m.box((1.0, 1.1, 0.05), (side * 2.5, base + 0.5, -0.05), OAK)
        m.box((0.16, base + 0.7, 0.05), (side * 2.94, (base + 0.7) / 2, -0.01), OAK)
        m.box((side_r * 2 + 0.1, 0.03, 0.5), (side * side_x, 7.0, -0.27), OAK)
    return m


def chair():
    """The little organ on the loft's front. Its middle stays below the parapet's top, so the organist sees over it.
    z = 0 is the parapet's outer face."""
    m = Mesh()
    base, half, r = 0.1, 1.55, 0.2
    towers = [(-1.33, 1.42), (1.33, 1.42)]
    line = lambda u: 1.0 + 0.42 * (abs(u) / 1.1) ** 2.2
    depth = lambda u: 0.36
    edge = 1.33 - r - 0.03
    m.box((half * 2 - 0.1, 0.34, 0.34), (0, base - 0.17, 0.17), OAK)
    us = np.linspace(-edge, edge, 9)
    m.grid(np.array([[(u, base, 0.22) for u in us], [(u, line(u), 0.22) for u in us]]), DARK, flip=True)
    for side in (-1, 1):
        m.box((0.03, 1.45, 0.36), (side * (half - 0.02), 0.78, 0.17), OAK)
        m.box((r * 2.2, 1.5, 0.03), (side * 1.33, 0.85, 0.005), OAK) # Seen from the loft, over the parapet
        m.slab(leaf(0.3, 0.22), 0.02, GILT, at=(side * 1.33, 1.22, -0.015))
    # Panels under the pipes, a corbeled foot below them
    m.slab(rect(-edge, base - 0.34, edge, base - 0.03).difference(unary_union([foil(x, base - 0.18, 0.1, 4, 0, 2) for x in np.linspace(-0.9, 0.9, 7)])), 0.03, OAK, z=0.355, faces="front")
    m.add(COBALT, [(-edge, base - 0.34, 0.345), (edge, base - 0.34, 0.345), (edge, base, 0.345), (-edge, base, 0.345)], [(0, 1, 2), (0, 2, 3)])
    path = np.array([(-half, 0, 0.36), (half, 0, 0.36)])
    molding(m, path + [0, base, 0], [(q[0] * 0.6, q[1] * 0.6) for q in IMPOST[:-2]] + [(0.0, 0)])
    molding(m, path + [0, base - 0.32, 0], [(0.05, -0.05), (0.05, 0.05), (0.0, 0.06), (0.0, 0)])
    # Under it a hollow foot, scalloped and hung with drops, that dies into the stone
    rows = []
    for k in range(6):
        f = k / 5
        rows.append([(u * (1 - 0.1 * f), base - 0.36 - 0.36 * f, 0.36 * (1 - f) ** 1.6 + 0.02 + 0.03 * (1 - f) * abs(math.sin(math.pi * (u + half) / (2 * half) * 9))) for u in np.linspace(-half + 0.03, half - 0.03, 55)])
    m.grid(np.array(rows), OAK)
    for i in range(10):
        m.lathe([[0, -0.07], [0.022, -0.04], [0.028, -0.01], [0.012, 0.02], [0.016, 0.03], [0, 0.03]], ((-half + 0.03 + i * (2 * half - 0.06) / 9) * 0.985, base - 0.4, 0.33), GILT, 6)
    sizes = [0.078, 0.074, 0.07, 0.067, 0.064, 0.061, 0.058, 0.055, 0.053, 0.051, 0.05, 0.05]
    flats(m, lambda u: depth(u) - 0.045, line, edge, sizes + sizes[::-1], base, 0.008, 0.12, 6)
    carving(m, lambda u: depth(u) + 0.015, lambda u: line(u) - 0.01, edge, 9, 0.12, corners=2)
    us = np.linspace(-edge, edge, 17)
    top = np.array([(u, line(u) + 0.02, depth(u)) for u in us])
    molding(m, top, [(q[0] * 0.55, q[1] * 0.55) for q in CORNICE])
    m.grid(np.array([top, top * [1, 1, 0]]), OAK, flip=True)
    m.grid(np.array([top * [1, 1, 0], [(u, 0.9, 0) for u in us]]), OAK, flip=True)
    for i, (x, high) in enumerate(towers):
        tower(m, x, 0.18, r, base + 0.04, high, [0.95, 1.05, 1.12, 1.05, 0.95], 0.105, lantern if i else bell, 0.5, 0.5, 0.2, 6, False)
    for x in (-0.75, 0, 0.75):
        m.slab(leaf(0.24, 0.3), 0.025, GILT, at=(x, base - 0.6, 0.05), basis=turn(x=52), faces="front")
    boat(m, (0, line(0) + 0.06, 0.33), 0.2, -5, sail=False) # The twelfth
    return m


def unit_mouth(metal="cathedral_pipes_metal", sides=8):
    """The foot and mouth of a pipe 1 m across, with its mouth at y = 0, for a MultiMesh."""
    m = Mesh()
    pipe(m, (0, -3.0, 0), 1.0, 3.0, 2.2, metal, sides=sides, open_top=False)
    return m


def unit_tube(metal="cathedral_pipes_metal", sides=9):
    """The rest of it, 1 m long, open at the top."""
    m = Mesh()
    m.lathe([[0.5, 0], [0.5, 1]], (0, 0, 0), metal, sides)
    m.lathe([[0.48, 0.998], [0, 0.985]], (0, 0, 0), DARK, sides)
    return m


def unit_wood():
    """A square pipe 1 m wide from its mouth up, 1 m long, and a stopper with a handle."""
    m = Mesh()
    m.box((1, 1, 1.25), (0, 0.5, 0), "cathedral_pipes_deal")
    return m


def unit_wood_mouth():
    m = Mesh()
    m.box((1, 1.2, 1.25), (0, -0.9, 0), "cathedral_pipes_deal")
    m.box((1.0, 1.1, 0.22), (0, -0.62, 0.72), OAK_PLAIN) # The cap
    m.box((0.98, 0.3, 1.0), (0, -0.15, -0.12), "cathedral_pipes_deal")
    m.box((0.76, 0.3, 0.3), (0, -0.15, 0.36), DARK)
    for side in (-1, 1):
        m.box((0.12, 0.3, 1.25), (side * 0.44, -0.15, 0), "cathedral_pipes_deal")
    m.slab(Polygon([(-0.4, 0), (0.4, 0), (0.4, 0.9), (0, 1.15), (-0.4, 0.9)]), 0.02, OAK_PLAIN, z=0.63)
    m.lathe([[0.1, -2.9], [0.2, -2.2], [0.24, -1.5]], (0, 0, 0), OAK_PLAIN, 8)
    return m


def unit_stopper():
    m = Mesh()
    m.box((0.98, 0.16, 1.2), (0, 0.06, 0), OAK_PLAIN)
    m.lathe([[0.12, 0.1], [0.12, 0.5], [0.2, 0.62], [0.2, 0.75], [0, 0.85]], (0, 0, 0), OAK_PLAIN, 8)
    return m


def unit_reed():
    """A trumpet's boot below y = 0 and its cone above, 1 m long and 1 m across at the top."""
    m = Mesh()
    m.lathe([[0.1, -0.24], [0.32, -0.2], [0.32, 0], [0.12, 0.02]], (0, 0, 0), "cathedral_pipes_metal", 10)
    m.lathe([[0.1, 0.0], [0.5, 1.0]], (0, 0, 0), "cathedral_pipes_metal", 10)
    m.lathe([[0.48, 0.998], [0, 0.95]], (0, 0, 0), DARK, 10)
    return m


OAK_PLAIN = "cathedral_oak_loose"

if __name__ == "__main__":
    FOLDER = "cathedral_pipes"
    whole = case()
    small = chair()
    print({q: sum(len(p[3]) for p in ps) for q, ps in whole.parts.items()}, {q: sum(len(p[3]) for p in ps) for q, ps in small.parts.items()})
    write("case", {"case": whole}, folder=FOLDER)
    write("chair", {"chair": small}, folder=FOLDER)
    single, spotted = Mesh(), Mesh() # For looking at closely: 15 cm across, its mouth 0.3 m up, and cut low
    pipe(single, (0, 0, 0), 0.15, 0.3, 0.95, sides=20, cut=0.14, ears=True)
    pipe(spotted, (0, 0, 0), 0.15, 0.3, 0.95, "cathedral_pipes_spotted", sides=20, cut=0.14, ears=True)
    write("parts", {"mouth": unit_mouth(), "tube": unit_tube(), "mouth_spotted": unit_mouth("cathedral_pipes_spotted"), "tube_spotted": unit_tube("cathedral_pipes_spotted"), "pipe_spotted": spotted, "wood": unit_wood(), "wood_mouth": unit_wood_mouth(), "stopper": unit_stopper(), "reed": unit_reed(), "pipe": single}, bake=0, folder=FOLDER, lods=False)
