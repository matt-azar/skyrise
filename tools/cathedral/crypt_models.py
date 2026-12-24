#!/usr/bin/env python3
"""Cuts what stands in the crypt: Saint Maren's stone boat, the founders, the reliefs, the arch and the treasury's odd things.

  python3 tools/cathedral/crypt_models.py [NAME...]      Writes art/models/cathedral_crypt/<part>.glb

tools/floors/cathedral_crypt.py places them, and shares ARCH with game/props/cathedral/crypt_arch.gd.
"""
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent / "floors")]
from cathedral_kit import CARVED, CARVED_LOOSE, COBALT_LOOSE, OAK, ROUGH, math
from mesh import *
from shapely import affinity
from shapely.geometry import LineString

STONE = CARVED_LOOSE
# Plain paint, for models. tools/cathedral/mesh.py wants the name of a material file, so these are few.
KELP, SILVER, BELL, WORN = "cathedral_crypt_kelp", "cathedral_crypt_silver", "cathedral_crypt_bronze", "cathedral_crypt_worn"
GROUND = "cathedral_crypt_ground" # What is left of the blue behind the reliefs


def smooth(a, b, t):
    t = np.clip((t - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


# --- The hall's edges, where the vaults stop short of the walls -----------------------------------

def edge():
    """A wall 4 m wide over an arch, from the vault's springing to the ceiling. Its face is at z = 0."""
    m = Mesh()
    hole = Polygon(np.vstack([[(1.83, 1.9)], arch(1.83, 1.53, (0, 2.0), 14), [(-1.83, 1.9)]]))
    m.slab(rect(-2.0, 2.0, 2.0, 3.72).difference(hole), 0.26, ROUGH, z=-0.13, edge=CARVED)
    path = np.column_stack([arch(1.83, 1.53, (0, 2.0), 14), np.full(29, 0.0)])
    m.sweep(path, [(-0.02, -0.02), (-0.02, 0.03), (0.03, 0.06), (0.10, 0.045), (0.13, -0.02)], CARVED, up=(0, 0, 1))
    return m


def edge_pier(wide=0.52):
    m = Mesh()
    d = 0.8
    cut_off = [(-wide / 2, -d), (wide / 2, -d), (wide / 2, -0.09), (wide / 2 - 0.09, 0.0), (-wide / 2 + 0.09, 0.0), (-wide / 2, -0.09)]
    flat = turn(x=-90) # x, y of the outline become x, -z
    grow = lambda q: Polygon([(x, -z) for x, z in cut_off]).buffer(q, join_style=2)
    for low, high, more in ((0, 0.16, 0.07), (0.16, 0.22, 0.045), (0.22, 1.74, 0), (1.74, 1.79, 0.03), (1.79, 1.84, 0.055), (1.84, 2.02, 0.09)):
        m.slab(grow(more).intersection(rect(-1, 0 - more, 1, d)), high - low, CARVED, at=(0, (low + high) / 2, 0), basis=flat)
    return m


def pendant():
    """Hangs where a vault comes down with nothing under it, in front of the elevator."""
    m = Mesh()
    m.lathe([[0, 1.87], [0.035, 1.875], [0.05, 1.90], [0.03, 1.925], [0.06, 1.945], [0.13, 1.985], [0.19, 2.035], [0.215, 2.09], [0.215, 2.12], [0.17, 2.14], [0.16, 2.2]], (0, 0, 0), CARVED, 16)
    for i in range(8): # Leaves
        a = math.pi * i / 4
        m.ball((0.028, 0.055, 0.045), (0.165 * math.sin(a), 2.03, 0.165 * math.cos(a)), CARVED, 8)
    return m


def corbel():
    m = Mesh()
    m.lathe([[0, 1.62], [0.04, 1.625], [0.06, 1.65], [0.045, 1.68], [0.09, 1.74], [0.16, 1.84], [0.19, 1.88], [0.19, 1.93], [0.21, 1.94], [0.21, 2.02], [0, 2.02]], (0, 0, 0), CARVED, 14)
    return m


def span(long=11.8):
    """A flat stone arch across a room 12 m wide, with its piers."""
    m = Mesh()
    half = long / 2
    hole = Polygon(np.vstack([[(half - 0.32, -1)], arch(half - 0.32, 0.92, (0, 2.45), 16), [(-half + 0.32, -1)]]))
    m.slab(rect(-half, 0, half, 3.72).difference(hole), 0.36, CARVED, edge=CARVED)
    for z in (0.18, -0.18):
        path = np.column_stack([arch(half - 0.32, 0.92, (0, 2.45), 16), np.full(33, z)])
        m.sweep(path, [(0.02, -0.02), (0.02, 0.03), (0.07, 0.05), (0.15, 0.03), (0.17, -0.02)] if z > 0 else [(-0.02, -0.02), (-0.02, 0.03), (-0.07, 0.05), (-0.15, 0.03), (-0.17, -0.02)], CARVED, up=(0, 0, 1 if z > 0 else -1))
    for side in (-1, 1):
        for low, high, more in ((0, 0.2, 0.06), (0.2, 0.26, 0.03), (2.33, 2.38, 0.03), (2.38, 2.47, 0.06)):
            m.box((0.34 + more, high - low, 0.36 + 2 * more), (side * (half - 0.17 - more / 2), (low + high) / 2, 0), CARVED)
    return m


# --- Saint Maren's boat -------------------------------------------------------------------------------

LONG, BEAM = 1.66, 0.58


def hull_at(t, s, inside=0.0):
    """A point of the hull: t from stern to prow, -1 to 1, and s from the keel, 0, to the edge, 1."""
    w = BEAM * max(1 - abs(t) ** 2.3, 0) ** 0.72 * (s ** 0.55)
    keel = 0.60 + 0.30 * abs(t) ** 3.2
    sheer = 1.10 + 0.42 * abs(t) ** 2.6
    x = t * LONG * (0.86 + 0.14 * s) # The ends lean out
    return x - math.copysign(inside * abs(t) ** 6, t), keel + (sheer - keel) * s ** 1.35 + inside * (1 - s), max(w - inside, 0)


def shrine():
    m = Mesh()
    t = np.linspace(-1, 1, 33)
    # Planks that lap over each other
    planks = 6
    for side in (-1, 1):
        for k in range(planks):
            rows = []
            for j, (s, out) in enumerate(((k / planks, 0.016), ((k + 0.5) / planks, 0.012), ((k + 1) / planks, 0.0))):
                rows.append([(x, y, side * (w + out * min(1, w * 9))) for x, y, w in (hull_at(q, s) for q in t)])
            lip = [(x, y, side * w) for x, y, w in (hull_at(q, k / planks) for q in t)]
            m.grid(rows, STONE, flip=side > 0)
            m.grid([lip, rows[0]], STONE, flip=side > 0)
        rows = [[(x, y, side * w) for x, y, w in (hull_at(q, s, 0.055) for q in t)] for s in np.linspace(0.0, 1, 6)]
        m.grid(rows, STONE, flip=side < 0)
        path = [hull_at(q, 1) for q in np.linspace(-0.995, 0.995, 33)]
        m.sweep([(x, y, side * (w - 0.025)) for x, y, w in path], [(-0.05, -0.03), (-0.05, 0.02), (-0.03, 0.035), (0.03, 0.035), (0.05, 0.02), (0.05, -0.03)], STONE)
    for end in (-1, 1): # Stem and stern, rolled over like a fiddle's head
        x, y, _ = hull_at(end, 1)
        x0, y0, _ = hull_at(end, 0)
        path = [(end * 0.9, 0.62, 0), (x0 - end * 0.05, y0 - 0.02, 0), (x0 + (x - x0) * 0.55, y0 + (y - y0) * 0.5, 0), (x + end * 0.01, y, 0), (x + end * 0.02, y + 0.12, 0), (x - end * 0.03, y + 0.2, 0), (x - end * 0.10, y + 0.2, 0), (x - end * 0.12, y + 0.14, 0), (x - end * 0.08, y + 0.11, 0)]
        m.tube(path, [0.04, 0.05, 0.05, 0.05, 0.045, 0.042, 0.036, 0.03, 0.024], STONE, 10)
    m.tube([(-1.2, 0.6, 0), (0, 0.585, 0), (1.2, 0.6, 0)], 0.045, STONE, 8)
    for x in (-0.72, 0.02, 0.76): # Seats
        half = hull_at(x / LONG, 0.72)[2] - 0.03
        m.box((0.2, 0.045, half * 2), (x, 0.965, 0), STONE)
    # A coil of bell rope, and a folded coat: all that is aboard
    coil = [(0.38 + (0.13 + 0.012 * math.sin(a * 0.31)) * math.cos(a), 0.71 + 0.0062 * a, (0.13 + 0.012 * math.sin(a * 0.31)) * math.sin(a)) for a in np.linspace(0, 8 * math.pi, 110)]
    m.tube(coil + [(0.50, 0.885, 0.05), (0.62, 0.80, 0.1), (0.76, 0.9, 0.13), (0.78, 1.0, 0.13), (0.86, 0.99, 0.14)], 0.021, WORN, 7)
    for i in range(3):
        m.lathe([[0, 0], [0.98, 0.0], [1.0, 0.3], [0.97, 0.75], [0.8, 1.0], [0, 1.02]], (-0.72 + 0.006 * i, 0.988 + 0.034 * i, 0), WORN, 18, scale=(0.115 - 0.006 * i, 0.034, 0.17 - 0.01 * i), sharp=60)
    # Under it a block with twelve little arches, and the sea
    niche = opening(0.085, 0.13, 0.115, 0.09, 0, 5)
    front = rect(-1.42, 0.0, 1.42, 0.5)
    for i in range(6):
        front = front.difference(affinity.translate(niche, -1.1 + 0.44 * i, 0.06))
    for side in (-1, 1):
        basis = turn(y=0 if side > 0 else 180)
        m.slab(front, 0.12, STONE, at=(0, 0, side * 0.36), basis=basis)
    m.box((2.6, 0.5, 0.5), (0, 0.25, 0), STONE)
    for end in (-1, 1):
        m.box((0.13, 0.5, 0.62), (end * 1.355, 0.25, 0), STONE)
    m.box((3.02, 0.09, 1.02), (0, 0.045, 0), STONE)
    m.box((2.96, 0.07, 0.94), (0, 0.50, 0), STONE)
    for z, high, far in ((0.40, 0.10, 0.0), (-0.40, 0.10, 0.5), (0.24, 0.17, 0.3), (-0.24, 0.17, 0.8)):
        x = np.linspace(-1.44, 1.44, 73)
        y = 0.535 + high * (0.35 + 0.65 * np.abs(np.sin((x / 0.36 + far) * math.pi)) ** 0.7)
        m.slab(Polygon([(-1.44, 0.5), (1.44, 0.5), *list(zip(x, y))[::-1]]), 0.13, STONE, z=z)
    return m


# --- The founders ----------------------------------------------------------------------------------------

def tomb():
    """A chest 2.3 long (z) and 1.0 wide, its lid's top at 0.74."""
    m = Mesh()
    m.box((1.06, 0.1, 2.36), (0, 0.05, 0), CARVED)
    m.box((0.98, 0.05, 2.28), (0, 0.12, 0), CARVED)
    m.box((0.76, 0.46, 2.06), (0, 0.37, 0), CARVED)
    def face(long, count):
        shape = rect(-long / 2, 0.14, long / 2, 0.60)
        step = long / count
        for i in range(count):
            shape = shape.difference(foil(-long / 2 + step * (i + 0.5), 0.37, 0.165, 4, 0, 5))
        return shape
    for side in (-1, 1):
        m.slab(face(2.16, 5), 0.06, CARVED, at=(side * 0.41, 0, 0), basis=turn(y=90 * side))
        m.slab(face(0.86, 2), 0.06, CARVED, at=(0, 0, side * 1.05), basis=turn(y=0 if side > 0 else 180))
        for i in range(5): # A small boss in each opening
            m.ball((0.02, 0.05, 0.05), (side * 0.39, 0.37, -1.08 + 0.432 * (i + 0.5)), CARVED, 8)
    m.box((0.94, 0.04, 2.24), (0, 0.62, 0), CARVED)
    m.box((1.04, 0.10, 2.34), (0, 0.69, 0), CARVED)
    return m


def effigy(kind):
    """Somebody lying on their back with their head at -z, worn smooth. y = 0 is the lid."""
    m = Mesh()
    low = 0.0
    slim = {"boatman": 1.06, "mason": 1.08, "abbess": 1.0, "carpenter": 1.0, "founder": 1.12, "keeper": 0.9}[kind]
    skirt = kind in ("abbess", "keeper", "boatman")
    s = np.linspace(0, 1, 27)
    rows = []
    for q in s:
        z = -0.62 + 1.46 * q
        w = slim * (0.10 + 0.135 * smooth(0, 0.07, q) - 0.045 * smooth(0.12, 0.42, q) + 0.055 * smooth(0.45, 1.0, q) * (1.4 if skirt else 0.7))
        h = 0.10 + 0.125 * smooth(0, 0.1, q) - 0.05 * smooth(0.2, 0.75, q) + 0.012 * smooth(0.8, 1, q)
        row = []
        for a in np.linspace(0, math.pi, 41):
            fold = (0.008 + 0.022 * smooth(0.35, 0.9, q)) * math.sin(a * 13 + 0.6 * math.sin(q * 5)) * math.sin(a) ** 0.6 * (0.4 if q < 0.3 else 1)
            x, y = math.cos(a), math.sin(a)
            row.append(((w + fold) * math.copysign(abs(x) ** 0.8, x), low + (h + fold * 0.8) * y ** 0.72, z))
        rows.append(row)
    m.grid(rows, WORN, flip=True)
    end = rows[-1]
    m.grid([end, [(x * 0.96, y * 0.9, z + 0.03) for x, y, z in end], [(x * 0.7, y * 0.3, z + 0.035) for x, y, z in end]], WORN, flip=True)
    top = rows[0]
    m.grid([[(x * 0.3, y * 0.5, z - 0.03) for x, y, z in top], top], WORN, flip=True)
    if not skirt: # Feet that show
        for side in (-1, 1):
            m.ball((0.05, 0.115, 0.05), (side * 0.075, 0.115, 0.86), WORN, 12)
    # Arms, and hands laid together
    for side in (-1, 1):
        m.tube([(side * 0.17 * slim, 0.13, -0.53), (side * 0.235 * slim, 0.12, -0.38), (side * 0.245 * slim, 0.12, -0.2), (side * 0.16, 0.20, -0.19), (side * 0.07, 0.255, -0.24), (side * 0.03, 0.275, -0.28)], [0.05, 0.072, 0.07, 0.068, 0.06, 0.035], WORN, 12)
        m.ball((0.02, 0.05, 0.09), (side * 0.02, 0.295, -0.335), WORN, 12)
    # Head on its pillow. There is no face left.
    pillow = [[0, 0], [0.9, 0.02], [1.0, 0.35], [1.0, 0.6], [0.86, 0.95], [0.4, 1.06], [0, 1.08]]
    m.lathe(pillow, (0, 0, -0.80), WORN, 20, scale=(0.25, 0.085, 0.19), sharp=80)
    head = -0.79
    m.ball((0.088, 0.105, 0.118), (0, 0.172, head), WORN, 20)
    m.ball((0.02, 0.018, 0.034), (0, 0.272, head + 0.005), WORN, 10) # Where a nose was
    m.tube([(0, 0.13, -0.72), (0, 0.13, -0.58)], 0.062, WORN, 12)
    if kind in ("abbess", "keeper"): # A veil or a hood
        m.lathe([[0.86, -0.75], [0.98, -0.2], [0.98, 0.15], [0.80, 0.55], [0.45, 0.88], [0, 1.0]], (0, 0.158, head + 0.02), WORN, 20, basis=turn(x=-90), scale=(0.135, 0.17, 0.12), sharp=80)
    elif kind == "boatman":
        m.lathe([[1.0, -0.1], [1.03, 0.1], [0.92, 0.5], [0.55, 0.9], [0, 1.05]], (0, 0.168, head - 0.01), WORN, 20, basis=turn(x=-90), scale=(0.105, 0.14, 0.118), sharp=80)
    else:
        m.lathe([[1.0, -0.25], [0.98, 0.3], [0.7, 0.8], [0, 1.0]], (0, 0.165, head - 0.015), WORN, 18, basis=turn(x=-90), scale=(0.098, 0.118, 0.112), sharp=80)
    feet = 0.98
    if kind == "boatman":
        boat = [[(x * 0.2, 0.02 + (0.09 + 0.05 * abs(x) ** 3) * q ** 1.3, feet + side * 0.075 * (1 - abs(x) ** 2.4) ** 0.7 * q ** 0.6) for x in np.linspace(-1, 1, 15)] for side in (1,) for q in (0, 0.4, 0.75, 1)]
        m.grid(boat, WORN, flip=True)
        m.grid([[(x, y, 2 * feet - z) for x, y, z in row] for row in boat], WORN)
        m.grid([[(x, y - 0.03, z) for x, y, z in boat[-1]], [(x, y - 0.03, 2 * feet - z) for x, y, z in boat[-1]]], WORN)
        m.grid([[(x, y - 0.03, z) for x, y, z in boat[-1]], [(x, y - 0.03, 2 * feet - z) for x, y, z in boat[-1]]], WORN, flip=True)
        m.tube([(-0.32, 0.05, -0.35), (-0.33, 0.05, 0.55)], 0.017, WORN, 8) # An oar
        m.ball((0.045, 0.014, 0.17), (-0.33, 0.05, 0.68), WORN, 12)
    elif kind == "mason":
        m.box((0.16, 0.085, 0.10), (0.0, 0.06, feet), WORN)
        m.tube([(0, 0.06, feet), (0.0, 0.075, feet - 0.0), (0.24, 0.05, feet + 0.05)], 0.016, WORN, 8)
        m.box((0.03, 0.02, 0.36), (0.32, 0.02, 0.1), WORN)
        m.box((0.16, 0.02, 0.03), (0.255, 0.02, 0.265), WORN)
    elif kind == "abbess":
        m.tube([(0.33, 0.04, 0.75), (0.32, 0.04, -0.62), (0.31, 0.045, -0.75), (0.25, 0.05, -0.84), (0.19, 0.05, -0.80), (0.20, 0.05, -0.73), (0.245, 0.05, -0.735)], [0.015] * 4 + [0.014, 0.012, 0.01], WORN, 8)
        m.box((0.15, 0.05, 0.2), (0, 0.045, feet - 0.02), WORN)
        m.box((0.165, 0.012, 0.215), (0, 0.075, feet - 0.02), WORN)
        m.box((0.165, 0.012, 0.215), (0, 0.016, feet - 0.02), WORN)
    elif kind == "carpenter":
        m.box((0.07, 0.03, 0.15), (0.0, 0.04, feet), WORN, turn(y=25))
        m.tube([(0.02, 0.04, feet + 0.05), (-0.23, 0.03, feet - 0.02)], 0.014, WORN, 8)
        for i in range(5): # Ribs of a ship turned over: a roof
            m.tube([(0.10 * math.cos(a) + 0.31, 0.02 + 0.10 * math.sin(a), 0.05 + i * 0.075) for a in np.linspace(0, math.pi, 9)], 0.009, WORN, 6)
        m.tube([(0.31, 0.12, 0.02), (0.31, 0.12, 0.38)], 0.012, WORN, 6)
    elif kind == "founder":
        m.lathe([[0.105, 0], [0.108, 0.012], [0.085, 0.045], [0.068, 0.1], [0.06, 0.135], [0.03, 0.15], [0.02, 0.18], [0, 0.182]], (0, 0.0, feet), WORN, 18)
    else:
        m.lathe([[0.055, 0], [0.06, 0.02], [0.045, 0.03], [0.045, 0.12], [0.06, 0.13], [0.03, 0.17], [0.012, 0.185], [0, 0.186]], (0, 0.0, feet), WORN, 12)
        m.tube([(0.05, 0.13, feet), (0.045, 0.2, feet), (0, 0.23, feet), (-0.045, 0.2, feet), (-0.05, 0.13, feet)], 0.006, WORN, 6)
    return m


# --- Seven scenes, and one boat, 0.9 wide and 1.0 high ---------------------------------------------------------

def waves(y, high=0.03, step=0.12, off=0.0, wide=0.38, low=None):
    x = np.linspace(-wide, wide, 61)
    top = y + high * (np.abs(np.sin((x / step + off) * math.pi)) ** 0.7)
    return Polygon([(-wide, y - 0.05 if low is None else low), (wide, y - 0.05 if low is None else low), *list(zip(x, top))[::-1]])


def small_boat(x, y, size=1.0, sail=True, way=1):
    hull = Polygon([(-0.075, 0.032), (0.082, 0.038), (0.055, 0.004), (0.02, -0.008), (-0.03, -0.007), (-0.06, 0.006)])
    parts = [hull]
    if sail:
        parts += [rect(-0.004, 0.02, 0.004, 0.16), Polygon([(0.01, 0.05), (0.06, 0.055), (0.012, 0.155)]), Polygon([(-0.01, 0.05), (-0.05, 0.06), (-0.01, 0.14)])]
    return affinity.translate(affinity.scale(unary_union(parts), size * way, size, origin=(0, 0)), x, y)


def bell_shape(x, y, size=1.0):
    half = [(0.0, 0.2), (0.03, 0.198), (0.055, 0.17), (0.066, 0.1), (0.085, 0.04), (0.11, 0.0)]
    body = Polygon(half + [(-a, b) for a, b in half[::-1]])
    return affinity.translate(affinity.scale(unary_union([body, Point(0, 0.215).buffer(0.022), Point(0, -0.012).buffer(0.024)]), size, size, origin=(0, 0)), x, y)


def hooded(x, y, size=1.0):
    """Someone from behind, in a long coat with the hood up."""
    coat = Polygon([(-0.12, 0), (0.12, 0), (0.095, 0.18), (0.09, 0.33), (0.05, 0.39), (-0.05, 0.39), (-0.09, 0.33), (-0.095, 0.18)])
    return affinity.translate(affinity.scale(unary_union([coat, affinity.scale(Point(0, 0.435).buffer(0.058), 1, 1.2)]), size, size, origin=(0, 0)), x, y)


def rays(x, y, a, b, count, wide=0.012, turned=0.0):
    return [LineString([(x + a * math.cos(q), y + a * math.sin(q)), (x + b * math.cos(q), y + b * math.sin(q))]).buffer(wide / 2, cap_style=2) for q in (2 * math.pi * (i + turned) / count for i in range(count))]


def lantern(x, y, size=1.0):
    shape = unary_union([rect(-0.075, 0, 0.075, 0.03), rect(-0.06, 0.03, -0.045, 0.16), rect(0.045, 0.03, 0.06, 0.16), Polygon([(-0.08, 0.16), (0.08, 0.16), (0.0, 0.235)]), Polygon([(-0.022, 0.035), (0.022, 0.035), (0.026, 0.075), (0, 0.135), (-0.026, 0.075)])])
    return affinity.translate(affinity.scale(shape, size, size, origin=(0, 0)), x, y)


def ring_of(x, y, r, wide):
    return Point(x, y).buffer(r + wide / 2, 9).difference(Point(x, y).buffer(r - wide / 2, 9))


def relief(kind):
    """A panel with its back at z = 0. Pictures stand off it in two depths."""
    m = Mesh()
    frame = rect(-0.45, 0, 0.45, 1.0)
    field = opening(0.38, 0.62, 0.32, 0.06, 0, 10)
    m.slab(frame, 0.05, GROUND, z=0.025, faces="front", edge=STONE)
    m.slab(frame.difference(field), 0.05, STONE, z=0.075, faces="front")
    for x in (-0.33, 0.33):
        m.slab(foil(x, 0.905, 0.055, 3, math.pi / 2 if x > 0 else math.pi / 2, 5), 0.014, STONE, z=0.106, faces="front")
    low, high = [], []
    house = unary_union([rect(-0.09, 0.0, 0.09, 0.27), Polygon([(-0.12, 0.27), (0.12, 0.27), (0.0, 0.36)])]).difference(opening(0.028, 0.06, 0.04, 0, 0, 5))
    if kind == "lamp":
        low = rays(0, 0.66, 0.15, 0.30, 16) + [waves(0.17), waves(0.12, off=0.5)]
        high = [affinity.translate(house, 0, 0.2), rect(-0.2, 0.13, 0.2, 0.21), lantern(0, 0.56, 0.95)]
    elif kind == "frost":
        ice = [Polygon([(x - 0.022, 0.5), (x + 0.022, 0.5), (x, 0.5 - h)]) for x, h in ((-0.13, 0.13), (-0.08, 0.2), (-0.03, 0.11), (0.03, 0.23), (0.09, 0.15), (0.14, 0.1))]
        low = [q for x, y, r in ((-0.26, 0.62, 0.06), (0.27, 0.56, 0.05), (-0.22, 0.3, 0.05), (0.24, 0.26, 0.065), (0.13, 0.84, 0.035), (-0.12, 0.85, 0.04)) for q in rays(x, y, 0, r, 6, 0.008)]
        high = ice + [rect(-0.18, 0.495, 0.18, 0.525), lantern(0, 0.525, 1.15), rect(-0.2, 0.09, 0.2, 0.13)]
    elif kind == "harbor":
        low = [waves(y, 0.025, 0.11, off) for y, off in ((0.52, 0), (0.44, 0.5), (0.36, 0.2), (0.28, 0.7), (0.2, 0.1), (0.12, 0.6))]
        high = [small_boat(-0.17, 0.5, 0.75), small_boat(0.16, 0.42, 0.9, way=-1), small_boat(-0.08, 0.3, 1.15), small_boat(0.2, 0.2, 1.2), small_boat(-0.22, 0.14, 1.2, way=-1)]
    elif kind == "rope":
        low = rays(0, 0.79, 0.14, 0.19, 12)
        high = [bell_shape(0, 0.68, 0.95), rect(-0.007, 0.36, 0.007, 0.68), hooded(0, 0.09, 0.95), rect(-0.27, 0.07, 0.27, 0.1)] + [LineString([(s * 0.075, 0.36), (s * 0.085, 0.47), (s * 0.008, 0.6 - 0.035 * (s > 0))]).buffer(0.022) for s in (-1, 1)]
    elif kind == "eleven":
        low = [waves(y, 0.022, 0.1, off) for y, off in ((0.62, 0), (0.48, 0.4), (0.34, 0.1), (0.2, 0.6))]
        high = [small_boat(x, y, 0.72, way=1 if i % 2 else -1) for i, (x, y) in enumerate(((-0.12, 0.62), (0.1, 0.64), (-0.23, 0.48), (0.0, 0.5), (0.23, 0.48), (-0.12, 0.34), (0.11, 0.36), (-0.25, 0.2), (-0.06, 0.18), (0.12, 0.2), (0.27, 0.19)))]
    elif kind == "morning":
        low = [q.intersection(rect(-1, 0.45, 1, 2)) for q in rays(0, 0.45, 0.17, 0.34, 24, turned=0.5)] + [waves(0.38, 0.018, 0.1), waves(0.3, 0.018, 0.1, 0.5)]
        high = [Point(0, 0.45).buffer(0.13, 16).intersection(rect(-1, 0.45, 1, 2)), rect(-0.36, 0.44, 0.36, 0.452), rect(-0.36, 0.1, 0.36, 0.17)] + [small_boat(-0.31 + 0.062 * (i + (i > 7)), 0.185, 0.36) for i in range(11)]
    elif kind == "ringing":
        low = [ring_of(0, 0.56, r, 0.016).intersection(field) for r in (0.17, 0.23, 0.29, 0.35, 0.41, 0.47)] + [waves(0.12, 0.025, 0.11)]
        high = [bell_shape(0, 0.47, 1.05)]
    else: # The twelfth boat
        low = [waves(0.36, 0.022, 0.13), waves(0.28, 0.022, 0.13, 0.5)]
        high = [small_boat(0, 0.41, 2.3, sail=False)]
    m.slab(unary_union(low).intersection(field), 0.02, STONE, z=0.06, faces="front")
    m.slab(unary_union(high).intersection(field), 0.045, WORN if kind == "twelfth" else STONE, z=0.0725, faces="front")
    return m


# --- The spring --------------------------------------------------------------------------------------------------

def spout():
    """A sea bird's head and neck out of the wall. The water leaves its beak at (0, 1.18, 0.42)."""
    m = Mesh()
    m.slab(foil(0, 1.3, 0.34, 4, 0, 8), 0.07, STONE, z=0.035)
    m.slab(Point(0, 1.3).buffer(0.2, 12), 0.04, STONE, z=0.085)
    m.tube([(0, 1.24, 0.05), (0, 1.33, 0.13), (0, 1.37, 0.21), (0, 1.33, 0.29)], [0.115, 0.095, 0.08, 0.075], STONE, 14)
    m.ball((0.08, 0.075, 0.095), (0, 1.325, 0.29), STONE, 16)
    for side in (-1, 1):
        m.ball(0.014, (side * 0.068, 1.345, 0.32), STONE, 8)
        m.tube([(side * 0.018, 1.305, 0.35), (side * 0.016, 1.27, 0.41), (side * 0.006, 1.205, 0.45)], [0.026, 0.02, 0.008], STONE, 8)
    for i, a in enumerate((-60, -30, 0, 30, 60)): # Feathers of the breast
        m.ball((0.05, 0.13, 0.03), (0.15 * math.sin(math.radians(a)), 1.2 - 0.05 * math.cos(math.radians(a)), 0.09), STONE, 10)
    return m


# --- An arch to put up ----------------------------------------------------------------------------------------------

ARCH = {"inner": 0.86, "outer": 1.26, "depth": 0.46, "count": 7, "spring": 1.24}


def voussoir():
    """One of seven like stones. Its inner face's middle is at the origin, and the arch's middle is below it."""
    m = Mesh()
    half = math.pi / 7 / 2 - 0.004
    a = np.linspace(-half, half, 7)
    r, q = ARCH["inner"], ARCH["outer"]
    shape = Polygon([(r * math.sin(t), r * math.cos(t) - r) for t in a] + [(q * math.sin(t), q * math.cos(t) - r) for t in a[::-1]])
    m.slab(shape.buffer(-0.006), ARCH["depth"], STONE)
    m.slab(shape, ARCH["depth"] - 0.012, STONE, faces="none")
    return m


def arch_foot():
    m = Mesh()
    w = ARCH["outer"] - ARCH["inner"]
    for low, high, more in ((0, 0.16, 0.05), (0.16, 0.40, 0), (0.406, 0.66, 0), (0.666, 0.90, 0), (0.906, 1.12, 0), (1.12, ARCH["spring"] - 0.004, 0.035)):
        m.box((w + 2 * more, high - low, ARCH["depth"] + 2 * more), (0, (low + high) / 2, 0), STONE)
    return m


def centering():
    """The timber frame that carries an arch until its last stone is in. y = 0 is the springing line."""
    m = Mesh()
    r = ARCH["inner"] - 0.03
    outline = Polygon([(r, 0), *arch(r, r, steps=14), (-r, 0)])
    inner = Polygon([(r - 0.1, 0.1), *arch(r - 0.1, r - 0.18, (0, 0.1), 10), (-r + 0.1, 0.1)])
    web = unary_union([rect(-0.05, 0, 0.05, r - 0.02), Polygon([(-r + 0.12, 0.09), (-r + 0.2, 0.05), (-0.02, 0.55), (-0.06, 0.62)]), Polygon([(r - 0.12, 0.09), (r - 0.2, 0.05), (0.02, 0.55), (0.06, 0.62)])])
    for z in (-0.17, 0.17):
        m.slab(unary_union([outline.difference(inner), web.intersection(outline)]), 0.045, "cathedral_oak_loose", z=z)
    for t in np.linspace(0.05, math.pi - 0.05, 15):
        m.box((0.022, 0.13, 0.44), ((r + 0.011) * math.cos(t), (r + 0.011) * math.sin(t), 0), "cathedral_oak_loose", turn(z=math.degrees(t)))
    return m


# --- Odds and ends ------------------------------------------------------------------------------------------------------

def leaf_capital(broken=False):
    """A capital with a ring of stiff leaves."""
    m = Mesh()
    m.lathe([[0.15, 0], [0.175, 0.02], [0.175, 0.045], [0.15, 0.06], [0.155, 0.16], [0.2, 0.27], [0.215, 0.29]], (0, 0, 0), WORN, 18)
    m.box((0.46, 0.07, 0.46), (0, 0.325, 0), WORN)
    for i in range(8):
        if broken and i in (1, 2, 5):
            continue
        a = math.pi * i / 4
        way = np.array([math.sin(a), 0, math.cos(a)])
        path = [way * r + (0, y, 0) for r, y in ((0.165, 0.06), (0.185, 0.14), (0.22, 0.215), (0.262, 0.25), (0.268, 0.222))]
        m.tube(path, [0.034, 0.045, 0.045, 0.036, 0.018], WORN, 8)
    return m


def boss(kind):
    """A roof boss, face up as it lies on a shelf."""
    m = Mesh()
    m.lathe([[0.17, 0], [0.2, 0.03], [0.2, 0.09], [0.15, 0.14], [0, 0.15]], (0, 0, 0), WORN, 18)
    if kind == "bell":
        m.slab(bell_shape(0, -0.09, 0.95), 0.06, WORN, at=(0, 0.165, 0), basis=turn(x=-90))
    else:
        for i in range(6):
            a = math.pi * i / 3
            m.ball((0.035, 0.03, 0.075), (0.09 * math.sin(a), 0.145, 0.09 * math.cos(a)), WORN, 10) if i % 3 == 0 else m.ball(0.045, (0.09 * math.sin(a), 0.14, 0.09 * math.cos(a)), WORN, 10)
    return m


def bird():
    """A stone gull that lost its place on the roof, and one wing."""
    m = Mesh()
    m.lathe([[0, -1], [0.5, -0.9], [0.9, -0.4], [1, 0.0], [0.85, 0.5], [0.5, 0.85], [0, 1]], (0, 0.16, 0), WORN, 18, basis=turn(x=70), scale=(0.105, 0.2, 0.11), sharp=80)
    m.tube([(0, 0.22, 0.12), (0, 0.31, 0.17), (0, 0.37, 0.18)], [0.075, 0.055, 0.05], WORN, 12)
    m.ball((0.052, 0.05, 0.062), (0, 0.385, 0.195), WORN, 14)
    m.tube([(0, 0.38, 0.24), (0, 0.372, 0.29), (0, 0.35, 0.315)], [0.022, 0.015, 0.006], WORN, 8)
    m.ball((0.03, 0.08, 0.2), (0.105, 0.19, -0.04), WORN, 14)
    m.lathe([[0.15, 0], [0.15, 0.04], [0.11, 0.055], [0, 0.055]], (0, 0, 0.02), WORN, 8)
    return m


def kelp_crown():
    """A circlet of dried kelp, 0.2 across, with its fronds standing up."""
    m = Mesh()
    dice = np.random.default_rng(12)
    for k in range(3): # Three stalks twisted together
        m.tube([((0.095 + 0.008 * math.cos(a * 9 + k * 2.1)) * math.cos(a), 0.02 + 0.009 * math.sin(a * 9 + k * 2.1), (0.095 + 0.008 * math.cos(a * 9 + k * 2.1)) * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 73)], 0.0062, KELP, 6, caps=False)
    for i in range(17):
        a = 2 * math.pi * i / 17 + dice.uniform(-0.08, 0.08)
        out, side = np.array([math.cos(a), 0, math.sin(a)]), np.array([-math.sin(a), 0, math.cos(a)])
        tall, lean, wide = dice.uniform(0.07, 0.14), dice.uniform(-0.01, 0.05), dice.uniform(0.012, 0.02)
        rows = []
        for q in np.linspace(0, 1, 7):
            middle = out * (0.098 + lean * q * q + 0.006 * math.sin(q * 9 + i)) + np.array([0, 0.022 + tall * q, 0]) + side * 0.02 * math.sin(q * 3 + i)
            w = wide * (0.35 + 1.3 * q * (1 - q) * 2) * (1 - q ** 6)
            rows.append([middle - side * w, middle + out * 0.003, middle + side * w])
        m.grid(rows, KELP)
        m.grid(rows, KELP, flip=True)
        if i % 3 == 0:
            m.ball((0.008, 0.011, 0.008), out * 0.108 + np.array([0, 0.036, 0]), KELP, 8)
    return m


def reliquary():
    """A little silver church, 0.34 long, open in front where a door hangs."""
    m = Mesh()
    m.box((0.40, 0.03, 0.24), (0, 0.015, 0), SILVER)
    m.box((0.36, 0.02, 0.20), (0, 0.04, 0), SILVER)
    front = rect(-0.16, 0, 0.16, 0.18).difference(opening(0.062, 0.075, 0.062, 0.02, 0, 7))
    for x in (-0.115, 0.115):
        front = front.difference(opening(0.018, 0.07, 0.035, 0.035, x, 4))
    m.slab(front, 0.012, SILVER, at=(0, 0.05, 0.075))
    m.slab(rect(-0.16, 0, 0.16, 0.18), 0.012, SILVER, at=(0, 0.05, -0.075))
    gable = Polygon([(-0.081, 0), (0.081, 0), (0.081, 0.18), (0, 0.29), (-0.081, 0.18)]).difference(foil(0, 0.205, 0.024, 4, 0, 4))
    for side in (-1, 1):
        m.slab(gable, 0.012, SILVER, at=(side * 0.158, 0.05, 0), basis=turn(y=90))
        m.box((0.35, 0.008, 0.145), (0, 0.29, side * 0.046), SILVER, turn(x=side * 53.7))
    x = np.linspace(-0.17, 0.17, 35)
    m.slab(Polygon([(-0.17, 0), (0.17, 0), *list(zip(x, 0.012 + 0.018 * np.abs(np.sin(x / 0.034 * math.pi))))[::-1]]), 0.006, SILVER, at=(0, 0.342, 0))
    for x in (-0.158, 0.158):
        for z in (-0.075, 0.075):
            m.lathe([[0.012, 0], [0.012, 0.19], [0.018, 0.195], [0.018, 0.205], [0.004, 0.265], [0.007, 0.272], [0, 0.28]], (x, 0.05, z), SILVER, 10)
    return m


def harbor_bell():
    """Sund's bell: y = 0 is where it hangs from. Its mouth is 0.62 wide and there is a chip in the lip."""
    m = Mesh()
    m.lathe([[0.295, -0.60], [0.312, -0.605], [0.318, -0.585], [0.29, -0.53], [0.235, -0.42], [0.205, -0.30], [0.19, -0.17], [0.178, -0.11], [0.12, -0.075], [0, -0.07]], (0, 0, 0), BELL, 32)
    m.lathe([[0, -0.10], [0.11, -0.105], [0.16, -0.13], [0.175, -0.3], [0.21, -0.45], [0.262, -0.55], [0.295, -0.60]], (0, 0, 0), BELL, 32)
    for y, r in ((-0.46, 0.256), (-0.44, 0.247), (-0.17, 0.192), (-0.145, 0.188)):
        m.sweep([(r * math.cos(a), y, r * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 33)[:-1]], [(-0.006, -0.004), (-0.006, 0.004), (0, 0.008), (0.006, 0.004), (0.006, -0.004)], BELL, closed=True)
    for i in range(3):
        a = math.pi * i / 3
        c, s = math.cos(a), math.sin(a)
        m.tube([(0.07 * c, -0.085, 0.07 * s), (0.075 * c, -0.03, 0.075 * s), (0.0, 0.0, 0.0), (-0.075 * c, -0.03, -0.075 * s), (-0.07 * c, -0.085, -0.07 * s)], 0.016, BELL, 8)
    return m


def silver_boat():
    m = Mesh()
    t = np.linspace(-1, 1, 15)
    for side in (-1, 1):
        rows = [[(q * 0.11, 0.045 * k ** 1.3 + 0.022 * abs(q) ** 3, side * 0.034 * (1 - abs(q) ** 2.4) ** 0.7 * k ** 0.6) for q in t] for k in (0, 0.35, 0.7, 1)]
        m.grid(rows, SILVER, flip=side > 0)
        m.grid(rows, SILVER, flip=side < 0)
    m.tube([(0, 0.01, 0), (0, 0.12, 0)], 0.0022, SILVER, 6)
    m.tube([(-0.045, 0.1, 0), (0.045, 0.1, 0)], 0.0016, SILVER, 6)
    return m


PARTS = {
    "edge": (edge, 2), "edge_pier": (edge_pier, 2), "edge_half": (lambda: edge_pier(0.42), 2), "pendant": (pendant, 3), "corbel": (corbel, 3), "span": (span, 2),
    "shrine": (shrine, 3), "tomb": (tomb, 3), **{f"effigy_{k}": (lambda k=k: effigy(k), 3) for k in ("boatman", "mason", "abbess", "carpenter", "founder", "keeper")},
    **{f"relief_{k}": (lambda k=k: relief(k), 3) for k in ("lamp", "frost", "harbor", "rope", "eleven", "morning", "ringing", "twelfth")},
    "spout": (spout, 3), "voussoir": (voussoir, 3), "arch_foot": (arch_foot, 3), "centering": (centering, 3), "capital": (leaf_capital, 3), "capital_broken": (lambda: leaf_capital(True), 3),
    "boss_bell": (lambda: boss("bell"), 3), "boss_leaf": (lambda: boss("leaf"), 3), "bird": (bird, 3), "kelp_crown": (kelp_crown, 3), "reliquary": (reliquary, 3), "harbor_bell": (harbor_bell, 3), "silver_boat": (silver_boat, 3),
}

PAINT = { # name: color, roughness, metal
    KELP: ((0.17, 0.13, 0.055), 0.7, 0.0), SILVER: ((0.74, 0.73, 0.70), 0.3, 0.9), GROUND: ((0.10, 0.145, 0.27), 0.92, 0.0), BELL: ((0.24, 0.27, 0.20), 0.5, 0.75),
}


def materials():
    folder = ROOT / "art/materials"
    for name, (color, rough, metal) in PAINT.items():
        (folder / f"{name}.tres").write_text(f'[gd_resource type="StandardMaterial3D" format=3]\n\n[resource]\nresource_name = "{name}"\nalbedo_color = Color({color[0]}, {color[1]}, {color[2]}, 1)\nmetallic = {metal}\nroughness = {rough}\n')
    worn = (folder / f"{CARVED_LOOSE}.tres").read_text().replace(f'"{CARVED_LOOSE}"', f'"{WORN}"').replace("roughness = 0.88", "roughness = 0.55").replace("albedo_color = Color(1, 1, 1, 1)", "albedo_color = Color(1.0, 0.97, 0.91, 1)")
    (folder / f"{WORN}.tres").write_text(worn)


if __name__ == "__main__":
    materials()
    for name, (make, bake) in PARTS.items():
        if len(sys.argv) < 2 or name in sys.argv[1:]:
            write(name, {name: make()}, bake=bake, folder="cathedral_crypt")
