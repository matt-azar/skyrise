#!/usr/bin/env python3
"""Carves the choir's woodwork and stone: the screen, the stalls, the altar rail, the lectern, the bishop's
throne, the altar and the frame of its altarpiece. Run it, then import.

  python3 tools/cathedral/choir_models.py [NAME ...]

Writes art/models/cathedral/choir_*.glb. The statues, the crucifix and the carvings under the seats are scans:
see choir_finds.py. The altarpiece is a photograph of a real one: see choir_art.py.
"""
import sys

from shapely import affinity

from mesh import *

OAK, OAK_FIXED, STONE, GILT = "cathedral_oak_loose", "cathedral_oak", "cathedral_carved", "cathedral_choir_gilt"
WORN = "cathedral_choir_worn" # Oak that hands have paled, and without the planks' joints
BLUE, SHADE = "cathedral_choir_blue", "cathedral_choir_shade" # The painted ground in a niche, and the dark in a carved recess
LEAF, PIECE = "cathedral_choir_gesso", "cathedral_choir_altarpiece" # Gold leaf on carved wood, and the painted panels
R3 = np.eye(3)
Plain = Mesh


class Mesh(Plain):
    """Mesh.sweep leaves its moldings inside out, so that only their far side is drawn. Here they are turned right."""
    def sweep(self, path, profile, material, up=(0, 1, 0), closed=False, caps=False, sharp=35):
        own = Plain().sweep(path, profile, material, up, closed, False, sharp)
        if SWEEPS_INWARD:
            own.parts = {key: [(p, -n, uv, t[:, ::-1]) for p, n, uv, t in parts] for key, parts in own.parts.items()}
        if caps and not closed: # The ends are right as they are, and come last.
            own.parts[material] += Plain().sweep(path, profile, material, up, closed, True, sharp).parts[material][-2:]
        return self.placed(own)


_, _n, _, _ = Plain().sweep([(0, 0, 0), (1, 0, 0)], [(-1, -1), (1, -1), (1, 1), (-1, 1)], "").parts[""][0]
_p = Plain().sweep([(0, 0, 0), (1, 0, 0)], [(-1, -1), (1, -1), (1, 1), (-1, 1)], "").parts[""][0][0]
SWEEPS_INWARD = (_p[0] - (0.5, 0, 0)) @ _n[0] < 0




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


def fleur(size=1.0):
    """The outline of a carved leaf with three points, its foot at the origin."""
    leaf = unary_union([Polygon([(-0.022, 0), (0.022, 0), (0.030, 0.045), (0.046, 0.085), (0.026, 0.13), (0, 0.17), (-0.026, 0.13), (-0.046, 0.085), (-0.030, 0.045)]),
        *[Polygon([(s * 0.012, 0.035), (s * 0.040, 0.050), (s * 0.075, 0.095), (s * 0.098, 0.090), (s * 0.104, 0.064), (s * 0.088, 0.042), (s * 0.070, 0.052), (s * 0.058, 0.026), (s * 0.020, 0.012)]).buffer(0) for s in (-1, 1)]])
    return affinity.scale(leaf.simplify(0.0055), size, size, origin=(0, 0))


def carved_leaf(m, at, size, material, basis=R3, deep=0.05):
    """That leaf in two layers, so that its middle stands out on both faces. A small one is one layer."""
    if size < 0.5:
        m.slab(fleur(size).simplify(0.009 * size), deep, material, at=at, basis=basis)
        return
    m.slab(fleur(size), deep * 0.55, material, at=at, basis=basis)
    vein = Polygon([(0, 0.02), (0.020, 0.055), (0.026, 0.085), (0, 0.145), (-0.026, 0.085), (-0.020, 0.055)])
    m.slab(affinity.scale(vein, size, size, origin=(0, 0)), deep, material, at=at, basis=basis)


def crockets(m, a, b, count, size, material, z=0.0, deep=0.03, faces="both"):
    """Leaves climbing a straight edge from a to b, on its left."""
    leaf = fleur(size).simplify(0.009 * size)
    a, b = np.array(a, float), np.array(b, float)
    way = (b - a) / np.linalg.norm(b - a)
    lean = math.degrees(math.atan2(way[1], way[0]))
    for i in range(count):
        q = a + (b - a) * (i + 0.7) / (count + 0.3)
        m.slab(leaf, deep, material, faces=faces, at=(q[0], q[1], z), basis=turn(0, 0, lean))


def key(length):
    """A church key as an outline: its bow at the bottom, its bit at the top turned to the right."""
    r = length * 0.13
    bow = unary_union([Point(r * 0.95 * math.cos(a), r * 0.95 * math.sin(a)).buffer(r * 0.80, 5) for a in (-math.pi / 2, math.pi * 5 / 6, math.pi / 6)])
    bow = bow.difference(unary_union([Point(r * 0.95 * math.cos(a), r * 0.95 * math.sin(a)).buffer(r * 0.40, 4) for a in (-math.pi / 2, math.pi * 5 / 6, math.pi / 6)]))
    t, top = length * 0.028, length * 0.86
    bit = rect(0, top - length * 0.23, length * 0.17, top - length * 0.02).difference(unary_union([rect(length * 0.06, top - length * 0.145, length * 0.13, top - length * 0.105), rect(length * 0.10, top - length * 0.24, length * 0.125, top - length * 0.18), rect(length * 0.10, top - length * 0.07, length * 0.125, top)]))
    return unary_union([bow, rect(-t, r * 1.2, t, top), rect(-t * 2, r * 1.9, t * 2, r * 2.15), rect(-t * 1.7, top - length * 0.30, t * 1.7, top - length * 0.27), bit]).buffer(0)


def keys(m, at, size, material, deep=0.02, basis=R3):
    """The crossed keys of Saint Peter, bits up and outward."""
    for i, s in enumerate((1, -1)):
        one = affinity.translate(key(size), 0, -size * 0.36)
        if s < 0:
            one = affinity.scale(one, -1, 1, origin=(0, 0))
        m.slab(affinity.rotate(one, -s * 40, origin=(0, 0)), deep, material, z=i * deep * 0.8, at=at, basis=basis)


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
    # The beam, its cresting of quatrefoils and leaves, and the block that the great crucifix stands on
    m.sweep([(-wide, 3.5, 0), (wide, 3.5, 0)], [(-0.09, -0.08), (-0.11, -0.03), (-0.08, 0.0), (-0.08, 0.05), (-0.13, 0.09), (-0.13, 0.12), (0.13, 0.12), (0.13, 0.09), (0.08, 0.05), (0.08, 0.0), (0.11, -0.03), (0.09, -0.08)], OAK_FIXED)
    top = 3.62
    for i in range(18): # Gilded bosses in the hollow of the beam
        for z in (0.083, -0.083):
            m.slab(foil((i - 8.5) * 0.318, 3.525, 0.03, 4, 0, 1), 0.02, GILT, z, faces="front" if z > 0 else "back")
    m.box((2 * wide, 0.03, 0.07), (0, top + 0.012, 0), OAK_FIXED)
    for s in (-1, 1):
        for i in range(9):
            x = s * (0.335 + i * 0.295)
            m.slab(Point(x, top + 0.095).buffer(0.082, 3).difference(foil(x, top + 0.095, 0.058, 4, math.pi / 4, 2)), 0.035, OAK_FIXED)
            carved_leaf(m, (x, top + 0.165, 0), 0.62, OAK_FIXED, deep=0.035)
            if i < 8:
                m.box((0.022, 0.15, 0.03), (x + s * 0.1475, top + 0.09, 0), OAK_FIXED)
    for w, y, h, d in ((0.42, 0.03, 0.06, 0.25), (0.34, 0.11, 0.10, 0.20), (0.40, 0.175, 0.035, 0.24)):
        m.box((w, h, d), (0, top + y, 0), OAK_FIXED)
    for z in (0.101, -0.101):
        m.slab(foil(0, top + 0.11, 0.04, 4, math.pi / 4), 0.012, GILT, z)
    return m


def poppyhead(m, x, y, z, material, basis=R3):
    """The carved leaves on top of a bench end."""
    m.lathe([(0.055, 0), (0.055, 0.012), (0.03, 0.03), (0.028, 0.045), (0.042, 0.055), (0.03, 0.068), (0, 0.068)], (x, y - 0.03, z), material, 10)
    carved_leaf(m, (x, y + 0.025, z), 1.05, material, basis, 0.055)


def stall_end():
    """The end of a row, in the plane of z and y: it stands on the stalls' step. x is outward."""
    m = Mesh()
    out = Polygon([(0, 0), (0.62, 0), (0.62, 0.42), (0.55, 0.50), (0.50, 0.62), (0.50, 0.86), (0.54, 0.94), (0.50, 1.0), (0.36, 1.0), (0.30, 1.12), (0.22, 1.30), (0.14, 1.36), (0, 1.36)])
    panel = opening(0.13, 0.62, 0.22, 0.16, 0.26)
    turned = turn(0, -90)
    m.slab(out, 0.07, OAK_FIXED, basis=turned)
    for s in (-1, 1):
        m.slab(ring(panel, 0.02), 0.02, OAK_FIXED, basis=turned, at=(s * 0.04, 0, 0))
        m.slab(panel, 0.002, SHADE, basis=turned, at=(s * 0.0355, 0, 0))
        tracery = panel.difference(unary_union([opening(0.052, 0.50, 0.10, 0.17, 0.26 + k * 0.064) for k in (-1, 1)] + [foil(0.26, 0.695, 0.055, 4, 0)]))
        m.slab(tracery, 0.014, OAK_FIXED, basis=turned, at=(s * 0.042, 0, 0))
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


# The shelf under a seat. The carving that goes below it is a scan.

def ledge():
    """The small shelf for leaning on, and a rose at each side."""
    m = Mesh()
    lip = [(-0.21, 0), (-0.19, 0.055), (-0.10, 0.10), (0, 0.115), (0.10, 0.10), (0.19, 0.055), (0.21, 0)]
    m.slab(Polygon(lip), 0.03, OAK, basis=turn(90), at=(0, 0.105, 0))
    m.slab(Polygon([(x * 0.86, y * 0.8) for x, y in lip]), 0.03, OAK, basis=turn(90), at=(0, 0.082, 0))
    for s in (-1, 1):
        for r, z in ((0.050, 0.004), (0.034, 0.011)): # A rose
            m.slab(foil(s * 0.236, 0.015, r, 5, math.pi / 2 + (r < 0.04) * 0.63, 4), 0.012, OAK, z)
        m.ball((0.012, 0.012, 0.010), (s * 0.236, 0.015, 0.018), OAK, 8)
        m.tube([(s * 0.16, 0.095, 0.02), (s * 0.20, 0.085, 0.018), (s * 0.225, 0.05, 0.012)], 0.008, OAK, 6)
    return m


def worn(m):
    m.parts = {WORN if key == OAK else key: parts for key, parts in m.parts.items()}
    return m


def lectern():
    """An oak desk on a pillar, with the crossed keys on its front. It faces -Z, and the reader stands at +Z."""
    m = Mesh()
    for r, y, h in ((0.33, 0.0, 0.07), (0.27, 0.07, 0.055)): # Eight-sided steps with a rounded edge
        m.lathe([(0, 0), (r, 0), (r, h - 0.02), (r - 0.008, h - 0.006), (r - 0.022, h), (0, h)], (0, y, 0), OAK_FIXED, 8, turned=22.5)
    m.lathe([(0.17, 0), (0.17, 0.02), (0.14, 0.05), (0.095, 0.10), (0.09, 0.125), (0.105, 0.14), (0.085, 0.16), (0.075, 0.18), (0.072, 0.60), (0.09, 0.62), (0.10, 0.64), (0.085, 0.66), (0.11, 0.70), (0.17, 0.76), (0.18, 0.79), (0, 0.79)], (0, 0.12, 0), OAK_FIXED, 8, turned=22.5)
    for i in range(4): # Small buttresses round the pillar
        b = turn(0, 45 + 90 * i)
        m.slab(Polygon([(0.05, 0), (0.17, 0), (0.17, 0.10), (0.12, 0.17), (0.115, 0.34), (0.05, 0.42)]), 0.035, OAK_FIXED, basis=b, at=(0, 0.16, 0))
    # The desk: two sides pierced with quatrefoils, a front with the keys, and the slope
    side = Polygon([(-0.21, 0.91), (0.21, 0.91), (0.24, 0.965), (0.24, 1.10), (-0.17, 1.30), (-0.24, 1.30), (-0.24, 0.965)])
    for x in (-0.27, 0.27):
        m.slab(side.difference(foil(0.0, 1.045, 0.075, 4, math.pi / 4)), 0.028, OAK_FIXED, basis=turn(0, -90), at=(x, 0, 0))
        m.slab(ring(foil(0.0, 1.045, 0.075, 4, math.pi / 4), 0.014), 0.04, OAK_FIXED, basis=turn(0, -90), at=(x, 0, 0))
    m.box((0.54, 0.40, 0.022), (0, 1.11, -0.225), OAK_FIXED)
    m.slab(ring(rect(-0.215, 0.965, 0.215, 1.265), 0.02), 0.018, OAK_FIXED, -0.24)
    keys(m, (0, 1.112, -0.24), 0.27, GILT, 0.014, turn(0, 180))
    m.box((0.54, 0.03, 0.44), (0, 0.925, 0), OAK_FIXED)
    m.sweep([(-0.29, 1.305, -0.215), (0.29, 1.305, -0.215)], [(-0.05, -0.02), (-0.03, 0.02), (0.05, 0.02), (0.05, -0.02)], OAK_FIXED, caps=True)
    m.box((0.62, 0.022, 0.46), (0, 1.213, 0.045), OAK_FIXED, turn(26)) # The slope, facing the reader
    m.box((0.62, 0.05, 0.026), (0, 1.125, 0.262), OAK_FIXED, turn(26))
    return m


def rail():
    """Half of the altar rail, 2.06 m long, in the plane of x and y. People kneel on its -Z side."""
    m, half = Mesh(), 1.03
    bays = 6
    pitch = (2 * half - 0.12) / bays
    cuts = []
    for i in range(bays):
        x = (i - (bays - 1) / 2) * pitch
        cuts += [opening(pitch / 2 - 0.045, 0.44, 0.13, 0.17, x, 4), foil(x + pitch / 2, 0.595, 0.038, 3, -math.pi / 2, 3)] if i < bays - 1 else [opening(pitch / 2 - 0.045, 0.44, 0.13, 0.17, x, 4)]
    molded(m, rect(-half + 0.04, 0.10, half - 0.04, 0.68).difference(unary_union(cuts)), OAK_FIXED, 0.04, edge=0.012)
    m.sweep([(-half, 0.10, 0), (half, 0.10, 0)], [(-0.06, -0.10), (-0.06, 0.0), (-0.035, 0.03), (0.035, 0.03), (0.06, 0.0), (0.06, -0.10)], OAK_FIXED, caps=True)
    m.sweep([(-half - 0.02, 0.70, 0), (half + 0.02, 0.70, 0)], [(-0.045, -0.035), (-0.06, -0.01), (-0.10, 0.012), (-0.10, 0.030), (-0.085, 0.045), (0.085, 0.045), (0.10, 0.030), (0.10, 0.012), (0.06, -0.01), (0.045, -0.035)], OAK_FIXED, caps=True)
    for s in (-1, 1):
        m.box((0.10, 0.70, 0.10), (s * (half - 0.05), 0.35, 0), OAK_FIXED)
        for z in (0.051, -0.051):
            m.slab(ring(opening(0.022, 0.50, 0.06, 0.18, s * (half - 0.05), 4), 0.010), 0.012, OAK_FIXED, z)
    return m


def speaker():
    """An oak case for a loudspeaker, 0.52 m high, with cloth behind its tracery. It stands at z = 0 and faces +Z."""
    m, w, h, d = Mesh(), 0.26, 0.52, 0.16
    m.box((w - 0.02, h - 0.02, d - 0.03), (0, h / 2, 0), OAK_FIXED)
    face = rect(-w / 2, 0, w / 2, h).difference(unary_union([lancet(s * 0.052, 0.042, 0.13, 0.36, 0.075, 4) for s in (-1, 1)] + [foil(0, 0.455, 0.034, 4, 0)]))
    m.slab(rect(-0.10, 0.12, 0.10, 0.50), 0.004, "cathedral_choir_cloth", d / 2 - 0.013, faces="front")
    molded(m, face, OAK_FIXED, 0.022, d / 2 - 0.002, 0.008)
    m.sweep([(-w / 2 - 0.01, h, 0), (w / 2 + 0.01, h, 0)], [(-d / 2 - 0.012, 0), (-d / 2 - 0.022, 0.018), (-d / 2 - 0.012, 0.03), (d / 2 + 0.012, 0.03), (d / 2 + 0.022, 0.018), (d / 2 + 0.012, 0)], OAK_FIXED, caps=True)
    m.box((w + 0.02, 0.03, d + 0.02), (0, 0.015, 0), OAK_FIXED)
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
    keys(m, (0, 1.40, 0.070), 0.42, GILT, 0.018)
    for s in (-1, 1):
        crockets(m, *((( -0.38, 1.85), (0, 2.42)) if s < 0 else ((0, 2.42), (0.38, 1.85))), 4, 0.52, OAK_FIXED, 0.03, 0.035)
    m.lathe([(0.03, 0), (0.05, 0.03), (0.02, 0.06), (0.03, 0.09), (0, 0.13)], (0, 2.40, 0.03), OAK_FIXED, 10)
    m.box((0.70, 0.06, 0.50), (0, 0.43, 0.30), OAK_FIXED)
    m.slab(rect(-0.35, 0.05, 0.35, 0.40).difference(unary_union([foil(x, 0.225, 0.10, 4) for x in (-0.22, 0, 0.22)])), 0.03, OAK_FIXED, 0.53)
    m.box((0.70, 0.35, 0.01), (0, 0.225, 0.505), OAK_FIXED)
    return m


def altar():
    """2.6 m of stone, 1 m high, its front seven arches."""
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


def tabernacle():
    """The small gilded cupboard in the middle of the altar, 0.44 m wide, with the altar cross on it, 0.9 m high. Its origin is under its middle, and it faces +Z."""
    m, w, h, d = Mesh(), 0.36, 0.34, 0.28
    for size, y in (((w + 0.08, 0.03, d + 0.08), 0.015), ((w + 0.05, 0.018, d + 0.05), 0.039)):
        m.box(size, (0, y, 0), LEAF)
    m.box((w, h - 0.05, d), (0, 0.048 + (h - 0.05) / 2, 0), LEAF)
    door = opening(0.11, 0.185, 0.115, 0.07, 0, 7)
    m.slab(ring(door, 0.022), 0.022, LEAF, d / 2 + 0.008)
    m.slab(door, 0.006, BLUE, d / 2 + 0.002)
    m.slab(rect(-0.003, 0.07, 0.003, 0.29), 0.012, LEAF, d / 2 + 0.004)
    cross = unary_union([rect(-0.009, 0.095, 0.009, 0.255), rect(-0.05, 0.188, 0.05, 0.206)] + [foil(x, y, 0.019, 4, 0, 3) for x, y in ((0, 0.262), (0, 0.092), (-0.056, 0.197), (0.056, 0.197))])
    m.slab(cross, 0.014, LEAF, d / 2 + 0.010)
    for s in (-1, 1): # Corner shafts and their pinnacles
        for z in (d / 2, -d / 2):
            m.lathe([(0.026, 0), (0.026, 0.014), (0.015, 0.028), (0.014, 0.235), (0.024, 0.25), (0.026, 0.268), (0.022, 0.275), (0.022, 0.30), (0.012, 0.305), (0, 0.385)], (s * w / 2, 0.048, z), LEAF, 8)
    for size, y in (((w + 0.03, 0.02, d + 0.03), h + 0.004), ((w + 0.06, 0.016, d + 0.06), h + 0.022)):
        m.box(size, (0, y, 0), LEAF)
    m.lathe([(0.25, 0), (0.17, 0.035), (0.12, 0.065), (0.11, 0.07), (0.11, 0.085), (0, 0.085)], (0, h + 0.03, 0), LEAF, 4, turned=45, scale=(0.85, 1, 0.72))
    # The altar cross, on a turned foot
    up = h + 0.115
    m.lathe([(0.065, 0), (0.065, 0.010), (0.04, 0.022), (0.018, 0.045), (0.028, 0.06), (0.016, 0.075), (0, 0.08)], (0, up, 0), LEAF, 14)
    ends = [(0, 0.415), (-0.115, 0.29), (0.115, 0.29)]
    arms = unary_union([rect(-0.014, 0.07, 0.014, 0.40), rect(-0.105, 0.276, 0.105, 0.304)] + [foil(x, y, 0.030, 4, 0, 3) for x, y in ends])
    m.slab(arms, 0.018, LEAF, at=(0, up, 0))
    m.slab(affinity.scale(arms, 0.94, 0.97).buffer(-0.006), 0.026, LEAF, at=(0, up, 0))
    m.slab(foil(0, 0.29, 0.034, 4, math.pi / 4, 3), 0.034, LEAF, at=(0, up, 0))
    for x, y in ends + [(0, 0.29)]:
        m.ball((0.011, 0.011, 0.02), (x, up + y, 0), "cathedral_choir_ruby", 8)
    return m


# The altarpiece as it is in the photograph: its outline in dots, and how many meters a dot is
DOTS = [(20, 1008), (1582, 1008), (1582, 421), (1498, 421), (1388, 208), (1277, 421), (1240, 421), (1124, 211), (1008, 421), (998, 421), (998, 325), (974, 325), (800, 14), (634, 325), (604, 325), (604, 421), (580, 421), (466, 211), (354, 421), (322, 421), (210, 208), (100, 421), (20, 421)]
LEFT, RIGHT, UPPER, LOWER = 20, 1582, 14, 1008
WIDE, PIECE_UP = 3.0, 1.40
DOT = WIDE / (RIGHT - LEFT)


def on_piece(x, y): return ((x - (LEFT + RIGHT) / 2) * DOT, PIECE_UP + (LOWER - y) * DOT)


def reredos():
    """Behind the altar: a painted altarpiece of about 1320 in a carved and gilded frame, between two niches for the
    apostles. It is 5 m wide, on the wall at z = 0, and its origin is on the altar's step. Its foot goes down to the floor."""
    m = Mesh()
    # The stone it stands on, with blind arches at the sides, where the altar does not hide it
    m.box((3.30, 1.50, 0.26), (0, 0.30, 0.13), STONE)
    for s in (-1, 1):
        x = s * 2.06
        arches = unary_union([lancet(x + k * 0.205, 0.085, 0.02, 0.60, 0.15) for k in (-1, 0, 1)] + [foil(x + k * 0.205, 0.875, 0.06, 4, 0) for k in (-1, 0, 1)])
        m.box((0.88, 1.50, 0.34), (x, 0.30, 0.17), STONE)
        molded(m, rect(x - 0.44, -0.10, x + 0.44, 1.00).difference(arches), STONE, 0.05, 0.365, 0.010)
        m.box((0.94, 0.36, 0.44), (x, -0.27, 0.22), STONE)
        m.sweep([(x - 0.47, -0.09, 0.40), (x + 0.47, -0.09, 0.40)], [(-0.05, -0.02), (0.045, -0.02), (0.02, 0.02), (0.0, 0.035), (-0.05, 0.035)], STONE)
        m.box((0.94, 0.035, 0.45), (x, 1.0175, 0.225), STONE)
        m.box((0.98, 0.030, 0.48), (x, 1.05, 0.24), STONE)
    m.box((3.34, 0.05, 0.30), (0, 1.04, 0.15), STONE)
    # The predella, carved with quatrefoils
    m.box((3.16, 0.35, 0.16), (0, 1.235, 0.08), LEAF)
    row = [(i - 5) * 0.283 for i in range(11)]
    m.slab(rect(-1.56, 1.115, 1.56, 1.365), 0.004, BLUE, 0.163, faces="front")
    molded(m, rect(-1.58, 1.09, 1.58, 1.385).difference(unary_union([foil(x, 1.238, 0.105, 4, math.pi / 4, 2) for x in row])), LEAF, 0.022, 0.176, 0.010)
    for i, x in enumerate(row): # A rose in each
        m.slab(foil(x, 1.238, 0.052, 5, math.pi / 2, 2), 0.016, LEAF, 0.174, faces="front")
        m.slab(foil(x, 1.238, 0.030, 5, -math.pi / 2, 1), 0.016, LEAF, 0.184, faces="front")
    for y, out in ((1.075, 0.225), (1.40, 0.215)):
        m.sweep([(-1.62, y, 0.12), (1.62, y, 0.12)], [(-0.10, -0.02), (-0.10, 0.02), (out - 0.12 + 0.02, 0.02), (out - 0.12, -0.005), (out - 0.14, -0.02)], LEAF, caps=True)
    # The painted panels
    shape = Polygon([on_piece(*q) for q in DOTS])
    m.slab(shape, 0.12, LEAF, 0.06, faces="back")
    flat = np.array(orient(shape).exterior.coords)[:-1]
    t = mapbox_earcut.triangulate_float64(flat, np.array([len(flat)], "uint32")).reshape(-1, 3).astype(int)
    u, v = flat[t[:, 1]] - flat[t[:, 0]], flat[t[:, 2]] - flat[t[:, 0]]
    back = u[:, 0] * v[:, 1] - u[:, 1] * v[:, 0] < 0
    t[back] = t[back][:, ::-1]
    uv = np.column_stack([flat[:, 0] / WIDE + 0.5, 1 - (flat[:, 1] - PIECE_UP) / ((LOWER - UPPER) * DOT)])
    m.add(PIECE, np.column_stack([flat, np.full(len(flat), 0.121)]), t, np.tile([0, 0, 1.0], (len(flat), 1)), uv)
    bead = [(-0.020, 0), (-0.016, 0.018), (-0.006, 0.026), (0.006, 0.026), (0.016, 0.018), (0.020, 0)]
    def molding(points, z=0.119, by=1.0):
        path = [(*on_piece(*q), z) for q in points]
        m.sweep(path, [(a * by, b * by) for a, b in bead], LEAF, up=(0, 0, 1), caps=True)
    molding([(27, 1000), (27, 429), (596, 429)])
    molding([(1575, 1000), (1575, 429), (1006, 429)])
    molding([(612, 429), (612, 333), (990, 333), (990, 429)])
    for a, top, b, base in ((104, 212, 318, 416), (358, 215, 576, 416), (1012, 215, 1236, 416), (1281, 212, 1494, 416), (640, 22, 968, 322)):
        middle = 800 if top == 22 else (a + b) / 2
        molding([(a, base), (middle, top), (b, base)], 0.119, 1.15 if top == 22 else 0.9)
        points = [on_piece(a, base), on_piece(middle, top), on_piece(b, base)]
        many, size = (6, 0.62) if top == 22 else (4, 0.45)
        crockets(m, points[0], points[1], many, size, LEAF, 0.09, 0.05, "front")
        crockets(m, points[1], points[2], many, size, LEAF, 0.09, 0.05, "front")
        carved_leaf(m, (points[1][0], points[1][1] - 0.01, 0.09), 1.0 if top == 22 else 0.7, LEAF, deep=0.06)
    for x, half, rise in ((216, 118, 132), (468, 118, 128), (800, 192, 238), (1123, 118, 128), (1380, 118, 132)): # Round each saint
        middle = on_piece(x, 600)
        m.sweep([(q[0], q[1], 0.119) for q in arch(half * DOT, rise * DOT, middle, 8)], [(a * 0.75, b * 0.8) for a, b in bead], LEAF, up=(0, 0, 1))
    for x in (92, 342, 602, 996, 1251, 1506): # Shafts between them
        at = on_piece(x, 940)
        m.lathe([(0.030, 0), (0.030, 0.02), (0.016, 0.045), (0.014, 0.06), (0.014, 0.59), (0.018, 0.60), (0.030, 0.635), (0.032, 0.655), (0, 0.655)], (at[0], at[1], 0.128), LEAF, 10)
    # A tall buttress on each side, and the niches
    for s in (-1, 1):
        for x, up in ((1.565, 2.10), (2.52, 1.95)):
            m.box((0.085, up, 0.15), (s * x, 1.05 + up / 2, 0.11), LEAF)
            m.box((0.06, up - 0.55, 0.08), (s * x, 1.05 + (up - 0.55) / 2, 0.20), LEAF)
            m.lathe([(0.058, 0), (0.058, 0.02), (0.045, 0.035), (0.01, 0.30), (0.026, 0.315), (0.022, 0.335), (0, 0.36)], (s * x, 1.05 + up, 0.11), LEAF, 4, turned=45)
            m.lathe([(0.044, 0), (0.044, 0.015), (0.034, 0.025), (0, 0.17)], (s * x, 1.05 + up - 0.55, 0.20), LEAF, 4, turned=45)
        x = s * 2.0425
        niche = opening(0.36, 2.36, 0.48, 1.06, x, 8)
        m.slab(rect(x - 0.44, 1.06, x + 0.44, 3.0), 0.05, LEAF, 0.045, faces="none")
        m.slab(rect(x - 0.44, 1.06, x + 0.44, 3.0), 0.01, BLUE, 0.07, faces="front")
        m.slab(rect(x - 0.44, 1.06, x + 0.44, 3.0).difference(niche), 0.09, LEAF, 0.115)
        m.sweep([(x + 0.36, 1.08, 0.16), *[(q[0], q[1], 0.16) for q in arch(0.36, 0.48, (x, 2.36), 8)], (x - 0.36, 1.08, 0.16)], bead, LEAF, up=(0, 0, 1))
        for i in range(6): # The painted ground is sown with gold.
            for k in range(3 - i % 2):
                m.slab(foil(x + (k - (2 - i % 2) / 2) * 0.22, 1.30 + i * 0.215, 0.026, 4, 0, 2), 0.004, LEAF, 0.077, faces="front")
        # The canopy: a gable over the statue's head
        gable = Polygon([(x - 0.42, 2.80), (x + 0.42, 2.80), (x, 3.40)]).difference(foil(x, 2.99, 0.10, 3, math.pi / 2))
        molded(m, gable, LEAF, 0.05, 0.19, 0.012)
        m.slab(Polygon([(x - 0.40, 2.80), (x + 0.40, 2.80), (x, 3.36)]), 0.006, BLUE, 0.166, faces="front")
        m.sweep([(x - 0.43, 2.80, 0.19), (x, 3.415, 0.19), (x + 0.43, 2.80, 0.19)], bead, LEAF, up=(0, 0, 1), caps=True)
        crockets(m, (x - 0.42, 2.80), (x, 3.40), 5, 0.5, LEAF, 0.19, 0.045, "front")
        crockets(m, (x, 3.40), (x + 0.42, 2.80), 5, 0.5, LEAF, 0.19, 0.045, "front")
        carved_leaf(m, (x, 3.39, 0.19), 0.85, LEAF, deep=0.055)
        m.lathe([(0.20, 0), (0.20, 0.016), (0.235, 0.03), (0.245, 0.045), (0, 0.045)], (x, 1.06, 0.28), LEAF, 8, turned=22.5, scale=(1.35, 1, 0.9))
    return m


def credence():
    """The side table by the altar, 0.9 m wide, against a wall at z = 0. Its top is at 0.86 m."""
    m = Mesh()
    m.box((0.90, 0.035, 0.42), (0, 0.8425, 0.21), OAK_FIXED)
    m.sweep([(-0.43, 0.815, 0.385), (0.43, 0.815, 0.385)], [(-0.03, -0.03), (0.0, -0.03), (0.012, -0.01), (0.022, 0.01), (-0.03, 0.01)], OAK_FIXED, caps=True)
    for x in (-0.39, 0.39):
        side = Polygon([(0.03, 0), (0.38, 0), (0.38, 0.06), (0.34, 0.10), (0.34, 0.80), (0.03, 0.80)]).difference(opening(0.095, 0.48, 0.16, 0.16, 0.185, 6))
        m.slab(side, 0.045, OAK_FIXED, basis=turn(0, -90), at=(x, 0, 0))
    front = rect(-0.37, 0.60, 0.37, 0.80).difference(unary_union([Polygon([*arch(0.37, 0.12, (0, 0.60), 6), (-0.37, 0.59), (0.37, 0.59)])] + [foil(k * 0.29, 0.745, 0.03, 4) for k in (-1, 1)]))
    molded(m, front, OAK_FIXED, 0.025, 0.355, 0.008)
    m.box((0.74, 0.025, 0.28), (0, 0.17, 0.19), OAK_FIXED)
    m.box((0.76, 0.62, 0.02), (0, 0.49, 0.03), OAK_FIXED)
    return m


# The great candle stand: 24 candles in three rings, and a large one in the middle

IRON, WAX, BRASS = "cathedral_iron", "cathedral_choir_wax", "cathedral_choir_gilt"
RINGS = ((12, 0.64, 1.22), (8, 0.42, 1.62), (4, 0.20, 1.98)) # Candles, radius, height of the cups. The game has the same.
CANDLE = 0.17


def candle(m, x, y, z, high, burnt=0.0):
    m.lathe([(0.017, 0), (0.0165, high - 0.006), (0.012, high), (0.004, high - 0.004), (0, high - 0.004)], (x, y, z), WAX, 8)
    if burnt:
        m.tube([(x + 0.016, y + high - 0.01, z), (x + 0.018, y + high - 0.05 * burnt, z + 0.002)], [0.004, 0.005], WAX, 4)
    m.tube([(x, y + high - 0.004, z), (x + 0.001, y + high + 0.010, z)], 0.0013, IRON, 4, False)


def crown():
    """The rings and their candles. Its origin is on the floor under the middle."""
    m = Mesh()
    for r, (count, radius, y) in enumerate(RINGS):
        a = np.linspace(0, 2 * math.pi, 37)
        m.tube([(radius * math.sin(q), y - 0.05, radius * math.cos(q)) for q in a], 0.011, IRON, 6, False)
        for i in range(count):
            q = 2 * math.pi * i / count
            x, z = radius * math.sin(q), radius * math.cos(q)
            m.lathe([(0, 0), (0.012, 0.002), (0.016, 0.012), (0.045, 0.026), (0.047, 0.032), (0.02, 0.026), (0.02, 0.045), (0, 0.045)], (x, y - 0.045, z), BRASS, 10)
            candle(m, x, y, z, CANDLE, (i * 5 % 4) / 2)
            half = q + math.pi / count # A gilded leaf between each two
            carved_leaf(m, (radius * math.sin(half), y - 0.045, radius * math.cos(half)), 0.42, BRASS, turn(0, math.degrees(half)), 0.012)
        for i in range(4): # Arms from the hub
            q = 2 * math.pi * (i + 0.5) / 4
            m.tube([(k * radius * math.sin(q), y - 0.05 - 0.10 * math.sin(math.pi * k) * (1 - 0.3 * r), k * radius * math.cos(q)) for k in np.linspace(0.04, 1, 7)], 0.008, IRON, 6, False)
        m.lathe([(0, 0), (0.03, 0), (0.038, 0.02), (0.03, 0.045), (0, 0.045)], (0, y - 0.075, 0), IRON, 12)
    m.lathe([(0.013, 0), (0.013, 1.12), (0.02, 1.13), (0.055, 1.17), (0.075, 1.20), (0.07, 1.215), (0.05, 1.20), (0, 1.19)], (0, 1.10, 0), IRON, 12)
    m.lathe([(0.0, 0), (0.028, 0.0), (0.05, 0.035), (0.052, 0.045), (0.034, 0.04), (0, 0.04)], (0, 2.30, 0), BRASS, 14)
    m.lathe([(0.032, 0), (0.0315, 0.234), (0.026, 0.24), (0.006, 0.232), (0, 0.232)], (0, 2.34, 0), WAX, 14)
    m.tube([(0, 2.572, 0), (0.001, 2.592, 0)], 0.002, IRON, 4, False)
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
        carved_leaf(m, (0.140 * math.cos(q), 0.165, 0.140 * math.sin(q)), 0.4, BRASS, turn(0, 90 - math.degrees(q)), 0.010)
    m.lathe([(0, 0), (0.03, 0.0), (0.04, 0.012), (0.012, 0.03), (0, 0.035)], (0, 0.59, 0), BRASS, 14)
    return m


MADE = { # name: (how to make it, how finely Godot bakes it)
    "crown": (crown, 3), "crown_foot": (crown_foot, 2), "candlestick": (candlestick, 3), "flowers": (flowers, 3), "lamp": (sanctuary_lamp, 3), "screen": (screen, 2),
    "stall_end": (stall_end, 2), "stall_back": (lambda: stall_back(0.66, 8), 2), "stall_arm": (stall_arm, 2), "desk": (lambda: desk(5.36, 8), 2), "ledge": (lambda: worn(ledge()), 3),
    "lectern": (lectern, 2), "rail": (rail, 2), "speaker": (speaker, 3), "throne": (throne, 2), "altar": (altar, 2), "tabernacle": (tabernacle, 3), "reredos": (reredos, 2), "credence": (credence, 2),
}


if __name__ == "__main__":
    for name in sys.argv[1:] or MADE:
        make, bake = MADE[name]
        made = make()
        write("choir_" + name, {name: made}, bake=bake)
        print(name, made.triangles())
