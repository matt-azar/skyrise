#!/usr/bin/env python3
"""Shapes the small things of the television studio: mugs, pencils, headphones, snacks, a foam boulder.

    python3 tools/assets/studio_things.py            # writes art/models/studio_things/
    python3 tools/assets/studio_things.py --look     # draws them to out/look/studio_things.jpg
    python3 tools/assets/studio_things.py lobster --look

Scripts take them with MadeModel, and tools/floors/made_things.py puts them among boxes.
"""
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent / "blender"), str(HERE.parent / "suburb/models")]
ASKED = sys.argv[1:]
import white_room_table as table
from white_room_table import *  # noqa: F403
from white_room_table import field, grain, mix, eased, loft

ORANGE, TEAL, MUSTARD, CREAM, NAVY = "#c9652a", "#2f6f73", "#c79a3a", "#e2d8c2", "#14213d"
BRASS, CHROME, BLACK = "#b08a45 r0.35 m0.9", "#c4c8ca r0.2 m0.9", "#17181b"


def block(size, at, finish, **more):
    """A box around its middle, not standing on it."""
    turn = more.pop("turn", (0, 0, 0))
    made = box(size, (0, -size[1] / 2, 0), finish, **more)
    made.matrix_world = Matrix.Translation(game(*at)) @ turned(*turn) @ made.matrix_world
    return made


def glazed(color):
    return color + " r0.35"


# --- Cups

def ear(points, thick, color):
    """A cup's handle: a bar a little wider than it is thick."""
    path, rings = eased(points, 4), []
    for i, (x, y) in enumerate(path):
        a, b = path[max(i - 1, 0)], path[min(i + 1, len(path) - 1)]
        way = Vector((b[0] - a[0], b[1] - a[1], 0)).normalized()
        out = Vector((way.y, -way.x, 0))
        grow = 1 + .5 * max(0, 1 - min(i, len(path) - 1 - i) / 2)
        rings.append([tuple(Vector((x, y, 0)) + out * math.cos(q) * thick * .75 * grow + Vector((0, 0, 1)) * math.sin(q) * thick * 1.25 * grow) for q in (math.tau * k / 10 for k in range(10))])
    return loft(rings, glazed(color), low=True, high=True, crease=60)


def mug(color, bands=(), inside=None):
    """A studio mug .092 high. What is in it is a thing of its own, `coffee`."""
    wall = [(.0, .003), (.028, .003), (.03, 0), (.034, 0), (.0355, .003), (.0388, .0075), (.0402, .014), (.041, .03)]
    marks = sorted({y for low, high, _ in bands for y in (low, high)})
    wall += [(.041, y + d) for y in marks for d in (-.0003, .0003)] + [(.041, .078), (.0408, .087), (.0402, .0908), (.039, .092), (.0378, .0908), (.0372, .087), (.037, .05), (.0365, .018), (.033, .0095), (.026, .008), (0, .008)]
    cup = lathe(wall, glazed(color), sides=36, crease=50)
    def dress(p, c):
        for low, high, tone_ in bands:
            if low < p.y < high and math.hypot(p.x, p.z) > .04:
                return Vector(kit._linear(tone_))
        return c
    tint(cup, dress)
    return shade([cup, ear([(.0385, .0765), (.05, .0785), (.0615, .074), (.0668, .06), (.0665, .043), (.06, .028), (.05, .0205), (.0385, .021)], .0047, color)], .03, .35)


def coffee(r=.0372, color="#2a1509"):
    """The top of a cup of coffee, with paler bubbles by the rim."""
    top = lathe([(r, .0012), (r - .0012, .0002), (r - .004, 0), (0, 0)][::-1], color + " r0.2", sides=30, crease=80)
    return [tint(top, lambda p, c: mix(color, "#7a4a22", .55 * max(0, math.hypot(p.x, p.z) / r - .93) * 14))]


def cup():
    """The green room's cup, .06 high."""
    bands = [(.032, .037, TEAL), (.039, .044, MUSTARD), (.046, .051, ORANGE)]
    slope = lambda y: .0288 + (y - .006) * .137
    wall = [(0, .002), (.0205, .002), (.0215, 0), (.025, 0), (.0265, .003), (slope(.008), .008)] + [(slope(y + d), y + d) for low, high, _ in bands for y in (low, high) for d in (-.0003, .0003)] + [(slope(.0575), .0575), (.0358, .0597), (.0348, .06), (.0338, .059), (slope(.05) - .0025, .05), (.026, .011), (.021, .0085), (0, .008)]
    body = lathe(wall, glazed(CREAM), sides=32, crease=50)
    def dress(p, c):
        for low, high, tone_ in bands:
            if low < p.y < high and math.hypot(p.x, p.z) > slope(p.y) - .001:
                return Vector(kit._linear(tone_))
        return c
    tint(body, dress)
    return shade([body, ear([(.0325, .05), (.042, .0525), (.051, .047), (.054, .036), (.049, .024), (.04, .0175), (.0295, .0185)], .0033, CREAM)], .02, .35)


def teacup():
    """A cup of tea on its saucer, with a spoon."""
    saucer = lathe([(0, .0025), (.024, .0025), (.026, 0), (.031, 0), (.034, .003), (.055, .0065), (.0715, .0125), (.0745, .0142), (.074, .0156), (.071, .0148), (.054, .0088), (.034, .0055), (.0275, .0052), (.0265, .0062), (0, .0058)], glazed(CREAM), sides=40, crease=50)
    wall = [(0, .0085), (.018, .0085), (.0185, .006), (.0225, .006), (.0225, .0095), (.0265, .0125), (.034, .022), (.0385, .036), (.0408, .05), (.0422, .0585), (.0424, .061), (.0412, .0616), (.0402, .06), (.0388, .05), (.0362, .036), (.0315, .023), (.022, .0145), (0, .0125)]
    body = lathe(wall, glazed(CREAM), sides=40, crease=50)
    def line(p, c):
        r = math.hypot(p.x, p.z)
        rim = p.y > .056 and r > .0405 or r > .0705 and p.y > .0115
        return Vector(kit._linear(ORANGE)) if rim else c
    for one in (saucer, body):
        tint(one, line)
    handle = ear([(.038, .05), (.049, .054), (.0585, .05), (.0605, .039), (.053, .028), (.043, .0235), (.033, .0225)], .003, CREAM)
    tea = lathe([(.0383, .0512), (.0375, .0503), (0, .0501)][::-1], "#7a3a16 r0.2", sides=30, crease=80)
    spoon_ = [t for t in table.spoon()]
    low = [min((t.matrix_world @ v.co)[i] for t in spoon_ for v in t.data.vertices) for i in range(3)]
    high = [max((t.matrix_world @ v.co)[i] for t in spoon_ for v in t.data.vertices) for i in range(3)]
    size = .115 / max(high[i] - low[i] for i in range(3))
    middle = [(a + b) / 2 for a, b in zip(low, high)]
    for t in spoon_:
        t.data.transform(Matrix.Translation(game(.004, .0165, .054)) @ Matrix.Rotation(math.radians(78), 4, "Z") @ Matrix.Rotation(math.radians(-5), 4, "Y") @ Matrix.Scale(size, 4) @ Matrix.Translation([-m for m in middle]) @ t.matrix_world)
        t.matrix_world = Matrix.Identity(4)
    return shade([saucer, body, handle], .025, .4) + [tea] + spoon_


# --- Desks

def pencil(at, lean, color, long=.17, blunt=False):
    """A six-sided pencil from its place in the pot, point up or eraser up, .0035 thick."""
    r = .0036
    if blunt:  # Eraser up.
        rings = [([(r, 0), (r, long - .02)], color + " r0.5", 6), ([(r * 1.02, long - .02), (r * 1.12, long - .019), (r * 1.02, long - .0165), (r * 1.12, long - .014), (r * 1.02, long - .0115), (r * 1.08, long - .009)], "#c8b070 r0.5", 10), ([(r * .98, long - .009), (r * .98, long - .002), (r * .7, long), (0, long)], "#c8706a r0.5", 10)]
    else:
        rings = [([(r, 0), (r, long - .02)], color + " r0.5", 6), ([(r, long - .02), (r * .3, long - .005)], "#dcb888 r0.5", 6), ([(r * .3, long - .005), (0, long)], "#2a2a2c r0.5", 6)]
    return [lathe(o, f, at, lean, sides=s, crease=30) for o, f, s in rings]


def pot(color, tall=.1):
    """Pencils and a pen in a glazed pot."""
    body = lathe([(0, .002), (.031, .002), (.033, 0), (.0365, 0), (.0382, .003), (.0385, .008), (.038, .012), (.0375, .015), (.0375, tall - .012), (.039, tall - .008), (.0395, tall - .003), (.0385, tall), (.0365, tall), (.0352, tall - .003), (.034, tall - .01), (.034, .01), (0, .01)], color + " r0.5", sides=32, crease=45)
    made = [body]
    for x, z, tx, tz, c, long, blunt in ((.016, .002, 2, -8, MUSTARD, .175, False), (.004, .016, 8, -2, ORANGE, .165, True), (-.015, .008, 4, 8, NAVY, .17, False), (-.012, -.012, -7, 6, MUSTARD, .15, True), (.008, -.015, -8, -4, "#7e2f28", .178, False)):
        made += pencil((x, .011, z), (tx, 0, tz), c, long, blunt)
    # A pen with a clip.
    made += [lathe([(.0045, 0), (.0046, .13), (.0042, .14), (.0036, .146), (0, .147)], BLACK + " r0.5", (-.002, .011, -.002), (3, 40, -11), sides=12), ]
    clip = block((.0022, .034, .0012), (0, .108, .0056), "#c8c8c8 r0.5", r=.0004)
    clip.matrix_world = Matrix.Translation(game(-.002, .011, -.002)) @ turned(3, 40, -11) @ clip.matrix_world
    made.append(clip)
    return shade(made, .025, .5)


def bottles():
    """Hand lotion with a pump, a flask of scent and a jar of cream, as they stand on a dressing table."""
    pink, green = "#d9a08c r0.2", "#2b6a6c r0.2"
    made = [lathe(eased([(0, 0), (.027, 0), (.0305, .003), (.0315, .01), (.0315, .066), (.028, .078), (.0165, .088), (.0125, .092), (.0125, .096)], 3), pink, (-.05, 0, 0), sides=30, crease=50),
        lathe([(.0145, .095), (.0145, .108), (.013, .11), (.005, .111), (.005, .119), (.009, .12), (.0095, .126), (.007, .129), (0, .129)], BRASS, (-.05, 0, 0), sides=24, crease=35),
        tube([(-.05, .1245, 0), (-.036, .1255, .005), (-.026, .1235, .0085), (-.0235, .1175, .0095)], .0032, BRASS, sides=8, smooth=3),
        lathe([(.0318, .022), (.0321, .0225), (.0321, .0565), (.0318, .057)], "#efe6d2 r0.75", (-.05, 0, 0), sides=30), lathe([(.0322, .03), (.03225, .0302), (.03225, .036), (.0322, .0362)], ORANGE + " r0.75", (-.05, 0, 0), sides=30)]
    flask = lathe(eased([(0, 0), (.018, 0), (.0225, .002), (.0285, .018), (.0305, .036), (.027, .056), (.017, .076), (.0085, .088), (.0078, .097), (.0105, .1), (0, .1)], 3), green, (.02, 0, -.01), sides=36, crease=60)
    def flute(p, c):
        return c * (1 + .28 * math.cos(math.atan2(p.z + .01, p.x - .02) * 12) * min(1, max(0, (.085 - p.y) / .03)))
    made += [tint(flask, flute), lathe(eased([(.0045, .0985), (.0052, .104), (.0118, .111), (.0132, .118), (.0095, .126), (.003, .1305), (0, .131)], 3), BRASS, (.02, 0, -.01), sides=24, crease=60)]
    made += [lathe([(0, 0), (.0215, 0), (.0245, .003), (.0252, .008), (.0252, .032), (.024, .036), (0, .036)], "#e2d8c2 r0.2", (.085, 0, .015), sides=30, crease=45), lathe([(.0262, .0355), (.0268, .037), (.0268, .049), (.0255, .051), (.0235, .0515), (.0225, .0505), (0, .0505)], NAVY + " r0.2", (.085, 0, .015), sides=36, crease=35),
        lathe([(.0205, .0506), (.0205, .0511), (0, .0512)], BRASS, (.085, 0, .015), sides=24)]
    for i in range(24):  # The milled edge of the lid.
        a = math.tau * i / 24
        made.append(block((.0018, .0095, .0012), (.085 + .0268 * math.cos(a), .0432, .015 + .0268 * math.sin(a)), NAVY + " r0.2", turn=(0, 90 - math.degrees(a), 0)))
    return shade(made, .03, .4)


def star(points=5, size=.066, inner=.45, deep=.013):
    """A star with a ridge down each arm, both ways out from z = 0."""
    ring = [(math.cos(a) * r, math.sin(a) * r) for i in range(points * 2) for a, r in [(math.pi / 2 + math.pi * i / points, size if i % 2 == 0 else size * inner)]]
    n = len(ring)
    dots = [game(x, y, 0) for x, y in ring] + [game(0, 0, deep), game(0, 0, -deep)]
    faces = [t for i in range(n) for t in ((i, (i + 1) % n, n), ((i + 1) % n, i, n + 1))]
    mesh = bpy.data.meshes.new("star")
    mesh.from_pydata(dots, [], faces)
    thing = kit._add("star", mesh, BRASS)
    tidy(thing)
    bevel(thing, .0012, 1, 20)
    return sharpen(thing, 20)


def award():
    """A star on a stem, .31 high, on a black block with a brass plate."""
    top = star()
    top.location = game(0, .238, 0)
    base = block((.09, .044, .09), (0, .022, 0), "#1a1a1c r0.2", r=.003)
    foot = block((.098, .008, .098), (0, .004, 0), "#1a1a1c r0.2", r=.002)
    stem = lathe(eased([(.026, .044), (.027, .048), (.02, .053), (.0095, .064), (.0062, .09), (.0075, .13), (.0105, .158), (.0145, .166), (.0105, .174), (.0065, .184), (.005, .2), (0, .206)], 3), BRASS, sides=24, crease=60)
    plate_ = block((.056, .017, .0015), (0, .025, .0455), BRASS, r=.0004)
    lines = [block((w, .0014, .0004), (0, y, .0464), "#4a3a1c r0.75") for w, y in ((.034, .0285), (.042, .0245), (.022, .0205))]
    return shade([foot, base, stem, plate_, *lines, top], .05, .4)


# --- Worn on the head

def cans(wide, top, middle, r, color, boom=False):
    """Headphones standing on their cups: `wide` between the cups' middles, `top` the height of the band."""
    dark, half = BLACK + " r0.5", wide / 2
    made = []
    arch = lambda grow, a: ((half - .004 + grow) * math.cos(a), middle + .012 + (top - middle - .012 + grow) * math.sin(a), 0)
    # A padded band in a strap of steel.
    for grow, w, t, finish, low, high in ((-.001, .0135, .0065, dark, .42, math.pi - .42), (.006, .009, .0013, CHROME, .1, math.pi - .1)):
        rings = []
        for i in range(27):
            a = low + (high - low) * i / 26
            x, y, _ = arch(grow, a)
            out = Vector((math.cos(a), math.sin(a), 0))
            ends = min(1, .55 + .45 * min(i, 26 - i) / 2)
            rings.append([tuple(Vector((x, y, 0)) + out * math.cos(q) * t * ends + Vector((0, 0, 1)) * math.copysign(abs(math.sin(q)) ** .6, math.sin(q)) * w * ends) for q in (math.tau * k / 10 for k in range(10))])
        made.append(loft(rings, finish, low=True, high=True, crease=50))
    for s in (-1, 1):
        lie = (0, 0, -90 * s)  # Up becomes outward.
        shell = lathe([(0, .02), (r * .3, .02), (r * .33, .0185), (r * .42, .0185), (r * .46, .0195), (r * .8, .0165), (r * .95, .009), (r, .002), (r * .98, -.002), (0, -.002)], dark, (s * half, middle, 0), lie, sides=36, crease=35)
        disc = lathe([(r * .3, .0202), (r * .28, .0212), (0, .0215)], color + " r0.5", (s * half, middle, 0), lie, sides=24)
        ring_ = lathe([(r * .99, .0018), (r * 1.015, .003), (r * 1.015, .0055), (r * .985, .0068)], color + " r0.5", (s * half, middle, 0), lie, sides=36)
        pad = lathe([(r * .5 + r * .0 + (r * .24) * math.cos(q) + r * .22, -.0095 + .0088 * math.sin(q)) for q in (math.tau * k / 12 for k in range(13))], "#26272b r0.5", (s * half, middle, 0), lie, sides=30, crease=100)
        rumple(pad, .0009, .012, s)
        cloth_ = lathe([(r * .56, -.0065), (0, -.0055)], "#0b0b0c r0.95", (s * half, middle, 0), lie, sides=20)
        made += [shell, disc, ring_, pad, cloth_]
        for z in (-1, 1):  # The fork which holds the cup.
            made.append(tube([(s * (half + .002), middle + r * 1.3, 0), (s * (half + .003), middle + r * 1.22, z * r * .45), (s * (half + .004), middle + r * .75, z * r * .86), (s * (half + .004), middle, z * r * 1.05)], .0021, CHROME, sides=6, smooth=3))
            made.append(lathe([(.0045, -.002), (.0045, .002), (0, .003)], CHROME, (s * (half + .004), middle, z * r * 1.05), (90 * z, 0, 0), sides=12))
        made.append(block((.006, .024, .014), (s * (half + .0035), middle + r * 1.42, 0), dark, r=.002))
    if boom:
        path = eased([(half + .012, middle, .004), (half + .008, middle - .012, .045), (half - .012, middle - .02, .08), (half - .045, middle - .02, .1)], 4)
        made.append(tube(path, .0022, CHROME, sides=8))
        foam = lathe(eased([(0, -.011), (.006, -.0095), (.0088, -.002), (.0085, .006), (.005, .012), (0, .013)], 3), "#1c1c1f r0.95", path[-1], (90, 60, 0), sides=16, crease=100)
        made.append(rumple(foam, .0008, .004) or foam)
    return shade(made, .04, .5)


def lead(points, coil=None, r=.0022):
    """A cord on the table. Between two places along it, `coil` winds it up."""
    path = eased(points, 6)
    if coil:
        out, low, high = [], *coil
        for i, p in enumerate(path):
            t = i / (len(path) - 1)
            if not low < t < high:
                out.append(p)
                continue
            q = path[min(i + 1, len(path) - 1)]
            way = (Vector(q) - Vector(p)).normalized()
            side = way.cross(Vector((0, 1, 0))).normalized()
            up = side.cross(way)
            for k in range(8):
                a = math.tau * k / 8
                here = Vector(p).lerp(Vector(q), k / 8)
                out.append(tuple(here + side * math.cos(a) * .0048 + up * math.sin(a) * .0048 + Vector((0, .0048, 0))))
        path = out
    return tube(path, r, BLACK + " r0.5", sides=6)


def headphones():
    return cans(.17, .135, .0425, .034, ORANGE) + [lead([(.088, .012, .012), (.1, .004, .04), (.118, .0022, .062), (.095, .0022, .1), (.05, .0022, .12), (0, .0022, .125)], (.5, .92))]


def headset():
    return cans(.176, .185, .046, .037, ORANGE, True) + [lead([(-.09, .012, 0), (-.115, .003, -.035), (-.15, .0024, -.05), (-.185, .0024, -.02), (-.198, .0024, .03), (-.17, .0024, .07)], (.42, .9))]


def headset_flat():
    """A headset lying down, its band toward -Z."""
    made = cans(.16, .158, .04, .034, ORANGE)
    for one in made:
        one.matrix_world = Matrix.Translation(game(0, .036, .052)) @ turned(-90, 0, 0) @ one.matrix_world
    path = eased([(-.093, .036, .016), (-.091, .03, .05), (-.07, .022, .092), (-.03, .016, .116)], 5)
    foam = lathe(eased([(0, -.011), (.006, -.0095), (.0088, -.002), (.0085, .006), (.005, .012), (0, .013)], 3), "#1c1c1f r0.95", path[-1], (90, 65, 0), sides=16, crease=100)
    return made + [tube(path, .0022, CHROME, sides=8), foam]


def dryer():
    """A salon hair dryer, its nozzle toward -Z, held by a grip below the origin."""
    lie = (-90, 0, 0)
    shell = ORANGE + " r0.35"
    barrel = lathe(eased([(.0352, -.001), (.0405, .004), (.0438, .018), (.0445, .042), (.0425, .075), (.0375, .108), (.0335, .135), (.0322, .15)], 3), shell, (0, 0, .07), lie, sides=40, crease=60)
    inside = lathe([(.0362, .001), (.0355, .006), (.02, .0062), (0, .0062)][::-1], BLACK + " r0.75", (0, 0, .07), lie, sides=40)
    grille = [lathe([(r + .0011, .0008), (r + .0011, -.0012), (r - .0011, -.0012), (r - .0011, .0008)], CREAM + " r0.35", (0, 0, .07), lie, sides=30) for r in (.0085, .016, .0235, .031)]
    grille += [block((.0024, .068, .0024), (0, 0, .0702), CREAM + " r0.35", turn=(0, 0, a)) for a in (0, 60, 120)]
    nozzle = lathe([(.0322, .149), (.0336, .15), (.0336, .154), (.0316, .156), (.0302, .185), (.0308, .187), (.0308, .1905), (.029, .191), (.0275, .189), (.028, .16), (.02, .152), (0, .152)], CHROME, (0, 0, .07), lie, sides=40, crease=35)
    band = lathe([(.0412, .0835), (.0418, .084), (.0406, .0905), (.04, .091)], CREAM + " r0.35", (0, 0, .07), lie, sides=40)
    # The grip, thicker at the heel of the hand.
    rings = []
    for y, zc, w, d in ((-.03, .03, .0155, .024), (-.042, .031, .014, .0215), (-.06, .034, .0135, .0195), (-.085, .038, .0148, .0205), (-.11, .042, .0158, .0215), (-.135, .046, .0155, .021), (-.146, .0475, .014, .019), (-.149, .048, .0105, .0145)):
        rings.append([(w * math.copysign(abs(math.cos(q)) ** .7, math.cos(q)), y, zc + d * math.copysign(abs(math.sin(q)) ** .8, math.sin(q))) for q in (math.tau * k / 20 for k in range(20))])
    grip = loft(rings[::-1], CREAM + " r0.35", low=True, high=True, crease=45)
    ribs = [block((.0325, .0018, .012), (0, -.092 - .009 * i, .0205 + .0014 * i), "#bdb299 r0.35", r=.0006, turn=(-8, 0, 0)) for i in range(5)]
    switch = [block((.013, .03, .006), (0, -.063, .0135), NAVY + " r0.35", r=.0025, turn=(-10, 0, 0)), block((.009, .011, .005), (0, -.057, .0105), CREAM + " r0.35", r=.0015, turn=(-10, 0, 0))]
    cord = [lathe([(.0052, 0), (.0048, .012), (.0036, .02), (0, .02)][::-1], BLACK + " r0.5", (0, -.149, .048), (180, 0, 0), sides=12), tube([(0, -.165, .048), (0, -.178, .05), (.004, -.188, .056)], .0028, BLACK + " r0.5", sides=8, smooth=3)]
    return shade([barrel, inside, *grille, nozzle, band, grip, *ribs, *switch, *cord], .05, .5)


# --- Cloth

def pouf():
    """A round velvet pouf .43 high with a gathered side, a buttoned top and a braid around it."""
    def side(u, v):
        a = math.tau * u
        outline = eased([(.2, 0), (.236, .012), (.252, .07), (.258, .17), (.254, .19), (.2585, .21), (.2585, .3), (.249, .368), (.235, .388)], 4)
        k = min(len(outline) - 1.001, v * (len(outline) - 1))
        r, y = (outline[int(k)][i] + (outline[int(k) + 1][i] - outline[int(k)][i]) * (k % 1) for i in range(2))
        pinch = max(0, 1 - abs(y - .19) / .1) + max(0, 1 - y / .06) + max(0, 1 - (.388 - y) / .06)
        r += .0032 * pinch * math.sin(a * 36 + 1.1 * math.sin(a * 5)) + .003 * noise.noise(Vector((math.cos(a) * 3, y * 9, math.sin(a) * 3)))
        return math.cos(a) * r, y, math.sin(a) * r
    def top(u, v):
        a, r = math.tau * u, .236 * v
        fold = abs(math.sin(a * 8)) ** .55
        y = .392 + .034 * (1 - v ** 3.2) - .036 * math.exp(-(v / .13) ** 2) + .009 * (fold - .6) * math.sin(math.pi * v ** .8)
        return math.cos(a) * r, y, math.sin(a) * r
    cloth = ORANGE + " r0.95"
    made = [field(108, 14, side, cloth, close=True, flip=True), field(80, 12, top, cloth, close=True, flip=True)]
    sheen = lambda p, c: c * (.86 + .3 * grain(p, .05))
    made = [tint(one, sheen) for one in made]
    ring_ = lambda r, y, t, f, n=10: lathe([(r + t * math.cos(q), y + t * math.sin(q)) for q in (math.tau * k / n for k in range(n + 1))], f, sides=56, crease=100)
    made += [ring_(.2365, .39, .0065, "#a34e1e r0.95"), lathe([(.012 * math.cos(q), .39 + .008 * math.sin(q)) for q in (math.pi / 2 * k / 5 for k in range(6))], cloth, sides=20, crease=100)]
    # The braid is three cords, wound.
    for k in range(3):
        n = 110
        path = [(math.cos(a) * (.2575 + .004 * math.cos(a * 25 + k * math.tau / 3)), .19 + .0065 * math.sin(a * 25 + k * math.tau / 3), math.sin(a) * (.2575 + .004 * math.cos(a * 25 + k * math.tau / 3))) for a in (math.tau * i / n for i in range(n + 1))]
        made.append(tube(path, .0036, "#b9944c r0.95", sides=4, caps=False))
    made.append(lathe([(.2, .0), (.2, .02), (0, .02)], "#2a1c14 r0.95", sides=40))
    return shade(made, .06, .5)


def cushion(w, h, thick, color, seed=0, piping=None):
    """A square cushion standing on its edge, its foot at y = 0 and its middle at z = 0."""
    n, made = 22, []
    edge = lambda u, v: (w / 2 * u * (1 - .075 * (1 - v * v) ** 1.0), h / 2 * v * (1 - .075 * (1 - u * u)))
    for s in (-1, 1):
        def face(a, b, s=s):
            u, v = (math.sin((q * 2 - 1) * math.pi / 2) for q in (a, b))
            x, y = edge(u, v)
            full = (max(0, 1 - u * u) * max(0, 1 - v * v)) ** .42
            z = s * thick / 2 * full
            pull = max(abs(u), abs(v))
            z += s * .0042 * math.sin(math.atan2(v, u) * 13 + 2 * math.sin(u * 3 + seed)) * pull ** 4 * full ** .5
            z += .007 * full * noise.noise(Vector((x, y, s + seed)) / .09)
            return x, y + h / 2, z
        made.append(field(n, n, face, color + " r0.95", flip=s < 0))
    rim = []
    for i in range(4 * 14):
        side, t = i // 14, math.sin(((i % 14) / 14 * 2 - 1) * math.pi / 2)
        u, v = ((t, -1), (1, t), (-t, 1), (-1, -t))[side]
        x, y = edge(u, v)
        rim.append((x, y + h / 2, 0))
    rim.append(rim[0])
    made.append(tube(rim, .0042, (piping or color) + " r0.95", sides=6, caps=False))
    weave = lambda p, c: c * (.9 + .16 * grain(p, .035, seed) + .05 * (math.sin(p.x * 900) * math.sin(p.y * 900) > 0))
    return shade([tint(one, weave) for one in made], .05, .45)


def sandbag():
    """A stage weight: two pouches of sand sewn to one strap. It lies .44 long, with the strap along Z."""
    made = []
    for s in (-1, 1):
        def pouch(u, v, s=s):
            a, b = math.tau * u, math.pi * (v - .5)
            p = lambda q, k: math.copysign(abs(q) ** k, q)
            x, y, z = p(math.cos(b), .55) * p(math.cos(a), .62), p(math.sin(b), .8), p(math.cos(b), .55) * p(math.sin(a), .62)
            y = y * .062 + .0
            sag = .018 * x * s - .006 * z * z
            q = Vector((x * 2.2 + s * 5, y * 20, z * 2.2))
            bump = .0055 * noise.noise(q)
            return x * (.112 + bump) + s * .106, max(.0, y + .062 + (sag if y > 0 else 0) + bump * 1.2), z * (.122 + bump)
        bag = field(40, 22, pouch, ORANGE + " r0.75", close=True, flip=True)
        made.append(tint(bag, lambda p, c: c * (.78 + .4 * grain(p, .05, 3))))
        # The seam around it, and its stitches.
        rim = []
        for i in range(41):
            x, y, z = pouch(i / 40, .5)
            out = Vector((x - s * .106, 0, z)).normalized() * .003
            rim.append((x + out.x, y, z + out.z))
        made.append(tube(rim, .0042, "#a04c1d r0.75", sides=6, caps=False))
        made.append(box((.05, .0015, .03), (s * .125, .1275, .05), "#e6dcc4 r0.75", r=.0005, turn=(0, 4 * s, -9 * s)))
    strap = [(0, .1, -.105), (0, .122, -.085), (0, .142, -.05), (0, .15, 0), (0, .142, .05), (0, .122, .085), (0, .1, .105)]
    path = eased(strap, 4)
    rings = [[(x + a, y + b, z) for a, b in ((-.024, -.0017), (.024, -.0017), (.024, .0017), (-.024, .0017))] for x, y, z in path]
    made.append(loft(rings, "#2b2a28 r0.75", low=True, high=True, crease=30))
    for z in (-.088, .088):  # Rivets.
        made += [lathe([(.005, 0), (.0045, .0016), (0, .0022)], "#b9b4a8 r0.75", (x, .1225, z), (25 if z > 0 else -25, 0, 0), sides=10) for x in (-.014, .014)]
    made.append(box((.05, .06, .2), (0, .02, 0), "#8d441b r0.75", r=.02))
    return shade(made, .06, .55)


def mail_sack():
    """An open canvas sack of letters, .52 high to its rim, with a stripe around it."""
    outline = eased([(.17, .004), (.215, .012), (.246, .06), (.252, .16), (.246, .27), (.229, .37), (.212, .435), (.22, .49), (.234, .52), (.24, .526), (.232, .53), (.214, .49), (.2, .435), (.205, .38)], 4)
    def wall(u, v):
        a, k = math.tau * u, min(len(outline) - 1.001, v * (len(outline) - 1))
        r, y = (outline[int(k)][i] + (outline[int(k) + 1][i] - outline[int(k)][i]) * (k % 1) for i in range(2))
        gather = math.exp(-((y - .43) / .09) ** 2)
        fold = math.sin(a * 13 + 1.5 * math.sin(a * 3)) * .55 + math.sin(a * 7 + 2 + y * 5) * .45
        r += (.0085 * gather + .003) * fold + .016 * noise.noise(Vector((math.cos(a) * 1.7, y * 5, math.sin(a) * 1.7)))
        slump = .014 * math.sin(a * 2 + 1) * max(0, y - .4) / .12
        return math.cos(a) * r, max(0, y + slump - .01 * math.sin(math.pi * min(1, y / .3)) * noise.noise(Vector((math.cos(a) * 2, 5, math.sin(a) * 2)))), math.sin(a) * r
    bag = field(76, 34, wall, "#a08a62 r0.95", close=True, flip=True)
    def canvas(p, c):
        if .285 < p.y < .335 and math.hypot(p.x, p.z) > .2:
            return Vector(kit._linear(ORANGE)) * (.8 + .3 * grain(p, .02))
        return c * (.8 + .36 * grain(p, .05) + .06 * (math.sin(p.y * 700) > 0))
    made = [tint(bag, canvas), lathe([(.2, .405), (.1, .425), (0, .43)], "#5f5238 r0.95", sides=24)]
    papers = ["#efe6d2", "#dfe6ea", "#ead0b8", "#f3eee2"]
    for i in range(17):
        a, r = i * 2.4, .118 * math.sqrt((i + .5) / 17)
        at = (math.cos(a) * r, .428 + .0075 * i + .012 * math.sin(i * 1.7), math.sin(a) * r)
        lie = (12 * math.sin(i * 2.9), i * 61, 14 * math.cos(i * 1.9)) if i % 4 else (58 + 9 * math.sin(i), i * 47, 8)
        w, d = ((.19, .105), (.16, .11), (.215, .12))[i % 3]
        spin = Matrix.Translation(game(*at)) @ turned(*lie)
        parts_ = [box((w, .003, d), (0, 0, 0), papers[i % 4] + " r0.95", r=.001, steps=1)]
        edge = "#b9ab90 r0.95"
        for s in (-1, 1):  # The flap on its back, a stamp and an address on its face.
            parts_.append(block((math.hypot(w / 2, d * .55), .0004, .0012), (s * w / 4, .0032, -d / 2 + d * .275), edge, turn=(0, s * math.degrees(math.atan2(d * .55, w / 2)), 0)))
        if i % 2:
            parts_ = parts_[:1] + [block((.02, .0006, .024), (w / 2 - .017, .0032, -d / 2 + .018), ("#b5482a", "#2f6f73", "#7a5a9a")[i % 3] + " r0.95")] + [block((l, .0004, .0016), (-.01, .0032, -.005 + k * .009), "#4a4438 r0.95") for k, l in enumerate((.07, .085, .055))]
        for one in parts_:
            one.matrix_world = spin @ one.matrix_world
        made += parts_
    return shade(made, .06, .5)


def rug():
    """A round shaggy rug 2 m wide: locks of wool that lie every way."""
    def lay_(u, v):
        a, r = math.tau * u, v ** .85
        edge = 1 + .018 * math.sin(a * 37) + .014 * math.sin(a * 61 + 2) + .012 * noise.noise(Vector((math.cos(a) * 9, math.sin(a) * 9, 0)))
        x, z = math.cos(a) * r * (edge if v > .97 else 1) * .985, math.sin(a) * r * (edge if v > .97 else 1) * .985
        q = Vector((x, 0, z))
        lock = noise.noise(q / .045) + .6 * noise.noise(q / .021 + Vector((3, 1, 2)))
        y = .026 + .011 * lock + .004 * noise.noise(q / .3)
        slip = .012 * Vector((noise.noise(q / .05 + Vector((7, 0, 0))), 0, noise.noise(q / .05 + Vector((0, 9, 0)))))
        fall = min(1, (1 - v) / .035)
        return x + slip.x * fall, max(.0, y) * fall ** .5, z + slip.z * fall
    top = field(110, 36, lay_, "#d9cfb8 r0.95", close=True, flip=True)
    def wool(p, c):
        return mix("#a99a7c", "#efe7d4", min(1, max(0, (p.y - .01) / .026)) * .85 + .3 * (grain(p, .03, 2) - .4))
    return [tint(top, wool)]


# --- The snack table

def banana():
    """A banana lying on its side, .17 long, its ends away from +Z."""
    rings, n = [], 14
    span = [(-1.12, .0042), (-1.06, .004), (-1.0, .0045), (-.94, .0085), (-.84, .0135), (-.6, .0168), (-.25, .0182), (.1, .0184), (.45, .0176), (.72, .0148), (.88, .0102), (.96, .006), (1.0, .0042), (1.02, .003)]
    for a, r in eased(span, 2):
        at = Vector((math.sin(a) * .092, .0168, math.cos(a) * .092 - .067))
        out = Vector((math.sin(a), 0, math.cos(a)))
        ring_ = []
        for k in range(20):
            q = math.tau * k / 20
            ridge = r * (1 + .07 * max(0, math.cos(5 * q + .5)) ** 2 - .03)
            ring_.append(tuple(at + out * math.cos(q) * ridge + Vector((0, 1, 0)) * math.sin(q) * ridge * .95))
        rings.append(ring_)
    peel = loft(rings, "#ffffff r0.5", low=True, high=True, crease=60)
    def ripe(p, c):
        a = math.atan2(p.x, p.z + .067)
        base = mix("#e6bd3e", "#d2a02a", grain(p, .02))
        base = base.lerp(Vector(kit._linear("#a9ab45")), min(.7, max(0, (-a - .78) * 3.2)))
        if a < -1.05 or a > .97:
            base = Vector(kit._linear("#4b3820"))
        elif grain(p, .0032, 5) > .73:
            base = base.lerp(Vector(kit._linear("#6b4518")), .75)
        return base
    modify(peel, "SUBSURF", levels=1)
    return shade([tint(peel, ripe)], .02, .35)


def sandwich():
    """Half an egg and cress sandwich, its cut side toward +Z, held by a pick with an olive."""
    corner = [(-.055, -.03), (.055, -.03), (0, .032)]
    def slab(y, high, color, r, grow=1.0, wave=0, seed=0):
        # A soft triangle, cut into small squares so that it can be uneven.
        out = []
        n = 12
        for i in range(3):
            a, b = Vector(corner[i]), Vector(corner[(i + 1) % 3])
            for k in range(n):
                t = (k + .35) / (n - .3)
                out.append(a.lerp(b, min(.96, max(.04, t))) * grow)
        def shape(u, v):
            p = out[round(u * len(out)) % len(out)]
            f = [0, .5, .93, .99, 1, .99, .93, .5, 0][min(8, round(v * 8))]
            lift = [-1, -1, -1, -.6, 0, .6, 1, 1, 1][min(8, round(v * 8))] * high / 2
            x, z = p.x * f, -p.y * f
            ripple = wave * (f ** 3) * math.sin(u * 60 + seed) if wave else .0009 * noise.noise(Vector((x, lift, z)) / .009 + Vector((seed, 0, 0)))
            return x, y + lift + ripple, z
        return field(len(out), 8, shape, color + " r%s" % r, close=True)
    crumb = lambda p, c: mix("#f0e2bf", "#d9c193", 1.5 * max(0, grain(p, .0026, 4) - .42) + .3 * grain(p, .012))
    def loaf(y, seed):
        def bread_(p, c):
            u = p.z + .03 - abs(p.x) * (.062 / .055)
            crust = p.z < .026 and (-p.z + .03) > 0 and (.032 + p.z) < .062 * (abs(p.x) / .055) * 1.0 + .0035
            return mix("#b9793a", "#94581f", grain(p, .008)) if crust and p.z < .027 else crumb(p, c)
        return tint(slab(y, .0115, "#ffffff", .95, 1, 0, seed), bread_)
    made = [loaf(.0058, 1), loaf(.0362, 2)]
    for y, s in ((.0128, 0), (.0286, 9)):  # Cress, in two uneven layers.
        for k in range(2):
            made.append(tint(slab(y + k * .0011, .0013, "#ffffff", .75, 1.07 - .05 * k, .0021, s + k * 2), lambda p, c: mix("#7fa83f", "#3f6b26", grain(p, .003))))
    egg = lambda p, c: mix("#f3efe2", "#e9bd45", min(1, max(0, (grain(p, .0062, 4) - .4) * 7)))
    made += [tint(slab(.0178, .0068, "#ffffff", .75, 1.01, .0011, 4), egg), tint(slab(.0242, .0062, "#ffffff", .75, .99, .0013, 5), egg)]
    made += [lathe([(.0011, .02), (.0011, .068), (0, .0695)], "#dcb878 r0.5", sides=6), lathe(eased([(.002, .0425), (.0062, .0455), (.0072, .0505), (.0058, .0555), (.0022, .058), (.0018, .0575)], 2), "#6d8a35 r0.5", sides=16, crease=100), lathe([(.0021, .0582), (.0012, .0592), (0, .0592)], "#b23a22 r0.5", sides=10)]
    return shade(made, .015, .45)


def coconut():
    """Half a coconut lying on its open side, .14 across."""
    def husk(u, v):
        a, b = math.tau * u, math.pi / 2 * v
        d = Vector((math.cos(a) * math.cos(b), math.sin(b), math.sin(a) * math.cos(b)))
        r = 1 + .035 * noise.noise(d * 2.5) + .03 * noise.noise(Vector((d.x * 14, d.y * 4, d.z * 14))) + .02 * abs(math.sin(a * 1.5)) * math.cos(b)
        return d.x * .067 * r, max(0, d.y * .083 * r), d.z * .067 * r
    out = tint(field(44, 14, husk, "#ffffff r0.95", close=True, flip=True), lambda p, c: mix("#7a5230", "#3d2513", grain((p.x * 3, p.y * .6, p.z * 3), .012) * 1.2 - .1))
    inner = lathe([(.066, .0004), (.0615, .0004), (.0555, .0015), (.05, .034), (.031, .062), (0, .071)], "#efe6d0 r0.95", sides=32, crease=40)
    hairs = []
    for i in range(46):
        a, b = i * 2.4, math.asin((i + .5) / 48)
        d = Vector((math.cos(a) * math.cos(b), math.sin(b) * 1.24, math.sin(a) * math.cos(b)))
        side = Vector((-math.sin(a), .5 * math.sin(i * 3.1), math.cos(a))) * .011
        root = d * .0675
        hairs.append(tube([tuple(root), tuple(root + side * .5 + d * .0035), tuple(root + side + d * .0015)], .0005, "#8a6238 r0.95", sides=4, caps=False))
    return shade([out, inner, *hairs], .03, .45)


def cookie():
    """A star of shortbread with orange icing and white dots, .072 across."""
    def outline(size, inner, soft_):
        ring = []
        for i in range(60):
            a = math.tau * i / 60
            w = .5 + .5 * math.cos(5 * a)
            ring.append((-math.sin(a) * size * (inner + (1 - inner) * w ** soft_), math.cos(a) * size * (inner + (1 - inner) * w ** soft_)))
        return ring
    dough = cut_out(outline(.037, .6, 1.25), .0095, "#ffffff r0.95", (0, .0048, 0), (-90, 0, 0), r=.003)
    tint(dough, lambda p, c: mix("#d9a55e", "#b87a36", .9 * max(0, math.hypot(p.x, p.z) / .036 - .45) + .4 * grain(p, .003)))
    icing = cut_out(outline(.0295, .6, 1.2), .0036, "#e07a2c r0.35", (0, .0103, 0), (-90, 0, 0), r=.0015)
    dots = [lathe([(.0016, 0), (.0011, .0011), (0, .0015)], "#f6eee0 r0.35", (-math.sin(a) * r, .0119, -math.cos(a) * r), sides=8, crease=100) for a, r in [(0, 0)] + [(math.tau * i / 5, .0115) for i in range(5)] + [(math.tau * i / 5, .021) for i in range(5)]]
    return shade([dough, icing, *dots], .012, .4)


def chicken():
    """A roast chicken, .2 long, its legs toward +X. It has no plate."""
    t = Toy((-1.2, 0, -.95), (1.5, 1.45, .95), .026)
    c = t.clay
    c.egg((-.08, .62, 0), (.88, .5, .6), .1)
    c.egg((-.38, .78, .2), (.5, .42, .34), .16)
    c.egg((-.38, .78, -.2), (.5, .42, .34), .16)
    c.egg((-.95, .7, 0), (.2, .18, .2), .1)
    for s in (-1, 1):
        c.egg((.42, .62, s * .52), (.46, .36, .23), .07, leaning(0, s * 14, 22))
        c.chain([[.62, .7, s * .5, .2], [.88, .84, s * .4, .13], [1.08, .95, s * .32, .085]], .05)
        c.chain([[-.55, .72, s * .58, .15], [-.2, .58, s * .74, .125], [-.55, .5, s * .82, .1], [-.78, .5, s * .74, .06]], .05)
        c.egg((-.36, .1, s * .3), (.6, .1, .25), .1)
    c.egg((.85, .5, 0), (.12, .12, .16), .06, carve=True)
    x, y, z = (t.p[..., i] for i in range(3))
    c.field += (.03 * np.exp(-(z / .035) ** 2) * (y > .7) * (x < .35)).astype(np.float32)  # The breastbone's line.
    c.field += (.007 * np.sin(x * 34 + 3 * np.sin(z * 9)) * np.sin(z * 31 + 2 * np.sin(x * 8)) ** 1).astype(np.float32)
    t.skin("ffffff", 4200, .35)
    skin = soft(t.out, dark=.5, most=4200)
    def roast(p, old):
        base = mix("#c8842f", "#8a4413", 1.15 * grain(p, .03) - .1 + .5 * max(0, (p.y - .1) / .03) * .4)
        base = base.lerp(Vector(kit._linear("#dba85a")), .6 * max(0, 1 - p.y / .05))
        if grain(p, .0045, 7) > .72:
            base = base.lerp(Vector(kit._linear("#5b2a0c")), .5)
        return base * old.x ** .7
    for one in skin:
        tint(one, roast)
    bones = []
    for s in (-1, 1):
        a, b = Vector((.106, .094, s * .0325)), Vector((.128, .1045, s * .027))
        bones += [tube([tuple(a), tuple(b)], .0042, "#e6d6b0 r0.35", sides=8), lathe([(.0062 * math.sin(math.pi * j / 6), -.0062 * math.cos(math.pi * j / 6)) for j in range(7)], "#e6d6b0 r0.35", tuple(b + Vector((.001, .003, .003))), sides=10, crease=100), lathe([(.0058 * math.sin(math.pi * j / 6), -.0058 * math.cos(math.pi * j / 6)) for j in range(7)], "#e6d6b0 r0.35", tuple(b + Vector((.001, -.002, -.003))), sides=10, crease=100)]
    return skin + bones


def lobster():
    """A boiled lobster lying flat, its claws toward -Z, .36 long."""
    red = "#c23a22"
    t = Toy((-1.1, 0, -1.95), (1.1, .95, .35), .026)
    c = t.clay
    c.egg((0, .3, -.33), (.33, .28, .6), .06)
    c.chain([[0, .3, -.85, .12], [0, .33, -1.0, .06], [0, .37, -1.1, .025]], .05)
    for s in (-1, 1):
        k = 1.12 if s > 0 else .94  # One claw is the crusher.
        c.chain([[.26 * s, .24, -.62, .075], [.5 * s, .26, -.74, .085], [.62 * s, .28, -.9, .1]], .04)
        c.egg((.68 * s, .27, -1.2), (.225 * k, .135 * k, .33 * k), .06, leaning(0, -8 * s, 0))
        c.chain([[.77 * s, .27, -1.42, .12 * k], [.8 * s, .28, -1.62, .085 * k], [.72 * s, .29, -1.8, .035]], .05)
        c.chain([[.52 * s, .27, -1.32, .085 * k], [.47 * s, .28, -1.5, .062 * k], [.53 * s, .29, -1.67, .028]], .03)
    x, y, z = (t.p[..., i] for i in range(3))
    c.field += (.03 * np.exp(-((z + .3 - .35 * np.abs(x)) / .03) ** 2) * (y > .3) * (z > -.75)).astype(np.float32)
    c.field += (.018 * np.exp(-(x / .02) ** 2) * (y > .35) * (z > -.75)).astype(np.float32)
    t.skin("ffffff", 4200, .35)
    body = soft(t.out, dark=.5, most=4200)
    made = []
    # The tail is six rings that lie under each other.
    for i in range(6):
        w, h, z0 = .031 - i * .0021, .025 - i * .0021, .021 + i * .0205
        def ring_(u, v, w=w, h=h, z0=z0):
            a = math.pi * (u * 1.24 - .12)
            grow = [.9, 1.0, 1.03, 1.02, .93][min(4, round(v * 4))]
            tip = 1 + .1 * abs(math.cos(a)) ** 6 * v
            return math.cos(a) * w * grow * tip, max(.0015, .011 + math.sin(a) * h * grow), z0 - .003 + v * .0265 + .004 * abs(math.cos(a)) ** 3
        made.append(field(22, 4, ring_, "#ffffff r0.35", flip=True))
    for i in range(5):  # The fan.
        a = math.radians((i - 2) * 27)
        blade = field(8, 8, lambda u, v, a=a, i=i: (lambda q, r: (math.sin(a) * r + math.cos(a) * q, .0095 + .003 * math.cos((u - .5) * 3) - .004 * v - .001 * abs(i - 2), .139 + math.cos(a) * r - math.sin(a) * q))((u - .5) * (.012 + .017 * math.sin(math.pi * min(1, v * 1.05) * .62)), v * .05 * (1 - .22 * (2 * u - 1) ** 2)), "#ffffff r0.35", flip=True)
        modify(blade, "SOLIDIFY", thickness=.0014)
        made.append(blade)
    for s in (-1, 1):
        for i in range(4):
            z = -.045 + i * .017
            path = eased([(s * .024, .02, z), (s * .046, .032, z + .002 + i * .003), (s * .066, .02, z + .004 + i * .006), (s * .08, .0015, z + .002 + i * .009)], 3)
            for (p, r), (q, r2) in zip(((path[0], .0034), (path[3], .0029), (path[6], .0023)), ((path[3], .0029), (path[6], .0023), (path[-1], .0008))):
                made.append(loft([[tuple(Vector(e) + Vector((0, math.sin(g) * f, math.cos(g) * f))) for g in (math.tau * k / 7 for k in range(7))] for e, f in ((p, r), (q, r2))], "#ffffff r0.35", low=True, high=True, crease=60))
        made.append(tube(eased([(s * .01, .036, -.092), (s * .028, .055, -.12), (s * .072, .062, -.09), (s * .092, .04, 0), (s * .078, .012, .09)], 5), .0011, "#ffffff r0.35", sides=5))
        for k in (0, 1):
            made.append(tube(eased([(s * .005, .036, -.1), (s * (.01 + .006 * k), .046, -.118), (s * (.018 + .01 * k), .044, -.138)], 3), .0008, "#ffffff r0.35", sides=4))
    def shell(p, old=None):
        base = mix("#d0452a", "#96200f", 1.1 * grain(p, .02) + .1)
        base = base.lerp(Vector(kit._linear("#e58a55")), .75 * max(0, 1 - p.y / .012))
        if grain(p, .0035, 4) > .72:
            base = base.lerp(Vector(kit._linear("#6e1409")), .5)
        return base
    for one in body:
        tint(one, lambda p, old: shell(p) * old.x ** .7)
    made = shade([tint(one, lambda p, c: shell(p)) for one in made], .03, .5)
    eyes = [lathe([(.0045 * math.sin(math.pi * j / 6), -.0045 * math.cos(math.pi * j / 6)) for j in range(7)], "#0d0c0c r0.2", (s * .0125, .041, -.091), sides=12, crease=100) for s in (-1, 1)]
    return body + made + eyes


def cake():
    """A wedding cake in three tiers with piped edges, swags and roses, .3 high."""
    white, peach = "#f2ead8 r0.5", "#e2a27c r0.5"
    made, shells = [], []
    for i, (r, y, h) in enumerate(((.112, .008, .078), (.08, .086, .076), (.05, .162, .072))):
        made.append(lathe([(0, y), (r, y), (r, y + h - .006), (r - .002, y + h - .002), (r - .006, y + h), (0, y + h)], white, sides=48, crease=50))
        n = round(r * 190)
        for k in range(n):  # Piped shells at the foot, beads at the top.
            a = math.tau * k / n
            foot = lathe([(0, 0), (.0062, .002), (.0066, .0062), (.0035, .0105), (0, .0125)], white, (math.cos(a) * (r + .003), y - .0005, math.sin(a) * (r + .003)), (0, 0, 0), sides=6, crease=100)
            shells.append(foot)
            shells.append(lathe([(0, -.003), (.0032, -.001), (.003, .002), (0, .0034)], peach, (math.cos(a + .05) * (r - .003), y + h, math.sin(a + .05) * (r - .003)), sides=6, crease=100))
        m = (8, 6, 5)[i]
        for k in range(m):  # Swags with a rosette where they meet.
            a0, a1 = math.tau * k / m, math.tau * (k + 1) / m
            path = []
            for j in range(9):
                t = j / 8
                a = a0 + (a1 - a0) * t
                path.append((math.cos(a) * (r + .0025), y + h - .012 - .022 * math.sin(math.pi * t), math.sin(a) * (r + .0025)))
            shells.append(tube(path, .0028, white, sides=5))
            shells.append(tube([(x * 1.012, yy - .0045, z * 1.012) for x, yy, z in path], .0016, peach, sides=4))
            at = Vector((math.cos(a0) * (r + .004), y + h - .012, math.sin(a0) * (r + .004)))
            shells += rose(at, (math.cos(a0), .25, math.sin(a0)), .0085, peach)
    board = lathe([(0, 0), (.119, 0), (.12, .001), (.12, .007), (.119, .008), (0, .008)], "#c9a24e r0.5", sides=48, crease=35)
    top = []
    for a, r, s in ((0, 0, .017), (.4, .02, .0125), (2.5, .02, .0125), (4.6, .02, .0125)):
        top += rose(Vector((math.cos(a) * r, .234 + s * .4, math.sin(a) * r)), (math.cos(a) * .7 * (r > 0), 1, math.sin(a) * .7 * (r > 0)), s, peach if r else "#e07a2c r0.5")
    crown = star(5, .024, .45, .005)
    paint(crown, "#d99a3a r0.5")
    crown.location = game(0, .279, 0)
    post = lathe([(.0015, .24), (.0015, .27), (0, .27)], "#d99a3a r0.5", sides=6)
    return shade([board, *made, *shells, *top, crown, post], .02, .5)


def rose(at, way, size, finish):
    """An iced rose: petals wound around a bud."""
    way = Vector(way).normalized()
    side = way.cross(Vector((.3, .1, 1))).normalized()
    up = way.cross(side)
    def petals(u, v):
        a = math.tau * u * 3
        r = size * (.12 + .88 * u) * (1 + .1 * math.sin(a * 2.7))
        high = size * (.95 - .75 * u) * v + size * .06 * math.sin(a * 2.7)
        lean = r * (.72 + .28 * v)
        return tuple(at + side * math.cos(a) * lean + up * math.sin(a) * lean + way * (high - size * .15))
    whorl = field(22, 1, petals, finish)
    modify(whorl, "SOLIDIFY", thickness=size * .09)
    return [whorl]


# --- The scene dock

def boulder():
    """A boulder of painted foam, 1 m wide with its foot at y = 0. A chip shows the yellow foam."""
    import random
    dice = random.Random(8)
    planes = []
    for i in range(26):
        y = 1 - 2 * (i + .5) / 26
        a = i * 2.39996 + dice.uniform(-.25, .25)
        n = Vector((math.cos(a) * math.sqrt(1 - y * y), y + dice.uniform(-.12, .12), math.sin(a) * math.sqrt(1 - y * y))).normalized()
        planes.append((n, dice.uniform(.84, 1.04)))
    grid = bmesh.new()
    bmesh.ops.create_icosphere(grid, subdivisions=5, radius=1)
    mesh = bpy.data.meshes.new("boulder")
    grid.to_mesh(mesh)
    grid.free()
    chip = Vector((.62, .55, .56)).normalized()
    bare = {}
    for v in mesh.vertices:
        d = Vector((v.co.x, v.co.z, -v.co.y)).normalized()
        # Where flat faces meet, the edges are worn.
        r = -math.log(sum(math.exp(-26 * k / max(.05, d.dot(n))) for n, k in planes if d.dot(n) > .05)) / 26
        r = min(r, 1.12)
        r += .035 * noise.noise(d * 2.3) + .02 * noise.noise(d * 6) + .009 * noise.noise(d * 15)
        for at, how in ((Vector((-.3, .4, .85)), .05), (Vector((.9, -.1, -.3)), .045)):  # Cracks.
            line = d.dot(at.cross(Vector((.2, 1, .4))).normalized()) + .07 * noise.noise(d * 4)
            r -= how * math.exp(-(line / .028) ** 2) * max(0, d.dot(at.normalized()) - .3)
        c = d.dot(chip)
        if c > .93 + .02 * noise.noise(d * 9):
            r = min(r, .8 / max(.2, c)) + .018 * noise.noise(d * 26)
            bare[v.index] = 1
        p = d * r * .48
        v.co = game(p.x, max(-.36, p.y * .86) + .36, p.z * .95)
    thing = kit._add("boulder", mesh, "#ffffff r0.95")
    marks = {}
    for i in bare:
        marks[tuple(round(q, 4) for q in mesh.vertices[i].co)] = 1
    def stone(p, c):
        if tuple(round(q, 4) for q in game(*p)) in marks:
            return mix("#e2c56a", "#b98f35", 1.4 * grain(p, .018) - .2)
        base = mix("#8b888a", "#5f5e64", 1.4 * grain(p, .16) - .2)
        base = base.lerp(Vector(kit._linear("#a39d92")), .6 * max(0, grain(p, .05, 2) - .5) * 2)
        if grain(p, .02, 5) > .68:  # Flicked paint.
            base = base.lerp(Vector(kit._linear("#46454b")), .3)
        return base.lerp(Vector(kit._linear("#6f7350")), .5 * max(0, grain(p, .22, 9) - .5) * 2 * (p.y > .3))
    tint(thing, stone)
    sharpen(thing, 60)
    return shade([thing], .25, .6)


NODES = {
    "mug_teal": lambda: mug(TEAL), "mug_cream": lambda: mug(CREAM, [(.03, .0385, "#d06a28"), (.0415, .05, MUSTARD), (.053, .0615, TEAL)]), "mug_orange": lambda: mug(ORANGE, [(.05, .066, CREAM)]),
    "coffee": coffee, "cup": cup, "teacup": teacup,
    "pot_teal": lambda: pot(TEAL), "pot_orange": lambda: pot("#d06a28"), "bottles": bottles, "award": award,
    "headphones": headphones, "headset": headset, "headset_flat": headset_flat, "dryer": dryer,
    "pouf": pouf, "cushion_cream": lambda: cushion(.38, .38, .14, "#d9cfb8", 1, ORANGE), "cushion_teal": lambda: cushion(.38, .38, .14, TEAL, 4), "sandbag": sandbag, "mail_sack": mail_sack, "rug": rug,
    "banana": banana, "sandwich": sandwich, "cookie": cookie, "coconut": coconut, "chicken": chicken, "lobster": lobster, "cake": cake, "boulder": boulder,
}

if __name__ == "__main__":
    start()
    only = [a for a in ASKED if not a.startswith("-")]
    nodes = {name: make() for name, make in NODES.items() if not only or name in only}
    if "--look" in ASKED:
        (ROOT / "out/look").mkdir(parents=True, exist_ok=True)
        sheet_of(nodes, ROOT / "out/look/studio_things.jpg", 5, 340)
    else:
        pack("art/models/studio_things", nodes, "Mugs, pencils, headphones, a hair dryer, cushions, snacks and a foam boulder of the television studio", "tools/assets/studio_things.py")
