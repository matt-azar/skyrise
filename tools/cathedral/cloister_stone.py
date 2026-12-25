#!/usr/bin/env python3
"""Cuts the stonework of the cloister and the chapter house, on level 76.

  python3 tools/cathedral/cloister_stone.py      Writes art/models/cathedral/cloister_<part>.glb

The sizes come from tools/floors/cathedral_cloister.py. The cloister's parts have their origin at the
floor's own origin, less CLOISTER; the chapter house's at its pillar.
"""
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent / "floors")]
import cathedral_cloister as plan
from mesh import *

ASHLAR, CARVED = "cathedral_ashlar", "cathedral_carved"
OAK, LEAD, BOARDS, PLASTER = "cathedral_oak", "cathedral_lead", "cathedral_boards", "cathedral_plaster"
ROLL = [(-0.05, -0.03), (-0.05, 0.03), (-0.025, 0.055), (0, 0.065), (0.025, 0.055), (0.05, 0.03), (0.05, -0.03)]
RIB = [(-0.07, -0.05), (-0.07, 0.02), (-0.04, 0.05), (-0.03, 0.09), (0, 0.11), (0.03, 0.09), (0.04, 0.05), (0.07, 0.02), (0.07, -0.05)]


def column(m, x, z, low, high, r=0.05, sides=10):
    """A little column with a base and a leafy bell of a capital."""
    m.lathe([[r * 1.9, low], [r * 1.9, low + 0.05], [r * 1.5, low + 0.075], [r * 1.65, low + 0.1], [r, low + 0.13], [r, high - 0.2], [r * 1.3, high - 0.19], [r * 1.3, high - 0.17], [r * 1.05, high - 0.16], [r * 1.25, high - 0.08], [r * 1.9, high - 0.05]], (x, 0, z), CARVED, sides)


def trefoil(half, spring, rise):
    """The hole inside an arch of this size, with three lobes."""
    inner = half * 0.93
    lobes = [Point(s * inner * 0.45, spring + rise * 0.1).buffer(inner * 0.55, 6) for s in (-1, 1)]
    return unary_union([rect(-inner, 0, inner, spring + 0.02), *lobes, opening(inner * 0.52, spring + rise * 0.42, rise * 0.5, spring)])


def arcade(m, a, c, bays, ways):
    """A row of arches on a low wall from a to c, [x, z]. `ways` are the bays one can walk through."""
    a, c = np.array(a, float), np.array(c, float)
    long = np.linalg.norm(c - a)
    along = (c - a) / long
    basis = np.array([[along[0], 0, -along[1]], [0, 1, 0], [along[1], 0, along[0]]])
    each, own = long / bays, Mesh()
    low, spring, top = plan.LOW, 1.85, 2.93
    rise = 0.78
    half = each / 2 - 0.115
    middle = [(i + 0.5) * each for i in range(bays)]
    face = rect(0, spring - 0.02, long, top)
    head, web = face, rect(0.12, spring - 0.02, long - 0.12, top - 0.04)
    for at in middle:
        arch_ = opening(half, spring, rise, spring - 0.1, at)
        head = head.difference(arch_)
        hole = trefoil(half, spring, rise)
        web = web.difference(Polygon([(p[0] + at, p[1]) for p in hole.exterior.coords]))
        ring = [(at + x, y + spring, 0.13) for x, y in arch(half + 0.045, rise + 0.05, steps=7)]
        for side in (1, -1):
            path = [(x, y, z * side) for x, y, z in ring]
            own.sweep(path if side > 0 else path[::-1], [(-0.045, 0), (-0.045, 0.02), (0, 0.045), (0.045, 0.02), (0.045, 0)], CARVED, up=(0, 0, side))
    own.slab(head, 0.26, ASHLAR, edge=CARVED)
    own.slab(web, 0.07, CARVED)
    # Two eyes of a quatrefoil would be too much here, so there is one band of waves under the eaves.
    own.sweep([(0, top, 0), (long, top, 0)], [(-0.19, 0), (-0.19, 0.05), (-0.15, 0.09), (0.15, 0.09), (0.19, 0.05), (0.19, 0)], CARVED)
    for i in range(bays):
        if i in ways:
            continue
        x0, x1 = i * each, (i + 1) * each
        own.box((x1 - x0, low - 0.09, 0.26), ((x0 + x1) / 2, (low - 0.09) / 2, 0), ASHLAR)
        own.sweep([(x0, low - 0.09, 0), (x1, low - 0.09, 0)], [(-0.18, 0), (-0.18, 0.05), (-0.15, 0.09), (0.15, 0.09), (0.18, 0.05), (0.18, 0)], CARVED, caps=True)
    for i in range(bays + 1):
        x = i * each
        if i in (0, bays):
            continue
        beside = i in ways or i - 1 in ways
        if beside: # A pier down to the ground at each side of a way through.
            own.box((0.27, low, 0.34), (x, low / 2, 0), CARVED)
        own.box((0.25, 0.05, 0.31), (x, low + 0.02, 0), CARVED)
        for side in (-1, 1):
            column(own, x, side * 0.085, low + 0.03, spring - 0.03)
        own.box((0.27, 0.06, 0.32), (x, spring - 0.02, 0), CARVED)
    m.placed(own, (a[0], 0, a[1]), basis)


def corner(m, x, z):
    """Four columns in a bundle where two arcades meet."""
    m.lathe([[0.27, 0], [0.27, plan.LOW - 0.05], [0.24, plan.LOW + 0.03], [0, plan.LOW + 0.03]], (x, 0, z), CARVED, 8, turned=22.5)
    for i in range(4):
        column(m, x + 0.095 * (1 if i % 2 else -1), z + 0.095 * (1 if i > 1 else -1), plan.LOW + 0.03, 1.82)
    m.lathe([[0, 1.8], [0.2, 1.8], [0.26, 1.84], [0.26, 1.89], [0, 1.89]], (x, 0, z), CARVED, 8, turned=22.5)
    m.box((0.28, 1.12, 0.28), (x, 2.42, z), ASHLAR)


def walks():
    m = Mesh()
    w, e, n, s_ = plan.GARTH
    bays_long, bays_short = plan.BAYS
    arcade(m, (w, n), (w, s_), bays_long, plan.WAYS["west"])
    arcade(m, (e, n), (e, s_), bays_long, plan.WAYS["east"])
    arcade(m, (w, n), (e, n), bays_short, plan.WAYS["north"])
    arcade(m, (w, s_), (e, s_), bays_short, plan.WAYS["south"])
    for x in (w, e):
        for z in (n, s_):
            corner(m, x, z)
    return m


def roof():
    """A roof leaning on the four walls: oak below, lead above."""
    m = Mesh()
    w, e, n, s_ = plan.GARTH
    low, high, eave = 3.06, 4.52, 0.2
    inner = [(w + eave, n + eave), (e - eave, n + eave), (e - eave, s_ - eave), (w + eave, s_ - eave)] # The garden's sky
    W, E, N, S = plan.FACES
    outer = [(W, N), (E, N), (E, S), (W, S)]
    at = lambda q, y: np.array([q[0], y, q[1]])
    for i in range(4):
        j = (i + 1) % 4
        a, b, c, d = at(inner[i], low), at(inner[j], low), at(outer[j], high), at(outer[i], high)
        normal = np.cross(b - a, d - a)
        normal = normal / np.linalg.norm(normal) * (1 if normal[1] > 0 else -1)
        for lift, mat, up in ((0.1, LEAD, True), (0.0, BOARDS, False)):
            p = [q + normal * lift for q in (a, b, c, d)]
            t = np.array([(0, 1, 2), (0, 2, 3)])
            f = np.cross(p[1] - p[0], p[2] - p[0])
            if (f @ normal > 0) != up:
                t = t[:, ::-1]
            m.add(mat, p, t)
        p = [a, b, b + normal * 0.1, a + normal * 0.1]
        middle = (a + c) / 2
        f = np.cross(p[1] - p[0], p[2] - p[0])
        t = np.array([(0, 1, 2), (0, 2, 3)])
        m.add(LEAD, p, t if f @ (a - middle) > 0 else t[:, ::-1])
        # A gutter board, rafters below, and rolls in the lead above.
        m.sweep([a - normal * 0.02, b - normal * 0.02], [(-0.05, -0.07), (-0.05, 0.05), (0.05, 0.05), (0.05, -0.07)], OAK, up=normal)
        long = np.linalg.norm(b - a)
        ways = (b - a) / long
        slope = (d - a) - ways * ((d - a) @ ways)
        reach, reach2 = (d - a) @ ways, (c - b) @ ways
        count = int((long + abs(reach) + abs(reach2)) / 0.62)
        for k in range(count + 1):
            x = reach + (long + reach2 - reach) * k / count
            # Where this rafter meets the hip, if it starts beside the garden's edge.
            start = max(0.0, x / reach if reach and x < 0 else 0.0, (x - long) / reach2 if reach2 and x > long else 0.0)
            if start > 0.93:
                continue
            foot, head = a + ways * x + slope * start, a + ways * x + slope
            m.sweep([foot - normal * 0.05, head - normal * 0.05], [(-0.035, -0.06), (-0.035, 0.05), (0.035, 0.05), (0.035, -0.06)], OAK, up=normal, caps=False)
            if k % 2 == 0:
                m.sweep([foot + normal * 0.1, head + normal * 0.1], [(-0.022, -0.01), (-0.018, 0.02), (0.018, 0.02), (0.022, -0.01)], LEAD, up=normal)
        out = (a - d) # Hips
        m.sweep([a - [0, 0.06, 0], d - [0, 0.06, 0]], [(-0.05, -0.08), (-0.05, 0.06), (0.05, 0.06), (0.05, -0.08)], OAK)
        m.sweep([a + [0, 0.11, 0], d + [0, 0.11, 0]], ROLL, LEAD)
        m.sweep([d - [0, 0.1, 0], c - [0, 0.1, 0]], [(-0.07, -0.08), (-0.07, 0.08), (0.07, 0.08), (0.07, -0.08)], OAK) # Wall plate
    return m


def stalls(count, plain=False):
    """Stone seats along a wall, under blind arches unless `plain`. The wall is at z = 0 and they face +z."""
    m = Mesh()
    p = plan.SEAT
    long = count * p
    top, low, spring, rise, half, deep = 3.42, 1.17, 2.42, 0.6, 0.31, 0.11
    m.slab(rect(-long / 2, 0, long / 2, 0.40), plan.SEAT_DEEP - 0.04, ASHLAR, z=(plan.SEAT_DEEP - 0.04) / 2)
    m.sweep([(-long / 2, 0.40, plan.SEAT_DEEP / 2), (long / 2, 0.40, plan.SEAT_DEEP / 2)], [(-plan.SEAT_DEEP / 2, 0), (-plan.SEAT_DEEP / 2, 0.06), (plan.SEAT_DEEP / 2 - 0.02, 0.06), (plan.SEAT_DEEP / 2 + 0.01, 0.04), (plan.SEAT_DEEP / 2 + 0.01, 0.015), (plan.SEAT_DEEP / 2 - 0.02, 0)], CARVED, caps=True)
    if plain: # Against the oak screen
        for i in range(count + 1):
            arm = Polygon([(0, 0.46), (0.36, 0.46), (0.38, 0.5), (0.36, 0.56), (0.31, 0.58), (0.29, 0.66), (0.23, 0.69), (0, 0.7)])
            m.slab(arm, 0.07, CARVED, at=((i - count / 2) * p, 0, 0), basis=np.array([[0, 0, 1], [0, 1, 0], [1, 0, 0]], float))
        return m
    face = rect(-long / 2, low, long / 2, top)
    middles = [(i - (count - 1) / 2) * p for i in range(count)]
    web = rect(-long / 2, spring - 0.1, long / 2, top - 0.1)
    for x in middles:
        face = face.difference(opening(half, spring, rise, low - 0.1, x))
        web = web.difference(Polygon([(q[0] + x, q[1]) for q in trefoil(half, spring, rise).exterior.coords]))
        path = [(x + half + 0.03, low + 0.1, deep)] + [(x + a, spring + b, deep) for a, b in arch(half + 0.03, rise + 0.04, steps=6)] + [(x - half - 0.03, low + 0.1, deep)]
        m.sweep(path[1:-1], [(-0.03, 0), (-0.03, 0.015), (0, 0.035), (0.03, 0.015), (0.03, 0)], CARVED, up=(0, 0, 1))
    m.slab(face, deep, ASHLAR, z=deep / 2, edge=CARVED, faces="front")
    m.slab(web, 0.04, CARVED, z=0.05)
    m.slab(rect(-long / 2, 0.46, long / 2, low), 0.06, ASHLAR, z=0.03, faces="front")
    m.sweep([(-long / 2, low - 0.02, 0), (long / 2, low - 0.02, 0)], [(0, 0.05), (0.15, 0.05), (0.18, 0.03), (0.17, 0), (0.12, -0.05), (0, -0.05)], CARVED, caps=True)
    m.sweep([(-long / 2, top, 0), (long / 2, top, 0)], [(0, 0.12), (0.18, 0.12), (0.2, 0.09), (0.19, 0.06), (0.13, 0.02), (0.12, -0.02), (0, -0.02)], CARVED, caps=True)
    for i in range(count + 1):
        x = (i - count / 2) * p
        column(m, x, deep + 0.045, low + 0.03, spring + 0.02, 0.032, 8)
        # An arm between the places, low enough to lean on, and a small leaf where the arches meet.
        arm = Polygon([(0, 0.46), (0.36, 0.46), (0.38, 0.5), (0.36, 0.56), (0.31, 0.58), (0.29, 0.66), (0.23, 0.69), (0.1, 0.7), (0.06, 0.8), (0.06, 1.12), (0, 1.12)])
        m.slab(arm, 0.07, CARVED, at=(x, 0, 0), basis=np.array([[0, 0, 1], [0, 1, 0], [1, 0, 0]], float))
        for turn_ in (-0.7, 0, 0.7):
            m.ball((0.028, 0.055, 0.022), (x + math.sin(turn_) * 0.05, 3.0 + math.cos(turn_) * 0.05, deep + 0.01), CARVED, 8)
        m.ball(0.022, (x, 2.98, deep + 0.022), CARVED, 8)
    return m


def names():
    """The enamel plate over each seat. Its picture is painted by cloister_art.py, one row of eight after another."""
    m = Mesh()
    for i, (x, z, yaw) in enumerate(plan.places()):
        a = math.radians(yaw)
        side, out = np.array([math.cos(a), 0, -math.sin(a)]), np.array([math.sin(a), 0, math.cos(a)])
        at = np.array([x, 1.035, z]) - out * (plan.SEAT_DEEP / 2 - 0.068)
        w, h = 0.27, 0.0675
        u, v = i % 5 / 5, i // 5 / 8
        q = [at - side * w - [0, h, 0], at + side * w - [0, h, 0], at + side * w + [0, h, 0], at - side * w + [0, h, 0]]
        m.add("cathedral_cloister_names", q, [(0, 1, 2), (0, 2, 3)], [out] * 4, [(u, v + 1 / 8), (u + 0.2, v + 1 / 8), (u + 0.2, v), (u, v)])
        m.slab(rect(-w - 0.008, -h - 0.008, w + 0.008, h + 0.008), 0.006, "cathedral_iron", at=at - out * 0.004, basis=np.column_stack([side, [0, 1, 0], out]))
    return m


def vault():
    """One pillar that opens like a palm, up to the ceiling."""
    m = Mesh()
    top, foot, r0, R = 4.77, 2.35, 0.27, plan.FAN
    m.lathe([[0.62, 0], [0.62, 0.1], [0.56, 0.14], [0.56, 0.24], [0.5, 0.28]], (0, 0, 0), CARVED, 8, turned=22.5)
    m.lathe([[0.5, 0.28], [0.42, 0.32], [0.34, 0.36], [0.36, 0.41], [0.27, 0.45], [0.2, 0.48], [0.2, 2.1]], (0, 0, 0), ASHLAR, 16)
    for i in range(8):
        a = i * math.pi / 4
        m.lathe([[0.07, 0.4], [0.055, 0.47], [0.045, 0.52], [0.045, 2.05], [0.06, 2.07], [0.045, 2.1], [0.075, 2.22]], (0.235 * math.sin(a), 0, 0.235 * math.cos(a)), CARVED, 9)
    m.lathe([[0.2, 2.05], [0.24, 2.12], [0.34, 2.22], [0.36, 2.26], [0.36, 2.32], [0.3, foot], [0, foot]], (0, 0, 0), CARVED, 16)
    k = 13
    curve = [(R - (R - r0) * math.cos(t), foot + (top - foot) * math.sin(t)) for t in np.linspace(0, math.pi / 2, k)]
    # Between ribs the web is a little hollow, which the light finds.
    ribs, per = 16, 4
    rows = []
    for r, y in curve:
        row = []
        for s_ in range(ribs * per):
            a = 2 * math.pi * s_ / (ribs * per)
            hollow = 0.055 * math.sin(math.pi * (s_ % per) / per) * min(1, r / 1.2)
            row.append((r * math.sin(a), y + hollow, r * math.cos(a)))
        rows.append(row)
    m.grid(rows, PLASTER, closed=True, flip=True)
    for i in range(ribs):
        a = 2 * math.pi * i / ribs
        path = [(r * math.sin(a), y - 0.01, r * math.cos(a)) for r, y in curve]
        # Out is down and away from the web.
        ups = []
        for j in range(k):
            t = np.linspace(0, math.pi / 2, k)[j]
            ups.append((math.cos(t) * math.sin(a), -math.sin(t), math.cos(t) * math.cos(a)))
        big = i % 2 == 0
        m.sweep(path, [(q[0] * (1 if big else 0.7), q[1] * (1 if big else 0.75)) for q in RIB], CARVED, up=np.array(ups))
    for radius, size in ((plan.FAN, 1.0), (2.35, 0.7)): # Rings that tie the ribs
        y = next(y for (r, y) in reversed(curve) if r <= radius + 1e-6) if radius == plan.FAN else foot + (top - foot) * math.sin(math.acos((R - radius) / (R - r0)))
        ring = [(radius * math.sin(q), y - 0.02, radius * math.cos(q)) for q in np.linspace(0, 2 * math.pi, 49)[:-1]]
        m.sweep(ring, [(q[0] * size, q[1] * size) for q in RIB], CARVED, up=(0, -1, 0), closed=True)
    for i in range(ribs): # Bosses where they cross: a lamp, a bell, a boat would be lost up there, so leaves.
        a = 2 * math.pi * i / ribs
        if i % 2 == 0:
            for q in range(5):
                b = 2 * math.pi * q / 5
                m.ball((0.075, 0.035, 0.075), (R * math.sin(a) + 0.075 * math.cos(b), top - 0.13, R * math.cos(a) + 0.075 * math.sin(b)), CARVED, 8)
            m.ball(0.05, (R * math.sin(a), top - 0.16, R * math.cos(a)), CARVED, 8)
    # Outside the ring, ribs run on along the ceiling to the walls.
    x0, x1, z0, z1 = [q - o for q, o in zip(plan.CHAPTER, (plan.PILLAR[0], plan.PILLAR[0], plan.PILLAR[1], plan.PILLAR[1]))]
    for i in range(32):
        a = 2 * math.pi * i / 32
        way = np.array([math.sin(a), math.cos(a)])
        far = min([q / way[0] for q in (x0, x1) if q * way[0] > 1e-6] + [q / way[1] for q in (z0, z1) if q * way[1] > 1e-6])
        if far > R + 0.12:
            m.sweep([(way[0] * R, 4.77, way[1] * R), (way[0] * far, 4.77, way[1] * far)], [(q[0] * 0.75, q[1] * 0.75) for q in RIB], CARVED, up=(0, -1, 0))
    for (ax, az), (bx, bz) in zip([(x0, z0), (x1, z0), (x1, z1), (x0, z1)], [(x1, z0), (x1, z1), (x0, z1), (x0, z0)]):
        m.sweep([(ax, 4.76, az), (bx, 4.76, bz)], [(-0.1, -0.05), (-0.1, 0.07), (0, 0.13), (0.1, 0.07), (0.1, -0.05)], CARVED, up=(0, -1, 0))
    return m


def screen():
    """The oak screen between the chapter house and the sacristy, along z. Its way through is in the middle of the hole."""
    m = Mesh()
    z0, z1 = plan.CHAPTER[2], plan.CHAPTER[3]
    a, c = plan.SCREEN_WAY
    along = np.array([[0, 0, -1], [0, 1, 0], [1, 0, 0]], float) # x of the drawing runs along +z
    top = 3.0
    def side(from_, to):
        long = to - from_
        n = round(long / 0.5)
        each = long / n
        own = Mesh()
        own.slab(rect(0, 0, long, 1.18), 0.05, OAK)
        for i in range(n): # Linen-fold would be lost in the dark, so plain arched panels.
            own.slab(opening(each / 2 - 0.07, 0.72, 0.24, 0.16, (i + 0.5) * each), 0.075, OAK)
        lights = rect(0, 1.24, long, top - 0.12)
        for i in range(n):
            at = (i + 0.5) * each
            hole = trefoil(each / 2 - 0.03, 2.15, 0.36)
            lights = lights.difference(Polygon([(q[0] + at, max(q[1], 1.24)) for q in hole.exterior.coords]))
            lights = lights.difference(foil(at, 2.68, 0.13, 4, 0, 3))
        own.slab(lights, 0.045, OAK)
        for i in range(n + 1):
            own.box((0.07, top, 0.09), (min(max(i * each, 0.035), long - 0.035), top / 2, 0), OAK)
        own.sweep([(0, 1.2, 0), (long, 1.2, 0)], [(-0.08, -0.03), (-0.08, 0.02), (-0.05, 0.05), (0.05, 0.05), (0.08, 0.02), (0.08, -0.03)], OAK)
        own.sweep([(0, 0.07, 0), (long, 0.07, 0)], [(-0.07, -0.07), (-0.07, 0.05), (0.07, 0.05), (0.07, -0.07)], OAK)
        m.placed(own, (0, 0, from_), along)
    side(z0, a)
    side(c, z1)
    # Over the way, an arch, and along the top a beam with small battlements.
    own = Mesh()
    head = rect(a, 2.1, c, top - 0.05).difference(opening((c - a) / 2 - 0.06, 2.1, 0.55, 2.0, (a + c) / 2))
    own.slab(head, 0.06, OAK)
    own.sweep([(z0, top - 0.02, 0), (z1, top - 0.02, 0)], [(-0.11, -0.09), (-0.11, -0.02), (-0.08, 0.03), (-0.1, 0.07), (0.1, 0.07), (0.08, 0.03), (0.11, -0.02), (0.11, -0.09)], OAK)
    n = int((z1 - z0) / 0.26)
    for i in range(n):
        own.box((0.13, 0.1, 0.05), (z0 + (i + 0.5) * (z1 - z0) / n, top + 0.09, 0), OAK)
    for z in (a, c):
        own.box((0.11, top + 0.2, 0.13), (z, (top + 0.2) / 2, 0), OAK)
        own.lathe([[0.03, top + 0.2], [0.07, top + 0.24], [0.03, top + 0.3], [0.05, top + 0.36], [0.0, top + 0.46]], (z, 0, 0), OAK, 10)
    m.placed(own, (0, 0, 0), along)
    return m


def well():
    """The well's head: eight sides, worn into grooves by the rope. The hole goes down out of the light."""
    m = Mesh()
    ring = lambda r, y: [r, y]
    m.lathe([[0.78, 0], [0.78, 0.14], [0.74, 0.16]], (0, 0, 0), CARVED, 8, turned=22.5)
    m.lathe([[0.62, 0.16], [0.6, 0.22], [0.58, 0.66], [0.6, 0.7], [0.66, 0.73], [0.67, 0.8], [0.64, 0.83], [0.46, 0.83]], (0, 0, 0), ASHLAR, 8, turned=22.5)
    m.lathe([[0.74, 0.16], [0.6, 0.165]], (0, 0, 0), CARVED, 8, turned=22.5)
    m.lathe([[0.44, 0.83], [0.44, 0.1], [0.44, 0.02]], (0, 0, 0), "cathedral_crypt", 24)
    for i in range(8): # A sunk panel on each side, with a wave in it
        a = math.radians(45 * i)
        side, out = np.array([math.cos(a), 0, -math.sin(a)]), np.array([math.sin(a), 0, math.cos(a)])
        basis = np.column_stack([side, [0, 1, 0], out])
        frame = rect(-0.2, 0.24, 0.2, 0.64).difference(opening(0.15, 0.46, 0.13, 0.28))
        m.slab(frame, 0.03, CARVED, at=out * 0.553, basis=basis)
        for y in (0.33, 0.41):
            wave = [side * (x * 0.13) + out * 0.552 + np.array([0, y + 0.018 * math.sin(x * math.pi * 2), 0]) for x in np.linspace(-1, 1, 13)]
            m.tube(wave, 0.009, CARVED, 5, caps=False)
    for s_ in (-1, 1): # Posts and a beam for the windlass
        m.box((0.13, 1.75, 0.13), (s_ * 0.66, 0.87, 0), OAK)
        m.sweep([(s_ * 0.66, 1.2, 0), (s_ * 0.4, 1.72, 0)], [(-0.035, -0.04), (-0.035, 0.04), (0.035, 0.04), (0.035, -0.04)], OAK, up=(0, 0, 1))
    m.box((1.62, 0.13, 0.15), (0, 1.78, 0), OAK)
    roof_ = Mesh()
    for s_ in (-1, 1): # A small roof of shingles over it
        for row in range(4):
            t = row / 4
            roof_.box((1.7, 0.03, 0.22), (0, 2.27 - t * 0.44, s_ * (0.06 + t * 0.56)), OAK, turn(s_ * 38, 0, 0))
    roof_.box((1.74, 0.05, 0.08), (0, 2.32, 0), OAK)
    for x in (-0.7, 0.7):
        roof_.slab(Polygon([(-0.56, 1.84), (0.56, 1.84), (0, 2.28)]), 0.04, OAK, at=(x, 0, 0), basis=turn(0, 90, 0))
    m.placed(roof_)
    return m


def cope():
    """A long cloak on its stand, open in front, with a gold band down each edge and a hood behind. It faces +z."""
    m = Mesh()
    def at(u, t, off=0.0): # u runs from one front edge round the back to the other, t from the neck to the hem.
        a = u * math.radians(166)
        r = np.interp(t, [0, 0.05, 0.13, 0.3, 1], [0.07, 0.14, 0.25, 0.29, 0.44])
        y = np.interp(t, [0, 0.05, 0.13, 0.3, 1], [1.47, 1.45, 1.36, 1.15, 0.09])
        fold = 0.034 * min(1, max(0, t - 0.1) * 1.6) * math.sin(a * 11 + 1.5 * math.sin(a * 3)) * (1 - max(0, abs(u) - 0.86) * 6)
        r += fold + off
        return (-math.sin(a) * r * 1.05, y + 0.02 * math.cos(a) * t * 0, -math.cos(a) * r * 0.8)
    ts = [0, 0.025, 0.05, 0.09, 0.13, 0.2, 0.3, 0.45, 0.6, 0.8, 1]
    m.grid([[at(u, t) for u in np.linspace(-1, 1, 73)] for t in ts], "cathedral_cobalt_loose", flip=False)
    m.grid([[at(u, t, -0.006) for u in np.linspace(-1, 1, 73)] for t in ts], "cathedral_cobalt_loose", flip=True)
    for a, b_ in ((-1, -0.93), (0.93, 1)):
        m.grid([[at(u, t, 0.005) for u in np.linspace(a, b_, 4)] for t in ts], "cathedral_cloister_gold")
    hem = [[at(u, t, 0.004) for u in np.linspace(-0.93, 0.93, 60)] for t in (0.955, 0.985)]
    m.grid(hem, "cathedral_cloister_gold")
    hood = [[at(u * (1 - max(0, t - 0.2) * 1.4) * 0.42, t, 0.02) for u in np.linspace(-1, 1, 15)] for t in np.linspace(0.05, 0.42, 9)]
    m.grid(hood, "cathedral_cloister_gold")
    m.ball((0.05, 0.035, 0.012), (0, 1.3, 0.235), "cathedral_cloister_gold", 14) # The clasp
    return m


if __name__ == "__main__":
    write("cloister_cope", {"cope": cope()}, bake=3)
    write("cloister_walks", {"walks": walks()})
    write("cloister_roof", {"roof": roof()}, lods=False)
    for count, plain in sorted({q[:2] for q in plan.STALLS}):
        write(f"cloister_stalls_{count}{'_plain' if plain else ''}", {"stalls": stalls(count, plain)})
    write("cloister_names", {"names": names()}, lods=False)
    write("cloister_vault", {"vault": vault()})
    write("cloister_screen", {"screen": screen()})
    write("cloister_well", {"well": well()})
