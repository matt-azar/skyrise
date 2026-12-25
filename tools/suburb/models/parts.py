"""What the models of Evening Acres share: their paints, wood with a grain, cloth and small hardware."""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "tools/blender"))
import kit
from kit import *  # noqa: F403

TRIM = "#f3f0e7 r0.5"
WHITE = "#f0ece0 r0.5"
CHINA = "#f3f1ea r0.2"
STEEL = "#c9ccce r0.3 m0.9"
BRASS = "#c9a254 r0.3 m0.9"
IRON = "#26282d r0.5"
BLACK = "#1f1d1b r0.5"
GAP = "#2a2520 r0.9"
DARK = "#0e0c0a r0.3 m0.9" # A hole in something of metal, without a finish of its own.

# Tones of the one wood texture, as the colors it is multiplied by.
OAK, WALNUT, PINE, CARD = (.97, .82, .62), (.42, .29, .2), (1, .97, .8), (.9, .72, .5)


def wood(thing, tone=OAK, along=None):
    """Lays the wood's grain along the longest side, or along x, y or z."""
    mesh = thing.data
    own = [mesh.vertices[i].co for i in range(len(mesh.vertices))]
    spans = [max(c[k] for c in own) - min(c[k] for c in own) for k in range(3)]
    way = {"x": 0, "z": 1, "y": 2}[along] if along else spans.index(max(spans))
    a, c = [k for k in range(3) if k != way]
    layer = mesh.uv_layers.active or mesh.uv_layers.new(name="UVMap")
    slip = (sum(thing.matrix_world.translation) * 7.13) % 1
    for face in mesh.polygons:
        side = a if abs(face.normal[a]) < abs(face.normal[c]) else c
        for i in face.loop_indices:
            at = mesh.vertices[mesh.loops[i].vertex_index].co
            if abs(face.normal[way]) > .8:
                layer.data[i].uv = (at[a] + slip, at[c])
            else:
                layer.data[i].uv = (at[side] + slip, at[way] + slip * 3)
    paint(thing, "suburb_wood")
    return tint(thing, lambda at, color: tone)


def cloth(thing, color, scale=1.0):
    """Woven stuff of a color."""
    lay(thing, scale)
    paint(thing, "suburb_fabric")
    tone = kit._linear(color)
    return tint(thing, lambda at, old: tone)


def board(size, at, tone=OAK, r=.004, turn=(0, 0, 0), along=None):
    return wood(box(size, at, "#ffffff", r=r, turn=turn, steps=1), tone, along)


def pillow(size, at, finish, puff=.35, turn=(0, 0, 0), cuts=5, seam=None):
    """A stuffed cushion: full in the middle and pinched toward its seam."""
    thing = box(size, (0, 0, 0), finish, r=min(size) * .3, steps=3)
    modify(thing, "SUBSURF", levels=1, subdivision_type="SIMPLE")
    w, h, d = size

    def swell(p):
        u, v, t = 2 * p.x / w, 2 * (p.y - h / 2) / h, 2 * p.z / d
        full = (1 - u * u * .9) * (1 - t * t * .9)
        return Vector((p.x * (1 - .04 * v * v), h / 2 + (p.y - h / 2) * (1 - puff + puff * 1.6 * max(full, 0) ** .5), p.z * (1 - .04 * v * v)))
    bend(thing, swell)
    thing.data.shade_smooth()
    thing.matrix_world = Matrix.Translation(game(*at)) @ turned(*turn)
    bpy.context.view_layer.update()
    return thing


def screw(at, finish=BRASS, r=.004, turn=(90, 0, 0)):
    return lathe([(r, 0), (r, .0008), (r * .6, .0016), (0, .002)], finish, at, turn, sides=8)


def molding(path, profile, finish, close=False):
    """Runs a profile of (out, up) along places in the game's axes that lie level or stand in a wall.
    `path` is a list of (place, the way that is out there)."""
    dots, faces, n = [], [], len(profile)
    for place, out, up in path:
        for o, u in profile:
            at = Vector(place) + Vector(out) * o + Vector(up) * u
            dots.append(game(*at))
    rows = len(path)
    for i in range(rows if close else rows - 1):
        j = (i + 1) % rows
        for k in range(n - 1):
            faces.append((i * n + k, j * n + k, j * n + k + 1, i * n + k + 1))
    mesh = bpy.data.meshes.new("molding")
    mesh.from_pydata(dots, [], faces)
    thing = kit._add("molding", mesh, finish)
    tidy(thing)
    return sharpen(thing, 30)


def frame_round(w, h, y, z, profile, finish, x=0.0, filled=False):
    """A molding around a rectangle standing in a wall that faces +z. The profile is (inward, forward).
    `filled` closes the middle at the profile's last height."""
    dots, faces, n = [], [], len(profile)
    for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        for o, f in profile:
            dots.append(game(x + sx * (w / 2 - o), y + sy * (h / 2 - o), z + f))
    for i in range(4):
        j = (i + 1) % 4
        for k in range(n - 1):
            faces.append((i * n + k, j * n + k, j * n + k + 1, i * n + k + 1))
    if filled:
        faces.append([i * n + n - 1 for i in range(4)])
    mesh = bpy.data.meshes.new("frame")
    mesh.from_pydata(dots, [], faces)
    # Outward is toward +z on the whole.
    thing = kit._add("frame", mesh, finish)
    tidy(thing)
    if sum(f.normal.y * f.area for f in thing.data.polygons) > 0:
        thing.data.flip_normals()
    return sharpen(thing, 25)


def raised_panel(w, h, x, y, z, finish, deep=.007, rim=.012, lift=.004):
    """A panel sunk in a door's face at z, with its middle raised again. Laid just over the face."""
    return frame_round(w, h, y, z, [(0, .0008), (.003, .004), (.007, .004), (rim, -deep * 0 + .0006), (rim + .012, .0006), (rim + .045, lift)], finish, x, True)


def knob(at, finish=BRASS, r=.014, turn=(90, 0, 0), sides=14):
    return lathe([(r * .75, 0), (r * .75, .002), (r * .4, .005), (r * .4, .011), (r * .85, .014), (r, .019), (r * .85, .025), (r * .4, .0285), (0, .029)], finish, at, turn, sides=sides)


def rough(paint_text, r):
    return paint_text.split(" r")[0] + f" r{r}"


def ring(w, d, r, y, x=0.0, z=0.0, steps=4):
    """A level rectangle with round corners, as places in the game's axes, to loft between."""
    return [(px, y, pz) for px, pz in rounded(w, d, min(r, w / 2 - 1e-4, d / 2 - 1e-4), x, z, steps)]


def oval(w, d, y, x=0.0, z=0.0, sides=28, egg=0.0):
    """A level oval. `egg` makes it longer toward +z."""
    return [(x + w / 2 * math.cos(a), y, z + d / 2 * math.sin(a) * (1 + (egg if math.sin(a) > 0 else -egg))) for a in (math.tau * i / sides for i in range(sides))]


def loft(rings, finish, at=(0, 0, 0), turn=(0, 0, 0), low=False, high=False, crease=38):
    """Skin between rings of equally many places. `low` and `high` close the first and the last."""
    n, dots, faces = len(rings[0]), [game(*p) for r in rings for p in r], []
    for k in range(len(rings) - 1):
        for i in range(n):
            j = (i + 1) % n
            faces.append((k * n + i, k * n + j, (k + 1) * n + j, (k + 1) * n + i))
    if low:
        faces.append(list(range(n)))
    if high:
        faces.append([(len(rings) - 1) * n + i for i in range(n)])
    mesh = bpy.data.meshes.new("loft")
    mesh.from_pydata(dots, [], faces)
    thing = kit._add("loft", mesh, finish, at, turn)
    tidy(thing)
    return sharpen(thing, crease)


def bow(length, at, finish=STEEL, out=.03, r=.005, turn=(0, 0, 0)):
    """An upright bow handle with its feet on the face at `at`."""
    h = length / 2
    made = [tube([(0, -h, 0), (0, -h, out * .8), (0, -h * .6, out), (0, h * .6, out), (0, h, out * .8), (0, h, 0)], r, finish, sides=8, smooth=3)]
    made += [lathe([(r * 2, 0), (r * 2, .002), (r * 1.2, .004)], finish, (0, y, 0), (90, 0, 0), sides=10) for y in (-h, h)]
    for one in made:
        one.matrix_world = Matrix.Translation(game(*at)) @ turned(*turn) @ one.matrix_world
    bpy.context.view_layer.update()
    return made


def tinted(thing, color):
    tone = Vector(kit._linear(color))
    return tint(thing, lambda at, old: tone)


def mug(at, finish="#a9c0d9 r0.3", turn=0, s=1.0, out=0.0):
    a = math.radians(turn)
    body = lathe([(0, .004), (.026, .004), (.028, 0), (.033, .004), (.036, .02), (.036, .072), (.0345, .075), (.0325, .073), (.0325, .012), (.026, .008), (0, .008)], finish, (0, 0, 0), sides=20, crease=60)
    grip = tube([(.034, .06, 0), (.052, .062, 0), (.062, .046, 0), (.056, .026, 0), (.0345, .018, 0)], .0042, finish, sides=6, smooth=3, caps=False)
    for one in (body, grip):
        one.matrix_world = Matrix.Translation(game(*at)) @ turned(0, turn, out) @ Matrix.Scale(s, 4)
    bpy.context.view_layer.update()
    return [body, grip]


def see(path, *where, **how):
    """`look`, with the colors of the points on wood and cloth too."""
    for one in bpy.data.materials:
        if one.name.startswith("suburb_"):
            one.use_nodes = True
            nodes = one.node_tree.nodes
            if "Points" not in nodes:
                color = nodes.new("ShaderNodeVertexColor")
                color.name, color.layer_name = "Points", "Color"
                one.node_tree.links.new(color.outputs[0], nodes["Principled BSDF"].inputs["Base Color"])
    look(path, *where, **how)


FINISHES = ((.3, .9), (.3, 0), (.5, 0), (.9, 0)) # Roughness and metal. Each is a draw call, so there are only four.


def export(path, nodes, **how):
    """As the kit's, with every plain finish moved to the nearest of the four."""
    for things in nodes.values():
        for thing in things:
            for slot in thing.material_slots:
                if slot.material.name.startswith("finish_"):
                    rough, metal = (int(w[1:]) / 100 for w in slot.material.name.split("_")[1:3])
                    near = min(FINISHES, key=lambda f: abs(f[0] - rough) + 2 * abs(f[1] - metal))
                    slot.material = material(f"#ffffff r{near[0]} m{near[1]}")[0]
    return kit.export(path, nodes, **how)
