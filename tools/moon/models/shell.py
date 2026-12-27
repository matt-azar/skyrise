"""Sculpts what trims the moon base's rooms: coves, kick strips, frames round the ways through and
the ports, ducts, cable trays, the hoops of the tubes, the lamps' housings and the inside doors.

  python3 tools/moon/models/shell.py [NAME...]      NAME: a room, lamps or door

It reads the rooms and openings from data/floors/moon_base.json, so run it again when they move, then
tools/floors/moon_base.py. Each room is one model whose origin is the middle of the floor.
"""
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "blender"))
import kit
from kit import *

kit.lay = lambda thing, scale=1.0: thing # The surfaces are laid by where a point is, so the files need no places on a texture.

PLAN = json.loads((ROOT / "data/floors/moon_base.json").read_text())
MODELS = "art/models/moon_shell/"
WHITE, SAGE, DARK, ORANGE = "moon_enamel #dfe2dc", "moon_enamel #8fa392", "moon_enamel #4f6256", "moon_enamel #d2571e"
CREAM = "moon_enamel #e6dfcd"
GRAY = "moon_enamel #6a716d"
ALUMINUM, STEEL, BRASS = "moon_metal #c4c9cb", "moon_metal #8f969a", "moon_metal #b8955a"
RUBBER = "moon_vinyl #1c1e1e"
COVE = "moon_cove"
EDGE = 0.11 # How wide the frames round doors are
HIGH = 2.9
SPRING, REACH = 2.35, 0.55 # Where the cove leaves the wall, and how far it comes out
WARM = ("galley", "bunks")


def mesh(points, faces, finish, crease=30):
    made = bpy.data.meshes.new("mesh")
    made.from_pydata([tuple(game(*p)) for p in points], [], faces)
    return sharpen(_plain(made, finish), crease)


def _plain(made, finish):
    return kit._add("mesh", made, finish)


def run(profile, a, c, out, finish, crease=40, closed=False):
    """A profile of (out from the wall, height) drawn along the floor plan from a to c. `out` is away from the wall."""
    n = len(profile)
    points = [(p[0] + out[0] * d, y, p[1] + out[1] * d) for p in (a, c) for d, y in profile]
    faces = [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n if closed else n - 1)]
    way = (c[0] - a[0], c[1] - a[1])
    if way[0] * out[1] - way[1] * out[0] > 0: # The front is on the side away from the wall.
        faces = [f[::-1] for f in faces]
    if closed:
        faces += [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))]
    made = mesh(points, faces, finish, crease)
    return tidy(made) if closed else made


def bolt(at, turn=(90, 0, 0), r=0.009, finish=STEEL):
    return lathe([(0, r * 0.55), (r * 0.62, r * 0.48), (r, 0)], finish, at, turn, sides=8)


def arch(w, h, r, steps=6):
    """The outline of a way through, from its foot on one side to that on the other."""
    out = [(w / 2, 0)]
    out += [(w / 2 - r + r * math.cos(a), h - r + r * math.sin(a)) for a in (math.pi / 2 * i / steps for i in range(steps + 1))]
    out += [(-x, y) for x, y in reversed(out)]
    return out


def facing(out):
    """The turn in degrees that lets a thing made to face +z look along `out` on the plan."""
    return (0, math.degrees(math.atan2(out[0], out[1])), 0)


# --- What the plan says

def openings():
    found = []
    for wall in PLAN["walls"]:
        (x0, z0), (x1, z1) = wall["from"], wall["to"]
        long = math.hypot(x1 - x0, z1 - z0)
        way = ((x1 - x0) / long, (z1 - z0) / long)
        for hole in wall.get("openings", []):
            found.append({**hole, "at": (x0 + way[0] * hole["at"], z0 + way[1] * hole["at"]), "way": way, "thick": wall.get("thickness", 0.2)})
    return found


HOLES = openings()


def sides(room):
    """The four sides of a room: a, c on the wall's face, the way into the room, and the openings with where they are along it."""
    x0, z0, x1, z1 = room["rect"]
    out = []
    for a, c, way in (((x0, z0), (x1, z0), (0, 1)), ((x1, z1), (x0, z1), (0, -1)), ((x0, z1), (x0, z0), (1, 0)), ((x1, z0), (x1, z1), (-1, 0))):
        thick = 0.2
        for wall in PLAN["walls"]:
            middle = ((a[0] + c[0]) / 2, (a[1] + c[1]) / 2)
            p, q = wall["from"], wall["to"]
            axis = 1 if way[0] == 0 else 0
            if p[axis] == q[axis] == a[axis] and min(p[1 - axis], q[1 - axis]) - 0.01 <= middle[1 - axis] <= max(p[1 - axis], q[1 - axis]) + 0.01 and not wall["id"].startswith(("lab_", "suits_", "living_", "control_partition")) or wall["id"] in ("lab_south", "lab_north") and p[1] == a[1] == c[1]:
                thick = wall.get("thickness", 0.2)
        face = thick / 2
        a2, c2 = (a[0] + way[0] * face, a[1] + way[1] * face), (c[0] + way[0] * face, c[1] + way[1] * face)
        long = math.hypot(c[0] - a[0], c[1] - a[1])
        along = ((c[0] - a[0]) / long, (c[1] - a[1]) / long)
        holes = []
        for hole in HOLES:
            off = (hole["at"][0] - a[0], hole["at"][1] - a[1])
            u = off[0] * along[0] + off[1] * along[1]
            if abs(off[0] * way[0] + off[1] * way[1]) < 0.01 and 0 < u < long:
                holes.append((u, hole))
        out.append({"a": a2, "c": c2, "way": way, "along": along, "long": long, "face": face, "holes": sorted(holes, key=lambda h: h[0])})
    return out


# --- Parts of a room

def coves(room, side):
    a, c, way, along = side["a"], side["c"], side["way"], side["along"]
    arc = [(REACH - REACH * math.cos(t), SPRING + (HIGH - SPRING) * math.sin(t)) for t in (math.pi / 2 * i / 10 for i in range(11))]
    a, c = [(p[0] + along[0] * s, p[1] + along[1] * s) for p, s in ((a, 0.05), (c, -0.05))]
    made = [run(arc, a, c, way, COVE, 60)]
    made.append(run([(0, 2.325), (0.030, 2.325), (0.040, 2.335), (0.040, 2.362), (0.030, 2.372), (0.002, 2.372)], a, c, way, ALUMINUM, 60))
    return made


# Which seams of a room's four sides (north, south, west, east, counted from the start in `sides`) carry a rib: those with
# nothing standing or hanging on them.
RIBS = {
    "suit_room": ((4, 6), (1, 4, 6, 9), (4,), ()), "laboratory": ((), (), (1, 4), (4, 6)),
    "galley": ((1, 9), (1, 5), (), (2, 6)), "bunks": ((9,), (1, 8), (1,), (2, 4, 6)),
    "control": ((1, 9), (1,), (1, 3, 5), (6,)), "works": ((1,), (), (), ()), "observatory": ((), (), (3, 5, 7), (3, 5)),
}


def ribs(room, number, side):
    """Pressed frames over the seams, from the floor up round the cove, 60 mm deep."""
    def line(off):
        up = [(off, 0.0), (off, SPRING)]
        rise = HIGH - SPRING
        return up + [(REACH - (REACH - off) * math.cos(t), SPRING + (rise - off) * math.sin(t)) for t in (math.pi / 2 * i / 10 for i in range(1, 11))]
    made, way = [], side["way"]
    turn = facing(way)
    count = max(round(side["long"] / 1.2), 1)
    for i in RIBS.get(room["id"], ((),) * 4)[number]:
        u = side["long"] / count * i
        at = (side["a"][0] + side["along"][0] * u, 0, side["a"][1] + side["along"][1] * u)
        paint = CREAM if room["id"] in WARM else WHITE
        # The section, seen from above: a flange on the panel, then the pressed channel.
        section = ((-0.062, 0.0), (-0.062, 0.012), (-0.036, 0.014), (-0.029, 0.054), (-0.021, 0.061), (0.021, 0.061), (0.029, 0.054), (0.036, 0.014), (0.062, 0.012), (0.062, 0.0))
        lines = [line(off) for _, off in section]
        points = [(at[0] + side["along"][0] * s + way[0] * lines[n][j][0], lines[n][j][1], at[2] + side["along"][1] * s + way[1] * lines[n][j][0]) for j in range(len(lines[0])) for n, (s, _) in enumerate(section)]
        wide = len(section)
        faces = [(j * wide + n, j * wide + n + 1, (j + 1) * wide + n + 1, (j + 1) * wide + n) for j in range(len(lines[0]) - 1) for n in range(wide - 1)]
        made.append(mesh(points, faces, paint, 35))
        for y in (0.35, 0.95, 1.55, 2.15):
            for s in (-0.046, 0.046):
                made.append(bolt((at[0] + side["along"][0] * s + way[0] * 0.013, y, at[2] + side["along"][1] * s + way[1] * 0.013), (90, turn[1], 0), 0.007))
    return made


def kicks(room, side):
    made, cursor = [], 0.05
    stops = [(u - h["width"] / 2 - (EDGE if h["id"] != "elevator" else 0.02), u + h["width"] / 2 + (EDGE if h["id"] != "elevator" else 0.02)) for u, h in side["holes"] if h.get("sill", 0) < 0.12]
    for start, end in stops + [(side["long"] - 0.05, 0)]:
        if start - cursor > 0.03:
            spot = lambda u: (side["a"][0] + side["along"][0] * u, side["a"][1] + side["along"][1] * u)
            made.append(run([(0, 0), (0.030, 0), (0.021, 0.012), (0.018, 0.03), (0.018, 0.108), (0.012, 0.118), (0, 0.120)], spot(cursor), spot(start), side["way"], RUBBER, 40))
        cursor = end
    return made


def frame(hole, way, face, deep):
    """Round a way through: a casing on this side, and a lining if `deep`."""
    x, z = hole["at"]
    w, h = hole["width"], hole["height"]
    turn = facing(way)
    spin = lambda px, py, pz: (x + way[0] * pz + way[1] * px, py, z + way[1] * pz - way[0] * px)
    is_door = hole["kind"] == "door"
    casing = WHITE if not is_door else SAGE
    made = [cut_out(arch(w + 2 * EDGE, h + EDGE, 0.20) + arch(w - 0.03, h - 0.015, 0.13)[::-1], 0.026, casing, spin(0, 0, face + 0.012), turn, r=0.007)]
    # A raised rim, the part a boot or a shoulder meets
    made.append(cut_out(arch(w + 0.055, h + 0.028, 0.155) + arch(w - 0.03, h - 0.015, 0.13)[::-1], 0.044, ALUMINUM, spin(0, 0, face + 0.012), turn, r=0.008))
    if deep:
        square = [(w / 2 + 0.004, -0.001), (w / 2 + 0.004, h + 0.004), (-w / 2 - 0.004, h + 0.004), (-w / 2 - 0.004, -0.001)]
        made.append(cut_out(square + arch(w - 0.024, h - 0.012, 0.128)[::-1], face * 2 + 0.01, GRAY, spin(0, 0, 0), turn))
        if is_door:
            made.append(cut_out(arch(w - 0.02, h - 0.01, 0.126) + arch(w - 0.045, h - 0.022, 0.115)[::-1], 0.016, RUBBER, spin(0, 0, 0), turn, r=0.004))
        made.append(box((w - 0.02, 0.007, face * 2 + 0.09), spin(0, 0, 0), STEEL, 0.003, turn, 1))
        made += [bolt(spin(px, 0.007, pz), (0, 0, 0), 0.007) for px in (-w / 2 + 0.07, 0, w / 2 - 0.07) for pz in (-face, face)]
    steps = max(3, round(h / 0.33))
    for i in range(steps):
        y = 0.12 + (h - 0.24) * i / (steps - 1)
        made += [bolt(spin(s * (w / 2 + 0.075), y, face + 0.024), (90, turn[1], 0)) for s in (-1, 1)]
    made += [bolt(spin(px, h + 0.075, face + 0.024), (90, turn[1], 0)) for px in (-w * 0.3, 0, w * 0.3)]
    return made


def port(hole, way, face, room):
    """A port from inside: a bolted ring with round corners, a deep lining, the gasket and a ledge."""
    x, z = hole["at"]
    w, h, y = hole["width"], hole["height"], hole["sill"] + hole["height"] / 2
    turn = facing(way)
    spin = lambda px, py, pz: (x + way[0] * pz + way[1] * px, py, z + way[1] * pz - way[0] * px)
    r = 0.15
    made = [cut_out(rounded(w + 0.16, h + 0.16, r + 0.08), 0.03, CREAM if room in WARM else WHITE, spin(0, y, face + 0.013), turn, r=0.008, holes=[rounded(w - 0.10, h - 0.10, r)])]
    made.append(cut_out(rounded(w - 0.01, h - 0.01, r + 0.035), 0.05, ALUMINUM, spin(0, y, face + 0.018), turn, r=0.010, holes=[rounded(w - 0.105, h - 0.105, r)]))
    made.append(cut_out(rounded(w + 0.006, h + 0.006, 0.01), face * 2 + 0.012, GRAY, spin(0, y, 0), turn, holes=[rounded(w - 0.102, h - 0.102, r)]))
    made.append(cut_out(rounded(w - 0.09, h - 0.09, r), 0.075, RUBBER, spin(0, y, 0), turn, r=0.010, holes=[rounded(w - 0.145, h - 0.145, r - 0.02)]))
    ring = rounded(w + 0.075, h + 0.075, r + 0.045, steps=2)
    whole = sum(math.dist(p, q) for p, q in zip(ring, ring[1:] + ring[:1]))
    count = round(whole / 0.16)
    for i in range(count):
        left = whole * i / count
        for p, q in zip(ring, ring[1:] + ring[:1]):
            step = math.dist(p, q)
            if left <= step:
                t = left / step
                made.append(bolt(spin(p[0] + (q[0] - p[0]) * t, y + p[1] + (q[1] - p[1]) * t, face + 0.027), (90, turn[1], 0), 0.0085))
                break
            left -= step
    made.append(box((w + 0.12, 0.05, 0.115), spin(0, hole["sill"] - 0.012, face + 0.055), ALUMINUM, 0.012, turn, 3)) # Over the generator's sill
    made += [box((0.03, 0.09, 0.08), spin(s * (w / 2 - 0.12), hole["sill"] - 0.095, face + 0.035), ALUMINUM, 0.008, turn) for s in (-1, 1)]
    return made


# --- Overhead

def duct(path, r=0.125, finish=WHITE, rings=0.6, hangers=True, ends=True):
    """A round air duct along places, with a bead at every joint and straps to the ceiling."""
    made = [tube(path, r, finish, sides=24, caps=ends)]
    for p, q in zip(path, path[1:]):
        long = math.dist(p, q)
        way = [(b - a) / long for a, b in zip(p, q)]
        if abs(way[1]) > 0.5:
            continue
        turn = (90, math.degrees(math.atan2(way[0], way[2])), 0)
        count = max(1, round(long / rings))
        for i in range(count + 1):
            at = tuple(a + w * long * i / count for a, w in zip(p, way))
            made.append(lathe([(r, -0.012), (r + 0.011, 0), (r, 0.012)], ALUMINUM, at, turn, sides=24, crease=70))
            if hangers and i % 2 == 1 and at[1] + r < HIGH:
                made += [tube([(at[0] + s * way[2] * (r + 0.012), at[1], at[2] - s * way[0] * (r + 0.012)), (at[0] + s * way[2] * (r + 0.012), HIGH, at[2] - s * way[0] * (r + 0.012))], 0.004, STEEL, sides=6) for s in (-1, 1)]
    return made


def elbow(p, q, s, r=0.25, steps=6):
    """Points that round the corner at q."""
    a = Vector(p) - Vector(q)
    c = Vector(s) - Vector(q)
    a, c = a.normalized() * r, c.normalized() * r
    middle = Vector(q) + a + c
    return [tuple(middle - a * math.sin(t) - c * math.cos(t)) for t in (math.pi / 2 * (steps - i) / steps for i in range(steps, -1, -1))][::1]


def collar(at, way, r=0.125):
    """Where a duct goes into a wall or a cove."""
    turn = (90, math.degrees(math.atan2(way[0], way[1])), 0)
    return [lathe([(r, 0), (r + 0.055, 0), (r + 0.055, 0.010), (r + 0.045, 0.018), (r + 0.015, 0.022), (r + 0.010, 0.05), (r, 0.052)], ALUMINUM, at, turn, sides=28)]


def register(at, way, wide=0.34, down=False):
    """An air outlet with slats, on the side or underside of a duct."""
    turn = facing(way)
    x, y, z = at
    spin = lambda px, py, pz: (x + way[0] * pz + way[1] * px, y + py, z + way[1] * pz - way[0] * px)
    made = [cut_out(rounded(wide, 0.13, 0.02), 0.05, ALUMINUM, spin(0, 0, 0), turn, r=0.006, holes=[rounded(wide - 0.05, 0.085, 0.012)]), box((wide - 0.05, 0.085, 0.004), spin(0, -0.042, -0.015), "moon_enamel #1b1d1e", 0, turn)]
    made += [box((wide - 0.05, 0.003, 0.026), spin(0, -0.030 + 0.0195 * i, 0.0), ALUMINUM, 0.001, (30, turn[1], 0), 1) for i in range(4)]
    return made


CABLES = ("#24282a r0.55", "#24282a r0.55", "#7d3c22 r0.55", "#c9c6b8 r0.55", "#3f5548 r0.55")


def tray(a, c, y=2.62, wide=0.26, cables=9, seed=1):
    """A ladder tray under the ceiling, with cables lying in it."""
    import random
    luck = random.Random(seed)
    long = math.dist(a, c)
    way = ((c[0] - a[0]) / long, (c[1] - a[1]) / long)
    side = (-way[1], way[0])
    spot = lambda u, v, h: (a[0] + way[0] * u + side[0] * v, h, a[1] + way[1] * u + side[1] * v)
    turn = facing(way)
    made = []
    for s in (-1, 1):
        made.append(box((0.012, 0.055, long), spot(long / 2, s * wide / 2, y), ALUMINUM, 0.003, turn, 1))
    made += [box((wide, 0.012, 0.022), spot(0.12 + 0.25 * i, 0, y + 0.004), ALUMINUM, 0, turn) for i in range(int((long - 0.1) / 0.25) + 1)]
    count = max(2, round(long / 1.5) + 1)
    for i in range(count):
        u = 0.25 + (long - 0.5) * i / (count - 1)
        made += [tube([spot(u, s * (wide / 2 + 0.012), y - 0.01), spot(u, s * (wide / 2 + 0.012), HIGH)], 0.004, STEEL, sides=6) for s in (-1, 1)]
        made.append(box((wide + 0.05, 0.018, 0.03), spot(u, 0, y - 0.018), STEEL, 0.003, turn, 1))
    for i in range(cables):
        r = luck.choice((0.006, 0.008, 0.011))
        v = (i - (cables - 1) / 2) * (wide - 0.05) / cables
        steps = max(2, round(long / 0.7))
        path = [spot(long * k / steps, v + luck.uniform(-0.012, 0.012), y + 0.018 + r + (0.012 if i % 3 == 0 else 0) + luck.uniform(0, 0.004)) for k in range(steps + 1)]
        made.append(tube(path, r, luck.choice(CABLES), sides=6, caps=False))
    return made


def pipe(path, r, finish, straps=1.4, bands=()):
    """A pipe with clamps. `bands` are colors painted round it, which say what it carries."""
    made = [tube(path, r, finish, sides=12)]
    for p, q in zip(path, path[1:]):
        long = math.dist(p, q)
        if long < 0.8:
            continue
        way = [(b - a) / long for a, b in zip(p, q)]
        turn = (90, math.degrees(math.atan2(way[0], way[2])), 0)
        for i in range(max(1, int(long / straps))):
            at = tuple(a + w * (0.4 + i * straps) for a, w in zip(p, way))
            made.append(lathe([(r, -0.012), (r + 0.005, -0.012), (r + 0.005, 0.012), (r, 0.012)], STEEL, at, turn, sides=12))
            for k, color in enumerate(bands):
                on = tuple(a + w * (0.55 + i * straps + 0.05 * k) for a, w in zip(p, way))
                made.append(lathe([(r + 0.0006, -0.02), (r + 0.0006, 0.02)], color, on, turn, sides=12))
    return made


Y = 2.655 # The middle of the ducts


def overhead(id):
    """The air comes from the works, over the tubes, and goes along each room. Cables run beside it."""
    out = []
    if id == "works":
        out += duct([(9.0, Y, -5.6), *elbow((9.0, Y, -5.6), (9.0, Y, -3.3), (6.1, Y, -3.3)), (6.1, Y, -3.3)]) + collar((6.32, Y, -3.3), (1, 0))
        out += register((7.6, Y, -3.3 - 0.13), (0, -1)) + tray((11.6, -2.75), (6.1, -2.75), seed=2) + tray((9.75, -10.7), (9.75, -2.9), seed=3, y=2.60)
    elif id == "east_tube":
        out += duct([(5.9, Y, -3.3), (5.45, Y, -3.3)], hangers=False) + duct([(5.3, Y, -3.9), (5.3, Y, 1.2)], hangers=False) + collar((5.3, Y, -3.88), (0, 1)) + collar((5.3, Y, 1.18), (0, -1))
        out += tray((4.72, -3.9), (4.72, 1.2), wide=0.2, cables=7, seed=4)
    elif id == "west_tube":
        out += duct([(-5.3, Y, -3.9), (-5.3, Y, 1.2)], hangers=False) + collar((-5.3, Y, -3.88), (0, 1)) + collar((-5.3, Y, 1.18), (0, -1))
        out += tray((-4.72, -3.9), (-4.72, 1.2), wide=0.2, cables=6, seed=5)
    elif id == "suit_room":
        out += duct([(5.3, Y, 1.3), *elbow((5.3, Y, 1.4), (5.3, Y, 2.25), (4, Y, 2.25)), *elbow((-4, Y, 2.25), (-5.3, Y, 2.25), (-5.3, Y, 1.4)), (-5.3, Y, 1.3)])
        for x in (-2.7, 0.0, 2.7):
            out += register((x, Y, 2.25 + 0.13), (0, 1))
        out += tray((5.8, 2.60), (-5.8, 2.60), seed=6)
    elif id == "laboratory":
        out += duct([(5.3, Y, -4.0), *elbow((5.3, Y, -4.0), (5.3, Y, -4.95), (4, Y, -4.95)), *elbow((-4, Y, -4.95), (-5.3, Y, -4.95), (-5.3, Y, -4.0)), (-5.3, Y, -4.0)])
        for x in (-2.7, 0.0, 2.7):
            out += register((x, Y, -4.95 - 0.13), (0, -1))
        out += tray((-5.8, -5.35), (5.8, -5.35), seed=7)
    elif id == "control":
        out += duct([(6.0, Y, 0.55), (16.9, Y, 0.55)]) + collar((6.32, Y, 0.55), (1, 0))
        for x in (9.6, 12.6, 15.6):
            out += register((x, Y, 0.55 + 0.13), (0, 1))
        out += tray((6.1, 0.95), (17.4, 0.95), cables=12, wide=0.32, seed=8)
    elif id == "galley":
        out += duct([(-6.0, Y, 0.80), (-16.9, Y, 0.80)], finish=CREAM) + collar((-6.32, Y, 0.80), (-1, 0))
        for x in (-8.4, -11.4, -14.4):
            out += register((x, Y, 0.80 + 0.13), (0, 1))
    elif id == "bunks":
        out += duct([(-6.0, Y, -2.95), (-15.6, Y, -2.95)], finish=CREAM) + collar((-6.32, Y, -2.95), (-1, 0))
        for x in (-8.4, -11.4, -14.4):
            out += register((x, Y, -2.95 - 0.13), (0, -1))
    elif id == "observatory":
        out += duct([(12.0, Y, -2.3), (14.0, Y, -2.3)], finish=DARK) + collar((12.32, Y, -2.3), (1, 0)) + register((13.3, Y, -2.3 + 0.13), (0, 1))
    return out


# --- The tubes

HOOPS = (-3.3, -1.75, -0.65, 0.93)


def hoop(x, z, half=0.9):
    """A rib round the whole section of a tube."""
    def section(back):
        w, top, r = half - back, HIGH - back, REACH - back * 0.4
        out = [(w, 0.0), (w, top - r)]
        out += [(w - r + r * math.cos(t), top - r + r * math.sin(t)) for t in (math.pi / 2 * i / 10 for i in range(1, 11))]
        return out + [(-px, py) for px, py in reversed(out)]
    outer, inner = section(-0.01), section(0.05)
    made = [cut_out(outer + inner[::-1], 0.075, WHITE, (x, 0, z), r=0.010), cut_out(section(0.044) + section(0.056)[::-1], 0.03, ALUMINUM, (x, 0, z), r=0.003)]
    return made


def tube_things(room):
    x0, z0, x1, z1 = room["rect"]
    x, west = (x0 + x1) / 2, x0 < 0
    made = []
    for z in HOOPS:
        made += hoop(x, z)
    inner = -1 if not west else 1 # Toward the elevator, where the wall has no doors
    rx = x + inner * (0.9 - 0.105)
    path = [(rx + inner * 0.10, 0.98, -3.62), (rx, 0.98, -3.55), (rx, 0.98, 1.0), (rx + inner * 0.10, 0.98, 1.07)]
    made.append(tube(path, 0.018, ORANGE, sides=14, smooth=5))
    for z in (-3.05, -2.4, -1.2, 0.1, 0.72):
        made += [tube([(rx, 0.965, z), (rx + inner * 0.03, 0.93, z), (rx + inner * 0.105, 0.93, z)], 0.008, STEEL, sides=8, smooth=3), lathe([(0, 0.008), (0.026, 0.008), (0.03, 0.004), (0.03, 0)], STEEL, (rx + inner * 0.105, 0.93, z), (90, 90 if inner < 0 else -90, 0), sides=14)]
    for s in (-1, 1): # Strips that hold the grating down
        made.append(box((0.05, 0.010, 5.06), (x + s * 0.62, 0, -1.35), ALUMINUM, 0.003, steps=1))
        made += [bolt((x + s * 0.62, 0.010, -3.7 + 0.47 * i), (0, 0, 0), 0.006) for i in range(11)]
    return made


# --- What is exported

def room_model(room):
    start()
    id, things = room["id"], []
    for number, side in enumerate(sides(room)):
        things += coves(room, side) + kicks(room, side) + ribs(room, number, side)
        for u, hole in side["holes"]:
            if hole["kind"] == "window":
                things += port(hole, side["way"], side["face"], id)
            elif hole["id"] not in ("elevator", "inner_hatch", "outer_hatch"):
                things += frame(hole, side["way"], side["face"], side["way"][0] + side["way"][1] > 0)
    if id.endswith("tube"):
        things += tube_things(room)
    things += overhead(id)
    export(f"{MODELS}{id}.glb", {"trim": things}, baked=True, lods=True)


def lamps():
    """Housings for the ceiling's light panels, whose lit part hangs 20 mm under the ceiling. The origin is the ceiling."""
    start()
    nodes = {}
    for name, w, d in (("long", 1.2, 0.3), ("tube", 0.9, 0.3), ("middle", 0.6, 0.3), ("square", 0.3, 0.3)):
        W, D, T = w + 0.13, d + 0.13, 0.075
        things = [cut_out(rounded(W, D, 0.045), T, WHITE, (0, -T / 2, 0), (90, 0, 0), r=0.014, holes=[rounded(w - 0.01, d - 0.01, 0.025)])]
        things.append(cut_out(rounded(w + 0.03, d + 0.03, 0.035), 0.012, ALUMINUM, (0, -T - 0.001, 0), (90, 0, 0), r=0.004, holes=[rounded(w - 0.02, d - 0.02, 0.022)]))
        count = max(1, round(w / 0.15))
        for i in range(1, count): # Blades across, that keep the glare from the eyes
            things.append(box((0.005, 0.042, d), (-w / 2 + w * i / count, -0.070, 0), ALUMINUM, 0.0015, steps=1))
        for k in ((-0.05, 0.05) if d > 0.2 else (0,)):
            things.append(box((w, 0.042, 0.005), (0, -0.070, k), ALUMINUM, 0.0015, steps=1))
        things += [bolt((sx * (w / 2 + 0.032), -T - 0.001, sz * (d / 2 + 0.032)), (180, 0, 0), 0.007) for sx in (-1, 1) for sz in (-1, 1)]
        nodes[name] = things
    export(f"{MODELS}lamps.glb", nodes, baked=True)


def door():
    """The leaf of an inside door, 0.95 m by 2.1. The origin is the middle of its foot, with the hinges at -x."""
    start()
    w, h, t = 0.915, 2.075, 0.044
    win = (0.10, 1.56, 0.24, 0.44) # The window's middle, width and height
    hole = rounded(win[2], win[3], 0.07, win[0] * 0, win[1])
    full = arch(w, h, 0.11)
    things = [cut_out(full, t, SAGE, (0, 0.012, 0), r=0.010, holes=[hole])]
    for s in (-1, 1):
        turn = (0, 0 if s > 0 else 180, 0)
        z = s * t / 2
        spin = lambda px, py, pz: (px * s, py, z + s * pz)
        # Pressed rims: one round the leaf and one round each field
        def rim(outline, wide, deep, finish, at=(0, 0, 0)):
            return cut_out(outline[0], deep, finish, spin(at[0], at[1], deep * 0.3), turn, r=deep * 0.42, holes=[outline[1]])
        things.append(rim((rounded(w - 0.11, 0.55, 0.05, 0, 0.60), rounded(w - 0.145, 0.515, 0.036, 0, 0.60)), 0, 0.016, SAGE))
        things.append(rim((rounded(w - 0.11, 0.78, 0.05, 0, 1.58), rounded(w - 0.145, 0.745, 0.036, 0, 1.58)), 0, 0.016, SAGE))
        # The window's ring and gasket
        things.append(cut_out(rounded(win[2] + 0.085, win[3] + 0.085, 0.105, 0, win[1]), 0.020, ALUMINUM, spin(0, 0.012, 0.004), turn, r=0.007, holes=[rounded(win[2] + 0.006, win[3] + 0.006, 0.07, 0, win[1])]))
        things.append(cut_out(rounded(win[2] + 0.018, win[3] + 0.018, 0.075, 0, win[1]), 0.016, RUBBER, spin(0, 0.012, -0.003), turn, r=0.006, holes=[rounded(win[2] - 0.022, win[3] - 0.022, 0.058, 0, win[1])]))
        for i in range(12):
            a = math.tau * i / 12 + 0.26
            c, q = math.cos(a), math.sin(a)
            far = min((win[2] / 2 + 0.028) / max(abs(c), 1e-3), (win[3] / 2 + 0.028) / max(abs(q), 1e-3))
            corner = abs(c * far) > win[2] / 2 - 0.02 and abs(q * far) > win[3] / 2 - 0.02
            far *= 0.93 if corner else 1.0
            things.append(bolt(spin(c * far, win[1] + 0.012 + q * far, 0.013), (90, turn[1], 0), 0.006))
        # A plate against boots
        things.append(box((w - 0.07, 0.22, 0.004), spin(0, 0.045, 0.001), ALUMINUM, 0.0015, turn, 1))
        things += [bolt(spin(px, py, 0.003), (90, turn[1], 0), 0.005) for px in (-0.40, -0.2, 0, 0.2, 0.40) for py in (0.062, 0.248)]
        # The lever, on the free side, with its plate
        hx = (w / 2 - 0.085) * s
        things.append(cut_out(rounded(0.085, 0.25, 0.035, hx, 1.03), 0.010, ALUMINUM, spin(0, 0, 0.004), turn, r=0.004))
        things += [bolt(spin(hx, y, 0.009), (90, turn[1], 0), 0.005) for y in (0.93, 1.13)]
        things.append(lathe([(0.024, 0), (0.024, 0.012), (0.017, 0.018), (0.014, 0.045), (0, 0.045)], STEEL, spin(hx, 1.04, 0.008), (90, turn[1], 0), sides=20))
        things.append(tube([spin(hx, 1.04, 0.050), spin(hx - 0.03 * s, 1.04, 0.056), spin(hx - 0.15 * s, 1.035, 0.056), spin(hx - 0.175 * s, 1.032, 0.046)], 0.0115, ORANGE, sides=12, smooth=5))
    # Hinges
    for y in (0.30, 1.05, 1.80):
        things.append(lathe([(0, -0.066), (0.010, -0.064), (0.014, -0.058), (0.014, -0.02), (0.012, -0.018), (0.014, -0.016), (0.014, 0.018), (0.012, 0.020), (0.014, 0.022), (0.014, 0.058), (0.010, 0.064), (0, 0.066)], STEEL, (-0.472, y, 0), sides=14))
        things += [box((0.055, 0.10, 0.006), (-0.44, y - 0.05, s * (t / 2 + 0.001)), STEEL, 0.002, steps=1) for s in (-1, 1)]
    pane = [box((win[2] + 0.01, win[3] + 0.01, 0.010), (0, win[1] + 0.012 - (win[3] + 0.01) / 2, 0), "#a9b7ac r0.35 g0.12", 0)]
    export(f"{MODELS}door.glb", {"leaf": things, "pane": pane})


if __name__ == "__main__":
    wanted = sys.argv[1:]
    for room in PLAN["rooms"]:
        if room["id"] != "airlock" and (not wanted or room["id"] in wanted):
            room_model(room)
    for name, make in (("lamps", lamps), ("door", door)):
        if not wanted or name in wanted:
            make()
    import slim
    for path in sorted(slim.FOLDER.glob("*.glb")):
        slim.slim(path)
