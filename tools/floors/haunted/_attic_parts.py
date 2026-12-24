"""Carpentry the attic's rooms share: sloping boards, rafters, webs, lamps and small furniture."""
import math

from floor_kit import *

WOOD, BOARDS, BRASS, IRON = "haunted_wood", "haunted_boards", "haunted_brass", "haunted_iron"
KNEE, KNEE_HIGH, RUN = 0.5, 1.5, 1.7


def slope(side, line, a, c, ceiling, hole=None):
    """Sloping boards over a knee wall. `side` is the wall it leans on: north, west or east.
    `line` is that wall's surface, and it runs from a to c. `hole` leaves out (middle, width, height) of the knee wall."""
    sign = {"north": 1, "west": 1, "east": -1}[side]
    along_x = side == "north"
    knee, rise = line + sign * KNEE, ceiling - KNEE_HIGH
    long, angle = math.hypot(RUN, rise), math.degrees(math.atan2(rise, RUN))
    turn = [-angle, 0, 0] if along_x else [0, 0, sign * angle]
    out = []

    def put(p, q, y, h, across, d, mat, solid=False, turned=None):
        size = (q - p, h, d) if along_x else (d, h, q - p)
        at = ((p + q) / 2, y, across) if along_x else (across, y, (p + q) / 2)
        out.append(b(*size, *at, mat, solid=solid, turn=turned))

    spans = [(a, c, 0)] if not hole else [(a, hole[0] - hole[1] / 2, 0), (hole[0] + hole[1] / 2, c, 0), (hole[0] - hole[1] / 2, hole[0] + hole[1] / 2, hole[2])]
    for p, q, low in spans:
        put(p, q, low, KNEE_HIGH - low, knee - sign * 0.02, 0.04, BOARDS, True)
    if hole: # Nobody walks into the eaves.
        put(a, c, 0, 1.4, line + sign * 0.03, 0.05, "none", True)
        put(hole[0] - hole[1] / 2, hole[0] + hole[1] / 2, 0, hole[2], knee - sign * 0.02, 0.04, "none", True)
    put(a, c, 0, 0.14, knee + sign * 0.012, 0.025, WOOD)
    middle, high = knee + sign * RUN / 2, KNEE_HIGH + rise / 2
    put(a, c, high - 0.02, 0.04, middle, long, BOARDS, True, turn)
    nx, ny = sign * rise / long, -RUN / long # Down into the room.
    n = max(2, round((c - a) / 0.85))
    for i in range(n + 1):
        at = min(max(a + (c - a) * i / n, a + 0.04), c - 0.04)
        off = 0.08
        put(at - 0.035, at + 0.035, high + ny * off - 0.06, 0.12, middle + nx * off, long, WOOD, False, turn)
        if not hole or abs(at - hole[0]) > hole[1] / 2 + 0.03:
            put(at - 0.035, at + 0.035, 0, KNEE_HIGH + 0.02, knee + sign * 0.03, 0.06, WOOD)
    put(a, c, KNEE_HIGH - 0.04, 0.09, knee + sign * 0.04, 0.09, WOOD)
    outline = [(-0.42, 0), (0, 0), (0, KNEE_HIGH), (RUN, ceiling), (-0.42, ceiling)]
    if sign < 0:
        outline = [(-x, y) for x, y in outline]
    for at in (a, c):
        where = (at, 0, knee) if along_x else (knee, 0, at)
        out.append(prism(outline, 0.03, *where, BOARDS, turn=[0, -90, 0] if along_x else None))
    return out


def beam(x0, z0, x1, z1, y, w=0.14, h=0.2, mat=WOOD):
    along = abs(x1 - x0) > abs(z1 - z0)
    size = (abs(x1 - x0), h, w) if along else (w, h, abs(z1 - z0))
    return b(*size, (x0 + x1) / 2, y, (z0 + z1) / 2, mat)


def post(x, z, top, w=0.16):
    """An upright with braces along x."""
    out = [s(w, top, w, x, 0, z, WOOD), b(w + 0.05, 0.1, w + 0.05, x, 0, z, WOOD)]
    for side in (-1, 1):
        out.append(b(0.75, 0.09, 0.09, x + side * 0.3, top - 0.36, z, WOOD, turn=[0, 0, side * 45]))
    return out


def web(size=0.7, spokes=6, rings=5):
    """A cobweb across a corner: its spokes start at the origin and run along +x and down."""
    out = []
    ends = [(math.cos(-math.pi / 2 * i / (spokes - 1)), math.sin(-math.pi / 2 * i / (spokes - 1))) for i in range(spokes)]
    reach = [size * (1 if i in (0, spokes - 1) else 0.86) for i in range(spokes)]
    mat = "#c8c4b8 r1 a0.4"
    for (x, y), r in zip(ends, reach):
        out.append(tube([[0, 1, 0], [x * r, 1 + y * r, 0]], 0.0011, mat, sides=3))
    for k in range(1, rings + 1):
        t = k / (rings + 0.4)
        for i in range(spokes - 1):
            (ax, ay), (bx, by) = ends[i], ends[i + 1]
            p, q = reach[i] * t, reach[i + 1] * t
            mx, my = (ax * p + bx * q) / 2 * 0.93, (ay * p + by * q) / 2 * 0.93
            out.append(tube([[ax * p, 1 + ay * p, 0], [mx, 1 + my, 0.004], [bx * q, 1 + by * q, 0]], 0.001, mat, sides=3))
    return out


def leg(x, z, h, r=0.03, mat=WOOD):
    """A turned leg."""
    q = [[0, 0], [r * 0.6, 0], [r * 0.75, h * 0.04], [r * 0.45, h * 0.1], [r * 0.9, h * 0.3], [r, h * 0.42], [r * 0.6, h * 0.5], [r * 1.05, h * 0.56], [r * 0.7, h * 0.62], [r * 0.8, h * 0.7]]
    return [lathe(q, x, 0, z, mat, sides=12), b(r * 2, h * 0.3, r * 2, x, h * 0.7, z, mat)]


def table(w, d, h, mat=WOOD, solid=True):
    out = [b(w, 0.035, d, 0, h - 0.035, 0, mat, r=0.01), b(w - 0.1, 0.09, d - 0.1, 0, h - 0.125, 0, mat)]
    for x in (-1, 1):
        for z in (-1, 1):
            out += leg(x * (w / 2 - 0.07), z * (d / 2 - 0.07), h - 0.035)
    if solid:
        out.append(hit(w, h, d, 0, 0, 0))
    return out


def rug(w, d, field, border="#3a1a20 r1", line="#a8885a r1"):
    return [b(w, 0.008, d, 0, 0, 0, border), b(w - 0.16, 0.01, d - 0.16, 0, 0, 0, line), b(w - 0.2, 0.012, d - 0.2, 0, 0, 0, field), b(w - 0.7, 0.013, d - 0.7, 0, 0, 0, line), b(w - 0.74, 0.014, d - 0.74, 0, 0, 0, border)] + [
        b(0.004, 0.004, 0.05, -w / 2 + 0.02 + i * 0.06, 0, side * (d / 2 + 0.024), line) for i in range(int(w / 0.06)) for side in (-1, 1)]


def bottle(x, y, z, h=0.18, r=0.03, mat="#3a5a4a r0.1 a0.6"):
    return lathe([[0, 0], [r, 0], [r, h * 0.62], [r * 0.4, h * 0.78], [r * 0.38, h * 0.95], [r * 0.5, h * 0.96], [r * 0.5, h], [0, h]], x, y, z, mat, sides=12)


def ladder_back(x=0, y=0, z=0, yaw=0, mat=WOOD):
    """A plain ladder-back chair with a rush seat, facing +z before it is turned."""
    a = math.radians(yaw)

    def at(px, pz):
        return x + px * math.cos(a) + pz * math.sin(a), z - px * math.sin(a) + pz * math.cos(a)

    out = []
    for px in (-0.19, 0.19):
        fx, fz = at(px, 0.18)
        out.append(cyl(0.034, 0.46, fx, y, fz, mat))
        bottom, top = at(px, -0.18), at(px, -0.25)
        out.append(tube([[bottom[0], y, bottom[1]], [bottom[0], y + 0.46, bottom[1]], [top[0], y + 1.02, top[1]]], 0.017, mat, sides=8))
    for k, h in enumerate((0.6, 0.75, 0.9)):
        sx, sz = at(0, -0.2 - 0.02 * k)
        out.append(b(0.38, 0.07, 0.014, sx, y + h, sz, mat, r=0.005, turn=[0, yaw, 0]))
    for h, px, pz, w, d in ((0.18, 0, 0.18, 0.38, 0.018), (0.24, -0.19, 0, 0.018, 0.36), (0.24, 0.19, 0, 0.018, 0.36), (0.2, 0, -0.18, 0.38, 0.018)):
        sx, sz = at(px, pz)
        out.append(b(w, 0.018, d, sx, y + h, sz, mat, turn=[0, yaw, 0]))
    sx, sz = at(0, 0)
    out.append(b(0.43, 0.03, 0.4, sx, y + 0.44, sz, "#a08a58 r1", r=0.012, turn=[0, yaw, 0]))
    return out
