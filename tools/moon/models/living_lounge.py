#!/usr/bin/env python3
"""Where the crew of the moon base eats and sits: table, shell chairs, lamp, sofa, record cabinet, dividers, games.

  python3 tools/moon/models/living_lounge.py [folder for pictures | -] [only this group]
"""
from living_kit import *

DARK_TEAK = (.27, .14, .075)


def pedestal(top, foot, tall, neck=.026, finish=CREAM):
    """The one foot of a tulip chair or table. Its edge is high enough to stand out of a rug."""
    return lathe([(0, 0), (foot, 0), (foot + .004, .004), (foot + .004, .014), (foot, .018), (foot * .8, .025), (foot * .5, .038), (foot * .28, .064), (foot * .17 + .008, .12), (neck, .22), (neck, tall * .7), (neck * 1.25, tall * .82), (top * .5, tall * .94), (top, tall - .008), (top, tall)], finish, sides=40, crease=60)


def shell_chair(color, seat):
    """A molded shell with a rolled rim, a buttoned pad and a swiveling foot. The seat is at .47."""
    n, rows = 40, 14
    dots, faces = [game(0, .4, 0)], []
    def at(around, out):
        t = around * math.tau
        front = .5 + .5 * math.cos(t)
        k = min(1, max(0, (front - .12) / .76))
        rim = .42 + (.045 - .42) * k * k * (3 - 2 * k)
        wide, rise = min(out / .62, 1), max(out - .5, 0) / .5
        reach = wide * (1 + .16 * rise)
        curl = .012 * max(0, out - .94) / .06
        return (math.sin(t) * (.265 * reach + curl), .4 + .05 * wide * wide + rim * rise ** 1.35 - curl * .4, math.cos(t) * (.25 * reach + curl))
    for r in range(1, rows + 1):
        dots += [game(*at(i / n, r / rows)) for i in range(n)]
    faces += [(0, 1 + i, 1 + (i + 1) % n) for i in range(n)]
    for r in range(rows - 1):
        faces += [(1 + r * n + i, 1 + (r + 1) * n + i, 1 + (r + 1) * n + (i + 1) % n, 1 + r * n + (i + 1) % n) for i in range(n)]
    mesh = bpy.data.meshes.new("shell")
    mesh.from_pydata(dots, [], faces)
    shell = kit._add("shell", mesh, color)
    tidy(shell)
    modify(shell, "SOLIDIFY", thickness=.011, offset=0)
    shell.data.shade_smooth()
    made = [shell, pedestal(.075, .215, .402), lathe([(.045, .385), (.05, .39), (.05, .4), (.03, .41)], CHROME, sides=20)]
    pad = lathe([(0, .44), (.17, .442), (.2, .452), (.207, .464), (.2, .476), (.17, .485), (.1, .488), (.03, .482), (0, .476)], "#ffffff", sides=40, crease=80)
    pad = bend(pad, lambda p: Vector((p.x, p.y + .02 * max(0, -p.z / .2) ** 2, p.z + .012)))
    made += [cloth(pad, seat)]
    ring_ = [(.207 * math.sin(a), .464 + .02 * max(0, -math.cos(a)) ** 2, .207 * math.cos(a) + .012) for a in (math.tau * i / 40 for i in range(41))]
    made += [cloth(tube(ring_, .0042, "#ffffff", sides=6), tuple_dark(seat, .8)), cloth(lathe([(.012, 0), (.009, .005), (0, .006)], "#ffffff", (0, .476, .012), sides=12), tuple_dark(seat, .8))]
    return shade(made, .06, .4)


@group
def chairs():
    out = {"chair_mustard": shell_chair("#c99a36 r0.3", AVOCADO), "chair_avocado": shell_chair("#73803c r0.3", MUSTARD), "chair_rust": shell_chair("#a84e2a r0.3", "#c4922c"), "chair_cream": shell_chair("#ebe5d4 r0.3", RUST)}
    # The lamp over the table: spun metal, white inside, with a slotted cap. y 0 is its lower edge.
    lamp = [lathe([(.3, 0), (.304, .003), (.302, .008), (.27, .06), (.21, .115), (.13, .158), (.065, .18), (.05, .186), (.046, .22), (.03, .235), (.012, .24), (.01, .262), (.004, .27)], "#d2701e r0.3", sides=48, crease=50), lathe([(.004, .222), (.044, .19), (.125, .152), (.205, .11), (.264, .057), (.296, .004), (.3, 0)], "#f6ecd2 r0.5 g0.35", sides=48), lathe([(.02, .19), (.022, .15), (.018, .11)][::-1], CHROME, sides=16)]
    lamp += [box((.004, .02, .012), (.047 * math.cos(a), .194, .047 * math.sin(a)), HOLE, turn=(0, -math.degrees(a), 0)) for a in (math.tau * i / 10 for i in range(10))]
    out["pendant"] = shade(lamp, .03, .3)
    spots = {"chair_mustard": (0, 0), "chair_avocado": (.7, 0)}
    for i, name in enumerate(out):
        for one in out[name]: one["row"] = i
    return {"parts_lounge": (out, False)}, (.7, 1.2, 1.5), (0, .4, 0)


@group
def table():
    a, c = 1.42, .84
    top = flat([(a * math.copysign(abs(math.cos(t)) ** .82, math.cos(t)), c * math.copysign(abs(math.sin(t)) ** .82, math.sin(t))) for t in (math.tau * i / 72 for i in range(72))], .026, .735, "#ffffff", .003)
    band = [((a + .001) * math.copysign(abs(math.cos(t)) ** .82, math.cos(t)), .721, (c + .001) * math.copysign(abs(math.sin(t)) ** .82, math.sin(t))) for t in (math.tau * i / 72 for i in range(73))]
    made = [wood(top, TEAK, "x"), brushed(tube(band, .0085, "#ffffff", sides=8))]
    made += [laminate(flat([((a - .06) * math.cos(t), (c - .06) * math.sin(t)) for t in (math.tau * i / 48 for i in range(48))], .012, .7085, "#ffffff"), "#d8cfb8")]
    for x in (-.55, .55):
        made += held([pedestal(.2, .33, .7, .042), lathe([(.2, .688), (.21, .692), (.21, .7)], CHROME, sides=36)], (x, 0, 0))
    return {"table": ({"body": shade(made, .06, .35)}, True)}, (1.4, 1.9, 2.6), (0, .4, 0)


@group
def sofa():
    made, w = [], 1.9
    # A teak frame of rounded bars with paddle arms.
    made += [wood(tube([(-w / 2 + .05, .215, z), (w / 2 - .05, .215, z)], .017, "#ffffff", sides=12), TEAK, "x") for z in (-.3, .33)]
    made += [board((w - .14, .012, .62), (0, .222, .01), DARK_TEAK, .003, along="x"), wood(tube([(-w / 2 + .05, .74, -.37), (w / 2 - .05, .74, -.37)], .015, "#ffffff", sides=12), TEAK, "x")]
    for s in (-1, 1):
        x = s * (w / 2 - .03)
        made += [wood(tube([(x + s * .012, 0, .36), (x, .22, .335), (x, .555, .32)], .0165, "#ffffff", sides=12, smooth=2), TEAK, "y"), wood(tube([(x + s * .012, 0, -.33), (x, .24, -.31), (x, .5, -.33), (x, .76, -.38)], .0165, "#ffffff", sides=12, smooth=3), TEAK, "y"), wood(tube([(x, .215, -.31), (x, .215, .335)], .014, "#ffffff", sides=10), TEAK, "z")]
        arm = flat([(-.034, -.35), (.034, -.35), (.04, -.1), (.044, .2), (.04, .33), (.024, .375), (0, .385), (-.024, .375), (-.04, .33), (-.044, .2), (-.04, -.1)], .026, .578, "#ffffff", .009)
        made.append(wood(held([arm], (x, 0, 0))[0], TEAK, "z"))
        made.append(lathe([(.011, 0), (.012, .02)], "#b08d4a r0.3 m0.9", (x + s * .012, 0, .36), sides=12))
    made += [wood(tube([(x, .235, -.33), (x, .5, -.345), (x, .735, -.375)], .008, "#ffffff", sides=8), TEAK, "y") for x in (-.75 + .125 * i for i in range(13))]
    # Three seats and three backs, corded and buttoned.
    for i in range(3):
        x = (i - 1) * .595
        made += seat_cushion(.588, .135, .64, (x, .315, .03), "#a8512e", (-1, 0, 0), .2, button=True)
        made += seat_cushion(.585, .125, .42, (x, .585, -.245), "#a8512e", (77, 0, 0), .4, button=True)
    made += seat_cushion(.4, .11, .38, (.68, .56, -.06), "#c4922c", (62, -14, 0), .8, button=True) + seat_cushion(.36, .1, .34, (-.7, .55, -.07), "#6f7a3a", (64, 18, 0), .8)
    # A throw over the end of it.
    throw = sheet((.42, .95), "#ffffff", parts=(12, 34))
    path = [(-.44, .3), (-.425, .55), (-.38, .775), (-.31, .77), (-.25, .7), (-.18, .55), (-.13, .42), (0, .4), (.2, .398), (.34, .385), (.375, .33), (.38, .2)]
    def lay_(p):
        t = (p.z / .95 + .5) * (len(path) - 1)
        i = min(int(t), len(path) - 2)
        z, y = (path[i][k] * (1 - t + i) + path[i + 1][k] * (t - i) for k in (0, 1))
        return Vector((p.x * (1 + .04 * math.sin(t * 2)) - .15, y + .018 + .006 * math.sin(p.x * 40 + t), z + .004 * math.sin(p.x * 31)))
    bend(throw, lay_)
    modify(throw, "SOLIDIFY", thickness=.007, offset=1)
    throw.data.shade_smooth()
    tone = [Vector(kit._linear(c)) for c in ("#e6d9b6", "#8a5a34", "#e6d9b6", "#c4922c")]
    cloth(throw, "#e6d9b6")
    tint(throw, lambda p, c: tone[int((p.x + .5) * 26) % 4])
    made.append(throw)
    return {"sofa": ({"body": shade(made, .08, .45)}, True)}, (1.3, 1.5, 2.6), (0, .4, 0)


@group
def lounge_chair():
    made, w = [], .72
    for s in (-1, 1):
        x = s * (w / 2 - .02)
        made += [wood(tube([(x + s * .01, 0, .33), (x, .3, .3), (x, .54, .27)], .0155, "#ffffff", sides=12, smooth=2), TEAK, "y"), wood(tube([(x + s * .01, 0, -.42), (x, .22, -.3), (x, .52, -.2)], .0155, "#ffffff", sides=12, smooth=2), TEAK, "y"), wood(tube([(x - s * .03, .3, .33), (x - s * .03, .24, -.2), (x - s * .03, .52, -.36), (x - s * .03, .94, -.5)], .015, "#ffffff", sides=12, smooth=4), TEAK, "y")]
        arm = flat([(-.03, -.3), (.03, -.3), (.042, .1), (.038, .28), (.02, .325), (-.02, .325), (-.038, .28), (-.042, .1)], .024, .562, "#ffffff", .008)
        made.append(wood(held([arm], (x, 0, 0))[0], TEAK, "z"))
    made += [wood(tube([(-w / 2 + .03, y, z), (w / 2 - .03, y, z)], .012, "#ffffff", sides=10), TEAK, "x") for y, z in ((.29, .3), (.262, .0), (.26, -.18), (.5, -.35), (.7, -.422), (.92, -.493))]
    made += seat_cushion(.6, .12, .58, (0, .355, .06), "#6f7a3a", (5, 0, 0), .25, button=True) + seat_cushion(.6, .11, .62, (0, .69, -.315), "#6f7a3a", (72, 0, 0), .35, button=True)
    return {"lounge_chair": ({"body": shade(made, .08, .45)}, True)}, (1.1, 1.3, 1.9), (0, .45, 0)


@group
def low_table():
    a, c = .56, .33
    top = flat([(c * math.cos(t), a * math.sin(t)) for t in (math.tau * i / 48 for i in range(48))], .024, .394, "#ffffff", .008)
    made = [wood(top, TEAK, "z"), board((.3, .012, .62), (0, .2, 0), TEAK, .005, along="z")]
    for sx in (-1, 1):
        for sz in (-1, 1):
            made += turned_leg((sx * .17, 0, sz * .32), .372, (sx * .05, sz * .07))
        made.append(wood(tube([(sx * .165, .206, -.35), (sx * .165, .206, .35)], .006, "#ffffff", sides=8), TEAK, "z"))
    # Magazines below, an ash tray for nuts and a mug on top.
    for i, color in enumerate(("#a0482a", "#d8cba8", "#6f7a3a", "#33485a")):
        made += [box((.2, .006, .27), (0 + .01 * (i % 2), .213 + i * .0065, .06 + .012 * (i % 3)), color + " r0.5", turn=(0, 6 * i - 9, 0), r=.0015, steps=1)]
    made += [lathe([(0, 0), (.05, 0), (.075, .012), (.095, .036), (.0925, .038), (.07, .016), (0, .009)], "#d2701e r0.3", (.03, .395, -.27), sides=28)]
    made += [lathe([(0, -.006), (.006, -.003), (.007, 0), (.005, .005), (0, .007)], "#a8743c r0.5", (.03 + .035 * math.cos(i * 2.4) * (i % 4) / 3, .409 + .002 * (i % 3), -.27 + .035 * math.sin(i * 2.4) * (i % 4) / 3), (30 * i, 50 * i, 0), sides=7) for i in range(16)]
    made += mug((-.12, .395, -.16), CREAM, 50, 1.1)
    return {"low_table": ({"body": shade(made, .06, .4)}, True)}, (.9, .9, 1.2), (0, .22, 0)


@group
def records():
    """The cabinet, from .32 to .955. The lid is apart, its hinge at the origin."""
    made, w = [], 1.36
    made += [board((w, .022, .44), (0, .32, 0), TEAK, .004, along="x"), *[board((.022, .635, .44), (s * (w / 2 - .011), .32, 0), TEAK, .004, along="y") for s in (-1, 1)], board((w - .03, .6, .012), (0, .335, -.208), DARK_TEAK, .001, along="x"), board((w, .1, .018), (0, .845, .211), TEAK, .003, along="x"), board((w - .04, .016, .4), (0, .66, 0), DARK_TEAK, .002, along="x"), board((.018, .27, .4), (.082, .67, 0), TEAK, .002, along="y")]
    # The deck, with a mat, a strobe ring, knobs and a cue light.
    made += [brushed(box((.7, .012, .39), (-.29, .813, 0), "#ffffff", r=.003)), lathe([(.17, 0), (.17, .006), (.163, .014), (.16, .016), (0, .016)], CHAR, (-.2, .825, 0), sides=48)]
    made += [lathe([(.0165, 0), (.0165, .012), (.014, .015), (0, .015)], CHROME, (-.58, .825, z), sides=22) for z in (-.1, -.04, .02, .08)] + [box((.002, .001, .01), (-.58, .84, z + .008), CHAR) for z in (-.1, -.04, .02, .08)]
    made += [cut_out(rounded(.045, .32, .01), .002, "#e6dfcc r0.5", (-.585, .826, 0), (90, 0, 0), r=.0005), lathe([(.006, 0), (.006, .004), (0, .006)], "#ff9a40 r0.3 g1.6", (-.585, .826, .135), sides=12)]
    made += [lathe([(.03, 0), (.03, .008), (.024, .012), (.024, .03), (.018, .034), (0, .034)], CHROME, (.05, .825, -.13), sides=26)]
    # Speaker cloth stretched in two frames, with a slatted grille.
    for s in (-1, 1):
        made += [cloth(box((.6, .42, .008), (s * .33, .395, .209), "#ffffff"), "#b99a62"), wood(frame_round(.645, .475, .608, .211, [(0, 0), (0, .01), (.004, .014), (.018, .014), (.022, .004)], "#ffffff", s * .33), TEAK, "x")]
        made += [board((.007, .43, .012), (s * .33 + (i - 7) * .04, .393, .213), TEAK, .002, along="y") for i in range(15)]
        made += [cut_out(rounded(.05, .014, .004), .003, "#b08d4a r0.3 m0.9", (s * .33, .382, .2265), r=.001)]
    for sx in (-1, 1):
        for sz in (-1, 1):
            made += turned_leg((sx * .55, 0, sz * .15), .325, (sx * .055, sz * .035))
    made += [wood(tube([(sx * .55, .3, -.15), (sx * .55, .3, .15)], .01, "#ffffff", sides=8), TEAK, "z") for sx in (-1, 1)]
    # Records stored behind the four that are played.
    sleeves = [box((.262, .255, .0035), (.38, .678, -.19 + i * .0052), c + " r0.9", turn=(-5, 0, 0)) for i, c in enumerate(("#6a2b22", "#d8cba8", "#33485a", "#c08a34", "#4a2f28", "#7b7f3f", "#e8dfc6"))]
    lid = [board((w, .02, .44), (0, -.01, .22), TEAK, .006, along="x"), board((w - .06, .004, .37), (0, -.0135, .22), DARK_TEAK, .001, along="x"), *grip(.12, (0, 0, .436))]
    lid += [lathe([(.007, -.03), (.007, .03)], "#b08d4a r0.3 m0.9", (x, -.006, 0), (0, 0, 90), sides=10) for x in (-.5, .5)]
    return {"records": ({"body": shade(made + sleeves, .06, .4)}, True), "records_lid": ({"lid": shade(lid, .04, .4)}, False)}, (1.0, 1.6, 2.3), (0, .55, 0)


@group
def dividers():
    """What parts the lounge from the table and from the passage."""
    # A screen of upright battens from floor to ceiling, 3.7 long, that hides the backs of what stands behind it.
    screen, L = [], 3.7
    screen += [board((L, .05, .07), (0, y, 0), TEAK, .004, along="x") for y in (.02, 2.83)] + [board((L, .03, .02), (0, y, -.018), TEAK, .003, along="x") for y in (.98, 1.9)]
    screen += [board((.045, 2.76, .03), (-L / 2 + .03 + i * (L - .06) / 40, .07, .0), TEAK, .004, along="y") for i in range(41)]
    shade(screen, .06, .4)
    # A bookcase, 1.15 wide and 1.5 high: five bays with uneven shelves and things of the six.
    case, w, h, d = [], 1.15, 1.5, .3
    case += [board((.022, h, d), (x, .0, 0), TEAK, .004, along="y") for x in (-w / 2 + .011, w / 2 - .011)] + [board((w - .044, .02, d - .01), (0, y, 0), TEAK, .003, along="x") for y in (.08, .44, .78, 1.12, h - .02)]
    case += [board((w - .04, h - .1, .01), (0, .09, -d / 2 + .008), DARK_TEAK, .001, along="y"), board((w - .04, .07, .02), (0, .01, .11), TEAK, .002, along="x"), board((.018, .32, d - .03), (.12, .46, 0), TEAK, .003, along="y"), board((.018, .32, d - .03), (-.16, .8, 0), TEAK, .003, along="y")]
    case += [brushed(tube([(-w / 2 + .02, y, d / 2 - .02), (w / 2 - .02, y, d / 2 - .02)], .004, "#ffffff", sides=8)) for y in (.16, .52, .86, 1.2)]
    things = books(-.545, .1, .46, .02, 0) + books(-.15, .3, .8, .02, 5) + books(-.545, -.1, 1.14, .02, 9) + books(.05, .545, .1, .02, 3, low=.19)
    things += held(sum((book(.035, .22, .15, (0, 0, 0), BINDINGS[i]) for i in (0,)), []), (-.3, .1, .0), (90, 80, 0))
    things += [lathe([(0, 0), (.06, 0), (.06, .006), (.012, .012), (.008, .05), (.012, .058)], CHROME, (.35, .461, .02), sides=20), lathe([(.07 * math.sin(math.pi * i / 14), .13 - .07 * math.cos(math.pi * i / 14)) for i in range(15)], "#8d8a84 r0.9", (.35, .461, .02), sides=24)] # A small moon on a stand.
    things += [box((.2, .12, .19), (-.36, .801, .01), "#c4922c r0.5", r=.006), box((.205, .03, .195), (-.36, .905, .01), "#a0482a r0.5", r=.005), *label(.08, .03, (-.36, .85, .1065))] + [box((.17, .05, .2), (.42, .801, .01), "#6f7a3a r0.5", r=.004), box((.16, .035, .19), (.42, .852, .01), "#d8cba8 r0.5", r=.004, turn=(0, 9, 0))]
    things += [lathe([(0, 0), (.035, 0), (.05, .03), (.045, .09), (.022, .13), (.02, .17), (.027, .18), (.018, .175)], "#a0482a r0.3", (.1, 1.141, .0), sides=24), lathe([(0, 0), (.05, 0), (.062, .02), (.05, .07), (.03, .085), (.034, .092), (.024, .088)], "#c4922c r0.3", (.24, 1.141, .02), sides=24)]
    shade(case + things, .08, .45)
    # A trough for plants on a run of low shelves, 1.9 long and .8 high.
    trough, w = [], 1.9
    trough += [board((w, .02, .36), (0, y, 0), TEAK, .004, along="x") for y in (.1, .4)] + [board((.022, .72, .36), (s * (w / 2 - .011), .08, 0), TEAK, .004, along="y") for s in (-1, 1)] + [board((.02, .29, .34), (x, .115, 0), TEAK, .003, along="y") for x in (-.32, .32)]
    trough += [board((w, .21, .02), (0, .59, s * .17), TEAK, .004, along="x") for s in (-1, 1)] + [board((w - .04, .02, .33), (0, .6, 0), DARK_TEAK, .001, along="x"), brushed(box((w - .044, .012, .32), (0, .74, 0), "#ffffff")), box((w - .05, .006, .31), (0, .751, 0), "#33271c r0.9")]
    trough += [board((w - .04, .29, .01), (0, .115, .0), DARK_TEAK, .001, along="x")] + [box((w - .1, .08, .28), (0, .02, 0), CHAR)]
    trough += books(-.92, -.36, .12, .095, 2, .13, .16) + books(.36, .9, .12, .095, 6, .13, .17) + held(folded(.42, .1, .26, "#a0482a"), (0, .12, .06)) + held(folded(.36, .05, .24, "#d8cba8"), (0, .22, .06), (0, 5, 0))
    import random
    rng = random.Random(3)
    trough += [lathe([(0, -.006), (.009, -.004), (.011, 0), (.007, .006), (0, .007)], rng.choice(("#6b4a30 r0.9", "#87603c r0.9", "#4a3526 r0.9")), (rng.uniform(-.9, .9), .759, rng.uniform(-.14, .14)), (rng.uniform(0, 90), 0, rng.uniform(0, 90)), sides=6) for _ in range(60)]
    shade(trough, .08, .45)
    held(screen, (0, 0, 0))
    return {"screen": ({"body": screen}, True), "bookcase": ({"body": case + things}, True), "trough": ({"body": trough}, True)}, (1.6, 1.7, 4.6), (0, 1.0, 0)


@group
def darts():
    """The case of the dartboard, open: a cork back in a frame, and two doors with slates. The origin is on the wall."""
    made = [board((.56, .62, .012), (0, -.31, .006), DARK_TEAK, .001, along="y"), wood(frame_round(.6, .66, 0, 0, [(0, 0), (0, .05), (.004, .054), (.018, .054), (.022, .012)], "#ffffff"), TEAK)]
    made += [cloth(cut_out([(.255 * math.cos(math.tau * i / 40), .255 * math.sin(math.tau * i / 40)) for i in range(40)], .003, "#ffffff", (0, 0, .013)), "#a98352")]
    for s in (-1, 1):
        x = s * .455
        made += [board((.29, .65, .018), (x, -.325, .011), TEAK, .004, along="y"), wood(frame_round(.29, .65, 0, .019, [(0, 0), (0, .009), (.003, .011), (.02, .011), (.024, .004)], "#ffffff", x), TEAK), box((.245, .6, .008), (x, -.3, .021), "#26292a r0.9")]
        made += [board((.24, .012, .04), (x, -.292, .045), TEAK, .003, along="x")] + [lathe([(.006, -.03), (.006, .03)], "#b08d4a r0.3 m0.9", (s * .306, y, .03), sides=10) for y in (-.22, .22)]
        made += [tube([(x - .05, -.276, .046), (x + .0, -.276, .05)], .004, "#e9e4d6 r0.9", sides=8), box((.07, .018, .024), (x + .06, -.28, .046), "#c9b48a r0.9", r=.003)] if s > 0 else sum(([lathe([(.0055, 0), (.0055, .012), (.003, .012)], "#b08d4a r0.3 m0.9", (x - .06 + .06 * i, -.28, .048), sides=10)] for i in range(3)), [])
    return {"dart_case": ({"body": shade(made, .05, .4)}, True)}, (.6, .3, 1.6), (0, 0, 0)


@group
def games():
    """The checkers table and its padded stool."""
    made = [board((.8, .03, .74), (0, .695, 0), TEAK, .009, along="x"), wood(frame_round(.79, .73, 0, 0, [(0, 0), (0, .003), (.006, .004), (.012, 0)], "#ffffff"), DARK_TEAK)]
    held(made[1:], (0, .725, 0), (-90, 0, 0))
    made += [box((.52, .13, .48), (0, .565, 0), SAGE, r=.02, steps=3), *grille(.2, .05, (-.1, .63, .241), 4, frame=SAGE), *bolts([(sx * .235, .63 + sy * .045, .241) for sx in (-1, 1) for sy in (-1, 1)], r=.004), lathe([(.009, 0), (.009, .004), (0, .007)], "#ffb060 r0.3 g1.6", (.12, .63, .24), (90, 0, 0), sides=12), lathe([(.013, 0), (.013, .004), (.01, .005)], CHROME, (.12, .63, .2405), (90, 0, 0), sides=14), lathe([(.016, 0), (.014, .014), (0, .014)], CHAR, (.19, .63, .24), (90, 0, 0), sides=16)]
    made.append(held([pedestal(.12, .27, .567, .04)], (0, 0, 0))[0])
    made += [tube([(-.2, .6, -.235), (-.24, .4, -.25), (-.22, .15, -.27), (-.2, .012, -.32), (-.1, .008, -.4)], .006, RUBBER, sides=8, smooth=4)]
    stool = [pedestal(.13, .175, .405)] + [vinyl(lathe([(0, .4), (.165, .4), (.178, .412), (.184, .43), (.176, .45), (.14, .463), (.05, .466), (0, .458)], "#ffffff", sides=36, crease=70), "#c4922c"), vinyl(tube([(.183 * math.cos(math.tau * i / 36), .432, .183 * math.sin(math.tau * i / 36)) for i in range(37)], .0034, "#ffffff", sides=6), "#9a7020"), vinyl(lathe([(.012, 0), (.009, .004), (0, .005)], "#ffffff", (0, .458, 0), sides=12), "#9a7020")]
    return {"checkers": ({"body": shade(made, .05, .4)}, True), "low_stool": ({"body": shade(stool, .05, .4)}, True)}, (.9, 1.2, 1.4), (0, .4, 0)


@group
def rug():
    """The round rugs of the reading corner and the table, braided in rings."""
    return {"round_rug": ({"body": braided(1.2, 24)}, True), "round_rug_wide": ({"body": braided(2.02, 40)}, True)}, (1.2, 1.5, 1.8), (0, 0, 0)


def braided(r, n):
    made, colors = [], ("#a0482a", "#c4922c", "#e2d4ac", "#6f7a3a", "#a0482a", "#c4922c", "#e2d4ac", "#a0482a", "#6f7a3a")
    step = n // 8
    for i in range(n):
        r0, r1 = r * i / n, r * (i + 1) / n
        ring_ = lathe([(r0, .006), (r0 + .008, .0105), (r1 - .008, .0105), (r1, .006)] if i < n - 1 else [(r0, .006), (r0 + .008, .0105), (r1 - .012, .0105), (r1, .004), (r1 + .002, 0)], "#ffffff", sides=56 if r < 1.5 else 72, crease=80)
        if sum(f.normal.z for f in ring_.data.polygons) < 0: ring_.data.flip_normals()
        made.append(pile(ring_, colors[(n - 1 - i) // step % 9]))
    return made


if __name__ == "__main__":
    run()
