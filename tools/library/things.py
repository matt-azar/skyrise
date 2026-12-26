#!/usr/bin/env python3
"""Sculpts the library's furniture, cushions, toys and small things, with Blender.

  tools/library/things.py [NAME ...]

Each function is one file in art/models/lib_things/, and each name in it a node. tools/blender/kit.py says what to install.
"""
from parts import *

OUT = "art/models/lib_things/"
OAK, DARK, LEATHER, CLOTH = "lib_model_oak #ffdcb0", "lib_model_oak #8c6644", "lib_model_leather ", "lib_model_cloth "
BRASS, LAPIS = "#b8924a r0.35 m0.8", "#1c2f58"
IRON = "#1f2226 r0.4 m0.4"


def write(file, nodes, reach=.1, strength=.55):
    for things in nodes.values():
        outward(things)
        shade(things, reach, strength)
    export(OUT + file + ".glb", nodes)


def reading_chair():
    """The Reading Room's oak chair: 0.45 wide, its seat 0.49 up."""
    made = []
    for s in (-1, 1):
        made.append(sweep(curve([[s * .19, 0, -.235], [s * .192, .2, -.205], [s * .195, .43, -.195], [s * .19, .66, -.222], [s * .183, .87, -.285]], 3), .036, [.034, .034, .035, .036, .037, .038, .038, .036, .034, .032, .031, .03, .029], OAK))
        made.append(leg([s * .19, .42, .175], [s * .19, 0, .175], OAK, .021, 10, ((0, .7), (.03, .8), (.08, .55), (.14, .85), (.4, 1.0), (.62, .72), (.66, 1.05), (.7, .75), (.74, 1.1), (.78, 1.1), (1, 1.1))))
        made.append(sweep([[s * .19, .15, -.2], [s * .19, .15, .172]], .018, .028, OAK, side=(1, 0, 0)))
        made.append(sweep([[s * .19, .4, -.2], [s * .19, .4, .185]], .024, .055, OAK, side=(1, 0, 0)))
    made.append(sweep([[-.19, .15, .0], [.19, .15, .0]], .018, .026, OAK, side=(0, 0, 1)))
    made.append(sweep([[-.19, .24, -.205], [.19, .24, -.205]], .018, .026, OAK, side=(0, 0, 1)))
    for z in (-.2, .185):
        made.append(sweep([[-.205, .4, z], [.205, .4, z]], .024, .055, OAK, side=(0, 0, 1)))
    made.append(box((.445, .014, .425), (0, .427, -.005), OAK, r=.006))
    # The top rail, bowed to fit a back, with a hand hold cut in it.
    rail = cut_out([(-.215, .0), (-.1, -.012), (0, -.016), (.1, -.012), (.215, .0), (.222, .05), (.2, .088), (.1, .104), (0, .108), (-.1, .104), (-.2, .088), (-.222, .05)], .026, OAK, r=.006, holes=[rounded(.1, .026, .012, 0, .052, 3)])
    modify(rail, "SUBSURF", levels=0, render_levels=0)
    bend(rail, lambda p: Vector((p.x, p.y, p.z - .022 * (1 - (p.x / .22) ** 2))))
    move(rail, (0, .8, -.272), (-14, 0, 0))
    made.append(rail)
    made.append(sweep([[x, .53, -.205 - .012 * (1 - (x / .19) ** 2)] for x in (-.19, -.1, 0, .1, .19)], .018, .036, OAK, side=(0, 0, 1)))
    for x, wide in ((-.108, .03), (0, .06), (.108, .03)):
        bow = .012 * (1 - (x / .19) ** 2)
        made.append(sweep(curve([[x, .53, -.205 - bow], [x, .66, -.224 - bow * 1.4], [x, .81, -.262 - bow * 1.8]], 3), wide, .01, OAK, side=(1, 0, 0)))
    seat = [sheet((.41, .39), LEATHER + LAPIS, parts=(12, 12))]
    bend(seat[0], lambda p: Vector((p.x, .447 + .036 * max(0, (1 - (p.x / .206) ** 6) * (1 - (p.z / .196) ** 6)) ** .45 - .007 * math.exp(-((abs(p.x) - .08) / .07) ** 2 - ((p.z + .03) / .1) ** 2), p.z - .002)))
    made += seat
    made.append(nails([((x, .447, .194), (0, 0, 1)) for x in [-.19 + i * .038 for i in range(11)]], BRASS, .0052, 5))
    write("reading_chair", {"Chair": made})


def club(file, wide=.84, deep=.8, high=1.06, seat=.47, hide="#1a2c54", roll=.075, nailed=True):
    """A deep leather chair with a buttoned back and rolled arms."""
    hide_ = LEATHER + hide
    dark = LEATHER + "#122040"
    made = []
    half, front = wide / 2, deep / 2 - .02
    arm_x, arm_y = half - roll, .55
    # The frame under it all.
    made.append(box((wide - .06, .17, deep - .1), (0, .13, -.02), hide_, r=.02))
    made.append(box((wide - .03, .025, deep - .06), (0, .118, -.02), DARK, r=.006))
    for x in (-1, 1):
        for z, lean in ((front - .05, 0), (-front + .02, -.05)):
            made.append(leg([x * (half - .1), .125, z], [x * (half - .1 + (0 if z > 0 else .01)), .0, z + lean], DARK, .034, 12, ((0, .5), (.12, .6), (.2, .45), (.32, .75), (.6, 1.1), (.78, 1.2), (.86, .8), (.92, 1.1), (1, 1.1))))
    # Arms: a roll over an upright side, one outline from front to back.
    for s in (-1, 1):
        around = [(roll * math.cos(a), roll * math.sin(a)) for a in [math.radians(d) for d in range(-50, 231, 28)]]
        outline = [(half - .03, .2), (half - .035, .36), (half - .045, .46)] + [(arm_x + x, arm_y + y) for x, y in around] + [(arm_x - roll * .78, .44), (arm_x - roll * .8, .3), (arm_x - roll * .8, .2)]
        rows = []
        for z, k in ((front - .018, .93), (front - .012, .985), (front - .025, 1.0), (.2, 1.0), (.0, .99), (-.2, .985), (-front + .05, .97), (-front + .03, .9)):
            slope = (.05 * ((z + .1) / front) - .035) if z < front else 0
            rows.append([[s * (arm_x + (x - arm_x) * k), max(.2, arm_y + (y - arm_y) * k + slope * (y - .2) / .4 * .5), z] for x, y in outline])
        made.append(surface(rows, hide_, closed=True, crease=55, caps=True))
        made.append(surface([[[s * (arm_x + (x - arm_x) * .93), max(.2, arm_y + (y - arm_y) * .93 + .02 * (y - .2) / .4 * .5), front - .018] for x, y in outline], [[s * arm_x, .42 + (y - .42) * .35, front - .008] for x, y in outline]], hide_, closed=True, crease=80, caps=True))
        # A cord round the front panel, and the scroll.
        path = [[s * (arm_x + (x - arm_x) * .955), max(.2, arm_y + (y - arm_y) * .955 + .012), front - .012] for x, y in outline]
        made.append(tube(path, .005, dark, sides=5))
        made.append(tube([[s * (arm_x + .042 * k * math.cos(a)), arm_y + .012 + .042 * k * math.sin(a), front - .009] for k, a in [(1 - i / 14, i * .62) for i in range(13)]], .0035, dark, sides=4))
    # The back, leaning, with deep buttons in rows.
    inner = arm_x - roll * .62
    lean = math.radians(11)
    tufts = [(x, y) for row, y in enumerate((.1, .23, .36)) for x in ((-.24, -.08, .08, .24) if row % 2 == 0 else (-.16, 0, .16))]
    folds = [(a, b) for a in tufts for b in tufts if b[1] > a[1] and abs(a[0] - b[0]) < .1 and b[1] - a[1] < .15] + [((x, .36), (x * 1.05, .52)) for x in (-.24, -.08, .08, .24)] + [((x, .1), (x, -.05)) for x in (-.24, -.08, .08, .24)]
    base, top = seat - .08, high - .06
    across, up = 32, 26
    rows = []
    for j in range(up + 1):
        t = j / up
        row = []
        for i in range(across + 1):
            u = i / across * 2 - 1
            tall = (top - base) * (1 - .10 * abs(u) ** 3.5) # The top edge falls away to the sides.
            y = t * tall
            x = u * (inner + .02 + (.045 * ease(.12, .2, y)))
            v = y - .03
            pull = dip(x, v, tufts, .028)
            crease = max([pleat(x, v, a, b, .007) for a, b in folds] + [0])
            swell = .075 * (1 - abs(u) ** 6) ** .5 * (1 - max(0, 2 * t - 1) ** 5) ** .6
            z = -.27 + swell - .036 * pull - .013 * crease
            row.append([x, base + y * math.cos(lean), z - y * math.sin(lean)])
        rows.append(row)
    made.append(surface(rows, hide_, crease=70))
    made.append(nails([((x, base + (y + .03) * math.cos(lean), -.27 + .075 - .031 - (y + .03) * math.sin(lean)), (0, .19, 1)) for x, y in tufts], LEATHER + hide, .011, 7))
    # Over the top and down behind.
    crest = rows[-1]
    behind = [crest]
    for k, (back, down) in enumerate(((.02, -.012), (.05, .0), (.085, .03), (.1, .09), (.095, .3))):
        behind.append([[p[0] * (1.0 if k < 3 else .99), p[1] - down, p[2] - back] for p in crest])
    behind.append([[p[0] * .97, .16, -front - .01] for p in crest])
    made.append(surface(behind, hide_, crease=60))
    for s in (0, -1): # The sides of the back
        around_ = [r[s] for r in rows] + [r[s] for r in behind[1:]]
        made.append(panel(around_ if s == -1 else around_[::-1], hide_))
    # The cushion, with a cord, sagging where people sit.
    w, d, y0, tall = inner * 2 - .015, .56, seat - .155, .135
    steps = [math.sin((i / 14 - .5) * math.pi * .94) / math.sin(.47 * math.pi) for i in range(15)]
    top_ = [[[u * w / 2, y0 + tall * .55 + tall * .62 * max(0, (1 - u ** 8) * (1 - v ** 8)) ** .4 - .018 * math.exp(-(u / .5) ** 2 - ((v + .1) / .5) ** 2) + .002 * noise.noise(Vector((u * 5, v * 5, 1))), .065 + v * d / 2] for u in steps] for v in reversed(steps)]
    made.append(surface(top_, hide_, crease=80))
    skirt = [[[u * w / 2 * (1 - e), y0 + h, .065 + d / 2 * (1 - e) + b] for u in steps] for h, e, b in ((tall * .55, 0, 0), (tall * .35, 0, .006), (tall * .15, .0, .003), (0, .02, -.004))]
    made.append(surface(list(reversed(skirt)), hide_, crease=60))
    made.append(tube([[u * w / 2, y0 + tall * .55, .066 + d / 2] for u in steps], .005, dark, sides=5))
    made.append(box((w, .05, .03), (0, y0 - .045, front - .055), hide_, r=.008))
    if nailed:
        spots = [((x, .148, front - .072), (0, 0, 1)) for x in [(-.5 + i / 24) * (wide - .12) for i in range(25)]]
        spots += [((s * (wide / 2 - .031), .148, z), (s, 0, 0)) for s in (-1, 1) for z in [-.3 + i * .034 for i in range(19)]]
        made.append(nails(spots, BRASS, .0065, 5))
    cloudy([t for t in made if t.data.materials[0].name == "lib_model_leather"], .22, .09, 2)
    write(file, {"Chair": made}, .12, .6)


def ease(low, high, x):
    t = max(0, min(1, (x - low) / (high - low)))
    return t * t * (3 - 2 * t)


def hall_armchair(): club("hall_armchair")
def maps_armchair(): club("maps_armchair", .78, .8, 1.06, .45)


def stacks_chair():
    """The same chair in dark oak with a leather pad."""
    comb_chair("stacks_chair", DARK, LEATHER + "#1a2c54", LEATHER + "#10192e")


def bindery_chair():
    """A comb-backed kitchen chair with a thin cushion tied on. Its seat is 0.49 up."""
    comb_chair("bindery_chair", OAK, CLOTH + "#33508c", CLOTH + "#c9b27a")


def comb_chair(file, OAK, cover, edge):
    made = []
    seat = []
    for j, (r, y) in enumerate(((.0, .43), (.8, .43), (.97, .441), (1.0, .455), (.96, .464))):
        seat.append([[.225 * r * math.copysign(abs(math.cos(a)) ** .62, math.cos(a)), y, .215 * r * math.copysign(abs(math.sin(a)) ** .62, math.sin(a))] for a in [math.tau * i / 28 for i in range(28)]])
    for r, y in ((.7, .458), (.35, .452), (0, .452)): # Hollowed for sitting
        seat.append([[.225 * r * math.cos(a), y, .215 * r * math.sin(a)] for a in [math.tau * i / 28 for i in range(28)]])
    made.append(surface(seat[1:-1], OAK, closed=True, crease=50, caps=True))
    turns = ((0, .6), (.04, .75), (.3, 1.0), (.42, 1.15), (.5, .8), (.54, 1.1), (.58, .8), (.85, .95), (1, .7))
    for x in (-1, 1):
        for z in (-1, 1):
            made.append(leg([x * .145, .435, z * .135], [x * .2, 0, z * .2], OAK, .019, 10, turns))
        made.append(tube([[x * .178, .17, -.175], [x * .178, .17, .175]], .009, OAK, sides=8))
    made.append(tube([[-.178, .17, 0], [.178, .17, 0]], .009, OAK, sides=8))
    back = lambda x: -.17 - .03 * (1 - (x / .2) ** 2)
    for x in (-.165, -.11, -.055, 0, .055, .11, .165):
        thick = .013 if abs(x) > .16 else .0075
        made.append(sweep(curve([[x, .455, back(x) + .005], [x * 1.1, .68, back(x) - .035], [x * 1.18, .935, back(x) - .085]], 3), thick * 1.7, thick * 1.7, OAK, chamfer=.45))
    comb = cut_out([(-.235, -.005), (-.1, .0), (.1, .0), (.235, -.005), (.245, .035), (.225, .06), (.1, .075), (0, .08), (-.1, .075), (-.225, .06), (-.245, .035)], .022, OAK, r=.006)
    bend(comb, lambda p: Vector((p.x, p.y, p.z + .028 * (p.x / .235) ** 2)))
    move(comb, (0, .905, -.283), (-10, 0, 0))
    made.append(comb)
    made += pad(.19, .034, cover, edge, (0, .458, .005), 26, [(0, 0), (.08, .05), (-.08, .05), (.07, -.07), (-.07, -.07)], edge, seed=2)
    for s in (-1, 1) if cover.startswith(CLOTH) else (): # Tied to the back
        made.append(tube([[s * .15, .474, -.115], [s * .172, .478, -.16], [s * .178, .47, -.2], [s * .15, .43, -.21], [s * .14, .38, -.215]], .003, CLOTH + "#c9b27a", sides=4, smooth=3))
    write(file, {"Chair": made})


def bindery_stool():
    """A tall work stool with a hollowed seat, 0.61 up."""
    top = [(0, .565), (.15, .565), (.166, .572), (.17, .585), (.168, .6), (.158, .61), (.14, .611), (.09, .604), (0, .6)]
    made = [lathe(top, OAK, sides=28, crease=50)]
    for d in (45, 135, 225, 315):
        a = math.radians(d)
        made.append(leg([.1 * math.cos(a), .575, .1 * math.sin(a)], [.175 * math.cos(a), 0, .175 * math.sin(a)], OAK, .018, 10, ((0, .7), (.03, .8), (.3, 1.05), (.36, .8), (.4, 1.1), (.44, .8), (.8, 1.0), (.86, .75), (.9, 1.0), (1, .9))))
    made.append(tube([[.147 * math.cos(math.radians(d)), .215, .147 * math.sin(math.radians(d))] for d in range(45, 406, 15)], .0085, BRASS, sides=8))
    tint(made[0], lambda p, c: c * (.75 + .25 * ease(.06, .15, math.hypot(p.x, p.z)) if p.y > .59 else 1))
    write("bindery_stool", {"Stool": made})


CLOTHS = {"red": "#96413a", "lapis": "#30508a", "gold": "#c09a4e", "green": "#5f8a78", "plum": "#7d567a"}


def floor_cushions():
    """Pairs of cushions for story hour. The big one is 0.54 across and the top is 0.2 up."""
    for seed, (name, big, small) in enumerate((("red", "red", "gold"), ("lapis", "lapis", "green"), ("gold", "gold", "plum"), ("green", "green", "red"))):
        start()
        made = pillow((.56, .13, .56), CLOTH + CLOTHS[big], CLOTH + "#d9c99c", parts=14, boxed=.75, seed=seed + 1, sag=.12)
        made += pillow((.45, .115, .45), CLOTH + CLOTHS[small], CLOTH + CLOTHS[big], (.012, .108, -.01), 14 + seed * 9, 14, .35, CLOTH + "#d9c99c", seed + 7)
        write("floor_cushion_" + name, {"Cushions": cloudy(made, .1, .07, seed)}, .1, .6)


def seat_pillow():
    """A square pillow for a window seat, standing on its edge and leaning back. 0.36 across."""
    made = pillow((.38, .15, .38), CLOTH + "#33508c", CLOTH + "#c9b27a", parts=14, boxed=.25, seed=4)
    move(made, (0, 0, 0), (76, 0, 0))
    move(made, (0, .18, -.03))
    write("seat_pillow", {"Pillow": made}, .1, .5)


def stool_child():
    """The children's stools: a turned seat on three legs, with a round buttoned pad. 0.37 up."""
    for name in ("red", "lapis", "green"):
        start()
        made = [lathe([(0, .27), (.14, .27), (.162, .278), (.168, .29), (.162, .302), (.15, .306), (0, .306)], OAK, sides=28, crease=50)]
        for a in (.5, .5 + math.tau / 3, .5 + 2 * math.tau / 3):
            made.append(leg([.085 * math.sin(a), .275, .085 * math.cos(a)], [.145 * math.sin(a), 0, .145 * math.cos(a)], OAK, .018, 10, ((0, .8), (.1, 1.0), (.35, .8), (.45, 1.15), (.55, .8), (.62, 1.1), (.7, .8), (1, .9))))
        spots = [(0, 0)] + [(.085 * math.cos(math.radians(d)), .085 * math.sin(math.radians(d))) for d in range(30, 390, 60)]
        made += pad(.162, .064, CLOTH + CLOTHS[name], CLOTH + "#d9c99c", (0, .304, 0), 30, spots, CLOTH + "#d9c99c", seed=3)
        write("stool_" + name, {"Stool": made}, .1, .6)


def cat_bed():
    """A round bed by the stove, pressed flat in the middle and full of black hairs."""
    sides = 40
    rows = []
    for r, y in ((.22, .012), (.245, .018), (.258, .04), (.252, .064), (.232, .08), (.208, .08), (.186, .066), (.17, .05), (.166, .036)):
        ring = []
        for i in range(sides):
            a = math.tau * i / sides
            dent = 1 - .42 * math.exp(-((a - 1.4) / .6) ** 2) # Where it steps in
            seam = 1 - .16 * max(0, math.cos(a * 8)) ** 10 # Sewn across in eight places
            lump = 1 + .1 * noise.noise(Vector((math.cos(a) * 3, math.sin(a) * 3, 4.2))) + .02 * noise.noise(Vector((math.cos(a) * 14, math.sin(a) * 14, y * 40)))
            out = .21 + (r - .21) * seam * lump
            ring.append([out * math.cos(a), y * (dent * seam * lump if y > .03 else 1), out * math.sin(a)])
        rows.append(ring)
    made = [surface(rows, CLOTH + "#34497c", closed=True, crease=80)]
    made += pad(.185, .04, CLOTH + "#a99a7c", CLOTH + "#8d7f64", (0, .014, 0), 30, [(0, 0)], None, .35, 5)
    rnd = random.Random(8)
    for i in range(26): # Hairs
        a, r = rnd.uniform(0, 6.28), rnd.uniform(.05, .13)
        x, z, b = r * math.cos(a), r * math.sin(a), rnd.uniform(0, 6.28)
        y = .054 - .0085 * (1 - (r / .185) ** 2) - .001
        made.append(tube([[x, y, z], [x + .012 * math.cos(b), y + .002, z + .012 * math.sin(b)], [x + .022 * math.cos(b + .5), y, z + .022 * math.sin(b + .5)]], .0005, "#1a1a1c r0.9", sides=4, caps=False))
    folded = [box((.46, .01, .42), (0, 0, 0), CLOTH + "#6b4a34", r=.0045), box((.45, .01, .41), (.004, .0095, .002), CLOTH + "#74523a", r=.0045)]
    move(folded, (0, 0, 0), (0, 8, 0))
    write("cat_bed", {"Bed": [*made, *folded]})


def apron():
    """A leather apron on a hook at 1.7, its front to +Z."""
    made = []
    hide, thread = LEATHER + "#6b4c34", "#c9b98f r0.95"

    def half(y): # How wide it hangs at each height
        for (y0, w0), (y1, w1) in zip(OUTLINE, OUTLINE[1:]):
            if y <= y1:
                t = ease(0, 1, (y - y0) / (y1 - y0))
                return w0 + (w1 - w0) * t
        return OUTLINE[-1][1]
    OUTLINE = ((.7, .255), (.95, .25), (1.17, .235), (1.3, .135), (1.42, .115), (1.56, .11))

    def at(u, y, off=0.0):
        hang = ease(1.5, .75, y)
        x = u * half(y) * (1 - .05 * hang)
        z = .035 + .03 * hang * math.sin(u * 5.2 + .6 + y) + .014 * hang * math.sin(u * 11 + 2) - .018 * (1 - u * u) * (1 - hang) + .025 * abs(u) ** 3 * ease(1.35, 1.1, y) * ease(.8, 1.0, y)
        return Vector((x, y - .012 * hang * abs(u) ** 2 + .006 * math.sin(u * 7) * hang, z + off))

    rows = [[at(i / 10 - 1, .7 + .86 * j / 26) for i in range(21)] for j in range(27)]
    front = surface(rows, hide, crease=80)
    modify(front, "SOLIDIFY", thickness=.004, offset=1)
    made.append(front)
    for u0, u1, y0, y1 in ((-.62, .02, 1.0, 1.17), (.02, .62, 1.0, 1.17)): # Two pockets, gaping a little
        pocket = surface([[at(u0 + (u1 - u0) * i / 6, y0 + (y1 - y0) * j / 5, .005 + .012 * (j / 5) ** 2 * math.sin(math.pi * i / 6)) for i in range(7)] for j in range(6)], LEATHER + "#5b3f2b", crease=80)
        modify(pocket, "SOLIDIFY", thickness=.003, offset=1)
        made.append(pocket)
        edge = [at(u0 + .02, y1 - .01, .0105)] + [at(u0 + .02, y0 + .012, .0095), at(u1 - .02, y0 + .012, .0095)] + [at(u1 - .02, y1 - .01, .0105)]
        made.append(tube(edge, .0009, thread, sides=4))
    hem = [at(u / 10, 1.55, .0045) for u in range(-10, 11)]
    made.append(tube(hem, .003, LEATHER + "#4a3322", sides=4))
    made.append(sweep(curve([at(-.85, 1.545, .004), Vector((-.07, 1.64, .03)), Vector((-.02, 1.712, .032)), Vector((.0, 1.722, .034)), Vector((.02, 1.712, .032)), Vector((.07, 1.64, .03)), at(.85, 1.545, .004)], 4), .018, .003, hide, side=(0, 0, 1)))
    made.append(nails([(at(u, 1.538, .005), (0, 0, 1)) for u in (-.85, .85)], BRASS, .0065, 7))
    for s, low in ((-1, .82), (1, .74)): # The strings
        a = at(s * .97, 1.17)
        made.append(sweep(curve([a, a + Vector((s * .022, -.05, .012)), a + Vector((s * .012, -.18, .02)), Vector((a.x + s * .03, low + .08, a.z + .015)), Vector((a.x + s * .012, low, a.z + .012))], 4), .012, .002, "#c9b98f r0.95", side=(0, 0, 1)))
    # A bone folder and a brush in the pockets
    folder = cut_out([(-.011, 0), (.011, 0), (.012, .15), (.006, .19), (-.004, .196), (-.011, .18)], .004, "#e9e0c8 r0.35", r=.0015)
    move(folder, (-.085, 1.04, .046), (0, 0, 5))
    made.append(folder)
    made.append(leg([.075, 1.24, .046], [.068, 1.05, .044], "#8a5a34 r0.5", .008, 8, ((0, .6), (.3, 1), (.7, .6), (.9, 1.1), (1, .5))))
    cloudy(made[:3], .35, .06, 3)
    tint(front, lambda p, c: c * (1 - .75 * ease(.05, .02, math.hypot(p.x - .11, (p.y - .87) * 1.2) - .02 * noise.noise(p / .03))) * (1 - .3 * ease(.95, .72, p.y))) # Printer's ink
    write("apron", {"Apron": made}, .05, .5)


def mug():
    """A plain white mug, 0.087 high, its handle to +X."""
    clay = "#e9e4d6 r0.25"
    made = [lathe([(0, .003), (.025, .003), (.027, 0), (.031, 0), (.0345, .006), (.0365, .02), (.0372, .05), (.0368, .08), (.0365, .086), (.0352, .0875), (.0338, .086), (.0335, .08), (.033, .02), (.03, .01), (0, .009)], clay, sides=32, crease=60)]
    made.append(sweep(curve([[.035, .072, 0], [.05, .075, 0], [.0625, .064, 0], [.063, .044, 0], [.052, .024, 0], [.0345, .017, 0]], 4), [.013, .012, .0115, .011, .011, .011, .011, .011, .011, .011, .011, .011, .011, .011, .0115, .012, .012, .0125, .013, .0135, .014], .0065, clay, side=(0, 0, 1), chamfer=.5, crease=70))
    write("mug", {"Mug": made}, .06, .5)


def inkwell():
    """A cut glass inkwell with a brass collar and its lid thrown back. 0.047 to the ink's rim."""
    glass = "#9fb8c4 r0.06 m0.15"
    ring = lambda w, y, c: [[x, y, z] for x, z in ((w - c, w), (w, w - c), (w, c - w), (w - c, -w), (c - w, -w), (-w, c - w), (-w, w - c), (c - w, w))]
    rows = [ring(.0275, 0, .004), ring(.03, .004, .006), ring(.03, .02, .007), ring(.0265, .03, .011), ring(.0195, .036, .0095), ring(.018, .038, .0095)]
    made = [surface([list(reversed(r)) for r in rows], glass, closed=True, crease=20, caps=True)]
    made.append(lathe([(.0145, .037), (.0195, .037), (.0195, .044), (.018, .046), (.0145, .046)], BRASS, sides=20))
    lid = [lathe([(0, 0), (.0195, 0), (.0195, .004), (.016, .009), (.007, .013), (.004, .014), (.005, .018), (0, .02)], BRASS, sides=20)]
    move(lid, (0, 0, .0195))
    move(lid, (0, .046, -.0205), (-112, 0, 0))
    made += lid
    made.append(tube([[-.006, .0455, -.0205], [.006, .0455, -.0205]], .0024, BRASS, sides=8))
    write("inkwell", {"Inkwell": made}, .03, .4)


def rag_bin():
    """A dented bin with rags in it. The rim is 0.44 up."""
    tin = "#6b7074 r0.45 m0.6"
    skin = lambda pts: lathe(pts, tin, sides=30, crease=40)
    made = [skin([(0, .012), (.145, .012), (.147, 0), (.151, 0), (.153, .015), (.16, .09), (.164, .096), (.162, .104), (.172, .32), (.177, .326), (.175, .335), (.182, .42), (.188, .424), (.19, .43), (.188, .437), (.182, .438), (.178, .43), (.15, .02), (0, .018)])]
    bend(made[0], lambda p: p * (1 - .03 * math.exp(-((p.y - .2) / .08) ** 2 - ((math.atan2(p.x, p.z) - .5) / .35) ** 2)))
    for s in (-1, 1):
        made.append(tube([[s * .18, .35, -.04], [s * .205, .345, -.035], [s * .212, .33, 0], [s * .205, .345, .035], [s * .18, .35, .04]], .0045, "#55595c r0.5 m0.6", smooth=3, sides=8))
    heap = [rag(.29, .06, CLOTH + "#bfb69e", (0, .395, 0), 3), rag(.27, .05, CLOTH + "#4a4c5c", (.075, .425, .05), 5, (.186, .441)), rag(.17, .045, CLOTH + "#96493f", (-.05, .44, -.03), 9)]
    cloudy(heap, .4, .04, 3)
    write("rag_bin", {"Bin": [*made, *heap]})


def kettle(skin="#3f6b5c r0.22", file="kettle"):
    """A green enamel kettle on the stove, its spout to +X. 0.2 high to the knob."""
    black = "#1c1d1f r0.35"
    made = [lathe([(0, .002), (.1, .002), (.104, 0), (.108, .004), (.112, .02), (.112, .05), (.104, .085), (.086, .112), (.066, .126), (.062, .128), (0, .128)], skin, sides=22, crease=45),
            tube([[.1045 * math.cos(math.tau * i / 22), .004, .1045 * math.sin(math.tau * i / 22)] for i in range(23)], .004, black, sides=6, caps=False),
            lathe([(.066, .126), (.069, .127), (.068, .132), (.058, .141), (.03, .15), (.01, .153), (.008, .16), (.016, .168), (.017, .176), (.01, .183), (0, .185)], skin, sides=28, crease=45),
            lathe([(.008, .159), (.0165, .167), (.0175, .176), (.0105, .1838), (0, .186)], black, sides=16)]
    spout = curve([[.09, .045, 0], [.125, .06, 0], [.145, .095, 0], [.165, .126, 0]], 4)
    thick = [.024 - .0125 * i / 12 for i in range(13)]
    rows = []
    for i, p in enumerate(spout):
        ahead = (spout[min(i + 1, 12)] - spout[max(i - 1, 0)]).normalized()
        c = ahead.cross(Vector((0, 0, 1)))
        rows.append([p + (Vector((0, 0, 1)) * math.cos(math.tau * k / 14) + c * math.sin(math.tau * k / 14)) * thick[i] for k in range(14)])
    rows.append([rows[-1][k] * .5 + spout[-1] * .5 for k in range(14)])
    made.append(surface(rows, skin, closed=True, crease=50, caps=True))
    for s in (-1, 1): # Ears for the bail
        made.append(box((.018, .03, .006), (0, .1, s * .083), skin, r=.0025, turn=(s * 24, 0, 0)))
    bail = [[0, .12, -.088], [0, .17, -.105], [0, .225, -.085], [0, .243, -.045], [0, .245, 0], [0, .243, .045], [0, .225, .085], [0, .17, .105], [0, .12, .088]]
    made.append(tube(bail, .0032, "#8f9498 r0.32 m0.85", smooth=4, sides=8))
    made.append(leg([0, .2445, .046], [0, .2445, -.046], "#8a5a34 r0.5", .0115, 12, ((0, .7), (.08, .95), (.5, 1.1), (.92, .95), (1, .7))))
    chips = lambda p, c: Vector(kit._linear("#23262a")) if noise.noise(p / .013 + Vector((2, 5, 1))) > .56 and p.y < .1 else c
    modify(made[0], "SUBSURF", levels=1, render_levels=1, subdivision_type="SIMPLE")
    tint(made[0], chips)
    write(file, {"Kettle": made}, .05, .45)


BOOKS = [ # Colors by which books in heaps are told apart: cover, size, bands
    ("Red", "#8e3b32 r0.7", .15, .2, .032, 0), ("Blue", "#22355c r0.7", .14, .19, .028, 0), ("Ochre", "#a8823e r0.7", .13, .17, .025, 0), ("Green", "#34453f r0.7", .13, .2, .034, 4), ("Oxblood", "#6e2a22 r0.7", .125, .18, .03, 4), ("Brown", "#5a2a1f r0.7", .15, .23, .042, 5), ("Sage", "#5c7f73 r0.7", .16, .22, .022, 0), ("Plum", "#6e4a6a r0.7", .14, .21, .03, 0)]


def books():
    """Closed books lying down, spines to -X, each a node with its middle at 0. Stand... are the same upright, spines to +Z."""
    nodes = {}
    for i, (name, cover, wide, high, thick, hubs) in enumerate(BOOKS):
        for stands in (False, True):
            made = book(wide, high, thick, cover, hubs=hubs, gilt="#b08c46 r0.7", paper="#d9cda8 r0.7")
            cloudy(made, .2, .05, i)
            shade(made, .02, .5)
            if stands: # Its spine to +Z
                move(made, (thick / 2, 0, high / 2))
                for thing in made:
                    thing.data.transform(thing.matrix_world)
                    thing.matrix_world = Matrix.Identity(4)
                    bend(thing, lambda p: Vector((thick / 2 - p.y, p.z, -(p.x - thick / 2))))
                    tidy_way(thing)
            nodes["Stand" + name if stands else name] = made
    export(OUT + "books.glb", nodes)


def tidy_way(thing):
    """Turns faces outward again after a mirroring move."""
    if thing.data.polygons:
        grid = bmesh.new()
        grid.from_mesh(thing.data)
        bmesh.ops.recalc_face_normals(grid, faces=grid.faces)
        grid.to_mesh(thing.data)
        grid.free()


def roll(size, long, finish, at, turn, tail=0.0, seed=0, turns=4):
    """Cloth or leather rolled up along X, `size` across. `tail` is how much hangs off it in front."""
    path, steps = [], int(turns * 13)
    for i in range(steps + 1):
        t = i / steps
        a = -math.tau * turns * (1 - t) # The outer end comes off at the front, going down.
        r = size * (.1 + .4 * t) * (1 + .02 * math.sin(a * 3 + seed))
        path.append((math.sin(a + math.pi / 2) * r, math.cos(a + math.pi / 2) * r))
    if tail:
        z, y = path[-1]
        path += [(z + .002 + .003 * math.sin(k), y - tail * k / 4) for k in range(1, 5)]
    ends = [-.5, -.17, .17, .5]
    rows = [[[e * long + (.004 * math.sin(k * .55 + seed) if abs(e) == .5 else 0), size / 2 + y, z] for e in ends] for k, (z, y) in enumerate(path)]
    thing = surface(rows, finish, crease=70)
    modify(thing, "SOLIDIFY", thickness=size * .035, offset=0)
    paint(thing, finish)
    sharpen(thing, 70)
    return move([thing], at, turn)


def rack_rolls():
    """The rack's ten rolls of book cloth and leather, where the shelves of lib_bindery_rack hold them."""
    made = []
    colors = ("#2e2c2a", "#2b4270", "#6e2a24", "#a8764a", "#4a7264", "#c29a44", "#a9aeb0", "#5c3854", "#e0d3b4", "#5c6438")
    for i, (c, w) in enumerate(zip(colors, (.13, .12, .14, .15, .12, .11, .12, .11, .1, .1))):
        made += roll(w, .56, (LEATHER if i in (2, 3, 7) else CLOTH) + c, (-.3 if i < 5 else .3, .16 + (i % 5) * .255 - .005, 0), (0, (i * 3) % 5 - 2, 0), .05 + (i % 3) * .02, i)
        made += [tube([[(-.6 if i < 5 else 0), .16 + (i % 5) * .255 + w / 2 - .005, 0], [(0 if i < 5 else .6), .16 + (i % 5) * .255 + w / 2 - .005, 0]], .012, "#7a5630 r0.75", sides=8)]
    write("rack_rolls", {"Rolls": made}, .06, .6)


def island_rolls():
    """Eight rolls lying in the island bench, where lib_bindery_island has them."""
    made = []
    for i, c in enumerate(("#2b4270", "#6e2a24", "#4a7264", "#a8764a", "#2e2c2a", "#5c3854", "#c29a44", "#e0d3b4")):
        made += roll(.085, .8, (LEATHER if i in (1, 3) else CLOTH) + c, (-.85 + (i % 4) * .13 + (.03 if i > 3 else 0), .48 + (i // 4) * .078, -.05 + (i % 3) * .02), (0, 90, 0), 0, i, 3)
    write("island_rolls", {"Rolls": made}, .06, .6)


def logs():
    """Three pieces of firewood stacked, along Z, each 0.34 long."""
    made = log(.34, .11, (-.058, .034, 0), (0, 3, 0), 1) + log(.33, .1, (.052, .035, .006), (0, -4, 8), 2) + log(.32, .095, (-.004, .1, -.006), (0, 7, 176), 3) + log(.3, .05, (.012, .022, .03), (0, 15, 0), 4, False)
    write("logs", {"Logs": made}, .06, .6)


WOODS = {"red": "#a33a2c r0.45", "blue": "#2b4a86 r0.45", "yellow": "#c9963c r0.45", "green": "#4f7d5c r0.45", "bare": "#c79a62 r0.55", "dark": "#3a2a1e r0.6"}

BEASTS = { # Outlines of beasts looking to +X, a unit tall
    "elephant": [(-.62, .0), (-.44, .0), (-.42, .34), (-.2, .42), (.12, .42), (.14, .0), (.33, .0), (.34, .4), (.42, .5), (.5, .46), (.56, .3), (.55, .1), (.6, .02), (.7, .02), (.74, .08), (.68, .1), (.67, .32), (.66, .55), (.6, .74), (.5, .87), (.36, .93), (.24, .9), (.1, .95), (-.15, 1.0), (-.42, .96), (-.6, .82), (-.66, .6), (-.74, .4), (-.72, .38), (-.65, .5)],
    "lion": [(-.7, 0), (-.5, 0), (-.5, .08), (-.56, .12), (-.46, .36), (-.2, .4), (.2, .38), (.24, .0), (.46, 0), (.46, .07), (.39, .1), (.44, .4), (.56, .46), (.7, .5), (.78, .56), (.77, .68), (.72, .78), (.66, .92), (.5, 1.0), (.3, .97), (.16, .84), (-.1, .76), (-.45, .78), (-.62, .7), (-.7, .74), (-.84, .9), (-.98, .94), (-1.02, .86), (-.94, .82), (-.84, .76), (-.72, .56), (-.72, .3), (-.74, .1)],
    "giraffe": [(-.3, 0), (-.2, 0), (-.18, .36), (-.06, .4), (.1, .38), (.12, 0), (.21, 0), (.22, .42), (.28, .56), (.33, .74), (.37, .86), (.47, .86), (.52, .9), (.5, .95), (.4, .98), (.37, 1.04), (.33, 1.04), (.33, .98), (.27, .94), (.2, .74), (.12, .62), (-.12, .58), (-.26, .54), (-.32, .46), (-.36, .3), (-.34, .3), (-.3, .4)],
    "sheep": [(-.42, 0), (-.28, 0), (-.28, .26), (.1, .26), (.12, 0), (.26, 0), (.28, .3), (.4, .42), (.52, .46), (.66, .52), (.7, .62), (.62, .74), (.52, .84), (.42, .82), (.3, .88), (.12, .96), (-.06, .9), (-.22, .98), (-.4, .92), (-.52, .84), (-.64, .7), (-.6, .52), (-.52, .4), (-.44, .3)],
}


def beast(name, high, finish, detail):
    """A wooden toy beast sawn from a board, with its painting worn at the edges."""
    outline = [(x * high, y * high) for x, y in BEASTS[name]]
    smooth = [(p.x, p.y) for p in curve([(x, y, 0) for x, y in [*outline, outline[0]]], 2)][:-1]
    body = cut_out(smooth, .016 if high > .05 else .013, finish, r=.0022)
    tint(body, lambda p, c: detail(p / high, c))
    return body


def ark():
    """Noah's ark, painted and much handled, and who is still aboard. The deck runs along X."""
    away = Vector((3, 8, 1))
    hull = []
    for j, (y, long, wide, up) in enumerate(((0, .165, .026, .02), (.012, .195, .044, .02), (.04, .226, .058, .025), (.075, .245, .064, .034), (.092, .252, .066, .04), (.1, .252, .062, .04), (.093, .24, .054, .036))):
        ring = []
        for i in range(32):
            a = math.tau * i / 32
            c, n = math.cos(a), math.sin(a)
            x = long * math.copysign(abs(c) ** .8, c)
            z = wide * math.copysign(abs(n) ** .75, n) * (1 - .15 * abs(c) ** 6)
            ring.append([x, y + up * abs(c) ** 3 * (y / .1 + .2), z])
        hull.append(ring)
    made = [surface([list(reversed(r)) for r in hull], "#8a5a34 r0.5", closed=True, crease=50, caps=True)]
    tint(made[0], lambda p, c: Vector(kit._linear("#a33a2c" if p.y < .034 else "#9a6a3e")) * (.88 if abs((p.y * 70) % 1 - .5) < .12 else 1) * (1 + .22 * noise.noise(p / .02 + away)))
    made.append(box((.27, .088, .094), (0, .088, 0), "#d3bd8c r0.55", r=.003))
    tint(made[-1], lambda p, c: c * (1 + .12 * noise.noise(p / .03)))
    for s in (-1, 1): # A roof of two boards with a ridge
        made.append(box((.32, .007, .083), (0, .2015, s * .0335), "#a33a2c r0.5", r=.0022, turn=(s * 39, 0, 0)))
        for x in (-.09, .09):
            made += [box((.03, .032, .003), (x, .128, s * .0475), "#2b4a86 r0.5", r=.001), box((.036, .004, .006), (x, .125, s * .048), "#f0e4c4 r0.6", r=.001), box((.003, .032, .0045), (x, .128, s * .0478), "#f0e4c4 r0.6")]
        made.append(box((.04, .06, .003), (0, .097, s * .0475), "#3a2a1e r0.6", r=.001))
    gable = cut_out([(-.047, 0), (.047, 0), (0, .038)], .262, "#d3bd8c r0.55", at=(0, .1755, 0), turn=(0, 90, 0))
    made.append(gable)
    made.append(tube([[-.163, .2185, 0], [.163, .2185, 0]], .0055, "#8c2f24 r0.5", sides=8))
    ramp = box((.13, .006, .05), (0, 0, 0), "#c79a62 r0.55", r=.0015)
    slats = [box((.004, .003, .046), (-.05 + i * .02, .006, 0), "#8a6238 r0.6", r=.0008) for i in range(6)]
    move([ramp, *slats], (.262, .036, .0), (0, 0, -29))
    made += [ramp, *slats]
    dove = [cut_out([(-.02, .004), (-.008, 0), (.006, .001), (.014, .008), (.02, .0095), (.014, .014), (.006, .012), (-.002, .012), (-.012, .022), (-.012, .011)], .006, "#ece4d0 r0.6", r=.0015)]
    move(dove, (.05, .2235, 0))
    made += dove
    eye = lambda x, y, r: lambda p, c: Vector((.01, .01, .01)) if math.hypot(p.x - x, p.y - y) < r and abs(p.z) > .06 else c * (1 + .3 * noise.noise(p * 7 + away))
    lion = eye(.6, .74, .03)
    herd = [("elephant", .078, "#85888e r0.5", eye(.46, .72, .035), .355, .03, 6), ("elephant", .07, "#85888e r0.5", eye(.46, .72, .035), .46, -.025, -9),
            ("giraffe", .105, "#cf9a3e r0.5", lambda p, c: (Vector(kit._linear("#7a4a22")) if noise.noise(p * 9 + away) > .16 and p.y > .3 else c), .56, .03, 12),
            ("lion", .058, "#c98f3a r0.5", lambda p, c: lion(p, Vector(kit._linear("#7a4420")) if math.hypot(p.x - .4, p.y - .72) < .27 and p.x < .58 else c), .65, -.02, -4),
            ("sheep", .042, "#e6dcc4 r0.6", lambda p, c: Vector(kit._linear("#2c2622")) if p.x > .48 or p.y < .22 else c, .735, .02, 20)]
    for name, high, finish, detail, x, z, yaw in herd:
        thing = beast(name, high, finish, detail)
        made += move([thing], (x, 0, z), (0, yaw, 0))
    write("ark", {"Ark": made}, .04, .5)


def toys():
    """Building blocks and a top, on the shelf. The books beside them come from books()."""
    made = []
    face = ("A", "K", "O", "V", "S")
    inks = ("#a33a2c", "#2b4a86", "#4f7d5c", "#c9963c")
    for i in range(5):
        x, y, turn = .05 + (i % 3) * .06 + (i // 3) * .03, (i // 3) * .0505, (5, -4, 7, 12, -9)[i]
        ink = inks[i % 4] + " r0.55"
        block = [box((.05, .05, .05), (0, 0, 0), "#d9bd8c r0.6", r=.0035)]
        for side in range(4): # A painted frame and a letter on each side
            parts = [box((.042, .0025, .001), (0, y0, .0246), ink) for y0 in (.004, .0435)] + [box((.0025, .042, .001), (s * .01975, .004, .0246), ink) for s in (-1, 1)]
            parts.append(letter(face[(i + side) % 5], .03, inks[(i + side) % 4] + " r0.55", (0, .025, .0253)))
            block += move(parts, (0, 0, 0), (0, side * 90, 0))
        cap = [box((.042, .001, .0025), (0, .0497, s * .01975), ink) for s in (-1, 1)] + [box((.0025, .001, .042), (s * .01975, .0497, 0), ink) for s in (-1, 1)]
        block += cap
        made += move(block, (x, y, 0), (0, turn, 0))
    top = [lathe([(0, 0), (.0035, .004), (.006, .012), (.018, .024), (.042, .046), (.052, .06), (.053, .068), (.048, .076), (.03, .083), (.014, .088), (.009, .095), (.0075, .12), (.0095, .127), (.008, .134), (0, .136)], "#a33a2c r0.35", sides=30, crease=50)]
    tint(top[0], lambda p, c: Vector(kit._linear("#e0c479" if .052 < p.y < .06 or .078 < p.y < .083 else "#2b4a86" if .06 <= p.y < .07 else "#c79a62" if p.y > .09 or p.y < .02 else "#a33a2c")))
    move(top, (.5, .0095, 0), (0, 30, 57))
    made += top
    write("toys", {"Toys": made}, .03, .5)


def letter(text, high, finish, at):
    """A flat painted letter facing +Z, its middle at `at`."""
    words = bpy.data.curves.new("letter", "FONT")
    words.body = text
    words.font = bpy.data.fonts.load(str(next((ROOT / "art/fonts").rglob("*[Ss]erif*[Bb]old*.ttf"))), check_existing=True)
    words.size = high * 1.4
    words.align_x, words.align_y = "CENTER", "CENTER"
    words.resolution_u = 2
    thing = bpy.data.objects.new("letter", words)
    bpy.context.collection.objects.link(thing)
    bpy.context.view_layer.update()
    mesh = bpy.data.meshes.new_from_object(thing.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(thing)
    mesh.transform(Matrix.Rotation(math.pi / 2, 4, "X"))
    middle = (max(v.co.z for v in mesh.vertices) + min(v.co.z for v in mesh.vertices)) / 2
    mesh.transform(Matrix.Translation((0, 0, -middle)))
    return kit._add("letter", mesh, finish, at, smooth=False)


def train():
    """The toy train's engine, one wagon and one block for a letter. Wheels stand on y = 0.008, and the engine faces -X."""
    def wheels(x, wide=.0125, spokes=True):
        made = []
        for s in (-1, 1):
            tyre = lathe([(0, 0), (.004, 0), (.004, .002), (.0085, .002), (.0095, .0), (.0125, 0), (.0128, .001), (.0128, .005), (.0118, .006), (0, .006)][::-1] if False else [(0, 0), (.0118, 0), (.0128, .001), (.0128, .005), (.012, .006), (.0095, .006), (.0088, .0045), (.0045, .0045), (.004, .0065), (0, .007)], "#a33a2c r0.45", sides=18, crease=30)
            move([tyre], (0, 0, 0), (s * 90, 0, 0))
            made += move([tyre], (x, .0208, s * .0245))
        made.append(tube([[x, .0208, -.024], [x, .0208, .024]], .0025, "#8a6238 r0.6", sides=6))
        return made
    blue, red, gold, black = "#2b4a86 r0.4", "#a33a2c r0.4", "#c9a04a r0.4", "#1b1a19 r0.45"
    engine = [box((.09, .012, .046), (0, .022, 0), blue, r=.003), *wheels(-.03), *wheels(.0), *wheels(.03)]
    boiler = [lathe([(0, 0), (.017, 0), (.0195, .002), (.0195, .012), (.0203, .013), (.0203, .016), (.0195, .017), (.0195, .034), (.0203, .035), (.0203, .038), (.0195, .039), (.0195, .058), (0, .058)], red, sides=22, crease=30)]
    tint(boiler[0], lambda p, c: Vector(kit._linear("#c9a04a")) if math.hypot(p.x, p.z) > .0199 else c)
    move(boiler, (.014, .052, 0), (0, 0, 90))
    engine += boiler + [lathe([(0, 0), (.0065, 0), (.006, .014), (.0085, .02), (.0105, .025), (.009, .027), (0, .027)], black, at=(-.031, .069, 0), sides=16), lathe([(0, 0), (.0065, 0), (.007, .004), (.005, .01), (.002, .013), (0, .0135)], gold, at=(-.01, .07, 0), sides=14)]
    cab = cut_out(rounded(.034, .052, .003, 0, .026, 2), .044, blue, r=.0015, holes=[rounded(.018, .017, .004, 0, .035, 3)])
    engine += move([cab], (.029, .033, 0)) + [box((.0035, .05, .042), (.0135, .0335, 0), blue, r=.001)]
    roof = surface([[[x, .0865 + .006 * math.cos(z / .028 * 1.35) + h, z] for z in [-.028 + i * .007 for i in range(9)]] for x, h in ((.05, 0), (.005, 0))], gold, crease=60)
    modify(roof, "SOLIDIFY", thickness=.0035, offset=1)
    engine += [paint(roof, gold), box((.004, .008, .05), (-.0465, .024, 0), red, r=.0015), *[lathe([(0, 0), (.0045, 0), (.0055, .003), (0, .0035)], gold, at=(-.0485, .028, s * .016), turn=(0, 0, 90), sides=12) for s in (-1, 1)]]
    wagon = [box((.076, .009, .05), (0, .0265, 0), "#c79a62 r0.55", r=.002), *[box((.076, .004, .003), (0, .0345, s * .0235), "#a8743c r0.55", r=.001) for s in (-1, 1)], *wheels(-.024), *wheels(.024),
             tube([[-.036, .029, 0], [-.044, .029, 0], [-.0485, .031, 0], [-.049, .036, 0]], .0014, "#8f9498 r0.4 m0.8", sides=5), lathe([(0, 0), (.0032, 0), (.0032, .002), (0, .0024)], "#8f9498 r0.4 m0.8", at=(.0365, .03, 0), turn=(0, 0, -90), sides=8)]
    block = [box((.052, .052, .052), (0, -.026, 0), "#d9bd8c r0.6", r=.004)]
    for side in range(4):
        rim = [box((.044, .002, .0008), (0, y, .0257), "#ffffff r0.62") for y in (-.0225, .0205)] + [box((.002, .045, .0008), (s * .021, -.0225, .0257), "#ffffff r0.62") for s in (-1, 1)]
        if side:
            rim = []
        block += move(rim, (0, 0, 0), (0, side * 90, 0))
    for things in (engine, wagon, block):
        shade(things, .025, .5)
    export(OUT + "train.glb", {"Engine": engine, "Wagon": wagon, "Block": block})


def small_rag():
    """The finisher's rag, crumpled. 0.08 across."""
    write("rag", {"Rag": cloudy([rag(.085, .02, CLOTH + "#c9bfa6", (0, .003, 0), 4, parts=(7, 18))], .3, .02, 1)}, .02, .6)


def log_basket():
    """A basket woven of willow with firewood standing in it. 0.4 across."""
    made = []
    sides = 28
    rows = []
    for j in range(13): # Woven over and under the stakes
        y = j * .0245
        r = .155 + .035 * (y / .3)
        rows += [[[(r + (.0055 * (1 if (i + j) % 2 else -1) if 0 < j < 12 else 0) + d) * math.cos(math.tau * i / sides), y + h, (r + (.0055 * (1 if (i + j) % 2 else -1) if 0 < j < 12 else 0) + d) * math.sin(math.tau * i / sides)] for i in range(sides)] for h, d in ((-.008, -.002), (0, .003), (.008, -.002))]
    side = surface(rows, "#8c6538 r0.8", closed=True, crease=80)
    modify(side, "SOLIDIFY", thickness=.008, offset=-1)
    paint(side, "#8c6538 r0.8")
    made.append(side)
    made += [tube([[(r + .003 * math.cos(i * 1.6 + k)) * math.cos(math.tau * i / 28), y + .003 * math.sin(i * 1.6 + k), (r + .003 * math.cos(i * 1.6 + k)) * math.sin(math.tau * i / 28)] for i in range(29)], .0075, "#7a5630 r0.8", sides=6, caps=False) for r, y, k in ((.19, .302, 0), (.189, .31, 2), (.157, .004, 1))]
    made.append(lathe([(0, .004), (.15, .004), (.15, .012), (0, .012)], "#6a4a2c r0.9", sides=20))
    for s in (-1, 1):
        made.append(tube([[s * .188, .29, -.05], [s * .2, .35, -.04], [s * .203, .37, 0], [s * .2, .35, .04], [s * .188, .29, .05]], .008, "#7a5630 r0.8", sides=8, smooth=3))
    for i, (x, z, long, thick, lean, way) in enumerate(((-.07, -.03, .46, .1, 6, 200), (.05, -.06, .42, .11, 5, 130), (.07, .05, .48, .1, -7, 40), (-.03, .07, .4, .1, -6, 330), (0, .0, .5, .085, 2, 80))):
        made += log(long, thick, (x, .02 + long / 2, z), (90 + lean, way, 0), i + 3, i != 4)
    cloudy(made[:1], .5, .03, 1)
    write("log_basket", {"Basket": made}, .06, .6)


def round_stool(file, seat, foot, pad_y, hide, OAK, thick=.017, wide=.178, ring=.23):
    """A stool with turned, splayed legs, a brass foot ring and a buttoned leather pad."""
    made = [lathe([(0, pad_y - .034), (wide - .02, pad_y - .034), (wide - .004, pad_y - .028), (wide, pad_y - .017), (wide - .004, pad_y - .006), (wide - .012, pad_y), (0, pad_y)], OAK, sides=28, crease=50)]
    high = pad_y - .03
    for i in range(4):
        a = math.radians(45 + 90 * i)
        made.append(leg([.1 * math.cos(a), high, .1 * math.sin(a)], [foot * math.cos(a), 0, foot * math.sin(a)], OAK, thick, 10, ((0, .7), (.03, .85), (.28, 1.05), (.33, .8), (.36, 1.1), (.42, 1.1), (.46, .8), (.8, 1.05), (.86, .75), (.9, 1.0), (1, .9))))
    r = .1 + (foot - .1) * (1 - ring / high)
    made.append(tube([[r * math.cos(math.tau * i / 28), ring, r * math.sin(math.tau * i / 28)] for i in range(29)], .0075, BRASS, sides=8, caps=False))
    spots = [(0, 0)] + [(wide * .48 * math.cos(math.radians(d)), wide * .48 * math.sin(math.radians(d))) for d in range(0, 360, 60)]
    made += pad(wide - .012, seat - pad_y, LEATHER + hide, LEATHER + hide, (0, pad_y - .001, 0), 30, spots, BRASS, seed=4)
    made.append(lathe([(wide - .013, pad_y - .003), (wide - .0095, pad_y + .006), (wide - .0095, pad_y + (seat - pad_y) * .4)], LEATHER + hide, sides=30))
    made.append(nails([((math.cos(a) * (wide - .0095), pad_y + .006, math.sin(a) * (wide - .0095)), (math.cos(a), 0, math.sin(a))) for a in [math.tau * i / 30 for i in range(30)]], BRASS, .005, 5))
    write(file, {"Stool": made}, .1, .6)


def rare_stool():
    """A low reading stool in lapis leather. Its pad is 0.52 up."""
    round_stool("rare_stool", .522, .17, .474, "#5a3524", DARK, ring=.2)


def booth_stool():
    """A stool for the listening booths, 0.31 across. Its pad is 0.51 up."""
    round_stool("booth_stool", .512, .15, .464, "#1a2c54", DARK, .015, .155, .16)


def maps_stool():
    """A tall stool for the map tables. Its pad is 0.68 up."""
    round_stool("maps_stool", .684, .19, .634, "#1a2c54", OAK, ring=.24)


def window_pillows():
    """The same pillow as seat_pillow in the stairs' colors, and a flat one for a chair."""
    for name, color, edge in (("sage", "#5c7f73", "#c9b27a"), ("gold", "#b58d42", "#33508c")):
        start()
        made = pillow((.36, .14, .34), CLOTH + color, CLOTH + edge, parts=14, boxed=.25, seed=len(name) + 2)
        move(made, (0, 0, 0), (76, 0, 0))
        move(made, (0, .16, -.03))
        write("seat_pillow_" + name, {"Pillow": made}, .1, .5)


def boat_cushions():
    """The six cushions in the reading boat, where children_boat.gd wants them: 0 is the hull's middle on the floor."""
    made = []
    for i, (wide, high, deep, x, y, z, color, edge, yaw) in enumerate(((.62, .15, .62, 0, .29, .72, "#96413a", "#d9c99c", 0), (.56, .14, .52, 0, .26, .12, "#30508a", "#c9b27a", 6), (.54, .14, .42, 0, .27, -.24, "#b58d42", "#33508c", -5))):
        made += pillow((wide, high, deep), CLOTH + color, CLOTH + edge, (x, y - high / 2, z), yaw, 11, .6, CLOTH + edge, i + 11)
    for i, (wide, high, x, y, z, color, edge, yaw) in enumerate(((.44, .36, .03, .5, 1.13, "#c4a25a", "#96413a", 7), (.32, .32, -.3, .42, .98, "#5c7f73", "#d9c99c", 34), (.34, .32, .33, .42, .42, "#7d567a", "#c9b27a", -75))):
        one = pillow((wide, .14, high), CLOTH + color, CLOTH + edge, parts=10, boxed=.25, seed=i + 21)
        move(one, (0, 0, 0), (76, 0, 0))
        made += move(one, (x, y, z), (0, yaw, 0))
    write("boat_cushions", {"Cushions": cloudy(made, .1, .07, 2)}, .1, .6)


def bench_pad(file, wide, deep, high, finish, edge, sits, buttons=True, plain=False):
    """A long boxed pad for a bench, corded at both edges, with a row of buttons and hollows where people sit.
    `plain` is made with fewer faces, for a big room with much to draw."""
    spots = [(((i + .5) / sits / 2 - .5) * wide, z * deep * .19) for i in range(sits * 2) for z in (-1, 1)] if buttons else []
    near = lambda places, half: [(p + d) / half for p in sorted(set(places)) for d in ((-.03, 0, .03) if plain else (-.035, -.015, 0, .015, .035))]
    fill = lambda n, taken: [x for x in [i / n * 2 - 1 for i in range(1, n)] if all(abs(x - t) > .5 / n for t in taken)]
    cols, rows_ = near([p[0] for p in spots], wide / 2), near([p[1] for p in spots], deep / 2)
    us = sorted([-1, -.992, -.97, *cols, *fill(round(wide / (.16 if plain else .1)), cols), .97, .992, 1])
    vs = sorted([-1, -.97, -.9, -.78, *rows_, *fill(6, rows_)[1:-1], .78, .9, .97, 1])
    def top(u, v):
        x, z = u * wide / 2, v * deep / 2
        full = (max(0, 1 - abs(u) ** 60) * max(0, 1 - v ** 10)) ** .5
        y = high * (.72 + .28 * full)
        for i in range(sits):
            y -= high * .1 * math.exp(-((x - ((i + .5) / sits - .5) * wide) / .15) ** 2 - (z / .14) ** 2)
        for a, b in spots:
            y -= high * .34 * math.exp(-((x - a) ** 2 + (z - b) ** 2) / .026 ** 2)
        if spots: # Pleats run across from button to button.
            y -= high * .13 * max(math.exp(-((x - a) / .012) ** 2) for a, b in spots) * full
        return [x, y + .002 * noise.noise(Vector((x / .05, z / .05, 1))), z]
    made = [surface([[top(u, v) for u in us] for v in reversed(vs)], finish, crease=80)]
    ring = [(u, 1) for u in us] + [(1, v) for v in reversed(vs)][1:] + [(u, -1) for u in reversed(us)][1:] + [(-1, v) for v in vs][1:-1]
    def side(u, v, h, out):
        x, y, z = top(u, v)
        return [x + (out if u == 1 else -out if u == -1 else 0), y * h, z + (out if v == 1 else -out if v == -1 else 0)]
    made.append(surface([[side(u, v, h, o) for u, v in ring] for h, o in ((0, -.004), (.12, 0), (.5, .004), (1, 0))], finish, closed=True, crease=80))
    for h in ((1,) if plain else (.12, 1)): # Cords
        made.append(tube([side(u, v, h, .002) for u, v in [*ring, ring[0]]], .0038, edge, sides=4, caps=False))
    for a, b in spots:
        made.append(lathe([(0, 0), (.009, .001), (.0095, .004), (.005, .007), (0, .0075)], edge, at=(a, top(a * 2 / wide, b * 2 / deep)[1] - .001, b), sides=7))
    write(file, {"Pad": cloudy(made, .14, .12, 6)}, .06, .5)


def bench_pads():
    """Pads for the hall's benches, the stone bench on the stairs, and the two window seats."""
    navy = LEATHER + "#1a2c54"
    for name, wide, deep, high, finish, edge, sits in (("hall", 1.84, .46, .075, navy, LEATHER + "#10192e", 3), ("stone", 1.3, .38, .034, navy, LEATHER + "#10192e", 2),
            ("window", 1.6, .5, .09, CLOTH + "#30508a", CLOTH + "#c9b27a", 2), ("stacks", 1.44, .4, .07, navy, LEATHER + "#10192e", 2)):
        start()
        bench_pad("bench_pad_" + name, wide, deep, high, finish, edge, sits)


def daybed_things():
    """What is on the daybed: a bolster at the right end, and a blanket thrown across the left with a fringe. The bed's top is at 0."""
    made = []
    rows = []
    for t, r in ((-1, .2), (-.99, .6), (-.95, .86), (-.86, .97), (-.6, 1), (-.2, .985), (.2, .985), (.6, 1), (.86, .97), (.95, .86), (.99, .6), (1, .2)):
        ring = []
        for i in range(26):
            a = math.tau * i / 26
            gather = 1 + (.05 * math.cos(a * 13) if abs(t) > .9 else .012 * noise.noise(Vector((math.cos(a) * 3, math.sin(a) * 3, t * 4))))
            rr = .098 * r * gather
            y = .092 + rr * math.sin(a) * (.92 if math.sin(a) < 0 else 1.0)
            ring.append([.7 + rr * math.cos(a), y - .012 * math.exp(-(t / .35) ** 2) * max(0, math.sin(a)), t * .3])
        rows.append(ring)
    made.append(surface(rows, CLOTH + "#30508a", closed=True, crease=80, caps=True))
    for s in (-1, 1):
        made.append(lathe([(0, 0), (.02, .001), (.021, .006), (.012, .012), (0, .013)], CLOTH + "#c9b27a", at=(.7, .092, s * .298), sides=10, turn=(s * 90, 0, 0)))
        made.append(tube([[.7 + .094 * math.cos(math.tau * i / 26), .092 + .093 * math.sin(math.tau * i / 26), s * .272] for i in range(27)], .005, CLOTH + "#c9b27a", sides=4, caps=False))

    def cloth(u, v): # A throw .7 along the bed, hanging over the front
        across = u * .34 + .05 * noise.noise(Vector((v * 2.2, 3.1, .5)))
        along = -.4 + v * .98
        fold = .012 * abs(noise.noise(Vector((u * 5 + 1.3, v * 2.0, .7)))) + .007 * math.sin(u * 9 + v * 3)
        if along < .4:
            return Vector((-.5 + across, .010 + fold + .012 * max(0, noise.noise(Vector((u * 2, v * 3, 9)))), along))
        over = along - .4
        bend_ = min(1, over / .05)
        return Vector((-.5 + across * (1 + .06 * over), .010 + fold * (1 - bend_) - over * .97 * bend_, .4 + .022 * bend_ + (fold * 1.6 + .014 * math.sin(u * 12 + 1)) * bend_))
    parts = (30, 26)
    throw = surface([[cloth(i / parts[1] * 2 - 1, j / parts[0]) for i in range(parts[1] + 1)] for j in range(parts[0], -1, -1)], CLOTH + "#5c7f73", crease=80)
    modify(throw, "SOLIDIFY", thickness=.006, offset=1)
    paint(throw, CLOTH + "#5c7f73")
    stripe = Vector(kit._linear("#d9c99c"))
    tint(throw, lambda p, c: stripe if (.02 < p.y + .155 < .032 or .05 < p.y + .155 < .062) and p.z > .39 or (-.31 < p.z < -.298 or -.28 < p.z < -.268) else c)
    made.append(throw)
    for i in range(24): # The fringe
        p = cloth((i + .5) / 12 - 1, 1)
        made.append(tube([p, p + Vector((.004 * math.sin(i * 2), -.02, .003)), p + Vector((.008 * math.sin(i * 3), -.045, .002))], .0032, CLOTH + "#d9c99c", sides=4))
    write("daybed_things", {"Bedding": cloudy(made, .12, .08, 4)}, .1, .5)


def yarn_basket():
    """A willow basket 0.3 high with balls of wool and a pair of needles."""
    made, rows, sides = [], [], 22
    for j in range(11):
        y, r = j * .027 + .004, .108 + .03 * j / 10
        rows += [[[(r + (.005 * (1 if (i + j) % 2 else -1) if 0 < j < 10 else 0) + d) * math.cos(math.tau * i / sides), y + h, (r + (.005 * (1 if (i + j) % 2 else -1) if 0 < j < 10 else 0) + d) * math.sin(math.tau * i / sides)] for i in range(sides)] for h, d in ((-.008, -.002), (.006, .003))]
    side = surface(rows, "#9a7446 r0.8", closed=True, crease=80)
    modify(side, "SOLIDIFY", thickness=.006, offset=-1)
    paint(side, "#9a7446 r0.8")
    made += cloudy([side], .5, .03, 1)
    for r, y in ((.139, .284), (.109, .005)):
        made.append(tube([[r * math.cos(math.tau * i / 28), y, r * math.sin(math.tau * i / 28)] for i in range(29)], .007, "#80592f r0.8", sides=6, caps=False))
    for n, (x, y, z, r, c) in enumerate(((.045, .2, .035, .062, "#e4d9bd"), (-.055, .215, .025, .058, "#30508a"), (.0, .235, -.055, .06, "#96413a"), (.0, .14, .0, .07, "#e4d9bd"))):
        ball = lathe([(r * math.sin(math.pi * k / 10), r - r * math.cos(math.pi * k / 10)) for k in range(11)], CLOTH + c, at=(x, y - r, z), sides=16, crease=80)
        made.append(ball)
        if n == 3: continue
        pick = random.Random(n)
        for w in range(5): # Wound round it, this way and that
            axis = Vector((pick.uniform(-1, 1), pick.uniform(-1, 1), pick.uniform(-1, 1))).normalized()
            a = axis.orthogonal().normalized(); b_ = axis.cross(a); off = pick.uniform(-.45, .45)
            made.append(tube([Vector((x, y, z)) + (a * math.cos(math.tau * i / 11) + b_ * math.sin(math.tau * i / 11)) * r * math.sqrt(1 - off * off) * 1.01 + axis * off * r for i in range(12)], .0032, CLOTH + c, sides=4, caps=False))
    for x0, z0, x1, z1 in ((.0, -.05, .1, .02), (.02, -.06, -.07, .06)):
        made.append(tube([[x0, .22, z0], [x1, .42, z1]], .0028, "#c79a55 r0.4", sides=6))
        made.append(lathe([(0, 0), (.006, .003), (.006, .008), (0, .011)], "#1c2f58 r0.4", at=(x1, .416, z1), sides=8))
    write("yarn_basket", {"Basket": made}, .05, .6)


def main():
    known = {k: v for k, v in globals().items() if callable(v) and getattr(v, "__module__", "") == "__main__" and v.__doc__ and k not in ("bench_pad", "round_stool", "club", "main", "beast", "letter", "roll", "tidy_way")}
    known |= {"hall_armchair": hall_armchair, "maps_armchair": maps_armchair}
    for name in sys.argv[1:] or known:
        start()
        known[name]()


if __name__ == "__main__":
    main()
