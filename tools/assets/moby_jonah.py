#!/usr/bin/env python3
"""Makes the automaton in the whale library: a mahogany cabinet with a small carved theater in it.

  tools/assets/moby_jonah.py [paint]     `paint` draws the textures again first

art/models/moby_jonah/ has the case as "moby_jonah" and everything that moves as a part of its own, which
game/props/moby/library_jonah.gd puts on the stage. The backdrop is cut from a painting by Ludolf Backhuysen
in the National Gallery of Art (CC0). Needs bpy, numpy, scipy and Pillow. Afterwards: tools/assets/compress.py
"""
import io as _io
import sys
import urllib.request
from pathlib import Path

import numpy as np
from PIL import Image, ImageEnhance
from scipy.ndimage import gaussian_filter

sys.path.insert(0, str(Path(__file__).resolve().parent))
from shape_kit import *
from moby_ship import fibers, mix, noise as grain, rgb # After shape_kit, which has another `noise`.

SHIPS = "https://api.nga.gov/iiif/fd08af53-328d-49b2-902e-e4636c6946ce/full/!2400,2400/0/default.jpg"
OUT = ROOT / "art/textures"
STAGE = Vector((0, 1.06, 0.02)) # As in the script.
GILT, BRASS, IVORY = ("#d9a441", 0.36, 0.5), ("#c79c4c", 0.32, 0.5), ("#e4dac0", 0.45, 0)
WOOD = "bowling_walnut" # Its grain runs along the picture's width.

# Paints for the small carved things, all in one picture so that each thing is drawn at once.
PAINTS = ["9c3424", "2c3f4e", "5e4a2c", "b98a63", "4a2f1e", "d9d0ba", "5d6167", "23211f",
          "6d5033", "e0cfa0", "3e5a48", "a8502c", "c8a24a", "7a8286", "4c6e70", "efe9dc"]


def table(path, what, source="Made for Skyrise", who="Skyrise", terms="Own work"):
    book = ROOT / "docs/assets.csv"
    lines = [line for line in book.read_text(encoding="utf-8").splitlines() if not line.startswith(path + ",")]
    text = io.StringIO()
    csv.writer(text, lineterminator="").writerow([path, what, source, who, terms])
    book.write_text("\n".join([*lines, text.getvalue()]) + "\n", encoding="utf-8")


def write(folder, picture, name="color"):
    (OUT / folder).mkdir(parents=True, exist_ok=True)
    Image.fromarray((np.clip(picture, 0, 1) * 255 + 0.5).astype(np.uint8)).save(OUT / folder / f"{name}.jpg", quality=88)


def textures():
    asked = urllib.request.Request(SHIPS, headers={"User-Agent": "Mozilla/5.0 asset-fetch"})
    ships = Image.open(_io.BytesIO(urllib.request.urlopen(asked, timeout=90).read())).convert("RGB")
    k = ships.width / 1400
    (OUT / "moby_jonah_sky").mkdir(exist_ok=True)
    ships = ImageEnhance.Color(ships).enhance(1.45)
    ships.crop([round(v * k) for v in (556, 24, 1394, 792)]).resize((768, 704), Image.LANCZOS).point(lambda v: round(255 * (v / 255) ** 0.72)).save(OUT / "moby_jonah_sky/color.jpg", quality=86)
    table("art/textures/moby_jonah_sky/color.jpg", "Ships in Distress off a Rocky Coast, 1667, the right half of it", "https://www.nga.gov/artworks/65898-ships-distress-rocky-coast", "Ludolf Backhuysen; National Gallery of Art", "CC0")
    # Sixteen paints, brushed on and rubbed.
    sheet = np.zeros((512, 512, 3))
    for i, color in enumerate(PAINTS):
        brush = fibers((128, 128), 300 + i, 6)
        rubbed = np.clip((grain((128, 128), 10, 400 + i) - 0.74) * 9, 0, 0.7)
        cell = mix(rgb(color) * (1 + brush * 0.09)[..., None], rgb("9a7f5c"), rubbed * 0.8)
        sheet[i // 4 * 128:i // 4 * 128 + 128, i % 4 * 128:i % 4 * 128 + 128] = cell
    write("moby_jonah_paints", sheet)
    # A wave from its foot to its crest, bottom to top, with the brush going up it.
    shape = (512, 512)
    y = 1 - np.mgrid[0:512, 0:512][0] / 512.0
    streak = fibers((512, 512), 21, 40).T * 0.5 + fibers((512, 512), 27, 70).T * 0.5
    deep, green, pale, foam = (rgb(c) for c in ("10262c", "1f4f52", "5c918a", "e9e8dc"))
    at = y + streak * 0.055 + (grain(shape, 40, 5) - 0.5) * 0.12
    wave = mix(mix(deep, green, np.clip(at / 0.5, 0, 1)), pale, np.clip((at - 0.5) / 0.3, 0, 1) ** 1.5)
    veins = np.clip(streak - 0.75, 0, 1) * np.clip((at - 0.25) * 2, 0, 1)
    wave = mix(wave, foam, np.clip(np.clip((at - 0.83) * 14, 0, 1) + veins * 0.7, 0, 1))
    wave = mix(wave, rgb("7c6446"), np.clip((grain(shape, 9, 77) - 0.8) * 12, 0, 0.8)) # Bare wood.
    write("moby_jonah_waves", wave)
    # The whale from its side, tail to the left.
    shape = (256, 512)
    y, x = np.mgrid[0:256, 0:512]
    x, y = x / 512, 1 - y / 256
    strokes = fibers(shape, 51, 14)
    skin = mix(rgb("30343a"), rgb("4d5356"), np.clip(0.4 + strokes * 0.22, 0, 1))
    skin = mix(skin, rgb("a8a79c"), np.clip((0.3 - y) * 3.2 + strokes * 0.12, 0, 0.75) * (x < 0.72))
    scars = np.clip(gaussian_filter(np.random.default_rng(8).standard_normal(shape), (0.8, 9)) * 9 - 1.9, 0, 0.7) * (x > 0.6)
    bare = np.clip((grain(shape, 11, 63) - 0.74) * 10, 0, 0.8) + np.clip((y - 0.86) * 5 + strokes * 0.2, 0, 0.45)
    skin = mix(mix(skin, rgb("c9c4b4"), scars), rgb("86684a"), np.clip(bare, 0, 0.8))
    write("moby_jonah_whale", skin)
    for name in ("paints", "waves", "whale"):
        table(f"art/textures/moby_jonah_{name}/", f"Painted wood of the whale library's automaton ({name}), painted by tools/assets/moby_jonah.py")


# Surfaces

def wooden(thing, axis=0, color="#ffffff", rough=0.32):
    """French-polished mahogany with its grain along x or y."""
    for one in thing if isinstance(thing, list) else [thing]:
        paint(one, color, rough, texture=WOOD)
        data, start_at = one.data, (random.random(), random.random())
        for face in data.polygons:
            way = max(range(3), key=lambda i: abs(face.normal[i]))
            for corner in face.loop_indices:
                p = data.vertices[data.loops[corner].vertex_index].co
                other = [p[i] for i in range(3) if i != way and i != axis]
                data.uv_layers[0].data[corner].uv = (p[axis] / 0.9 + start_at[0], (other[0] if other else p[(axis + 1) % 3]) / 0.9 + start_at[1])
    return thing


def flat(thing, look): paint(thing, look[0], look[1], look[2]); return thing


def dab(thing, number):
    """One of the sixteen paints."""
    for one in thing if isinstance(thing, list) else [thing]:
        paint(one, "#ffffff", 0.6, texture="moby_jonah_paints")
        data = one.data
        low = [min(v.co[i] for v in data.vertices) for i in range(3)]
        size = max(max(v.co[i] for v in data.vertices) - low[i] for i in range(3)) + 1e-6
        for face in data.polygons:
            way = max(range(3), key=lambda i: abs(face.normal[i]))
            for corner in face.loop_indices:
                p = data.vertices[data.loops[corner].vertex_index].co
                a, b = [(p[i] - low[i]) / size for i in range(3) if i != way]
                data.uv_layers[0].data[corner].uv = ((number % 4 + 0.06 + a * 0.88) / 4, 1 - (number // 4 + 0.06 + b * 0.88) / 4)
    return thing


def laid(thing, folder, place_on, rough=0.5):
    """Uses a picture with its place from each point."""
    paint(thing, "#ffffff", rough, texture=folder)
    data = thing.data
    for corner in data.loops:
        data.uv_layers[0].data[corner.index].uv = place_on(data.vertices[corner.vertex_index].co)
    return thing


def part(things, origin):
    things[0]["origin"] = list(origin)
    return things


def nested(x0, y0, x1, y1, z, steps):
    points, faces = [], []
    for inset, out in steps:
        points += [(x0 + inset, y0 + inset, z + out), (x1 - inset, y0 + inset, z + out), (x1 - inset, y1 - inset, z + out), (x0 + inset, y1 - inset, z + out)]
    for i in range(len(steps) - 1):
        faces += [(i * 4 + k, i * 4 + (k + 1) % 4, i * 4 + 4 + (k + 1) % 4, i * 4 + 4 + k) for k in range(4)]
    return mesh(points, faces + [tuple(range(len(points) - 4, len(points)))], "panel", 25)


def molding(wide, deep, y, profile, front=0.0):
    """A band around the front and sides of the case. `profile` is [out, up] from its foot."""
    points, faces = [], []
    for out, up in profile:
        x, z = wide / 2 + out, deep / 2 + out
        points += [(-x, y + up, -deep / 2), (-x, y + up, z), (x, y + up, z), (x, y + up, -deep / 2)]
    for i in range(len(profile) - 1):
        faces += [(i * 4 + k, i * 4 + k + 1, i * 4 + 5 + k, i * 4 + 4 + k) for k in range(3)]
    top = (len(profile) - 1) * 4
    faces += [(0, 3, 2, 1), (top, top + 1, top + 2, top + 3)]
    return mesh(points, faces, "molding", 28)


def letters(text, high, at, look, wide=None, font="serif_bold", thick=0.0016):
    curve = bpy.data.curves.new("letters", "FONT")
    curve.body, curve.size, curve.extrude, curve.resolution_u = text, 1.0, thick / 2 / high, 1
    curve.font = bpy.data.fonts.load(str(ROOT / f"art/fonts/{font}.ttf"))
    curve.align_x, curve.space_character = "CENTER", 1.06
    thing = bpy.data.objects.new("letters", curve)
    bpy.context.scene.collection.objects.link(thing)
    bpy.context.view_layer.update()
    data = bpy.data.meshes.new_from_object(thing.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(thing)
    edit = bmesh.new() # Nobody sees their backs.
    edit.from_mesh(data)
    bmesh.ops.delete(edit, geom=[face for face in edit.faces if face.normal.z < -0.5], context="FACES")
    edit.to_mesh(data)
    edit.free()
    made = bpy.data.objects.new("letters", data)
    bpy.context.scene.collection.objects.link(made)
    made["smooth"] = 20
    size = high / 0.7
    if wide:
        span = (max(v.co.x for v in data.vertices) - min(v.co.x for v in data.vertices)) * size
        size *= min(1, wide / span)
    return flat(place(made, at, scale=size), look)


# The cabinet

def twisted(x, z, low, high, radius):
    """A barley-sugar column between turned blocks."""
    points, faces, sides, rows = [], [], 12, 54
    for r in range(rows + 1):
        t = r / rows
        swell = radius * (0.74 + 0.26 * min(1, 9 * t, 9 * (1 - t)))
        for k in range(sides):
            a = math.tau * k / sides
            ridge = 1 + 0.2 * math.cos(2 * (a - t * math.tau * 2.4)) # Two strands wound round each other.
            points.append((x + math.cos(-a) * swell * ridge, low + (high - low) * t, z + math.sin(-a) * swell * ridge))
    for r in range(rows):
        faces += [(r * sides + k, r * sides + (k + 1) % sides, (r + 1) * sides + (k + 1) % sides, (r + 1) * sides + k) for k in range(sides)]
    return mesh(points, faces, "twist", 80)


def column(x, z, low, high, r=0.024):
    parts = [wooden(twisted(x, z, low + 0.085, high - 0.085, r), 1, "#e8cfc0")]
    parts.append(wooden(box([r * 2.7, 0.03, r * 2.7], [x, low, z], 0.003, 1), 0))
    parts.append(wooden(box([r * 2.7, 0.03, r * 2.7], [x, high - 0.03, z], 0.003, 1), 0))
    foot = [[0, 0], [r * 1.25, 0], [r * 1.35, 0.008], [r * 1.2, 0.017], [r * 0.85, 0.022], [r * 0.95, 0.031], [r * 1.1, 0.036], [r * 0.95, 0.043], [r * 0.75, 0.056]]
    parts.append(flat(lathe(foot, [x, low + 0.03, z], 16), GILT))
    parts.append(flat(lathe([[a, 0.056 - b] for a, b in foot[::-1]], [x, high - 0.086, z], 16), GILT))
    return parts


def swan(side):
    """Half of a broken pediment: a molding that rises, curls over and ends in a rosette."""
    line = []
    for i in range(19):
        t = i / 18
        line.append((0.43 - 0.31 * t, 1.875 + 0.15 * (t * t * (3 - 2 * t))))
    end = Vector((0.108, 2.0))
    for i in range(1, 9):
        a = math.radians(74 + i * 24)
        line.append((end.x + math.cos(a) * 0.026, end.y + 0.0 + math.sin(a) * 0.026))
    profile = [[-0.013, 0.0], [-0.013, 0.026], [-0.004, 0.034], [0.004, 0.03], [0.008, 0.044], [0.017, 0.05], [0.017, 0.0]] # Across, then out.
    points, faces, n = [], [], len(profile)
    for i, (x, y) in enumerate(line):
        a, b = line[max(0, i - 1)], line[min(len(line) - 1, i + 1)]
        way = Vector((b[0] - a[0], b[1] - a[1])).normalized()
        across = Vector((way.y, -way.x)) if way.x < 0 else Vector((way.y, -way.x))
        points += [(side * (x + across.x * u), y + across.y * u, 0.2 + v) for u, v in profile]
    for i in range(len(line) - 1):
        faces += [(i * n + k, i * n + (k + 1) % n, (i + 1) * n + (k + 1) % n, (i + 1) * n + k) for k in range(n)]
    faces += [tuple(range(n)), tuple(range((len(line) - 1) * n, len(line) * n))]
    thing = mesh(points, faces, "swan", 35)
    from shape_kit import _outward
    _outward(thing)
    back = [(side * x, y) for x, y in line[:19]] + [(side * 0.12, 1.86), (side * 0.43, 1.86)]
    board = slab(back if side < 0 else back[::-1], 0.03, [0, 0, 0.2], 0)
    _outward(board)
    rose = [lathe([[0, 0], [0.027, 0], [0.03, 0.006], [0.02, 0.012], [0.012, 0.01], [0.008, 0.02], [0, 0.023]], [side * end.x, end.y, 0.235], 16, [90, 0, 0])]
    for k in range(8):
        a = math.tau * k / 8
        rose.append(cushion([0.012, 0.017, 0.007], [side * end.x + math.cos(a) * 0.018, end.y + math.sin(a) * 0.018 - 0.0085, 0.243], 0.9, [0, 0, 0], 1))
    return [wooden(thing, 0), wooden(board, 0, "#c9a898"), *flat(rose, GILT)]


def cabinet():
    a = [wooden(molding(0.86, 0.5, 0, [[0.02, 0], [0.02, 0.07], [0.014, 0.08], [0.004, 0.086], [0.0, 0.098], [-0.02, 0.104]]), 0)]
    a.append(wooden(box([0.8, 0.75, 0.45], [0, 0.1, 0], 0.003, 1), 1))
    for x in (-0.36, 0.36): # Corner posts with reeds.
        a.append(wooden(box([0.09, 0.735, 0.03], [x, 0.104, 0.225], 0.003, 1), 1))
        for k in (-0.022, 0, 0.022):
            a.append(wooden(tube([[x + k, 0.15, 0.24], [x + k, 0.79, 0.24]], 0.0085, 8, steps=1), 1, "#e8cfc0"))
        a += [flat(box([0.082, 0.014, 0.036], [x, y, 0.227], 0.004, 1), GILT) for y in (0.128, 0.796)]
    for y, h in ((0.104, 0.07), (0.765, 0.074)):
        a.append(wooden(box([0.635, h, 0.018], [0, y, 0.228], 0.003, 1), 0))
    steps = [[0, 0.01], [0.004, 0.018], [0.012, 0.02], [0.018, 0.012], [0.024, 0.004], [0.034, 0.002], [0.035, 0.002], [0.08, 0.014], [0.081, 0.0155]]
    a.append(wooden(nested(-0.317, 0.173, 0.317, 0.766, 0.222, steps), 1, "#ffe6d8"))
    ring = [[-0.317 + 0.02, 0.173 + 0.02], [0.317 - 0.02, 0.173 + 0.02], [0.317 - 0.02, 0.766 - 0.02], [-0.317 + 0.02, 0.766 - 0.02]]
    a.append(flat(tube([[x, y, 0.2355] for x, y in ring], 0.0032, 6, True, 1), GILT))
    a.append(relief([0, 0.475, 0.241]))
    for sx in (-1, 1): # Raised panels on its sides.
        side = nested(-0.19, 0.17, 0.19, 0.78, 0.4, steps)
        a.append(wooden(place(side, [0, 0, 0], [0, 90 * sx, 0]), 1))
    # The table the theater stands on
    a.append(wooden(molding(0.8, 0.46, 0.838, [[0.0, 0], [0.008, 0.008], [0.02, 0.018], [0.03, 0.022], [0.034, 0.034], [0.034, 0.078], [0.03, 0.086], [0.02, 0.09], [0.016, 0.102], [0.0, 0.108]]), 0))
    a += flat([box([0.4, 0.05, 0.004], [0, 0.862, 0.2645], 0.0015, 1)], ("#efe6cf", 0.3, 0)) # White enamel
    a += flat([tube([[x, y, 0.2668] for x, y in ((-0.2, 0.862), (0.2, 0.862), (0.2, 0.912), (-0.2, 0.912))], 0.0025, 6, True, 1)], GILT)
    # The slot
    a += flat([box([0.085, 0.052, 0.006], [0.3, 0.861, 0.266], 0.002, 1), cylinder(0.017, 0.012, [0.3, 0.892, 0.268], 0.003, 18, [90, 0, 0])], BRASS)
    a += flat([box([0.0035, 0.024, 0.002], [0.3, 0.88, 0.2795], 0)], ("#0c0a08", 0.9, 0))
    a.append(letters("ONE PENNY", 0.0075, [0.3, 0.866, 0.2695], ("#2a1c0c", 0.8, 0), thick=0))
    for x, y in ((0.2635, 0.8665), (0.3365, 0.8665), (0.2635, 0.9075), (0.3365, 0.9075), (-0.193, 0.887), (0.193, 0.887)):
        a.append(flat(lathe([[0, 0], [0.003, 0], [0.002, 0.0016], [0, 0.002]], [x, y, 0.269 if abs(x) > 0.2 else 0.2665], 7, [90, 0, 0]), GILT))
    # The theater's walls. The front is open, for a pane of glass.
    low, high = 0.945, 1.7
    for sx in (-1, 1):
        a.append(wooden(box([0.03, high - low, 0.4], [sx * 0.385, low, -0.025], 0.002, 1), 1))
        side = nested(-0.15, low + 0.05, 0.13, high - 0.05, 0.3965, steps)
        a.append(wooden(place(side, [0, 0, -0.02], [0, 90 * sx, 0]), 1))
        a.append(wooden(box([0.05, high - low, 0.03], [sx * 0.36, low, 0.19], 0.002, 1), 1))
        a.append(flat(tube([[sx * 0.334, low, 0.2055], [sx * 0.334, high, 0.2055]], 0.004, 8, steps=1), GILT))
        a.append(flat(box([0.002, high - low, 0.37], [sx * 0.369, low, -0.015], 0), ("#1b2326", 0.9, 0)))
        a += column(sx * 0.4, 0.232, low, high)
    a.append(wooden(box([0.8, high - low, 0.02], [0, low, -0.22], 0.002, 1), 1))
    a.append(flat(box([0.76, 0.004, 0.4], [0, low, -0.02], 0), ("#10191b", 0.9, 0)))
    a.append(flat(box([0.76, 0.004, 0.4], [0, high - 0.004, -0.02], 0), ("#10191b", 0.9, 0)))
    sky = mesh([(-0.37, 0.97, -0.2), (0.37, 0.97, -0.2), (0.37, 1.7, -0.2), (-0.37, 1.7, -0.2)], [(0, 1, 2, 3)], "sky")
    sky["picture"] = 1
    a.append(laid(sky, "moby_jonah_sky", lambda p: ((p.x + 0.37) / 0.74, (p.y - 0.97) / 0.73), 0.85))
    # An arch over the stage, red with a gilt edge, and the feet of the lamps along the front
    arc = [[-0.335 + 0.67 * i / 24, 1.6 + 0.062 * math.sin(math.pi * i / 24) ** 0.6 - 0.012 * abs(math.sin(math.pi * i / 24 * 6))] for i in range(25)]
    a.append(dab(slab(arc + [[0.335, 1.7], [-0.335, 1.7]], 0.01, [0, 0, 0.185], 0.001, steps=1), 0))
    a.append(flat(tube([[x, y, 0.191] for x, y in arc], 0.0042, 7, steps=1), GILT))
    for x in (-0.2, 0, 0.2):
        shell = lathe([[0.003, 0], [0.02, 0.004], [0.032, 0.016], [0.034, 0.03], [0.031, 0.03], [0.029, 0.018], [0.018, 0.008], [0.0, 0.006]], [0, 0, 0], 20)
        for v in shell.data.vertices: # Half of a fluted cup, open to the stage.
            v.co.z = max(v.co.z, -0.004)
            v.co *= 1 + 0.04 * math.cos(14 * math.atan2(v.co.x, v.co.z))
        a.append(flat(place(shell, [x, 0.95, 0.165], [18, 0, 0]), BRASS))
        a.append(flat(cushion([0.009, 0.02, 0.009], [x, 0.958, 0.158], 0.95, cuts=2), ("#ffcf87", 0.6, 0)))
        a[-1].data.materials.clear()
        paint(a[-1], "#ffb45e", 0.6, 0, 3.0)
    # The entablature and what stands on it
    a.append(wooden(molding(0.86, 0.49, 1.7, [[-0.006, 0], [0.0, 0.004], [0.0, 0.012], [-0.012, 0.016], [-0.012, 0.106], [0.0, 0.114], [0.012, 0.126], [0.03, 0.136], [0.034, 0.142], [0.034, 0.16], [0.028, 0.166], [0, 0.17]]), 0))
    a.append(letters("JONAH HISTORICALLY REGARDED", 0.04, [0, 1.746, 0.234], ("#dcae52", 0.4, 0.35), 0.74))
    for k in range(29): # Dentils
        a.append(wooden(box([0.013, 0.012, 0.012], [-0.406 + k * 0.029, 1.812, 0.241], 0, 1), 0))
    for side in (-1, 1): a += swan(side)
    a.append(wooden(box([0.09, 0.075, 0.06], [0, 1.866, 0.2], 0.003, 1), 0))
    a.append(wooden(box([0.104, 0.012, 0.074], [0, 1.94, 0.2], 0.003, 1), 0))
    a.append(flat(lathe([[0, 0], [0.026, 0], [0.027, 0.008], [0.012, 0.016], [0.009, 0.026], [0.02, 0.036], [0.036, 0.056], [0.037, 0.07], [0.026, 0.084], [0.013, 0.09], [0.017, 0.096], [0.012, 0.104], [0.006, 0.122], [0.008, 0.13], [0.004, 0.142], [0, 0.15]], [0, 1.952, 0.2], 22), GILT))
    # Two carved wings of cloud and one of rock, to hide the edges
    for sx, z, y in ((-1, -0.08, 1.585), (1, -0.12, 1.6)):
        a += cloud(sx * 0.295, y, z, sx)
    # Where the crank goes in
    a.append(flat(lathe([[0, 0], [0.034, 0], [0.034, 0.004], [0.026, 0.008], [0.014, 0.01], [0.013, 0.02], [0, 0.02]], [0.4, 0.75, 0.06], 24, [0, 0, -90]), BRASS))
    return a


def cloud(x, y, z, side):
    """A board of carved cloud, from the side of the stage toward its middle."""
    lumps = [(0.0, 0.0, 0.07), (0.055, 0.02, 0.05), (0.05, -0.03, 0.045), (0.11, -0.002, 0.034), (0.02, 0.05, 0.045), (0.148, -0.014, 0.02), (0.085, -0.03, 0.028), (0.18, -0.018, 0.012)]
    parts = []
    for i, (u, v, r) in enumerate(lumps):
        round_top = [[r * math.sin(math.radians(k)), r * 0.42 * math.cos(math.radians(k))] for k in range(90, -1, -15)]
        puff = lathe(round_top, [x - side * u, y + v, z + i * 0.002], 20, [90, 0, 0])
        parts.append(dab(place(puff, [0, 0, 0]), 13 if v > 0 else 6))
    return parts


def relief(at):
    """A whale carved on the door."""
    parts = whale_body(0.46, True) + [place(one, [-0.2, 0, 0], [70, 0, 25]) for one in [place(q, [0.2, 0, 0]) for q in whale_tail(0.46)]] + [place(one, [0.08, -0.02, 0], [0, 0, -16]) for one in [place(q, [-0.08, 0.02, 0]) for q in whale_jaw(0.46, False)]]
    with_all = []
    for one in parts:
        place(one, at, [0, 0, 6], [1, 1, 0.22])
        with_all.append(flat(one, GILT))
    bpy.ops.object.select_all(action="DESELECT")
    with bpy.context.temp_override(active_object=with_all[0], object=with_all[0], selected_editable_objects=with_all, selected_objects=with_all):
        bpy.ops.object.join()
    return with_all[0]


# The whale. Its middle is at the origin and its nose toward +x.

BODY = [[-0.47, 0.004, 0.017, 0.011], [-0.42, 0.003, 0.024, 0.015], [-0.36, 0.003, 0.037, 0.024], [-0.29, 0.006, 0.054, 0.04], [-0.2, 0.01, 0.075, 0.062], [-0.1, 0.013, 0.092, 0.08], [0.0, 0.014, 0.103, 0.091],
        [0.1, 0.014, 0.108, 0.096], [0.17, 0.018, 0.105, 0.092, 2.2], [0.22, 0.03, 0.095, 0.085, 2.5], [0.29, 0.038, 0.089, 0.079, 2.9], [0.37, 0.043, 0.087, 0.074, 3.2], [0.44, 0.046, 0.085, 0.067, 3.4], [0.48, 0.047, 0.078, 0.057, 3.2], [0.497, 0.047, 0.062, 0.042, 3.0], [0.502, 0.047, 0.035, 0.022, 2.6]]


def ring(x, middle, high, wide, power=2.0, n=28):
    points = []
    for k in range(n):
        a = math.tau * k / n
        up, out = math.cos(a), math.sin(a)
        points.append([x, middle + math.copysign(abs(up) ** (2 / power), up) * high, math.copysign(abs(out) ** (2 / power), out) * wide])
    return points


def between(rows, steps):
    """More rings, so that the skin can be carved."""
    full = [r + [2.0] * (5 - len(r)) for r in rows]
    return [[a + (b - a) * s / steps for a, b in zip(p, q)] for p, q in zip(full, full[1:]) for s in range(steps)] + [full[-1]]


def skin(thing, L): return laid(thing, "moby_jonah_whale", lambda p: ((p.x / L + 0.55) / 1.1, (p.y / L + 0.13) / 0.29), 0.42)


def whale_body(L, plain=False):
    body = loft([ring(*r) for r in between(BODY, 1 if plain else 3)], smooth=60)

    def carve(x, y, z):
        if not plain:
            behind = max(0.0, min(1.0, (0.16 - x) / 0.1)) # Wrinkled skin behind the head.
            y += 0.0022 * behind * math.sin(x * 130 + math.sin(z * 40) * 1.4) * (1 if y > 0 else 0.4)
            z *= 1 + 0.02 * behind * math.sin(x * 105 + y * 60)
        if y > 0.05: # The hump, and knuckles down to the tail.
            y += 0.02 * math.exp(-((x + 0.16) / 0.035) ** 2) + 0.008 * math.exp(-((x + 0.245) / 0.02) ** 2)
        if y > 0.02: y += 0.006 * math.exp(-((x + 0.305) / 0.018) ** 2) + 0.004 * math.exp(-((x + 0.355) / 0.015) ** 2)
        return [x * L, y * L, z * L]
    bend(body, carve)
    parts = [skin(body, L)]
    for side in (-1, 1): # Fins
        rows = [[0.0, 0.0, 0.013, 0.03], [0.05, -0.004, 0.012, 0.036], [0.1, -0.012, 0.008, 0.031], [0.135, -0.02, 0.003, 0.012]]
        fin = loft([[[p[1] * 1.0 - r[0] * 0.5, p[0] * 0.0 + r[1] + p[2] * 0.0 + (math.cos(math.tau * k / 12) * r[2]), side * r[0] + 0 * side] for k, p in enumerate([[0, math.sin(math.tau * k / 12) * r[3], 0] for k in range(12)])] for r in rows], smooth=60)
        place(fin, [0.115 * L, -0.055 * L, side * 0.085 * L], [-28 * side, 0, 0], L)
        parts.append(skin(fin, L))
        if not plain: # An eye in a carved lid.
            at = [0.165 * L, -0.028 * L, side * 0.0905 * L]
            parts.append(dab(lathe([[0, 0], [0.0135 * L, 0], [0.013 * L, 0.003 * L], [0.0085 * L, 0.004 * L], [0.008 * L, 0.001 * L], [0, 0.001 * L]], at, 14, [90 * side, 0, 0]), 7))
            parts.append(dab(lathe([[0, 0], [0.008 * L, 0], [0.006 * L, 0.0035 * L], [0, 0.005 * L]], at, 12, [90 * side, 0, 0]), 9))
            parts.append(dab(lathe([[0, 0], [0.0045 * L, 0.004 * L], [0, 0.0062 * L]], at, 10, [90 * side, 0, 0]), 7))
    if not plain:
        roof = loft([ring(x, -0.046 + rise, 0.004, w, 2.4, 12) for x, w, rise in ((0.2, 0.05, -0.012), (0.3, 0.036, 0.0), (0.4, 0.026, 0.005), (0.455, 0.016, 0.008))])
        parts.append(dab(place(roof, scale=L), 11))
        parts.append(dab(box([0.03 * L, 0.004 * L, 0.006 * L], [0.462 * L, 0.123 * L, 0.02 * L], 0.001, 1, [0, 20, -10]), 7))
    return parts


HINGE = (0.17, -0.05) # Of the jaw, from the whale's middle, for a whale 1 m long.
STOCK = (-0.45, 0.004)


def whale_jaw(L, teeth=True):
    rows = [[0.13, -0.052, 0.022, 0.056, 2.4], [0.18, -0.062, 0.022, 0.05, 2.4], [0.24, -0.068, 0.016, 0.034, 2.6], [0.32, -0.067, 0.013, 0.023, 2.8], [0.4, -0.064, 0.012, 0.018, 2.8], [0.445, -0.061, 0.011, 0.018, 2.6], [0.462, -0.059, 0.006, 0.01]]
    parts = [skin(place(loft([ring(*r, n=16) for r in between(rows, 2)]), scale=L), L)]
    if teeth:
        gum = loft([ring(x, y, 0.0035, w, 2.4, 10) for x, y, w in ((0.19, -0.041, 0.03), (0.26, -0.052, 0.022), (0.36, -0.053, 0.016), (0.448, -0.0505, 0.0135))])
        parts.append(dab(place(gum, scale=L), 11))
        for k in range(11):
            for side in (-1, 1):
                x = 0.23 + k * 0.0215
                tooth = lathe([[0, 0], [0.0052, 0], [0.0045, 0.009], [0.0022, 0.017], [0, 0.02]], sides=7)
                parts.append(dab(place(tooth, [x * L, -0.0515 * L, side * (0.0215 - k * 0.0009) * L], [8 * side, 0, 12], L), 15))
    return parts


def whale_tail(L):
    half = [[0.03, 0.008], [0.0, 0.018], [-0.022, 0.05], [-0.05, 0.095], [-0.078, 0.128], [-0.096, 0.146], [-0.1, 0.143], [-0.094, 0.11], [-0.086, 0.07], [-0.08, 0.035], [-0.07, 0.008]]
    outline = [[x, -z] for x, z in half] + [[x, z] for x, z in half[::-1]] # Seen from above.
    tail = finer(slab(outline, 0.013, round=0.004, steps=1), 1)

    def lay(x, y, z): # Onto its side, thin at the edges and drooping at the tips.
        thin_out = 1 - 0.55 * min(1, abs(y) / 0.14)
        return [x - 0.43, 0.004 + z * thin_out + 0.03 * (abs(y) / 0.14) ** 2 * 0.8 * (1 if x < 0 else 0), -y]
    bend(tail, lay)
    tail["smooth"] = 60
    stock = loft([ring(*r, n=16) for r in ([-0.485, 0.004, 0.009, 0.009], [-0.46, 0.004, 0.0165, 0.012], [-0.44, 0.003, 0.02, 0.013])])
    return [skin(place(one, scale=L), L) for one in (tail, stock)]


# The sea

def wave(z, crest, seed, peaks, depth=0.05, low=0.945):
    """One carved row. It rises from the front, curls over at its crests and drops behind."""
    wide, columns = 0.735, 100
    start_at = random.Random(seed).random()
    outline = [(0.62, 0.0), (0.56, 0.25), (0.4, 0.48), (0.22, 0.68), (0.12, 0.84), (0.2, 0.94), (0.42, 0.955), (0.44, 0.99), (0.2, 1.035), (-0.1, 0.98), (-0.4, 0.7), (-0.55, 0.0)]
    levels = [0.02, 0.2, 0.4, 0.6, 0.7, 0.75, 0.82, 0.9, 0.95, 0.88, 0.55, 0.1]
    n, points, faces = len(outline), [], []
    for i in range(columns + 1):
        u = i / columns
        at = u * peaks + start_at
        size = 0.72 + 0.28 * math.sin(math.floor(at + 0.5) * 2.3 + seed)
        swell = (0.5 + 0.5 * math.cos(math.tau * at)) ** 1.5 # Broad hollows between narrower crests.
        rise = swell * size
        ripple = 0.0022 * math.sin(at * 23 + seed) + 0.0014 * math.sin(at * 41)
        top = crest - 0.058 * (1 - rise)
        for k, (out, up) in enumerate(outline):
            run = 0.05 * swell * size * up ** 4 + (0.016 * swell if k in (6, 7) else 0) # Crests run on ahead of their feet.
            chisel = 0.0012 * math.sin(i * 2.1 + k * 1.3) if 0 < k < 5 else 0
            points.append(((u - 0.5) * wide + run, low + (top - low) * up + ripple * up - (0.018 * swell if k == 6 else 0), z + depth * out * (1 if up < 0.6 else 0.45 + 0.75 * swell) + chisel))
    for i in range(columns):
        faces += [(i * n + k + 1, i * n + k, (i + 1) * n + k, (i + 1) * n + k + 1) for k in range(n - 1)]
    row = mesh(points, faces, "wave", 60)
    paint(row, "#ffffff", 0.45, texture="moby_jonah_waves")
    for corner in row.data.loops:
        k, i = corner.vertex_index % n, corner.vertex_index // n
        hollow = 0.5 + 0.5 * math.cos(math.tau * (i / columns * peaks + start_at))
        row.data.uv_layers[0].data[corner.index].uv = (i / columns * 1.5 + seed * 0.37, levels[k] * (0.86 + 0.14 * hollow))
    return [row]


# People, about 0.1 m tall

def figure(coat, tall=0.1, arms="up", hat=None, seated=False, beard=True, hair=4):
    parts, n = [], 14
    rows = [(0, 0.17, 0.14), (0.04, 0.185, 0.15), (0.2, 0.16, 0.125), (0.4, 0.13, 0.1), (0.52, 0.125, 0.09), (0.62, 0.135, 0.09), (0.7, 0.12, 0.08), (0.745, 0.06, 0.055)]
    if seated: rows = [(0.18, 0.17, 0.16), (0.24, 0.175, 0.17), (0.36, 0.14, 0.12), (0.5, 0.125, 0.09), (0.62, 0.135, 0.09), (0.7, 0.12, 0.08), (0.745, 0.06, 0.055)]
    robe = []
    for y, w, d in rows:
        fold = 0.09 * max(0, 1 - y / 0.55)
        robe.append([[math.sin(math.tau * k / n) * w * (1 + fold * (-1) ** k), y, math.cos(math.tau * k / n) * d * (1 + fold * (-1) ** k)] for k in range(n)])
    parts.append(dab(loft(robe, smooth=50), coat))
    if seated: # Knees, and legs down to the ground
        for s in (-1, 1): parts.append(dab(tube([[s * 0.07, 0.24, 0.02], [s * 0.08, 0.26, 0.2], [s * 0.08, 0.02, 0.22]], [0.07, 0.06, 0.045], 7, steps=2), coat))
    parts.append(dab(tube([[-0.13, 0.46, 0.0], [0, 0.45, 0.1], [0.13, 0.46, 0.0], [0, 0.455, -0.095]], 0.013, 5, True, 2), 9))
    parts.append(dab(lathe([[0, 0.7], [0.045, 0.71], [0.045, 0.76], [0.07, 0.79], [0.082, 0.84], [0.08, 0.89], [0.062, 0.93], [0, 0.955]], sides=12), 3))
    parts.append(dab(box([0.02, 0.04, 0.03], [0, 0.82, 0.082], 0.006, 1), 3)) # Nose
    for s in (-1, 1): parts.append(dab(box([0.014, 0.012, 0.01], [s * 0.032, 0.858, 0.072], 0), 7))
    if beard: parts.append(dab(place(lathe([[0, -0.11], [0.025, -0.08], [0.06, -0.02], [0.07, 0.03], [0.05, 0.05], [0, 0.05]], sides=10), [0, 0.795, 0.035], [-14, 0, 0], [0.95, 1, 0.75]), hair))
    parts.append(dab(place(lathe([[0.0, -0.06], [0.075, -0.05], [0.09, 0.0], [0.082, 0.05], [0.05, 0.08], [0, 0.09]], sides=12), [0, 0.885, -0.016]), hair))
    if hat is not None:
        parts.append(dab(lathe([[0, 0], [0.15, 0], [0.15, 0.014], [0.085, 0.02], [0.08, 0.1], [0.065, 0.11], [0, 0.112]], [0, 0.915, -0.005], 14), hat))
    ways = {"up": [[0.13, 0.67, 0.0], [0.23, 0.76, 0.05], [0.24, 0.97, 0.06]], "front": [[0.13, 0.66, 0.0], [0.17, 0.5, 0.07], [0.07, 0.5, 0.22]], "pray": [[0.13, 0.66, 0.0], [0.15, 0.52, 0.09], [0.02, 0.66, 0.15]]}[arms]
    for s in (-1, 1):
        path = [[s * x, y, z] for x, y, z in ways]
        parts.append(dab(tube(path, [0.045, 0.042, 0.036], 8, steps=2), coat))
        parts.append(dab(cushion([0.045, 0.055, 0.045], [path[-1][0], path[-1][1] - 0.012, path[-1][2]], 0.9, cuts=1), 3))
    for one in parts: place(one, scale=tall)
    return parts


def group(parts, at, turn=(0, 0, 0), scale=1.0):
    for one in parts: place(one, at, turn, scale)
    return parts


def boat(long=0.16):
    """A small open boat with its ribs and thwarts, and two oars."""
    rings, inner = [], []
    for k in range(11):
        t = k / 10 * 2 - 1
        w = 0.15 * (1 - abs(t) ** 2.6) + 0.004
        up = 0.05 * t * t
        def section(w, up, inset): return [[t * 0.5 * (1 - inset * 0.3), up + 0.12, -w], [t * 0.48, up + 0.055, -w * 0.82], [t * 0.44, up * 0.6, -w * 0.2], [t * 0.44, up * 0.6, w * 0.2], [t * 0.48, up + 0.055, w * 0.82], [t * 0.5 * (1 - inset * 0.3), up + 0.12, w]]
        rings.append(section(w, up, 0)); inner.append([[x, y + (0.014 if j in (1, 2, 3, 4) else 0), z * 0.88] for j, (x, y, z) in enumerate(section(w, up, 0.1))])
    n = 6
    points = [p for r in rings + inner for p in r]
    faces = []
    for r in range(10):
        for k in range(5):
            faces.append((r * n + k, r * n + k + 1, (r + 1) * n + k + 1, (r + 1) * n + k)[::-1])
            o = 11 * n
            faces.append((o + r * n + k, o + r * n + k + 1, o + (r + 1) * n + k + 1, o + (r + 1) * n + k))
        for k in (0, 5):
            o = 11 * n
            rim = (r * n + k, (r + 1) * n + k, o + (r + 1) * n + k, o + r * n + k)
            faces.append(rim[::-1] if k == 0 else rim)
    parts = [dab(mesh(points, faces, "boat", 40), 8)]
    parts += [dab(tube([[r[0 if s < 0 else 5][0], r[0][1], s * abs(r[5][2]) * 1.02] for r in rings], 0.009, 6, steps=1), 0) for s in (-1, 1)]
    parts += [dab(box([0.05, 0.012, 0.24], [x, 0.1, 0], 0.003, 1), 5) for x in (-0.17, 0.05, 0.24)]
    for s in (-1, 1):
        parts.append(dab(tube([[0.05, 0.17, s * 0.02], [-0.03, 0.05, s * 0.36]], 0.008, 6, steps=1), 9))
        parts.append(dab(box([0.03, 0.012, 0.12], [-0.045, 0.03, s * 0.41], 0.004, 1, [0, -13 * s, 0]), 9))
    for one in parts: place(one, scale=long)
    return parts


def vessel():
    """The ship with a whale for a figurehead, bow toward +x, 0.4 m long over all."""
    rows = []
    for x, w, keel, rail in ((-0.17, 0.034, 0.04, 0.098), (-0.15, 0.042, 0.02, 0.092), (-0.08, 0.05, 0.0, 0.082), (0.02, 0.052, 0.0, 0.08), (0.1, 0.044, 0.004, 0.084), (0.15, 0.024, 0.02, 0.092), (0.175, 0.004, 0.045, 0.1)):
        rows.append([[x, rail, -w], [x, (rail + keel) / 2, -w * 0.96], [x, keel, -w * 0.35], [x, keel, w * 0.35], [x, (rail + keel) / 2, w * 0.96], [x, rail, w]])
    hull = loft(rows, smooth=45)
    parts = [dab(hull, 7)]
    parts += [dab(tube([[r[k][0], r[k][1] - 0.012, r[k][2] * 1.02] for r in rows], 0.0042, 6, steps=2), 15) for k in (0, 5)]
    for k in range(7): parts += [dab(box([0.009, 0.009, 0.003], [-0.12 + k * 0.035, 0.066, s * (0.0505 - 0.002 * abs(k - 3))], 0), 7) for s in (-1, 1)]
    for s in (-1, 1): parts.append(dab(tube([[r[5][0], r[5][1] + 0.002, s * r[5][2]] for r in rows], 0.003, 6, steps=2), 8))
    for x, high in ((-0.1, 0.24), (0.0, 0.28), (0.1, 0.25)):
        parts.append(dab(tube([[x, 0.07, 0], [x, 0.09 + high * 0.6, 0], [x, 0.09 + high, 0]], [0.0045, 0.0035, 0.0018], 7, steps=1), 9))
        for level, wide, tall in ((0.34, 0.062, 0.075), (0.62, 0.05, 0.06), (0.84, 0.036, 0.042)):
            y = 0.09 + high * level + 0.012
            parts.append(dab(tube([[x + 0.004, y, -wide], [x + 0.004, y, wide]], 0.0025, 6, steps=1), 8))
            points, faces = [], [] # A full sail, thick enough to be seen from both sides.
            for back in (0, 0.0016):
                for j in range(5):
                    for i in range(7):
                        u, v = i / 6 * 2 - 1, j / 4
                        points.append((x + 0.006 + 0.022 * math.sin(math.pi * v) * (1 - u * u * 0.5) - back, y - v * tall, u * wide * (0.9 + 0.1 * v)))
            for j in range(4):
                for i in range(6):
                    q = (j * 7 + i, j * 7 + i + 1, j * 7 + i + 8, j * 7 + i + 7)
                    faces += [q[::-1], tuple(35 + v for v in q)]
            sail = mesh(points, faces, "sail", 80)
            parts.append(dab(sail, 5))
        for s in (-1, 1): parts.append(dab(tube([[x - 0.015, 0.09, s * 0.05], [x, 0.09 + high * 0.66, 0]], 0.0011, 4, steps=1), 7))
    parts.append(dab(tube([[0.15, 0.094, 0], [0.235, 0.13, 0]], [0.0045, 0.002], 6, steps=1), 9))
    parts.append(dab(slab([[0.0, 0.0], [0.05, 0.004], [0.0, 0.028]], 0.0015, [-0.1, 0.33, 0], 0), 0))
    head = whale_body(0.075, True) + whale_tail(0.075) + whale_jaw(0.075, False)
    for one in head: dab(place(one, [0.192, 0.082, 0], [0, 0, 38]), 15)
    return parts + head


def tooth():
    """A sperm whale's tooth, big enough to live in, with a doorway."""
    outline = [[0, 0.0], [0.05, 0.0], [0.058, 0.012], [0.062, 0.05], [0.06, 0.09], [0.052, 0.13], [0.038, 0.17], [0.02, 0.2], [0.006, 0.213], [0, 0.214]]
    shell = lathe(outline, sides=36, sharp=80)
    hollow = lathe([[0, 0.008], [0.046, 0.008], [0.05, 0.05], [0.047, 0.09], [0.04, 0.125], [0.02, 0.15], [0, 0.155]], sides=24)
    door = slab([[-0.028, 0.008], [0.028, 0.008], [0.028, 0.075], [0.02, 0.095], [0, 0.106], [-0.02, 0.095], [-0.028, 0.075]], 0.08, [0, 0, 0.05], 0)
    cut(shell, hollow)
    cut(shell, door)
    bend(shell, lambda x, y, z: [x + 1.1 * y * y, y, z])
    parts = [dab(shell, 15)]
    for y in (0.118, 0.126, 0.176): # Rings cut in it and filled with black.
        r = 0.0565 if y < 0.12 else 0.0535 if y < 0.13 else 0.0352
        parts.append(dab(tube([[1.1 * y * y + math.cos(a) * r, y, math.sin(a) * r] for a in [math.tau * k / 24 for k in range(24)]], 0.0012, 4, True, 1), 7))
    return parts


def bag():
    """An inflated bag of wind, tied with cord."""
    skin_ = loft([ring(x, 0, r, r, 2.0, 18) for x, r in [(-0.5 + k / 16, 0.27 * math.sin(math.pi * (0.04 + 0.92 * k / 16)) ** 0.55 * (1 - 0.09 * math.exp(-((k % 5 - 2.5) / 0.5) ** 2))) for k in range(17)]], smooth=80)
    parts = [dab(skin_, 11)]
    for x in (-0.345, -0.03, 0.28):
        parts.append(dab(tube([[x, math.cos(a) * 0.262, math.sin(a) * 0.262] for a in [math.tau * k / 16 for k in range(16)]], 0.014, 6, True, 1), 9))
    parts.append(dab(tube([[0.48, 0, 0], [0.56, 0.03, 0], [0.62, 0.02, 0]], [0.07, 0.05, 0.035], 8), 8))
    parts.append(dab(cylinder(0.045, 0.06, [0.62, 0.02, 0], 0.01, 10, [0, 0, -100]), 9))
    for one in parts: place(one, scale=0.24)
    return parts


def crank():
    x, y, z = 0.415, 0.75, 0.06
    parts = flat([tube([[x - 0.02, y, z], [x + 0.03, y, z]], 0.009, 12, steps=1), lathe([[0, 0], [0.018, 0], [0.018, 0.008], [0.012, 0.014], [0, 0.014]], [x + 0.02, y, z], 18, [0, 0, -90]),
                  tube([[x + 0.026, y - 0.02, z], [x + 0.03, y + 0.03, z], [x + 0.022, y + 0.075, z], [x + 0.03, y + 0.12, z]], [0.009, 0.0065, 0.0065, 0.008], 10), tube([[x + 0.028, y + 0.12, z], [x + 0.105, y + 0.12, z]], 0.0045, 8, steps=1)], BRASS)
    grip = lathe([[0, 0], [0.008, 0], [0.012, 0.012], [0.0145, 0.035], [0.012, 0.056], [0.008, 0.064], [0, 0.066]], [x + 0.036, y + 0.12, z], 16, [0, 0, -90])
    return [*parts, flat(grip, IVORY)]


def main():
    start(12)
    L = 0.62
    parts = {"Whale": part(whale_body(L), (0, 0, 0)), "Jaw": part(whale_jaw(L), (HINGE[0] * L, HINGE[1] * L, 0)), "Tail": part(whale_tail(L), (STOCK[0] * L, STOCK[1] * L, 0))}
    for i, (z, crest, peaks) in enumerate(((-0.16, 1.205, 5.2), (-0.095, 1.165, 4.3), (0.075, 1.118, 4.6), (0.135, 1.068, 3.7))):
        parts[f"Wave{i + 1}"] = part(wave(z, crest, 3 + i * 5, peaks), (0, 0, 0))
    parts["Crank"] = part(crank(), (0.415, 0.75, 0.06))
    parts["Jonah"] = part(figure(0, 0.1, "up"), (0, 0, 0))
    parts["Sitter"] = part(figure(0, 0.1, "front", None, True), (0, 0, 0))
    whist = [dab(cylinder(0.074, 0.006, [0, -0.005, 0], 0.002, 24), 8), dab(cylinder(0.034, 0.003, [0, 0.036, 0], 0.001, 16), 10), dab(lathe([[0, 0], [0.012, 0], [0.004, 0.006], [0.004, 0.036], [0, 0.036]], sides=8), 8)]
    for k in range(7): whist.append(dab(box([0.006, 0.0006, 0.0085], [math.cos(k * 1.7) * 0.017, 0.0392 + k * 0.0002, math.sin(k * 1.7) * 0.014], 0, turn=[0, k * 50, 0]), 15))
    for k, (coat, hat, beard) in enumerate(((0, None, True), (1, 7, False), (2, 4, False))):
        a = math.radians((180, 45, -60)[k])
        whist += group(figure(coat, 0.076, "front", hat, True, beard, (4, 8, 6)[k]), [math.sin(a) * 0.05, 0, math.cos(a) * 0.05], [0, math.degrees(a) + 180, 0])
        whist.append(dab(cylinder(0.013, 0.014, [math.sin(a) * 0.053, 0, math.cos(a) * 0.053], 0.002, 10), 8))
    parts["Whist"] = part(whist, (0, 0, 0))
    parts["Tooth"] = part(tooth() + group(figure(0, 0.082, "front"), [0.002, 0.008, 0.008]), (0, 0, 0))
    parts["Vessel"] = part(vessel() + group(figure(0, 0.055, "up"), [-0.055, 0.078, 0.02], [0, 20, 0]), (0, 0, 0))
    parts["Bag"] = part(bag(), (0, 0, 0))
    crew = boat() + group(figure(1, 0.062, "front", 7, True, False, 8), [-0.026, 0.006, 0], [0, 90, 0]) + group(figure(2, 0.062, "up", 4, True, True, 6), [0.04, 0.006, 0], [0, 90, 0])
    parts["Boat"] = part(crew, (0, 0, 0))
    stand = flat([lathe([[0, 0], [0.04, 0], [0.042, 0.006], [0.02, 0.014], [0.008, 0.024], [0.006, 0.05], [0, 0.05]], [0, 0, 0], 18), tube([[math.cos(a) * 0.108, 0.155 + math.sin(a) * 0.108, 0] for a in [math.radians(-90 + k * 15) for k in range(13)]], 0.004, 8, steps=1)], BRASS)
    parts["Stand"] = part(stand, (0, 0, 0))
    glass = nested(-0.335, 0.947, 0.335, 1.7, 0.203, [[0, 0], [0.02, 0.0035], [0.0203, 0.0035]])
    paint(glass, "#8fa39f", 0.03, clear=0.965)
    parts["Glass"] = part([glass], (0, 0, 0))
    for thing in cabinet():
        if "--count" in sys.argv: print("count", len(thing.data.polygons), thing.name)
    save("moby_jonah", "Victorian automaton cabinet of Jonah and the whale, with its carved figures", shade=0.72, parts=parts)


if __name__ == "__main__":
    if "paint" in sys.argv:
        textures()
    main()
