"""What the models of the Bureau share: their paints and the small shapes that most of them have."""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "tools/blender"))
import kit
from kit import *  # noqa: F403

# Each finish is a draw call, so there are four: metal, gloss, satin and matte. Colors are free.
FINISHES = ((.32, .8), (.3, 0), (.5, 0), (.9, 0))
CHROME = "#a8a396 r0.32 m0.8"
STEEL = "#6b675d r0.32 m0.8"
BRASS = "#b08f4e r0.32 m0.8"
HOLE = "#0c0a08 r0.9"
BLACK = "#2a2520 r0.3"
RUBBER = "#1c1916 r0.9"
SAGE = "#7c7f6c r0.5"
CREAM = "#cdbf9f r0.3"
PUTTY = "#b9aa88 r0.5"
IVORY = "#efe7d0 r0.3"
RED = "#b8452e r0.3"
ORANGE = "#c9743a r0.3"
TEAL = "#3c8482 r0.3"
PAPER = "#ece4cf r0.9"
WOOD = "waiting_laminate"


def place(things, at, turn=(0, 0, 0), size=1.0):
    """Moves things together, as if they had been made around `at`."""
    things = things if isinstance(things, list) else [things]
    move = Matrix.Translation(game(*at)) @ turned(*turn) @ Matrix.Scale(size, 4)
    for one in things:
        one.matrix_world = move @ one.matrix_world
    bpy.context.view_layer.update()
    return things


def loft(rings, finish, low=True, high=True, crease=38, close=True):
    """Skin between rings of equally many places in the game's axes. `low` and `high` close the ends."""
    n, dots, faces = len(rings[0]), [game(*p) for r in rings for p in r], []
    for k in range(len(rings) - 1):
        for i in range(n if close else n - 1):
            j = (i + 1) % n
            faces.append((k * n + i, k * n + j, (k + 1) * n + j, (k + 1) * n + i))
    if close and low:
        faces.append(list(range(n)))
    if close and high:
        faces.append([(len(rings) - 1) * n + i for i in range(n)])
    mesh = bpy.data.meshes.new("loft")
    mesh.from_pydata(dots, [], faces)
    thing = kit._add("loft", mesh, finish)
    if close:
        tidy(thing)
    return sharpen(thing, crease)


def ring(w, d, r, y, x=0.0, z=0.0, steps=4):
    """A level rectangle with round corners, to loft between."""
    return [(px, y, pz) for px, pz in rounded(w, d, min(r, w / 2 - 1e-4, d / 2 - 1e-4), x, z, steps)]


def face(w, h, r, z, x=0.0, y=0.0, steps=4):
    """An upright rectangle with round corners, to loft between from back to front."""
    return [(px, py, z) for px, py in rounded(w, h, min(r, w / 2 - 1e-4, h / 2 - 1e-4), x, y, steps)]


def oval(w, d, y, x=0.0, z=0.0, sides=24, egg=0.0):
    """A level oval, longer toward +z with `egg`."""
    return [(x + w / 2 * math.cos(a), y, z + d / 2 * math.sin(a) * (1 + (egg if math.sin(a) > 0 else -egg))) for a in (math.tau * i / sides for i in range(sides))]


def frame(w, h, profile, finish, at=(0, 0, 0), turn=(0, 0, 0), filled=False):
    """A molding around an upright rectangle that faces +z. The profile is (inward, forward)."""
    dots, faces, n = [], [], len(profile)
    for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        dots += [game(sx * (w / 2 - o), sy * (h / 2 - o), f) for o, f in profile]
    for i in range(4):
        j = (i + 1) % 4
        faces += [(i * n + k, j * n + k, j * n + k + 1, i * n + k + 1) for k in range(n - 1)]
    if filled:
        faces.append([i * n + n - 1 for i in range(4)])
    mesh = bpy.data.meshes.new("frame")
    mesh.from_pydata(dots, [], faces)
    thing = kit._add("frame", mesh, finish, at, turn)
    tidy(thing)
    if sum(f.normal.y * f.area for f in thing.data.polygons) > 0:
        thing.data.flip_normals()
    return sharpen(thing, 25)


def screw(at, finish=CHROME, r=.004, turn=(90, 0, 0), slot=0):
    """A round head with a dark slot in it."""
    made = [lathe([(r, 0), (r, r * .25), (r * .7, r * .5), (0, r * .6)], finish, (0, 0, 0), sides=8), box((r * 1.5, r * .06, r * .3), (0, r * .58, 0), HOLE, turn=(0, slot, 0))]
    return place(made, at, turn)


def ball(r, at, finish, squash=(1, 1, 1), sides=14, rows=8):
    return loft([oval(2 * r * squash[0] * max(math.sin(math.pi * k / rows), .001), 2 * r * squash[2] * max(math.sin(math.pi * k / rows), .001), at[1] - r * squash[1] * math.cos(math.pi * k / rows), at[0], at[2], sides) for k in range(rows + 1)], finish, crease=80)


def pan(size, r, lip, at, finish):
    """A shallow tray of sheet metal with a rolled edge. `size` is width, height and depth."""
    w, h, d = size
    rows = [(w - 2 * h * .5, d - 2 * h * .5, .0), (w - h * .4, d - h * .4, h * .3), (w, d, h), (w + lip, d + lip, h + lip * .1), (w + lip * 1.2, d + lip * 1.2, h - lip * .4)]
    tray = loft([ring(a, b, r, y) for a, b, y in rows], finish, True, False, 50)
    place(tray, at)
    return tray


def print_board(size, at, r=.002, turn=(0, 0, 0)):
    """A board faced with the printed wood that the game lays on by itself."""
    return box(size, at, WOOD, r=r, turn=turn, steps=1)


def see(path, *where, **how):
    """`look`, with a stand-in for the printed wood."""
    wood = bpy.data.materials.get(WOOD)
    if wood:
        wood.use_nodes = True
        wood.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (.17, .09, .04, 1)
    look(path, *where, **how)


def export(name, nodes, dark=(.05, .5), **how):
    """Writes art/models/waiting_<name>/<name>.glb, with every finish moved to the nearest of the four and seams darkened.
    "counter/parts" is a second file in the folder of the counter."""
    folder, _, file = name.partition("/")
    for key, things in nodes.items():
        plain = [t for t in things if t.data.materials and t.data.materials[0].name.startswith("finish_")]
        for thing in plain:
            slot = thing.material_slots[0]
            rough, metal = (int(w[1:]) / 100 for w in slot.material.name.split("_")[1:3])
            near = min(FINISHES, key=lambda f: abs(f[0] - rough) + 2 * abs(f[1] - metal))
            slot.material = material(f"#ffffff r{near[0]} m{near[1]}")[0]
        if dark:
            shade(things, *dark)
    return kit.export(f"art/models/waiting_{folder}/{file or folder}.glb", nodes, **how)


def pictures():
    """Where to draw, when a script is run to look at its shapes: the first word after its name."""
    return sys.argv[1] if len(sys.argv) > 1 else ""
