#!/usr/bin/env python3
"""Makes the furniture and plate of the cloister, the chapter house and the sacristy that no scan was found for:
Our Lady's pedestal, the lectern, the thurible, the cruets, the altar bread irons, the stoles, and the frames of
the pictures that cloister_art.py packs.

  python3 tools/cathedral/cloister_things.py      Writes art/models/cathedral/cloister_<thing>.glb
"""
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent / "floors")]
from mesh import *
from cloister_stone import Mesh

OAK, STONE, SILVER, GLASS = "cathedral_oak_loose", "cathedral_carved_loose", "cathedral_cloister_silver", "cathedral_cloister_glass"
WEATHERED, BRASS, IRON = "cathedral_carved", "cathedral_cloister_brass", "cathedral_iron"


def around(n, start=0.0):
    """The way each side of an n-sided tower faces: (angle, basis with z outward)."""
    for i in range(n):
        a = start + 2 * math.pi * i / n
        yield a, np.array([[math.cos(a), 0, math.sin(a)], [0, 1, 0], [-math.sin(a), 0, math.cos(a)]])


def pedestal():
    """A square pedestal for Our Lady, with a step to kneel on in front and room for words on its face. Its top is at 0.92."""
    m = Mesh()
    square = lambda r: r / math.cos(math.pi / 4)
    ring = lambda outline, mat=WEATHERED: m.lathe([[square(r), y] for r, y in outline], (0, 0, 0), mat, 4, turned=45)
    ring([[0.46, 0], [0.46, 0.13], [0.445, 0.145], [0.36, 0.146]])
    ring([[0.36, 0.146], [0.36, 0.21], [0.345, 0.235], [0.315, 0.25], [0.31, 0.27], [0.29, 0.28], [0.29, 0.72]])
    ring([[0.29, 0.72], [0.30, 0.725], [0.305, 0.74], [0.30, 0.755], [0.31, 0.77], [0.345, 0.80], [0.36, 0.82], [0.37, 0.845], [0.37, 0.89], [0.355, 0.92], [0, 0.92]])
    for a, basis in around(4): # A sunk panel on each face
        frame = rect(-0.25, 0.31, 0.25, 0.70).difference(rect(-0.215, 0.345, 0.215, 0.665))
        m.slab(frame, 0.016, WEATHERED, at=basis @ [0, 0, 0.297], basis=basis)
    return m


def lectern():
    """An oak lectern. The reader stands at -z; the desk rises away from them, and what lies on it is read from there."""
    m = Mesh()
    m.lathe([[0.36, 0], [0.36, 0.05], [0.345, 0.07], [0.30, 0.075]], (0, 0, 0), OAK, 8, turned=22.5)
    m.lathe([[0.30, 0.075], [0.30, 0.11], [0.27, 0.14], [0.21, 0.155], [0.18, 0.19], [0.165, 0.2]], (0, 0, 0), OAK, 8, turned=22.5)
    # A six-sided shaft like a little tower, open tracery round a solid core
    m.lathe([[0.075, 0.18], [0.075, 0.98]], (0, 0, 0), OAK, 12)
    for a, basis in around(6):
        wide = 0.155 * math.tan(math.pi / 6)
        for low, high in ((0.24, 0.55), (0.622, 0.93)):
            panel = rect(-wide, low - 0.04, wide, high + 0.03).difference(opening(wide * 0.68, high - 0.13, 0.11, low))
            m.slab(panel, 0.022, OAK, at=basis @ [0, 0, 0.146], basis=basis)
        c = a + math.pi / 6
        at = np.array([math.sin(c), 0, math.cos(c)]) * 0.175
        m.lathe([[0.026, 0.16], [0.026, 0.2], [0.014, 0.225], [0.014, 0.56], [0.022, 0.575], [0.022, 0.59], [0.014, 0.605], [0.014, 0.93], [0.026, 0.955], [0.028, 0.98]], at, OAK, 8)
    m.lathe([[0.17, 0.95], [0.20, 0.97], [0.205, 0.99], [0.17, 1.0], [0.10, 1.04], [0, 1.04]], (0, 0, 0), OAK, 6, turned=0)
    # The desk, sloping up away from the reader
    tilt = turn(-26, 0, 0) # x right, y up the slope once laid down
    lie = tilt @ np.array([[-1, 0, 0], [0, 0, 1], [0, 1, 0]], float)
    top = np.array([0, 1.16, 0.0])
    m.slab(rect(-0.34, -0.25, 0.34, 0.25), 0.028, OAK, at=top, basis=lie)
    path = [top + lie @ np.array(q, float) for q in ((-0.34, -0.25, 0.016), (0.34, -0.25, 0.016), (0.34, 0.25, 0.016), (-0.34, 0.25, 0.016))]
    m.sweep(path, [(-0.014, -0.02), (-0.018, 0.0), (-0.008, 0.012), (0.008, 0.012), (0.018, 0.0), (0.014, -0.02)], OAK, up=lie @ [0, 0, 1], closed=True)
    m.sweep([top + lie @ np.array([x, -0.238, 0.02]) for x in (-0.335, 0.335)], [(-0.016, 0), (-0.016, 0.034), (0, 0.044), (0.016, 0.034), (0.016, 0)], OAK, up=lie @ [0, 0, 1], caps=True)
    for x in (-0.22, 0.22): # Pierced brackets carry it
        side = Polygon([(-0.19, 1.045), (0.17, 1.215), (0.17, 1.13), (0.10, 1.03), (-0.13, 1.0)])
        hole = foil(0.05, 1.1, 0.045, 4)
        m.slab(side.difference(hole), 0.024, OAK, at=(x * 0.7, 0, 0), basis=np.array([[0, 0, 1], [0, 1, 0], [1, 0, 0]], float))
    # The face toward the chapter: a panel with a cross
    face = top + lie @ np.array([0, 0.25, -0.016])
    m.slab(rect(-0.32, -0.20, 0.32, 0.0), 0.02, OAK, at=face + [0, 0.0, -0.02])
    cross = unary_union([rect(-0.011, -0.17, 0.011, -0.03), rect(-0.045, -0.085, 0.045, -0.063), *[Point(x, y).buffer(0.016, 5) for x, y in ((0, -0.17), (0, -0.03), (-0.045, -0.074), (0.045, -0.074))]])
    m.slab(cross, 0.012, BRASS, at=face + [0, 0, -0.005])
    for s_ in (-1, 1):
        ring = foil(s_ * 0.2, -0.1, 0.06, 4).difference(foil(s_ * 0.2, -0.1, 0.042, 4))
        m.slab(ring, 0.012, OAK, at=face + [0, 0, -0.005])
    return m


CHAIN, FOOT = 0.62, -0.69 # As in game/props/cathedral/cloister_thurible.gd: the hook is the origin


def links(m, start, end, long=0.022, thick=0.0014):
    """A chain of small links, each a quarter turn from the last."""
    start, end = np.array(start, float), np.array(end, float)
    way = end - start
    count = round(np.linalg.norm(way) / (long * 0.76))
    way = way / np.linalg.norm(way)
    across = np.cross(way, [0, 0, 1.0]); across /= np.linalg.norm(across)
    other = np.cross(way, across)
    for i in range(count):
        middle = start + (end - start) * (i + 0.5) / count
        out = across if i % 2 else other
        path = [middle + way * (long / 2 - 0.003) * math.sin(q) + out * 0.0042 * math.cos(q) for q in np.linspace(0, 2 * math.pi, 6)]
        m.tube(path, thick, SILVER, 3, caps=False)


def thurible():
    """A silver thurible like a small Gothic chapel, after the ones in Schongauer's day: a lobed bowl and a pierced lid with a cross."""
    bowl = Mesh()
    bowl.lathe([[0.043, 0], [0.044, 0.005], [0.036, 0.012], [0.018, 0.018], [0.013, 0.026], [0.017, 0.031], [0.013, 0.036]], (0, FOOT, 0), SILVER, 24)
    rows = [] # The bowl's belly has eight lobes
    for t in np.linspace(0, 1, 9):
        r, y = 0.013 + 0.049 * math.sin(t * math.pi / 2) ** 0.8, 0.036 + 0.044 * (1 - math.cos(t * math.pi / 2))
        rows.append([((r * (1 + 0.075 * math.sin(math.pi * t) * abs(math.cos(4 * a)) )) * math.sin(a), FOOT + y, (r * (1 + 0.075 * math.sin(math.pi * t) * abs(math.cos(4 * a)))) * math.cos(a)) for a in np.linspace(0, 2 * math.pi, 49)[:-1]])
    bowl.grid(rows, SILVER, flip=True, closed=True)
    bowl.lathe([[0.061, 0.078], [0.066, 0.08], [0.067, 0.086], [0.063, 0.089], [0.056, 0.089], [0.054, 0.082], [0.044, 0.058], [0, 0.050]], (0, FOOT, 0), SILVER, 32)
    for i in range(3):
        a = 2 * math.pi * i / 3
        out = np.array([math.sin(a), 0, math.cos(a)])
        bowl.lathe([[0.002, 0.07], [0.006, 0.078], [0.006, 0.088], [0.002, 0.092]], out * 0.069 + [0, FOOT, 0], SILVER, 8)
        links(bowl, out * 0.069 + [0, FOOT + 0.092, 0], out * 0.017 + [0, -0.036, 0])
    bowl.lathe([[0, -0.040], [0.022, -0.038], [0.024, -0.034], [0.018, -0.028], [0.006, -0.022], [0.004, -0.014], [0, -0.014]], (0, 0, 0), SILVER, 20)
    bowl.tube([(math.cos(q) * 0.013, math.sin(q) * 0.013 - 0.003, 0) for q in np.linspace(-math.pi / 2, 1.5 * math.pi, 17)], 0.002, SILVER, 6, caps=False)
    lid = Mesh()
    lid.lathe([[0.058, 0], [0.067, 0.001], [0.068, 0.006], [0.062, 0.010], [0.056, 0.011]], (0, 0, 0), SILVER, 32)
    for (n, r, low, high, gable), start in (((6, 0.050, 0.010, 0.036, 0.020), 0.0), ((6, 0.024, 0.056, 0.076, 0.012), math.pi / 6)):
        half = r * math.tan(math.pi / n)
        for a, basis in around(n, start):
            wall = Polygon([(-half, low), (half, low), (half, high), (0, high + gable), (-half, high)]).difference(unary_union([opening(half * 0.32, high - 0.012 * r / 0.05, 0.012 * r / 0.05, low + 0.004, x, 4) for x in (-half * 0.42, half * 0.42)]))
            wall = wall.difference(foil(0, high + gable * 0.25, half * 0.24, 4, 0, 3))
            lid.slab(wall, 0.0025, SILVER, at=basis @ [0, 0, r - 0.001], basis=basis)
            c = a + math.pi / n
            at = np.array([math.sin(c), 0, math.cos(c)]) * (r / math.cos(math.pi / n))
            tall = 0.024 * r / 0.05 + 0.006
            lid.lathe([[0.0035, low], [0.0035, high], [0.0045, high + 0.002], [0.0028, high + 0.005], [0.0008, high + tall], [0, high + tall + 0.001]], at, SILVER, 6)
    lid.lathe([[0.050, 0.034], [0.036, 0.047], [0.026, 0.056], [0.022, 0.058]], (0, 0, 0), SILVER, 6, turned=30)
    lid.lathe([[0.0245, 0.075], [0.012, 0.096], [0.005, 0.112], [0.007, 0.115], [0.007, 0.119], [0.003, 0.122]], (0, 0, 0), SILVER, 6, turned=0)
    cross = unary_union([rect(-0.0022, 0.120, 0.0022, 0.150), rect(-0.0105, 0.135, 0.0105, 0.1394), *[Point(x, y).buffer(0.0036, 4) for x, y in ((0, 0.151), (-0.0112, 0.1372), (0.0112, 0.1372))]])
    lid.slab(cross, 0.0032, SILVER)
    links(lid, (0, 0.154, 0), (0, 0.154 + 0.36, 0))
    return {"bowl": bowl, "lid": lid}


def cruets():
    """Two glass cruets with silver mounts, a cross on each lid. The wine and water in them are the script's."""
    whole = {}
    for name in ("cruet", "tray"):
        whole[name] = Mesh()
    c = whole["cruet"]
    c.lathe([[0.024, 0.006], [0.030, 0.018], [0.034, 0.040], [0.031, 0.062], [0.019, 0.084], [0.013, 0.100], [0.0135, 0.116]], (0, 0, 0), GLASS, 24)
    c.lathe([[0.026, 0], [0.028, 0.002], [0.027, 0.006], [0.022, 0.010]], (0, 0, 0), SILVER, 24)
    c.lathe([[0.0145, 0.106], [0.0155, 0.109], [0.0150, 0.118], [0.0165, 0.121], [0.0165, 0.124], [0.010, 0.130], [0.004, 0.134], [0.005, 0.138], [0, 0.140]], (0, 0, 0), SILVER, 20)
    c.slab(unary_union([rect(-0.0015, 0.138, 0.0015, 0.158), rect(-0.007, 0.147, 0.007, 0.150)]), 0.003, SILVER)
    c.tube([(0.015, 0.112, 0), (0.030, 0.116, 0), (0.044, 0.102, 0), (0.046, 0.078, 0), (0.038, 0.056, 0), (0.0335, 0.048, 0)], [0.0022, 0.0028, 0.003, 0.003, 0.0026, 0.002], SILVER, 8)
    c.tube([(-0.0145, 0.110, 0), (-0.022, 0.117, 0), (-0.027, 0.124, 0)], [0.005, 0.0035, 0.003], SILVER, 8)
    whole["tray"].lathe([[0.072, 0], [0.080, 0.002], [0.098, 0.010], [0.102, 0.011], [0.102, 0.0135], [0.096, 0.013], [0.078, 0.005], [0, 0.004]], (0, 0, 0), SILVER, 36, scale=(1.25, 1, 0.9))
    return whole


def irons():
    """The long tongs that bake altar bread, two at a time. The lower plate is cut with a cross and with IHS, so that they stand
    out on the bread. The handles run toward +z."""
    lower, upper = Mesh(), Mesh()
    steel = "cathedral_cloister_steel"
    plate = rect(-0.082, -0.055, 0.082, 0.055).buffer(0.008, 4)
    flat = np.array([[1, 0, 0], [0, 0, 1], [0, -1, 0]], float) # The drawing lies on its back, its top toward -z
    marks = []
    for x in (-0.042, 0.042):
        marks += [Point(x, 0).buffer(0.0345, 20).difference(Point(x, 0).buffer(0.0325, 20))]
    marks += [rect(-0.0445, -0.024, -0.0395, 0.024), rect(-0.066, -0.0005, -0.018, 0.0045)]
    marks += [rect(0.024, -0.013, 0.027, 0.013), rect(0.034, -0.013, 0.037, 0.013), rect(0.047, -0.013, 0.050, 0.013), rect(0.034, -0.0015, 0.050, 0.0015), rect(0.0405, 0.0, 0.0435, 0.023), rect(0.036, 0.015, 0.048, 0.018)]
    marks += [LineString([(0.064, 0.010), (0.060, 0.013), (0.056, 0.010), (0.057, 0.003), (0.063, -0.003), (0.064, -0.010), (0.060, -0.013), (0.056, -0.010)]).buffer(0.0014)]
    lower.slab(plate, 0.011, steel, at=(0, 0, 0), basis=flat)
    lower.slab(unary_union(marks).intersection(plate), 0.0016, "cathedral_iron", at=(0, 0.0061, 0), basis=flat)
    upper.slab(plate, 0.011, steel, at=(0, 0, 0), basis=flat)
    upper.slab(unary_union([rect(-0.004, -0.04, 0.004, 0.04), rect(-0.06, -0.004, 0.06, 0.004)]).buffer(0.002, 2), 0.006, steel, at=(0, 0.008, 0), basis=flat)
    for m, s_ in ((lower, -1), (upper, 1)):
        m.tube([(0, 0, 0.055), (s_ * 0.004, 0, 0.09), (s_ * 0.012, 0, 0.16), (s_ * 0.014, 0, 0.44), (s_ * 0.026, 0, 0.60), (s_ * 0.030, 0, 0.62)], [0.009, 0.007, 0.0062, 0.006, 0.0062, 0.0085], "cathedral_iron", 10)
        m.tube([(s_ * 0.030 + 0.016 * math.sin(q) * s_, 0, 0.636 - 0.016 * math.cos(q)) for q in np.linspace(0, 2 * math.pi, 13)], 0.0048, "cathedral_iron", 6, caps=False)
    lower.lathe([[0.010, -0.007], [0.011, -0.004], [0.011, 0.018], [0.008, 0.022], [0, 0.022]], (0, 0, 0.125), "cathedral_iron", 12)
    return {"lower": lower, "upper": upper}


def stole():
    """A stole laid in two in a drawer: cloth, and the crosses and fringes on it. It runs along x."""
    cloth, gold = Mesh(), Mesh()
    dice = np.random.default_rng(3)
    for k, z in enumerate((-0.052, 0.052)):
        xs = np.linspace(-0.55, 0.55, 45)
        y = 0.010 + 0.0035 * np.sin(xs * 9 + k * 2) * np.sin(xs * 4 + 1)
        wide = 0.042 + 0.012 * np.clip((xs - 0.2) / 0.35, 0, 1)
        lay = lambda a, b_, lift=0.0, x=xs: [[(q, float(np.interp(q, xs, y)) + lift, z + float(np.interp(q, xs, wide)) * v) for v in np.linspace(a, b_, 5)] for q in x]
        cloth.grid(lay(-1, 1), "cathedral_cobalt_loose", flip=True)
        for v in (-1, 1):
            cloth.grid([[(q, h, z + v * w_) for h in ((0, y_) if v > 0 else (y_, 0))] for q, y_, w_ in zip(xs, y, wide)], "cathedral_cobalt_loose", flip=True)
            gold.grid(lay(*sorted((v, v * 0.86)), 0.0012), "cathedral_cloister_gold", flip=True)
        gold.grid(lay(-1, 1, 0.0012, np.linspace(0.51, 0.55, 5)), "cathedral_cloister_gold", flip=True)
        for q in np.linspace(-0.052, 0.052, 27):
            gold.tube([(0.548, 0.012, z + q), (0.565, 0.006, z + q * 1.03), (0.588 + dice.uniform(-0.003, 0.003), 0.002, z + q * 1.06 + dice.normal(0, 0.001))], 0.0013, "cathedral_cloister_gold", 3, caps=False)
        flat = np.array([[0, 1, 0], [0, 0, 1], [1, 0, 0]], float).T # The cross stands toward -x
        h = float(np.interp(0.44, xs, y))
        gold.slab(unary_union([rect(-0.0055, -0.034, 0.0055, 0.034), rect(-0.024, 0.004, 0.024, 0.015)]), 0.003, "cathedral_cloister_gold", at=(0.44, h + 0.0022, z), basis=np.array([[0, -1, 0], [0, 0, 1], [-1, 0, 0]], float))
    # Where it turns, at the far end
    a = np.linspace(-math.pi / 2, math.pi / 2, 13)
    rows = [[(-0.55 - math.cos(q) * r, 0.010, math.sin(q) * r) for r in np.linspace(0.010, 0.094, 5)] for q in a]
    cloth.grid(rows, "cathedral_cobalt_loose", flip=False)
    cloth.grid([[(-0.55 - math.cos(q) * 0.094, h, math.sin(q) * 0.094) for h in (0.010, 0)] for q in a], "cathedral_cobalt_loose", flip=False)
    return {"cloth": cloth, "gold": gold}


def framed(m, w, h, at, basis, uv, picture, thick=0.030, wide=0.030):
    """A picture w by h in an oak frame, its back at `at`."""
    u0, v0, u1, v1 = uv
    own = Mesh()
    own.add(picture, [(-w / 2, -h / 2, 0.012), (w / 2, -h / 2, 0.012), (w / 2, h / 2, 0.012), (-w / 2, h / 2, 0.012)], [(0, 1, 2), (0, 2, 3)], [(0, 0, 1)] * 4, [(u0, v1), (u1, v1), (u1, v0), (u0, v0)])
    x, y = w / 2 + wide / 2 - 0.004, h / 2 + wide / 2 - 0.004
    k = wide / 2
    own.sweep([(-x, -y, 0), (x, -y, 0), (x, y, 0), (-x, y, 0)], [(-k, 0), (-k, thick * 0.55), (-k * 0.5, thick * 0.62), (-k * 0.2, thick), (k * 0.55, thick), (k * 0.8, thick * 0.85), (k, thick * 0.8), (k, 0)], "cathedral_oak", up=(0, 0, 1), closed=True)
    m.placed(own, at, basis)


def rood():
    """What the crucifix over the screen stands in: a molded socket with a scroll at each side. The beam's top is the origin."""
    m = Mesh()
    m.sweep([(-0.24, 0, 0), (0.24, 0, 0)], [(-0.07, 0), (-0.07, 0.02), (-0.05, 0.035), (0.05, 0.035), (0.07, 0.02), (0.07, 0)], "cathedral_oak", caps=True)
    m.box((0.15, 0.2, 0.11), (0, 0.12, 0), "cathedral_oak")
    m.sweep([(-0.08, 0.215, 0), (0.08, 0.215, 0)], [(-0.07, -0.02), (-0.07, 0.0), (-0.055, 0.015), (0.055, 0.015), (0.07, 0.0), (0.07, -0.02)], "cathedral_oak", caps=True)
    for s_ in (-1, 1):
        path = [(0.07, 0.19), (0.10, 0.12), (0.15, 0.07), (0.20, 0.06), (0.225, 0.085), (0.205, 0.11), (0.18, 0.095)]
        m.sweep([(s_ * x, y, 0) for x, y in path], [(-0.035, -0.016), (-0.035, 0.012), (0, 0.018), (0.035, 0.012), (0.035, -0.016)], "cathedral_oak", up=(0, 1, 0.001), caps=True)
    return m


def apostles():
    """Thirteen woodcuts, one for each arch of the south stalls. The wall is at z = 0, as for the stalls."""
    import cathedral_cloister as plan
    m = Mesh()
    for i in range(13):
        x = (i - 6) * plan.SEAT
        u, v = i % 7 / 7, i // 7 / 2
        framed(m, 0.388, 0.68, (x, 1.86, 0.062), np.eye(3), (u, v, u + 1 / 7, v + 0.5), "cathedral_cloister_apostles")
    return m


def prints():
    """Schongauer's three engravings, larger than life so that they can be read from the floor."""
    made = {}
    for i, name in enumerate(("annunciation", "nativity", "censer")):
        made[name] = Mesh()
        framed(made[name], 0.54, 0.76, (0, 0, 0), np.eye(3), (i / 3, 0, (i + 1) / 3, 1), "cathedral_cloister_prints", 0.036, 0.042)
    return made


if __name__ == "__main__":
    from shapely.geometry import LineString
    write("cloister_pedestal", {"pedestal": pedestal()})
    write("cloister_lectern", {"lectern": lectern()}, bake=3)
    write("cloister_thurible", thurible(), bake=3)
    write("cloister_cruets", cruets(), bake=3)
    write("cloister_irons", irons(), bake=3)
    write("cloister_stole", stole(), bake=3)
    write("cloister_rood", {"rood": rood()})
    write("cloister_apostles", {"apostles": apostles()}, lods=False)
    write("cloister_prints", prints(), lods=False)
