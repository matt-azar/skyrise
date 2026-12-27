"""Sculpts the things of the song school and the north gallery with Blender.

    python3 tools/cathedral/school_sculpt.py [NAME ...] [--look]     (needs bpy, see tools/blender/kit.py)

It writes art/models/cathedral_school/NAME.glb for each of: model (the cathedral at a twentieth of its size, cut open),
instruments (serpent, viol, bow and hurdy-gurdy), case (what they hang in), ledge (the stone bench and its cushion),
stand (a music stand in two parts), harmonium, boards (for names and hymns), room (what stands about the song school). --look draws each to /tmp/school.
"""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "blender"))
from kit import *
import kit

FOLDER = "art/models/cathedral_school/"
FRONT = (90, 0, 0) # Turns a lathe so that it faces +Z
OAK, DEAL = "cathedral_model_oak", "cathedral_model_deal" # Both take their tone from the points
BRASS, GILT, STEEL = "#a8843f r0.35 m0.8", "#c79a45 r0.35 m0.8", "#8f9499 r0.35 m0.8"
STONE = "cathedral_carved_loose"


def box(size, at, finish, r=0.0, turn=(0, 0, 0), steps=1):
    return kit.box(size, at, finish, r, turn, steps)


# --- Helpers --------------------------------------------------------------------------------------

def arch(half, spring, rise, x=0.0, y=0.0, steps=5):
    """A pointed arch from the lower right to the lower left. A low `rise` makes it round."""
    if rise <= half:
        return [(x + half * math.cos(math.pi * i / (steps * 2)), y + spring + rise * math.sin(math.pi * i / (steps * 2))) for i in range(steps * 2 + 1)]
    c = (rise * rise - half * half) / (2 * half)
    r, last = half + c, math.atan2(rise, c)
    right = [(r * math.cos(last * i / steps) - c, spring + r * math.sin(last * i / steps)) for i in range(steps + 1)]
    return [(x + a, y + b) for a, b in right] + [(x - a, y + b) for a, b in right[-2::-1]]


def window(half, spring, rise, x=0.0, y=0.0, steps=5):
    """The whole outline of an opening, with its foot at y."""
    return [(x + half, y)] + arch(half, spring, rise, x, y, steps) + [(x - half, y)]


def curve(rows, steps=5):
    """More points along a smooth line through the rows, whose numbers can be any."""
    rows = [tuple(2 * a - b for a, b in zip(rows[0], rows[1]))] + [tuple(r) for r in rows] + [tuple(2 * a - b for a, b in zip(rows[-1], rows[-2]))]
    out = []
    for i in range(1, len(rows) - 2):
        for k in range(steps):
            t = k / steps
            out.append(tuple(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3) for a, b, c, d in zip(*rows[i - 1:i + 3])))
    return out + [rows[-2]]


def pipe(path, finish, sides=10, steps=5, flat=1.0, ends=True):
    """A round skin along (x, y, z, radius), smooth. `flat` squeezes it toward its own side."""
    q = curve(path, steps) if steps > 1 else path
    at = [Vector(p[:3]) for p in q]
    dots, faces, up = [], [], None
    for i, p in enumerate(at):
        way = (at[min(i + 1, len(at) - 1)] - at[max(i - 1, 0)]).normalized()
        if up is None:
            up = way.cross(Vector((0, 0, 1)) if abs(way.z) < .9 else Vector((1, 0, 0))).normalized()
        up = (up - way * up.dot(way)).normalized()
        side = way.cross(up)
        dots += [p + (up * math.cos(math.tau * k / sides) + side * math.sin(math.tau * k / sides) * flat) * max(q[i][3], .0002) for k in range(sides)]
        if i:
            low = (i - 1) * sides
            faces += [(low + k, low + (k + 1) % sides, low + sides + (k + 1) % sides, low + sides + k) for k in range(sides)]
    if ends:
        faces += [tuple(range(sides)), tuple(range(len(dots) - sides, len(dots)))]
    return solid(dots, faces, finish)


def solid(dots, faces, finish, crease=50, smooth=True):
    """A shape from points in the game's axes, turned right side out."""
    mesh = bpy.data.meshes.new("solid")
    mesh.from_pydata([game(*d) for d in dots], [], faces)
    thing = bpy.data.objects.new("solid", mesh)
    bpy.context.collection.objects.link(thing)
    if smooth:
        mesh.shade_smooth()
    paint(thing, finish)
    bpy.context.view_layer.update()
    tidy(thing)
    return sharpen(thing, crease) if smooth else thing


def skin(grid, finish):
    """A surface through rows of places."""
    wide = len(grid[0])
    dots = [d for row in grid for d in row]
    return solid(dots, [(r * wide + c, r * wide + c + 1, (r + 1) * wide + c + 1, (r + 1) * wide + c) for r in range(len(grid) - 1) for c in range(wide - 1)], finish)


def worn(things, by=.10, size=.05):
    """Lightens and darkens the color a little, as handling and age do."""
    for thing in things:
        tint(thing, lambda at, color: color * (1 + by * noise.noise((at.x / size, at.y / size, at.z / size))))
    return things


# --- The cathedral, cut open ----------------------------------------------------------------------
# Meters of the real one times K. x runs along the nave, and the cut is down its middle, at z = CUT_AT.

K = 1 / 20
PLASTER, SECTION, WALNUT, TIMBER = "#d9ccb0 r0.7", "#a9834f r0.7", "#4b3120 r0.7", "#7d5632 r0.7"
PALE = "#e6dcc6 r0.7"
GLASS = {"blue": "#3d63c4 r0.3 g0.55", "ruby": "#b53a42 r0.3 g0.55", "gold": "#d8ab52 r0.3 g0.55"}
BACK, ARCADE, CUT_AT = .108, .300, .485
FLOOR = [0.0, 4.0, 9.0, 13.4, 18.4]
PIERS = [-19.8, -16.65, -13.3, -9.5, -5.7, -1.9, 1.9, 5.7, 9.5, 15.3, 19.8]
CROSSING = 8 # The bay that is the crossing


def glazed(half, spring, rise, x, y, z, lights=2, turn=(0, 0, 0)):
    """A window of glowing glass with stone bars and small colored medallions."""
    made = [cut_out(window(half, spring, rise, steps=4), .002, GLASS["blue"], (x, y, z), turn)]
    a = math.radians(turn[1])
    at = lambda dx, dy, dz=.003: (x + dx * math.cos(a) + dz * math.sin(a), y + dy, z - dx * math.sin(a) + dz * math.cos(a))
    for i in range(1, lights):
        dx = half * (2 * i / lights - 1)
        made.append(box((.0035, spring + rise * (1 - abs(dx) / half) * .9, .004), at(dx, 0), PALE, turn=turn))
    n = max(1, int((spring + rise * .3) / .045))
    for i in range(lights):
        for k in range(n):
            made.append(lathe([(0, 0), (min(.42 * half / lights, .011), 0)], GLASS["ruby" if (i + k) % 2 else "gold"], at(half * ((2 * i + 1) / lights - 1), (k + .6) * (spring + rise * .3) / n, .0022), FRONT, 8))
    for k in range(1, n):
        made.append(box((half * 1.96, .0018, .003), at(0, (k + .1) * (spring + rise * .3) / n), PALE))
    made.append(tube([at(dx, dy, .002) for dx, dy in window(half, spring, rise, steps=4)], .003, PALE, sides=4))
    return made


def vault(x0, x1, z0, z1, spring, rise, finish, half_z=True, parts=(8, 5), ribs=True):
    """One bay of a ribbed vault between four corners. With `half_z` only half of its width is there, up to the cut."""
    wide, deep = x1 - x0, (z1 - z0) * (2 if half_z else 1)
    def rises(t, half): # How high a pointed arch is, t from 0 to 1 across it
        d = abs(2 * t - 1) * half
        c = (rise * rise - half * half) / (2 * half)
        return spring + (math.sqrt(max(0, (half + c) ** 2 - (d + c) ** 2)) if rise > half else rise * math.sqrt(max(0, 1 - (d / half) ** 2)))
    top = lambda x, z: max(rises((x - x0) / wide, wide / 2), rises((z - z0) / deep, deep / 2))
    grid = [[(x0 + wide * i / parts[0], top(x0 + wide * i / parts[0], z0 + (z1 - z0) * j / parts[1]), z0 + (z1 - z0) * j / parts[1]) for i in range(parts[0] + 1)] for j in range(parts[1] + 1)]
    made = [skin(grid, finish)]
    if ribs:
        middle = z0 + deep / 2
        for x, to in ((x0, x0 + wide / 2), (x1, x0 + wide / 2)):
            made.append(tube([(x + (to - x) * i / 4, top(x + (to - x) * i / 4, z0 + (middle - z0) * i / 4) - .002, z0 + (middle - z0) * i / 4) for i in range(5)], .0032, PALE, sides=4))
        made.append(tube([(x0, rises(.5 * i / 6, deep / 2) - .002, z0 + (middle - z0) * i / 6) for i in range(7)], .0045, PALE, sides=4))
        made.append(lathe([(0, 0), (.007, .002), (.009, .006), (.006, .010)], GILT, (x0 + wide / 2, spring + rise - .010, z1 - .004), sides=8))
    return made


def column(x, y, z, high, r, finish=PALE, sides=8):
    if r < .0062:
        return lathe([(r * 1.7, 0), (r, r * 1.6), (r, high - r * 2), (r * 1.7, high)], finish, (x, y, z), sides=5)
    return lathe([(r * 1.7, 0), (r * 1.7, r * .5), (r * 1.25, r * .9), (r, r * 1.4), (r, high - r * 2.2), (r * 1.15, high - r * 2.0), (r * 1.05, high - r * 1.7), (r * 1.7, high - r * .5), (r * 1.7, high)], finish, (x, y, z), sides=sides)


def seen(things):
    """Leaves out the faces that look straight at the wall behind, which nobody can see. A flat disc of glass can have only those, and stays."""
    for thing in things:
        mesh = bmesh.new()
        mesh.from_mesh(thing.data)
        turned = thing.matrix_world.to_3x3()
        away = [f for f in mesh.faces if (turned @ f.normal).normalized().y > .8] # Blender's y is the game's -z
        if len(away) < len(mesh.faces):
            bmesh.ops.delete(mesh, geom=away, context="FACES")
        mesh.to_mesh(thing.data)
        mesh.free()
    return things


def cathedral():
    Y = lambda h: h * K
    X = [p * K for p in PIERS]
    made = []
    # What it stands on
    made += [box((2.16, .012, .50), (0, -.020, .305), WALNUT), box((2.10, .012, .46), (0, -.009, .305), WALNUT), cut_out(rounded(.34, .013, .002), .002, BRASS, (0, -.0135, .5555))]
    # Floors, whose cut edge is of darker wood
    for i, h in enumerate(FLOOR):
        deep = (CUT_AT if i in (0, 1, 4) else ARCADE - .014) - .10
        made += [box((1.98, .013, deep), (0, Y(h) - .013, .10 + deep / 2), WALNUT if i in (2, 3) else TIMBER)]
        if i in (0, 1, 4):
            made += [box((2.0, .017, .012), (0, Y(h) - .016, CUT_AT + .002), SECTION)]
    tiles = sheet((1.94, .37), PLASTER, (0, Y(4) + .001, .295), parts=(42, 8))
    layer = tiles.data.color_attributes["Color"]
    for face in tiles.data.polygons:
        dark = (int((face.center.x + 2) / (1.94 / 42) + .01) + int((face.center.y + 2) / (.37 / 8) + .01)) % 2
        for i in face.loop_indices:
            layer.data[i].color = (*((.07, .065, .07) if dark else (.62, .55, .45)), 1)
    made.append(tiles)
    # The wall behind, and the ends with their gables
    made += [box((1.98, Y(19.2), .012), (0, 0, .102), PLASTER)]
    for side in (-1, 1):
        # The middle of the end wall lies on the cut, so half of its great window is there
        gable = [(.10, 0), (CUT_AT, 0), (CUT_AT, Y(24.3)), (.10, Y(19.2))]
        made += [solid([(side * 1.0 + dx, y, z) for dx in (-.011, .011) for z, y in gable], [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], PLASTER, smooth=False)]
        made += [box((.026, Y(24.35), .010), (side * 1.0, 0, CUT_AT + .003), SECTION)]
        for z in (.125, .30): # Buttresses in three steps, each with a pinnacle
            made += [cut_out([(0, 0), (.062, 0), (.062, .20), (.050, .225), (.050, .50), (.036, .53), (.036, .86), (.020, .90), (0, .92)] if side > 0 else [(0, 0), (0, .92), (-.020, .90), (-.036, .86), (-.036, .53), (-.050, .50), (-.050, .225), (-.062, .20), (-.062, 0)], .034, PALE, (side * 1.010, 0, z))]
            made += [box((.022, .06, .022), (side * 1.022, .90, z), PALE), lathe([(.018, 0), (.018, .004), (.013, .006), (.003, .062), (.006, .068), (0, .076)], PALE, (side * 1.022, .96, z), sides=4)]
    made += tracery_ends(Y)
    # The bays of the church
    for i, (a, c) in enumerate(zip(X, X[1:])):
        made += crossing(a, c, Y) if i == CROSSING else bay(a, c, Y, i)
        made += vault(a, c, ARCADE + .014, CUT_AT, Y(13.7), Y(4.1), PLASTER)
        if i != CROSSING:
            made += vault(a + .010, c - .010, BACK + .006, ARCADE - .018, Y(6.7), Y(1.9), PLASTER, False, (8, 3), False)
    made += [column(x, Y(4), BACK + .012, Y(2.75), .0060) for x in X[1:-1]] # What the aisle's vault stands on along the wall
    for i, x in enumerate(X[1:-1]):
        great = i + 1 in (CROSSING, CROSSING + 1)
        r = .0105 if great else .0072
        made += [column(x, Y(4), ARCADE + .016, Y(9.75), r)] + [tube([(x + s * r * 1.15, Y(4) + .01, ARCADE + .014), (x + s * r * 1.15, Y(13.55), ARCADE + .014)], r * .5, PALE, sides=4) for s in (-1, 1)]
    made += [box((1.98, .006, .008), (0, Y(h), ARCADE + .016), PALE, r=.0015) for h in (8.75, 13.15)]
    made += [box((1.98, Y(.62), .012), (0, Y(17.84), CUT_AT + .002), SECTION), tube([(-.985, Y(17.8), CUT_AT - .002), (.985, Y(17.8), CUT_AT - .002)], .0045, PALE, sides=4)]
    made += crypt(Y) + roof(Y) + furniture(Y)
    return seen(made)


def tracery_ends(Y):
    """Half of the rose in the west, and half of the tall window in the east, as they meet the cut."""
    made = []
    x, y, r = -.987, Y(15.0), Y(2.25)
    half = [(0, -r)] + [(-r * math.cos(b), r * math.sin(b)) for b in [math.pi * (i / 10 - .5) for i in range(11)]]
    place = lambda out, up, dx=0: (x + dx, y + up, CUT_AT - out)
    made += [solid([place(-px, py, .002) for px, py in half[1:]], [tuple(range(11))], GLASS["blue"], smooth=False)]
    for k in range(6):
        b = math.pi * (k / 5 - .5)
        made += [tube([place(.012 * math.cos(b), .012 * math.sin(b), .005), place(r * math.cos(b), r * math.sin(b), .005)], .0025, PALE, sides=4)]
    for k in range(5):
        b = math.pi * ((k + .5) / 5 - .5)
        for out, size, tone in ((.68, .014, "ruby"), (.36, .008, "gold")):
            made += [lathe([(0, 0), (size, 0)], GLASS[tone], place(r * out * math.cos(b), r * out * math.sin(b), .004), (0, 0, -90), 8)]
    made += [tube([place(k * math.cos(b), k * math.sin(b), .005) for b in [math.pi * (i / 10 - .5) for i in range(11)]], .004, PALE, sides=5) for k in (r, r * .52)]
    # East: five lights, of which two and a half are seen
    x, foot, spring, rise, half = .987, Y(7.2), Y(5.4), Y(4.2), Y(2.55)
    edge = [(d, h) for d, h in window(half, spring, rise, steps=6) if d >= -1e-6]
    made += [solid([(x - .002, foot + h, CUT_AT - d) for d, h in edge] + [(x - .002, foot, CUT_AT)], [tuple(range(len(edge) + 1))], GLASS["blue"], smooth=False)]
    made += [tube([(x - .005, foot + h, CUT_AT - d) for d, h in edge], .004, PALE, sides=5)] + [box((.004, spring + rise * (1 - d / half) * .8, .0035), (x - .005, foot, CUT_AT - d), PALE) for d in (half * .2, half * .6)]
    for i, d in enumerate((half * .4, half * .8)):
        made += [lathe([(0, 0), (.017, 0)], GLASS["ruby" if (i + k) % 2 else "gold"], (x - .004, foot + .035 + k * .058, CUT_AT - d), (0, 0, 90), 8) for k in range(5 - i)]
    return made


def bay(a, c, Y, i):
    """The nave's wall between two piers: arcade, gallery and high window, with the aisle behind."""
    x, half = (a + c) / 2, (c - a) / 2
    foot, top = Y(4), Y(18.0)
    open_, gap, light = half - .021, half * .40, min(half * .66, .066)
    outline = [(half, foot), (half, top), (-half, top), (-half, foot)] + [(px, foot + py) for px, py in window(open_, Y(2.6), Y(1.75))[::-1]]
    holes = [window(gap * .72, Y(1.35), Y(.85), s * gap, Y(10.0), 3) for s in (-1, 1)] + [circle(.0095, 0, Y(12.45), 8), window(light, Y(1.35), Y(2.0), 0, Y(14.0), 4)]
    made = [cut_out(outline, .024, PLASTER, (x, 0, ARCADE), holes=holes)]
    made += [tube([(x + px, foot + py, ARCADE + .013) for px, py in arch(open_ + .001, Y(2.6), Y(1.75))], .0038, PALE, sides=4)]
    made += [tube([(x + s * gap + px, Y(10.0) + py, ARCADE + .013) for px, py in arch(gap * .72, Y(1.35), Y(.85), steps=3)], .0022, PALE, sides=4) for s in (-1, 1)]
    made += [column(x + d, Y(10.0), ARCADE + .008, Y(1.42), .0028, sides=6) for d in (-gap * .02, -half * .80, half * .80)]
    made += [box((half * 1.7, .004, .012), (x, Y(10.0) - .004, ARCADE + .010), PALE)]
    made += glazed(light + .001, Y(1.35), Y(2.0), x, Y(14.0), ARCADE - .010)
    made += glazed(.034, Y(1.6), Y(1.2), x, Y(5.4), BACK + .003, 1)
    return made


def crossing(a, c, Y):
    x, half, foot, top = (a + c) / 2, (c - a) / 2, Y(4), Y(18.0)
    high = window(half - .020, Y(9.3), Y(3.4), steps=7)
    made = [cut_out([(half, foot), (half, top), (-half, top), (-half, foot)] + [(px, foot + py) for px, py in high[::-1]], .024, PLASTER, (x, 0, ARCADE))]
    made += [tube([(x + px, foot + py, ARCADE + .013) for px, py in arch(half - .019, Y(9.3), Y(3.4), steps=7)], .005, PALE, sides=5)]
    made += glazed(.10, Y(4.4), Y(3.2), x, Y(9.6), BACK + .003, 4)
    return made + [box((c - a - .01, .012, .19), (x, Y(8.88), .205), PLASTER), box((c - a - .03, .004, .006), (x, Y(10.0), .296), WALNUT)] + [box((.003, Y(1.0), .003), (a + .022 + k * .018, Y(9.05), .296), WALNUT) for k in range(14)]


def crypt(Y):
    made, row = [], [-.99 + .198 * i for i in range(11)]
    low, rise = Y(1.7), Y(1.75)
    for a, c in zip(row, row[1:]):
        for z0, z1 in ((BACK, .297), (.297, CUT_AT)):
            made += vault(a, c, z0, z1, low, rise, PLASTER, False, (6, 3), False)
    made += [column(x, 0, .297, low + .004, .0125, sides=6) for x in row[1:-1]] + [box((.018, low + .02, .012), (x, 0, BACK + .003), PALE) for x in row]
    # The front of the vault, cut through
    outline = [(.99, 0), (.99, Y(3.75)), (-.99, Y(3.75)), (-.99, 0)]
    for a, c in zip(row, row[1:]):
        outline += [((a + c) / 2 + px, py) for px, py in window(.099 - .014, low, rise - .002, steps=4)[::-1]]
    made += [cut_out(outline, .012, SECTION, (0, 0, CUT_AT + .001))]
    # Saint Peter's altar, two tombs with figures on them, and the spring
    made += [box((.11, .036, .05), (0, .008, .40), PALE), box((.13, .006, .062), (0, .044, .40), PALE), box((.16, .008, .10), (0, 0, .405), PLASTER), box((.004, .040, .004), (0, .05, .39), GILT), box((.024, .004, .004), (0, .076, .39), GILT)]
    for x in (-.60, -.80):
        made += [box((.11, .030, .046), (x, 0, .40), PALE), box((.12, .005, .054), (x, .030, .40), PALE), pipe([(x - .045, .041, .40, .004), (x - .036, .042, .40, .0075), (x - .026, .041, .40, .004), (x - .018, .042, .40, .010), (x + .02, .041, .40, .009), (x + .046, .040, .40, .006)], PALE, 8, 2)]
    return made + [lathe([(.052, 0), (.052, .012), (.044, .014), (.042, .006), (0, .006)], PALE, (.70, 0, .40), sides=16), lathe([(0, .009), (.042, .009)], "#2f4f6b r0.2", (.70, 0, .40), sides=16)]


def roof(Y):
    made, low, high = [], Y(18.9), Y(24.1)
    run, up = CUT_AT - .10, high - low
    long, lean = math.hypot(run, up), math.degrees(math.atan2(up, run))
    def along(z0, z1, x, thick, wide, lift=0.0, finish=TIMBER): # A beam up the slope between two depths
        s, m = (z1 - z0) / math.cos(math.radians(lean)), (z0 + z1) / 2
        return box((wide, thick, s), (x, low + (m - .10) * up / run + lift, m), finish, turn=(-lean, 0, 0))
    made += [along(.095, CUT_AT, 0, .006, 1.98, .012, "#5d452f r0.7")]
    made += [box((1.98, .009, .010), (0, low + (z - .10) * up / run - .003, z), TIMBER, turn=(-lean, 0, 0)) for z in (.19, .30, .41)]
    made += [box((1.98, .016, .008), (0, high - .012, CUT_AT - .003), TIMBER), box((2.0, .010, .010), (0, high + .010, CUT_AT + .002), "#6f767c r0.7")]
    for i in range(27):
        x = -.95 + i * .0731
        if i % 2:
            made += [along(.10, CUT_AT, x, .007, .005, .003)]
            continue
        made += [along(.10, CUT_AT - .004, x, .012, .010, -.006), box((.011, .012, run - .01), (x, Y(18.4) + .002, .10 + run / 2), TIMBER), box((.010, high - Y(18.4) - .02, .010), (x, Y(18.4) + .012, CUT_AT - .008), TIMBER)]
        z = .30
        made += [box((.008, low + (z - .10) * up / run - Y(18.4) - .010, .009), (x, Y(18.4) + .012, z), TIMBER), box((.007, .009, CUT_AT - .345), (x, low + .26 * up / run - .015, (CUT_AT + .345) / 2), TIMBER)]
        s = math.hypot(.12, .085)
        made += [box((.006, s, .007), (x, Y(18.4) + .012, CUT_AT - .015), TIMBER, turn=(-math.degrees(math.atan2(.12, .085)), 0, 0))]
    # The treadwheel, and four bells in their frame
    wx, wy, wz = .45, Y(18.4) + .094, .40
    for dz in (-.016, .016):
        made += [tube([(wx + .078 * math.cos(math.tau * k / 16), wy + .078 * math.sin(math.tau * k / 16), wz + dz) for k in range(17)], .0035, PALE, sides=4)] + [tube([(wx - .078 * math.cos(b), wy - .078 * math.sin(b), wz + dz), (wx + .078 * math.cos(b), wy + .078 * math.sin(b), wz + dz)], .002, PALE, sides=4) for b in (math.pi * k / 4 for k in range(4))]
    made += [box((.005, .003, .032), (wx + .079 * math.cos(b), wy + .079 * math.sin(b) - .0015, wz), PALE, turn=(0, 0, math.degrees(b) + 90)) for b in (math.tau * k / 16 for k in range(16))]
    made += [box((.44, .011, .012), (-.79, Y(21.1), .43), WALNUT)] + [box((.011, Y(2.7), .012), (x, Y(18.4), .43), WALNUT) for x in (-.985, -.90, -.79, -.68, -.585)]
    for x, r in ((-.942, .034), (-.845, .030), (-.735, .027), (-.632, .023)):
        made += [lathe([(r * .92, 0), (r, .001), (r * .80, r * .36), (r * .62, r * .9), (r * .52, r * 1.35), (r * .30, r * 1.5), (0, r * 1.52)], BRASS, (x, Y(21.1) - r * 1.62, .43), sides=14), box((r * .5, r * .3, .008), (x, Y(21.1) - r * .16, .43), WALNUT)]
    return made


def furniture(Y):
    made, floor = [], Y(4) + .0015
    # The organ on its loft, with a case in three towers
    made += [box((.30, .014, .185), (-.838, Y(9) - .013, .392), WALNUT)] + [column(-.70, floor, z, Y(9) - .013 - floor, .006, WALNUT) for z in (.335, .47)]
    made += [box((.006, .008, .175), (-.694, Y(10.0), .397), WALNUT)] + [box((.004, Y(1.0), .004), (-.694, Y(9), .315 + k * .0166), WALNUT) for k in range(11)]
    made += [box((.10, .30, .165), (-.925, Y(9), .400), WALNUT), box((.115, .010, .175), (-.922, Y(9) + .075, .400), WALNUT), box((.05, .045, .07), (-.79, Y(9), .44), WALNUT), box((.022, .003, .06), (-.772, Y(9) + .038, .44), "#e2d8bd r0.7"), box((.016, .022, .055), (-.745, Y(9), .44), WALNUT)]
    for k in range(13):
        z = .330 + k * .0121
        tall = .15 + .075 * abs(math.cos(k * math.pi / 6))
        made += [lathe([(.002, 0), (.0052, .022), (.0052, tall)], "#c9ced2 r0.35 m0.8", (-.866 + (.005 if k in (0, 6, 12) else 0), Y(9) + .085, z), sides=6), box((.002, .003, .006), (-.8615 + (.005 if k in (0, 6, 12) else 0), Y(9) + .108, z), "#26211c r0.7")]
    for z, h in ((.330, .27), (.402, .27), (.474, .27)):
        made += [box((.022, .010, .030), (-.870, Y(9) + h + .062, z), WALNUT), lathe([(.010, 0), (.004, .012), (.006, .018), (0, .036)], GILT, (-.870, Y(9) + h + .072, z), sides=6)]
    # Pews with carved ends
    end = [(-.010, 0), (.011, 0), (.010, .018), (.004, .024), (-.002, .030), (-.003, .042), (-.006, .050), (-.009, .042), (-.010, .036)]
    for i in range(11):
        x = -.555 + i * .0485
        made += [cut_out(end, .004, TIMBER, (x, floor, z)) for z in (.348, .452)] + [box((.018, .003, .102), (x + .002, floor + .017, .400), TIMBER), box((.003, .036, .102), (x - .008, floor + .004, .400), TIMBER), box((.007, .002, .102), (x - .012, floor + .031, .400), TIMBER)]
    # The font, the pulpit with its sounding board, and the screen with the cross over it
    made += [lathe([(.017, 0), (.017, .005), (.008, .009), (.007, .026), (.018, .036), (.018, .048), (.013, .048), (.011, .040), (0, .040)], PALE, (-.62, floor, .42), sides=8)]
    made += [lathe([(.012, 0), (.006, .008), (.006, .038), (.022, .050), (.022, .088), (.024, .092), (.019, .092), (.019, .055), (0, .055)], WALNUT, (.44, floor, .345), sides=8), lathe([(0, .148), (.027, .148), (.028, .154), (.016, .160), (.004, .180), (0, .186)], WALNUT, (.44, floor, .345), sides=8), box((.004, .10, .018), (.44, floor + .06, .325), WALNUT)]
    screen = [(.0, 0), (.0, .115), (.155, .115), (.155, 0)]
    for k in range(3, -1, -1):
        screen += [(.0215 + k * .0375 + px, py) for px, py in window(.0145, .072, .026, steps=3)]
    made += [cut_out([(px - .0775, py) for px, py in screen], .008, WALNUT, (.482, floor, .407), (0, 90, 0)), box((.014, .006, .160), (.482, floor + .115, .407), GILT), box((.005, .075, .005), (.482, floor + .12, .468), WALNUT), box((.005, .005, .044), (.482, floor + .168, .468), WALNUT)]
    # Stalls under a row of little gables
    stall = [(-.075, 0), (.075, 0), (.075, .075)] + [p for k in range(5) for p in ((.075 - k * .030, .075), (.060 - k * .030, .094))] + [(-.075, .075)]
    made += [cut_out(stall, .006, WALNUT, (.865, floor, .327)), box((.150, .016, .022), (.865, floor, .342), WALNUT), box((.150, .026, .006), (.865, floor, .378), WALNUT), box((.150, .003, .014), (.865, floor + .026, .376), WALNUT)] + [box((.004, .034, .024), (.79 + k * .030, floor, .342), WALNUT) for k in range(6)]
    # The high altar: steps, a cloth, a cross, candles and a gilt screen
    made += [box((.075, .006, .17), (.950, floor, .400), PALE), box((.055, .006, .15), (.957, floor + .006, .400), PALE), box((.030, .040, .100), (.960, floor + .012, .410), PALE), box((.033, .003, .104), (.960, floor + .052, .410), "#f0ebdf r0.7"), box((.002, .034, .070), (.9435, floor + .018, .410), "#2f4a96 r0.7")]
    made += [box((.003, .046, .003), (.966, floor + .055, .410), GILT), box((.003, .003, .022), (.966, floor + .084, .410), GILT)] + [lathe([(.004, 0), (.0015, .004), (.0015, .022), (0, .022)], "#efe6cc r0.7", (.962, floor + .055, z), sides=6) for z in (.375, .445)]
    made += [cut_out(window(.055, .080, .055), .006, GILT, (.980, floor + .012, .412), (0, 90, 0))]
    # The gallery's own table, case and paintings, far behind
    made += [box((.05, .03, .02), (-.30, Y(9), .145), WALNUT), box((.034, .024, .012), (-.30, Y(9) + .03, .145), PALE), box((.055, .09, .016), (.31, Y(9), .128), WALNUT)]
    made += [part for x in (-.52, -.12, .10) for part in (box((.026, .034, .002), (x, Y(9) + .05, BACK + .002), GILT), box((.020, .028, .002), (x, Y(9) + .053, BACK + .003), "#3b2e22 r0.7"))]
    return made


# --- The instruments ------------------------------------------------------------------------------
# Each hangs with its middle at the origin, its face to +Z.

LEATHER, HONEY, AMBER = "#33231a r0.4", "#a5662b r0.4", "#8a4a20 r0.4"
EBONY, IVORY, GUT = "#1c1512 r0.4", "#e4d9bc r0.4", "#d9c08a r0.4"


def flat_outline(rows, steps=4):
    right = curve(rows, steps)
    return [(x, y) for x, y in right] + [(-x, y) for x, y in right[-2:0:-1]]


def plate(outline, rise, finish, z, face=1, rings=5):
    """A carved plate: the outline drawn in toward its spine while it swells to `rise`."""
    ys = [y for _, y in outline]
    low, high = min(ys), max(ys)
    dots, faces, n = [], [], len(outline)
    for k in range(rings + 1):
        t = k / rings
        up = rise * (1 - (1 - t) ** 2.2) - (.0018 * math.sin(math.pi * min(1, t * 4)) if t < .25 else 0) # A shallow channel along the edge
        for x, y in outline:
            m = (low + high) / 2
            dots.append((x * (1 - t), m + (y - m) * (1 - .55 * t), z + face * up))
        if k:
            faces += [((k - 1) * n + i, (k - 1) * n + (i + 1) % n, k * n + (i + 1) % n, k * n + i) for i in range(n)]
    return solid(dots, faces, finish, 60)


def aged(thing, edge, by=.45):
    """Darkens varnish toward the edge of a body whose middle is worn."""
    tint(thing, lambda at, color: color * (1.12 - by * min(1.0, (abs(at.x) / edge) ** 3)))
    return thing


def peg(x, y, z, side, long=.034, finish=EBONY):
    return lathe([(.0035, 0), (.0028, long * .55), (.0045, long * .62), (.0085, long * .72), (.0085, long * .95), (.004, long * 1.02), (0, long * 1.02)], finish, (x, y, z), (0, 0, -90 * side), 8)


def serpent():
    bends = [(-.02, .38, 0, .013), (.05, .32, 0, .016), (.12, .24, 0, .019), (.10, .14, 0, .022), (0, .08, 0, .025), (-.10, .02, 0, .028), (-.12, -.08, 0, .031), (-.03, -.15, 0, .034), (.08, -.18, 0, .037), (.145, -.27, 0, .041), (.10, -.37, 0, .045), (-.02, -.39, 0, .049), (-.12, -.34, 0, .053), (-.165, -.24, 0, .058)]
    body = pipe(bends, LEATHER, 16, 6, ends=False)
    tint(body, lambda at, color: color * (1.15 + .35 * noise.noise((at.x * 18, at.y * 18, at.z * 30)) + .25 * noise.noise((at.x * 90, at.y * 90, at.z * 90))))
    made, path = [body], curve(bends, 6)
    def band(i, wide=.007, more=.0022, finish=BRASS):
        p, q = Vector(path[i][:3]), Vector(path[min(i + 1, len(path) - 1)][:3])
        way = (q - p).normalized() if i + 1 < len(path) else (p - Vector(path[i - 1][:3])).normalized()
        r = path[i][3] + more
        return pipe([(*(p - way * wide), r - .0015), (*(p - way * wide * .6), r), (*(p + way * wide * .6), r), (*(p + way * wide), r - .0015)], finish, 16, 1, ends=False)
    made += [band(i) for i in (3, 14, 28, 40, 52, 66)]
    # The bell: a brass garland, and the dark inside of the tube
    end, last = Vector(path[-1][:3]), (Vector(path[-1][:3]) - Vector(path[-2][:3])).normalized()
    out = lambda d, r: (*(end + last * d), r)
    made += [pipe([out(-.030, .0575), out(-.028, .0605), out(-.004, .0615), out(.004, .0650), out(.007, .0640), out(.004, .0560)], BRASS, 20, 1, ends=False)]
    inside = pipe([out(.004, .0565), out(-.03, .052), out(-.08, .044), out(-.10, .001)], "#5a3d28 r0.4", 16, 1, ends=False)
    tint(inside, lambda at, color: color * max(.08, 1 + (Vector((at.x, at.y, at.z)) - end).dot(last) / .075))
    made += [inside]
    # The crook and an ivory mouthpiece
    made += [pipe([(-.020, .375, 0, .0150), (-.022, .392, 0, .0150), (-.030, .405, 0, .010), (-.062, .428, .002, .0085), (-.100, .420, .020, .0072), (-.124, .392, .036, .006)], BRASS, 12, 4)]
    made += [pipe([(-.122, .394, .035, .0065), (-.127, .388, .038, .008), (-.131, .382, .041, .007), (-.139, .371, .047, .013), (-.143, .365, .050, .0155), (-.1445, .363, .051, .0135), (-.138, .372, .046, .004)], IVORY, 14, 1, ends=False)]
    # Six holes in ivory rings, and three brass keys on saddles
    for i in (24, 26, 29, 43, 46, 49):
        x, y, _, r = path[i]
        made += [lathe([(.0045, -.001), (.0045, .0012), (.006, .0022), (.0088, .0014), (.0092, -.002)], IVORY, (x, y, r), FRONT, 12), lathe([(0, 0), (.0047, 0)], "#0d0907 r0.4", (x, y, r + .0004), FRONT, 10)]
    for i, long, turn in ((36, .060, 70), (57, .055, 150), (71, .050, 20)):
        x, y, _, r = path[i]
        a = math.radians(turn)
        dx, dy = math.cos(a) * long / 2, math.sin(a) * long / 2
        made += [tube([(x - dx, y - dy, r + .006), (x, y, r + .008), (x + dx, y + dy, r + .005)], .0022, BRASS, sides=6), lathe([(0, 0), (.0095, 0), (.0095, .003), (.004, .005), (0, .005)], BRASS, (x + dx, y + dy, r + .0005), FRONT, 12), cut_out(rounded(.012, .007, .003), .002, BRASS, (x - dx, y - dy, r + .007), (0, 0, turn)), box((.004, .010, .010), (x, y - .005, r), BRASS)]
    # Stays between the bends
    made += [tube([(.045, .095, 0), (.045, -.150, 0)], .0028, BRASS, sides=6), tube([(-.03, -.180, 0), (-.03, -.345, 0)], .0028, BRASS, sides=6)]
    return made


VIOL = [(0, -.24), (.055, -.238), (.105, -.205), (.130, -.150), (.124, -.095), (.094, -.060), (.084, -.052), (.074, -.020), (.072, .015), (.080, .046), (.094, .056), (.098, .085), (.088, .118), (.060, .148), (.032, .172), (.022, .198), (0, .202)]


def viol():
    body = flat_outline(VIOL, 3)
    small = [(x * .955, y * .965) for x, y in body]
    ribs = cut_out(small, .070, AMBER, r=.001)
    belly, back = plate(body, .016, HONEY, .0385), plate(body, .010, AMBER, -.0385, -1, 3)
    edge = [cut_out(body, .0045, AMBER, (0, 0, z), r=.0015) for z in (.0365, -.0365)]
    made = [ribs, aged(belly, .13), aged(back, .13)] + edge
    inlay = [(x * .93, y * .945 - .001, .0405) for x, y in body[::2]]
    made += [tube(inlay + inlay[:1], .0009, EBONY, sides=3)]
    # Neck, pegbox and a scroll
    made += [pipe([(0, .185, .024, .021), (0, .215, .030, .0165), (0, .32, .033, .0145), (0, .425, .031, .0145)], AMBER, 10, 3, .8)]
    made += [cut_out([(-.0135, .415), (.0135, .415), (.0115, .535), (-.0115, .535)], .030, AMBER, (0, .0, .012), (0, 0, 0), r=.003), box((.013, .095, .004), (0, .428, .0262), EBONY)]
    spiral = [(0, .530 + .001 * k + (.030 - .0020 * k) * math.sin(k * .62 - .2), .004 - (.030 - .0020 * k) * math.cos(k * .62 - .2) * .8 + .004, .0125 - .0004 * k) for k in range(13)]
    made += [pipe(spiral, AMBER, 8, 2), lathe([(0, -.019), (.0075, -.018), (.0085, 0), (.0075, .018), (0, .019)], AMBER, (0, .531, .006), (0, 0, 90), 10)]
    # Fingerboard with seven tied frets, tailpiece, bridge
    made += [box((.042, .385, .0065), (0, .045, .0505), EBONY, r=.0025), box((.034, .006, .010), (0, .427, .050), IVORY, r=.0015)] + [box((.0435, .0018, .0014), (0, .400 - .38 * (1 - 2 ** (-k / 12)) * 1.45, .0572), GUT) for k in range(1, 8)]
    made += [cut_out([(-.010, -.232), (.010, -.232), (.025, -.125), (.018, -.116), (-.018, -.116), (-.025, -.125)], .006, EBONY, (0, 0, .0660), (4, 0, 0), r=.002), box((.024, .004, .007), (0, -.120, .066), IVORY, r=.001), tube([(0, -.230, .062), (0, -.243, .050), (0, -.246, .030)], .003, EBONY, sides=6)]
    crown = [(-.034, 0), (-.022, 0), (-.018, .008), (-.008, .012), (.008, .012), (.018, .008), (.022, 0), (.034, 0), (.032, .009), (.026, .018), (.029, .028), (.018, .036), (0, .039), (-.018, .036), (-.029, .028), (-.026, .018), (-.032, .009)]
    made += [cut_out(crown, .005, "#c49a5e r0.4", (0, -.075, .0555), (90, 0, 0), r=.001, holes=[circle(.0045, 0, .025, 8)])]
    for side in (-1, 1): # Flame-shaped sound holes
        hole = [(.044, -.118), (.050, -.122), (.055, -.116), (.052, -.108), (.050, -.090), (.054, -.070), (.053, -.050), (.056, -.038), (.053, -.031), (.047, -.032), (.045, -.038), (.047, -.050), (.045, -.070), (.042, -.092), (.045, -.108)]
        made += [cut_out([(side * x, y) for x, y in hole][::side], .0016, "#120c09 r0.4", (0, 0, .0565), (0, side * 6, 0))]
        made += [peg(side * .010, .438 + k * .030 + (.014 if side > 0 else 0), .013, side) for k in range(3)]
    for i in range(6):
        x = i - 2.5
        made += [tube([(x * .0062, -.122, .0705), (x * .0088, -.0745, .0945 - abs(x) * .0012), (x * .0056, .430, .0605), (x * .0036, .450 + i * .012, .022)], .0007 + .00012 * i, GUT if i < 3 else STEEL, sides=4)]
    made += [lathe([(0, 0), (.007, .002), (.009, .005), (.007, .008), (0, .009)], EBONY, (0, -.244, 0), (180, 0, 0), 10)]
    return made


def bow():
    stick = pipe([(0, -.325, 0, .0052), (0, -.30, .001, .0052), (0, -.10, .010, .0046), (0, .12, .011, .0040), (0, .27, .003, .0036), (0, .305, -.007, .0040), (0, .322, -.020, .0030)], "#6b3419 r0.4", 8, 3)
    return [stick, cut_out([(-.022, -.300), (-.003, -.300), (-.003, -.245), (-.012, -.252), (-.022, -.262)], .010, EBONY, turn=(0, 90, 0), r=.0015), lathe([(0, 0), (.005, 0), (.0062, .004), (.005, .012), (0, .013)], IVORY, (0, -.338, 0), sides=10), box((.0075, .565, .0016), (0, -.256, -.0205), "#e3dbc4 r0.7"), lathe([(.0027, 0), (.0027, .001)], EBONY, (0, -.27, -.012), (0, 0, 90), 8)] + [tube([(0, -.235 + .004 * k, .004)] * 1 + [(0, -.231 + .004 * k, .004)], .0062, STEEL, sides=8) for k in (0, 2, 4)]


HURDY = [(0, -.222), (.050, -.219), (.096, -.196), (.118, -.150), (.114, -.105), (.092, -.068), (.086, -.030), (.092, .010), (.086, .055), (.062, .096), (.034, .116), (0, .122)]


def hurdy():
    body = flat_outline(HURDY, 3)
    made = [cut_out([(x * .96, y * .97) for x, y in body], .098, "#b98a4c r0.4", r=.001), aged(plate(body, .010, HONEY, .0515), .12), aged(plate(body, .012, AMBER, -.0515, -1, 3), .12)]
    made += [cut_out(body, .0045, EBONY, (0, 0, z), r=.0015) for z in (.0495, -.0495)]
    for k in range(11): # Staves down the sides
        a = math.pi * (k + .5) / 11
        made += [box((.0025, .001, .096), (.119 * math.cos(a) * 0, 0, 0), EBONY)] if False else []
    # The long key box with its lid ajar on brass hinges
    made += [box((.066, .262, .046), (0, -.022, .083), AMBER, r=.002), box((.074, .268, .006), (0, -.025, .109), HONEY, r=.0022), cut_out(rounded(.046, .18, .004), .0012, EBONY, (0, .105, .1124)), cut_out(rounded(.043, .177, .003), .0014, HONEY, (0, .105, .1126))] + [box((.003, .022, .010), (-.0365, y, .1035), BRASS, r=.001) for y in (.02, .18)] + [lathe([(0, 0), (.004, 0), (.004, .003), (0, .005)], BRASS, (.030, .105, .112), FRONT, 8)]
    # Neck, pegbox and a carved head with a collar
    made += [pipe([(0, .10, .022, .032), (0, .16, .026, .026), (0, .235, .030, .024), (0, .262, .030, .022)], AMBER, 10, 3, .8), box((.052, .090, .034), (0, .245, .030), AMBER, r=.004), box((.036, .072, .004), (0, .254, .0462), EBONY)]
    made += [pipe([(0, .328, .030, .022), (0, .342, .030, .019), (0, .352, .028, .022), (0, .372, .022, .020), (0, .392, .008, .017), (0, .396, -.010, .013), (0, .384, -.022, .008)], AMBER, 10, 3), lathe([(.021, 0), (.025, .003), (.021, .006)], GILT, (0, .336, .030), sides=12)]
    made += [peg(side * .024, .262 + k * .019, .034, side, .036) for side in (-1, 1) for k in range(3)]
    # The wheel under its bent cover, tailpiece, bridges and strings
    hood = [[(.074 * math.cos(math.pi * k / 10), y, .058 + .040 * math.sin(math.pi * k / 10)) for k in range(11)] for y in (-.092, -.058)]
    made += [modify(skin(hood, HONEY), "SOLIDIFY", thickness=.003), lathe([(.001, -.006), (.062, -.006), (.062, .006), (.001, .006)], "#caa36a r0.4", (0, -.075, .040), sides=24)]
    made += [cut_out([(-.022, -.214), (.022, -.214), (.030, -.170), (-.030, -.170)], .006, EBONY, (0, 0, .068), r=.0015), box((.060, .005, .022), (0, -.150, .060), "#c49a5e r0.4", r=.001), box((.020, .005, .020), (-.066, -.030, .056), "#c49a5e r0.4", r=.001), box((.020, .005, .020), (.066, -.030, .056), "#c49a5e r0.4", r=.001)]
    made += [tube([(x * .5, -.172, .072), (x, -.148, .083), (x, -.024, .083)], .0009, GUT, sides=4) for x in (-.012, .012)] + [tube([(side * .024, -.172, .071), (side * .066, -.028, .078), (side * .046, .10, .060), (side * .014, .262, .048)], .0012, GUT, sides=4) for side in (-1, 1)]
    for side in (-1, 1): # Two small roses cut in the belly
        made += [lathe([(0, 0), (.012, 0), (.013, .0012), (.014, 0)], "#120c09 r0.4", (side * .058, .045, .0575), FRONT, 12)] + [tube([(side * .058 + .011 * math.cos(b), .045 + .011 * math.sin(b), .0585), (side * .058 - .011 * math.cos(b), .045 - .011 * math.sin(b), .0585)], .0009, HONEY, sides=3) for b in (0, math.pi / 3, math.pi * 2 / 3)]
    for i in range(10): # Keys: ivory buttons on their slides
        y = -.004 + i * .0225
        made += [box((.016, .006, .007), (.039, y, .084), "#c49a5e r0.4"), box((.009, .013, .011), (.049, y - .0035, .082), IVORY if i not in (1, 4, 6) else EBONY, r=.0022)]
    return made + [lathe([(0, 0), (.010, 0), (.008, .006), (.006, .012)], BRASS, (0, -.222, 0), (180, 0, 0), 12)]


def crank():
    """It turns around the upright line through its origin."""
    return [pipe([(0, .02, 0, .0045), (0, -.012, 0, .0045), (.010, -.021, 0, .0045), (.030, -.024, .008, .0042), (.050, -.024, -.004, .0042), (.059, -.030, 0, .0042), (.060, -.040, 0, .0035), (.060, -.084, 0, .0035)], STEEL, 8, 3), lathe([(.004, -.086), (.0095, -.084), (.0135, -.070), (.0115, -.056), (.007, -.047), (.009, -.043), (.004, -.041)], AMBER, (.060, 0, 0), sides=12), lathe([(0, -.092), (.005, -.091), (.006, -.087), (.003, -.085)], BRASS, (.060, 0, 0), sides=8)]


# --- Their case -----------------------------------------------------------------------------------

CASE = (2.3, .46, .74) # Its width, the depth of the cupboard below and where the niches start
TONE, DARKER = OAK + " #ffffff", OAK + " #8f7d70"
VELVET = "#3a5cab r0.95"


def linenfold(wide, high, at, finish=TONE):
    """A panel carved like hung cloth."""
    thing = sheet((wide, high), finish, at, FRONT, (28, 8))
    def fold(p):
        u, v = p.x / wide + .5, p.z / high + .5
        end = .035 + .030 * abs(math.sin(u * math.pi * 3)) # The hems rise and fall with the folds
        deep = min(1, max(0, (min(v, 1 - v) - end) / .02))
        inside = min(1, max(0, (.5 - abs(u - .5) - .04) / .02))
        return Vector((p.x, p.y + inside * deep * (.007 + .017 * abs(math.sin(u * math.pi * 3)) ** .6), p.z))
    return bend(thing, fold)


def pleated(wide, high, at, folds=15):
    thing = sheet((wide, high), VELVET, at, FRONT, (folds * 4, 4))
    bend(thing, lambda p: Vector((p.x, p.y + .007 * math.sin((p.x / wide + .5) * math.tau * folds + .5 * math.sin(p.z * 5)), p.z)))
    return tint(thing, lambda p, color: color * (.62 + .50 * min(1, max(0, (p.z - at[2]) / .014 + .5))))


def turned_post(x, y, z, high, r=.017):
    return lathe([(r * 1.5, 0), (r * 1.5, .03), (r * 1.1, .04), (r * .85, .06), (r, high * .3), (r * .85, high * .48), (r * 1.3, high * .5), (r * .85, high * .52), (r, high * .72), (r * .85, high - .05), (r * 1.3, high - .035), (r * 1.5, high - .02), (r * 1.5, high)], TONE, (x, y, z), sides=12)


def case():
    w, d, foot = CASE
    made = [box((w, .62, d - .03), (0, .06, (d - .03) / 2), DARKER), box((w + .06, .09, d + .04), (0, 0, (d + .04) / 2), DARKER, r=.012), box((w + .03, .02, d + .02), (0, .09, (d + .02) / 2), TONE, r=.008), box((w + .08, .032, d + .06), (0, .712, (d + .06) / 2), TONE, r=.012), box((w + .04, .022, d + .03), (0, .692, (d + .03) / 2), DARKER, r=.008)]
    for i in range(6): # Stiles, with a small buttress on each
        x = (i - 2.5) * (w - .07) / 5
        made += [box((.07, .59, .03), (x, .105, d - .018), TONE, r=.004), cut_out([(0, 0), (.026, 0), (.026, .22), (.014, .25), (.014, .43), (0, .47)], .026, TONE, (x, .11, d - .004), (0, -90, 0), r=.002)]
    made += [box((w - .02, .05, .026), (0, y, d - .018), TONE, r=.004) for y in (.105, .645)]
    made += [linenfold((w - .07) / 5 - .066, .485, ((i - 2) * (w - .07) / 5, .400, d - .022)) for i in range(5)]
    # The niches
    made += [box((w, 1.36, .02), (0, foot, .010), DARKER)] + [box((.032, 1.36, .285), (side * (w / 2 - .016), foot, .1425), TONE, r=.004) for side in (-1, 1)] + [box((.022, 1.33, .20), (x, foot, .10), TONE, r=.004) for x in (-.38, .38)]
    made += [pleated(.715, 1.25, (x, 1.375, .036)) for x in (-.752, 0, .752)]
    made += [box((.725, .03, .035), (x, foot, .040), TONE, r=.006) for x in (-.752, 0, .752)]
    made += [turned_post(x, foot, .262, 1.03) for x in (-w / 2 + .045, -.38, .38, w / 2 - .045)]
    for x in (-.754, 0, .754): # A cusped arch over each, with a rose in either corner
        wide = .354
        cusp = []
        for k in range(25):
            t = k / 24
            px = wide * math.cos(math.pi * t)
            cusp.append((px, .015 + .215 * math.sin(math.pi * t) ** .72 - .030 * abs(math.sin(math.pi * t * 5)) ** .6 * (0 < t < 1)))
        made += [cut_out([(.372, 0), (.372, .30), (-.372, .30), (-.372, 0)] + cusp[::-1], .024, TONE, (x, foot + 1.03, .262), r=.003, holes=[circle(.034, s * .300, .225, 12) for s in (-1, 1)])]
        for s in (-1, 1):
            made += [tube([(x + s * .300 + .034 * math.cos(b), foot + 1.255 + .034 * math.sin(b), .262), (x + s * .300 - .034 * math.cos(b), foot + 1.255 - .034 * math.sin(b), .262)], .005, TONE, sides=6) for b in (math.pi / 4, -math.pi / 4)] + [lathe([(0, 0), (.012, 0), (.010, .006), (0, .010)], GILT, (x + s * .300, foot + 1.255, .268), FRONT, 10)]
    # The cornice, and a row of leaves along the top
    made += [box((w + .02, .03, .30), (0, 2.065, .15), DARKER, r=.006), box((w + .07, .03, .335), (0, 2.092, .1675), TONE, r=.012), box((w + .11, .030, .36), (0, 2.119, .18), TONE, r=.010)]
    crest = [(-1.18, 0), (1.18, 0), (1.18, .012)]
    for k in range(19):
        x = 1.18 - (k + .5) * 2.36 / 19
        crest += [(x + .052, .014), (x + .040, .030), (x + .026, .026), (x + .016, .034), (x + .024, .046), (x + .012, .056), (x, .078), (x - .012, .056), (x - .024, .046), (x - .016, .034), (x - .026, .026), (x - .040, .030), (x - .052, .014)]
    made += [cut_out(crest + [(-1.18, .012)], .016, TONE, (0, 2.148, .335))]
    # Brass hooks that the instruments hang on
    hook = lambda x, y, z: [tube([(x, y, .03), (x, y - .004, z), (x, y + .016, z + .012)], .0045, BRASS, sides=6), lathe([(0, 0), (.014, 0), (.011, .006), (0, .008)], BRASS, (x, y, .042), FRONT, 10)]
    for x, y, z in ((-.70, 1.508, .11), (-.71, 1.262, .10), (-.03, 1.750, .10), (.03, 1.750, .10), (.73, 1.695, .11), (.79, 1.695, .11), (.225, 1.668, .115), (.245, 1.668, .115)):
        made += hook(x, y, z)
    return made


# --- The bench along the gallery ------------------------------------------------------------------

def ledge():
    seat = [(-.18, .442), (.150, .442), (.157, .446), (.162, .456), (.172, .460), (.180, .468), (.180, .486), (.172, .494), (-.18, .494)]
    made = [cut_out(seat, 1.5, STONE, turn=(0, -90, 0), r=.003)]
    # Two feet like small brackets, with a trefoil sunk in the side
    foot = [(-.155, 0), (.155, 0), (.155, .040), (.140, .052), (.118, .072), (.104, .120), (.100, .200), (.106, .280), (.126, .340), (.150, .378), (.158, .400), (.158, .4425), (-.155, .4425)]
    for x in (-.52, .52):
        trefoil = [(-.028 + .062 * math.cos(b) * (.72 + .28 * abs(math.cos(1.5 * b))), .235 + .062 * math.sin(b) * (.72 + .28 * abs(math.cos(1.5 * b)))) for b in (math.tau * k / 24 for k in range(24))]
        made += [cut_out(foot, .13, STONE, (x, 0, 0), (0, -90, 0), r=.006, holes=[trefoil])]
    made += [box((.90, .055, .05), (0, .385, -.02), STONE, r=.010)]
    return made


def cushion():
    """Three seats' worth of old velvet, buttoned and pressed down where people sit."""
    wide, deep, thick = 1.16, .290, .058
    buttons = [(x * .165 - .495, z * .10 - .05) for x in range(7) for z in range(2)]
    def height(x, z):
        u, v = min(1, (wide / 2 - abs(x)) / .045), min(1, (deep / 2 - abs(z)) / .045)
        h = thick * (max(0, u) * (2 - max(0, u))) ** .5 * (max(0, v) * (2 - max(0, v))) ** .5
        for bx, bz in buttons:
            far = math.hypot(x - bx, z - bz)
            h -= .022 * math.exp(-(far / .024) ** 2) * (h / thick)
        h -= .010 * math.exp(-((abs(x) - .30) / .16) ** 2) * (h / thick)
        return h + .0025 * noise.noise((x * 14, z * 14, 0))
    top = sheet((wide, deep), VELVET, (0, .4945, 0), parts=(58, 18))
    bend(top, lambda p: Vector((p.x, max(.004, height(p.x, p.z)), p.z)))
    tint(top, lambda at, color: color * (.70 + .42 * min(1, max(0, (at.y - .4945) / thick))) * (1 + .10 * noise.noise((at.x * 9, at.z * 9, 2))))
    cord = rounded(wide + .004, deep + .004, .022, steps=4)
    made = [top, box((wide - .02, .008, deep - .02), (0, .4945, 0), "#24407f r0.95"), tube([(x, .501, z) for x, z in cord + cord[:1]], .0062, "#b8964e r0.95", sides=6)]
    made += [lathe([(0, .002), (.009, .001), (.007, .005), (0, .007)], "#22397a r0.95", (x, .4945 + height(x, z) - .001, z), sides=8) for x, z in buttons]
    for sx in (-1, 1): # A tassel at each corner
        for sz in (-1, 1):
            made += [lathe([(0, 0), (.009, .001), (.007, .026), (.004, .032), (.007, .037), (0, .042)], "#b8964e r0.95", (sx * (wide / 2 + .006), .4965, sz * (deep / 2 + .004)), (0, sz * sx * -40, sx * 76), 8)]
    return made


# --- A music stand --------------------------------------------------------------------------------

def stand_foot():
    made = [lathe([(0, .10), (.034, .10), (.038, .112), (.030, .126), (.018, .150), (.026, .19), (.029, .24), (.020, .32), (.015, .37), (.022, .385), (.015, .40), (.016, .60), (.019, .70), (.024, .715), (.024, .73), (.017, .745), (.017, .76), (0, .76)], TONE, sides=14)]
    for i in range(3):
        a = math.tau * i / 3 + math.pi / 2
        c, s = math.cos(a), math.sin(a)
        made += [pipe([(.022 * c, .150, .022 * s, .012), (.070 * c, .160, .070 * s, .013), (.130 * c, .115, .130 * s, .011), (.180 * c, .045, .180 * s, .009), (.225 * c, .018, .225 * s, .010), (.246 * c, .013, .246 * s, .013), (.258 * c, .011, .258 * s, .008)], TONE, 8, 3, .8)]
    return made + [lathe([(.012, 0), (.021, .002), (.021, .022), (.012, .026)], BRASS, (0, .755, 0), sides=14), tube([(0, .769, .018), (0, .769, .040)], .004, BRASS, sides=6), lathe([(0, 0), (.011, 0), (.011, .006), (0, .008)], BRASS, (0, .769, .040), FRONT, 10)]


def stand_desk():
    """y = 0 is the height of the ledge. The paper leans on the board, which slopes back 20 degrees."""
    lean = -20.05
    c, s = math.cos(math.radians(lean)), math.sin(math.radians(lean))
    at = lambda x, y, z: (x, y * c - z * s, y * s + z * c)
    back = [(.20, 0), (.225, .10), (.225, .24), (.205, .285), (.150, .300), (.095, .305), (.05, .330), (0, .345), (-.05, .330), (-.095, .305), (-.150, .300), (-.205, .285), (-.225, .24), (-.225, .10), (-.20, 0)]
    lyre = [[(side * x, y) for x, y in ((.128, .070), (.178, .075), (.190, .150), (.180, .240), (.128, .262))][::side] for side in (-1, 1)]
    made = [cut_out(back, .012, TONE, turn=(lean, 0, 0), r=.003, holes=lyre)]
    made += [tube([at(side * .155, .07, 0), at(side * .150, .165, 0), at(side * .158, .262, 0)], .0045, TONE, sides=6, smooth=3) for side in (-1, 1)]
    made += [box((.44, .012, .050), at(0, -.010, .024), TONE, r=.004, turn=(lean, 0, 0)), box((.44, .020, .007), at(0, -.008, .046), TONE, r=.003, turn=(lean, 0, 0))]
    # A brass plate at the back joins it to the rod
    made += [lathe([(0, -.32), (.0095, -.32), (.0095, .030), (.013, .034), (.013, .050), (0, .052)], BRASS, (0, 0, -.034), sides=12), box((.05, .07, .006), at(0, .035, -.010), BRASS, r=.002, turn=(lean, 0, 0)), box((.020, .030, .030), (0, .020, -.030), BRASS, r=.003)]
    return made


# --- The harmonium in the stair hall --------------------------------------------------------------

def harmonium():
    """The wall is at z = 0. Its keys are made by school_harmonium.gd, with their front edge at z = .42, y = .735."""
    w, wood = 1.06, TONE
    cheek = [(.0, 0), (.33, 0), (.33, .05), (.30, .08), (.29, .60), (.31, .655), (.44, .68), (.455, .70), (.455, .765), (.430, .790), (.365, .80), (.330, .83), (.315, .90), (.300, 1.02), (.0, 1.02)]
    made = [cut_out([(-z, y) for z, y in cheek][::-1], .036, wood, (side * (w / 2 - .018), 0, 0), (0, 90, 0), r=.004) for side in (-1, 1)]
    made += [box((w - .06, .99, .018), (0, .02, .012), DARKER), box((w + .04, .022, .335), (0, 1.02, .1675), wood, r=.008), box((w + .01, .018, .315), (0, 1.004, .1575), DARKER, r=.006)]
    made += [box((w - .07, .028, .19), (0, .690, .345), wood, r=.004), box((w - .07, .022, .022), (0, .716, .438), wood, r=.004)] # The key bed and its rail
    made += [box((.052, .060, .165), (side * (w / 2 - .064), .716, .350), DARKER, r=.008) for side in (-1, 1)]
    # Below: a frame with fretwork over red cloth, and the two treadles
    made += [box((w - .07, .10, .03), (0, .59, .270), wood, r=.004), box((w - .07, .045, .03), (0, .255, .270), wood, r=.004)] + [box((.06, .30, .026), (x, .295, .270), wood, r=.004) for x in (-w / 2 + .066, 0, w / 2 - .066)]
    for side in (-1, 1):
        x = side * .232
        holes = [circle(.020, dx * .058 + (.029 if row % 2 else 0) - .116 - (0 if row % 2 else 0), .045 + row * .052, 8) for row in range(5) for dx in range(5 - (row % 2))]
        made += [cut_out([(-.205, -.004), (.205, -.004), (.205, .292), (-.205, .292)], .010, wood, (x, .300, .266), holes=[[(px, py) for px, py in h] for h in holes]), box((.41, .30, .004), (x, .298, .252), "#7d2a2a r0.95")]
    made += [box((w - .07, .25, .010), (0, .01, .09), DARKER)]
    # Above: the stop board, a carved music desk and brackets for candles
    made += [box((w - .07, .085, .016), (0, .775, .262), wood, r=.003, turn=(-8, 0, 0)), box((w - .07, .15, .014), (0, .862, .248), wood, r=.003)]
    for i in range(8):
        x = (i - 3.5) * .098
        made += [lathe([(0, 0), (.007, 0), (.007, .016), (.013, .018), (.015, .026), (.012, .031), (0, .032)], EBONY, (x, .820, .264), (82, 0, 0), 12), lathe([(0, 0), (.0095, 0)], IVORY, (x, .8250, .2968), (82, 0, 0), 12)]
    desk = [(-.27, 0), (.27, 0), (.275, .06), (.255, .13), (.20, .165), (.13, .170), (.07, .200), (0, .215), (-.07, .200), (-.13, .170), (-.20, .165), (-.255, .13), (-.275, .06)]
    made += [cut_out(desk, .012, wood, (0, 1.052, .235), (-14, 0, 0), r=.003, holes=[circle(.022, 0, .135, 12)] + [circle(.022, s * .040, .095, 12) for s in (-1, 1)] + [rounded(.10, .07, .02, s * .165, .075) for s in (-1, 1)]), box((.56, .012, .045), (0, 1.042, .252), wood, r=.004)]
    for side in (-1, 1):
        x = side * .43
        made += [lathe([(0, 0), (.026, 0), (.022, .006), (0, .010)], BRASS, (x, .935, .255), FRONT, 14), tube([(x, .935, .262), (x, .915, .30), (x, .930, .335), (x, .955, .340)], .005, BRASS, sides=6, smooth=3), lathe([(0, 0), (.030, .002), (.033, .008), (.012, .008), (.012, .022), (0, .022)], BRASS, (x, .955, .340), sides=16), lathe([(0, 0), (.0105, 0), (.0105, .082), (.004, .088), (0, .087)], "#e8dcbd r0.7", (x, .972, .340), sides=10)]
        made += [tube([(side * (w / 2 + .004), .60 - .05, .13), (side * (w / 2 + .028), .60 - .04, .13), (side * (w / 2 + .028), .60 - .04, .23), (side * (w / 2 + .004), .60 - .05, .23)], .006, BRASS, sides=6, smooth=3)]
    return made


def treadle():
    """Hinged at its back edge, at the origin."""
    return [box((.205, .016, .270), (0, -.008, .135), TONE, r=.004), box((.185, .008, .235), (0, .008, .140), "#6d2f2a r0.95", r=.003), box((.209, .020, .014), (0, -.010, .272), BRASS, r=.003)]


# --- Boards ---------------------------------------------------------------------------------------

def name_board():
    """For gilt letters, 1.32 m wide. The wall is at z = 0 and the letters stand at z = .026."""
    outline = [(-.66, -.075), (-.625, -.095), (.625, -.095), (.66, -.075), (.66, .075), (.625, .095), (.12, .095), (.07, .118), (0, .128), (-.07, .118), (-.12, .095), (-.625, .095), (-.66, .075)]
    line = [(x * .955, y * .78) for x, y in outline]
    return [cut_out(outline, .020, TONE, (0, 0, .014), r=.005), cut_out([(x * .972, y * .87) for x, y in outline], .003, DARKER, (0, 0, .0245)), tube([(x, y, .0265) for x, y in line + line[:1]], .0018, GILT, sides=4)] + [lathe([(0, 0), (.010, 0), (.008, .004), (0, .006)], BRASS, (side * .642, 0, .024), FRONT, 10) for side in (-1, 1)]


def hymn_board():
    """A gabled board with four rows for the numbers. The wall is at z = 0, and the origin in its middle."""
    outline = [(-.19, -.36), (.19, -.36), (.19, .26), (.21, .275), (0, .43), (-.21, .275), (-.19, .26)]
    made = [cut_out(outline, .022, TONE, (0, 0, .014), r=.005), box((.44, .024, .055), (0, -.378, .024), TONE, r=.007)]
    for side in (-1, 1):
        long, lean = math.hypot(.24, .177), math.degrees(math.atan2(.177, .24))
        made += [box((long, .022, .050), (side * .117, .352, .026), TONE, r=.006, turn=(0, 0, -side * lean)), lathe([(0, 0), (.013, .002), (.010, .012), (.014, .024), (0, .040)], TONE, (side * .205, -.400, .024), (180, 0, 0), 10)]
    made += [box((.33, .010, .012), (0, y, .029), TONE, r=.002) for y in (-.338, -.200, -.062, .076, .214)] + [box((.335, .128, .003), (0, y, .0245), "#241a14 r0.7") for y in (-.328, -.190, -.052, .086)]
    return made + [box((.012, .10, .010), (0, .262, .028), GILT, r=.002), box((.062, .012, .010), (0, .326, .028), GILT, r=.002)]


def honors_board():
    """A tall panel for the names of the choirmasters, 1.0 m wide and 1.5 m high."""
    made = [box((1.0, 1.42, .020), (0, -.71, .010), DARKER)] + [box((.09, 1.31, .034), (side * .455, -.615, .018), TONE, r=.006) for side in (-1, 1)] + [box((1.0, .10, .036), (0, -.71, .018), TONE, r=.006), box((1.10, .035, .075), (0, .70, .035), TONE, r=.012), box((1.06, .022, .055), (0, .682, .027), DARKER, r=.007), box((1.10, .030, .065), (0, -.735, .032), TONE, r=.010)]
    crest = [(-.40, 0), (.40, 0), (.36, .035), (.27, .045), (.22, .080), (.13, .090), (.08, .150), (0, .185), (-.08, .150), (-.13, .090), (-.22, .080), (-.27, .045), (-.36, .035)]
    made += [cut_out(crest, .024, TONE, (0, .735, .020), r=.005), box((.018, .105, .010), (0, .762, .034), GILT, r=.003), box((.070, .018, .010), (0, .822, .034), GILT, r=.003)]
    line = rounded(.80, 1.16, .03, 0, .035, 3)
    return made + [tube([(x, y, .0215) for x, y in line + line[:1]], .002, GILT, sides=4)] + [lathe([(0, 0), (.020, 0), (.016, .008), (.008, .010), (0, .016)], GILT, (sx * .455, y, .036), FRONT, 12) for sx in (-1, 1) for y in (-.66, .60)]


# --- The song school's furniture ------------------------------------------------------------------


def polished(thing, places, by=.45):
    """Paler where people sit or lean. Each place is (x, z, how far)."""
    tint(thing, lambda at, color: color * (1 + by * max(math.exp(-(((at.x - x) / far) ** 2 + ((at.z - z) / .16) ** 2)) for x, z, far in places)))
    return thing


def bench():
    top = [(-.17, .438), (.17, .438), (.180, .446), (.180, .466), (.172, .475), (-.172, .475), (-.180, .466), (-.180, .446)]
    plank = kit.box((2.1, .037, .36), (0, .438, 0), TONE, .009, steps=2)
    cut(plank, 24)
    made = [polished(plank, [(x, 0, .20) for x in (-.65, 0, .65)])]
    side = [(-.165, 0), (-.085, 0), (-.060, .045), (0, .062), (.060, .045), (.085, 0), (.165, 0), (.165, .035), (.120, .075), (.095, .170), (.100, .290), (.135, .365), (.155, .438), (-.155, .438), (-.135, .365), (-.100, .290), (-.095, .170), (-.120, .075), (-.165, .035)]
    trefoil = [(.040 * math.cos(b) * (.70 + .30 * abs(math.cos(1.5 * b))), .245 + .040 * math.sin(b) * (.70 + .30 * abs(math.cos(1.5 * b)))) for b in (math.tau * k / 24 for k in range(24))]
    made += [cut_out(side, .044, TONE, (x, 0, 0), (0, 90, 0), r=.005, holes=[trefoil]) for x in (-.86, .86)]
    rail = [(-.93, .438), (-.93, .375), (-.80, .355), (-.70, .345), (-.40, .372), (0, .380), (.40, .372), (.70, .345), (.80, .355), (.93, .375), (.93, .438)]
    made += [cut_out(rail, .022, DARKER, (0, 0, z), r=.003) for z in (-.128, .128)]
    return made + [box((1.86, .052, .026), (0, .110, 0), TONE, r=.006)] + [box((.030, .080, .016), (x, .096, 0), DARKER, r=.004) for x in (-.905, .905)]


def cut(thing, parts):
    """Slices a long thing across, so that its color can change along it."""
    mesh = bmesh.new()
    mesh.from_mesh(thing.data)
    xs = [v.co.x for v in mesh.verts]
    low, high = min(xs), max(xs)
    for i in range(1, parts):
        bmesh.ops.bisect_plane(mesh, geom=mesh.verts[:] + mesh.edges[:] + mesh.faces[:], plane_co=(low + (high - low) * i / parts, 0, 0), plane_no=(1, 0, 0))
    mesh.to_mesh(thing.data)
    mesh.free()


def desk():
    """Its drawers face -Z, where the chair is. The one in the middle is made by school_desk.gd."""
    made = [box((1.50, .026, .74), (0, .770, 0), TONE, r=.009, steps=2), box((1.455, .022, .70), (0, .750, 0), DARKER, r=.008)]
    # Blue leather let into the top, with a line of gold round it
    made += [cut_out(rounded(1.24, .50, .02), .0016, "#3a5cab r0.6", (0, .7965, 0), (-90, 0, 0))]
    line = rounded(1.19, .45, .012, steps=3)
    made += [tube([(x, .7974, z) for x, z in line + line[:1]], .0014, GILT, sides=4)]
    for x in (-.50, .50):
        made += [box((.40, .66, .62), (x, .09, 0), TONE, r=.004), box((.435, .080, .655), (x, 0, 0), DARKER, r=.006), box((.420, .022, .640), (x, .078, 0), TONE, r=.009)]
        for k in range(3):
            y = .125 + k * .205
            made += [box((.345, .180, .014), (x, y, -.313), DARKER, r=.004), box((.300, .136, .014), (x, y + .022, -.319), TONE, r=.006)]
            made += [cut_out(rounded(.085, .030, .012), .003, BRASS, (x, y + .098, -.3275)), tube([(x - .030, y + .098, -.329), (x - .028, y + .078, -.346), (x + .028, y + .078, -.346), (x + .030, y + .098, -.329)], .0038, BRASS, sides=6, smooth=3)]
        # A panel on the outer side and one to the room
        out = 1 if x > 0 else -1
        made += panel(.50, .56, (x + out * .200, .135, 0), 90 * out) + panel(.30, .56, (x, .135, .310), 0)
    made += [box((.60, .56, .016), (0, .19, .285), DARKER)] + panel(.50, .46, (0, .24, .293), 0)
    made += [box((.60, .016, .58), (0, .635, 0), DARKER)] + [box((.025, .10, .60), (s * .288, .65, -.005), TONE) for s in (-1, 1)]
    # A brass inkstand with two glass wells and a pen
    x, y, z = -.40, .7965, .19
    made += [cut_out(rounded(.24, .11, .02), .010, BRASS, (x, y + .005, z), (-90, 0, 0), r=.002)]
    for dx in (-.065, .065):
        made += [lathe([(.026, 0), (.028, .004), (.028, .030), (.018, .038), (.018, .044), (0, .044)], "#26364a r0.3", (x + dx, y + .010, z), sides=14), lathe([(.020, .043), (.021, .047), (.014, .054), (.004, .057), (.006, .063), (0, .067)], BRASS, (x + dx, y + .010, z), sides=14)]
    made += [tube([(x - .085, y + .016, z + .040), (x + .085, y + .016, z + .040)], .0042, EBONY, sides=8), lathe([(.0045, 0), (.0045, .016), (.001, .030), (0, .030)], STEEL, (x + .085, y + .016, z + .040), (0, 0, -90), 8)]
    return made


def panel(w, h, at, turn, m=None):
    """A raised panel in a molded frame, against a side of something."""
    a = math.radians(turn)
    put = lambda out: (at[0] + out * math.sin(a), at[1] + h / 2, at[2] + out * math.cos(a))
    inside = rounded(w - .012, h - .012, .004, steps=1)
    return [cut_out(rounded(w, h, .004, steps=1), .016, DARKER, put(.006), (0, turn, 0), r=.004, holes=[rounded(w - .05, h - .05, .003, steps=1)]), cut_out(rounded(w - .095, h - .095, .003, steps=1), .012, m or TONE, put(.003), (0, turn, 0), r=.005)]


def cloth():
    """The cover of the bell table: it lies flat and falls in folds, deeper at the corners."""
    w, d, r, top = 2.55, .67, .035, .858
    loop = []
    for quarter, (sx, sz) in enumerate(((1, 1), (-1, 1), (-1, -1), (1, -1))):
        for i in range(5):
            b = math.pi / 2 * (quarter + i / 4)
            loop.append((sx * (w / 2 - r) + r * math.cos(b), sz * (d / 2 - r) + r * math.sin(b), math.cos(b), math.sin(b)))
        c, e = loop[-1], None
        b = math.pi / 2 * (quarter + 1)
        nx, nz = [(-1, 1), (-1, -1), (1, -1), (1, 1)][quarter]
        to = (nx * (w / 2 - r) + r * math.cos(b), nz * (d / 2 - r) + r * math.sin(b))
        n = 46 if quarter % 2 == 0 else 12
        loop += [(c[0] + (to[0] - c[0]) * k / n, c[1] + (to[1] - c[1]) * k / n, math.cos(b), math.sin(b)) for k in range(1, n)]
    drops = [(0, .0), (.004, .006), (.007, .020), (.010, .060), (.013, .120), (.016, .180), (.018, .236)]
    along, rows = 0, []
    folds = []
    for i, (x, z, _, _) in enumerate(loop):
        px, pz = loop[i - 1][:2]
        along += math.hypot(x - px, z - pz) if i else 0
        corner = math.exp(-((w / 2 - abs(x)) / .07) ** 2 - ((d / 2 - abs(z)) / .07) ** 2)
        folds.append(.008 * math.sin(along * 34 + 2 * noise.noise((along * 1.7, 0, 0))) + .006 * noise.noise((along * 5, 3, 0)) + .034 * corner)
    for out, down in drops:
        t = (down / .236) ** 1.2
        rows.append([(x + nx * (out + f * t), top - down - .006 * t * math.sin(k * .9), z + nz * (out + f * t)) for k, ((x, z, nx, nz), f) in enumerate(zip(loop, folds))])
    skirt = skin([row + row[:1] for row in rows], VELVET)
    n = len(loop)
    tint(skirt, lambda at, color: color * (.74 + .26 * min(1, max(0, (at.y - .60) / .25)) + .10 * noise.noise((at.x * 20, at.z * 20, 1))))
    made = [skirt, solid([(x, top, z) for x, z, _, _ in loop], [tuple(range(n))], VELVET, smooth=False)]
    hem = lambda k, up: [(x + nx * .003, y + up, z + nz * .003) for (x, y, z), (_, _, nx, nz) in zip(rows[k] + rows[k][:1], loop + loop[:1])]
    gold = "#b8964e r0.95"
    made += [tube(hem(6, 0), .0045, gold, sides=5), tube(hem(6, .030), .0018, gold, sides=4)]
    fringe = [hem(6, 0), [(x, y - (.026 if i % 2 else .018), z) for i, (x, y, z) in enumerate(hem(6, 0))]]
    return made + [skin(fringe, gold)]


def marks():
    """A tall board on a foot. Its face is at z = .030, .70 m wide around x = .29, and school_marks.gd draws on it."""
    x, face = .29, "#b8a27c r0.7"
    board = [(-.36, .10), (.36, .10), (.36, 1.86)] + arch(.36, 1.86, .30, steps=6)[1:-1] + [(-.36, 1.86)]
    planks = cut_out(board, .020, face, (x, 0, .020))
    tint(planks, lambda at, color: color * (1 + .16 * noise.noise((at.x * 26, at.y * 1.1, 0)) + .07 * noise.noise((at.x * 90, at.y * 4, 5))))
    made = [planks] + [box((.0025, 1.74, .001), (x + dx, .12, .0300), "#6b573c r0.7") for dx in (-.12, .12)]
    edge = [(.375, .10), (.375, 1.86)] + arch(.375, 1.86, .315, steps=8)[1:-1] + [(-.375, 1.86), (-.375, .10)]
    inner = [(.340, .14), (.340, 1.86)] + arch(.340, 1.86, .280, steps=8)[1:-1] + [(-.340, 1.86), (-.340, .14)]
    made += [cut_out(edge, .044, TONE, (x, 0, .022), r=.006, holes=[inner])]
    made += [box((.86, .075, .10), (x, 0, .038), TONE, r=.008), box((.81, .045, .075), (x, .070, .032), DARKER, r=.010), box((.70, .09, .020), (x, .105, .030), DARKER, r=.004)]
    made += [box((.018, .115, .012), (x, 1.955, .035), GILT, r=.003), box((.072, .018, .012), (x, 2.020, .035), GILT, r=.003)]
    return made + [lathe([(0, 0), (.018, .002), (.012, .012), (.024, .030), (.016, .052), (.006, .060), (0, .075)], TONE, (x, 2.165, .022), sides=12)]


def chest():
    """An oak chest with a blind arcade. Its lid is at .79 and the wall at z = 0."""
    made = [box((1.50, .66, .40), (0, .09, .205), DARKER), box((1.58, .070, .47), (0, 0, .240), TONE, r=.010), box((1.545, .032, .445), (0, .068, .230), DARKER, r=.012)]
    made += [box((1.60, .032, .50), (0, .758, .250), TONE, r=.010, steps=2), box((1.55, .024, .465), (0, .736, .236), DARKER, r=.009)]
    arches, wide = [], .345
    for k in range(4):
        x = (k - 1.5) * wide
        arches.append([(x + px, py) for px, py in window(.132, .300, .165, 0, .150, 6)])
    front = [(-.75, .098), (.75, .098), (.75, .738), (-.75, .738)]
    made += [cut_out(front, .030, TONE, (0, 0, .420), r=.003, holes=arches)]
    for k in range(4):
        x = (k - 1.5) * wide
        made += [tube([(x + px, py, .436) for px, py in arch(.140, .300, .175, 0, .150, 6)], .0065, TONE, sides=6)]
        # Two lights with a small ring over them, set back
        for s in (-1, 1):
            made += [tube([(x + s * .064 + px, py, .418) for px, py in [(.060, .152)] + arch(.060, .245, .085, 0, .150, 4) + [(-.060, .152)]], .0055, TONE, sides=6)]
        made += [tube([(x + .034 * math.cos(b), .520 + .034 * math.sin(b), .418) for b in (math.tau * i / 14 for i in range(15))], .0050, TONE, sides=6), lathe([(0, 0), (.013, .001), (.010, .007), (0, .010)], TONE, (x, .520, .412), FRONT, 8)]
        for s in (-1, 1): # Leaves in the corners over the arch
            made += [lathe([(0, 0), (.017, .001), (.013, .006), (.005, .007), (0, .010)], DARKER, (x + s * .118, .690, .434), FRONT, 8)]
    for k in range(5): # Turned shafts between the arches
        x = (k - 2) * wide
        made += [lathe([(.017, 0), (.017, .010), (.011, .018), (.010, .030), (.0085, .150), (.010, .275), (.013, .283), (.010, .290), (.018, .310), (.018, .318), (0, .318)], TONE, (x, .140, .438), sides=10)]
    # The rail and rack that hold the pipes, and an iron lock
    made += [box((1.34, .070, .160), (0, .790, .150), TONE, r=.008), box((1.36, .030, .022), (0, 1.122, .075), TONE, r=.006)] + [lathe([(.016, 0), (.016, .012), (.010, .020), (.012, .15), (.009, .30), (.015, .318), (.015, .335), (0, .335)], TONE, (x, .790, .070), sides=10) for x in (-.67, .67)]
    return made + panel(.36, .56, (.75, .135, .215), 90) + panel(.36, .56, (-.75, .135, .215), -90)


def crest():
    """What stands on the frame of the blackboard, 3.2 m wide. The origin is at its foot."""
    line = [(-1.56, 0), (1.56, 0), (1.55, .030), (1.46, .040), (1.38, .030), (1.10, .034), (.80, .046), (.62, .060), (.52, .092), (.42, .098), (.34, .080), (.27, .092), (.20, .140), (.10, .172), (0, .205)]
    line += [(-x, y) for x, y in line[-2:1:-1]]
    made = [cut_out(line, .030, TONE, r=.006), box((3.26, .030, .085), (0, -.030, .004), TONE, r=.010), box((3.20, .018, .070), (0, -.046, .003), DARKER, r=.006)]
    made += [box((.016, .098, .010), (0, .042, .018), GILT, r=.003), box((.062, .016, .010), (0, .098, .018), GILT, r=.003)]
    for s in (-1, 1): # Scrolls, and a turned knob at each end
        made += [tube([(s * (.47 + .036 * (1 - i / 16) * math.cos(i * .78)), .054 + .036 * (1 - i / 16) * math.sin(i * .78), .017) for i in range(16)], .0045, DARKER, sides=6), tube([(s * .43, .034, .016), (s * .70, .032, .016), (s * 1.10, .018, .016), (s * 1.44, .018, .016)], .0045, DARKER, sides=6, smooth=3)]
        made += [lathe([(.018, 0), (.020, .006), (.011, .014), (.026, .040), (.018, .066), (.007, .074), (0, .090)], TONE, (s * 1.53, 0, .004), sides=12)]
    return made


# --- The north passages ---------------------------------------------------------------------------

IRONWORK, GALVANIZED, TICKING = "#2b2f36 r0.5 m0.7", "#8b949c r0.45 m0.7", "#2f4f96 r0.95"
CANDLE, BRISTLE, ROPE, LINEN = "#e8dcbd r0.55", "#b8aa84 r0.95", "#a8906a r0.95", "#d8d0ba r0.95"


def trolley():
    """The verger's: two shelves with raised lips on an iron frame, four spoked wheels and what is carried."""
    made = []
    for y in (.20, .78):
        made += [box((.46, .018, .76), (0, y, 0), TONE, r=.004)] + [box((.46, .045, .016), (0, y + .018, s * .372), TONE, r=.005) for s in (-1, 1)] + [box((.016, .045, .728), (s * .222, y + .018, 0), DARKER, r=.005) for s in (-1, 1)]
    for x in (-.24, .24):
        for z in (-.37, .37):
            made += [tube([(x, .13, z), (x, .86, z)], .011, IRONWORK, sides=6), lathe([(0, 0), (.013, .004), (.019, .016), (.012, .030), (0, .034)], BRASS, (x, .855, z), sides=8)]
        for z in (-.31, .31): # A wheel on a fork
            turn = (0, 0, -90)
            made += [tube([(x + .026 * math.cos(math.tau * k / 14) * 0, .068 + .056 * math.sin(math.tau * k / 14), z + .056 * math.cos(math.tau * k / 14)) for k in range(15)], .012, "#17171a r0.7", sides=6)]
            made += [tube([(x, .068 - .05 * math.sin(a), z - .05 * math.cos(a)), (x, .068 + .05 * math.sin(a), z + .05 * math.cos(a))], .004, IRONWORK, sides=4) for a in (0, math.pi / 3, 2 * math.pi / 3)]
            made += [lathe([(0, -.017), (.011, -.015), (.011, .015), (0, .017)], BRASS, (x, .068, z), turn, 8), tube([(x + .018, .068, z), (x + .018, .14, z - .012), (x * .96, .20, z - .012)], .006, IRONWORK, sides=4)]
    made += [tube([(-.24, .80, .37), (-.235, .93, .42), (-.18, .985, .47), (.18, .985, .47), (.235, .93, .42), (.24, .80, .37)], .012, IRONWORK, sides=8, smooth=3), tube([(-.13, .985, .47), (.13, .985, .47)], .019, TONE, sides=10)]
    # A galvanized bucket with hoops and a wire handle, water in it, and a string mop
    bx, bz, by = .03, -.19, .218
    made += [lathe([(0, 0), (.108, 0), (.112, .012), (.140, .235), (.148, .240), (.146, .250), (.134, .247), (.108, .014), (0, .012)], GALVANIZED, (bx, by, bz), sides=20)]
    made += [lathe([(.1135 + h * .14, h - .006), (.1185 + h * .14, h), (.1135 + h * .14, h + .006)], GALVANIZED, (bx, by, bz), sides=20) for h in (.06, .17)]
    made += [lathe([(0, .16), (.127, .16)], "#3b4a50 r0.15", (bx, by, bz), sides=20)]
    made += [tube([(bx - .14, by + .235, bz), (bx - .15, by + .23, bz + .09), (bx - .06, by + .235, bz + .155), (bx + .06, by + .235, bz + .155), (bx + .15, by + .23, bz + .09), (bx + .14, by + .235, bz)], .0035, IRONWORK, sides=4, smooth=3)]
    head = (bx + .05, by + .205, bz - .045)
    for k in range(22):
        a, far = math.tau * k / 22, .06 + .03 * (k * 7 % 5) / 4
        made += [pipe([(*head, .007), (head[0] + .5 * far * math.cos(a), head[1] + .045, head[2] + .5 * far * math.sin(a), .0065), (head[0] + far * math.cos(a), head[1] - .02 - .03 * (k % 3) / 2, head[2] + far * math.sin(a), .005)], BRISTLE, 5, 3)]
    made += [pipe([(head[0], head[1], head[2], .016), (head[0] + .004, head[1] + .07, head[2] - .002, .016)], IRONWORK, 8, 1), pipe([(head[0] + .004, head[1] + .06, head[2] - .002, .012), (.17, 1.45, -.34, .012)], TONE, 8, 1), lathe([(.012, 0), (.014, .01), (.008, .025), (0, .028)], TONE, (.17, 1.449, -.34), (-6, 0, 0), 8)]
    # A wooden box of new candles, a bundle tied with tape, and a tin of wax
    cx, cz = -.05, .20
    made += [box((.30, .012, .22), (cx, .218, cz), DARKER)] + [box((.30, .075, .012), (cx, .23, cz + s * .104), TONE, r=.003) for s in (-1, 1)] + [box((.012, .075, .196), (cx + s * .144, .23, cz), TONE, r=.003) for s in (-1, 1)]
    for row, (y, n) in enumerate(((.243, 9), (.268, 8), (.293, 6))):
        for k in range(n):
            z = cz + (k - (n - 1) / 2) * .0215
            made += [lathe([(0, 0), (.0105, 0), (.0105, .255), (.004, .262), (0, .262)], CANDLE, (cx - .13 + .004 * ((k + row) % 3), y, z), (0, 0, -90), 8), tube([(cx + .130, y, z), (cx + .142, y + .006, z)], .0012, "#2a2420 r0.9", sides=3)]
    top = .80
    for k in range(7):
        a = math.tau * k / 7
        x, z = -.09 + (.019 * math.cos(a) if k else 0), -.23 + (.019 * math.sin(a) if k else 0)
        made += [lathe([(0, 0), (.0095, 0), (.0095, .20), (.003, .207), (0, .207)], CANDLE, (x, top, z), sides=8)]
    made += [lathe([(.0305, 0), (.0305, .022)], "#7d1d2a r0.9", (-.09, top + .07, -.23), sides=14)]
    made += [lathe([(0, 0), (.062, 0), (.064, .004), (.064, .040), (.066, .042), (.066, .056), (.060, .060), (.014, .062), (0, .062)], "#27418a r0.35 m0.5", (.11, top, -.16), sides=20), lathe([(0, 0), (.040, 0), (.040, .001), (0, .001)], CANDLE, (.11, top + .062, -.16), sides=18)]
    made += [lathe([(0, 0), (.038, 0), (.040, .006), (.040, .085), (.016, .11), (.013, .135), (.017, .138), (0, .140)], BRASS, (.12, top, .02), sides=16)]
    # Folded dusters, one over the side, and a box of tapers for the sacristy
    for k, (color, y) in enumerate(((LINEN, 0), ("#7a2e2a r0.95", .022), (LINEN, .044))):
        made += [box((.20 - k * .008, .021, .17 - k * .006), (-.07 + k * .004, top + y, .19), color, r=.009, turn=(0, 4 * k - 4, 0), steps=2)]
    made += [box((.20, .075, .30), (-.02, .218, -.0) if False else (.07, top, .22), DARKER, r=.006), box((.21, .012, .31), (.07, top + .072, .22), TONE, r=.004), box((.05, .03, .006), (.07, top + .03, .373), BRASS, r=.002)]
    return made


def plank(a, c, wide, thick, finish=None):
    """A flat bar from one place to another, in a plane across x."""
    dy, dz = c[1] - a[1], c[2] - a[2]
    long, lean = math.hypot(dy, dz), math.degrees(math.atan2(dz, dy))
    return box((thick, long, wide), a, finish or TONE, r=.005, turn=(lean, 0, 0))


def chair():
    """A folding chair of slats. Two pairs of legs cross on an iron pin under the seat."""
    made = []
    for s in (-1, 1):
        x, y = s * .200, s * .170
        made += [plank((x, 0, .19), (x, .92, -.245), .036, .024), plank((y, 0, -.20), (y, .455, .165), .036, .022)]
        made += [box((.024, .032, .37), (s * .186, .428, 0), TONE, r=.005)] # The seat's side rail
        made += [lathe([(0, 0), (.009, .001), (.007, .007), (0, .009)], BRASS, (s * .213, .228, .0), (0, 0, -90 * s), 10)]
        made += [lathe([(0, 0), (.008, .001), (.006, .006), (0, .008)], BRASS, (s * .213, .444, .150), (0, 0, -90 * s), 8)]
    made += [tube([(-.213, .228, 0), (.213, .228, 0)], .006, IRONWORK, sides=8)]
    made += [tube([(-.190, .10, .143), (.190, .10, .143)], .012, DARKER, sides=10), tube([(-.162, .10, -.119), (.162, .10, -.119)], .012, DARKER, sides=10)]
    made += [box((.412, .018, .062), (0, .460, -.145 + k * .074), TONE, r=.006) for k in range(5)]
    for y, z in ((.66, -.122), (.77, -.174)):
        made += [box((.425, .082, .016), (0, y, z), TONE, r=.006, turn=(-25, 0, 0))]
    top = [(-.212, -.030), (.212, -.030), (.212, .016), (.14, .026), (.06, .044), (0, .048), (-.06, .044), (-.14, .026), (-.212, .016)]
    made += [cut_out(top, .022, TONE, (0, .885, -.228), (-25, 0, 0), r=.005, holes=[rounded(.09, .022, .010, 0, .006)])]
    # A flat cushion tied to the seat
    made += [box((.36, .030, .30), (0, .470, .005), TICKING, r=.014, steps=3)]
    made += [tube([(x, .485, z) for x, z in rounded(.364, .304, .03, steps=3) + [rounded(.364, .304, .03, steps=3)[0]]], .0042, "#b8964e r0.95", sides=4)]
    return made


def crate():
    """A packing crate for a table. Its top is at .40."""
    made = []
    for sx in (-1, 1):
        for sz in (-1, 1):
            made += [box((.030, .38, .030), (sx * .178, 0, sz * .148), DARKER, r=.004)]
    for y in (.012, .142, .272):
        made += [box((.40, .10, .014), (0, y, s * .170), TONE, r=.004) for s in (-1, 1)] + [box((.014, .10, .326), (s * .200, y, 0), TONE, r=.004) for s in (-1, 1)]
        made += [lathe([(0, 0), (.006, .001), (0, .004)], IRONWORK, (sx * .178, y + .05, sz * .1775), (90 * sz, 0, 0), 6) for sx in (-1, 1) for sz in (-1, 1)]
    made += [box((.135, .020, .36), (k * .139, .38, 0), TONE, r=.005) for k in (-1, 0, 1)]
    return made


def flask():
    """A vacuum flask with its cup for a cap, standing on the origin."""
    made = [lathe([(0, 0), (.040, 0), (.045, .006), (.045, .022), (.042, .026)], STEEL, sides=24), lathe([(.042, .025), (.042, .178), (.040, .186), (.030, .206), (.028, .216)], "#7d1d2a r0.3", sides=24)]
    made += [lathe([(.0425, y), (.0445, y + .003), (.0425, y + .006)], STEEL, sides=24) for y in (.055, .160)]
    made += [lathe([(.031, .214), (.034, .218), (.033, .232), (.036, .236), (.032, .290), (.024, .296), (0, .297)], STEEL, sides=24)]
    return made


def glasses():
    """Opera glasses lying down, looking toward -z. The middle is at the origin."""
    made = []
    for x in (-.031, .031):
        made += [lathe([(0, 0), (.0175, 0), (.0200, .004), (.0165, .010), (.0150, .024)], BRASS, (x, 0, -.048), (90, 0, 0), 18), lathe([(.0150, .024), (.0175, .030), (.0230, .060), (.0250, .074)], "#17202e r0.4", (x, 0, -.048), (90, 0, 0), 18)]
        made += [lathe([(.0250, .074), (.0285, .077), (.0285, .092), (.0250, .096), (.0228, .093), (0, .090)], BRASS, (x, 0, -.048), (90, 0, 0), 18)]
    made += [box((.046, .008, .012), (0, .010, z), BRASS, r=.003) for z in (-.024, .014)]
    made += [lathe([(0, 0), (.006, 0), (.006, .010), (.011, .012), (.011, .022), (.006, .024), (0, .024)], BRASS, (0, .006, -.006), sides=14)]
    return made


def ear():
    """A dished brass plate, 0.34 m across, in a square of carved stone with a little gable over it. The wall is at z = 0."""
    face = circle(.188, 0, 0, 40)
    square = [(-.27, -.27), (.27, -.27), (.27, .25), (-.27, .25)]
    made = [cut_out(square, .048, STONE, (0, 1.5, .024), r=.010, holes=[face])]
    ring = lambda r, z, thick, finish: tube([(r * math.cos(math.tau * k / 48), 1.5 + r * math.sin(math.tau * k / 48), z) for k in range(49)], thick, finish, sides=8)
    made += [ring(.205, .048, .012, STONE), ring(.236, .047, .006, STONE)]
    for sx in (-1, 1): # A quatrefoil in each corner
        for sy in (-1, 1):
            x, y = sx * .222, 1.5 + sy * .212 - .01
            made += [lathe([(0, 0), (.015, .001), (.012, .008), (.004, .012), (0, .012)], STONE, (x + .017 * math.cos(a), y + .017 * math.sin(a), .046), FRONT, 8) for a in (0, math.pi / 2, math.pi, 3 * math.pi / 2)]
    # The sill and the hood
    made += [box((.60, .034, .085), (0, 1.196, .042), STONE, r=.010), box((.56, .022, .066), (0, 1.176, .033), STONE, r=.007)]
    gable = [(-.30, 0), (.30, 0), (.30, .022), (.02, .082), (0, .085), (-.02, .082), (-.30, .022)]
    made += [cut_out(gable, .070, STONE, (0, 1.75, .035), r=.008), lathe([(0, 0), (.016, .010), (.006, .018), (.012, .028), (0, .040)], STONE, (0, 1.828, .035), sides=10)]
    # The dish: a rolled rim, two steps, and a hollow with a boss in the middle
    made += [lathe([(.188, .010), (.186, .040), (.176, .054), (.162, .056), (.152, .046), (.146, .044), (.138, .050), (.130, .044), (.122, .034), (.100, .022), (.072, .015), (.040, .012), (.026, .012), (.022, .019), (.012, .024), (0, .025)], "#c9a24e r0.28 m0.9", (0, 1.5, 0), FRONT, 48)]
    made += [lathe([(0, 0), (.0055, .001), (.004, .005), (0, .006)], "#8a6c30 r0.4 m0.9", (.170 * math.cos(math.tau * k / 8), 1.5 + .170 * math.sin(math.tau * k / 8), .055), FRONT, 8) for k in range(8)]
    return made


def plate():
    """Let into the floor: a square of dark stone with a brass border and ring, flush with the flags."""
    made = [box((.60, .006, .44), (0, -.002, 0), "#3d3f46 r0.6")]
    line = lambda w, d: [(x, .0045, z) for x, z in ((-w, -d), (w, -d), (w, d), (-w, d), (-w, -d))]
    made += [tube(line(.285, .205), .0022, BRASS, sides=4), tube(line(.268, .188), .0012, BRASS, sides=4)]
    made += [lathe([(.070, .0041), (.078, .0050), (.086, .0041)], BRASS, (0, 0, -.052), sides=32)]
    made += [lathe([(0, .0046), (.016, .0046)], BRASS, (.058 * math.cos(math.tau * k / 8), 0, -.052 + .058 * math.sin(math.tau * k / 8)), sides=8) for k in range(8)]
    return made + [lathe([(0, .0046), (.028, .0046)], BRASS, (0, 0, -.052), sides=16)]


SETS = {
    "model": lambda: {"model": cathedral()}, "instruments": lambda: {"serpent": serpent(), "viol": viol(), "bow": bow(), "hurdy": hurdy(), "hurdy_crank": crank()}, "case": lambda: {"case": case()},
    "ledge": lambda: {"ledge": ledge(), "cushion": cushion()}, "stand": lambda: {"foot": stand_foot(), "desk": stand_desk()}, "harmonium": lambda: {"harmonium": harmonium(), "treadle": treadle()},
    "boards": lambda: {"name": name_board(), "hymns": hymn_board(), "honors": honors_board()},
    "room": lambda: {"bench": bench(), "writing_desk": desk(), "cloth": cloth(), "marks": marks(), "chest": chest(), "crest": crest()},
    "passage": lambda: {"trolley": trolley(), "chair": chair(), "crate": crate(), "flask": flask(), "glasses": glasses(), "ear": ear(), "plate": plate()},
}
STILL = ("model", "case", "ledge", "boards", "harmonium", "room", "passage") # These take baked light
VIEWS = {"model": ((0, .72, 2.75), (0, .60, .3)), "serpent": ((.12, .1, 1.35), (0, 0, 0)), "viol": ((.25, .2, 1.25), (0, .14, 0)), "bow": ((.3, 0, .7), (0, 0, 0)), "hurdy": ((.35, .2, 1.0), (0, .07, 0)), "hurdy_crank": ((.1, .05, .3), (.03, -.04, 0)), "case": ((.7, 1.5, 4.2), (0, 1.1, 0)), "ledge": ((.7, 1.0, 1.7), (0, .3, 0)), "cushion": ((.5, 1.0, .9), (0, .5, 0)), "foot": ((.6, .9, 1.4), (0, .4, 0)), "desk": ((.3, .5, 1.0), (0, .1, 0)), "harmonium": ((.8, 1.4, 2.0), (0, .6, .2)), "treadle": ((.2, .3, .7), (0, 0, .1)), "name": ((.2, .1, 2.0), (0, 0, 0)), "hymns": ((.2, .1, 1.7), (0, 0, 0)), "honors": ((.4, .1, 3), (0, 0, 0)),
    "bench": ((1.0, 1.2, 2.3), (0, .25, 0)), "cloth": ((1.0, 1.5, 2.4), (0, .7, 0)), "marks": ((.9, 1.2, 3.6), (.29, 1.05, 0)), "chest": ((.8, 1.2, 2.3), (0, .5, .2)), "crest": ((.3, .2, 3.4), (0, .05, 0)), "writing_desk": ((.8, 1.6, -2.1), (0, .4, 0)),
    "trolley": ((1.3, 1.5, 1.4), (0, .55, 0)), "chair": ((.9, 1.0, 1.3), (0, .45, 0)), "crate": ((.7, .8, .9), (0, .2, 0)), "flask": ((.2, .35, .6), (0, .15, 0)), "glasses": ((.12, .16, .2), (0, 0, 0)), "ear": ((.5, 1.6, 1.4), (0, 1.5, 0)), "plate": ((.1, .8, .5), (0, 0, 0))}

if __name__ == "__main__":
    names = [n for n in sys.argv[1:] if not n.startswith("-")] or list(SETS)
    for name in names:
        start()
        nodes = SETS[name]()
        for id, things in nodes.items():
            shade(things, .045 if id == "model" else .06, .55, 14)
        made = {o.name: o for o in export(FOLDER + name + ".glb", nodes, baked=name in STILL)}
        if "--look" in sys.argv:
            for id in made:
                for other in made.values():
                    other.hide_render = other.name != id
                look(f"/tmp/school/{id}.png", *VIEWS[id], size=(1100, 760) if id in ("model", "case") else (640, 480), zoom=42)
