"""What the secret lab's machines are put together from: doors, louvers, pulls, knobs, meters, screws and rails.

Used by physics_models.py and signals_models.py, on top of tools/blender/kit.py. Every part faces +Z unless it is
turned. A part's `x, y` is the middle of its underside and `z` the face it stands on. Each function gives a list of things.
"""
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path[:0] = [str(ROOT / "tools/blender"), str(ROOT / "tools/reststop/models")]
from kit import *
import kit
from parts import profile, solid

SAND, IVORY, STONE, DUN = (f"lab_model_enamel {c}" for c in ("#bda880", "#e8e3d1", "#94928a", "#a4916b"))
YELLOW, MAGENTA, RED, GREEN, GRAY = (f"lab_model_enamel {c}" for c in ("#e0b01c", "#a81f6b", "#b03426", "#5b6b56", "#6a6d6a"))
ALUMINUM, STEEL, BRASS, COPPER = (f"lab_model_steel {c}" for c in ("#c8cbcc", "#8c9193", "#b8924c", "#b0713c"))
LEAD = "#7c7f84 r0.6 m0.3"
BLACK = "lab_model_crackle #2e3032"
OAK, DARK_OAK, LEATHER, CANVAS = "lib_model_oak #ffdcb0", "lib_model_oak #8c6644", "lib_model_leather ", "lib_model_cloth #b3a78b"
RUBBER, SHADOW, PAPER, BAKELITE, CHROME = "#1a1a1b r0.9", "#0e0d0c r0.9", "#e6dfc9 r0.9", "#17130f r0.3", "#d4d7d8 r0.15 m1"
WHITE = "#efe9d8 r0.3"


def place(things, at=(0, 0, 0), turn=(0, 0, 0)):
    """Moves a group of things as one."""
    by = Matrix.Translation(game(*at)) @ turned(*turn)
    for thing in things:
        thing.matrix_world = by @ thing.matrix_world
    bpy.context.view_layer.update()
    return things


def block(w, h, d, x, y, z, finish, r=.004, turn=(0, 0, 0), steps=1):
    """A box with its edges eased, its underside's middle at x, y, z."""
    return [box((w, h, d), (x, y, z), finish, r if min(w, h, d) >= .013 and max(w, h, d) >= .04 else 0, turn, steps)]


def plate(w, h, t, x, y, z, finish, r=.003):
    """A plate that lies on the face z."""
    return block(w, h, t, x, y, z + t / 2, finish, r)


def rod(a, b_, radius, finish, sides=8):
    return [tube([a, b_], radius, finish, sides=sides)]


def spun(outline, finish, x, y, z, way="y", sides=20):
    """A lathe standing up, or toward +Z ("z"), +X ("x") or -X ("-x")."""
    return [lathe(outline, finish, (x, y, z), {"y": (0, 0, 0), "z": (90, 0, 0), "x": (0, 0, -90), "-x": (0, 0, 90)}[way], sides)]


def screws(places, z, finish=STEEL, r=.0055):
    return [lathe([(r, 0), (r * .8, r * .45), (0, r * .5)], finish, (x, y, z), (90, 0, 0), 6) for x, y in places]


def corner_screws(w, h, x, y, z, inset=.013, finish=STEEL, r=.0055):
    return screws([(x + s * (w / 2 - inset), v) for s in (-1, 1) for v in (y + inset, y + h - inset)], z, finish, r)


def door(w, h, x, y, z, finish, t=.014, gap=.004, r=.004):
    """A door or a drawer's front that stands a little out of a dark gap."""
    return plate(w + gap * 2, h + gap * 2, .002, x, y - gap, z, SHADOW, 0) + plate(w, h, t, x, y, z + .001, finish, r)


def louvers(w, n, x, y, z, finish, step=.024):
    """Vents pressed out of a sheet, open below."""
    q = []
    for i in range(n):
        low = y + i * step
        q.append(profile([(0, low + .003), (.008, low + .003), (.0065, low + .009), (0, low + .018)], w, finish, (x, 0, z), closed=True, smooth=10))
        q += plate(w * .98, .003, .0012, x, low, z, SHADOW, 0)
    return q


def slots(w, n, x, y, z, step=.02, high=.007):
    """Long dark cuts through a panel."""
    return [thing for i in range(n) for thing in plate(w, high, .0012, x, y + i * step, z, SHADOW, 0)]


def pull(x, y, z, long=.11, upright=False, finish=CHROME, out=.028, r=.0045):
    """A bent wire handle around x, y."""
    h = long / 2
    line = [(-h, 0), (-h, out * .7), (-h + out * .35, out), (h - out * .35, out), (h, out * .7), (h, 0)]
    return [tube([(x, y + a, z + c) if upright else (x + a, y, z + c) for a, c in line], r, finish, sides=6)]


def latch(x, y, z, finish=ALUMINUM):
    """A quarter-turn latch with a small wing."""
    return spun([(.017, 0), (.017, .004), (.012, .007), (0, .007)], finish, x, y, z, "z", 14) + block(.008, .034, .012, x, y - .017, z + .012, finish, .003)


def hinges(x, ys, z, long=.055, finish=STEEL):
    return [t for y in ys for t in spun([(0, 0), (.0065, 0), (.0065, long), (0, long)], finish, x, y - long / 2, z, "y", 8)]


def knob(x, y, z, r, finish=BAKELITE):
    """A knob with a skirt and a white line. It does not turn."""
    q = spun([(r * 1.2, 0), (r * 1.15, r * .14), (r * .84, r * .26), (r * .78, r * .8), (r * .66, r * .9), (0, r * .9)], finish, x, y, z, "z", 16)
    q += spun([(r * .42, 0), (r * .42, r * .06), (0, r * .06)], ALUMINUM, x, y, z + r * .9, "z", 12)
    return q + block(r * .1, r * .36, r * .03, x, y + r * .8, z + r * .16, WHITE, 0)


def meter(x, y, z, w=.11, h=.085, part=.4):
    """A small instrument: a black case, a pale face and a needle."""
    q = [cut_out(rounded(w, h, .01, steps=3), .02, BAKELITE, (x, y + h / 2, z + .01), r=.003, holes=[rounded(w * .84, h * .56, .005, 0, h * .12, 2)])]
    q += plate(w * .86, h * .6, .006, x, y + h * .32, z, WHITE, 0)
    a = math.radians(48 - 96 * part)
    q += block(.0016, h * .5, .001, x, y + h * .34, z + .008, RUBBER, 0)
    q[-1].matrix_world = Matrix.Translation(game(x, y + h * .34, z + .008)) @ turned(0, 0, math.degrees(a))
    return q + spun([(.007, 0), (.006, .003), (0, .003)], BAKELITE, x, y + h * .2, z + .02, "z", 8)


def bezel(w, h, x, y, z, finish=BLACK, bar=.022, t=.022, corner=.03):
    """A frame around an opening w by h with its middle at x, y."""
    return [cut_out(rounded(w + bar * 2, h + bar * 2, corner + bar * .6, steps=4), t, finish, (x, y, z + t / 2), r=min(.005, t * .3), holes=[rounded(w, h, corner, steps=4)])]


def foot(x, z, r=.022, h=.05):
    return spun([(0, 0), (r, 0), (r, .008), (r * .5, .013), (r * .36, .016), (r * .36, h), (0, h)], STEEL, x, 0, z, "y", 10)


def flange(x, y, z, r=.05, finish=STEEL, bolts_=4, way="y"):
    """A round foot of a post with its bolts."""
    q = spun([(r, 0), (r, .008), (r * .9, .011), (0, .011)], finish, x, y, z, way, 12)
    for i in range(bolts_):
        a = math.tau * (i + .5) / bolts_
        q += spun([(r * .13, 0), (r * .13, .007), (0, .007)], STEEL, x + math.cos(a) * r * .7, y + .01, z + math.sin(a) * r * .7, "y", 6)
    return q


def arc(r, a0=0., a1=360., n=48):
    """Places on a circle lying flat, in degrees from +X toward +Z."""
    return [(r * math.cos(math.radians(a0 + (a1 - a0) * i / n)), r * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]


def hoop(r, y, bar, finish, a0=0., a1=360., n=48, sides=8):
    """A round bar led round the upright axis."""
    return [tube([(x, y, z) for x, z in arc(r, a0, a1, n)], bar, finish, sides=sides, caps=a1 - a0 < 359)]


def loft(sections, finish, smooth=35, caps=False):
    """A skin over outlines of equal length, each a list of places."""
    n = len(sections[0])
    faces = [(i * n + k, i * n + (k + 1) % n, (i + 1) * n + (k + 1) % n, (i + 1) * n + k) for i in range(len(sections) - 1) for k in range(n)]
    if caps:
        faces += [tuple(range(n)), tuple(range(n * (len(sections) - 1), n * len(sections)))]
    return [solid([p for s in sections for p in s], faces, finish, smooth=smooth)]


def ease(thing, by=.004, steps=1):
    return bevel(thing, by, steps)


def cable(path, r=.007, finish=RUBBER, smooth=5, sides=6):
    return [tube(path, r, finish, sides=sides, smooth=smooth)]


def cushion(w, h, t, finish, at=(0, 0, 0), turn=(0, 0, 0), buttons=((0, 0),), parts=(10, 9), dip=.6):
    """A stuffed pad around its middle, w by h, swelling t toward +Z, drawn in at its buttons."""
    points, faces = [], []
    n, m = parts
    for j in range(m + 1):
        for i in range(n + 1):
            u, v = i / n * 2 - 1, j / m * 2 - 1
            swell = (1 - abs(u) ** 5) ** .5 * (1 - abs(v) ** 5) ** .5
            x, y = u * w / 2, v * h / 2
            for bx, by in buttons:
                swell -= dip * math.exp(-((x - bx) ** 2 + (y - by) ** 2) / (.1 * min(w, h)) ** 2 / 2.2)
            points.append((x, y, t * max(.06, swell)))
    for j in range(m):
        for i in range(n):
            a = j * (n + 1) + i
            faces.append((a, a + 1, a + n + 2, a + n + 1))
    return [solid(points, faces, finish, at, turn, smooth=80, close=False)]


OUT = {}


def model(folder):
    """Marks a function as one file of a folder. It gives a list of things, or a dict of nodes."""
    def keep(make):
        OUT[make.__name__] = (folder, make)
        return make
    return keep


def run(words):
    """`NAME ...` makes some of them, `--look DIR` also draws each."""
    looks = words[words.index("--look") + 1] if "--look" in words else None
    names = [w for w in words if w != "--look" and w != looks]
    total = 0
    for name, (folder, make) in OUT.items():
        if names and not any(n == name or (n.endswith("*") and name.startswith(n[:-1])) for n in names):
            continue
        start()
        made = make()
        baked = getattr(make, "baked", False)
        things = made if isinstance(made, list) else made["_"]
        shade(things, reach=.1, strength=.55, rays=16)
        kept = export(f"art/models/{folder}/{name}.glb", {name: things}, baked=baked, lods=not getattr(make, "whole", False))
        total += triangles(kept)
        if looks:
            low = [min(v.co[i] for t in kept for v in t.data.vertices) for i in range(3)]
            high = [max(v.co[i] for t in kept for v in t.data.vertices) for i in range(3)]
            mid = [(a + b_) / 2 for a, b_ in zip(low, high)]
            size = max(b_ - a for a, b_ in zip(low, high))
            at = (mid[0] + size * .75, mid[2] + size * .55, -mid[1] + size * 1.3)
            look(Path(looks) / f"{name}.png", at, (mid[0], mid[2], -mid[1]), (720, 540), 42)
    print("in all", total, "triangles")


def baked(make):
    """Large plain things get room for baked light."""
    make.baked = True
    return make


def whole(make):
    """Wires and thin rods: a plainer version for far away would break them up."""
    make.whole = True
    return make
