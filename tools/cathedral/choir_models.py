#!/usr/bin/env python3
"""Carves the choir's woodwork and stone: the screen, the stalls' ends and misericords, the gull, the
throne, the reredos and the altar. Run it, then import.

  python3 tools/cathedral/choir_models.py

Writes art/models/cathedral/choir_*.glb. Misericords are made upright, facing +Z, as they are seen when
the seat is tipped up. Every carved creature is seen from behind, asleep or hooded.
"""
import sys

from mesh import *

OAK, OAK_FIXED, STONE, GILT = "cathedral_oak_loose", "cathedral_oak", "cathedral_carved", "cathedral_choir_gilt"
WORN = "cathedral_choir_worn" # Oak that hands have paled, and without the planks' joints
BLUE, SHADE = "cathedral_choir_blue", "cathedral_choir_shade" # Saint Maren's blue, and the dark in a carved recess
R3 = np.eye(3)


_foil = foil


# Few steps in the curves: the whole choir may add 60,000 triangles to a view down the nave.
def foil(x, y, r, lobes=4, turn=0.0, steps=3): return _foil(x, y, r, lobes, turn, steps).simplify(r * 0.03)
def lancet(x, half, sill, spring, rise, steps=5): return opening(half, spring, rise, sill, x, steps)
def ring(shape, by): return shape.buffer(by, quad_segs=3).difference(shape)


def molded(m, shape, material, depth, z=0.0, edge=0.014):
    """A cut slab with a raised lip round its openings, on both faces."""
    m.slab(shape, depth, material, z)
    for hole in [h for part in (shape.geoms if hasattr(shape, "geoms") else [shape]) for h in part.interiors]:
        outer = Polygon(hole).buffer(edge, join_style=2).simplify(0.002)
        for side in (1, -1): # Only the lip's face and its outer edge: the opening's own sides carry on into it.
            m.slab(outer.difference(Polygon(hole)), 0.014, material, z + side * (depth / 2 + 0.005), faces="front" if side > 0 else "back")


def boat(m, at, material, long=0.2, basis=None, sail=True):
    """A small open boat, seen from the side."""
    own = Mesh()
    rows = []
    for t in np.linspace(-1, 1, 9):
        wide, sheer = 0.17 * (1 - abs(t) ** 2.4) + 0.004, 0.16 + 0.10 * t * t
        rows.append([(t * 0.5, sheer - (sheer - 0.02 * abs(t)) * (1 - math.cos(a)) * 0 - (0.2 * (1 - 0.35 * t * t)) * math.sin(a), wide * math.cos(a)) for a in np.linspace(0, math.pi, 7)])
    own.grid(rows, material, flip=True)
    own.grid([[(q[0][0], q[0][1] - 0.03, q[0][2] * 0.86), (q[0][0], q[0][1] - 0.03, -q[0][2] * 0.86)] for q in rows], material)
    if sail:
        own.tube([(0.02, 0.1, 0), (0.02, 0.86, 0)], 0.014, material, 6)
        leaf = [[(0.02 + (0.36 * (1 - v)) * u, 0.24 + v * 0.58 - 0.02 * u, 0.09 * math.sin(math.pi * u) * (1 - v) + 0.01) for u in np.linspace(0, 1, 5)] for v in np.linspace(0, 1, 5)]
        own.grid(leaf, material).grid(leaf, material, flip=True)
        leaf = [[(0.0 - (0.26 * (1 - v)) * u, 0.24 + v * 0.46, 0.07 * math.sin(math.pi * u) * (1 - v)) for u in np.linspace(0, 1, 4)] for v in np.linspace(0, 1, 4)]
        own.grid(leaf, material).grid(leaf, material, flip=True)
    m.placed(own, at, basis, long)


def screen():
    """5.74 m from pier to pier. The way through is 2.6 m wide, and what is above the rail is mostly air."""
    m, wide, half = Mesh(), 2.87, 1.32
    for s in (-1, 1):
        mid = s * (half + wide) / 2
        body = rect(mid - 0.775, 0.0, mid + 0.775, 3.42)
        cuts = []
        for i in (-1, 0, 1):
            x = mid + i * 0.485
            cuts.append(lancet(x, 0.195, 1.12, 2.42, 0.42))
        for i in (-0.5, 0.5):
            cuts.append(foil(mid + i * 0.485, 3.06, 0.15, 4, math.pi / 4))
        for i in (-1, 1):
            cuts.append(foil(mid + i * 0.60, 3.10, 0.085, 3, math.pi / 2))
        for i in (-1.5, -0.5, 0.5, 1.5): # Pierced below the rail, so that a child can see through.
            cuts.append(foil(mid + i * 0.36, 0.83, 0.115, 4, 0))
        molded(m, body.difference(unary_union(cuts)), OAK_FIXED, 0.055)
        for i in (-1.5, -0.5, 0.5, 1.5): # Linenfold in the panels at the bottom
            for z in (0.034, -0.034):
                for k in range(-3, 4):
                    m.box((0.026, 0.42 - 0.02 * abs(k), 0.022 - 0.004 * (k % 2)), (mid + i * 0.36 + k * 0.038, 0.37, z), OAK_FIXED)
        for x in (mid - 0.775, mid + 0.775): # Posts
            m.box((0.10, 3.42, 0.13), (x, 1.71, 0), OAK_FIXED)
            for y in (0.06, 1.05):
                m.box((0.15, 0.12 if y < 1 else 0.05, 0.18), (x, y, 0), OAK_FIXED)
        m.sweep([(mid - 0.78, 1.05, 0), (mid + 0.78, 1.05, 0)], [(-0.07, 0), (-0.05, 0.035), (0.05, 0.035), (0.07, 0), (0.05, -0.02), (-0.05, -0.02)], OAK_FIXED)
        m.box((1.55, 0.13, 0.10), (mid, 0.065, 0), OAK_FIXED)
    # The arch over the way through, open tracery in its corners
    solid = rect(-half, 2.2, half, 3.42)
    hole = opening(half - 0.05, 2.2, 1.0, 2.1, 0, 9)
    corner = [foil(s * 1.02, 3.17, 0.17, 3, math.pi / 2 + s * 0.5) for s in (-1, 1)] + [foil(s * 0.70, 3.30, 0.075, 4, 0) for s in (-1, 1)]
    molded(m, solid.difference(hole).difference(unary_union(corner)), OAK_FIXED, 0.055)
    m.sweep([(x, y, 0) for x, y in arch(half - 0.05, 1.0, (0, 2.2), 9)], [(-0.05, 0), (-0.03, 0.03), (0.03, 0.03), (0.05, 0), (0.03, -0.02), (-0.03, -0.02)], OAK_FIXED)
    for i, (x, y) in enumerate(pointed(half - 0.05, 1.0, 10)[1:-1]): # Leaves climbing the arch
        for s in (-1, 1):
            m.ball((0.035, 0.03, 0.03), (s * (x + 0.045), 2.2 + y + 0.045, 0), OAK_FIXED, 6)
    # The beam that is all there is of a loft: waves, and Maren's twelve boats
    m.sweep([(-wide, 3.5, 0), (wide, 3.5, 0)], [(-0.09, -0.08), (-0.11, -0.03), (-0.08, 0.0), (-0.08, 0.05), (-0.13, 0.09), (-0.13, 0.12), (0.13, 0.12), (0.13, 0.09), (0.08, 0.05), (0.08, 0.0), (0.11, -0.03), (0.09, -0.08)], OAK_FIXED)
    top, waves = 3.62, []
    n = 120
    xs = np.linspace(-wide, wide, n + 1)
    crest = [(x, 0.05 + 0.035 * abs(math.sin(x * math.pi / 0.478)) ** 0.7) for x in xs]
    m.slab(Polygon([(-wide, 0), *crest, (wide, 0)]), 0.05, OAK_FIXED, at=(0, top, 0))
    for i in range(12):
        x = (i - 5.5) * 0.478
        if i != 9: # One mooring is empty, and has been carved that way.
            boat(m, (x, top + 0.045, 0), OAK_FIXED, 0.33, turn(0, 180 if i % 5 == 2 else 0, [2, -3, 1, 4, -2, 3, -4, 0, 2, 0, -1, 3][i]))
    return m


def poppyhead(m, x, y, z, material, basis=R3):
    """The leaves on top of a bench end."""
    leaf = unary_union([Point(0, 0.10).buffer(0.052, 5), Point(-0.062, 0.05).buffer(0.042, 5), Point(0.062, 0.05).buffer(0.042, 5), Polygon([(-0.03, -0.03), (0.03, -0.03), (0.04, 0.09), (0, 0.185), (-0.04, 0.09)])]).difference(unary_union([Point(s * 0.052, 0.055).buffer(0.012, 4) for s in (-1, 1)]))
    m.slab(leaf, 0.055, material, at=(x, y, z), basis=basis)
    m.ball((0.03, 0.05, 0.042), (x, y + 0.085, z), material, 8)


def stall_end():
    """The end of a row, in the plane of z and y: it stands on the stalls' step. x is outward."""
    m = Mesh()
    out = Polygon([(0, 0), (0.62, 0), (0.62, 0.42), (0.55, 0.50), (0.50, 0.62), (0.50, 0.86), (0.54, 0.94), (0.50, 1.0), (0.36, 1.0), (0.30, 1.12), (0.22, 1.30), (0.14, 1.36), (0, 1.36)])
    panel = opening(0.13, 0.62, 0.22, 0.16, 0.26)
    turned = turn(0, -90)
    m.slab(out, 0.07, OAK_FIXED, basis=turned)
    for s in (-1, 1):
        m.slab(ring(panel, 0.02), 0.02, OAK_FIXED, basis=turned, at=(s * 0.04, 0, 0))
        m.slab(foil(0.26, 0.60, 0.075, 4).buffer(0), 0.018, OAK_FIXED, basis=turned, at=(s * 0.04, 0, 0))
        boat(m, (s * 0.038, 0.24, 0.26), OAK_FIXED, 0.19, turn(0, 90))
    poppyhead(m, 0, 1.36, 0.08, OAK_FIXED, turned)
    return m


def stall_back(pitch, count):
    """The boards behind the seats, with blind arches, and a cap to rest the head against."""
    m, long = Mesh(), pitch * count
    m.slab(rect(-long / 2, 0, long / 2, 1.30), 0.035, OAK_FIXED, 0.0175)
    m.sweep([(-long / 2, 1.30, 0.03), (long / 2, 1.30, 0.03)], [(-0.045, -0.03), (-0.045, 0.02), (-0.02, 0.05), (0.05, 0.05), (0.075, 0.02), (0.055, -0.01), (0.03, -0.03)], OAK_FIXED)
    for i in range(count):
        x = (i - (count - 1) / 2) * pitch
        pair = unary_union([lancet(x + s * 0.145, 0.12, 0.60, 0.98, 0.17) for s in (-1, 1)])
        for z in (0.0355, -0.0005): # What shows in the arches is darker than their edges.
            m.slab(rect(x - 0.29, 0.58, x + 0.29, 1.23), 0.0012, SHADE, z, faces="front" if z > 0 else "back")
        for z in (0.043, -0.008):
            m.slab(rect(x - 0.30, 0.56, x + 0.30, 1.24).difference(pair).difference(foil(x, 1.165, 0.05, 4)), 0.018, OAK_FIXED, z)
    return m


def stall_arm():
    """Between two seats: a shaped board with a knob worn by hands. In the plane of z and y."""
    m = Mesh()
    out = Polygon([(0, 0), (0.30, 0), (0.33, 0.30), (0.46, 0.42), (0.47, 0.52), (0.40, 0.58), (0.36, 0.70), (0.42, 0.80), (0.52, 0.86), (0.53, 0.92), (0.46, 0.95), (0, 0.95)])
    m.slab(out, 0.045, OAK_FIXED, basis=turn(0, -90))
    m.sweep([(0, 0.955, 0.02), (0, 0.955, 0.50)], [(-0.05, -0.012), (-0.05, 0.012), (0.05, 0.012), (0.05, -0.012)], OAK_FIXED, caps=True)
    m.ball((0.045, 0.04, 0.05), (0, 0.93, 0.51), OAK_FIXED, 10)
    m.ball((0.034, 0.04, 0.04), (0, 0.47, 0.46), OAK_FIXED, 8)
    return m


def desk(long, bays):
    """The desk before the stalls, sloped for books, with arches cut through its front."""
    m = Mesh()
    cuts = [q for i in range(bays * 2) for q in [lancet((i - bays + 0.5) * long / bays / 2, 0.105, 0.30, 0.62, 0.15)]]
    body = rect(-long / 2, 0, long / 2, 0.90).difference(unary_union(cuts))
    m.slab(body, 0.035, OAK_FIXED, 0.24)
    m.slab(rect(-long / 2, 0.22, long / 2, 0.86), 0.012, SHADE, 0.216) # Backed, so that nobody's feet show.
    m.sweep([(-long / 2, 0.20, 0.25), (long / 2, 0.20, 0.25)], [(-0.0, -0.02), (0.02, -0.02), (0.035, 0), (0.02, 0.02), (0, 0.02)], OAK_FIXED)
    m.box((long, 0.03, 0.30), (0, 0.93, 0.13), OAK_FIXED, turn(-12))
    m.box((long, 0.028, 0.022), (0, 0.918, -0.005), OAK_FIXED, turn(-12))
    m.box((long, 0.025, 0.07), (0, 0.972, 0.285), OAK_FIXED)
    for i in range(bays + 1):
        x = (i - bays / 2) * long / bays
        m.slab(Polygon([(0.0, 0), (0.25, 0), (0.25, 0.95), (0.0, 0.895), (0.05, 0.75), (0.05, 0.2)]), 0.045, OAK_FIXED, basis=turn(0, -90), at=(x, 0, 0))
    return m


# Misericords. Each fits a space 0.34 wide, 0.17 high and 0.09 deep, over the middle of the ledge.

def ledge():
    """What every one of them has: the small shelf for leaning on, and a leaf at each side."""
    m = Mesh()
    lip = [(-0.21, 0), (-0.19, 0.055), (-0.10, 0.10), (0, 0.115), (0.10, 0.10), (0.19, 0.055), (0.21, 0)]
    m.slab(Polygon(lip), 0.03, OAK, basis=turn(90), at=(0, 0.105, 0))
    m.slab(Polygon([(x * 0.86, y * 0.8) for x, y in lip]), 0.03, OAK, basis=turn(90), at=(0, 0.082, 0))
    for s in (-1, 1):
        for k, (dx, dy, r) in enumerate(((0.0, 0.0, 0.032), (0.028, 0.022, 0.024), (-0.022, 0.026, 0.022), (0.022, -0.026, 0.022), (-0.02, -0.022, 0.02))):
            m.ball((r, r, 0.016), (s * (0.232 + dx), 0.02 + dy, 0.004), OAK, 8)
        m.tube([(s * 0.16, 0.095, 0.02), (s * 0.20, 0.085, 0.018), (s * 0.225, 0.05, 0.012)], 0.008, OAK, 6)
    return m


def worn(m):
    m.parts = {WORN if key == OAK else key: parts for key, parts in m.parts.items()}
    return m


def waves(m, y=-0.055, wide=0.15, rows=2):
    for r in range(rows):
        xs = np.linspace(-wide, wide, 25)
        m.tube([(x, y - r * 0.022 + 0.008 * math.sin(x * 70 + r * 2), 0.012 + 0.01 * r) for x in xs], 0.0085, OAK, 6)


def hooded(m, x, y, z, size=1.0, lean=0.0):
    """A person in a hood, from behind."""
    b = turn(0, 0, lean)
    m.lathe([(0.0, 0), (0.044, 0), (0.046, 0.02), (0.034, 0.06), (0.026, 0.082), (0.012, 0.09), (0, 0.092)], (x, y, z), OAK, 12, basis=b, scale=(size,) * 3)
    top = b @ np.array([0, 0.104 * size, 0]) + (x, y, z)
    m.ball((0.021 * size, 0.026 * size, 0.023 * size), top, OAK, 10)


def mis_boat(m, sail=True):
    boat(m, (0, -0.035, 0.03), OAK, 0.17, turn(0, 0, -5), sail)
    waves(m)
def mis_empty(m): # The twelfth, with its oar shipped and nobody in it
    boat(m, (0, -0.02, 0.03), OAK, 0.22, turn(10, 0, 4), False)
    m.tube([(-0.09, 0.012, 0.055), (0.12, 0.038, 0.045)], 0.004, OAK, 6)
    waves(m, -0.04, 0.16, 2)
def mis_gull(m, flip=1):
    m.ball((0.062, 0.030, 0.030), (0, 0.0, 0.03), OAK, 14)
    m.ball((0.022, 0.021, 0.02), (flip * 0.062, 0.028, 0.034), OAK, 10)
    m.lathe([(0.008, 0), (0.0065, 0.018), (0, 0.032)], (flip * 0.08, 0.028, 0.034), OAK, 8, basis=turn(0, 0, -flip * 100))
    for s in (-1, 1): # Wings up
        wing = [[(-flip * 0.01 + s * (0.015 + 0.125 * u), 0.012 + 0.055 * math.sin(u * 2.4) - 0.05 * v * (1 - 0.5 * u), 0.03 + 0.012 * math.sin(v * 3) - 0.01 * u) for v in np.linspace(0, 1, 5)] for u in np.linspace(0, 1, 8)]
        m.grid(wing, OAK, flip=s > 0).grid(wing, OAK, flip=s < 0)
        for k in range(4):
            m.tube([(-flip * 0.01 + s * (0.05 + 0.02 * k), 0.045 - 0.006 * k, 0.042), (-flip * 0.01 + s * (0.062 + 0.026 * k), 0.012 - 0.002 * k, 0.034)], 0.0045, OAK, 5)
    waves(m, -0.05)
def mis_cat(m): # Asleep, nose under tail
    t = np.linspace(0.3, 5.6, 16)
    m.tube([(0.055 * math.cos(a), -0.012 + 0.038 * math.sin(a), 0.03) for a in t], [0.027 + 0.012 * math.sin(q) for q in np.linspace(0.2, 2.9, 16)], OAK, 12)
    m.ball((0.028, 0.024, 0.024), (0.050, 0.004, 0.052), OAK, 12)
    for s in (-1, 1):
        m.lathe([(0.009, 0), (0, 0.018)], (0.052 + s * 0.014, 0.022, 0.056), OAK, 6, basis=turn(0, 0, -s * 14))
    m.tube([(0.03, -0.052, 0.045), (0.065, -0.046, 0.058), (0.088, -0.02, 0.058), (0.078, 0.004, 0.066)], [0.012, 0.012, 0.010, 0.006], OAK, 8)
    m.tube([(x, -0.062 + 0.004 * math.sin(x * 90), 0.02) for x in np.linspace(-0.13, 0.13, 21)], 0.011, OAK, 6) # A cushion's cord
def mis_cook(m): # From behind, at the pot, tasting
    hooded(m, -0.055, -0.068, 0.03, 1.15, -6)
    m.lathe([(0, 0), (0.03, 0), (0.046, 0.018), (0.047, 0.04), (0.036, 0.055), (0.042, 0.062), (0, 0.062)], (0.055, -0.058, 0.03), OAK, 14)
    m.tube([(-0.025, 0.01, 0.05), (0.01, 0.018, 0.055), (0.045, 0.03, 0.04), (0.052, 0.002, 0.035)], 0.0055, OAK, 6)
    for s in (-1, 1):
        m.tube([(0.055 + s * 0.02, -0.068, 0.04), (0.055 + s * 0.035, -0.055, 0.045)], 0.008, OAK, 6)
    for i in range(3): # Steam
        m.tube([(0.04 + i * 0.022 + 0.006 * math.sin(k * 1.4 + i), 0.02 + k * 0.011, 0.025) for k in range(6)], 0.003, OAK, 5)
    m.ball((0.012, 0.018, 0.008), (-0.115, 0.01, 0.015), OAK, 8)
    m.tube([(-0.115, 0.03, 0.015), (-0.115, 0.06, 0.012)], 0.004, OAK, 5)
def mis_bell(m):
    m.lathe([(0, 0), (0.058, 0), (0.056, 0.012), (0.042, 0.032), (0.032, 0.062), (0.026, 0.082), (0.012, 0.092), (0, 0.094)], (0, -0.055, 0.03), OAK, 18)
    m.ball(0.012, (0, -0.062, 0.03), OAK, 8)
    for s in (-1, 1):
        m.tube([(0, 0.045, 0.03), (s * 0.05, 0.03, 0.03), (s * 0.085, 0.045, 0.028), (s * 0.115, 0.01, 0.024), (s * 0.095, -0.03, 0.02), (s * 0.115, -0.06, 0.016)], 0.007, OAK, 6)
def mis_lamp(m):
    m.lathe([(0, 0), (0.030, 0), (0.030, 0.008), (0.012, 0.016), (0.010, 0.03), (0.034, 0.045), (0.040, 0.06), (0.030, 0.068), (0, 0.068)], (0, -0.075, 0.03), OAK, 14)
    m.lathe([(0.007, 0), (0.016, 0.018), (0.010, 0.04), (0, 0.062)], (0, -0.006, 0.034), OAK, 10)
    for i in range(9):
        a = math.radians(-20 + i * 27.5)
        m.tube([(0.035 * math.cos(a), 0.018 + 0.035 * math.sin(a), 0.016), ((0.075 + 0.02 * (i % 2)) * math.cos(a), 0.018 + (0.062 + 0.012 * (i % 2)) * math.sin(a), 0.010)], [0.005, 0.002], OAK, 5)
def mis_fish(m):
    for i, (x, y, s) in enumerate(((-0.03, 0.025, 1), (0.035, -0.012, -1), (-0.025, -0.048, 1))):
        n = np.linspace(0, 1, 9)
        m.tube([(x + s * (0.075 - 0.13 * q), y + 0.006 * math.sin(q * 6), 0.028) for q in n], [0.004 + 0.021 * math.sin(math.pi * q ** 0.7) for q in n], OAK, 10)
        m.slab(Polygon([(0, 0), (s * -0.034, 0.024), (s * -0.024, 0), (s * -0.034, -0.024)]), 0.010, OAK, at=(x - s * 0.052, y, 0.028))
        m.ball(0.004, (x + s * 0.062, y + 0.006, 0.045), OAK, 6)
def mis_owl(m): # A bird that keeps awake, seen from the back
    m.lathe([(0, 0), (0.03, 0.004), (0.045, 0.035), (0.04, 0.072), (0.032, 0.085), (0.036, 0.10), (0.028, 0.122), (0, 0.128)], (0, -0.065, 0.028), OAK, 16, scale=(1, 1, 0.8))
    for r in range(4):
        for k in range(-2, 3):
            m.ball((0.010, 0.013, 0.006), (k * 0.016 + (r % 2) * 0.008, -0.045 + r * 0.021, 0.028 + 0.034 * math.cos(k * 0.42)), OAK, 6)
    for s in (-1, 1):
        m.lathe([(0.009, 0), (0, 0.02)], (s * 0.022, 0.05, 0.028), OAK, 6, basis=turn(0, 0, -s * 22))
        m.tube([(s * 0.03, -0.062, 0.03), (s * 0.13, -0.052, 0.02)], [0.012, 0.007], OAK, 7)
        for k in range(3):
            m.ball((0.014, 0.009, 0.006), (s * (0.07 + 0.025 * k), -0.038 + 0.014 * (k % 2), 0.02), OAK, 6)
def mis_snail(m):
    t = np.linspace(0, 4.6 * math.pi, 44)
    m.tube([((0.006 + 0.0031 * a) * math.cos(a) - 0.015, 0.0 + (0.006 + 0.0031 * a) * math.sin(a), 0.045 - 0.0012 * a) for a in t], 0.0045 + 0.0007 * t, OAK, 8)
    m.tube([(-0.085, -0.056, 0.022), (-0.03, -0.056, 0.03), (0.045, -0.052, 0.03), (0.078, -0.03, 0.032), (0.086, 0.0, 0.034)], [0.006, 0.014, 0.017, 0.013, 0.010], OAK, 10)
    for s in (-1, 1):
        m.tube([(0.086, 0.0, 0.034), (0.092 + s * 0.012, 0.034, 0.034 + s * 0.005)], 0.003, OAK, 5)
def mis_loaves(m):
    m.lathe([(0, 0), (0.05, 0), (0.064, 0.03), (0.07, 0.05), (0.066, 0.056), (0, 0.05)], (0, -0.07, 0.03), OAK, 18)
    for y in (0.012, 0.028, 0.044):
        t = np.linspace(-1.5, 1.5, 15)
        m.tube([((0.055 + y * 0.28) * math.sin(a), -0.07 + y + 0.003 * math.sin(a * 14), 0.03 + (0.055 + y * 0.28) * math.cos(a)) for a in t], 0.0045, OAK, 5)
    for x, y, a in ((-0.034, -0.004, 12), (0.030, -0.002, -10), (0.0, 0.022, 3)):
        m.ball((0.036, 0.021, 0.026), (x, y, 0.03), OAK, 12)
        for k in (-1, 0, 1):
            m.tube([(x + k * 0.014 - 0.005, y + 0.010, 0.052), (x + k * 0.014 + 0.005, y + 0.018, 0.045)], 0.003, OAK, 5)
def mis_sleeper(m): # A chorister, asleep on his book
    hooded(m, -0.02, -0.066, 0.03, 1.1, -38)
    m.box((0.10, 0.018, 0.05), (0.075, -0.045, 0.03), OAK, turn(0, 8, 4))
    m.box((0.085, 0.014, 0.044), (0.075, -0.029, 0.03), OAK, turn(0, -6, 2))
    m.tube([(-0.02, -0.01, 0.052), (0.03, -0.02, 0.058), (0.075, -0.016, 0.05)], [0.012, 0.011, 0.009], OAK, 7)
    m.box((0.27, 0.012, 0.05), (0, -0.071, 0.028), OAK)
def mis_mouse(m): # With a candle end it has stolen
    m.ball((0.046, 0.030, 0.026), (-0.02, -0.035, 0.03), OAK, 12)
    m.lathe([(0.022, 0), (0.017, 0.02), (0.005, 0.042), (0, 0.045)], (0.018, -0.028, 0.032), OAK, 10, basis=turn(0, 0, -72))
    for s in (-1, 1):
        m.ball((0.014, 0.016, 0.005), (0.018 + s * 0.006, -0.002 + 0.002 * s, 0.032 + s * 0.013), OAK, 8)
    m.tube([(-0.062, -0.045, 0.03), (-0.10, -0.055, 0.032), (-0.125, -0.03, 0.03), (-0.11, 0.0, 0.026), (-0.135, 0.02, 0.02)], [0.007, 0.006, 0.005, 0.004, 0.002], OAK, 7)
    m.lathe([(0.015, 0), (0.015, 0.055), (0.012, 0.058), (0, 0.055)], (0.088, -0.062, 0.03), OAK, 12)
    m.lathe([(0.004, 0), (0.009, 0.012), (0, 0.032)], (0.088, 0.0, 0.03), OAK, 8)
    m.lathe([(0, 0), (0.032, 0), (0.034, 0.008), (0, 0.006)], (0.088, -0.068, 0.03), OAK, 12)
def mis_shoes(m): # The organist's
    for s in (-1, 1):
        b = turn(0, 0, s * 9)
        at = np.array((s * 0.036, -0.05, 0.03))
        n = np.linspace(0, 1, 9)
        m.tube([at + b @ np.array((s * 0.004, 0.10 * q - 0.012, 0.004)) for q in n], [0.004 + 0.021 * math.sin(math.pi * min(1, 0.15 + 0.85 * q)) ** 0.6 for q in n], OAK, 10)
        m.box((0.030, 0.022, 0.028), at + b @ np.array((0, -0.016, 0.0)), OAK, b)
        m.tube([at + b @ np.array((-0.014, 0.035, 0.026)), at + b @ np.array((0.014, 0.035, 0.026))], 0.004, OAK, 6)
    for s in (-1, 1): # Notes falling off the stave
        m.ball((0.011, 0.008, 0.006), (s * 0.11, -0.03 + s * 0.02, 0.014), OAK, 8)
        m.tube([(s * 0.11 + 0.010, -0.03 + s * 0.02, 0.014), (s * 0.11 + 0.010, 0.02 + s * 0.02, 0.014)], 0.003, OAK, 5)
def mis_seal(m):
    n = np.linspace(0, 1, 12)
    m.tube([(-0.10 + 0.17 * q, -0.045 + 0.075 * q ** 2.6, 0.03) for q in n], [0.006 + 0.032 * math.sin(math.pi * (0.06 + 0.80 * q)) for q in n], OAK, 12)
    m.ball((0.024, 0.022, 0.022), (0.076, 0.036, 0.032), OAK, 12)
    for s in (-1, 1):
        m.slab(Polygon([(0, 0), (-0.04, s * 0.022), (-0.046, s * 0.004)]), 0.01, OAK, at=(-0.092, -0.045, 0.03))
    m.slab(Polygon([(0, 0), (0.028, -0.035), (0.005, -0.04), (-0.014, -0.004)]), 0.012, OAK, at=(0.025, -0.03, 0.055))
    waves(m, -0.078, 0.14, 1)
def mis_knot(m): # A rope tied in a figure of eight, and the hands' wear on it
    t = np.linspace(0, 2 * math.pi, 41)
    m.tube([(0.095 * math.sin(a), 0.004 + 0.052 * math.sin(2 * a), 0.03 + 0.012 * math.cos(3 * a)) for a in t], 0.012, OAK, 9)
    m.tube([(0.0, -0.075, 0.02), (0.012, -0.04, 0.03), (0.0, 0.0, 0.046), (-0.01, 0.04, 0.03), (0.0, 0.078, 0.02)], 0.011, OAK, 8)


MISERICORDS = {"boat": mis_boat, "gull": mis_gull, "cat": mis_cat, "cook": mis_cook, "bell": mis_bell, "lamp": mis_lamp, "fish": mis_fish, "owl": mis_owl, "snail": mis_snail, "loaves": mis_loaves,
    "sleeper": mis_sleeper, "mouse": mis_mouse, "shoes": mis_shoes, "seal": mis_seal, "knot": mis_knot, "empty": mis_empty}


def gull_lectern():
    """A gull with its wings half open, and the book on its back. It faces -Z, away from the reader."""
    m = Mesh()
    m.lathe([(0, 0), (0.30, 0), (0.30, 0.05), (0.26, 0.08), (0.20, 0.10), (0.12, 0.16), (0.07, 0.22), (0.055, 0.32), (0.075, 0.36), (0.055, 0.40), (0.045, 0.66), (0.07, 0.72), (0.10, 0.76), (0.06, 0.80), (0.05, 0.84), (0, 0.84)], (0, 0, 0), OAK_FIXED, 20)
    for i in range(3):
        a = 2 * math.pi * i / 3 + 0.5
        m.tube([(0.20 * math.sin(a), 0.10, 0.20 * math.cos(a)), (0.32 * math.sin(a), 0.07, 0.32 * math.cos(a)), (0.37 * math.sin(a), 0.03, 0.37 * math.cos(a))], [0.03, 0.035, 0.03], OAK_FIXED, 8)
    m.ball((0.10, 0.07, 0.10), (0, 0.87, 0), OAK_FIXED, 14) # A rock with weed on it
    n = np.linspace(0, 1, 14)
    body = [(0, 0.90 + 0.30 * q ** 1.1 + 0.05 * math.sin(math.pi * q), 0.17 - 0.30 * q - 0.05 * math.sin(math.pi * q)) for q in n]
    m.tube(body, [0.02 + 0.085 * math.sin(math.pi * (0.08 + 0.72 * q)) for q in n], OAK_FIXED, 14)
    m.ball((0.052, 0.050, 0.062), (0, 1.245, -0.150), OAK_FIXED, 14)
    m.lathe([(0.020, 0), (0.016, 0.05), (0.010, 0.085), (0, 0.095)], (0, 1.24, -0.195), GILT, 10, basis=turn(-82))
    for s in (-1, 1):
        m.ball(0.007, (s * 0.044, 1.262, -0.17), GILT, 6)
        m.tube([(s * 0.03, 0.88, 0.02), (s * 0.03, 0.96, 0.0)], 0.013, GILT, 8)
        for layer, (long, back, drop) in enumerate(((0.44, 0.10, 0.0), (0.36, 0.05, 0.012), (0.24, 0.02, 0.022))): # Three rows of feathers
            count = 9 - layer * 2
            for k in range(count):
                u = (k + 0.5) / count
                root = np.array((s * (0.05 + 0.13 * u), 1.10 + 0.05 * u + drop, -0.06 + 0.03 * u + back * 0.3))
                a = math.radians(8 + 66 * u)
                way = np.array((s * math.sin(a), 0.16 + 0.06 * (1 - u), math.cos(a)))
                tip = root + way / np.linalg.norm(way) * long * (0.72 + 0.34 * math.sin(math.pi * min(1, u + 0.1)))
                side = np.cross(way, (0, 1, 0))
                side = side / np.linalg.norm(side) * 0.026
                q = np.linspace(0, 1, 6)
                rows = [[root + (tip - root) * t - side * w - np.array((0, 0.05 * t * t, 0)), root + (tip - root) * t + np.array((0, 0.006 - 0.05 * t * t, 0)), root + (tip - root) * t + side * w - np.array((0, 0.05 * t * t, 0))] for t, w in ((t, math.sqrt(max(0, 1 - t ** 5))) for t in q)]
                m.grid(rows, OAK_FIXED).grid(rows, OAK_FIXED, flip=True)
    m.box((0.54, 0.022, 0.36), (0, 1.235, 0.11), OAK_FIXED, turn(28)) # The board, facing the reader at +Z
    m.box((0.54, 0.035, 0.025), (0, 1.165, 0.272), OAK_FIXED, turn(28))
    return m


def throne():
    """The bishop's chair. Its sitter faces +Z."""
    m = Mesh()
    side = Polygon([(0, 0), (0.60, 0), (0.60, 0.10), (0.55, 0.14), (0.55, 0.58), (0.60, 0.66), (0.60, 0.74), (0.10, 0.74), (0.10, 1.6), (0, 1.6)]).difference(opening(0.12, 0.42, 0.14, 0.18, 0.32))
    for s in (-1, 1):
        m.slab(side, 0.06, OAK_FIXED, basis=turn(0, -90), at=(s * 0.38, 0, 0))
        m.box((0.09, 0.04, 0.60), (s * 0.38, 0.755, 0.32), OAK_FIXED)
        m.ball((0.05, 0.045, 0.05), (s * 0.38, 0.765, 0.62), OAK_FIXED, 12)
        m.box((0.075, 2.1, 0.075), (s * 0.38, 1.05, 0.04), OAK_FIXED)
        m.lathe([(0.055, 0), (0.055, 0.03), (0.03, 0.05), (0.018, 0.28), (0, 0.34)], (s * 0.38, 2.1, 0.04), OAK_FIXED, 8)
    gable = Polygon([(-0.38, 0), (0.38, 0), (0.38, 1.85), (0.0, 2.42), (-0.38, 1.85)])
    window = opening(0.24, 1.42, 0.40, 0.95, 0)
    m.slab(gable.difference(foil(0, 2.08, 0.10, 4)), 0.045, OAK_FIXED, 0.03)
    m.slab(ring(window, 0.03), 0.02, OAK_FIXED, 0.06)
    m.slab(window, 0.008, BLUE, 0.056)
    m.lathe([(0, 0), (0.05, 0), (0.05, 0.01), (0.018, 0.022), (0.016, 0.05), (0.055, 0.075), (0.066, 0.105), (0.05, 0.118), (0, 0.118)], (0, 1.12, 0.066), GILT, 16, scale=(1, 1, 0.35))
    m.lathe([(0.012, 0), (0.028, 0.035), (0.016, 0.075), (0, 0.12)], (0, 1.24, 0.066), GILT, 12, scale=(1, 1, 0.4))
    for i in range(11):
        a = math.radians(-10 + i * 20)
        m.tube([(0.07 * math.cos(a), 1.29 + 0.07 * math.sin(a), 0.063), (0.15 * math.cos(a), 1.29 + 0.15 * math.sin(a), 0.063)], [0.006, 0.002], GILT, 5)
    for s in (-1, 1):
        for k in range(4):
            m.ball((0.034, 0.03, 0.03), (s * (0.34 - 0.085 * k), 1.93 + 0.125 * k, 0.03), OAK_FIXED, 7)
    m.lathe([(0.03, 0), (0.05, 0.03), (0.02, 0.06), (0.03, 0.09), (0, 0.13)], (0, 2.40, 0.03), OAK_FIXED, 10)
    m.box((0.70, 0.06, 0.50), (0, 0.43, 0.30), OAK_FIXED)
    m.slab(rect(-0.35, 0.05, 0.35, 0.40).difference(unary_union([foil(x, 0.225, 0.10, 4) for x in (-0.22, 0, 0.22)])), 0.03, OAK_FIXED, 0.53)
    m.box((0.70, 0.35, 0.01), (0, 0.225, 0.505), OAK_FIXED)
    return m


def altar():
    """2.6 m of stone, 1 m high, its front seven arches. The top has five small crosses cut in it, worn."""
    m = Mesh()
    front = unary_union([lancet((i - 3) * 0.34, 0.125, 0.20, 0.60, 0.18) for i in range(7)])
    m.slab(rect(-1.24, 0.10, 1.24, 0.88).difference(front), 0.07, STONE, 0.355)
    m.box((2.42, 0.80, 0.64), (0, 0.48, 0.0), STONE)
    for i in range(8):
        m.lathe([(0.045, 0), (0.045, 0.03), (0.026, 0.05), (0.024, 0.36), (0.045, 0.40), (0.045, 0.43), (0, 0.43)], ((i - 3.5) * 0.34, 0.20, 0.395), STONE, 8)
    m.box((2.60, 0.10, 0.86), (0, 0.05, 0), STONE)
    m.sweep([(-1.22, 0.12, 0.40), (1.22, 0.12, 0.40)], [(-0.05, -0.02), (0.04, -0.02), (0.0, 0.03), (-0.05, 0.03)], STONE)
    m.box((2.64, 0.055, 0.88), (0, 0.9725, 0), STONE)
    m.box((2.54, 0.065, 0.80), (0, 0.915, 0), STONE)
    return m


def reredos():
    """Behind the altar: seven arches, blue within, twelve boats and a lamp. 3.4 m wide and 2.7 m high, on the wall at z = 0."""
    m, wide = Mesh(), 3.4
    tall = [2.05, 2.05, 2.05, 2.55, 2.05, 2.05, 2.05]
    arches = [lancet((i - 3) * 0.45, 0.19, 1.08, 1.62 if i != 3 else 1.95, 0.30 if i != 3 else 0.38) for i in range(7)]
    top = unary_union([rect(-wide / 2, 0, wide / 2, 2.12), Polygon([(-0.40, 2.0), (0.40, 2.0), (0.30, 2.45), (0, 2.72), (-0.30, 2.45)])])
    small = [foil((i - 3) * 0.45 + s, 1.98, 0.07, 4) for i in (0, 1, 4, 5) for s in (0.225,)]
    molded(m, top.difference(unary_union(arches + small)), STONE, 0.10, 0.19)
    m.slab(top.buffer(-0.03), 0.10, STONE, 0.07, faces="none")
    m.slab(rect(-wide / 2 + 0.03, 1.04, wide / 2 - 0.03, 2.10).union(rect(-0.3, 2.0, 0.3, 2.4)), 0.01, BLUE, 0.135, faces="front")
    m.sweep([(-wide / 2, 2.13, 0.16), (-0.42, 2.13, 0.16)], [(-0.06, -0.02), (-0.09, 0.03), (0.09, 0.03), (0.06, -0.02)], STONE)
    m.sweep([(0.42, 2.13, 0.16), (wide / 2, 2.13, 0.16)], [(-0.06, -0.02), (-0.09, 0.03), (0.09, 0.03), (0.06, -0.02)], STONE)
    m.sweep([(-wide / 2, 1.05, 0.24), (wide / 2, 1.05, 0.24)], [(-0.02, -0.025), (-0.02, 0.02), (0.035, 0.02), (0.02, -0.025)], STONE)
    for s in (-1, 1): # Pinnacles
        for x, y, h in ((wide / 2 - 0.05, 0, 2.2), (0.42, 1.05, 1.35)):
            m.box((0.10, h, 0.13), (s * x, y + h / 2, 0.20), STONE)
            m.lathe([(0.075, 0), (0.075, 0.03), (0.05, 0.05), (0, 0.32)], (s * x, y + h, 0.20), STONE, 4, turned=45)
            m.ball(0.022, (s * x, y + h + 0.32, 0.20), STONE, 6)
    spots = [(i, k) for i in (0, 1, 2, 4, 5, 6) for k in (0, 1)]
    for n, (i, k) in enumerate(spots): # Two boats in each arch, all sailing toward the lamp
        boat(m, ((i - 3) * 0.45, 1.17 + 0.30 * k, 0.165), GILT, 0.26, turn(0, 0 if i > 3 else 180, 0), n != 10) # One has no sail set.
        for w in (0, 1):
            x0 = (i - 3) * 0.45
            m.tube([(x0 + x, 1.155 + 0.30 * k - 0.022 * w + 0.007 * math.sin(x * 60 + w * 2), 0.148) for x in np.linspace(-0.16, 0.16, 9)], 0.004, GILT, 3, False)
    m.lathe([(0, 0), (0.07, 0), (0.07, 0.012), (0.025, 0.03), (0.022, 0.09), (0.075, 0.13), (0.09, 0.17), (0.07, 0.19), (0, 0.19)], (0, 1.18, 0.17), GILT, 18, scale=(1, 1, 0.5))
    m.lathe([(0.015, 0), (0.042, 0.06), (0.024, 0.13), (0, 0.21)], (0, 1.39, 0.17), GILT, 14, scale=(1, 1, 0.5))
    for i in range(16):
        a = 2 * math.pi * i / 16
        long = 0.15 + 0.04 * (i % 2)
        m.tube([(0.085 * math.cos(a), 1.47 + 0.085 * math.sin(a) * 1.3, 0.15), (long * math.cos(a), 1.47 + long * 1.5 * math.sin(a), 0.15)], [0.007, 0.002], GILT, 5)
    m.box((3.0, 0.10, 0.10), (0, 1.13 - 0.10, 0.26), STONE)
    return m


def piscina():
    """A small basin in a niche, for rinsing what the altar uses. On the wall at z = 0; the bowl's rim is at 0.94."""
    m = Mesh()
    body = rect(-0.30, 0.72, 0.30, 1.86).union(Polygon([(-0.30, 1.86), (0.30, 1.86), (0, 2.14)]))
    m.slab(body.difference(opening(0.20, 1.42, 0.27, 0.95, 0)).difference(foil(0, 1.86, 0.065, 3, math.pi / 2)), 0.22, STONE, 0.11)
    m.slab(rect(-0.21, 0.9, 0.21, 1.75), 0.02, STONE, 0.012, faces="front")
    m.lathe([(0, 0), (0.03, 0.01), (0.07, 0.10), (0.15, 0.20), (0.185, 0.28), (0.185, 0.315), (0.155, 0.32), (0.12, 0.275), (0.06, 0.245), (0, 0.24)], (0, 0.63, 0.20), STONE, 16)
    for s in (-1, 1):
        m.lathe([(0.03, 0), (0.03, 0.02), (0.017, 0.035), (0.017, 0.42), (0.03, 0.45), (0.03, 0.47), (0, 0.47)], (s * 0.225, 0.95, 0.225), STONE, 8)
    return m


# The great candle stand: 24 candles in three rings, and a lamp over them

IRON, WAX, BRASS = "cathedral_iron", "cathedral_choir_wax", "cathedral_choir_gilt"
RINGS = ((12, 0.64, 1.22), (8, 0.42, 1.62), (4, 0.20, 1.98)) # Candles, radius, height of the cups. The game has the same.
CANDLE = 0.17


def candle(m, x, y, z, high, burnt=0.0):
    m.lathe([(0.017, 0), (0.0165, high - 0.006), (0.012, high), (0.004, high - 0.004), (0, high - 0.004)], (x, y, z), WAX, 8)
    if burnt:
        m.tube([(x + 0.016, y + high - 0.01, z), (x + 0.018, y + high - 0.05 * burnt, z + 0.002)], [0.004, 0.005], WAX, 4)
    m.tube([(x, y + high - 0.004, z), (x + 0.001, y + high + 0.010, z)], 0.0013, IRON, 4, False)


def crown():
    """What turns. Its origin is on the floor under the middle."""
    m = Mesh()
    for r, (count, radius, y) in enumerate(RINGS):
        a = np.linspace(0, 2 * math.pi, 37)
        m.tube([(radius * math.sin(q), y - 0.05, radius * math.cos(q)) for q in a], 0.011, IRON, 6, False)
        for i in range(count):
            q = 2 * math.pi * i / count
            x, z = radius * math.sin(q), radius * math.cos(q)
            m.lathe([(0, 0), (0.012, 0.002), (0.016, 0.012), (0.045, 0.026), (0.047, 0.032), (0.02, 0.026), (0.02, 0.045), (0, 0.045)], (x, y - 0.045, z), BRASS, 10)
            candle(m, x, y, z, CANDLE, (i * 5 % 4) / 2)
            if r == 0: # Under each candle of the lowest ring, one of the twelve boats
                boat(m, (radius * 1.06 * math.sin(q), y - 0.155, radius * 1.06 * math.cos(q)), BRASS, 0.17, turn(0, math.degrees(q)), False)
                m.tube([(radius * 1.06 * math.sin(q), y - 0.13, radius * 1.06 * math.cos(q)), (x, y - 0.05, z)], 0.0035, IRON, 4, False)
                if i != 11: # Somebody in it, hooded. The last has nobody.
                    s = Mesh()
                    s.lathe([(0.0, 0), (0.017, 0), (0.014, 0.03), (0.006, 0.042), (0.011, 0.052), (0.009, 0.064), (0, 0.068)], (0.03, -0.008, 0), IRON, 7)
                    m.placed(s, (radius * 1.06 * math.sin(q), y - 0.145, radius * 1.06 * math.cos(q)), turn(0, math.degrees(q)))
        for i in range(4): # Arms from the hub
            q = 2 * math.pi * (i + 0.5) / 4
            m.tube([(k * radius * math.sin(q), y - 0.05 - 0.10 * math.sin(math.pi * k) * (1 - 0.3 * r), k * radius * math.cos(q)) for k in np.linspace(0.04, 1, 7)], 0.008, IRON, 6, False)
        m.lathe([(0, 0), (0.03, 0), (0.038, 0.02), (0.03, 0.045), (0, 0.045)], (0, y - 0.075, 0), IRON, 12)
    m.lathe([(0.013, 0), (0.013, 1.12), (0.02, 1.13), (0.055, 1.17), (0.075, 1.20), (0.07, 1.215), (0.05, 1.20), (0, 1.19)], (0, 1.10, 0), IRON, 12)
    m.lathe([(0.0, 0), (0.028, 0.0), (0.05, 0.035), (0.052, 0.045), (0.03, 0.04), (0, 0.04)], (0, 2.30, 0), BRASS, 14)
    return m


def crown_foot():
    m = Mesh()
    m.lathe([(0.032, 0.20), (0.05, 0.24), (0.028, 0.30), (0.024, 0.66), (0.046, 0.70), (0.024, 0.74), (0.02, 1.02), (0.04, 1.06), (0.04, 1.09), (0, 1.10)], (0, 0, 0), IRON, 14)
    for i in range(3):
        q = 2 * math.pi * i / 3
        c = lambda out, up: (out * math.sin(q), up, out * math.cos(q))
        m.tube([c(0.02, 0.27), c(0.10, 0.30), c(0.22, 0.24), c(0.32, 0.10), c(0.40, 0.035), c(0.45, 0.05), c(0.44, 0.085), c(0.415, 0.08)], [0.02, 0.02, 0.018, 0.016, 0.017, 0.012, 0.009, 0.006], IRON, 7)
        m.tube([c(0.03, 0.55), c(0.12, 0.50), c(0.19, 0.38), c(0.14, 0.31), c(0.09, 0.36), c(0.12, 0.40)], [0.010, 0.010, 0.009, 0.008, 0.007, 0.004], IRON, 6)
    m.lathe([(0, 0), (0.24, 0), (0.235, 0.016), (0.215, 0.012), (0, 0.008)], (0, 0.115, 0), IRON, 20) # A tray for what drips
    return m


def candlestick():
    """For the altar, 0.42 m high without its candle."""
    m = Mesh()
    m.lathe([(0, 0), (0.085, 0), (0.085, 0.014), (0.06, 0.03), (0.03, 0.05), (0.018, 0.09), (0.035, 0.12), (0.016, 0.15), (0.014, 0.25), (0.032, 0.275), (0.014, 0.30), (0.014, 0.35), (0.055, 0.385), (0.058, 0.395), (0.02, 0.39), (0.02, 0.415), (0, 0.415)], (0, 0, 0), BRASS, 18)
    candle(m, 0, 0.415, 0, 0.24, 1.0)
    return m


def flowers():
    """A brass jar of midwinter flowers: hellebores, holly and bay."""
    m, dice = Mesh(), np.random.default_rng(1213)
    m.lathe([(0, 0), (0.05, 0), (0.052, 0.012), (0.03, 0.03), (0.028, 0.045), (0.062, 0.09), (0.07, 0.13), (0.045, 0.175), (0.052, 0.195), (0.044, 0.195), (0.036, 0.17), (0, 0.17)], (0, 0, 0), BRASS, 16)
    for i in range(34):
        a, tilt = dice.uniform(0, 6.28), dice.uniform(0.1, 1.15)
        long = dice.uniform(0.13, 0.27)
        way = np.array((math.sin(tilt) * math.cos(a), math.cos(tilt), math.sin(tilt) * math.sin(a)))
        tip = np.array((0, 0.18, 0)) + way * long
        kind = "green" if i % 3 else "white"
        across = np.cross(way, (0.3, 0.2, 1.0))
        across /= np.linalg.norm(across)
        out = np.cross(across, way)
        if kind == "green":
            m.tube([(0, 0.17, 0), tip * 0.6 + np.array((0, 0.075, 0)), tip], 0.0022, "cathedral_choir_leaf", 3, False)
            for k in range(3):
                b = math.cos(k * 2.1) * across + math.sin(k * 2.1) * out
                rows = [[tip + way * (0.055 * t - 0.02) + b * 0.05 * t - np.cross(b, way) * w, tip + way * (0.055 * t - 0.012) + b * 0.05 * t, tip + way * (0.055 * t - 0.02) + b * 0.05 * t + np.cross(b, way) * w] for t, w in ((0, 0.004), (0.35, 0.017), (0.7, 0.014), (1, 0.001))]
                m.grid(rows, "cathedral_choir_leaf").grid(rows, "cathedral_choir_leaf", flip=True)
        else:
            m.tube([(0, 0.17, 0), tip], 0.0025, "cathedral_choir_leaf", 3, False)
            for k in range(5):
                q = 2 * math.pi * k / 5
                b = math.cos(q) * across + math.sin(q) * out
                c = np.cross(way, b)
                rows = [[tip + b * 0.040 * t + way * 0.016 * t * t - c * w, tip + b * 0.040 * t + way * (0.016 * t * t - 0.004), tip + b * 0.040 * t + way * 0.016 * t * t + c * w] for t, w in ((0.05, 0.004), (0.5, 0.019), (0.85, 0.015), (1.05, 0.002))]
                m.grid(rows, "cathedral_choir_petal").grid(rows, "cathedral_choir_petal", flip=True)
            m.ball(0.008, tip + way * 0.008, BRASS, 6)
    for i in range(16):
        a, h = dice.uniform(0, 6.28), dice.uniform(0.2, 0.34)
        m.ball(0.0075, (0.10 * math.cos(a), h, 0.10 * math.sin(a)), "cathedral_choir_berry", 6)
    return m


def sanctuary_lamp():
    """Hangs from a point 0.62 m above its origin, which is the bowl's foot."""
    m = Mesh()
    m.lathe([(0, 0), (0.012, 0.004), (0.022, 0.018), (0.010, 0.032), (0.06, 0.055), (0.115, 0.11), (0.13, 0.165), (0.142, 0.17), (0.142, 0.185), (0.122, 0.185), (0.112, 0.13), (0, 0.075)], (0, 0, 0), BRASS, 22)
    m.lathe([(0.05, 0.10), (0.066, 0.17), (0.072, 0.25), (0.07, 0.25), (0.062, 0.17), (0.045, 0.10)], (0, 0, 0), "cathedral_choir_ruby", 16)
    for i in range(3):
        q = 2 * math.pi * i / 3
        m.tube([(0.135 * math.cos(q), 0.18, 0.135 * math.sin(q)), (0.012 * math.cos(q), 0.60, 0.012 * math.sin(q))], 0.0035, BRASS, 5)
        boat(m, (0.137 * math.cos(q), 0.10, 0.137 * math.sin(q)), BRASS, 0.09, turn(0, 90 - math.degrees(q)), False)
    m.lathe([(0, 0), (0.03, 0.0), (0.04, 0.012), (0.012, 0.03), (0, 0.035)], (0, 0.59, 0), BRASS, 14)
    return m


if __name__ == "__main__":
    write("choir_crown", {"crown": crown()}, bake=3)
    write("choir_crown_foot", {"foot": crown_foot()})
    write("choir_candlestick", {"candlestick": candlestick()}, bake=3)
    write("choir_flowers", {"flowers": flowers()}, bake=3)
    write("choir_lamp", {"lamp": sanctuary_lamp()}, bake=3)
    write("choir_screen", {"screen": screen()})
    write("choir_stall_end", {"end": stall_end()})
    write("choir_stall_back", {"back": stall_back(0.66, 8)})
    write("choir_stall_arm", {"arm": stall_arm()})
    write("choir_desk", {"desk": desk(5.36, 8)})
    write("choir_ledge", {"ledge": worn(ledge())}, bake=3)
    for name, carve in MISERICORDS.items():
        one = Mesh()
        carve(one)
        write(f"choir_mis_{name}", {name: worn(one)}, bake=3)
    write("choir_gull", {"gull": gull_lectern()})
    write("choir_throne", {"throne": throne()})
    write("choir_altar", {"altar": altar()})
    write("choir_reredos", {"reredos": reredos()})
    write("choir_piscina", {"piscina": piscina()})
