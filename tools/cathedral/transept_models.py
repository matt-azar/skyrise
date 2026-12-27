#!/usr/bin/env python3
"""Builds the transept's own models: tools/cathedral/transept_models.py

transept_wood     parclose screens, the confessional and the front of the altars
transept_bosses   the roof bosses of Saint Peter's story, facing +Z. The people, the rooster and the sheep on them are
                  models of their own, which tools/floors/cathedral_transept.py puts there.
transept_clock    the clock's case, facing +Z
"""
from mesh import *

OAK, CARVED, IRON = "cathedral_oak_loose", "cathedral_carved_loose", "cathedral_iron"
GILT, BRASS, VOID, BLUE = (f"cathedral_transept_{q}" for q in ("gilt", "brass", "void", "blue"))
BOSS_GILT, BOSS_BLUE, BOSS_SILVER, BOSS_WOOD, BOSS_SEA, BOSS_GREEN = (f"cathedral_transept_boss_{q}" for q in ("gilt", "blue", "silver", "wood", "sea", "green"))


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
    for i in range(int(width / 0.18)): # Leaves along the top
        x = -width / 2 + 0.09 + i * 0.18
        m.slab(unary_union([rect(-0.09, 0, 0.09, 0.02), rect(-0.012, 0, 0.012, 0.05), foil(0, 0.075, 0.04, 3, math.pi / 2, 4)]), 0.035, OAK, at=(x, high, 0))
    for side in (-1, 1):
        m.box((0.1, high + 0.04, 0.12), (side * (width / 2 - 0.05), (high + 0.04) / 2, 0), OAK)
        m.lathe([[0.0, 0], [0.05, 0.0], [0.03, 0.03], [0.055, 0.075], [0.03, 0.13], [0.0, 0.17]], (side * (width / 2 - 0.05), high + 0.04, 0), OAK, 10)
    return m


def confessional(width=2.5, deep=0.95, high=2.3):
    """A confessional: the priest's seat, the place to kneel beside it, and a pierced panel between. Its back is at z = 0."""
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
    m.box((half * 2, 0.04, 0.42), (-width / 4, 0.42, 0.25), OAK) # The seat
    m.box((half * 2, 0.33, 0.03), (-width / 4, 0.245, 0.43), OAK)
    m.box((0.42, 0.1, 0.62), (0.36, 0.13, deep / 2 - 0.02), OAK) # The step to kneel on, and a rest for the arms
    m.box((0.2, 0.03, 0.62), (0.13, 0.84, deep / 2), OAK)
    for z in (-0.24, 0.24):
        m.slab(Polygon([(0, 0), (0.16, 0), (0, -0.2)]), 0.03, OAK, at=(0.03, 0.825, deep / 2 + z))
    m.box((0.12, high, 0.09), (0, high / 2, deep - 0.01), OAK)
    m.slab(rect(-width / 2 - 0.05, high, width / 2 + 0.05, high + 0.05), deep + 0.1, OAK, z=deep / 2)
    m.sweep([(-width / 2 - 0.05, high + 0.05, deep + 0.03), (width / 2 + 0.05, high + 0.05, deep + 0.03)], [(-0.05, 0), (-0.05, 0.05), (0, 0.09), (0.05, 0.09), (0.05, 0)], OAK, caps=True)
    n = 11
    for i in range(n):
        x = -width / 2 + width * (i + 0.5) / n
        if i == n // 2: # The cross stands there.
            continue
        m.slab(unary_union([opening(0.09, 0.09, 0.13, 0, 0, 4)]).difference(foil(0, 0.1, 0.055, 3, math.pi / 2, 3)), 0.03, OAK, at=(x, high + 0.13, deep + 0.03))
    m.slab(unary_union([rect(-0.022, 0, 0.022, 0.34), rect(-0.11, 0.19, 0.11, 0.234)]), 0.035, OAK, at=(0, high + 0.12, deep + 0.03))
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


def boat(long, wide, deep):
    m = Mesh()
    hull(m, long, wide, deep, BOSS_WOOD)
    return m


def key(m, lean, material, z):
    """One of Saint Peter's keys, its wards at the top."""
    own = Mesh()
    own.tube([(0, -0.17, 0), (0, 0.34, 0)], 0.02, material, 10)
    own.tube([(0.062 * math.cos(a), -0.235 + 0.062 * math.sin(a), 0) for a in np.linspace(0, 2 * math.pi, 21)], 0.018, material, 8, caps=False)
    for y in (-0.15, 0.13):
        own.ball((0.03, 0.02, 0.03), (0, y, 0), material, 10)
    own.slab(rect(0.0, 0.17, 0.15, 0.31).difference(unary_union([rect(0.05, 0.225, 0.075, 0.33), rect(0.095, 0.15, 0.12, 0.25)])), 0.03, material)
    return m.placed(own, (0, 0, z), turn(z=-lean) @ np.diag([1 if lean > 0 else -1, 1, 1]))


def sea(m, rows, z=0.03):
    for i, (y, w, high) in enumerate(rows):
        m.slab(wave_line(y, w, high, 6, 0.07, i * 1.5).buffer(0.008), 0.05, BOSS_SEA, z=z + 0.035 * i)


def bosses():
    """The stones of the vault. `STAND` in the floor's file puts the figures in front of them."""
    made = {}
    r = 0.52
    for n in range(1, 8):
        m = Mesh()
        m.lathe([[0, -0.14], [r * 0.6, -0.14], [r * 0.96, -0.05], [r, -0.02], [r, 0.02], [r - 0.05, 0.045], [r - 0.075, 0.03], [r - 0.09, 0.0]], (0, 0, 0), CARVED, 40, turn(x=90))
        m.slab(Point(0, 0).buffer(r - 0.08, 10), 0.02, BOSS_BLUE, z=0.0)
        for i in range(20): # A wreath of leaves, each bent forward at its tip
            a = 2 * math.pi * i / 20
            rows = [[(x * w, y, z + 0.018 * (1 - x * x)) for x in (-1, -0.5, 0, 0.5, 1)] for y, w, z in ((0, 0.018, 0.02), (0.035, 0.05, 0.035), (0.075, 0.056, 0.055), (0.115, 0.034, 0.07), (0.145, 0.004, 0.062))]
            m.placed(Mesh().grid(rows, BOSS_GILT, flip=True), (-(r - 0.06) * math.sin(a), (r - 0.06) * math.cos(a), 0), turn(z=math.degrees(a) + 28))
        if n == 1: # The calling: the shore on the left, and a boat
            sea(m, [(-0.22, 0.4, 0.05), (-0.29, 0.34, 0.05)])
            m.placed(boat(0.5, 0.17, 0.12), (0.13, -0.2, 0.09))
        elif n == 2: # The catch: a boat, and the net
            m.placed(boat(0.62, 0.2, 0.13), (0, -0.05, 0.09))
            sea(m, [(-0.16, 0.42, 0.045), (-0.36, 0.26, 0.05)], 0.02)
            for k in range(5):
                m.tube([(-0.2 + 0.1 * k, -0.02, 0.2), (-0.15 + 0.075 * k, -0.2, 0.15), (-0.03 + 0.015 * k, -0.36, 0.11)], 0.005, BOSS_GILT, 6)
            for k, w in ((0.09, 0.175), (0.17, 0.155), (0.25, 0.115)):
                m.tube([(x * w, -0.02 - k - 0.03 * (1 - x * x), 0.18 - 0.2 * k) for x in np.linspace(-1, 1, 7)], 0.005, BOSS_GILT, 6)
        elif n == 3: # Walking on the water
            sea(m, [(-0.2, 0.42, 0.05), (-0.28, 0.36, 0.055), (-0.35, 0.27, 0.05)], 0.05)
        elif n == 4: # The keys. The pendulum's wire comes down through the middle.
            key(m, 38, BOSS_GILT, 0.05)
            key(m, -38, BOSS_SILVER, 0.085)
        elif n == 5: # The rooster, on a rail
            m.box((0.5, 0.035, 0.05), (0, -0.22, 0.09), BOSS_WOOD)
        elif n == 6:
            m.slab(Point(0, 0).buffer(r - 0.1, 12).intersection(rect(-1, -1, 1, -0.26)), 0.16, BOSS_GREEN, z=0.08)
        else: # The prison: chains, open at the end
            m.slab(Point(0, 0).buffer(r - 0.1, 12).intersection(rect(-1, -1, 1, -0.28)), 0.16, CARVED, z=0.08)
            for side in (-1, 1):
                for k in range(5):
                    link = [(0.02 * math.cos(a), 0.034 * math.sin(a), 0) for a in np.linspace(0, 2 * math.pi, 13)]
                    m.placed(Mesh().tube(link, 0.007, IRON, 6, caps=False), (side * (0.36 - 0.012 * k), 0.17 - 0.052 * k, 0.04), turn(y=90 * (k % 2)))
        made[f"boss_{n}"] = m
    return made


DIAL_Y, DIAL = 2.27, 1.2 # Middle of the great dial and half its side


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
    write("transept_screen", {"screen": screen()})
    write("transept_booth", {"booth": confessional()})
    write("transept_altar", {"altar": altar()})
    write("transept_bosses", bosses(), bake=3)
    write("transept_clock", {"clock": clock()}, texel=0.05)


if __name__ == "__main__":
    write_all()
