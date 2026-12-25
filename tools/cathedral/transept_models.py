#!/usr/bin/env python3
"""Builds the transept's own models: tools/cathedral/transept_models.py

transept_wood     parclose screens, the listening booth and the front of the altars
transept_emblems  Maren's seven scenes as flat reliefs, facing +Z, for the roof bosses and the bakers' stamps
transept_maren    Saint Maren, hooded, with her lamp, and a smaller one without arms for the clock
transept_ships    three votive ships, and the clock's little boats
transept_clock    the clock's case, facing +Z
"""
from mesh import *

OAK, CARVED, IRON = "cathedral_oak_loose", "cathedral_carved_loose", "cathedral_iron"
GILT, BRASS, VOID, BLUE = (f"cathedral_transept_{q}" for q in ("gilt", "brass", "void", "blue"))
BOSS_GILT, BOSS_BLUE, WHITE, TAR, SAIL, STONE = (f"cathedral_transept_{q}" for q in ("boss_gilt", "boss_blue", "white", "tar", "sail", "stone"))


def lights(width, count, low, high, bar=0.05, foils=True):
    """The holes of a run of pointed lights, `count` across `width`, with a quatrefoil over each pair."""
    step, holes = width / count, []
    half = (step - bar) / 2
    for i in range(count):
        x = -width / 2 + step * (i + 0.5)
        holes.append(opening(half, high - half * 2.6, half * 1.7, low, x, 6))
    if foils:
        for i in range(1, count):
            holes.append(foil(-width / 2 + step * i, high - half * 0.55, half * 0.48, 4, math.pi / 4, 4))
    return unary_union(holes)


# --- Joinery ---

def screen(width=2.7, high=1.95):
    m = Mesh()
    m.box((width, 0.12, 0.16), (0, 0.06, 0), OAK)
    m.slab(rect(-width / 2, 0.12, width / 2, 0.86), 0.035, OAK)
    n = 5
    step = width / n
    for i in range(n): # Linenfold: a few soft ribs in each panel
        x = -width / 2 + step * (i + 0.5)
        for side in (-1, 1):
            m.slab(rect(-step / 2 + 0.05, 0.2, step / 2 - 0.05, 0.8).difference(rect(-step / 2 + 0.075, 0.225, step / 2 - 0.075, 0.775)), 0.02, OAK, at=(x, 0, side * 0.024))
            for k in range(-2, 3):
                m.lathe([[0.0, 0.25], [0.017, 0.275], [0.017, 0.725], [0.0, 0.75]], (x + k * 0.066, 0, side * 0.016), OAK, 8)
    m.box((width, 0.07, 0.11), (0, 0.895, 0), OAK)
    m.slab(rect(-width / 2, 0.93, width / 2, high - 0.14).difference(lights(width - 0.1, 9, 0.96, high - 0.16, 0.045)), 0.05, OAK)
    m.box((width, 0.06, 0.12), (0, high - 0.11, 0), OAK)
    m.sweep([(-width / 2, high - 0.04, 0), (width / 2, high - 0.04, 0)], [(-0.09, -0.04), (-0.09, 0), (-0.05, 0.04), (0.05, 0.04), (0.09, 0), (0.09, -0.04)], OAK, caps=True)
    for i in range(int(width / 0.18)): # Waves along the top
        x = -width / 2 + 0.09 + i * 0.18
        m.slab(Polygon([(-0.09, 0), (0.09, 0), (0.07, 0.03), (0.02, 0.09), (-0.035, 0.1), (0.0, 0.065), (-0.03, 0.03)]), 0.035, OAK, at=(x, high, 0))
    for side in (-1, 1):
        m.box((0.1, high + 0.04, 0.12), (side * (width / 2 - 0.05), (high + 0.04) / 2, 0), OAK)
        m.lathe([[0.0, 0], [0.05, 0.0], [0.03, 0.03], [0.055, 0.075], [0.03, 0.13], [0.0, 0.17]], (side * (width / 2 - 0.05), high + 0.04, 0), OAK, 10)
    return m


def booth(width=2.5, deep=0.95, high=2.3):
    """Two small rooms side by side, open in front, with a pierced panel between. Its back is at z = 0."""
    m = Mesh()
    m.box((width, 0.08, deep), (0, 0.04, deep / 2), OAK)
    m.box((width, high, 0.04), (0, high / 2, 0.02), OAK)
    for side in (-1, 1):
        m.slab(rect(-deep / 2, 0.08, deep / 2, high), 0.045, OAK, at=(side * (width / 2 - 0.0225), 0, deep / 2), basis=turn(y=90))
        for low, top in ((0.2, 0.95), (1.1, 2.0)):
            m.slab(rect(-deep / 2 + 0.1, low, deep / 2 - 0.1, top).difference(rect(-deep / 2 + 0.14, low + 0.04, deep / 2 - 0.14, top - 0.04)), 0.02, OAK, at=(side * (width / 2 + 0.008), 0, deep / 2), basis=turn(y=90))
    holes = unary_union([foil(-0.18 + 0.12 * i, 0.98 + 0.12 * j, 0.052, 4, math.pi / 4, 3) for i in range(4) for j in range(4)])
    m.slab(rect(-deep / 2, 0.08, deep / 2, high).difference(rect(-0.26, 0.9, 0.26, 1.42)), 0.05, OAK, at=(0, 0, deep / 2), basis=turn(y=90))
    for side in (-1, 1):
        m.slab(rect(-0.27, 0.89, 0.27, 1.43).difference(holes), 0.014, OAK, at=(side * 0.026, 0, deep / 2), basis=turn(y=90))
        m.slab(rect(-0.31, 0.85, 0.31, 1.47).difference(rect(-0.26, 0.9, 0.26, 1.42)), 0.02, OAK, at=(side * 0.034, 0, deep / 2), basis=turn(y=90))
        half = width / 4 - 0.03
        front = rect(-half, 0.08, half, high).difference(opening(half - 0.07, 1.45, 0.62, 0.08, 0, 10))
        m.slab(front, 0.05, OAK, at=(side * width / 4, 0, deep - 0.03))
        path = [(side * width / 4 + p[0], p[1], deep + 0.002) for p in arch(half - 0.07, 0.62, (0, 1.45), 10)]
        m.sweep(path, [(-0.02, -0.03), (-0.02, 0.012), (0.012, 0.012), (0.012, -0.03)], OAK, up=(0, 0, 1))
        for k in (-1, 1): # Spandrels
            m.slab(foil(0, 0, 0.075, 3, math.pi / 2, 4).difference(foil(0, 0, 0.05, 3, math.pi / 2, 4)), 0.02, OAK, at=(side * width / 4 + k * 0.38, 2.05, deep))
        # Bench
        m.box((half * 2, 0.04, 0.42), (side * width / 4, 0.42, 0.25), OAK)
        m.box((half * 2, 0.33, 0.03), (side * width / 4, 0.245, 0.43), OAK)
    m.box((0.12, high, 0.09), (0, high / 2, deep - 0.01), OAK)
    m.slab(rect(-width / 2 - 0.05, high, width / 2 + 0.05, high + 0.05), deep + 0.1, OAK, z=deep / 2)
    m.sweep([(-width / 2 - 0.05, high + 0.05, deep + 0.03), (width / 2 + 0.05, high + 0.05, deep + 0.03)], [(-0.05, 0), (-0.05, 0.05), (0, 0.09), (0.05, 0.09), (0.05, 0)], OAK, caps=True)
    n = 11
    for i in range(n):
        x = -width / 2 + width * (i + 0.5) / n
        m.slab(unary_union([opening(0.09, 0.09, 0.13, 0, 0, 4)]).difference(foil(0, 0.1, 0.055, 3, math.pi / 2, 3)), 0.03, OAK, at=(x, high + 0.13, deep + 0.03))
    m.slab(Polygon([(-width / 2, 0), (width / 2, 0), (0, 0.0)]).buffer(0.001), 0.02, OAK, at=(0, high + 0.05, 0.02))
    return m


def altar(width=1.6, deep=0.55, high=0.95):
    m = Mesh()
    m.box((width - 0.1, 0.1, deep - 0.06), (0, 0.05, 0), CARVED)
    m.box((width - 0.16, high - 0.24, deep - 0.18), (0, 0.1 + (high - 0.24) / 2, -0.02), CARVED)
    holes = lights(width - 0.24, 5, 0.17, high - 0.2, 0.06)
    m.slab(rect(-width / 2 + 0.08, 0.1, width / 2 - 0.08, high - 0.13).difference(holes), 0.06, CARVED, at=(0, 0, deep / 2 - 0.09))
    profile = [(-0.04, -0.06), (0.0, -0.06), (0.05, 0.0), (0.05, 0.05), (-0.04, 0.05)]
    w, d = width / 2 - 0.05, deep / 2 - 0.05
    m.sweep([(-w, high - 0.05, -d), (-w, high - 0.05, d), (w, high - 0.05, d), (w, high - 0.05, -d)], [(-q[0], q[1]) for q in profile], CARVED, caps=True)
    m.box((width - 0.1, 0.1, deep - 0.1), (0, high - 0.05, 0), CARVED)
    return m


# --- Reliefs ---

def wave_line(y, w, high, n, thick, phase=0.0):
    x = np.linspace(-w, w, 48)
    top = y + high * np.abs(np.sin(np.pi * n * (x + w) / (2 * w) + phase)) ** 0.7
    return Polygon(np.vstack([np.column_stack([x, top + thick]), np.column_stack([x, top])[::-1]])).buffer(0)


def bell_shape(s=1.0, x=0.0, y=0.0):
    side = [(0.0, 0.62), (0.13, 0.6), (0.19, 0.5), (0.22, 0.25), (0.3, 0.02), (0.38, -0.08), (0.38, -0.14)]
    p = side + [(-a, b) for a, b in side[::-1]]
    return Polygon([(x + s * a, y + s * b) for a, b in p]).buffer(0)


def boat_shape(s, x, y, sail=True):
    hull = Polygon([(-0.5, 0.12), (-0.36, -0.12), (0.34, -0.12), (0.52, 0.16), (0.3, 0.05), (-0.3, 0.05)])
    parts = [hull]
    if sail:
        parts += [rect(-0.02, 0.0, 0.02, 0.72), Polygon([(0.05, 0.12), (0.4, 0.16), (0.32, 0.6), (0.05, 0.66)]), Polygon([(-0.06, 0.14), (-0.34, 0.16), (-0.06, 0.6)])]
    return unary_union([Polygon([(x + s * a, y + s * b) for a, b in np.array(q.exterior.coords)]) for q in parts])


def ray(a, r1, r2, w):
    c, s = math.cos(a), math.sin(a)
    return Polygon([(c * r1 - s * w, s * r1 + c * w), (c * r2, s * r2), (c * r1 + s * w, s * r1 - c * w)])


def emblems():
    """{name: [(shape, height)]} in a circle of radius 1."""
    lantern = unary_union([rect(-0.26, -0.5, 0.26, -0.42), rect(-0.2, -0.42, -0.14, 0.12), rect(0.14, -0.42, 0.2, 0.12), rect(-0.26, 0.12, 0.26, 0.19), Polygon([(-0.24, 0.19), (0.24, 0.19), (0.06, 0.42), (-0.06, 0.42)]), Point(0, 0.52).buffer(0.11).difference(Point(0, 0.52).buffer(0.065))])
    flame = Polygon([(-0.0, 0.05), (0.09, -0.14), (0.07, -0.28), (0, -0.34), (-0.07, -0.28), (-0.08, -0.16)]).buffer(0.015)
    rays = unary_union([ray(math.radians(a), 0.46, 0.82, 0.035) for a in (-25, 5, 35, 145, 175, 205)])
    flake = []
    for i in range(6):
        a = math.pi / 6 + i * math.pi / 3
        arm = [Polygon([(0, -0.035), (0.74, -0.02), (0.78, 0), (0.74, 0.02), (0, 0.035)])]
        for r, l in ((0.3, 0.2), (0.5, 0.17)):
            for s in (-1, 1):
                arm.append(Polygon([(r, 0), (r + l * 0.7, s * l * 0.85), (r + l * 0.7 + 0.05, s * l * 0.8), (r + 0.07, 0)]))
        c, s = math.cos(a), math.sin(a)
        flake += [Polygon([(c * x - s * y, s * x + c * y) for x, y in np.array(q.exterior.coords)]) for q in arm]
    rope = unary_union([Polygon([(-0.045 + 0.02 * k, 0.0), (0.045 + 0.02 * k, 0.05), (0.045 + 0.02 * k, 0.11), (-0.045 + 0.02 * k, 0.06)]).buffer(0.008) for k in (0,)])
    ropes = [Polygon([(x, y - 0.62 + 0.095 * i) for x, y in np.array(q.exterior.coords)]) for i in range(9) for q in [rope if isinstance(rope, Polygon) else rope.geoms[0]]]
    hands = []
    for y, side in ((-0.1, -1), (-0.42, 1)): # Two fists, one above the other, and their sleeves
        hands += [rect(-0.15, y + 0.062 * i, 0.12, y + 0.062 * i + 0.052).buffer(0.012) for i in range(4)]
        sleeve = [(0.13, 0.0), (0.2, -0.02), (0.62, -0.22), (0.74, 0.14), (0.24, 0.27), (0.13, 0.24)]
        hands.append(Polygon([(side * x, y + q) for x, q in sleeve]))
    fleet = [boat_shape(0.3, x, y) for x, y in ((-0.42, 0.34), (0.04, 0.4), (0.46, 0.3), (-0.58, 0.02), (-0.18, 0.06), (0.24, 0.02), (0.62, -0.02), (-0.44, -0.32), (-0.04, -0.3), (0.38, -0.34), (0.0, -0.64))]
    return {
        "lamp": [(lantern, 0.2), (flame, 0.26), (rays, 0.1)],
        "frost": [(unary_union(flake), 0.16), (Point(0, 0).buffer(0.13, 3), 0.24)],
        "harbor": [(Point(0.3, 0.42).buffer(0.24).difference(Point(0.41, 0.48).buffer(0.21)), 0.16), (wave_line(-0.18, 0.86, 0.12, 5, 0.05), 0.12), (wave_line(-0.42, 0.78, 0.12, 5, 0.06, 1.5), 0.16), (wave_line(-0.66, 0.6, 0.1, 4, 0.07), 0.2), (Polygon([(-0.95, -0.12), (-0.62, 0.1), (-0.5, 0.36), (-0.36, 0.1), (-0.12, -0.12)]).intersection(Point(0, 0).buffer(0.88)), 0.1)],
        "rope": [(bell_shape(0.62, 0, 0.36), 0.2), (unary_union(ropes), 0.18), (unary_union(hands), 0.26)],
        "eleven": [(unary_union(fleet), 0.18)],
        "morning": [(Point(0, -0.12).buffer(0.34).intersection(rect(-1, -0.12, 1, 1)), 0.22), (unary_union([ray(math.radians(a), 0.42, 0.8 if i % 2 else 0.64, 0.05) for i, a in enumerate(range(0, 181, 18))]) if False else unary_union([Polygon([(x, y - 0.12) for x, y in np.array(ray(math.radians(a), 0.42, 0.86 if i % 2 else 0.66, 0.05).exterior.coords)]) for i, a in enumerate(range(9, 180, 18))]), 0.12), (wave_line(-0.4, 0.8, 0.1, 5, 0.06), 0.14), (wave_line(-0.62, 0.62, 0.1, 4, 0.06, 1.5), 0.16)],
        "ringing": [(bell_shape(0.9, 0, -0.16), 0.24), (Point(0, -0.36).buffer(0.08), 0.28)] + [(Point(0, 0).buffer(r).difference(Point(0, 0).buffer(r - 0.045)).difference(rect(-1, -1, 1, 1).intersection(rect(-0.42, -1, 0.42, 1))), 0.1) for r in (0.6, 0.74, 0.88)],
    }


def relief(m, parts, material, scale=1.0, base=0.0):
    for shape, high in parts:
        shape = shape.simplify(0.004)
        m.placed(Mesh().slab(shape, high, material, z=base + high / 2), scale=scale)
        rim = shape.buffer(-0.02) # A softer top edge
        if not rim.is_empty:
            m.placed(Mesh().slab(rim, 0.02, material, z=base + high + 0.01), scale=scale)
    return m


def bosses():
    made = {}
    for name, parts in emblems().items():
        r = 0.44
        m = Mesh()
        m.slab(Point(0, 0).buffer(r * 1.0, 8), 0.1, CARVED, z=-0.05)
        m.slab(Point(0, 0).buffer(r * 0.95, 8), 0.02, BOSS_BLUE, z=0.01)
        n = 26 # A rope around it
        for i in range(n):
            a = 2 * math.pi * i / n
            m.placed(Mesh().ball((0.036, 0.062, 0.036), (0, 0, 0), BOSS_GILT, 8), (r * math.cos(a), r * math.sin(a), 0.01), turn(z=math.degrees(a) + 28))
        for i in range(8): # Leaves behind the rope
            a = 2 * math.pi * (i + 0.5) / 8
            leaf = Polygon([(0, -0.09), (0.1, -0.12), (0.13, -0.03), (0.21, 0.0), (0.13, 0.03), (0.1, 0.12), (0, 0.09)])
            m.slab(leaf, 0.05, CARVED, at=(r * 0.96 * math.cos(a), r * 0.96 * math.sin(a), -0.05), basis=turn(z=math.degrees(a)))
        relief(m, parts, BOSS_GILT, r * 0.86, 0.02 / (r * 0.86))
        made["boss_" + name] = m
        made[name] = relief(Mesh(), parts, BRASS)
    return made


# --- Saint Maren ---

def gown(m, material, rings, folds=9, at=(0, 0, 0), sides=72, lean=0.0):
    """Cloth in loose folds. rings: (height, half width, half depth, how deep the folds are, how far forward)."""
    a = np.linspace(0, 2 * math.pi, sides, endpoint=False)
    rows = []
    for y, w, d, deep, ahead in rings:
        f = 1 + deep * (np.cos(folds * a + 0.7 * math.sin(3 * y)) + 0.45 * np.cos((folds * 2 - 3) * a + 5 * y))
        rows.append(np.column_stack([np.sin(a) * w * f + at[0], np.full(sides, y + at[1]), np.cos(a) * d * f + ahead + at[2]]))
    m.grid(rows, material, flip=True, closed=True)
    return m


def hood(m, material, y, r, ahead=0.0):
    """A hood with only shadow in it, drawn to a soft point behind."""
    n = 32
    a = np.linspace(0, 2 * math.pi, n, endpoint=False)
    rows = []
    for t, s, high, back in ((0, 0.62, 0.12, 0.84), (0.1, 0.74, 0.16, 0.86), (0.25, 0.86, 0.14, 0.62), (0.45, 0.93, 0.08, 0.2), (0.62, 0.88, 0.04, -0.25), (0.78, 0.7, 0.0, -0.66), (0.92, 0.38, -0.02, -0.95), (1.0, 0.02, -0.05, -1.12)):
        narrow = np.where(np.sin(a) > 0, 1 - 0.22 * np.sin(a) ** 2, 1.0) # A little pointed at the top
        rows.append(np.column_stack([np.cos(a) * s * r * 0.86 * narrow, y + np.sin(a) * s * r * 1.12 + high * r + np.minimum(np.sin(a), 0) * (0.35 * r * (0.4 + t)), np.full(n, ahead + back * r) - 0.2 * r * np.maximum(-np.sin(a), 0)]))
    m.grid(rows, material, flip=False, closed=True)
    c = rows[0].mean(0)
    inner = [c + (rows[0] - c) * k - [0, 0, b * r] for k, b in ((1.0, 0.0), (0.86, 0.1), (0.7, 0.5), (0.02, 0.7))]
    m.grid(inner[:2], material, flip=True, closed=True)
    m.grid(inner[1:], VOID, flip=True, closed=True)


def lantern(m, at, s, metal=GILT, light="cathedral_transept_white"):
    x, y, z = at
    m.lathe([[0.0, -0.1], [0.07, -0.1], [0.07, -0.085], [0.05, -0.08], [0.05, 0.06], [0.075, 0.065], [0.03, 0.12], [0.0, 0.13]], (x, y, z), metal, 6, scale=(s, s, s), turned=30)
    for i in range(6):
        a = math.pi / 3 * i
        m.box((0.045 * s, 0.11 * s, 0.004), (x + math.sin(a) * 0.045 * s, y - 0.012 * s, z + math.cos(a) * 0.045 * s), "cathedral_transept_flame", basis=turn(y=60 * i))
    m.tube([(x - 0.03 * s, y + 0.1 * s, z), (x - 0.025 * s, y + 0.17 * s, z), (x, y + 0.2 * s, z), (x + 0.025 * s, y + 0.17 * s, z), (x + 0.03 * s, y + 0.1 * s, z)], 0.006 * s, metal, 6)


def bend(a, b, c, steps=9):
    """Points along a curve from a to c, pulled toward b."""
    a, b, c = (np.asarray(q, float) for q in (a, b, c))
    return [(1 - t) ** 2 * a + 2 * t * (1 - t) * b + t * t * c for t in np.linspace(0, 1, steps)]


def maren():
    """A statue about 1.05 m tall. She holds a lamp up, and a bell rope runs through her other hand."""
    m = Mesh()
    m.lathe([[0.0, 0], [0.27, 0], [0.27, 0.04], [0.24, 0.06], [0.24, 0.08], [0, 0.08]], (0, 0, 0), CARVED, 8, turned=22.5)
    gown(m, CARVED, [(0.08, 0.215, 0.185, 0.07, 0), (0.2, 0.19, 0.165, 0.065, 0), (0.42, 0.15, 0.125, 0.045, 0), (0.55, 0.13, 0.1, 0.02, 0.0), (0.68, 0.15, 0.105, 0.015, 0), (0.78, 0.155, 0.1, 0.01, 0), (0.84, 0.1, 0.08, 0.0, 0.005), (0.88, 0.05, 0.05, 0, 0.01)], 9)
    gown(m, CARVED, [(0.4, 0.2, 0.15, 0.08, -0.03), (0.55, 0.18, 0.135, 0.05, -0.028), (0.72, 0.168, 0.118, 0.02, -0.015), (0.82, 0.125, 0.095, 0.01, 0.0), (0.87, 0.07, 0.065, 0, 0.0)], 7)
    hood(m, CARVED, 0.935, 0.1, 0.03)
    m.tube(bend((-0.12, 0.77, 0.01), (-0.24, 0.68, 0.1), (-0.21, 0.87, 0.21)), np.linspace(0.056, 0.042, 9), CARVED, 14)
    m.ball(0.03, (-0.21, 0.9, 0.215), CARVED, 10)
    lantern(m, (-0.21, 0.75, 0.24), 1.05)
    m.tube(bend((0.12, 0.77, 0.01), (0.24, 0.6, 0.02), (0.115, 0.6, 0.175)), np.linspace(0.056, 0.046, 9), CARVED, 14)
    m.ball(0.03, (0.105, 0.605, 0.185), CARVED, 10)
    rope = [(0.105 + 0.006 * math.sin(i), 0.98 - i * 0.075 + (0.0 if i < 12 else 0.0), 0.19 + 0.004 * math.cos(i * 2)) for i in range(12)]
    m.tube(rope, 0.01, GILT, 6)
    return m


def maren_small():
    """The clock's figure, 0.38 m, without her arms, which the script moves."""
    m = Mesh()
    blue = BLUE
    gown(m, blue, [(0.0, 0.085, 0.07, 0.07, 0), (0.1, 0.068, 0.056, 0.05, 0), (0.19, 0.05, 0.04, 0.02, 0), (0.26, 0.058, 0.042, 0.01, 0), (0.3, 0.04, 0.034, 0, 0), (0.32, 0.018, 0.018, 0, 0)], 8, sides=40)
    hood(m, blue, 0.338, 0.04, 0.01)
    m.sweep([(math.sin(a) * 0.054, 0.19, math.cos(a) * 0.044) for a in np.linspace(0, 2 * math.pi, 16, endpoint=False)], [(-0.004, 0), (0, 0.004), (0.004, 0), (0, -0.004)], GILT, closed=True)
    return m


# --- Ships ---

def hull(m, long, wide, deep, material, inside=None, stern=0.55, sheer=0.35, steps=18):
    """An open boat's shell along x, keel at y = 0, bow at +x."""
    rows, tops = [], []
    for t in np.linspace(-1, 1, steps):
        full = max(1e-3, 1 - abs(t) ** (3.2 if t < 0 else 2.2) * (1 - stern if t < 0 else 1.0)) if t < 1 else 1e-3
        top = deep * (1 + sheer * t * t)
        lift = deep * 0.34 * max(0, abs(t) - 0.55) ** 1.4 * 2.2
        ring = []
        for a in np.linspace(-1, 1, 11):
            ring.append((t * long / 2, lift + (top - lift) * abs(a) ** 2.1, math.copysign(wide / 2 * full * (1 - (1 - abs(a)) ** 2.2), a) if a else 0))
        rows.append(ring)
        tops.append(top)
    m.grid(rows, material)
    m.grid(rows, inside or material, flip=True)
    m.add(material, rows[0], [[0, i, i + 1] for i in range(1, 10)] + [[0, i + 1, i] for i in range(1, 10)])
    for side in (0, -1):
        m.tube([q[side] for q in rows], deep * 0.045, material, 6)
    return rows, tops


def sail_sheet(m, x, y, w, h, belly, z=0.0, material=SAIL):
    """A square sail, filled from behind. It hangs across the ship."""
    rows = [[(x + belly * math.sin(math.pi * v) * math.cos(u * 1.2), y + h * (0.5 - v), z + w * (0.5 + 0.06 * v) * u) for u in np.linspace(-1, 1, 9)] for v in np.linspace(0, 1, 7)]
    m.grid(rows, material)
    m.grid(rows, material, flip=True)


def tall_ship():
    """A full-rigged ship 1.25 m long, as sailors gave them."""
    m = Mesh()
    rows, tops = hull(m, 1.05, 0.27, 0.2, TAR, OAK, 0.6, 0.28)
    m.placed(Mesh().grid([[tuple(np.array(p) * [1.004, 1, 1.02]) for p in q[side]] for q in rows[1:-1] for side in [slice(8, 10)]], WHITE))
    m.placed(Mesh().grid([[tuple(np.array(p) * [1.004, 1, 1.02]) for p in q[side]] for q in rows[1:-1] for side in [slice(1, 3)]], WHITE))
    deck = [[(q[1][0] * 0.99, tops[i] * 0.86, z * abs(q[1][2]) * 0.98) for z in (-1, 1)] for i, q in enumerate(rows)]
    m.grid(deck, OAK, flip=True)
    m.box((0.2, 0.05, 0.16), (-0.39, 0.235, 0), OAK)
    m.box((0.12, 0.035, 0.1), (0.05, 0.19, 0), OAK)
    m.tube([(0.46, 0.21, 0), (0.78, 0.33, 0)], [0.012, 0.006], OAK, 7)
    for x, high, s in ((0.27, 0.78, 0.92), (-0.03, 0.88, 1.0), (-0.33, 0.7, 0.8)):
        m.tube([(x, 0.12, 0), (x, high, 0)], [0.013, 0.005], OAK, 8)
        for y, w, h in ((0.36, 0.23, 0.17), (0.54, 0.19, 0.15), (0.69, 0.14, 0.11)):
            y, w, h = 0.17 + (y - 0.17) * s, w * s, h * s
            m.tube([(x + 0.012, y + h / 2 + 0.006, -w), (x + 0.012, y + h / 2 + 0.006, w)], 0.005, OAK, 6)
            sail_sheet(m, x + 0.015, y, w * 0.92, h, 0.04)
        for side in (-1, 1): # Shrouds
            for k in (-1, 0, 1):
                m.tube([(x - 0.03 + k * 0.03, 0.2, side * 0.12), (x, high * 0.8, 0)], 0.0014, TAR, 4, caps=False)
    for x2, y2 in ((0.75, 0.32), (0.62, 0.27)):
        rows3 = [[(x2 + (0.27 - x2) * v * (1 - u * 0.05), y2 + (0.66 - y2) * v * (1 - 0.45 * u), 0.03 * math.sin(math.pi * v) * u) for u in np.linspace(0, 1, 4)] for v in np.linspace(0.05, 0.85, 7)]
        m.grid(rows3, SAIL)
        m.grid(rows3, SAIL, flip=True)
    m.slab(Polygon([(0, 0), (-0.1, 0.012), (-0.085, 0.03), (-0.1, 0.05), (0, 0.045)]), 0.002, BLUE, at=(-0.03, 0.87, 0))
    return m


def herring_boat():
    """A two-masted lugger, 0.8 m, in worn blue."""
    m = Mesh()
    rows, tops = hull(m, 0.72, 0.22, 0.14, BLUE, OAK, 0.35, 0.4)
    m.grid([[(q[1][0] * 0.98, tops[i] * 0.72, z * abs(q[2][2]) * 0.95) for z in (-1, 1)] for i, q in enumerate(rows)], OAK, flip=True)
    for x, high, w, h in ((0.17, 0.5, 0.3, 0.3), (-0.2, 0.42, 0.22, 0.22)):
        m.tube([(x, 0.08, 0), (x - 0.02, high, 0)], [0.01, 0.005], OAK, 7)
        sheet = [[(x + 0.05 - w * u * (0.9 + 0.1 * v), high - 0.03 - h * v + 0.05 * u * (1 - v), 0.045 * math.sin(math.pi * u) * math.sin(math.pi * (0.2 + 0.7 * v))) for u in np.linspace(0, 1, 7)] for v in np.linspace(0, 1, 6)]
        m.grid(sheet, SAIL)
        m.grid(sheet, SAIL, flip=True)
        m.tube([sheet[0][0], sheet[0][-1]], 0.005, OAK, 6)
    m.box((0.08, 0.05, 0.07), (-0.05, 0.12, 0), OAK)
    return m


def rowing_boat():
    """The smallest, 0.5 m, with its oars shipped and nobody in it."""
    m = Mesh()
    hull(m, 0.5, 0.18, 0.1, WHITE, OAK, 0.4, 0.4)
    for x in (-0.13, 0.0, 0.12):
        m.box((0.045, 0.008, 0.15), (x, 0.07, 0), OAK)
    for side in (-1, 1):
        m.tube([(-0.2, 0.085, side * 0.035), (0.17, 0.085, side * 0.045)], 0.005, OAK, 6)
        m.slab(rect(-0.035, -0.014, 0.035, 0.014), 0.004, OAK, at=(-0.215, 0.085, side * 0.035), basis=turn(x=90))
    return m


def clock_boat():
    m = Mesh()
    rows, tops = hull(m, 0.23, 0.075, 0.045, WHITE, OAK, 0.4, 0.55, 12)
    m.tube([(0.015, 0.02, 0), (0.015, 0.155, 0)], [0.0035, 0.002], OAK, 6)
    sheet = [[(0.018 - 0.085 * u, 0.15 - 0.09 * v - 0.012 * u, 0.012 * math.sin(math.pi * u)) for u in np.linspace(0, 1, 5)] for v in (0, 0.5, 1)]
    m.grid(sheet, SAIL)
    m.grid(sheet, SAIL, flip=True)
    m.tube([(0.095, 0.05, 0), (0.095, 0.085, 0)], 0.0025, IRON, 5) # Its lamp hangs here
    return m


def fisher():
    """Who sits in it, in a hood."""
    m = Mesh()
    gown(m, TAR, [(0.0, 0.021, 0.021, 0.03, 0), (0.03, 0.018, 0.015, 0.02, 0), (0.045, 0.02, 0.014, 0, 0), (0.053, 0.009, 0.009, 0, 0)], 6, sides=14)
    m.ball((0.0115, 0.0135, 0.0115), (0, 0.062, 0), TAR, 10)
    m.tube([(0.012, 0.045, 0.012), (0.018, 0.034, 0.03), (0.0, 0.03, 0.036)], 0.005, TAR, 6)
    m.tube([(-0.012, 0.045, 0.012), (-0.018, 0.034, 0.03), (0.0, 0.03, 0.036)], 0.005, TAR, 6)
    return m


# --- The clock ---

DIAL, DIAL_Y = 1.2, 2.27 # Half the square face, and its middle's height


def clock():
    m = Mesh()
    w, d = 3.2, 0.62
    m.box((w + 0.2, 0.14, d + 0.12), (0, 0.07, d / 2 + 0.02), OAK)
    m.box((w, 0.8, d - 0.06), (0, 0.54, d / 2 - 0.03), OAK)
    m.sweep([(-w / 2 - 0.02, 0.14, d + 0.0), (w / 2 + 0.02, 0.14, d + 0.0)], [(-0.07, 0), (-0.04, 0.06), (0.02, 0.06), (0.02, 0)], OAK, caps=True)
    # Dado: blind lights, with a window in the middle onto the works
    face = rect(-w / 2, 0.2, w / 2, 0.92)
    holes = [rect(-0.42, 0.27, 0.42, 0.83)]
    for side in (-1, 1):
        q = lights(1.0, 4, 0.27, 0.84, 0.05)
        holes += [Polygon([(x + side * 1.03, y) for x, y in np.array(g.exterior.coords)]) for g in q.geoms]
    m.slab(face.difference(unary_union(holes)), 0.045, OAK, at=(0, 0, d - 0.02))
    m.slab(rect(-0.42, 0.27, 0.42, 0.83), 0.01, VOID, at=(0, 0, d - 0.055))
    m.sweep([(-w / 2 - 0.04, 0.95, 0), (-w / 2 - 0.04, 0.95, d + 0.03), (w / 2 + 0.04, 0.95, d + 0.03), (w / 2 + 0.04, 0.95, 0)], [(0.05, -0.05), (0.02, -0.04), (-0.04, 0.0), (-0.04, 0.045), (0.05, 0.045)], OAK, caps=True)
    m.box((w, 0.09, d), (0, 0.95, d / 2), OAK)
    # The stage with the dials
    m.box((w - 0.3, 2.62, d - 0.24), (0, 1.0 + 1.31, (d - 0.24) / 2), OAK)
    frame = rect(-DIAL - 0.1, DIAL_Y - DIAL - 0.1, DIAL + 0.1, DIAL_Y + DIAL + 0.1).difference(rect(-DIAL, DIAL_Y - DIAL, DIAL, DIAL_Y + DIAL))
    m.slab(frame, 0.09, OAK, at=(0, 0, d - 0.21))
    inner = [(-DIAL, DIAL_Y - DIAL), (DIAL, DIAL_Y - DIAL), (DIAL, DIAL_Y + DIAL), (-DIAL, DIAL_Y + DIAL)]
    m.sweep([(x, y, d - 0.165) for x, y in inner], [(-0.022, -0.02), (-0.022, 0.01), (0, 0.02), (0.022, 0.01), (0.022, -0.02)], GILT, up=(0, 0, 1), closed=True)
    ring = [(1.0 * math.cos(a), DIAL_Y + 1.0 * math.sin(a), d - 0.235) for a in np.linspace(0, 2 * math.pi, 72, endpoint=False)]
    m.sweep(ring, [(-0.02, -0.01), (-0.014, 0.014), (0, 0.02), (0.014, 0.014), (0.02, -0.01)], GILT, up=(0, 0, 1), closed=True)
    for sx in (-1, 1): # Buttresses beside it, with pinnacles
        x = sx * (w / 2 - 0.12)
        for y1, y2, a, b in ((1.0, 2.1, 0.24, d - 0.04), (2.1, 3.1, 0.2, d - 0.12), (3.1, 3.62, 0.17, d - 0.2)):
            m.box((a, y2 - y1, b), (x, (y1 + y2) / 2, b / 2), OAK)
            m.slab(Polygon([(0, 0), (0.1, 0), (0, 0.12)]), a, OAK, at=(x, y2, b - 0.1), basis=turn(y=-90))
            panel = opening(a / 2 - 0.05, y2 - 0.3, 0.1, y1 + 0.12, 0, 5)
            m.slab(panel.buffer(0.018).difference(panel), 0.02, OAK, at=(x, 0, b + 0.008))
        for sy in (-1, 1): # Small dials' rims
            r = [(sx * 0.9 + 0.265 * math.cos(a), DIAL_Y + sy * 0.9 + 0.265 * math.sin(a), d - 0.235) for a in np.linspace(0, 2 * math.pi, 40, endpoint=False)]
            m.sweep(r, [(-0.012, -0.01), (-0.008, 0.01), (0, 0.014), (0.008, 0.01), (0.012, -0.01)], GILT, up=(0, 0, 1), closed=True)
    # The balcony of the procession
    y = 3.62
    m.box((w - 0.1, 0.08, d + 0.04), (0, y, d / 2 + 0.02), OAK)
    m.sweep([(-w / 2 + 0.04, y - 0.02, 0), (-w / 2 + 0.04, y - 0.02, d + 0.03), (w / 2 - 0.04, y - 0.02, d + 0.03), (w / 2 - 0.04, y - 0.02, 0)], [(0.05, -0.08), (0.0, -0.05), (-0.04, 0.0), (-0.04, 0.05), (0.05, 0.05)], OAK, caps=True)
    m.box((w - 0.2, 0.98, 0.04), (0, y + 0.5, 0.02), OAK)
    for sx in (-1, 1):
        x = sx * 1.24
        front = rect(-0.24, y, 0.24, y + 0.72).difference(opening(0.13, y + 0.36, 0.22, y + 0.1, 0, 6))
        m.slab(front, 0.05, OAK, at=(x, 0, d - 0.04))
        m.slab(rect(-0.13, y + 0.04, 0.13, y + 0.6), 0.01, VOID, at=(x, 0, d - 0.075))
        m.slab(rect(0.0, y, d - 0.04, y + 0.72).difference(opening(0.17, y + 0.3, 0.2, y + 0.04, 0.32, 6)), 0.03, OAK, at=(x - sx * 0.225, 0, 0), basis=turn(y=-90))
        m.slab(rect(0.0, y, d - 0.04, y + 0.72), 0.03, OAK, at=(x + sx * 0.225, 0, 0), basis=turn(y=-90))
        m.slab(Polygon([(-0.28, 0), (0.28, 0), (0, 0.3)]).difference(foil(0, 0.1, 0.06, 3, math.pi / 2, 4)), 0.05, OAK, at=(x, y + 0.72, d - 0.04))
        for s2 in (-1, 1):
            half = Mesh().box((0.36, 0.025, d - 0.04), (0, 0, 0), OAK)
            m.placed(half, (x + s2 * 0.14, y + 0.86, d / 2 - 0.02), turn(z=-s2 * 47))
        m.lathe([[0, 0], [0.035, 0.0], [0.02, 0.03], [0.034, 0.05], [0.0, 0.11]], (x, y + 0.98, d - 0.04), GILT, 8)
    # A canopy on thin posts, with a gable for the bell
    for x in (-0.94, -0.5, 0.5, 0.94):
        m.lathe([[0.03, 0], [0.03, 0.03], [0.014, 0.05], [0.014, 0.6], [0.028, 0.64], [0.028, 0.66]], (x, y + 0.04, d - 0.03), GILT, 10)
    m.slab(rect(-0.99, y + 0.66, 0.99, y + 0.78).difference(unary_union([opening(0.18, y + 0.66, 0.08, y + 0.6, -0.72, 5), opening(0.18, y + 0.66, 0.08, y + 0.6, 0.72, 5), opening(0.44, y + 0.66, 0.1, y + 0.6, 0, 8)])), 0.05, OAK, at=(0, 0, d - 0.03))
    m.slab(rect(-0.99, 0.02, 0.99, d - 0.04), 0.03, OAK, at=(0, y + 0.77, 0), basis=turn(x=90) @ np.diag([1, 1, 1]))
    m.slab(Polygon([(-0.5, 0), (0.5, 0), (0, 0.27)]).difference(foil(0, 0.1, 0.075, 4, math.pi / 4, 4)), 0.045, OAK, at=(0, y + 0.78, d - 0.03))
    for s2 in (-1, 1):
        for k in range(4): # Crockets
            t = (k + 0.6) / 4.2
            m.ball((0.022, 0.016, 0.018), (s2 * 0.5 * (1 - t), y + 0.79 + 0.27 * t, d - 0.03), GILT, 7)
    return m


def write_all():
    flame = ROOT / "art/materials/cathedral_transept_flame.tres"
    flame.write_text('[gd_resource type="StandardMaterial3D" format=3]\n\n[resource]\nresource_name = "cathedral_transept_flame"\nalbedo_color = Color(1, 0.72, 0.4, 1)\nemission_enabled = true\nemission = Color(1, 0.62, 0.28, 1)\nemission_energy_multiplier = 2.2\n')
    write("transept_screen", {"screen": screen()})
    write("transept_booth", {"booth": booth()})
    write("transept_altar", {"altar": altar()})
    write("transept_emblems", bosses(), bake=3)
    write("transept_maren", {"maren": maren(), "maren_small": maren_small()}, bake=3)
    write("transept_ships", {"tall_ship": tall_ship(), "herring_boat": herring_boat(), "rowing_boat": rowing_boat()}, bake=3)
    write("transept_boat", {"boat": clock_boat(), "fisher": fisher()}, bake=3, lods=False)
    write("transept_clock", {"clock": clock()}, texel=0.05)


if __name__ == "__main__":
    write_all()
