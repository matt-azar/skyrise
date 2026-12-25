#!/usr/bin/env python3
"""What the player stands on among the Fixed Stars, 94: art/models/finale_paradiso/ring.glb.

  tools/finale/p94_ring.py

A band of the zodiac, 10 to 13.4 m from the middle, with two landings for the gates, and three great
rings round it, as in an armillary sphere. Angles go round from the south, positive to the east, and are
the same in tools/floors/paradiso_94.py. A point's red is how open it is. Parts:
  floor, landing    Where people walk. D94Ring paints them
  gold, great       Everything gilded
  globe             The stand of the globe, with its middle at the origin
  sconce            What each of the three lights stands on, also at the origin
  solid             What the player can't walk through
"""
import math
import sys
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/finale"))
import rock

IN, OUT = 10.0, 13.4
UP = 1.3 # The landings, above the band.
LANDINGS = {"back": 0.0, "on": -130.0}
LANDING_AT, LANDING_WIDE = 17.9, 3.1
STEPS, STAIR_WIDE = 8, 1.15
STAIR = (13.25, 15.1)


class Mesh:
    def __init__(self):
        self.v, self.n, self.c, self.f, self.count = [], [], [], [], 0

    def add(self, v, n, f, open_=1.0):
        v = np.asarray(v, float)
        c = np.ones((len(v), 4))
        c[:, 0] = open_
        self.v.append(v)
        self.n.append(np.broadcast_to(np.asarray(n, float), v.shape))
        self.c.append(c)
        self.f.append(np.asarray(f, int).reshape(-1, 3) + self.count)
        self.count += len(v)

    def grid(self, points, open_=1.0, closed=False, flip=False):
        """A sheet of points (rows, columns, 3), with soft normals. Hard edges come from doubled rows."""
        points = np.asarray(points, float)
        rows, cols = points.shape[:2]
        i, j = np.meshgrid(np.arange(rows - 1), np.arange(cols if closed else cols - 1), indexing="ij")
        a, b = i * cols + j, i * cols + (j + 1) % cols
        c, d = a + cols, b + cols
        f = np.stack([np.stack([a, b, d], -1), np.stack([a, d, c], -1)], 2).reshape(-1, 3)
        if flip:
            f = f[:, ::-1]
        v = points.reshape(-1, 3)
        across = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
        n = np.zeros_like(v)
        for k in range(3):
            np.add.at(n, f[:, k], across)
        n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)
        self.add(v, n, f, np.broadcast_to(np.asarray(open_, float).reshape(-1, 1) if np.ndim(open_) else np.array([[open_]]), (rows, cols)).reshape(-1))

    def pieces(self, name, wide=45):
        """In sectors round the middle, so that what is behind the player isn't drawn."""
        _, v, n, c, f = self.part(name)
        m = v[f].mean(1)
        where = (np.degrees(np.arctan2(m[:, 0], m[:, 2])) % 360 // wide).astype(int)
        for k in np.unique(where):
            used, back = np.unique(f[where == k], return_inverse=True)
            yield f"{name}_{k}", v[used], n[used], c[used], back.reshape(-1, 3)

    def part(self, name):
        return name, np.vstack(self.v), np.vstack(self.n), np.vstack(self.c), np.vstack(self.f)


def place(a, r, y):
    """Angle in degrees, distance from the middle, and height."""
    a = np.radians(a)
    return np.stack(np.broadcast_arrays(np.sin(a) * r, y, np.cos(a) * r), -1)


def rounded(corner, r, start, end, n=5):
    t = np.radians(np.linspace(start, end, n))
    return [(corner[0] + math.cos(x) * r, corner[1] + math.sin(x) * r) for x in t]


def sweep(mesh, outline, angles, open_=1.0, closed=False, flip=False):
    """An outline of (distance, height) taken round the middle. A None in it is a hard edge."""
    piece = []
    shade = list(open_) if np.ndim(open_) else None
    for p in outline + [None]:
        if p is None:
            if len(piece) > 1:
                rows = np.stack([place(angles, r, y) for r, y, *_ in piece])
                mesh.grid(rows, [q[2] if len(q) > 2 else (open_ if shade is None else 1.0) for q in piece], closed, flip)
            piece = piece[-1:] if piece else []
        else:
            piece.append(p)


def lathe(mesh, outline, at=(0, 0, 0), sides=12, open_=1.0, flip=False):
    t = np.arange(sides) / sides * math.tau
    piece = []
    for p in list(outline) + [None]:
        if p is None:
            if len(piece) > 1:
                rows = np.stack([np.stack([np.sin(t) * r + at[0], np.full(sides, y + at[1]), np.cos(t) * r + at[2]], -1) for r, y in piece])
                mesh.grid(rows, open_, True, flip)
            piece = piece[-1:] if piece else []
        else:
            piece.append(p)


def tube(mesh, path, radii, sides=8, open_=1.0, closed=False, up=(0, 1, 0)):
    path = np.asarray(path, float)
    n = len(path)
    radii = np.broadcast_to(radii, n)
    t = np.arange(sides) / sides * math.tau
    rows = []
    for i in range(n):
        a = path[(i + 1) % n] - path[i - 1] if closed else path[min(i + 1, n - 1)] - path[max(i - 1, 0)]
        a /= np.linalg.norm(a)
        x = np.cross(a, up)
        x = x / np.linalg.norm(x) if np.linalg.norm(x) > 1e-4 else np.array([1.0, 0, 0])
        z = np.cross(a, x)
        rows.append(path[i] + (np.cos(t)[:, None] * x + np.sin(t)[:, None] * z) * radii[i])
    if closed:
        rows.append(rows[0])
    mesh.grid(np.array(rows), open_, True, True)


BALL = None


def ball(mesh, at, r, squash=(1, 1, 1), turn=None):
    """Twenty faces are enough for a bead."""
    global BALL
    if BALL is None:
        import trimesh
        b = trimesh.creation.icosphere(0)
        BALL = np.array(b.vertices), np.array(b.faces)
    v, f = BALL
    p, n = v * r * np.array(squash), v / np.array(squash)
    n = n / np.linalg.norm(n, axis=1, keepdims=True)
    if turn is not None:
        p, n = p @ turn.T, n @ turn.T
    mesh.add(p + at, n, f)


def star(mesh, at, r, out, facing, points=8, deep=0.35):
    """A pointed star in relief. `facing` is the way it looks and `out` is up on it."""
    facing, out = np.asarray(facing, float), np.asarray(out, float)
    side = np.cross(out, facing)
    rim = [at + (out * math.cos(k * math.pi / points) + side * math.sin(k * math.pi / points)) * (r * (1.0 if k % 4 == 0 else 0.72) if k % 2 == 0 else r * 0.34) for k in range(points * 2)]
    top = at + facing * r * deep
    for k in range(points * 2):
        a, b = rim[k], rim[(k + 1) % (points * 2)]
        n = np.cross(b - top, a - top)
        n /= np.linalg.norm(n)
        if n @ facing < 0:
            n = -n
        order = [0, 1, 2] if np.cross(a - top, b - top) @ facing > 0 else [0, 2, 1]
        mesh.add([top, a, b], n, [order])


gold, floor, landing, great, solid = Mesh(), Mesh(), Mesh(), Mesh(), Mesh()
ROUND = np.arange(0, 360, 1.0)

# The floor of the band.
floor.grid(np.stack([place(ROUND, r, 0.0) for r in (IN + 0.2, 10.9, 11.7, 12.5, OUT - 0.2)]), [0.75, 1, 1, 1, 0.75], True, True)

# Its edges, seen from the side: a curb, a hollow, a row of beads, a wide frieze, another, and the belly below.
inner = [(IN + 0.2, 0.0, 0.7), (IN + 0.19, 0.035, 0.9), None, *[(x, y, 1.0) for x, y in rounded((IN + 0.13, 0.035), 0.06, 0, 180)], None, (IN + 0.07, 0.0, 0.6), (IN + 0.035, -0.025, 0.7), (IN, -0.03, 0.9), None, (IN, -0.06, 0.9), None,
         (IN + 0.05, -0.075, 0.45), (IN + 0.05, -0.145, 0.45), None, (IN + 0.0, -0.155, 0.9), None, (IN + 0.0, -0.18, 0.9), None, (IN + 0.03, -0.19, 0.6), (IN + 0.03, -0.42, 0.6), None, (IN, -0.43, 0.9), None, (IN, -0.455, 0.9), None,
         (IN + 0.05, -0.47, 0.45), (IN + 0.05, -0.53, 0.45), None, (IN + 0.02, -0.545, 0.9), (IN + 0.06, -0.585, 0.85)]
belly = [(IN + 0.06 + (OUT - IN - 0.12) * (0.5 - 0.5 * math.cos(t)), -0.585 - 0.34 * math.sin(t), 0.8) for t in np.linspace(0, math.pi, 17)]
outer = [(IN + OUT - p[0], *p[1:]) if p is not None else None for p in inner][::-1]
sweep(gold, inner + [None] + belly + [None] + outer, ROUND, closed=True, flip=True)
for edge, facing in ((IN, -1), (OUT, 1)):
    for k in range(480): # Beads.
        a = k * 0.75
        for y, r in ((-0.11, 0.032), (-0.5, 0.027)):
            ball(gold, place(a, edge - facing * 0.045, y), r)
    for k in range(120): # The frieze: suns, with a smaller star between.
        a = k * 3.0
        way = place(a, 1.0, 0.0)
        star(gold, place(a, edge - facing * 0.028, -0.305), 0.095 if k % 2 == 0 else 0.05, (0, 1, 0), way * facing, 8 if k % 2 == 0 else 4, 0.4)
for k in range(72): # Ribs under the belly.
    a = k * 5.0
    tube(gold, [place(a, r, y - 0.012) for r, y, *_ in belly], [0.028 + 0.02 * math.sin(t) for t in np.linspace(0, math.pi, 17)], 6, 0.85)
for r in (10.75, 11.7, 12.65): # And long ones across them.
    y = np.interp(r, [p[0] for p in belly], [p[1] for p in belly])
    tube(gold, place(np.arange(0, 360, 2.0), r, y - 0.01), 0.026, 6, 0.85, True)
# Twelve bars across the floor, between the signs.
for k in range(12):
    a = 15 + k * 30.0
    side = place(a + 90, 1.0, 0.0)
    rows = []
    for w, y in ((-0.045, 0.0), (-0.036, 0.011), (0.0, 0.016), (0.036, 0.011), (0.045, 0.0)):
        rows.append(np.stack([place(a, r, y) + side * w for r in np.linspace(IN + 0.19, OUT - 0.19, 12)]))
    gold.grid(np.stack(rows), 0.95, False, False)

BALUSTER = [(0.0, 0.0), (0.045, 0.0), (0.045, 0.02), (0.026, 0.035), (0.016, 0.07), (0.013, 0.12), (0.022, 0.17), (0.028, 0.215), (0.021, 0.27), (0.011, 0.33), (0.009, 0.42), (0.020, 0.45), (0.020, 0.462), (0.009, 0.49), (0.0085, 0.62), (0.013, 0.72),
            (0.024, 0.785), (0.026, 0.80), (0.012, 0.825), (0.012, 0.86)]


FINIAL = [(0.012, 0.890), (0.019, 0.898), (0.014, 0.905), (0.024, 0.912), (0.0305, 0.927), (0.0275, 0.942), (0.017, 0.954), (0.006, 0.960), (0.0, 0.968)]


def rail(points, posts, y=lambda p: 0.0):
    """Two thin bars along a path, with a turned post under each of `posts`."""
    points = np.asarray(points, float)
    tube(gold, points + (0, 0.88, 0), 0.0165, 8)
    tube(gold, points + (0, 0.458, 0), 0.007, 6)
    for p in posts:
        lathe(gold, BALUSTER, p, 14)
        lathe(gold, FINIAL, p, 14)


def arc(a0, a1, r, y=0.0, step=1.0):
    return place(np.linspace(a0, a1, max(int(abs(a1 - a0) / step), 1) + 1), r, y)


def wall_solid(points, inward, high=0.95):
    """An unseen wall along a path that keeps to one side: `inward` is a point on that side for each end."""
    points = np.asarray(points, float)
    for a, b in zip(points[:-1], points[1:]):
        n = np.cross(b - a, (0, 1, 0))
        quad = [a - (0, 0.3, 0), b - (0, 0.3, 0), b + (0, high, 0), a + (0, high, 0)]
        f = [[0, 1, 2], [0, 2, 3]] if n @ (inward - a) > 0 else [[0, 2, 1], [0, 3, 2]]
        solid.add(quad, (0, 1, 0), f)


gap = math.degrees(math.asin(STAIR_WIDE / (OUT - 0.1)))
rail(arc(0, 360, IN + 0.13, 0.095 - 0.03), [place(a, IN + 0.13, 0.065) for a in np.arange(2.5, 360, 5)])
angles = sorted(a % 360 for a in LANDINGS.values())
for start, end in zip(angles, angles[1:] + [angles[0] + 360]):
    a0, a1 = start + gap, end - gap
    count = round((a1 - a0) / 5)
    rail(arc(a0, a1, OUT - 0.13, 0.065), [place(a, OUT - 0.13, 0.065) for a in np.linspace(a0, a1, count + 1)])
    path = arc(a0, a1, OUT - 0.14, 0.0, 3.0)
    for i in range(len(path) - 1):
        wall_solid(path[i:i + 2], np.zeros(3))
path = arc(0, 360, IN + 0.14, 0.0, 3.0)
for i in range(len(path) - 1):
    wall_solid(path[i:i + 2], path[i] * 1.3)
solid.grid(np.stack([place(np.arange(0, 360, 3.0), r, 0.0) for r in (IN, OUT)]), 1, True, True)

for name, angle in LANDINGS.items():
    way, side = place(angle, 1.0, 0.0), place(angle + 90, 1.0, 0.0)
    middle = place(angle, LANDING_AT, UP)
    local = lambda out, across, y: way * out + side * across + np.array([0, y, 0])
    # The steps: thin treads on two curved strings, open between.
    rise, run = UP / STEPS, (STAIR[1] - STAIR[0]) / (STEPS - 1)
    for i in range(STEPS - 1):
        y, r0 = rise * (i + 1), STAIR[0] + run * i
        deep = run + 0.045
        w = STAIR_WIDE - 0.02
        for (o0, y0), (o1, y1), shade in (((r0 - 0.02, y), (r0 + deep, y), 0.95), ((r0 - 0.02, y - 0.055), (r0 - 0.02, y), 1.0), ((r0 + deep, y - 0.055), (r0 - 0.02, y - 0.055), 0.6), ((r0 + deep, y), (r0 + deep, y - 0.055), 0.5)):
            (landing if shade == 0.95 else gold).grid(np.array([[local(o0, -w, y0), local(o0, w, y0)], [local(o1, -w, y1), local(o1, w, y1)]]), shade, False, False)
        for k in range(23):
            ball(gold, local(r0 - 0.022, -w + 0.05 + k * (2 * w - 0.1) / 22, y - 0.027), 0.014)
        for s in (-1, 1):
            star(gold, local(r0 + run / 2, s * (w + 0.035), y - 0.02), 0.06, (0, 1, 0), side * s, 4, 0.35)
    for s in (-1, 1):
        string = [local(STAIR[0] - 0.05 + (STAIR[1] - STAIR[0] + 0.1) * t, s * (STAIR_WIDE - 0.0), -0.04 + (UP - 0.02) * t - 0.09 * math.sin(t * math.pi)) for t in np.linspace(0, 1, 14)]
        tube(gold, string, 0.036, 8, 0.9)
        slope = [local(STAIR[0] - 0.02 + (LANDING_AT - LANDING_WIDE * 0.92 - STAIR[0] + 0.02) * t, s * (STAIR_WIDE + 0.02), 0.065 + (UP - 0.0) * t) for t in np.linspace(0, 1, 10)]
        rail(slope, [slope[2], slope[5], slope[8]])
        wall = [local(OUT - 0.2, s * STAIR_WIDE, 0.0), local(LANDING_AT - LANDING_WIDE * 0.9, s * STAIR_WIDE, UP)]
        wall_solid(wall, local(14.2, 0, 0.5))
    ramp = [local(OUT - 0.4, -STAIR_WIDE - 0.1, 0.0), local(OUT - 0.4, STAIR_WIDE + 0.1, 0.0), local(STAIR[1] + 0.05, STAIR_WIDE + 0.1, UP), local(STAIR[1] + 0.05, -STAIR_WIDE - 0.1, UP)]
    solid.add(ramp, (0, 1, 0), [[0, 2, 1], [0, 3, 2]])
    # The landing: a round dish on a stem that ends in a point.
    t = np.radians(np.arange(0, 360, 3.0))
    circle = lambda r, y: middle + np.stack([np.sin(t) * r, np.full(len(t), y), np.cos(t) * r], -1)
    landing.grid(np.stack([circle(r, 0.0) for r in (LANDING_WIDE - 0.12, 2.0, 1.0, 0.02)]), [0.85, 1, 1, 1], True)
    solid.grid(np.stack([circle(LANDING_WIDE, 0.0)[::3], circle(0.02, 0.0)[::3]]), 1, True)
    under = [(0.0, -1.95), (0.05, -1.9), (0.03, -1.78), (0.10, -1.66), (0.12, -1.6), (0.05, -1.5), (0.09, -1.3), (0.28, -1.02), (0.75, -0.72), (1.5, -0.5), (2.35, -0.36), (2.85, -0.27), None, (2.85, -0.25), (2.92, -0.235), (2.92, -0.215), None,
             (2.88, -0.2), (2.88, -0.13), None, (LANDING_WIDE, -0.11), (LANDING_WIDE + 0.03, -0.06), (LANDING_WIDE + 0.02, 0.0), (LANDING_WIDE - 0.04, 0.02), (LANDING_WIDE - 0.12, 0.0)]
    lathe(gold, under, middle, 96, 0.9)
    for k in range(180):
        ball(gold, middle + (math.sin(k * math.tau / 180) * 2.89, -0.165, math.cos(k * math.tau / 180) * 2.89), 0.03)
    for k in range(24):
        a = k * math.tau / 24
        tube(gold, [middle + (math.sin(a) * r, y - 0.008, math.cos(a) * r) for r, y in under[7:12]], [0.012, 0.02, 0.028, 0.032, 0.03], 6, 0.85)
    # Its rail, open toward the stair and behind the gate.
    turn = angle + 180
    open_front = math.degrees(math.asin(STAIR_WIDE / LANDING_WIDE)) + 0.5
    edge = lambda a: middle + place(a, LANDING_WIDE - 0.09, 0.0)
    for s in (-1, 1):
        a0, a1 = turn + s * open_front, turn + s * 146
        points = np.array([edge(a) for a in np.linspace(a0, a1, 30)])
        rail(points, [edge(a) for a in np.linspace(a0, a1, 12)])
        for i in range(0, 29, 3):
            wall_solid(points[[i, min(i + 3, 29)]], middle)
        # Beside the gate.
        wall_solid(np.array([points[-1], local(LANDING_AT + 1.3, -s * 1.2, UP) if (points[-1] - middle) @ side * -s > 0 else local(LANDING_AT + 1.3, s * 1.2, UP)]), middle)

# The great rings: flat bands that stand round everything, as in an armillary sphere.
def great_ring(radius, wide, thick, turn, beads):
    """`turn` takes the ring from lying flat to where it is."""
    a = np.arange(0, 360, 1.5)
    half, t = wide / 2, thick / 2
    outline = [(-half, -t * 0.4), (-half, t * 0.4), None, (-half + 0.05, t), (-half + 0.09, t), None, (-half + 0.11, t * 0.45), (half - 0.11, t * 0.45), None, (half - 0.09, t), (half - 0.05, t), None, (half, t * 0.4)]

    for face in (1, -1): # The inside and the outside.
        piece = []
        for p in outline + [None]:
            if p is None:
                if len(piece) > 1:
                    great.grid(np.stack([place(a, radius - face * r, w * 1.0) @ turn.T for w, r in piece]), 0.9, True, face < 0)
                piece = piece[-1:]
            else:
                piece.append(p)
    for k in range(beads):
        b = k * 360 / beads
        for face in (1, -1):
            way = place(b, 1.0, 0.0)
            star(great, (place(b, radius - face * t * 0.45, 0.0)) @ turn.T, half * (0.62 if k % 5 == 0 else 0.28), turn @ np.array([0, 1, 0]), turn @ (way * -face), 8 if k % 5 == 0 else 4, 0.3)


def spun(axis, degrees):
    from scipy.spatial.transform import Rotation
    return Rotation.from_rotvec(np.radians(degrees) * np.asarray(axis, float)).as_matrix()


great_ring(22.6, 0.62, 0.14, spun((0, 1, 0), 58) @ spun((1, 0, 0), 90), 120)
great_ring(23.3, 0.62, 0.14, spun((0, 1, 0), -58) @ spun((1, 0, 0), 90), 120)
great_ring(24.2, 0.95, 0.16, spun((0, 0, 1), -20) @ spun((1, 0, 0), 62), 120)

# The stand of the globe: three feet, a stem, and the ring that the globe turns in. Its middle is at the origin.
globe = Mesh()
lathe(globe, [(0.0, -1.06), (0.10, -1.06), (0.11, -1.03), (0.05, -1.0), (0.035, -0.95), (0.07, -0.88), (0.075, -0.84), (0.03, -0.79), (0.022, -0.66), (0.05, -0.60), (0.052, -0.585), (0.024, -0.56), (0.026, -0.50), (0.06, -0.455), (0.045, -0.44), (0.0, -0.43)], (0, 0, 0), 20)
for k in range(3):
    a = k * math.tau / 3
    p = [(0.03, -0.92), (0.14, -0.90), (0.24, -0.98), (0.30, -1.10), (0.35, -1.12), (0.37, -1.09), (0.35, -1.07)]
    tube(globe, [(math.sin(a) * r, y, math.cos(a) * r) for r, y in p], [0.022, 0.026, 0.024, 0.02, 0.018, 0.014, 0.008], 8)
    q = [(math.sin(a + 0.5) * 0.45 * math.sin(t), -0.45 * math.cos(t), math.cos(a + 0.5) * 0.45 * math.sin(t)) for t in np.linspace(0.05, math.pi / 2, 12)]
    tube(globe, q, 0.012, 7)
t = np.linspace(0, math.tau, 97)[:-1]
for r0, r1, y0, y1 in ((0.43, 0.56, -0.012, 0.012),): # The horizon.
    loop_ = lambda r, y: np.stack([np.sin(t) * r, np.full(96, y), np.cos(t) * r], -1)
    for rows in ([loop_(r1, y1), loop_(r0, y1)], [loop_(r1, y0), loop_(r1, y1)], [loop_(r0, y0), loop_(r1, y0)], [loop_(r0, y1), loop_(r0, y0)]):
        globe.grid(np.stack(rows), 1, True, True)
    for k in range(72):
        ball(globe, (math.sin(k * math.tau / 72) * r1, 0, math.cos(k * math.tau / 72) * r1), 0.012)

# A sconce: a lily on a tall stem, for each of the three lights.
sconce = Mesh()
lathe(sconce, [(0.0, 0.0), (0.16, 0.0), (0.165, 0.02), (0.11, 0.045), (0.05, 0.08), (0.028, 0.16), (0.045, 0.24), (0.05, 0.27), (0.022, 0.32), (0.015, 0.6), (0.032, 0.66), (0.032, 0.68), (0.014, 0.73), (0.012, 1.02), (0.03, 1.07), (0.018, 1.10), (0.0, 1.10)], (0, 0, 0), 16)
for k in range(6):
    a = k * math.tau / 6
    big = k % 2 == 0
    rows = []
    for s in np.linspace(0, 1, 11):
        r = 0.02 + (0.16 if big else 0.13) * s ** 1.7
        y = 1.08 + (0.20 if big else 0.21) * math.sin(s * 2.2) / math.sin(math.pi / 2)
        w = 0.055 * math.sin(math.pi * min(s * 0.93 + 0.07, 1.0)) ** 0.8 * (1 if big else 0.8)
        mid = np.array([math.sin(a) * r, y, math.cos(a) * r])
        cross = np.array([math.cos(a), 0, -math.sin(a)])
        rows.append([mid + cross * w * u + np.array([0, 0.018 * u * u, 0]) for u in (-1, -0.5, 0, 0.5, 1)])
    sconce.grid(np.array(rows), 0.9)
    sconce.grid(np.array(rows) - (0, 0.002, 0), 0.8, False, True)

parts = [m.part(n) for n, m in (("floor", floor), ("landing", landing), ("great", great), ("globe", globe), ("sconce", sconce))] + list(gold.pieces("gold"))
name, v, n, c, f = solid.part("solid")
size = rock.write("ring", parts + [(name, v, None, None, f)], "finale_paradiso")
print({p[0]: len(p[4]) for p in parts}, "solid", len(f), size // 1024, "KB")
