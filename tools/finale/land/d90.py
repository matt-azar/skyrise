#!/usr/bin/env python3
"""90, the Sun: the inside of a clock as large as a cathedral, and twenty-four lamps.

  tools/finale/land/d90.py     art/models/finale_rock/d90_clock.glb, one node for each thing,
                               and data/finale/d90.json, where the wheels stand and how fast they turn

Everything is one of a few materials, kept in the points' colors: red is how open a point is, green
which material (MATERIALS) and blue which ornament (ORNAMENTS). game/props/finale/paradiso/d90_gold.gdshader
paints them. Ornaments go by the thing's own x and y, so a wheel must stand round its z axis.

A wheel with n teeth has a pitch circle of n * PITCH / 2 pi. Wheels that touch must have the same
pitch, and turn in the ratio of their teeth.
"""
import json
import math
import struct
import sys
from pathlib import Path

import numpy as np

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
sys.path[:0] = [str(HERE.parent), str(ROOT / "tools/cathedral")]
from mesh import Mesh, arch, foil, mapbox_earcut, opening, rect, turn
from shapely.geometry import MultiPolygon, Point, Polygon
from shapely.geometry.polygon import orient
from shapely.ops import unary_union

PITCH = 1.0
MATERIALS = {"gold": 0, "lapis": 1, "white": 2, "red": 3, "dark": 4, "alabaster": 5, "green": 6, "silver": 7}
ORNAMENTS = {"": 0, "wheel": 1, "diaper": 2, "letters": 3, "sign": 4, "stars": 5, "name": 6, "rays": 7}
TAU = 2 * math.pi

HALL = 39.6 # From the middle to the walls, which are 24 flat bays.
BAY = 2 * HALL * math.tan(math.pi / 24)
SPRING = 19.3 # The vault begins here.
CROWN = 60.0
FLOOR = 1.8 # The walk round the lamps, above the middle of the hall.
DIAL = (0.0, 23.6, -29.3)
DIAL_SCALE = 1.25
DOOR = (0.0, 7.1, -26.9)
DOOR_HOLE = (4.75, 1.62) # How far the opening is from the wheel's middle, and its radius.


def m(material, ornament=""):
    return f"{material}:{ornament}"


def ring(outer, inner, steps=96):
    return Point(0, 0).buffer(outer, steps // 4).difference(Point(0, 0).buffer(inner, steps // 4))


def spin(shape, a):
    from shapely.affinity import rotate
    return rotate(shape, math.degrees(a), origin=(0, 0))


def petal(x0, x1, wide, tip=0.75, steps=9):
    """A leaf along +x: narrow at x0, widest near the middle, pointed at x1."""
    t = np.linspace(0, 1, steps)
    w = wide / 2 * np.sin(np.pi * t ** tip) ** 0.9
    w[0], w[-1] = 0, 0
    x = x0 + (x1 - x0) * t
    return Polygon([*zip(x, -w), *zip(x[-2:0:-1], w[-2:0:-1])]).buffer(0)


def teeth(n, pitch=PITCH, inside=False):
    """The outline of a wheel with n leaf-shaped teeth. `inside` points them toward the middle."""
    r = n * pitch / TAU
    up, down = 0.42 * pitch, 0.5 * pitch
    p = []
    for i in range(n):
        for u, h in ((-0.5, -1.0), (-0.31, -0.93), (-0.236, 0.0), (-0.165, 0.58), (0.0, 1.0), (0.165, 0.58), (0.236, 0.0), (0.31, -0.93)):
            out = r + (h * up if h > 0 else h * down) * (-1 if inside else 1)
            a = TAU * (i + u) / n
            p.append((out * math.cos(a), out * math.sin(a)))
    return Polygon(p)


def beveled(mesh, shape, z0, z1, material, edge=0.04, side=None, back=True):
    """A plate from z0 to z1 whose front edge is cut at a slant, so that it catches light."""
    side = side or material
    shapes = shape.geoms if hasattr(shape, "geoms") else [shape]
    for one in shapes:
        if not isinstance(one, Polygon) or one.area < 1e-5:
            continue
        one = orient(one.simplify(0.002))
        rings = [np.array(one.exterior.coords)[:-1]] + [np.array(q.coords)[:-1] for q in one.interiors]
        insets = []
        for q in rings:
            along = np.roll(q, -1, 0) - q
            along /= np.linalg.norm(along, axis=1, keepdims=True) + 1e-12
            out = np.column_stack([along[:, 1], -along[:, 0]])
            both = out + np.roll(out, 1, 0)
            both /= np.linalg.norm(both, axis=1, keepdims=True) + 1e-9
            miter = 1 / np.clip((both * out).sum(1), 0.5, 1)
            inset = q - both * (miter * edge)[:, None]
            insets.append(inset)
            n = len(q)
            for i in range(n):
                j = (i + 1) % n
                before, after = out[i - 1], out[j]
                a = out[i] + before if out[i] @ before > 0.85 else out[i]
                b = out[i] + after if out[i] @ after > 0.85 else out[i]
                a, b = a / np.linalg.norm(a), b / np.linalg.norm(b)
                points = [(*q[i], z0), (*q[j], z0), (*q[j], z1 - edge), (*q[i], z1 - edge)]
                mesh.add(side, points, [(0, 1, 2), (0, 2, 3)], [(*a, 0), (*b, 0), (*b, 0), (*a, 0)])
                k = 0.72
                mesh.add(side, [(*q[i], z1 - edge), (*q[j], z1 - edge), (*inset[j], z1), (*inset[i], z1)], [(0, 1, 2), (0, 2, 3)], [(*a * k, k), (*b * k, k), (*b * k, k), (*a * k, k)])
        for z, rows, way in ((z1, insets, 1), (z0, rings, -1)):
            if way < 0 and not back:
                continue
            flat = np.vstack(rows)
            t = mapbox_earcut.triangulate_float64(flat, np.cumsum([len(q) for q in rows]).astype("uint32")).reshape(-1, 3).astype(int)
            u, v = flat[t[:, 1]] - flat[t[:, 0]], flat[t[:, 2]] - flat[t[:, 0]]
            wrong = (u[:, 0] * v[:, 1] - u[:, 1] * v[:, 0]) * way < 0
            t[wrong] = t[wrong][:, ::-1]
            mesh.add(material, np.column_stack([flat, np.full(len(flat), z)]), t, np.tile([0, 0, way], (len(flat), 1)))
    return mesh


def hoop(mesh, r, wide, z, material, steps=96, high=None):
    """A round bar laid on a wheel."""
    high = high or wide
    a = np.linspace(0, math.pi, 5)
    o = [(r + wide * math.cos(q), z + high * math.sin(q)) for q in a]
    s = np.arange(steps) * TAU / steps
    rows = np.array([[(x * math.cos(q), x * math.sin(q), y) for q in s] for x, y in o])
    return mesh.grid(rows, material, closed=True, flip=True)


def boss(mesh, x, y, z, r, material, high=0.6, sides=10):
    return mesh.lathe([(r, 0), (r * 0.92, r * high * 0.45), (r * 0.6, r * high * 0.85), (0.0001, r * high)], (x, y, z), material, sides, basis=turn(90, 0, 0), sharp=60)


def hub(mesh, r, z, gold=m("gold")):
    mesh.lathe([(r, 0), (r, 0.10), (r * 0.8, 0.2), (r * 0.78, 0.34), (r * 0.5, 0.44), (r * 0.42, 0.62), (r * 0.22, 0.78), (0.0001, 0.82)], (0, 0, z), gold, 28, basis=turn(90, 0, 0))


def wheel(n, spokes, kind, thick=0.34):
    """A pierced wheel. Its rim and spokes lie in two heights. Nobody sees its back."""
    r = n * PITCH / TAU
    rim = r - 0.5 - max(0.22, r * 0.07)
    middle = max(0.42, r * 0.17)
    plate = teeth(n).difference(Point(0, 0).buffer(rim, 24))
    parts = [plate, Point(0, 0).buffer(middle, 10)]
    w = r * 0.11
    for i in range(spokes):
        a = TAU * i / spokes
        if kind == "leaf": # A stem that opens into a leaf at its middle.
            one = unary_union([rect(0, -w * 0.32, rim + 0.05, w * 0.32), petal(middle, rim, w * 2.6), petal(rim - r * 0.24, rim + 0.1, w * 2.8, 0.45)])
        elif kind == "rose": # Curved arms that cross, as in a window.
            t = np.linspace(0, 1, 9)
            arms = []
            for side in (-1, 1):
                c = [(middle * 0.6 + (rim - middle * 0.6 + 0.08) * q, side * r * 0.3 * math.sin(math.pi * q)) for q in t]
                from shapely.geometry import LineString
                arms.append(LineString(c).buffer(w * 0.27, 3))
            one = unary_union(arms + [Point(middle + (rim - middle) * 0.5, 0).buffer(w * 0.62, 6)])
        elif kind == "ray": # Straight and wavy by turns.
            t = np.linspace(0, 1, 13)
            x = middle * 0.8 + (rim + 0.06 - middle * 0.8) * t
            wave = (np.sin(t * TAU * 1.5) * w * 0.6 * np.sin(np.pi * t)) if i % 2 else np.zeros(13)
            half = w * (0.85 - 0.55 * t) if i % 2 else w * (0.38 + 0.0 * t)
            one = Polygon([*zip(x, wave - half), *zip(x[::-1], (wave + half)[::-1])]).buffer(0)
        parts.append(spin(one, a))
    if r > 4:
        parts.append(ring((rim + middle) / 2 + 0.12, (rim + middle) / 2 - 0.12, 64))
    whole = unary_union(parts)
    own = Mesh()
    beveled(own, whole, 0.0, thick * 0.32, m("gold", "wheel"), 0.045, m("gold"), back=False)
    raised = unary_union([ring(r - 0.58, rim + 0.1, 96)] + [p.buffer(-w * 0.16) for p in parts[2:2 + spokes]])
    beveled(own, raised.intersection(whole.buffer(-0.03)), thick * 0.32, thick * 0.5, m("gold", "wheel"), 0.035, m("gold"), back=False)
    hoop(own, r - 0.56, 0.055, thick * 0.32, m("gold"), min(64, n * 2))
    hoop(own, rim + 0.05, 0.05, thick * 0.5, m("gold"), min(64, n * 2))
    if r > 2:
        beveled(own, ring(middle * 0.9, middle * 0.55, 40), thick * 0.32, thick * 0.55, m("lapis"), 0.02, m("gold"), back=False)
        for i in range(spokes):
            a = TAU * (i + 0.5) / spokes
            boss(own, (r - 0.36 - (r - 0.5 - rim) * 0.5) * math.cos(a), (r - 0.36 - (r - 0.5 - rim) * 0.5) * math.sin(a), thick * 0.5, 0.13, m("red" if i % 2 else "white"))
    hub(own, middle * 0.55, thick * 0.3)
    return own


def annulus_wheel(n, wide, inside=False, crest=False, studs=24):
    """A ring with teeth on one side, for the crown of wheels under the vault."""
    own = Mesh()
    r = n * PITCH / TAU
    if inside:
        outer = r + 0.5 + wide
        shape = Point(0, 0).buffer(outer, 48).difference(teeth(n, inside=True))
        band = (r + 0.62, outer - 0.12)
    else:
        shape = teeth(n).difference(Point(0, 0).buffer(r - 0.5 - wide, 48))
        band = (r - 0.38 - wide, r - 0.62)
    if crest: # Leaves that stand out all round.
        k = n // 2
        shape = unary_union([shape] + [spin(petal(outer - 0.15, outer + (1.5 if i % 2 else 0.95), 0.62), TAU * i / k) for i in range(k)])
    holes = [spin(foil((band[0] + band[1]) / 2, 0, wide * 0.27), TAU * (i + 0.5) / studs) for i in range(studs)]
    shape = shape.difference(unary_union(holes))
    beveled(own, shape, 0.0, 0.16, m("gold", "wheel"), 0.05, m("gold"), back=False)
    for q in band:
        hoop(own, q, 0.07, 0.16, m("gold"), 144)
    for i in range(studs):
        a = TAU * i / studs
        boss(own, sum(band) / 2 * math.cos(a), sum(band) / 2 * math.sin(a), 0.16, 0.2, m("lapis" if i % 2 else "white"))
    return own


def dial():
    """The great dial: what stands still, two rings that turn against each other, and the sun."""
    still, outer, ring_a, ring_b, sun = Mesh(), Mesh(), Mesh(), Mesh(), Mesh()
    n = 90
    r = n / TAU
    # The wheel round it, whose teeth drive all the others.
    beveled(outer, teeth(n).difference(Point(0, 0).buffer(12.95, 48)), -0.35, 0.05, m("gold", "wheel"), 0.06, m("gold"))
    for q in (13.02, 13.66):
        hoop(outer, q, 0.09, 0.05, m("gold"), 144)
    for i in range(72):
        a = TAU * i / 72
        boss(outer, 13.34 * math.cos(a), 13.34 * math.sin(a), 0.05, 0.2 if i % 3 == 0 else 0.11, m("lapis" if i % 6 == 0 else "red" if i % 3 == 0 else "white"))
    # The field, and the hours in enamel.
    beveled(still, Point(0, 0).buffer(12.9, 48), -0.7, -0.25, m("lapis", "stars"), 0.05, m("gold"))
    beveled(still, ring(12.86, 11.3, 144), -0.25, -0.1, m("white"), 0.04, m("gold"), back=False)
    for q, w in ((12.84, 0.1), (11.28, 0.12)):
        hoop(still, q, w, -0.12, m("gold"), 144)
    letters = np.arange(145) * TAU / 144
    rows = [[(q * math.sin(a), q * math.cos(a), -0.085) for a in letters] for q in (11.5, 12.65)] # Clockwise from the top.
    still.grid(rows, m("dark", "letters"), uv=[(a / TAU + 0.5 / 24, v) for v in (1, 0) for a in letters], flip=True)
    # The outer ring: twelve signs in roundels between leaves.
    lace = unary_union([ring(11.05, 10.75, 144), ring(8.45, 8.1, 144)]
                       + [Point(9.6 * math.cos(TAU * i / 12), 9.6 * math.sin(TAU * i / 12)).buffer(1.26, 12) for i in range(12)]
                       + [spin(petal(8.3, 10.9, 0.9), TAU * (i + 0.5) / 12) for i in range(12)]
                       + [spin(petal(8.3, 10.5, 0.42), TAU * (i + 0.5 + s) / 12) for i in range(12) for s in (-0.13, 0.13)])
    beveled(ring_a, lace, 0.1, 0.3, m("gold", "wheel"), 0.05, m("gold"))
    for q in (10.9, 8.28):
        hoop(ring_a, q, 0.08, 0.3, m("gold"), 144)
    for i in range(12):
        a = TAU * i / 12
        x, y = 9.6 * math.sin(a), 9.6 * math.cos(a)
        disc(ring_a, 1.04, 0.32, m("lapis", "sign"), 36 + i, (x, y), -a)
        hoop_at(ring_a, x, y, 1.1, 0.09, 0.31, m("gold"))
    # The inner ring turns the other way: the signs of the first twelve, and rays between them.
    lace = unary_union([ring(7.85, 7.6, 144), ring(5.5, 5.2, 144)] + [spin(petal(5.3, 7.75, 0.55, 0.6 if i % 2 else 1.3), TAU * i / 48) for i in range(48) if i % 4]
                       + [Point(6.55 * math.cos(TAU * i / 12), 6.55 * math.sin(TAU * i / 12)).buffer(1.02, 12) for i in range(12)])
    beveled(ring_b, lace, 0.45, 0.62, m("gold", "wheel"), 0.045, m("gold"))
    for q in (7.72, 5.35):
        hoop(ring_b, q, 0.07, 0.62, m("gold"), 144)
    for i in range(12):
        a = TAU * i / 12
        x, y = 6.55 * math.sin(a), 6.55 * math.cos(a)
        disc(ring_b, 0.84, 0.64, m("red", "sign"), i, (x, y), -a)
        hoop_at(ring_b, x, y, 0.89, 0.07, 0.63, m("gold"))
    # The sun's rays, straight and wavy, about a face that stands in relief.
    for i in range(24):
        t = np.linspace(0, 1, 17)
        far = 5.0 if i % 2 == 0 else 4.7
        x = 2.5 + (far - 2.5) * t
        half = 0.36 * (1 - t) ** (0.9 if i % 2 == 0 else 0.7)
        wave = np.zeros(17) if i % 2 == 0 else 0.15 * np.sin(t * TAU * 1.4) * (0.3 + t)
        half[-1] = 0.004
        one = Polygon([*zip(x, wave - half), *zip(x[::-1], (wave + half)[::-1])]).buffer(0)
        ridge(sun, x, wave, half, 0.55, 0.3 * (1 - t * 0.8), TAU * i / 24)
    hoop(sun, 2.72, 0.16, 0.62, m("gold"), 96)
    for i in range(48):
        a = TAU * i / 48
        boss(sun, 2.98 * math.cos(a), 2.98 * math.sin(a), 0.72, 0.075, m("white"))
    beveled(sun, Point(0, 0).buffer(2.75, 24), 0.3, 0.72, m("gold", "rays"), 0.05, m("gold"))
    return {"dial_still": still, "dial_outer": outer, "dial_signs": ring_a, "dial_stars": ring_b, "sun": sun}


def ridge(mesh, x, y, half, z, high, a):
    """A ray with a sharp back, laid along direction a."""
    c, s = math.cos(a), math.sin(a)
    for side in (-1, 1):
        rows = np.array([[(u * c - (v + side * h) * s, u * s + (v + side * h) * c, z), (u * c - v * s, u * s + v * c, z + e)] for u, v, h, e in zip(x, y, half, high)])
        mesh.grid(rows, m("gold"), flip=side > 0)


def disc(mesh, r, z, material, cell, at=(0, 0), turned=0.0, steps=28, facing=1):
    """A round picture. `cell` says which square of signs.png."""
    a = np.arange(steps) * TAU / steps
    c, s = math.cos(turned), math.sin(turned)
    flat = np.vstack([[0, 0], np.column_stack([np.cos(a), np.sin(a)])])
    p = np.column_stack([at[0] + r * (flat[:, 0] * c - flat[:, 1] * s), at[1] + r * (flat[:, 0] * s + flat[:, 1] * c), np.full(steps + 1, z)])
    uv = np.column_stack([flat[:, 0] * 0.5 + 0.5, 0.5 - flat[:, 1] * 0.5]) * 0.996 + 0.002
    uv = uv + [cell % 8, cell // 8]
    mesh.add(material, p, [(0, 1 + k, 1 + (k + 1) % steps) for k in range(steps)], np.tile([0, 0, 1], (steps + 1, 1)), uv)


def hoop_at(mesh, x, y, r, wide, z, material, steps=36):
    own = Mesh()
    hoop(own, r, wide, z, material, steps)
    mesh.placed(own, (x, y, 0))


def door():
    """The wheel in front of the way on: solid but for one round opening."""
    made = Mesh()
    n = 38
    far, hole = DOOR_HOLE
    r = n / TAU
    gap = Point(0, -far).buffer(hole, 20)
    plate = teeth(n).difference(gap)
    beveled(made, plate, -0.22, 0.12, m("gold", "wheel"), 0.05, m("gold"))
    field = Point(0, 0).buffer(r - 0.75, 40).difference(Point(0, -far).buffer(hole + 0.28, 20)).difference(Point(0, 0).buffer(1.7, 24))
    beveled(made, field, 0.12, 0.17, m("lapis", "stars"), 0.03, m("gold"), back=False)
    for q, w in ((r - 0.62, 0.1), (1.75, 0.12)):
        if q > 2:
            t = np.linspace(-0.5, 0.5, 97)
            keep = [a for a in np.linspace(0, TAU, 145) if math.hypot(q * math.cos(a), q * math.sin(a) + far) > hole + 0.22]
            a = np.array(keep)
            a = np.concatenate([a[a > 1.5 * math.pi] - TAU, a[a < 1.5 * math.pi]])
            path = np.column_stack([q * np.cos(a), q * np.sin(a), np.full(len(a), 0.14)])
            made.tube(path, w, m("gold"), 8)
        else:
            hoop(made, q, w, 0.12, m("gold"))
    own = Mesh()
    hoop(own, hole + 0.13, 0.15, 0.12, m("gold"), 48)
    made.placed(own, (0, -far, 0))
    # Eight phases of the moon round the hub, and a small sun on it.
    for i in range(1, 8):
        a = -math.pi / 2 + TAU * i / 8
        x, y = 3.55 * math.cos(a), 3.55 * math.sin(a)
        boss(made, x, y, 0.16, 0.62, m("white"), 0.10, 20)
        hoop_at(made, x, y, 0.68, 0.08, 0.17, m("gold"))
        # The dark part of it.
        t = np.linspace(-math.pi / 2, math.pi / 2, 14)
        k = math.cos(TAU * i / 8)
        shade = Polygon([*zip(0.64 * np.cos(t), 0.64 * np.sin(t)), *zip(-0.64 * k * np.cos(t[::-1]) * -1 * -1, 0.64 * np.sin(t[::-1]))]).buffer(0) if i != 4 else None
        if shade is not None and shade.area > 0.02:
            flip = Mesh()
            beveled(flip, shade, 0.17, 0.235, m("dark"), 0.01, m("gold"), back=False)
            made.placed(flip, (x, y, 0), np.diag([1, 1, 1.0]) if i < 4 else np.diag([-1, 1, 1.0]))
        for s in (-0.5, 0.5):
            b = a + s * TAU / 8
            boss(made, 4.75 * math.cos(b), 4.75 * math.sin(b), 0.17, 0.12, m("gold"), 0.8, 8) if abs(math.remainder(b + math.pi / 2, TAU)) > 0.6 else None
    for i in range(16):
        t = np.linspace(0, 1, 7)
        ridge(made, 0.8 + 0.8 * t, np.zeros(7), 0.15 * (1 - t) + 0.003, 0.13, 0.16 * (1 - t * 0.8), TAU * i / 16)
    hub(made, 0.8, 0.12)
    return made


def moldings(mesh, half, spring, rise, z, sill=0.0):
    """Stepped orders of gold and enamel round an arch."""
    def frame(a, b):
        return opening(b, spring, rise + (b - half), sill).difference(opening(a, spring, rise + (a - half), sill - 1))
    beveled(mesh, frame(half, half + 0.24), z - 0.3, z + 0.16, m("gold"), 0.05)
    beveled(mesh, frame(half + 0.24, half + 0.62), z - 0.1, z + 0.06, m("white"), 0.02, m("gold"), back=False)
    beveled(mesh, frame(half + 0.62, half + 0.86), z - 0.1, z + 0.22, m("gold"), 0.06, back=False)
    path = [(x, y, z + 0.12) for x, y in [(half + 0.12, sill), *arch(half + 0.12, rise + 0.12, (0, spring), 16), (-half - 0.12, sill)]]
    mesh.tube(path, 0.1, m("gold"), 8, caps=False)
    line = arch(half + 0.43, rise + 0.43, (0, spring), 40)
    far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))])
    for i, d in enumerate(np.linspace(0, far[-1], 21)):
        x, y = np.interp(d, far, line[:, 0]), np.interp(d, far, line[:, 1])
        boss(mesh, x, y, z + 0.06, 0.13, m("lapis" if i % 2 else "red"), 0.7, 8)
    for side in (-1, 1):
        for y in np.arange(sill + 0.6, spring, 0.62):
            boss(mesh, side * (half + 0.43), y, z + 0.06, 0.11, m("lapis" if round(y / 0.62) % 2 else "red"), 0.7, 8)


HALF, UPTO, RISE = 3.05, 6.6, 3.05


def bay(kind):
    """One twenty-fourth of the wall, facing +Z, with its left pillar."""
    made = Mesh()
    w = BAY / 2
    top = SPRING - FLOOR
    wall = rect(-w - 0.02, 0, w + 0.02, 11.1).difference(opening(HALF + 0.1, UPTO, RISE + 0.1, -1))
    beveled(made, wall, -0.4, 0.0, m("lapis", "diaper"), 0.01, back=False)
    moldings(made, HALF, UPTO, RISE, 0.0)
    # Leaf scrolls in the corners over the arch.
    for side in (-1, 1):
        sprig = []
        for a, far, wide in ((0.0, 1.25, 0.42), (0.55, 1.0, 0.36), (-0.55, 0.95, 0.36), (1.15, 0.7, 0.3), (-1.15, 0.65, 0.3)):
            from shapely.affinity import translate
            sprig.append(translate(spin(petal(0.12, far, wide), (math.pi / 2 - side * 0.75) + a), side * 3.55, 9.35))
        beveled(made, unary_union(sprig), 0.0, 0.09, m("gold"), 0.04, back=False)
        boss(made, side * 3.55, 9.35, 0.0, 0.2, m("red"), 0.8, 10)
    # The foot, the band with the words, and the cornice.
    for y0, y1, out in ((0, 0.35, 0.34), (0.35, 0.95, 0.22), (0.95, 1.1, 0.3)):
        for side in (-1, 1):
            made.box((w - HALF - 0.86, y1 - y0, out), (side * (w + HALF + 0.86) / 2, (y0 + y1) / 2, out / 2), m("gold" if y1 < 0.5 or y0 > 0.9 else "white"))
    def cornice(points, y):
        made.sweep([(-w, y, 0), (w, y, 0)], [(-o, h) for o, h in points], m("gold"))
    cornice([(0, 0), (0.12, 0), (0.16, 0.12), (0.3, 0.2), (0.3, 0.3), (0, 0.3)], 11.0)
    made.box((BAY, 0.98, 0.12), (0, 11.78, 0.06), m("lapis"))
    made.add(m("gold", "letters"), [(-w, 11.3, 0.13), (w, 11.3, 0.13), (w, 12.25, 0.13), (-w, 12.25, 0.13)], [(0, 1, 2), (0, 2, 3)], np.tile([0, 0, 1], (4, 1)), [(0, 1), (1, 1), (1, 0), (0, 0)])
    cornice([(0, 0), (0.16, 0), (0.22, 0.14), (0.42, 0.26), (0.5, 0.42), (0.62, 0.46), (0.62, 0.62), (0, 0.62)], 12.25)
    # Above it a round picture between four leaves.
    beveled(made, rect(-w - 0.02, 12.87, w + 0.02, top).difference(Point(0, 15.0).buffer(1.6, 12)), -0.3, 0.0, m("lapis", "diaper"), 0.01, back=False)
    own = Mesh()
    disc(own, 1.55, 0.02, m("lapis", "sign"), 0, steps=40)
    hoop(own, 1.62, 0.17, 0.0, m("gold"), 48)
    hoop(own, 1.95, 0.07, 0.0, m("gold"), 48)
    beveled(own, ring(1.92, 1.7, 48), -0.1, 0.05, m("red"), 0.02, back=False)
    for i in range(16):
        a = TAU * (i + 0.5) / 16
        boss(own, 1.8 * math.cos(a), 1.8 * math.sin(a), 0.04, 0.085, m("gold"), 0.8, 8)
    made.placed(own, (0, 15.0, 0))
    leaves = []
    for side in (-1, 1):
        for a, far, wide in ((0, 1.75, 0.55), (0.42, 1.35, 0.4), (-0.42, 1.35, 0.4), (0.85, 0.9, 0.3), (-0.85, 0.9, 0.3)):
            from shapely.affinity import translate
            leaves.append(translate(spin(petal(0.05, far, wide), a + (0 if side > 0 else math.pi)), side * 2.15, 15.0))
    beveled(made, unary_union(leaves), 0.0, 0.09, m("gold"), 0.04, back=False)
    cornice([(0, 0), (0.2, 0), (0.3, 0.16), (0.55, 0.26), (0.55, 0.4), (0, 0.4)], top - 0.4)
    # The pillar on the seam: three shafts under a leafy head, up to where the rib begins.
    a0 = -w
    for x, z, r in ((a0, 0.42, 0.24), (a0 - 0.36, 0.2, 0.17), (a0 + 0.36, 0.2, 0.17)):
        made.lathe([(r * 1.9, 0), (r * 1.9, 0.35), (r * 1.5, 0.42), (r * 1.65, 0.62), (r * 1.2, 0.75), (r * 1.3, 0.92), (r, 1.05), (r, 5.4), (r * 1.25, 5.46), (r * 1.25, 5.62), (r, 5.68), (r, 10.2), (r * 1.2, 10.25), (r * 1.2, 10.36), (r, 10.42), (r * 1.25, 10.75), (r * 1.9, 11.05), (r * 2.0, 11.15)], (x, 0, z), m("gold"), 12)
        made.lathe([(r * 0.95, 12.8), (r * 0.95, top - 0.75), (r * 1.7, top - 0.3), (r * 1.8, top)], (x, 0, z), m("gold"), 12)
    for i in range(7):
        a = math.pi * i / 6
        leaf_up(made, (a0 + 0.3 * math.cos(a), 10.4, 0.42 + 0.3 * math.sin(a)), (math.cos(a), math.sin(a)), 0.75, 0.2)
    if kind in ("niche", "porch"):
        # A half round with a shell in its head, and a drum for whoever stands there.
        s = np.linspace(math.pi, TAU, 25)
        rows = [[(HALF * math.cos(q), y, HALF * math.sin(q) * 0.85 - 0.1) for q in s] for y in (0, 0.9)]
        made.grid(rows, m("white"), flip=False)
        rows = [[(HALF * math.cos(q), y, HALF * math.sin(q) * 0.85 - 0.1) for q in s] for y in (0.9, UPTO)]
        made.grid(rows, m("lapis", "stars"), uv=[(HALF * q, y) for y in (0.9, UPTO) for q in s])
        for y, t in ((0.92, 0.07), (UPTO, 0.1), (UPTO - 0.35, 0.05)):
            made.tube([(HALF * 0.985 * math.cos(q), y, HALF * 0.985 * math.sin(q) * 0.85 - 0.1) for q in s], t, m("gold"), 8, caps=False)
        flutes, fine = 13, 8
        q = np.linspace(0, math.pi, flutes * fine + 1)
        rows = []
        for e in np.linspace(0.0, 1.0, 13):
            line = []
            for k, b in enumerate(q):
                dip = 1 - 0.09 * abs(math.sin(b * flutes)) ** 0.6 * 3.6 * e * (1 - e ** 3)
                # From the shell's hinge at the back out to the arch.
                x, y = math.cos(b) * e, math.sin(b) * e
                z = -math.sqrt(max(0.0, 1 - e * e)) * 0.85
                line.append((HALF * x * dip, UPTO + RISE * y * dip, HALF * z * (0.98 if e < 1 else 1) - 0.1 - 0.12 * (1 - dip)))
            rows.append(line)
        made.grid(rows, m("gold"), flip=False)
        if kind == "porch": # The way back stands in this one.
            return made
        made.lathe([(1.55, 0), (1.55, 0.2), (1.3, 0.3), (1.25, 0.95), (1.42, 1.05), (1.5, 1.25), (1.42, 1.32), (0.0001, 1.32)], (0, 0, -1.15), m("gold"), 32)
        for i in range(-3, 4):
            a = i * 0.36
            boss_at = (1.26 * math.sin(a), 0.62, -1.15 + 1.26 * math.cos(a))
            own = Mesh()
            boss(own, 0, 0, 0, 0.17, m("red" if i % 2 else "lapis"), 0.7, 10)
            made.placed(own, boss_at, turn(0, math.degrees(a), 0))
    else:
        deep = 4.6
        # Deep reveals, a dark blue back, and a low rail before the works.
        line = [(HALF, 0.0), *[(HALF * math.cos(b), UPTO + RISE * math.sin(b)) for b in np.linspace(0, math.pi, 24)], (-HALF, 0.0)]
        made.grid([[(x, y, -0.25) for x, y in line], [(x * 1.12, y * 1.03, -deep) for x, y in line]], m("lapis", "stars"), uv=[(d, z) for z in (0, deep) for d in np.concatenate([[0], np.cumsum(np.hypot(*np.diff(np.array(line), axis=0).T))])], flip=True)
        beveled(made, rect(-HALF * 1.2, -0.1, HALF * 1.2, 10.2), -deep - 0.1, -deep, m("lapis", "stars"), 0.01, back=False)
        # The wheels are wider than the arch, and run in two dark slots with gold lips.
        at = lambda z, k: [(x * (1 + 0.12 * -z / deep) * k, y * (1 + 0.03 * -z / deep) * (1 + (k - 1) * 0.5), z) for x, y in line]
        for z in (-1.02, -3.05):
            made.grid([at(z, 0.993), at(z - 0.66, 0.993)], m("dark"), flip=True)
        for z in (-1.02, -1.68, -3.05, -3.71):
            made.tube([(x * (1 + 0.12 * -z / deep) * 0.985, y * (1 + 0.03 * -z / deep) * 0.99, z) for x, y in line], 0.09, m("gold"), 8, caps=False)
        made.box((HALF * 2.1, 0.1, deep), (0, 0.05, -deep / 2 - 0.2), m("gold", "diaper"))
        made.box((HALF * 2, 0.12, 0.22), (0, 1.02, -0.12), m("gold"))
        made.box((HALF * 2, 0.16, 0.26), (0, 0.18, -0.12), m("gold"))
        for i in range(17):
            x = (i - 8) * HALF / 8.4
            made.lathe([(0.075, 0.24), (0.04, 0.36), (0.085, 0.58), (0.04, 0.8), (0.075, 0.97)], (x, 0, -0.12), m("gold"), 7, sharp=80)
    return made


def leaf_up(mesh, at, way, high, wide):
    """An acanthus leaf that stands up against a drum and curls out at its tip."""
    x, y, z = at
    t = np.linspace(0, 1, 7)
    out = 0.02 + 0.22 * t ** 2.4
    up = high * (t - 0.18 * t ** 5)
    half = wide * np.sin(np.pi * (0.12 + 0.88 * t)) ** 0.6 / 1.6
    c, s = way
    rows = []
    for o, u, h in zip(out, up, half):
        rows.append([(x + c * (o - 0.03) + s * h, y + u, z + s * (o - 0.03) - c * h), (x + c * (o + 0.03), y + u, z + s * (o + 0.03)), (x + c * (o - 0.03) - s * h, y + u, z + s * (o - 0.03) + c * h)])
    mesh.grid(rows, m("gold"), flip=True)


def case():
    """What the door's wheel and the dial stand on, either side of the way on."""
    made = Mesh()
    for side in (-1, 1):
        for x0, x1, y0, y1, out, material in ((1.55, 7.6, 0, 0.3, 0.12, "gold"), (1.6, 7.5, 0.3, 0.8, 0.0, "white"), (1.55, 7.55, 0.8, 0.9, 0.06, "gold"), (1.6, 7.5, 0.9, 2.5, -0.05, "lapis"), (1.5, 7.6, 2.5, 2.8, 0.14, "gold")):
            own = Mesh()
            beveled(own, rect(x0, y0, x1, y1), -2.4 - out, out, m(material, "diaper" if material == "lapis" else ""), 0.03, back=False)
            made.placed(own, (0, FLOOR, -27.7), np.diag([side, 1, 1.0]))
        for x in (2.6, 4.7, 6.8):
            made.lathe([(0.2, 0.9), (0.14, 1.05), (0.12, 1.1), (0.12, 2.2), (0.16, 2.25), (0.22, 2.5)], (side * x, FLOOR, -27.7), m("gold"), 14)
        # Two pillars with twisted leaves carry the dial.
        made.lathe([(0.6, 2.8), (0.6, 3.0), (0.42, 3.1), (0.36, 3.3), (0.32, 3.4), (0.32, 7.2), (0.4, 7.3), (0.4, 7.5), (0.32, 7.6), (0.5, 8.1), (0.75, 8.5)], (side * 6.9, FLOOR, -29.1), m("gold"), 20)
    return made


def vault_radius(y):
    t = np.clip((np.asarray(y, float) - SPRING) / (CROWN - SPRING), 0, 1)
    return (HALL - 0.1) * np.sqrt(1 - t ** 2)


def vault():
    shell, ribs = Mesh(), Mesh()
    b = np.linspace(0, 1, 40) * math.radians(84.5)
    y, r = SPRING + (CROWN - SPRING) * np.sin(b), (HALL + 0.25) * np.cos(b)
    a = np.linspace(0, TAU, 97)
    along = np.concatenate([[0], np.cumsum(np.hypot(np.diff(y), np.diff(r)))])
    shell.grid([[(q * math.sin(c), h, q * math.cos(c)) for c in a] for h, q in zip(y, r)], m("lapis"), uv=[(c / TAU, d) for d in along for c in a], flip=False)
    big = [(-0.34, -0.3), (-0.34, 0.12), (-0.2, 0.2), (-0.16, 0.4), (0, 0.55), (0.16, 0.4), (0.2, 0.2), (0.34, 0.12), (0.34, -0.3)]
    small = [(-0.13, -0.3), (-0.13, 0.08), (0, 0.2), (0.13, 0.08), (0.13, -0.3)]
    for i in range(48):
        c = TAU * (i + 1) / 48 # The large ones stand on the pillars, between the bays.
        main = i % 2 == 0
        k = 1.0 if main else 0.7
        path = np.array([(q * math.sin(c), h, q * math.cos(c)) for h, q in zip(y[:: 2], r[::2])])
        up = -np.column_stack([np.sin(c) * np.cos(b[::2]) / HALL, np.sin(b[::2]) / (CROWN - SPRING), np.cos(c) * np.cos(b[::2]) / HALL])
        up /= np.linalg.norm(up, axis=1, keepdims=True)
        ribs.sweep(path, big if main else small, m("gold"), up=up, sharp=30)
    for deg, wide in ((27, 0.2), (30, 0.12), (52, 0.24), (55, 0.13), (76, 0.3)):
        e = math.radians(deg)
        h, q = SPRING + (CROWN - SPRING) * math.sin(e), HALL * math.cos(e)
        ribs.sweep([(q * math.sin(c), h, q * math.cos(c)) for c in np.arange(144) * TAU / 144], [(wide * math.cos(t), wide * math.sin(t)) for t in np.arange(8) * TAU / 8], m("gold"), closed=True, sharp=50)
    # A boss wherever a rib crosses a ring.
    for deg in (28.5, 53.5):
        e = math.radians(deg)
        h, q = SPRING + (CROWN - SPRING) * math.sin(e), (HALL - 0.35) * math.cos(e)
        for i in range(24):
            c = TAU * (i + 0.5) / 24
            n = np.array([-math.sin(c) * math.cos(e), -math.sin(e), -math.cos(c) * math.cos(e)])
            x = np.cross((0, 1, 0), n)
            x /= np.linalg.norm(x)
            own = Mesh()
            boss(own, 0, 0, 0, 0.75, m("gold"), 0.5, 16)
            boss(own, 0, 0, 0.3, 0.34, m("red" if i % 2 else "white"), 0.8, 12)
            for k in range(8):
                ridge(own, np.linspace(0.6, 1.25, 5), np.zeros(5), np.array([0.2, 0.2, 0.14, 0.07, 0.003]), 0.0, np.array([0.25, 0.22, 0.16, 0.1, 0.02]), TAU * k / 8)
            ribs.placed(own, (q * math.sin(c), h, q * math.cos(c)), np.column_stack([x, np.cross(n, x), n]))
    # The eye of the vault.
    e = math.radians(84.5)
    h, q = SPRING + (CROWN - SPRING) * math.sin(e), HALL * math.cos(e)
    own = Mesh()
    beveled(own, Point(0, 0).buffer(q + 0.6, 24), -0.3, 0.0, m("lapis", "stars"), 0.02, back=False)
    for i in range(24):
        t = np.linspace(0, 1, 9)
        wave = np.zeros(9) if i % 2 == 0 else 0.1 * np.sin(t * TAU * 1.3)
        ridge(own, 1.2 + (2.3 if i % 2 == 0 else 1.9) * t, wave, 0.2 * (1 - t) + 0.003, 0.0, 0.2 * (1 - t * 0.9), TAU * i / 24)
    boss(own, 0, 0, 0, 1.25, m("gold"), 0.4, 32)
    hoop(own, q + 0.3, 0.35, 0.0, m("gold"), 64)
    ribs.placed(own, (0, h - 0.1, 0), turn(90, 0, 0))
    return shell, ribs


def ground():
    """The floor in rings, which rises outward like a theater, and what the player stands on."""
    seen, solid = Mesh(), Mesh()
    a = np.linspace(0, TAU, 193)

    def lay(profile, mesh, steps=a, kind=m("gold")):
        for (r0, y0), (r1, y1) in zip(profile[:-1], profile[1:]):
            mesh.grid([[(r0 * math.sin(c), y0, r0 * math.cos(c)) for c in steps], [(r1 * math.sin(c), y1, r1 * math.cos(c)) for c in steps]], kind)
    p = [(0.0, 0.45), (1.9, 0.45), (1.9, 0.3), (2.25, 0.3), (2.25, 0.15), (2.6, 0.15), (2.6, 0.0), (13.5, 0.0)]
    r, y = 13.5, 0.0
    for i in range(6):
        p += [(r, y + 0.15), (r + 0.35, y + 0.15)]
        r, y = r + 0.35, y + 0.15
    p.append((22.0, 0.9))
    r = 22.0
    for i in range(6):
        p += [(r, y + 0.15), (r + 0.35, y + 0.15)]
        r, y = r + 0.35, y + 0.15
    p.append((HALL + 3.4, FLOOR))
    p = [(max(q, 0.001), h) for q, h in p]
    lay(p, seen)
    coarse = np.linspace(0, TAU, 97)
    lay([(0.001, 0.45), (1.85, 0.45), (2.75, 0.0), (13.15, 0.0), (15.3, 0.9), (21.65, 0.9), (23.8, FLOOR), (HALL + 3.4, FLOOR)], solid, coarse)
    return seen, solid


def lamp(kind):
    """A lamp about 4 m tall: an eight-sided foot with a sign and a name, a small house with
    somebody in it, and a bowl. Kind 0 is crystal and slender, 1 alabaster and full."""
    made, bowl = Mesh(), Mesh()
    g = m("gold")
    made.lathe([(0.78, 0.0), (0.78, 0.09), (0.70, 0.13), (0.70, 0.2)], (0, 0, 0), m("white"), 8, turned=22.5)
    made.lathe([(0.70, 0.2), (0.62, 0.26), (0.56, 0.36), (0.55, 0.40)], (0, 0, 0), g, 8, turned=22.5)
    made.lathe([(0.55, 0.40), (0.55, 1.12)], (0, 0, 0), m("lapis"), 8, turned=22.5)
    made.lathe([(0.55, 1.12), (0.62, 1.18), (0.68, 1.27), (0.68, 1.33), (0.0001, 1.33)], (0, 0, 0), g, 8, turned=22.5)
    flat = 0.55 * math.cos(math.pi / 8)
    for k in range(8):
        own = Mesh()
        c = math.radians(45 * k)
        half = 0.55 * math.sin(math.pi / 8)
        beveled(own, rect(-half, 0.40, half, 1.12).difference(rect(-half + 0.035, 0.44, half - 0.035, 1.08)), 0, 0.022, g, 0.012, back=False)
        if k > 0:
            beveled(own, foil(0, 0.76, 0.17), 0, 0.03, g, 0.015, back=False)
            boss(own, 0, 0.76, 0.03, 0.05, m("red" if k % 2 else "white"), 0.8, 8)
        made.placed(own, (flat * math.sin(c), 0, flat * math.cos(c)), turn(0, 45 * k, 0))
        a = math.radians(45 * k + 22.5)
        made.lathe([(0.032, 0.38), (0.024, 0.46), (0.024, 1.06), (0.036, 1.14)], (0.55 * math.sin(a), 0, 0.55 * math.cos(a)), g, 6)
    # In front, a tablet that stands out: the sign above, the name below.
    own = Mesh()
    beveled(own, rect(-0.44, 0.30, 0.44, 0.56), 0, 0.10, g, 0.02)
    beveled(own, rect(-0.41, 0.325, 0.41, 0.535), 0.10, 0.106, m("white"), 0.003, back=False)
    own.add(m("dark", "name"), [(-0.40, 0.38, 0.114), (0.40, 0.38, 0.114), (0.40, 0.48, 0.114), (-0.40, 0.48, 0.114)], [(0, 1, 2), (0, 2, 3)], np.tile([0, 0, 1], (4, 1)), [(0, 1), (1, 1), (1, 0), (0, 0)])
    beveled(own, Point(0, 0.86).buffer(0.29, 12), 0, 0.07, g, 0.02)
    disc(own, 0.245, 0.075, m("lapis" if kind == 0 else "red", "sign"), 0, (0, 0.86), steps=32)
    hoop_at(own, 0, 0.86, 0.262, 0.02, 0.07, g, 32)
    made.placed(own, (0, 0, flat))
    # The house: a shell behind, two pairs of shafts and an arch with leaves.
    s = np.linspace(math.radians(200), math.radians(-20), 21)
    low, high = 1.33, 2.62
    made.grid([[(0.47 * math.cos(q), y, -0.47 * math.sin(q) + 0.02) for q in s] for y in (low, high)], m("lapis" if kind == 0 else "red", "stars"), uv=[(0.47 * q * 3, y * 3) for y in (low, high) for q in s])
    made.grid([[(0.50 * math.cos(q), y, -0.50 * math.sin(q) + 0.02) for q in s] for y in (low, high)], m("lapis" if kind == 0 else "red", "stars"), uv=[(0.5 * q * 3 + 1.3, y * 3) for y in (low, high) for q in s], flip=True)
    for q in np.linspace(-20, 200, 9):
        q = math.radians(q)
        made.lathe([(0.036, low), (0.02, low + 0.07), (0.02, high - 0.1), (0.04, high)], (0.51 * math.cos(q), 0, -0.51 * math.sin(q) + 0.02), g, 6)
    for x in (-0.43, 0.43):
        for z in (0.30, 0.40):
            made.lathe([(0.045, low), (0.045, low + 0.05), (0.024, low + 0.1), (0.024, low + 0.62), (0.034, low + 0.64), (0.034, low + 0.68), (0.024, low + 0.7), (0.024, 2.32), (0.05, 2.44), (0.05, 2.48)], (x, 0, z), g, 8)
    own = Mesh()
    front = rect(-0.52, 2.44, 0.52, 2.98).intersection(unary_union([Polygon([(-0.52, 2.44), (0.52, 2.44), (0.52, 2.60), (0, 3.02), (-0.52, 2.60)])]))
    front = front.difference(unary_union([Point(0, 2.44).buffer(0.385, 14), Point(0, 2.70).buffer(0.10, 6)]))
    beveled(own, front, -0.03, 0.045, g, 0.018)
    for i in range(7):
        a = math.pi * i / 6
        boss(own, 0.44 * math.cos(a), 2.45 + 0.44 * math.sin(a), 0.045, 0.026, m("white"), 0.8, 6) if 0.1 < a < 3.05 else None
    for side in (-1, 1):
        for k in range(4):
            leaf_up(own, (side * (0.47 - k * 0.125), 2.64 + k * 0.10, 0.0), (side * 0.3, 0.0), 0.13, 0.05)
    made.placed(own, (0, 0, 0.38))
    # A roof of eight leaves, the stem, and the bowl it carries.
    made.lathe([(0.56, 2.60), (0.58, 2.66), (0.42, 2.74), (0.25, 2.92), (0.13, 3.06)], (0, 0, 0), g, 8, turned=22.5)
    for x, z in ((-0.47, 0.37), (0.47, 0.37), (-0.42, -0.36), (0.42, -0.36)):
        made.lathe([(0.055, 2.6), (0.055, 2.74), (0.07, 2.77), (0.035, 2.84), (0.012, 3.1), (0.03, 3.13), (0.0001, 3.19)], (x, 0, z), g, 6)
    if kind == 0:
        made.lathe([(0.13, 3.04), (0.06, 3.12), (0.05, 3.2), (0.115, 3.27), (0.05, 3.34), (0.042, 3.46), (0.09, 3.53), (0.2, 3.58), (0.22, 3.61)], (0, 0, 0), g, 14)
        rim, y0 = 0.42, 3.58
        bowl.lathe([(0.05, y0 + 0.01), (0.2, y0 + 0.02), (0.33, y0 + 0.1), (0.40, y0 + 0.23), (rim, y0 + 0.36), (rim - 0.015, y0 + 0.37)], (0, 0, 0), m("alabaster"), 24)
        for k in range(8):
            a = math.radians(45 * k)
            path = [(q * math.sin(a), y0 + h, q * math.cos(a)) for q, h in ((0.17, 0.0), (0.29, 0.05), (0.385, 0.16), (0.43, 0.30), (0.47, 0.40), (0.53, 0.44), (0.54, 0.39))]
            made.tube(path, [0.02, 0.02, 0.018, 0.016, 0.014, 0.012, 0.008], g, 6)
    else:
        made.lathe([(0.13, 3.04), (0.07, 3.1), (0.06, 3.16), (0.16, 3.24), (0.16, 3.30), (0.07, 3.37), (0.12, 3.44), (0.26, 3.5), (0.28, 3.54)], (0, 0, 0), g, 14)
        rim, y0 = 0.47, 3.5
        a = np.linspace(0, TAU, 73)
        rows = []
        for q, h in ((0.05, 0.02), (0.24, 0.03), (0.40, 0.12), (0.47, 0.25), (0.49, 0.36), (0.53, 0.42)): # Lobed like a flower.
            rows.append([(q * (1 + 0.07 * abs(math.cos(4 * c)) * (h > 0.05)) * math.sin(c), y0 + h, q * (1 + 0.07 * abs(math.cos(4 * c)) * (h > 0.05)) * math.cos(c)) for c in a])
        bowl.grid(rows, m("alabaster"), flip=True)
        for k in range(8):
            c = math.radians(45 * k + 22.5)
            leaf_up(made, (0.17 * math.sin(c), y0 - 0.02, 0.17 * math.cos(c)), (math.sin(c), math.cos(c)), 0.32, 0.12)
    own = Mesh()
    hoop(own, rim + (0.0 if kind == 0 else 0.055), 0.022, 0, g, 40)
    made.placed(own, (0, y0 + (0.355 if kind == 0 else 0.41), 0), turn(-90, 0, 0))
    return made, bowl


def small_things():
    """What can be found: a planetary, a bell, a basin, a dial for the sun, a desk with a book, and the taper."""
    made = {}
    g = m("gold")

    def table(r, high, field="lapis"):
        t = Mesh()
        t.lathe([(r * 0.8, 0), (r * 0.8, 0.06), (r * 0.55, 0.14), (r * 0.2, 0.24), (r * 0.15, 0.34), (r * 0.26, 0.42), (r * 0.26, 0.48), (r * 0.13, 0.56), (r * 0.12, high - 0.3), (r * 0.25, high - 0.2), (r * 0.6, high - 0.11), (r * 0.95, high - 0.07), (r, high - 0.05), (r, high), (r * 0.93, high + 0.01)], (0, 0, 0), g, 32)
        t.lathe([(r * 0.93, high + 0.01), (0.0001, high + 0.01)], (0, 0, 0), m(field), 40)
        for k in range(8):
            a = TAU * k / 8
            leaf_up(t, (r * 0.13 * math.sin(a), high - 0.62, r * 0.13 * math.cos(a)), (math.sin(a), math.cos(a)), 0.4, 0.09)
        return t
    t = table(0.75, 1.0)
    for r in (0.22, 0.34, 0.46, 0.58, 0.68):
        own = Mesh()
        hoop(own, r, 0.006, 0, g, 64)
        t.placed(own, (0, 1.012, 0), turn(-90, 0, 0))
    t.lathe([(0.05, 1.0), (0.03, 1.05), (0.022, 1.3)], (0, 0, 0), g, 12)
    t.ball(0.105, (0, 1.38, 0), g, 24)
    made["planetary"] = t
    for i, (r, size, mat) in enumerate(((0.22, 0.026, "silver"), (0.34, 0.036, "white"), (0.46, 0.04, "lapis"), (0.58, 0.034, "red"), (0.68, 0.06, "alabaster"))):
        arm = Mesh()
        y = 1.06 + 0.045 * (4 - i)
        arm.tube([(0, y, 0), (r, y, 0)], 0.007, g, 6)
        arm.tube([(r, y, 0), (r, 1.38, 0)], 0.006, g, 6)
        arm.lathe([(0.03, y - 0.014), (0.03, y + 0.014)], (0, 0, 0), g, 12)
        arm.ball(size, (r, 1.38 + size * 0.6, 0), m(mat), 18)
        if i == 4: # Its ring.
            own = Mesh()
            hoop(own, size * 1.65, 0.007, 0, g, 32, 0.004)
            arm.placed(own, (r, 1.38 + size * 0.6, 0), turn(-70, 0, 0))
        if i == 2:
            arm.ball(0.012, (r + 0.075, 1.40, 0), m("silver"), 10)
        made[f"planet_{i}"] = arm
    # A sphere of rings on a foot: the sky as an astronomer builds it.
    foot = Mesh()
    foot.lathe([(1.0, 0), (1.0, 0.16), (0.9, 0.24), (0.9, 0.3)], (0, 0, 0), m("white"), 8, turned=22.5)
    foot.lathe([(0.82, 0.3), (0.76, 0.42), (0.7, 0.5), (0.7, 1.1), (0.8, 1.2), (0.86, 1.32), (0.0001, 1.32)], (0, 0, 0), m("lapis"), 8, turned=22.5)
    for y, q in ((0.31, 0.83), (0.5, 0.72), (1.12, 0.74), (1.3, 0.88)):
        foot.sweep([(q * math.sin(c), y, q * math.cos(c)) for c in (np.arange(8) + 0.5) * TAU / 8], [(-0.03, -0.03), (0.03, -0.03), (0.03, 0.03), (-0.03, 0.03)], g, closed=True)
    for k in range(8):
        own = Mesh()
        beveled(own, foil(0, 0.8, 0.22), 0, 0.03, g, 0.012, back=False)
        boss(own, 0, 0.8, 0.03, 0.07, m("red" if k % 2 else "white"), 0.8, 10)
        c = TAU * k / 8
        foot.placed(own, (0.7 * math.cos(math.pi / 8) * math.sin(c), 0, 0.7 * math.cos(math.pi / 8) * math.cos(c)), turn(0, 45 * k, 0))
    foot.lathe([(0.5, 1.32), (0.42, 1.42), (0.2, 1.52), (0.14, 1.62), (0.24, 1.74), (0.14, 1.86), (0.11, 2.0), (0.16, 2.06), (0.2, 2.12)], (0, 0, 0), g, 20)
    for k in range(8):
        c = TAU * k / 8
        leaf_up(foot, (0.16 * math.sin(c), 1.5, 0.16 * math.cos(c)), (math.sin(c), math.cos(c)), 0.42, 0.16)
    # The cradle: a half ring that holds the sphere at its middle.
    foot.tube([(1.62 * math.cos(b), 3.72 + 1.62 * math.sin(b), 0) for b in np.linspace(math.pi, TAU, 33)], 0.06, g, 8)
    foot.tube([(1.62 * math.sin(c), 3.72, 1.62 * math.cos(c)) for c in np.linspace(0, TAU, 65)], 0.045, g, 8, caps=False)
    made["sphere_foot"] = foot
    sphere = Mesh()

    def loop_(q, w, h, basis, at=(0, 0, 0), kind=g):
        own = Mesh()
        c = np.linspace(0, TAU, 73)
        for u0, v0, u1, v1 in ((q - h, w, q + h, w), (q + h, w, q + h, -w), (q + h, -w, q - h, -w), (q - h, -w, q - h, w)):
            own.grid([[(u0 * math.cos(b), u0 * math.sin(b), v0) for b in c], [(u1 * math.cos(b), u1 * math.sin(b), v1) for b in c]], kind)
        sphere.placed(own, at, basis)
    for k in range(3):
        loop_(1.42, 0.04, 0.03, turn(0, 60 * k, 0))
    loop_(1.46, 0.05, 0.03, turn(90, 0, 0))
    for h in (0.6, -0.6):
        loop_(math.sqrt(1.42 ** 2 - h * h), 0.028, 0.028, turn(90, 0, 0), (0, h, 0))
    loop_(1.5, 0.13, 0.012, turn(90, 0, 0) @ turn(23.5, 0, 0), kind=m("lapis")) # The oblique circle, which conveys the planets.
    for w in (0.13, -0.13):
        b = turn(90, 0, 0) @ turn(23.5, 0, 0)
        loop_(1.5, 0.022, 0.022, b, b @ np.array([0, 0, w]))
    sphere.tube([(0, -1.6, 0), (0, 1.6, 0)], 0.03, g, 8)
    sphere.ball(0.26, (0, 0, 0), g, 24)
    for k in range(16):
        own = Mesh()
        ridge(own, np.linspace(0.24, 0.5 if k % 2 else 0.62, 5), np.zeros(5), np.array([0.06, 0.05, 0.035, 0.02, 0.002]), 0.0, np.array([0.03, 0.025, 0.02, 0.01, 0.002]), TAU * k / 16)
        sphere.placed(own)
        sphere.placed(own, basis=np.diag([1, -1, -1.0]))
    for k in range(12):
        c = TAU * k / 12
        at = turn(90, 0, 0) @ turn(23.5, 0, 0) @ np.array([1.53 * math.cos(c), 1.53 * math.sin(c), 0])
        sphere.ball(0.06, at, m("white" if k % 3 else "red"), 8)
    made["sphere"] = sphere
    frame = Mesh()
    for side in (-1, 1):
        frame.lathe([(0.2, 0), (0.2, 0.08), (0.12, 0.14), (0.09, 0.3), (0.12, 0.36), (0.07, 0.44), (0.065, 2.0), (0.1, 2.06), (0.1, 2.14), (0.065, 2.2), (0.06, 2.55)], (side * 0.85, 0, 0), g, 14)
    arc = [(0.85 * math.cos(b), 2.55 + 0.6 * math.sin(b), 0) for b in np.linspace(0, math.pi, 25)]
    frame.tube(arc, 0.06, g, 10)
    for b in np.linspace(0.2, math.pi - 0.2, 9):
        x, y = 0.85 * math.cos(b), 2.55 + 0.6 * math.sin(b)
        own = Mesh()
        beveled(own, petal(0, 0.32, 0.14), -0.015, 0.015, g, 0.01)
        frame.placed(own, (x, y, 0), turn(0, 0, math.degrees(b)))
    made["bell_frame"] = frame
    bell = Mesh()
    bell.lathe([(0.36, -0.85), (0.385, -0.8), (0.34, -0.68), (0.27, -0.5), (0.225, -0.3), (0.2, -0.17), (0.14, -0.08), (0.06, -0.04), (0.05, 0.03), (0.0001, 0.05)], (0, 0, 0), g, 40)
    bell.lathe([(0.0001, -0.1), (0.13, -0.12), (0.18, -0.2), (0.21, -0.5), (0.3, -0.72), (0.36, -0.85)][::-1], (0, 0, 0), m("dark"), 40)
    for y, r in ((-0.74, 0.368), (-0.56, 0.29), (-0.2, 0.208)):
        own = Mesh()
        hoop(own, r, 0.012, 0, g, 40)
        bell.placed(own, (0, y, 0), turn(-90, 0, 0))
    bell.tube([(0, -0.1, 0), (0, -0.78, 0)], [0.015, 0.015], m("dark"), 6)
    bell.ball(0.06, (0, -0.82, 0), m("dark"), 12)
    made["bell"] = bell
    basin = Mesh()
    basin.lathe([(0.62, 0), (0.62, 0.08), (0.42, 0.16), (0.16, 0.3), (0.14, 0.42), (0.24, 0.5), (0.14, 0.58), (0.2, 0.64), (0.55, 0.72), (0.85, 0.86), (0.94, 0.98), (0.96, 1.0), (0.9, 1.02), (0.86, 0.99), (0.8, 0.9), (0.5, 0.79), (0.0001, 0.76)], (0, 0, 0), m("white"), 56)
    for y, r in ((1.0, 0.945), (0.5, 0.235), (0.08, 0.62)):
        own = Mesh()
        hoop(own, r, 0.018, 0, g, 56)
        basin.placed(own, (0, y, 0), turn(-90, 0, 0))
    for k in range(16):
        a = TAU * k / 16
        leaf_up(basin, (0.3 * math.sin(a), 0.65, 0.3 * math.cos(a)), (math.sin(a), math.cos(a)), 0.2, 0.1)
    made["basin"] = basin
    water = Mesh()
    water.lathe([(0.835, 0.95), (0.0001, 0.95)], (0, 0, 0), m("lapis"), 56)
    made["water"] = water
    t = table(0.6, 0.98, "white")
    made["sundial"] = t
    gnomon = Mesh()
    beveled(gnomon, Polygon([(-0.18, 0.99), (0.3, 0.99), (0.3, 1.02), (0.26, 1.36), (0.22, 1.36)]).difference(Polygon([(0.08, 1.02), (0.25, 1.02), (0.22, 1.24)])), -0.008, 0.008, g, 0.004)
    made["gnomon"] = gnomon
    desk = Mesh()
    desk.lathe([(0.42, 0), (0.42, 0.07), (0.3, 0.14), (0.09, 0.26), (0.07, 0.36), (0.14, 0.44), (0.07, 0.52), (0.06, 0.92), (0.13, 0.98), (0.05, 1.05)], (0, 0, 0), g, 20)
    own = Mesh()
    beveled(own, rect(-0.42, -0.3, 0.42, 0.3), -0.03, 0.02, g, 0.012)
    beveled(own, rect(-0.39, -0.26, 0.39, 0.27), 0.02, 0.024, m("lapis"), 0.002, back=False)
    own.box((0.84, 0.03, 0.05), (0, -0.285, 0.035), g)
    desk.placed(own, (0, 1.12, 0.02), turn(-52, 0, 0))
    made["desk"] = desk
    book = Mesh()
    beveled(book, rect(-0.362, -0.243, 0.362, 0.243), 0.0, 0.016, m("red"), 0.005)
    for x in (-0.352, 0.352): # Brass at the corners of its cover.
        for y in (-0.233, 0.233):
            boss(book, x, y, 0.016, 0.009, g, 0.8, 10)
    pages = Mesh()
    for side in (-1, 1):
        t = np.linspace(0, 1, 25) ** 1.4 # A leaf rises from the fold and falls slowly toward its edge.
        z = 0.022 + 0.043 * (1 - np.exp(-t / 0.11)) * (1 - 0.42 * t ** 1.5)
        x = side * 0.345 * t
        far = np.concatenate([[0], np.cumsum(np.hypot(np.diff(x), np.diff(z)))])
        u = 0.5 + side * 0.5 * far / far[-1] # Laid along the bend, so that no letter is stretched.
        high = 0.2285
        pages.grid([[(a, v, h) for a, h in zip(x, z)] for v in (-high, high)], m("alabaster"), uv=[(a, w) for w in (1, 0) for a in u], flip=side > 0)
        # The leaves below it, each a little shorter.
        for k in range(5):
            top, low = (1 - k / 5) - 0.02, 1 - (k + 1) / 5
            for v in (-high, high):
                v = v * (1 - 0.004 * k)
                level = lambda q: 0.016 + (z - 0.016) * q
                book.grid([[(a, v, h) for a, h in zip(x, level(top))], [(a, v, h) for a, h in zip(x, level(low))]], m("white"), flip=(v < 0) == (side > 0))
            e = x[-1] * (1 - 0.003 * k)
            a, b = 0.016 + (z[-1] - 0.016) * top, 0.016 + (z[-1] - 0.016) * low
            book.grid([[(e, -high, a), (e, high, a)], [(e, -high, b), (e, high, b)]], m("white"), flip=side < 0)
    # A red ribbon lies in the fold and hangs over the lip.
    way = np.array([(0.226, 0.03), (0.1, 0.034), (-0.1, 0.034), (-0.222, 0.032), (-0.236, 0.034), (-0.262, 0.066), (-0.30, 0.064), (-0.318, 0.05), (-0.325, 0.0), (-0.33, -0.05)])
    book.grid([[(0.0042 * s + 0.012 * max(0, k - 3) / 6, y, h) for s in (-1, 1)] for k, (y, h) in enumerate(way)], m("red"), flip=False)
    made["pages"] = Mesh().placed(pages, (0, 1.12, 0.02), turn(-52, 0, 0))
    made["book"] = Mesh().placed(book, (0, 1.12, 0.02), turn(-52, 0, 0))
    held = Mesh()
    held.lathe([(0.011, -0.17), (0.0125, -0.1), (0.0125, 0.25), (0.008, 0.262), (0.0001, 0.262)], (0, 0, 0), m("alabaster"), 12)
    held.lathe([(0.0135, -0.10), (0.02, -0.09), (0.0135, -0.08)], (0, 0, 0), g, 12)
    held.lathe([(0.015, -0.012), (0.05, 0.004), (0.054, 0.012), (0.012, 0.0)], (0, 0, 0), g, 18, sharp=20)
    made["taper"] = held
    socle = Mesh() # The statue grows out of it, so that her hem ends in one clean line.
    socle.lathe([(0.84, 0), (0.84, 0.022), (0.80, 0.030), (0.80, 0.052), (0.765, 0.060), (0.0001, 0.060)], (0, 0, 0), m("white"), 72, sharp=30)
    for r, y in ((0.822, 0.026), (0.745, 0.060)):
        own = Mesh()
        hoop(own, r, 0.010, 0, g, 72)
        socle.placed(own, (0, y, 0), turn(-90, 0, 0))
    made["socle"] = socle
    return made


def face():
    """The sun's face, from the MakeHuman head that the figures use too (CC0). uv holds how far each point
    moves when its eyes are shut."""
    import urllib.request
    from body import BASE, CACHE, SITE, Body, triangles
    body = Body(sex="female", old=0.0, weight=0.35, height=1.7)
    points = body.rest
    shut = np.zeros_like(BASE)
    for side in ("left", "right"):
        path = CACHE / f"eye-{side}-closure.target"
        if not path.exists():
            path.write_bytes(urllib.request.urlopen(SITE + f"targets/expression/units/caucasian/eye-{side}-closure.target", timeout=60).read())
        for line in path.read_text().splitlines():
            if line.strip() and not line.startswith("#"):
                i, *d = line.split()
                shut[int(i)] += [float(q) for q in d]
    scale = 1.7 / np.ptp(BASE[np.unique(np.ravel(triangles("body"))), 1])
    shut *= scale
    out = Mesh()
    ys = points[np.unique(triangles("body")), 1]
    top = ys.max()
    front = points[np.unique(triangles("body"))]
    front = front[front[:, 1] > top - 0.25]
    nose = front[front[:, 2].argmax()]
    middle = np.array([0, nose[1] + 0.022, 0])
    k = 2.45 / 0.115
    for group, material in ((("body",), m("gold", "rays")), (("helper-l-eye", "helper-r-eye"), m("white"))):
        t = triangles(*group)
        p = points - middle
        keep = (np.hypot(p[t, 0] / 0.086, p[t, 1] / 0.115).max(1) < 1.03) & (p[t, 2].min(1) > nose[2] - 0.098)
        t = t[keep]
        used, back = np.unique(t, return_inverse=True)
        t = back.reshape(-1, 3)
        q, d = p[used].copy(), shut[used] * k
        # Rounder than a head, and laid flat toward its edge, so that it grows out of the disc.
        q[:, 0] *= 1.48
        deep = (q[:, 2] - (nose[2] - 0.075)) * k * 0.62
        edge = np.clip((np.hypot(q[:, 0] / 1.25, q[:, 1]) / 0.115 - 0.7) / 0.3, 0, 1)
        flat = np.column_stack([q[:, 0] * k * 0.93, q[:, 1] * k * 0.93, 0.62 + np.maximum(deep, 0) * (1 - edge ** 2)])
        d[:, 0] *= 1.4
        if material.startswith("white"):
            flat[:, 2] -= 0.02
        own = Mesh()
        # Finer, so that the light runs softly over it.
        own.add(material, flat, t, uv=np.column_stack([d[:, 1], d[:, 2] * 0.62]))
        out.placed(own)
    return out


def meshing(a, b, turn_a, n_a, n_b, inner=False):
    """How far wheel b must be turned to mesh with wheel a. Both turn about +z, seen from the front."""
    way = math.atan2(b[1] - a[1], b[0] - a[0])
    u = n_a * (turn_a - way) / TAU
    if inner: # b is a ring round a.
        return way + TAU / n_b * (u + 0.5)
    return way + math.pi + TAU / n_b * (0.5 - u)


def trains():
    """Where the wheels stand: [kind, x, y, z, scale, turn at the start, speed]. Speeds count turns of the great dial."""
    r = lambda n: n * PITCH / TAU
    wall = []
    x, y, z = DIAL
    for side in (1, -1):
        last, n0, t0, s0 = (0.0, 0.0), 90, 0.0, 1.0
        for n, way in ((24, 22 if side > 0 else 27), (30, -84 if side > 0 else -88), (12, -100 if side > 0 else -128)):
            a = math.radians(way if side > 0 else 180 - way)
            d = r(n0) + r(n)
            at = (last[0] + d * math.cos(a), last[1] + d * math.sin(a))
            t = meshing(last, at, t0, n0, n)
            s = -s0 * n0 / n
            wall.append([f"wheel_{n}", x + at[0] * DIAL_SCALE, y + at[1] * DIAL_SCALE, z - 0.15, DIAL_SCALE, t, s])
            last, n0, t0, s0 = at, n, t, s
    # In the bays, three wheels behind one another at a smaller scale, and one before them.
    alcove = []
    for mirror in (1, -1):
        rows = []
        k = 0.62
        first, n0, t0, s0 = (-1.15, 3.1), 30, 0.0, 1.6
        rows.append(["wheel_30", first[0], first[1], -1.35, k, t0, s0])
        last = first
        for n, way in ((18, 52), (12, 100), (24, 118)):
            a = math.radians(way)
            d = (r(n0) + r(n)) * k
            at = (last[0] + d * math.cos(a), last[1] + d * math.sin(a))
            t = meshing(last, at, t0, n0, n)
            s = -s0 * n0 / n
            rows.append([f"wheel_{n}", at[0], at[1], -1.35, k, t, s])
            last, n0, t0, s0 = at, n, t, s
        # On the first one's axle a pinion drives a great wheel at the back.
        rows.append(["wheel_36", 1.0, 4.6, -3.4, 0.78, 0.1, -0.5])
        a = math.radians(208)
        d = (r(36) + r(18)) * 0.78
        at = (1.0 + d * math.cos(a), 4.6 + d * math.sin(a))
        rows.append(["wheel_18", at[0], at[1], -3.4, 0.78, meshing((1.0, 4.6), at, 0.1, 36, 18), 1.0])
        if mirror < 0: # Mirrored, a turn runs the other way. Teeth are alike on both sides of their middle.
            rows = [[q[0], -q[1], *q[2:5], math.pi - q[5], -q[6]] for q in rows]
        alcove.append(rows)
    # The crown under the vault, seen from below: a ring, idlers, and a ring with its teeth inside.
    crown = []
    n1, n2, n3 = 84, 24, 132
    crown.append(["ring_84", 0, 0, 0, 1.0, 0.0, -1.0])
    turn_out = None
    for i in range(6):
        a = TAU * i / 6 + TAU / 12
        at = ((r(n1) + r(n2)) * math.cos(a), (r(n1) + r(n2)) * math.sin(a))
        t = meshing((0, 0), at, 0.0, n1, n2)
        crown.append(["wheel_24", at[0], at[1], 0, 1.0, t, n1 / n2])
        if turn_out is None:
            turn_out = meshing(at, (0, 0), t, n2, n3)
            # For a ring round it the tooth and the gap sit on the same side as the wheel.
            u = n2 * (t - a) / TAU
            turn_out = a + TAU / n3 * (u + 0.5)
    crown.append(["ring_132", 0, 0, 0, 1.0, turn_out, n1 / n3])
    # What turns the door.
    pin = []
    n = 38
    for side in (1, -1):
        d = r(n) + r(12)
        a = math.radians(20 if side > 0 else 160)
        at = (d * math.cos(a), d * math.sin(a))
        pin.append(["wheel_12", DOOR[0] + at[0], DOOR[1] + at[1], DOOR[2] - 0.05, 1.0, meshing((0, 0), at, 0.0, n, 12), -n / 12])
    return {"wall": wall, "alcove": alcove, "crown": crown, "door": pin}


REACHES = ((0.06, 0.16), (0.2, 0.2), (0.6, 0.24), (1.8, 0.24))


def shade(mesh, size=1.0, also=None):
    """Points' openness for a whole thing. `size` is how large its hollows are."""
    from scipy.spatial import cKDTree
    rows, starts = [], 0
    points, ways = [], []
    for ps in mesh.parts.values():
        for p, n, uv, t in ps:
            points.append(p)
            ways.append(n)
    dice = np.random.default_rng(3)
    corners = []
    for ps in mesh.parts.values():
        for p, n, uv, t in ps:
            corners.append(p[t])
    corners = np.concatenate(corners)
    area = np.linalg.norm(np.cross(corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0]), axis=1)
    count = 260000
    pick = dice.choice(len(corners), count, p=area / area.sum())
    u, v = dice.random((2, count))
    flip = u + v > 1
    u[flip], v[flip] = 1 - u[flip], 1 - v[flip]
    c = corners[pick]
    cloud = c[:, 0] + (c[:, 1] - c[:, 0]) * u[:, None] + (c[:, 2] - c[:, 0]) * v[:, None]
    gap = math.sqrt(area.sum() / count)
    tree = cKDTree(cloud)
    tones = []
    for p, n in zip(points, ways):
        tone = np.ones(len(p))
        for reach, amount in REACHES:
            reach = reach * size
            if reach < gap * 1.6:
                continue
            far = tree.query(p + n * reach, distance_upper_bound=reach * 1.01)[0]
            tone -= amount * np.clip(1 - np.where(np.isfinite(far), far, reach) / reach, 0, 1) * 1.5
        tones.append(np.clip(tone, 0.12, 1))
    return tones


def write(path, nodes, size=None):
    data, views, accessors, meshes = bytearray(), [], [], []

    def put(a, kind, target, component, normalized=False):
        views.append({"buffer": 0, "byteOffset": len(data), "byteLength": a.nbytes, "target": target})
        data.extend(a.tobytes() + b"\0" * (-a.nbytes % 4))
        accessors.append({"bufferView": len(views) - 1, "componentType": component, "count": len(a), "type": kind, **({"normalized": True} if normalized else {})})
        if kind == "VEC3":
            accessors[-1].update(min=a.min(0).tolist(), max=a.max(0).tolist())
        return len(accessors) - 1
    for id, mesh in nodes.items():
        bare = id in ("solid", "ground", "vault", "water")
        tones = iter(shade(mesh, (size or {}).get(id, 1.0)) if not bare else [])
        rows, tris, start = [], [], 0
        for kind, ps in mesh.parts.items():
            material, ornament = kind.split(":")
            for p, n, uv, t in ps:
                tone = np.ones(len(p)) if bare else next(tones)
                rows.append(np.column_stack([p, n, uv, tone, np.full(len(p), (MATERIALS[material] + 0.5) / 8), np.full(len(p), (ORNAMENTS[ornament] + 0.5) / 8), np.ones(len(p))]))
                tris.append(t + start)
                start += len(p)
        rows = np.vstack(rows).astype("<f4").round(5)
        rows[:, 8] = rows[:, 8].round(2)
        rows, back = np.unique(rows, axis=0, return_inverse=True)
        t = back.reshape(-1)[np.vstack(tris)]
        t = t[(t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 0] != t[:, 2])]
        attributes = {"POSITION": put(rows[:, :3].copy(), "VEC3", 34962, 5126)}
        if id != "solid":
            attributes.update(NORMAL=put(rows[:, 3:6].copy(), "VEC3", 34962, 5126), TEXCOORD_0=put(rows[:, 6:8].copy(), "VEC2", 34962, 5126),
                              COLOR_0=put(np.round(np.clip(rows[:, 8:], 0, 1) * 65535).astype("<u2"), "VEC4", 34962, 5123, True))
        meshes.append({"name": id, "primitives": [{"attributes": attributes, "indices": put(t.astype("<u4").reshape(-1), "SCALAR", 34963, 5125), "material": 0}]})
        print(f"{id}: {len(t)}", end="  ")
    head = {"asset": {"version": "2.0", "generator": "skyrise"}, "scene": 0, "scenes": [{"nodes": list(range(len(meshes)))}], "nodes": [{"name": q["name"], "mesh": i} for i, q in enumerate(meshes)],
            "meshes": meshes, "materials": [{"name": "gold"}], "bufferViews": views, "accessors": accessors, "buffers": [{"byteLength": len(data)}]}
    text = json.dumps(head, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    path.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(data)) + struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(data), b"BIN\0") + bytes(data))
    print(f"\n{path.name}: {path.stat().st_size // 1024} KB")


if __name__ == "__main__":
    shell, ribs = vault()
    floor_, solid = ground()
    crystal, crystal_bowl = lamp(0)
    white, white_bowl = lamp(1)
    nodes = {"solid": solid, "ground": floor_, "vault": shell, "ribs": ribs, "bay_niche": bay("niche"), "bay_works": bay("works"), "bay_porch": bay("porch"), "door": door(), "case": case(), **dial(), "face": face(),
             "wheel_12": wheel(12, 6, "leaf"), "wheel_18": wheel(18, 6, "leaf"), "wheel_24": wheel(24, 8, "rose"), "wheel_30": wheel(30, 10, "leaf"), "wheel_36": wheel(36, 12, "ray"),
             "ring_84": annulus_wheel(84, 1.7), "ring_132": annulus_wheel(132, 1.3, inside=True, crest=True, studs=36),
             "lamp_a": crystal, "bowl_a": crystal_bowl, "lamp_b": white, "bowl_b": white_bowl, **small_things()}
    fine = {id: 0.12 for id in nodes if id.startswith(("planet", "bell", "basin", "sundial", "gnomon", "sphere", "desk", "book", "pages", "socle", "taper"))}
    write(ROOT / "art/models/finale_rock/d90_clock.glb", nodes, {**fine, "lamp_a": 0.2, "lamp_b": 0.2, "bowl_a": 0.2, "bowl_b": 0.2})
    (ROOT / "data/finale/d90.json").write_text(json.dumps(trains(), indent="\t") + "\n")
