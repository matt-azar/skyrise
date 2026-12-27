"""What the models of the secret lab's hangar share: paints, plain parts, wheels and raised letters.
See hangar_models.py. Sizes are in meters, +Y is up and +Z is the front."""
import sys
from pathlib import Path

sys.path[:0] = [str(Path(__file__).resolve().parents[1] / "blender"), str(Path(__file__).resolve().parents[1] / "assets")]
from kit import *
from store_things import dark, mix, post
from seat_things import pad, welt

ENAMEL, METAL, CRACKLE, OAK, LEATHER = "lab_model_enamel ", "lab_model_steel ", "lab_model_crackle ", "lib_model_oak ", "lib_model_leather "
IVORY, SAND, STONE = ENAMEL + "#e8e3d1", ENAMEL + "#bda880", ENAMEL + "#94928a"
OLIVE, RED, GREEN, YELLOW, MAGENTA = ENAMEL + "#5f6a5e", ENAMEL + "#8c2a20", ENAMEL + "#3c5a44", ENAMEL + "#e0b01c", ENAMEL + "#a81f6b"
ALUMINUM, STEEL, IRON = METAL + "#c8cbcc", METAL + "#8c9193", METAL + "#4b5053"
BRASS = METAL + "#c08a42"
BLACK = CRACKLE + "#2e3032"
DULL = " r0.8"  # Everything without a shine is one finish.
RUBBER, BAKELITE, INK, PAPER = "#1b1b1c" + DULL, ENAMEL + "#1a1512", "#26231f" + DULL, "#e6dfc9" + DULL
PINE, PLANK, MAPLE = OAK + "#e8c08a", OAK + "#b98a58", OAK + "#f2c78e"


def bx(w, h, d, x, y, z, finish, r=.005, turn=(0, 0, 0)):
    """A box with one small bevel: 44 triangles, or 12 where the bevel would be too fine to see. `y` is its underside."""
    if min(r, min(w, h, d) * .45) <= .003: return flat(w, h, d, x, y, z, finish, turn)
    return box((w, h, d), (x, y, z), finish, r=min(r, min(w, h, d) * .45), turn=turn, steps=1)


def flat(w, h, d, x, y, z, finish, turn=(0, 0, 0)):
    """A box with sharp edges, for what is too thin or far to catch light."""
    return box((w, h, d), (x, y, z), finish, turn=turn)


def spin(turn):
    """The turn in degrees as a function on places."""
    flip = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))
    m = flip.transposed() @ turned(*turn).to_3x3() @ flip
    return lambda x, y, z: m @ Vector((x, y, z))


class Face:
    """A tilted panel. Parts are put on it by their middle, in its own x and y, with z outward."""
    def __init__(self, at, turn):
        self.at, self.turn, self.way = Vector(at), turn, spin(turn)

    def put(self, x, y, z=0.0):
        return tuple(self.at + self.way(x, y, z))

    def box(self, w, h, d, x, y, z, finish, r=.004):
        """`z` is how far its back is from the panel."""
        return bx(w, h, d, *self.put(x, y - h / 2, z + d / 2), finish, r, self.turn)

    def round(self, outline, finish, x, y, z=0.0, sides=16):
        """A lathe that stands on the panel."""
        a, b, c = self.turn
        assert c == 0
        return lathe(outline, finish, at=self.put(x, y, z), turn=(a + 90, b, 0), sides=sides)

    def bezel(self, r, x, y, finish=BLACK, wide=.1, high=.011):
        return self.round([(r * (1 - wide * .3), .001), (r * (1 + wide), .001), (r * (1 + wide), high * .6), (r * (1 + wide * .5), high), (r * (1 - wide * .1), high), (r * (1 - wide * .3), .001)], finish, x, y, sides=24)

    def screw(self, x, y, r=.005, finish=ALUMINUM):
        return self.round([(r, 0), (r * .8, r * .4), (0, r * .5)], finish, x, y, sides=6)

    def text(self, words, high, x, y, finish=INK, deep=.0012, font="sign"):
        return letters(words, high, finish, self.put(x, y, 0), self.turn, deep, font)


def letters(words, high, finish, at=(0, 0, 0), turn=(0, 0, 0), deep=.002, font="bold", round_=None):
    """Raised letters, `high` tall, around `at` and facing +Z. With `round_` they lie on an upright drum of that
    radius: `at` is then a place on the drum's axis, and the turn about y says which side they are on."""
    curve = bpy.data.curves.new("letters", "FONT")
    curve.font = bpy.data.fonts.load(str(ROOT / f"art/fonts/{font}.ttf"), check_existing=True)
    curve.body = words
    curve.align_x, curve.align_y = "CENTER", "CENTER"
    curve.extrude = .02
    curve.resolution_u = 2 if high > .1 else 1
    thing = bpy.data.objects.new("letters", curve)
    bpy.context.collection.objects.link(thing)
    bpy.context.view_layer.update()
    mesh = bpy.data.meshes.new_from_object(thing.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(thing)
    xs, ys = [v.co.x for v in mesh.vertices], [v.co.y for v in mesh.vertices]
    scale, mx, my = high / (max(ys) - min(ys)), (max(xs) + min(xs)) / 2, (max(ys) + min(ys)) / 2
    grid = bmesh.new()
    grid.from_mesh(mesh)
    bmesh.ops.delete(grid, geom=[f for f in grid.faces if f.normal.z < (.5 if deep < .004 else -.5)], context="FACES")  # Nobody sees their backs, nor the edges of paint.
    for v in grid.verts:
        v.co = Vector(((v.co.x - mx) * scale, (v.co.y - my) * scale, deep if v.co.z > 0 else -.001))
    if round_:
        wide = (max(xs) - min(xs)) * scale
        step = round_ * (.16 if high > .1 else .2)
        for i in range(1, int(wide / step) + 1):
            bmesh.ops.bisect_plane(grid, geom=grid.verts[:] + grid.edges[:] + grid.faces[:], plane_co=(-wide / 2 + i * step, 0, 0), plane_no=(1, 0, 0))
        bmesh.ops.triangulate(grid, faces=grid.faces[:])
        for v in grid.verts:
            a, r = v.co.x / round_, round_ + v.co.z
            v.co = Vector((r * math.sin(a), v.co.y, r * math.cos(a)))
    grid.to_mesh(mesh)
    grid.free()
    mesh.transform(Matrix.Rotation(math.pi / 2, 4, "X"))
    mesh.materials.clear()
    made = kit_add("letters", mesh, finish, at, turn)
    return sharpen(made, 40)


from kit import _add as kit_add


def loft(sections, finish, crease=32, caps=True):
    """A skin over rings of places, all with as many points."""
    n = len(sections[0])
    dots = [tuple(game(*p)) for ring in sections for p in ring]
    faces = [(k * n + i, k * n + (i + 1) % n, k * n + n + (i + 1) % n, k * n + n + i) for k in range(len(sections) - 1) for i in range(n)]
    if caps:
        faces += [tuple(range(n)), tuple(range(len(dots) - n, len(dots)))]
    mesh = bpy.data.meshes.new("loft")
    mesh.from_pydata(dots, [], faces)
    return sharpen(tidy(kit_add("loft", mesh, finish)), crease)


def hoop(z, w, y0, y1, r, n=5, foot=.012):
    """A section across z: flat below, with round shoulders of radius `r`."""
    out = [(-w / 2 + foot, y0, z), (-w / 2, y0 + foot, z)]
    out += [(-w / 2 + r - r * math.cos(math.pi / 2 * i / n), y1 - r + r * math.sin(math.pi / 2 * i / n), z) for i in range(n + 1)]
    return out + [(-x, y, z) for x, y, z in reversed(out)]


def limb(path, radii, finish, sides=10):
    """A bar that grows thicker and thinner along a path, such as a forged hook."""
    spots = [Vector(p) for p in path]
    rings, side = [], None
    for i, p in enumerate(spots):
        way = (spots[min(i + 1, len(spots) - 1)] - spots[max(i - 1, 0)]).normalized()
        side = (Vector((0, 0, 1)) if side is None else side)
        side = (side - way * side.dot(way)).normalized()
        up = way.cross(side)
        rings.append([tuple(p + (side * math.cos(math.tau * k / sides) + up * math.sin(math.tau * k / sides)) * radii[i]) for k in range(sides)])
    return loft(rings, finish, 60)


def ring(r, thick, finish, at, turn=(0, 0, 0), sides=20, round_=6):
    """A ring lying flat, turned."""
    way = spin(turn)
    path = [tuple(Vector(at) + way(r * math.sin(math.tau * i / sides), 0, r * math.cos(math.tau * i / sides))) for i in range(sides + 1)]
    return tube(path, thick, finish, sides=round_, caps=False)


def quads(places, w, h, finish, turn=(0, 0, 0)):
    """Many small flat marks, such as the holes of a pegboard."""
    way = spin(turn)
    dots, faces = [], []
    for p in places:
        faces.append(tuple(range(len(dots), len(dots) + 4)))
        dots += [tuple(game(*(Vector(p) + way(x * w / 2, y * h / 2, 0)))) for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    mesh = bpy.data.meshes.new("marks")
    mesh.from_pydata(dots, [], faces)
    return kit_add("marks", mesh, finish, smooth=False)


def tire(r, w, rim, at=(0, 0, 0), turn=(0, 0, 0), lugs=18, face=IVORY, sides=24):
    """A tire with a bar tread on a pressed steel wheel. It lies on its side, its outer face up, around `at`."""
    h = w / 2
    side = [(rim, -h * .72), (rim + .012, -h * .9), (r * .84, -h), (r * .945, -h * .9), (r * .965, -h * .62), (r * .965, h * .62), (r * .945, h * .9), (r * .84, h), (rim + .012, h * .9), (rim, h * .72), (rim - .004, 0), (rim, -h * .72)]
    out = [lathe(side, RUBBER, sides=sides, crease=28)]
    blocks = []
    for i in range(lugs):
        for s in (-1, 1):
            a = math.tau * (i + (.5 if s > 0 else 0)) / lugs
            wide = math.tau * r / lugs * .56
            block = flat(wide, h * .84, .03, 0, 0, 0, RUBBER)
            for v in block.data.vertices:  # Leaning bars that thin out over the shoulder.
                p = Vector((v.co.x, v.co.z, -v.co.y))
                t = p.y / (h * .84)
                x, y, z = p.x + t * wide * .5, s * (h * .1 + p.y), (r if p.z > 0 else r * .94) - (.02 * r * t if p.z > 0 else 0)
                v.co = game(x * math.cos(a) + z * math.sin(a), y, z * math.cos(a) - x * math.sin(a))
            blocks.append(tidy(block))
    out += blocks
    # The wheel: a rolled lip, a dished disc with holes, nuts and a cap.
    lip = h * .8
    out.append(lathe([(0, lip * .2), (rim * .42, lip * .2), (rim * .5, lip * .28), (rim * .8, -lip * .1), (rim * .9, -lip * .1), (rim * .93, lip * .75), (rim + .006, lip * .98), (rim + .014, lip * .9), (rim, lip * .6), (rim * .98, -lip), (0, -lip)], face, sides=sides, crease=40))
    for i in range(6):
        a = math.tau * i / 6
        out.append(lathe([(rim * .075, 0), (rim * .075, .002), (0, .002)], BLACK, at=(rim * .66 * math.sin(a), lip * .1 + .002, rim * .66 * math.cos(a)), sides=8))
        a += math.pi / 6
        out.append(lathe([(.011, 0), (.011, .012), (0, .013)], STEEL, at=(rim * .36 * math.sin(a), lip * .2, rim * .36 * math.cos(a)), sides=6))
    out.append(lathe([(rim * .24, 0), (rim * .24, .018), (rim * .16, .034), (0, .036)], STEEL, at=(0, lip * .2, 0), sides=14))
    return place(out, at, turn)


def place(things, at=(0, 0, 0), turn=(0, 0, 0)):
    """Moves finished parts together."""
    where = Matrix.Translation(game(*at)) @ turned(*turn)
    for t in things:
        t.matrix_world = where @ t.matrix_world
    bpy.context.view_layer.update()
    return things


def caster(x, z, r=.05, finish=STEEL, facing=0.0, lock=False):
    """A swivel caster. Its plate is at 2.5 times the wheel's radius."""
    top = r * 2.5
    out = [bx(r * 1.5, .006, r * 1.5, 0, top - .006, 0, finish, .002), lathe([(r * .5, 0), (r * .5, r * .22), (0, r * .22)], finish, at=(0, top - .006 - r * .22, 0), sides=10)]
    for s in (-1, 1):
        out.append(cut_out([(-r * .55, r * 2.25), (r * .55, r * 2.25), (-r * .25, r * .8), (-r * .75, r * .8)], .003, finish, at=(s * r * .42, 0, 0), turn=(0, 90, 0)))
    out += [lathe([(0, -r * .3), (r * .88, -r * .3), (r, -r * .2), (r, r * .2), (r * .88, r * .3), (0, r * .3)], RUBBER, at=(0, r, r * .5), turn=(0, 0, 90), sides=14), lathe([(r * .55, 0), (r * .55, r * .66), (0, r * .66)], finish, at=(r * .33, r, r * .5), turn=(0, 0, 90), sides=10)]
    return place(out, (x, 0, z), (0, facing, 0))


def louvers(face, w, n, pitch, x, y, finish, slit=BLACK, deep=.012):
    """Pressed slits in a panel, one over the other from y down."""
    out = []
    for i in range(n):
        out += [face.box(w, pitch * .34, .0016, x, y - i * pitch, 0, slit, 0), face.box(w + .006, pitch * .3, deep, x, y - i * pitch + pitch * .3, -.001, finish, .003)]
    return out


def pack(folder, files, description, maker):
    """Writes each file of named lists of things, a node for each finish, and records the folder.
    Unlike pack in clay.py it keeps the texture coordinates, which the lab's paints need."""
    import csv
    import io
    for name, nodes in files.items():
        split = {}
        for thing, parts in nodes.items():
            kinds = {}
            for part in parts:
                kinds.setdefault(part.data.materials[0].name, []).append(part)
            for i, group in enumerate(kinds.values()):
                split[thing if i == 0 else f"{thing}__{i + 1}"] = group
        export(f"{folder}/{name}.glb", split)
    table = ROOT / "docs/assets.csv"
    line = io.StringIO()
    csv.writer(line, lineterminator="\n").writerow([f"{folder}/", f"{description}, made by {maker}", "Made for Skyrise", "Skyrise", "Own work"])
    old = table.read_text(encoding="utf-8")
    if f"\n{folder}/," not in old:
        table.write_text(old + line.getvalue(), encoding="utf-8")
