"""What the models of the moon base's laboratory share: finishes, fasteners, dials, labels and glassware.

It builds on tools/blender/kit.py. The words and dials are on one sheet, drawn by tools/moon/lab_labels.py.
Every model is written to art/models/moon_lab/.
"""
import bpy
import json
import math
import random
import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "blender"))
from kit import *  # noqa: F403,E402
from kit import _add  # noqa: E402

WHITE, PANEL, SAGE, DARK, ORANGE = "moon_enamel #dcdfd9", "moon_enamel #c9cec7", "moon_enamel #8fa392", "moon_enamel #4f6256", "moon_enamel #cf5a22"
STEEL, ALU, IRON, BRASS, COPPER = "moon_metal #a9afb2", "moon_metal #c6cbcd", "moon_metal #6b7174", "moon_metal #b8955a", "moon_metal #b3703f"
BLACK, CHAR, RUBBER, HOLE = "#1a1c1d r0.5", "#2d3031 r0.5", "#232526 r0.85", "#0b0c0c r0.85"
STONE = "#26292a r0.35"
CREAM, CARD, CLOTH = "#e6dfc8 r0.85", "#b08c58 r0.85", "#d8d5c6 r0.85"
GLASS, BROWN, LIT = "#d4e4e0 r0.05 a0.22", "#4a2814 r0.1", "#f0f5ee r0.5 g1.6"
FRONT, UPRIGHT = (90, 0, 0), (0, 0, 0) # A lathe turned to face +Z, or standing
SHEET = json.loads((Path(__file__).parent / "lab_labels.json").read_text())


_box = box


def box(size, at, finish, r=0.0, turn=(0, 0, 0), steps=None):
    """As in kit.py, with one step to a small edge, which its normals already make look round."""
    return _box(size, at, finish, r, turn, steps or (1 if r <= .008 else 2))


def put(things, at=(0, 0, 0), turn=(0, 0, 0), scale=1.0):
    """Moves things together."""
    things = list(things)
    for one in things:
        one.matrix_world = Matrix.Translation(game(*at)) @ turned(*turn) @ Matrix.Scale(scale, 4) @ one.matrix_world
    bpy.context.view_layer.update()
    return things


def flat(points):
    """One list out of nested ones."""
    out = []
    for one in points:
        out += flat(one) if isinstance(one, (list, tuple)) else [one]
    return out


# --- Labels and dials

def _printed(name, points, faces, uvs, at, turn):
    mesh = bpy.data.meshes.new("label")
    mesh.from_pydata([game(*p) for p in points], [], faces)
    layer = mesh.uv_layers.new(name="UVMap")
    x, y, w, h = SHEET[name]
    for face in mesh.polygons:
        for i in face.loop_indices:
            u, v = uvs[mesh.loops[i].vertex_index]
            layer.data[i].uv = ((x + u * w) / 1024, 1 - (y + (1 - v) * h) / 1024)
    return _add("label", mesh, "moon_lab_labels", at, turn, smooth=False)


def label(name, high, at, turn=(0, 0, 0), wrap=0.0, wide=None):
    """A label facing +Z around its middle, `high` meters high. `wrap` bends it around a can of that radius standing at `at`."""
    _, _, w, h = SHEET[name]
    wide = wide or high * w / h
    if not wrap:
        return _printed(name, [(-wide / 2, -high / 2, 0), (wide / 2, -high / 2, 0), (wide / 2, high / 2, 0), (-wide / 2, high / 2, 0)], [(0, 1, 2, 3)], [(0, 0), (1, 0), (1, 1), (0, 1)], at, turn)
    n, points, uvs = 4, [], []
    for i in range(n + 1):
        a = (i / n - .5) * wide / wrap
        for v in (0, 1):
            points.append((math.sin(a) * wrap, (v - .5) * high, math.cos(a) * wrap))
            uvs.append((i / n, v))
    return _printed(name, points, [(i * 2, i * 2 + 2, i * 2 + 3, i * 2 + 1) for i in range(n)], uvs, at, turn)


def gauge(name, r, at, turn=(0, 0, 0), rim=ALU, sides=20):
    """A round dial with a rim, facing +Z."""
    face = _printed(name, [(math.cos(math.tau * i / sides) * r, math.sin(math.tau * i / sides) * r, r * .1) for i in range(sides)], [tuple(range(sides))],
                    [(.5 + .47 * math.cos(math.tau * i / sides), .5 + .47 * math.sin(math.tau * i / sides)) for i in range(sides)], (0, 0, 0), (0, 0, 0))
    return put([face, lathe([(r * 1.0, 0), (r * 1.16, 0), (r * 1.18, r * .1), (r * 1.14, r * .3), (r * 1.02, r * .34), (r * .98, r * .1)], rim, turn=FRONT, sides=sides)], at, turn)


def meter(name, w, at, turn=(0, 0, 0)):
    """A panel meter in a black frame."""
    h = w * .75
    return put([box((w * 1.1, h * 1.14, .012), (0, -h * .57, .006), BLACK, .003), label(name, h, (0, 0, .0125))] + [screw((s * w * .48, -h * .47, .012), r=.0035) for s in (-1, 1)], at, turn)


def screen(name, w, at, turn=(0, 0, 0)):
    """A tube face with a graticule, in a deep bezel."""
    _, _, sw, sh = SHEET[name]
    h = w * sh / sw
    rim = cut_out(rounded(w * 1.24, h * 1.26, w * .1), .022, BLACK, (0, 0, .011), r=.004, holes=[rounded(w * .98, h * .98, w * .06)])
    return put([label(name, h, (0, 0, .004)), rim], at, turn)


# --- Fasteners and fittings

def bolt(at, turn=FRONT, r=.008, finish=IRON):
    """A hexagon head on a washer, pointing to +Z unless turned."""
    return put([lathe([(r * 1.45, 0), (r * 1.45, r * .22), (r, r * .22)], finish, sides=8), lathe([(r, r * .22), (r, r * .95), (0, r * .95)], finish, sides=6, turn=(0, hash(at) % 60, 0))], at, turn)


def screw(at, turn=FRONT, r=.004, finish=STEEL):
    return lathe([(r, 0), (r * .8, r * .5), (0, r * .6)], finish, at, turn, sides=6)


def screws(w, h, at, inset=.012, r=.004, turn=(0, 0, 0)):
    """Four, in the corners of a plate w by h that faces +Z around its middle."""
    return put([screw((sx * (w / 2 - inset), sy * (h / 2 - inset), 0), r=r) for sx in (-1, 1) for sy in (-1, 1)], at, turn)


def flange(r, inner, thick, n, at, turn=FRONT, finish=STEEL, size=None, sides=32):
    """A bolted ring. It stands on `at` and points to +Z unless turned."""
    size = size or thick * .45
    e = min(.004, thick * .2)
    made = [lathe([(inner, 0), (r - e, 0), (r, e), (r, thick * .46), (r - e, thick * .5), (r, thick * .54), (r, thick - e), (r - e, thick), (inner, thick), (inner, 0)], finish, sides=sides)]
    mid = (r + inner) / 2
    for i in range(n):
        a = math.tau * (i + .5) / n
        made += bolt((mid * math.sin(a), thick, mid * math.cos(a)), UPRIGHT, size)
    return put(made, at, turn)


def knob(r, at, turn=(0, 0, 0), point=0.0, ring=False, finish=BLACK):
    """A skirted knob facing +Z, with a white line and, if asked, its ring of numbers."""
    made = [lathe([(r * 1.1, 0), (r * 1.1, r * .16), (r * .78, r * .34), (r * .7, r * 1.0), (r * .6, r * 1.1), (0, r * 1.1)], finish, turn=FRONT, sides=12),
            box((r * .12, r * .75, .001), (0, r * .1, r * 1.1), CREAM, turn=(0, 0, 0))]
    put(made, turn=(0, 0, point))
    if ring:
        made.append(label("ring", r * 4.2, (0, 0, .0008)))
    return put(made, at, turn)


def toggle(at, turn=(0, 0, 0), up=True, r=.006):
    lean = -28 if up else 28
    return put([lathe([(r * 1.5, 0), (r * 1.5, r * .5), (r * .8, r * .7), (r * .8, r * 1.3), (0, r * 1.3)], ALU, turn=FRONT, sides=10),
                lathe([(r * .32, 0), (r * .5, r * 3.2), (r * .3, r * 3.7), (0, r * 3.8)], ALU, (0, 0, r), (90 + lean, 0, 0), sides=8)], at, turn)


def jewel(at, color="#d2571e", turn=(0, 0, 0), r=.008, lit=True):
    return put([lathe([(r * 1.35, 0), (r * 1.35, r * .5), (r, r * .7)], ALU, turn=FRONT, sides=12), lathe([(r, r * .5), (r * .8, r * 1.1), (0, r * 1.4)], f"{color} r0.2 g1.5" if lit else f"{color} r0.1", turn=FRONT, sides=12)], at, turn)


def pull(w, at, turn=(0, 0, 0), out=.03, r=.0055, finish=ALU):
    """A bent bar to pull by, level unless turned, on two round feet."""
    made = [tube([(-w / 2, 0, 0), (-w / 2, 0, out * .55), (-w / 2 + out * .45, 0, out), (w / 2 - out * .45, 0, out), (w / 2, 0, out * .55), (w / 2, 0, 0)], r, finish, sides=6)]
    made += [lathe([(r * 1.9, 0), (r, r * .8)], finish, (s * w / 2, 0, 0), FRONT, sides=8) for s in (-1, 1)]
    return put(made, at, turn)


def hinge(at, turn=(0, 0, 0), h=.06, finish=STEEL):
    made = [lathe([(.0055, 0), (.0055, h), (0, h)], finish, (0, -h / 2, .004), sides=8), box((.03, h * .9, .003), (.014, -h * .45, 0), finish, .001)]
    made += [screw((.02, y, .003), r=.003) for y in (-h * .28, h * .28)]
    return put(made, at, turn)


def latch(at, turn=(0, 0, 0), finish=STEEL):
    """An over-center clamp."""
    return put([box((.03, .07, .008), (0, -.035, 0), finish, .002), box((.018, .06, .01), (0, -.045, .008), finish, .003), tube([(-.007, .012, .014), (-.007, .045, .012), (.007, .045, .012), (.007, .012, .014)], .0025, finish, sides=6)], at, turn)


def wing(at, turn=(0, 0, 0), size=1.0):
    """A swing bolt with a wing nut, pointing to +Z."""
    s = size
    return put([lathe([(.007 * s, 0), (.007 * s, .05 * s), (0, .052 * s)], IRON, turn=FRONT, sides=6), lathe([(.014 * s, .018 * s), (.012 * s, .034 * s), (.008 * s, .036 * s)], BRASS, turn=FRONT, sides=7)]
               + [box((.02 * s, .02 * s, .006 * s), (q * .018 * s, -.004 * s, .026 * s), BRASS, 0, turn=(0, 0, q * 25)) for q in (-1, 1)], at, turn)


def louvers(w, h, at, turn=(0, 0, 0), n=6, finish=PANEL):
    """Pressed vents that lean out over dark slots."""
    made = []
    for i in range(n):
        y = -h / 2 + h * (i + .5) / n
        made += [box((w, h / n * .5, .001), (0, y - h / n * .3, .0003), HOLE), box((w * 1.02, h / n * .62, .0025), (0, y - h / n * .12, .003), finish, turn=(-28, 0, 0))]
    return put(made, at, turn)


def wheel(r, at, turn=(0, 0, 0), finish=ORANGE, spokes=3):
    """A hand wheel facing +Z on a short stem."""
    ring = [(math.cos(math.tau * i / 20) * r, math.sin(math.tau * i / 20) * r, .03) for i in range(21)]
    made = [tube(ring, r * .12, finish, sides=8, caps=False), lathe([(r * .24, .0), (r * .2, .035), (0, .04)], STEEL, turn=FRONT, sides=12)]
    made += [tube([(0, 0, .024), (math.cos(math.tau * i / spokes) * r, math.sin(math.tau * i / spokes) * r, .03)], r * .08, finish, sides=6) for i in range(spokes)]
    return put(made, at, turn)


def valve(at, turn=(0, 0, 0), finish=ORANGE, body=BRASS, size=1.0):
    """A small needle valve on a pipe that runs along x. The handle faces +Z."""
    return put([lathe([(.011, -.026), (.013, -.024), (.013, -.012), (.009, -.01), (.009, .01), (.013, .012), (.013, .024), (.011, .026)], body, turn=(0, 0, 90), sides=8),
                lathe([(.009, 0), (.008, .024), (.004, .026), (.004, .036)], body, turn=FRONT, sides=8),
                lathe([(.016, .034), (.018, .037), (.018, .044), (.015, .047), (0, .047)], finish, turn=FRONT, sides=9)], at, turn, size)


def foot(at, r=.022, h=.04):
    return [lathe([(r, 0), (r, .008), (r * .5, .014), (.007, .016), (.007, h)], IRON, at, sides=12)]


def hose(path, r, finish=RUBBER, ends=True):
    made = [tube(path, r, finish, smooth=5, sides=8)]
    return made


# --- Things that stand on shelves

def bottle(name, r, h, at, finish=BROWN, cap=BLACK, turn=0):
    return put([lathe([(r * .94, 0), (r, r * .08), (r, h * .62), (r * .9, h * .72), (r * .42, h * .84), (r * .42, h * .9)], finish, sides=12), lathe([(r * .5, h * .88), (r * .5, h), (0, h)], cap, sides=9),
                label(name, h * .36, (0, h * .34, 0), wrap=r * 1.015)], at, (0, turn, 0))


def tin(i, r, h, at, turn=0, finish=ALU, sides=11):
    """A screw-top aluminum can for a sample."""
    return put([lathe([(r, 0), (r, h * .75), (r * 1.035, h * .77), (r * 1.035, h * .97), (r * .98, h), (0, h)], finish, sides=sides), label(f"tin_{i % 8}", h * .52, (0, h * .4, 0), wrap=r * 1.012, wide=min(h * .85, r * 2.4))], at, (0, turn, 0))


def book(i, w, h, d, at, turn=(0, 0, 0)):
    cloth = ("#4f6256", "#7a2f20", "#4f6256", "#c0a458", "#2f3334", "#7a2f20", "#d5cfb9", "#4f6256")[i % 8]
    return put([box((w, h, d), (0, 0, 0), cloth + " r0.85", .003, steps=1), box((w * .8, h * .97, .002), (0, h * .015, -d / 2 - .0008), CREAM), label(f"spine_{i % 8}", h * .97, (0, h / 2, d / 2 + .0008), wide=w * .94)], at, turn)


def carton(w, h, d, at, turn=0, tape="tape_c", finish=CARD):
    return put([box((w, h, d), (0, 0, 0), finish, .004, steps=1), box((w * .2, .001, d * 1.0), (0, h * 1.03, 0), "#c9b48a r0.35"), box((w * 1.02, h * .23, d * 1.02), (0, h * .8, 0), finish, .003, steps=1), label(tape, .022, (0, h * .45, d / 2 + .0012))], at, (0, turn, 0))


def row(what, w, depth, at, seed=1, high=.24):
    """Fills a shelf w wide with one sort of thing, or `mixed`."""
    dice, made, x = random.Random(seed), [], -w / 2
    sort = what
    while x < w / 2 - .03:
        if what == "mixed":
            sort = dice.choice(("bottles", "tins", "books", "carton", "bottles", "tins"))
        if sort == "bottles":
            for _ in range(dice.randint(2, 4)):
                r, h = dice.choice(((.036, .17), (.045, .21), (.03, .13)))
                h = min(h, high)
                if x + r * 2 > w / 2: break
                made += bottle(f"bottle_{dice.randrange(8)}", r, h, (x + r, 0, dice.uniform(-.2, .3) * depth), dice.choice((BROWN, BROWN, "#c9d4d0 r0.1", "#dfe2dc r0.35")), dice.choice((BLACK, BLACK, "#cf5a22 r0.5")), dice.uniform(-25, 25))
                x += r * 2 + .008
        elif sort == "tins":
            for _ in range(dice.randint(2, 4)):
                r, h = .042, .095
                if x + r * 2 > w / 2: break
                for level in range(2 if high > .2 and dice.random() < .7 else 1):
                    made += tin(dice.randrange(8), r, h, (x + r, level * h, .15 * depth), dice.uniform(-20, 20))
                x += r * 2 + .008
        elif sort == "books":
            for _ in range(dice.randint(4, 7)):
                bw, bh = dice.uniform(.03, .05), min(high * .96, dice.uniform(.2, .26))
                if x + bw > w / 2: break
                made += book(dice.randrange(8), bw, bh, min(depth * .85, .19), (x + bw / 2, 0, 0))
                x += bw + .002
        else:
            cw = dice.uniform(.18, .28)
            if x + cw > w / 2: break
            made += carton(cw, min(high * .8, dice.uniform(.12, .2)), depth * .8, (x + cw / 2, 0, 0), 0, dice.choice(("tape_f", "tape_h", "tape_c")), dice.choice((CARD, "#4f6256 r0.5", "#d8d2bf r0.85")))
            x += cw + .01
        x += .012
        if what != "mixed" and dice.random() < .04: x += .05
        if x + .09 > w / 2: break
    return put(made, at)


# --- Writing

_since = time.time()


def write(name, nodes, reach=.1, strength=.62):
    """Darkens what is shut in and writes art/models/moon_lab/<name>.glb."""
    nodes = {k: flat(v) for k, v in nodes.items()}
    solid = [t for v in nodes.values() for t in v if t.data.materials[0].name != "moon_lab_labels" and not t.data.materials[0].get("own")]
    for things in nodes.values(): # Moving parts don't shade each other.
        kept = [t for t in things if t in solid]
        if kept:
            shade(kept, reach, strength, rays=14)
    global _since
    export(f"art/models/moon_lab/{name}.glb", nodes)
    print(f"  {name} took {time.time() - _since:.0f} s")
    _since = time.time()


STILL = {"Bench", "Shelves", "Hood", "Bottles", "Rack", "Case", "Chest", "Board", "Rail", "Dry", "Racks", "Receiver", "Desk", "Frame", "Body", "Gantry", "Table", "Base", "Cabinet", "Spectrometer"}
KEPT = {("saw", "Body"), ("scale", "Body"), ("recorder", "Body")}


def main(models, everything):
    """Runs the models named on the command line, or all. --look also draws each to /tmp/lab3/."""
    names = [a for a in sys.argv[1:] if not a.startswith("--")] or list(everything)
    for name in names:
        start()
        made = models[name]()
        nodes, eye = made if isinstance(made, tuple) else (made, None)
        for node in STILL & set(nodes): # Those are in the models of lab_together.py.
            if "--look" not in sys.argv and (name, node) not in KEPT:
                for thing in flat(nodes.pop(node)):
                    bpy.data.objects.remove(thing)
        if not nodes:
            continue
        write(name, nodes)
        if "--look" in sys.argv:
            at, to = eye or ((1.4, 1.7, 2.4), (0, .7, 0))
            look(f"/tmp/lab3/look_{name}.png", at, to, (720, 560), 34)
