"""Shapes a few fitted pieces that were plain boxes: a buttoned leather chair and sofa, a joiner's
bench with its wall of tools, a stone drinking fountain, a desk lamp and a laboratory stool.

    python3 tools/assets/fitted_things.py            # writes art/models/fitted_things/
    python3 tools/assets/fitted_things.py --look     # draws them to out/look/fitted_things.jpg

Everything stands on y = 0 and faces +Z.
"""
import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from seat_things import *

HIDE, HIDE_LINE = "#4c2018 r0.35", "#2a100c r0.5"
FOOT, BRASSY, GUN = "#2e1a0e r0.35", "#b8893e r0.35 m0.85", "#46494b r0.45 m0.7"
TOOL, GRIP, RED = "#a7abad r0.35 m0.85", "#8a4f24 r0.5", "#8c2f22 r0.45"


def plank(size, at, finish, seed=0, r=.006, along=0):
    """A sawn board, streaked along its length: the x of the game (0) or its y (1)."""
    thing = box(size, at, finish, r=r, steps=1)
    edit = bmesh.new()
    edit.from_mesh(thing.data)
    for axis in range(3):  # In Blender's axes, where the game's y is z.
        span = [v.co[axis] for v in edit.verts]
        low, high = min(span), max(span)
        step = .16 if axis == (0, 2)[along] else .035
        for i in range(1, int((high - low) / step)):
            bmesh.ops.bisect_plane(edit, geom=edit.verts[:] + edit.edges[:] + edit.faces[:], plane_co=Vector([low + i * step if k == axis else 0 for k in range(3)]), plane_no=Vector([1 if k == axis else 0 for k in range(3)]))
    edit.to_mesh(thing.data)
    edit.free()
    phase = random.Random(seed).uniform(0, 9)

    def how(p, c):
        a, b_ = (p[1] + p[2] * 1.7, p[0]) if along == 0 else (p[0] + p[2] * 1.7, p[1])
        k = 1 + .14 * math.sin(a * 62 + phase + 2.0 * math.sin(b_ * 3 + phase)) + .08 * math.sin(a * 23 + phase * 3 + b_ * 1.3)
        return (c[0] * k, c[1] * k, c[2] * k)
    tint(thing, how)
    return thing


def bun(x, z, high=.07):
    return lathe([(0, 0), (.028, 0), (.046, .018), (.05, .034), (.04, .05), (.026, .056), (.03, high), (0, high)], FOOT, at=(x, 0, z), sides=14)


def rolled_arm(x, deep, top, wide=.17):
    """A scrolled arm: a panel under a roll that turns outward, with a round front and its nails."""
    side = 1 if x > 0 else -1
    r = wide * .56
    out = [pad((wide * .7, top - r - .07, deep - .05), (x, .07, -.01), HIDE, .006, .03, cells=2, most=200)]
    cx, cy = x + side * wide * .06, top - r
    roll = lathe([(0, 0), (r * .8, 0), (r, .025), (r, deep - .08), (r * .8, deep - .055), (0, deep - .05)], HIDE, sides=20)
    roll.matrix_world = Matrix.Translation(game(cx, cy, -deep / 2 + .02)) @ turned(90, 0, 0)
    out.append(roll)
    z = deep / 2 - .028
    ring = [(cx + r * .8 * math.cos(a), cy + r * .8 * math.sin(a), z) for a in (math.tau * i / 20 for i in range(21))]
    out.append(tube(ring, .005, HIDE_LINE, sides=5))
    out.append(lathe([(0, 0), (.018, 0), (.014, .012), (0, .014)], HIDE_LINE, at=(cx, cy, z), turn=(90, 0, 0), sides=10))
    for i in range(9):
        a = math.tau * i / 9
        out.append(lathe([(0, 0), (.007, 0), (.005, .004), (0, .005)], BRASSY, at=(cx + r * .93 * math.cos(a), cy + r * .93 * math.sin(a), z - .006), turn=(90, 0, 0), sides=6))
    return out


def chesterfield(long, seats_):
    """A deep buttoned chair or sofa with arms and back rolled to one height, on turned feet."""
    deep, arm = .82, .17
    inner = long - 2 * arm + .02
    out = [pad((long - .1, .25, deep - .06), (0, .07, -.01), HIDE, .004, .03, cells=2, most=300)]
    out.append(tube([(-long / 2 + .06, .12, deep / 2 - .037), (long / 2 - .06, .12, deep / 2 - .037)], .004, HIDE_LINE, sides=5))
    for i in range(int((long - .14) / .05)):
        out.append(lathe([(0, 0), (.006, 0), (.0045, .004), (0, .005)], BRASSY, at=(-long / 2 + .09 + i * .05, .105, deep / 2 - .042), turn=(90, 0, 0), sides=6))
    wide = inner / seats_
    for i in range(seats_):
        x = -inner / 2 + wide * (i + .5)
        out.append(pad((wide - .012, .14, .58), (x, .315, .085), HIDE, .022, .05, cells=3, most=600, front=.012))
        out.append(welt_at(x, wide - .02, .448, .53, .025))
    # The back, buttoned in diamonds.
    tall, spots = .5, []
    for row, high in enumerate((.17, .29, .41)):
        step = .17
        count = int((inner - .06) / step)
        for i in range(count + (row % 2 == 0)):
            x = (i - (count - (row % 2)) / 2) * step
            if abs(x) < inner / 2 - .04:
                spots.append((x, high))
    back = pad((inner + .06, tall, .16), (0, .38, -.29), HIDE, .02, .06, (-7, 0, 0), 0, 4, spots, .028, 2400 if seats_ > 1 else 1400)
    out.append(back)
    lean = math.radians(-7)
    for bx, by in spots:
        z = .08 + .02 * (1 - min(1, abs(2 * bx / (inner + .06))) ** 3) * (1 - min(1, abs(by / tall * 2 - 1)) ** 3) - .026
        y_, z_ = by * math.cos(lean) - z * math.sin(lean), by * math.sin(lean) + z * math.cos(lean)
        out.append(lathe([(0, 0), (.014, 0), (.011, .008), (0, .01)], HIDE_LINE, at=(bx, .38 + y_, -.29 + z_), turn=(83, 0, 0), sides=8))
    roll = lathe([(0, 0), (.06, 0), (.085, .03), (.085, long - .25), (.06, long - .22), (0, long - .22)], HIDE, sides=18)
    roll.matrix_world = Matrix.Translation(game(-long / 2 + .11, .85, -.34)) @ turned(0, 0, -90)
    out.append(roll)
    out.append(pad((long - .14, .76, .1), (0, .09, -.36), HIDE, .004, .04, cells=2, most=200))
    for x in (-1, 1):
        out += rolled_arm(x * (long / 2 - arm / 2 - .02), deep, .7, arm)
        out += [bun(x * (long / 2 - .09), deep / 2 - .09), bun(x * (long / 2 - .09), -deep / 2 + .08)]
    return shade(out, .12, .55, 20)


def welt_at(x, w, y, d, z):
    path = [(x + px, y, z + .06 + pz) for px, pz in rounded(w - .04, d, .05, steps=3)]
    return tube([*path, path[0]], .004, HIDE_LINE, sides=5)


def joiners_bench():
    """A bench 2.2 by 0.8 whose top is 0.9 high: three thick boards, braced legs, a drawer, a shelf and a vise."""
    oak, dark_ = "#9a6a38 r0.55", "#6c4523 r0.6"
    out = [plank((2.2, .065, .262), (0, .835, z), oak, i, .008) for i, z in enumerate((-.268, 0, .268))]
    for x in (-.98, .98):
        for z in (-.3, .3):
            out.append(plank((.09, .835, .09), (x, 0, z), dark_, int(x * 7 + z * 13) % 9, .012, 1))
            out.append(lathe([(0, 0), (.012, 0), (.01, .012), (0, .014)], oak, at=(x, .8, z + (.047 if z > 0 else -.047)), turn=(90 if z > 0 else -90, 0, 0), sides=8))
        out += [plank((.05, .09, .52), (x, .16, 0), dark_, 3), plank((.04, .11, .52), (x, .72, 0), dark_, 4)]
    for z in (-.3, .3):
        out += [plank((1.88, .11, .035), (0, .72, z), dark_, 5), plank((1.88, .07, .045), (0, .17, z), dark_, 6)]
    out += [plank((1.86, .022, .13), (0, .245, -.21 + i * .14), oak, 7 + i, .005) for i in range(4)]
    out += [plank((.52, .1, .022), (.42, .723, .325), oak, 2), lathe([(0, 0), (.012, 0), (.009, .014), (.022, .026), (.018, .036), (0, .04)], FOOT, at=(.42, .773, .336), turn=(90, 0, 0), sides=12)]
    # The vise at the left end of the front.
    out += [plank((.3, .15, .05), (-.7, .75, .43), dark_, 8, .01), tube([(-.7, .815, .4), (-.7, .815, .5)], .022, GUN, sides=12), tube([(-.79, .815, .49), (-.61, .815, .49)], .008, TOOL, sides=8)]
    out += [lathe([(0, 0), (.013, 0), (.013, .022), (0, .024)], TOOL, at=(x, .803, .49), sides=8) for x in (-.8, -.6)]
    out += [tube([(x, .79, .39), (x, .79, .45)], .009, GUN, sides=8) for x in (-.8, -.6)]
    return shade(out, .14, .55, 20)


def tool_wall():
    """A board of holes in a frame, with the tools that hang on it. It goes from 1.0 to 1.72, at z = -0.38."""
    z = -.378
    out = [box((2.2, .7, .012), (0, 1.0, z - .008), "#8b6f4a r0.8", r=.002, steps=1)]
    out += [plank((2.26, .045, .035), (0, y, z), "#5a3a20 r0.55", i) for i, y in enumerate((.975, 1.69))]
    out += [plank((.045, .68, .035), (x, 1.01, z), "#5a3a20 r0.55", 3, along=1) for x in (-1.11, 1.11)]
    for i in range(25):
        for j in range(8):
            out.append(box((.011, .011, .001), (-1.02 + i * .085, 1.05 + j * .08, z - .001), "#2c2115 r0.9"))
    at = z + .022
    # A hand saw.
    saw = [(-.86, 1.53), (-.34, 1.50), (-.34, 1.455), (-.86, 1.40)]
    teeth = []
    for i in range(20):
        a = i / 20
        x, y = -.86 + .52 * a, 1.40 + .055 * a
        teeth += [(x, y), (x + .013, y - .012)]
    out.append(cut_out([(-.86, 1.53), *teeth, (-.34, 1.455), (-.34, 1.50)], .003, TOOL, at=(0, 0, at)))
    grip_ = [(-.36, 1.45), (-.25, 1.41), (-.17, 1.43), (-.17, 1.55), (-.25, 1.57), (-.36, 1.52)]
    out.append(cut_out(grip_, .028, GRIP, at=(0, 0, at), r=.008, holes=[rounded(.07, .055, .024, -.245, 1.49)]))
    # Two hammers.
    for x, long, y in ((-.03, .28, 1.60), (.11, .24, 1.56)):
        out += [tube([(x, y - long, at + .01), (x, y - .02, at + .01)], .012, GRIP, sides=8), tube([(x, y - long, at + .01), (x, y - long + .09, at + .01)], .015, "#3a2012 r0.6", sides=8)]
        out += [box((.1, .032, .032), (x + .005, y - .025, at + .01), GUN, r=.006), tube([(x - .045, y - .008, at + .01), (x - .068, y - .025, at + .01), (x - .074, y - .045, at + .01)], .007, GUN, smooth=2, sides=6)]
    # Wrenches, smallest first.
    for i, long in enumerate((.13, .16, .19, .22, .25)):
        x = .24 + i * .065
        r = .014 + .003 * i
        out += [tube([(x, 1.60 - long, at), (x, 1.585, at)], .0055 + .0007 * i, TOOL, sides=8)]
        for y, turn in ((1.60, 0), (1.60 - long - .012, math.pi)):
            out.append(tube([(x + r * math.sin(a + turn), y + r * math.cos(a + turn), at) for a in (math.radians(d) for d in range(40, 321, 35))], .0052 + .0005 * i, TOOL, sides=6))
    # Screwdrivers in a rail.
    out.append(plank((.36, .03, .05), (.76, 1.50, z + .025), "#5a3a20 r0.55", 9))
    for i, tone_ in enumerate((RED, "#c08a2a r0.45", "#245a63 r0.45", RED, "#1d1d1d r0.5")):
        x = .62 + i * .07
        out += [lathe([(0, 0), (.011, 0), (.018, .02), (.015, .085), (.008, .095), (0, .097)], tone_, at=(x, 1.53, z + .036), sides=10), tube([(x, 1.53, z + .036), (x, 1.39 - .012 * (i % 3), z + .036)], .0045, TOOL, sides=6)]
    # A coil of wire and a square.
    out.append(tube([(-.93 + (.085 + .006 * math.sin(a * 5)) * math.cos(a), 1.17 + .085 * math.sin(a), at + .004 * math.sin(a * 2.7)) for a in (i * .35 for i in range(72))], .0045, "#a8602c r0.4 m0.8", sides=5))
    out.append(cut_out([(-.62, 1.28), (-.585, 1.28), (-.585, 1.10), (-.40, 1.10), (-.40, 1.065), (-.62, 1.065)], .004, GUN, at=(0, 0, at - .008)))
    for x, y in ((-.93, 1.265), (-.6025, 1.265), (-.86, 1.53), (-.03, 1.61), (.11, 1.57)):
        out.append(tube([(x, y, z), (x, y, at + .016)], .004, GUN, sides=6))
    return shade(out, .06, .45, 16)


def fountain():
    """A drinking fountain in stone against a wall at z = 0: a paneled pier, a molded basin and a splash back."""
    stone, pale = "#cdbb9a r0.45", "#d9caab r0.4"
    out = [box((.46, .09, .34), (0, 0, .17), stone, r=.012), box((.36, .66, .24), (0, .09, .13), stone, r=.01), box((.26, .5, .015), (0, .17, .253), pale, r=.006)]
    out += [tube([(x * .1, .2, .262), (x * .1, .64, .262)], .007, stone, sides=8) for x in (-1, 1)]
    out += [box((.42, .05, .3), (0, .75, .155), pale, r=.014), box((.48, .045, .36), (0, .80, .19), stone, r=.012)]
    basin = lathe([(0, 0), (.14, 0), (.19, .03), (.235, .085), (.25, .1), (.25, .12), (.235, .128), (.215, .12), (.17, .085), (.06, .066), (0, .064)], pale, sides=36)
    bend(basin, lambda p: Vector((p.x, p.y, p.z * .86)))
    basin.matrix_world = Matrix.Translation(game(0, .83, .22))
    out.append(basin)
    out.append(lathe([(0, 0), (.022, 0), (.02, .004), (0, .005)], "#b9bcbd r0.25 m0.9", at=(0, .895, .22), sides=16))
    for i in range(6):
        out.append(box((.03, .001, .004), (0, .9005, .208 + i * .0048), "#3b3d3e r0.6 m0.5"))
    arch = [(-.25, .95), (.25, .95), (.25, 1.4), *[(.25 * math.cos(a), 1.4 + .16 * math.sin(a)) for a in (math.pi * i / 16 for i in range(1, 16))], (-.25, 1.4)]
    out.append(cut_out(arch, .045, stone, at=(0, 0, .025), r=.008))
    inner = [(x * .78, 1.0 + (y - .95) * .86) for x, y in arch]
    out.append(tube([(x, y, .05) for x, y in [*inner, inner[0]]], .009, pale, sides=8))
    for i in range(9):
        a = math.pi * (i + .5) / 9
        out.append(tube([(.025 * math.cos(a), 1.33 + .025 * math.sin(a), .052), (.12 * math.cos(a), 1.33 + .11 * math.sin(a), .052)], [.006][0], BRASSY, sides=6))
    out.append(lathe([(0, 0), (.032, 0), (.026, .014), (0, .018)], BRASSY, at=(0, 1.33, .046), turn=(90, 0, 0), sides=16))
    spout = [(.11, .92, .2), (.11, .97, .2)]
    out += [lathe([(0, 0), (.022, 0), (.017, .02), (.013, .03), (0, .03)], "#b9bcbd r0.25 m0.9", at=(.11, .915, .2), sides=14), tube([(.11, .94, .2), (.11, .962, .2), (.095, .97, .2)], .008, "#b9bcbd r0.25 m0.9", smooth=2, sides=10)]
    out += [tube([(.13, .945, .2), (.155, .945, .2)], .006, BRASSY, sides=8), lathe([(0, 0), (.012, .004), (.012, .014), (0, .018)], BRASSY, at=(.158, .945, .2), turn=(0, 0, -90), sides=10)]
    return shade(out, .1, .5, 20)


def bankers_lamp():
    """A desk lamp with a shade of green glass, open below, 0.4 high."""
    out = [lathe([(0, 0), (.085, 0), (.088, .008), (.078, .016), (.04, .022), (.022, .04), (.012, .048), (0, .05)], BRASSY, sides=28)]
    out += [tube([(0, .045, 0), (0, .24, -.035), (0, .34, -.075), (0, .385, -.055)], .008, BRASSY, smooth=3, sides=8), tube([(-.155, .375, -.02), (-.155, .39, -.05), (0, .39, -.06), (.155, .39, -.05), (.155, .375, -.02)], .005, BRASSY, sides=6)]
    shade_ = []
    steps = 14
    for half, finish in ((0, "#1f5a3c r0.15"), (1, "#e9dfb4 r0.4")):
        r = .066 - .004 * half
        dots, faces = [], []
        for x in (-.155, .155):
            for i in range(steps + 1):
                a = math.radians(-15 + 210 * i / steps)
                dots.append(tuple(game(x, .335 + r * math.sin(a), r * math.cos(a))))
        for i in range(steps):
            face = (i, i + 1, steps + 2 + i, steps + 1 + i)
            faces.append(face if not half else face[::-1])
        mesh = bpy.data.meshes.new("shade")
        mesh.from_pydata(dots, [], faces)
        shade_.append(kit._add("shade", mesh, finish))
    out += shade_
    for x in (-.155, .155):
        out.append(tube([(x, .335 + .066 * math.sin(a), .066 * math.cos(a)) for a in (math.radians(-15 + 15 * i) for i in range(15))], .005, BRASSY, sides=6))
    out.append(tube([(.07, .34, .01), (.072, .19, .03)], .0018, BRASSY, sides=4))
    out.append(lathe([(0, 0), (.007, .006), (.004, .02), (0, .024)], BRASSY, at=(.072, .168, .03), sides=8))
    return out


def lab_stool():
    """A screw stool: a dished wooden seat on a threaded column, four splayed legs and a ring for the feet."""
    out = [lathe([(0, 0), (.15, 0), (.175, .012), (.18, .03), (.17, .045), (.13, .042), (.07, .036), (0, .034)], "#8a5a30 r0.45", at=(0, .605, 0), sides=28)]
    out += [lathe([(.06, 0), (.06, .02), (.03, .03), (0, .03)], GUN, at=(0, .58, 0), sides=16)]
    thread = [(0, .3)] + [(.019 if i % 2 else .014, .3 + i * .012) for i in range(25)] + [(0, .6)]
    out.append(lathe(thread, TOOL, sides=12, crease=60))
    out.append(lathe([(0, 0), (.035, 0), (.035, .1), (.025, .11), (0, .11)], GUN, at=(0, .28, 0), sides=14))
    for i in range(4):
        a = math.pi / 4 + i * math.pi / 2
        x, z = math.cos(a), math.sin(a)
        out.append(tube([(x * .025, .36, z * .025), (x * .09, .33, z * .09), (x * .135, .22, z * .135), (x * .17, .012, z * .17)], .012, GUN, smooth=3, sides=8))
        out.append(lathe([(.015, 0), (.018, .004), (.018, .02), (.013, .024), (0, .024)], RUBBER, at=(x * .17, 0, z * .17), sides=10))
    out.append(tube([(math.cos(a) * .148, .165, math.sin(a) * .148) for a in (math.tau * i / 28 for i in range(29))], .008, TOOL, sides=8))
    return shade(out, .08, .45, 20)


def pieces():
    return {"chester_chair": lambda: chesterfield(.9, 1), "chester_sofa": lambda: chesterfield(2.07, 2),
            "joiners_bench": joiners_bench, "tool_wall": tool_wall, "fountain": fountain, "bankers_lamp": bankers_lamp, "lab_stool": lab_stool}


if __name__ == "__main__":
    start()
    asked = [a for a in sys.argv[1:] if not a.startswith("--")]
    made = {name: make() for name, make in pieces().items() if not asked or any(a in name for a in asked)}
    for name, things in made.items():
        print(name, triangles(things))
    if "--look" in sys.argv or asked:
        sheet_of(made, ROOT / "out/look/fitted_things.jpg", columns=3, size=600)
    else:
        pack("art/models/fitted_things", made, "A buttoned leather chair and sofa, a joiner's bench with its tools, a drinking fountain, a desk lamp and a stool", "tools/assets/fitted_things.py")
