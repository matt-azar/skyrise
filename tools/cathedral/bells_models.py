#!/usr/bin/env python3
"""Shapes the bells and their cast letters, their frame, the great clock's works and the carillon of the cathedral.

  python3 tools/cathedral/bells_models.py     writes art/models/cathedral_bells/*.glb

Sizes shared with the scripts are at the top. Turning parts stand on their own axle, at the origin:
bells turn about z, the clock's wheels about x. Needs fonttools for the letters.
"""
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from mesh import *
import bells_clock as c
from fontTools.pens.recordingPen import DecomposingRecordingPen
from fontTools.ttLib import TTFont

FOLDER = "cathedral_bells"
OAK, OLD_OAK, IRON = "cathedral_oak_loose", "cathedral_oak", "cathedral_iron"
BRONZE, BRASS, STEEL, PAINT = (f"cathedral_bells_{q}" for q in ("bronze", "brass", "steel", "paint"))

ALONG_X = turn(0, 0, -90) # Stands what is made upright along +x.
FACE_X = turn(0, 90, 0) # Turns a slab's +z toward +x.
ALONG_Z = turn(90, 0, 0)

# Mouths of the bells, treble to tenor, and the pits they swing in. bells_belfry.gd has the same.
MOUTHS = [0.70, 0.73, 0.78, 0.85, 0.93, 0.98, 1.08, 1.20]
AXLE = 1.42 # How high the bells turn above the floor
ROWS = [(-1.32, 2.52, [8, 7, 2, 1]), (1.22, 2.22, [6, 5, 4, 3])] # Middle x, pit length, bells from north to south
BEAM = 0.18
FRAME_LONG = 5.9


def pits():
    """Bell: (x, z of the bell, z of the wheel), from the middle of the frame."""
    out = {}
    for x, _, bells in ROWS:
        widths = [MOUTHS[b - 1] + 0.26 for b in bells]
        spare = (FRAME_LONG - BEAM * 5 - sum(widths)) / 4
        z = -FRAME_LONG / 2 + BEAM
        for b, w in zip(bells, widths):
            out[b] = (x, z + 0.17 + spare / 2 + (w - 0.2) / 2, z, z + w + spare)
            z += w + spare + BEAM
    return out


def bell_outline():
    """A bell of mouth 1, crown at the top. Outside from lip to crown, then the inside. Height 0 is the lip."""
    outer = [(0.478, 0.0), (0.5, 0.012), (0.497, 0.035), (0.478, 0.075), (0.452, 0.12), (0.456, 0.126), (0.449, 0.132), (0.452, 0.138), (0.445, 0.146), (0.415, 0.21), (0.383, 0.29), (0.358, 0.37), (0.338, 0.45), (0.323, 0.53), (0.312, 0.60),
             (0.316, 0.606), (0.316, 0.614), (0.309, 0.62), (0.306, 0.665), (0.31, 0.671), (0.31, 0.679), (0.303, 0.685), (0.293, 0.715), (0.268, 0.742), (0.22, 0.76), (0.12, 0.775), (0.0, 0.78)]
    inner = [(0.0, 0.725), (0.17, 0.715), (0.24, 0.69), (0.262, 0.64), (0.28, 0.5), (0.315, 0.35), (0.36, 0.22), (0.395, 0.13), (0.415, 0.07), (0.45, 0.02), (0.478, 0.0)]
    return outer, inner


CROWN = 0.82 # From the axle down to the lip, for a bell of mouth 1


def bell_shell(m, sides=40, y=-CROWN):
    outer, inner = bell_outline()
    m.lathe([(r, h + y) for r, h in outer], (0, 0, 0), BRONZE, sides, sharp=50)
    m.lathe([(r, h + y) for r, h in inner], (0, 0, 0), BRONZE, max(16, sides // 2), sharp=50)


def ring_poly(outer, inner, sides=48):
    return Point(0, 0).buffer(outer, sides // 4).difference(Point(0, 0).buffer(inner, sides // 4))


def swinging():
    """Bell, headstock, wheel and stay of a bell of mouth 1. Its mouth is down."""
    m = Mesh()
    bell_shell(m)
    for a in range(4): # Canons, over the crown
        c, s = math.cos(a * math.pi / 2 + 0.78), math.sin(a * math.pi / 2 + 0.78)
        m.tube([(c * 0.15, -0.055, s * 0.15), (c * 0.17, 0.0, s * 0.17), (c * 0.12, 0.05, s * 0.12), (0, 0.055, 0)], 0.024, BRONZE, 6)
    m.box((0.2, 0.19, 0.98), (0, 0.075, 0), OAK)
    for z in (-0.2, 0.2): # Straps
        for x in (-0.108, 0.108):
            m.box((0.014, 0.26, 0.05), (x, 0.05, z), IRON)
        m.box((0.23, 0.014, 0.05), (0, 0.178, z), IRON)
    for z in (-0.44, 0.44):
        m.box((0.214, 0.204, 0.03), (0, 0.075, z), IRON)
    for z in (-0.57, 0.57):
        m.lathe([(0, -0.09), (0.032, -0.09), (0.032, 0.09), (0, 0.09)], (0, 0, z), STEEL, 12, basis=ALONG_Z)
    # The wheel, on the north side
    z = -0.53
    m.slab(ring_poly(0.80, 0.735), 0.05, OAK, at=(0, 0, z))
    for side in (-0.034, 0.034):
        m.slab(ring_poly(0.835, 0.76), 0.018, OAK, at=(0, 0, z + side))
    for a in range(8):
        b = turn(0, 0, a * 45 + 22.5)
        m.box((0.045, 0.72, 0.032), b @ np.array([0, 0.39, 0]) + [0, 0, z], OAK, b)
    m.slab(ring_poly(0.15, 0.03), 0.06, OAK, at=(0, 0, z))
    m.box((0.62, 0.05, 0.03), (0, 0.2, z), OAK)
    m.box((0.62, 0.05, 0.03), (0, -0.2, z), OAK)
    # The stay, which stands the bell up, on the south side
    m.box((0.055, 0.9, 0.05), (0, 0.5, 0.40), OAK)
    m.box((0.12, 0.16, 0.03), (0, 0.12, 0.43), IRON)
    return m


def clapper():
    m = Mesh()
    m.lathe([(0, -0.80), (0.022, -0.795), (0.026, -0.72), (0.05, -0.70), (0.066, -0.665), (0.066, -0.64), (0.05, -0.60), (0.028, -0.575), (0.019, -0.5), (0.017, -0.12), (0.03, -0.09), (0.03, -0.045), (0, -0.04)], (0, 0, 0), IRON, 12)
    return m


def frame():
    """Oak sides between the pits, on beams, with iron ties. The origin is on the floor in the middle."""
    m = Mesh()
    where = pits()
    for x, long, bells in ROWS:
        edges = [where[bells[0]][2] - BEAM / 2] + [where[b][3] + BEAM / 2 for b in bells]
        for z in edges:
            m.box((long, 0.2, BEAM), (x, 0.32, z), OLD_OAK)
            m.box((long, 0.2, BEAM), (x, AXLE - 0.17, z), OLD_OAK)
            for side in (-1, 1):
                m.box((0.17, AXLE - 0.69, BEAM - 0.02), (x + side * (long / 2 - 0.1), (AXLE + 0.15) / 2, z), OLD_OAK)
                a, b = np.array([x + side * (long / 2 - 0.2), 0.42]), np.array([x + side * 0.12, AXLE - 0.28])
                mid, way = (a + b) / 2, b - a
                m.box((np.linalg.norm(way), 0.12, BEAM - 0.05), (mid[0], mid[1], z), OLD_OAK, turn(0, 0, math.degrees(math.atan2(way[1], way[0]))))
            m.box((0.34, 0.07, BEAM - 0.03), (x, AXLE - 0.045, z), IRON) # Bearings
            m.box((0.12, 0.09, BEAM - 0.01), (x, AXLE + 0.03, z), IRON)
        for side in (-1, 1): # Beams along the row, and long bolts
            m.box((0.16, 0.16, FRAME_LONG), (x + side * (long / 2 - 0.12), AXLE - 0.0, 0), OLD_OAK)
            m.tube([(x + side * (long / 2 - 0.45), 0.72, -FRAME_LONG / 2 - 0.02), (x + side * (long / 2 - 0.45), 0.72, FRAME_LONG / 2 + 0.02)], 0.014, IRON, 6)
    for z in (-FRAME_LONG / 2 + 0.3, -0.95, 0.95, FRAME_LONG / 2 - 0.3):
        m.box((4.95, 0.22, 0.26), (-0.125, 0.11, z), OLD_OAK)
    return m


# --- The clock

def gear(teeth, module, thick, material, spokes=6, bore=0.02, hub=0.045, rim=None, solid=False):
    """A toothed wheel on an axle along x."""
    r = teeth * module / 2
    points = []
    for k in range(teeth):
        for part, h in ((-0.27, -1.2), (-0.13, 0.95), (0.13, 0.95), (0.27, -1.2)):
            a = 2 * math.pi * (k + part) / teeth
            points.append(((r + h * module) * math.cos(a), (r + h * module) * math.sin(a)))
    shape = Polygon(points)
    inside = r - 1.2 * module - (rim or max(0.012, r * 0.09))
    if not solid and inside > hub + 0.02:
        window = Point(0, 0).buffer(inside, 10).difference(Point(0, 0).buffer(hub, 8))
        for k in range(spokes):
            a = 2 * math.pi * k / spokes
            wide = max(0.012, r * 0.05)
            arm = Polygon([(-math.sin(a) * wide * 1.3, math.cos(a) * wide * 1.3), (math.cos(a) * r - math.sin(a) * wide, math.sin(a) * r + math.cos(a) * wide), (math.cos(a) * r + math.sin(a) * wide, math.sin(a) * r - math.cos(a) * wide), (math.sin(a) * wide * 1.3, -math.cos(a) * wide * 1.3)])
            window = window.difference(arm)
        shape = shape.difference(window)
    m = Mesh()
    m.slab(shape, thick, material, basis=FACE_X)
    m.lathe([(0, -thick * 0.9), (hub * 0.75, -thick * 0.9), (hub * 0.75, thick * 0.9), (0, thick * 0.9)], (0, 0, 0), material, 14, basis=ALONG_X)
    return m


def rod(m, a, b, r, material=STEEL, sides=10):
    m.lathe([(0, a), (r, a), (r, b), (0, b)], (0, 0, 0), material, sides, basis=ALONG_X)
    return m


def barrel(teeth, module):
    m = gear(teeth, module, 0.024, BRASS, 6, hub=0.06)
    out = [(0, -0.40), (0.135, -0.40), (0.135, -0.385), (0.115, -0.385)]
    for k in range(17):
        out += [(0.115, -0.38 + k * 0.02), (0.108, -0.37 + k * 0.02)]
    m.lathe(out + [(0.115, -0.035), (0.14, -0.035), (0.14, -0.014), (0, -0.014)], (0, 0, 0), OAK, 24, basis=ALONG_X)
    ratchet = [((0.10 if k % 2 else 0.086) * math.cos(2 * math.pi * k / 40), (0.10 if k % 2 else 0.086) * math.sin(2 * math.pi * k / 40)) for k in range(40)]
    m.slab(Polygon(ratchet), 0.012, STEEL, at=(0.022, 0, 0), basis=FACE_X)
    return rod(m, -0.46, 0.2, 0.017)


def escape():
    """Thirty pointed teeth, all leaning one way."""
    points = []
    for k in range(30):
        for part, r in ((0.0, 0.122), (0.42, 0.123), (0.62, 0.15), (0.72, 0.15)):
            a = 2 * math.pi * (k + part) / 30
            points.append((r * math.cos(a), r * math.sin(a)))
    shape = Polygon(points).difference(Point(0, 0).buffer(0.104, 10).difference(unary_union([Point(0, 0).buffer(0.03, 6)] + [rect(-0.12, -0.007, 0.12, 0.007), rect(-0.007, -0.12, 0.007, 0.12)])))
    m = Mesh()
    m.slab(shape, 0.012, BRASS, basis=FACE_X)
    m.placed(gear(20, 0.0035, 0.05, STEEL, solid=True), (-0.13, 0, 0))
    return rod(m, -0.46, 0.16, 0.009)


def pallets():
    """The anchor over the escape wheel. Its axle is the origin."""
    m = Mesh()
    m.slab(Polygon([(-0.018, 0.02), (-0.13, -0.055), (-0.128, -0.12), (-0.098, -0.108), (-0.098, -0.075), (0, -0.028), (0.098, -0.075), (0.098, -0.108), (0.128, -0.12), (0.13, -0.055), (0.018, 0.02)]), 0.016, STEEL, basis=FACE_X)
    m.box((0.012, 0.52, 0.022), (-0.53, -0.25, 0), STEEL) # The crutch, which reaches down to the pendulum
    m.box((0.1, 0.012, 0.03), (-0.57, -0.5, 0), STEEL)
    return rod(m, -0.55, 0.14, 0.009)


def pendulum(long=2.236):
    m = Mesh()
    m.box((0.004, 0.16, 0.05), (0, -0.07, 0), STEEL)
    m.box((0.03, 0.05, 0.08), (0, -0.16, 0), BRASS)
    m.tube([(0, -0.16, 0), (0, -long - 0.2, 0)], 0.017, OAK, 10)
    m.lathe([(0, -0.075), (0.05, -0.07), (0.14, -0.045), (0.19, 0), (0.14, 0.045), (0.05, 0.07), (0, 0.075)], (0, -long, 0), IRON, 28, basis=ALONG_X, sharp=70)
    m.lathe([(0.0, 0.074), (0.06, 0.076), (0.06, 0.082), (0, 0.084)], (0, -long, 0), BRASS, 20, basis=ALONG_X)
    m.lathe([(0, -0.02), (0.03, -0.02), (0.03, 0.02), (0, 0.02)], (0, -long - 0.21, 0), BRASS, 14)
    m.tube([(0, -long - 0.2, 0), (0, -long - 0.3, 0)], 0.007, STEEL, 6)
    return m


def fly():
    m = rod(Mesh(), -0.42, 0.30, 0.009)
    m.placed(gear(12, 0.004, 0.04, STEEL, solid=True), (-0.02, 0, 0))
    m.box((0.02, 0.5, 0.012), (0.27, 0, 0), STEEL)
    for side in (-1, 1):
        m.box((0.006, 0.17, 0.13), (0.27, side * 0.2, 0.0), PAINT, turn(0, 0, 14 * side))
    return m


def count_wheel():
    """Seventy-eight blows to a turn, with a notch after each hour's worth."""
    points, done, notches = [], 0, set()
    for hour in range(1, 13):
        done += hour
        notches.add(done % 78)
    for k in range(78):
        a0, a1 = (2 * math.pi * (k + q) / 78 for q in (-0.30, 0.30))
        cut = k in notches
        r = 0.178 if cut else 0.2
        points += [(r * math.cos(a0), r * math.sin(a0)), (r * math.cos(a1), r * math.sin(a1))]
        points += [(0.2 * math.cos(a1 + 0.004), 0.2 * math.sin(a1 + 0.004)), (0.2 * math.cos(a1 + 0.018), 0.2 * math.sin(a1 + 0.018))]
    window = Point(0, 0).buffer(0.15, 10).difference(unary_union([Point(0, 0).buffer(0.04, 6), rect(-0.2, -0.01, 0.2, 0.01), rect(-0.01, -0.2, 0.01, 0.2)]))
    m = Mesh()
    m.slab(Polygon(points).buffer(0).difference(window), 0.01, BRASS, basis=FACE_X)
    return rod(m, -0.03, 0.03, 0.012)


def lifting():
    """The striking barrel, whose ten pins lift the hammer's lever."""
    m = barrel(120, 0.005)
    m.placed(gear(10, 0.0051, 0.02, STEEL, solid=True, hub=0.012), (0.27, 0, 0))
    rod(m, 0.2, 0.37, 0.013)
    for k in range(10):
        a = 2 * math.pi * k / 10
        m.lathe([(0, 0), (0.012, 0), (0.012, 0.05), (0, 0.055)], (0.01, 0.235 * math.cos(a), 0.235 * math.sin(a)), STEEL, 8, basis=ALONG_X)
    return m


def clock_frame(axles):
    """Two cast sides of the works, before and behind the wheels, on a strong stand."""
    m = Mesh()
    for x in (0.23, -0.47):
        shape = unary_union([rect(-1.5, 1.05, 1.5, 1.15), rect(-1.5, 1.60, 1.5, 1.66), *[rect(z - 0.035, 1.1, z + 0.035, 1.63) for z in (-1.46, -0.18, 0.05, 1.46)]])
        for z, y in axles:
            shape = shape.union(Point(z, y).buffer(0.045, 8))
            if y > 1.62:
                shape = shape.union(Polygon([(z - 0.09, 1.62), (z + 0.09, 1.62), (z + 0.035, y), (z - 0.035, y)]))
            else:
                shape = shape.union(rect(z - 0.028, 1.1, z + 0.028, y))
        m.slab(shape, 0.03, PAINT, at=(x, 0, 0), basis=turn(0, -90, 0))
        for z, y in axles:
            m.lathe([(0, -0.024), (0.026, -0.022), (0.026, 0.022), (0, 0.024)], (x, y, z), BRASS, 12, basis=ALONG_X)
        for z in (-1.42, 1.42):
            m.lathe([(0, 1.66), (0.03, 1.66), (0.018, 1.69), (0.034, 1.72), (0.03, 1.755), (0, 1.775)], (x, 0, z), BRASS, 14)
    for z in (-1.46, 1.46):
        for y in (1.1, 1.63):
            m.box((0.7, 0.045, 0.05), (-0.12, y, z), PAINT)
    # The tripod the pendulum hangs from, behind
    z, y = c.HANG
    for side in (-0.85, 0.75):
        m.tube([(-0.47, 1.62, z + side), (-0.62, y + 0.04, z)], 0.02, PAINT, 8)
    m.tube([(0.23, 1.64, z - 0.0), (0.23, 2.1, z), (-0.62, y + 0.04, z)], 0.018, PAINT, 8)
    m.box((0.1, 0.07, 0.12), (-0.62, y + 0.04, z), PAINT)
    # The stand: turned iron legs on an oak sill
    for x in (0.2, -0.44):
        for z in (-1.35, 0.0, 1.35):
            m.lathe([(0, 0.16), (0.075, 0.16), (0.075, 0.2), (0.045, 0.235), (0.038, 0.3), (0.05, 0.58), (0.05, 0.62), (0.036, 0.9), (0.045, 0.98), (0.07, 1.0), (0.07, 1.05), (0, 1.05)], (x, 0, z), PAINT, 16)
        m.box((0.2, 0.16, 3.1), (x, 0.08, 0), OLD_OAK)
    for z in (-1.35, 1.35):
        m.box((0.5, 0.14, 0.16), (-0.12, 0.09, z), OLD_OAK)
    return m


NUMERALS = ["XII", "I", "II", "III", "IIII", "V", "VI", "VII", "VIII", "IX", "X", "XI"]
DIAL = 1.18


def numeral(text, tall=0.24):
    strokes, x = [], 0
    def bar(x0, x1, w): return Polygon([(x0 - w / 2, 0), (x0 + w / 2, 0), (x1 + w / 2, tall), (x1 - w / 2, tall)])
    for c in text:
        if c == "I":
            strokes += [bar(x + 0.03, x + 0.03, 0.034)]
            x += 0.062
        elif c == "V":
            strokes += [bar(x + 0.07, x + 0.02, 0.034), bar(x + 0.07, x + 0.12, 0.016)]
            x += 0.145
        else:
            strokes += [bar(x + 0.12, x + 0.02, 0.034), bar(x + 0.02, x + 0.12, 0.016)]
            x += 0.145
    strokes += [rect(0, 0, x, 0.012), rect(0, tall - 0.012, x, tall)]
    from shapely.affinity import translate
    return translate(unary_union(strokes), -x / 2 , 0)


def dial():
    """The skeleton of the dial, facing -x toward the street. Its middle is the origin."""
    from shapely.affinity import rotate, translate
    shape = unary_union([ring_poly(DIAL, DIAL - 0.055, 96), ring_poly(0.985, 0.955, 96), ring_poly(0.70, 0.67, 72), ring_poly(0.13, 0.08, 32)])
    for i, text in enumerate(NUMERALS):
        shape = shape.union(rotate(translate(numeral(text, 0.262), 0, 0.695), -30 * i, origin=(0, 0)))
    for k in range(60):
        shape = shape.union(rotate(rect(-0.011 if k % 5 else -0.022, 0.975, 0.011 if k % 5 else 0.022, DIAL - 0.04), -6 * k, origin=(0, 0)))
    for k in range(6): # Bars from the middle to the ring
        shape = shape.union(rotate(rect(-0.011, 0.1, 0.011, 0.68), 60 * k + 30, origin=(0, 0)))
    m = Mesh()
    m.slab(shape, 0.03, IRON, basis=turn(0, -90, 0))
    m.slab(ring_poly(DIAL + 0.13, DIAL - 0.03, 96), 0.16, "cathedral_carved", at=(0.05, 0, 0), basis=FACE_X)
    m.slab(ring_poly(DIAL + 0.09, DIAL + 0.05, 96), 0.05, "cathedral_carved", at=(0.14, 0, 0), basis=FACE_X)
    return m


def hand(long, wide, tail):
    """Points up. Seen from both sides."""
    shape = unary_union([Polygon([(-wide * 0.5, -tail), (wide * 0.5, -tail), (wide * 0.32, 0), (wide * 0.5, long * 0.62), (0, long), (-wide * 0.5, long * 0.62), (-wide * 0.32, 0)]), Point(0, 0).buffer(wide * 0.95, 8), Point(0, -tail).buffer(wide * 0.8, 8)])
    m = Mesh()
    m.slab(shape, 0.012, IRON, basis=turn(0, -90, 0))
    return m


def weight():
    m = Mesh()
    for k in range(5):
        m.lathe([(0, 0), (0.125, 0), (0.135, 0.01), (0.135, 0.085), (0.125, 0.095), (0, 0.095)], (0, k * 0.1, 0), IRON, 20)
    m.tube([(0, 0.5, 0), (0, 0.66, 0)], 0.014, STEEL, 8)
    m.lathe([(0, -0.02), (0.075, -0.02), (0.06, 0), (0.075, 0.02), (0, 0.02)], (0, 0.73, 0), OAK, 18, basis=ALONG_X)
    return m


def crank():
    m = Mesh()
    m.box((0.02, 0.34, 0.035), (0.03, 0.15, 0), STEEL)
    m.lathe([(0, 0), (0.026, 0), (0.026, 0.09), (0, 0.09)], (-0.03, 0, 0), STEEL, 12, basis=ALONG_X)
    m.lathe([(0, 0.04), (0.014, 0.04), (0.02, 0.08), (0.021, 0.14), (0.015, 0.18), (0, 0.185)], (0, 0.30, 0), OAK, 12, basis=ALONG_X)
    return m


# --- The carillon

def small_bell():
    """Mouth 1, hung from its crown at the origin."""
    m = Mesh()
    bell_shell(m, 22, y=-0.86)
    m.lathe([(0, -0.09), (0.09, -0.09), (0.07, -0.05), (0.07, 0.0), (0, 0.0)], (0, 0, 0), IRON, 10)
    return m


def small_clapper():
    m = Mesh()
    m.lathe([(0, -0.78), (0.045, -0.765), (0.065, -0.72), (0.045, -0.675), (0.014, -0.65), (0.012, 0), (0, 0)], (0, 0, 0), IRON, 8)
    return m


def baton():
    """An oak stick with a round end, pointing at the player along +z. Its hinge is the origin."""
    m = Mesh()
    m.box((0.018, 0.026, 0.3), (0, 0, 0.15), OAK)
    m.lathe([(0, 0.28), (0.012, 0.28), (0.0165, 0.30), (0.0165, 0.40), (0.012, 0.418), (0, 0.422)], (0, 0, 0), OAK, 12, basis=turn(90, 0, 0))
    return m


# --- What is cast on the bells

NAME = 0.165 # How high the name's letters stand above the lip, and the verse's: low, where they show under the frame's beam
BAND = 0.25


def cast(face, words, tall, foot, middle, m, space=0.0, sides=True):
    """Raised letters around a bell of mouth 1, read from outside. `middle` is the way they face, in degrees from +z."""
    glyphs, names = face.getGlyphSet(), face.getBestCmap()
    scale = tall / face["OS/2"].sCapHeight
    outer = np.array(bell_outline()[0])
    order = np.argsort(outer[:19, 1])
    radius = lambda h: np.interp(h, outer[order, 1], outer[order, 0])
    x, made = 0.0, []
    for c in words:
        glyph = glyphs[names[ord(c)]]
        pen = DecomposingRecordingPen(glyphs)
        glyph.draw(pen)
        made.append((x, pen.value))
        x += glyph.width * scale + space
    around = radius(foot + tall / 2)
    for start, strokes in made:
        shape = outline_of(strokes, scale)
        if shape.is_empty:
            continue
        own = Mesh()
        own.slab(shape, 0.007, BRASS, faces="front")
        for p, n, uv, tri in own.parts[BRASS]:
            if not sides and abs(n[0][2]) < 0.5:
                continue
            a = (p[:, 0] + start - x / 2) / around + math.radians(middle)
            r = radius(foot + p[:, 1]) + (p[:, 2] + 0.0035 if sides else 0.004)
            way = np.stack([np.sin(a), np.zeros(len(a)), np.cos(a)], 1)
            across = np.stack([np.cos(a), np.zeros(len(a)), -np.sin(a)], 1)
            m.parts.setdefault(BRASS, []).append((way * r[:, None] + [0, 1, 0] * (foot + p[:, 1] - CROWN)[:, None], across * n[:, :1] + [0, 1, 0] * n[:, 1:2] + way * n[:, 2:], uv, tri))


def outline_of(strokes, scale, steps=2):
    """A letter's outline as a shapely shape."""
    rings, ring = [], []
    for what, points in strokes:
        if what == "moveTo":
            ring = [points[0]]
        elif what == "lineTo":
            ring.append(points[0])
        elif what == "qCurveTo":
            points = list(points)
            while len(points) > 1:
                control = points.pop(0)
                end = points[0] if len(points) == 1 else ((control[0] + points[0][0]) / 2, (control[1] + points[0][1]) / 2)
                begin = ring[-1]
                ring += [tuple((1 - q) ** 2 * u + 2 * q * (1 - q) * v + q * q * w for u, v, w in zip(begin, control, end)) for q in (k / steps for k in range(1, steps + 1))]
        elif what == "curveTo":
            begin, (one, two, end) = ring[-1], points
            ring += [tuple((1 - q) ** 3 * u + 3 * q * (1 - q) ** 2 * v + 3 * q * q * (1 - q) * w + q ** 3 * z for u, v, w, z in zip(begin, one, two, end)) for q in (k / steps for k in range(1, steps + 1))]
        else:
            rings.append(ring)
    shape = Polygon()
    for ring in rings: # Holes are drawn inside what they are cut from.
        shape = shape.symmetric_difference(Polygon(np.array(ring) * scale).buffer(0))
    return shape.simplify(0.0002)


def cast_letters():
    """One node for each bell: its verse around the waist, and its name on both sides."""
    face = TTFont(ROOT / "art/fonts/serif_bold.ttf")
    about = json.loads((ROOT / "data/cathedral/bells_ring.json").read_text())
    nodes = {}
    for i, bell in enumerate(about["bells"]):
        m = Mesh()
        verse = bell["cast"] + ("  " + bell["from"].upper().replace(":", " ") if bell["from"][-1].isdigit() else "")
        near = 90 if i + 1 in ROWS[1][2] else 270 # Toward +x or -x, where people walk
        for middle in (near, near + 180) if len(verse) < 26 else (near,):
            cast(face, verse, 0.03, BAND, middle, m, 0.0045, sides=False)
        for middle in (90, 270):
            cast(face, bell["name"].upper(), 0.062, NAME, middle, m, 0.01)
        nodes[f"letters_{i + 1}"] = m
    return nodes


if __name__ == "__main__":
    write("bell", {"swing": swinging(), "clapper": clapper()}, bake=3, folder=FOLDER)
    write("frame", {"frame": frame()}, bake=2, texel=0.1, folder=FOLDER)
    # Clock
    write("works", {"frame": clock_frame(c.AXLES)}, bake=2, texel=0.06, folder=FOLDER)
    center, third = gear(120, 0.004, 0.018, BRASS, 5), gear(100, 0.0035, 0.014, BRASS, 5, hub=0.035)
    rod(center.placed(gear(24, 0.005, 0.05, STEEL, solid=True), (-0.10, 0, 0)), -0.50, 0.25, 0.012)
    rod(third.placed(gear(15, 0.004, 0.05, STEEL, solid=True), (0.13, 0, 0)), -0.46, 0.2, 0.010)
    locking = gear(96, 0.004, 0.016, BRASS, 5)
    rod(locking.placed(gear(12, 0.005, 0.06, STEEL, solid=True), (-0.10, 0, 0)), -0.56, 0.12, 0.012)
    write("wheels", {"great": barrel(144, 0.005), "center": center, "third": third, "escape": escape(), "pallets": pallets(), "pendulum": pendulum(),
                     "strike": lifting(), "locking": locking, "fly": fly(), "count": count_wheel(), "bevel": gear(30, 0.004, 0.02, BRASS, solid=True), "weight": weight(), "crank": crank()}, bake=3, folder=FOLDER)
    write("dial", {"dial": dial()}, bake=2, texel=0.08, folder=FOLDER)
    write("hands", {"minute": hand(0.98, 0.085, 0.26), "hour": hand(0.66, 0.125, 0.18)}, bake=3, folder=FOLDER)
    write("carillon", {"bell": small_bell(), "clapper": small_clapper(), "baton": baton()}, bake=3, folder=FOLDER)
    write("letters", cast_letters(), bake=3, folder=FOLDER)
