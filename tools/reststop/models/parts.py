"""Shapes that the rest stop's models share, on top of tools/blender/kit.py."""
import math
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path[:0] = [str(ROOT / "tools/blender")]
from kit import *
import kit

# Few finishes: enamel, rubber or cloth, plain steel and chrome.
TEAL = "#0f7a78 r0.35 m0.2"
DEEP = "#0b5a58 r0.35 m0.2"
WHITE = "#d9dfdc r0.35 m0.2"
ORANGE = "#c8561c r0.35 m0.2"
DARK = "#15191b r0.55"
BLACK = "#0a0c0d r0.55"
STEEL = "#a3adaf r0.35 m0.8"
DULL = "#717b7d r0.35 m0.8"
CHROME = "#cdd2d4 r0.16 m1"
CREAM = "#d8d2be r0.35 m0.2"
CONCRETE = "reststop_concrete"


def solid(points, faces, finish, at=(0, 0, 0), turn=(0, 0, 0), smooth=40, close=True):
    """A thing from places in the game's axes."""
    mesh = bpy.data.meshes.new("solid")
    mesh.from_pydata([game(*p) for p in points], [], faces)
    thing = kit._add("solid", mesh, finish, at, turn)
    if close:
        tidy(thing)
    return sharpen(thing, smooth)


def limb(path, radii, finish, sides=10, flat=1.0, at=(0, 0, 0), turn=(0, 0, 0), caps=True):
    """A bar whose thickness changes along its path. `flat` squeezes it sideways."""
    path = [Vector(p) for p in path]
    points, faces = [], []
    for i, (p, r) in enumerate(zip(path, radii)):
        along = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
        if i == 0:
            side = along.cross(Vector((0, 1, 0)))
            side = side if side.length > .05 else Vector((1, 0, 0))
        side = (side - along * side.dot(along)).normalized()  # Carried along, so that the bar never twists.
        up = side.cross(along).normalized()
        for k in range(sides):
            a = math.tau * k / sides
            points.append(p + side * math.cos(a) * r * flat + up * math.sin(a) * r)
    for i in range(len(path) - 1):
        for k in range(sides):
            a, b = i * sides + k, i * sides + (k + 1) % sides
            faces.append((a, b, b + sides, a + sides))
    if caps:
        faces += [tuple(range(sides)), tuple(range(len(points) - sides, len(points)))]
    return solid(points, faces, finish, at, turn, 50)


def profile(outline, length, finish, at=(0, 0, 0), turn=(0, 0, 0), closed=False, smooth=35):
    """An outline of (z, y) drawn out along x around the middle, such as a rail."""
    n = len(outline)
    points = [(x, y, z) for x in (-length / 2, length / 2) for z, y in outline]
    faces = [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n if closed else n - 1)]
    if closed:
        faces += [tuple(range(n)), tuple(range(n, 2 * n))]
    return solid(points, faces, finish, at, turn, smooth)


def ring(outline, section, finish, at=(0, 0, 0), smooth=35):
    """A `section` of (out, up) led round an `outline` of (x, z), such as a cornice or a curb."""
    n, m = len(outline), len(section)
    points = []
    for i in range(n):
        before, here, after = Vector((*outline[i - 1], 0)), Vector((*outline[i], 0)), Vector((*outline[(i + 1) % n], 0))
        a, b = (here - before).normalized(), (after - here).normalized()
        out = Vector((a.y + b.y, -a.x - b.x, 0)).normalized()
        out /= max(.3, out.dot(Vector((a.y, -a.x, 0))))
        if sum(outline[k - 1][0] * outline[k][1] - outline[k][0] * outline[k - 1][1] for k in range(n)) < 0:
            out = -out
        points += [(here.x + out.x * o, up, here.y + out.y * o) for o, up in section]
    faces = [(i * m + j, ((i + 1) % n) * m + j, ((i + 1) % n) * m + j + 1, i * m + j + 1) for i in range(n) for j in range(m - 1)]
    return solid(points, faces, finish, at, (0, 0, 0), smooth)


def frame(width, height, bar, depth, finish, at=(0, 0, 0), turn=(0, 0, 0), corner=.02, r=.003, steps=3):
    """A flat frame with round corners, facing +Z, around its middle."""
    return cut_out(rounded(width, height, corner, steps=steps), depth, finish, at, turn, r, [rounded(width - bar * 2, height - bar * 2, max(.002, corner - bar), steps=steps)])


def panel(width, height, depth, finish, at=(0, 0, 0), turn=(0, 0, 0), corner=.02, r=.003, steps=3):
    """A flat plate with round corners, facing +Z, around its middle."""
    return cut_out(rounded(width, height, corner, steps=steps), depth, finish, at, turn, r)


def screws(places, finish=STEEL, radius=.006, turn=(90, 0, 0)):
    """Round heads. They face +Z unless turned."""
    return [lathe([(radius, 0), (radius * .9, radius * .4), (0, radius * .55)], finish, p, turn, sides=6) for p in places]


def bolts(places, finish=STEEL, radius=.014, height=.012, turn=(0, 0, 0)):
    return [lathe([(radius, 0), (radius, height * .8), (radius * .85, height), (0, height)], finish, p, turn, sides=6, crease=20) for p in places]


def wood(thing, color, seed=0, scale=1.0, along=0):
    """Stained wood with its grain along the thing's longest way, or along x, y or z as 1, 2 or 3."""
    paint(thing, "reststop_grain")
    mesh = thing.data
    # Measured in the thing's own axes, so a turned board keeps its grain.
    size = [max(v.co[i] for v in mesh.vertices) - min(v.co[i] for v in mesh.vertices) for i in range(3)]
    way = {0: size.index(max(size)), 1: 0, 2: 2, 3: 1}[along]
    uv = mesh.uv_layers.get("UVMap") or mesh.uv_layers.new(name="UVMap")
    mesh.uv_layers.active = uv
    for face in mesh.polygons:
        flat = max(range(3), key=lambda i: abs(face.normal[i]))
        rest = [i for i in range(3) if i not in (way, flat)] or [i for i in range(3) if i != way]
        for i in face.loop_indices:
            co = mesh.vertices[mesh.loops[i].vertex_index].co
            uv.data[i].uv = ((co[rest[0]] + seed * .377) / scale, (co[way] + seed * .713) / scale)
    base = kit._linear(color)
    for dot in mesh.color_attributes["Color"].data:
        dot.color = (*base, 1)
    return thing


def board(size, at, color, seed=0, r=.004, turn=(0, 0, 0), scale=1.0):
    return wood(box(size, at, "#ffffff", r=r, turn=turn, steps=1), color, seed, scale)


def moved(things, by=(0, 0, 0), turn=(0, 0, 0)):
    for t in things:
        t.matrix_world = Matrix.Translation(game(*by)) @ turned(*turn) @ t.matrix_world
    bpy.context.view_layer.update()
    return things


def copy(things, by=(0, 0, 0), turn=(0, 0, 0)):
    made = []
    for t in things:
        c = t.copy()
        c.data = t.data.copy()
        bpy.context.collection.objects.link(c)
        made.append(c)
    return moved(made, by, turn)


def run(models, views):
    """`models` makes each file: name -> (function giving nodes, baked). With `look DIR` it draws pictures instead."""
    args = sys.argv[1:]
    drawing = args[0] if args and "/" in args[0] else None
    wanted = args[1:] if drawing else args
    for name, (make, baked) in models.items():
        if wanted and name not in wanted:
            continue
        start()
        nodes = {k: v for k, v in make().items() if v}
        if not drawing:
            export(f"art/models/reststop_{name}/{name}.glb", nodes, baked=baked)
            continue
        print(name, {k: triangles(v) for k, v in nodes.items()}, len({m.name for v in nodes.values() for t in v for m in t.data.materials}), "finishes")
        for m in bpy.data.materials: # Stand-ins for the game's own materials.
            if not m.use_nodes or m.name == "reststop_grain":
                m.use_nodes = True
        for i, (at, to, zoom) in enumerate(views[name]):
            look(f"{drawing}/{name}_{i}.png", at, to, (640, 480), zoom)
