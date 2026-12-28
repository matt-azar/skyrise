#!/usr/bin/env python3
"""Builds B17 of the new Inferno, offices of about 1931 whose gold is only a skin, in art/models/inferno_b17/.

  python3 tools/inferno/b17_models.py [halls things sheets] [--look]

halls.glb    paneling, partitions, columns and the coffered ceilings, in the level's own coordinates
things.glb   desk, drawer, chair, lamp, telephone, papers, a door's leaf, a standing lamp and the board table
sheets.glb   gilding that hangs from the ceiling and lies on the floor, in the level's own coordinates
tools/inferno/b17_plan.py says where things stand and tools/inferno/b17_art.py where the gilding is gone.
"""
import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from parts import *
import numpy as np
from PIL import Image
import b17_plan as plan

WOOD, GILT, WHOLE, LEAD, MARBLE, GLASS = "inferno_b17_walnut", "inferno_b17_gilt", "inferno_b17_gilt_whole", "inferno_b17_lead", "marble_black", "inferno_b17_glass"
GLOW = "#ffeabf r0.5 m0 g2.4"
OUT = "art/models/inferno_b17/"
HIGH, SOFFIT = plan.HIGH, plan.SOFFIT
box, lathe, tube, cut_out = kit.box, kit.lathe, kit.tube, kit.cut_out


def fan(r0, r1, count, thick, finish, spread=180, start=0, center=(0, 0), z=0.0, gap=.3):
    """Rays that widen outward, in the x, y plane, with ridges."""
    dots, faces = [], []
    for i in range(count):
        a = math.radians(start + spread * (i + .5) / count)
        half = math.radians(spread / count / 2 * (1 - gap))
        n = len(dots)
        at = lambda r, b, d: (center[0] + r * math.cos(b), center[1] + r * math.sin(b), z + d)
        dots += [at(r0, a - half, 0), at(r1, a - half, 0), at(r1 * 1.04, a, 0), at(r1, a + half, 0), at(r0, a + half, 0), at(r0, a, thick), at(r1 * .97, a, thick)]
        faces += [[n, n + 1, n + 6, n + 5], [n + 5, n + 6, n + 3, n + 4], [n + 1, n + 2, n + 6], [n + 2, n + 3, n + 6], [n, n + 5, n + 4]]
    return mesh(dots, faces, finish)


# --- Walls

def pilaster():
    """Fluted, with its back at z 0. All of it is gilded but the foot."""
    return [soup([(-.23, 0, 0, .23, .30, .17)], MARBLE), soup([(-.215, .30, 0, .215, .36, .155, .01), (-.20, .36, 0, .20, 3.30, .10), *[(x - .021, .50, .10, x + .021, 3.05, .135, .010) for x in (-.15, -.09, -.03, .03, .09, .15)]], GILT),
            soup([(-.22, 3.30, 0, .22, 3.36, .15, .01), (-.235, 3.42, 0, .235, 3.50, .18, .012), (-.25, 3.56, 0, .25, 3.72, .21, .012), (-.21, 3.36, 0, .21, 3.42, .12), (-.22, 3.50, 0, .22, 3.56, .14)], GILT), fan(.04, .17, 7, .02, GILT, center=(0, 3.10), z=.135)]


CORNICE = [(0, 3.70), (.09, 3.70), (.12, 3.76), (.20, 3.78), (.30, 3.83), (.34, 3.83), (.34, 3.97), (.30, 3.97), (.30, 3.88), (0, 3.88)]
SMALL = [(0, 4.42), (.05, 4.42), (.10, 4.50), (.18, 4.53), (.18, HIGH - .004), (0, HIGH - .004)]


def bay(wide, kind="door"):
    """A stretch of wall between the middles of two pilasters. `kind`: door (with lead behind it), real (with an opening) or frame."""
    i = wide / 2 - .19
    parts = []
    if kind == "frame": # Where a portrait would hang.
        parts += [soup([(-i, 0, 0, i, .26, .07)], MARBLE), soup([(-i, .26, 0, i, 3.70, .02), (-i + .06, .36, .02, i - .06, .86, .045, .012)], WOOD), soup([(-i, .94, .02, i, .99, .055, .008)], GILT)]
        a, y0, y1 = min(i - .16, .72), 1.16, 3.16
        parts += [soup([(-a, y0, .02, a, y1, .035)], LEAD)]
        for step, w, z in ((0, .10, .09), (.10, .05, .065)):
            parts.append(soup([(-a + step, y0 + step, .02, a - step, y0 + step + w, z, .012), (-a + step, y1 - step - w, .02, a - step, y1 - step, z, .012), (-a + step, y0 + step, .02, -a + step + w, y1 - step, z, .012), (a - step - w, y0 + step, .02, a - step, y1 - step, z, .012)], GILT))
        parts.append(fan(.05, .20, 9, .02, GILT, center=(0, y1 + .02), z=.03))
        return parts
    if kind == "door":
        parts.append(soup([(-.52, 0, 0, .52, 2.24, .03)], LEAD))
    # The case, in three steps, and a stepped head with a fan over it.
    for side in (-1, 1):
        low, high = sorted((side * .478, side * .60))
        parts.append(soup([(low, .22, 0, high, 2.17, .15, .008)], GILT))
        low, high = sorted((side * .60, side * .69))
        parts.append(soup([(low, .22, 0, high, 2.27, .115, .008)], GILT))
        low, high = sorted((side * .470, side * .71))
        parts.append(soup([(low, 0, 0, high, .22, .17)], MARBLE))
        low, high = sorted((side * .71, side * i))
        a, b_ = low + .04, high - .04
        parts += [soup([(low, 0, 0, high, .26, .07)], MARBLE), soup([(low, .26, 0, high, 3.70, .02), (a, .36, .02, b_, .90, .045, .012), (a, 1.02, .02, b_, 3.26, .045, .012), (a, 3.36, .02, b_, 3.62, .045, .012)], WOOD), soup([(low, .94, .02, high, .975, .055, .006)], GILT)]
    parts += [soup([(-.60, 2.17, 0, .60, 2.27, .15, .008), (-.72, 2.27, 0, .72, 2.35, .185, .01), (-.66, 2.35, 0, .66, 2.42, .15, .01), (-.76, 2.42, 0, .76, 2.48, .22, .012)], GILT),
              soup([(-.71, 2.48, 0, .71, 3.70, .02), (-.67, 3.36, .02, .67, 3.62, .045, .012)], WOOD), fan(.10, .56, 13, .035, GILT, center=(0, 2.50), z=.02), move(lathe([(.09, 0), (.08, .03), (.04, .05), (0, .055)], GILT, sides=16), (0, 2.52, .02), turn=(90, 0, 0))[0],
              soup([(-.60, 3.42 + .05 * k, .045, .60, 3.435 + .05 * k, .055) for k in range(3)], GILT)]
    return parts


def cove(long, breaks=0):
    """The ledge that hides the lamps, the gilded wall over it and a small cornice at the ceiling."""
    return [beam(CORNICE, long, GILT), soup([(-long / 2, 3.88, 0, long / 2, 4.42, .015)], GILT), beam(SMALL, long, GILT), soup([(-long / 2 + .02, 3.884, .06, long / 2 - .02, 3.905, .26)], GLOW)]


def row(line, at, yaw, kinds=None, ends=(1, 1)):
    a, b_, count = line
    wide = (b_ - a) / count
    parts, made = [], {}
    for k in range(count):
        kind = kinds(k) if kinds else "door"
        if kind not in made:
            made[kind] = bay(wide, kind)
        parts += copy(made[kind], at(a + wide * (k + .5)), yaw)
    whole = pilaster()
    for k in range(count + 1):
        if (k > 0 or ends[0]) and (k < count or ends[1]):
            parts += copy(whole, at(a + wide * k), yaw)
    for things in (whole, *made.values()):
        for thing in things:
            bpy.data.objects.remove(thing)
    return parts + move(cove(b_ - a), at((a + b_) / 2), yaw)


# --- Partitions

def partition(run):
    """Walnut below, reeded glass above, and a trough of lamps along the top that lights the ceiling."""
    x0, z0, x1, z1 = run
    long = math.hypot(x1 - x0, z1 - z0)
    h, top = long / 2, plan.TOP
    count = max(1, round((long - .2) / 1.05))
    step = (long - .2) / count
    parts = [soup([(-h, 0, -.075, h, .14, .075)], MARBLE)]
    wood, gold, glass = [(-h, .14, -.045, h, plan.SILL - .05, .045), (-h, plan.HEAD, -.06, h, top - .10, .06)], [], []
    for side in (-1, 1):
        for k in range(count):
            a, b_ = -h + .1 + step * k + .09, -h + .1 + step * (k + 1) - .09
            faces = lambda y0, y1, z, c: (a, y0, z, b_, y1, z + .022, c) if side > 0 else (a, y0, -z - .022, b_, y1, -z)
            wood.append(faces(.24, plan.SILL - .14, .045, .012))
            y0, y1, near, out = .30, plan.SILL - .20, .066, .074
            for xa, ya, xb, yb in ((a + .06, y0, b_ - .06, y0 + .014), (a + .06, y1 - .014, b_ - .06, y1), (a + .06, y0, a + .074, y1), (b_ - .074, y0, b_ - .06, y1)):
                gold.append((xa, ya, near, xb, yb, out) if side > 0 else (xa, ya, -out, xb, yb, -near))
    for k in range(count + 1):
        x = -h + .1 + step * k
        wood.append((x - .04, .14, -.06, x + .04, plan.HEAD, .06))
        if k < count:
            glass.append((x + .04, plan.SILL, -.008, x + step - .04, plan.HEAD, .008))
    gold += [(-h, plan.SILL - .05, -.075, h, plan.SILL, .075), (-h, plan.HEAD - .03, -.07, h, plan.HEAD, .07), (-h, top - .10, -.13, h, top - .07, .13), (-h, top - .10, -.15, h, top + .05, -.125), (-h, top - .10, .125, h, top + .05, .15)]
    parts += [soup(wood, WOOD), soup(gold, GILT), soup(glass, GLASS), soup([(-h + .14, top - .07, -.09, h - .14, top - .03, .09)], GLOW)]
    # Gilded posts at the ends.
    for x in (-h, h):
        parts += [soup([(x - .16, 0, -.16, x + .16, .24, .16)], MARBLE), soup([(x - .13, .24, -.13, x + .13, top + .08, .13), (x - .17, top + .08, -.17, x + .17, top + .15, .17), (x - .11, top + .15, -.11, x + .11, top + .22, .11), (x - .06, top + .22, -.06, x + .06, top + .32, .06),
                  *[(x + d - .02, .36, .13, x + d + .02, top - .1, .15, .006) for d in (-.07, 0, .07)], *[(x + d - .02, .36, -.15, x + d + .02, top - .1, -.13) for d in (-.07, 0, .07)]], GILT)]
    return move(parts, ((x0 + x1) / 2, 0, (z0 + z1) / 2), 90 if abs(x1 - x0) < .01 else 0)


def column():
    flutes, r = 18, .29
    outline = []
    for k in range(flutes):
        for part, out in ((-.32, 1), (.32, 1), (.5, .90)):
            a = math.tau * (k + part) / flutes
            outline.append((r * out * math.cos(a), r * out * math.sin(a)))
    n = len(outline)
    y0, y1 = .42, SOFFIT - .62
    dots = [(x, y, z) for y in (y0, y1) for x, z in outline]
    shaft = mesh(dots, [[i, i + n, (i + 1) % n + n, (i + 1) % n] for i in range(n)], GILT)
    square = lambda w, a, b_, c=0: (-w, a, -w, w, b_, w)
    parts = [shaft, soup([square(.40, 0, .30)], MARBLE), lathe([(.38, .30), (.39, .34), (.36, .37), (.33, .38), (.335, .42), (.29, .44)], GILT, sides=32),
             soup([square(.33, y1, y1 + .06), square(.30, y1 + .06, y1 + .12), square(.40, y1 + .12, y1 + .24), square(.36, y1 + .24, y1 + .30), square(.48, y1 + .30, y1 + .44), square(.44, y1 + .44, y1 + .50), square(.56, y1 + .50, SOFFIT + .01)], GILT)]
    for k in range(4):
        parts += move(fan(.05, .30, 9, .03, GILT, center=(0, y1 - .36), z=r - .012), yaw=90 * k)
    return parts


# --- Ceilings

def frame(where, a, b_, c, e, y0, y1, w):
    """Four bars round the inside of a square."""
    where += [(a, y0, b_, c, y1, b_ + w), (a, y0, e - w, c, y1, e), (a, y0, b_ + w, a + w, y1, e - w), (c - w, y0, b_ + w, c, y1, e - w)]


def coffers(x0, z0, x1, z1, nx, nz):
    """Great squares of beams, each with a cross that makes four coffers of it, stepped, with a rosette in each."""
    w, d = (x1 - x0) / nx, (z1 - z0) / nz
    top = HIGH - .004
    bars, parts, stars, knobs = [], [], [], []
    for i in range(nx + 1):
        x = x0 + i * w
        bars.append((max(x - .22, x0), SOFFIT, z0, min(x + .22, x1), top, z1))
    for i in range(nx):
        for k in range(nz + 1):
            z = z0 + k * d
            bars.append((x0 + i * w + .22, SOFFIT, max(z - .22, z0), x0 + (i + 1) * w - .22, top, min(z + .22, z1)))
    # Raised lines and bosses under the beams.
    for i in range(nx + 1):
        for k in range(nz):
            x, za, zb = x0 + i * w, z0 + k * d + .32, z0 + (k + 1) * d - .32
            for s_ in (-.10, .10):
                if x0 < x + s_ - .02 and x + s_ + .02 < x1:
                    bars.append((x + s_ - .015, SOFFIT - .02, za, x + s_ + .015, SOFFIT, zb))
    for i in range(nx):
        for k in range(nz + 1):
            z, xa, xb = z0 + k * d, x0 + i * w + .32, x0 + (i + 1) * w - .32
            for s_ in (-.10, .10):
                if z0 < z + s_ - .02 and z + s_ + .02 < z1:
                    bars.append((xa, SOFFIT - .02, z + s_ - .015, xb, SOFFIT, z + s_ + .015))
    for i in range(1, nx):
        for k in range(1, nz):
            knobs.append((x0 + i * w, SOFFIT, z0 + k * d, .15))
    for i in range(nx):
        for k in range(nz):
            a, b_, c, e = x0 + i * w + .22, z0 + k * d + .22, x0 + (i + 1) * w - .22, z0 + (k + 1) * d - .22
            frame(bars, a, b_, c, e, SOFFIT + .14, top, .12)
            mx, mz = (a + c) / 2, (b_ + e) / 2
            bars += [(mx - .11, SOFFIT + .21, b_ + .12, mx + .11, top, e - .12), (a + .12, SOFFIT + .21, mz - .11, mx - .11, top, mz + .11), (mx + .11, SOFFIT + .21, mz - .11, c - .12, top, mz + .11)]
            knobs.append((mx, SOFFIT + .21, mz, .10))
            for px, qx in ((a + .12, mx - .11), (mx + .11, c - .12)):
                for pz, qz in ((b_ + .12, mz - .11), (mz + .11, e - .12)):
                    frame(bars, px, pz, qx, qz, SOFFIT + .31, top, .07)
                    stars.append(((px + qx) / 2, (pz + qz) / 2, min(qx - px, qz - pz) / 2 - .13))
    parts.append(soup(bars, GILT))
    for x, z, r in stars:
        parts.append(move(fan(.10, r, 8, .045, GILT, spread=360, gap=.12), (x, top, z), turn=(90, 0, 0))[0])
        parts.append(lathe([(0, -.075), (.05, -.065), (.085, -.03), (.09, 0)], GILT, (x, top, z), sides=10))
    for x, y, z, r in knobs:
        parts.append(lathe([(0, -.055), (r * .5, -.05), (r * .8, -.025), (r, -.02), (r, 0)], GILT, (x, y, z), sides=12))
    return parts


def edge():
    """A deep band round the shaft, under the ceiling: gold toward the shaft, and bare lead behind."""
    parts = []
    y0 = 3.90
    for (x, z), long, yaw in (((-6.992, 15), 14.24, 90), ((6.992, 15), 14.24, -90), ((0, 8.008), 14, 0), ((0, 21.992), 14, 180)): # 8 mm proud of the coffers, which end in the same plane.
        h = long / 2
        gold = [(-h, y0 + .06, -.10, h, HIGH - .004, 0), (-h, y0, -.12, h, y0 + .06, .03), (-h, HIGH - .10, 0, h, HIGH - .004, .035, .01), (-h, y0 + .06, 0, h, y0 + .12, .018, .006)]
        count = round(long / .7)
        step = long / count
        for k in range(count + 1):
            for s_ in (-.045, 0, .045):
                if abs(-h + k * step + s_) < h - .02:
                    gold.append((-h + k * step + s_ - .013, y0 + .16, 0, -h + k * step + s_ + .013, HIGH - .14, .022, .005))
        made = [soup(gold, WHOLE), soup([(-h, y0, -.128, h, HIGH - .004, -.12)], LEAD)]
        made += [fan(.05, .30, 9, .022, WHOLE, center=(-h + (k + .5) * step, y0 + .17), z=0) for k in range(count)]
        parts += move(made, (x, 0, z), yaw)
    return parts


def halls():
    kit.start()
    f = plan.WALL
    nodes = {}
    nodes["west"] = row(plan.BAYS["west"], lambda t: (-18 + f, 0, t), 90)
    nodes["east"] = row(plan.BAYS["east"], lambda t: (18 - f, 0, t), -90)
    nodes["south"] = row(plan.BAYS["south"], lambda t: (t, 0, 29 - f), 180)
    front = lambda t: (t, 0, 1.3 + f)
    nodes["front"] = row(plan.BAYS["front_w"], front, 0) + row(plan.BAYS["front_e"], front, 0)
    # Round the elevator, whose doorway is 1.2 wide: gilded steps up to the ceiling and a great fan.
    lift = [soup([(s_ * x - w, .26, 0, s_ * x + w, y, z, .01) for s_ in (-1, 1) for x, w, y, z in ((2.02, .24, 3.70, .06), (1.56, .20, 3.70, .11), (1.14, .20, 3.70, .16))], GILT), soup([(s_ * 1.6 - .66, 0, 0, s_ * 1.6 + .66, .26, .18) for s_ in (-1, 1)], MARBLE),
            soup([(-.94, 2.50, 0, .94, 3.70, .05)], WOOD), soup([(-.94, 2.42, 0, .94, 2.50, .18, .01)], GILT), fan(.16, .86, 17, .05, GILT, center=(0, 2.56), z=.05), move(lathe([(.14, 0), (.12, .05), (.06, .08), (0, .085)], GILT, sides=20), (0, 2.60, .05), turn=(90, 0, 0))[0]]
    lift += [soup([(s_ * x - .012, .5, z, s_ * x + .012, 3.5, z + .018) for s_ in (-1, 1) for x, z in ((2.1, .06), (2.02, .06), (1.94, .06), (1.6, .11), (1.52, .11), (1.14, .16))], GILT)]
    nodes["front"] += move(lift + cove(4.92), front(0))
    a, b_, count = plan.BAYS["office"]
    nodes["office"] = row(plan.BAYS["office"], front, 0, lambda k: "real" if k == plan.OFFICE_BAY else "door", (0, 1))
    nodes["board"] = row((8, 18, 4), lambda t: (t, 0, -5 + f), 0, lambda k: "frame") + row((-5, 1.3, 2), lambda t: (18 - f, 0, t), -90, lambda k: "frame", (1, 0)) + row((-5, 1.3, 2), lambda t: (8 + f, 0, t), 90, lambda k: "frame", (1, 0))
    for name, where in plan.CEILINGS.items():
        nodes["ceiling_" + name] = coffers(*where)
    groups = {"rings_west": [], "rings_east": [], "rings_south": [], "rings_north": []}
    for run in plan.runs():
        x, z = (run[0] + run[2]) / 2, (run[1] + run[3]) / 2
        groups["rings_west" if x < -9 and run[0] == run[2] else "rings_east" if x > 9 and run[0] == run[2] else "rings_south" if z > 20 else "rings_north"] += partition(run)
    nodes |= groups
    one = column()
    nodes["columns"] = [c for x in (-1, 1) for at in ((x * plan.RING1[2], 0, plan.RING1[1]), (x * plan.RING1[2], 0, plan.RING1[3]), (x * plan.RING2, 0, plan.RING2_Z[0]), (x * plan.RING2, 0, plan.RING2_Z[1])) for c in copy(one, at)]
    for thing in one:
        bpy.data.objects.remove(thing)
    nodes["edge"] = edge()
    kit.export(OUT + "halls.glb", nodes, baked=True)


# --- Furniture

W2, BRASS, INK = "inferno_b17_walnut_loose", "#b39a5e r0.32 m0.6", "#0f1110 r0.4 m0"


def quad(x0, z0, x1, z1, y, finish, uv=(0, 0, 1, 1), yaw=0):
    made = mesh([(x0, 0, z0), (x1, 0, z0), (x1, 0, z1), (x0, 0, z1)], [[0, 3, 2, 1]], finish, [(uv[0], uv[1]), (uv[2], uv[1]), (uv[2], uv[3]), (uv[0], uv[3])])
    cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
    move(made, (-cx, 0, -cz))
    return move(made, (cx, y, cz), yaw)[0]


def shade(r, length, finish, inside=False):
    """Half a trough of glass around x, open below."""
    dots, faces = [], []
    n = 12
    for x in (-length / 2, length / 2):
        for i in range(n + 1):
            a = math.radians(-14 + 208 * i / n)
            dots.append((x, math.sin(a) * r * .92, math.cos(a) * r * 1.15))
    for i in range(n):
        q = [i, i + 1, i + n + 2, i + n + 1]
        faces.append(q[::-1] if inside else q)
    made = mesh(dots, faces, finish, smooth=True)
    return made


def lamp(lit):
    glass, white = ("#2c8a58 r0.15 m0 g0.55", "#fff0cc r0.5 m0 g2.6") if lit else ("#0f4a30 r0.12 m0", "#c9c9bc r0.5 m0")
    parts = [lathe([(.10, 0), (.10, .012), (.085, .022), (.05, .03), (.022, .045), (.012, .07)], BRASS, sides=24), tube([(0, .05, 0), (0, .30, 0), (0, .36, .01), (0, .375, .05)], .008, BRASS, sides=8, smooth=3), lathe([(.013, .15), (.018, .16), (.013, .17)], BRASS, sides=12)]
    head = [shade(.072, .27, glass), shade(.069, .268, white, True)]
    for s_ in (-1, 1):
        end = [(math.cos(math.radians(-14 + 208 * i / 12)) * .083, math.sin(math.radians(-14 + 208 * i / 12)) * .066) for i in range(13)]
        head.append(cut_out(end, .005, glass, (s_ * .136, 0, 0), (0, 90, 0)))
    head += [soup([(-.02, .062, -.02, .02, .078, .02), (-.142, -.018, -.085, .142, -.010, -.079), (-.142, -.018, .079, .142, -.010, .085)], BRASS)]
    if lit:
        head.append(tube([(-.09, .02, 0), (.09, .02, 0)], .016, "#fff6e0 r0.5 m0 g4", sides=8))
    return parts + move(head, (0, .315, .055), turn=(8, 0, 0)) + [tube([(.06, .30, .10), (.06, .22, .10)], .0018, BRASS, sides=5), lathe([(0, .205), (.006, .21), (.004, .222)], BRASS, (.06, 0, .10), sides=8)]


def things():
    kit.start()
    nodes = {}
    # The desk, 1.72 x 0.86. Whoever sits there is at +z. The drawers are apart, to slide.
    desk = [box((1.72, .035, .86), (0, .725, 0), W2, .010), box((1.66, .03, .80), (0, .695, 0), W2, .006), soup([(-.70, .7592, -.31, .70, .7612, .33)], "#141a16 r0.55 m0"), soup([(-.715, .7590, -.325, .715, .7605, .345)], BRASS), soup([(-.36, .10, -.34, .36, .695, -.31)], W2)]
    for s_ in (-1, 1):
        x = s_ * .60
        desk += [soup([(x - .235, 0, -.37, x + .235, .08, .37)], INK), soup([(x - .225, .08, -.36, x - .205, .695, .36), (x + .205, .08, -.36, x + .225, .695, .36), (x - .205, .08, -.36, x + .205, .695, -.335), (x - .205, .08, -.335, x + .205, .095, .355)], W2)]
        outer = s_ * .826
        desk += [soup([(outer - .012 if s_ > 0 else outer, .16, -.29, outer if s_ > 0 else outer + .012, .64, -.03), (outer - .012 if s_ > 0 else outer, .16, .03, outer if s_ > 0 else outer + .012, .64, .29)], W2)]
        desk += [move(soup([(-.18, .16, 0, .18, .64, .014, .008)], W2), (x, 0, -.36), 180)[0], soup([(x - .205, .283, .33, x + .205, .291, .352), (x - .205, .489, .33, x + .205, .497, .352)], W2)]
    nodes["desk"] = desk
    # A drawer, its front at z 0 and its lower edge at y 0. The same papers lie in all of them.
    nodes["drawer"] = [box((.404, .188, .018), (0, 0, -.009), W2, .004, steps=1), soup([(-.17, .03, 0, .17, .158, .008, .005)], W2), soup([(-.19, .012, -.60, .19, .020, -.018), (-.19, .02, -.60, -.18, .13, -.018), (.18, .02, -.60, .19, .13, -.018), (-.18, .02, -.60, .18, .13, -.59)], "#8a7350 r0.75 m0"),
                       tube([(-.05, .10, .006), (-.05, .092, .026), (.05, .092, .026), (.05, .10, .006)], .0045, BRASS, sides=6), soup([(-.12, .021, -.34, .10, .045, -.03)], "#c9c2ac r0.9 m0"), quad(-.12, -.34, .10, -.03, .0462, "inferno_b17_paper", (0, 0, .5, 1))]
    # A swivel chair of walnut and dark leather.
    leather = "#1b211e r0.42 m0"
    chair = [box((.50, .075, .47), (0, .43, 0), leather, .032), box((.50, .035, .47), (0, .40, 0), W2, .010), lathe([(.03, .10), (.03, .30), (.055, .33), (.055, .37), (.14, .385), (.14, .40)], BRASS, sides=14)]
    for k in range(4):
        a = math.radians(45 + 90 * k)
        chair += [tube([(math.cos(a) * .02, .155, math.sin(a) * .02), (math.cos(a) * .16, .135, math.sin(a) * .16), (math.cos(a) * .29, .07, math.sin(a) * .29)], .022, W2, sides=6, smooth=2), move(lathe([(0, -.011), (.026, -.011), (.026, .011), (0, .011)], INK, sides=8), (math.cos(a) * .285, .027, math.sin(a) * .285), turn=(90, 45, 0))[0]]
    n = 9
    curve = [(-.24 + .48 * k / (n - 1), -.09 * math.sin(math.pi * k / (n - 1))) for k in range(n)]
    for y0, y1, finish, deep in ((.93, 1.02, W2, .017), (.60, .90, leather, .026)):
        dots, faces = [], []
        for x, z in curve:
            for y in (y0, y1):
                up = .035 * math.sin(math.pi * (x / .48 + .5)) if y == y1 and finish == W2 else 0
                lean = -.19 - (y - .5) * .17
                dots += [(x, y + up, z + lean + deep), (x, y + up, z + lean - deep)]
        for k in range(n - 1):
            p, q = 4 * k, 4 * k + 4
            faces += [[p, q, q + 2, p + 2], [q + 1, p + 1, p + 3, q + 3], [p + 2, q + 2, q + 3, p + 3], [p + 1, q + 1, q, p]]
        faces += [[0, 2, 3, 1], [4 * n - 4, 4 * n - 3, 4 * n - 1, 4 * n - 2]]
        back = mesh(dots, faces, finish, smooth=True)
        kit.tidy(back)
        chair.append(kit.bevel(back, .009, 1))
    for s_ in (-1, 1):
        chair += [tube([(s_ * .235, .41, -.20), (s_ * .238, .75, -.235), (s_ * .235, 1.0, -.275)], .017, W2, sides=6, smooth=2), tube([(s_ * .245, .42, .12), (s_ * .27, .56, .17), (s_ * .27, .665, .16)], .015, W2, sides=6, smooth=2), box((.05, .026, .36), (s_ * .268, .66, -.02), W2, .011)]
    nodes["chair"] = chair
    nodes["lamp"], nodes["lamp_off"] = lamp(True), lamp(False)
    # What lies on every desk: a letter, figures, a tray, a pen in its stand and a telephone. All alike.
    top = .7615
    phone = [lathe([(.062, 0), (.062, .012), (.045, .024), (.018, .034), (.014, .05), (.014, .20), (.022, .215), (.018, .24), (0, .25)], INK, sides=20), move(lathe([(.016, 0), (.018, .03), (.036, .058), (.040, .062), (.030, .060), (0, .045)], INK, sides=16), (0, .235, .008), turn=(78, 0, 0))[0],
             move(lathe([(.021, 0), (.024, .012), (.018, .022), (.014, .10), (.020, .118), (.012, .126), (0, .126)], INK, sides=14), (-.045, .085, .0))[0], tube([(-.012, .20, 0), (-.05, .197, 0), (-.052, .213, 0)], .004, BRASS, sides=6)]
    papers = [quad(-.40, -.02, -.19, .277, top + .0012, "inferno_b17_paper", (0, 0, .5, 1), 3), quad(-.13, -.02, .08, .277, top + .0012, "inferno_b17_paper", (.5, 0, 1, 1), -1)]
    stand = [box((.17, .018, .09), (-.10, top, -.21), "marble_green", .004), lathe([(.024, 0), (.024, .028), (.014, .036), (.014, .042), (0, .042)], BRASS, (-.145, top + .018, -.21), sides=12), tube([(-.055, top + .02, -.21), (-.03, top + .155, -.255)], .0042, INK, sides=7), lathe([(.012, 0), (.007, .022), (0, .022)], BRASS, (-.055, top + .018, -.21), sides=10)]
    tray = [soup([(-.79, top, -.33, -.50, top + .008, .0), (-.79, top, -.33, -.782, top + .05, .0), (-.508, top, -.33, -.50, top + .05, .0), (-.79, top, -.33, -.50, top + .05, -.322)], W2), soup([(-.765, top + .009, -.315, -.535, top + .032, -.005)], "#c9c2ac r0.9 m0"), quad(-.765, -.315, -.535, -.005, top + .033, "inferno_b17_paper", (.5, 0, 1, 1))]
    pool = quad(-.80, -.40, .80, .40, top + .0035, "inferno_b17_pool")
    nodes["set"] = papers + stand + tray + move(phone, (-.62, top, .20)) + [pool]
    # The desk that differs: the letter is pushed aside and nothing else was left on it.
    nodes["set_odd"] = [quad(-.62, -.30, -.41, -.003, top + .0012, "inferno_b17_paper", (0, 0, .5, 1), 24), quad(-.58, -.24, -.37, .057, top + .0024, "inferno_b17_paper", (.5, 0, 1, 1), -9), tube([(-.02, top + .005, .20), (.12, top + .005, .12)], .0042, INK, sides=7)] + move([x for x in map(lambda t: copy(t)[0], phone)], (.30, 0, .10), 40)
    # A door's leaf. Its hinge is at x 0 and its face toward +z.
    wide, high = .938, 2.15
    leaf = [soup([(0, .01, 0, .11, high, .044), (wide - .11, .01, 0, wide, high, .044), (.11, .01, 0, wide - .11, .24, .044), (.11, .86, 0, wide - .11, 1.0, .044), (.11, high - .13, 0, wide - .11, high, .044), (.11, .24, .012, wide - .11, .86, .032), (.17, .30, .032, wide - .17, .80, .042, .010), (.17, .30, .003, wide - .17, .80, .012)], W2),
            mesh([(.11, 1.0, .022), (wide - .11, 1.0, .022), (wide - .11, high - .13, .022), (.11, high - .13, .022)], [[0, 1, 2, 3]], "inferno_b17_door", [(0, 1), (1, 1), (1, 0), (0, 0)]), soup([(.11, 1.0, .010, wide - .11, high - .13, .018)], "#8f968c r0.4 m0")]
    for z, turn in ((.044, 90), (0, -90)):
        leaf += [move(lathe([(.028, 0), (.028, .004), (.010, .008), (.010, .034), (.025, .044), (.028, .056), (.018, .066), (0, .068)], BRASS, sides=16), (wide - .055, 1.0, z), turn=(turn, 0, 0))[0]]
    leaf += [soup([(wide - .08, .93, .044, wide - .03, 1.09, .047)], BRASS)]
    nodes["leaf"] = leaf
    # A standing lamp that lights the ceiling.
    nodes["torch"] = [lathe([(.21, 0), (.21, .05), (.17, .06), (.17, .10), (.10, .12), (.045, .16), (.035, .22)], GILT, sides=24), lathe([(.030, .2), (.030, 1.62), (.05, 1.64), (.05, 1.68), (.035, 1.70)], GILT, sides=12), *[lathe([(.035, y), (.05, y + .012), (.035, y + .024)], GILT, sides=12) for y in (.6, .66, 1.3, 1.36)],
                      lathe([(.035, 1.70), (.10, 1.72), (.20, 1.79), (.26, 1.89), (.255, 1.89), (.19, 1.80), (.09, 1.74), (0, 1.73)], "#fff0cf r0.5 m0 g1.7", sides=28), *[move(soup([(-.012, 1.70, .05, .012, 1.92, .285, .006)], GILT), yaw=60 * k)[0] for k in range(6)]]
    # The board table, 5.6 long.
    outline = kit.rounded(5.6, 1.5, .5, steps=8)
    table = [cut_out(outline, .055, W2, (0, .735, 0), (90, 0, 0), r=.014), cut_out(kit.rounded(5.4, 1.3, .42), .05, W2, (0, .69, 0), (90, 0, 0)), cut_out(kit.rounded(5.62, 1.52, .5, steps=8), .012, BRASS, (0, .735, 0), (90, 0, 0))]
    for x in (-1.9, 0, 1.9):
        table += [box((.62, .56, .5), (x, .10, 0), W2, .02), box((.90, .10, .80), (x, 0, 0), INK, .02), soup([(x - .25 + .10 * k - .02, .16, side * .25 - .012, x - .25 + .10 * k + .02, .62, side * .25 + .012) for k in range(6) for side in (-1, 1)], BRASS)]
    nodes["table"] = table
    kit.export(OUT + "things.glb", nodes, baked=False)


# --- Sheets of gilding

def strip(wide, long, seed, stuck=.12, curl=1.0):
    """Starts flat against the ceiling at the origin, lets go of it toward +z, hangs and curls. Its gold side was the underside."""
    r = random.Random(seed)
    nx, ns = 5, 14
    angle, y, z = 0.0, 0.0, -stuck
    spine = [(y, z)]
    for k in range(ns):
        ds = (long + stuck) / ns
        s_ = (k + 1) * ds
        if s_ > stuck:
            angle += (min(1.45 - angle, .75) if angle < 1.4 else (ds / long) * curl * (2.6 * max(0, s_ / long - .35) ** 1.3))
        y -= math.sin(angle) * ds
        z += math.cos(angle) * ds
        spine.append((y, z))
    dots, uvs, colors, faces = [], [], [], []
    own = r.random()
    for k, (y, z) in enumerate(spine):
        s_ = k / ns
        torn = .5 + .5 * (1 - .45 * s_ * r.random())
        for i in range(nx + 1):
            u = i / nx - .5
            x = u * wide * 2 * torn * (.5 + .5 * (1 - .35 * s_)) + .10 * wide * math.sin(s_ * 4 + own * 6) * s_
            ragged = (r.random() - .5) * .10 * long if k == ns else 0
            dots.append((x, y + ragged - .004, z + (.05 * math.sin(u * 7 + own * 9 + s_ * 3) * s_)))
            uvs.append((x + own * 3, s_ * long))
            colors.append((s_, own, 0))
    for k in range(ns):
        for i in range(nx):
            a = k * (nx + 1) + i
            faces.append([a, a + 1, a + nx + 2, a + nx + 1])
    return mesh(dots, faces, "inferno_b17_leaf", uvs, colors, smooth=True)


def fallen(wide, deep, seed):
    """Lies on a floor like foil that somebody let drop."""
    n = 9
    r = random.Random(seed)
    own = r.random()
    dots, uvs, colors, faces = [], [], [], []
    for k in range(n + 1):
        for i in range(n + 1):
            u, v = i / n - .5, k / n - .5
            out = max(abs(u), abs(v)) * 2
            j = lambda: (r.random() - .5) * .10
            x, z = (u + j() * out) * wide, (v + j() * out) * deep
            y = .012 + .10 * abs(noise(x * 2.6 + own * 30, z * 2.6)) + (.16 * max(0, out - .6) ** 1.4 * (r.random() * .5 + .6) * (1 if math.sin(math.atan2(v, u) * 2 + own * 9) > -.2 else .1))
            dots.append((x, y, z))
            uvs.append((x, z))
            colors.append((0, own, 0))
    turned = r.random() < .4
    for k in range(n):
        for i in range(n):
            a = k * (n + 1) + i
            q = [a, a + n + 1, a + n + 2, a + 1]
            faces.append(q[::-1] if turned else q)
    return mesh(dots, faces, "inferno_b17_leaf", uvs, colors, smooth=True)


def noise(x, y):
    from mathutils import noise as soft
    return soft.noise(Vector((x, y, .5)))


def sheets():
    kit.start()
    r = random.Random(1717)
    peel = np.asarray(Image.open(ROOT / "art/textures/inferno_b17/peel.png").convert("RGB"), np.float32)[..., 0] / 255
    n = len(peel)
    cell = lambda x, z: (min(n - 1, max(0, int((z + 6) / 38 * n))), min(n - 1, max(0, int((x + 19) / 38 * n))))
    nodes = {"hang_west": [], "hang_east": [], "hang_south": [], "fallen_east": [], "fallen_west": []}
    placed = []
    tries = 0
    while len(placed) < 84 and tries < 40000:
        tries += 1
        x, z = r.uniform(-17.4, 17.4), r.uniform(-4.4, 28.4)
        if x < 8 and z < 1.8:
            continue
        y = plan.ceiling_at(x, z)
        k, i = cell(x, z)
        value = peel[k, i]
        board = x > 8 and z < 1.2
        if y is None or y < SOFFIT + .01 or (abs(x) < 7.4 and 7.6 < z < 22.4) or any(math.hypot(x - a, z - b_) < .8 for a, b_ in placed):
            continue
        if not board and not .47 < value < .53:
            continue
        if x < -6 and r.random() < .72 or board and r.random() < .5:
            continue
        gx = peel[k, min(n - 1, i + 6)] - peel[k, max(0, i - 6)]
        gz = peel[min(n - 1, k + 6), i] - peel[max(0, k - 6), i]
        yaw = math.degrees(math.atan2(gx, gz)) if not board else r.uniform(0, 360) # It let go toward the bare side.
        long = r.choice((.35, .5, .7, .9, 1.2, 1.5)) * r.uniform(.8, 1.15)
        wide = min(long * r.uniform(.45, .9), .85)
        if plan.HIGH - .02 - y > .01: # From a beam or molding it hangs clear of what is beside it.
            long = min(long, 1.2)
        made = move(strip(wide, long, r.random(), curl=r.uniform(.2, 2.4)), (x, y - .002, z), yaw)
        nodes["hang_west" if x < -7 else "hang_east" if x > 7 else "hang_south"] += made
        placed.append((x, z))
    print(len(placed), "sheets hang")
    lying = []
    spots = [(x, z) for x, z in placed if x > -2][:22]
    spots += [(r.uniform(8.9, 17.2), r.uniform(-4.2, .6)) for _ in range(12)]
    for x, z in spots:
        x, z = x + r.uniform(-.4, .4), z + r.uniform(-.4, .4)
        for dx, dz, _, _ in plan.desks(): # Not through a desk.
            if abs(x - dx) < 1.2 and abs(z - dz) < 1.4:
                x += 2.3 if x > dx and dx < 15 else -2.3
        if any(math.hypot(x - a, z - b_) < .7 for a, b_ in lying) or not (8.5 < x < 17.4 or 22.6 < z < 28):
            continue
        lying.append((x, z))
        s_ = r.uniform(.4, 1.0)
        nodes["fallen_east" if x > 0 else "fallen_west"] += move(fallen(s_, s_ * r.uniform(.6, 1.1), r.random()), (x, 0, z), r.uniform(0, 360))
    nodes["fallen_east"] += move(fallen(1.0, .7, .3), (13.6, .765, -1.9), 20) + move(fallen(.5, .5, .4), (11.6, .765, -1.6), 70)
    kit.export(OUT + "sheets.glb", {k: v for k, v in nodes.items() if v}, baked=False, lods=False)


asked = [a for a in sys.argv[1:] if not a.startswith("-")] or ["halls", "things", "sheets"]
for name in asked:
    {"halls": halls, "things": things, "sheets": sheets}[name]()
    if "--look" in sys.argv and name == "things":
        for thing in list(bpy.context.scene.objects):
            place = {"desk": 0, "chair": 2.2, "lamp": 3.4, "set": 0, "leaf": 4.4, "torch": 6.2, "drawer": 3.4, "lamp_off": 3.9, "set_odd": -2.4, "table": None}.get(thing.name)
            if place is None:
                thing.hide_render = True
            else:
                thing.location.x += place
        kit.look("/tmp/w17/things.png", (2.4, 2.1, 5.6), (2.2, .75, 0), (1400, 700), 36)
