"""Shapes that the secret lab's office, passages, briefing room and colonel's office share, for
office_front.py and office_files.py. Sizes and places are the game's, as in tools/blender/kit.py."""
import sys
from pathlib import Path

sys.path[:0] = [str(Path(__file__).resolve().parents[1] / "blender"), str(Path(__file__).resolve().parents[1] / "assets")]
import store_things as stock
from store_things import *
import clay

ENAMEL, METAL, CRACKLE, WALNUT = "lab_model_enamel ", "lab_model_steel ", "lab_model_crackle ", "lab_model_walnut "
CHROME, IRONY = METAL + "#d4d7d8", METAL + "#7f8486"
BLACK, SOFT = "#17181a r0.5", "#1b1b1c r0.85"
GOLD = "#b8923e r0.35 m0.85"
CARDS = "#e6dfc9 r0.85"


def sunk(w, h, d, at, finish, border=.03, sink=.012, r=.004, turn=(0, 0, 0), steps=1, up=False, slope=0.0):
    """A box whose front (or its top, if `up`) is let in by `sink` inside a border. `slope` leans the inner walls."""
    grid = bmesh.new()
    bmesh.ops.create_cube(grid, size=1)
    for dot in grid.verts:
        dot.co = Vector((dot.co.x * w, dot.co.y * d, (dot.co.z + .5) * h))
    way = Vector((0, 0, 1)) if up else Vector((0, -1, 0))
    grid.faces.ensure_lookup_table()
    grid.normal_update()
    face = max(grid.faces, key=lambda f: f.normal.dot(way))
    bmesh.ops.inset_region(grid, faces=[face], thickness=border, depth=0, use_even_offset=True)
    middle = face.calc_center_median()
    for dot in list(face.verts):
        dot.co -= way * 0
    walls = bmesh.ops.extrude_discrete_faces(grid, faces=[face])["faces"][0]
    for dot in walls.verts:
        away = dot.co - middle
        dot.co -= way * sink
        for i in range(3):
            if abs(away[i]) > 1e-6:
                dot.co[i] -= math.copysign(slope, away[i])
    mesh = bpy.data.meshes.new("sunk")
    grid.to_mesh(mesh)
    grid.free()
    thing = kit._add("sunk", mesh, finish, at, turn)
    return bevel(thing, r, steps) if r else thing


def slab(points, wide, finish, at=(0, 0, 0), r=0.0):
    """An outline of (z, y) seen from the side, drawn out to `wide` along x."""
    return cut_out([(-z, y) for z, y in points], wide, finish, at=at, turn=(0, 90, 0), r=r)


def plate_flat(w, d, y, x=0, z=0, finish=CARDS, turn=0):
    return box((w, .001, d), (x, y, z), finish, turn=(0, turn, 0))


def pull(x, y, z, wide=.11, finish=CHROME, drop=.0):
    """A bent bar to pull a drawer by, on two feet, sticking out along +Z."""
    q = wide / 2
    return [tube([(x - q, y, z - .004), (x - q, y - drop * .6, z + .018), (x - q * .72, y - drop, z + .026), (x + q * .72, y - drop, z + .026), (x + q, y - drop * .6, z + .018), (x + q, y, z - .004)], .0048, finish, sides=6, smooth=2),
            *[lathe([(.0095, 0), (.0095, .002), (.006, .004), (0, .004)], finish, at=(x + s * q, y, z), turn=(90, 0, 0), sides=10) for s in (-1, 1)]]


def cup_pull(x, y, z, wide=.1, finish=CHROME):
    """A pressed hood to put the fingers under."""
    lip = [(.0, .03), (.012, .027), (.021, .016), (.023, .0), (.021, .0), (.019, .014), (.011, .0235), (.0, .026)]
    return [slab(lip, wide, finish, at=(x, y, z)), box((wide + .012, .036, .0015), (x, y - .002, z), finish, r=.0006, steps=1), *[box((.0018, .024, .017), (x + s * wide / 2, y + .002, z + .009), finish) for s in (-1, 1)]]


def holder(x, y, z, w=.13, h=.05, finish=CHROME, card=True):
    """A frame with a card in it. The card's face is 1.5 mm out from z."""
    out = [box((w + .008, .005, .004), (x, y - h / 2 - .003, z + .002), finish), box((w + .008, .003, .003), (x, y + h / 2, z + .0015), finish)]
    out += [box((.004, h + .006, .004), (x + s * (w / 2 + .002), y - h / 2 - .003, z + .002), finish) for s in (-1, 1)]
    return out + ([box((w - .002, h, .0012), (x, y - h / 2, z + .0009), CARDS)] if card else [])


def screw(x, y, z, r=.0045, finish=CHROME, turn=(90, 0, 0)):
    return lathe([(r, 0), (r * .8, r * .45), (0, r * .55)], finish, at=(x, y, z), turn=turn, sides=7)


def screws(w, h, x, y, z, **k):
    """Four, at the corners of a panel w by h with its middle at x, y."""
    return [screw(x + a * w / 2, y + b * h / 2, z, **k) for a in (-1, 1) for b in (-1, 1)]


def louvers(x, y, z, w, count, finish, gap=.018, deep=.006):
    """Slots pressed out of a sheet, one above another from y upward."""
    out = []
    for i in range(count):
        q = y + i * gap
        out += [box((w, gap * .36, .0012), (x, q, z + .0002), "#121212 r0.9"), slab([(0, gap * .62), (deep, gap * .32), (deep, gap * .24), (0, gap * .42)], w, finish, at=(x, q, z))]
    return out


def hinge(x, y, z, h=.07, r=.006, finish=CHROME):
    return [lathe([(0, 0), (r * .7, 0), (r, .002), (r, h / 2 - .001), (r * .8, h / 2), (r, h / 2 + .001), (r, h - .002), (r * .7, h), (0, h)], finish, at=(x, y - h / 2, z), sides=8)]


def conduit(x, low, high, z=.018, r=.0105, finish=None):
    """A steel pipe up a wall, with a coupling and straps."""
    finish = finish or METAL + "#a3a7a8"
    out = [tube([(x, low, z), (x, high, z)], r, finish, sides=10), lathe([(r, 0), (r * 1.4, .003), (r * 1.4, .02), (r, .024)], finish, at=(x, low, z), sides=10)]
    n = max(1, round((high - low) / .7))
    for i in range(n):
        y = low + (high - low) * (i + .55) / n
        out += [tube([(x - .03, y, .002), (x - .016, y, .004), (x - .013, y, z + r * .7), (x, y, z + r + .002), (x + .013, y, z + r * .7), (x + .016, y, .004), (x + .03, y, .002)], .003, finish, sides=5)]
        out += [screw(x + s * .025, y, .004, r=.004) for s in (-1, 1)]
    return out


def framed(w, h, d, at, finish, across, field=True, border=.055, sink=.012, r=.0035):
    """A panelled wooden front: a board with a panel let in for each of `across`, by its underside's middle."""
    out, each = [], w / across
    for i in range(across):
        x = at[0] - w / 2 + (i + .5) * each
        out.append(sunk(each - .0015, h, d, (x, at[1], at[2]), finish(i), border, sink, r))
        if field:
            out.append(box((each - border * 2 - .05, h - border * 2 - .05, sink), (x, at[1] + border + .025, at[2] + d / 2 - sink * .6), finish(i + 7), r=.006, steps=1))
    return out


def grain(tone, spread=.1, kind=OAK):
    """Boards of one wood, each a little lighter or darker."""
    return lambda i=0: kind + (dark(tone, spread * ((i * 37 % 10) / 10)))


def round_pad(r, h, finish, at, bulge=.012, sides=28):
    return lathe([(0, 0), (r * .96, 0), (r, h * .3), (r, h * .7), (r * .95, h), (r * .7, h + bulge * .7), (0, h + bulge)], finish, at=at, sides=sides)


def moved_by(things, at=(0, 0, 0), turn=(0, 0, 0)):
    shift = Matrix.Translation(game(*at)) @ turned(*turn)
    for thing in things:
        thing.matrix_world = shift @ thing.matrix_world
    bpy.context.view_layer.update()
    return things


def pack(folder, nodes, description, maker):
    """As clay.pack, but what is laid with enamel, steel or crackle keeps its texture coordinates."""
    clay.drop_uvs = _keep_some
    clay.pack(folder, nodes, description, maker)


def _keep_some(path):
    import json, struct
    data = Path(path).read_bytes()
    size = struct.unpack_from("<I", data, 12)[0]
    model, rest = json.loads(data[20:20 + size]), data[20 + size:]
    for mesh in model["meshes"]:
        for part in mesh["primitives"]:
            if not model["materials"][part["material"]]["name"].startswith(("lab_model_enamel", "lab_model_steel", "lab_model_crackle")):
                part["attributes"].pop("TEXCOORD_0", None)
    text = json.dumps(model, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    Path(path).write_bytes(struct.pack("<4sII", b"glTF", 2, 20 + len(text) + len(rest)) + struct.pack("<I4s", len(text), b"JSON") + text + rest)


def main(make, folder, description, maker):
    """Makes them all, or draws those named after --look FILE.jpg."""
    kit.start()
    words = sys.argv[1:]
    looks = words.index("--look") if "--look" in words else -1
    chosen = words[looks + 2:] if looks >= 0 else []
    nodes = {name: made() for name, made in make.items() if not chosen or any(name.startswith(c) for c in chosen)}
    print("triangles:", sum(triangles(t) for t in nodes.values()), {n: triangles(t) for n, t in nodes.items()})
    if looks >= 0:
        clay.sheet_of(nodes, words[looks + 1], 4, 480)
    else:
        pack(folder, nodes, description, maker)
