"""What the rest stop's models share: moldings run round a corner, screws, knobs and paints."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "blender"))
from kit import *
from kit import _add, _linear

OUT = "art/models/reststop_%s/%s.glb"
TEAL = "reststop_enamel #0f6664"
WHITE = "reststop_enamel #d9dfdc"
WALNUT = "reststop_veneer #6b4326"
PALE = "reststop_veneer #9a6a42"
CHROME = "#cfd4d4 r0.28 m1"
STEEL = "#a9b1b2 r0.28 m1"
BRASS = "#caa468 r0.28 m1"
DARK = "#14181a r0.5"
RUBBER = "#17191a r0.5"


def trim(path, profile, finish, up=(0, 0, 1), closed=False):
    """A molding along a path of places, mitered at each corner. The profile is (out, up): `up` stands on
    the plane the path lies in, and `out` is to the right of the way it runs, seen from the tip of `up`."""
    spots = [Vector(p) for p in path]
    up = Vector(up).normalized()
    count = len(spots)
    rings = []
    for i, spot in enumerate(spots):
        before = (spot - spots[i - 1]).normalized() if closed or i else None
        after = (spots[(i + 1) % count] - spot).normalized() if closed or i < count - 1 else None
        ways = [w for w in (before, after) if w is not None]
        outs = [w.cross(up) for w in ways]
        middle = sum(outs, Vector()).normalized()
        middle /= max(.2, middle.dot(outs[0]))
        rings.append([spot + middle * o + up * u for o, u in profile])
    dots = [tuple(game(*p)) for ring in rings for p in ring]
    n = len(profile)
    faces = []
    for i in range(count if closed else count - 1):
        j = (i + 1) % count
        faces += [(i * n + k, i * n + (k + 1) % n, j * n + (k + 1) % n, j * n + k) for k in range(n)]
    if not closed:
        faces += [tuple(range(n)), tuple(range((count - 1) * n, count * n))]
    mesh = bpy.data.meshes.new("trim")
    mesh.from_pydata(dots, [], faces)
    made = _add("trim", mesh, finish)
    tidy(made)
    return sharpen(made, 40)


def screw(at, finish=CHROME, turn=(90, 0, 0), size=.0035):
    """A dome head."""
    return lathe([(size, 0), (size * .8, size * .35), (0, size * .5)], finish, at, turn, sides=8)


def screws(places, finish=CHROME, turn=(90, 0, 0), size=.0035):
    return [screw(p, finish, turn, size) for p in places]


def knob(at, front, finish=BRASS, key=True, sides=28):
    """A knob with its rose. `front` is 1 for the +Z side and -1 for the other."""
    turn = (90 * front, 0, 0)
    out = [
        lathe([(0, 0), (.034, 0), (.034, .003), (.031, .0065), (.021, .009), (.0125, .0105), (.0115, .026), (.0150, .030), (.0245, .037),
               (.0275, .046), (.0262, .055), (.0215, .061), (.0135, .0635), (.0125, .062), (0, .062)], finish, at, turn, sides=sides),
    ]
    x, y, z = at
    if key:
        out.append(lathe([(.0085, .0), (.0085, .0645), (.0075, .0652), (0, .0652)], STEEL, at, turn, sides=16))
        out.append(box((.0017, .008, .001), (x, y - .004, z + front * .0654), DARK))
    else:
        out.append(box((.004, .013, .008), (x, y - .0065, z + front * .066), finish, r=.0012))
    return out


def deadbolt(at, front, finish=BRASS, key=True):
    turn = (90 * front, 0, 0)
    x, y, z = at
    if key:
        return [lathe([(0, 0), (.029, 0), (.029, .004), (.024, .013), (.015, .0145), (.0135, .013), (0, .013)], finish, at, turn, sides=28),
                lathe([(.0105, .010), (.0105, .0145), (0, .0145)], STEEL, at, turn, sides=16), box((.0018, .0095, .001), (x, y - .0047, z + front * .0146), DARK)]
    return [lathe([(0, 0), (.029, 0), (.029, .004), (.025, .008), (0, .009)], finish, at, turn, sides=28),
            box((.036, .011, .016), (x, y - .0055, z + front * .016), finish, r=.003)]


def hinge(y, finish=STEEL):
    """Its pin at x = 0 beyond the back of a leaf, with the plate let into the edge."""
    out = [lathe([(0, -.049), (.0045, -.049), (.0052, -.047), (.0052, .047), (.0045, .049), (0, .049)], finish, (-.001, y, -.0275), sides=10)]
    out += [lathe([(.0055, -.0006), (.0055, .0006)], DARK, (-.001, y + k * .019, -.0275), sides=10) for k in (-1.5, -.5, .5, 1.5)]
    out.append(box((.0015, .098, .036), (.0045, y - .049, -.006), finish))
    return out


def plain(thing):
    """Keeps `far` from shading a large flat part, whose few points would smear it."""
    thing["plain"] = True
    return thing


def far(things, reach=.045, strength=.45):
    """Darkens seams, as they are at the end of a room."""
    kept = {t.name: [tuple(d.color) for d in t.data.color_attributes["Color"].data] for t in things if t.get("plain")}
    shade(things, reach=reach, strength=strength, rays=20)
    for thing in things:
        if thing.name in kept:
            for dot, color in zip(thing.data.color_attributes["Color"].data, kept[thing.name]):
                dot.color = color
    return things


def along(thing, axis="x", scale=1.0):
    """Lays wood with its grain along x or z instead of upright."""
    lay(thing, scale)
    for loop in thing.data.uv_layers.active.data:
        loop.uv = (loop.uv[1], loop.uv[0])
    return thing
