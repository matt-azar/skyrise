"""What Concourse D's model scripts share: its finishes, and paint on the game's own grains."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "blender"))
from kit import *  # noqa: F401,F403
import kit

ALUMINUM = "#a3a39f r0.4 m0.55"
CHROME = "#b8b9b6 r0.25 m0.8"
DARK = "#1c1d1f r0.5"
RUBBER = "#0e0e0f r0.8"
YELLOW = "#f4b80c r0.5"
PANEL = "#cfcabb"


def on(thing, name, tone):
    """Covers a thing with one of the game's materials, in a color of its own."""
    kit.paint(thing, name)
    return tint(thing, lambda at, color: Vector(kit._linear(tone)))


def wear(thing, where, tone, amount):
    """Lets another color through: `where(place)` gives how much, from 0 to 1."""
    worn = Vector(kit._linear(tone))
    return tint(thing, lambda at, color: color.lerp(worn, amount * max(0.0, min(1.0, where(at)))))


def panel(size, at, name, tone, r=.004, turn=(0, 0, 0), steps=1):
    """A box with slightly rounded edges in one of the game's materials."""
    thing = box(size, at, "#ffffff", r=r, turn=turn, steps=steps)
    return on(thing, name, tone)


def seen(path, **how):
    """`look`, with the colors of the points shown on the game's materials too."""
    for one in kit.bpy.data.materials:
        one.use_nodes = True
        nodes = one.node_tree.nodes
        if one.name.startswith("airport_") and "Points" not in nodes:
            color = nodes.new("ShaderNodeVertexColor")
            color.name = "Points"
            color.layer_name = "Color"
            one.node_tree.links.new(color.outputs[0], nodes["Principled BSDF"].inputs["Base Color"])
    look(path, **how)


def grid(rows, finish, closed=False, crease=40):
    """A skin over rows of places in the game's axes, each row with as many as the others."""
    mesh = kit.bpy.data.meshes.new("grid")
    wide = len(rows[0])
    faces = []
    for i in range(len(rows) - 1):
        for j in range(wide if closed else wide - 1):
            k = (j + 1) % wide
            faces.append((i * wide + j, i * wide + k, (i + 1) * wide + k, (i + 1) * wide + j))
    mesh.from_pydata([game(*p) for row in rows for p in row], [], faces)
    thing = kit._add("grid", mesh, finish if finish.startswith("#") else "#ffffff")
    if not finish.startswith("#"):
        kit.paint(thing, finish)
    tidy(thing)
    return sharpen(thing, crease)


def bolt(at, turn, size=.005, tone=ALUMINUM):
    """A small round head."""
    return lathe([(0, size * .5), (size * .7, size * .42), (size, 0)], tone, at=at, turn=turn, sides=8)


def skirting(outline_, y0, y1, finish):
    """A wall of no thickness that follows a flat outline of (x, z)."""
    return grid([[(x, y, z) for x, z in outline_] for y in (y0, y1)], finish, closed=True, crease=50)


def frame_of(wide, tall, thick, deep, at, finish, r=.004, turn=(0, 0, 0)):
    """A flat frame around an opening of wide by tall, facing +Z."""
    return cut_out(rounded(wide + 2 * thick, tall + 2 * thick, min(.02, thick), steps=2), deep, finish, at=at, turn=turn, r=r, holes=[rounded(wide, tall, .006, steps=2)])


def facing(thing, way):
    """Turns every face of a flat thing one way."""
    flat = kit.bmesh.new()
    flat.from_mesh(thing.data)
    spin = thing.matrix_world.to_3x3()
    kit.bmesh.ops.reverse_faces(flat, faces=[f for f in flat.faces if (spin @ f.normal).dot(game(*way)) < 0])
    flat.to_mesh(thing.data)
    flat.free()


def toward(thing, at):
    """Turns every face to a place, as in a bowl."""
    flat = kit.bmesh.new()
    flat.from_mesh(thing.data)
    to = game(*at)
    kit.bmesh.ops.reverse_faces(flat, faces=[f for f in flat.faces if (to - f.calc_center_median()).dot(f.normal) < 0])
    flat.to_mesh(thing.data)
    flat.free()


def few(things):
    """Brings one node's finishes down to a handful, because each is a draw: metal, plastic, rubber and glass."""
    kinds = {}
    for thing in things:
        name = thing.data.materials[0].name
        if not name.startswith("finish_"):
            continue
        rough, metal = int(name[8:].split("_")[0]), int(name.split("_m")[1])
        kind = "r0.4 m0.55" if metal else "r0.15" if rough < 20 else "r0.45" if rough < 70 else "r0.8"
        kinds.setdefault(kind, []).append(thing)
    if "r0.45" in kinds and kit.triangles(kinds.get("r0.8", [])) < 260:
        kinds["r0.45"] += kinds.pop("r0.8", [])
    for kind, mine in kinds.items():
        for thing in mine:
            thing.data.materials[0] = kit.material("#ffffff " + kind)[0]


def finish(nodes, path, reach=.06, strength=.5, rays=10, baked=False, plain=()):
    """Shades each node by itself, joins it and writes the file. Nodes named in `plain` keep their clean colors."""
    for name, things in nodes.items():
        few(things)
        if name not in plain:
            flat = [one for one in things if one.get("clean")]
            before = [[tuple(c.color) for c in one.data.color_attributes["Color"].data] for one in flat]
            shade(things, reach=reach, strength=strength, rays=rays)
            for one, colors in zip(flat, before):
                for corner, color in zip(one.data.color_attributes["Color"].data, colors):
                    corner.color = color
    if sys.argv[1:]:
        shown = {}
        across = 0
        for name, things in nodes.items():
            whole = join(things)
            whole.data.transform(whole.matrix_world)
            whole.matrix_world = Matrix.Identity(4)
            box_ = [Vector(c) for c in whole.bound_box]
            wide = max(c.x for c in box_) - min(c.x for c in box_)
            whole.matrix_world = Matrix.Translation(game(across - min(c.x for c in box_), 0, 0))
            across += wide + .25
            shown[name] = [whole]
        tall = max(c[2] for t in shown.values() for c in t[0].bound_box)
        view = float(sys.argv[2]) if sys.argv[2:] else 25
        far = max(across * .95, tall * 1.7)
        seen(sys.argv[1], at=(across / 2 + math.sin(math.radians(view)) * far, tall * .9 + far * .22, math.cos(math.radians(view)) * far + .3), to=(across / 2 - .1, tall * .45, 0), size=(1500, 800), zoom=36)
        for things in shown.values():
            things[0].matrix_world = Matrix.Identity(4)
        nodes = shown
    export(path, nodes, baked=baked)
