"""Sculpts models with Blender, which gives real bevels, folds and cloth.

Needs Blender as a Python module: `python3 -m venv --system-site-packages ~/.cache/skyrise-tools/blender`,
then `~/.cache/skyrise-tools/blender/bin/pip install bpy`. Run a script that uses this with that Python.

Sizes are in meters and places are the game's: +Y is up and +Z is the front. `game(x, y, z)` turns
one into Blender's. A paint is written as in the props' data, such as "#a03020 r0.3 m1 g2", and its
color is kept in the points of the mesh, so all parts of one finish are drawn as one. A name such as
"reststop_stucco" is a material of the game, from art/materials, laid at its real size. One that takes
its color from the points of the mesh (vertex_color_use_as_albedo) can be tinted: "reststop_enamel #126b6b".

    start()
    knob = lathe([(0, 0), (.03, 0), (.03, .01), (.012, .02)], "#c8a050 r0.25 m1")
    export("art/models/reststop_door/door.glb", {"knob": [knob]})

Each name in the file becomes a node, which a prop can pick with `only`.
"""
import math
import re
import sys
from pathlib import Path

import bpy  # First: the others come with it.
import bmesh
from mathutils import Euler, Matrix, Vector, noise
from mathutils.bvhtree import BVHTree

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(Path(__file__).resolve().parent))
from paints import right_paints


def start():
    """An empty scene."""
    bpy.ops.wm.read_factory_settings(use_empty=True)


def game(x, y, z):
    return Vector((x, -z, y))


def turned(x, y, z):
    """A turn in degrees around the game's axes."""
    flip = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))
    spin = Matrix.Rotation(math.radians(y), 3, "Y") @ Matrix.Rotation(math.radians(x), 3, "X") @ Matrix.Rotation(math.radians(z), 3, "Z")
    return (flip @ spin @ flip.transposed()).to_4x4()


# --- Surfaces

def _linear(hexed):
    channel = lambda c: c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4
    return [channel(int(hexed[i:i + 2], 16) / 255) for i in (1, 3, 5)]


def material(paint):
    """The material and the color of a paint, or a material of the game."""
    if not paint.startswith("#"):
        name, _, tone = paint.partition(" ")
        return bpy.data.materials.get(name) or bpy.data.materials.new(name), _linear(tone) if tone else None
    words = paint.split()
    value = {w[0]: float(w[1:]) for w in words[1:]}
    rough, metal, glow, clear = value.get("r", .6), value.get("m", 0), value.get("g", 0), value.get("a", 1)
    # What glows or can be seen through has its own color. The rest is told apart by finish only.
    own = glow > 0 or clear < 1
    name = re.sub(r"[^a-z0-9]+", "_", paint.lower()).strip("_") if own else "finish_r%02d_m%02d" % (round(rough * 100), round(metal * 100))
    made = bpy.data.materials.get(name)
    if made is None:
        made = bpy.data.materials.new(name)
        made.use_nodes = True
        shader = made.node_tree.nodes["Principled BSDF"]
        shader.inputs["Roughness"].default_value = rough
        shader.inputs["Metallic"].default_value = metal
        if own:
            made["own"] = True
            shader.inputs["Base Color"].default_value = (*_linear(words[0]), 1)
            shader.inputs["Alpha"].default_value = clear
            if glow > 0:
                shader.inputs["Emission Color"].default_value = (*_linear(words[0]), 1)
                shader.inputs["Emission Strength"].default_value = glow
    return made, None if own else _linear(words[0])


def paint(thing, finish):
    made, color = material(finish)
    mesh = thing.data
    mesh.materials.clear()
    mesh.materials.append(made)
    for face in mesh.polygons:
        face.material_index = 0
    layer = mesh.color_attributes.get("Color") or mesh.color_attributes.new("Color", "FLOAT_COLOR", "CORNER")
    for dot in layer.data:
        dot.color = (*(color or (1, 1, 1)), 1)
    return thing


def tint(thing, how):
    """Changes the color of each point: `how(place, color)` gets and gives colors, with the place in the game's axes."""
    mesh = thing.data
    layer = mesh.color_attributes["Color"]
    for corner in mesh.loops:
        at = thing.matrix_world @ mesh.vertices[corner.vertex_index].co
        layer.data[corner.index].color = (*how(Vector((at.x, at.z, -at.y)), Vector(layer.data[corner.index].color[:3])), 1)
    return thing


# --- Shapes

def _add(name, mesh, finish, at=(0, 0, 0), turn=(0, 0, 0), smooth=True):
    thing = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(thing)
    thing.matrix_world = Matrix.Translation(game(*at)) @ turned(*turn)
    if smooth:
        mesh.shade_smooth()
    paint(thing, finish)
    bpy.context.view_layer.update()
    return thing


def modify(thing, kind, **settings):
    """Applies one of Blender's modifiers."""
    change = thing.modifiers.new(kind, kind)
    for key, value in settings.items():
        setattr(change, key, value)
    bpy.context.view_layer.update()
    seen = thing.evaluated_get(bpy.context.evaluated_depsgraph_get())
    mesh = bpy.data.meshes.new_from_object(seen, preserve_all_data_layers=True, depsgraph=bpy.context.evaluated_depsgraph_get())
    thing.modifiers.clear()
    thing.data = mesh
    return thing


def bevel(thing, by, steps=2, angle=30):
    modify(thing, "BEVEL", width=by, segments=steps, limit_method="ANGLE", angle_limit=math.radians(angle))
    return modify(thing, "WEIGHTED_NORMAL", keep_sharp=True, weight=60)


def box(size, at, finish, r=0.0, turn=(0, 0, 0), steps=2):
    """A box with rounded edges. As in the props' data, `at` is the middle of its underside."""
    grid = bmesh.new()
    bmesh.ops.create_cube(grid, size=1)
    for dot in grid.verts:
        dot.co = Vector((dot.co.x * size[0], dot.co.y * size[2], (dot.co.z + .5) * size[1]))
    mesh = bpy.data.meshes.new("box")
    grid.to_mesh(mesh)
    grid.free()
    thing = _add("box", mesh, finish, at, turn, smooth=r > 0)
    return bevel(thing, r, steps) if r > 0 else thing


def lathe(outline, finish, at=(0, 0, 0), turn=(0, 0, 0), sides=32, crease=35):
    """An outline of (radius, height) spun around the upright axis. Edges sharper than `crease` degrees stay sharp."""
    mesh = bpy.data.meshes.new("lathe")
    dots, faces, rings = [], [], []
    for radius, height in outline:
        if radius < 1e-6:
            rings.append([len(dots)])
            dots.append((0, 0, height))
        else:
            rings.append(list(range(len(dots), len(dots) + sides)))
            dots += [(radius * math.cos(math.tau * i / sides), radius * math.sin(math.tau * i / sides), height) for i in range(sides)]
    for low, high in zip(rings, rings[1:]):
        for i in range(sides):
            j = (i + 1) % sides
            corners = [low[i % len(low)], low[j % len(low)], high[j % len(high)], high[i % len(high)]]
            corners = [c for n, c in enumerate(corners) if c not in corners[:n]]
            if len(corners) > 2:
                faces.append(corners)
    mesh.from_pydata(dots, [], faces)
    thing = _add("lathe", mesh, finish, at, turn)
    tidy(thing)
    return sharpen(thing, crease)


def tube(path, radius, finish, at=(0, 0, 0), sides=10, smooth=0, caps=True):
    """A bar along places in the game's axes. `smooth` rounds its corners by adding that many points between them."""
    curve = bpy.data.curves.new("tube", "CURVE")
    curve.dimensions = "3D"
    line = curve.splines.new("NURBS" if smooth else "POLY")
    line.points.add(len(path) - 1)
    for dot, place in zip(line.points, path):
        dot.co = (*game(*place), 1)
    if smooth:
        line.order_u = 3
        line.use_endpoint_u = True
        line.resolution_u = smooth
    curve.bevel_depth = radius
    curve.bevel_resolution = max(0, (sides - 4) // 2)
    curve.use_fill_caps = caps
    thing = bpy.data.objects.new("tube", curve)
    bpy.context.collection.objects.link(thing)
    bpy.context.view_layer.update()
    mesh = bpy.data.meshes.new_from_object(thing.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(thing)
    made = _add("tube", mesh, finish, at)
    return sharpen(made, 50)


def cut_out(outline, depth, finish, at=(0, 0, 0), turn=(0, 0, 0), r=0.0, holes=()):
    """A flat outline of (x, y), `depth` thick around z = 0, with rounded edges and `holes` cut through it."""
    curve = bpy.data.curves.new("cut", "CURVE")
    curve.dimensions = "2D"
    curve.fill_mode = "BOTH"
    curve.extrude = depth / 2 - r
    curve.bevel_depth = r
    curve.offset = -r
    curve.bevel_resolution = 1
    for loop in (outline, *holes):
        line = curve.splines.new("POLY")
        line.points.add(len(loop) - 1)
        for dot, (x, y) in zip(line.points, loop):
            dot.co = (x, y, 0, 1)
        line.use_cyclic_u = True
    thing = bpy.data.objects.new("cut", curve)
    bpy.context.collection.objects.link(thing)
    bpy.context.view_layer.update()
    mesh = bpy.data.meshes.new_from_object(thing.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(thing)
    mesh.transform(Matrix.Rotation(math.pi / 2, 4, "X"))
    made = _add("cut", mesh, finish, at, turn)
    tidy(made)
    return sharpen(made, 30)


def circle(radius, x=0, y=0, sides=32):
    return [(x + radius * math.cos(math.tau * i / sides), y + radius * math.sin(math.tau * i / sides)) for i in range(sides)]


def rounded(width, height, radius, x=0, y=0, steps=6):
    """The outline of a rectangle with round corners around x, y."""
    out = []
    for quarter, (sx, sy) in enumerate(((1, 1), (-1, 1), (-1, -1), (1, -1))):
        for i in range(steps + 1):
            a = math.pi / 2 * (quarter + i / steps)
            out.append((x + sx * (width / 2 - radius) + radius * math.cos(a), y + sy * (height / 2 - radius) + radius * math.sin(a)))
    return out


def sheet(size, finish, at=(0, 0, 0), turn=(0, 0, 0), parts=(24, 24)):
    """A flat sheet lying down, in a grid of small squares, to drape or bend."""
    grid = bmesh.new()
    bmesh.ops.create_grid(grid, x_segments=parts[0], y_segments=parts[1], size=.5)
    for dot in grid.verts:
        dot.co.x *= size[0]
        dot.co.y *= size[1]
    mesh = bpy.data.meshes.new("sheet")
    grid.to_mesh(mesh)
    grid.free()
    return _add("sheet", mesh, finish, at, turn)


def bend(thing, how):
    """Moves each point: `how(place)` gets and gives a place in the game's axes, within the thing."""
    for dot in thing.data.vertices:
        moved = how(Vector((dot.co.x, dot.co.z, -dot.co.y)))
        dot.co = game(*moved)
    thing.data.update()
    return thing


def rumple(thing, by, size=.1, seed=0):
    """Pushes points in and out with soft noise."""
    away = Vector((seed * 7.3, seed * 3.1, seed * 5.7))
    normals = [n.vector.copy() for n in thing.data.vertex_normals]
    for dot, normal in zip(thing.data.vertices, normals):
        dot.co += normal * by * noise.noise((thing.matrix_world @ dot.co) / size + away)
    thing.data.update()
    return thing


def drape(cloths, over, seconds=2.0, stiff=4.0, pinned=None, thick=.004, itself=True):
    """Lets sheets fall on things, for clothes, towels and covers. `pinned(place)` says which points stay."""
    scene = bpy.context.scene
    scene.render.fps = 24
    for thing in over:
        thing.modifiers.new("Hit", "COLLISION")
        thing.collision.thickness_outer = thick
        thing.collision.cloth_friction = 25
    for cloth in cloths:
        sim = cloth.modifiers.new("Cloth", "CLOTH")
        sim.settings.quality = 6
        sim.settings.mass = .25
        sim.settings.tension_stiffness = sim.settings.compression_stiffness = 12
        sim.settings.shear_stiffness = 4
        sim.settings.bending_stiffness = stiff
        sim.settings.air_damping = 2
        sim.collision_settings.distance_min = thick
        sim.collision_settings.use_self_collision = itself
        sim.collision_settings.self_distance_min = thick
        if pinned:
            group = cloth.vertex_groups.new(name="Pin")
            for dot in cloth.data.vertices:
                at = cloth.matrix_world @ dot.co
                if pinned(Vector((at.x, at.z, -at.y))):
                    group.add([dot.index], 1, "REPLACE")
            sim.settings.vertex_group_mass = "Pin"
        # Cloths dropped together must also meet each other.
        if len(cloths) > 1:
            cloth.modifiers.new("Hit", "COLLISION")
            cloth.collision.thickness_outer = thick
        sim.point_cache.frame_end = round(seconds * 24)
    for frame in range(1, round(seconds * 24) + 1):
        scene.frame_set(frame)
    sight = bpy.context.evaluated_depsgraph_get()
    done = [(c, bpy.data.meshes.new_from_object(c.evaluated_get(sight), preserve_all_data_layers=True, depsgraph=sight)) for c in cloths]
    for cloth, mesh in done:
        cloth.modifiers.clear()
        cloth.data = mesh
        mesh.shade_smooth()
    for thing in over:
        thing.modifiers.clear()
    scene.frame_set(1)
    return cloths


# --- Finishing

def tidy(thing):
    """Joins points in one place and turns faces outward."""
    grid = bmesh.new()
    grid.from_mesh(thing.data)
    bmesh.ops.remove_doubles(grid, verts=grid.verts, dist=1e-6)
    bmesh.ops.recalc_face_normals(grid, faces=grid.faces)
    grid.to_mesh(thing.data)
    grid.free()
    return thing


def sharpen(thing, angle):
    thing.data.shade_smooth()
    thing.data.set_sharp_from_angle(angle=math.radians(angle))
    return thing


def join(things):
    """One thing from many, with the first one's origin."""
    things = list(things)
    bpy.ops.object.select_all(action="DESELECT")
    for thing in things:
        thing.select_set(True)
    bpy.context.view_layer.objects.active = things[0]
    if len(things) > 1:
        bpy.ops.object.join()
    return bpy.context.view_layer.objects.active


def shade(things, reach=.12, strength=.6, rays=24):
    """Darkens the color of points that are shut in, such as seams and the foot of a knob."""
    things = list(things)
    dots, faces = [], []
    for thing in things:
        mesh = thing.data
        mesh.calc_loop_triangles()
        faces += [[len(dots) + i for i in t.vertices] for t in mesh.loop_triangles]
        dots += [thing.matrix_world @ v.co for v in mesh.vertices]
    tree = BVHTree.FromPolygons(dots, faces)
    golden = math.pi * (3 - math.sqrt(5))
    ways = [Vector((math.cos(golden * i) * math.sqrt(1 - (z := (i + .5) / rays) ** 2), math.sin(golden * i) * math.sqrt(1 - z * z), z)) for i in range(rays)]
    for thing in things:
        mesh = thing.data
        layer = mesh.color_attributes.get("Color")
        spin = thing.matrix_world.to_3x3()
        known = {}
        for corner, normal in zip(mesh.loops, mesh.corner_normals):
            out = (spin @ normal.vector).normalized()
            key = (corner.vertex_index, round(out.x, 1), round(out.y, 1), round(out.z, 1))
            if key not in known:
                at = thing.matrix_world @ mesh.vertices[corner.vertex_index].co + out * .0008
                face = out.to_track_quat("Z", "Y")
                hit = 0.0
                for way in ways:
                    near = tree.ray_cast(at, face @ way, reach)[3]
                    if near is not None:
                        hit += 1 - near / reach
                known[key] = 1 - strength * min(1.0, hit / rays * 1.6)
            color = layer.data[corner.index].color
            layer.data[corner.index].color = (color[0] * known[key], color[1] * known[key], color[2] * known[key], 1)
    return things


def lay(thing, scale=1.0):
    """Lays textures on a thing at their real size, from the nearest of six sides: 1 is a meter."""
    mesh = thing.data
    layer = mesh.uv_layers.active or mesh.uv_layers.new(name="UVMap")
    spin = thing.matrix_world.to_3x3()
    for face in mesh.polygons:
        n = spin @ face.normal
        for i in face.loop_indices:
            at = thing.matrix_world @ mesh.vertices[mesh.loops[i].vertex_index].co
            if abs(n.z) >= max(abs(n.x), abs(n.y)):
                uv = (at.x, at.y)
            elif abs(n.x) > abs(n.y):
                uv = (at.y, at.z)
            else:
                uv = (at.x, at.z)
            layer.data[i].uv = (uv[0] / scale, uv[1] / scale)
    return thing


def triangles(things):
    return sum(len(f.vertices) - 2 for t in things for f in t.data.polygons)


def export(path, nodes, baked=False, lods=True):
    """Writes a file with a node for each name, joined from its things. `baked` gives it room for baked light."""
    path = ROOT / path
    path.parent.mkdir(parents=True, exist_ok=True)
    kept = []
    for name, things in nodes.items():
        for thing in things:
            if not thing.data.uv_layers:
                lay(thing)
        whole = join(things)
        whole.data.transform(whole.matrix_world)
        whole.matrix_world = Matrix.Identity(4)
        whole.name = whole.data.name = name
        layer = whole.data.color_attributes.get("Color")
        whole.data.color_attributes.active_color = layer
        kept.append(whole)
        print(f"{path.name}: {name} has {triangles([whole])} triangles, {len(whole.data.materials)} finishes")
    bpy.ops.object.select_all(action="DESELECT")
    for thing in kept:
        thing.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(path), export_format="GLB", use_selection=True, export_apply=True, export_vertex_color="ACTIVE",
                              export_all_vertex_colors=False, export_animations=False, export_yup=True, export_image_format="NONE")
    right_paints(path)
    _import_file(path, sorted({m.name for t in kept for m in t.data.materials}), baked, lods)
    return kept


def _import_file(path, materials, baked, lods):
    """Says how Godot should read the file, and which of the game's materials it uses."""
    note = Path(str(path) + ".import")
    links = []
    for name in materials:
        if (ROOT / f"art/materials/{name}.tres").exists():
            where = f"res://art/materials/{name}.tres"
            links.append(f'"{name}": {{\n"use_external/enabled": true,\n"use_external/fallback_path": "{where}",\n"use_external/path": "{where}"\n}}')
        elif not name.startswith("finish_") and "_r" not in name:
            sys.exit(f"{path.name}: there is no art/materials/{name}.tres")
    extra = '_subresources={\n"materials": {\n' + ",\n".join(links) + "\n}\n}" if links else "_subresources={}"
    known = {"meshes/light_baking": "2" if baked else "1", "meshes/lightmap_texel_size": "0.05", "meshes/generate_lods": str(lods).lower(), "animation/import": "false"}
    old = note.read_text() if note.exists() else ""
    head = old.split("[params]")[0] if "[params]" in old else f'[remap]\n\nimporter="scene"\nimporter_version=1\ntype="PackedScene"\n\n[deps]\n\nsource_file="res://{path.relative_to(ROOT)}"\n\n'
    note.write_text(head + "[params]\n\n" + "\n".join(f"{k}={v}" for k, v in known.items()) + "\n" + extra + "\n")


def look(path, at=(.4, .4, .8), to=(0, 0, 0), size=(640, 480), zoom=50, sun=3.0):
    """Draws what is in the scene to a picture, to check a shape before taking it to the game."""
    scene = bpy.context.scene
    for one in [t for t in scene.objects if t.name.startswith("Look")]:
        bpy.data.objects.remove(one)
    eye = bpy.data.objects.new("LookEye", bpy.data.cameras.new("LookEye"))
    eye.data.lens = zoom
    eye.data.clip_start = .005
    eye.location = game(*at)
    eye.rotation_euler = (game(*to) - game(*at)).to_track_quat("-Z", "Y").to_euler()
    lamp = bpy.data.objects.new("LookSun", bpy.data.lights.new("LookSun", "SUN"))
    lamp.data.energy = sun
    lamp.data.angle = .3
    lamp.rotation_euler = Euler((.7, .2, .6))
    for one in (eye, lamp):
        scene.collection.objects.link(one)
    scene.camera = eye
    world = scene.world or bpy.data.worlds.new("World")
    scene.world = world
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (.5, .55, .6, 1)
    # Show the colors of the points, which the game reads by itself.
    for one in bpy.data.materials:
        one.use_nodes = True
        nodes = one.node_tree.nodes
        if not one.get("own") and "Points" not in nodes:
            color = nodes.new("ShaderNodeVertexColor")
            color.name = "Points"
            color.layer_name = "Color"
            one.node_tree.links.new(color.outputs[0], nodes["Principled BSDF"].inputs["Base Color"])
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 24
    scene.cycles.use_denoising = False
    scene.render.threads_mode = "FIXED"
    scene.render.threads = 2
    scene.render.resolution_x, scene.render.resolution_y = size
    scene.render.filepath = str(Path(path).resolve())
    bpy.ops.render.render(write_still=True)
