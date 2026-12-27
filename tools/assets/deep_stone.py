#!/usr/bin/env python3
"""Stones for the waterworks and the footings: scanned boulders, fallen masonry, rubble, sills and pebbles.

  ~/.cache/skyrise-tools/blender/bin/python tools/assets/deep_stone.py            Makes all of art/models/deep_stone/
  ~/.cache/skyrise-tools/blender/bin/python tools/assets/deep_stone.py --shapes   Only lays them out again

The boulders and stones are scans from Poly Haven (CC0), fetched into ~/.cache/skyrise-models/deep. The dressed
blocks, bricks and lumps of brickwork are sculpted here and wear scanned rock. Each gets a light copy of itself, and
what the full one looks like is baked into one sheet that they all share, art/textures/deep_stone. The files are
arrangements of those copies, so a whole heap is drawn at once.
"""
import json
import math
import random
import sys
import urllib.request
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "blender"))
import kit  # Brings Blender.
import bpy
import bmesh
import numpy as np
from mathutils import Euler, Matrix, Vector, noise

ROOT = kit.ROOT
CACHE = Path.home() / ".cache/skyrise-models/deep"
KEPT = CACHE / "light.blend"
SHEET = 2048
HAVEN = "https://api.polyhaven.com/files/"

# Scans: file, part, longest side here in meters, triangles, how much color stays, tint, share of the sheet.
SCANS = {
    "rock_a": ("namaqualand_boulder_03", "", 1.05, 1500, .30, (.92, .93, .95), 1.0),
    "rock_b": ("namaqualand_boulder_04", "", 1.0, 1500, .22, (1.0, 1.0, 1.0), 1.0),
    "rock_c": ("namaqualand_boulder_05", "", 1.0, 1300, .40, (.66, .68, .70), 1.0),
    "rock_d": ("namaqualand_boulder_06", "", .85, 1300, .35, (1.05, 1.08, 1.12), 1.0),
    "cobble_a": ("namaqualand_boulders_01", "01_a", .40, 420, .4, (.7, .72, .74), 1.1),
    "cobble_b": ("namaqualand_boulders_01", "01_b", .36, 360, .4, (.66, .68, .70), 1.1),
    "stone_a": ("namaqualand_rocks_01", "02_a", .20, 130, .25, (.46, .48, .50), 1.4),
    "stone_b": ("namaqualand_rocks_01", "02_b", .18, 110, .3, (.46, .47, .48), 1.4),
    "stone_c": ("namaqualand_rocks_01", "02_c", .17, 110, .5, (.8, .78, .75), 1.4),
    "stone_d": ("namaqualand_rocks_01", "02_d", .17, 110, .3, (.5, .5, .5), 1.4),
    "chip_a": ("namaqualand_stones_01", "01_b", .11, 46, .35, (.55, .55, .56), 1.8),
    "chip_b": ("namaqualand_stones_01", "01_c", .09, 44, .3, (.48, .49, .5), 1.8),
    "chip_c": ("namaqualand_stones_01", "01_d", .09, 40, .3, (.58, .58, .57), 1.8),
}
# Blocks: size in the game's way, triangles, how much is knocked off, seed.
BLOCKS = {"block_a": ((1.0, .44, .5), 760, .5, 1), "block_b": ((.62, .44, .5), 620, .9, 2), "block_c": ((.86, .4, .48), 700, .7, 3), "block_d": ((.42, .3, .36), 380, 1.0, 4)}
SILLS = {"sill": ((1.78, .16, .98), 900, .35, 7)}
LUMPS = {"lump_a": ((4, 4, 3), 900, 11), "lump_b": ((3, 3, 3), 700, 12), "lump_c": ((3, 5, 2), 760, 13)}
BRICKS = {"brick_a": ((.215, .065, .102), 90, .25, 21), "brick_b": ((.15, .065, .102), 90, .9, 22), "brick_c": ((.1, .065, .1), 70, 1.0, 23)}
PEBBLES = {"pebble_a": ((.12, .03, .095), 72, 31), "pebble_b": ((.1, .026, .075), 60, 32), "pebble_c": ((.085, .024, .08), 60, 33)}


# --- What comes from elsewhere

def get(url):
    return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "asset-fetch/1.0"}), timeout=300).read()


def fetched(name, texture=False):
    """A Poly Haven model or texture, read once."""
    folder = CACHE / name
    main = folder / ("color.jpg" if texture else name + ".gltf")
    if not main.exists():
        folder.mkdir(parents=True, exist_ok=True)
        about = json.loads(get(HAVEN + name))
        if texture:
            files = [(f"{ours}.jpg", about[theirs]["1k"]["jpg"]["url"]) for ours, theirs in (("normal", "nor_gl"), ("height", "Displacement"), ("color", "Diffuse"))]
        else:
            entry = about["gltf"]["1k"]["gltf"]
            files = [*((p, f["url"]) for p, f in entry["include"].items()), (name + ".gltf", entry["url"])]
        for path, url in files:
            out = (folder / path).resolve()
            assert out.is_relative_to(folder.resolve())
            out.parent.mkdir(parents=True, exist_ok=True)
            out.write_bytes(get(url))
    return main


# --- Surfaces of the full shapes. All of them glow with their own color, so that one bake reads it.

def surface(name, image, keep, tint, box=0.0, relief=None):
    """Color from a picture, less colorful and tinted, with dark in the hollows. `box` lays it from three sides, that many times a meter."""
    made = bpy.data.materials.new(name)
    made.use_nodes = True
    tree = made.node_tree
    new, link = tree.nodes.new, tree.links.new
    tree.nodes.clear()
    picture = new("ShaderNodeTexImage")
    picture.image = image
    if box:
        where, sized = new("ShaderNodeTexCoord"), new("ShaderNodeMapping")
        sized.inputs["Scale"].default_value = (box, box, box)
        picture.projection, picture.projection_blend = "BOX", .25
        link(where.outputs["Object"], sized.inputs["Vector"])
        link(sized.outputs["Vector"], picture.inputs["Vector"])
    gray = new("ShaderNodeHueSaturation")
    gray.inputs["Saturation"].default_value = keep
    link(picture.outputs["Color"], gray.inputs["Color"])
    dark = new("ShaderNodeAmbientOcclusion")
    dark.inputs["Distance"].default_value = .06
    dark.samples = 4
    tone = new("ShaderNodeVectorMath")
    tone.operation = "MULTIPLY"
    tone.inputs[1].default_value = tint
    link(gray.outputs["Color"], tone.inputs[0])
    soft = new("ShaderNodeMath")
    soft.operation = "MULTIPLY_ADD"
    soft.inputs[1].default_value, soft.inputs[2].default_value = .75, .25
    link(dark.outputs["AO"], soft.inputs[0])
    shaded = new("ShaderNodeVectorMath")
    shaded.operation = "SCALE"
    link(tone.outputs[0], shaded.inputs[0])
    link(soft.outputs[0], shaded.inputs["Scale"])
    glow, matt, both, out = new("ShaderNodeEmission"), new("ShaderNodeBsdfDiffuse"), new("ShaderNodeAddShader"), new("ShaderNodeOutputMaterial")
    link(shaded.outputs[0], glow.inputs["Color"])
    if relief:
        bump = new("ShaderNodeBump")
        bump.inputs["Distance"].default_value = relief[1]
        high = new("ShaderNodeTexImage")
        high.image = relief[0]
        high.image.colorspace_settings.name = "Non-Color"
        if box:
            high.projection, high.projection_blend = "BOX", .25
            link(sized.outputs["Vector"], high.inputs["Vector"])
        link(high.outputs["Color"], bump.inputs["Height"])
        link(bump.outputs["Normal"], matt.inputs["Normal"])
    link(glow.outputs[0], both.inputs[0])
    link(matt.outputs[0], both.inputs[1])
    link(both.outputs[0], out.inputs["Surface"])
    return made


def rock_paint(name, keep, tint, scale, source="worn_rock_natural_01"):
    main = fetched(source, True)
    return surface(name, bpy.data.images.load(str(main), check_existing=True), keep, tint, scale, (bpy.data.images.load(str(main.with_name("height.jpg")), check_existing=True), .012))


# --- Full shapes

def added(name, mesh):
    thing = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(thing)
    return thing


def scan(name):
    source, part, long, _, keep, tint, _ = SCANS[name]
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(fetched(source)))
    new = [t for t in bpy.data.objects if t not in before]
    thing = next(t for t in new if t.type == "MESH" and part in t.name)
    thing.data.transform(thing.matrix_world)
    thing.parent, thing.matrix_world = None, Matrix.Identity(4)
    for other in new:
        if other != thing:
            bpy.data.objects.remove(other)
    points = np.array([v.co for v in thing.data.vertices])
    low, high = points.min(0), points.max(0)
    size = long / max(high - low)
    thing.data.transform(Matrix.Scale(size, 4) @ Matrix.Translation((-(low[0] + high[0]) / 2, -(low[1] + high[1]) / 2, -low[2])))
    tree = thing.data.materials[0].node_tree
    images = {}
    for kind, socket in (("color", "Base Color"), ("normal", "Normal")):
        node = next(n for n in tree.nodes if n.type == "BSDF_PRINCIPLED")
        while node.type != "TEX_IMAGE":
            node = (node.inputs[socket] if socket in node.inputs and node.inputs[socket].is_linked else next(i for i in node.inputs if i.is_linked)).links[0].from_node
        images[kind] = node.image
    made = surface(name, images["color"], keep, tint)
    tree = made.node_tree # The scan's own bumps.
    picture, bent = tree.nodes.new("ShaderNodeTexImage"), tree.nodes.new("ShaderNodeNormalMap")
    picture.image = images["normal"]
    picture.image.colorspace_settings.name = "Non-Color"
    tree.links.new(picture.outputs["Color"], bent.inputs["Color"])
    tree.links.new(bent.outputs["Normal"], next(n for n in tree.nodes if n.type == "BSDF_DIFFUSE").inputs["Normal"])
    thing.data.materials[0] = made
    thing.name = name
    return thing


def remesh(thing, voxel):
    kit.modify(thing, "REMESH", mode="VOXEL", voxel_size=voxel)


def worn(name, size, wear, seed, paint, worn_top=0.0, cuts=3, grain=1.0):
    """A block cut by hand and then knocked about. Its middle is at the origin."""
    w, h, d = size[0], size[2], size[1] # Blender's way: x, y, z.
    mesh = bpy.data.meshes.new(name)
    work = bmesh.new()
    bmesh.ops.create_cube(work, size=1.0)
    for v in work.verts:
        v.co = Vector((v.co.x * w, v.co.y * h, v.co.z * d))
    chance = random.Random(seed)
    for _ in range(int(cuts * wear + .5)): # Corners struck off.
        way = Vector([chance.choice((-1, 1)) * chance.uniform(.3, 1) for _ in range(3)])
        way = Vector((way.x / w, way.y / h, way.z / d)).normalized()
        reach = abs(way.x) * w / 2 + abs(way.y) * h / 2 + abs(way.z) * d / 2
        cut = bmesh.ops.bisect_plane(work, geom=[*work.verts, *work.edges, *work.faces], plane_co=way * reach * chance.uniform(1 - .32 * wear, .95), plane_no=way, clear_outer=True)
        rim = [e for e in cut["geom_cut"] if isinstance(e, bmesh.types.BMEdge)]
        if rim:
            bmesh.ops.edgeloop_fill(work, edges=rim)
    bmesh.ops.recalc_face_normals(work, faces=work.faces[:])
    work.to_mesh(mesh)
    work.free()
    thing = added(name, mesh)
    small = min(w, h, d)
    remesh(thing, max(.0014, max(w, h, d) / 170))
    where = Vector((seed * 3.1, seed * 1.7, seed * .9))
    unit = small * .5
    points = thing.data.vertices
    moved = []
    for v in points:
        p = v.co
        near = sorted((w / 2 - abs(p.x), h / 2 - abs(p.y), d / 2 - abs(p.z)))
        edge = math.exp(-near[1] / (unit * .16)) # Near an edge, two faces are close.
        q = p / unit + where
        broken = max(0.0, noise.fractal(q * 1.6, .6, 2.0, 5) * .9 + .32 * wear)
        rough = noise.fractal(q * 3.2, .7, 2.0, 6)
        flat = noise.noise(q * .7)
        off = edge * (.05 + broken * .5 * wear) * unit * .5 + (rough * .018 + flat * .03 * wear) * unit * grain
        top = 0.0
        if worn_top and p.z > d * .3: # Hollowed by feet.
            top = worn_top * math.exp(-(p.x / (w * .27)) ** 2) * (.75 + .25 * noise.noise(q * 1.2))
        moved.append(p - v.normal * off - Vector((0, 0, top)))
    for v, p in zip(points, moved):
        v.co = p
    thing.data.materials.append(paint)
    return thing


def lump(name, count, seed, brick, mortar):
    """A piece of a vault: bricks in their mortar, broken off all round."""
    long, tall, deep = .225, .075, .112
    chance = random.Random(seed)
    nx, nz, ny = count
    pieces = []
    for k in range(nz):
        for j in range(ny):
            for i in range(-1, nx + 1):
                x, y, z = (i - nx / 2 + .5 + (.5 if (k + j) % 2 else 0)) * long, (j - ny / 2 + .5) * deep, (k - nz / 2 + .5) * tall
                pieces.append(((long - .011) + chance.uniform(-.004, .002), deep - .011, tall - .011, x + chance.uniform(-.003, .003), y, z))
    size = Vector((nx * long, ny * deep, nz * tall))

    def shape(boxes, voxel, paint, back):
        work = bmesh.new()
        for w, h, d, x, y, z in boxes:
            made = bmesh.ops.create_cube(work, size=1.0)
            for v in made["verts"]:
                v.co = Vector((v.co.x * w + x, v.co.y * h + y, v.co.z * d + z))
        mesh = bpy.data.meshes.new(name)
        work.to_mesh(mesh)
        work.free()
        thing = added(name, mesh)
        # What is left of it is what lies inside a lump with a rough outside.
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=5, radius=1)
        left = bpy.context.object
        for v in left.data.vertices:
            way = v.co.normalized()
            far = (abs(way.x) ** 3 + abs(way.y) ** 3 + abs(way.z) ** 3) ** (1 / 3)
            limit = (.86 + .30 * noise.fractal(way * 1.6 + Vector((seed, 0, 0)), .7, 2.0, 5) - back) / far
            v.co = Vector((way.x * size.x, way.y * size.y, way.z * size.z)) * .5 * limit
        kit.modify(thing, "BOOLEAN", operation="INTERSECT", object=left, solver="EXACT")
        bpy.data.objects.remove(left)
        remesh(thing, voxel)
        moved = [v.co + v.normal * noise.fractal(v.co * 45 + Vector((seed, 3, 1)), .7, 2.0, 4) * .002 for v in thing.data.vertices]
        for v, p in zip(thing.data.vertices, moved):
            v.co = p
        thing.data.materials.clear()
        thing.data.materials.append(paint)
        return thing

    bricks = shape(pieces, .0055, brick, 0)
    core = shape([((nx + .6) * long, ny * deep - .014, nz * tall - .014, 0, 0, 0)], .007, mortar, .02)
    return kit.join([bricks, core])


def skin(thing, voxel):
    """Its outside alone, in one piece, to make the light copy from."""
    kit.modify(thing, "REMESH", mode="VOXEL", voxel_size=voxel)
    work = bmesh.new()
    work.from_mesh(thing.data)
    left, islands = set(work.verts), []
    while left:
        reached, edge = set(), [left.pop()]
        while edge:
            v = edge.pop()
            reached.add(v)
            for e in v.link_edges:
                o = e.other_vert(v)
                if o in left:
                    left.discard(o)
                    edge.append(o)
        islands.append(reached)
    outer = max(islands, key=len)
    bmesh.ops.delete(work, geom=[v for v in work.verts if v not in outer], context="VERTS")
    work.to_mesh(thing.data)
    work.free()


def pebble(name, size, seed, paint):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=6, radius=.5)
    thing = bpy.context.object
    thing.name = name
    for v in thing.data.vertices:
        p = v.co.copy()
        p *= 1 + .16 * noise.noise(p * 1.6 + Vector((seed, 0, 0))) + .03 * noise.fractal(p * 5 + Vector((seed, 0, 0)), .7, 2.0, 4)
        v.co = Vector((p.x * size[0], p.y * size[2], p.z * size[1]))
    thing.data.materials.append(paint)
    return thing


# --- The light copies, and the sheet

def light_copy(thing, faces):
    copy = added(thing.name + "_light", thing.data.copy())
    copy.data.materials.clear()
    while copy.data.uv_layers:
        copy.data.uv_layers.remove(copy.data.uv_layers[0])
    if thing.name in LUMPS:
        skin(copy, .016)
    now = sum(len(p.vertices) - 2 for p in copy.data.polygons)
    kit.modify(copy, "TRIANGULATE")
    if now > 40000: # In two steps, or thin sides collapse.
        kit.modify(copy, "DECIMATE", ratio=20000 / now)
        now = 20000
    kit.modify(copy, "DECIMATE", ratio=min(1, faces / now))
    copy.data.shade_smooth()
    return copy


def bake_all():
    kit.start()
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    fulls = {name: scan(name) for name in SCANS}
    ashlar = rock_paint("ashlar", .5, (.62, .61, .60), 1.4)
    for name, (size, _, wear, seed) in BLOCKS.items():
        fulls[name] = worn(name, size, wear, seed, ashlar)
    for name, (size, _, wear, seed) in SILLS.items():
        fulls[name] = worn(name, size, wear, seed, rock_paint("sill", .35, (.40, .40, .40), 1.1), .03, 2)
    red, mortar = rock_paint("brick", .5, (.47, .29, .225), 3.0), rock_paint("mortar", .2, (.72, .72, .70), 3.0)
    for name, (count, _, seed) in LUMPS.items():
        fulls[name] = lump(name, count, seed, red, mortar)
    for name, (size, _, wear, seed) in BRICKS.items():
        fulls[name] = worn(name, size, wear, seed, red, cuts=2, grain=2.2)
    slate = rock_paint("slate", .15, (.17, .18, .19), 5.0)
    for name, (size, _, seed) in PEBBLES.items():
        fulls[name] = pebble(name, size, seed, slate)
    faces = {**{n: v[3] for n, v in SCANS.items()}, **{n: v[1] for t in (BLOCKS, SILLS, LUMPS, BRICKS, PEBBLES) for n, v in t.items()}}
    share = {**{n: v[6] for n, v in SCANS.items()}, **{n: 1.0 for t in (BLOCKS, LUMPS) for n in t}, "sill": .7, **{n: 1.5 for n in BRICKS}, **{n: 1.6 for n in PEBBLES}}
    print('sculpted', {n: len(t.data.polygons) for n, t in fulls.items()}, flush=True)
    lights = {name: light_copy(thing, faces[name]) for name, thing in fulls.items()}

    # One layout for all: unwrapped each at its share of the sheet, then packed together.
    bpy.ops.object.select_all(action="DESELECT")
    for name, thing in lights.items():
        thing.data.transform(Matrix.Scale(share[name], 4))
        thing.select_set(True)
        bpy.context.view_layer.objects.active = thing
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(62), island_margin=.0, area_weight=.6)
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.average_islands_scale()
    bpy.ops.uv.pack_islands(margin=3.0 / SHEET, margin_method="FRACTION", rotate=True, scale=True)
    bpy.ops.object.mode_set(mode="OBJECT")
    for name, thing in lights.items():
        thing.data.transform(Matrix.Scale(1 / share[name], 4))

    sheets = {}
    target = bpy.data.materials.new("deep_stone")
    target.use_nodes = True
    spot = target.node_tree.nodes.new("ShaderNodeTexImage")
    target.node_tree.nodes.active = spot
    for thing in lights.values():
        thing.data.materials.append(target)
    for thing in bpy.data.objects:
        thing.hide_render = True
    for kind, passes, samples in (("color", "EMIT", 12), ("normal", "NORMAL", 4)):
        image = bpy.data.images.new(kind, SHEET, SHEET)
        if kind == "normal":
            image.colorspace_settings.name = "Non-Color"
            image.generated_color = (.5, .5, 1, 1)
        spot.image = image
        scene.cycles.samples = samples
        for name, thing in lights.items():
            bpy.ops.object.select_all(action="DESELECT")
            fulls[name].select_set(True)
            thing.select_set(True)
            fulls[name].hide_render = thing.hide_render = False
            bpy.context.view_layer.objects.active = thing
            reach = max(.01, max(thing.dimensions) * .06)
            bpy.ops.object.bake(type=passes, use_selected_to_active=True, cage_extrusion=reach, max_ray_distance=reach * 3, margin=6, use_clear=False)
            fulls[name].hide_render = thing.hide_render = True
            print(kind, name, flush=True)
        sheets[kind] = np.array(image.pixels[:], dtype=np.float32).reshape(SHEET, SHEET, 4)[::-1, :, :3]
        print("baked", kind, flush=True)
    from PIL import Image
    out = ROOT / "art/textures/deep_stone"
    out.mkdir(parents=True, exist_ok=True)
    from scipy.ndimage import distance_transform_edt
    bare = sheets["color"].sum(2) < .004
    nearest = distance_transform_edt(bare, return_distances=False, return_indices=True)
    sheets["color"] = sheets["color"][tuple(nearest)]  # Or black would bleed in from between the pieces, seen from afar.
    for kind, pixels in sheets.items():
        Image.fromarray((np.clip(pixels, 0, 1) * 255 + .5).astype(np.uint8)).save(out / f"{kind}.webp", quality=88, method=6)
    for thing in fulls.values():
        bpy.data.objects.remove(thing)
    for name, thing in lights.items():
        thing.name = name
        thing.hide_render = False
    spot.image = None
    bpy.data.orphans_purge(do_recursive=True)
    CACHE.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(KEPT))


# --- Arrangements. Places are the game's: x, height, z, and turns in degrees about x, y and z.

def lay(name, x, y, z, turn=(0, 0, 0), scale=1.0, fit=(1, 1, 1)):
    copy = added(name, bpy.data.objects[name].data.copy())
    grown = Matrix.Diagonal((scale * fit[0], scale * fit[2], scale * fit[1], 1))
    copy.data.transform(Matrix.Translation(kit.game(x, y, z)) @ kit.turned(*turn) @ grown)
    return copy


def rest(name, x, z, turn=(0, 0, 0), scale=1.0, sink=.04, on=None, fit=(1, 1, 1)):
    """Lays one down so that its lowest point is a little below the ground there."""
    thing = lay(name, x, 0, z, turn, scale, fit)
    low = min(v.co.z for v in thing.data.vertices)
    tall = max(v.co.z for v in thing.data.vertices) - low
    thing.data.transform(Matrix.Translation((0, 0, (on(x, z) if on else 0) - low - sink * tall)))
    return thing


def litter(chance, spots, on=None):
    """Small stones. Each spot is x, z and how far they lie about it."""
    names = ["chip_a", "chip_b", "chip_c", "stone_a", "stone_b", "stone_c", "stone_d"]
    out = []
    for x, z, wide in spots:
        name = chance.choices(names, (5, 5, 5, 2, 2, 1, 2))[0]
        out.append(rest(name, x + chance.gauss(0, wide), z + chance.gauss(0, wide), (chance.uniform(-25, 25), chance.uniform(0, 360), chance.uniform(-25, 25)), chance.uniform(.45, 1.05), .22, on))
    return out


def ground(size, high, seed, cells=.09, name="ground", paint="deep_earth"):
    """Loose earth as high as high(x, z), with clods."""
    nx, nz = int(size[0] / cells), int(size[1] / cells)
    points, faces = [], []
    for k in range(nz + 1):
        for i in range(nx + 1):
            x, z = (i / nx - .5) * size[0], (k / nz - .5) * size[1]
            y = high(x, z)
            y += (noise.fractal(Vector((x * 5, z * 5, seed)), .8, 2.0, 5) * .05 + abs(noise.noise(Vector((x * 14, z * 14, seed)))) * .018) * min(1, max(0, y + .02) * 12)
            points.append(kit.game(x, y, z))
    for k in range(nz):
        for i in range(nx):
            a = k * (nx + 1) + i
            four = (a, a + nx + 1, a + nx + 2, a + 1)
            if max(points[j].z for j in four) > .0:
                faces.append(four)
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(points, [], faces)
    thing = added(name, mesh)
    thing.data.materials.append(bpy.data.materials.get(paint) or bpy.data.materials.new(paint))
    thing.data.shade_smooth()
    kit.modify(thing, "TRIANGULATE")
    return thing


def write(name, things, baked=True, lods=True):
    path = f"art/models/deep_stone/{name}.glb"
    kit.export(path, {name.title().replace("_", ""): things}, baked=baked, lods=lods)


def arrange():
    bpy.ops.wm.open_mainfile(filepath=str(KEPT))
    chance = random.Random(4)
    around = lambda n, x, z, r, w=.07: [(x + math.cos(a) * r, z + math.sin(a) * r * .8, w) for a in [chance.uniform(0, math.tau) for _ in range(n)]]
    write("boulders_a", [rest("rock_a", -.02, 0, (0, 20, 0), .98, .06), rest("rock_d", .68, .26, (0, 200, 8), .8, .08), rest("cobble_a", -.68, .4, (0, 60, 0), 1.0, .1),
                         rest("cobble_b", .3, .52, (0, 10, 0), .8, .1), rest("cobble_a", .2, -.5, (0, 200, 0), .6, .1), rest("stone_a", -.4, .55, (0, 40, 0), 1.2), *litter(chance, around(26, .1, .1, .72, .1))])
    write("boulders_b", [rest("rock_c", .05, -.05, (6, 12, 0), 1.12, .07), rest("rock_b", -.42, .3, (0, 130, 0), .52, .08), rest("rock_d", .72, .22, (0, 80, 80), .55, .1),
                         rest("cobble_b", .25, .5, (0, 75, 0), .95, .12), rest("cobble_a", -.75, .02, (0, 160, 0), .75, .1), *litter(chance, around(26, .05, .15, .72, .1))])
    # A lintel that fell and broke: x -0.8 to 1.55, z -0.25 to 0.45, 0.85 high.
    write("fallen_blocks", [rest("block_a", -.27, .02, (0, 3, 0), 1.0, .03), rest("block_b", 1.25, .12, (0, 24, 0), .9, .03), lay("block_c", .576, .39, -.02, (0, -4, -38), .94), rest("block_d", .56, .38, (0, 60, 12), .62, .05),
                            rest("cobble_a", .66, -.12, (0, 30, 0), .7), *litter(chance, [(.65, .3, .2)] * 12 + [(-.3, .38, .16)] * 8 + [(1.2, .42, .16)] * 6)])

    def fall(x, z):
        """The slope of the fallen vault: steep behind, where it lies against the wall."""
        across = max(0, 1 - (abs(x) / 2.55) ** 2.6)
        t = min(1, max(0, (z + 1.12 + .22 * noise.noise(Vector((x * 1.9, 5, 0)))) / .8))
        front = math.exp(-max(0, z + .4) ** 2 * .75)
        return across * 1.55 * front * t * t * (3 - 2 * t) * (1 + .28 * noise.noise(Vector((x * 1.1, z * 1.1, 2)))) - .05
    pieces = [ground((5.4, 4.4), fall, 3, .1, paint="deep_rubble")]
    chance = random.Random(9)
    big = ["lump_a", "lump_b", "lump_c", "block_b", "lump_a", "lump_b", "block_d", "lump_c", "lump_a", "cobble_a", "block_c", "lump_b"]
    for i in range(78):
        x, z = chance.uniform(-2.2, 2.2), -1.05 + 2.5 * chance.random()
        if fall(x, z) < .04:
            continue
        name = big[i % len(big)]
        sized = chance.uniform(.55, 1.0) * (.7 if name.startswith("block") else 1)
        pieces.append(rest(name, x, z, (chance.uniform(-40, 40), chance.uniform(0, 360), chance.uniform(-40, 40)), sized, .38, fall))
    for i in range(150):
        x, z = chance.uniform(-2.6, 2.6), -1.1 + 3.2 * chance.random()
        pieces.append(rest(chance.choice(("brick_a", "brick_b", "brick_b", "brick_c")), x, z, (chance.uniform(-40, 40), chance.uniform(0, 360), chance.uniform(-30, 30)), 1.0, .25, lambda a, b: max(0, fall(a, b))))
    for i in range(14):  # Along its back, which may stand free.
        pieces.append(rest(chance.choice(("lump_a", "lump_b", "lump_c", "cobble_a", "block_d")), -2.1 + 4.2 * (i + .5) / 14, chance.uniform(-1.0, -.72), (chance.uniform(-30, 30), chance.uniform(0, 360), chance.uniform(-30, 30)), chance.uniform(.5, .8), .25))
    pieces += litter(chance, [(chance.uniform(-2.5, 2.5), chance.uniform(-1, 2.1), .1) for _ in range(90)], lambda a, b: max(0, fall(a, b)))
    for thing in pieces[1:]:  # Seen from a few steps away, and lying in one another.
        many = len(thing.data.polygons)
        if many > 50:
            kit.modify(thing, "DECIMATE", ratio=.32 if many > 300 else .5)
    write("fallen_vault", pieces)

    # Stones washed and swept to the foot of a wall. The wall is at z = 0, the room at +Z.
    for letter, seed in (("a", 21), ("b", 22), ("c", 23)):
        chance = random.Random(seed)
        spots = [(chance.uniform(-1.35, 1.35), abs(chance.gauss(0, .16)) + .03, .02) for _ in range(46)]
        some = [rest(chance.choice(("cobble_a", "cobble_b", "stone_a", "block_d")), chance.uniform(-1.2, 1.2), chance.uniform(.06, .16), (0, chance.uniform(0, 360), 0), chance.uniform(.32, .6), .16) for _ in range(4)]
        write("edge_" + letter, some + litter(chance, spots))
    # Brick ends and mortar at the foot of the brick ring.
    chance = random.Random(31)
    write("edge_brick", [rest(chance.choice(("brick_a", "brick_b", "brick_c", "brick_c")), chance.uniform(-1.2, 1.2), abs(chance.gauss(0, .15)) + .07, (chance.uniform(-12, 12), chance.uniform(0, 360), chance.uniform(-12, 12)), 1, .12) for _ in range(11)]
          + litter(chance, [(chance.uniform(-1.3, 1.3), abs(chance.gauss(0, .17)) + .03, .02) for _ in range(26)]))

    # A worn stone in a doorway. It stands 3 cm out of the ground.
    write("sill", [lay("sill", 0, -.05, 0), *litter(random.Random(5), [(s * .8, .5 * t, .08) for s in (-1, 1) for t in (-1, 1) for _ in range(5)])])

    # What gathers at a sill of timber.
    chance = random.Random(12)
    write("sill_litter", [rest("cobble_a", -.72, .3, (0, 30, 0), .45, .2), rest("stone_a", .74, -.28, (0, 80, 0), 1, .2), *litter(chance, [(chance.uniform(-.85, .85), s * abs(chance.gauss(.2, .12)), .02) for s in (-1, 1) for _ in range(24)])])

    chance = random.Random(6)
    heap = []
    for i in range(46):
        turn, out = i * 2.4, math.sqrt(i / 46) * .34
        heap.append(lay(chance.choice(list(PEBBLES)), math.cos(turn) * out, .018 + .1 * (1 - (out / .34) ** 1.4) + chance.uniform(0, .012), math.sin(turn) * out,
                        (math.sin(turn) * 16 * out / .34 + chance.uniform(-9, 9), chance.uniform(0, 360), -math.cos(turn) * 16 * out / .34 + chance.uniform(-9, 9)), chance.uniform(.85, 1.15)))
    write("pebbles", heap, baked=False)
    write("pebble", [lay("pebble_a", 0, .013, 0, scale=.86)], baked=False)

    # Soil thrown up by a trowel, 1 m across, to be stretched.
    round_heap = lambda x, z: max(-.03, .3 * (1 - (math.hypot(x, z) / .5) ** 1.7) + .05 * noise.noise(Vector((x * 6, z * 6, 1)))) - .012
    chance = random.Random(8)
    write("mound", [ground((1.1, 1.1), round_heap, 5, .05), *litter(chance, [(0, 0, .2)] * 9, round_heap)], baked=False)
    print("arranged")


if __name__ == "__main__":
    if "--shapes" not in sys.argv or not KEPT.exists():
        bake_all()
    arrange()
