#!/usr/bin/env python3
"""Makes everything in the lost and found on B3: art/models/freight_finds/.

  tools/assets/freight_finds.py                 All of it
  tools/assets/freight_finds.py --only=bear,cap A few, into out/models/ to look at

Each kind has a plainer one beside it named KIND_far, for shelves farther off. FreightThings reads them.
A surface's material is named "cloth|color|metal|rough", where the color may be t (the thing's own tint, or
t0.7 for a darker shade of it) and the cloth is a layer of cloths.webp, which this script writes too.
Shapes nobody gives away are made here with shape_kit. The rest come from the free (CC0) places listed in SOURCES.
Sizes stay those of the first, plainer things, because the shelves are laid out by them.
"""
import base64
import csv
import io
import math
import os
import random
import re
import subprocess
import sys
import zlib
from pathlib import Path

import bpy
import numpy
from PIL import Image, ImageDraw, ImageFilter, ImageFont

sys.path.insert(0, str(Path(__file__).resolve().parent))
import find_model
import shape_kit as kit
from shape_kit import ROOT, TO_BLENDER, Vector, bend, box, copy, cushion, cylinder, finer, lathe, loft, place, rough_up, slab, soften, thin, tube

NAME = "freight_finds"
SOURCES = {
    "shoe": "bk:eefb56b9-da2f-4e9f-ba3e-895ce761dca0", "sneaker": "bk:56a82c29-d8fe-454d-b4d6-8eb44be3e38c", "crutch": "ph:vintage_crutches_01",
    "camera": "ph:Camera_01", "binoculars": "ph:vintage_binocular", "skull": "ov:07b6c2dc02154d09a38864587cbd5a5e", "shell": "bk:e3537153-3e98-46ca-97d8-d17d39303292",
    "bone": "art:museum_cat_femur_left", "mantel_clock": "art:mantel_clock_01",
}
SIDE = 256
DARK, BRASS, PALE, STEEL, WOOD = "#1e1c1b", "#b08a3c", "#d9d0ba", "#a9abad", "#7a4a2a"
T = "t"
kinds: dict = {}
cloths: dict[str, Image.Image] = {}


def kind(function):
    kinds[function.__name__] = function
    return function


# Surfaces.

def look(things, color: str = T, cloth: str = "plain", rough: float = 0.6, metal: float = 0.0, tile: float = 0.12, fit: str = "box"):
    name = f"{cloth}|{color}|{metal}|{rough}"
    surface = bpy.data.materials.get(name)
    if surface is None:
        surface = bpy.data.materials.new(name)
        surface.use_nodes = True
        shader = surface.node_tree.nodes["Principled BSDF"]
        shown = color if color[0] == "#" else "#8a6a4a"
        shader.inputs["Base Color"].default_value = (*[kit._linear(int(shown[i:i + 2], 16) / 255) for i in (1, 3, 5)], 1)
        shader.inputs["Roughness"].default_value = rough
        shader.inputs["Metallic"].default_value = metal
    for thing in things if isinstance(things, (list, tuple)) else [things]:
        thing.data.materials.clear()
        thing.data.materials.append(surface)
        if fit == "box":
            kit._lay(thing, tile)
    return things


def brass(things, color: str = BRASS, rough: float = 0.32):
    return look(things, color, "worn", rough, 0.85)


def leather(things, color: str = T, rough: float = 0.5):
    return look(things, color, "leather", rough)


def wood(things, color: str = WOOD, rough: float = 0.45, tile: float = 0.25):
    return look(things, color, "wood", rough, tile=tile)


# Pictures of parts, in quarters of the layer "print" and rows of the layer "paper".
REGIONS = {"clock": ("print", 0, 0, 0.5, 0.5), "dial": ("print", 0.5, 0, 1, 0.5), "portrait": ("print", 0, 0.5, 0.4, 1), "tower": ("print", 0.5, 0.5, 1, 1),
           "envelope": ("paper", 0, 0, 0.5, 0.25), "ticket": ("paper", 0.5, 0, 1, 0.25), "sticker_a": ("paper", 0, 0.25, 0.25, 0.5), "sticker_b": ("paper", 0.25, 0.25, 0.5, 0.5),
           "label": ("paper", 0.5, 0.25, 1, 0.5), "typed": ("paper", 0, 0.5, 0.5, 1), "tuning": ("paper", 0.5, 0.5, 1, 0.75), "tag": ("paper", 0.5, 0.75, 1, 1)}


def _map(thing, region: str, wide: float, high: float):
    """Lays a picture on a shape that faces +Z, before it is turned."""
    layer, left, top, right, low = REGIONS[region]
    data = thing.data
    while data.uv_layers:
        data.uv_layers.remove(data.uv_layers[0])
    places = data.uv_layers.new(name="UVMap")
    for loop in data.loops:
        p = data.vertices[loop.vertex_index].co
        places.data[loop.index].uv = (left + (p.x / wide + 0.5) * (right - left), 1 - (top + (0.5 - p.y / high) * (low - top)))
    return look(thing, "#ffffff", layer, 0.6, fit="keep")


def picture(region: str, wide: float, high: float, at: list, turn: list = (0, 0, 0)):
    flat = kit.mesh([(-wide / 2, -high / 2, 0), (wide / 2, -high / 2, 0), (wide / 2, high / 2, 0), (-wide / 2, high / 2, 0)], [(0, 1, 2, 3)])
    return place(_map(flat, region, wide, high), at, turn)


def disc(region: str, radius: float, at: list, turn: list = (0, 0, 0), sides: int = 24):
    flat = kit.mesh([(radius * math.cos(math.tau * i / sides), radius * math.sin(math.tau * i / sides), 0) for i in range(sides)], [tuple(range(sides))])
    return place(_map(flat, region, radius * 2, radius * 2), at, turn)


# Shapes.

def melt(things: list, voxel: float, faces: int, smooth: int = 6):
    """Runs shapes together into one skin."""
    with bpy.context.temp_override(active_object=things[0], object=things[0], selected_editable_objects=things, selected_objects=things):
        bpy.ops.object.join()
    whole = things[0]
    skin = whole.modifiers.new("skin", "REMESH")
    skin.mode = "VOXEL"
    skin.voxel_size = voxel
    even = whole.modifiers.new("even", "SMOOTH")
    even.iterations = smooth
    kit.apply(whole)
    whole["smooth"] = 80
    return thin(whole, faces)


def ball(radius, at: list = (0, 0, 0), turn: list = (0, 0, 0), sides: int = 16):
    size = (radius,) * 3 if isinstance(radius, (int, float)) else radius
    rows = max(4, sides // 2)
    return place(lathe([[math.sin(math.pi * i / rows), -math.cos(math.pi * i / rows)] for i in range(rows + 1)], sides=sides, sharp=80), at, turn, size)


def ring(radius: float, thick: float, at: list, turn: list = (0, 0, 0), sides: int = 20, around: int = 6):
    path = [(radius * math.cos(math.tau * i / sides), 0, radius * math.sin(math.tau * i / sides)) for i in range(sides)]
    return place(tube(path, thick, around, True, 1), at, turn)


def ribbon(line: list, wide: float, thick: float):
    """A strip `wide` along x, following [z, y] points."""
    count = len(line)
    left = []
    for i, (z, y) in enumerate(line):
        a, b = line[max(0, i - 1)], line[min(count - 1, i + 1)]
        dz, dy = b[0] - a[0], b[1] - a[1]
        far = math.hypot(dz, dy) or 1
        left.append(((z - dy / far * thick / 2, y + dz / far * thick / 2), (z + dy / far * thick / 2, y - dz / far * thick / 2)))
    points = [(x, y, z) for x in (-wide / 2, wide / 2) for pair in left for z, y in pair]
    n = count * 2
    faces = []
    for i in range(count - 1):
        a, b, c, d = i * 2, i * 2 + 1, i * 2 + 3, i * 2 + 2
        faces += [(a, d, n + d, n + a), (b, n + b, n + c, c), (a, b, c, d), (n + a, n + d, n + c, n + b)]
    faces += [(0, n, n + 1, 1), (n - 2, n - 1, 2 * n - 1, 2 * n - 2)]
    strip = kit.mesh(points, faces, "ribbon", 50)
    kit._outward(strip)
    return strip


def curve(points: list, steps: int = 4) -> list:
    """The same [x, y] points with a smooth line through them, closed."""
    n, line = len(points), []
    for i in range(n):
        a, b, c, d = (Vector(points[(i + k) % n]) for k in (-1, 0, 1, 2))
        for step in range(steps):
            t = step / steps
            line.append(tuple(0.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3)))
    return line


def fit(thing, low: list, high: list, grow: bool = False):
    """Moves and sizes a shape so that it stands in a box."""
    points = [v.co for v in thing.data.vertices]
    least, most = ([pick(p[i] for p in points) for i in range(3)] for pick in (min, max))
    by = [(high[i] - low[i]) / max(1e-6, most[i] - least[i]) for i in range(3)]
    by = by if grow else [min(by)] * 3
    place(thing, [-(least[0] + most[0]) / 2 * by[0], -least[1] * by[1], -(least[2] + most[2]) / 2 * by[2]], scale=by)
    return place(thing, [(low[0] + high[0]) / 2, low[1], (low[2] + high[2]) / 2])


def bring(source: str, faces: int, turn: list = (0, 0, 0), color: str = "#ffffff", rough: float = 0.6, metal: float = 0.0, only: str = "", drop: str = "-", gray: bool = False):
    """A model from somewhere else, as one shape with its picture as a layer."""
    where = SOURCES[source]
    if where.startswith("art:"):
        folder = ROOT / "art/models" / where[4:]
        file = folder / f"{where[4:]}.gltf"
    else:
        folder = find_model.CACHE / "raw" / where.replace(":", "_")
        file = next((folder / n for n in ("raw.glb", "raw.gltf") if (folder / n).exists()), None)
        if file is None:
            folder.mkdir(parents=True, exist_ok=True)
            file, _about = find_model.download(where, folder)
        if file.suffix == ".glb" and b"draco" in file.read_bytes()[:200_000]: # bpy can't unpack these.
            packed, file = file, folder / "unpacked.glb"
            if not file.exists():
                subprocess.run([os.environ.get("GLTF_TRANSFORM", "gltf-transform"), "copy", packed, file], check=True, stdout=subprocess.DEVNULL)
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(file))
    new = [thing for thing in bpy.data.objects if thing not in before]
    shapes = []
    for thing in new:
        if thing.type == "MESH":
            print("   part", thing.name, len(thing.data.polygons), [m.name for m in thing.data.materials if m])
        if thing.type == "MESH" and only.lower() in thing.name.lower() and drop.lower() not in thing.name.lower():
            thing.data = thing.data.copy()
            thing.data.transform(TO_BLENDER.inverted() @ thing.matrix_world)
            shapes.append(thing)
    for thing in shapes:
        thing.parent = None
        thing.matrix_world = kit.Matrix.Identity(4)
    surface = next(m for m in shapes[0].data.materials if m)
    for thing in new:
        if thing not in shapes:
            bpy.data.objects.remove(thing)
    if len(shapes) > 1:
        with bpy.context.temp_override(active_object=shapes[0], object=shapes[0], selected_editable_objects=shapes, selected_objects=shapes):
            bpy.ops.object.join()
    whole = shapes[0]
    layer = "own_" + source
    if "Principled BSDF" not in surface.node_tree.nodes: # It has its own light in it.
        layer = "plaster"
    elif layer not in cloths:
        node = surface.node_tree.nodes["Principled BSDF"].inputs["Base Color"].links[0].from_node
        while node.type != "TEX_IMAGE":
            node = next(i for i in node.inputs if i.links).links[0].from_node
        cloths[layer] = _nameless(_pixels(node.image, gray), source)
    weld = whole.modifiers.new("weld", "WELD")
    weld.merge_threshold = 1e-5
    kit.apply(whole)
    whole["smooth"] = 60
    thin(whole, faces)
    place(whole, turn=turn)
    return look(whole, color, layer, rough, metal, fit="box" if layer == "plaster" else "keep")


def _nameless(picture: Image.Image, source: str) -> Image.Image:
    """Paints over the makers' names and badges in a borrowed picture. Look for new ones when adding a source."""
    for spot, paint in {"camera": [((0, 50, 164, 60), (13, 13, 13))], "shoe": [((146, 66, 192, 95), (22, 22, 22))]}.get(source, []):
        picture.paste(paint, spot)
    if source == "camera": # The red badge.
        colors = numpy.asarray(picture).copy()
        colors[(colors[..., 0] > 60) & (colors[..., 1] < colors[..., 0] * 0.35)] = (24, 24, 24)
        picture = Image.fromarray(colors)
    return picture


def _pixels(image, gray: bool) -> Image.Image:
    wide, high = image.size
    raw = numpy.empty(wide * high * 4, dtype=numpy.float32)
    image.pixels.foreach_get(raw)
    shown = Image.fromarray((raw.reshape(high, wide, 4)[::-1, :, :3] * 255).clip(0, 255).astype("uint8")).resize((SIDE, SIDE), Image.LANCZOS)
    if gray:
        flat = numpy.asarray(shown.convert("L")).astype(float)
        flat = (flat / numpy.percentile(flat, 80) * 215).clip(0, 255)
        shown = Image.fromarray(flat.astype("uint8")).convert("RGB")
    return shown


# Worn and carried.

def _furled():
    rows = []
    for x, r in [(-0.36, 0.008), (-0.33, 0.013), (-0.2, 0.02), (0.0, 0.028), (0.075, 0.029), (0.09, 0.024), (0.105, 0.029), (0.2, 0.038), (0.245, 0.043)]:
        rows.append([(x, 0.045 + r * (1 + 0.2 * math.cos(8 * a + x * 9)) * math.sin(a + x * 1.5), r * (1 + 0.2 * math.cos(8 * a + x * 9)) * math.cos(a + x * 1.5))
                     for a in (math.tau * i / 24 for i in range(24))])
    return loft(rows, smooth=50)


@kind
def umbrella():
    look(_furled(), T, "wool", 0.85, tile=0.05)
    brass(lathe([[0.003, 0], [0.005, 0.06], [0.008, 0.07], [0.008, 0.1]], [-0.44, 0.045, 0], 8, [0, 0, -90]), STEEL)
    look(ring(0.027, 0.004, [0.09, 0.045, 0], [0, 0, 90], 14, 4), DARK, rough=0.5)
    brass(lathe([[0.012, 0], [0.014, 0.004], [0.014, 0.016], [0.011, 0.02]], [0.27, 0.045, 0], 10, [0, 0, -90]))
    brass(cylinder(0.006, 0.06, [0.22, 0.045, 0], 0, 8, [0, 0, -90]), STEEL)
    wood(tube([(0.29, 0.045, 0), (0.4, 0.045, 0), (0.446, 0.045, 0.016), (0.456, 0.045, 0.05), (0.435, 0.045, 0.076), (0.41, 0.045, 0.07)], [0.0095, 0.011, 0.0115, 0.0115, 0.011, 0.012], 8, steps=3), "#5a3a22", 0.35)


@kind
def umbrella_open():
    ring_at = [(0.02, 0.77), (0.13, 0.755), (0.27, 0.71), (0.39, 0.64), (0.47, 0.57), (0.495, 0.535)]
    points, faces, n = [], [], 32
    for r, y in ring_at:
        for i in range(n):
            a = math.tau * i / n
            between = abs(math.sin(4 * a)) # 0 on a rib.
            inward = r * (1 - 0.07 * between * (r / 0.5) ** 2)
            points.append((inward * math.sin(a), y - 0.022 * between * math.sin(math.pi * min(1, r / 0.5)) + (0.018 * between if r > 0.48 else 0), inward * math.cos(a)))
    for k in range(len(ring_at) - 1):
        faces += [(k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i)[::-1] for i in range(n)]
    faces.append(tuple(range(n)))
    top = kit.mesh(points, faces, "top", 30)
    kit._outward(top)
    look(top, T, "wool", 0.85, tile=0.05)
    for i in range(8):
        a = math.tau * i / 8
        way = (math.sin(a), math.cos(a))
        brass(tube([(way[0] * r, y - 0.006, way[1] * r) for r, y in ring_at], 0.0018, 3, steps=1), STEEL)
        brass(tube([(way[0] * 0.01, 0.52, way[1] * 0.01), (way[0] * 0.27, 0.7, way[1] * 0.27)], 0.0016, 3, steps=1), STEEL)
    brass(cylinder(0.005, 0.74, [0, 0.07, 0], 0, 6), STEEL)
    brass(lathe([[0.011, 0], [0.013, 0.01], [0.008, 0.04], [0.005, 0.04]], [0, 0.49, 0], 8), STEEL)
    brass(lathe([[0.02, 0], [0.006, 0.012], [0.004, 0.05], [0, 0.052]], [0, 0.77, 0], 8), STEEL)
    wood(tube([(0, 0.1, 0), (0, 0.0, 0), (0.016, -0.036, 0), (0.05, -0.04, 0), (0.07, -0.01, 0)], 0.011, 8, steps=3), "#5a3a22", 0.35)


@kind
def cane():
    wood(tube([(-0.43, 0.012, 0), (0, 0.012, 0), (0.34, 0.012, 0), (0.41, 0.0125, 0.015), (0.427, 0.013, 0.05), (0.41, 0.013, 0.085), (0.375, 0.013, 0.1)],
              [0.0085, 0.01, 0.011, 0.0115, 0.0115, 0.011, 0.0125], 10, steps=4), "#4a2c1a", 0.3)
    brass(lathe([[0.0115, 0], [0.0125, 0.003], [0.0125, 0.022], [0.0115, 0.025]], [0.29, 0.012, 0], 10, [0, 0, -90]))
    look(lathe([[0, 0], [0.0125, 0.002], [0.0125, 0.02], [0.01, 0.028], [0, 0.028]], [-0.452, 0.0125, 0], 10, [0, 0, -90]), DARK, rough=0.8)


@kind
def crutch():
    one = bring("crutch", 700, only="crutch01")
    corners = [v.co for v in one.data.vertices]
    least, most = ([pick(p[i] for p in corners) for i in range(3)] for pick in (min, max))
    print("   crutch is", least, most)
    fit(place(one, turn=[90, 0, 0] if most[1] - least[1] > most[2] - least[2] else [0, 0, 0]), [-0.12, 0, -0.6], [0.12, 0.06, 0.57])
    place(one, turn=[0, 90, 0])


def _hat(outline: list, sides: int, change, cloth: str, color: str, rough: float, tile: float = 0.06):
    hat = lathe(outline, sides=sides, sharp=70)
    bend(hat, change)
    return look(hat, color, cloth, rough, tile=tile)


@kind
def fedora():
    def shape(x, y, z):
        r, a = math.hypot(x, z), math.atan2(x, z)
        if r > 0.105 and y < 0.05: # The brim turns up at the sides and down in front.
            out = (r - 0.1) / 0.07
            y += out * (0.022 * abs(math.sin(a)) ** 1.5 + 0.012 * max(0, -math.cos(a)) - 0.003 * max(0, math.cos(a)))
        up = max(0, (y - 0.06) / 0.07)
        if up > 0 and r < 0.1:
            x *= 1 - 0.38 * up * max(0, min(1, (z + 0.02) / 0.1)) # Pinched in front.
            if r < 0.055:
                y -= 0.024 * (1 - (x / 0.05) ** 2) * (1 - max(0, r - 0.03) / 0.025 * 0.9)
        return [x * 0.93, y + (0.012 * up if z > 0 else 0), z * 1.0]
    _hat([[0.094, 0.012], [0.13, 0.008], [0.165, 0.004], [0.169, 0.008], [0.165, 0.011], [0.13, 0.013], [0.1, 0.017], [0.0965, 0.03], [0.095, 0.05], [0.093, 0.075], [0.088, 0.1],
          [0.076, 0.117], [0.058, 0.124], [0.042, 0.123], [0.022, 0.122], [0, 0.121]], 36, shape, "wool", T, 0.92)
    band = lathe([[0.0985, 0.017], [0.101, 0.019], [0.099, 0.043], [0.0965, 0.044]], sides=36)
    look(bend(band, lambda x, y, z: [x * 0.93, y, z]), DARK, "cloth", 0.5, tile=0.04)
    look(place(cushion([0.035, 0.022, 0.012], plump=0.3, cuts=2), [-0.0945, 0.02, 0.0], [0, 90, 0]), DARK, "cloth", 0.5, tile=0.04)
    look(box([0.012, 0.026, 0.015], [-0.095, 0.018, 0], 0.003, 1, [0, 90, 0]), DARK, "cloth", 0.5, tile=0.04)


@kind
def bowler():
    def shape(x, y, z):
        r, a = math.hypot(x, z), math.atan2(x, z)
        if r > 0.103 and y < 0.045:
            y += (r - 0.1) / 0.045 * 0.014 * abs(math.sin(a)) ** 2
        return [x * 0.92, y, z * 1.02]
    _hat([[0.098, 0.014], [0.12, 0.01], [0.134, 0.013], [0.141, 0.021], [0.138, 0.027], [0.132, 0.024], [0.12, 0.017], [0.104, 0.017], [0.0995, 0.026], [0.099, 0.055], [0.093, 0.088],
          [0.077, 0.114], [0.052, 0.13], [0.025, 0.136], [0, 0.137]], 32, shape, "wool", "#2c292a", 0.7)
    band = lathe([[0.1, 0.018], [0.103, 0.02], [0.1015, 0.042], [0.099, 0.043]], sides=32)
    look(bend(band, lambda x, y, z: [x * 0.92, y, z * 1.02]), "#0f0e0f", "cloth", 0.35, tile=0.04)
    look(box([0.05, 0.022, 0.008], [-0.0965, 0.02, 0], 0.003, 1, [0, 90, 0]), "#0f0e0f", "cloth", 0.35, tile=0.04)


@kind
def boater():
    oval = lambda x, y, z: [x * 0.94, y, z]
    _hat([[0.09, 0.002], [0.156, 0.0], [0.16, 0.004], [0.156, 0.009], [0.102, 0.009], [0.1, 0.012], [0.1, 0.082], [0.096, 0.088], [0.07, 0.0895], [0, 0.09]], 32, oval, "straw", "#d9c48a", 0.7, 0.05)
    look(bend(lathe([[0.1005, 0.011], [0.1035, 0.013], [0.1035, 0.043], [0.1005, 0.045]], sides=32), oval), "#7a2a2a", "cloth", 0.5, tile=0.04)
    look(bend(lathe([[0.1032, 0.022], [0.1043, 0.0225], [0.1043, 0.0335], [0.1032, 0.034]], sides=32), oval), "#e4dcc6", "cloth", 0.5, tile=0.04)
    look(box([0.05, 0.026, 0.008], [-0.099, 0.014, 0], 0.003, 1, [0, 90, 0]), "#7a2a2a", "cloth", 0.5, tile=0.04)


@kind
def cap():
    def shape(x, y, z):
        a = math.atan2(x, z)
        r = math.hypot(x, z)
        fold = 1 - 0.035 * abs(math.cos(4 * a)) ** 12 * min(1, r / 0.05) # Eight panels.
        slump = 0.72 if y < 0.035 else 1
        return [x * fold, y * (0.88 + 2.2 * max(-0.05, -z) * (y / 0.09)) - (0.012 * max(0, z / 0.1) if y > 0.03 else 0), z * fold * 1.02 + (0.018 if y > 0.035 else 0) * slump]
    crown = lathe([[0.08, 0.004], [0.088, 0.0], [0.09, 0.018], [0.093, 0.026], [0.11, 0.045], [0.111, 0.058], [0.1, 0.074], [0.07, 0.088], [0.035, 0.094], [0, 0.095]], sides=40, sharp=45)
    look(bend(crown, shape), T, "tweed", 0.95, tile=0.09)
    look(ball([0.011, 0.007, 0.011], [0, 0.084, 0.018], sides=8), T, "tweed", 0.95)
    points = [(0.092 * math.sin(a), 0.088 * math.cos(a)) for a in [math.radians(d) for d in range(-62, 63, 12)]]
    front = [(0.085 * math.sin(a), 0.088 * math.cos(a) + 0.078 * math.cos(a * 1.35)) for a in [math.radians(d) for d in range(60, -61, -12)]]
    peak = slab([(x, -z) for x, z in points + front][::-1], 0.006, round=0.0015, steps=1)
    place(peak, turn=[-90, 0, 0])
    points = [v.co.z for v in peak.data.vertices]
    if max(points) < 0.1:
        bend(peak, lambda x, y, z: [x, y, -z])
        kit._outward(peak)
    look(bend(peak, lambda x, y, z: [x, y + 0.022 - 1.9 * x * x - 0.12 * (z - 0.08), z]), "t0.8", "tweed", 0.95, tile=0.09)


@kind
def hat_box():
    look(lathe([[0, 0], [0.166, 0], [0.169, 0.003], [0.169, 0.2], [0, 0.2]], sides=36), T, "paper_stripe", 0.7, tile=0.12)
    look(lathe([[0.17, 0.17], [0.175, 0.171], [0.176, 0.218], [0.174, 0.223], [0.16, 0.226], [0, 0.228]], sides=36), PALE, "paint", 0.7, tile=0.12)
    look(lathe([[0.1755, 0.2], [0.177, 0.201], [0.177, 0.213], [0.1755, 0.214]], sides=36), "t0.6", "cloth", 0.5)
    look(tube([(-0.17, 0.215, 0), (-0.12, 0.228, 0), (-0.05, 0.25, 0), (0, 0.262, 0), (0.05, 0.25, 0), (0.12, 0.228, 0), (0.17, 0.215, 0)], 0.0045, 6, steps=2), "#8a6a44", "rope", 0.8, tile=0.03)
    picture("tag", 0.09, 0.045, [0.02, 0.09, 0.1695])


@kind
def glove(stand: bool = True, cloth: str = "leather"):
    parts = [cushion([0.078, 0.09, 0.028], [0, 0.062, 0], 0.55, cuts=3), box([0.062, 0.07, 0.022], [0, 0.0, 0], 0.01)]
    for x, high, lean, r in [(-0.03, 0.044, -7, 0.0088), (-0.0105, 0.058, -2, 0.0095), (0.0095, 0.063, 1, 0.0095), (0.0285, 0.054, 6, 0.0092)]:
        way = Vector((math.sin(math.radians(lean)), math.cos(math.radians(lean)), 0))
        a = Vector((x, 0.13, 0))
        parts.append(tube([a, a + way * high * 0.5, a + way * high * 0.8 + Vector((0, 0, 0.004)), a + way * high + Vector((0, 0, 0.007))], [r * 1.05, r, r * 0.95, r * 0.7], 10, steps=2))
    parts.append(tube([(0.022, 0.072, 0.004), (0.048, 0.1, 0.008), (0.06, 0.128, 0.012), (0.064, 0.143, 0.014)], [0.014, 0.0115, 0.0105, 0.007], 10, steps=2))
    hand = melt(parts, 0.0035, 620, 4)
    look(hand, T, cloth, 0.55 if cloth == "leather" else 0.95)
    cuff = lathe([[0.03, 0.0], [0.039, 0.0], [0.04, 0.006], [0.038, 0.012], [0.036, 0.013]], sides=18)
    look(bend(cuff, lambda x, y, z: [x * 0.98, y, z * 0.5]), "t0.7", cloth, 0.6)
    for x in (-0.014, 0, 0.014):
        look(tube([(x, 0.078, 0.0125), (x * 0.95, 0.1, 0.0142), (x * 0.9, 0.122, 0.0125)], 0.0011, 4, steps=1), "t0.6", rough=0.7)
    if not stand:
        return
    for thing in [t for t in bpy.context.scene.objects if t.get("open")]:
        place(thing, [0, 0.004, -0.004], [-14, 0, 0])
    wood(box([0.1, 0.012, 0.07], [0, 0, -0.012], 0.003, 1), "#8a6a44")
    wood(tube([(0, 0.01, -0.035), (0, 0.15, -0.055)], 0.005, 6, steps=1), "#8a6a44")


@kind
def scarf():
    line, y, deep = [], 0.008, 0.095
    for layer in range(4):
        side = 1 if layer % 2 == 0 else -1
        size = deep - 0.004 * layer
        line += [(-side * size, y), (-side * size * 0.4, y + 0.002), (side * size * 0.4, y - 0.001), (side * size, y)]
        if layer < 3:
            line += [(side * (size + 0.009), y + 0.005), (side * (size + 0.009), y + 0.014)]
        y += 0.0195
    strip = finer(ribbon(line, 0.29, 0.015), 1)
    rough_up(strip, 0.006, 0.09)
    look(strip, T, "knit", 0.97, tile=0.08)
    for x in (-0.09, -0.06, 0.06, 0.09): # Pale stripes across the ends.
        look(rough_up(finer(box([0.012, 0.0025, 0.17], [x, y - 0.0125, -0.004], 0.001, 1), 1), 0.003, 0.09), PALE, "knit", 0.97, tile=0.08)
    dice = random.Random(3)
    for i in range(15):
        x = -0.133 + i * 0.019
        sway = dice.uniform(-0.006, 0.006)
        look(tube([(x, 0.07, 0.083), (x + sway * 0.5, 0.06, 0.098), (x + sway, 0.04 + dice.uniform(0, 0.012), 0.1)], [0.0045, 0.0032, 0.004], 5, steps=2), PALE if i % 3 == 0 else T, "knit", 0.97, tile=0.03)


def _shoe(faces: int, at: list, mirror: bool = False, color: str = T, rough: float = 0.45, high: float = 0.103):
    one = bring("shoe", faces, color=color, rough=rough, gray=True)
    _along_z(one)
    fit(one, [-0.05, 0, -0.14], [0.05, high + 0.03, 0.145])
    if mirror:
        bend(one, lambda x, y, z: [-x, y, z])
        one.data.flip_normals()
    return place(one, at)


def _along_z(one):
    """Lays the long side along z, toe to the front (the toe is the lower end)."""
    points = [v.co for v in one.data.vertices]
    span = [max(p[i] for p in points) - min(p[i] for p in points) for i in range(3)]
    if span[0] > span[2]:
        place(one, turn=[0, 90, 0])
    points = [v.co for v in one.data.vertices]
    middle = (max(p.z for p in points) + min(p.z for p in points)) / 2
    front = max(p.y for p in points if p.z > middle + span[0] * 0.2 or p.z > middle + 0.3 * max(span))
    back = max(p.y for p in points if p.z < middle - 0.3 * max(span))
    if front > back:
        place(one, turn=[0, 180, 0])
    return one


@kind
def shoe():
    _shoe(620, [-0.055, 0, 0])
    _shoe(620, [0.055, 0, 0.004], True)


@kind
def one_shoe():
    _shoe(760, [0, 0, 0])


@kind
def bowling_shoe():
    one = bring("sneaker", 850)
    fit(_along_z(one), [-0.05, 0, -0.145], [0.05, 0.13, 0.145])


@kind
def boot():
    for side in (-1, 1):
        _shoe(480, [side * 0.066, 0, 0], side > 0, rough=0.4)
        rows = []
        for y, wide, deep, z in [(0.07, 0.033, 0.05, -0.052), (0.095, 0.034, 0.047, -0.062), (0.12, 0.036, 0.046, -0.068), (0.17, 0.042, 0.05, -0.071), (0.22, 0.048, 0.055, -0.073), (0.262, 0.05, 0.057, -0.074), (0.262, 0.045, 0.052, -0.074), (0.2, 0.04, 0.047, -0.072)]:
            slouch = 0.0035 * math.sin(y * 120)
            rows.append([(side * 0.066 + (wide + slouch) * math.cos(a), y + 0.006 * math.sin(a) * (y > 0.25), z + (deep + slouch) * math.sin(a)) for a in (math.tau * i / 18 for i in range(18))])
        leather(loft(rows, smooth=60), T, 0.42)
        look(tube([(side * 0.066 + 0.0505 * math.cos(a), 0.2645 + 0.006 * math.sin(a), -0.074 + 0.0575 * math.sin(a)) for a in (math.tau * i / 16 for i in range(16))], 0.0028, 4, True, 1), "t0.6", "leather", 0.5)
        for edge in (-1, 1):
            look(ribbon([(-0.092, 0.24), (-0.09, 0.268), (-0.075, 0.274), (-0.06, 0.268), (-0.058, 0.24)], 0.004, 0.002), "t0.7", "cloth", 0.8)
            place(bpy.context.scene.objects[-1], [side * 0.066 + edge * 0.0515, 0, 0])


@kind
def roller_skate():
    _shoe(620, [0, 0.05, 0], color="#efe8d6", rough=0.4, high=0.1)
    brass(box([0.05, 0.005, 0.22], [0, 0.047, 0], 0.002, 1), STEEL)
    for z in (-0.075, 0.08):
        brass(box([0.022, 0.02, 0.03], [0, 0.029, z], 0.004, 1), STEEL)
        brass(cylinder(0.0045, 0.084, [-0.042, 0.027, z], 0, 8, [0, 0, -90]), STEEL)
        for side in (-1, 1):
            look(lathe([[0.008, 0], [0.024, 0], [0.027, 0.004], [0.027, 0.018], [0.024, 0.022], [0.008, 0.022]], [side * 0.03 - 0.011, 0.027, z], 16, [0, 0, -90]), T, rough=0.45)
            brass(cylinder(0.008, 0.002, [side * 0.0425 - (0.002 if side > 0 else 0), 0.027, z], 0, 6, [0, 0, -90]), STEEL)
    look(lathe([[0, 0], [0.013, 0], [0.015, 0.008], [0.012, 0.022], [0, 0.022]], [0, 0.024, 0.118], 12), T, rough=0.8)


@kind
def handbag():
    rows = []
    for y, wide, deep in [(0.0, 0.128, 0.036), (0.008, 0.136, 0.043), (0.05, 0.138, 0.044), (0.11, 0.131, 0.037), (0.16, 0.12, 0.021), (0.182, 0.112, 0.011), (0.187, 0.11, 0.009)]:
        rows.append([(math.copysign(abs(math.cos(a)) ** 0.4, math.cos(a)) * wide, y - 0.004 * math.sin(a * 3) * (0.05 < y < 0.15), math.copysign(abs(math.sin(a)) ** 0.55, math.sin(a)) * deep) for a in (math.tau * i / 24 for i in range(24))])
    leather(loft(rows, smooth=50), T, 0.4)
    for side in (-1, 1): # A folded seam down the front and a piped bottom.
        look(tube([(side * 0.07, 0.17, 0.0165), (side * 0.076, 0.11, 0.0385), (side * 0.079, 0.05, 0.0445), (side * 0.078, 0.01, 0.0435)], 0.0018, 4, steps=2), "t0.7", "leather", 0.5)
        brass(tube([(-0.112, 0.186, side * 0.006), (0, 0.192, side * 0.007), (0.112, 0.186, side * 0.006)], 0.0042, 6, steps=2))
    for x in (-0.007, 0.007):
        brass(ball(0.0085, [x, 0.202, -x * 0.7], sides=10))
    for side in (-1, 1):
        brass(ring(0.0105, 0.0018, [side * 0.082, 0.197, 0], [90, 0, 0], 12, 4))
    leather(tube([(-0.082, 0.206, 0), (-0.075, 0.255, 0), (-0.045, 0.305, 0), (0, 0.32, 0), (0.045, 0.305, 0), (0.075, 0.255, 0), (0.082, 0.206, 0)], [0.0045, 0.006, 0.007, 0.0075, 0.007, 0.006, 0.0045], 7, steps=2), "t0.85")
    for x in (-0.125, 0.125):
        for z in (-0.034, 0.034):
            brass(ball([0.006, 0.004, 0.006], [x * 0.93, 0.002, z * 0.8], sides=6))


@kind
def wallet():
    for i, (y, turn) in enumerate([(0.0, 0), (0.0135, 3.5)]):
        leaf = box([0.118, 0.009, 0.092], [0, y, 0], 0.0035, 2, [0, turn * 0.6, turn])
        leather(rough_up(finer(leaf, 1), 0.0014, 0.05, i), T, 0.4)
        look(tube([(-0.0555, y + 0.0095, -0.042), (0.0555, y + 0.0095 + turn * 0.0017, -0.042), (0.0555, y + 0.0095 + turn * 0.0017, 0.042), (-0.0555, y + 0.0095, 0.042)], 0.0006, 3, True, 1), "#c9b48a", rough=0.8)
    look(box([0.105, 0.0035, 0.084], [0.002, 0.0098, 0.001], 0.001, 1, [0, 1, 1]), "#8f9a78", "paint", 0.9)
    leather(tube([(-0.0585, 0.0105, -0.043), (-0.061, 0.011, 0), (-0.0585, 0.0105, 0.043)], 0.0075, 6, steps=2), "t0.85", 0.4)
    brass(cylinder(0.005, 0.002, [0.045, 0.0258, 0], 0.0005, 10))


@kind
def spectacles():
    for side in (-1, 1):
        rim = ring(0.0255, 0.0021, [side * 0.033, 0.03, 0.04], [82, 0, 0], 22, 6)
        brass(rim, T)
        brass(tube([(side * 0.058, 0.038, 0.038), (side * 0.0625, 0.0375, 0.034), (side * 0.063, 0.034, -0.02), (side * 0.062, 0.027, -0.055), (side * 0.058, 0.008, -0.074)], [0.0022, 0.0018, 0.0015, 0.0019, 0.0024], 5, steps=3), T)
        brass(box([0.005, 0.006, 0.005], [side * 0.0605, 0.0345, 0.036], 0.001, 1), T)
        look(ball([0.0035, 0.006, 0.002], [side * 0.012, 0.024, 0.034], [0, side * 30, 0], 6), "#d8c8b0", rough=0.3)
        brass(tube([(side * 0.0125, 0.026, 0.035), (side * 0.013, 0.03, 0.037), (side * 0.0095, 0.033, 0.039)], 0.0008, 3, steps=1), T)
    brass(tube([(-0.0085, 0.035, 0.0395), (-0.004, 0.0405, 0.04), (0.004, 0.0405, 0.04), (0.0085, 0.035, 0.0395)], 0.0017, 5, steps=2), T)


@kind
def dentures():
    look(lathe([[0, 0.003], [0.031, 0.0], [0.034, 0.003], [0.0385, 0.046], [0.0375, 0.048], [0.036, 0.046], [0.032, 0.012], [0, 0.01]], sides=22), "#b9cbc6", rough=0.06)
    look(lathe([[0.0345, 0.036], [0, 0.0362]], sides=22), "#c6d6d2", rough=0.03)
    arch = [(0.025 * math.sin(a) * 0.96, 0.03 * math.cos(a) - 0.006) for a in [math.radians(d) for d in range(-105, 106, 15)]]
    for y, up in [(0.044, 1), (0.066, -1)]:
        look(tube([(x, y, z) for x, z in arch], [0.0045] + [0.0062] * (len(arch) - 2) + [0.0045], 7, steps=1), "#c47f7a", rough=0.25)
        for i, a in enumerate([math.radians(d) for d in range(-91, 92, 14)]):
            wide = 0.0048 + 0.002 * abs(a) / 1.6
            look(box([wide, 0.0085, 0.0042 + 0.002 * abs(a)], [0.0255 * math.sin(a), y + (0.003 if up > 0 else -0.0105), 0.031 * math.cos(a) - 0.006], 0.0012, 1, [0, math.degrees(a), 0]), "#efe8d4", rough=0.22)
    for thing in [t for t in bpy.context.scene.objects if t.get("open")]:
        top = max(v.co.y for v in thing.data.vertices)
        if top > 0.05 and min(v.co.y for v in thing.data.vertices) > 0.052:
            place(place(thing, [0, -0.05, 0.02]), [0, 0.05, -0.02], [-9, 0, 0])


@kind
def ear_trumpet():
    horn = tube([(-0.118, 0.1, 0), (-0.09, 0.098, 0), (-0.04, 0.08, 0), (0.02, 0.066, 0), (0.08, 0.066, 0), (0.12, 0.068, 0), (0.145, 0.069, 0)], [0.006, 0.0075, 0.011, 0.018, 0.034, 0.05, 0.0655], 20, steps=4, caps=False)
    brass(horn, BRASS)
    look(lathe([[0.0, 0], [0.03, 0.012], [0.052, 0.034]], [0.088, 0.068, 0], 20, [0, 0, -90]), "#3a2c14", rough=0.6, metal=0.4)
    brass(place(ring(0.066, 0.0028, [0, 0, 0], [0, 0, 90], 24, 5), [0.146, 0.069, 0]))
    look(ball([0.01, 0.0085, 0.0085], [-0.12, 0.1, 0], sides=10), "#e6dcc0", rough=0.3)
    for x, r in ((-0.05, 0.0122), (0.03, 0.0215)):
        brass(place(ring(r, 0.0018, [0, 0, 0], [0, 0, 80], 14, 4), [x, 0.0835 if x < 0 else 0.066, 0]))


# Cases.

def _case(w: float, h: float, d: float, big: bool):
    leather(box([w - 0.006, h, d * 0.62 - 0.0015], [0, 0, -d * 0.19], 0.014, 2), T, 0.5)
    leather(box([w - 0.006, h, d * 0.38 - 0.0015], [0, 0, d * 0.31], 0.014, 2), T, 0.5)
    look(box([w - 0.012, h - 0.006, 0.006], [0, 0.003, d * 0.12], 0.002, 1), "#0e0d0c", rough=0.8)
    corner = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
    for z in (-d / 2 + 0.002, d / 2 - 0.002): # Bound edges.
        path = []
        for x, y in corner:
            for ax, ay in ([(0, 0.02), (0.006, 0.006), (0.02, 0)] if x * y > 0 else [(0.02, 0), (0.006, 0.006), (0, 0.02)]):
                path.append((x * (w / 2 - 0.004 - ax), h / 2 + y * (h / 2 - 0.003 - ay), z))
        look(tube(path, 0.0042, 5, True, 1), "t0.6", "leather", 0.55)
    if big:
        for x in (-1, 1): # Straps and corners.
            for y in (0, 1):
                look(box([0.05, 0.05, d + 0.006], [x * (w / 2 - 0.0225), y * (h - 0.048) - 0.001, 0], 0.012, 2), "#6a4a2c", "leather", 0.55)
                for z in (-1, 1):
                    brass(ball([0.0035, 0.0035, 0.0025], [x * (w / 2 - 0.012), y * (h - 0.026) + 0.013, z * (d / 2 + 0.003)], sides=6))
    for side in (-1, 1):
        x = side * w * 0.29
        brass(box([0.034, 0.004, 0.03], [x, h - 0.0005, d * 0.13], 0.0015, 1))
        brass(box([0.022, 0.03, 0.004], [x, h - 0.03, d / 2 - 0.0005], 0.0015, 1))
        brass(tube([(x - 0.008, h + 0.004, d * 0.2), (x - 0.008, h + 0.006, d / 2 + 0.002), (x - 0.007, h - 0.018, d / 2 + 0.006), (x + 0.007, h - 0.018, d / 2 + 0.006), (x + 0.008, h + 0.006, d / 2 + 0.002), (x + 0.008, h + 0.004, d * 0.2)], 0.0018, 4, steps=1))
        brass(box([0.02, 0.006, 0.026], [side * 0.066, h - 0.0005, 0], 0.002, 1))
        brass(ring(0.009, 0.002, [side * 0.066, h + 0.011, 0], [90, 0, 90], 10, 4))
    leather(tube([(-0.066, h + 0.014, 0), (-0.05, h + 0.031, 0), (0, h + 0.036, 0), (0.05, h + 0.031, 0), (0.066, h + 0.014, 0)], [0.006, 0.0085, 0.0095, 0.0085, 0.006], 8, steps=3), "t0.6", 0.45)


@kind
def suitcase():
    _case(0.52, 0.36, 0.17, True)
    picture("sticker_a", 0.085, 0.085, [-0.12, 0.2, 0.0857], [0, 0, 8])
    picture("sticker_b", 0.075, 0.075, [0.1, 0.13, 0.0857], [0, 0, -12])
    look(tube([(0.066, 0.372, 0.004), (0.08, 0.35, 0.09), (0.082, 0.32, 0.092)], 0.0012, 3, steps=1), "#c9b98a", rough=0.8)
    place(picture("tag", 0.06, 0.032, [0, 0, 0], [0, 0, 84]), [0.083, 0.292, 0.0925])


@kind
def briefcase():
    _case(0.4, 0.28, 0.088, False)
    look(box([0.1, 0.0015, 0.02], [0, 0.2465, 0], 0, turn=[0, 0, 0]), DARK)
    brass(box([0.026, 0.026, 0.003], [0, 0.245, 0.0432], 0.002, 1))


@kind
def trunk():
    leather(box([0.79, 0.345, 0.43], [0, 0, 0], 0.012, 2), T, 0.6)
    lid = loft([[(x, 0.352 + h, z) for z, h in [(-0.216, 0.0), (0.216, 0.0), (0.216, 0.062), (0.17, 0.08), (0.08, 0.092), (-0.08, 0.092), (-0.17, 0.08), (-0.216, 0.062)]] for x in (-0.396, 0.396)], smooth=30)
    leather(lid, T, 0.6)
    look(box([0.78, 0.008, 0.42], [0, 0.3445, 0], 0), "#0e0d0c")
    for x in (-0.3, -0.1, 0.1, 0.3): # Hardwood slats over the lid and down the front.
        for z in (-0.12, 0.12) if abs(x) > 1 else ():
            pass
        wood(ribbon([(0.219, 0.356), (0.221, 0.414), (0.174, 0.436), (0.082, 0.449), (-0.082, 0.449), (-0.174, 0.436), (-0.221, 0.414), (-0.219, 0.356)], 0.036, 0.011), "#8a6238", 0.55)
        place(bpy.context.scene.objects[-1], [x, 0, 0])
        for z in (-1, 1):
            wood(box([0.036, 0.335, 0.011], [x, 0.005, z * 0.2195], 0.002, 1), "#8a6238", 0.55)
    for z in (-1, 1):
        for y in (0.004, 0.322, 0.356):
            brass(box([0.8, 0.024, 0.007], [0, y, z * 0.2185], 0.002, 1), "#8a6e3a", 0.45)
    for x in (-1, 1):
        for y in (0.0, 0.293, 0.352):
            for z in (-1, 1):
                brass(box([0.052, 0.054, 0.052], [x * 0.3795, y, z * 0.1985], 0.009, 2), BRASS, 0.4)
        leather(tube([(x * 0.396, 0.22, -0.075), (x * 0.41, 0.215, -0.06), (x * 0.414, 0.2, 0), (x * 0.41, 0.215, 0.06), (x * 0.396, 0.22, 0.075)], 0.0085, 6, steps=2), "#6a4a2c")
        for z in (-0.078, 0.078):
            brass(box([0.008, 0.035, 0.026], [x * 0.3975, 0.205, z], 0.002, 1))
        brass(box([0.03, 0.07, 0.01], [x * 0.2, 0.315, 0.225], 0.003, 1))
    brass(box([0.075, 0.09, 0.012], [0, 0.29, 0.2265], 0.006, 2))
    brass(box([0.034, 0.055, 0.01], [0, 0.33, 0.234], 0.004, 1))
    look(cylinder(0.006, 0.0015, [0, 0.313, 0.2385], 0, 10, [90, 0, 0]), DARK)


def _fiddle(outline: list, thick: float, seam: float):
    base = slab(outline, thick * 0.62 - 0.0015, [0, 0, -thick * 0.19], 0.012, steps=2)
    lid = slab(outline, thick * 0.38 - 0.0015, [0, 0, thick * 0.31], 0.018, steps=3)
    look([base, lid], T, "leather", 0.5)
    rim = tube([(x * 1.0, y, thick * 0.12) for x, y in outline[::2]], 0.0035, 5, True, 1)
    brass(rim, "#8a6e3a", 0.4)
    return [base, lid, rim]


@kind
def violin_case():
    outline = curve([(-0.374, -0.035), (-0.2, -0.05), (-0.05, -0.062), (0.05, -0.085), (0.2, -0.082), (0.32, -0.107), (0.374, -0.06), (0.376, 0.06), (0.32, 0.107), (0.2, 0.082), (0.05, 0.085), (-0.05, 0.062), (-0.2, 0.05), (-0.374, 0.035)], 3)
    for thing in _fiddle(outline, 0.12, 0):
        place(thing, [0, 0.06, 0], [-90, 0, 0])
    for x, z in ((-0.16, 0.0535), (0.12, 0.0855), (0.27, 0.1)):
        brass(box([0.024, 0.032, 0.006], [x, 0.062, z], 0.002, 1))
        brass(tube([(x - 0.006, 0.066, z + 0.003), (x - 0.006, 0.09, z + 0.005), (x + 0.006, 0.09, z + 0.005), (x + 0.006, 0.066, z + 0.003)], 0.0016, 4, steps=1))
    for x in (-0.045, 0.065):
        brass(ring(0.009, 0.002, [x, 0.052, 0.076 if x < 0 else 0.093], [90, 0, 0], 10, 4))
    leather(tube([(-0.045, 0.05, 0.08), (-0.03, 0.05, 0.108), (0.01, 0.05, 0.119), (0.045, 0.05, 0.116), (0.065, 0.05, 0.097)], [0.005, 0.0075, 0.0085, 0.0075, 0.005], 7, steps=2), "t0.6")


@kind
def cello_case():
    outline = curve([(-0.1, 0.012), (-0.2, 0.035), (-0.238, 0.15), (-0.225, 0.3), (-0.165, 0.42), (-0.16, 0.5), (-0.195, 0.6), (-0.185, 0.71), (-0.115, 0.8), (-0.088, 0.95), (-0.082, 1.12), (-0.075, 1.21), (-0.04, 1.25),
                     (0.04, 1.25), (0.075, 1.21), (0.082, 1.12), (0.088, 0.95), (0.115, 0.8), (0.185, 0.71), (0.195, 0.6), (0.16, 0.5), (0.165, 0.42), (0.225, 0.3), (0.238, 0.15), (0.2, 0.035), (0.1, 0.012)], 2)
    for thing in _fiddle(outline[::-1], 0.236, 0):
        place(thing, [0, 0.02, 0])
    for side, spots in ((-1, ((0.236, 0.2), (0.17, 0.47), (0.19, 0.68), (0.092, 0.98))), (1, ((0.236, 0.2), (0.19, 0.68), (0.092, 0.98)))):
        for x, y in spots:
            brass(box([0.007, 0.045, 0.034], [side * x, y, 0.03], 0.002, 1))
    leather(tube([(0.17, 0.44, 0.0), (0.19, 0.45, 0.0), (0.198, 0.5, 0.0), (0.19, 0.55, 0.0), (0.172, 0.56, 0.0)], [0.006, 0.009, 0.0105, 0.009, 0.006], 7, steps=2), "t0.6")
    leather(tube([(0.0, 0.76, 0.116), (0.0, 0.775, 0.145), (0.0, 0.83, 0.154), (0.0, 0.885, 0.145), (0.0, 0.9, 0.116)], [0.007, 0.0095, 0.0105, 0.0095, 0.007], 7, steps=2), "t0.6")
    for x in (-0.13, 0.13):
        look(cylinder(0.02, 0.022, [x, 0.02, 0.0], 0.004, 10), DARK, rough=0.8)


@kind
def carton():
    shell = finer(box([0.414, 0.272, 0.334], [0, 0, 0], 0.003, 1), 2)
    rough_up(shell, 0.005, 0.2, 2)
    look(shell, "#a5835a", "card", 0.9, tile=0.2)
    for z, lift in ((-0.0835, 1.2), (0.0838, 2.6)): # The flaps don't lie quite flat.
        flap = box([0.415, 0.003, 0.165], [0, 0, -0.0825 if z > 0 else 0.0825], 0.0008, 1)
        look(place(flap, [0, 0.2735, 0.1665 if z > 0 else -0.1665], [lift if z > 0 else -lift, 0, 0]), "#ab8a60", "card", 0.9, tile=0.2)
    look(ribbon([(0.0, 0.0)] + [], 0.05, 0.0006) if False else box([0.421, 0.0012, 0.052], [0, 0.2805, 0], 0), "#c4a878", "paint", 0.35)
    for side in (-1, 1):
        look(box([0.0012, 0.075, 0.052], [side * 0.2085, 0.206, 0], 0), "#c4a878", "paint", 0.35)
    picture("label", 0.13, 0.065, [0.09, 0.14, 0.1705], [0, 0, 1.5])


@kind
def sewing_box():
    wood(box([0.3, 0.1, 0.2], [0, 0.012, 0], 0.006, 2), "#7a4a2a")
    wood(box([0.312, 0.012, 0.212], [0, 0.004, 0], 0.004, 1), "#5f3820")
    for x in (-0.13, 0.13):
        for z in (-0.085, 0.085):
            wood(ball([0.012, 0.008, 0.012], [x, 0.006, z], sides=8), "#5f3820")
    wood(box([0.306, 0.034, 0.206], [0, 0.114, 0], 0.008, 2), "#7a4a2a")
    look(cushion([0.24, 0.036, 0.15], [0, 0.143, 0], 0.45, cuts=5), T, "cloth", 0.95, tile=0.05)
    dice = random.Random(5)
    for i in range(9): # Pins left in the top.
        x, z = dice.uniform(-0.09, 0.09), dice.uniform(-0.05, 0.05)
        look(ball(0.0028, [x, 0.182 - 0.6 * (x * x + z * z * 2) - 0.004, z], sides=5), ["#a63a2c", "#e4dcc6", "#2f5d7c"][i % 3], rough=0.3)
    wood(box([0.27, 0.052, 0.006], [0, 0.03, 0.1], 0.002, 1), "#8a5834")
    brass(ball(0.007, [0, 0.056, 0.108], sides=8))
    brass(box([0.022, 0.026, 0.004], [0, 0.104, 0.102], 0.001, 1))
    brass(tube([(-0.05, 0.13, -0.102), (-0.045, 0.13, -0.107), (0.045, 0.13, -0.107), (0.05, 0.13, -0.102)], 0.003, 5, steps=1))


# Paper.

def _book(wide: float, thick: float, deep: float, color: str, y: float, turn: float, dx: float = 0, label: bool = False):
    """Lies flat with its spine to the front."""
    group = [look(box([wide - 0.008, thick - 0.006, deep - 0.006], [0, 0.003, -0.002], 0.0005, 1), "#e2d8be", "pages", 0.9, tile=0.03)]
    boards = [box([wide, 0.0032, deep - 0.008], [0, h, -0.004], 0.001, 1) for h in (0, thick - 0.0032)]
    back = loft([[(x, thick / 2 + (thick / 2) * math.sin(a), deep / 2 - 0.0085 + 0.0085 * math.cos(a) ** 0.7) for a in (math.radians(d) for d in (-90, -60, -30, 0, 30, 60, 90))]
                 + [(x, thick - 0.003, deep / 2 - 0.0085), (x, 0.003, deep / 2 - 0.0085)] for x in (-wide / 2, wide / 2)], smooth=50)
    group += look([*boards, back], color, "cloth", 0.7, tile=0.05)
    for x in (-wide * 0.36, -wide * 0.3, wide * 0.36):
        group.append(brass(box([0.0022, thick * 0.92, 0.002], [x, thick * 0.04, deep / 2 - 0.0012], 0), "#b8964a"))
    if label:
        group.append(picture("tag", min(0.035, wide * 0.2), min(thick * 0.8, 0.02), [wide * 0.2, thick / 2, deep / 2 + 0.0006]))
    for part in group:
        place(part, [dx, y, 0], [0, turn, 0])
    return group


@kind
def books():
    tall = 0.0
    for i, color in enumerate(["#5b2a24", "#2c3f4e", T, "#6a5534", "#403a4a"]):
        thick = 0.022 + 0.011 * ((i * 7) % 3)
        _book(0.23 - 0.012 * (i % 3), thick, 0.165, color, tall, (i * 47) % 13 - 6, 0.006 * (i % 2), True)
        tall += thick


@kind
def book():
    for part in _book(0.215, 0.032, 0.15, T, 0, 0): # Stands and leans back, spine to the left.
        place(part, turn=[0, 0, 90])
        place(part, turn=[0, -90, 0])
        place(part, [0.0, 0.112, -0.002], [-9, 0, 0])
        bend(part, lambda x, y, z: [x, y, z + 0.0])
    brass(place(box([0.09, 0.0022, 0.0012], [0, 0, 0]), [0, 0.165, 0.0085], [-9, 0, 0]), "#b8964a")
    brass(place(box([0.06, 0.0018, 0.0012], [0, 0, 0]), [0, 0.155, 0.0102], [-9, 0, 0]), "#b8964a")
    look(place(box([0.03, 0.012, 0.004], [0.074, 0.105, 0.0], 0.001, 1), [0, 0, 0.003]), "t0.6", "leather", 0.5)
    brass(box([0.006, 0.02, 0.012], [0.0765, 0.1, 0.004], 0.0015, 1))


@kind
def letters():
    dice = random.Random(4)
    y = 0
    for i in range(6):
        sheet = box([0.216, 0.0048, 0.108], [0, 0, 0], 0.0016, 1)
        look(rough_up(sheet, 0.001, 0.08, i), "#e2d8bc" if i % 2 else "#d2c6a6", "paint", 0.92)
        place(sheet, [dice.uniform(-0.002, 0.002), y, 0], [0, (i * 31) % 9 - 4, 0])
        y += 0.0058
    place(picture("envelope", 0.214, 0.107, [0, 0, 0], [-90, 0, 0]), [0, y + 0.0002, 0], [0, (5 * 31) % 9 - 4, 0])
    red = "#8a3a30"
    look(box([0.011, y + 0.003, 0.119], [0, 0, 0], 0.002, 1), red, "cloth", 0.5, tile=0.04)
    look(box([0.229, y + 0.0036, 0.011], [0, 0, 0], 0.002, 1), red, "cloth", 0.5, tile=0.04)
    for side in (-1, 1):
        look(tube([(0, y + 0.004, 0), (side * 0.018, y + 0.008, -0.01), (side * 0.03, y + 0.006, 0.001), (side * 0.018, y + 0.005, 0.009), (0, y + 0.004, 0)], 0.0022, 4, steps=2), red, "cloth", 0.5)
        look(tube([(0, y + 0.004, 0), (side * 0.015, y + 0.004, 0.02), (side * 0.021, y + 0.0025, 0.038)], 0.0022, 4, steps=1), red, "cloth", 0.5)


@kind
def ticket():
    wood(box([0.16, 0.018, 0.058], [0, 0, 0], 0.004, 2), "#8a6a44")
    look(box([0.142, 0.004, 0.006], [0, 0.0155, 0.002], 0), DARK)
    place(picture("ticket", 0.14, 0.066, [0, 0.033, 0]), [0, 0.0145, 0.006], [-18, 0, 0])
    back = picture("ticket", 0.14, 0.066, [0, 0.033, 0])
    look(place(back, [0, 0.0145, 0.0052], [-18, 0, 0]), "#cbbf9f", "paint", 0.9)


@kind
def picture_frame():
    profile = [(0.0, 0.0), (0.024, 0.0), (0.026, 0.006), (0.02, 0.013), (0.013, 0.012), (0.009, 0.017), (0.003, 0.016), (0, 0.011)]
    w, h = 0.13, 0.16
    rows = []
    for sx, sy in [(-1, -1), (1, -1), (1, 1), (-1, 1), (-1, -1)]:
        rows.append([(sx * (w - d), sy * (h - d), z) for d, z in profile])
    brass(loft(rows, caps=False, smooth=30), "#b8964a", 0.4)
    look(box([w * 2 - 0.02, h * 2 - 0.02, 0.003], [0, -h + 0.01, -0.0005], 0), "#3a2c20", "wood", 0.8)
    look(place(box([w * 2 - 0.045, h * 2 - 0.045, 0.002], [0, -h + 0.0225, 0.003], 0)), "#e2dac4", "paint", 0.9)
    picture("portrait", 0.15, 0.19, [0, 0, 0.0056])
    for sx in (-1, 1):
        for sy in (-1, 1):
            brass(ball([0.013, 0.013, 0.008], [sx * (w - 0.013), sy * (h - 0.013), 0.011], sides=8), "#b8964a", 0.4)
    for thing in [t for t in bpy.context.scene.objects if t.get("open")]:
        place(thing, [0, 0.16, 0.002], [-11, 0, 0])
    wood(box([0.03, 0.2, 0.004], [0, 0, 0], 0.001, 1), "#3a2c20")
    place(bpy.context.scene.objects[-1], [0, 0.004, -0.044], [6, 0, 0])


@kind
def film_can():
    for i in range(3):
        at, turn = [0.006 * i, i * 0.0305, 0], [0, i * 50, 0]
        look(lathe([[0, 0], [0.122, 0], [0.126, 0.003], [0.126, 0.014], [0.1295, 0.0145], [0.1295, 0.027], [0.126, 0.0295], [0.112, 0.0298], [0.108, 0.0275], [0.06, 0.0275], [0.055, 0.0295], [0.03, 0.0295], [0.026, 0.0275], [0, 0.0275]], at, 32, turn), "#8d9092", "worn", 0.42, 0.8)
    look(box([0.12, 0.0008, 0.05], [0.012, 0.0905, 0.03], 0), PALE)
    place(picture("label", 0.12, 0.05, [0, 0, 0], [-90, 0, 0]), [0.012, 0.0916, 0.07], [0, 6, 0])
    bpy.data.objects.remove(bpy.context.scene.objects[-2])


# Household.

@kind
def alarm_clock():
    y = 0.07
    brass(lathe([[0, 0], [0.04, 0.0], [0.05, 0.006], [0.0535, 0.014], [0.0535, 0.038], [0.0555, 0.04], [0.0555, 0.046], [0.052, 0.048], [0.0485, 0.0455]], [0, y, -0.024], 28, [90, 0, 0]), T, 0.35)
    disc("clock", 0.0495, [0, y, 0.0205])
    for angle, far, wide in ((-125, 0.033, 0.0022), (55, 0.022, 0.003)):
        look(place(box([wide, far, 0.001], [0, -0.004, 0], 0), [0, y, 0.0222], [0, 0, -angle]), DARK, rough=0.4)
    brass(cylinder(0.0025, 0.004, [0, y, 0.0212], 0, 8, [90, 0, 0]), T)
    for side in (-1, 1):
        brass(lathe([[0.022, 0], [0.0225, 0.002], [0.02, 0.012], [0.012, 0.019], [0.003, 0.021], [0, 0.0225]], [side * 0.028, y + 0.051, 0], 16, [0, 0, -side * 28]), T, 0.3)
        brass(cylinder(0.003, 0.014, [side * 0.0215, y + 0.041, 0], 0, 6, [0, 0, -side * 28]), T)
        brass(lathe([[0.002, 0], [0.0055, 0.003], [0.0045, 0.008], [0.003, 0.03]], [side * 0.04, 0.0, 0.002], 8, [0, 0, side * 22]), T)
    brass(tube([(-0.03, y + 0.068, 0), (-0.022, y + 0.084, 0), (0, y + 0.0865, 0), (0.022, y + 0.084, 0), (0.03, y + 0.068, 0)], 0.0022, 5, steps=2), T)
    brass(cylinder(0.0014, 0.022, [0, y + 0.05, 0], 0, 5), T)
    brass(cylinder(0.005, 0.01, [-0.005, y + 0.07, 0], 0.001, 8, [0, 0, -90]), T)


@kind
def mantel_clock():
    fit(bring("mantel_clock", 1100, rough=0.45, drop="glass"), [-0.2, 0, -0.07], [0.2, 0.21, 0.07])


@kind
def birdcage():
    brass(lathe([[0, 0], [0.16, 0], [0.165, 0.004], [0.165, 0.026], [0.168, 0.03], [0.163, 0.033], [0.158, 0.012], [0, 0.012]], sides=28), T, 0.4)
    look(lathe([[0.158, 0.014], [0, 0.0145]], sides=20), "#c9b48a", "paint", 0.95)
    for i in range(22):
        a = math.tau * i / 22
        if i in (0, 1):
            continue
        path = [(0.161, 0.03), (0.161, 0.235), (0.152, 0.285), (0.12, 0.33), (0.07, 0.358), (0.012, 0.368)]
        brass(tube([(r * math.sin(a + 0.143), y, r * math.cos(a + 0.143)) for r, y in path], 0.0017, 3, steps=1), T, 0.4)
    for y, r in ((0.13, 0.1615), (0.232, 0.1615), (0.33, 0.12)):
        brass(ring(r, 0.0021, [0, y, 0], sides=28, around=4), T, 0.4)
    for x in (-0.036, -0.018, 0, 0.018, 0.036): # The door stands a little open.
        look(place(tube([(x + 0.04, 0.045, 0), (x + 0.04, 0.125, 0)], 0.0014, 3, steps=1), [-0.042, 0, 0.156], [0, -22, 0]), T, "worn", 0.4, 0.85)
    for y in (0.045, 0.085, 0.125):
        look(place(tube([(0.0, y, 0), (0.08, y, 0)], 0.0017, 3, steps=1), [-0.042, 0, 0.156], [0, -22, 0]), T, "worn", 0.4, 0.85)
    brass(lathe([[0.03, 0], [0.028, 0.008], [0.012, 0.014], [0.006, 0.026], [0, 0.028]], [0, 0.362, 0], 14), T, 0.4)
    brass(ring(0.016, 0.0024, [0, 0.394, 0], [90, 0, 0], 14, 5), T, 0.4)
    wood(tube([(-0.055, 0.2, 0), (0.055, 0.2, 0)], 0.0045, 6, steps=1), "#8a6a44")
    for x in (-0.05, 0.05):
        brass(tube([(x, 0.2, 0), (x * 0.3, 0.355, 0)], 0.0011, 3, steps=1), T)
    wood(tube([(-0.16, 0.105, 0.03), (0.16, 0.105, -0.01)], 0.004, 6, steps=1), "#8a6a44")
    look(lathe([[0, 0], [0.018, 0.0], [0.02, 0.022], [0.0185, 0.022], [0.016, 0.004], [0, 0.004]], [0.08, 0.014, 0.06], 12), "#e6dfce", rough=0.2)


@kind
def lamp():
    look(lathe([[0.036, 0.022], [0.045, 0.045], [0.06, 0.09], [0.064, 0.12], [0.058, 0.15], [0.04, 0.178], [0.022, 0.195], [0.018, 0.205], [0, 0.205]], sides=28), T, "glaze", 0.18, tile=0.14)
    brass(lathe([[0, 0], [0.068, 0], [0.07, 0.006], [0.066, 0.01], [0.05, 0.013], [0.046, 0.02], [0.038, 0.023]], sides=28))
    brass(lathe([[0.024, 0.2], [0.026, 0.205], [0.012, 0.211], [0.009, 0.24], [0.013, 0.243], [0.013, 0.262], [0.008, 0.268]], sides=14))
    points, faces, n = [], [], 60
    for r, y in ((0.137, 0.222), (0.118, 0.27), (0.099, 0.325), (0.084, 0.366)): # Pleats.
        points += [((r + (0.0018 if i % 2 else -0.0018)) * math.sin(math.tau * i / n), y, (r + (0.0018 if i % 2 else -0.0018)) * math.cos(math.tau * i / n)) for i in range(n)]
    for k in range(3):
        faces += [(k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i) for i in range(n)]
    look(kit.mesh(points, faces, "shade", 20), "#dccb9f", "cloth", 0.9, tile=0.06)
    for r, y in ((0.138, 0.223), (0.0845, 0.366)):
        look(ring(r, 0.003, [0, y, 0], sides=30, around=5), "#a98a58", "cloth", 0.7)
    brass(lathe([[0.002, 0.355], [0.002, 0.367], [0.007, 0.369], [0.006, 0.376], [0, 0.38]], sides=8))
    for a in (0, 120, 240):
        brass(tube([(0, 0.36, 0), (0.084 * math.sin(math.radians(a)), 0.364, 0.084 * math.cos(math.radians(a)))], 0.0014, 3, steps=1))
    brass(ball([0.004, 0.006, 0.004], [0.02, 0.212, 0.0], sides=6))


@kind
def kettle():
    look(lathe([[0, 0], [0.082, 0], [0.09, 0.004], [0.0935, 0.014], [0.092, 0.05], [0.084, 0.08], [0.068, 0.102], [0.05, 0.111], [0.047, 0.114]], sides=28), T, "enamel", 0.22, 0.0, tile=0.2)
    look(lathe([[0.049, 0.112], [0.049, 0.116], [0.04, 0.122], [0.018, 0.128], [0, 0.129]], sides=22), T, "enamel", 0.22, tile=0.2)
    look(ring(0.0905, 0.0025, [0, 0.0045, 0], sides=28, around=5), DARK, rough=0.3)
    look(lathe([[0.006, 0], [0.006, 0.006], [0.013, 0.012], [0.013, 0.018], [0.008, 0.023], [0, 0.024]], [0, 0.127, 0], 12), DARK, rough=0.35)
    look(tube([(0.074, 0.045, 0), (0.105, 0.058, 0), (0.125, 0.088, 0), (0.142, 0.11, 0), (0.153, 0.117, 0)], [0.022, 0.0165, 0.0125, 0.0105, 0.0115], 12, steps=3), T, "enamel", 0.22, tile=0.2)
    look(tube([(0.15, 0.116, 0), (0.1545, 0.1185, 0)], 0.0098, 10, steps=1), "#0e0d0c")
    for side in (-1, 1):
        look(box([0.012, 0.024, 0.02], [side * 0.064, 0.098, 0], 0.004, 1), T, "enamel", 0.25)
    brass(tube([(-0.066, 0.108, 0), (-0.071, 0.15, 0), (-0.055, 0.182, 0), (-0.035, 0.189, 0), (0.035, 0.189, 0), (0.055, 0.182, 0), (0.071, 0.15, 0), (0.066, 0.108, 0)], 0.0032, 6, steps=2), STEEL)
    wood(lathe([[0.0065, 0], [0.0085, 0.01], [0.0095, 0.037], [0.0085, 0.064], [0.0065, 0.074]], [-0.037, 0.1885, 0], 10, [0, 0, -90]), "#4a2c1a", 0.4)


def _china(color: str):
    return dict(color=color, cloth="glaze", rough=0.12, tile=0.12)


@kind
def teapot():
    look(lathe([[0, 0.002], [0.036, 0.0], [0.038, 0.005], [0.034, 0.009], [0.055, 0.024], [0.07, 0.05], [0.072, 0.07], [0.062, 0.095], [0.045, 0.112], [0.036, 0.117], [0.035, 0.12]], sides=28), **_china(T))
    look(lathe([[0.037, 0.119], [0.037, 0.122], [0.03, 0.128], [0.012, 0.133], [0.005, 0.136], [0.008, 0.142], [0.0085, 0.148], [0.005, 0.153], [0, 0.154]], sides=22), **_china(T))
    look(tube([(0.058, 0.045, 0), (0.086, 0.052, 0), (0.1, 0.078, 0), (0.112, 0.104, 0), (0.127, 0.114, 0)], [0.018, 0.013, 0.0095, 0.0075, 0.0065], 10, steps=3), **_china(T))
    look(tube([(-0.06, 0.097, 0), (-0.09, 0.108, 0), (-0.113, 0.094, 0), (-0.112, 0.066, 0), (-0.09, 0.044, 0), (-0.066, 0.037, 0)], [0.006, 0.0058, 0.0055, 0.0052, 0.005, 0.005], 8, steps=3), **_china(T))
    for r, y in ((0.0378, 0.1185), (0.037, 0.0035), (0.0718, 0.062)):
        brass(ring(r, 0.0011, [0, y, 0], sides=28, around=4), "#c9a54a", 0.25)


@kind
def vase():
    look(lathe([[0, 0.004], [0.036, 0.004], [0.04, 0.0], [0.044, 0.003], [0.043, 0.012], [0.052, 0.03], [0.066, 0.06], [0.0735, 0.095], [0.071, 0.13], [0.057, 0.165], [0.037, 0.195], [0.028, 0.215], [0.028, 0.23], [0.036, 0.247],
                [0.045, 0.257], [0.044, 0.26], [0.039, 0.257], [0.026, 0.235], [0.024, 0.215], [0, 0.2]], sides=28), T, "glaze", 0.16, tile=0.14)
    for r, y in ((0.0275, 0.222), (0.0735, 0.092), (0.0723, 0.122)):
        look(ring(r + 0.0004, 0.0014, [0, y, 0], sides=28, around=4), "#d9c48a", rough=0.25)
    for i in range(6): # Raised leaves around the belly.
        a = math.tau * i / 6
        leaf = ball([0.011, 0.0125, 0.0035], [0, 0, 0.0733], sides=8)
        look(place(leaf, [0, 0.107, 0], [0, math.degrees(a), 0]), "t0.7", "glaze", 0.16)


@kind
def candlestick():
    for side in (-1, 1):
        x = side * 0.067
        brass(lathe([[0, 0], [0.048, 0], [0.052, 0.004], [0.05, 0.009], [0.036, 0.014], [0.03, 0.021], [0.016, 0.027], [0.011, 0.034], [0.014, 0.042], [0.0105, 0.05], [0.0095, 0.062], [0.014, 0.085], [0.0175, 0.098],
                     [0.0125, 0.112], [0.0085, 0.128], [0.0075, 0.145], [0.012, 0.152], [0.0095, 0.158], [0.0145, 0.168], [0.0165, 0.182], [0.029, 0.187], [0.03, 0.19], [0.026, 0.191], [0.012, 0.188]], [x, 0, 0], 20), T, 0.28)
        tall = 0.05 + 0.03 * side
        look(lathe([[0.0112, 0], [0.0108, tall - 0.004], [0.009, tall], [0.004, tall - 0.003], [0, tall - 0.003]], [x, 0.186, 0], 12), "#e8dfc6", rough=0.45)
        for a, low, r in ((0.6, 0.6, 0.0026), (2.7, 0.35, 0.0022), (4.4, 0.75, 0.0024)):
            c, s = math.cos(a) * 0.0108, math.sin(a) * 0.0108
            look(tube([(x + c * 0.8, 0.186 + tall - 0.001, s * 0.8), (x + c, 0.186 + tall * 0.8, s), (x + c, 0.186 + tall * (1 - low), s)], [r * 0.7, r * 0.8, r * 1.1], 5, steps=2), "#e8dfc6", rough=0.45)
        look(tube([(x, 0.18 + tall, 0), (x + 0.001, 0.193 + tall, 0.001)], 0.0011, 4, steps=1), DARK)


@kind
def thermos():
    look(lathe([[0, 0], [0.041, 0], [0.0445, 0.003], [0.0445, 0.215], [0.041, 0.228], [0.036, 0.236]], sides=26), T, "enamel", 0.32, tile=0.2)
    for y in (0.004, 0.2):
        brass(lathe([[0.0448, 0], [0.0462, 0.002], [0.0462, 0.01], [0.0448, 0.012]], [0, y, 0], 26), STEEL)
    for y, wide in ((0.06, 0.007), (0.075, 0.003), (0.135, 0.003), (0.143, 0.007)): # A band of lines.
        look(lathe([[0.0447, 0], [0.0449, 0.0002], [0.0449, wide], [0.0447, wide]], [0, y, 0], 26), PALE, rough=0.4)
    brass(lathe([[0.036, 0.234], [0.0425, 0.236], [0.0435, 0.24], [0.0415, 0.296], [0.0425, 0.299], [0.041, 0.304], [0.03, 0.307], [0, 0.308]], sides=26), STEEL, 0.28)
    brass(tube([(0.042, 0.285, 0), (0.0455, 0.284, 0), (0.0465, 0.27, 0), (0.0455, 0.255, 0), (0.0425, 0.252, 0)], 0.0025, 5, steps=2), STEEL)


@kind
def plant():
    look(lathe([[0, 0.006], [0.058, 0.006], [0.062, 0.01], [0.075, 0.09], [0.0785, 0.092], [0.08, 0.116], [0.077, 0.12], [0.072, 0.118], [0.07, 0.105]], sides=24), "#a5603f", "plaster", 0.9, tile=0.15)
    look(lathe([[0, 0], [0.078, 0], [0.086, 0.012], [0.083, 0.013], [0.074, 0.006], [0, 0.006]], sides=24), "#a5603f", "plaster", 0.9, tile=0.15)
    look(rough_up(finer(lathe([[0.072, 0.104], [0.04, 0.11], [0, 0.112]], sides=16), 1), 0.006, 0.02), "#2f241a", "plaster", 0.98, tile=0.06)
    dice = random.Random(8)
    points, faces, colors = [], [], {}
    fronds = []
    for i in range(13):
        a, reach, tall = i * 2.4 + dice.uniform(-0.3, 0.3), dice.uniform(0.075, 0.118), dice.uniform(0.1, 0.19)
        way = Vector((math.sin(a), 0, math.cos(a)))
        across = Vector((way.z, 0, -way.x))
        path = [Vector((0, 0.108, 0)) + way * (reach * t) + Vector((0, tall * math.sin(min(1, t * 1.15) * math.pi * 0.72), 0)) for t in (0, 0.2, 0.4, 0.6, 0.8, 1)]
        points, faces = [], []
        for k in range(16): # Leaflets, curled.
            t = 0.22 + 0.78 * k / 16
            f = t * 5
            at = path[min(4, int(f))].lerp(path[min(5, int(f) + 1)], f - int(f))
            far = 0.024 * math.sin(math.pi * (0.18 + 0.8 * (1 - t))) + 0.003
            for side in (-1, 1):
                out = across * side * far + way * far * 0.45 + Vector((0, -far * dice.uniform(0.1, 0.7), 0))
                n = len(points)
                points += [at - way * 0.0026, at + way * 0.0026, at + out * 0.6 + way * 0.0036, at + out, at + out * 0.6 - way * 0.0036]
                faces.append((n, n + 1, n + 2, n + 3, n + 4))
        fronds.append((path, points, faces, ["#7a6238", "#6a5a30", "#5c5a34", "#866a3c"][i % 4]))
    for path, points, faces, color in fronds:
        look(kit.mesh(points, faces, "leaves", 80), color, "paint", 0.85)
        look(tube(path, [0.0018, 0.0016, 0.0014, 0.0011, 0.0009, 0.0006], 3, steps=1), "#5a4426", rough=0.8)


@kind
def teacup():
    white = _china("#ece5d4")
    look(lathe([[0, 0.004], [0.024, 0.003], [0.026, 0.0], [0.03, 0.002], [0.05, 0.005], [0.066, 0.01], [0.074, 0.0145], [0.0735, 0.0165], [0.064, 0.0135], [0.045, 0.0085], [0.028, 0.007], [0, 0.007]], sides=28), **white)
    look(lathe([[0.016, 0.0], [0.018, 0.002], [0.016, 0.006], [0.028, 0.013], [0.036, 0.026], [0.04, 0.042], [0.0425, 0.05], [0.0413, 0.0507], [0.037, 0.04], [0.032, 0.024], [0.022, 0.0125], [0, 0.0115]], [0, 0.007, 0], 26), **white)
    look(tube([(0.0385, 0.049, 0), (0.054, 0.053, 0), (0.064, 0.043, 0), (0.055, 0.028, 0), (0.0345, 0.025, 0)], [0.0032, 0.003, 0.0028, 0.0028, 0.003], 6, steps=3), **white)
    for r, y in ((0.0745, 0.0155), (0.0422, 0.0573)):
        brass(ring(r, 0.0009, [0, y, 0], sides=28, around=4), T, 0.25)
    look(lathe([[0.0398, 0.0425], [0.0404, 0.0425], [0.0413, 0.047], [0.0408, 0.0475]], [0, 0.0072, 0], 26), T, rough=0.15)
    look(lathe([[0.056, 0.0117], [0.066, 0.0149]][::-1], sides=28), T, rough=0.15)


# Machines.

@kind
def typewriter():
    paint = "#26302e"
    side = [(-0.17, 0.012), (0.135, 0.012), (0.148, 0.02), (0.148, 0.03), (0.09, 0.052), (0.03, 0.076), (0.005, 0.1), (-0.01, 0.118), (-0.06, 0.122), (-0.16, 0.118), (-0.17, 0.105)]
    for x in (-1, 1): # Cheeks beside the keys.
        cheek = slab([(z, y) for z, y in side], 0.034, round=0.006, steps=2)
        look(place(cheek, [x * 0.142, 0, 0], [0, -90, 0]), paint, "enamel", 0.35, 0.1)
    low = slab([(-0.165, 0.01), (0.14, 0.01), (0.14, 0.018), (0.03, 0.042), (0.0, 0.05), (-0.04, 0.095), (-0.16, 0.1)], 0.252, round=0.003, steps=1)
    look(place(low, turn=[0, -90, 0]), "#1b2221", "enamel", 0.5)
    cover = slab([(0.012, 0.078), (0.02, 0.084), (-0.002, 0.112), (-0.014, 0.121), (-0.03, 0.122), (-0.03, 0.112), (-0.012, 0.106)], 0.25, round=0.002, steps=1)
    look(place(cover, turn=[0, -90, 0]), paint, "enamel", 0.35, 0.1)
    brass(box([0.09, 0.012, 0.0015], [0, 0.09, 0.0125], 0, turn=[-38, 0, 0]), "#b8964a", 0.35)
    for row, count in enumerate((9, 10, 10, 10)):
        z, y = 0.112 - row * 0.022, 0.044 + row * 0.0105
        for i in range(count):
            x = (i - (count - 1) / 2) * 0.0235 + (0.005 if row % 2 else -0.004)
            look(lathe([[0.0078, 0], [0.0085, 0.002], [0.0072, 0.0035], [0, 0.003]], [x, y, z], 7), "#e6decb" if count == 9 or 0 < i < 9 else "#a63a2c", rough=0.35)
            brass(place(box([0.0022, 0.016, 0.0022], [0, -0.016, 0], 0), [x, y, z]), STEEL)
    look(box([0.13, 0.006, 0.012], [0, 0.034, 0.133], 0.0025, 2), DARK, rough=0.4)
    look(cylinder(0.0205, 0.3, [-0.15, 0.142, -0.092], 0.002, 18, [0, 0, -90]), "#171615", rough=0.75)
    look(slab([(-0.155, 0), (0.155, 0), (0.155, 0.02), (-0.155, 0.02)], 0.028, [0, 0.112, -0.105], 0.003, steps=1), paint, "enamel", 0.4)
    brass(cylinder(0.0032, 0.31, [-0.155, 0.166, -0.074], 0, 6, [0, 0, -90]), STEEL)
    for x in (-1, 1):
        look(lathe([[0, 0], [0.017, 0.0], [0.0185, 0.004], [0.0185, 0.016], [0.0165, 0.019], [0, 0.019]], [x * 0.17 - 0.0095, 0.142, -0.092], 14, [0, 0, -90]), DARK, rough=0.35)
        brass(box([0.004, 0.034, 0.05], [x * 0.153, 0.122, -0.092], 0.0015, 1), STEEL)
    brass(tube([(-0.153, 0.15, -0.075), (-0.168, 0.158, -0.05), (-0.172, 0.164, -0.02)], 0.003, 5, steps=2), STEEL)
    for i in range(13):
        a = math.radians(-60 + i * 10)
        brass(tube([(0.06 * math.sin(a), 0.082, 0.004), (0.03 * math.sin(a), 0.118, -0.05)], 0.0012, 3, steps=1), STEEL)
    sheet = [[(x, y, z) for x in (-0.1, 0.1)] for y, z in ((0.12, -0.114), (0.165, -0.112), (0.21, -0.122), (0.275, -0.147))]
    page = kit.mesh([p for row in sheet for p in row], [(k * 2, k * 2 + 1, k * 2 + 3, k * 2 + 2) for k in range(3)], "page", 80)
    places = page.data.uv_layers.new(name="UVMap")
    for loop in page.data.loops:
        p = page.data.vertices[loop.vertex_index].co
        places.data[loop.index].uv = (0.5 * (p.x / 0.2 + 0.5), 0.5 * (p.y - 0.12) / 0.155)
    look(page, "#ffffff", "paper", 0.9, fit="keep")
    for x in (-0.13, 0.13):
        for z in (-0.14, 0.11):
            look(cylinder(0.012, 0.013, [x, 0, z], 0.002, 10), DARK, rough=0.9)


@kind
def radio():
    arch = [(-0.147, 0.016), (0.147, 0.016), (0.147, 0.13)] + [(0.147 * math.cos(a), 0.13 + 0.098 * math.sin(a) ** 0.8) for a in (math.radians(d) for d in range(15, 170, 15))] + [(-0.147, 0.13)]
    wood(slab(arch, 0.15, [0, 0, -0.004], 0.006, steps=2), "#6a3c22", 0.32)
    wood(box([0.3, 0.018, 0.166], [0, 0, 0], 0.005, 2), "#4f2c18", 0.35)
    look(slab([(-0.082, 0.1), (0.082, 0.1), (0.082, 0.14)] + [(0.082 * math.cos(a), 0.14 + 0.066 * math.sin(a)) for a in (math.radians(d) for d in range(20, 165, 20))] + [(-0.082, 0.14)], 0.004, [0, 0, 0.0712], 0), "#b89a5c", "cloth", 0.95, tile=0.03)
    for path in ([(-0.085, 0.098), (0.085, 0.098), (0.085, 0.14), (0.076, 0.174), (0.046, 0.202), (0, 0.211), (-0.046, 0.202), (-0.076, 0.174), (-0.085, 0.14)],):
        wood(tube([(x, y, 0.073) for x, y in path], 0.0042, 5, True, 1), "#4f2c18", 0.32)
    for x in (-0.043, 0, 0.043):
        wood(tube([(x, 0.1, 0.073), (x, 0.15, 0.074), (x * 0.5, 0.205 - abs(x) * 0.25, 0.073)], 0.0036, 5, steps=2), "#4f2c18", 0.32)
    picture("tuning", 0.09, 0.03, [0, 0.076, 0.0722])
    brass(tube([(-0.046, 0.06, 0.0725), (0.046, 0.06, 0.0725), (0.046, 0.092, 0.0725), (-0.046, 0.092, 0.0725)], 0.0025, 5, True, 1))
    for x, r in ((-0.09, 0.0135), (0, 0.0115), (0.09, 0.0135)):
        look(lathe([[r * 1.15, 0], [r * 1.15, 0.003], [r * 0.95, 0.005], [r * 0.85, 0.018], [r * 0.6, 0.021], [0, 0.0205]], [x, 0.04, 0.0705], 14, [90, 0, 0]), T, rough=0.35)


@kind
def telephone():
    black = dict(color="#1a1919", cloth="enamel", rough=0.2, tile=0.3)
    rows = []
    for y, w, d, z in [(0.0, 0.098, 0.07, 0.002), (0.006, 0.1, 0.0725, 0.002), (0.022, 0.097, 0.07, 0.0), (0.05, 0.08, 0.054, -0.008), (0.078, 0.06, 0.036, -0.018), (0.094, 0.054, 0.029, -0.022), (0.099, 0.048, 0.024, -0.022)]:
        rows.append([(math.copysign(abs(math.cos(a)) ** 0.5, math.cos(a)) * w, y, z + math.copysign(abs(math.sin(a)) ** 0.5, math.sin(a)) * d) for a in (math.tau * i / 28 for i in range(28))])
    look(loft(rows, smooth=60), **black)
    look(lathe([[0.045, -0.01], [0.044, 0.004], [0.041, 0.006]], [0, 0.047, 0.043], 26, [52, 0, 0]), **black)
    dial = disc("dial", 0.0415, [0, 0, 0])
    place(dial, [0, 0.0515, 0.0475], [-38, 0, 0])
    brass(place(tube([(0.026, -0.03, 0.002), (0.032, -0.022, 0.006), (0.03, -0.018, 0.004)], 0.0013, 4, steps=1), [0, 0.0515, 0.0475], [-38, 0, 0]), STEEL)
    for x in (-1, 1):
        for z in (-0.042, -0.002):
            look(tube([(x * 0.05, 0.09, z), (x * 0.058, 0.104, z), (x * 0.066, 0.12, z - 0.002 if z < -0.02 else z + 0.002)], [0.008, 0.0065, 0.005], 7, steps=2), **black)
        look(lathe([[0, 0], [0.024, 0.0], [0.0265, 0.004], [0.026, 0.013], [0.017, 0.024], [0.01, 0.034], [0, 0.036]], [x * 0.098, 0.093, -0.022], 18, [0, 0, x * 8]), **black)
    look(tube([(-0.1, 0.122, -0.022), (-0.075, 0.134, -0.022), (-0.04, 0.14, -0.022), (0.04, 0.14, -0.022), (0.075, 0.134, -0.022), (0.1, 0.122, -0.022)], [0.012, 0.0115, 0.0105, 0.0105, 0.0115, 0.012], 10, steps=3), **black)
    coil = [(-0.1 - 0.002 * k / 8 + 0.0055 * math.cos(k * 1.7), 0.092 - k * 0.0024 if k < 34 else 0.0085, -0.022 - 0.0055 * math.sin(k * 1.7) - (0 if k < 34 else 0.0)) for k in range(35)]
    look(tube(coil, 0.0016, 4, steps=1), "#201c1a", "cloth", 0.7)


@kind
def camera():
    fit(bring("camera", 1300, rough=0.5, metal=0.15, drop="strap"), [-0.1, 0, -0.05], [0.1, 0.095, 0.1])


@kind
def binoculars():
    fit(bring("binoculars", 1100, [90, 0, 0], rough=0.45, metal=0.1), [-0.074, 0, -0.04], [0.074, 0.14, 0.04])


@kind
def opera_glasses():
    for x in (-1, 1):
        brass(lathe([[0.016, 0], [0.0335, 0], [0.0345, 0.003], [0.0325, 0.008], [0.029, 0.01]], [x * 0.036, 0, 0], 22), T, 0.28)
        look(lathe([[0.0295, 0.009], [0.027, 0.03], [0.022, 0.055], [0.019, 0.068]], [x * 0.036, 0, 0], 22), "#e8e2d6", "glaze", 0.15)
        brass(lathe([[0.0195, 0.066], [0.0205, 0.069], [0.0165, 0.073], [0.0155, 0.092], [0.017, 0.094], [0.021, 0.1], [0.021, 0.104], [0.017, 0.106], [0.012, 0.104]], [x * 0.035, 0, 0], 22), T, 0.28)
        look(cylinder(0.0128, 0.001, [x * 0.035, 0.1035, 0], 0, 14), "#1c2830", rough=0.05)
    for y in (0.012, 0.062, 0.088):
        brass(box([0.05, 0.004, 0.008], [0, y, 0], 0.0015, 1), T, 0.28)
    brass(cylinder(0.0035, 0.08, [0, 0.012, 0], 0, 8), T, 0.28)
    brass(lathe([[0, 0], [0.009, 0.0], [0.0095, 0.002], [0.0095, 0.01], [0.009, 0.012], [0, 0.012]], [0, 0.07, 0], 12), T, 0.28)


@kind
def spool():
    wood(lathe([[0.008, 0], [0.056, 0], [0.059, 0.003], [0.059, 0.007], [0.046, 0.012], [0.03, 0.012]], sides=24), "#b08a56", 0.5)
    wood(lathe([[0.03, 0.088], [0.046, 0.088], [0.059, 0.093], [0.059, 0.097], [0.056, 0.1], [0.01, 0.1], [0.008, 0.09], [0, 0.09]], sides=24), "#b08a56", 0.5)
    outline = [[0.032, 0.0115]]
    for i in range(17): # Wound thread.
        y = 0.012 + i * 0.0045
        r = 0.045 + 0.002 * math.sin(i * 0.75)
        outline += [[r, y], [r + 0.0014, y + 0.0022]]
    outline.append([0.032, 0.0885])
    look(lathe(outline, sides=22), "#8a3a30", "cloth", 0.6, tile=0.05)
    look(tube([(0.046, 0.05, 0.01), (0.053, 0.03, 0.03), (0.05, 0.008, 0.052), (0.03, 0.0015, 0.058)], 0.0009, 3, steps=2), "#8a3a30", rough=0.6)


# Play.

@kind
def bear():
    parts = [ball([0.066, 0.078, 0.056], [0, 0.092, 0]), ball([0.057, 0.052, 0.051], [0, 0.21, 0.004]), ball([0.027, 0.022, 0.024], [0, 0.199, 0.047], sides=12)]
    for side in (-1, 1):
        parts.append(ball([0.021, 0.021, 0.011], [side * 0.043, 0.256, -0.002], [0, 0, -side * 28], 12))
        parts.append(tube([(side * 0.048, 0.152, 0.004), (side * 0.076, 0.12, 0.016), (side * 0.092, 0.08, 0.034)], [0.019, 0.0205, 0.021], 10, steps=2))
        parts.append(ball(0.0215, [side * 0.092, 0.078, 0.035], sides=12))
        parts.append(tube([(side * 0.038, 0.04, 0.02), (side * 0.054, 0.032, 0.06), (side * 0.062, 0.031, 0.1)], [0.029, 0.026, 0.025], 10, steps=2))
        parts.append(ball([0.026, 0.031, 0.019], [side * 0.063, 0.036, 0.112], sides=12))
    skin = melt(parts, 0.0055, 1000, 5)
    look(skin, T, "plush", 0.97, tile=0.06)
    look(place(ball([0.0235, 0.0165, 0.016], [0, 0.198, 0.0535], sides=12)), "t1.35", "plush", 0.95, tile=0.06)
    look(ball([0.0085, 0.006, 0.006], [0, 0.208, 0.0685], sides=8), DARK, "cloth", 0.6)
    look(tube([(0, 0.203, 0.0705), (0, 0.194, 0.0702)], 0.0011, 4, steps=1), DARK)
    look(tube([(-0.009, 0.1905, 0.068), (-0.004, 0.1885, 0.07), (0, 0.194, 0.0705), (0.004, 0.1885, 0.07), (0.009, 0.1905, 0.068)], 0.0011, 4, steps=1), DARK)
    for side in (-1, 1):
        look(ball(0.0058, [side * 0.021, 0.2195, 0.0515], sides=8), "#20140c", rough=0.1)
        look(ball([0.013, 0.0125, 0.005], [side * 0.043, 0.2565, 0.0065], [0, 0, -side * 28], 8), "t1.35", "plush", 0.95)
        look(ball([0.0165, 0.02, 0.005], [side * 0.0635, 0.036, 0.129], sides=10), "t1.35", "cloth", 0.9)
    look(tube([(0, 0.166, 0.0572), (0.0, 0.12, 0.0595), (0.0, 0.07, 0.0585), (0, 0.04, 0.052)], 0.001, 3, steps=2), "t0.55")


@kind
def doll(): # Faces the back of the shelf.
    skin = dict(color="#e6cdb6", rough=0.35)
    n, rows = 36, []
    for y, r, wave in [(0.0, 0.077, 0.1), (0.005, 0.0785, 0.1), (0.04, 0.064, 0.085), (0.08, 0.044, 0.06), (0.11, 0.0265, 0.02), (0.125, 0.028, 0), (0.15, 0.033, 0), (0.163, 0.027, 0), (0.17, 0.013, 0)]:
        rows.append([(r * (1 + wave * math.cos(9 * a)) * math.cos(a), y, r * (0.92 if y > 0.1 else 1) * (1 + wave * math.cos(9 * a)) * math.sin(a) * (0.8 if y > 0.12 else 1)) for a in (math.tau * i / n for i in range(n))])
    look(loft(rows, smooth=50), "#7f97a6", "cloth", 0.88, tile=0.05)
    look(tube([(0.0805 * (1 + 0.1 * math.cos(9 * a)) * math.cos(a), 0.0065, 0.0805 * (1 + 0.1 * math.cos(9 * a)) * math.sin(a)) for a in (math.tau * i / n for i in range(n))], 0.0022, 4, True, 1), "#e9e2d2", "cloth", 0.9)
    look(place(lathe([[0.0275, 0], [0.029, 0.002], [0.0285, 0.008], [0.027, 0.01]], [0, 0.108, 0], 18), scale=[1, 1, 0.9]), "#e9e2d2", "cloth", 0.8)
    look(lathe([[0.012, 0.166], [0.031, 0.1605], [0.032, 0.163], [0.012, 0.172]], sides=18), "#e9e2d2", "cloth", 0.85)
    look(cylinder(0.0105, 0.02, [0, 0.165, 0], 0, 10), **skin)
    head = melt([ball([0.038, 0.043, 0.038], [0, 0.222, 0], sides=18), ball([0.026, 0.02, 0.02], [0, 0.198, -0.014], sides=12), ball([0.0052, 0.0055, 0.006], [0, 0.216, -0.0395], sides=8),
                 ball([0.012, 0.01, 0.008], [-0.016, 0.207, -0.028], sides=8), ball([0.012, 0.01, 0.008], [0.016, 0.207, -0.028], sides=8)], 0.003, 420, 3)
    look(head, **skin)
    for side in (-1, 1):
        look(ball([0.0052, 0.004, 0.002], [side * 0.0145, 0.2255, -0.0362], [0, side * 22, 0], 8), "#f2ece0", rough=0.15)
        look(ball([0.0027, 0.0032, 0.0016], [side * 0.0145, 0.2255, -0.0377], [0, side * 22, 0], 6), "#26384a", rough=0.08)
        look(tube([(side * 0.0085, 0.2345, -0.0372), (side * 0.015, 0.2365, -0.0355), (side * 0.021, 0.234, -0.0325)], 0.0008, 3, steps=1), "#5a3a20")
        look(tube([(side * 0.032, 0.153, 0), (side * 0.047, 0.125, -0.004), (side * 0.054, 0.098, -0.014)], [0.0145, 0.0125, 0.0085], 9, steps=2), "#7f97a6", "cloth", 0.88, tile=0.05)
        look(tube([(side * 0.054, 0.099, -0.014), (side * 0.057, 0.082, -0.022), (side * 0.0575, 0.074, -0.026)], [0.0062, 0.006, 0.0068], 7, steps=2), **skin)
        look(place(cushion([0.017, 0.013, 0.007], plump=0.6, cuts=2), [side * 0.012 + 0.026, 0.253, 0.008], [0, 0, side * 24]), "#8f3a34", "cloth", 0.6)
    look(ball([0.0055, 0.0024, 0.0018], [0, 0.2045, -0.0365], sides=6), "#a8483e", rough=0.3)
    hair = melt([ball([0.0425, 0.0415, 0.039], [0, 0.232, 0.0065], sides=18), ball([0.043, 0.036, 0.024], [0, 0.207, 0.02], sides=14),
                 *[tube([(s * 0.036, 0.235, -0.008), (s * 0.0425, 0.21, -0.006), (s * 0.039, 0.183, -0.003)], [0.01, 0.0115, 0.008], 8, steps=2) for s in (-1, 1)]], 0.0035, 420, 2)
    fringe = [v for v in hair.data.vertices if v.co.z < -0.014 and v.co.y < 0.246 and abs(v.co.x) < 0.031]
    for vertex in fringe:
        vertex.co.z = max(vertex.co.z, -0.004)
    look(hair, "#6a4526", "hair", 0.6, tile=0.05)


@kind
def ball_toy():
    rows = 14
    points = [[0.0985 * math.sin(math.pi * i / rows), 0.1 - 0.1 * math.cos(math.pi * i / rows)] for i in range(rows + 1)]
    look(lathe(points[:7], sides=28, sharp=80), T, "paint", 0.5)
    look(lathe(points[6:9], sides=28, sharp=80), PALE, "paint", 0.5)
    look(lathe(points[8:], sides=28, sharp=80), T, "paint", 0.5)
    for i in (6, 8):
        look(ring(points[i][0], 0.0012, [0, points[i][1], 0], sides=28, around=4), "t0.6", rough=0.6)
    look(cylinder(0.006, 0.001, [0.0, 0.1995, 0.0], 0, 10), "t0.6", rough=0.7)


@kind
def boat():
    rows = []
    for x, wide, deck, keel in [(-0.196, 0.018, 0.068, 0.05), (-0.17, 0.026, 0.063, 0.022), (-0.1, 0.034, 0.058, 0.008), (0, 0.035, 0.057, 0.004), (0.1, 0.027, 0.061, 0.01), (0.16, 0.014, 0.067, 0.026), (0.198, 0.002, 0.075, 0.055)]:
        rows.append([(x, deck, -wide), (x, deck * 0.55 + keel * 0.45, -wide * 0.92), (x, deck * 0.2 + keel * 0.8, -wide * 0.55), (x, keel, 0), (x, deck * 0.2 + keel * 0.8, wide * 0.55), (x, deck * 0.55 + keel * 0.45, wide * 0.92), (x, deck, wide)])
    look(loft(rows, smooth=50), T, "paint", 0.45)
    deck = kit.mesh([p for row in rows for p in ((row[0][0], row[0][1] - 0.004, row[0][2] * 0.95), (row[0][0], row[0][1] - 0.004, row[-1][2] * 0.95))], [(k * 2, k * 2 + 1, k * 2 + 3, k * 2 + 2) for k in range(6)], "deck")
    wood(bend(deck, lambda x, y, z: [x, y + 0.0055, z]), "#b08a56", 0.5, 0.1)
    for side in (-1, 1):
        look(tube([(row[0][0], row[0][1] + 0.0015, side * abs(row[0][2])) for row in rows], 0.002, 4, steps=1), "#efe6d0", rough=0.5)
    wood(box([0.05, 0.012, 0.03], [-0.075, 0.058, 0], 0.003, 1), "#8a5834")
    wood(tube([(0, 0.055, 0), (0, 0.358, 0)], [0.0045, 0.0025], 7, steps=1), "#a47a4a")
    wood(tube([(0.004, 0.092, 0), (-0.135, 0.088, 0.018)], 0.0024, 5, steps=1), "#a47a4a")

    def sail(corners: list, belly: float):
        points, faces, n = [], [], 6
        a, b, c = (Vector(p) for p in corners)
        for i in range(n + 1):
            for j in range(n + 1 - i):
                p = a + (b - a) * (i / n) + (c - a) * (j / n)
                k = 27 * (i / n) * (j / n) * (1 - i / n - j / n)
                points.append(p + Vector((0, 0, belly * k)))
        start = lambda i: sum(n + 1 - k for k in range(i))
        for i in range(n):
            for j in range(n - i):
                faces.append((start(i) + j, start(i + 1) + j, start(i) + j + 1))
                if j < n - i - 1:
                    faces.append((start(i + 1) + j, start(i + 1) + j + 1, start(i) + j + 1))
        return look(kit.mesh(points, faces, "sail", 80), "#e8e0ca", "cloth", 0.9, tile=0.05)
    sail([(-0.006, 0.097, 0), (-0.132, 0.093, 0.018), (-0.004, 0.345, 0)], 0.012)
    sail([(0.018, 0.09, 0.0), (0.188, 0.082, 0), (0.006, 0.33, 0)], 0.012)
    for path in ([(0.195, 0.077, 0), (0.003, 0.345, 0)], [(-0.19, 0.07, 0), (-0.002, 0.355, 0)]):
        look(tube(path, 0.0007, 3, steps=1), "#6a5a44")
    brass(slab([(-0.198, 0.02), (-0.18, 0.016), (-0.18, 0.055), (-0.194, 0.06)], 0.002, round=0), STEEL)


@kind
def top():
    group = [look(lathe([[0.008, 0.02], [0.03, 0.028], [0.066, 0.046], [0.079, 0.064]], sides=30), T, "enamel", 0.28, 0.2),
             look(lathe([[0.079, 0.064], [0.081, 0.069], [0.079, 0.074]], sides=30), "#d9c48a", "enamel", 0.28, 0.2),
             look(lathe([[0.079, 0.074], [0.066, 0.088], [0.05, 0.097]], sides=30), T, "enamel", 0.28, 0.2),
             look(lathe([[0.05, 0.097], [0.034, 0.104]], sides=30), "#e6dcc0", "enamel", 0.28, 0.2),
             look(lathe([[0.034, 0.104], [0.012, 0.111], [0.008, 0.116]], sides=30), T, "enamel", 0.28, 0.2),
             brass(lathe([[0, 0], [0.0035, 0.002], [0.007, 0.018], [0.009, 0.0205]], sides=10), STEEL), brass(cylinder(0.0035, 0.032, [0, 0.114, 0], 0, 8), STEEL),
             look(lathe([[0.004, 0.143], [0.012, 0.146], [0.0145, 0.153], [0.011, 0.16], [0, 0.163]], sides=12), "#a63a2c", "enamel", 0.3)]
    for i in range(10): # Painted flashes.
        a = math.tau * i / 10
        group.append(look(ball([0.0035, 0.0012, 0.013], [0.0575 * math.sin(a), 0.0935, 0.0575 * math.cos(a)], [0, math.degrees(a) + 25, 0], 6), "#efe6d0", rough=0.3))
        bend(group[-1], lambda x, y, z: [x, y - (math.hypot(x, z) - 0.0575) * 0.72 + 0.0, z])
    for thing in group:
        place(thing, [0.045, 0.004, 0], [0, 0, 38])
        place(thing, [-0.035, 0.0, 0])


@kind
def racket():
    head = [(0.155 + 0.125 * math.cos(a), 0.012, 0.104 * math.sin(a) * (1 + 0.06 * math.cos(a))) for a in (math.tau * i / 28 for i in range(28))]
    wood(tube(head, 0.0072, 6, True, 1), "#b08450", 0.35)
    wood(tube([(x, 0.0125, z * 0.955) for x, _y, z in [(0.155 + (p[0] - 0.155) * 0.955, 0, p[2]) for p in head]], 0.0045, 4, True, 1), "#6a3c22", 0.35)
    for side in (-1, 1):
        wood(tube([(0.075, 0.012, side * 0.078), (0.03, 0.012, side * 0.03), (-0.02, 0.012, side * 0.008), (-0.12, 0.012, side * 0.006)], [0.006, 0.0068, 0.0075, 0.0075], 6, steps=2), "#b08450", 0.35)
    wood(slab([(0.026, -0.022), (0.05, 0), (0.026, 0.022), (-0.015, 0.008), (-0.015, -0.008)], 0.013, round=0.001, steps=1), "#6a3c22")
    place(bpy.context.scene.objects[-1], [0, 0.012, 0], [90, 0, 0])
    leather(tube([(-0.12, 0.013, 0), (-0.14, 0.0145, 0), (-0.31, 0.0145, 0), (-0.326, 0.0145, 0)], [0.0125, 0.0142, 0.0142, 0.0162], 8, steps=1), "#5b3420", 0.7)
    for i in range(9):
        look(ring(0.0144, 0.0008, [-0.15 - i * 0.018, 0.0145, 0], [0, 12, 90], 8, 3), "#3b2417", "leather", 0.7)
    for i in range(-4, 5):
        half = 0.112 * math.sqrt(1 - (i * 0.021 / 0.098) ** 2)
        look(box([half * 2, 0.0013, 0.0013], [0.155, 0.0115, i * 0.021], 0), "#e0d6ba", rough=0.5)
    for i in range(-5, 6):
        half = 0.094 * math.sqrt(1 - (i * 0.021 / 0.118) ** 2)
        look(box([0.0013, 0.0013, half * 2], [0.155 + i * 0.021, 0.0122, 0], 0), "#e0d6ba", rough=0.5)


@kind
def bowling_ball():
    look(ball(0.1075, [0, 0.1085, 0], sides=30), T, "swirl", 0.1, tile=0.3)
    for x, z, r in ((-0.0155, 0.022, 0.011), (0.0155, 0.022, 0.011), (0.0, 0.06, 0.0135)):
        up = Vector((x, math.sqrt(0.1078 ** 2 - x * x - z * z), z))
        hole = cylinder(r, 0.0012, [0, 0.1074, 0], 0, 14)
        edge = ring(r + 0.0008, 0.0009, [0, 0.1078, 0], sides=14, around=4)
        lean, way = math.degrees(math.acos(up.y / up.length)), math.degrees(math.atan2(x, z))
        look(place(hole, [0, 0.1085, 0], [lean, way, 0]), "#0c0b0b", rough=0.9)
        look(place(edge, [0, 0.1085, 0], [lean, way, 0]), "t0.7", rough=0.15)


@kind
def bowling_pin():
    outline = [[0, 0], [0.024, 0], [0.026, 0.003], [0.036, 0.03], [0.05, 0.065], [0.058, 0.095], [0.0605, 0.114], [0.057, 0.145], [0.047, 0.185], [0.034, 0.22], [0.026, 0.243], [0.0235, 0.257], [0.0245, 0.275], [0.029, 0.31], [0.0323, 0.335], [0.031, 0.356], [0.023, 0.373], [0.01, 0.3805], [0, 0.381]]
    look(lathe(outline, sides=26, sharp=70), "#eee8d8", "paint", 0.22, tile=0.2)
    for y, r, wide in ((0.226, 0.0325, 0.008), (0.244, 0.0265, 0.008)):
        look(lathe([[r, 0], [r + 0.0004, 0.0003], [r - 0.0022, wide], [r - 0.0028, wide]], [0, y, 0], 26), "#a63a2c", rough=0.25)
    look(lathe([[0.0205, 0], [0.026, 0.0], [0.0295, 0.009], [0.0288, 0.009]], [0, -0.0002, 0], 22), "#8a8478", rough=0.5)


@kind
def trophy():
    wood(box([0.1, 0.012, 0.1], [0, 0, 0], 0.003, 1), "#2a1c14", 0.3)
    wood(lathe([[0.066, 0], [0.066, 0.004], [0.06, 0.008], [0.056, 0.034], [0.06, 0.04], [0.06, 0.045], [0, 0.046]], [0, 0.012, 0], 4, [0, 45, 0], 20), "#2a1c14", 0.3)
    brass(box([0.044, 0.017, 0.0015], [0, 0.024, 0.0418], 0.0004, 1), "#c9a54a", 0.25)
    brass(lathe([[0.029, 0], [0.03, 0.003], [0.024, 0.008], [0.012, 0.014], [0.0085, 0.024], [0.0125, 0.032], [0.0125, 0.036], [0.008, 0.043], [0.011, 0.052], [0.03, 0.064], [0.046, 0.08], [0.0545, 0.104], [0.056, 0.132], [0.059, 0.158],
                 [0.0645, 0.17], [0.063, 0.173], [0.056, 0.164], [0.051, 0.13], [0.04, 0.084], [0, 0.07]], [0, 0.057, 0], 28), T, 0.18)
    for r, y in ((0.0555, 0.17), (0.047, 0.138)):
        brass(ring(r, 0.0013, [0, y, 0], sides=28, around=4), T, 0.18)
    for side in (-1, 1):
        brass(tube([(side * 0.054, 0.21, 0), (side * 0.075, 0.226, 0), (side * 0.095, 0.216, 0), (side * 0.097, 0.192, 0), (side * 0.08, 0.166, 0), (side * 0.062, 0.15, 0), (side * 0.045, 0.141, 0)], [0.003, 0.004, 0.0042, 0.004, 0.0036, 0.0032, 0.003], 7, steps=3), T, 0.18)


@kind
def snow_globe():
    wood(lathe([[0, 0], [0.044, 0], [0.046, 0.003], [0.044, 0.008], [0.037, 0.014], [0.035, 0.021], [0.037, 0.026], [0.033, 0.029], [0, 0.029]], sides=24), "#2a2320", 0.35)
    globe = ball(0.0425, [0, 0, 0], sides=24)
    _map(globe, "tower", 0.088, 0.088)
    globe.data.materials.clear()
    look(globe, "#ffffff", "print", 0.05, fit="keep")
    place(globe, [0, 0.069, 0])
    brass(ring(0.032, 0.0022, [0, 0.0305, 0], sides=22, around=5), T, 0.35)
    brass(box([0.03, 0.008, 0.0015], [0, 0.0105, 0.0395], 0, turn=[-20, 0, 0]), "#c9a54a", 0.3)


@kind
def music_box():
    wood(box([0.16, 0.058, 0.108], [0, 0.007, 0], 0.004, 2), "#5a3420", 0.28)
    wood(box([0.168, 0.008, 0.116], [0, 0.002, 0], 0.003, 1), "#3f2415", 0.3)
    look(box([0.146, 0.004, 0.094], [0, 0.063, 0], 0.001, 1), T, "velvet", 0.95, tile=0.05)
    lid = [wood(box([0.162, 0.013, 0.11], [0, -0.0065, 0.055], 0.004, 2), "#5a3420", 0.28), look(box([0.128, 0.0014, 0.078], [0, -0.0078, 0.055], 0), "#c6d0d2", rough=0.04, metal=0.95)]
    for part in lid:
        place(part, [0, 0.0665, -0.054], [-104, 0, 0])
        place(part, [0, 0, 0.0])
    brass(lathe([[0.013, 0], [0.013, 0.002], [0.003, 0.004], [0.0015, 0.012]], [0, 0.066, 0.004], 12))
    look(lathe([[0.004, 0.0835], [0.018, 0.0805], [0.0195, 0.082], [0.016, 0.0855], [0.005, 0.09], [0.004, 0.093], [0.0055, 0.101], [0.003, 0.1045]], [0, 0, 0.004], 18), "#ecdcd8", "cloth", 0.8, tile=0.03)
    look(tube([(0, 0.077, 0.004), (0, 0.084, 0.004)], 0.0016, 5, steps=1), "#e6cdb6", rough=0.4)
    look(ball([0.0042, 0.005, 0.0044], [0, 0.112, 0.004], sides=10), "#e6cdb6", rough=0.4)
    look(ball([0.0046, 0.0046, 0.0046], [0, 0.1138, 0.0024], sides=8), "#4a2c1a", rough=0.5)
    look(ball(0.002, [0, 0.1188, 0.0015], sides=6), "#4a2c1a", rough=0.5)
    for side in (-1, 1):
        look(tube([(side * 0.004, 0.1025, 0.004), (side * 0.0115, 0.108, 0.0055), (side * 0.009, 0.118, 0.006), (side * 0.0015, 0.1235, 0.0055)], 0.0011, 4, steps=2), "#e6cdb6", rough=0.4)
    brass(box([0.016, 0.018, 0.003], [0, 0.046, 0.0545], 0.001, 1))
    brass(tube([(0.0815, 0.03, 0), (0.092, 0.03, 0)], 0.002, 5, steps=1))


# Instruments.

@kind
def trumpet():
    brass(tube([(-0.02, 0.062, 0), (0.1, 0.062, 0), (0.2, 0.062, 0), (0.25, 0.062, 0), (0.275, 0.062, 0), (0.292, 0.062, 0), (0.3, 0.062, 0)], [0.006, 0.0075, 0.012, 0.0205, 0.031, 0.046, 0.0595], 24, steps=4, caps=False), T, 0.18)
    look(lathe([[0.0, 0], [0.016, 0.004], [0.026, 0.035], [0.034, 0.05]], [0.225, 0.062, 0], 20, [0, 0, -90]), "#4a3614", rough=0.5, metal=0.6)
    brass(ring(0.0595, 0.0014, [0.3, 0.062, 0], [0, 0, 90], 26, 4), T, 0.18)
    brass(tube([(-0.02, 0.062, 0), (-0.12, 0.062, 0), (-0.15, 0.058, 0), (-0.16, 0.045, 0), (-0.15, 0.032, 0), (-0.12, 0.028, 0), (-0.02, 0.028, 0)], 0.006, 8, steps=3), T, 0.18)
    brass(tube([(-0.21, 0.062, 0.017), (0.06, 0.062, 0.017), (0.115, 0.062, 0.017), (0.13, 0.056, 0.015), (0.137, 0.045, 0.012), (0.13, 0.034, 0.012), (0.115, 0.028, 0.013), (0.02, 0.028, 0.013)], 0.0055, 8, steps=3), T, 0.18)
    brass(lathe([[0.004, 0], [0.0045, 0.02], [0.007, 0.024], [0.0135, 0.034], [0.0135, 0.037], [0.011, 0.037], [0.003, 0.028]], [-0.203, 0.062, 0.017], 14, [0, 0, 90]), STEEL, 0.15)
    for i, x in enumerate((-0.05, -0.022, 0.006)):
        brass(lathe([[0, 0], [0.004, 0.0], [0.0115, 0.004], [0.0122, 0.008], [0.0112, 0.011], [0.0112, 0.07], [0.0122, 0.073], [0.0118, 0.079], [0.007, 0.083], [0.0025, 0.084], [0.0025, 0.095]], [x, 0.01, 0.008], 16), T, 0.18)
        look(cylinder(0.0062, 0.003, [x, 0.104 - 0.003 * (i == 1), 0.008], 0.0008, 10), "#e8e2d6", "glaze", 0.12)
    for x in (-0.09, 0.075):
        brass(tube([(x, 0.062, 0.002), (x, 0.045, 0.004), (x, 0.03, 0.002)], 0.0024, 5, steps=2), T, 0.18)
    brass(ring(0.0095, 0.0016, [0.035, 0.018, 0.013], [90, 0, 0], 12, 4), T, 0.18)
    look(tube([(0.05, 0.009, 0.0), (0.05, 0.03, 0.0)], 0.003, 5, steps=1), "#8a6a44")


@kind
def drum():
    look(lathe([[0, 0.012], [0.162, 0.012], [0.164, 0.014], [0.164, 0.13], [0.16, 0.13]], sides=36), T, "enamel", 0.35, 0.05, tile=0.3)
    for y in (0.003, 0.118):
        wood(lathe([[0.163, 0], [0.169, 0.001], [0.1705, 0.004], [0.1705, 0.018], [0.169, 0.021], [0.163, 0.022]], [0, y, 0], 36), "#e0d2a8", 0.4)
    look(lathe([[0.167, 0.139], [0.16, 0.1425], [0, 0.143]], sides=36), "#e8dfc8", "plaster", 0.6, tile=0.3)
    cords = 10
    for i in range(cords):
        a, b, c = (math.tau * (i + k) / cords for k in (0, 0.5, 1))
        look(tube([(0.1735 * math.sin(a), 0.133, 0.1735 * math.cos(a)), (0.1705 * math.sin(b), 0.01, 0.1705 * math.cos(b))], 0.0022, 4, steps=1), "#ddd2b4", "rope", 0.85)
        look(tube([(0.1705 * math.sin(b), 0.01, 0.1705 * math.cos(b)), (0.1735 * math.sin(c), 0.133, 0.1735 * math.cos(c))], 0.0022, 4, steps=1), "#ddd2b4", "rope", 0.85)
        leather(place(box([0.018, 0.03, 0.007], [0, 0.078, 0.169], 0.002, 1), turn=[0, math.degrees(a), 0]), "#6a4a2c")
    for x, z, turn in ((0.01, 0.025, 14), (0.0, 0.055, -10)):
        for part in (tube([(-0.15, 0.15, 0), (0.08, 0.151, 0), (0.14, 0.151, 0)], [0.0068, 0.0055, 0.0032], 7, steps=2), ball([0.0095, 0.0068, 0.0068], [0.147, 0.1505, 0], sides=8)):
            wood(place(part, [x, 0.0, z], [0, turn, 0]), "#c49a60", 0.4)


@kind
def accordion():
    for side in (-1, 1):
        look(box([0.062, 0.275, 0.15], [side * 0.143, 0.0, 0], 0.014, 3), T, "swirl", 0.12, tile=0.35)
        brass(box([0.004, 0.24, 0.12], [side * 0.1115, 0.018, 0], 0.001, 1), STEEL)
    points, faces, folds = [], [], 14
    for i in range(folds * 2 + 1):
        x = -0.111 + 0.222 * i / (folds * 2)
        out = 1.0 if i % 2 else 0.9
        points += [(x, 0.137 + 0.128 * out * sy, 0.069 * out * sz) for sy, sz in ((-1, -1), (-1, 1), (1, 1), (1, -1))]
    for i in range(folds * 2):
        faces += [(i * 4 + k, i * 4 + (k + 1) % 4, i * 4 + 4 + (k + 1) % 4, i * 4 + 4 + k) for k in range(4)]
    bellows = kit.mesh(points, faces, "bellows", 10)
    kit._outward(bellows)
    look(bellows, "#6e2622", "cloth", 0.75, tile=0.06)
    for i in range(1, folds * 2, 4):
        x = -0.111 + 0.222 * i / (folds * 2)
        for sy in (0, 1):
            for sz in (-1, 1):
                brass(box([0.004, 0.012, 0.012], [x, 0.0065 + sy * 0.249, sz * 0.064], 0.001, 1), STEEL)
    look(box([0.01, 0.258, 0.05], [0.178, 0.008, 0.028], 0.002, 1), DARK, rough=0.3)
    for i in range(17):
        look(box([0.007, 0.0138, 0.05], [0.184, 0.0125 + i * 0.0147, 0.034], 0.001, 1), "#f0e9d8", rough=0.18)
    for i in (0, 1, 3, 4, 5, 7, 8, 10, 11, 12, 14, 15):
        look(box([0.0045, 0.008, 0.028], [0.1885, 0.0228 + i * 0.0147, 0.022], 0.001, 1), "#161515", rough=0.2)
    for row in range(3):
        for i in range(10):
            look(cylinder(0.004, 0.004, [-0.1735, 0.035 + i * 0.021 + row * 0.006, -0.03 + row * 0.022], 0, 6, [0, 0, 90]), "#f0e9d8" if (i + row) % 4 else DARK, rough=0.25)
    brass(slab([(-0.022, 0), (0.022, 0), (0.022, 0.16), (0, 0.185), (-0.022, 0.16)], 0.003, [0.143, 0.045, 0.0755], 0.001, steps=1), STEEL, 0.3)
    for i in range(6):
        look(box([0.03 - 0.0 * i, 0.007, 0.0012], [0.143, 0.062 + i * 0.022, 0.0775], 0, turn=[0, 0, 20]), DARK)
    leather(tube([(-0.17, 0.05, 0.05), (-0.181, 0.09, 0.056), (-0.1835, 0.14, 0.057), (-0.181, 0.19, 0.056), (-0.17, 0.23, 0.05)], 0.006, 5, steps=2), "#3b2417")


@kind
def bell():
    brass(lathe([[0.048, 0.003], [0.054, 0], [0.0555, 0.003], [0.053, 0.01], [0.046, 0.024], [0.04, 0.042], [0.0355, 0.06], [0.029, 0.072], [0.018, 0.079], [0.01, 0.081], [0.01, 0.086]], sides=28), T, 0.18)
    look(lathe([[0.035, 0.05], [0.049, 0.004]], sides=20), "#3a2a10", rough=0.6, metal=0.5)
    brass(ring(0.0525, 0.0011, [0, 0.0125, 0], sides=28, around=4), T, 0.18)
    brass(ball(0.0095, [0.012, 0.011, 0.004], sides=10), "#6a5a3a")
    wood(lathe([[0.012, 0.084], [0.0135, 0.088], [0.009, 0.093], [0.0085, 0.1], [0.0135, 0.115], [0.0155, 0.13], [0.0135, 0.145], [0.0095, 0.154], [0.0125, 0.161], [0.011, 0.167], [0, 0.17]], sides=16), "#3b2417", 0.28)


# From upstairs.

@kind
def bone():
    one = bring("bone", 700, rough=0.75)
    place(one, turn=[0, 0, 90])
    fit(one, [-0.244, 0.0, -0.05], [0.244, 0.09, 0.05])


@kind
def skull():
    one = bring("skull", 1000, color="#cdbf9c", rough=0.7)
    fit(_along_z(one), [-0.107, 0, -0.1], [0.107, 0.2, 0.168])


@kind
def shell():
    fit(bring("shell", 700, rough=0.35), [-0.075, 0, -0.06], [0.085, 0.122, 0.06])


def _key(tint: str, long: float, bow: int, bits: list, at: list, turn: float, y: float):
    """Lies flat, with the hole of its bow at `at`."""
    group = []
    if bow == 0:
        group.append(ring(0.0105, 0.0022, [0.0, 0, 0], sides=14, around=5))
    elif bow == 1:
        group += [ring(0.0068, 0.0019, [0.0, 0, z], sides=10, around=4) for z in (-0.0075, 0.0075)] + [ring(0.0062, 0.0019, [-0.008, 0, 0], sides=10, around=4)]
    else:
        group.append(place(slab([(-0.011, -0.009), (0.008, -0.009), (0.012, 0), (0.008, 0.009), (-0.011, 0.009)], 0.0022, round=0.0006, steps=1), turn=[90, 0, 0]))
    group += [cylinder(0.0024, long, [0.0095, 0, 0], 0, 7, [0, 0, -90]), cylinder(0.0036, 0.003, [0.015, 0, 0], 0, 8, [0, 0, -90])]
    for off, wide, deep in bits:
        group.append(box([wide, 0.0022, deep], [0.0095 + long - off, -0.0011, deep / 2], 0))
    for part in group:
        place(part, [at[0], y, at[1]], [0, turn, 0])
    return brass(group, tint, 0.34)


@kind
def hotel_key():
    wood(box([0.2, 0.01, 0.036], [0, 0, 0.0195], 0.003, 1), "#8a6a44")
    wood(place(box([0.196, 0.086, 0.012], [0, 0, 0], 0.003, 2), [0, 0.004, 0.0215], [-6, 0, 0]), "#8a6a44")
    start = len(bpy.context.scene.objects)
    _key(T, 0.062, 1, [(0.003, 0.004, 0.0125), (0.0095, 0.004, 0.0095), (0.0062, 0.0105, 0.004)], [0, 0], 0, 0)
    for part in list(bpy.context.scene.objects)[start:]:
        place(part, [-0.008, 0.062, 0.0265], [90, 0, 0])
        place(part, turn=[0, 0, 0])
    brass(ball(0.004, [-0.0155, 0.0715, 0.0285], sides=8))
    fob = slab(curve([(-0.024, 0.0), (0, -0.03), (0.024, 0.0), (0, 0.03)], 3), 0.007, round=0.0018, steps=2)
    look(place(fob, [-0.07, 0.044, 0.0285], [-6, 0, 10]), "#2f5a44", "swirl", 0.15)
    look(place(slab(curve([(-0.016, 0.0), (0, -0.02), (0.016, 0.0), (0, 0.02)], 3), 0.0004, round=0), [-0.07, 0.0445, 0.0325], [-6, 0, 10]), "#d9c48a", rough=0.4)
    brass(tube([(-0.066, 0.071, 0.0285), (-0.052, 0.08, 0.031), (-0.034, 0.079, 0.031), (-0.02, 0.066, 0.031)], 0.0013, 4, steps=2), T)


@kind
def keys():
    brass(ring(0.032, 0.0019, [0, 0.005, 0], sides=26, around=5), T, 0.32)
    kinds_of = [(0.05, 0, [(0.003, 0.004, 0.011), (0.0095, 0.004, 0.008)]), (0.038, 2, [(0.012, 0.018, 0.004)]), (0.06, 1, [(0.0035, 0.007, 0.013)]), (0.034, 2, [(0.01, 0.014, 0.0045)]), (0.052, 0, [(0.003, 0.0035, 0.01), (0.009, 0.0035, 0.01)]), (0.042, 1, [(0.003, 0.006, 0.009)])]
    for i, (long, bow, bits) in enumerate(kinds_of):
        a = 0.45 + i * 0.47
        x, z = 0.034 * math.sin(a), 0.034 * math.cos(a)
        _key([T, STEEL, "t0.8"][i % 3], long, bow, bits, [x, z], math.degrees(a) - 90 + (i % 3 - 1) * 7, 0.0045 + 0.0012 * (i % 3))


@kind
def brick():
    block = finer(box([0.21, 0.063, 0.1], [0, 0, 0], 0.004, 2), 2)
    rough_up(block, 0.0035, 0.018)
    rough_up(block, 0.003, 0.09, 3)
    look(thin(block, 420), "#96523c", "plaster", 0.95, tile=0.12)
    look(place(box([0.14, 0.001, 0.05], [0, 0.0615, 0], 0)), "#7a4030", "plaster", 0.98, tile=0.12)
    for at, size in (([-0.075, 0.056, 0.02], [0.05, 0.012, 0.05]), ([0.05, 0.057, -0.03], [0.07, 0.01, 0.035]), ([0.1, 0.02, 0.01], [0.012, 0.03, 0.05])): # Old mortar.
        look(rough_up(finer(cushion(size, at, 0.5, cuts=2), 1), 0.004, 0.015), "#b8b0a0", "plaster", 0.98, tile=0.12)


@kind
def nothing(): # A tag with no thing.
    wood(box([0.232, 0.004, 0.152], [0, 0, 0], 0.001, 1), "#8a6a44")
    for size, at in (([0.24, 0.012, 0.006], [0, 0, 0.077]), ([0.24, 0.012, 0.006], [0, 0, -0.077]), ([0.006, 0.0118, 0.15], [0.117, 0, 0]), ([0.006, 0.0118, 0.15], [-0.117, 0, 0])):
        wood(box(size, at, 0.0015, 1), "#7a5a38")
    look(rough_up(finer(box([0.19, 0.0012, 0.115], [0.004, 0.0045, 0.0], 0, turn=[0, 2, 0]), 1), 0.0008, 0.05), "#5f6a54", "wool", 0.97, tile=0.06)


kinds["picture"] = kinds.pop("picture_frame")
kinds["ball"] = kinds.pop("ball_toy")


# Pictures.

def _draw_cloths() -> None:
    tex = ROOT / "art/textures"

    def plain(source: str, crop: int = 0, strength: float = 1.0, name: str = "color") -> Image.Image:
        """A texture without its color, about as bright as white, so that a tint gives it one."""
        found = next(p for p in (tex / source).iterdir() if p.stem.endswith(name) and p.suffix in (".jpg", ".webp", ".png"))
        whole = Image.open(found).convert("L")
        if crop:
            whole = whole.crop((0, 0, crop, crop))
        flat = numpy.asarray(whole.resize((SIDE, SIDE), Image.LANCZOS)).astype(float)
        flat = 1 + (flat / flat.mean() - 1) * strength
        return Image.fromarray((flat * 205).clip(0, 255).astype("uint8")).convert("RGB")

    dice = numpy.random.default_rng(7)

    def clouds(scale: float, seed: int, bands: int = 4) -> numpy.ndarray:
        """Smooth noise that repeats at the edges, from -1 to 1."""
        grid = numpy.zeros((SIDE, SIDE))
        local = numpy.random.default_rng(seed)
        for k in range(bands):
            n = int(scale * 2 ** k)
            small = Image.fromarray(numpy.tile(local.random((n, n)), (3, 3)).astype("float32"))
            big = numpy.asarray(small.resize((SIDE * 3, SIDE * 3), Image.BICUBIC))[SIDE:2 * SIDE, SIDE:2 * SIDE]
            grid += (big - 0.5) * 2 / 2 ** k
        return grid / numpy.abs(grid).max()

    def gray(values: numpy.ndarray) -> Image.Image:
        return Image.fromarray((values * 255).clip(0, 255).astype("uint8")).convert("RGB")

    x, y = numpy.meshgrid(numpy.arange(SIDE) / SIDE, numpy.arange(SIDE) / SIDE)
    turn = numpy.pi * 2
    noise = dice.random((SIDE, SIDE)) - 0.5
    made = {"plain": gray(numpy.full((SIDE, SIDE), 1.0))}
    # Leather creases are the edges between many small cells.
    spots = dice.random((520, 2))
    near = numpy.full((SIDE, SIDE), 9.0)
    second = near.copy()
    for sx, sy in spots:
        dx, dy = numpy.abs(x - sx), numpy.abs(y - sy)
        far = numpy.hypot(numpy.minimum(dx, 1 - dx), numpy.minimum(dy, 1 - dy))
        second = numpy.where(far < near, near, numpy.minimum(second, far))
        near = numpy.minimum(near, far)
    made["leather"] = gray(0.86 - 0.24 * numpy.exp(-(second - near) * 420) + 0.09 * clouds(3, 1))
    weave = numpy.maximum(numpy.sin(x * turn * 64) * numpy.where(numpy.sin(y * turn * 32) > 0, 1, -1), 0)
    made["cloth"] = gray(0.8 + 0.12 * numpy.sin(x * turn * 48) * numpy.sin(y * turn * 48) + 0.05 * weave + 0.08 * noise + 0.05 * clouds(4, 2))
    made["wool"] = gray(0.82 + 0.16 * clouds(24, 3, 3) + 0.14 * noise)
    herring = numpy.sin((y * 40 + numpy.abs((x * 10) % 1 - 0.5) * 6) * turn)
    made["tweed"] = gray(0.8 + 0.13 * herring + 0.16 * noise + 0.06 * clouds(6, 4))
    rib = numpy.abs((x * 16) % 1 - 0.5) * 2
    stitch = numpy.abs(((y * 24 + numpy.abs((x * 16) % 1 - 0.5) * 1.1) % 1) - 0.5) * 2
    made["knit"] = gray(0.55 + 0.3 * (1 - rib ** 3) + 0.16 * stitch + 0.08 * noise)
    made["plush"] = gray(0.76 + 0.2 * clouds(30, 5, 3) + 0.2 * noise)
    made["velvet"] = gray(0.84 + 0.1 * clouds(5, 6) + 0.06 * noise)
    made["hair"] = gray(0.72 + 0.22 * numpy.asarray(Image.fromarray(numpy.tile(dice.random((1, 90)), (2, 1)).astype("float32")).resize((SIDE, SIDE), Image.BICUBIC)) + 0.06 * clouds(4, 7))
    twist = numpy.sin((x * 12 + y * 12) * turn)
    made["rope"] = gray(0.78 + 0.2 * twist + 0.08 * noise)
    plait = numpy.where(((x * 16).astype(int) + (y * 16).astype(int)) % 2 == 0, numpy.sin((x * 16 % 1) * numpy.pi), numpy.sin((y * 16 % 1) * numpy.pi))
    made["straw"] = gray(0.62 + 0.32 * plait + 0.08 * noise)
    made["pages"] = gray(0.88 + 0.12 * numpy.asarray(Image.fromarray(numpy.tile(dice.random((110, 1)), (1, 2)).astype("float32")).resize((SIDE, SIDE), Image.BICUBIC)) - 0.1 + 0.04 * clouds(3, 8))
    made["paper_stripe"] = gray(numpy.where((x * 8) % 1 < 0.5, 0.97, 0.7) + 0.04 * clouds(4, 9) + numpy.where(numpy.abs((x * 8) % 1 - 0.5) < 0.03, -0.15, 0))
    scratches = Image.new("L", (SIDE * 2, SIDE * 2), 0)
    pen = ImageDraw.Draw(scratches)
    for _i in range(70):
        ax, ay, a, far = dice.random() * SIDE * 2, dice.random() * SIDE * 2, dice.random() * 6.3, dice.random() * 60 + 10
        pen.line((ax, ay, ax + math.cos(a) * far, ay + math.sin(a) * far), int(dice.random() * 160) + 40)
    scratch = numpy.asarray(scratches.resize((SIDE, SIDE), Image.LANCZOS)) / 255
    made["worn"] = gray(0.82 + 0.17 * clouds(4, 10, 5) + 0.18 * scratch - 0.16 * numpy.maximum(clouds(7, 11), 0.35) + 0.05)
    made["enamel"] = gray(0.94 + 0.04 * clouds(4, 12) - 0.5 * numpy.maximum(clouds(20, 13, 2) - 0.72, 0) - 0.12 * scratch)
    made["paint"] = gray(0.9 + 0.08 * clouds(5, 14) - 0.1 * scratch)
    crack = numpy.abs(clouds(9, 15, 3))
    made["glaze"] = gray(0.93 + 0.06 * clouds(3, 16) - 0.1 * numpy.exp(-crack * 60))
    vein = numpy.abs(clouds(3, 17, 5))
    made["swirl"] = gray(0.62 + 0.38 * numpy.exp(-vein * 9))
    made["wood"] = plain("pent_walnut", strength=0.9)
    made["card"] = gray(0.86 + 0.06 * clouds(3, 18) + 0.035 * numpy.sin(x * turn * 42) + 0.07 * noise)
    made["plaster"] = gray(0.8 + 0.14 * clouds(8, 19, 5) + 0.14 * noise)
    made["print"], made["paper"] = _draw_prints()
    for name, image in made.items():
        cloths.setdefault(name, image)


def _font(size: int, name: str = "") -> ImageFont.FreeTypeFont:
    found = sorted(p for p in (ROOT / "art/fonts").rglob("*.ttf") if name.lower() in p.name.lower())
    return ImageFont.truetype(str(found[0]), size) if found else ImageFont.load_default(size)


def _draw_prints() -> tuple[Image.Image, Image.Image]:
    big = 1024
    sheet = Image.new("RGB", (big, big), "#eee6d2")
    pen = ImageDraw.Draw(sheet)
    ink = "#1e1c1b"
    # A clock face.
    font = _font(66, "special")
    for i in range(60):
        a = math.tau * i / 60
        r0, r1 = (214, 236) if i % 5 == 0 else (226, 236)
        pen.line((256 + r0 * math.sin(a), 256 - r0 * math.cos(a), 256 + r1 * math.sin(a), 256 - r1 * math.cos(a)), ink, 8 if i % 5 == 0 else 4)
    for i in range(1, 13):
        a = math.tau * i / 12
        pen.text((256 + 172 * math.sin(a), 256 - 172 * math.cos(a)), str(i), ink, font, anchor="mm")
    pen.ellipse((226, 330, 286, 390), outline=ink, width=4)
    pen.line((256, 360, 256, 338), ink, 4)
    # A telephone dial: numbers seen through its holes.
    pen.rectangle((512, 0, 1023, 511), "#1a1919")
    pen.ellipse((522, 10, 1014, 502), "#26241f")
    for i in range(10):
        a = math.radians(62 - i * 30)
        cx, cy = 768 + 178 * math.sin(a), 256 - 178 * math.cos(a)
        pen.ellipse((cx - 41, cy - 41, cx + 41, cy + 41), "#d9d2bf")
        pen.text((cx, cy), str((i + 1) % 10), ink, _font(58), anchor="mm")
    pen.ellipse((768 - 96, 256 - 96, 768 + 96, 256 + 96), "#d9d2bf")
    pen.text((768, 256), "B3", ink, _font(70), anchor="mm")
    # A photograph of somebody, faded.
    shape = Image.new("L", (410, 512), 0)
    who = ImageDraw.Draw(shape)
    photo = Image.new("RGB", (410, 512), "#b8a88a")
    soft = Image.new("L", (410, 512), 0)
    ImageDraw.Draw(soft).ellipse((20, 0, 390, 470), fill=150)
    photo.paste(Image.new("RGB", (410, 512), "#d8cab0"), mask=soft.filter(ImageFilter.GaussianBlur(50)))
    layers = [("#4a3c30", "p", [(30, 512), (60, 390), (150, 345), (260, 345), (350, 390), (380, 512)]), ("#e4d8c2", "p", [(170, 350), (240, 350), (215, 440), (195, 440)]), ("#2e251e", "p", [(198, 385), (212, 385), (222, 470), (205, 500), (188, 470)]),
              ("#a8937a", "p", [(172, 290), (238, 290), (240, 360), (205, 385), (170, 360)]), ("#c4b096", "e", (140, 130, 270, 330)), ("#3a2e26", "e", (132, 100, 278, 215)), ("#c4b096", "e", (148, 165, 262, 326))]
    for color, how, where in layers:
        mask = Image.new("L", (410, 512), 0)
        (ImageDraw.Draw(mask).polygon if how == "p" else ImageDraw.Draw(mask).ellipse)(where, fill=255)
        photo.paste(Image.new("RGB", (410, 512), color), mask=mask.filter(ImageFilter.GaussianBlur(5)))
    marks = Image.new("L", (410, 512), 0)
    who = ImageDraw.Draw(marks)
    for ex in (180, 230):
        who.ellipse((ex - 11, 228, ex + 11, 240), fill=170)
        who.line((ex - 17, 212, ex + 16, 210), fill=130, width=6)
    who.line((205, 235, 200, 270, 212, 272), fill=70, width=6)
    who.line((186, 295, 226, 294), fill=140, width=6)
    photo.paste(Image.new("RGB", (410, 512), "#2e251e"), mask=marks.filter(ImageFilter.GaussianBlur(3)))
    sheet.paste(photo, (0, 512))
    # A tower in the snow, as the glass globe shows it.
    pen.rectangle((512, 512, 1023, 1023), "#9fb4c0")
    for i in range(256):
        shade = i / 256
        pen.line((512, 512 + i, 1023, 512 + i), (int(110 + 60 * shade), int(134 + 52 * shade), int(152 + 44 * shade)))
    pen.polygon([(728, 900), (728, 650), (744, 650), (744, 610), (756, 610), (756, 580), (780, 580), (780, 610), (792, 610), (792, 650), (808, 650), (808, 900)], "#2c3238")
    for row in range(14):
        for column in range(4):
            if (row * 5 + column * 3) % 4:
                pen.rectangle((735 + column * 18, 664 + row * 15, 743 + column * 18, 672 + row * 15), "#d9b86a" if (row + column) % 3 == 0 else "#56616a")
    pen.ellipse((470, 850, 1066, 1200), "#e6ecee")
    dots = random.Random(2)
    for _i in range(70):
        a, r = dots.random() * 6.3, dots.random() ** 0.5 * 235
        px, py, s = 768 + r * math.cos(a), 768 + r * math.sin(a), dots.randint(3, 6)
        pen.ellipse((px - s, py - s, px + s, py + s), "#f4f8f8")
    # Paper things.
    paper = Image.new("RGB", (big, big), "#e2d8bc")
    pen = ImageDraw.Draw(paper)
    hand = _font(40, "hand") if any("hand" in p.name.lower() for p in (ROOT / "art/fonts").rglob("*.ttf")) else _font(40)
    pen.rectangle((418, 22, 484, 96), "#8f3a30", "#f0e8d4", 5)
    for r in (34, 26):
        pen.ellipse((400 - r, 70 - r, 400 + r, 70 + r), outline="#4a4640", width=3)
    for i in range(3):
        pen.arc((170 - 8 * i, 118 + i * 34, 420 - 24 * i, 146 + i * 34), 190, 350, "#25356b", 4)
        pen.line((172, 138 + i * 34, 372 - i * 34, 138 + i * 34), "#25356b", 4)
    pen.rectangle((512, 0, 1023, 255), "#4f8a86") # A ticket stub.
    pen.rectangle((536, 22, 1000, 234), "#e8dfc6")
    pen.rectangle((548, 34, 988, 222), outline="#8a3a30", width=4)
    pen.text((768, 82), "ADMIT ONE", "#8a3a30", _font(64), anchor="mm")
    pen.text((768, 150), "BALCONY", "#25302e", _font(44), anchor="mm")
    pen.text((768, 198), "No. 00417", "#25302e", _font(32), anchor="mm")
    pen.rectangle((0, 256, 255, 511), "#d8c9a0") # Luggage stickers.
    pen.polygon([(20, 480), (90, 340), (130, 400), (180, 310), (238, 480)], "#3f5f6a")
    pen.ellipse((170, 280, 225, 335), "#c0693c")
    pen.rectangle((0, 470, 255, 511), "#8a3a30")
    pen.text((128, 491), "LAKE HOTEL", "#eee6d2", _font(32), anchor="mm")
    pen.rectangle((256, 256, 511, 511), "#7f9a94")
    pen.polygon([(290, 430), (480, 430), (455, 466), (315, 466)], "#22303a")
    for sx in (340, 380, 420):
        pen.rectangle((sx, 372, sx + 18, 430), "#a63a2c")
    pen.rectangle((256, 256, 511, 310), "#eee6d2")
    pen.text((384, 283), "BY SEA", "#22303a", _font(40), anchor="mm")
    pen.rectangle((512, 256, 1023, 511), "#ece4cf") # A parcel label.
    pen.rectangle((524, 268, 1011, 499), outline="#8a3a30", width=5)
    pen.text((768, 300), "LOST AND FOUND", "#8a3a30", _font(38), anchor="mm")
    for i in range(3):
        pen.line((552, 372 + i * 46, 980, 372 + i * 46), "#8a7a60", 2)
        pen.line((566, 362 + i * 46, 800 + i * 40, 358 + i * 46), "#25356b", 5)
    pen.rectangle((0, 512, 511, 1023), "#ece4d0") # A page in the typewriter.
    lines = random.Random(6)
    for i in range(7):
        at = 60
        while at < 430 - (i == 6) * 200:
            far = lines.randint(18, 70)
            pen.rectangle((at, 900 - (6 - i) * 34, at + far, 908 - (6 - i) * 34), "#4a4640")
            at += far + 14
    pen.rectangle((512, 512, 1023, 767), "#d9b86a") # A tuning dial.
    for i in range(41):
        pen.line((540 + i * 11.4, 660, 540 + i * 11.4, 700 if i % 5 else 720), "#3a2c18", 4)
    for i in range(6):
        pen.text((556 + i * 86, 610), str(55 + i * 21), "#3a2c18", _font(48), anchor="mm")
    pen.line((730, 540, 730, 740), "#8a2a20", 7)
    pen.rectangle((512, 768, 1023, 1023), "#e2d6b8") # A plain tag.
    pen.rectangle((530, 786, 1005, 1005), outline="#6a5a44", width=6)
    for i in range(3):
        pen.line((570, 850 + i * 50, 900 - i * 60, 846 + i * 50), "#25356b", 8)
    return sheet.resize((SIDE, SIDE), Image.LANCZOS), paper.resize((SIDE, SIDE), Image.LANCZOS)


# Together.

def _plainer(things: list, faces: int, drop: bool) -> list:
    """Copies for seen from across the aisle. Each part keeps triangles by its size, and with `drop` the smallest parts go."""
    sizes = [math.sqrt(sum(face.area for face in thing.data.polygons)) for thing in things]
    whole = sum(sizes)
    twins = []
    for thing, size in sorted(zip(things, sizes), key=lambda pair: -pair[1]):
        share = faces * size / whole
        if drop and share < 7 and len(twins) > 2:
            continue
        twin = thing.copy()
        twin.data = thing.data.copy()
        twin["open"] = 0
        bpy.context.scene.collection.objects.link(twin)
        weld = twin.modifiers.new("weld", "WELD")
        weld.merge_threshold = 0.0004
        kit.apply(twin)
        twins.append(thin(twin, max(8, round(share))))
    return twins


def _finish(name: str, far: int) -> list:
    things = [thing for thing in bpy.context.scene.objects if thing.type == "MESH" and thing.get("open")]
    for thing in things:
        thing.data.transform(TO_BLENDER)
        thing.data.shade_smooth()
        thing.data.set_sharp_from_angle(angle=math.radians(thing.get("smooth", 40)))
        flat = thing.modifiers.new("flat", "WEIGHTED_NORMAL")
        flat.keep_sharp = True
        kit.apply(thing)
        if thing.data.uv_layers:
            thing.data.uv_layers[0].name = "UVMap"
        while len(thing.data.uv_layers) > 1:
            thing.data.uv_layers.remove(thing.data.uv_layers[1])
    if name != "umbrella_open":
        kit._shade(things, 0.75)
    else:
        kit._shade(things, 0.3)
    twins = _plainer(things, far, name != "birdcage")
    for thing in things:
        thing["open"] = 0
    with bpy.context.temp_override(active_object=things[0], object=things[0], selected_editable_objects=things, selected_objects=things):
        if len(things) > 1:
            bpy.ops.object.join()
    whole = things[0]
    whole.name = whole.data.name = name
    whole.location = (0, 0, 0)
    points = [v.co for v in whole.data.vertices]
    low = min(p.z for p in points)
    if name != "umbrella_open" and abs(low) > 0.0005:
        whole.data.transform(kit.Matrix.Translation((0, 0, -low)))
    whole.data.calc_loop_triangles()
    most = 1500 if name in ("typewriter", "accordion", "trumpet", "doll", "bear", "umbrella_open") else 1000
    if len(whole.data.loop_triangles) > most:
        thin(whole, most)
        whole.data.calc_loop_triangles()
    full = len(whole.data.loop_triangles)
    with bpy.context.temp_override(active_object=twins[0], object=twins[0], selected_editable_objects=twins, selected_objects=twins):
        if len(twins) > 1:
            bpy.ops.object.join()
    twin = twins[0]
    twin.name = twin.data.name = name + "_far"
    twin.location = (0, 0, 0)
    if name != "umbrella_open" and abs(low) > 0.0005:
        twin.data.transform(kit.Matrix.Translation((0, 0, -low)))
    twin.data.calc_loop_triangles()
    span = [max(p[i] for p in points) - min(p[i] for p in points) for i in range(3)]
    print(f"{name}: {full} and {len(twin.data.loop_triangles)} triangles, {span[0]:.3f} wide {span[2]:.3f} high {span[1]:.3f} deep", flush=True)
    return [whole, twin]


def gain(cloth: str) -> float:
    """How much brighter to paint on a cloth, which is gray, so that the paint keeps its color."""
    if cloth in ("plain", "print", "paper") or cloth.startswith("own_"):
        return 1.0
    return 1 / float(((numpy.asarray(cloths[cloth]).astype(float) / 255) ** 2.2).mean())


def _write(things: list, names: list[str], path: Path) -> None:
    """Loose triangles for FreightMesh, which joins a whole shelf of things: see game/props/basement/freight/models.gd."""
    packed = []
    for thing in things:
        data = thing.data
        data.calc_loop_triangles()
        count = len(data.loop_triangles)
        loops, vertices, paints = (numpy.zeros(count * 3, int), numpy.zeros(count * 3, int), numpy.zeros(count, int))
        data.loop_triangles.foreach_get("loops", loops)
        data.loop_triangles.foreach_get("vertices", vertices)
        data.loop_triangles.foreach_get("material_index", paints)
        order = numpy.argsort(paints, kind="stable")
        turn = numpy.array([0, 2, 1]) # Godot's front faces go the other way around.
        loops, vertices = loops.reshape(-1, 3)[order][:, turn].ravel(), vertices.reshape(-1, 3)[order][:, turn].ravel()

        def read(where, prop: str, wide: int) -> numpy.ndarray:
            got = numpy.zeros(len(where) * wide, "float32")
            where.foreach_get(prop, got)
            return got.reshape(-1, wide)

        def rounded(values: numpy.ndarray, bits: int) -> bytes:
            return (numpy.round(values * 2 ** bits) / 2 ** bits + 0.0).astype("<f4").tobytes()
        at = read(data.vertices, "co", 3)[vertices]
        out = read(data.corner_normals, "vector", 3)[loops]
        lay = read(data.uv_layers[0].data, "uv", 2)[loops] if data.uv_layers else numpy.zeros((count * 3, 2), "float32")
        lay[:, 1] = 1 - lay[:, 1]
        shade = data.color_attributes.active_color
        dark = read(shade.data, "color", 4)[loops if shade.domain == "CORNER" else vertices][:, :1]
        body = rounded(at[:, [0, 2, 1]] * [1, 1, -1], 13) + rounded(out[:, [0, 2, 1]] * [1, 1, -1], 6) + rounded(lay, 9) + rounded(dark, 6)
        runs = []
        used, sizes = numpy.unique(paints, return_counts=True)
        for slot, size in zip(used, sizes):
            cloth, color, metal, rough = data.materials[slot].name.split("|")
            runs.append('[%d, "%s", %s, %s, %d, %.3f]' % (size * 3, color, metal, rough, names.index(cloth), gain(cloth)))
        packed.append('"%s": [%d, [%s], PackedByteArray("%s")]' % (thing.name, count * 3, ", ".join(runs), base64.b64encode(zlib.compress(body, 9)).decode()))
    path.write_text('[gd_resource type="Resource" script_class="FreightModels" format=4]\n\n[ext_resource type="Script" path="res://game/props/basement/freight/models.gd" id="1"]\n\n'
                    '[resource]\nscript = ExtResource("1")\nlayers = %d\nthings = {\n%s\n}\n' % (len(names), ",\n".join(packed)))


def credit(name: str) -> list[str]:
    """What the table of assets says of a model made by somebody else: its name, where it is, by whom and the licence."""
    where = SOURCES[name]
    about = next(m for m in {"bk": find_model.blender_kit, "ov": find_model.objaverse, "ph": find_model.poly_haven}[where[:2]]() if m["id"] == where)
    source = {"bk": "https://www.blenderkit.com/asset-gallery-detail/%s/", "ov": "https://sketchfab.com/3d-models/%s", "ph": "https://polyhaven.com/a/%s"}[where[:2]] % where[3:]
    return [about["name"], source, about["author"], "CC0"]


def record(path: str, rows: list[list[str]]) -> None:
    """Puts the lines of one folder into the table of assets, and leaves every other line as it is."""
    table = ROOT / "docs/assets.csv"
    lines = [line for line in table.read_text(encoding="utf-8").splitlines() if not line.startswith(path + ",")]
    text = io.StringIO()
    csv.writer(text, lineterminator="\n").writerows(rows)
    table.write_text("\n".join(lines) + "\n" + text.getvalue(), encoding="utf-8")


def main() -> None:
    only = next((a.split("=")[1].split(",") for a in sys.argv[1:] if a.startswith("--only=")), list(kinds))
    kit.start()
    done = []
    link = kit.mesh

    def opened(*args, **more):
        thing = link(*args, **more)
        thing["open"] = 1
        return thing
    kit.mesh = opened
    old_bring = globals()["bring"]

    def opened_bring(*args, **more):
        thing = old_bring(*args, **more)
        thing["open"] = 1
        return thing
    globals()["bring"] = opened_bring
    for name in only:
        kinds[name]()
        done += _finish(name, 700 if name in ("camera", "binoculars") else 420 if name in ("birdcage", "boot", "shoe", "roller_skate", "plant") else 220)
    _draw_cloths()
    folder = ROOT / ("art/models/" + NAME if len(only) == len(kinds) else "out/models/" + NAME)
    folder.mkdir(parents=True, exist_ok=True)
    names = ["plain"] + [name for name in cloths if name != "plain"]
    rows = -(-len(names) // 4)
    sheet = Image.new("RGB", (4 * SIDE, rows * SIDE), "white")
    for i, name in enumerate(names):
        sheet.paste(cloths[name], (i % 4 * SIDE, i // 4 * SIDE))
    sheet.save(folder / "cloths.webp", quality=88, method=6)
    settings = folder / "cloths.webp.import" # Each square becomes a layer of one texture.
    if not settings.exists():
        settings.write_text('[remap]\n\nimporter="2d_array_texture"\ntype="CompressedTexture2DArray"\n\n[params]\n\ncompress/mode=2\nmipmaps/generate=true\nslices/horizontal=4\nslices/vertical=1\n')
    settings.write_text(re.sub(r"slices/vertical=\d+", f"slices/vertical={rows}", settings.read_text()))
    _write(done, names, folder / "things.tres")
    print("cloths:", names, "KB:", sum(p.stat().st_size for p in folder.iterdir()) // 1024)
    if len(only) < len(kinds):
        return
    path = f"art/models/{NAME}/"
    rows = [[path, "Things in the lost and found, made by tools/assets/freight_finds.py", "Made for Skyrise", "Skyrise", "Own work"]]
    rows += [[path, *credit(name)] for name, where in SOURCES.items() if not where.startswith("art:")]
    record(path, rows)


if __name__ == "__main__":
    main()
