"""Sculpts the organ builder's tools and pipes, and the masons' tools on the roof.

    python3 tools/cathedral/workshop_models.py [pipes] [tools] [lodge] [--look]     (needs bpy, see tools/blender/kit.py)

pipes.glb has the pipes of the workshop's rack, each at its real size and standing on the tip of its foot, and the
parts CathedralPipesKit makes all the others from: "mouth", "tube", "wood_mouth", "reed" and the rest are 1 m wide.
tools.glb has what the workshop's props are made of, and lodge.glb what the masons use on 79.
"""
import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "blender"))
from kit import *

METAL, SPOTTED, TIN = "cathedral_pipes_metal", "cathedral_pipes_spotted", "cathedral_pipes_tin"
DEAL, WOOD, OLD, OAK = "cathedral_pipes_deal", "cathedral_deal", "cathedral_deal_old", "cathedral_oak_loose"
IRON, STEEL, BRASS, COPPER = "#25272a r0.55 m0.7", "#9ea3a8 r0.35 m0.8", "#bd964a r0.35 m0.5", "#b4693a r0.35 m0.8"
BEECH, BOX_WOOD, DARK_WOOD = "#8f6a44 r0.55", "#b98f55 r0.55", "#4a2c1e r0.45"
FELT, SKIN, FACE, INK, IVORY = "#7d1d2a r1", "#d8c7a2 r0.95", "#e6dcc2 r0.9", "#1d1a17 r0.9", "#e6dfcc r0.4"
INSIDE = "#55585c r0.6 m0.4"
FRONT, FLAT = (90, 0, 0), (90, 0, 0) # Turns a lathe to face the player, and an outline of (x, z) to lie down


def grid(rows, finish, skip=(), crease=28):
    """A skin over rows of places in the game's axes, each row once around. `skip` leaves out squares (row, column)."""
    mesh = bpy.data.meshes.new("skin")
    wide = len(rows[0])
    faces = [(r * wide + c, r * wide + (c + 1) % wide, (r + 1) * wide + (c + 1) % wide, (r + 1) * wide + c) for r in range(len(rows) - 1) for c in range(wide) if (r, c) not in skip]
    mesh.from_pydata([game(*dot) for row in rows for dot in row], [], faces)
    thing = bpy.data.objects.new("skin", mesh)
    bpy.context.collection.objects.link(thing)
    mesh.shade_smooth()
    paint(thing, finish)
    bpy.context.view_layer.update()
    return sharpen(thing, crease)


def plain(things, u=.37):
    """Gives metal one place on its texture, which is how its shader tells one pipe from the next."""
    for thing in things:
        layer = thing.data.uv_layers.new(name="UVMap")
        for dot in layer.data:
            dot.uv = (u, .5)
    return things


def bolt(x, y, z, size=.012, finish=STEEL, turn=FRONT):
    return lathe([(size, 0), (size, size * .7), (size * .7, size), (0, size)], finish, (x, y, z), turn, 6, 20)


def dim(thing, far, deep):
    """Darkens what is inside: black `deep` away from y = `far`."""
    return tint(thing, lambda at, color: color * max(.03, 1 - abs(at.y - far) / deep) ** 1.6)


# --- Pipes ----------------------------------------------------------------------------------------

def metal_pipe(d, foot, body, metal=METAL, sides=28, cut=.24, mouth=.70, tip=.13, ears=True, slot=False, beard=False, top=True, lip=None, u=.37, tall=0.0):
    """A pipe on the tip of its foot: a cone, a mouth pressed flat with a real gap in it, and a body open at the top.

    `cut` is the gap's height as part of the diameter. With `tall` the upper lip starts only there, for a loose lip.
    """
    r, half = d / 2, math.asin(mouth)
    front = max(2, round(sides * half / math.pi / 2) * 2)
    back = sides - front
    turns = [-half + 2 * half * i / front for i in range(front + 1)] + [half + (math.tau - 2 * half) * i / back for i in range(1, back)]
    flat, gap = r * math.cos(half), d * cut
    upper = foot + gap
    def ring(y, around, press=None):
        return [(around * math.sin(a), y, min(around * math.cos(a), press) if press is not None and math.cos(a) > 0 else around * math.cos(a)) for a in turns]
    fine = sides > 16
    low = [t for t in ((0, .35, .55, .72, .84, .93, 1) if fine else (0, .6, .85, 1))]
    rows = [ring(foot * t, r * (tip + (1 - tip) * t), flat) for t in low]
    lean = [t for t in ((0, .12, .3, .5, .75, 1) if fine else (0, .35, 1))]
    far = max(tall * d - gap, 0) # How much of the upper lip stands upright
    rows += [ring(upper + far + d * .95 * t, r, flat + (r - flat) * t) for t in lean]
    first = len(low) - 1
    skip = {(first, c) for c in range(front)}
    tops = foot + body
    seen = []
    if slot: # A slot near the top, with its tongue rolled down
        a0 = max(1, front // 4)
        middle = {front // 2 - 1, front // 2} if front > 3 else {front // 2}
        rows += [ring(tops - d * 1.25, r), ring(tops - d * .28, r)]
        skip |= {(len(rows) - 2, c) for c in middle}
        w = 2 * r * math.sin(turns[max(middle) + 1])
        curl = [(d * .055 * math.cos(a) * (1 - a / 14), d * .055 * math.sin(a) * (1 - a / 14)) for a in [i * .7 for i in range(10)]]
        seen += [cut_out(curl + [(x * .8, y * .8) for x, y in reversed(curl)], w * .9, metal, (0, tops - d * 1.22, r * 1.0), (0, 90, 0))]
    rows += [ring(tops, r)]
    seen += [grid(rows, metal, skip)]
    if top: # The rim, and the inside, black farther down
        seen += [lathe([(r, tops), (r * .95, tops)], metal, sides=len(turns))]
    seen += [lathe([(r * .96, foot - .001), (0, foot - .001)], metal, sides=len(turns))] # The languid
    if beard:
        seen += [lathe([(0, -half * r * 1.05), (d * .06, -half * r * 1.05), (d * .06, half * r * 1.05), (0, half * r * 1.05)], metal, (0, foot - d * .10, flat + d * .12), (0, 0, 90), 12)]
    if ears:
        for side in (-1, 1):
            at = side * r * mouth
            seen += [cut_out([(-.02 * d, -.30 * d), (.16 * d, -.22 * d), (.19 * d, 0), (.19 * d, gap + far * .4), (.15 * d, gap + far * .4 + .2 * d), (-.02 * d, gap + far * .4 + .3 * d)], max(d * .018, .0012), metal, (at, foot, flat), (0, -90, 0))]
    plain(seen, u)
    dark = [dim(lathe([(r * .95, tops - d * k) for k in (2.6, 1.6, .9, .4, 0)], INSIDE, sides=12 if not fine else 20), tops, d * 2.4)] if top else []
    dark += [dim(grid([[(x * .95, y, z * .95) for x, y, z in ring(foot + h, r, flat * .96)] for h in (0, d * .25 + far * .5, d * .5 + far, d * 1.0 + far)], INSIDE), foot, d * .9 + far)]
    return seen + dark


def wood_pipe(w, deep, long, foot, stopped=True, metal=False):
    """A square pipe of four boards, its mouth cut in the front one, with a cap, a turned foot and a stopper."""
    t, base = w * .11, foot
    block, gap = w * 1.0, w * .30
    lip = base + block + gap
    made = [box((w, long + block + gap, t), (0, base, -deep / 2 + t / 2), DEAL, r=t * .08)]
    made += [box((t, long + block + gap, deep - t), (side * (w - t) / 2, base, t / 2), DEAL, r=t * .08) for side in (-1, 1)]
    made += [box((w - 2 * t, block, deep - t * 2), (0, base, 0), OLD)]
    # The front board above the mouth, planed to a sharp lip
    side = [(0, 0), (t * .12, 0), (t, w * .55), (t, long), (0, long)]
    made += [cut_out([(-x, y) for x, y in side], w - 2 * t, DEAL, (0, lip, deep / 2 - t), (0, 90, 0))]
    made += [box((w, block * .92, t * 1.4), (0, base, deep / 2 + t * .35), OAK, r=t * .15)] + [box((w * .7, .0012, .002), (0, base + block * .92, deep / 2 + t * .1), INK)] # The cap
    made += [bolt(sx * w * .36, base + block * y, deep / 2 + t * 1.05, w * .035, BRASS) for sx in (-1, 1) for y in (.18, .72)]
    made += [lathe([(w * .10, 0), (w * .13, foot * .12), (w * .16, foot * .7), (w * .22, foot * .86), (w * .22, foot), (0, foot)], OAK, sides=14)]
    inside = box((w - 2 * t - .001, long * .5, .001), (0, lip - gap, -deep / 2 + t + .0015), "#6a4c2e r0.95")
    modify(inside, "SUBSURF", levels=3, render_levels=3, subdivision_type="SIMPLE")
    made += [dim(inside, lip - gap, w * 1.5)]
    tall = lip + long
    if stopped:
        made += [box((w - 2 * t - .001, w * .22, deep - 2 * t - .001), (0, tall - w * .16, 0), OAK, r=t * .1), box((w - 2 * t, .004, deep - 2 * t), (0, tall - w * .17, 0), SKIN)]
        made += [lathe([(w * .10, 0), (w * .08, w * .10), (w * .07, w * .30), (w * .14, w * .42), (w * .17, w * .54), (w * .13, w * .66), (0, w * .70)], OAK, (0, tall + w * .05, 0), sides=16)]
    else: # Open, with a tuning board on the back
        for turn, wide in ((0, w - 2 * t), (90, deep - 2 * t), (180, w - 2 * t), (270, deep - 2 * t)):
            a = math.radians(turn)
            away = (deep if turn % 180 == 0 else w) / 2 - t - .001
            wall = box((wide, w * 2, .001), (-math.sin(a) * away, tall - w * 2 - .004, -math.cos(a) * away), "#8a6540 r0.95", turn=(0, turn, 0))
            modify(wall, "SUBSURF", levels=3, render_levels=3, subdivision_type="SIMPLE")
            made += [dim(wall, tall, w * 1.7)]
        made += [box((w * .9, .003, deep * .95), (0, tall + .012, -deep * .12), OAK, turn=(24, 0, 0))]
    made += [cut_out(rounded(w * .42, w * .26, w * .03), .001, FACE, (0, lip + w * 1.7, deep / 2 + .0008))]
    return made


def reed_pipe(long, wide, metal=METAL, u=.61):
    """A trumpet: a boot with its block, the wire that tunes it, and a cone open to the top."""
    boot, r = long * .20, wide * .30
    outer = [lathe([(r * .28, 0), (r * .95, boot * .42), (r, boot * .45), (r, boot * .93), (r * 1.04, boot * .94), (r * 1.04, boot), (r * .30, boot + r * .3)], metal, sides=24)]
    base = boot + r * .1
    outer += [lathe([(r * .32, base), (r * .36, base + long * .1), (wide / 2, base + long), (wide / 2 * .965, base + long)], metal, sides=28)]
    outer += [lathe([(r * .30 + (wide / 2 - r * .3) * t + .0006, base + long * t - .004), (r * .30 + (wide / 2 - r * .3) * t + .0026, base + long * t), (r * .30 + (wide / 2 - r * .3) * t + .0008, base + long * t + .004)], metal, sides=24) for t in (.34, .68)]
    plain(outer, u)
    inner = lathe([(.94 * (r * .36 + (wide / 2 - r * .36) * (t - .1) / .9), base + long * t - .001) for t in (.45, .65, .8, .92, 1)], INSIDE, sides=20)
    wire = tube([(r * .55, boot * .9, r * .45), (r * .55, boot + long * .055, r * .45), (r * .55, boot + long * .062, r * .75), (r * .85, boot + long * .062, r * .9)], .0016, BRASS, sides=6)
    return outer + [dim(inner, base + long, long * .5), wire]


def whistle():
    return metal_pipe(.022, .045, .105, SPOTTED, 16, .26, ears=False)


def moved(things, x=0, y=0, z=0, turn=(0, 0, 0)):
    whole = join(things)
    whole.data.transform(whole.matrix_world)
    whole.matrix_world = Matrix.Translation(game(x, y, z)) @ turned(*turn)
    bpy.context.view_layer.update()
    return whole


# Each pipe of the rack: its place, how wide it is at the rails, and its shape. organ_workshop.py has the same places.
RACK = {
    "rack_deep": (-1.38, .150, lambda: metal_pipe(.150, .42, 1.90, TIN, 32, .22, beard=True, slot=False)),
    "rack_reed": (-.98, .150, lambda: reed_pipe(1.45, .16)),
    "rack_wood": (-.60, .118, lambda: wood_pipe(.118, .145, 1.28, .20)),
    "rack_principal": (-.24, .098, lambda: metal_pipe(.098, .27, 1.30, SPOTTED, 28, .24, slot=True)),
    "rack_flute": (.16, .092, lambda: metal_pipe(.092, .25, .92, METAL, 28, .30)),
    "rack_string": (.52, .056, lambda: metal_pipe(.056, .24, .98, SPOTTED, 24, .26, slot=True, beard=True)),
    "rack_wood_small": (.88, .068, lambda: wood_pipe(.068, .084, .66, .13, stopped=False)),
    "rack_small": (1.22, .044, lambda: metal_pipe(.044, .19, .52, SPOTTED, 24, .24, slot=True)),
}
RAILS = (.62, 1.18) # How high the two rails are above the board the pipes stand on


def rack():
    """The rack: a plank with a socket for each foot, posts, and rails with a felted hollow for each pipe."""
    made = [box((3.3, .045, .40), (0, .055, 0), OLD, r=.008), box((3.3, .07, .035), (0, 0, .165), OAK, r=.006), box((3.3, .07, .035), (0, 0, -.165), OAK, r=.006)] + [box((.06, .055, .30), (x, 0, 0), OAK) for x in (-1.5, -.5, .5, 1.5)]
    for x, _wide, _make in RACK.values():
        made += [lathe([(.018, .1005), (.034, .1005), (.040, .106), (.036, .114), (.019, .114)], OAK, (x, 0, 0), sides=20), lathe([(.018, .1006), (0, .1006)], INK, (x, 0, 0), sides=12)]
    for x in (-1.60, 0, 1.60):
        made += [box((.062, 2.25, .05), (x, .10, -.165), OAK, r=.008), lathe([(.030, 0), (.034, .01), (.018, .022), (.030, .045), (.026, .070), (0, .082)], OAK, (x, 2.35, -.165), sides=16), box((.085, .02, .07), (x, 2.33, -.165), OAK, r=.005)]
    made += [box((3.28, .10, .028), (0, y, -.172), OLD, r=.005) for y in (2.12,)]
    for row, y in enumerate(RAILS):
        # A shelf with a round or square hollow in front of each pipe tall enough to reach it
        outline, felts = [(-1.63, -.15), (-1.63, -.005)], []
        for name, (x, wide, _make) in RACK.items():
            square = "wood" in name
            if row and x > .7:
                continue
            around = {"rack_reed": .045 + .036 * y}.get(name, wide / 2) + .006
            deep = {"rack_wood": .145, "rack_wood_small": .084}.get(name, 0) / 2 + .006
            hollow = [(x - around, -.005), (x - around, -deep), (x + around, -deep), (x + around, -.005)] if square else [(x + around * math.cos(math.pi + math.pi * i / 12), -.004 + around * math.sin(math.pi + math.pi * i / 12)) for i in range(13)]
            outline += [(px, max(pz, -.12)) for px, pz in hollow]
            felts += [cut_out([(px, max(pz, -.12)) for px, pz in hollow] + [(x + (px - x) * .93, max(pz * .93, -.112)) for px, pz in reversed(hollow)], .034, FELT, (0, 100e-3 + y, 0), FLAT)]
        outline += [(1.63, -.005), (1.63, -.15)]
        made += [cut_out(outline, .026, OAK, (0, .10 + y, 0), FLAT)] + felts
        made += [box((.03, .11, .09), (x, y - .025, -.10), OAK, r=.006) for x in (-1.60, 0, 1.60)] # Brackets
        made += [lathe([(.006, 0), (.006, .010), (.010, .012), (.010, .017), (0, .019)], BRASS, (x, .10 + y, -.006), FRONT, 10) for name, (at, wide, _m) in RACK.items() if not (row and at > .7) for x in (at - max(wide, .06) / 2 - .035, at + max(wide, .06) / 2 + .035)]
        made += [tube([(at - max(wide, .06) / 2 - .035, .10 + y, .008), (at - max(wide, .06) * .36, .10 + y, {"rack_wood": .078, "rack_wood_small": .048}.get(name, max(wide, .05) / 2 + .004)), (at + max(wide, .06) * .36, .10 + y, {"rack_wood": .078, "rack_wood_small": .048}.get(name, max(wide, .05) / 2 + .004)), (at + max(wide, .06) / 2 + .035, .10 + y, .008)], .0022, SKIN, sides=5) for name, (at, wide, _m) in ((n, (a, .09 + .072 * y if n == "rack_reed" else w, m)) for n, (a, w, m) in RACK.items()) if not (row and at > .7)]
    return made


def pipe_nodes():
    nodes = {"rack": rack(), **{name: make() for name, (_x, _w, make) in RACK.items()}, "whistle": whistle()}
    # Parts for all the others, 1 m wide. The mouth is at y = 0.
    for end, metal in (("", METAL), ("_spotted", SPOTTED)):
        nodes["mouth" + end] = [moved(metal_pipe(1.0, 3.0, 2.2, metal, 14, .27, ears=False, top=False), 0, -3.0)]
        outer = plain([lathe([(.5, 0), (.5, 1), (.47, 1)], metal, sides=14)])
        nodes["tube" + end] = outer + [tint(lathe([(.47, .55), (.47, .8), (.47, .92), (.47, 1)], INSIDE, sides=14), lambda at, color: color * max(.03, (at.y - .55) / .45) ** 1.6)]
        # To look at closely: 15 cm wide, with its mouth 0.3 m up. The upper lip is apart, 1 m high, for a script to size.
        nodes["pipe" + end] = metal_pipe(.15, .3, .95, metal, 32, .02, .72, tall=.40, slot=False)
    lip = [moved(metal_pipe(.15, .3, .95, SPOTTED, 32, .02, .72, tall=.40), 0, 0)]
    for thing in lip:
        bpy.data.objects.remove(thing)
    boot = [lathe([(.10, -.24), (.30, -.17), (.32, -.16), (.32, -.012), (.34, -.01), (.34, 0), (.12, .02)], METAL, sides=16), lathe([(.10, 0), (.13, .1), (.5, 1), (.48, 1)], METAL, sides=16)]
    nodes["reed"] = plain(boot) + [tint(lathe([(.30, .55), (.40, .8), (.45, .92), (.48, 1)], INSIDE, sides=16), lambda at, color: color * max(.03, (at.y - .55) / .45) ** 1.6)]
    w = 1.0
    nodes["wood_mouth"] = [box((1, 1.2, 1.25), (0, -1.5, 0), DEAL), box((1.0, 1.15, .16), (0, -1.45, .69), OAK, r=.03), box((1, .3, .12), (0, -.3, -.565), DEAL), *[box((.12, .3, 1.25), (side * .44, -.3, 0), DEAL) for side in (-1, 1)],
        lathe([(.10, -2.9), (.14, -2.8), (.18, -2.0), (.25, -1.7), (.25, -1.5)], OAK, sides=10), cut_out([(-.05, 0), (.05, 0), (.15, .72), (.15, .85), (-.05, .85)], .76, OAK, (0, 0, .50), (0, -90, 0)), *[bolt(x, y, .77, .035, BRASS) for x in (-.36, .36) for y in (-1.25, -.6)]]
    nodes["wood_mouth"] += [box((.76, .3, .01), (0, -.3, -.49), "#2a1d12 r1")]
    nodes["stopper"] = [box((.80, .10, 1.02), (0, -.02, 0), OAK, r=.02), lathe([(.12, .06), (.09, .16), (.08, .40), (.15, .52), (.18, .66), (.13, .80), (0, .84)], OAK, sides=12)]
    for thing in bpy.data.objects: # So that the part called "tube" can have that name
        thing.name = thing.data.name = "piece"
    return nodes


def loose_lip():
    """The plate under the upper lip of the pipe on the jack. Its lower edge is at y = 0, and it is 1 m high."""
    return plain([box((.105, 1, .0025), (0, 0, 0), SPOTTED)])


# --- Tools ----------------------------------------------------------------------------------------

def handle(long=.11, thick=.015, finish=BEECH, at=(0, 0, 0), turn=(0, 0, 0)):
    """A turned handle with its ferrule at the origin, up from there."""
    return [lathe([(thick * .55, 0), (thick * .55, .014), (thick * .6, .015)], BRASS, at, turn, 14), lathe([(thick * .60, .015), (thick * .85, .022), (thick * .62, .034), (thick * .95, long * .55), (thick * 1.0, long * .75), (thick * .8, long * .93), (0, long)], finish, at, turn, 14)]


def file_(kind, long):
    """A file hanging by its handle, which is at the top: 0 flat, 1 half round, 2 round, 3 three-cornered."""
    steel, w = "#6f757b r0.5 m0.7", .022 if kind < 2 else .012
    if kind == 2:
        made = [lathe([(0, -long), (.003, -long), (.0065, -long * .5), (.0065, -.035), (.003, 0)], steel, sides=10)]
    elif kind == 3:
        made = [lathe([(0, -long), (.004, -long), (.009, -long * .4), (.009, -.035), (.003, 0)], steel, sides=3)]
    else:
        made = [cut_out([(-w * .32, -long), (w * .32, -long), (w / 2, -long * .6), (w / 2, -.035), (.003, -.015), (.003, .005), (-.003, .005), (-.003, -.015), (-w / 2, -.035), (-w / 2, -long * .6)], .0045 if kind == 0 else .0075, steel, r=.0012)]
        made += [box((w * .8, .0008, .0004), (0, -long * .92 + i * .008, .0025 if kind == 0 else .004), "#4a4f54 r0.6 m0.6", turn=(0, 0, 22)) for i in range(int(long * .8 / .008))]
    return made + handle(.105, .0155)


def chisel(wide, long=.15):
    steel = "#a9aeb3 r0.3 m0.85"
    made = [cut_out([(-wide / 2, -long), (wide / 2, -long), (wide / 2, -.045), (.005, -.02), (.005, 0), (-.005, 0), (-.005, -.02), (-wide / 2, -.045)], .004, steel, r=.0006), box((wide, .016, .003), (0, -long, .0005), "#d4d8dc r0.2 m0.9", turn=(-14, 0, 0))]
    return made + handle(.12, .0165, BOX_WOOD)


def dividers():
    """Hung by the bow at their top."""
    made = [lathe([(0, 0), (.017, 0), (.018, .004), (.018, .010), (.013, .013), (0, .014)], BRASS, (0, -.02, -.004), FRONT, 20)] + [bolt(0, -.02, .010, .005, STEEL)]
    for side in (-1, 1):
        made += [cut_out([(-.0055, .30), (.0055, .30), (.0055, .11), (.0036, .02), (0, 0), (-.0036, .02), (-.0055, .11)], .006, STEEL, (side * .062, -.325, 0), (0, 0, side * 11.6), r=.001)]
    return made + [tube([(-.045, -.13, .006), (-.02, -.146, .010), (.02, -.146, .010), (.05, -.13, .006)], .0022, BRASS, sides=6), lathe([(0, 0), (.007, 0), (.007, .009), (0, .009)], BRASS, (.036, -.144, .008), (0, 0, -70), 10), ring_(.011, .0025, STEEL, (0, .008, 0))]


def ring_(big, small, finish, at, turn=FRONT, sides=18):
    return lathe([(big + small * math.cos(math.tau * i / 8), small * math.sin(math.tau * i / 8)) for i in range(9)], finish, at, turn, sides)


def cone(r, up=True):
    """A brass tuning cone. Pointed end up it closes a pipe, and turned over it is a cup that opens one."""
    h, t = r * 2.9, max(.0012, r * .06)
    if up:
        return [lathe([(r - t, .0), (r, 0), (r, r * .10), (r * .93, r * .16), (r * .12, h), (r * .05, h + r * .05), (0, h + r * .06)], BRASS, sides=24, crease=25)]
    return [lathe([(0, 0), (r * .22, 0), (r * .24, r * .3), (r * .16, r * .5), (r * .2, r * .62), (r, h), (r - t, h), (r * .1, r * .72), (0, r * .70)], BRASS, sides=24, crease=25)]


def voicing_tool(kind):
    """Small tools for a pipe's mouth, hung by the handle: 0 a nicker, 1 a lip knife, 2 a hook, 3 a languid rod."""
    steel = "#b4b9be r0.3 m0.85"
    if kind == 0:
        made = [cut_out([(-.010, -.075), (.010, -.075), (.010, -.052), (.003, -.040), (.003, 0), (-.003, 0), (-.003, -.040), (-.010, -.052)], .0025, steel), *[box((.0012, .006, .0032), (-.008 + .004 * i, -.0755, 0), INK) for i in range(5)]]
    elif kind == 1:
        made = [cut_out([(-.007, -.10), (.007, -.065), (.007, -.02), (.0025, 0), (-.0025, 0), (-.007, -.02)], .0018, steel)]
    elif kind == 2:
        made = [tube([(0, 0, 0), (0, -.10, 0), (0, -.112, .006), (0, -.110, .016)], .0022, steel, sides=6)]
    else:
        made = [lathe([(0, -.16), (.004, -.16), (.004, -.145), (.0024, -.14), (.0024, 0)], BRASS, sides=8)]
    return made + handle(.085, .011, [DARK_WOOD, BOX_WOOD, BEECH, DARK_WOOD][kind])


def iron():
    """A soldering iron: a copper bit on a rod, hung by a ring."""
    return [cut_out([(-.016, -.26), (.016, -.26), (.016, -.205), (.007, -.19), (-.007, -.19), (-.016, -.205), (-.016, -.26)], .024, COPPER, r=.003), box((.026, .024, .018), (0, -.284, 0), "#8f959b r0.4 m0.7", r=.006), tube([(0, -.20, 0), (0, 0, 0)], .0042, IRON, sides=8)] + handle(.12, .017, BEECH)


def square():
    return [box((.022, .13, .016), (0, -.13, 0), DARK_WOOD, r=.002), box((.16, .032, .0022), (.088, -.036, 0), STEEL), box((.0235, .13, .003), (0, -.13, .0075), BRASS, r=.001), *[lathe([(0, 0), (.003, 0), (.003, .001), (0, .001)], BRASS, (0, y, .0092), FRONT, 8) for y in (-.03, -.10)]]


def backsaw():
    """A tenon saw hung by its handle, blade to the right."""
    made = [cut_out([(.0, -.055), (.30, -.045), (.30, .030), (.0, .030)], .0012, "#b4b9be r0.35 m0.8"), box((.302, .012, .006), (.15, .026, 0), BRASS, r=.0015)]
    made += [cut_out([(-.105, -.030), (-.09, -.052), (-.03, -.058), (.03, -.040), (.035, .010), (.012, .034), (-.02, .030), (-.05, .044), (-.095, .050), (-.115, .034), (-.10, .012)], .022, BEECH, r=.005, holes=[rounded(.046, .056, .020, -.058, -.004)])]
    return made + [lathe([(0, 0), (.0055, 0), (.0045, .002), (0, .0025)], BRASS, (x, y, .011), FRONT, 10) for x, y in ((.005, -.028), (.012, .012))] + [box((.0018, .003, .0014), (.004 + .0062 * i, -.0575 + .000206 * i, 0), "#8b9196 r0.4 m0.8", turn=(0, 0, 45)) for i in range(48)]


def wooden_plane(long, wide=.055):
    """A wooden bench plane, its nose to +X."""
    high = .058
    made = [cut_out([(-long / 2, 0), (long / 2, 0), (long / 2, high * .9), (long / 2 - .012, high), (.05, high), (.018, .016), (.006, .016), (-.028, high), (-long / 2 + .012, high), (-long / 2, high * .9)], wide * .56, BEECH)]
    made += [cut_out([(-long / 2, 0), (long / 2, 0), (long / 2, high * .9), (long / 2 - .012, high), (-long / 2 + .012, high), (-long / 2, high * .9)], wide * .22, BEECH, (0, 0, side * wide * .39), r=.003) for side in (-1, 1)]
    made += [box((.004, .125, wide * .54), (.012, .004, 0), "#8d9196 r0.35 m0.8", turn=(0, 0, 38)), box((.003, .10, wide * .50), (.008, .024, 0), "#6f757b r0.4 m0.8", turn=(0, 0, 38)), cut_out([(-.006, 0), (.006, 0), (.003, -.075), (-.003, -.075)], wide * .52, DARK_WOOD, (-.028, .092, 0), (0, 0, 42), r=.002)]
    if long > .25: # A handle to push by, and a button to strike
        made += [cut_out([(-.030, 0), (.034, 0), (.022, .020), (.018, .055), (.030, .082), (.010, .092), (-.016, .078), (-.018, .045), (-.030, .020)], .022, BEECH, (-long / 2 + .075, high - .002, 0), (0, 0, 8), r=.006)]
    return made + [lathe([(.012, 0), (.013, .003), (.009, .006), (0, .007)], BOX_WOOD, (long / 2 - .055, high, 0), sides=14)]


def planing_plane():
    """The plane that thins the metal: its iron nearly upright, a knob and a tote. Nose to +X, its sole at y = 0."""
    return [moved(wooden_plane(.26, .072)), lathe([(.012, 0), (.009, .012), (.017, .028), (.019, .040), (.012, .052), (0, .055)], BOX_WOOD, (.085, .056, 0), sides=18)]


def mallet_square():
    return [cut_out([(-.075, 0), (.075, 0), (.068, .10), (-.068, .10)], .066, BEECH, (0, -.02, 0), r=.006), cut_out([(-.014, 0), (.014, 0), (.017, .30), (-.017, .30)], .022, BOX_WOOD, (0, -.255, 0), r=.006)]


def board_back(wide, high):
    """Three boards in a frame, with a shelf along the foot."""
    made = [box((wide / 3 - .003, high - .04, .014), ((i - 1) * wide / 3, .02, .009), "cathedral_deal_pale", r=.002) for i in range(3)]
    made += [box((wide + .05, .05, .030), (0, y, .015), OAK, r=.005) for y in (-.012, high - .038)] + [box((.05, high - .05, .030), (side * wide / 2, .025, .015), OAK, r=.005) for side in (-1, 1)]
    made += [box((wide + .02, .022, .115), (0, 0, .062), OAK, r=.005), box((wide + .02, .030, .012), (0, .012, .116), OAK, r=.003)] + [cut_out([(0, 0), (.09, 0), (.012, -.10), (0, -.10)], .022, OAK, (x, 0, .012), (0, -90, 0), r=.003) for x in (-wide * .4, wide * .4)]
    return made + [bolt(sx * wide / 2, y, .030, .007, BRASS) for sx in (-1, 1) for y in (.05, high - .06)]


def rail(x0, x1, y, places):
    """A slotted strip that tools hang in, with a leather lip."""
    return [box((x1 - x0, .024, .016), ((x0 + x1) / 2, y - .012, .024), OAK, r=.003)] + [part_ for x in places for part_ in (box((.007, .022, .030), (x - .013, y - .011, .046), OAK, r=.002), box((.007, .022, .030), (x + .013, y - .011, .046), OAK, r=.002))]


def peg(x, y, long=.05):
    return lathe([(.006, 0), (.006, long * .8), (.009, long * .84), (.009, long * .96), (0, long)], BOX_WOOD, (x, y, .014), (78, 0, 0), 10)


def board_metal():
    """For the metal shop: cones, files, irons, voicing tools and dividers. 1.25 wide, 0.8 high, foot at y = 0."""
    made = board_back(1.25, .80)
    files = [-.54, -.47, -.40, -.33]
    made += rail(-.58, -.29, .655, files) + [moved(file_(k, .24 - .02 * k), x, .655, .046) for k, x in enumerate(files)]
    small = [-.19, -.135, -.08, -.025, .03, .085]
    made += rail(-.225, .12, .675, small) + [moved(voicing_tool(i % 4), x, .675, .046) for i, x in enumerate(small)]
    made += [peg(.215, .700), moved(dividers(), .215, .690, .045), peg(.36, .70), moved(iron(), .36, .535, .045), peg(.44, .70), moved(iron(), .44, .535, .045, (0, 0, 2))]
    made += [tube([(x, .655, .043), (x - .012, .68, .045), (x, .712, .046), (x + .012, .68, .045), (x, .655, .043)], .0022, SKIN, sides=5) for x in (.36, .44)]
    made += [peg(.545, .70), *[ring_(.045 + .003 * i, .0045, "#c9ccd0 r0.4 m0.7", (.545, .640 - .003 * i, .032 + .008 * i), (90, 0, 12 * i), 24) for i in range(3)]] # Coils of solder
    for i in range(6): # Cones on their stand, point up, and cups between them
        r = .014 + .0065 * i
        made += [moved(cone(r), -.535 + .015 * i * i + .055 * i, .022, .066)]
    for i in range(4):
        r = .016 + .008 * i
        made += [moved(cone(r, False), .22 + .085 * i + .004 * i * i, .022, .066)]
    return made


def board_wood():
    """For the woodwork: chisels, saws, a square, a mallet and planes."""
    made = board_back(1.25, .80)
    row = [-.54, -.475, -.41, -.345, -.28]
    made += rail(-.58, -.24, .655, row) + [moved(chisel(w), x, .655, .046) for w, x in zip((.006, .010, .016, .024, .032), row)]
    made += [peg(-.10, .69), peg(-.055, .69), moved(square(), -.115, .69, .040), peg(.155, .675), moved(backsaw(), .213, .675, .036)]
    made += [peg(-.10, .45), peg(-.028, .45), moved(mallet_square(), -.064, .455, .058)]
    made += [moved(wooden_plane(.36), -.36, .022, .066), moved(wooden_plane(.19, .05), .0, .022, .066), moved(wooden_plane(.15, .04), .22, .022, .066)]
    made += [lathe([(0, 0), (.028, 0), (.030, .004), (.030, .062), (.027, .066), (.027, .02), (0, .02)], "#4c5a4a r0.5 m0.3", (.42, .022, .066), sides=20)] + [tube([(.42 + .012 * math.sin(i * 2.1), .045, .066 + .012 * math.cos(i * 2.1)), (.42 + .022 * math.sin(i * 2.1), .135 + .008 * (i % 3), .066 + .016 * math.cos(i * 2.1))], .0035, ["#7d1d2a r0.5", "#1f3f94 r0.5", BOX_WOOD, "#b07a28 r0.5"][i % 4], sides=6) for i in range(6)]
    return made


def trays():
    """A wall shelf with four trays of small pipes. Its top is at y = 0.03, and the wall at z = 0."""
    made = [box((1.5, .028, .24), (0, 0, .12), OLD, r=.005), box((1.5, .07, .018), (0, -.07, .012), OLD, r=.004)]
    made += [cut_out([(0, 0), (.19, 0), (.18, -.02), (.10, -.05), (.045, -.11), (.035, -.19), (0, -.20)], .03, OLD, (x, 0, .004), (0, -90, 0), r=.004) for x in (-.6, .6)]
    for i in range(4):
        x, tone = -.555 + .37 * i, [WOOD, OAK][i % 2]
        made += [box((.33, .085, .009), (x, .028, z), tone, r=.0015) for z in (.030, .218)] + [box((.009, .085, .180), (x + s * .1605, .028, .124), tone, r=.0015) for s in (-1, 1)] + [box((.32, .007, .185), (x, .028, .124), WOOD)]
        made += [box((.003, .05, .18), (x, .034, .124), WOOD), cut_out(rounded(.082, .034, .003), .0015, FACE, (x, .070, .2232)), *[box((.088, .003, .003), (x, y, .224), BRASS) for y in (.050, .087)], ring_(.010, .002, BRASS, (x, .042, .2255), (110, 0, 0), 14)]
        for k in range(8): # The smallest pipes of each stop stand in rows
            d = .016 + .004 * ((k * 5 + i) % 3)
            made += [moved(metal_pipe(d, .040, .055 + .013 * ((i + k * 3) % 5), [SPOTTED, METAL][i % 2], 8, .3, ears=False, u=.1 * k), x - .125 + .035 * k + .012 * (k > 3), .034, .085 + .065 * (k % 2), (-3 + 5 * (k % 3), 25 * k, 4 - 5 * (k % 2)))]
    return made


def jack():
    """Holds a pipe on the voicing chest: two posts, a crosspiece that slides, and a leathered hollow. y = 0 is the chest."""
    made = []
    for x in (-.20, .20):
        made += [box((.05, .95, .035), (x, 0, -.115), OAK, r=.006), box((.09, .025, .09), (x, 0, -.115), OAK, r=.006), lathe([(.022, 0), (.026, .008), (.014, .018), (.022, .036), (.018, .052), (0, .06)], OAK, (x, .95, -.115), sides=16), box((.010, .80, .002), (x, .10, -.0975), INK)]
    made += [box((.50, .055, .022), (0, .92, -.115), OAK, r=.005), box((.46, .10, .020), (0, .62, -.088), OAK, r=.006)]
    hollow = [(.082 * math.cos(math.pi + math.pi * i / 14), .094 + .082 * math.sin(math.pi + math.pi * i / 14)) for i in range(15)]
    made += [cut_out([(-.13, -.001), (-.13, .094)] + hollow + [(.13, .094), (.13, -.001)], .030, OAK, (0, .67, -.080), FLAT, r=.0)]
    made += [cut_out(hollow + [(x * .93, .094 + (z - .094) * .93) for x, z in reversed(hollow)], .036, SKIN, (0, .67, -.080), FLAT)]
    for x in (-.20, .20): # Brass wing screws
        made += [lathe([(.014, 0), (.014, .004), (.007, .006), (.007, .018), (0, .018)], BRASS, (x, .67, -.078), FRONT, 14), cut_out([(-.022, .004), (-.008, -.004), (.008, -.004), (.022, .004), (.024, .012), (.014, .010), (0, .004), (-.014, .010), (-.024, .012)], .005, BRASS, (x, .668, -.055), r=.001)]
    # Holes along the chest for pipes to stand in, and a slide with its knob
    made += [lathe([(.010, .001), (.024, .001), (.028, .005), (.026, .010), (.011, .010)], BRASS, (0, 0, .02), sides=20)] + [lathe([(0, .0015), (.008, .0015), (.0085, .003), (.014, .003), (.014, .0012)], BRASS, (x, 0, .06), sides=14) for x in (-.40, -.32, .20, .44)]
    return made


def meter():
    """A round pressure gauge on a stand, facing +Z. Its hand turns at y = 0.2, and y = 0 is the chest."""
    made = [lathe([(0, 0), (.055, 0), (.058, .006), (.040, .014), (.016, .022), (.012, .05), (.016, .06), (.012, .07), (.012, .11), (0, .11)], BRASS, (0, 0, -.01), sides=24)]
    made += [lathe([(0, -.03), (.082, -.03), (.092, -.022), (.092, .010), (.096, .014), (.096, .024), (.086, .030), (.080, .026), (.078, .014)], BRASS, (0, .2, 0), FRONT, 40, 30), lathe([(.079, .015), (0, .015)], FACE, (0, .2, 0), FRONT, 32)]
    for i in range(17):
        a, big = math.radians(54.4 - 108.8 * i / 16), i % 4 == 0
        made += [tube([(math.sin(a) * near, .2 + math.cos(a) * near, 0) for near in ((.054 if big else .060), .069)], .0015 if big else .0009, INK, (0, 0, .0155), 4)]
    return made + [tube([(math.sin(a) * .070, .2 + math.cos(a) * .070, .0155) for a in (math.radians(-54.4 + 108.8 * i / 14) for i in range(15))], .0008, INK, sides=4), cut_out(rounded(.044, .012, .002), .001, BRASS, (0, .165, .0155)), lathe([(0, 0), (.008, 0), (.006, .008), (0, .009)], BRASS, (0, .2, .020), FRONT, 14), tube([(0, .02, -.03), (0, .02, -.08), (-.05, .02, -.10), (-.05, -.01, -.10)], .006, COPPER, sides=8, smooth=3)]


def keys():
    """An octave of keys in a frame, to try pipes with. Their tops are at y = 0.05 and their fronts at z = 0.075."""
    made = [box((.40, .028, .17), (0, -.002, -.01), OAK, r=.004)] + [box((.022, .075, .18), (side * .193, -.002, -.005), OAK, r=.006) for side in (-1, 1)] + [box((.365, .040, .025), (0, .024, -.085), OAK, r=.004)]
    x = -.165
    for i in range(8):
        made += [box((.0400, .018, .150), (x + .0471 * i, .027, 0), "cathedral_deal_pale", r=.001), box((.0405, .0035, .152), (x + .0471 * i, .0455, .001), IVORY, r=.0012), cut_out([(-.019, 0), (.019, 0), (.019, .012), (.010, .009), (0, .013), (-.010, .009), (-.019, .012)], .002, IVORY, (x + .0471 * i, .029, .0762))]
    return made + [cut_out([(-.048, 0), (.048, 0), (.044, .013), (-.046, .013)], .018, "#171513 r0.35", (x + .0471 * (i + .5), .049, -.026), (0, 90, 0), r=.0022) for i in (0, 1, 3, 4, 5)]


def knife_tray():
    """Voicing tools lying in a tray lined with felt."""
    made = [box((.50, .008, .30), (0, 0, 0), OAK, r=.002), box((.47, .002, .27), (0, .0075, 0), "#2f4a3a r1")] + [box((.50, .022, .010), (0, 0, z), OAK, r=.003) for z in (-.145, .145)] + [box((.010, .022, .29), (x, 0, 0), OAK, r=.003) for x in (-.245, .245)]
    made += [moved(voicing_tool(i % 4), -.19 + .062 * i, .021, .045 + .012 * (i % 2), (-90, 3 * (i % 3) - 3, 0)) for i in range(6)]
    return made + [moved(cone(.014), .19, .010, -.07), moved(cone(.019), .19, .010, .0), moved([ring_(.028, .003, SKIN, (0, 0, 0), (0, 0, 0))], .19, .013, .085)]


def tuning_knife():
    return [cut_out([(-.13, -.005), (0, -.007), (.004, 0), (0, .007), (-.12, .012), (-.13, .008)], .002, STEEL, (0, .003, 0), FLAT), *handle(.10, .012, DARK_WOOD, (0, .010, 0), (0, 0, -90))]


def cramp():
    """An iron cramp, open to -Y. The work is between y = -.10 and y = 0."""
    made = [cut_out([(-.065, .032), (.016, .032), (.022, .024), (.022, .006), (-.040, .006), (-.040, -.108), (.022, -.108), (.022, -.124), (.012, -.132), (-.055, -.132), (-.068, -.118), (-.068, .02)], .016, "#3a4658 r0.55 m0.4", (0, 0, 0), r=.003)]
    made += [lathe([(0, 0), (.013, 0), (.013, .004), (.0065, .008), *[(.0065 + .0014 * (i % 2), .010 + .0035 * i) for i in range(26)], (.011, .102), (.011, .124), (0, .126)], STEEL, (.004, .0, 0), sides=12, crease=60)]
    return made + [tube([(-.045, .113, .012), (.053, .113, -.012)], .0036, STEEL, sides=8)] + [lathe([(0, -.006), (.006, -.005), (.006, .005), (0, .006)], STEEL, (x, .113, z), (0, 14, 90), 8) for x, z in ((-.045, .012), (.053, -.012))]


def mandrels():
    """Four turned formers that pipes are rolled around, lying along X on a shelf at y = 0."""
    made = []
    for d, long, x, z in ((.12, 1.3, 0, -.14), (.09, 1.5, .05, 0), (.06, 1.2, -.1, .12), (.045, 1.4, .1, .2)):
        r = d / 2
        made += [lathe([(0, -long / 2 - .03), (.012, -long / 2 - .03), (.012, -long / 2), (r * .97, -long / 2), (r, -long / 2 + .006), (r * .94, long * .3), (r * .40, long / 2 - .004), (r * .36, long / 2), (.010, long / 2), (.010, long / 2 + .025), (0, long / 2 + .025)], "#a98455 r0.45", (x, r, z), (0, 0, 90), 24)]
        made += [lathe([(r * k, y - .001), (r * k + .0006, y), (r * k, y + .001)], "#6b4a2a r0.6", (x, r, z), (0, 0, 90), 24) for k, y in ((.995, -long * .32), (.985, -long * .16))]
    return made


def hood():
    """The furnace's hood of riveted sheets, 1 m wide at its foot, and the flue above it."""
    zinc = "#7f858b r0.5 m0.55"
    made = []
    for turn in (0, 90, 180, 270):
        deep = .46 if turn % 180 == 0 else .51
        half = .51 if turn % 180 == 0 else .46
        one = [cut_out([(-half, 0), (half, 0), (.112, .62), (-.112, .62)], .004, zinc, (0, 0, 0))]
        lean = math.degrees(math.atan2(deep - .112, .62))
        a = math.radians(turn)
        made += [moved(one, math.sin(a) * deep, 0, math.cos(a) * deep, (0, turn, 0))]
        for dot in made[-1].data.vertices: # Leaning in to the flue
            dot.co.y += dot.co.z * math.tan(math.radians(lean))
        made += [moved([bolt(-half + .02 + (half * 2 - .04) * i / 8, .02, .002, .006, zinc) for i in range(9)], math.sin(a) * deep, 0, math.cos(a) * deep, (0, turn, 0))]
        made += [moved([box((half * 2 + .02, .03, .012), (0, -.012, 0), IRON, r=.003)], math.sin(a) * deep, 0, math.cos(a) * deep, (0, turn, 0))]
    made += [lathe([(.158, .57), (.168, .575), (.165, .64), (.132, .66), (.132, 1.10), (.140, 1.102), (.140, 1.14), (.132, 1.142), (.132, 1.62), (.150, 1.622), (.150, 1.66), (.132, 1.662), (.132, 2.1)], IRON, sides=28)]
    return made


def furnace():
    """A brick hearth 0.9 m square and 0.82 high with a fire burning in its arch, facing +Z, and the pot in its top."""
    made = [box((.86, .76, .86), (0, .0, -.012), "#8f8375 r1")]
    reds = ["#7a4634 r0.95", "#84503a r0.95", "#6c3d2f r0.95", "#8c5a40 r0.95", "#5e382c r0.95"]
    seed = 0
    opening = lambda x, y: abs(x) < .17 and y < .43 and y > .12
    for row in range(10):
        y = .003 + .0765 * row
        for turn in (0, 90, 270):
            a = math.radians(turn)
            count = 4
            for i in range(count + row % 2):
                seed += 1
                x = -.45 + .225 * i + (.1125 if row % 2 == 0 else 0)
                x0, x1 = max(x - .1085, -.45), min(x + .1085, .45)
                if x1 - x0 < .03:
                    continue
                if turn == 0:
                    if y > .10 and y < .42: # Room for the arch
                        if x0 < -.19 < x1:
                            x1 = -.19
                        elif x0 < .19 < x1:
                            x0 = .19
                        elif x1 <= .19 and x0 >= -.19:
                            continue
                    if x1 - x0 < .03:
                        continue
                mid = (x0 + x1) / 2
                out = .434 + .004 * math.sin(seed * 12.9)
                made += [box((x1 - x0, .067, .035), (mid * math.cos(a) + out * math.sin(a), y, -mid * math.sin(a) + out * math.cos(a)), reds[seed * 7 % 5], r=.004, turn=(0, turn, 0), steps=1)]
    for i in range(9): # The arch
        a = math.pi * (i + .5) / 9
        made += [cut_out([(-.030, .150), (.030, .150), (.036, .218), (-.036, .218)], .05, reds[i * 3 % 5], (0, .262, .436), (0, 0, math.degrees(a) - 90), r=.004)]
    arch = [(-.15, 0), (.15, 0)] + [(.15 * math.cos(math.pi * i / 12), .152 + .15 * math.sin(math.pi * i / 12)) for i in range(13)]
    made += [cut_out([(-.20, -.01), (.20, -.01), (.20, .345), (-.20, .345)], .03, "#5a4a40 r1", (0, .11, .435), holes=[arch])]
    # Inside the arch: coals on bars, brightest at the middle
    made += [cut_out(arch, .004, "#1a0f0b r1", (0, .11, .422))]
    for i in range(34):
        x, z = .135 * math.sin(i * 5.3), .432 + .018 * math.cos(i * 3.1)
        glow = 3
        made += [box((.034, .026, .026), (x, .150 + .030 * abs(math.sin(i * 1.9)) + .03 * (1 - abs(x) / .14), z), ["#ff8a3a r1 g%d" % glow, "#2a1a15 r1", "#ff5a1e r1 g1.2"][i % 3], r=.007, turn=(37 * i, 61 * i, 23 * i), steps=1)]
    made += [box((.30, .014, .02), (0, .135, .458), IRON, r=.003)] + [box((.012, .20, .012), (-.12 + .06 * i, .125, .462), IRON, r=.002) for i in range(5)]
    # An iron door standing open at the left, on its hinges
    made += [moved([cut_out([(0, 0), (.30, 0)] + [(.15 + .15 * math.cos(math.pi * i / 12), .152 + .15 * math.sin(math.pi * i / 12)) for i in range(13)], .012, IRON, r=.003), box((.28, .025, .006), (.14, .05, .008), IRON), box((.28, .025, .006), (.14, .19, .008), IRON), ring_(.022, .005, STEEL, (.26, .12, .014), (90, 0, 0), 16)], -.19, .115, .470, (0, -112, 0))]
    made += [box((.98, .055, .98), (0, .765, 0), "#6b645c r0.95", r=.012)]
    # The pot, set into the top, with the metal in it
    made += [lathe([(.32, .815), (.345, .820), (.375, .850), (.385, .905), (.378, .918), (.350, .918), (.338, .905), (.325, .86)], IRON, sides=36)] + [box((.08, .02, .03), (side * .405, .88, 0), IRON, r=.006) for side in (-1, 1)]
    return made


def ladle():
    """A ladle lying in the pot, its bowl at the origin and its handle up to the right."""
    bowl = lathe([(0, -.045), (.045, -.036), (.072, -.010), (.078, .012), (.073, .013), (.066, -.008), (.040, -.030), (0, -.038)], IRON, sides=24)
    return [bowl, lathe([(0, 0), (.072, 0)][::-1], "#dfe2e6 r0.1 m0.9", (0, .0, 0), sides=20), cut_out([(.066, -.012), (.100, .004), (.066, .012)], .028, IRON, (0, .004, 0), (0, 160, 0), r=.002), tube([(.07, .008, .01), (.16, .10, .04), (.34, .32, .10), (.46, .46, .14)], .0085, IRON, sides=8), tube([(.40, .39, .12), (.52, .53, .16)], .016, BEECH, sides=10)]


def ingot():
    made = [cut_out([(-.05, 0), (.05, 0), (.037, .045), (-.037, .045)], .42, "#c3c7cb r0.35 m0.75", r=.004), box((.045, .002, .20), (0, .0435, 0), "#a5aaaf r0.4 m0.7", r=.0008)]
    return made


def trough():
    """Catches what runs off the casting bench."""
    zinc = "#8b9196 r0.5 m0.6"
    made = [box((.20, .006, .62), (0, 0, 0), zinc), *[box((.006, .17, .62), (x, 0, 0), zinc, turn=(0, 0, -t)) for x, t in ((-.10, 0), (.10, 0))], *[box((.192, .164, .006), (0, .0065, z), zinc) for z in (-.303, .303)]]
    return made + [tube([(-.11, .168, -.31), (.11, .168, -.31), (.11, .168, .31), (-.11, .168, .31), (-.11, .168, -.31)], .006, zinc, sides=6), box((.17, .03, .50), (0, .006, 0), "#c3c7cb r0.3 m0.75", r=.010)]


def drawings():
    """Rolled drawings on the back of the table, with a scale rule and pencils."""
    made = []
    for r, long, x, z, tone, turn in ((.026, .80, .35, 0, FACE, 0), (.031, .70, .30, .062, "#c9b48c r0.9", 3), (.022, .62, .34, .028, "#d8d0ba r0.9", -2)):
        y = r if z != .028 else .064
        roll = [((r - .0016 * a / math.tau) * math.cos(a), (r - .0016 * a / math.tau) * math.sin(a)) for a in (math.tau * 2.2 * i / 40 for i in range(41))]
        made += [cut_out(roll + [(px * .985, py * .985) for px, py in reversed(roll)], long, tone, (x, y, z), (0, 90 + turn, 0))]
    made += [ring_(.0268, .0012, "#7d1d2a r0.8", (.5, .026, 0), (0, 0, 90), 18)]
    made += [cut_out([(-.0175, 0), (.0175, 0), (.008, .008), (-.008, .008)], .50, BOX_WOOD, (-.1, 0, .17), (0, 98, 0), r=.0008)] + [box((.0007, .0004, .006 if i % 5 else .010), (-.1 + (-.24 + .012 * i) * math.cos(math.radians(8)) + .010 * math.sin(math.radians(8)), .0050, .17 - (-.24 + .012 * i) * -math.sin(math.radians(8)) + .010), INK, turn=(26, 8, 0)) for i in range(41)]
    return made + [lathe([(0, 0), (.0026, .009), (.0042, .016), (.0042, .165), (.0036, .168), (0, .168)], c, (.80 + .014 * i, .0045, .06 + .014 * i), (0, 14 * i - 10, 90), 6) for i, c in enumerate(("#7d1d2a r0.5", "#1f3f94 r0.5", "#b07a28 r0.5"))] + [lathe([(0, 0), (.040, 0), (.043, .006), (.034, .016), (.012, .020), (.010, .034), (.017, .044), (.012, .056), (0, .058)], BRASS, (-.80, 0, .03), sides=24)]


def rag(tone="#6d83b8 r0.95", wide=.26, long=.34, seed=1):
    """A cloth thrown over a bar 7 cm wide at the origin."""
    cloth = sheet((wide, long), tone, parts=(18, 22))
    def hang(p):
        over = abs(p.z) - .036
        if over <= 0:
            return Vector3_(p.x, .004 + .003 * math.sin(p.x * 60 + seed), p.z)
        flare = .012 * math.sin(p.x * 42 + seed + (2 if p.z > 0 else 0)) * min(1, over / .06)
        return Vector3_(p.x * (1 - .10 * min(1, over / .1)), .002 - over + .006 * math.sin(p.x * 30), (.040 + flare + over * .06) * (1 if p.z > 0 else -1))
    bend(cloth, hang)
    rumple(cloth, .006, .06, seed)
    return [modify(cloth, "SOLIDIFY", thickness=.0025, offset=0)]


def Vector3_(x, y, z):
    return Vector((x, y, z))


def sconce():
    """A forged bracket for one candle. The wall is at z = 0 and the candle stands at y = 0.1, z = 0.15."""
    made = [cut_out([(-.028, .02), (.028, .02), (.034, .10), (.022, .15), (0, .21), (-.022, .15), (-.034, .10)], .006, IRON, (0, 0, .004), r=.002)] + [bolt(0, y, .007, .006, IRON) for y in (.05, .15)]
    curl = [(0, .06 + .020 * math.sin(a) * (1 - a / 12), .055 + .020 * math.cos(a) * (1 - a / 12)) for a in (i * .6 for i in range(13))]
    made += [tube([(0, .055, .006), (0, .02, .04), (0, .015, .09), (0, .045, .145), (0, .092, .150)], .0055, IRON, sides=8, smooth=4), tube(curl, .0035, IRON, sides=6)]
    return made + [lathe([(0, .092), (.020, .090), (.046, .096), (.052, .106), (.049, .107), (.040, .100), (.014, .097), (.0145, .125), (.0125, .125), (0, .124)], IRON, (0, 0, .150), sides=24)]


# --- The masons -----------------------------------------------------------------------------------

def mallet():
    """A round beech mallet standing on the end of its handle, worn where it strikes."""
    head = lathe([(0, .125), (.034, .125), (.040, .130), (.050, .170), (.056, .215), (.055, .245), (.047, .266), (.036, .272), (0, .273)], "#8a6642 r0.65", sides=24)
    rumple(head, .0025, .03, 4)
    made = [head, lathe([(0, 0), (.012, 0), (.0165, .006), (.0170, .018), (.0125, .045), (.0145, .080), (.0125, .128)], "#a07c50 r0.55", sides=14)]
    return made + [lathe([(r - .0006, y - .0012), (r + .0007, y), (r - .0006, y + .0012)], "#5c412a r0.7", (0, 0, 0), sides=24) for r, y in ((.0515, .176), (.0535, .192))]


def mason_chisel(kind):
    """Lying along +Z, its edge at the origin: 0 a point, 1 a flat, 2 a rasp, 3 a claw."""
    grey, bright = "#5f666d r0.5 m0.75", "#b9bfc4 r0.25 m0.9"
    if kind == 2:
        made = [cut_out([(-.010, 0), (.010, 0), (.0125, .03), (.0115, .115), (.004, .125), (-.004, .125), (-.0115, .115), (-.0125, .03)], .007, grey, (0, 0, 0), FLAT, r=.0015)]
        made += [box((.0022, .0016, .0022), (-.008 + .0053 * (i % 4) + .0026 * (i // 4 % 2), .0032, .008 + .0052 * (i // 4)), "#7f878e r0.45 m0.75", turn=(0, 45, 0)) for i in range(76)]
        return made + handle(.10, .0145, "#a07c50 r0.55", (0, 0, .115), FRONT)
    shank = [(.0065, .055), (.0068, .165), (.0100, .172), (.0108, .184), (.0085, .190), (0, .191)]
    if kind == 0:
        return [lathe([(0, 0), (.0022, .006), (.0065, .040)] + shank, grey, turn=FRONT, sides=8), lathe([(0, -.0003), (.0024, .006), (.0040, .017)], bright, turn=FRONT, sides=8)]
    wide = .017 if kind == 1 else .021
    blade = [(-wide, 0), (wide, 0), (wide * .95, .018), (.0066, .062), (-.0066, .062), (-wide * .95, .018)]
    if kind == 3:
        teeth = 5
        blade = [(-wide + 2 * wide * (i / 2) / teeth + (0 if i % 2 == 0 else 0), 0 if i % 2 == 0 else .007) for i in range(teeth * 2 + 1)] + blade[2:]
    return [lathe([(.0066, .050)] + shank, grey, turn=FRONT, sides=8), cut_out(blade, .0065, grey, (0, 0, 0), FLAT, r=.0010)] + ([box((wide * 1.96, .0068, .010), (0, -.0034, .0056), bright, r=.0005)] if kind == 1 else [])


def beaten_box():
    """A step for a ringer who is not tall: two boxes that fit each other, with holes to lift them by and a mat on top."""
    made = []
    for y, w, d in ((0, .46, .36), (.080, .44, .34)):
        for turn, wide, away in ((0, w, d / 2), (180, w, d / 2), (90, d - .036, w / 2), (270, d - .036, w / 2)):
            a = math.radians(turn)
            hole = [rounded(.10, .024, .011, 0, .042)] if turn % 180 else []
            made += [cut_out([(-wide / 2, 0), (wide / 2, 0), (wide / 2, .076), (-wide / 2, .076)], .018, OAK, (math.sin(a) * (away - .009), y, math.cos(a) * (away - .009)), (0, turn, 0), r=.002, holes=hole)]
        made += [box((w - .04, .006, d - .04), (0, y + .066, 0), "#2a1d14 r1")]
    made += [box((.45, .014, .114), (0, .156, (i - 1) * .117), OAK, r=.003) for i in range(3)]
    mat_ = box((.41, .012, .31), (0, .170, 0), "#8a7248 r1", r=.004)
    return made + [mat_] + [tube([(-.20, .183, -.145 + .0193 * i), (.20, .183, -.145 + .0193 * i)], .0052, ["#8a7248 r1", "#7a6440 r1"][i % 2], sides=6) for i in range(16)]


def jars():
    """What stands on the lodge's top shelf: a blue crock with a cork, a red tin of tea and a box of drawings. Along X."""
    blue = "#2b4a93 r0.3"
    made = [lathe([(0, 0), (.050, 0), (.056, .006), (.060, .05), (.056, .115), (.040, .138), (.038, .150), (.043, .156), (.038, .160), (.034, .150)], blue, (.36, 0, 0), sides=28), lathe([(.034, .146), (.036, .168), (.030, .174), (0, .175)], "#b08a58 r0.95", (.36, 0, 0), sides=18)]
    made += [lathe([(r, y - .0015), (r + .0012, y), (r, y + .0015)], "#dfd8c6 r0.4", (.36, 0, 0), sides=28) for r, y in ((.0595, .060), (.0592, .068))]
    made += [cut_out(rounded(.085, .065, .008), .092, "#7d2a26 r0.4 m0.3", (.02, .046, 0), FLAT, r=.003), cut_out(rounded(.087, .067, .009), .020, "#7d2a26 r0.4 m0.3", (.02, .098, 0), FLAT, r=.004), cut_out(rounded(.055, .040, .004), .001, FACE, (.02, .046, .0335)), cut_out(rounded(.040, .004, .001), .001, "#7d2a26 r0.6", (.02, .054, .0345)), cut_out(rounded(.030, .003, .001), .001, "#7d2a26 r0.6", (.02, .044, .0345))]
    return made + [box((.22, .085, .15), (-.32, 0, 0), "#8f8468 r0.9", r=.004), box((.226, .030, .156), (-.32, .070, 0), "#a39878 r0.9", r=.004), cut_out(rounded(.07, .032, .002), .001, FACE, (-.32, .038, .0758)), *[box((.018, .016, .003), (-.32 + sx * .102, y, .0765), BRASS, r=.001) for sx in (-1, 1) for y in (.004, .046)]]


# --- The masons' lodge, the attic and the belfry ---------------------------------------------------

STONE, NEWOAK = "cathedral_carved_loose", "cathedral_pipes_deal"
CHIPS = ["#b4a78c r0.95", "#9d9077 r0.95", "#c2b59a r0.95"]


def mesh_thing(dots, faces, finish, smooth=False):
    """A thing from places in the game's axes. Faces run counterclockwise seen from outside."""
    mesh = bpy.data.meshes.new("made")
    mesh.from_pydata([game(*d) for d in dots], [], faces)
    thing = bpy.data.objects.new("made", mesh)
    bpy.context.collection.objects.link(thing)
    if smooth:
        mesh.shade_smooth()
    paint(thing, finish)
    bpy.context.view_layer.update()
    return thing


def outward(thing):
    edit = bmesh.new()
    edit.from_mesh(thing.data)
    bmesh.ops.recalc_face_normals(edit, faces=edit.faces)
    edit.to_mesh(thing.data)
    edit.free()
    return thing


def lump(rng, at, size, flat=.45, finish=CHIPS[0]):
    """One spall: a broken piece with a few uneven faces."""
    ring = rng.randint(4, 6)
    dots = [(math.cos(math.tau * i / ring + rng.uniform(-.3, .3)) * size * rng.uniform(.45, 1), rng.uniform(0, size * flat * .5), math.sin(math.tau * i / ring + rng.uniform(-.3, .3)) * size * rng.uniform(.35, .8)) for i in range(ring)]
    dots += [(rng.uniform(-.3, .3) * size, size * flat * rng.uniform(.7, 1.2), rng.uniform(-.3, .3) * size)]
    turn = rng.uniform(0, math.tau)
    dots = [(at[0] + x * math.cos(turn) + z * math.sin(turn), at[1] + y, at[2] - x * math.sin(turn) + z * math.cos(turn)) for x, y, z in dots]
    faces = [(i, ring, (i + 1) % ring) for i in range(ring)] + [tuple(range(ring))]
    return outward(mesh_thing(dots, faces, finish))


def spalls(w, d, seed):
    """What falls under a chisel: broken pieces, and grit and dust between them."""
    rng = random.Random(seed)
    spot = lambda tight: (rng.gauss(0, w * tight), rng.gauss(0, d * tight))
    made = []
    for i in range(46):
        x, z = spot(.21)
        made.append(lump(rng, (x, 0, z), rng.choice([.012, .016, .018, .024, .034, .05]), rng.uniform(.3, .6), CHIPS[i % 3]))
    for k, tone in enumerate(CHIPS):
        dots, faces = [], []
        for i in range(150):
            x, z = spot(.23)
            r, n = rng.uniform(.0018, .0048), len(dots)
            dots += [(x + r, .0004, z), (x - r * .5, .0004, z + r * .8), (x - r * .4, .0004, z - r * .9), (x, r * .7, z)]
            faces += [(n, n + 3, n + 1), (n + 1, n + 3, n + 2), (n + 2, n + 3, n)]
        made.append(mesh_thing(dots, faces, tone))
    return made


def chip():
    return [lump(random.Random(5), (0, -.002, 0), .0085, .55)]


def boss_half():
    """A roof boss half carved: leaves come out of the west half, and the east is still rough, with its drawing on it."""
    rng = random.Random(3)
    R = .31
    dome = lambda u: .215 + .058 * (1 - u * u)
    leaves = [math.radians(a) for a in (112, 157, 203, 248)]
    half = lambda u: .24 * math.sin(math.pi * min(max((u - .2) / .76, 0), 1)) ** .65 * (1 + .3 * abs(math.sin(u * math.pi * 3.6)) - .12)

    def carved(u, a):
        high = dome(u) - .022
        for c in leaves:
            off = math.atan2(math.sin(a - c), math.cos(a - c)) * u
            wide = half(u) * .78
            if wide > 0 and abs(off) < wide + .022:
                v = min(abs(off) / wide, 1)
                leaf = dome(u) + .016 + .026 * (1 - v * v) - .016 * math.exp(-(off / .016) ** 2) + .005 * math.sin(u * 34 - abs(off) * 60) + .045 * max(0, u - .72) / .24
                edge = min(max((wide + .022 - abs(off)) / .03, 0), 1)
                high = max(high, dome(u) - .022 + (leaf - dome(u) + .022) * edge * edge * (3 - 2 * edge))
        if u < .26:
            high = max(high, dome(u) + .03 + .034 * math.cos(u / .26 * math.pi / 2) + .004 * math.sin(a * 7) * math.sin(u * 40))
        return high

    def rough(u, a):
        x, z = u * math.cos(a), u * math.sin(a)
        return dome(u) + .03 * (1 - u ** 4) + .011 * noise.noise(Vector((x * 7, z * 7, 2.3))) + rng.uniform(-.0035, .0035)

    n, m = 176, 52
    rows = []
    for j in range(m):
        u = .012 + (1 - .012) * j / (m - 1)
        row = []
        for i in range(n):
            a = math.tau * i / n
            high = carved(u, a) if math.cos(a) < .04 else rough(u, a)
            if j == m - 1:
                high = .212
            row.append((math.cos(a) * u * R, high, -math.sin(a) * u * R))
        rows.append(row)
    top = grid([row[::-1] for row in rows], STONE, crease=32)
    assert sum(f.normal.z for f in top.data.polygons) > 0, "the boss is inside out"
    drum = lathe([(0, 0), (.29, 0), (.29, .095), (.32, .12), (.348, .15), (.348, .19), (.326, .208), (.31, .214)], STONE, sides=48)
    made = [top, drum]
    # The drawing on the rough half, in charcoal.
    for c in [math.radians(a) for a in (-68, -23, 23, 68)]:
        for side in (-1, 1):
            line = []
            for k in range(12):
                u = .22 + .72 * k / 11
                a = c + side * half(u) * .7 / u
                line.append((math.cos(a) * u * R, dome(u) + .03 * (1 - u ** 4) + .012, -math.sin(a) * u * R))
            made.append(tube(line, .0015, "#6a5f54 r1", sides=4, caps=False))
    rib = [(-.07, 0), (.07, 0), (.07, .04), (.047, .05), (.037, .088), (0, .115), (-.037, .088), (-.047, .05), (-.07, .04)]
    for a in (45, 135, 225, 315):
        made.append(cut_out(rib, .12, STONE, (math.sin(math.radians(a)) * .35, .055, math.cos(math.radians(a)) * .35), (0, a, 0), r=.004))
    return made


def banker_block():
    """The back of the stone on the banker: sawn and roughly dressed. Its front is at z = 0, where the carved face starts."""
    w, h, deep, n = .424, .422, .128, 14
    thing = box((w, h, deep), (0, 0, -deep / 2), STONE)
    edit = bmesh.new()
    edit.from_mesh(thing.data)
    bmesh.ops.subdivide_edges(edit, edges=edit.edges, cuts=n, use_grid_fill=True)
    edit.to_mesh(thing.data)
    edit.free()
    world = thing.matrix_world
    back = world.inverted()
    for dot in thing.data.vertices:
        at = world @ dot.co
        x, y, z = at.x, at.z, -at.y
        if z < -.002:
            rough = .0075 * max(0, noise.noise(Vector((x * 23, y * 23, z * 23)))) + .002 * abs(noise.noise(Vector((x * 70, y * 70, z * 70))))
            edges = sum(e < .006 for e in (w / 2 - abs(x), min(y, h - y), min(z + deep, .5)))
            rough += .006 if edges >= 2 else 0
            inward = Vector((-math.copysign(1, x) if abs(x) > w / 2 - .001 else 0, -1 if y > h - .001 else (1 if y < .001 else 0), 1 if z < -deep + .001 else 0))
            x, y, z = x + inward.x * rough, y + inward.y * rough, z + inward.z * rough
            dot.co = back @ game(x, y, z)
    thing.data.update()
    return [thing]


def sacking():
    """Folded sacks that a stone rests on."""
    made = []
    for i, (w, d, tone) in enumerate(((.56, .33, "#6d5a3c r1"), (.53, .30, "#7a6644 r1"))):
        one = box((w, .014, d), (.008 * i, .014 * i, 0), tone, r=.006)
        edit = bmesh.new()
        edit.from_mesh(one.data)
        bmesh.ops.subdivide_edges(edit, edges=edit.edges, cuts=5, use_grid_fill=True)
        edit.to_mesh(one.data)
        edit.free()
        rumple(one, .004, .05, 8 + i)
        made.append(one)
    return made


def hatch():
    """The frame of the hatch in the floor, with the halves of its hinges."""
    made = []
    for turn, long, away in ((0, .66, .245), (180, .66, .245), (90, .64, .255), (270, .64, .255)):
        side = [(-long / 2, .07), (-long / 2 + .07, 0), (long / 2 - .07, 0), (long / 2, .07)]
        a = math.radians(turn)
        made.append(cut_out(side, .034, OAK, (math.sin(a) * (away + .0), .017, math.cos(a) * away), (90, turn, 0), r=.004))
        made += [bolt(math.sin(a) * (away + .035) + math.cos(a) * k, .034, math.cos(a) * (away + .035) - math.sin(a) * k, .007, IRON, (0, 0, 0)) for k in (-.2, .2)]
    for x in (-.17, .17):
        made += [box((.05, .006, .07), (x, .034, -.285), IRON, r=.001), lathe([(0, -.035), (.009, -.035), (.009, -.014), (0, -.014)], IRON, (x, .044, -.245), (0, 0, 90), 10), lathe([(0, .014), (.009, .014), (.009, .035), (0, .035)], IRON, (x, .044, -.245), (0, 0, 90), 10)]
    return made


def lid():
    """The hatch's lid, with the origin on its hinge: three boards, two straps and a ring."""
    made = [box((.163, .028, .474), ((i - 1) * .1665, 0, .244), OAK, r=.004) for i in range(3)]
    for x in (-.17, .17):
        made.append(cut_out([(-.022, 0), (.022, 0), (.017, .36), (.034, .385), (0, .43), (-.034, .385), (-.017, .36)], .006, IRON, (x, .031, .004), (90, 0, 0), r=.0015))
        made.append(lathe([(0, -.014), (.0095, -.014), (.0095, .014), (0, .014)], IRON, (x, .014, -.005), (0, 0, 90), 10))
        made += [bolt(x, .034, z, .008, STEEL, (0, 0, 0)) for z in (.06, .18, .30, .385)]
    made += [box((.46, .012, .05), (0, -.014, z), OAK, r=.002) for z in (.09, .39)]
    made += [lathe([(0, 0), (.042, 0), (.046, .004), (.038, .006), (0, .004)], IRON, (0, .028, .40), sides=24)]
    made.append(tube([(.034 * math.cos(math.tau * i / 20), .040, .372 + .034 * math.sin(math.tau * i / 20)) for i in range(21)], .0058, IRON, sides=8))
    made.append(tube([(-.012, .032, .406), (-.011, .048, .406), (.011, .048, .406), (.012, .032, .406)], .005, IRON, sides=8, smooth=4))
    return made


def petal_bowl():
    """A turned wooden bowl, heaped with rose petals."""
    made = [lathe([(0, .006), (.055, .006), (.06, 0), (.075, 0), (.078, .01), (.118, .032), (.146, .07), (.156, .098), (.153, .106), (.143, .104), (.134, .075), (.108, .045), (.06, .026), (0, .022)], "#7a5232 r0.45", sides=40)]
    made += [lathe([(r - .0008, y - .002), (r + .0012, y), (r - .0004, y + .002)], "#5d3c24 r0.5", sides=40) for r, y in ((.131, .05), (.149, .085))]
    rng = random.Random(9)
    tones = ["#a3182a r0.8", "#8a1022 r0.8", "#bb2a35 r0.8"]

    def petal(x, y, z, k):
        turn, tip, size = rng.uniform(0, math.tau), rng.uniform(-.45, .45), rng.uniform(.018, .027)
        dots = []
        for v in range(4):
            for u in range(4):
                a, b = u / 3 - .5, v / 3
                wide = size * 1.5 * math.sin(math.pi * (.15 + .75 * b))
                px, pz, py = a * wide, (b - .5) * size * 1.6, size * (.5 * a * a * 2 + .25 * (b - .5) ** 2 * 2) + (b - .5) * size * tip
                dots.append((x + px * math.cos(turn) + pz * math.sin(turn), y + py, z - px * math.sin(turn) + pz * math.cos(turn)))
        faces = [(v * 4 + u, v * 4 + u + 4, v * 4 + u + 5, v * 4 + u + 1) for v in range(3) for u in range(3)]
        return mesh_thing(dots + dots, faces + [tuple(16 + i for i in reversed(f)) for f in faces], tones[k % 3], True)

    for i in range(120):
        r, a = .125 * math.sqrt(rng.random()), rng.uniform(0, math.tau)
        made.append(petal(r * math.cos(a), .045 + .062 * (1 - (r / .13) ** 2) * rng.uniform(.3, 1), r * math.sin(a), i))
    made += [petal(x, .001, z, i) for i, (x, z) in enumerate(((.19, .04), (.21, -.07), (-.18, .09), (.06, .2), (-.09, -.19), (.25, .11)))]
    return made


def stave(a, b, wide, deep, z, finish=NEWOAK):
    """A timber from a to b in the plane at z."""
    dx, dy = b[0] - a[0], b[1] - a[1]
    long = math.hypot(dx, dy)
    nx, ny = -dy / long * wide / 2, dx / long * wide / 2
    return cut_out([(a[0] + nx, a[1] + ny), (a[0] - nx, a[1] - ny), (b[0] - nx, b[1] - ny), (b[0] + nx, b[1] + ny)], deep, finish, (0, 0, z), r=.004)


def peg_(x, y, z, deep):
    return [lathe([(0, 0), (.014, 0), (.011, .008), (0, .009)], DARK_WOOD, (x, y, z + side * deep / 2), (side * 90, 0, 0), 8) for side in (-1, 1)]


def centering():
    """The frame an arch is built on: two ribs of jointed felloes, tied, propped and boarded over."""
    half, rise, foot = 1.1, 1.7, .14
    c = (rise * rise - half * half) / (2 * half)
    r, last = half + c, math.atan2(rise, c)
    at = lambda sx, a, rr: (sx * (rr * math.cos(a) - c), foot + rr * math.sin(a))
    made = []
    for z in (0, .42):
        for sx in (-1, 1):
            for i in range(3):
                a0, a1 = last * i / 3 + (.006 if i else 0), last * (i + 1) / 3 - .006
                outer = [at(sx, a0 + (a1 - a0) * k / 6, r) for k in range(7)]
                inner = [at(sx, a1 - (a1 - a0) * k / 6, r - .16) for k in range(7)]
                if sx < 0:
                    outer, inner = outer[::-1], inner[::-1]
                made.append(cut_out(outer + inner, .055, NEWOAK, (0, 0, z), r=.004))
                if i:
                    x, y = at(sx, last * i / 3, r - .08)
                    made.append(stave(at(sx, last * i / 3 - .09, r - .08), at(sx, last * i / 3 + .09, r - .08), .07, .085, z, OAK))
                    made += peg_(x, y, z, .085)
        apex = math.sqrt((r - .08) ** 2 - c * c) + foot
        made += [stave((-half, foot / 2), (half, foot / 2), foot, .075, z, OAK), stave((0, foot - .02), (0, apex), .11, .065, z)]
        for sx in (-1, 1):
            end = at(sx, last * .56, r - .09)
            made.append(stave((sx * .05, .34), end, .08, .048, z))
            low = at(sx, last * .2, r - .09)
            mid = ((sx * .05 + end[0]) / 2, (.34 + end[1]) / 2)
            made.append(stave(mid, low, .065, .04, z))
            made += peg_(sx * .025, .38, z, .065) + peg_(sx * (half - .14), foot / 2, z, .075)
            made += [stave((sx * (half - .06), -.0), (sx * (half - .3), 0), .001, .1, z, OAK)]
        made += peg_(0, foot / 2, z, .075) + peg_(0, apex - .12, z, .065)
    for sx in (-1, 1):
        for i in range(12):
            a = last * (i + .5) / 12
            x, y = at(sx, a, r + .013)
            made.append(box((.022, .125, .54), (0, 0, 0), NEWOAK, r=.004))
            made[-1].matrix_world = Matrix.Translation(game(x, y, .21)) @ turned(0, 0, sx * math.degrees(a)) @ Matrix.Translation(game(0, -.0625, 0))
    made += [box((.08, .07, .5), (x, .0, .21), OAK, r=.005) for x in (-.8, 0, .8)]
    bpy.context.view_layer.update()
    return made


def shaving_horse():
    """A shaving horse with its ramp and swinging head, a drawknife, split shingles, shavings and pegs."""
    rng = random.Random(21)
    made = [cut_out([(-.74, -.10), (-.66, -.14), (.64, -.12), (.72, -.07), (.72, .07), (.64, .12), (-.66, .14), (-.74, .10)], .075, NEWOAK, (0, .4525, 0), (90, 0, 0), r=.012)]
    for x in (-.62, .62):
        for z in (-.09, .09):
            made.append(tube([(x * 1.13, .0, z * 2.1), (x * 1.0, .43, z)], .028, OAK, sides=8))
            made.append(lathe([(0, 0), (.021, 0), (.019, .008), (0, .01)], DARK_WOOD, (x, .49, z), sides=8))
    made += [stave((-.06, .505), (.56, .675), .036, .17, 0), box((.09, .12, .15), (.34, .485, 0), OAK, r=.008), box((.11, .03, .18), (.0, .482, 0), OAK, r=.005)]
    for z in (-.108, .108):
        made.append(cut_out([(.50, .10), (.555, .10), (.525, .76), (.47, .76)], .026, OAK, (0, 0, z), r=.006))
    made += [box((.11, .085, .30), (.497, .692, 0), NEWOAK, r=.022), box((.075, .05, .42), (.53, .12, 0), OAK, r=.016)]
    made += [lathe([(0, -.15), (.016, -.15), (.016, .15), (0, .15)], DARK_WOOD, (.517, .34, 0), (90, 0, 0), 10)]
    # The drawknife, across the ramp.
    made += [cut_out([(-.02, -.17), (.012, -.165), (.02, 0), (.012, .165), (-.02, .17)], .007, STEEL, (.19, .60, 0), (90, 0, 0), r=.0015)]
    for z in (-.17, .17):
        made += [tube([(.19, .601, z), (.12, .59, z * 1.12)], .006, IRON, sides=6), lathe([(0, 0), (.015, .006), (.019, .045), (.014, .085), (0, .09)], BOX_WOOD, (.125, .591, z * 1.11), (0, 0, 98), 12)]
    # A shingle being shaved, held by the head, and the finished ones stacked.
    made.append(stave((.10, .565), (.49, .67), .012, .11, 0, BOX_WOOD))
    for i in range(16):
        row, k = divmod(i, 4)
        x, z, y = .12 + .011 * rng.uniform(-1, 1), .31 + k * .085 + rng.uniform(-.006, .006), row * .019
        thick = [(-.17, 0), (.17, 0), (.17, .005), (-.17, .017)]
        made.append(cut_out(thick, .078, [BOX_WOOD, "#a67c48 r0.7", "#c09a66 r0.7"][rng.randrange(3)], (x, y + .001, z), (0, rng.uniform(-5, 5), 0), r=.0015))
    for i in range(34):
        x, z = rng.uniform(-.35, .5), rng.choice([1, -1]) * rng.uniform(.12, .42)
        if x > -.05 and z > .24:
            x -= .55
        turn, radius, wide = rng.uniform(0, math.tau), rng.uniform(.018, .034), rng.uniform(.018, .032)
        dots = []
        for s in range(17):
            a = s / 16 * math.tau * rng.uniform(1.25, 1.35)
            rr = radius * (1 - .35 * s / 16)
            for e in (-.5, .5):
                px, py, pz = math.cos(a) * rr, radius + math.sin(a) * rr, e * wide + s * .0011
                dots.append((x + px * math.cos(turn) + pz * math.sin(turn), py, z - px * math.sin(turn) + pz * math.cos(turn)))
        faces = [(2 * s, 2 * s + 1, 2 * s + 3, 2 * s + 2) for s in range(16)]
        made.append(mesh_thing(dots + dots, faces + [tuple(34 + q for q in reversed(f)) for f in faces], ["#d8bd8c r0.85", "#c9a96f r0.85"][i % 2], True))
    for i in range(14):
        x, z = -.45 + rng.uniform(-.1, .1), .3 + rng.uniform(-.09, .09)
        a = rng.uniform(-.4, .4)
        made.append(lathe([(0, 0), (.006, .012), (.0105, .03), (.012, .17), (.008, .18), (0, .18)], BOX_WOOD, (x, .012, z), (90, math.degrees(a), 0), 8, 25))
    return made


def speaking_tube():
    """The belfry's end of the speaking tube: a molded board with a brass name plate, the pipe and its mouthpiece."""
    board = [(-.15, -.27), (.15, -.27), (.15, .22), (.11, .27), (-.11, .27), (-.15, .22)]
    made = [cut_out(board, .022, OAK, (0, 1.46, .011), r=.008), cut_out(rounded(.262, .07, .006), .006, BRASS, (0, 1.62, .025), r=.002)]
    made += [bolt(sx * .12, 1.62 + sy * .023, .027, .005, DARK_WOOD) for sx in (-1, 1) for sy in (-1, 1)]
    path = [(0, 0, .044), (0, 1.27, .044), (0, 1.345, .05), (0, 1.39, .07), (0, 1.4, .094)]
    made.append(tube(path, .017, BRASS, sides=16))
    made += [lathe([(.017, 0), (.022, .003), (.022, .022), (.017, .026)], COPPER, (0, y, .044), sides=20) for y in (.45, .98, 1.235)]
    made.append(lathe([(.017, 0), (.042, 0), (.042, .006), (.026, .012), (.02, .03), (.017, .03)], BRASS, (0, 0, .044), sides=24))
    for y in (.3, .8, 1.16):
        made.append(tube([(-.036, y, .024 if y > 1 else .004), (-.022, y, .03), (-.015, y, .058), (0, y, .065), (.015, y, .058), (.022, y, .03), (.036, y, .024 if y > 1 else .004)], .0048, IRON, sides=6))
        made += [bolt(sx * .036, y, .024 if y > 1 else .004, .006, IRON) for sx in (-1, 1)]
    made.append(lathe([(.017, 0), (.02, .012), (.028, .028), (.046, .05), (.055, .058), (.054, .065), (.047, .064), (.03, .045), (.016, .024), (.012, .012), (0, .01)], BRASS, (0, 1.398, .09), (82, 0, 0), 32))
    # The whistle that stops it, hung on its chain.
    made += [lathe([(0, 0), (.012, 0), (.016, .008), (.019, .04), (.026, .046), (.024, .054), (0, .056)], "#8a6642 r0.45", (.1, 1.25, .045), sides=18)]
    chain = [(.03, 1.385, .08), (.06, 1.33, .07), (.085, 1.29, .055), (.1, 1.306, .045)]
    for a, b in zip(chain, chain[1:]):
        for k in range(5):
            p = [a[i] + (b[i] - a[i]) * (k + .5) / 5 for i in range(3)]
            made.append(tube([(p[0] + .0045 * math.cos(t) * (k % 2), p[1] + .007 * math.sin(t), p[2] + .0045 * math.cos(t) * (1 - k % 2)) for t in [math.tau * i / 8 for i in range(9)]], .0012, BRASS, sides=4))
    return made


def templates():
    """Boards sawn to the curve of the ribs, and the masons' great square, leaning on a wall."""
    made = []
    def bow(x, radius, sweep, wide, z, tone):
        n = 14
        outer = [(radius * math.sin(sweep * (i / n - .5)), radius * math.cos(sweep * (i / n - .5))) for i in range(n + 1)]
        inner = [((radius - wide) * math.sin(sweep * (i / n - .5)), (radius - wide) * math.cos(sweep * (i / n - .5))) for i in range(n, -1, -1)]
        low = min(p[1] for p in inner)
        holes = [circle(.014, 0, radius - wide / 2 - low, 10)]
        parts = [cut_out([(a, b - low) for a, b in outer + inner], .022, tone, (x, .0, z), (-5, 0, 0), r=.004, holes=holes)]
        for a in (-.22, .22):
            p, q = radius - .025, radius - wide + .025
            parts.append(stave((x + p * math.sin(sweep * a), p * math.cos(sweep * a) - low), (x + q * math.sin(sweep * a), q * math.cos(sweep * a) - low), .014, .004, z + .013, "#2a2622 r1"))
        return parts
    made += bow(-1.0, .95, 2.0, .2, .06, NEWOAK) + bow(.2, 1.3, 1.5, .16, .09, BOX_WOOD) + bow(1.42, .8, 2.1, .18, .12, OAK)
    for a, b in (((.5, .03), (1.14, .03)), ((.53, .03), (.82, 1.2)), ((1.11, .03), (.82, 1.2)), ((.66, .55), (.98, .55))):
        made.append(stave(a, b, .06, .022, .17, OAK))
    return made + peg_(.53, .05, .17, .022) + peg_(1.11, .05, .17, .022) + peg_(.82, 1.17, .17, .022)


def coil():
    """A rope laid down in a coil, with its end trailing."""
    rng = random.Random(4)
    path = []
    for i in range(16 * 9 + 1):
        t = i / 16
        a, r = math.tau * t, .19 - .006 * (t % 3) - .012 * int(t // 3) + rng.uniform(-.003, .003)
        path.append((r * math.cos(a), .017 + .0085 * t * .45 + .012 * int(t // 3), r * math.sin(a)))
    path += [(.19, .06, .06), (.24, .03, .12), (.3, .017, .14), (.4, .017, .1)]
    made = [tube(path, .0155, "#8f7a55 r0.95", sides=8)]
    made.append(lathe([(0, 0), (.019, 0), (.019, .035), (0, .036)], "#4a3a28 r0.95", (.4, .017, .1), (0, -0, -90), 10))
    return made


NODES = {
    "tools": lambda: {"board_metal": board_metal(), "board_wood": board_wood(), "trays": trays(), "jack": jack(), "meter": meter(), "keys": keys(), "knife_tray": knife_tray(), "tuning_knife": tuning_knife(), "cramp": cramp(), "mandrels": mandrels(), "planing_plane": planing_plane(),
        "hood": hood(), "furnace": furnace(), "ladle": ladle(), "ingot": ingot(), "trough": trough(), "drawings": drawings(), "rag": rag(), "sconce": sconce(), "lip": loose_lip()},
    "lodge": lambda: {"mallet": mallet(), "point": mason_chisel(0), "flat": mason_chisel(1), "rasp": mason_chisel(2), "claw": mason_chisel(3), "step": beaten_box(), "jars": jars(),
        "boss_half": boss_half(), "chip": chip(), "spalls": spalls(1.7, 1.2, 11), "spalls_b": spalls(1.5, 1.0, 12), "block": banker_block(), "sacking": sacking(), "hatch": hatch(), "lid": lid(), "petal_bowl": petal_bowl(),
        "centering": centering(), "shaving_horse": shaving_horse(), "speaking_tube": speaking_tube(), "templates": templates(), "coil": coil()},
    "pipes": pipe_nodes,
}

if __name__ == "__main__":
    wanted = [w for w in sys.argv[1:] if not w.startswith("-")] or list(NODES)
    pick = [w[7:].split(",") for w in sys.argv if w.startswith("--look=")]
    for file in wanted:
        start()
        nodes = NODES[file]()
        for name, things in nodes.items():
            if name not in ("furnace", "lip", "chip", "spalls", "spalls_b", "block", "petal_bowl") and file != "pipes":
                shade(things, .05, .5, 14)
        made = {o.name: o for o in export(f"art/models/cathedral_workshop/{file}.glb", nodes, lods=True)}
        if any(w.startswith("--look") for w in sys.argv):
            for name, one in made.items():
                if pick and name not in pick[0]:
                    continue
                for other in made.values():
                    other.hide_render = other is not one
                low, high = [Vector([f(c[i] for c in one.bound_box) for i in range(3)]) for f in (min, max)]
                mid, size = (low + high) / 2, max(high - low)
                look(f"/tmp/shots_workshop/m/{file}_{name}.png", (mid.x + size * .55, mid.z + size * .45, -mid.y + size * 1.25), (mid.x, mid.z, -mid.y), (560, 440))
