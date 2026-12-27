#!/usr/bin/env python3
"""The dated cornerstones of the footings and the lime that covers them.

  ~/.cache/skyrise-tools/blender/bin/python tools/assets/deep_cornerstone.py            All of it
  ~/.cache/skyrise-tools/blender/bin/python tools/assets/deep_cornerstone.py --pictures Only the letters and the lime

It makes a dressed block with a chiseled margin round a rubbed face, and two oak baulks for the oldest one. Each is
sculpted fine, and what it looks like is baked onto a light copy. The letters are one sheet with a place for each
stone, in the order of YEARS here and in cornerstone.gd: how far the cut leans to the right and up, how deep it is.
The lime is a sheet of points that the game pushes out by the alpha of lime.webp.
Sizes and places are the prop's own: x to the right, y up, z to the front, with the ground at 0.
"""
import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "blender"))
sys.path.insert(0, str(Path(__file__).resolve().parent))
import kit  # Brings Blender.
import bpy
import bmesh
import numpy as np
from mathutils import Matrix, Vector
from PIL import Image, ImageDraw, ImageFont
from scipy.ndimage import distance_transform_edt, gaussian_filter, map_coordinates

ROOT = kit.ROOT
OUT = ROOT / "art/textures/deep_cornerstone"
WIDE, HIGH, DEEP = 1.05, .88, .34  # It stands 2 cm in the ground.
FOOT = -.02
MARGIN, SUNK = .062, .009  # The chiseled band, and how far the face lies behind it.
PANEL = (-.43, .17, .43, .77)  # Where letters may be.
CELL = (1024, 682)
YEARS = [("1609", "new piles"), ("1664", "for the well"), ("1791", "raised on\nthe old wall"), ("1846", "Hale & Daughter"), ("1931", "TOWER COMPANY"), ("2091", "Tower\nCompany")]
LIME = (-.535, .0, .535, .885)  # The sheet of lime on the front. It also lies on top.
LIP = .24


# --- Noise that is quick for a million points

def noise(points, size, seed, octaves=4, rough=.55):
    """Soft noise about 0, of patches of this size, at points of two or three numbers."""
    points = np.asarray(points, np.float64)
    whole, weight, total = 0, 1.0, 0.0
    for k in range(octaves):
        grid = np.random.default_rng(seed * 31 + k).uniform(-1, 1, (32,) * points.shape[1])
        whole = whole + weight * map_coordinates(grid, (points / size * 2 ** k).T, order=1 if k > 2 else 2, mode="grid-wrap")
        total += weight
        weight *= rough
    return whole / total


def smooth(a, b, v):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


# --- Letters, cut to a V

def letters():
    sheet = np.zeros((3 * CELL[1], 2 * CELL[0], 3), np.float32)
    sheet[..., :2] = .5
    more = 2
    wide, high = CELL[0] * more, CELL[1] * more
    dots = wide / (PANEL[2] - PANEL[0])
    for number, (year, text) in enumerate(YEARS):
        picture = Image.new("L", (wide, high), 0)
        draw = ImageDraw.Draw(picture)

        def line(words, tall, x, y, spread=0.0, bold=0.0):
            """Capitals or numerals this tall, about x, with their middle at y."""
            font = ImageFont.truetype(str(ROOT / "art/fonts/serif_bold.ttf"), 400)
            box = font.getbbox("H")
            font = ImageFont.truetype(str(ROOT / "art/fonts/serif_bold.ttf"), int(400 * tall * dots / (box[3] - box[1])))
            box = font.getbbox("H")
            gaps = [font.getlength(c) + spread * dots for c in words]
            at = (x - PANEL[0]) * dots - (sum(gaps) - spread * dots) / 2
            for c, gap in zip(words, gaps):
                draw.text((at, (PANEL[3] - y) * dots - (box[1] + box[3]) / 2), c, 255, font, stroke_width=round(bold * dots), stroke_fill=255)
                at += gap

        line(year, .205, 0, .555, .022)
        rows = text.split("\n")
        for i, row in enumerate(rows):
            line(row, .054 if len(rows) == 1 else .050, 0, (.30 if len(rows) == 1 else .335) - i * .082, .008, .0011)
        mask = np.asarray(picture, np.float32) / 255
        inside = distance_transform_edt(mask > .5) / dots
        y, x = np.mgrid[0:high, 0:wide]
        points = np.stack([x.ravel() / dots, y.ravel() / dots], 1)
        chipped = noise(points, .02, 3 + number, 3).reshape(high, wide) * .0011 + noise(points, .005, 9 + number, 2).reshape(high, wide) * .0004
        inside = np.where(inside > 0, np.maximum(0, inside + chipped), 0)
        depth = np.minimum(inside * 1.35, .013)
        depth = gaussian_filter(depth, .0005 * dots)
        lean_x, lean_y = np.gradient(depth, axis=1) * dots, -np.gradient(depth, axis=0) * dots
        cell = np.stack([.5 + lean_x * .3, .5 + lean_y * .3, depth / .013], 2)
        cell = cell.reshape(CELL[1], more, CELL[0], more, 3).mean((1, 3))
        row, column = number // 2, number % 2
        sheet[row * CELL[1]:(row + 1) * CELL[1], column * CELL[0]:(column + 1) * CELL[0]] = cell
    Image.fromarray((sheet.clip(0, 1) * 255 + .5).astype(np.uint8)).save(OUT / "letters.webp", quality=92, method=6)


# --- Lime

def lime():
    """Water has run down the face for centuries: a sheet thick at the top, in folds and drips, with rows of small dams across it."""
    wide, high = 1024, 1024
    y, x = np.mgrid[0:high, 0:wide]
    x, y = LIME[0] + (x + .5) / wide * (LIME[2] - LIME[0]), 1 - (y + .5) / high  # y from 0 below to 1 above
    down = (1 - y) * (LIME[3] - LIME[1])  # Meters below the top edge
    at = lambda a, b: np.stack([(a).ravel(), (b).ravel()], 1)
    n = lambda a, b, size, seed, octaves=4: noise(at(a, b), size, seed, octaves).reshape(high, wide)
    bent = x + n(x, down, .22, 1, 3) * .03
    body = .30 + .42 * np.exp(-down / .30) + .22 * n(bent, down * .45, .17, 2, 4)
    chance = random.Random(8)
    drips = np.zeros((high, wide))
    for _ in range(58):
        middle, top, long, thick = chance.uniform(-.54, .54), chance.uniform(-.35, .3), chance.uniform(.2, .75), chance.uniform(.009, .038)
        along = np.clip((down - top) / long, 0, 1)
        sway = middle + .016 * np.sin(down * 8 + middle * 40) + .02 * n(np.full_like(x, middle), down, .13, 5, 3)
        broad = thick * (.8 + .35 * along ** 4 + .25 * n(np.full_like(x, middle), down, .07, 6, 2))  # Fuller at the end, where the drop hung.
        round_ = 1 - ((x - sway) / broad) ** 2 - (np.maximum(0, down - top - long) / (thick * 1.5)) ** 2
        profile = np.clip(round_, 0, 1) ** .6 * smooth(-.1, .22, down - top) * chance.uniform(.45, .9) * (thick / .038) ** .6
        drips += profile ** 5  # They run into each other.
    drips = np.minimum(drips ** .2, 1.1)
    level = down + n(bent, down * .6, .11, 11, 4) * .045 + np.abs(n(bent, down, .05, 12, 3)) * .012
    dams = np.abs(((level / .021) % 1) - .5) * 2
    dams = (1 - dams) ** 1.6
    pearls = np.clip(n(x, down, .016, 14, 2) * 1.6 - .15, 0, 1) * smooth(.0, .35, n(x, down, .2, 15, 2) + .12)
    thick = np.clip(body, .05, 1) * .58 + drips * .40 + dams * .055 * (1 - np.minimum(drips, 1) * .8) + pearls * .10 + n(x, down, .03, 16, 4) * .03
    edge = np.minimum(np.minimum(x - LIME[0], LIME[2] - x), y * (LIME[3] - LIME[1]) + .0)
    ragged = edge + n(x, down, .09, 17, 5) * .055
    thick *= smooth(-.004, .075, ragged)
    thick = np.clip(thick, 0, 1)

    hollow = np.clip((gaussian_filter(thick, 9) - thick) * 7 + .15, 0, 1)
    fine = np.clip((gaussian_filter(thick, 2.5) - thick) * 30, 0, 1)
    streak = n(bent, down * .16, .035, 21, 4)
    rust = smooth(.05, .5, n(bent, down * .2, .10, 22, 4) + .15 * drips)
    damp = smooth(.0, .5, n(bent, down * .3, .16, 23, 3))
    cream, ochre, brown, grime = (np.array(c) for c in ((.60, .56, .47), (.50, .37, .20), (.31, .23, .15), (.17, .155, .13)))
    color = cream * (1 + .16 * streak[..., None])
    mix = lambda a, b, t: a + (b - a) * t[..., None]
    color = mix(color, ochre, rust * .62)
    color = mix(color, brown, smooth(.25, .75, streak * .6 + rust * .5) * .5)
    color = mix(color, color * .72, damp * .6)
    color = mix(color, grime, np.clip(hollow * .8 + fine * .45, 0, .85))
    color *= (1 + .10 * n(x, down, .006, 24, 2))[..., None]
    whole = np.concatenate([color.clip(0, 1), thick[..., None]], 2)
    Image.fromarray((whole * 255 + .5).astype(np.uint8), "RGBA").save(OUT / "lime.webp", quality=88, method=6, exact=True)


# --- The block and the baulks

def surface(name, picture, tint, scale, turned=False, relief=None):
    made = bpy.data.materials.new(name)
    made.use_nodes = True
    tree = made.node_tree
    new, link = tree.nodes.new, tree.links.new
    tree.nodes.clear()
    where, sized, image = new("ShaderNodeTexCoord"), new("ShaderNodeMapping"), new("ShaderNodeTexImage")
    sized.inputs["Scale"].default_value = (scale,) * 3
    if turned:
        sized.inputs["Rotation"].default_value = (0, math.radians(90), 0)
    image.image = bpy.data.images.load(str(picture), check_existing=True)
    image.projection, image.projection_blend = "BOX", .2
    link(where.outputs["Object"], sized.inputs["Vector"])
    link(sized.outputs["Vector"], image.inputs["Vector"])
    gray = new("ShaderNodeHueSaturation")
    gray.inputs["Saturation"].default_value = tint[3]
    link(image.outputs["Color"], gray.inputs["Color"])
    stain = new("ShaderNodeAttribute")
    stain.attribute_name = "stain"
    tone, dark, ao, lit = new("ShaderNodeVectorMath"), new("ShaderNodeVectorMath"), new("ShaderNodeAmbientOcclusion"), new("ShaderNodeMath")
    tone.operation, dark.operation, lit.operation = "MULTIPLY", "MULTIPLY", "MULTIPLY_ADD"
    tone.inputs[1].default_value = tint[:3]
    ao.inputs["Distance"].default_value, ao.samples = .05, 6
    lit.inputs[1].default_value, lit.inputs[2].default_value = .7, .3
    link(gray.outputs["Color"], tone.inputs[0])
    link(tone.outputs[0], dark.inputs[0])
    link(stain.outputs["Color"], dark.inputs[1])
    shaded = new("ShaderNodeVectorMath")
    shaded.operation = "SCALE"
    link(ao.outputs["AO"], lit.inputs[0])
    link(dark.outputs[0], shaded.inputs[0])
    link(lit.outputs[0], shaded.inputs["Scale"])
    glow, matt, both, out = new("ShaderNodeEmission"), new("ShaderNodeBsdfDiffuse"), new("ShaderNodeAddShader"), new("ShaderNodeOutputMaterial")
    link(shaded.outputs[0], glow.inputs["Color"])
    bump = new("ShaderNodeBump")
    bump.inputs["Distance"].default_value = .006
    link(image.outputs["Color"], bump.inputs["Height"])
    link(bump.outputs["Normal"], matt.inputs["Normal"])
    link(glow.outputs[0], both.inputs[0])
    link(matt.outputs[0], both.inputs[1])
    link(both.outputs[0], out.inputs["Surface"])
    return made


def boxed(name, boxes, voxel):
    work = bmesh.new()
    for w, h, d, x, y, z in boxes:
        for v in bmesh.ops.create_cube(work, size=1.0)["verts"]:
            v.co = kit.game(v.co.x * w + x, v.co.y * h + y, v.co.z * d + z)
    mesh = bpy.data.meshes.new(name)
    work.to_mesh(mesh)
    work.free()
    thing = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(thing)
    kit.modify(thing, "REMESH", mode="VOXEL", voxel_size=voxel)
    return thing


def reshaped(thing, how):
    """Moves every point: how(points, normals) gives new points and how clean each is, in the prop's own directions."""
    mesh = thing.data
    points, normals = np.zeros(len(mesh.vertices) * 3), np.zeros(len(mesh.vertices) * 3)
    mesh.vertices.foreach_get("co", points)
    mesh.vertices.foreach_get("normal", normals)
    ours = lambda a: np.stack([a[0::3], a[2::3], -a[1::3]], 1)
    moved, tone = how(ours(points), ours(normals))
    mesh.vertices.foreach_set("co", np.stack([moved[:, 0], -moved[:, 2], moved[:, 1]], 1).ravel())
    layer = mesh.color_attributes.new("stain", "FLOAT_COLOR", "POINT")
    layer.data.foreach_set("color", np.concatenate([tone, np.ones((len(tone), 1))], 1).ravel())
    mesh.update()


def dressed(p, n):
    """Chiseled band, sunk face, broken edges."""
    half = np.array([WIDE / 2, HIGH / 2, DEEP / 2])
    middle = np.array([0, FOOT + HIGH / 2, 0])
    q = p - middle
    away = half - np.abs(q)  # From each pair of faces
    near = np.sort(away, 1)
    edge = near[:, 1]  # To the nearest edge of the block
    front, top, side = n[:, 2] > .7, n[:, 1] > .7, np.abs(n[:, 0]) > .7
    out = np.zeros(len(p))
    # On the front, distance from the face's own border.
    border = np.minimum(away[:, 0], away[:, 1])
    step = smooth(MARGIN - .002, MARGIN + .006, border + noise(p, .05, 4, 3) * .003)
    # Strokes of a chisel, square to the edge they start from.
    along = np.where(away[:, 0] < away[:, 1], q[:, 1], q[:, 0])
    along = np.where(top, np.where(away[:, 0] < away[:, 2], q[:, 2], q[:, 0]), np.where(side, np.where(away[:, 1] < away[:, 2], q[:, 2], q[:, 1]), along))
    stroke = np.abs(((along + noise(p, .1, 5, 2) * .006) / .0125) % 1 - .5) * 2
    tooled = stroke ** 1.5 * .0016 * (.65 + .6 * noise(p, .06, 6, 2))
    out -= np.where(front, tooled * (1 - step) + step * SUNK, 0)
    face = np.where(front, step, 0)
    # The rubbed face is nearly flat. The top and the sides are left as the pick made them, inside a margin.
    out += face * (noise(p, .16, 7, 3) * .0016 + noise(p, .02, 8, 3) * .0007)
    rough = np.where(front, 0, smooth(.045, .06, edge + noise(p, .05, 9, 3) * .004))
    pits = noise(p, .045, 10, 5, .7) * .012 + noise(p, .014, 11, 3) * .004
    out += rough * (pits + .003) - np.where(front, 0, (1 - rough) * tooled)
    # Edges worn round, with pieces gone.
    gone = np.clip(noise(p, .13, 12, 5, .62) * 1.5 - .22, 0, 1)
    out -= np.exp(-edge / .010) * .006 + np.exp(-edge / (.012 + gone * .05)) * gone * .055
    corner = near.sum(1)
    out -= np.exp(-corner / .06) * .02 * (.6 + noise(p, .2, 13, 2))
    broken = np.clip(np.exp(-edge / (.012 + gone * .05)) * gone * 3, 0, 1)
    tone = 1 + .22 * noise(p, .22, 14, 4) + .15 * noise(p, .03, 15, 3)
    tone *= 1 - .22 * smooth(.35, 0, p[:, 1] + noise(p, .12, 16, 3) * .1)  # Damp from the ground
    tone = tone * (1 + .16 * broken)
    tint = np.stack([tone, tone * (.985 + .02 * noise(p, .1, 17, 2)), tone * (.95 + .05 * broken)], 1)
    return p + n * out[:, None], tint


def baulk(p, n):
    """Squared oak, checked along its grain."""
    joint = .386
    upper = p[:, 1] > joint
    low, high = np.where(upper, joint, FOOT), np.where(upper, FOOT + HIGH, joint)
    away = np.stack([WIDE / 2 - np.abs(p[:, 0]), np.minimum(p[:, 1] - low, high - p[:, 1]), DEEP / 2 - np.abs(p[:, 2])], 1)
    edge = np.sort(away, 1)[:, 1]
    lengthwise = p * np.array([.07, 1, 1]) + np.array([0, 0, 0])[None] + upper[:, None] * .37
    grain = noise(lengthwise, .012, 30, 3)
    broad = noise(lengthwise, .05, 31, 3)
    lines = np.abs(noise(lengthwise * np.array([1, 1, .3]), .045, 32, 1))
    check = np.clip(1 - lines / .03, 0, 1) * (np.abs(n[:, 0]) < .5) * smooth(.05, .45, noise(p * np.array([.6, 1, 1]), .22, 33, 2) + .25)
    adze = noise(p * np.array([1, .35, .35]), .09, 34, 2)  # The marks of the adze run across.
    out = grain * .0016 + broad * .003 - check * .010 + adze * .0028
    gone = np.clip(noise(p, .16, 35, 4) * 1.4 - .2, 0, 1)
    out -= np.exp(-edge / .012) * .008 + np.exp(-edge / .035) * gone * .035
    ends = np.exp(-away[:, 0] / .05)
    out -= ends * np.clip(1 - np.abs(noise(p[:, [2, 1]] + upper[:, None] * .4, .05, 36, 3)) / .06, 0, 1) * .012
    tone = 1 + .28 * grain + .25 * broad - .75 * np.clip(check, 0, 1)
    tone *= 1 - .3 * smooth(.3, 0, p[:, 1] + noise(p, .12, 37, 3) * .08)
    pale = np.clip(noise(p, .2, 38, 3) + .1, 0, 1)[:, None]
    tint = tone[:, None] * (np.array([1, .97, .92]) * (1 - pale * .3) + np.array([.95, 1.0, 1.05]) * pale * .3)
    return p + n * out[:, None], tint.clip(.08, 2)


def light_copy(thing, faces):
    copy = bpy.data.objects.new(thing.name + "_light", thing.data.copy())
    bpy.context.scene.collection.objects.link(copy)
    copy.data.materials.clear()
    kit.modify(copy, "TRIANGULATE")
    now = len(copy.data.polygons)
    if now > 60000:
        kit.modify(copy, "DECIMATE", ratio=40000 / now)
        now = len(copy.data.polygons)
    kit.modify(copy, "DECIMATE", ratio=faces / now)
    name_is_wood = thing.name == "Baulks"  # Nor where one lies on the other.
    work = bmesh.new()  # Nobody sees its back or what it stands on.
    work.from_mesh(copy.data)
    work.normal_update()
    bmesh.ops.delete(work, geom=[f for f in work.faces if f.normal.y > .8 and f.calc_center_median().y > DEEP / 2 - .03 or f.normal.z < -.8 and f.calc_center_median().z < .02 or name_is_wood and abs(f.normal.z) > .7 and abs(f.calc_center_median().z - .386) < .02 and f.calc_center_median().y > -DEEP / 2 + .03], context="FACES")
    work.to_mesh(copy.data)
    work.free()
    copy.data.shade_smooth()
    return copy


def bake(full, light, name, size=1024):
    scene = bpy.context.scene
    scene.render.engine, scene.cycles.device = "CYCLES", "CPU"
    bpy.ops.object.select_all(action="DESELECT")
    light.select_set(True)
    bpy.context.view_layer.objects.active = light
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0)
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.pack_islands(margin=4 / size, margin_method="FRACTION", rotate=True, scale=True)
    bpy.ops.object.mode_set(mode="OBJECT")
    target = bpy.data.materials.new("finish_stone")
    target.use_nodes = True
    spot = target.node_tree.nodes.new("ShaderNodeTexImage")
    target.node_tree.nodes.active = spot
    light.data.materials.append(target)
    for thing in bpy.data.objects:
        thing.hide_render = thing not in (full, light)
    full.select_set(True)
    for kind, passes, samples in (("color", "EMIT", 16), ("normal", "NORMAL", 4)):
        image = bpy.data.images.new(name + kind, size, size)
        if kind == "normal":
            image.colorspace_settings.name = "Non-Color"
            image.generated_color = (.5, .5, 1, 1)
        spot.image = image
        scene.cycles.samples = samples
        bpy.ops.object.bake(type=passes, use_selected_to_active=True, cage_extrusion=.03, max_ray_distance=.08, margin=8, use_clear=False)
        pixels = np.array(image.pixels[:], dtype=np.float32).reshape(size, size, 4)[::-1, :, :3]
        if kind == "color":
            bare = pixels.sum(2) < .004
            pixels = pixels[tuple(distance_transform_edt(bare, return_distances=False, return_indices=True))]
            print(name, "mean", pixels.mean((0, 1)))
        Image.fromarray((pixels.clip(0, 1) * 255 + .5).astype(np.uint8)).save(OUT / f"{name}_{kind}.webp", quality=88, method=6)
    spot.image = None


def sheet():
    """The points of the lime: over the front, and back over the top edge."""
    across, up, back = 60, 52, 12
    points, uvs, faces = [], [], []
    front = DEEP / 2 + .001
    for k in range(up + back + 1):
        for i in range(across + 1):
            x = LIME[0] + (LIME[2] - LIME[0]) * i / across
            if k <= up:
                points.append(kit.game(x, LIME[1] + (LIME[3] - LIME[1] - .022) * k / up, front))
                v = k / up * .98
            else:
                t = (k - up) / back
                points.append(kit.game(x, FOOT + HIGH + .003, front - .012 - LIP * t))
                v = .98 - t * .24  # The top shows the thick upper part once more.
            uvs.append((i / across, v))
    row = across + 1
    for k in range(up + back):
        for i in range(across):
            a = k * row + i
            faces.append((a, a + 1, a + row + 1, a + row))
    mesh = bpy.data.meshes.new("Lime")
    mesh.from_pydata(points, [], faces)
    layer = mesh.uv_layers.new(name="UVMap")
    for loop in mesh.loops:
        layer.data[loop.index].uv = uvs[loop.vertex_index]
    tone = mesh.color_attributes.new("Color", "FLOAT_COLOR", "POINT")
    for i, item in enumerate(tone.data):  # Red is 0 at the far edge on top, where it ends raggedly.
        k = i // row
        item.color = (1 if k <= up else 1 - (k - up) / back, 1, 1, 1)
    thing = bpy.data.objects.new("Lime", mesh)
    bpy.context.scene.collection.objects.link(thing)
    mesh.shade_smooth()
    mesh.materials.append(bpy.data.materials.new("finish_lime"))
    return thing


def crumbs(count, seed, spot):
    """Broken bits of lime. Each spot gives x, y, z and size."""
    chance = random.Random(seed)
    work = bmesh.new()
    for i in range(count):
        x, y, z, size = spot(chance, i)
        made = bmesh.ops.create_icosphere(work, subdivisions=1, radius=1)
        turn = Matrix.Rotation(chance.uniform(0, 6.28), 3, "Z") @ Matrix.Rotation(chance.uniform(-.4, .4), 3, "X")
        grown = Vector((chance.uniform(.7, 1.3), chance.uniform(.5, 1), chance.uniform(.25, .5)))
        for v in made["verts"]:
            v.co = turn @ Vector((v.co[k] * grown[k] * size * chance.uniform(.72, 1.15) for k in range(3))) + kit.game(x, y, z)
    mesh = bpy.data.meshes.new("Crumbs")
    work.to_mesh(mesh)
    work.free()
    thing = bpy.data.objects.new("Crumbs", mesh)
    bpy.context.scene.collection.objects.link(thing)
    return thing


def models():
    from deep_stone import fetched
    kit.start()
    stone = boxed("Block", [(WIDE, HIGH, DEEP, 0, FOOT + HIGH / 2, 0)], .0030)
    stone.data.materials.append(surface("limestone", fetched("worn_rock_natural_01", True), (.86, .87, .88, .45), 1.6))
    reshaped(stone, dressed)
    light = light_copy(stone, 3000)
    bake(stone, light, "block")
    joint = .386
    timber = boxed("Baulks", [(WIDE, joint - FOOT - .005, DEEP, 0, (joint + FOOT) / 2 - .0025, 0), (WIDE, FOOT + HIGH - joint - .005, DEEP, 0, (joint + FOOT + HIGH) / 2 + .0025, 0)], .0030)
    timber.data.materials.append(surface("oak", ROOT / "art/textures/lib_oak/color.jpg", (.40, .39, .38, .55), 1.5, True))
    reshaped(timber, baulk)
    wood = light_copy(timber, 3000)
    bake(timber, wood, "baulks")
    for thing in (stone, timber):
        bpy.data.objects.remove(thing)
    fallen = lambda chance, i: (chance.gauss(0, .26), .004, DEEP / 2 + abs(chance.gauss(.05, .07)), chance.choice((.006, .008, .01, .013, .02)))
    dust = crumbs(90, 3, fallen)
    flake = crumbs(1, 5, lambda chance, i: (0, 0, 0, .009))
    for thing in (dust, flake):
        thing.data.materials.append(bpy.data.materials.new("finish_crumb"))
    kit.export("art/models/deep_cornerstone/deep_cornerstone.glb", {"Block": [light], "Baulks": [wood], "Lime": [sheet()], "Crumbs": [dust], "Flake": [flake]}, lods=False)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    letters()
    lime()
    if "--pictures" not in sys.argv:
        models()
