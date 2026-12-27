#!/usr/bin/env python3
"""Makes the crypt's sculpture out of free (CC0) scans: the four tomb figures, Saint Peter, the crucifix and small things.

  python3 tools/cathedral/crypt_scans.py [NAME...]        Writes art/models/cathedral_crypt_<name>/
  python3 tools/cathedral/crypt_scans.py --look NAME...   Also pictures of them, in out/models/

A tomb figure starts as a scan of a standing statue. It is taken off its base, laid on its back with a pillow
under its head, and given the color of alabaster. Each model is thinned out, and what the thinning loses is kept
in a picture of its slopes (a normal map). Sources are recorded in docs/assets.csv by hand.
Needs bpy (Blender as a module), Pillow, numpy and gltf-transform. See tools/assets/find_model.py.
"""
import math
import subprocess
import sys
from pathlib import Path

import bpy
import numpy as np
from mathutils import Matrix, Vector
from PIL import Image
from scipy.ndimage import gaussian_filter

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/assets"))
import find_model  # noqa: E402

CACHE = Path.home() / ".cache/skyrise-models/scans"
ALABASTER = (0.80, 0.755, 0.67)

# name: (id at Sketchfab, by way of Objaverse, and what to do with it)
#   high: its height in meters, once standing. turn: about its own height, so that it faces the front (-y in Blender)
#   feet: how much of the scan's height is base, and is cut away. lay: a tomb figure. faces, tex: how fine.
SCANS = {
    "arden": ("064ebb4ccf0a4a22b09a63c93ce9925d", {"high": 1.95, "lay": True, "faces": 7500, "hands": True}),
    "wray": ("7060550e6640460aa1b525f411acee7e", {"high": 1.95, "lay": True, "faces": 9500, "feet": 0.045, "nod": -0.09}),
    "lisle": ("b558c99b", {"high": 1.95, "lay": True, "faces": 12000, "feet": 0.02}),
    "margaret": ("e601c914626e422c83ca161bb300b0f0", {"high": 1.74, "lay": True, "faces": 7500, "feet": 0.105}),
    "peter": ("9e6b4da152f64fa1b4b0613a57318751", {"high": 1.62, "faces": 9000, "turn": -50}),
    "crucifix": ("d2404e52b2d144e18f0621903c98c06a", {"high": 1.75, "faces": 6500}),
    "saints": ("7101a4527e6747c0b05c057460d8c4be", {"wide": 1.96, "faces": 7000, "plain": (0.70, 0.665, 0.59)}),
    "altar_cross": ("c394785cdb6f4a01b4e804bd7c307ec9", {"high": 0.62, "faces": 3500, "tex": 512, "turn": 180, "gild": True, "rough": 0.36}),
    "shell": ("cc6dd7a13bda448e842a8d801fc3a759", {"high": 0.105, "faces": 700, "tex": 256, "plain": (0.86, 0.75, 0.64), "rough": 0.45}),
}


def fetch(start: str) -> Path:
    CACHE.mkdir(parents=True, exist_ok=True)
    about = next(m for m in find_model.objaverse() if m["id"].startswith("ov:" + start))
    path = CACHE / (about["id"][3:11] + ".glb")
    if not path.exists():
        path.write_bytes(find_model.get(find_model.OBJAVERSE + about["path"]))
    if b"draco" in path.read_bytes()[:200_000]:
        open_ = path.with_name(path.stem + "_open.glb")
        if not open_.exists():
            subprocess.run(["gltf-transform", "copy", path, open_], check=True, stdout=subprocess.DEVNULL)
        path = open_
    return path


def load(start: str) -> bpy.types.Object:
    """The whole scan as one mesh."""
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(fetch(start)))
    new = [o for o in bpy.data.objects if o not in before]
    shapes = [o for o in new if o.type == "MESH"]
    for shape in shapes:
        matrix = shape.matrix_world.copy()
        shape.parent = None
        shape.data.transform(matrix)
        shape.matrix_world = Matrix.Identity(4)
    for other in new:
        if other not in shapes:
            bpy.data.objects.remove(other)
    if len(shapes) > 1:
        bpy.ops.object.select_all(action="DESELECT")
        for shape in shapes:
            shape.select_set(True)
        bpy.context.view_layer.objects.active = shapes[0]
        bpy.ops.object.join()
    shape = shapes[0]
    weld(shape)
    return shape


def points(shape) -> np.ndarray:
    flat = np.empty(len(shape.data.vertices) * 3, np.float32)
    shape.data.vertices.foreach_get("co", flat)
    return flat.reshape(-1, 3)


def set_points(shape, p: np.ndarray) -> None:
    shape.data.vertices.foreach_set("co", p.astype(np.float32).ravel())
    shape.data.update()


def apply(shape, kind: str, **values) -> None:
    bpy.context.view_layer.objects.active = shape
    modifier = shape.modifiers.new("m", kind)
    for key, value in values.items():
        setattr(modifier, key, value)
    bpy.ops.object.modifier_apply(modifier=modifier.name)


def weld(shape) -> None:
    p = points(shape)
    apply(shape, "WELD", merge_threshold=float(np.ptp(p, axis=0).max()) * 1e-6)


def keep(shape, wanted: np.ndarray) -> None:
    """Keeps the triangles all of whose points are wanted."""
    import bmesh
    m = bmesh.new()
    m.from_mesh(shape.data)
    m.verts.ensure_lookup_table()
    bmesh.ops.delete(m, geom=[v for v, w in zip(m.verts, wanted) if not w], context="VERTS")
    m.to_mesh(shape.data)
    m.free()


def largest(shape, least=0.02) -> None:
    """Drops the crumbs a scan leaves lying about."""
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    edges = np.empty(len(shape.data.edges) * 2, np.int32)
    shape.data.edges.foreach_get("vertices", edges)
    edges = edges.reshape(-1, 2)
    n = len(shape.data.vertices)
    _, label = connected_components(coo_matrix((np.ones(len(edges)), (edges[:, 0], edges[:, 1])), (n, n)), directed=False)
    count = np.bincount(label)
    keep(shape, count[label] > count.max() * least)


def stand(shape, more: dict) -> None:
    """Faces the front, off its base, as tall as wanted, with its feet at 0 and its middle over the origin."""
    if "turn" in more:
        shape.data.transform(Matrix.Rotation(math.radians(more["turn"]), 4, "Z"))
    p = points(shape)
    low, high = p.min(0), p.max(0)
    if "feet" in more:
        line = low[2] + (high[2] - low[2]) * more["feet"]
        import bmesh
        m = bmesh.new()
        m.from_mesh(shape.data)
        cut = bmesh.ops.bisect_plane(m, geom=m.verts[:] + m.edges[:] + m.faces[:], plane_co=(0, 0, line), plane_no=(0, 0, 1), clear_inner=True)
        bmesh.ops.triangle_fill(m, use_beauty=True, use_dissolve=False, edges=[e for e in cut["geom_cut"] if isinstance(e, bmesh.types.BMEdge)], normal=(0, 0, -1))
        m.to_mesh(shape.data)
        m.free()
        largest(shape)
        p = points(shape)
        low, high = p.min(0), p.max(0)
    size = more["high"] / (high[2] - low[2]) if "high" in more else more["wide"] / (high[0] - low[0])
    set_points(shape, (p - [(low[0] + high[0]) / 2, (low[1] + high[1]) / 2, low[2]]) * size)


def close(shape) -> None:
    """Closes the cut ends, so that nobody sees into a sleeve or an arm."""
    import bmesh
    m = bmesh.new()
    m.from_mesh(shape.data)
    bmesh.ops.holes_fill(m, edges=[e for e in m.edges if e.is_boundary], sides=0)
    bmesh.ops.triangulate(m, faces=[f for f in m.faces if len(f.verts) > 4])
    m.to_mesh(shape.data)
    m.free()


def hands() -> bpy.types.Object:
    """The praying hands of Our Lady of Sorrows, for a bishop whose own were broken off."""
    lady = load(SCANS["margaret"][0])
    stand(lady, SCANS["margaret"][1])
    p = points(lady)
    x, y, z = p.T
    keep(lady, HANDS(x, y, z))
    largest(lady, 0.3)
    close(lady)
    return lady


def HANDS(x, y, z):
    return (x > -0.105) & (x < 0.185) & (z > 0.99) & (z < 1.32) & (y < np.where(z > 1.12, -0.045, -0.075)) & ~((np.abs(x - 0.04) > 0.095) & (z > 1.12))


def pillow(wide=0.62, deep=0.40, high=0.13) -> bpy.types.Object:
    """A cushion for the head, drawn in at its corners, with a cord round it and tassels."""
    n = 96
    u, v = np.meshgrid(np.linspace(-1, 1, n), np.linspace(-1, 1, n), indexing="ij")
    pull = 1 - 0.10 * (1 - np.abs(v) ** 2.5) * np.abs(u) ** 6, 1 - 0.10 * (1 - np.abs(u) ** 2.5) * np.abs(v) ** 6
    x, y = u * pull[0] * wide / 2, v * pull[1] * deep / 2
    puff = ((1 - np.abs(u) ** 3.2) * (1 - np.abs(v) ** 3.2)) ** 0.5
    puff *= 1 + 0.05 * np.sin(np.arctan2(v, u) * 11) * (u * u + v * v) - 0.18 * np.exp(-(u * u * 3 + v * v * 2)) # Pressed in where the head lies
    verts, faces = [], []
    for side in (1, -1):
        at = len(verts)
        verts += np.column_stack([x.ravel(), y.ravel(), (high / 2 + side * high / 2 * puff).ravel()]).tolist()
        for i in range(n - 1):
            for j in range(n - 1):
                a, b, c, d = at + i * n + j, at + (i + 1) * n + j, at + (i + 1) * n + j + 1, at + i * n + j + 1
                faces.append((a, b, c, d) if side > 0 else (d, c, b, a))
    data = bpy.data.meshes.new("pillow")
    data.from_pydata(verts, [], faces)
    shape = bpy.data.objects.new("pillow", data)
    bpy.context.collection.objects.link(shape)
    ring = [(x[i, j], y[i, j], high / 2) for i, j in [(i, 0) for i in range(n)] + [(n - 1, j) for j in range(n)] + [(i, n - 1) for i in range(n - 1, -1, -1)] + [(0, j) for j in range(n - 1, -1, -1)]]
    cord = bpy.data.curves.new("cord", "CURVE")
    cord.dimensions, cord.bevel_depth, cord.bevel_resolution = "3D", 0.009, 3
    line = cord.splines.new("POLY")
    line.points.add(len(ring) - 1)
    for q, r in zip(line.points, ring):
        q.co = (*r, 1)
    line.use_cyclic_u = True
    rope = bpy.data.objects.new("cord", cord)
    bpy.context.collection.objects.link(rope)
    parts = [shape, rope]
    for sx in (-1, 1): # Tassels
        for sy in (-1, 1):
            bpy.ops.mesh.primitive_cone_add(vertices=20, radius1=0.026, radius2=0.012, depth=0.075, location=(sx * (wide / 2 + 0.03), sy * (deep / 2 + 0.03), high / 2 - 0.02), rotation=(math.radians(-62 * sy), math.radians(62 * sx), 0))
            parts.append(bpy.context.object)
            bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=10, radius=0.017, location=(sx * (wide / 2 + 0.002), sy * (deep / 2 + 0.002), high / 2))
            parts.append(bpy.context.object)
    bpy.ops.object.select_all(action="DESELECT")
    for part in parts:
        part.select_set(True)
    bpy.context.view_layer.objects.active = rope
    bpy.ops.object.convert(target="MESH")
    bpy.context.view_layer.objects.active = shape
    bpy.ops.object.join()
    shape.data.polygons.foreach_set("use_smooth", [True] * len(shape.data.polygons))
    return shape


def join(a, b):
    bpy.ops.object.select_all(action="DESELECT")
    a.select_set(True), b.select_set(True)
    bpy.context.view_layer.objects.active = a
    bpy.ops.object.join()
    return a


def lay(shape, more: dict) -> None:
    """On its back, the head toward the game's -z (Blender's +y), sunk a little into the slab."""
    shape.data.transform(Matrix.Rotation(math.radians(-90), 4, "X"))
    p = points(shape)
    long = p[:, 1].max() - p[:, 1].min()
    p[:, 1] -= (p[:, 1].min() + p[:, 1].max()) / 2
    # The head is lifted a little onto the pillow, bending at the shoulders.
    t = np.clip((p[:, 1] - long * 0.24) / (long * 0.26), 0, 1)
    p[:, 2] += more.get("nod", 0.055) * t * t
    body = np.percentile(p[:, 2][np.abs(p[:, 1]) < long * 0.3], 2)
    p[:, 2] -= body + 0.012
    p[:, 2] = np.maximum(p[:, 2], -0.03)
    set_points(shape, p)
    under = pillow()
    head = p[p[:, 1] > long * 0.38]
    deep = 0.40
    q = points(under)
    q[:, 1] += long / 2 - deep * 0.42
    q[:, 0] += np.median(head[:, 0])
    low = np.percentile(head[:, 2], 1)
    q[:, 2] *= max(0.07, min(0.22, low + 0.05)) / 0.13
    set_points(under, q)
    join(shape, under)


def plain_material(shape, color=(0.7, 0.7, 0.7)):
    material = bpy.data.materials.new("plain")
    material.use_nodes = True
    material.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*color, 1)
    shape.data.materials.clear()
    shape.data.materials.append(material)


def bake(high, low, side: int, kinds: list[str], reach: float) -> dict[str, np.ndarray]:
    """Draws the fine mesh's looks into pictures for the plain one."""
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.render.threads_mode, scene.render.threads = "FIXED", 3
    scene.render.bake.use_selected_to_active = True
    scene.render.bake.cage_extrusion, scene.render.bake.max_ray_distance = reach, reach * 2.5
    scene.render.bake.margin = 8
    if scene.world is None:
        scene.world = bpy.data.worlds.new("w")
    scene.world.light_settings.distance = 0.25
    material = low.data.materials[0]
    tree = material.node_tree
    node = tree.nodes.new("ShaderNodeTexImage")
    tree.nodes.active = node
    made = {}
    for kind in kinds:
        picture = bpy.data.images.new(kind, side, side, float_buffer=False, is_data=kind == "NORMAL")
        node.image = picture
        bpy.ops.object.select_all(action="DESELECT")
        high.select_set(True), low.select_set(True)
        bpy.context.view_layer.objects.active = low
        scene.cycles.samples = {"NORMAL": 4, "AO": 48, "DIFFUSE": 4}[kind]
        if kind == "DIFFUSE":
            scene.render.bake.use_pass_direct = scene.render.bake.use_pass_indirect = False
            scene.render.bake.use_pass_color = True
        bpy.ops.object.bake(type=kind)
        flat = np.empty(side * side * 4, np.float32)
        picture.pixels.foreach_get(flat)
        made[kind] = flat.reshape(side, side, 4)[::-1, :, :3].copy()
    tree.nodes.remove(node)
    return made


def make(name: str) -> None:
    start, more = SCANS[name]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    high = load(start)
    stand(high, more)
    if more.get("hands"):
        given = hands()
        p = points(given)
        wider = 1 + 0.42 * np.clip((1.24 - p[:, 2]) / 0.2, 0, 1) # So that the arms come out of the sleeves
        p = np.column_stack([(p[:, 0] - 0.045) * wider + 0.005, p[:, 1] + 0.035, p[:, 2] + 0.035])
        set_points(given, p)
        high = join(high, given)
    if name == "saints":
        p = points(high) # A flat slab, cut square
        p[:, 1] -= np.percentile(p[:, 1], 50)
        set_points(high, p)
    if more.get("lay"):
        lay(high, more)
    if "plain" in more:
        plain_material(high)
    low = high.copy()
    low.data = high.data.copy()
    low.name = low.data.name = name
    bpy.context.collection.objects.link(low)
    while low.data.uv_layers:
        low.data.uv_layers.remove(low.data.uv_layers[0])
    if more.get("lay"): # Nobody sees what lies on the slab.
        p = points(low)
        keep(low, p[:, 2] > -0.02)
    low.data.calc_loop_triangles()
    apply(low, "DECIMATE", ratio=min(1, more["faces"] / len(low.data.loop_triangles)), use_collapse_triangulate=True)
    low.data.polygons.foreach_set("use_smooth", [True] * len(low.data.polygons))
    plain_material(low)
    bpy.ops.object.select_all(action="DESELECT")
    low.select_set(True)
    bpy.context.view_layer.objects.active = low
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.004)
    bpy.ops.object.mode_set(mode="OBJECT")
    side = more.get("tex", 1024)
    size = float(np.ptp(points(low), axis=0).max())
    colored = not (more.get("lay") or "plain" in more)
    got = bake(high, low, side, ["NORMAL", "AO"] + (["DIFFUSE"] if "plain" not in more else []), size * 0.012)
    shade = got["AO"].mean(2)
    if colored:
        color = got["DIFFUSE"] * (0.55 + 0.45 * shade[:, :, None])
    else:
        stone = np.array(more.get("plain", ALABASTER))
        dice = np.random.default_rng(3)
        cloud = sum(np.asarray(Image.fromarray(dice.random((k, k)).astype(np.float32)).resize((side, side), Image.BICUBIC)) / 2 ** i for i, k in enumerate((6, 14, 40))) / 1.75 - 0.5
        color = stone * (1 + 0.10 * cloud[:, :, None]) * np.clip(0.60 + 0.44 * shade, 0, 1.02)[:, :, None]
        if "DIFFUSE" in got: # The painted eyes and brows, as faint stains
            gray = got["DIFFUSE"].mean(2)
            drawn = (gray > 0.004).astype(np.float32)
            soft = gaussian_filter(gray, side / 40) / np.maximum(gaussian_filter(drawn, side / 40), 0.05)
            gray = np.where(drawn > 0, gray, soft)
            color = color * (1 + 0.55 * np.clip(gray / np.maximum(soft, 0.02) - 1, -0.34, 0.12))[:, :, None]
        color = color * (1 - (1 - shade[:, :, None]) * np.array([0.0, 0.05, 0.14])) # Warmer in the folds
    if more.get("gild"): # A dark wooden cross, gilded.
        gray = got["DIFFUSE"].mean(2)
        soft = gray / max(float(np.percentile(gray, 85)), 0.02)
        color = np.array([0.83, 0.60, 0.26]) * (np.clip(0.55 + 0.45 * soft, 0.4, 1.15) * (0.45 + 0.55 * shade))[:, :, None]
    folder = ROOT / "art/models" / f"cathedral_crypt_{name}"
    folder.mkdir(parents=True, exist_ok=True)
    for old in folder.iterdir():
        if old.suffix != ".import" and old.is_file():
            old.unlink()
    Image.fromarray((np.clip(color, 0, 1) * 255).astype(np.uint8)).save(folder / "color.jpg", quality=84, optimize=True)
    Image.fromarray((np.clip(got["NORMAL"], 0, 1) * 255).astype(np.uint8)).save(folder / "normal.jpg", quality=84, optimize=True)
    material = low.data.materials[0]
    material.name = f"crypt_{name}"
    tree = material.node_tree
    shader = tree.nodes["Principled BSDF"]
    shader.inputs["Roughness"].default_value = more.get("rough", 0.62)
    shader.inputs["Metallic"].default_value = 0.85 if more.get("gild") else 0.0
    for file, data in (("color", False), ("normal", True)):
        node = tree.nodes.new("ShaderNodeTexImage")
        node.image = bpy.data.images.load(str(folder / f"{file}.jpg"))
        if data:
            node.image.colorspace_settings.name = "Non-Color"
            slope = tree.nodes.new("ShaderNodeNormalMap")
            tree.links.new(node.outputs["Color"], slope.inputs["Color"])
            tree.links.new(slope.outputs["Normal"], shader.inputs["Normal"])
        else:
            tree.links.new(node.outputs["Color"], shader.inputs["Base Color"])
    bpy.data.objects.remove(high)
    bpy.ops.object.select_all(action="DESELECT")
    low.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(folder / f"cathedral_crypt_{name}.gltf"), export_format="GLTF_SEPARATE", use_selection=True, export_image_format="AUTO", export_keep_originals=True, export_animations=False)
    low.data.calc_loop_triangles()
    print("MADE", name, len(low.data.loop_triangles), "triangles,", sum(f.stat().st_size for f in folder.iterdir() if f.suffix != ".import") // 1024, "KB,", np.round(points(low).min(0), 3), np.round(points(low).max(0), 3))
    if "--look" in sys.argv:
        look(low, name)


def look(low, name: str) -> None:
    scene = bpy.context.scene
    scene.cycles.samples, scene.cycles.use_denoising = 16, True
    scene.render.resolution_x, scene.render.resolution_y = 640, 640
    tree = scene.world
    tree.use_nodes = True
    tree.node_tree.nodes["Background"].inputs[0].default_value = (0.5, 0.45, 0.4, 1)
    sun = bpy.data.objects.new("s", bpy.data.lights.new("s", "SUN"))
    sun.data.energy = 2.5
    camera = bpy.data.objects.new("c", bpy.data.cameras.new("c"))
    camera.data.type = "ORTHO"
    scene.collection.objects.link(sun), scene.collection.objects.link(camera)
    scene.camera = camera
    p = points(low)
    flat = SCANS[name][1].get("lay")
    middle, size = Vector((p.min(0) + p.max(0)) / 2), float(np.ptp(p, axis=0).max())
    views = [((1, -0.25, 0.55), 1.0, 0), ((0.45, -0.7, 0.8), 0.45, 0.28), ((0, 0.01, 1), 1.0, 0)] if flat else [((0, -1, 0.05), 1.0, 0), ((0.8, -1, 0.2), 1.0, 0), ((-0.5, -1, 0.1), 0.45, 0.3)]
    sheet = Image.new("RGB", (640 * 3, 640))
    for i, (way, wide, up) in enumerate(views):
        d = Vector(way).normalized()
        at = middle + (Vector((0, size * up, 0)) if flat else Vector((0, 0, size * up)))
        camera.location, camera.rotation_euler = at + d * 6, (-d).to_track_quat("-Z", "Y").to_euler()
        camera.data.ortho_scale = size * 1.05 * wide
        sun.rotation_euler = (-(d + Vector((-0.8, 0.3, 0.9)))).to_track_quat("-Z", "Y").to_euler()
        path = f"/tmp/crypt_look_{name}_{i}.png"
        scene.render.filepath = path
        bpy.ops.render.render(write_still=True)
        sheet.paste(Image.open(path).convert("RGB"), (i * 640, 0))
        Path(path).unlink()
    out = ROOT / "out/models"
    out.mkdir(parents=True, exist_ok=True)
    sheet.save(out / f"cathedral_crypt_{name}.jpg", quality=88)


if __name__ == "__main__":
    for each in [a for a in sys.argv[1:] if not a.startswith("--")] or SCANS:
        make(each)
