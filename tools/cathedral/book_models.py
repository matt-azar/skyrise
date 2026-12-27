"""Sculpts the cathedral's closed books, for the pews, desks and kneelers, and the carved parts of its furniture.

    python3 tools/cathedral/book_models.py [--look]     (needs bpy, see tools/blender/kit.py)

cathedral_books.glb has the books. fittings.glb has traceried panels for bench ends and desks, stone benches, the alms
box, a stack of leaflets and a bench vise.

Each book lies on its back cover with its spine to -X and the head of its page to -Z. They are drawn many times, so each stays
under 200 triangles, and all share one finish, because a prop's `model` shape takes only a model's first one.
PRINTED in tools/floors/cathedral_kit.py must match BOOKS here.
"""
import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "blender"))
import kit
from kit import *
from shapely.geometry import Point, Polygon
from shapely.ops import unary_union

GILT, PAGE, EDGE = "#c39a4a", "#d8cba6", "#b9a882"
# name: cover, width, height, thickness, ribbon, what is stamped on the front
BOOKS = {
    "HymnBlue": ("#27418a", .132, .192, .027, "#7d1d2a", "cross"),
    "HymnRed": ("#7c2a28", .132, .192, .027, "#c39a4a", "cross"),
    "HymnGreen": ("#2f5545", .132, .192, .026, "#7d1d2a", "cross"),
    "PrayerBlack": ("#2c2928", .104, .152, .022, "#27418a", "cross"),
    "PrayerTan": ("#7b5233", .108, .158, .024, "#2f5545", "rule"),
    "Bible": ("#4c2a1d", .158, .225, .044, "#7d1d2a", "bands"),
    "Anthems": ("#33507f", .176, .244, .017, "", "rule"),
}


class Skin:
    """Faces with a color each, made into one thing."""
    def __init__(self):
        self.dots, self.faces, self.colors = [], [], []

    def face(self, corners, color):
        start = len(self.dots)
        self.dots += [game(*c) for c in corners]
        self.faces.append(tuple(range(start, start + len(corners))))
        many = isinstance(color, (list, tuple)) and not isinstance(color[0], float)
        self.colors += [tuple(c) for c in color] if many else [tuple(color)] * len(corners)

    def back(self, corners, color):
        """The same for the spine, whose faces are given from the inside."""
        self.face(corners[::-1], color)

    def ring(self, low, high, a, c):
        """The four sides between two rectangles, colored `a` at the first and `c` at the second."""
        for i in range(4):
            j = (i + 1) % 4
            self.face([low[i], low[j], high[j], high[i]], [a, a, c, c])

    def done(self):
        mesh = bpy.data.meshes.new("book")
        mesh.from_pydata(self.dots, [], self.faces)
        thing = kit._add("book", mesh, "#ffffff r0.7", smooth=False)
        layer = mesh.color_attributes["Color"]
        for spot, color in zip(layer.data, self.colors):
            spot.color = (*color, 1)
        return thing


def tone(name, k=1.0):
    return tuple(min(1.0, c * k) for c in kit._linear(name))


def outline(wide, high, y, inset=0.0, left=0.0):
    """A rectangle's corners, in the order that faces up."""
    x0, x1, z = -wide / 2 + inset + left, wide / 2 - inset, high / 2 - inset
    return [(x0, y, z), (x1, y, z), (x1, y, -z), (x0, y, -z)]


def book(name):
    cover, wide, high, thick, ribbon, stamp = BOOKS[name]
    k, board = Skin(), .0028
    worn, plain, deep = tone(cover, 1.9), tone(cover), tone(cover, .78)
    # The boards. The front one has a worn rim, and a gilt line pressed into it.
    top = thick
    k.face(outline(wide, high, 0)[::-1], deep)
    k.ring(outline(wide, high, 0), outline(wide, high, board), deep, worn)
    k.face(outline(wide, high, board), deep)
    low = top - board
    k.face(outline(wide, high, low)[::-1], deep)
    k.ring(outline(wide, high, low), outline(wide, high, top - .0007), plain, worn)
    k.ring(outline(wide, high, top - .0007), outline(wide, high, top, .0011), worn, worn)
    k.ring(outline(wide, high, top, .0011), outline(wide, high, top, .008), worn, plain)
    k.ring(outline(wide, high, top, .008), outline(wide, high, top, .0094), tone(GILT), tone(GILT))
    k.face(outline(wide, high, top, .0094), plain)
    # The pages, set back from the boards, hollow at the front edge, with a few darker lines of leaves
    x0, z = -wide / 2 + .004, high / 2 - .0034
    fore = [(wide / 2 - .0038 - .0032 * math.sin(math.pi * i / 3), board + (low - board) * i / 3) for i in range(4)]
    for (xa, ya), (xb, yb), shade in zip(fore, fore[1:], (.86, 1.0, .92)):
        k.face([(xa, ya, z), (xa, ya, -z), (xb, yb, -z), (xb, yb, z)], tone(PAGE, shade))
        for side in (1, -1):
            ends = [(x0, ya, side * z), (xa, ya, side * z), (xb, yb, side * z), (x0, yb, side * z)]
            k.face(ends if side > 0 else ends[::-1], tone(EDGE, shade))
    # The rounded back, with a gilt rule or raised bands
    bow, steps = min(.008, thick * .3), 5
    around = [(-wide / 2 + .0035 - bow * math.sin(math.pi * i / steps), thick * i / steps) for i in range(steps + 1)]
    marks = [-.5, .5] if stamp != "bands" else [-.5, -.27, -.24, .02, .05, .29, .32, .5]
    for a, c in zip(marks, marks[1:]):
        raised = stamp == "bands" and c - a < .04
        for i, ((xa, ya), (xb, yb)) in enumerate(zip(around, around[1:])):
            out = -.0016 if raised else 0
            color = tone(cover, 1.5) if raised else tone(cover, 1.15 if i in (0, 4) else .95)
            k.back([(xa + out, ya, a * high), (xb + out, yb, a * high), (xb + out, yb, c * high), (xa + out, ya, c * high)], color)
    for side in (1, -1): # Head and tail caps
        cap = [(x, y, side * high / 2) for x, y in around]
        k.face(cap[::-1] if side > 0 else cap, worn)
    for at in (-.36, .34) if stamp != "bands" else (-.13, .17):
        for (xa, ya), (xb, yb) in list(zip(around, around[1:]))[1:4]:
            k.back([(xa - .0005, ya, at * high - .0014), (xb - .0005, yb, at * high - .0014), (xb - .0005, yb, at * high + .0014), (xa - .0005, ya, at * high + .0014)], tone(GILT))
    # What is stamped on the front
    y = top + .0002
    def bar(x, z, w, d):
        k.face([(x - w / 2, y, z + d / 2), (x + w / 2, y, z + d / 2), (x + w / 2, y, z - d / 2), (x - w / 2, y, z - d / 2)], tone(GILT))
    if stamp in ("cross", "bands"):
        s = high / .192
        bar(0, -.004 * s, .0072 * s, .076 * s)
        bar(-.0136 * s, -.018 * s, .020 * s, .0072 * s)
        bar(.0136 * s, -.018 * s, .020 * s, .0072 * s)
    else:
        bar(0, -high * .24, wide * .46, .0045)
        bar(0, -high * .17, wide * .30, .0028)
        bar(0, high * .30, wide * .16, .0028)
    if ribbon: # It hangs out at the foot of the page.
        x, foot = .012, high / 2 + .018
        path = [(x, thick * .55, z - .001), (x + .001, thick * .38, high / 2 + .008), (x + .004, thick * .12, foot)]
        for (xa, ya, za), (xb, yb, zb) in zip(path, path[1:]):
            flat = [(xa - .0028, ya, za), (xb - .0028, yb, zb), (xb + .0028, yb, zb), (xa + .0028, ya, za)]
            k.face(flat, tone(ribbon)), k.face(flat[::-1], tone(ribbon, .8))
    return k.done()


# --- Carved parts ---------------------------------------------------------------------------------

STONE, OAK, IRON, BRASS = "cathedral_carved", "cathedral_oak", "#25272a r0.55 m0.7", "#a8843f r0.35 m0.8"


def arch(half, spring, rise, x=0.0, sill=0.0, steps=3):
    """A pointed arch, from its right foot round to the left one."""
    c = (rise * rise - half * half) / (2 * half)
    last = math.atan2(rise, c)
    right = [((half + c) * math.cos(last * i / steps) - c, spring + (half + c) * math.sin(last * i / steps)) for i in range(steps + 1)]
    return [(x + half, sill)] + [(x + a, y) for a, y in right] + [(x - a, y) for a, y in right[-2::-1]] + [(x - half, sill)]


def trefoil(half, spring, sill):
    """A light with a three-lobed head, 1.5 times `half` high above its springing."""
    r = half * .60
    head = unary_union([Point(x, y).buffer(r, 3) for x, y in ((half - r, spring), (r - half, spring), (0, spring + half * .9))] + [Polygon([(-half, sill), (half, sill), (half, spring), (-half, spring)]), Polygon([(-r, spring), (r, spring), (0, spring + half)])])
    return list(head.simplify(.0012).exterior.coords)[:-1]


def front_only(thing):
    """Drops what faces backward, which lies against a board."""
    grid = bmesh.new()
    grid.from_mesh(thing.data)
    bmesh.ops.delete(grid, geom=[f for f in grid.faces if f.normal.y > .3], context="FACES")
    grid.to_mesh(thing.data)
    grid.free()
    return thing


def panel():
    """An arched panel 0.22 m wide and 0.56 m high: one light with a three-lobed head and an eye over it."""
    plate = cut_out(arch(.11, .36, .20), .016, OAK, (0, 0, .008), r=.0035, holes=[trefoil(.080, .31, .034), circle(.017, 0, .478, 6)])
    foot = box((.23, .022, .024), (0, 0, .012), OAK, r=.005, steps=1)
    return [front_only(plate), front_only(foot)]


def twin():
    """Two lights side by side under a square head, 0.44 by 0.60 m, for chests and desks."""
    plate = cut_out([(.22, 0), (.22, .60), (-.22, .60), (-.22, 0)], .016, OAK, (0, 0, .008), r=.0035,
                    holes=[h for x in (-.105, .105) for h in ([(a + x, y) for a, y in trefoil(.080, .36, .036)], [(x + .0, y + .0) for x, y in circle(.022, x, .545, 8)])])
    return [front_only(plate)]


def leg():
    """One end of a stone bench, 0.42 m high, seen from its side along X. Scrolls carry the seat."""
    curl = lambda cx, cy, r, a0, a1, n: [(cx + r * math.cos(math.radians(a0 + (a1 - a0) * i / n)), cy + r * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]
    right = [(.165, 0), (.165, .035), (.150, .055)] + curl(.215, .165, .115, 235, 135, 5)[0:] + curl(.142, .338, .042, -75, 78, 5) + [(.150, .42)]
    outline = right + [(-x, y) for x, y in right[::-1]]
    slab = cut_out(outline, .15, STONE, (0, 0, 0), (0, 90, 0), r=.010)
    made = [slab, box((.19, .035, .35), (0, 0, 0), STONE, r=.010, steps=1)]
    for side in (-1, 1): # A small rose on each face
        made.append(lathe([(.046, 0), (.046, .006), (.036, .009), (.030, .005), (.012, .005), (.009, .010), (0, .011)], STONE, (side * .074, .235, 0), (0, 0, -90 * side), 12))
    return made


def slab(long, deep=.44):
    """A bench's seat with a molded edge. y = 0 is its underside."""
    return [box((long - .06, .030, deep - .06), (0, 0, 0), STONE, r=.010, steps=1), box((long, .052, deep), (0, .024, 0), STONE, r=.018, steps=3)]


def stud(x, y, z, turn=(90, 0, 0), size=.009):
    return lathe([(size, 0), (size * .75, size * .5), (0, size * .7)], IRON, (x, y, z), turn, 6)


def alms():
    """The alms box: a chamfered post, and an oak box bound with iron. The slot goes through the lid."""
    w = .066
    post = [(w, -w * .5), (w, w * .5), (w * .5, w), (-w * .5, w), (-w, w * .5), (-w, -w * .5), (-w * .5, -w), (w * .5, -w)]
    shaft = cut_out(post, .66, OAK, (0, .42, 0), (90, 0, 0), r=.002)
    made = [shaft, box((.32, .05, .32), (0, 0, 0), OAK, r=.010, steps=1), box((.24, .05, .24), (0, .05, 0), OAK, r=.012, steps=1), box((.19, .035, .19), (0, .095, 0), OAK, r=.010, steps=1), box((.18, .03, .18), (0, .735, 0), OAK, r=.010, steps=1), box((.23, .035, .22), (0, .763, 0), OAK, r=.012, steps=1)]
    made += [box((.28, .245, .24), (0, .798, 0), OAK, r=.008, steps=1), box((.30, .028, .26), (0, .79, 0), OAK, r=.009, steps=1)]
    # The lid's four boards leave a hole for coins, with a brass plate around it and the dark of the box below.
    slot, y = (.076, .011), 1.043
    made += [box((.32, .034, .14 - slot[1] / 2 - .002), (0, y, side * (.14 + slot[1] / 2 + .002) / 2), OAK, r=.006, steps=1) for side in (-1, 1)] + [box(((.32 - slot[0]) / 2 - .002, .030, .02), (side * (.16 + slot[0] / 2 + .002) / 2, y, 0), OAK) for side in (-1, 1)]
    made += [cut_out(rounded(.128, .050, .010), .004, BRASS, (0, y + .0355, 0), (-90, 0, 0), r=.001, holes=[rounded(slot[0], slot[1], .005, steps=2)]), box((.10, .002, .03), (0, y - .002, 0), "#0b0908 r1")]
    made += [lathe([(.004, 0), (.003, .002), (0, .0025)], BRASS, (sx * .054, y + .0375, 0), sides=8) for sx in (-1, 1)]
    for x in (-.095, .095): # Straps, over the lid and down the front, with studs
        made += [box((.026, .25, .005), (x, .80, .1215), IRON), box((.026, .005, .285), (x, y + .034, 0), IRON), box((.026, .036, .005), (x, y, .1415), IRON)]
        made += [stud(x, yy, .124) for yy in (.83, .90, .97)] + [stud(x, y + .039, z, (0, 0, 0)) for z in (-.09, .09)]
    for side in (-1, 1):
        made += [box((.005, .026, .245), (side * .142, .84, 0), IRON), box((.005, .026, .245), (side * .142, .98, 0), IRON)] + [stud(side * .1445, yy, z, (0, 0, -90 * side)) for yy in (.853, .993) for z in (-.07, .07)]
    # A hasp and a brass padlock
    made += [box((.034, .11, .006), (0, .945, .1435), IRON), box((.034, .006, .03), (0, 1.05, .135), IRON), box((.05, .05, .006), (0, .905, .122), IRON), tube([(-.013, .925, .142), (-.013, .945, .152), (0, .957, .155), (.013, .945, .152), (.013, .925, .142)], .0042, IRON, sides=6, smooth=3)]
    made += [cut_out(rounded(.052, .052, .013), .020, BRASS, (0, .900, .150), r=.004), lathe([(0, 0), (.006, 0), (.005, .0015), (0, .002)], IRON, (0, .898, .160), FRONT, 10)]
    return made


FRONT = (90, 0, 0)


def leaflets():
    """A pile of folded service sheets, none quite square with the next, 0.075 m high."""
    dice, made, y = random.Random(4), [], 0.0
    for i in range(15):
        thick = .0045 if i < 14 else .0012
        made.append(box((.150, thick, .212), (dice.uniform(-.0035, .0035), y, dice.uniform(-.004, .004)), ("#e4dabf r0.7", "#d6caaa r0.7", "#ddd2b4 r0.7")[i % 3], turn=(0, dice.uniform(-2.2, 2.2) + (6 if i == 14 else 0), 0)))
        y += thick + .0004
    top = "#7d1d2a r0.7"
    made += [box((.009, .0003, .048), (0, y, -.035), top, turn=(0, 6, 0)), box((.030, .0005, .009), (0, y, -.045), top, turn=(0, 6, 0))] + [box((w, .0003, .004), (0, y, .015 + .014 * i), "#3a322a r0.7", turn=(0, 6, 0)) for i, w in enumerate((.09, .11, .07))]
    return made


def vise():
    """A small bench vise that pulls lead straight. Its jaws open to +X, and it is bolted at y = 0."""
    made = [box((.085, .012, .085), (0, 0, 0), IRON, r=.003), lathe([(.030, 0), (.022, .015), (.022, .028), (.030, .036), (0, .036)], IRON, (0, .010, 0), sides=16), box((.085, .026, .042), (.004, .042, 0), IRON, r=.006)]
    made += [box((.020, .040, .062), (.030, .050, 0), IRON, r=.004), box((.018, .040, .062), (.052, .050, 0), IRON, r=.004), box((.004, .020, .056), (.0415, .069, 0), "#9ea3a8 r0.35 m0.8"), box((.05, .016, .020), (.055, .046, 0), IRON, r=.002)]
    made += [tube([(.055, .054, 0), (.098, .054, 0)], .0065, "#9ea3a8 r0.35 m0.8", sides=8), lathe([(0, -.010), (.010, -.010), (.010, .010), (0, .010)], "#9ea3a8 r0.35 m0.8", (.098, .054, 0), (0, 0, 90), 10), tube([(.098, .054, -.045), (.098, .054, .045)], .0035, "#9ea3a8 r0.35 m0.8", sides=6)]
    made += [lathe([(0, 0), (.0058, .002), (.0058, .008), (0, .010)], "#9ea3a8 r0.35 m0.8", (.098, .054, z), FRONT, 8) for z in (-.050, .042)] + [lathe([(.006, 0), (.006, .004), (0, .004)], "#9ea3a8 r0.35 m0.8", (sx * .032, .012, sz * .032), sides=6) for sx in (-1, 1) for sz in (-1, 1)]
    return made


if __name__ == "__main__":
    start()
    made = {o.name: o for o in export("art/models/cathedral_books/cathedral_books.glb", {name: [book(name)] for name in BOOKS}, lods=False)}
    if "--look" in sys.argv:
        for i, thing in enumerate(made.values()):
            thing.location = game((i % 4 - 1.5) * .21, 0, (i // 4) * .30 - .1)
            thing.rotation_euler.z = math.radians(-18 + 11 * i)
        look("/tmp/books.png", (.15, .55, .62), (0, 0, .04), size=(1100, 800))
    start()
    nodes = {"panel": panel(), "twin": twin(), "leg": leg(), "slab_250": slab(2.5), "slab_135": slab(1.39, .54), "alms": alms(), "leaflets": leaflets(), "vise": vise()}
    for name in ("leg", "alms", "leaflets", "vise"):
        shade(nodes[name], .05, .5, 16)
    made = {o.name: o for o in export("art/models/cathedral_books/fittings.glb", nodes, baked=True)}
    if "--look" in sys.argv:
        for name, (at, to) in {"panel": ((.3, .5, .9), (0, .28, 0)), "twin": ((.3, .5, .9), (0, .3, 0)), "leg": ((.7, .5, .7), (0, .2, 0)), "slab_135": ((.9, .7, 1.4), (0, 0, 0)), "alms": ((.55, 1.5, 1.0), (0, .85, 0)), "leaflets": ((.15, .3, .3), (0, .03, 0)), "vise": ((.12, .16, .22), (.02, .04, 0))}.items():
            for other in made.values():
                other.hide_render = other.name != name
            look(f"/tmp/fittings_{name}.png", at, to)
