#!/usr/bin/env python3
"""Sculpts the furniture and equipment of the secret lab's canteen, interview room and observation room.

  ~/.cache/skyrise-tools/blender/bin/python tools/secret_lab/talks_models.py           Writes art/models/lab_talks/
  ~/.cache/skyrise-tools/blender/bin/python tools/secret_lab/talks_models.py --look OUT.jpg fridge urn   Draws those

What moves is a model of its own, around the point it turns on. The props in tools/floors/lab_talks.py place what
stands still, and the scripts game/props/secret_lab/talks_*.gd the rest.
"""
import sys

from room_kit import *
from life_models import run

FRIDGE = E + "#e6e0cd"
CREAM, BUFF = E + "#dcd3ba", E + "#c9b78f"
OLIVE = LEATHER + "#6c7058"
RED = E + "#8f3a2c"
CASE = E + "#7d8a7c"
DOOR_AT = (-.37, .56, .27)  # Where the refrigerator's door hangs.


# --- The canteen's machines

def fridge():
    """The refrigerator without its door: a round-topped case, a white liner, wire shelves and a grille below."""
    out = [cut_out(rounded(.74, 1.52, .06, 0, .86, steps=4), .58, FRIDGE, at=(0, 0, -.03), r=.012, holes=[rounded(.64, .94, .03, 0, 1.03, steps=3)[::-1]])]
    out += [slab(.68, .98, .012, 0, .54, -.315, E + "#eef0ea", .003), slab(.64, .1, .5, 0, 0, -.03, DARK, .004)]
    out += [swell(.73, .4, .05, 0, .125, .275, FRIDGE, .02, (0, 0, .006), 2), slab(.7, .012, .006, 0, .505, .303, CHROME, .002)]
    for i in range(6):
        out.append(slab(.4, .009, .006, 0, .18 + i * .022, .3045, SHADOW, .001))
    out += [lathe([(.022, 0), (.026, .004), (.02, .018), (.012, .03), (.012, .06)], RUBBER, at=(x, 0, z), sides=10) for x in (-.3, .3) for z in (-.26, .24)]
    for y in (.56, .77, 1.05, 1.3):  # Shelves of wire.
        wire = "#c9d2d0 r0.35 m0.5"
        out += [tube([(-.315, y, .2), (.315, y, .2)], .004, wire, sides=5), tube([(-.315, y, -.29), (.315, y, -.29)], .004, wire, sides=5)]
        out += [tube([(x, y + .003, -.3), (x, y + .003, .2)], .0022, wire, sides=4, caps=False) for x in [-.3 + i * .05 for i in range(13)]]
    for y in (.72, .94, 1.42):  # Two hinge pins and the catch.
        out.append(slab(.01, .04, .03, -.316, y, .2, STEEL, .003))
    return finish(out, .15, .4)


def fridge_door():
    """Its door, from the hinge: x 0 to 0.74, y 0 to 1.03, z 0 to 0.07, with a long handle."""
    out = [swell(.738, 1.028, .064, .37, .001, .038, FRIDGE, .028, (0, 0, .012), 4), slab(.7, .99, .008, .37, .02, .002, RUBBER, .003)]
    out += [slab(.6, .9, .02, .37, .065, -.008, E + "#eef0ea", .008, 2)]
    for y in (.16, .5):  # Racks inside it.
        out += [slab(.54, .012, .07, .37, y, -.05, E + "#eef0ea", .003), tube([(.1, y + .07, -.02), (.1, y + .07, -.082), (.64, y + .07, -.082), (.64, y + .07, -.02)], .004, CHROME, sides=5)]
    out += [lathe([(0, 0), (.01, 0), (.01, .09), (0, .09)], CHROME, at=(.003, y, .058), sides=8) for y in (.1, .84)]
    bar = [(.665, .46, .074), (.665, .475, .112), (.665, .52, .122), (.665, .68, .122), (.665, .725, .112), (.665, .74, .074)]
    grip = tube(bar, .011, CHROME, sides=8, smooth=2)
    out += [grip, slab(.038, .05, .012, .665, .437, .073, CHROME, .005), slab(.038, .05, .012, .665, .713, .073, CHROME, .005), slab(.17, .034, .006, .17, .883, .075, CHROME, .0025)]
    return finish(out, .06, .4)


def counter():
    """Sgt. Dell's counter: 3.9 m of pressed steel, a sink let into its top at x 1.51 and rails to slide a tray on."""
    out = casework(3.9, .6, .9, 9, True, top=STEEL, body=CREAM, front=BUFF, hole=(1.51, 0, .34, .28), low=.1)
    for z in (.385, .425, .465):
        out.append(rod((-1.9, .82, z), (1.9, .82, z), .0095, CHROME, 8))
    for i in range(6):
        x = -1.85 + i * .74
        out += [cut_out([(-.06, .0), (.13, .1), (.13, .112), (-.06, .112)], .012, CHROME, at=(x, .7, .355), turn=(0, -90, 0), r=.002)]
    out += [slab(3.94, .1, .02, 0, .9, -.323, STEEL, .006, 2)]
    return finish(out, .12, .5)


def splash():
    """The tiles behind it, with a round-edged cap. They stand on the counter."""
    return finish([slab(3.92, .42, .01, 0, .0, 0, "jazz_kitchen_tile_cream", .002), slab(3.94, .016, .018, 0, .42, .003, ALUMINUM, .005, 2)], .1)


def shelf():
    """A steel shelf on three brackets, with a lip, and Dell's tins at one end. The board's underside is the origin."""
    out = [slab(2.2, .022, .26, 0, .008, 0, STEEL, .004), slab(2.2, .032, .01, 0, .006, .128, STEEL, .003), slab(2.2, .05, .01, 0, .008, -.128, STEEL, .003)]
    for x in (-.95, 0, .95):
        out += [cut_out([(-.13, .006), (.11, .006), (.11, -.006), (-.11, -.17), (-.13, -.17)], .01, STEEL, at=(x, 0, 0), turn=(0, -90, 0), r=.002, holes=[[(-.112, -.014), (-.112, -.12), (.03, -.014)][::-1]])]
    x = .18
    for i, (c, r, h) in enumerate((("#8c3a2c", .05, .13), ("#c09a48", .045, .11), ("#4d6a58", .06, .16), ("#b9ae90", .05, .12), ("#7a4a3a", .04, .1), ("#3f5468", .055, .15), ("#8a8f58", .045, .12), ("#a05a34", .05, .13))):
        x += r
        z = (-.012, .01, -.02)[i % 3]
        out += [lathe([(0, 0), (r * .97, 0), (r, .003), (r, h * .86), (r * .97, h * .87), (r * .97, h * .88), (r * 1.02, h * .885), (r * 1.02, h * .97), (r * .98, h), (r * .5, h * 1.005), (0, h * 1.005)], c + " r0.35", at=(x, .03, z), sides=16), wrap(x, .03 + h * .25, z, r + .0008, h * .36, "#e9e2cd r0.95")]
        out.append(lathe([(0, 0), (.007, 0), (.006, .008), (.011, .013), (0, .018)], CHROME, at=(x, .03 + h, z), sides=8))
        x += r + .014
    return finish(out, .08)


def urn():
    """The coffee urn. Its tap is at y 0.12, z 0.2, and the glass gauge at x 0.108."""
    body = "#c4c7c6 r0.2 m0.75"
    out = [lathe([(0, .05), (.12, .05), (.135, .054), (.146, .07), (.15, .1), (.15, .4), (.146, .414), (.15, .418), (.15, .428), (.142, .436), (.13, .455), (.09, .478), (.05, .489), (.02, .492), (.014, .5), (.014, .508), (0, .51)], body, sides=24)]
    out += [lathe([(.1505, q), (.1555, q + .004), (.1555, q + .012), (.1505, q + .016)], CHROME, sides=24) for q in (.118, .372)]
    out.append(lathe([(0, 0), (.012, 0), (.014, .008), (.026, .014), (.028, .024), (.018, .032), (0, .034)], BAKELITE, at=(0, .507, 0), sides=12))
    out += [facing([(.024, 0), (.024, .006), (.014, .008), (.013, .05)], 0, .12, .148, CHROME, 12), lathe([(.009, 0), (.011, .002), (.011, .022), (.017, .026), (.017, .05), (.011, .056), (0, .057)], CHROME, at=(0, .088, .2), sides=12), tube([(0, .12, .19), (0, .12, .2)], .012, CHROME, sides=8)]
    out += [facing([(.012, 0), (.012, .012), (.008, .016), (0, .017)], .108, y, .1, CHROME, 10) for y in (.13, .35)]
    out.append(tube([(.108, .128, .13), (.108, .352, .13)], .0075, "glass", sides=8, caps=False))
    out += [lathe([(0, 0), (.012, 0), (.012, .012), (0, .012)], CHROME, at=(.108, y, .13), sides=8) for y in (.122, .346)]
    for k in (-1, 1):  # Two handles to carry it by.
        out += [tube([(k * .146, .3, 0), (k * .176, .3, 0), (k * .182, .31, 0), (k * .182, .35, 0), (k * .176, .36, 0), (k * .146, .36, 0)], .006, CHROME, sides=6), tube([(k * .182, .308, 0), (k * .182, .352, 0)], .011, BAKELITE, sides=8)]
    for i in range(4):
        a = math.tau * (i + .5) / 4
        out.append(tube([(math.sin(a) * .105, .062, math.cos(a) * .105), (math.sin(a) * .122, .03, math.cos(a) * .122), (math.sin(a) * .13, 0, math.cos(a) * .13)], .011, BAKELITE, sides=7))
    # The drip tray, with a grid.
    out += [slab(.24, .006, .13, 0, 0, .21, STEEL, .002), *[slab(.24 if a else .005, .012, .005 if a else .13, x, 0, z, STEEL, .001) for a, x, z in ((1, 0, .1475), (1, 0, .2725), (0, -.1175, .21), (0, .1175, .21))], *[slab(.005, .004, .125, x, .008, .21, STEEL, .001) for x in [-.09 + i * .03 for i in range(7)]]]
    return finish(out, .05)


def kettle():
    """The soup kettle: a black well in a steel collar, with soup in it, a lamp, a dial and two cans beside it."""
    black = E + "#1e1f21"
    out = [lathe([(0, .008), (.15, .008), (.158, .012), (.162, .03), (.17, .05), (.172, .16), (.168, .196), (.158, .208), (.156, .212)], black, sides=24), lathe([(.155, .206), (.168, .21), (.169, .215), (.16, .219), (.134, .219), (.13, .214), (.128, .15), (0, .15)], CHROME, sides=24)]
    soup = lathe([(.1285, .1845), (.09, .186), (.05, .1855), (0, .186)], "#b8401e r0.2", sides=24)
    out.append(soup)
    for x, z, r in ((.05, .06, .012), (-.04, .02, .009), (-.07, -.05, .012), (.02, -.07, .01), (.09, -.01, .008)):
        out.append(lathe([(r, 0), (r * .6, .002), (0, .0025)], "#c9622e r0.2", at=(x, .1855, z), sides=7))
    out += [lathe([(0, 0), (.012, 0), (.012, .01), (0, .01)], RUBBER, at=(math.cos(a) * .12, 0, math.sin(a) * .12), sides=8) for a in (.8, 2.4, 3.9, 5.5)]
    out += [facing([(.02, 0), (.02, .003), (.013, .005), (.012, .018), (0, .02)], 0, .052, .167, BAKELITE, 12)]
    for x, z, paint in ((.24, 0, "#c9c4b4"), (.3, -.08, "#a5382a")):
        out += [lathe([(0, .002), (.034, .002), (.0375, 0), (.0375, .004), (.036, .006), (.036, .104), (.0375, .106), (.0375, .11), (.034, .11), (.034, .107), (0, .107)], STEEL, at=(x, 0, z), sides=16), lathe([(.0363, .008), (.0368, .009), (.0368, .101), (.0363, .102)], paint + " r0.5", at=(x, 0, z), sides=16)]
    return finish(out, .06)


def kettle_lid():
    """From its hinge, 0.13 behind the middle."""
    out = [lathe([(.156, -.002), (.16, 0), (.16, .006), (.15, .012), (.1, .032), (.05, .041), (0, .043)], "#c4c7c6 r0.25 m0.8", at=(0, 0, .13), sides=24), lathe([(.008, .038), (.008, .05), (.018, .056), (.02, .064), (.012, .07), (0, .071)], BAKELITE, at=(0, 0, .13), sides=12)]
    out.append(rod((-.03, .0, -.03), (.03, .0, -.03), .007, CHROME, 8))
    return finish(out, .05)


def ladle():
    out = [tube([(0, -.02, 0), (.05, .14, 0), (.075, .2, 0), (.09, .206, 0), (.1, .195, 0)], .004, CHROME, sides=6)]
    out.append(lathe([(0, -.05), (.02, -.046), (.033, -.034), (.037, -.015), (.035, -.015), (.031, -.032), (.018, -.043), (0, -.046)], CHROME, at=(-.012, 0, 0), sides=14))
    return finish(out, .04, .4)


def griddle():
    """A gas griddle: its black plate is at y 0.116, with a guard round three sides, a grease gutter and a turner on it."""
    out = [slab(.5, .092, .44, 0, .014, 0, STEEL, .008, 2), slab(.47, .012, .39, 0, .104, -.012, "#202021 r0.35 m0.4", .004)]
    out += [slab(.46, .07, .008, 0, .1, -.21, STEEL, .003), *[cut_out([(-.2, 0), (.17, 0), (.17, .012), (.05, .066), (-.2, .066)], .008, STEEL, at=(k * .239, .1, -.012), turn=(0, -90, 0), r=.002) for k in (-1, 1)]]
    out += [slab(.44, .008, .03, 0, .1015, .2, SHADOW, .002), tube([(-.21, .04, .215), (-.21, .04, .25), (.21, .04, .25), (.21, .04, .215)], .006, CHROME, sides=6)]
    for x in (-.15, .15):
        out += [facing([(.026, 0), (.026, .002), (0, .0025)], x, .064, .22, CHROME, 16), facing([(.02, 0), (.02, .006), (.017, .008), (.016, .02), (0, .022)], x, .064, .222, BAKELITE, 12), plain(.002, .013, .001, x, .066, .2442, PAPER)]
    out += [lathe([(.012, 0), (.016, .002), (.013, .016), (0, .016)], RUBBER, at=(x, 0, z), sides=8) for x in (-.21, .21) for z in (-.18, .18)]
    blade = cut_out([(-.038, -.045), (.038, -.045), (.034, .045), (-.034, .045)], .002, CHROME, at=(.17, .118, -.06), turn=(-90, 0, 0))
    out += [blade, tube([(.17, .119, -.02), (.17, .137, .02), (.17, .14, .05)], .004, CHROME, sides=6), tube([(.17, .14, .045), (.17, .14, .15)], .008, WOOD, sides=8)]
    return finish(out, .06)


def toaster():
    """A two-slice toaster, 0.28 wide, with round shoulders and bakelite ends, and a loaf in waxed paper beside it."""
    shell = "#cfd2d1 r0.15 m0.8"
    side = [(-.076, 0), (.076, 0), (.078, .06), (.074, .115), (.062, .146), (.044, .16), (.043, .161), (.017, .161), (.017, .12), (-.017, .12), (-.017, .161), (-.043, .161), (-.044, .16), (-.062, .146), (-.074, .115), (-.078, .06)]
    side = [(-.076, 0), (.076, 0), (.079, .05), (.076, .11), (.066, .143), (.05, .16), (.0435, .1625), (.0435, .1), (.0165, .1), (.0165, .1645), (-.0165, .1645), (-.0165, .1), (-.0435, .1), (-.0435, .1625), (-.05, .16), (-.066, .143), (-.076, .11), (-.079, .05)]
    out = [cut_out(side, .15, shell, at=(-.01, .021, 0), turn=(0, 90, 0), r=.002)]
    whole = [(-.076, 0), (.076, 0), (.079, .05), (.076, .11), (.066, .143), (.05, .16), (.02, .165), (-.02, .165), (-.05, .16), (-.066, .143), (-.076, .11), (-.079, .05)]
    for x, w in ((-.107, .046), (.1015, .076)):
        out.append(cut_out(whole, w, shell, at=(x, .021, 0), turn=(0, 90, 0), r=.006))
    out += [slab(.284, .022, .164, 0, .004, 0, BAKELITE, .007, 2), plain(.004, .095, .011, .1385, .05, 0, SHADOW)]
    out += [cut_out(whole, .008, BAKELITE, at=(-.134, .019, 0), turn=(0, 90, 0), r=.003), facing([(.031, 0), (.031, .002), (.027, .003), (0, .0035)], 0, .1, .077, "#e8e2cf r0.35", 18)]
    out += [facing([(.0008, 0), (.0008, .004)], 0, .1, .08, SHADOW, 6)]
    for i in range(7):
        a = math.radians(-110 + i * 36)
        out.append(plain(.0015, .005, .0006, math.sin(a) * .024, .1 + math.cos(a) * .024 - .0025, .0805, SHADOW))
    # The loaf, its wrapper twisted shut at the back.
    loaf = pad((.118, .115, .2), (-.26, .001, -.02), "#e9e2cc r0.35", .008, .03, cells=2, most=400)
    out += [loaf, slab(.123, .034, .17, -.26, .04, -.02, "#9c3026 r0.35", .003), tube([(-.26, .06, -.115), (-.255, .062, -.135), (-.262, .064, -.155)], .014, "#e9e2cc r0.35", sides=6)]
    return finish(out, .05)


def radio():
    """The shelf radio: a molded brown case with a cloth front. The dial and knobs come from its script."""
    brown = "#6b3f2a r0.2"
    out = [swell(.38, .222, .16, 0, .008, -.002, brown, .034, (.003, .004, .003), 3), slab(.35, .108, .008, 0, .112, .078, "#8a6f44 r0.35", .004), plain(.334, .092, .004, 0, .12, .082, CLOTH + "#a98f60")]
    out += [slab(.334, .0035, .005, 0, .131 + i * .0135, .0855, "#8a6f44 r0.35", .001) for i in range(6)]
    out += [slab(.35, .003, .006, 0, .1055, .0835, BRASS, .001), *[lathe([(0, 0), (.011, 0), (.01, .01), (0, .01)], RUBBER, at=(x, 0, z), sides=8) for x in (-.14, .14) for z in (-.05, .05)], slab(.3, .14, .012, 0, .03, -.084, "#3a2a1c r0.95", .003)]
    return finish(out, .05)


# --- Pie

def sector(r0, r1, high, finish, na=6, nr=6, wide=math.tau / 8 - .02):
    """The top of a slice whose tip is the origin and which points to -Z, `high(r, part)` tall."""
    dots, faces = [], []
    for i in range(nr + 1):
        r = r0 + (r1 - r0) * i / nr
        for j in range(na + 1):
            a = (j / na - .5) * wide
            dots.append(tuple(game(math.sin(a) * r, high(r, j / na), -math.cos(a) * r)))
    for i in range(nr):
        for j in range(na):
            k = i * (na + 1) + j
            faces.append((k, k + na + 1, k + na + 2, k + 1))
    mesh = bpy.data.meshes.new("sector")
    mesh.from_pydata(dots, [], faces)
    thing = kit._add("sector", mesh, finish)
    if sum(f.normal.z for f in thing.data.polygons) < 0:
        thing.data.flip_normals()
    return sharpen(thing, 60) or thing


def cut(side, r0, r1, low, high, finish, nr=6, wide=math.tau / 8 - .02):
    """What a knife shows between two heights, on one side of a slice."""
    a = side * wide / 2
    dots, faces = [], []
    for i in range(nr + 1):
        r = r0 + (r1 - r0) * i / nr
        for y in (low(r), high(r)):
            dots.append(tuple(game(math.sin(a) * r, y, -math.cos(a) * r)))
    faces = [(i * 2, i * 2 + 2, i * 2 + 3, i * 2 + 1) for i in range(nr)]
    mesh = bpy.data.meshes.new("cut")
    mesh.from_pydata(dots, [], faces)
    thing = kit._add("cut", mesh, finish)
    if thing.data.polygons[0].normal.x * side < 0:
        thing.data.flip_normals()
    return thing


BAKED, PALE = "#c98a45 r0.75", "#dcb06c r0.75"


def slice_(kind):
    """An eighth of a pie, its tip at the origin, pointing to -Z."""
    fill, wet = {"cherry": ("#8e1420", True), "apple": ("#b57a30", True), "lemon": ("#e6b52c", True)}[kind]
    fill += " r0.2"
    full = .104
    grain = lambda r, a, k=60: noise.noise(Vector((r * k * 1.7, a * 5, 3)))
    level = {"cherry": lambda r, a=.5: .025 + .0028 * grain(r, a, 80), "apple": lambda r, a=.5: .027 + .006 * (1 - r / full), "lemon": lambda r, a=.5: .021}[kind]
    foot = lambda r: .0045
    out = []
    for side in (-1, 1):
        out += [cut(side, 0, .112, lambda r: .001, foot, PALE, 3), cut(side, .002, full, foot, lambda r, s=side: level(r, 0 if s < 0 else 1), fill), cut(side, full - .002, .118, lambda r: .001 + (r - full) * .8, lambda r: .034, PALE, 1)]
    # The fluted rim.
    def rim(r, a):
        t = (r - .1) / .026
        return .027 + .0095 * math.sin(math.pi * min(1, t * 1.05)) + .003 * math.cos(a * math.tau * 4) * t - .012 * max(0, t - .8) * 5
    edge = sector(.1, .126, rim, BAKED, 16, 3)
    tint(edge, lambda p, c: c * (.85 + 9 * max(0, p.y - .026) + .2 * grain(p.x, p.z * 9)))
    out.append(edge)
    if kind == "cherry":
        top = sector(0, full, level, fill, 7, 7)
        out.append(top)
        for x, z in ((-.012, -.045), (.012, -.06), (-.022, -.082), (.02, -.086), (0, -.074), (.001, -.03)):  # Cherries that show.
            out.append(lathe([(.0085, 0), (.007, .004), (0, .0058)], "#7a0f1a r0.2", at=(x, .0245, z), sides=7))
        for way, off in ((.62, .032), (.62, .062), (.62, .092), (-.62, .032), (-.62, .062), (-.62, .092)):  # The lattice.
            line = []
            for i in range(17):
                t = (i / 16 - .5) * .2
                x, z = math.cos(way) * t - 0, -off - math.sin(way) * t
                r, a = math.hypot(x, z), math.atan2(x, -z)
                if r < .105 and abs(a) < math.tau / 16 - .012:
                    line.append((x, .0275 + (.0016 if way > 0 else 0) + .001 * math.sin(i * 1.9), z))
            if len(line) > 1:
                out.append(tube(line[::2] + ([line[-1]] if len(line) % 2 == 0 else []), .0046, BAKED, sides=5))
    elif kind == "apple":
        lid = lambda r, a: .031 + .008 * (1 - (r / .11) ** 2) + .0022 * grain(r, a, 40)
        top = sector(0, .108, lid, BAKED, 8, 7)
        tint(top, lambda p, c: c * (.92 + .35 * noise.noise(Vector((p.x * 45, p.z * 45, 1)))))
        out.append(top)
        for side in (-1, 1):
            out.append(cut(side, .001, .108, lambda r, s=side: level(r), lambda r, s=side: lid(r, 0 if s < 0 else 1), PALE, 7))
        for x, z, w in ((0, -.05, 0), (-.014, -.075, 18), (.014, -.075, -18)):  # Slits for the steam.
            y = lid(math.hypot(x, z), .5)
            out.append(slab(.0032, .0014, .019, x, y - .0002, z, "#5c2f12 r0.2", .0005, turn=(-4, w, 0)))
        for side in (-1, 1):  # Pieces of apple in the cut.
            a = side * (math.tau / 16 - .012)
            for r in (.03, .052, .076):
                out.append(slab(.0025, .006, .017, math.sin(a) * r, .011 + (r * 97 % 1) * .006, -math.cos(a) * r, "#d9a85a r0.2", .001, turn=(0, -math.degrees(a), 8)))
    else:
        def peak(r, a):
            t = min(1, max(0, (.112 - r) / .02))
            return .024 + t * (.014 + .012 * abs(math.sin(r * 120 + math.sin(a * 5) * 1.5)) * (.6 + .4 * math.sin(a * 14)) + .004 * grain(r, a, 70))
        top = sector(0, .112, peak, "#f4ecd8 r0.75", 11, 12)
        burnt = Vector(kit._linear("#b9793a"))
        tint(top, lambda p, c: c.lerp(burnt, min(.85, max(0, (p.y - .042) * 90))))
        out.append(top)
        for side in (-1, 1):
            out.append(cut(side, .001, .112, level, lambda r, s=side: peak(r, 0 if s < 0 else 1), "#f4ecd8 r0.75", 12))
    return out


def pie_case():
    """A chrome case, 0.38 x 0.56 x 0.36, with glass in three sides, two shelves and a tin on each. Its door is apart."""
    out = [swell(.39, .026, .37, 0, 0, 0, STEEL, .011, cuts=1), swell(.39, .03, .37, 0, .535, 0, CHROME, .013, (0, .006, 0), 2)]
    out += [lathe([(0, 0), (.013, 0), (.012, .006), (0, .006)], RUBBER, at=(x, -.004, z), sides=8) for x in (-.15, .15) for z in (-.14, .14)]
    for x in (-.182, .182):
        for z in (-.172, .172):
            out.append(slab(.013, .515, .013, x, .024, z, CHROME, .003))
    for y in (.2, .37):
        out += [plain(.352, .005, .325, 0, y - .0055, 0, "glass"), *[slab(.352, .008, .006, 0, y - .007, z, CHROME, .002) for z in (-.165, .165)]]
    for y in (.03, .2, .37):  # Tins.
        out.append(lathe([(0, 0), (.108, 0), (.128, .024), (.134, .025), (.134, .028), (.126, .028), (.107, .003), (0, .003)], "#a9afae r0.4 m0.7", at=(0, y, 0), sides=24))
        out += [slab(.1, .024, .003, 0, y - .0005, .168, CHROME, .001)]
    out += [plain(.003, .51, .33, x, .026, 0, "glass") for x in (-.184, .184)] + [slab(.352, .51, .004, 0, .026, -.174, "#cdd0cd r0.2 m0.9", .001)]
    return finish(out, .05, .4)


def pie_door():
    """From its hinge, with its middle at y 0."""
    out = [plain(.35, .495, .003, .182, -.2475, 0, "glass"), slab(.364, .011, .011, .182, .243, 0, CHROME, .003), slab(.364, .011, .011, .182, -.254, 0, CHROME, .003), *[slab(.011, .5, .011, x, -.25, 0, CHROME, .003) for x in (.0055, .3585)]]
    out.append(facing([(.006, 0), (.006, .008), (.012, .016), (.009, .024), (0, .026)], .345, 0, .005, CHROME, 12))
    return finish(out, .03, .3)


# --- The canteen's furniture

def eating_table():
    """A round-cornered table on a cast foot, set with a napkin holder, salt, pepper, sugar and ketchup. 0.735 high."""
    out = [cut_out(rounded(.8, 1.2, .06, steps=4), .03, "#8fa08c r0.35", at=(0, .72, 0), turn=(90, 0, 0), r=.003), cut_out(rounded(.814, 1.214, .066, steps=4), .022, ALUMINUM, at=(0, .7195, 0), turn=(90, 0, 0), r=.006)]
    out.append(cut_out(rounded(.818, 1.218, .067, steps=4), .004, "#2a2b2a r0.5", at=(0, .7195, 0), turn=(90, 0, 0)))
    out += [lathe([(.05, .04), (.036, .06), (.034, .1), (.034, .62), (.05, .66), (.05, .69)], CHROME, sides=14), slab(.5, .012, .07, 0, .69, 0, DARK, .003), slab(.07, .012, .8, 0, .69, 0, DARK, .003)]
    for i in range(4):  # Four spreading feet.
        a = 45 + 90 * i
        foot = cut_out([(0, .012), (.3, .002), (.33, .002), (.33, .016), (.3, .024), (.08, .06), (0, .07)], .05, DARK, turn=(0, a, 0), r=.008)
        x, z = math.cos(math.radians(a)) * .3, -math.sin(math.radians(a)) * .3
        out += [foot, lathe([(0, 0), (.018, 0), (.016, .008), (0, .008)], RUBBER, at=(x, 0, z), sides=8)]
    y = .7352
    out += [slab(.15, .006, .07, -.04, y, 0, CHROME, .002), slab(.13, .1, .03, -.04, y + .006, 0, "#f1ede0 r0.95", .002)]
    for k in (-1, 1):
        out.append(cut_out([(-.068, 0), (.068, 0), (.068, .05), (.05, .085), (-.05, .085), (-.068, .05)], .0025, CHROME, at=(-.04, y + .004, k * .02), r=.0008))
    for x, c in ((.07, "#f2f0e8 r0.2"), (.115, "#4a3a2e r0.2")):
        out += [lathe([(0, 0), (.017, 0), (.018, .004), (.014, .048), (0, .049)], c, at=(x, y, .02), sides=10), lathe([(.0148, .047), (.0155, .05), (.0145, .062), (.008, .068), (0, .069)], CHROME, at=(x, y, .02), sides=10)]
    out += [lathe([(0, 0), (.026, 0), (.029, .006), (.028, .085), (.014, .118), (.011, .126), (.011, .15)], "#a8261c r0.2", at=(.17, y, -.02), sides=12), lathe([(.0125, .148), (.0135, .15), (.0135, .166), (0, .168)], "#efe9da r0.35", at=(.17, y, -.02), sides=12), wrap(.17, y + .025, -.02, .0292, .045, PAPER)]
    out += [lathe([(0, 0), (.03, 0), (.036, .01), (.036, .07), (.03, .082), (.03, .088)], "glass", at=(.09, y, -.07), sides=12), lathe([(0, .003), (.028, .003), (.0335, .011), (.0335, .058), (0, .062)], "#f6f3ea r0.95", at=(.09, y, -.07), sides=12), lathe([(.031, .084), (.0325, .086), (.0325, .098), (.012, .112), (.007, .128), (0, .128)], CHROME, at=(.09, y, -.07), sides=12)]
    return finish(out, .07)


def cart():
    """A steel trolley with two lipped trays, 0.86 high, with towels, a pot and a stack of paper cups below."""
    out = []
    for y in (.3, .84):
        out += [slab(.74, .008, .42, 0, y + .004, 0, STEEL, .002), *[slab(.744, .02, .008, 0, y - .001, k * .209, STEEL, .003) for k in (-1, 1)], *[slab(.008, .02, .42, k * .369, y - .001, 0, STEEL, .003) for k in (-1, 1)]]
    # The bright top is a mat, level with the lip.
    out.append(slab(.72, .009, .4, 0, .851, 0, STEEL, .002))
    for x in (-.345, .345):
        for z in (-.185, .185):
            out += [rod((x, .07, z), (x, .845, z), .0105, CHROME, 8), *castor(x, z, .075, 30 + 200 * (x > 0) + 80 * (z > 0))]
    out.append(tube([(.345, .8, -.185), (.42, .82, -.185), (.43, .83, -.17), (.43, .83, .17), (.42, .82, .185), (.345, .8, .185)], .0105, CHROME, sides=8))
    for i, c in enumerate(("#e4dfcf", "#cfd6cf", "#e4dfcf", "#d9d2bd")):
        fold = pad((.25 - i * .006, .036, .3), (-.18 + .008 * (i % 2), .313 + i * .034, 0), CLOTH + c, .006, .016, cells=1, most=140)
        out.append(fold)
    pot = [(0, .002), (.095, .002), (.105, .01), (.108, .13), (.114, .133), (.114, .138), (.107, .138), (.102, .013), (0, .01)]
    out += [lathe(pot, "#a9afae r0.4 m0.7", at=(.15, .312, .04), sides=18), *[tube([(.15 + k * .108, .4, .02), (.15 + k * .135, .41, .02), (.15 + k * .135, .41, .06), (.15 + k * .108, .4, .06)], .005, BAKELITE, sides=5) for k in (-1, 1)]]
    out += [lathe([(0, 0), (.024, 0), (.034, .09), (.036, .091), *[(.036 - .0006 * (i % 2), .096 + .006 * i) for i in range(6)], (.034, .132)], "#efe9da r0.95", at=(.28, .312, -.13), sides=12)]
    return finish(out, .08)


def vending():
    """The Snackery's case: red enamel with round shoulders, chrome trim and a grille. Its works come from the script.
    The front is at z 0.29."""
    out = [swell(.8, 1.72, .57, 0, .06, 0, RED, .05, cuts=2), slab(.72, .07, .5, 0, 0, 0, DARK, .004)]
    out += [slab(.012, 1.6, .008, k * .345, .12, .286, CHROME, .003) for k in (-1, 1)]
    # A cream crown behind the sign, in a chrome bead.
    out += [cut_out(rounded(.67, .32, .04, 0, 1.5, steps=4), .012, E + "#e5dbc0", at=(0, 0, .287), r=.004), tube([(x, y, .294) for x, y in [*rounded(.67, .32, .04, 0, 1.5, steps=3), rounded(.67, .32, .04, 0, 1.5, steps=3)[0]]], .006, CHROME, sides=6)]
    out += [slab(.7, .43, .014, -.0, .865, .284, E + "#6f2a20", .004), slab(.67, .25, .014, 0, .39, .284, E + "#6f2a20", .004)]
    for i in range(6):
        out.append(slab(.6, .009, .012, 0, .13 + i * .03, .288, CHROME if i in (0, 5) else SHADOW, .003))
    for k in (-1, 1):
        out += [slab(.004, .012, .3, k * .4005, 1.4 + i * .03, -.02, SHADOW, .001) for i in range(5)]
    return finish(out, .07, .45)


def card_table():
    """A folding card table: a stuffed green cloth in an oak rim on four steel legs. The cloth is at y 0.7345."""
    out = [cut_out(rounded(.84, .84, .03, steps=3), .034, WOOD, at=(0, .7155, 0), turn=(90, 0, 0), r=.005, holes=[rounded(.76, .76, .012, steps=2)[::-1]]), slab(.765, .006, .765, 0, .7285, 0, CLOTH + "#41604c", .002), slab(.765, .012, .765, 0, .704, 0, "#4a3a28 r0.95", .001)]
    for k in (-1, 1):
        for q in (-1, 1):
            x, z = k * .365, q * .365
            out += [rod((k * .345, .7, q * .345), (k * .385, .012, q * .385), .0125, STEEL, 8), lathe([(0, 0), (.017, 0), (.016, .02), (.0135, .024)], RUBBER, at=(k * .386, 0, q * .386), sides=8)]
            out += [slab(.06, .012, .06, k * .345, .692, q * .345, STEEL, .003), rod((k * .355, .53, q * .355), (k * .355, .695, q * .16), .005, STEEL, 6)]
    return finish(out, .07)


# --- The interview room

def table():
    """A steel table, 2 m by 0.9 and 0.745 high, with a drawer on the side away from the glass."""
    out = [slab(2.0, .034, .9, 0, .711, 0, "#7f856c r0.5", .008, 2), slab(2.018, .026, .918, 0, .714, 0, ALUMINUM, .007, 2)]
    for k in (-1, 1):
        out += [slab(1.84, .085, .018, 0, .628, k * .385, SAND, .004), slab(.018, .085, .76, k * .92, .628, 0, SAND, .004)]
        for q in (-1, 1):
            leg = box((.056, .66, .056), (k * .9, .03, q * .365), SAND, r=.01, steps=2)
            bend(leg, lambda p: Vector((p.x * (.62 + .38 * min(1, p.y / .6)), p.y, p.z * (.62 + .38 * min(1, p.y / .6)))))
            out += [leg, lathe([(0, 0), (.024, 0), (.024, .004), (.012, .008), (.012, .034)], CHROME, at=(k * .9, 0, q * .365), sides=10)]
        out.append(slab(1.78, .03, .016, 0, .17, k * .365, SAND, .004))
    out.append(slab(.016, .03, .72, 0, .17, 0, SAND, .004))
    out += [slab(.42, .062, .014, 0, .638, .398, BUFF, .004, 2), pull(0, .67, .405, .1)]
    out += [facing([(.009, 0), (.008, .004), (0, .0045)], .16, .669, .405, CHROME, 10)]
    return finish(out, .1)


def polygraph():
    """The lie detector's case: a sand steel tray with a chart table, a bridge for the pens and carrying handles. Top at y 0.112."""
    out = [slab(.48, .1, .4, 0, .008, 0, SAND, .012, 3), slab(.325, .008, .315, 0, .1035, .03, "#3a3a36 r0.5", .002), slab(.088, .006, .34, .198, .1045, 0, IVORY, .002)]
    out += [swell(.33, .034, .048, 0, .106, -.174, IVORY, .009, cuts=1)]
    for z in (-.128, .185):
        out.append(lathe([(0, -.165), (.009, -.165), (.009, .165), (0, .165)], CHROME, at=(0, .109, z), turn=(0, 0, 90), sides=8))
    out += [lathe([(0, 0), (.014, 0), (.014, .008), (.009, .009), (.009, .014), (0, .014)], BAKELITE, at=(-.166, .109, .185), turn=(0, 0, 90), sides=10)]
    out += [*screws([(x, y) for x in (-.225, .225) for y in (.025, .092)], .2), slab(.35, .042, .003, -.05, .02, .2, IVORY, .001)]
    for k in (-1, 1):  # Handles, feet, and the vents beside them.
        out += [tube([(k * .24, .06, -.06), (k * .262, .06, -.056), (k * .262, .06, .056), (k * .24, .06, .06)], .006, CHROME, sides=6)]
        out += [slab(.002, .006, .08, k * .2405, .03 + i * .014, .13, SHADOW, .0005) for i in range(4)]
        out += [lathe([(0, 0), (.013, 0), (.012, .01), (0, .01)], RUBBER, at=(k * .2, 0, z), sides=8) for z in (-.16, .16)]
    out.append(tube([(.15, .05, -.198), (.15, .03, -.24), (.1, .006, -.26), (-.1, .006, -.25)], .006, RUBBER, sides=6, smooth=3))
    return finish(out, .05)


def deck():
    """The tape deck on the table: a steel case with an aluminum top plate, a head cover and a panel in front. Top at y 0.152."""
    brown = E + "#8d8067"
    out = [slab(.48, .14, .42, 0, .008, 0, brown, .014, 3), slab(.462, .008, .3, 0, .144, -.052, "#c3c4be r0.4 m0.7", .003), slab(.452, .118, .005, 0, .021, .2095, IVORY, .002)]
    out += [swell(.15, .03, .056, 0, .147, .076, "#c9cbc8 r0.35 m0.7", .01, cuts=1), slab(.12, .0015, .002, 0, .164, .1045, SHADOW, .0004)]
    out += [lathe([(0, 0), (.009, 0), (.009, .013), (.006, .017), (0, .018)], CHROME, at=(x, .152, .075), sides=10) for x in (-.1, .1)]
    out += [lathe([(.014, 0), (.014, .002), (.006, .003), (.005, .02), (0, .021)], CHROME, at=(x, .151, -.06), sides=10) for x in (-.118, .118)]
    out += [facing([(.012, 0), (.012, .004), (.01, .012), (0, .013)], x, .034, .212, BAKELITE, 12) for x in (.02, .055)]
    out += screws([(x, y) for x in (-.214, .214) for y in (.03, .13)], .212)
    for k in (-1, 1):
        out += [slab(.004, .012, .15, k * .2405, .085, 0, SHADOW, .001), tube([(k * .241, .1, -.06), (k * .262, .1, -.05), (k * .262, .1, .05), (k * .241, .1, .06)], .006, BAKELITE, sides=6)]
        out += [lathe([(0, 0), (.013, 0), (.012, .01), (0, .01)], RUBBER, at=(k * .2, 0, z), sides=8) for z in (-.17, .17)]
        out += [slab(.02, .02, .02, k * .232, .13, z, CHROME, .005) for z in (-.202,)]
    return finish(out, .05)


def speaker():
    """The voice's loudspeaker: a sand steel box with cloth behind bars. It stands on the table, facing +Z."""
    out = [swell(.36, .29, .19, 0, .012, 0, SAND, .022, (.003, .003, 0), 2), slab(.322, .25, .012, 0, .032, .09, "#3a3630 r0.95", .004)]
    out += [facing([(.088, 0), (.084, .002), (.03, -.008), (0, .004)], 0, .165, .096, "#4d483d r0.95", 20)]
    out += [cut_out(rounded(.336, .264, .012, 0, .157, steps=2), .008, CHROME, at=(0, 0, .096), r=.002, holes=[rounded(.316, .244, .006, 0, .157, steps=2)[::-1]])]
    out += [slab(.32, .004, .005, 0, .054 + i * .0245, .1, ALUMINUM, .001) for i in range(9)]
    out += [lathe([(0, 0), (.013, 0), (.012, .013), (0, .013)], RUBBER, at=(x, 0, z), sides=8) for x in (-.14, .14) for z in (-.065, .065)]
    return finish(out, .06)


def microphone():
    """A table microphone on a heavy round foot."""
    out = [lathe([(0, 0), (.05, 0), (.053, .004), (.05, .011), (.03, .019), (.013, .023), (.009, .032), (.006, .034)], DARK, sides=20), tube([(0, .03, 0), (0, .13, -.006), (0, .15, .002)], .0055, CHROME, sides=8)]
    head = swell(.052, .076, .036, 0, -.038, 0, "#c4c6c4 r0.3 m0.85", .014, cuts=1)
    slots = [slab(.038, .0035, .0375, 0, -.022 + i * .0095, 0, SHADOW, .001) for i in range(5)]
    for one in (head, *slots):
        one.matrix_world = Matrix.Translation(game(0, .168, .012)) @ turned(60, 0, 0) @ one.matrix_world
    out += [head, *slots, tube([(0, .008, -.05), (0, .004, -.09), (.05, .004, -.14), (.05, .004, -.2)], .003, RUBBER, sides=5, smooth=2)]
    return finish(out, .03)


def pendant():
    """The lamp over the table: a spun shade, a socket, a rod and a rose on the ceiling, 0.85 above the rim."""
    out = [lathe([(.222, 0), (.226, .001), (.226, .006), (.214, .03), (.17, .066), (.12, .092), (.07, .106), (.055, .114), (.05, .14), (.034, .15), (.026, .152)], E + "#8b8568", sides=24), lathe([(.0, .1), (.06, .099), (.115, .087), (.165, .061), (.208, .027), (.221, .0)][::-1], "#f0ead8 r0.5", sides=24)]
    out[-1].data.flip_normals() if sum(f.normal.z for f in out[-1].data.polygons) > 0 else None
    out += [lathe([(.024, .15), (.026, .152), (.026, .185), (.02, .195), (.012, .2)], BAKELITE, sides=12), lathe([(0, 0), (.006, 0), (.006, .66), (0, .66)], ALUMINUM, at=(0, .19, 0), sides=8), lathe([(.012, 0), (.03, .004), (.056, .022), (.058, .034), (0, .034)], ALUMINUM, at=(0, .818, 0), sides=18)]
    out += [lathe([(.02, .03), (.022, .034), (.022, .1), (0, .1)], BAKELITE, sides=10)]
    out[-1].location.z += .02
    return finish(out, .1, .3)


def low_chair():
    """Seating for a small visitor: thick cushions on an oak base. The seat is at y 0.22."""
    back = pad((.62, .4, .13), (0, 0, 0), OLIVE, .016, .05, cells=2, most=500, buttons=[(-.15, .22), (.15, .22)])
    back.matrix_world = Matrix.Translation(game(0, .2, -.26)) @ turned(-16, 0, 0) @ back.matrix_world
    out = [pad((.62, .13, .6), (0, .09, .01), OLIVE, .012, .045, cells=2, most=500), back, welt(.612, .588, .152, LEATHER + "#4c503c", .05)]
    out += [cut_out(rounded(.52, .5, .03, steps=2), .035, WOOD, at=(0, .075, 0), turn=(90, 0, 0), r=.005), *[lathe([(.014, 0), (.018, .002), (.024, .06), (0, .06)], WOOD, at=(x, 0, z), sides=10) for x in (-.22, .22) for z in (-.21, .21)]]
    return finish(out, .1)


def stool():
    """A round seat on one leg, 0.48 high."""
    out = [lathe([(.165, .418), (.182, .43), (.186, .45), (.178, .468), (.14, .48), (.06, .484), (0, .485)], LEATHER + "#7a3f34", sides=24), lathe([(0, .41), (.17, .41), (.187, .416), (.19, .424), (.19, .436), (.185, .44)], CHROME, sides=24)]
    out += [lathe([(.19, 0), (.196, .004), (.194, .014), (.13, .024), (.05, .042), (.034, .06), (.03, .1)], STEEL, sides=24), lathe([(.03, .09), (.03, .3), (.034, .304), (.034, .33), (.022, .336), (.022, .4), (.06, .41)], CHROME, sides=14)]
    out.append(facing([(.004, 0), (.004, .02), (.012, .024), (.012, .032), (0, .034)], 0, .318, .032, BAKELITE, 8))
    return finish(out, .09)


def tall_chair():
    """A narrow oak chair for somebody tall: the seat is at y 0.76 and the back rises to 1.72."""
    seat = pad((.42, .042, .4), (0, .718, .0), WOOD, .0, .014, cells=2, most=400)
    bend(seat, lambda p: Vector((p.x, p.y - (.01 * (1 - (p.x / .21) ** 2) * (1 - (p.z / .2) ** 2) if p.y > .02 else 0), p.z)))
    out = [seat]
    for k in (-1, 1):
        x = k * .18
        out += [tube([(x, 0, -.215), (x, .74, -.185), (x, 1.1, -.19), (x, 1.68, -.235)], .0175, WOOD, sides=8, smooth=2), lathe([(.0175, 0), (.022, .008), (.012, .02), (.016, .03), (0, .044)], WOOD, at=(x, 1.67, -.234), sides=8)]
        out += [lathe([(.013, 0), (.015, .003), (.017, .2), (.021, .22), (.017, .24), (.02, .6), (.018, .73)], WOOD, at=(x, 0, .165), sides=8)]
        out += [rod((x, y, -.2), (x, y, .165), .0095, WOOD, 6) for y in (.2, .46)]
    for y, h, z in ((1.0, .05, -.187), (1.28, .05, -.206), (1.55, .09, -.226)):
        slat = cut_out([(-.175, 0), (.175, 0), (.175, h * .7), (.09, h), (-.09, h), (-.175, h * .7)], .014, WOOD, at=(0, y, z), r=.003)
        out.append(slat)
    out += [slab(.35, .024, .05, 0, .3, .172, WOOD, .006), slab(.36, .003, .03, 0, .3235, .176, BRASS, .001), rod((-.18, .2, -.206), (.18, .2, -.206), .0095, WOOD, 6), *[slab(.024, .05, .33, k * .175, .672, -.01, WOOD, .004) for k in (-1, 1)], *[slab(.33, .05, .024, 0, .672, z, WOOD, .004) for z in (-.17, .16)]]
    return finish(out, .09)


# --- The observers

def booth():
    """The observers' desk, 2.9 m long and 0.745 high, facing +Z: a pedestal of drawers at one end and a chase for cables."""
    out = [slab(2.9, .034, .5, 0, .711, 0, "#6f6a58 r0.5", .008, 2), slab(2.916, .024, .516, 0, .715, 0, ALUMINUM, .007, 2)]
    out += [slab(2.8, .09, .018, 0, .622, .19, SAND, .004), slab(2.8, .5, .012, 0, .2, -.2, SAND, .003)]
    out += [slab(.88, .6, .42, .96, .1, -.01, SAND, .006), slab(.84, .1, .36, .96, 0, -.03, DARK, .003)]
    for i in range(3):
        out += drawer(.86, .184, .96, .112 + i * .195, .2, BUFF, True)
    for x in (-1.41, -.49):  # Panel legs, with a foot.
        out += [slab(.03, .68, .4, x, .03, 0, SAND, .006, 2), slab(.045, .03, .44, x, 0, 0, DARK, .006)]
    for k in range(9):
        out.append(slab(.2, .007, .003, -.95 + (k % 3) * .26, .26 + k // 3 * .02, -.2065, SHADOW, .001))
    out += [tube([(-1.2, .66, -.17), (-.4, .63, -.17), (.4, .66, -.17)], .011, RUBBER, sides=6, smooth=2)]
    return finish(out, .11)


def recorder():
    """The playback machine, 0.6 wide and 0.35 high, its reels on the front at y 0.23. The front plates are at z 0.12."""
    out = [slab(.6, .345, .235, 0, .01, -.002, CASE, .018, 3), slab(.572, .222, .006, 0, .122, .115, "#c3c4be r0.4 m0.7", .003), slab(.572, .1, .006, 0, .018, .115, "#33362f r0.5", .002)]
    out += [facing([(.016, 0), (.016, .002), (.008, .003), (.006, .016), (0, .017)], x, .23, .117, CHROME, 12) for x in (-.13, .13)]
    out += [facing([(.007, 0), (.007, .014), (.009, .015), (.009, .018), (0, .019)], x, y, .117, CHROME, 8) for x, y in ((-.21, .17), (.21, .17))]
    out += [*screws([(x, y) for x in (-.274, .274) for y in (.134, .332)], .118), *screws([(x, y) for x in (-.278, .278) for y in (.026, .108)], .118, .0035)]
    for k in (-1, 1):  # Corners and feet.
        out += [slab(.034, .034, .034, k * .287, y, z, CHROME, .012, 2) for y in (.0085, .3225) for z in (-.105, .1015)]
        out += [slab(.02, .014, .06, k * .1, .353, -.01, CHROME, .004)]
        out += [slab(.002, .008, .13, k * .3005, .1 + i * .02, -.01, SHADOW, .0005) for i in range(6)]
        out += [lathe([(0, 0), (.014, 0), (.013, .012), (0, .012)], RUBBER, at=(k * .24, 0, z), sides=8) for z in (-.08, .08)]
    grip = tube([(-.1, .364, -.01), (-.095, .384, -.01), (-.07, .392, -.01), (.07, .392, -.01), (.095, .384, -.01), (.1, .364, -.01)], .0095, LEATHER + "#2b211a", sides=8, smooth=1)
    out.append(grip)
    return finish(out, .05)


def typist():
    """A machine that types by itself: keys nobody presses, a roller with paper from a folded stack behind it."""
    green, light = E + "#6d7268", E + "#7f8578"
    side = [(-.155, .008), (.158, .008), (.158, .07), (.15, .082), (.066, .124), (.05, .15), (.03, .163), (-.1, .163), (-.13, .15), (-.155, .12)]
    out = [cut_out([(z, y) for z, y in side], .4, light, at=(0, 0, 0), turn=(0, -90, 0), r=.006), *[cut_out([(z, y) for z, y in side], .022, green, at=(k * .21, 0, 0), turn=(0, -90, 0), r=.007) for k in (-1, 1)]]
    out += [lathe([(0, -.155), (.024, -.155), (.024, .155), (0, .155)], RUBBER, at=(0, .186, -.045), turn=(0, 0, 90), sides=14)]
    for k in (-1, 1):
        out += [lathe([(0, 0), (.018, 0), (.026, .004), (.026, .024), (.018, .03), (0, .031)], BAKELITE, at=(k * .172, .186, -.045), turn=(0, 0, k * -90), sides=12), slab(.012, .05, .06, k * .16, .15, -.045, STEEL, .004)]
        out.append(lathe([(0, 0), (.035, 0), (.036, .006), (.02, .01), (0, .0105)], green, at=(k * .095, .1625, .0), sides=14))
    out += [rod((-.15, .213, -.02), (.15, .213, -.02), .003, CHROME, 6), slab(.31, .006, .012, 0, .16, .04, CHROME, .002)]
    for r in range(4):  # The keyboard steps down toward the front.
        y, z = .1185 - r * .0105, .079 + r * .0195
        out += [lathe([(.0085, 0), (.0085, .007), (.007, .0085), (0, .0075)], "#d9d4c2 r0.35" if 0 < i < 9 else BAKELITE, at=((i - 4.5) * .034 + (r - 1.5) * .008, y - .003, z), turn=(26, 0, 0), sides=7) for i in range(10)]
    out.append(slab(.2, .007, .013, 0, .0755, .1515, BAKELITE, .003, turn=(26, 0, 0)))
    out += [lathe([(0, 0), (.014, 0), (.013, .01), (0, .01)], RUBBER, at=(k * .18, 0, z), sides=8) for k in (-1, 1) for z in (-.12, .12)]
    # Paper, folded back and forth, and the strip that feeds the roller.
    out += [slab(.275, .0055, .1, .001 * (-1) ** i, .0005 + i * .0065, -.215 + .0015 * (i % 2), "#e6dfc9 r0.95", .001) for i in range(5)]
    out.append(cut_out([(-.262, .033), (-.262, .035), (-.18, .16), (-.085, .206), (-.045, .2135), (-.045, .2115), (-.084, .204), (-.178, .158)], .27, "#ece6d4 r0.95", turn=(0, -90, 0)))
    return finish(out, .05)


def cabinets():
    """Twelve card drawers in low steel cabinets with one top, 1.7 m long and 0.935 high."""
    out = [slab(1.7, .845, .36, 0, .06, 0, SAND, .006), slab(1.64, .07, .3, 0, 0, -.015, DARK, .003), slab(1.73, .028, .385, 0, .907, .002, "#6f6a58 r0.5", .008, 2)]
    out.append(plain(1.68, .82, .003, 0, .075, .1795, SHADOW))
    for i in range(4):
        for k in range(3):
            out += drawer(.41, .266, -.6375 + i * .425, .078 + k * .275, .18, BUFF, True)
    return finish(out, .07)


def tape_rack():
    """A slanting oak rack with room for four tapes, 0.86 wide."""
    out = [slab(.88, .018, .17, 0, 0, 0, WOOD, .004), slab(.88, .2, .014, 0, .01, -.077, WOOD, .004), slab(.88, .034, .012, 0, .01, .079, WOOD, .004)]
    for x in (-.433, -.2, 0, .2, .433):
        out.append(cut_out([(-.078, 0), (.074, 0), (.074, .04), (.05, .055), (-.04, .15), (-.078, .165)], .009, WOOD, at=(x, .012, 0), turn=(0, -90, 0), r=.002))
    return finish(out, .06)


def clock():
    """A round wall clock: a black spun case, a white bead and a chrome rim. Its face is 0.3 across, at z 0.04."""
    out = [facing([(.15, 0), (.17, .004), (.176, .016), (.176, .036), (.168, .05), (.158, .053), (.152, .05), (.15, .04), (0, .038)], 0, .176, 0, DARK, 28), facing([(.1505, .046), (.153, .0515), (.158, .0545), (.163, .053)], 0, .176, 0, CHROME, 28)]
    return finish(out, .03, .4)


def clipboard():
    """A board with a spring clip and a few sheets under the top one."""
    out = [cut_out(rounded(.24, .33, .012, steps=2), .004, WOOD, at=(0, .002, 0), turn=(90, 0, 0), r=.001), slab(.216, .003, .29, .001, .004, .012, PAPER, .0006), slab(.1, .004, .034, 0, .006, -.143, CHROME, .0015), lathe([(0, -.045), (.007, -.045), (.007, .045), (0, .045)], CHROME, at=(0, .011, -.155), turn=(0, 0, 90), sides=8), slab(.05, .003, .022, 0, .011, -.168, CHROME, .001, turn=(20, 0, 0))]
    return finish(out, .02)


MODELS = {
    "fridge": fridge, "fridge_door": fridge_door, "counter": counter, "splash": splash, "shelf": shelf, "urn": urn, "kettle": kettle, "kettle_lid": kettle_lid, "ladle": ladle, "griddle": griddle, "toaster": toaster, "radio": radio,
    "pie_case": pie_case, "pie_door": pie_door, "pie_cherry": lambda: slice_("cherry"), "pie_apple": lambda: slice_("apple"), "pie_lemon": lambda: slice_("lemon"),
    "eating_table": eating_table, "cart": cart, "vending": vending, "card_table": card_table, "table": table, "polygraph": polygraph, "deck": deck, "speaker": speaker, "microphone": microphone, "pendant": pendant,
    "low_chair": low_chair, "stool": stool, "tall_chair": tall_chair, "booth": booth, "recorder": recorder, "typist": typist, "cabinets": cabinets, "tape_rack": tape_rack, "clock": clock, "clipboard": clipboard}

if __name__ == "__main__":
    run(MODELS, "art/models/lab_talks", "Furniture, kitchen equipment and pies of the secret lab's canteen and interview rooms", "tools/secret_lab/talks_models.py", sys.argv[1:])
