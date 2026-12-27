"""Measures and helpers for the abandoned subway: heights, the track's path, and boxes in plan coordinates."""
import math
from basement_kit import *

PLATFORM, BED = -3.0, -4.1          # Heights below the elevator's floor.
TRACK1, TRACK2 = 24.45, 27.95       # Middle of each track in the station.
EDGE_N, EDGE_S = 23.02, 29.38       # Platform edges.
LIP = 1.43                          # From a track's middle to the platform beside it.
RADIUS, BEND = 90.0, math.acos(1 - 21 / 180)
START, CURVE = -50.0, 70.0          # Where track 1 begins, and where it starts to bend.
FAR = TRACK1 + 21.0                 # The track beyond the bends.
BENT = RADIUS * math.sin(BEND)      # How far east each bend reaches.
STRAIGHT = CURVE + 2 * BENT
FAR_EDGE = FAR - LIP
IRON, STEEL, OAK, BRASS = "#33191a r0.5 m0.2", "#57514b r0.4 m0.8", "subway_oak", "brass"
STONE = "subway_step"
TREAD = "#8a7d66 r0.35 m0.7"
CREAM, OX, GRIMY = "subway_cream", "subway_oxblood", "subway_grimy"

ROOMS = []


def deep(r, drop):
    """A room whose whole floor is lower, by a slope too short to be built."""
    x = r["rect"][0]
    return {**r, "slope": {"axis": "x", "from": x - 0.0005, "to": x, "drop": drop}}


def ground(x, z):
    for r in ROOMS:
        a = r["rect"]
        if "slope" in r and a[0] <= x <= a[2] and a[1] <= z <= a[3]:
            return -r["slope"]["drop"]
    return 0.0


def lowwall(id, a, c, mat, bottom, top, gaps=()):
    """A wall that starts below 0, with openings (middle, width, top edge) measured along it."""
    (x0, z0), (x1, z1) = a, c
    long = math.hypot(x1 - x0, z1 - z0)
    ux, uz = (x1 - x0) / long, (z1 - z0) / long
    made, at = [], 0.0

    def piece(name, s, e, low):
        if e - s > 0.21:
            made.append({**wall(name, [rn(x0 + ux * s), rn(z0 + uz * s)], [rn(x0 + ux * e), rn(z0 + uz * e)], mat, height=top), "bottom": low})
    for i, (middle, width, head) in enumerate(sorted(gaps)):
        piece(f"{id}_{i}", at + (0.1 if at else 0), middle - width / 2 - 0.1, bottom)
        if head < top:
            piece(f"{id}_over{i}", middle - width / 2 + 0.1, middle + width / 2 - 0.1, head)
        at = middle + width / 2
    piece(f"{id}_{len(gaps)}", at + (0.1 if at else 0), long, bottom)
    return made


class Area:
    """Still things given in plan coordinates and true heights, drawn as one mesh."""
    all = {}

    def __init__(self, id, x, z):
        self.id, self.x, self.z, self.boxes = id, x, z, []
        Area.all[id] = self

    def add(self, *boxes):
        for q in boxes:
            q = dict(q)
            x, y, z = q["at"]
            q["at"] = [rn(x - self.x), rn(y), rn(z - self.z)]
            self.boxes.append(q)
        return self

    def prop(self):
        return prop(self.boxes, merge=True)

    def place(self):
        return P("set_" + self.id, "subway_set_" + self.id, self.x, self.z, y=-ground(self.x, self.z) or None)


def sculpted(name, x=0, y=0, z=0, yaw=0, only=None, scale=None, turn=None):
    """One of the models of tools/subway/models.py."""
    made = model("subway_" + name, x, y, z, yaw, scale, only, turn)
    return {**made, "scene": f"res://art/models/subway_{name}/{name}.glb"}


def treads(x0, y0, z, width, rise, run, way=1):
    """The edges of a flight of stone steps that goes up along X from x0, as floor data's `stairs` builds it: a rounded
    lip on each step and an iron plate with ribs let into it."""
    steps = round(rise / 0.178)
    high, deep_ = rise / steps, run / (steps - 1)
    parts = []
    for i in range(steps):
        x, y = x0 + way * i * deep_, y0 + (i + 1) * high
        parts += [b(0.05, 0.036, width, x + way * 0.012, y - 0.033, z, STONE, r=0.012), b(0.07, 0.007, width - 0.16, x + way * 0.055, y, z, IRON)]
        parts += [b(0.008, 0.004, width - 0.18, x + way * (0.032 + 0.0155 * k), y + 0.007, z, TREAD) for k in range(4)]
    return parts


def trim(area, rect, y, gaps=None, high=1.15, mat=OX, cap="#8d7448 r0.5", frieze=None, deep_=0.03, sides="nswe"):
    """A band of tile round the foot of a room's walls, broken at `gaps`: {"n": [(middle, width), ...]}."""
    x0, z0, x1, z1 = rect
    for side in sides:
        across = side in "ns"
        s, e = (x0, x1) if across else (z0, z1)
        at = {"n": z0 + 0.1, "s": z1 - 0.1, "w": x0 + 0.1, "e": x1 - 0.1}[side]
        into = 1 if side in "nw" else -1
        cursor = s + 0.1
        for middle, width in sorted((gaps or {}).get(side, [])) + [(e - 0.1, 0)]:
            end = middle - width / 2
            if end - cursor > 0.05:
                long, mid = end - cursor, (end + cursor) / 2

                def strip(h, d, yy, m):
                    o = at + into * d / 2
                    return b(long, h, d, mid, yy, o, m) if across else b(d, h, long, o, yy, mid, m)
                area.add(strip(high, deep_, y, mat), strip(0.05, deep_ + 0.025, y + high, cap), strip(0.14, deep_ + 0.02, y, "#2b2320 r0.4"))
                if frieze:
                    area.add(strip(0.3, deep_, frieze, mat), strip(0.04, deep_ + 0.02, frieze - 0.04, cap), strip(0.04, deep_ + 0.02, frieze + 0.3, cap))
            cursor = middle + width / 2


def track_point(s):
    """Where track 1 is `s` meters from its start: x, z and which way it heads, in radians toward south."""
    straight = CURVE - START
    arc = RADIUS * BEND
    if s <= straight:
        return START + s, TRACK1, 0.0
    s -= straight
    if s <= arc:
        a = s / RADIUS
        return CURVE + RADIUS * math.sin(a), TRACK1 + RADIUS * (1 - math.cos(a)), a
    s -= arc
    if s <= arc:
        a = (arc - s) / RADIUS
        return STRAIGHT - RADIUS * math.sin(a), FAR - RADIUS * (1 - math.cos(a)), a
    return STRAIGHT + s - arc, FAR, 0.0


def track_length(x):
    """How far along the track a place on one of its straights is."""
    return x - START if x <= CURVE else CURVE - START + 2 * RADIUS * BEND + x - STRAIGHT
