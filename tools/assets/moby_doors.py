#!/usr/bin/env python3
"""Makes the doors of the Moby Dick floor: street, chapel, plank, ship and cabin.

  tools/assets/moby_doors.py [paint] [NAME ...]     `paint` draws the textures again first

Each is art/models/door_moby_NAME/ with two parts. "Leaf" starts at its hinge and "Frame" stands in the
middle of the opening, both on the floor. Give an opening in a floor's data "style": "moby_street" to use
one: Door loads it and fits it to the opening. Frames are for walls 0.2 m thick. The textures go in
art/textures/moby_doors_*/. Needs bpy, numpy, scipy and Pillow. Afterwards: tools/assets/compress.py
"""
import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

sys.path.insert(0, str(Path(__file__).resolve().parent))
from shape_kit import *
from moby_ship import fibers, mix, noise, rgb # After shape_kit, which has another `noise`.

JAMB = 0.035 # As Door.JAMB.
GAP = 0.003
WALL = 0.1 # Half the wall's thickness.
THICK = 0.044
IRON, BRASS, INK = ("#24262a", 0.55, 0.7), ("#a5823f", 0.35, 0.9), ("#0c0b0a", 0.9, 0)
TALL = 1024 # Dots from the bottom of a leaf to its top, and half as many across.

# Every leaf is painted over its whole height and width, so that wear falls where hands and boots do.


def write(name, picture, height, strength):
    folder = ROOT / "art/textures" / f"moby_doors_{name}"
    folder.mkdir(parents=True, exist_ok=True)
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * strength
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * strength
    n = np.dstack([-dx, dy, np.ones_like(dx)])
    n = n / np.linalg.norm(n, axis=2, keepdims=True) * 0.5 + 0.5
    for kind, what in (("color", picture), ("normal", n)):
        Image.fromarray((np.clip(what, 0, 1) * 255 + 0.5).astype(np.uint8)).save(folder / f"{kind}.jpg", quality=86)
    line = f"art/textures/moby_doors_{name}/,"
    table = ROOT / "docs/assets.csv"
    lines = [text for text in table.read_text(encoding="utf-8").splitlines() if not text.startswith(line)]
    table.write_text("\n".join([*lines, line + f'"Painted and worn wood of the Moby Dick floor\'s doors ({name}), painted by tools/assets/moby_doors.py",Made for Skyrise,Skyrise,Own work']) + "\n", encoding="utf-8")


def bare(shape, seed, light, dark):
    """Wood with its grain up and down, as a picture and its height."""
    g = fibers((shape[1], shape[0]), seed, 16).T
    cracks = np.clip(gaussian_filter(np.random.default_rng(seed + 5).standard_normal(shape), (34, 0.7), mode="wrap") * 16 - 1.9, 0, 1)
    t = np.clip(0.5 + g * 0.22 + (noise(shape, 90, seed + 6) - 0.5) * 0.5, 0, 1)
    return mix(rgb(dark), rgb(light), t) * (1 - 0.55 * cracks[..., None]), g * 0.05 - cracks * 0.6


def places():
    y, x = np.mgrid[0:TALL, 0:TALL // 2].astype(float)
    return x / (TALL // 2), 1 - y / TALL # Across from the hinge, and up from the floor.


def spot(x, y, at, size): return np.exp(-(((x - at[0]) / size[0]) ** 2 + ((y - at[1]) / size[1]) ** 2))


def near(value, lines, wide): return np.max([np.exp(-((value - line) / wide) ** 2) for line in lines], axis=0)


def painted(name, coat, under, seed, panels, wear=1.0):
    """Paint over an older coat over bare wood. `panels` are [x0, y0, x1, y1] in parts of the leaf."""
    x, y = places()
    wood, relief = bare(x.shape, seed, "a08a6b", "5b4a38")
    chips = noise(x.shape, 9, seed + 20, 5) * 0.62 + noise(x.shape, (50, 9), seed + 21, 3) * 0.38
    worn = 0.29 * near(x, (0, 1), 0.011) + 0.33 * np.exp(-y / 0.03) + 0.12 * np.exp(-(1 - y) / 0.01) \
        + 0.25 * spot(x, y, (0.93, 0.5), (0.05, 0.09)) + 0.1 * spot(x, y, (0.7, 0.13), (0.3, 0.06))
    edge, inside = np.zeros_like(x), np.zeros_like(x)
    for x0, y0, x1, y1 in panels:
        away = np.maximum(np.maximum(x0 - x, x - x1) * 0.87, np.maximum(y0 - y, y - y1) * 2.04) # Meters outside the panel.
        edge = np.maximum(edge, np.exp(-((away - 0.001) / 0.003) ** 2))
        inside = np.maximum(inside, np.exp(-((away + 0.021) / 0.006) ** 2))
        inside = np.maximum(inside, np.exp(-((y - y0) * 2.04 - 0.012) ** 2 / 0.00012) * (x > x0) * (x < x1)) # Dirt lies on the lower molding.
    worn += 0.17 * edge
    gone = np.clip((chips + worn * wear - 0.9) * 26, 0, 1)
    older = np.clip((chips + worn * wear - 0.85) * 26, 0, 1)
    brush = gaussian_filter(np.random.default_rng(seed + 9).standard_normal(x.shape), (40, 0.9), mode="wrap")
    tone = 1 + brush * 0.9 + (noise(x.shape, 130, seed + 10) - 0.5) * 0.36 + (noise(x.shape, (9, 260), seed + 11) - 0.5) * 0.06
    paint_coat = rgb(coat) * tone[..., None]
    paint_coat = mix(paint_coat, rgb("8d8d80"), 0.16 * noise(x.shape, (150, 25), seed + 12) * np.exp(-y / 0.35)) # Splashed by the street.
    paint_coat = mix(paint_coat, rgb("16130f"), 0.55 * inside + 0.2 * spot(x, y, (0.93, 0.47), (0.1, 0.12)))
    picture = mix(mix(paint_coat, rgb(under) * tone[..., None], older), wood, gone)
    cracks = np.clip(gaussian_filter(np.random.default_rng(seed + 30).standard_normal(x.shape), (22, 0.6), mode="wrap") * 14 - 1.9, 0, 1) * (1 - gone)
    write(name, picture * (1 - 0.45 * cracks[..., None]), gaussian_filter((1 - gone) * 0.8 + (1 - older) * 0.3 + relief * (0.25 + gone) - cracks * 0.6, 0.6), 1.3)


def boards(name, edges, light, dark, seed, nails=(), rails=()):
    """Bare planks side by side. `edges` in parts of the width, `nails` and `rails` in parts of the height."""
    x, y = places()
    picture, relief = np.zeros((*x.shape, 3)), np.zeros_like(x)
    for i, (a, b) in enumerate(zip(edges, edges[1:])):
        wood, high = bare(x.shape, seed + i * 40, light, dark)
        here = (x >= a) & (x < b)
        picture[here] = (wood * random.Random(seed + i).uniform(0.82, 1.14))[here]
        relief[here] = high[here]
    for k, (y0, y1) in enumerate(rails):
        wood, high = bare((TALL // 2, TALL), seed + 700 + k * 40, light, dark)
        here = (y >= y0) & (y < y1)
        picture[here], relief[here] = wood.transpose(1, 0, 2)[here] * 0.95, high.T[here]
    dirt = 0.45 * near(x, edges, 0.006) + 0.5 * np.exp(-y / 0.05) * noise(x.shape, 40, seed + 1) + 0.35 * spot(x, y, (0.92, 0.49), (0.1, 0.11))
    for level in nails:
        for a, b in zip(edges, edges[1:]):
            for at in (a + (b - a) * 0.27, a + (b - a) * 0.73):
                dirt += 0.75 * spot(x, y, (at, level), (0.006, 0.0025)) + 0.3 * spot(x, y, (at, level - 0.012), (0.006, 0.016)) # Rust runs down from it.
    write(name, mix(picture, rgb("1a120b"), np.clip(dirt, 0, 0.9)), gaussian_filter(relief, 0.6), 1.4)


def tile(name, light, dark, seed, coat=None):
    """Grain along the picture's width, for frames and rails. It repeats."""
    g, relief = bare((1024, 512), seed, light, dark)
    if coat:
        chips = noise((1024, 512), (20, 6), seed + 3, 5)
        gone = np.clip((chips - 0.8) * 24, 0, 1)
        brush = gaussian_filter(np.random.default_rng(seed + 9).standard_normal((1024, 512)), (40, 0.9), mode="wrap")
        tone = 1 + brush * 0.6 + (noise((1024, 512), 110, seed + 10) - 0.5) * 0.3
        g, relief = mix(rgb(coat) * tone[..., None], g, gone), (1 - gone) * 0.7 + relief * (0.3 + gone)
    write(name, np.rot90(g), np.rot90(gaussian_filter(relief, 0.6)), 1.3)


STREET = [[0.125, 0.115, 0.455, 0.405], [0.545, 0.115, 0.875, 0.405], [0.125, 0.5, 0.455, 0.79], [0.545, 0.5, 0.875, 0.79], [0.125, 0.84, 0.455, 0.945], [0.545, 0.84, 0.875, 0.945]]
CABIN = [[0.12, 0.09, 0.88, 0.4], [0.12, 0.49, 0.88, 0.94]]
PLANKS = [0, 0.19, 0.42, 0.6, 0.8, 1]
NARROW = [0.13 + 0.74 * i / 7 for i in range(8)]
LEDGES = [0.13, 0.5, 0.88]


def textures():
    painted("street", "2a433b", "b3a27c", 11, STREET)
    painted("cabin", "6d6a52", "3f3a2c", 41, CABIN, 0.86)
    boards("plank", PLANKS, "9a7c57", "54402b", 70, LEDGES)
    boards("ship", [0, *NARROW, 1], "8a5f3c", "44291a", 90, rails=((0, 0.115), (0.435, 0.51), (0.94, 1)))
    tile("trim", "a08a6b", "5b4a38", 130, "cfc8b4")
    tile("wood", "9a7c57", "54402b", 150)


# Shapes. x runs across from the hinge, y up and z toward the front.

def on_leaf(thing, name, wide, tall, sill):
    """Lays a leaf's whole picture over a part of it."""
    paint(thing, "#ffffff", 0.62, texture=f"moby_doors_{name}")
    data = thing.data
    for corner in data.loops:
        p = data.vertices[corner.vertex_index].co
        data.uv_layers[0].data[corner.index].uv = ((p.x - GAP) / wide, (p.y - sill) / tall)
    return thing


def along(thing, axis, name="wood", color="#ffffff", rough=0.7):
    """Lays a repeating wood so that its grain runs along x or y, starting anywhere."""
    paint(thing, color, rough, texture=f"moby_doors_{name}")
    data, start_at = thing.data, (random.random(), random.random())
    for face in data.polygons:
        way = max(range(3), key=lambda i: abs(face.normal[i]))
        for corner in face.loop_indices:
            p = data.vertices[data.loops[corner].vertex_index].co
            other = [p[i] for i in range(3) if i != way and i != axis]
            data.uv_layers[0].data[corner].uv = (p[axis] + start_at[0], (other[0] if other else p[(axis + 1) % 3]) * 2 + start_at[1])
    return thing


def flat(what, look): paint(what, look[0], look[1], look[2]); return what


def nested(x0, y0, x1, y1, steps, side):
    """A molding and its panel: rectangles one inside the other, each [how far in, z]."""
    points, faces = [], []
    for inset, z in steps:
        points += [(x0 + inset, y0 + inset, side * z), (x1 - inset, y0 + inset, side * z), (x1 - inset, y1 - inset, side * z), (x0 + inset, y1 - inset, side * z)]
    for i in range(len(steps) - 1):
        faces += [(i * 4 + k, i * 4 + (k + 1) % 4, i * 4 + 4 + (k + 1) % 4, i * 4 + 4 + k) for k in range(4)]
    faces.append(tuple(range(len(points) - 4, len(points))))
    return mesh(points, faces if side > 0 else [face[::-1] for face in faces], "panel", 25)


def bar(x0, y0, x1, y1, thick, round=0.0025, steps=1): return box([x1 - x0, y1 - y0, thick], [(x0 + x1) / 2, y0, 0], round, steps)


def molded(thick, wide=0.024):
    f = thick / 2
    return [[-0.002, f - 0.003], [-0.002, f + 0.003], [0.003, f + 0.0055], [0.008, f + 0.004], [0.011, f - 0.002], [0.017, f - 0.008], [wide, f - 0.011], [wide + 0.006, f - 0.011], [wide + 0.05, f - 0.002], [wide + 0.051, f - 0.0005]]


def knob(x, y, thick, look=BRASS, plate=True):
    parts, holes = [], []
    for side in (1, -1):
        turn = [90 * side, 0, 0]
        parts.append(lathe([[0, 0.058], [0.012, 0.0575], [0.023, 0.051], [0.0275, 0.042], [0.025, 0.033], [0.015, 0.027], [0.009, 0.022], [0.009, 0.006], [0.0, 0.006]][::-1], [x, y, side * thick / 2], 18, turn))
        parts.append(lathe([[0, 0], [0.024, 0], [0.024, 0.003], [0.017, 0.007], [0, 0.007]], [x, y, side * thick / 2], 18, turn))
        if plate: # A keyhole and its cover.
            parts.append(lathe([[0, 0], [0.013, 0], [0.013, 0.003], [0, 0.0035]], [x, y - 0.075, side * thick / 2], 12, turn, 30))
            holes.append(flat(box([0.004, 0.013, 0.002], [x, y - 0.083, side * (thick / 2 + 0.0035)], 0), INK))
    for one in parts: flat(one, look)
    return parts + holes


def rim_lock(x, y, thick):
    """An iron box lock on the back."""
    return flat([box([0.14, 0.1, 0.022], [x - 0.018, y - 0.06, -thick / 2 - 0.011], 0.003, 1)], IRON)


def butts(tall, thick, look=IRON):
    """Hinge knuckles, seen from the side the pins are on."""
    parts = []
    for y in (0.24, tall * 0.52, tall - 0.26):
        for side in (1, -1):
            parts.append(cylinder(0.0065, 0.1, [0.001, y, side * (thick / 2 + 0.002)], 0.002, 8))
            parts.append(box([0.03, 0.098, 0.003], [0.018, y + 0.001, side * (thick / 2 + 0.0005)], 0))
    return flat(parts, look)


def strap(y, long, z, side):
    """A forged strap hinge: tapered, with a round end, nailed on."""
    n = 14
    top = [[0.0, 0.021], [0.04, 0.02], [long * 0.8, 0.0115], [long * 0.86, 0.009]]
    end = [[long * 0.93 + math.cos(a) * 0.024, math.sin(a) * 0.019] for a in [math.radians(160 - 320 * i / n) for i in range(n + 1)]]
    outline = [[x, -h] for x, h in top] + [[x, h] for x, h in end[::-1]] + [[x, h] for x, h in top[::-1]]
    parts = [slab(outline, 0.0055, [0.004, y, side * (z + 0.0026)], 0.0015, steps=1), cylinder(0.01, 0.058, [0.0, y - 0.029, side * (z + 0.004)], 0.003, 10)]
    for x in (0.05, long * 0.36, long * 0.62, long * 0.93):
        parts.append(lathe([[0, 0], [0.0075, 0], [0.006, 0.003], [0, 0.0045]], [x, y, side * (z + 0.005)], 7, [90 * side, 0, 0]))
    return flat(parts, IRON)


def thumb_latch(x, y, z, side):
    """A Suffolk latch: a grip between two leaf-shaped cusps, with its thumb piece."""
    parts = []
    for at, flip in ((y + 0.075, 1), (y - 0.085, -1)):
        cusp = [[0, -0.03], [0.012, -0.022], [0.019, 0.0], [0.013, 0.018], [0.004, 0.026], [0, 0.036], [-0.004, 0.026], [-0.013, 0.018], [-0.019, 0.0], [-0.012, -0.022]]
        parts.append(slab(cusp if flip > 0 else [[-a, -b] for a, b in cusp], 0.004, [x, at, side * (z + 0.002)], 0.001, steps=1))
    parts.append(tube([[x, y + 0.062, side * z], [x, y + 0.055, side * (z + 0.036)], [x, y, side * (z + 0.048)], [x, y - 0.06, side * (z + 0.036)], [x, y - 0.07, side * z]], [0.006, 0.007, 0.0095, 0.007, 0.006], 8, steps=3))
    parts.append(box([0.026, 0.004, 0.034], [x, y + 0.078, side * (z + 0.022)], 0.0015, 1, [14 * side, 0, 0]))
    return flat(parts, IRON)


def latch_bar(x, y, z, side):
    """The other side of a thumb latch: a bar that drops into a catch."""
    return flat([box([0.17, 0.02, 0.006], [x - 0.025, y + 0.065, side * (z + 0.009)], 0.002, 1), box([0.012, 0.055, 0.016], [x + 0.02, y + 0.048, side * (z + 0.008)], 0.002, 1),
                 lathe([[0, 0], [0.011, 0], [0.009, 0.005], [0, 0.007]], [x - 0.105, y + 0.075, side * (z + 0.012)], 8, [90 * side, 0, 0]),
                 tube([[x - 0.04, y + 0.03, side * z], [x - 0.04, y + 0.02, side * (z + 0.03)], [x - 0.04, y - 0.04, side * (z + 0.03)], [x - 0.04, y - 0.05, side * z]], 0.0055, 7, steps=2)], IRON)


def framing(wide, tall, sill, name, color, casing=0.1, proud=0.024, cap=False, sill_color="#8a8074"):
    """The lining of the opening, boards around it on both sides, and what is stepped over."""
    def wood(thing, axis): return along(thing, axis, name, color)
    h = wide / 2
    parts = [wood(box([JAMB + 0.004, tall, WALL * 2 + 0.006], [s * (h - JAMB / 2 + 0.002), 0, 0], 0.003, 1), 1) for s in (-1, 1)]
    parts.append(wood(box([wide - JAMB * 2 + 0.002, JAMB + 0.004, WALL * 2 + 0.004], [0, tall - JAMB, 0], 0.003, 1), 0))
    parts.append(along(box([wide - JAMB * 2 + 0.002, sill - 0.004, WALL * 2 + 0.05 if sill < 0.04 else 0.13], [0, 0, 0], 0.006, 2), 0, "wood", sill_color))
    lap = 0.006 # What shows of the lining's edge beside them.
    for side in (1, -1):
        z = side * (WALL + proud / 2 - 0.003)
        for s in (-1, 1):
            parts.append(wood(box([casing, tall, proud], [s * (h + casing / 2 - JAMB + lap), 0, z], 0.004, 2), 1))
            if cap: # A raised band down the outside edge, and a block at the foot.
                parts.append(wood(box([0.018, tall, proud + 0.012], [s * (h + casing - JAMB + lap - 0.006), 0, z + side * 0.004], 0.005, 2), 1))
                parts.append(wood(box([casing + 0.018, 0.17, proud + 0.018], [s * (h + casing / 2 - JAMB + lap + 0.003), 0, z + side * 0.006], 0.004, 1), 1))
        across = wide + 2 * (casing - JAMB + lap)
        parts.append(wood(box([across + 0.004, casing + (0.02 if cap else 0), proud + 0.003], [0, tall - JAMB + lap, z + side * 0.001], 0.004, 2), 0))
        if cap:
            top = tall - JAMB + lap + casing + 0.018
            for k, (more, high, deep) in enumerate(((0.02, 0.018, 0.02), (0.045, 0.02, 0.036), (0.07, 0.022, 0.05))):
                parts.append(wood(box([across + more, high, proud + deep], [0, top + (0, 0.017, 0.036)[k], z + side * deep / 2], 0.005, 2), 0))
    return parts


def street(name="street", wide=0.95, tall=2.1, description="Six-panel street door in worn green paint, with its frame"):
    start(3)
    sill, w = 0.028, wide - 2 * JAMB - 2 * GAP
    h = tall - JAMB - GAP - sill
    def X(v): return GAP + v * w
    def Y(v): return sill + v * h
    P = STREET
    leaf = [bar(X(0), Y(0), X(P[0][0]), Y(1), THICK), bar(X(P[1][2]), Y(0), X(1), Y(1), THICK)]
    for low, high in ((0, P[0][1]), (P[0][3], P[2][1]), (P[2][3], P[4][1]), (P[4][3], 1)):
        leaf.append(bar(X(P[0][0]), Y(low), X(P[1][2]), Y(high), THICK - 0.0008, 0.0015))
    for p in P[::2]:
        leaf.append(bar(X(p[2]), Y(p[1]), X(P[1][0]), Y(p[3]), THICK - 0.0008, 0.0015))
    for p in P:
        leaf += [nested(X(p[0]), Y(p[1]), X(p[2]), Y(p[3]), molded(THICK), side) for side in (1, -1)]
    for one in leaf: on_leaf(one, "street", w, h, sill)
    board = [slab([[0, 0], [0.026, 0], [0.026, 0.006], [0.012, 0.045], [0, 0.055]], w - 0.02, [GAP + w / 2, sill + 0.004, side * (THICK / 2 - 0.001)], 0, [0, -90 * side, 0]) for side in (1,)]
    for one in board: on_leaf(one, "street", w, h, sill) # Throws the rain off.
    at = X(0.935)
    metal = [*knob(at, 1.0, THICK), *butts(tall, THICK), *rim_lock(at, 1.0, THICK)]
    metal += flat([slab([[-0.045, -0.02], [0.045, -0.02], [0.045, 0.02], [-0.045, 0.02]], 0.004, [X(0.5), Y(0.455), THICK / 2 + 0.001], 0.001, steps=1)], BRASS) if name == "chapel" else []
    frame = framing(wide, tall, sill, "trim", "#ffffff", 0.115, 0.026, True, "#8f8a80")
    save(f"door_moby_{name}", description, shade=0, parts={"Leaf": rooted(leaf + board + metal), "Frame": rooted(frame)})


def rooted(parts):
    parts[0]["origin"] = [0, 0, 0]
    return parts


def plank():
    start(5)
    wide, tall, sill, thick = 0.95, 2.1, 0.02, 0.03
    w = wide - 2 * JAMB - 2 * GAP
    h = tall - JAMB - GAP - sill
    leaf = []
    for i, (a, b) in enumerate(zip(PLANKS, PLANKS[1:])):
        one = bar(GAP + a * w + 0.0012, sill + random.uniform(0, 0.006), GAP + b * w - 0.0012, sill + h - (random.uniform(0, 0.005) if i else 0), thick + random.uniform(-0.002, 0.002), 0.005)
        leaf.append(on_leaf(place(one, [0, 0, 0.004]), "plank", w, h, sill))
    back = -thick / 2 + 0.004
    for level in LEDGES: # Across the back, chamfered, with two braces between that push up from the hinges.
        leaf.append(along(box([w - 0.05, 0.13, 0.026], [GAP + w / 2, sill + level * h - 0.065, back - 0.012], 0.009, 1), 0, color="#e6dccd"))
    for low, high in zip(LEDGES, LEDGES[1:]):
        a, b = [0.06, sill + low * h + 0.066], [w - 0.09, sill + high * h - 0.066]
        rise = b[1] - a[1]
        lean = [[a[0], a[1]], [a[0] + 0.12, a[1]], [b[0] + 0.03, b[1]], [b[0] - 0.09, b[1]]]
        one = slab(lean, 0.024, [0, 0, back - 0.011], 0.006, steps=1)
        paint(one, "#dccfba", 0.7, texture="moby_doors_wood")
        way = math.atan2(rise, b[0] - a[0] - 0.05)
        for corner in one.data.loops:
            p = one.data.vertices[corner.vertex_index].co
            one.data.uv_layers[0].data[corner.index].uv = (p.x * math.cos(way) + p.y * math.sin(way), 2 * (p.y * math.cos(way) - p.x * math.sin(way)))
        leaf.append(one)
    nails = [lathe([[0, 0], [0.006, 0], [0.0045, 0.0025], [0, 0.0035]], [GAP + (a + (b - a) * part) * w, sill + (level + up) * h, thick / 2 + 0.0035], 6, [90, 0, 0])
             for level in LEDGES[1:2] for up in (-0.018, 0.018) for a, b in zip(PLANKS, PLANKS[1:]) for part in (0.27, 0.73)]
    metal = flat(nails, IRON)
    front = thick / 2 + 0.004
    for level in (LEDGES[0], LEDGES[2]):
        metal += strap(sill + level * h, 0.56, front + 0.001, 1)
    at = GAP + w - 0.065
    metal += [*thumb_latch(at, 1.0, front, 1), *latch_bar(at, 1.0, -back, -1)]
    frame = framing(wide, tall, sill, "wood", "#c9bba6", 0.095, 0.022, sill_color="#a89a86")
    save("door_moby_plank", "Ledged and braced plank door with strap hinges and a thumb latch, with its frame", shade=0.55, parts={"Leaf": rooted(leaf + metal), "Frame": rooted(frame)})


def slats(x0, x1, y0, y1, step, name):
    parts, count = [], round_((y1 - y0) / step)
    for i in range(count):
        y = y0 + (i + 0.5) * (y1 - y0) / count - 0.004
        slat = box([x1 - x0 + 0.006, 0.0065, 0.046], [(x0 + x1) / 2, y, 0], 0.002, 1, [41, 0, 0])
        parts.append(flat(slat, ("#67644d", 0.65, 0)) if name == "cabin" else along(slat, 0, "wood", "#a87a58"))
    return parts


def ship():
    """Narrow tongued boards in a frame, with a vent of slats at the top."""
    start(7)
    wide, tall, sill, thick = 0.95, 2.1, 0.05, 0.042
    w = wide - 2 * JAMB - 2 * GAP
    h = tall - JAMB - GAP - sill
    def X(v): return GAP + v * w
    def Y(v): return sill + v * h
    leaf = [bar(X(0), Y(0), X(0.13), Y(1), thick), bar(X(0.87), Y(0), X(1), Y(1), thick)]
    for low, high in ((0, 0.115), (0.435, 0.51), (0.8, 0.84), (0.94, 1)):
        leaf.append(bar(X(0.13), Y(low), X(0.87), Y(high), thick - 0.0008, 0.003))
    for low, high in ((0.115, 0.435), (0.51, 0.8)):
        for a, b in zip(NARROW, NARROW[1:]):
            leaf.append(bar(X(a), Y(low) - 0.004, X(b), Y(high) + 0.004, 0.02, 0.0035))
    for one in leaf: on_leaf(one, "ship", w, h, sill)
    leaf += slats(X(0.13), X(0.87), Y(0.84), Y(0.94), 0.031, "ship")
    at = X(0.935)
    metal = [*knob(at, 1.0, thick), *rim_lock(at, 1.0, thick)]
    for level in (0.0575, 0.4725, 0.97):
        for side in (1, -1): metal += strap(Y(level), 0.3, thick / 2, side)
    metal += flat([box([w * 0.74, 0.09, 0.0025], [GAP + w / 2, Y(0.012), side * (thick / 2 + 0.001)], 0.001, 1) for side in (1, -1)], BRASS)
    frame = framing(wide, tall, sill, "wood", "#8f6a4c", 0.09, 0.024, sill_color="#7d5e45")
    frame += flat([box([wide - 2 * JAMB, 0.004, 0.09], [0, sill - 0.006, 0], 0.0015, 1)], BRASS)
    save("door_moby_ship", "Ship's door of narrow boards with slats at the top and a raised sill, with its frame", shade=0.55, parts={"Leaf": rooted(leaf + metal), "Frame": rooted(frame)})


def cabin():
    """“A thin one, with fixed blinds inserted, in place of upper panels.”"""
    start(9)
    wide, tall, sill, thick = 0.95, 2.1, 0.05, 0.038
    w = wide - 2 * JAMB - 2 * GAP
    h = tall - JAMB - GAP - sill
    def X(v): return GAP + v * w
    def Y(v): return sill + v * h
    low, high = CABIN
    leaf = [bar(X(0), Y(0), X(low[0]), Y(1), thick), bar(X(low[2]), Y(0), X(1), Y(1), thick)]
    for a, b in ((0, low[1]), (low[3], high[1]), (high[3], 1)):
        leaf.append(bar(X(low[0]), Y(a), X(low[2]), Y(b), thick - 0.0008, 0.0015))
    for side in (1, -1):
        leaf.append(nested(X(low[0]), Y(low[1]), X(low[2]), Y(low[3]), molded(thick, 0.022), side))
        for a, b, c, d in ((X(high[0]) - 0.002, Y(high[1]) - 0.002, X(high[0]) + 0.012, Y(high[3]) + 0.002), (X(high[2]) - 0.012, Y(high[1]) - 0.002, X(high[2]) + 0.002, Y(high[3]) + 0.002),
                           (X(high[0]), Y(high[1]) - 0.002, X(high[2]), Y(high[1]) + 0.012), (X(high[0]), Y(high[3]) - 0.012, X(high[2]), Y(high[3]) + 0.002)):
            leaf.append(place(bar(a, b, c, d, 0.01, 0.004), [0, 0, side * (thick / 2 + 0.001)]))
    for one in leaf: on_leaf(one, "cabin", w, h, sill)
    leaf += slats(X(high[0]), X(high[2]), Y(high[1]) + 0.012, Y(high[3]) - 0.012, 0.037, "cabin")
    at = X(0.94)
    metal = [*knob(at, 1.0, thick), *butts(tall, thick, BRASS)]
    metal += flat([box([0.05, 0.17, 0.0025], [at, 0.89, side * (thick / 2 + 0.001)], 0.001, 1) for side in (1, -1)], BRASS)
    metal += flat([box([w * 0.92, 0.1, 0.0025], [GAP + w / 2, Y(0.008), side * (thick / 2 + 0.001)], 0.001, 1) for side in (1, -1)], BRASS)
    frame = framing(wide, tall, sill, "wood", "#7a4a30", 0.085, 0.024, sill_color="#7a4a30")
    frame += flat([box([wide - 2 * JAMB, 0.004, 0.09], [0, sill - 0.006, 0], 0.0015, 1)], BRASS)
    save("door_moby_cabin", "Cabin door with a panel below and fixed blinds above, with its frame", shade=0.55, parts={"Leaf": rooted(leaf + metal), "Frame": rooted(frame)})


def chapel(): street("chapel", 1.2, 2.3, "Wide six-panel chapel door in worn green paint, with its frame")


if __name__ == "__main__":
    names = sys.argv[1:]
    if "paint" in names:
        textures()
        names.remove("paint")
    for make in (street, chapel, plank, ship, cabin):
        if not names or make.__name__ in names:
            make()
