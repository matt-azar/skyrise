"""Shapes things in Blender, for models nobody gives away. Import it in a tools/assets/<floor>_<area>.py.

    from shape_kit import *

    start()
    body = box([0.6, 0.85, 0.6], [0, 0, 0], round=0.02)
    paint(body, "#e8e6e0", rough=0.35)
    door = lathe([[0, 0], [0.17, 0], [0.19, 0.02], [0.17, 0.04], [0.15, 0.03], [0, 0.01]])
    place(door, at=[0, 0.45, 0.3], turn=[90, 0, 0])
    paint(door, "#c8ccd0", rough=0.2, metal=1)
    save("laundry_washer", "Front-loading washer")

Everything is in the game's own directions: meters, +y up, +z to the front, and turns in degrees.
A shape's `at` is the middle of its underside, as in data/props. save() joins everything with the same
paint, bakes soft shadow into the corners (vertex colors), writes art/models/NAME/NAME.gltf with the
origin where you left it, and records it. Parts passed as save(..., parts={"Door": [door, handle]})
become nodes of their own, for a script to move, with their origin where place() last put the first one.

What makes a thing look made and not like blocks: edges that are rounded, panels with gaps between them,
seams, feet, screws and hinges, nothing perfectly straight if it is soft or old, and a texture
with some wear. Spend triangles on the outline. Needs bpy and Pillow: pip install bpy pillow.
"""
import builtins
import csv
import io
import json
import math
import random
from pathlib import Path

import bpy
import bmesh
from mathutils import Matrix, Quaternion, Vector, noise

ROOT = Path(__file__).resolve().parents[2]
round_ = builtins.round # Several shapes take `round`, for their edges.
TO_BLENDER = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))


def start(seed: int = 1) -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    random.seed(seed)


# Shapes. Points are kept in the game's directions until save().

def mesh(points: list, faces: list, name: str = "shape", smooth: float = 40) -> bpy.types.Object:
    """Any shape from its points and faces (counterclockwise from outside). Edges sharper than `smooth` degrees stay sharp."""
    data = bpy.data.meshes.new(name)
    data.from_pydata([tuple(p) for p in points], [], faces)
    data.validate()
    thing = bpy.data.objects.new(name, data)
    bpy.context.scene.collection.objects.link(thing)
    thing["smooth"] = smooth
    return thing


def box(size: list, at: list = (0, 0, 0), round: float = 0.004, steps: int = 2, turn: list = (0, 0, 0)) -> bpy.types.Object:
    x, y, z = (s / 2 for s in size)
    points = [(a * x, b * y + y, c * z) for a in (-1, 1) for b in (-1, 1) for c in (-1, 1)]
    thing = mesh(points, [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)], "box")
    if round > 0:
        soften(thing, min(round, min(size) * 0.49), steps)
    return place(thing, at, turn)


def lathe(outline: list, at: list = (0, 0, 0), sides: int = 32, turn: list = (0, 0, 0), sharp: float = 40) -> bpy.types.Object:
    """Spins [radius, height] points about the y axis. Runs upward on the outside, as in data/props."""
    points, faces, rings = [], [], []
    for radius, height in outline:
        if radius < 1e-6:
            rings.append([len(points)])
            points.append((0, height, 0))
        else:
            rings.append(list(range(len(points), len(points) + sides)))
            points += [(radius * math.sin(math.tau * i / sides), height, radius * math.cos(math.tau * i / sides)) for i in range(sides)]
    for low, high in zip(rings, rings[1:]):
        for i in range(sides):
            j = (i + 1) % sides
            face = [low[i % len(low)], low[j % len(low)], high[j % len(high)], high[i % len(high)]]
            face = list(dict.fromkeys(face))
            if len(face) > 2:
                faces.append(face)
    return place(mesh(points, faces, "lathe", sharp), at, turn)


def cylinder(radius: float, height: float, at: list = (0, 0, 0), round: float = 0.002, sides: int = 28, turn: list = (0, 0, 0)) -> bpy.types.Object:
    r = min(round, radius * 0.9, height * 0.45)
    if r <= 0:
        return lathe([[0, 0], [radius, 0], [radius, height], [0, height]], at, sides, turn)
    bend = [(r * (1 - math.cos(a)), r * (1 - math.sin(a))) for a in (0, math.pi / 4, math.pi / 2)]
    low = [[radius - x, y] for x, y in reversed([(r * (1 - math.sin(a)), r * (1 - math.cos(a))) for a in (0, math.pi / 4, math.pi / 2)][::-1])]
    high = [[radius - x, height - y] for x, y in bend]
    return lathe([[0, 0], *low, *high, [0, height]], at, sides, turn)


def tube(path: list, radius, sides: int = 12, closed: bool = False, steps: int = 4, caps: bool = True) -> bpy.types.Object:
    """A round bar through the points, curving smoothly. `radius` may be a list, one for each point. steps=1 keeps corners."""
    given = [Vector(p) for p in path]
    radii = list(radius) if isinstance(radius, (list, tuple)) else [radius] * len(given)
    count = len(given)
    line, thick = [], []
    for i in range(count if closed else count - 1):
        a, b, c, d = (given[k % count] if closed else given[max(0, min(count - 1, k))] for k in (i - 1, i, i + 1, i + 2))
        for step in range(steps):
            t = step / steps
            line.append(0.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3) if steps > 1 else b)
            thick.append(radii[i] + (radii[(i + 1) % count] - radii[i]) * t)
    if not closed:
        line.append(given[-1])
        thick.append(radii[-1])
    points, faces = [], []
    side = None
    total = len(line)
    for i, point in enumerate(line):
        ahead = (line[(i + 1) % total] if closed or i < total - 1 else point) - (line[i - 1] if closed or i > 0 else point)
        ahead.normalize()
        if side is None:
            side = ahead.orthogonal().normalized()
        side = (side - ahead * side.dot(ahead)).normalized()
        up = ahead.cross(side)
        points += [point + (side * math.cos(math.tau * k / sides) + up * math.sin(math.tau * k / sides)) * thick[i] for k in range(sides)]
    for i in range(total if closed else total - 1):
        n = (i + 1) % total
        faces += [(i * sides + k, i * sides + (k + 1) % sides, n * sides + (k + 1) % sides, n * sides + k) for k in range(sides)]
    if caps and not closed:
        faces += [tuple(reversed(range(sides))), tuple(range((total - 1) * sides, total * sides))]
    return mesh(points, faces, "tube", 50)


def slab(outline: list, thick: float, at: list = (0, 0, 0), round: float = 0.002, turn: list = (0, 0, 0), steps: int = 2) -> bpy.types.Object:
    """Cuts [x, y] points (counterclockwise) out of a sheet standing in the x-y plane, `thick` along z."""
    n = len(outline)
    points = [(x, y, -thick / 2) for x, y in outline] + [(x, y, thick / 2) for x, y in outline]
    faces = [tuple(reversed(range(n))), tuple(range(n, 2 * n))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
    thing = mesh(points, faces, "slab")
    if round > 0:
        soften(thing, round, steps, 50)
    return place(thing, at, turn)


def loft(rings: list, caps: bool = True, smooth: float = 60) -> bpy.types.Object:
    """Joins rings with the same number of [x, y, z] points, lowest first and each counterclockwise from above."""
    n = len(rings[0])
    faces = [(r * n + (i + 1) % n, r * n + i, (r + 1) * n + i, (r + 1) * n + (i + 1) % n)[::-1] for r in range(len(rings) - 1) for i in range(n)]
    if caps:
        faces += [tuple(range(n))[::-1], tuple(range((len(rings) - 1) * n, len(rings) * n))]
    thing = mesh([p for ring in rings for p in ring], faces, "loft", smooth)
    _outward(thing)
    return thing


def cushion(size: list, at: list = (0, 0, 0), plump: float = 0.5, turn: list = (0, 0, 0), cuts: int = 5) -> bpy.types.Object:
    """A stuffed box: a seat, pillow, sack or bun. `plump` from 0 (a box) to 1 (nearly an egg)."""
    thing = box([1, 1, 1], round=0)
    edit = bmesh.new()
    edit.from_mesh(thing.data)
    bmesh.ops.subdivide_edges(edit, edges=edit.edges, cuts=cuts, use_grid_fill=True)
    for vertex in edit.verts:
        p = Vector((vertex.co.x * 2, vertex.co.y * 2 - 1, vertex.co.z * 2))
        ball = Vector((p.x * math.sqrt(max(0, 1 - p.y ** 2 / 2 - p.z ** 2 / 2 + (p.y * p.z) ** 2 / 3)),
                       p.y * math.sqrt(max(0, 1 - p.z ** 2 / 2 - p.x ** 2 / 2 + (p.z * p.x) ** 2 / 3)),
                       p.z * math.sqrt(max(0, 1 - p.x ** 2 / 2 - p.y ** 2 / 2 + (p.x * p.y) ** 2 / 3))))
        p = p.lerp(ball, plump)
        vertex.co = (p.x * size[0] / 2, (p.y + 1) * size[1] / 2, p.z * size[2] / 2)
    edit.to_mesh(thing.data)
    edit.free()
    thing["smooth"] = 80
    return place(thing, at, turn)


def cloth(size: list, at: list, over: list, cells: int = 28, frames: int = 60, stiff: float = 0.3, thick: float = 0.003, pins=None) -> bpy.types.Object:
    """Drops a sheet of [x, z] meters from `at` onto the shapes in `over`, and keeps how it lands.
    `pins(x, z)` true holds a point where it is, for things that hang."""
    nx, nz = cells, max(2, round_(cells * size[1] / size[0]))
    points = [((i / nx - 0.5) * size[0], 0, (j / nz - 0.5) * size[1]) for j in range(nz + 1) for i in range(nx + 1)]
    faces = [(j * (nx + 1) + i, (j + 1) * (nx + 1) + i, (j + 1) * (nx + 1) + i + 1, j * (nx + 1) + i + 1) for j in range(nz) for i in range(nx)]
    sheet = mesh(points, faces, "cloth", 80)
    place(sheet, at)
    everything = [sheet, *over]
    for thing in everything:
        thing.data.transform(TO_BLENDER)
    for thing in over:
        thing.modifiers.new("hit", "COLLISION")
        thing.collision.thickness_outer = 0.004
        thing.collision.cloth_friction = 20
    fall = sheet.modifiers.new("fall", "CLOTH")
    fall.settings.quality = 8
    fall.settings.mass = 0.3
    fall.settings.tension_stiffness = fall.settings.compression_stiffness = 15 + 60 * stiff
    fall.settings.bending_stiffness = 4 * stiff
    fall.collision_settings.distance_min = 0.004
    fall.collision_settings.use_self_collision = True
    fall.collision_settings.self_distance_min = 0.004
    if pins:
        group = sheet.vertex_groups.new(name="pins")
        group.add([k for k, p in enumerate(points) if pins(p[0], p[2])], 1.0, "REPLACE")
        fall.settings.vertex_group_mass = "pins"
    fall.point_cache.frame_end = frames
    for frame in range(1, frames + 1):
        bpy.context.scene.frame_set(frame)
    settled = bpy.data.meshes.new_from_object(sheet.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    sheet.modifiers.clear()
    sheet.data = settled
    if thick:
        solid = sheet.modifiers.new("thick", "SOLIDIFY")
        solid.thickness = thick
        solid.offset = 0
        apply(sheet)
    for thing in over:
        thing.modifiers.clear()
    for thing in everything:
        thing.data.transform(TO_BLENDER.inverted())
    return sheet


# Changes to a shape.

def place(thing: bpy.types.Object, at: list = (0, 0, 0), turn: list = (0, 0, 0), scale=1.0) -> bpy.types.Object:
    """Turns a shape about its origin (y, then x, then z, as Godot does), then moves it."""
    x, y, z = (math.radians(v) for v in turn)
    sizes = Vector((scale,) * 3) if isinstance(scale, (int, float)) else Vector(scale)
    turned = Matrix.Rotation(y, 4, "Y") @ Matrix.Rotation(x, 4, "X") @ Matrix.Rotation(z, 4, "Z")
    thing.data.transform(Matrix.Translation(Vector(at)) @ turned @ Matrix.Diagonal((*sizes, 1)))
    thing["origin"] = list(at)
    return thing


def copy(thing: bpy.types.Object, at: list = (0, 0, 0), turn: list = (0, 0, 0), scale=1.0) -> bpy.types.Object:
    twin = thing.copy()
    twin.data = thing.data.copy()
    bpy.context.scene.collection.objects.link(twin)
    return place(twin, at, turn, scale)


def bend(thing: bpy.types.Object, change) -> bpy.types.Object:
    """Moves every point by change(x, y, z), which gives the new [x, y, z]."""
    for vertex in thing.data.vertices:
        vertex.co = change(*vertex.co)
    thing.data.update()
    return thing


def rough_up(thing: bpy.types.Object, amount: float, grain: float = 0.05, seed: float = 0) -> bpy.types.Object:
    """Dents a shape by up to `amount` meters, in lumps about `grain` meters wide. Cut it finer first."""
    for vertex in thing.data.vertices:
        p = vertex.co / grain + Vector((seed * 7.3, seed * 3.1, seed))
        vertex.co += Vector(noise.noise_vector(p)) * amount
    thing.data.update()
    return thing


def finer(thing: bpy.types.Object, cuts: int = 2, soft: bool = False) -> bpy.types.Object:
    """Cuts every face into smaller ones, and with `soft` rounds the whole shape."""
    more = thing.modifiers.new("finer", "SUBSURF")
    more.levels = more.render_levels = cuts
    more.subdivision_type = "CATMULL_CLARK" if soft else "SIMPLE"
    return apply(thing)


def soften(thing: bpy.types.Object, radius: float, steps: int = 2, angle: float = 30) -> bpy.types.Object:
    """Rounds the edges sharper than `angle`."""
    edge = thing.modifiers.new("soften", "BEVEL")
    edge.width = radius
    edge.segments = steps
    edge.limit_method = "ANGLE"
    edge.angle_limit = math.radians(angle)
    edge.harden_normals = False
    return apply(thing)


def cut(thing: bpy.types.Object, *holes: bpy.types.Object) -> bpy.types.Object:
    """Takes the holes out of a shape, and the hole shapes away."""
    for hole in holes:
        take = thing.modifiers.new("cut", "BOOLEAN")
        take.operation = "DIFFERENCE"
        take.solver = "EXACT"
        take.object = hole
        apply(thing)
        bpy.data.objects.remove(hole)
    return thing


def thin(thing: bpy.types.Object, faces: int) -> bpy.types.Object:
    """Leaves about that many triangles."""
    thing.data.calc_loop_triangles()
    now = len(thing.data.loop_triangles)
    if now > faces:
        less = thing.modifiers.new("thin", "DECIMATE")
        less.ratio = faces / now
        apply(thing)
    return thing


def apply(thing: bpy.types.Object) -> bpy.types.Object:
    bpy.context.view_layer.update()
    data = bpy.data.meshes.new_from_object(thing.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    thing.modifiers.clear()
    thing.data = data
    return thing


def _outward(thing: bpy.types.Object) -> None:
    edit = bmesh.new()
    edit.from_mesh(thing.data)
    bmesh.ops.recalc_face_normals(edit, faces=edit.faces)
    edit.to_mesh(thing.data)
    edit.free()


# Surfaces.

def paint(things, color: str = "#ffffff", rough: float = 0.6, metal: float = 0.0, glow: float = 0.0, texture: str = "", tile: float = 0.5,
          clear: float = 0.0, fit: str = "box") -> None:
    """Colors one shape or a list. `texture` is a folder in art/textures, used where it is instead of copied:
    its color, normal, arm or roughness are laid from the side each face looks at, one copy every `tile` meters.
    fit="keep" uses the shape's own UVs. `clear` from 0 to 1 is glass."""
    key = json.dumps([color, rough, metal, glow, texture, clear])
    surface = next((m for m in bpy.data.materials if m.get("key") == key), None)
    if surface is None:
        surface = bpy.data.materials.new((texture.split("/")[-1] or "paint") + "_" + color.lstrip("#"))
        surface["key"] = key
        surface["texture"] = texture
        surface.use_nodes = True
        shader = surface.node_tree.nodes["Principled BSDF"]
        shader.inputs["Base Color"].default_value = (*[_linear(int(color[i:i + 2], 16) / 255) for i in (1, 3, 5)], 1)
        shader.inputs["Roughness"].default_value = rough
        shader.inputs["Metallic"].default_value = metal
        if glow:
            shader.inputs["Emission Color"].default_value = shader.inputs["Base Color"].default_value
            shader.inputs["Emission Strength"].default_value = glow
        if clear:
            shader.inputs["Alpha"].default_value = 1 - clear
            surface.surface_render_method = "BLENDED"
        surface.use_backface_culling = True
    for thing in things if isinstance(things, (list, tuple)) else [things]:
        thing.data.materials.clear()
        thing.data.materials.append(surface)
        if fit == "box":
            _lay(thing, tile)


def _linear(value: float) -> float:
    return value / 12.92 if value <= 0.04045 else ((value + 0.055) / 1.055) ** 2.4


def _lay(thing: bpy.types.Object, tile: float) -> None:
    data = thing.data
    while data.uv_layers:
        data.uv_layers.remove(data.uv_layers[0])
    places = data.uv_layers.new(name="UVMap")
    for face in data.polygons:
        way = max(range(3), key=lambda i: abs(face.normal[i]))
        for loop in face.loop_indices:
            p = data.vertices[data.loops[loop].vertex_index].co
            places.data[loop].uv = ((p.x, p.y) if way == 2 else (p.z, p.y) if way == 0 else (p.x, p.z))
            places.data[loop].uv = places.data[loop].uv / tile


# Saving.

def save(name: str, description: str, faces: int = 0, shade: float = 0.7, parts: dict | None = None, made_by: str = "") -> None:
    """Writes the model. `shade` from 0 to 1 is how dark the corners get, and `faces` thins it."""
    import sys
    parts = parts or {}
    named = {thing for group in parts.values() for thing in group}
    rest = [thing for thing in bpy.context.scene.objects if thing.type == "MESH" and thing not in named]
    groups = ({name: rest} if rest else {}) | parts
    everything = [thing for group in groups.values() for thing in group]
    for thing in everything:
        if not thing.data.materials:
            paint(thing)
        thing.data.transform(TO_BLENDER)
        thing.data.shade_smooth()
        thing.data.set_sharp_from_angle(angle=math.radians(thing.get("smooth", 40)))
        flat = thing.modifiers.new("flat", "WEIGHTED_NORMAL") # Keeps the light even across flat faces with rounded edges.
        flat.keep_sharp = True
        apply(thing)
    if shade > 0:
        _shade(everything, shade)
    joined = []
    for title, group in groups.items():
        origin = TO_BLENDER @ Vector(group[0].get("origin", (0, 0, 0))) if title != name else Vector((0, 0, 0))
        with bpy.context.temp_override(active_object=group[0], object=group[0], selected_editable_objects=group, selected_objects=group):
            if len(group) > 1:
                bpy.ops.object.join()
        whole = group[0]
        whole.name = title
        whole.data.transform(Matrix.Translation(-origin))
        whole.location = origin
        joined.append(whole)
    count = 0
    for whole in joined:
        whole.data.calc_loop_triangles()
        count += len(whole.data.loop_triangles)
    if faces and count > faces:
        for whole in joined:
            thin(whole, max(12, int(len(whole.data.loop_triangles) * faces / count)))
    folder = ROOT / "art/models" / name
    folder.mkdir(parents=True, exist_ok=True)
    for old in folder.iterdir():
        if old.suffix != ".import":
            old.unlink()
    path = folder / f"{name}.gltf"
    bpy.ops.export_scene.gltf(filepath=str(path), export_format="GLTF_SEPARATE", export_animations=False, export_extras=False,
                              export_vertex_color="ACTIVE" if shade > 0 else "NONE", export_all_vertex_colors=False)
    _textures(path)
    maker = made_by or str(Path(sys.argv[0]).resolve().relative_to(ROOT))
    table = ROOT / "docs/assets.csv" # Adds one line and leaves the others as they are. Some files there have several.
    lines = [line for line in table.read_text(encoding="utf-8").splitlines() if not line.startswith(f"art/models/{name}/,")]
    text = io.StringIO()
    csv.writer(text, lineterminator="").writerow([f"art/models/{name}/", f"{description}, made by {maker}", "Made for Skyrise", "Skyrise", "Own work"])
    table.write_text("\n".join([*lines, text.getvalue()]) + "\n", encoding="utf-8")
    total = sum(len(w.data.loop_triangles) for w in joined if not w.data.calc_loop_triangles())
    size = sum(p.stat().st_size for p in folder.iterdir() if p.suffix != ".import") // 1024
    print(f"{name}: {total} triangles, {len(joined)} parts, {size} KB")


def _shade(things: list, strength: float) -> None:
    """Soft shadow in the corners, kept in the points' colors. Needs no texture."""
    from mathutils.bvhtree import BVHTree
    points, faces = [], []
    for thing in things:
        start_at = len(points)
        points += [v.co.copy() for v in thing.data.vertices]
        faces += [tuple(start_at + i for i in face.vertices) for face in thing.data.polygons]
    tree = BVHTree.FromPolygons(points, faces)
    size = max(max(p[i] for p in points) - min(p[i] for p in points) for i in range(3))
    reach = min(0.4, size * 0.35)
    rays = []
    for i in range(40): # Spread evenly over half a ball.
        up = math.sqrt((i + 0.5) / 40)
        round_about = i * 2.39996
        flat = math.sqrt(1 - up * up)
        rays.append(Vector((flat * math.cos(round_about), flat * math.sin(round_about), up)))
    for thing in things:
        data = thing.data
        while data.color_attributes:
            data.color_attributes.remove(data.color_attributes[0])
        colors = data.color_attributes.new("Color", "FLOAT_COLOR", "CORNER")
        known = {}
        for face in data.polygons:
            for loop in face.loop_indices:
                corner = data.loops[loop]
                normal = Vector(corner.normal)
                key = (corner.vertex_index, *(round_(v, 2) for v in normal))
                if key not in known:
                    turn: Quaternion = Vector((0, 0, 1)).rotation_difference(normal)
                    here = data.vertices[corner.vertex_index].co.lerp(face.center, 0.02) + normal * 0.0015
                    dark = 0.0
                    for ray in rays:
                        hit = tree.ray_cast(here, turn @ ray, reach)
                        if hit[0] is not None:
                            dark += 1 - hit[3] / reach
                    known[key] = 1 - strength * min(1, dark / len(rays) * 1.3)
                light = known[key]
                colors.data[loop].color = (light, light, light, 1)
        data.color_attributes.active_color = colors


def _textures(path: Path) -> None:
    """Points each surface at the pictures in art/textures, so that models share them."""
    model = json.loads(path.read_text())
    images, numbers = [], {}

    def number(file: Path) -> int:
        if file not in numbers:
            numbers[file] = len(images)
            images.append({"uri": "../../textures/" + str(file.relative_to(ROOT / "art/textures")),
                           "mimeType": "image/jpeg" if file.suffix == ".jpg" else "image/" + file.suffix[1:]})
        return numbers[file]

    by_name = {m.name: m.get("texture", "") for m in bpy.data.materials}
    for surface in model.get("materials", []):
        folder = by_name.get(surface["name"], "")
        surface.pop("doubleSided", None)
        if not folder:
            continue
        kinds = {file.stem: file for file in (ROOT / "art/textures" / folder).iterdir() if file.suffix in (".jpg", ".png", ".webp")}
        plain = surface.setdefault("pbrMetallicRoughness", {})
        if "color" in kinds:
            plain["baseColorTexture"] = {"index": number(kinds["color"])}
        if "normal" in kinds:
            surface["normalTexture"] = {"index": number(kinds["normal"])}
        if "arm" in kinds: # Roughness in green and metal in blue, multiplied by the paint's.
            plain["metallicRoughnessTexture"] = {"index": number(kinds["arm"])}
            surface["occlusionTexture"] = {"index": number(kinds["arm"])}
            plain["roughnessFactor"] = 1.0
            plain["metallicFactor"] = 1.0 if plain.get("metallicFactor", 1.0) > 0 else 0.0
    if images:
        model["images"] = images
        model["textures"] = [{"source": i, "sampler": 0} for i in range(len(images))]
        model["samplers"] = [{"magFilter": 9729, "minFilter": 9987, "wrapS": 10497, "wrapT": 10497}]
    _use_colors(model)
    path.write_text(json.dumps(model, separators=(",", ":")))


def _use_colors(model: dict) -> None:
    """Godot leaves the points' colors out of the first surface of each mesh. A mesh that no part
    uses, whose first surface is there twice, makes it use them in every material."""
    shapes = [shape for whole in model.get("meshes", []) for shape in whole["primitives"]]
    used = sorted({shape["material"] for shape in shapes if "COLOR_0" in shape["attributes"] and "material" in shape})
    if used:
        least = min((shape for shape in shapes if "COLOR_0" in shape["attributes"]), key=lambda shape: model["accessors"][shape["indices"]]["count"])
        model["meshes"].append({"name": "colors", "primitives": [{**least, "material": i} for i in [used[0], *used]]})
