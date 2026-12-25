"""What the models of Harrow Pond Elementary share: their paints, wood with a grain, cloth and small hardware."""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "tools/blender"))
import kit
from kit import *  # noqa: F403

TEAL, OCHRE = "#24594a r0.5", "#c8923a r0.42"
STEEL = "#8d9490 r0.5" # Painted grey.
CHROME = "#c9ccca r0.3 m0.9"
BRASS = "#b98f3e r0.3 m0.9"
ENAMEL = "#e9ebe6 r0.3"
CREAM = "#e6dfc8 r0.5"
BLACK = "#1d1e1d r0.5"
RUBBER = "#1c1c1c r0.9"
GAP = "#0f0e0c r0.9" # The dark in a hole.
DARK = "#0e0c0a r0.3 m0.9" # The same in something of metal, without a finish of its own.

# Tones of the one wood texture, as the colors it is multiplied by.
MAPLE, OAK, WALNUT, PALE = (.93, .86, .8), (.78, .6, .42), (.36, .22, .14), (1, 1, 1)


def wood(thing, tone=MAPLE, along=None):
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
    paint(thing, "school_veneer")
    return tint(thing, lambda at, color: tone)


def cloth(thing, color, scale=1.0):
    """Woven stuff of a color."""
    lay(thing, scale)
    paint(thing, "school_cloth")
    tone = kit._linear(color)
    return tint(thing, lambda at, old: tone)


def board(size, at, tone=MAPLE, r=.004, turn=(0, 0, 0), along=None):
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




def skin(rows, finish, toward=None):
    """A surface through rows of equally many places, facing the way `toward` points."""
    n = len(rows[0])
    mesh = bpy.data.meshes.new("skin")
    mesh.from_pydata([game(*p) for r in rows for p in r], [], [(k * n + i, k * n + i + 1, (k + 1) * n + i + 1, (k + 1) * n + i) for k in range(len(rows) - 1) for i in range(n - 1)])
    if toward:
        way = game(*toward)
        if sum(f.normal.dot(way) * f.area for f in mesh.polygons) < 0:
            mesh.flip_normals()
    thing = kit._add("skin", mesh, finish)
    return sharpen(thing, 40)


def flat(w, h, x, y, z, finish, toward=(0, 0, 1)):
    """A rectangle around x, y, facing out of or into a wall."""
    return skin([[(x - w / 2, y + s * h / 2, z), (x + w / 2, y + s * h / 2, z)] for s in (-1, 1)], finish, toward)


def move(things, at=(0, 0, 0), turn=(0, 0, 0), scale=1.0):
    """Moves things that are together."""
    for thing in things:
        thing.matrix_world = Matrix.Translation(game(*at)) @ turned(*turn) @ Matrix.Scale(scale, 4) @ thing.matrix_world
    bpy.context.view_layer.update()
    return things


def cut_across(thing, cuts, way="y"):
    """Adds level cuts, so that a bar can bend."""
    at = {"x": 0, "z": 1, "y": 2}[way]
    span = [v.co[at] for v in thing.data.vertices]
    low, high = min(span), max(span)
    grid = bmesh.new()
    grid.from_mesh(thing.data)
    normal = Vector([1.0 if k == at else 0.0 for k in range(3)])
    for i in range(1, cuts + 1):
        bmesh.ops.bisect_plane(grid, geom=grid.verts[:] + grid.edges[:] + grid.faces[:], plane_co=normal * (low + (high - low) * i / (cuts + 1)), plane_no=normal)
    grid.to_mesh(thing.data)
    grid.free()
    return thing


def merged(thing, near=.0005):
    grid = bmesh.new()
    grid.from_mesh(thing.data)
    bmesh.ops.remove_doubles(grid, verts=grid.verts, dist=near)
    grid.to_mesh(thing.data)
    grid.free()
    return thing


def shade(things, reach=.12, strength=.6, rays=24, plain=()):
    """The kit's, but `plain` things only cast. The large faces of a sheet with a hole would show streaks."""
    kept = [[tuple(dot.color) for dot in thing.data.color_attributes["Color"].data] for thing in plain]
    kit.shade(list(things), reach, strength, rays)
    for thing, colors in zip(plain, kept):
        for dot, color in zip(thing.data.color_attributes["Color"].data, colors):
            dot.color = color
    return things


def see(path, *where, **how):
    """`look`, with the colors of the points on wood and cloth too."""
    for one in bpy.data.materials:
        if one.name.startswith("school_"):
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


def singles(folder, makers, baked=True):
    """A file for each thing that stands still, so that a prop loads no more than it shows."""
    for name, make in makers.items():
        start()
        export(f"art/models/school_{folder}/{name}.glb", {"".join(w.title() for w in name.split("_")): make()}, baked=baked)
