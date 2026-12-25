"""More for shape_kit: colors kept in the points, so that a small thing of many colors draws at once.

    from tint_kit import *

    apple = lump([0.08, 0.08, 0.08], ...)
    tint(apple, lambda p, n: mix("#a01810", "#d8a030", p.y / 0.08))

save() multiplies the colors by the soft shadow. Everything with the same roughness and metal joins into one mesh.
"""

import sys
from shape_kit import *
import shape_kit as kit

_plain_shade = kit._shade


def _shade_and_tint(things: list, strength: float) -> None:
    _plain_shade(things, strength)
    for thing in things:
        data = thing.data
        tints = data.attributes.get("tint")
        if tints is None:
            continue
        shade = data.color_attributes["Color"]
        for loop in data.loops:
            s = shade.data[loop.index].color[0]
            shade.data[loop.index].color = (*(c * s for c in tints.data[loop.vertex_index].vector), 1)
        data.attributes.remove(data.attributes["tint"])


kit._shade = _shade_and_tint


def rgb(color) -> tuple:
    return tuple(int(color[i:i + 2], 16) / 255 for i in (1, 3, 5)) if isinstance(color, str) else tuple(color)


def mix(a, b, t: float) -> tuple:
    a, b, t = rgb(a), rgb(b), max(0.0, min(1.0, t))
    return tuple(x + (y - x) * t for x, y in zip(a, b))


def speck(p, grain: float, seed: float = 0.0) -> float:
    """Even noise from 0 to 1, in lumps about `grain` meters wide."""
    return noise.noise(Vector(p) / grain + Vector((seed * 7.31, seed * 3.7, seed * 1.9))) * 0.5 + 0.5


def ease(low: float, high: float, x: float) -> float:
    t = max(0.0, min(1.0, (x - low) / (high - low)))
    return t * t * (3 - 2 * t)


def tint(thing, color, rough: float = 0.6, metal: float = 0.0):
    """`color` is a color, or a function of a point and the way it faces."""
    data = thing.data
    data.update()
    if data.attributes.get("tint"):
        data.attributes.remove(data.attributes["tint"])
    made = data.attributes.new("tint", "FLOAT_VECTOR", "POINT")
    for v in data.vertices:
        made.data[v.index].vector = [kit._linear(c) for c in rgb(color(v.co, v.normal) if callable(color) else color)]
    paint(thing, "#ffffff", rough, metal, fit="keep")
    return thing


def ball(size, at=(0, 0, 0), sides: int = 12, rings: int = 8, turn=(0, 0, 0), change=None):
    """An egg about its middle. `change(way)` gives how far that point goes, from 1."""
    size = [size] * 3 if isinstance(size, (int, float)) else size
    ways = [Vector((0, -1, 0))]
    for j in range(1, rings):
        a = math.pi * j / rings - math.pi / 2
        ways += [Vector((math.cos(a) * math.sin(math.tau * i / sides), math.sin(a), math.cos(a) * math.cos(math.tau * i / sides))) for i in range(sides)]
    ways.append(Vector((0, 1, 0)))
    points = []
    for way in ways:
        far = change(way) if change else 1
        points.append([way[k] * far * size[k] / 2 for k in range(3)])
    faces, last = [], len(points) - 1
    for i in range(sides):
        n = (i + 1) % sides
        faces.append((0, 1 + n, 1 + i))
        faces.append((last, last - sides + i, last - sides + n))
        for j in range(rings - 2):
            a = 1 + j * sides
            faces.append((a + i, a + n, a + sides + n, a + sides + i))
    return place(mesh(points, faces, "ball", 80), at, turn)


def rounded(wide: float, deep: float, radius: float, height: float, steps: int = 3) -> list:
    """One ring of a loft: a rectangle with round corners, counterclockwise from above."""
    ring = []
    for cx, cz, start_at in ((1, -1, 0), (-1, -1, 1), (-1, 1, 2), (1, 1, 3)):
        for k in range(steps + 1):
            a = math.pi / 2 * (start_at + k / steps)
            ring.append([cx * (wide / 2 - radius) + radius * math.cos(a), height, cz * (deep / 2 - radius) - radius * math.sin(a)])
    return ring


def grid(across: int, down: int, at) -> bpy.types.Object:
    """A sheet: at(u, v) gives the point for u and v from 0 to 1. Its front is where u goes right and v goes up."""
    points = [list(at(i / across, j / down)) for j in range(down + 1) for i in range(across + 1)]
    faces = [(j * (across + 1) + i, j * (across + 1) + i + 1, (j + 1) * (across + 1) + i + 1, (j + 1) * (across + 1) + i) for j in range(down) for i in range(across)]
    return mesh(points, faces, "grid", 70)


def stand(things, at) -> list:
    """Moves a finished part to its own spot, so parts of one file don't shade each other."""
    things = things if isinstance(things, list) else [things]
    for thing in things:
        place(thing, at)
    return things
