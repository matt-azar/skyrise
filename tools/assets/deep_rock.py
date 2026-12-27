#!/usr/bin/env python3
"""The rock of the ways under the footings (B9): what the dig, the squeeze, the long low passage and the foot of
the lost stair are cut through.

  ~/.cache/skyrise-tools/blender/bin/python tools/assets/deep_rock.py

The walls in the floor's data are flat. These lie over them, up to 15 cm thick, with rounded corners, and thin out at
doorways and wherever something hangs. Sizes are those of tools/floors/basement_deep.py: run this again if a wall, a
lamp or a doorway there moves. Each file has its origin on the floor in the middle of its room, and the player walks
into the flat wall behind.
"""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "blender"))
sys.path.insert(0, str(Path(__file__).resolve().parent))
import kit  # Brings Blender.
import bpy
import numpy as np
from deep_cornerstone import noise, smooth

STEP = .11
KEEP = .42  # Of the triangles
# What must stay clear: x, y, z and how far round it.
CLEAR = [(-37.84, 1.75, 10, .42), (-37.84, 1.75, 23.5, .42), (-33, 1.75, 27.2, .42), (-26.16, 1.4, .5, .3)]
# Doorways in walls: x, z, half the width with its timber, how high. Thin near them, and open inside.
WAYS = [(-26, -2.8, 1.2, 2.45), (-36.7, 6, 1.02, 2.25), (-35.4, 13, 1.02, 2.15), (-35.4, 19, 1.02, 2.15), (-36.7, 27, 1.02, 2.15)]


def relief(p):
    """How far the rock stands out: broken in slabs that dip to one side."""
    dip = p @ np.array([.22, 1.0, .12])
    warp = noise(p, .9, 1, 3) * .16
    level = (dip + warp) / .46
    ledge = np.abs(level % 1 - .5) * 2
    blocks = noise(np.floor(level)[:, None] * 7.3 + p * np.array([1, .2, 1]), .55, 2, 2)
    out = .062 + .055 * noise(p, 1.3, 3, 3) + .045 * blocks + .030 * smooth(.1, .8, ledge) + .026 * noise(p, .28, 4, 4, .6)
    return np.clip(out, .006, .15)


def cover(name, middle, base, normal, open_=None):
    """A skin of rock. base and normal are grids of points."""
    rows, columns = base.shape[:2]
    p, n = base.reshape(-1, 3), normal.reshape(-1, 3)
    out = relief(p)
    out *= 1 + .5 * smooth(.35, 0, p[:, 1]) * (np.abs(n[:, 1]) < .5)  # Broader at the foot
    for x, y, z, far in CLEAR:
        out *= smooth(far * .45, far * 1.3, np.sqrt(((p - np.array([x, y, z])) ** 2).sum(1)))
    keep = np.ones(len(p), bool)
    for x, z, half, high in WAYS:
        lengthwise = (x, z) in ((-26, -2.8), (-35.4, 13), (-35.4, 19))  # The wall runs along z.
        along, across = (p[:, 2] - z, p[:, 0] - x) if lengthwise else (p[:, 0] - x, p[:, 2] - z)
        away = np.hypot(np.maximum(0, np.abs(along) - half), np.maximum(0, p[:, 1] - high))
        near = np.abs(across) < .5
        out = np.where(near, np.minimum(out, .012 + .14 * smooth(.0, .55, away)), out)
        keep &= ~((np.abs(across) < .22) & (np.abs(along) < half - .06) & (p[:, 1] < high - .06))
    if open_ is not None:
        out, keep = open_(p, n, out, keep)
    moved = p + n * out[:, None] - np.array([middle[0], 0, middle[1]])
    faces = []
    for k in range(rows - 1):
        for i in range(columns - 1):
            a = k * columns + i
            four = (a, a + 1, a + columns + 1, a + columns)
            if all(keep[j] for j in four):
                faces.append(four)
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([kit.game(*q) for q in moved], [], faces)
    thing = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(thing)
    kit.tidy(thing)
    mesh = thing.data  # Turned so that they face the room.
    mesh.update()
    face = mesh.polygons[len(mesh.polygons) // 2]
    nearest = np.argmin(((moved - np.array([face.center.x, face.center.z, -face.center.y])) ** 2).sum(1))
    if face.normal.dot(kit.game(*n[nearest])) < 0:
        mesh.flip_normals()
    kit.modify(thing, "TRIANGULATE")
    kit.modify(thing, "DECIMATE", ratio=KEEP)
    mesh = thing.data
    mesh.materials.clear()
    mesh.materials.append(bpy.data.materials.get("deep_rock") or bpy.data.materials.new("deep_rock"))
    mesh.shade_smooth()
    kit.sharpen(thing, 48)
    return thing


def outline(points, r, step=STEP, closed=False):
    """Points along a bent line with rounded corners, and the way to its left at each."""
    places, ways = [], []
    count = len(points)
    points = [np.array(q, float) for q in points]
    corners = []
    for i, q in enumerate(points):
        if not closed and i in (0, count - 1):
            corners.append((q, q, None))
            continue
        a, b = points[i - 1], points[(i + 1) % count]
        u, v = (a - q) / np.linalg.norm(a - q), (b - q) / np.linalg.norm(b - q)
        corners.append((q + u * r, q + v * r, q + (u + v) * r))
    spans = count if closed else count - 1
    for i in range(spans):
        start, end = corners[i][1], corners[(i + 1) % count][0]
        long = np.linalg.norm(end - start)
        way = (end - start) / long
        left = np.array([-way[1], way[0]])
        cells = max(1, round(long / step))
        for k in range(cells + 1):
            places.append(start + way * long * k / cells)
            ways.append(left)
        middle = corners[(i + 1) % count][2]
        if middle is not None:
            s, e = end - middle, corners[(i + 1) % count][1] - middle
            for k in range(1, 3):
                t = math.sin(math.pi / 2 * k / 3), math.cos(math.pi / 2 * k / 3)
                off = s * t[1] + e * t[0]
                places.append(middle + off)
                ways.append(-off / np.linalg.norm(off))
    return np.array(places), np.array(ways)


def tunnel(name, axis, sides, ends, high, r=.3):
    """A way with walls and a roof. sides are the faces of its walls, ends where it begins and stops."""
    places, ways = outline([(sides[0], -.04), (sides[0], high - .004), (sides[1], high - .004), (sides[1], -.04)], r)
    ways = -ways  # Inward
    long = np.linspace(ends[0], ends[1], round((ends[1] - ends[0]) / STEP) + 1)
    base = np.zeros((len(long), len(places), 3))
    normal = np.zeros_like(base)
    a, l = (0, 2) if axis == "z" else (2, 0)
    base[..., a], base[..., 1], base[..., l] = places[None, :, 0], places[None, :, 1], long[:, None]
    normal[..., a], normal[..., 1] = ways[None, :, 0], ways[None, :, 1]
    middle = ((sides[0] + sides[1]) / 2, (ends[0] + ends[1]) / 2)
    middle = middle if axis == "z" else middle[::-1]

    def thin(p, n, out, keep):
        end = np.minimum(p[:, l] - ends[0], ends[1] - p[:, l])
        return np.minimum(out, .008 + .15 * smooth(0, .6, end)), keep
    return cover(name, middle, base, normal, thin), middle


def room(name, x0, z0, x1, z1, high, spare=None, r=.35):
    """The walls of a room, all round."""
    places, ways = outline([(x0, z0), (x1, z0), (x1, z1), (x0, z1)], r, closed=True)
    places, ways = np.concatenate([places, places[:1]]), np.concatenate([ways, ways[:1]])
    up = np.linspace(-.04, high - .004, round(high / STEP) + 1)
    base = np.zeros((len(up), len(places), 3))
    normal = np.zeros_like(base)
    base[..., 0], base[..., 2], base[..., 1] = places[None, :, 0], places[None, :, 1], up[:, None]
    normal[..., 0], normal[..., 2] = ways[None, :, 0], ways[None, :, 1]
    middle = ((x0 + x1) / 2, (z0 + z1) / 2)
    return cover(name, middle, base, normal, spare), middle


def roof(name, middle, x0, z0, x1, z1, high, hole):
    """A rock ceiling with an opening for a stair."""
    x, z = np.linspace(x0, x1, round((x1 - x0) / STEP) + 1), np.linspace(z0, z1, round((z1 - z0) / STEP) + 1)
    base = np.zeros((len(z), len(x), 3))
    base[..., 0], base[..., 1], base[..., 2] = x[None], high - .004, z[:, None]
    normal = np.zeros_like(base)
    normal[..., 1] = -1

    def thin(p, n, out, keep):
        away = np.maximum(np.maximum(hole[0] - p[:, 0], p[:, 0] - hole[2]), np.maximum(hole[1] - p[:, 2], p[:, 2] - hole[3]))
        return np.minimum(out, .15 * smooth(0, .4, away) - .02 * (away < .02)), keep & (away > -.1)
    return cover(name, middle, base, normal, thin)


def strata(p, n, out, keep):
    """The cut face with the layers of the street hangs on the dig's north wall."""
    away = np.hypot(np.maximum(0, np.abs(p[:, 0] + 33.5) - 2.85), np.maximum(0, p[:, 1] - 2.75))
    north = p[:, 2] < -8.4
    return np.where(north, np.minimum(out, .15 * smooth(-.02, .5, away) - .02 * (away < .01)), out), keep & ~(north & (away < -.01))


def write(name, things):
    path = f"art/models/deep_rock/{name}.glb"
    kit.export(path, {name.title().replace("_", ""): things}, baked=True)
    note = kit.ROOT / (path + ".import")
    note.write_text(note.read_text().replace("lightmap_texel_size=0.05", "lightmap_texel_size=0.1"))


if __name__ == "__main__":
    kit.start()
    places = {}
    thing, places["long_low"] = tunnel("low", "z", (-37.85, -35.55), (6.17, 26.83), 2.3)
    write("long_low", [thing])
    thing, places["squeeze"] = tunnel("squeeze", "x", (-3.65, -1.95), (-25.83, -20.42), 2.4)
    write("squeeze", [thing])
    thing, places["dig"] = room("dig", -40.85, -8.85, -26.15, 5.85, 3.7, strata)
    write("dig", [thing])
    thing, places["lost_foot"] = room("foot", -40.85, 27.15, -30.15, 33.85, 2.75)
    write("lost_foot", [thing, roof("over", places["lost_foot"], -40.85, 27.15, -30.15, 33.85, 2.75, (-38.7, 30.2, -32.1, 32.4))])
    print("places", {k: tuple(round(float(v), 4) for v in q) for k, q in places.items()})
