"""Helpers for the model scripts that keep colors in the points and use no pictures.

    from tint_kit import *

    @model("Treats", "Dog biscuits")
    def mall_treats(): ...
    make()

A thing painted with tint() needs one material whatever its colors, so whole shelves of goods draw
at once, and a script can join any of it into one mesh.
"""
import sys
from shape_kit import *
import shape_kit as kit

MODELS = {}
R = random.uniform


DETAIL = 1.0 # Of the model being made: how many of the sides and steps asked for are used.


def model(description, detail=1.0):
    """Marks a function as a model. Triangles go with the square of `detail`."""
    def keep(shape):
        MODELS[shape.__name__] = (shape, description, detail)
        return shape
    return keep


def fewer(count, least):
    return max(min(count, least), round_(count * DETAIL))


def box(size, at=(0, 0, 0), round=0.004, steps=2, turn=(0, 0, 0)):
    return kit.box(size, at, round, 1 if DETAIL < 0.8 else steps, turn)


def lathe(outline, at=(0, 0, 0), sides=32, turn=(0, 0, 0), sharp=40):
    return kit.lathe(outline, at, fewer(sides, 7), turn, sharp)


def cylinder(radius, height, at=(0, 0, 0), round=0.002, sides=28, turn=(0, 0, 0)):
    return kit.cylinder(radius, height, at, round, fewer(sides, 7), turn)


def tube(path, radius, sides=12, closed=False, steps=4, caps=True):
    return kit.tube(path, radius, fewer(sides, 4), closed, steps if steps == 1 else fewer(steps, 2), caps)


def cushion(size, at=(0, 0, 0), plump=0.5, turn=(0, 0, 0), cuts=5):
    return kit.cushion(size, at, plump, turn, fewer(cuts, 2))


def make() -> None:
    """Makes the models named after the script, or all. A function may return {"Part": [things]}."""
    names = sys.argv[1:] or list(MODELS)
    for name in names:
        global DETAIL
        shape, description, DETAIL = MODELS[name]
        start(len(name))
        parts = shape()
        for title, things in (parts or {}).items():
            for thing in things:
                thing["part"] = title
            things[0]["origin"] = things[0].get("hinge", (0, 0, 0)) # A part turns about its first thing's "hinge".
        save(name, description, shade=0.6, parts=parts)

# --- Color in the points

_plain_shade = kit._shade


def _shade_and_tint(things, strength):
    for part in {thing.get("part", "") for thing in things}: # Parts stand in one place, and don't shade each other.
        _plain_shade([thing for thing in things if thing.get("part", "") == part], strength)
    for thing in things:
        data = thing.data
        while data.uv_layers:
            data.uv_layers.remove(data.uv_layers[0])
        tints = data.attributes.get("tint")
        if tints is None:
            continue
        shade = data.color_attributes["Color"]
        for loop in data.loops:
            r, g, b = tints.data[loop.vertex_index].vector
            s = shade.data[loop.index].color[0]
            shade.data[loop.index].color = (r * s, g * s, b * s, 1)
        data.attributes.remove(data.attributes["tint"])


kit._shade = _shade_and_tint


def rgb(color):
    return tuple(int(color[i:i + 2], 16) / 255 for i in (1, 3, 5)) if isinstance(color, str) else tuple(color)


def mix(a, b, t):
    a, b, t = rgb(a), rgb(b), max(0.0, min(1.0, t))
    return tuple(x + (y - x) * t for x, y in zip(a, b))


def step(low, high, x):
    t = max(0.0, min(1.0, (x - low) / (high - low)))
    return t * t * (3 - 2 * t)


def speck(p, grain, seed=0.0):
    """Even noise from 0 to 1, in lumps about `grain` meters wide."""
    return noise.noise(Vector(p) / grain + Vector((seed * 7.31, seed * 3.7, seed * 1.9))) * 0.5 + 0.5


def tint(thing, color, rough=0.6, metal=0.0):
    """`color` is a color, or a function of a point and the way it faces."""
    data = thing.data
    data.update()
    old = data.attributes.get("tint")
    if old:
        data.attributes.remove(old)
    made = data.attributes.new("tint", "FLOAT_VECTOR", "POINT")
    for v in data.vertices:
        made.data[v.index].vector = [kit._linear(c) for c in rgb(color(v.co, v.normal) if callable(color) else color)]
    paint(thing, "#ffffff", rough, metal, fit="keep")
    return thing


def mottled(a, b, grain, seed=0.0, low=0.3, high=0.7):
    return lambda p, n: mix(a, b, step(low, high, speck(p, grain, seed)))


# --- Shapes

def ball(size, at=(0, 0, 0), sides=12, rings=8, turn=(0, 0, 0), change=None):
    """An egg about its middle. `change(way)` gives how far that point goes, from 1."""
    if isinstance(size, (int, float)):
        size = [size] * 3
    sides, rings = fewer(sides, 6), fewer(rings, 4)
    points, faces = [(0, -1, 0)], []
    for j in range(1, rings):
        a = math.pi * j / rings
        points += [(math.sin(a) * math.sin(math.tau * i / sides), -math.cos(a), math.sin(a) * math.cos(math.tau * i / sides)) for i in range(sides)]
    points.append((0, 1, 0))
    last = len(points) - 1
    for i in range(sides):
        n = (i + 1) % sides
        faces += [(0, 1 + n, 1 + i), (last, last - sides + i, last - sides + n)]
        for j in range(rings - 2):
            a = 1 + j * sides
            faces.append((a + i, a + n, a + sides + n, a + sides + i))
    placed = []
    for p in points:
        far = change(Vector(p)) if change else 1
        placed.append((p[0] * far * size[0] / 2, p[1] * far * size[1] / 2, p[2] * far * size[2] / 2))
    return place(mesh(placed, faces, "ball", 80), at, turn)


def skin(rows, columns, at, closed=True):
    """A smooth sheet of rows, `at(row, column)` from 0 to 1. Closed sheets join at the sides."""
    rows, columns = fewer(rows, 3), fewer(columns, 3)
    count = columns if closed else columns + 1
    points = [at(j / rows, i / columns) for j in range(rows + 1) for i in range(count)]
    faces = [(j * count + i, j * count + (i + 1) % count, (j + 1) * count + (i + 1) % count, (j + 1) * count + i) for j in range(rows) for i in range(columns)]
    return mesh(points, faces, "skin", 80)


def leaf(long, wide, at, turn, curl=0.3, cup=0.2, ruffle=0.0, rows=4, seed=0, thick=0.0012):
    """A leaf from its stalk at `at`, lying along -z before turning, seen from both sides."""
    def point(j, i):
        w = wide / 2 * math.sin(math.pi * min(1, 0.08 + j * 0.9)) ** 0.7
        x = (i - 0.5) * 2 * w
        y = curl * long * j * j - cup * abs(x) * 0.0 + cup * x * x / max(wide, 1e-4) * 2 + ruffle * math.sin(j * 17 + i * 9 + seed)
        return (x, y, -j * long)
    top = skin(rows, 3, point, False)
    solid = top.modifiers.new("thick", "SOLIDIFY")
    solid.thickness = thick
    kit.apply(top)
    top["smooth"] = 80
    return place(top, at, turn)


def scatter(n, radius, seed=0):
    """Places in a low heap: x, z and how far out, from 0 to 1, the middle first."""
    for i in range(n):
        d = math.sqrt((i + 0.35) / n)
        yield i, radius * d * math.cos((i + seed) * 2.39996), radius * d * math.sin((i + seed) * 2.39996), d


