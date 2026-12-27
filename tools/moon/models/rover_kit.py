"""What the rover's models share: paint with metal in its color's alpha, textures by name, dust and wear."""
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path[:0] = [str(ROOT / "tools/reststop/models"), str(ROOT / "tools/blender")]
import numpy as np
from parts import * # noqa: F403
import kit

PAINT, FOIL, QUILT, WEB, WIRE = "moon_rover_paint", "moon_rover_foil", "moon_rover_quilt", "moon_rover_web", "moon_rover_wire"
# Colors, and how much each is metal.
ALLOY, BRUSHED, BRIGHT, TUBE = ("#a9adac", .75), ("#8f9495", .85), ("#c9cdce", 1), ("#c6c8c3", .35)
WHITE, BLACK, RUBBER, SAGE, ORANGE = ("#dcdcd3", 0), ("#1c1e1f", .15), ("#26282a", 0), ("#7f947f", 0), ("#c4501d", .05)
TITANIUM, MIRROR, GLASS, CREAM = ("#8d8e89", .8), ("#2a3036", 1), ("#0c1013", .9), ("#d9d4c2", 0)
DUST = np.array(kit._linear("#8f8a80"))


def colors(mesh):
    layer = mesh.color_attributes.get("Color") or mesh.color_attributes.new("Color", "FLOAT_COLOR", "CORNER")
    out = np.empty(len(mesh.loops) * 4, "f")
    layer.data.foreach_get("color", out)
    return layer, out.reshape(-1, 4)


def set_colors(mesh, values):
    layer, _ = colors(mesh)
    layer.data.foreach_set("color", np.clip(values, 0, 1).astype("f").ravel())


def coat(thing, look, material=PAINT):
    """One color all over."""
    mesh = thing.data
    made = bpy.data.materials.get(material) or bpy.data.materials.new(material)
    mesh.materials.clear()
    mesh.materials.append(made)
    mesh.polygons.foreach_set("material_index", np.zeros(len(mesh.polygons), "i"))
    set_colors(mesh, np.tile([*kit._linear(look[0]), look[1]], (len(mesh.loops), 1)))
    return thing


def c(things, look, material=PAINT):
    """Coats what kit.py made. Takes one thing or a list."""
    if isinstance(things, (list, tuple)):
        return [coat(t, look, material) for t in things]
    return coat(things, look, material)


def fewer(thing, count):
    """At most this many triangles."""
    have = triangles([thing])
    if have > count:
        modify(thing, "DECIMATE", ratio=count / have)
    return thing


def places(mesh):
    """Where each corner is, in the game's axes."""
    at = np.empty(len(mesh.vertices) * 3, "f")
    mesh.vertices.foreach_get("co", at)
    index = np.empty(len(mesh.loops), "i")
    mesh.loops.foreach_get("vertex_index", index)
    at = at.reshape(-1, 3)[index]
    return np.stack([at[:, 0], at[:, 2], -at[:, 1]], 1)


def smear(thing, size=.5):
    """Lays the marks of wear on aslant, without seams: they have no pattern that would show a stretch."""
    mesh = thing.data
    at = places(mesh) / size
    layer = mesh.uv_layers.new(name="UVMap")
    layer.data.foreach_set("uv", np.stack([at[:, 0] + at[:, 2] * .62, at[:, 1] - at[:, 2] * .47], 1).astype("f").ravel())
    return thing


def ups(mesh):
    normals = np.empty(len(mesh.loops) * 3, "f")
    mesh.corner_normals.foreach_get("vector", normals)
    return normals.reshape(-1, 3)[:, 2]


def soft_noise(at, size):
    """Smooth noise from -1 to 1, the same for the same place."""
    p = at / size
    return (np.sin(p[:, 0] * 2.1 + np.sin(p[:, 1] * 1.7) * 1.3) + np.sin(p[:, 1] * 2.7 + np.sin(p[:, 2] * 1.9) * 1.6) + np.sin(p[:, 2] * 2.3 + np.sin(p[:, 0] * 2.9) * 1.2)) / 3


def finish(things, dust=(.55, .30, .05), reach=.10, strength=.55, rays=14):
    """Darkens what is shut in and lays dust on it: this much at the ground, at 0.6 m and at 1.2 m."""
    metal = {t.name: colors(t.data)[1][:, 3].copy() for t in things}
    shade(things, reach=reach, strength=strength, rays=rays)
    for t in things:
        _, value = colors(t.data)
        at = places(t.data)
        much = np.interp(at[:, 1], (0, .6, 1.2), dust) * (1 + .7 * soft_noise(at, .11)) + np.clip(ups(t.data), 0, 1) * dust[1] * .5
        much = np.clip(much, 0, .85)[:, None]
        value[:, :3] = value[:, :3] * (1 - much) + DUST * much
        value[:, 3] = metal[t.name] * (1 - much[:, 0])
        set_colors(t.data, value)
    return things


def loose(thing):
    """Its unconnected pieces, each a thing with a middle in the game's axes."""
    bpy.ops.object.select_all(action="DESELECT")
    thing.select_set(True)
    bpy.context.view_layer.objects.active = thing
    bpy.ops.mesh.separate(type="LOOSE")
    out = []
    for one in bpy.context.selected_objects:
        at = places(one.data)
        if len(at):
            one["low"], one["high"] = at.min(0).tolist(), at.max(0).tolist()
            out.append(one)
    return out


def middle(thing): return (np.array(thing["low"]) + np.array(thing["high"])) / 2


def move(things, how):
    """Moves every point: `how` takes and gives an array of places in the game's axes."""
    for t in things if isinstance(things, (list, tuple)) else [things]:
        mesh = t.data
        at = np.empty(len(mesh.vertices) * 3, "f")
        mesh.vertices.foreach_get("co", at)
        at = at.reshape(-1, 3)
        at = how(np.stack([at[:, 0], at[:, 2], -at[:, 1]], 1).astype(float))
        mesh.vertices.foreach_set("co", np.stack([at[:, 0], -at[:, 2], at[:, 1]], 1).astype("f").ravel())
        mesh.update()
    return things


def flip(things):
    """Turns the faces of mirrored things right side out."""
    for t in things:
        t.data.flip_normals()
    return things


def cable(path, radius, look, sides=6, smooth=5): return c(tube(path, radius, "#808080", sides=sides, smooth=smooth), look)


# The rover's own materials are in art/materials, so nothing has to be told about them.
