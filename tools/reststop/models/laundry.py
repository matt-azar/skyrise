#!/usr/bin/env python3
"""Sculpts the coin laundry of the rest stop into art/models/reststop_laundry.

  ~/.cache/skyrise-tools/blender/bin/python tools/reststop/models/laundry.py [washer dryer parts table bench light] [--look=FOLDER]

A washer and a dryer stand with their backs at z = -0.32 and their doors at z = 0.33. The doors in
parts.glb turn on their left edge, and the drums on their middle, 0.62 above the floor.
"""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "blender"))
from kit import *

OUT = "art/models/reststop_laundry/"
LOOK = next((a[7:] for a in sys.argv if a.startswith("--look=")), "")
WHITE = "#e2e6e2 r0.32"
AQUA = "#9fc8c4 r0.32"
BRIGHT = "#d3d9da r0.24 m0.5"
DULL = "#aab4b6 r0.24 m0.5"
RUBBER = "#1d2022 r0.6"
DARK = "#15191b r0.6"
DRUM = .62
FRONT = .33


def own(thing, name, color, scale=None):
    """A thing of one of the laundry's own materials, in a color."""
    paint(thing, "reststop_laundry_" + name)
    tint(thing, lambda at, old: material(color)[1])
    if scale:
        lay(thing, scale)
    return thing


def round_front(outline, finish, x=0, y=DRUM, z=FRONT, sides=40, crease=35):
    """Something spun around the axis of the drum: (radius, how far in front)."""
    return lathe(outline, finish, (x, y, z), (90, 0, 0), sides, crease)


def screw(x, y, z, r=.005):
    return [lathe([(r, 0), (r * .9, .0014), (0, .002)], DULL, (x, y, z), (90, 0, 0), 8), box((r * 1.5, .0004, .0009), (x, y, z + .0019), DARK, turn=(90, 20, 0))]


def body(color, hole):
    """The enamel case: a top that laps over, a front with a hole, sides and a back in one, and feet."""
    top = 1.1
    shell = [(-.336, .29), (-.336, -.30), (-.322, -.316), (.322, -.316), (.336, -.30), (.336, .29), (.322, .29), (.322, -.302), (-.322, -.302), (-.322, .29)]
    things = [
        cut_out([(x, -z) for x, z in shell], 1.0, color, (0, .565, 0), (-90, 0, 0)),
        box((.68, .034, .645), (0, top - .034, .0035), color, .011, steps=3),
        cut_out(rounded(.676, .80, .012, 0, .50, 3), .03, color, (0, 0, FRONT - .015 - .004), r=.005, holes=[circle(hole, 0, DRUM, 40)]),
        # The front above the seam, behind the controls, and what is behind the toe space.
        box((.676, .146, .03), (0, .917, .311), color, .005), box((.64, .03, .01), (0, .9, .295), DARK),
        box((.60, .06, .52), (0, .035, -.01), DARK),
        # The dark inside of the case around the drum.
        cut_out(circle(hole + .05, 0, 0, 32), .02, RUBBER, (0, DRUM, .275), holes=[circle(.196, 0, 0, 32)]),
    ]
    for x in (-.28, .28):
        for z in (-.25, .26):
            things.append(lathe([(0, 0), (.024, 0), (.026, .006), (.016, .014), (.009, .018), (.009, .07)], RUBBER, (x, 0, z), sides=9))
    return things


def controls(slot_x, dial_x, dial_r):
    """The brushed panel with a dial, the coin slide and the bezel of the lamp."""
    face = FRONT - .006
    things = [
        own(cut_out(rounded(.63, .135, .008, 0, 1.0, 3), .012, "#ffffff", (0, 0, face), r=.003), "brushed", "#c4cccd", .3),
        # A bright strip along the foot of the panel.
        box((.63, .006, .006), (0, .926, FRONT - .002), BRIGHT, .002, steps=1),
        # The bezel of the lamp, which the script lights.
        lathe([(.013, 0), (.019, 0), (.018, .005), (.0145, .006), (.012, .003), (.012, 0)], BRIGHT, (.2, 1.0, FRONT), (90, 0, 0), 16),
        # Its lens, dark until the script lights it.
        lathe([(.012, .001), (.010, .004), (.005, .006), (0, .0065)], "#6a3418 r0.32", (.2, 1.0, FRONT), (90, 0, 0), 12),
        # The dial: a black skirt with a bright cap and a line to read it by.
        lathe([(dial_r, 0), (dial_r, .004), (dial_r * .8, .007), (dial_r * .74, .022), (dial_r * .66, .025), (0, .025)], DARK, (dial_x, 1.0, FRONT), (90, 0, 0), 22),
        lathe([(dial_r * .6, 0), (dial_r * .56, .002), (0, .003)], BRIGHT, (dial_x, 1.0, FRONT + .0248), (90, 0, 0), 20),
        box((.0024, .0012, dial_r * .75), (dial_x, 1.0 + dial_r * .58, FRONT + .0242), "#e8ecea r0.6", turn=(90, 0, 0)),
        # The coin slide.
        cut_out(rounded(.105, .066, .007, slot_x, 1.0, 3), .012, BRIGHT, (0, 0, FRONT + .004), r=.003),
        box((.078, .022, .034), (slot_x, .976, FRONT + .024), DULL, .003, steps=1),
        box((.086, .03, .008), (slot_x, .972, FRONT + .044), BRIGHT, .003, steps=1),
        *[box((.0035, .017, .001), (slot_x + q, 1.007, FRONT + .0102), DARK) for q in (-.03, -.01, .01, .03)],
    ]
    for i in range(13):
        a = math.radians(-150 + i * 25)
        at = (dial_x + math.sin(a) * dial_r * 1.24, 1.0 + math.cos(a) * dial_r * 1.24)
        things.append(cut_out([(at[0] + math.cos(a) * u + math.sin(a) * v, at[1] - math.sin(a) * u + math.cos(a) * v) for u, v in ((-.0008, -.003), (.0008, -.003), (.0008, .003), (-.0008, .003))], .0008, DARK, (0, 0, FRONT + .0004)))
    for x in (-.302, .302):
        things += screw(x, 1.055, FRONT, .004) + screw(x, .945, FRONT, .004)
    return things


def washer():
    things = body(WHITE, .232) + controls(.075, -.075, .034)
    # The gasket: a soft lip around the mouth of the drum.
    things.append(round_front([(.236, -.03), (.236, .0), (.229, .007), (.219, .004), (.214, -.008), (.206, -.012), (.199, -.02), (.192, -.034), (.196, -.052), (.206, -.056)], RUBBER, sides=32))
    # The hinge on the case.
    things += [box((.05, .10, .006), (-.272, DRUM - .05, FRONT - .004), BRIGHT, .002, steps=1), *screw(-.284, DRUM + .032, FRONT + .002), *screw(-.284, DRUM - .032, FRONT + .002)]
    # The hatch for soap in the top, and the panel at the foot.
    things += [box((.2, .007, .15), (-.17, 1.098, .12), WHITE, .003), box((.06, .006, .014), (-.17, 1.104, .185), BRIGHT, .002, steps=1)]
    things += [cut_out(rounded(.60, .17, .008, 0, .235, 3), .006, WHITE, (0, 0, FRONT - .002), r=.002)]
    for x in (-.28, .28):
        things += screw(x, .3, FRONT + .001) + screw(x, .17, FRONT + .001)
    return things


def dryer():
    things = body(AQUA, .232) + controls(-.05, .085, .042)
    # A felt seal and a steel mouth.
    things.append(round_front([(.236, -.01), (.236, .002), (.226, .004), (.2, -.004), (.196, -.03), (.199, -.055)], DULL))
    # The hinge: two knuckles.
    for y in (-.075, .045):
        things += [box((.044, .03, .006), (-.286, DRUM + y, FRONT - .004), BRIGHT, .002, steps=1), *screw(-.297, DRUM + y + .015, FRONT + .002, .004)]
    # The lint door, with a finger pull and slots for the air.
    y = .21
    things += [cut_out(rounded(.52, .17, .01, 0, y, 3), .012, AQUA, (0, 0, FRONT + .001), r=.004), cut_out(rounded(.13, .026, .012, 0, y + .052, 5), .004, DARK, (0, 0, FRONT + .006), r=.001),
               box((.14, .008, .016), (0, y + .062, FRONT + .008), BRIGHT, .003, steps=1)]
    things += [cut_out(rounded(.34, .007, .0034, 0, y - .012 - i * .016, 3), .002, DARK, (0, 0, FRONT + .0068)) for i in range(4)]
    for x in (-.236, .236):
        things += screw(x, y, FRONT + .007)
    return things


def turn_inside(thing):
    """For something looked into: turns its faces round."""
    grid = bmesh.new()
    grid.from_mesh(thing.data)
    bmesh.ops.reverse_faces(grid, faces=grid.faces)
    grid.to_mesh(thing.data)
    grid.free()
    return thing


def drum(vanes, high):
    """A drum of punched steel, seen from its mouth. Its middle is at z = 0, 0.34 in front of the machine's origin."""
    r, sides = .218, 36
    wall = lathe([(r, -.055), (r, -.33)], DULL, (0, 0, 0), (90, 0, 0), sides)
    normal = wall.data.polygons[0]
    if normal.normal.dot(normal.center) > 0:
        turn_inside(wall)
    own(wall, "drum", "#c9d0d1")
    layer = wall.data.uv_layers.active or wall.data.uv_layers.new(name="UVMap")
    for face in wall.data.polygons:
        spot = [wall.matrix_world @ wall.data.vertices[wall.data.loops[i].vertex_index].co for i in face.loop_indices]
        round_ = [math.atan2(p.z, p.x) for p in spot]
        if max(round_) - min(round_) > math.pi:
            round_ = [a + math.tau if a < 0 else a for a in round_]
        for i, a, p in zip(face.loop_indices, round_, spot):
            layer.data[i].uv = (a / math.tau * 34, p.y / .04)
    back = lathe([(r, -.33), (.205, -.338), (.17, -.338), (.162, -.332), (.085, -.332), (.07, -.318), (.03, -.312), (0, -.312)], DULL, (0, 0, 0), (90, 0, 0), sides)
    lip = lathe([(r, -.055), (.212, -.047), (.203, -.047), (.203, -.05)], DULL, (0, 0, 0), (90, 0, 0), sides)
    things = [wall, back, lip]
    for i in range(vanes):
        a = math.tau * i / vanes
        # A pressed ridge along the drum, wide at the foot.
        fin = cut_out([(-.035, -.008), (.035, -.008), (.017, high * .75), (.008, high), (-.008, high), (-.017, high * .75)], .25, DULL, (math.sin(a) * r, -math.cos(a) * r, -.19), (0, 0, math.degrees(a)), r=.006)
        things.append(fin)
    shade(things, .3, .75, 32)
    return things


def washer_door():
    """Turns on the origin, at its left edge. The middle of the glass is 0.24 to the right."""
    c = .24
    ring = lathe([(.196, -.004), (.236, -.004), (.243, .002), (.243, .012), (.236, .022), (.222, .029), (.207, .028), (.196, .02), (.190, .008), (.190, 0), (.196, -.004)], BRIGHT, (c, 0, 0), (90, 0, 0), 48, 50)
    seal = lathe([(.191, .008), (.186, .012), (.182, .008), (.180, -.006), (.186, -.014), (.194, -.006)], RUBBER, (c, 0, 0), (90, 0, 0), 40)
    x = c + .232
    pull = [box((.03, .07, .02), (x - .014, -.035, .016), BRIGHT, .006, steps=1), box((.024, .105, .014), (x + .006, -.0525, .042), BRIGHT, .006, steps=1), box((.02, .03, .03), (x - .002, -.015, .022), BRIGHT, .004, steps=1), lathe([(.006, 0), (.006, .003), (0, .004)], DARK, (x - .014, 0, .036), (90, 0, 0), 10)]
    hinge = [tube([(-.002, -.046, .014), (-.002, .046, .014)], .008, BRIGHT, sides=10), box((.04, .06, .012), (.012, -.03, .008), BRIGHT, .004, steps=1)]
    return [ring, seal, *pull, *hinge]


def dryer_door():
    """A wide enamel door with a small window, held by a bright ring."""
    c = .24
    skin = lathe([(.158, .012), (.164, .021), (.2, .026), (.232, .022), (.246, .012), (.249, .002), (.246, -.004), (.2, -.006), (.16, -.006)], AQUA, (c, 0, 0), (90, 0, 0), 48, 50)
    ring = lathe([(.148, .004), (.15, .02), (.157, .027), (.168, .027), (.173, .022), (.172, .018)], BRIGHT, (c, 0, 0), (90, 0, 0), 40, 50)
    seal = lathe([(.15, .02), (.144, .018), (.142, .006), (.142, -.004), (.146, -.009), (.17, -.012), (.186, -.006)], RUBBER, (c, 0, 0), (90, 0, 0), 40)
    x = c + .2
    pull = [tube([(x, -.06, .02), (x, -.058, .05), (x, -.03, .056), (x, .03, .056), (x, .058, .05), (x, .06, .02)], .0075, BRIGHT, sides=8, smooth=3), *[lathe([(.014, .0), (.013, .004), (.008, .006)], BRIGHT, (x, y, .024), (90, 0, 0), 12) for y in (-.06, .06)]]
    hinge = [part for y in (-.06, .06) for part in (tube([(-.004, y - .02, .012), (-.004, y + .02, .012)], .007, BRIGHT, sides=8), box((.036, .026, .01), (.01, y - .013, .012), BRIGHT, .003, steps=1))]
    return [skin, ring, seal, *pull, *hinge]


def glass(radius, deep, out):
    """A bowl of glass that reaches into the drum."""
    steps = 7
    curve = [(radius * math.cos(math.pi / 2 * i / steps), -deep * math.sin(math.pi / 2 * i / steps)) for i in range(steps + 1)]
    made = lathe([(r, out + z) for r, z in curve], "#b8d2d4 r0.05 a0.16", (.24, 0, 0), (90, 0, 0), 32, 80)
    if made.data.polygons[-1].normal.y > 0: # Its face is toward the room.
        turn_inside(made)
    return [made]


def table():
    top, white, steel = .9, "#d9dfdc r0.4", "#aab4b6 r0.38 m0.45"
    things = [
        cut_out(rounded(1.4, .7, .035, steps=4), .034, white, (0, top - .017, 0), (-90, 0, 0), r=.004),
        # A steel edge around the laminate, with a small lip under it.
        cut_out(rounded(1.408, .708, .039, steps=4), .024, steel, (0, top - .019, 0), (-90, 0, 0), r=.004, holes=[rounded(1.38, .68, .025, steps=4)]),
    ]
    for z in (-.29, .29):
        things.append(box((1.24, .05, .02), (0, .816, z), steel, .003))
    for x in (-.64, .64):
        things.append(box((.02, .05, .54), (x, .816, 0), steel, .003))
        for z in (-.29, .29):
            things += [box((.042, .84, .042), (x, .026, z), steel, .008), box((.036, .014, .036), (x, .014, z), RUBBER), lathe([(0, 0), (.022, 0), (.023, .005), (.012, .014)], RUBBER, (x, 0, z), sides=12)]
            things += [box((.056, .026, .056), (x, .247, z), steel, .005)]
    # The shelf: a steel tray with its edges turned up.
    things += [box((1.28, .012, .58), (0, .262, 0), steel, .003), *[box((1.24, .026, .008), (0, .262, z), steel, .003) for z in (-.292, .292)], *[box((.008, .026, .54), (x, .262, 0), steel, .003) for x in (-.642, .642)]]
    return things


def basket():
    """A plastic laundry basket with slots, on the shelf of the table."""
    teal, high, around = "#12807e r0.5", .235, 44
    rows = [(0, .86), (.022, .885), (.036, .892), (.112, .925), (.126, .93), (.202, .965), (.216, .972), (high, .98)]
    edge = lambda s: _ring(.31 * s, .36 * s, .055, around)
    dots, faces = [], []
    for y, s in rows:
        dots += [game(x, y, z) for x, z in edge(s)]
    for row in range(len(rows) - 1):
        for i in range(around):
            if row in (2, 4) and i % 2: # A slot.
                continue
            j = (i + 1) % around
            faces.append([row * around + i, row * around + j, (row + 1) * around + j, (row + 1) * around + i])
    faces.append(list(range(around))[::-1])
    mesh = bpy.data.meshes.new("basket")
    mesh.from_pydata(dots, [], faces)
    from kit import _add
    wall = _add("basket", mesh, teal, (.3, .276, 0))
    modify(wall, "SOLIDIFY", thickness=.004, offset=0)
    sharpen(wall, 40)
    rim = []
    corner = _ring(.31 * .99, .36 * .99, .055, 32)
    path = [(.3 + x, .276 + high, z) for x, z in corner]
    rim = tube(path + path[:1], .0085, teal, sides=8)
    grips = [box((.014, .02, .11), (.3 + q * .160, .276 + high - .034, 0), teal, .005) for q in (-1, 1)]
    return [wall, rim, *grips]


def _ring(wide, deep, r, count):
    """Places around a rectangle with round corners, evenly spaced."""
    fine = rounded(wide, deep, r, steps=8)
    fine.append(fine[0])
    long = [0]
    for a, b in zip(fine, fine[1:]):
        long.append(long[-1] + math.dist(a, b))
    out, k = [], 0
    for i in range(count):
        want = long[-1] * i / count
        while long[k + 1] < want:
            k += 1
        t = (want - long[k]) / max(1e-9, long[k + 1] - long[k])
        out.append(tuple(a + (b - a) * t for a, b in zip(fine[k], fine[k + 1])))
    return out


def bench():
    """A molded seat for two, a little hollow where each one sits, on steel legs."""
    orange, steel = "#c8561c r0.36", "#aab4b6 r0.35 m0.5"
    seat = box((1.6, .034, .42), (0, .426, 0), orange, .014, steps=3)
    for cut, way in ((26, 0), (8, 1)):
        grid = bmesh.new()
        grid.from_mesh(seat.data)
        half = (.8, .21)[way]
        for i in range(1, cut):
            at = [0, 0, 0]
            at[way] = -half + 2 * half * i / cut
            face = [0, 0, 0]
            face[way] = 1
            bmesh.ops.bisect_plane(grid, geom=grid.verts[:] + grid.edges[:] + grid.faces[:], plane_co=at, plane_no=face)
        grid.to_mesh(seat.data)
        grid.free()
    def shape(p):
        dip = max(0, 1 - ((abs(p.x) - .32) / .24) ** 2) * max(0, 1 - (p.z / .17) ** 2)
        roll = max(0, (abs(p.z) - .15) / .06) ** 2
        return Vector((p.x, p.y - .011 * dip - .008 * min(1, roll), p.z))
    bend(seat, shape)
    sharpen(seat, 60)
    skirt = [box((1.5, .03, .014), (0, .402, z), steel, .003) for z in (-.15, .15)]
    legs = []
    for x in (-.6, .6):
        legs += [tube([(x, .014, .185), (x, .37, .165), (x, .412, .12), (x, .412, -.12), (x, .37, -.165), (x, .014, -.185)], .0165, steel, sides=8, smooth=3), tube([(x, .13, .177), (x, .13, -.177)], .009, steel, sides=8)]
        legs += [lathe([(0, 0), (.022, 0), (.022, .02), (.018, .026)], RUBBER, (x, 0, z), sides=12) for z in (-.185, .185)]
    legs.append(tube([(-.6, .13, 0), (.6, .13, 0)], .009, steel, sides=8))
    return [seat, *skirt, *legs]


def light():
    """A ceiling fixture with two bare tubes. Its origin is on the ceiling, and it reaches 0.1 down."""
    white, tube_ = "#e6eae6 r0.4", "#f1fbff r0.4 g3.4"
    pan = [(-.15, 0), (.15, 0), (.15, -.012), (.055, -.052), (-.055, -.052), (-.15, -.012)]
    things = [cut_out(pan, 2.38, white, turn=(0, 90, 0)), *[box((.016, .062, .306), (q * 1.196, -.062, 0), white, .004) for q in (-1, 1)]]
    for z in (-.098, .098):
        things += [box((.02, .046, .03), (q * 1.176, -.092, z), white, .005) for q in (-1, 0, 1)]
        things += [tube([(q * .012, -.074, z), (q * 1.168, -.074, z)], .017, tube_, sides=12) for q in (-1, 1)]
        things += [tube([(q * a, -.074, z), (q * b, -.074, z)], .0176, "#c3c9ca r0.35 m0.5", sides=12) for q in (-1, 1) for a, b in ((.012, .03), (1.15, 1.168))]
    return things


def finish(path, nodes, baked=False, reach=.05, strength=.5):
    """Darkens the seams and writes the file."""
    for things in nodes.values():
        shade([t for t in things if t.data.materials[0].name.startswith(("finish_", "reststop_"))], reach, strength)
    if LOOK:
        name = Path(path).stem
        for near, eye, to in (("", (.7, 1.5, 1.9), (0, .6, 0)), ("_near", (.25, 1.2, .95), (0, .85, .2))):
            if name in ("folding_table", "bench"):
                eye, to = ((1.2, 1.5, 1.7), (0, .4, 0)) if not near else ((.9, .8, .8), (.35, .4, 0))
            if name == "light":
                eye, to = ((1.6, -1, 1.5), (0, 0, 0)) if not near else ((1.5, -.25, .5), (1.1, -.04, 0))
            if name == "washer" or name == "dryer":
                door = washer_door() + glass(.183, .06, .002) if name == "washer" else dryer_door() + glass(.143, .03, .008)
                extra = door + drum(3 if name == "washer" else 4, .06)
                for t in extra[:len(door)]:
                    t.matrix_world = Matrix.Translation(game(-.24, DRUM, .37 - .03)) @ t.matrix_world
                for t in extra[len(door):]:
                    t.matrix_world = Matrix.Translation(game(0, DRUM, .34)) @ t.matrix_world
            look(f"{LOOK}/{name}{near}.png", eye, to)
            if name in ("washer", "dryer"):
                for t in extra:
                    bpy.data.objects.remove(t)
        return
    export(OUT + path, nodes, baked)


def want(name):
    chosen = [a for a in sys.argv[1:] if not a.startswith("--")]
    if chosen and name not in chosen:
        return False
    start()
    return True


if __name__ == "__main__":
    if want("washer"):
        finish("washer.glb", {"washer": washer()}, True)
    if want("dryer"):
        finish("dryer.glb", {"dryer": dryer()}, True)
    if want("table"):
        finish("folding_table.glb", {"table": table(), "basket": basket()}, True)
    if want("bench"):
        finish("bench.glb", {"bench": bench()}, True)
    if want("light"):
        finish("light.glb", {"light": light()}, True)
    if want("parts") and not LOOK:
        doors = {"washer_door": washer_door(), "dryer_door": dryer_door()}
        for things in doors.values():
            shade(things, .04, .4)
        export(OUT + "parts.glb", {**doors, "washer_glass": glass(.183, .06, .002), "dryer_glass": glass(.143, .03, .008), "washer_drum": drum(3, .06), "dryer_drum": drum(4, .05)})
