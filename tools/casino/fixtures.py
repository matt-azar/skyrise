#!/usr/bin/env python3
"""Shapes what the casino's yard and pool deck are fitted with: the old sign's service door and transformer, and
the snow cone machine with its syrups and cones.

    python3 tools/casino/fixtures.py            # writes art/models/casino_fixtures/
    python3 tools/casino/fixtures.py --look     # draws them to out/look/casino_fixtures.jpg

Scripts take a part with CasinoFixtures.put, and `made(..., kit="casino_fixtures")` puts one among a prop's boxes.
"""
import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "blender"))
from clay import *

CHROME, STEEL, BRASS = "#c4c8ca r0.2 m0.9", "#8f9394 r0.35 m0.7", "#b98f42 r0.35 m0.8"
TEAL, CREAM, AQUA, CORAL = "#1d5a5e r0.5", "#ecdcb6 r0.35", "#2fa39b r0.35", "#e2634a r0.35"
WHITE, BLACK = "#e9e2d2 r0.35", "#17181a r0.5"


def linear(hexed):
    return Vector(kit._linear("#" + hexed))


def worn(things, rust=.5, low=0.0, high=1.0):
    """Rust that creeps up from below and out of the seams, and paint bleached by the sun."""
    brown, dark, pale = linear("7a3f1e"), linear("3c2114"), linear("6f9a96")
    for i, thing in enumerate(things):
        def how(at, color):
            t = min(1.0, max(0.0, (at.y - low) / (high - low)))
            grain = noise.noise(at * 9 + Vector((i, 0, 0))) * .6 + noise.noise(at * 31) * .5
            much = max(0.0, min(1.0, (rust * (1 - t) ** 2.2 + grain * .55 - .22) * 3))
            color = color.lerp(pale, max(0.0, .22 * t + .12 * grain))
            return color.lerp(brown.lerp(dark, .5 + .5 * noise.noise(at * 60)), much)
        tint(thing, how)
    return things


def service_door():
    """Pressed steel, hung at x = 0. It covers 0 to 0.92 and 0.13 to 0.87, with its front at z = 0.012."""
    out = []
    panel = cut_out(rounded(.92, .74, .03, .46, .5), .010, TEAL, r=.003)
    out.append(panel)
    edge = [(x, y, 0) for x, y in rounded(.905, .725, .03, .46, .5, steps=3)]
    out.append(tube([*edge, edge[0]], .009, TEAL, sides=6))
    # A field pressed forward, in small squares so that rust can show on it.
    field = sheet((.78, .60), TEAL, (.46, .5, .006), (90, 0, 0), (22, 17))
    bend(field, lambda p: Vector((p.x, p.y + .010 * min(1, max(0, (.39 - abs(p.x)) / .018)) * min(1, max(0, (.30 - abs(p.z)) / .018)), p.z)))
    out.append(field)
    for i in range(5): # Louvers
        y = .735 - i * .026
        slat = lathe([(0, -.15), (.0095, -.145), (.0105, 0), (.0095, .145), (0, .15)], TEAL, (.46, y, .014), (0, 0, 90), 8)
        out.append(slat)
        out.append(box((.285, .004, .003), (.46, y - .0125, .0165), "#0c1112 r0.75"))
    for y in (.29, .71): # Hinges
        out += [lathe([(0, -.05), (.011, -.05), (.011, -.018), (.0095, -.017), (.0095, -.016), (.011, -.015), (.011, .016), (.0095, .017), (.0095, .018), (.011, .05), (0, .052)], TEAL, (0, y, .012), sides=10),
                box((.055, .08, .005), (.035, y - .04, .009), TEAL, .002)]
        out += [lathe([(.006, 0), (.0055, .002), (0, .0035)], TEAL, (.045, y + dy, .014), (90, 0, 0), 8) for dy in (-.025, .025)]
    worn(out, .55, .13, .87)
    hard = [box((.05, .15, .012), (.85, .425, .011), STEEL, .005), # The latch: a plate and a turned handle
            lathe([(.019, 0), (.019, .008), (.012, .012), (.011, .034), (0, .036)], STEEL, (.85, .52, .02), (90, 0, 0), 14),
            tube([(.85, .52, .05), (.85, .49, .053), (.85, .435, .050), (.85, .425, .046)], .009, STEEL, sides=8, smooth=2),
            lathe([(.008, 0), (.007, .003), (0, .003)], STEEL, (.85, .447, .022), (90, 0, 0), 10)]
    rng = random.Random(4)
    for x in (.115, .46, .80):
        for y in (.17, .83):
            hard.append(lathe([(.007, 0), (.0055, .003), (0, .004)], STEEL, (x, y, .006), (90, 0, 0), 8))
    tint(hard[0], lambda at, c: c * (.75 + .35 * noise.noise(at * 40)))
    # Inside: a stiffener, the rod of the latch and a yellowed card with the wiring.
    inner = [box((.80, .03, .014), (.46, .30, -.014), TEAL, .003), box((.80, .03, .014), (.46, .66, -.014), TEAL, .003)]
    worn(inner, .4, .13, .87)
    inner += [box((.012, .66, .008), (.85, .17, -.012), STEEL, .002)]
    card = [box((.30, .21, .002), (.42, .38, -.008), "#d3c39a r0.75")]
    ink = "#4a3a2a r0.75"
    for a, c in (((.30, .42), (.54, .42)), ((.30, .42), (.30, .56)), ((.30, .56), (.38, .56)), ((.54, .42), (.54, .55)), ((.46, .55), (.54, .55)), ((.36, .47), (.48, .47)), ((.36, .42), (.36, .47)), ((.48, .42), (.48, .47))):
        card.append(box((abs(a[0] - c[0]) + .003, abs(a[1] - c[1]) + .003, .001), ((a[0] + c[0]) / 2, min(a[1], c[1]), -.0098), ink))
    card.append(tube([(.42 + .03 * math.cos(t / 12 * math.tau), .55 + .02 * math.sin(t / 12 * math.tau), -.0096) for t in range(13)], .0014, ink, sides=4))
    shade(out + hard + inner, .06, .5)
    return out + hard + inner + card


def service_frame():
    """What the door shuts against, at the front of the box: a flange, a rain hood, the hinges' other halves and a catch."""
    out = [cut_out(rounded(.98, .80, .02, 0, .5), .014, TEAL, (0, 0, .276), r=.004, holes=[rounded(.88, .70, .02, 0, .5)])]
    hood = tube([(-.49, .925, .29), (.49, .925, .29)], .013, TEAL, sides=8)
    lip = box((1.0, .006, .05), (0, .934, .296), TEAL, .002, (12, 0, 0))
    out += [hood, lip]
    for y in (.29, .71):
        out.append(box((.03, .08, .006), (-.475, y - .04, .283), TEAL, .002))
    for side in (-1, 1): # Ribs pressed in the sides
        out += [box((.012, .62, .05), (side * .497, .2, z), TEAL, .005) for z in (-.14, .0, .14)]
    worn(out, .42, .08, .95)
    shade(out, .06, .5)
    return out + [box((.02, .05, .02), (.445, .475, .27), STEEL, .004)]


def transformer():
    """A neon sign's transformer: a tarred steel can with two porcelain bushings. 0.34 wide, 0.4 high, 0.2 deep."""
    case = "#30363c r0.5"
    out = [box((.31, .28, .17), (0, .02, 0), case, .018, steps=3), box((.33, .022, .19), (0, .292, 0), case, .008), box((.325, .014, .185), (0, .0, 0), case, .005)]
    out += [box((.012, .22, .012), (x, .05, .086), case, .005) for x in (-.13, -.105, .105, .13)] # Pressed ribs
    out += [box((.012, .22, .012), (x, .05, -.086), case, .005) for x in (-.12, -.06, 0, .06, .12)]
    for side in (-1, 1): # Feet, ears to lift it by
        out += [box((.03, .012, .15), (side * .165, 0, 0), case, .003), tube([(side * .155, .20, -.035), (side * .178, .225, -.035), (side * .178, .225, .035), (side * .155, .20, .035)], .006, case, sides=6, smooth=2)]
    out += [lathe([(.007, 0), (.006, .004), (0, .005)], case, (x, .314, z), sides=6) for x in (-.15, 0, .15) for z in (-.082, .082)]
    rust, dust = linear("6a3a20"), linear("6d655a")
    for thing in out:
        tint(thing, lambda at, c: c.lerp(rust, max(0, min(1, (noise.noise(at * 22) + .25 - at.y * 2.2) * 2))).lerp(dust, .35 if at.y > .305 else 0))
    white = "#d9d2c0 r0.35"
    clay = []
    for x in (-.11, .11):
        clay += [lathe([(.034, .312), (.034, .320), (.022, .324), (.031, .330), (.031, .335), (.019, .340), (.027, .346), (.027, .351), (.016, .357), (.022, .363), (.021, .368), (.012, .373), (0, .374)], white, (x, 0, 0), sides=14),
                 lathe([(.006, .372), (.006, .380), (.010, .381), (.010, .389), (.005, .390), (.005, .398), (0, .399)], BRASS, (x, 0, 0), sides=8)]
    plate = [box((.12, .075, .003), (0, .13, .0855), BRASS, .001)] + [box((w, .004, .001), (0, y, .0883), "#2a2014 r0.5") for w, y in ((.09, .187), (.07, .174), (.1, .158), (.1, .148), (.06, .138))]
    shade(out + clay, .05, .55)
    return out + clay + plate


def ice_machine():
    """The machine of the pool deck: a cabinet with a steel top, an ice shaver on its left and a board behind the syrups."""
    out, bright, dark = [], [], []
    # The cabinet
    body = box((.86, .80, .55), (0, .09, 0), CREAM, .06, steps=4)
    out += [body, box((.78, .09, .47), (0, .0, 0), "#24262a r0.5", .02)]
    for x in (-.205, .205): # Two doors
        out.append(box((.385, .54, .016), (x, .145, .272), CREAM, .012, steps=3))
        path = [(x + a, .415 + c, .281) for a, c in rounded(.345, .50, .03, steps=3)]
        bright.append(tube([*path, path[0]], .0032, CHROME, sides=5))
    for x in (-.035, .035):
        bright += [tube([(x, .50, .28), (x, .50, .305), (x, .36, .305), (x, .36, .28)], .007, CHROME, sides=8, smooth=3)]
    for i in range(5): # A grille for the motor
        out.append(box((.24, .010, .006), (.205, .20 + i * .022, .281), "#2b2d2e r0.5", .002))
    out.append(box((.74, .115, .014), (0, .712, .279), CORAL, .006))
    bright += [tube([(-.37, y, .287), (.37, y, .287)], .0045, CHROME, sides=6) for y in (.706, .834)]
    # The top, with a rim and a drain under the spout
    bright.append(box((.90, .034, .60), (0, .905, 0), CHROME, .014, steps=3))
    rim = [(x, .942, z) for x, z in rounded(.88, .58, .05, steps=3)]
    bright.append(tube([*rim, rim[0]], .008, CHROME, sides=6))
    dark.append(box((.24, .004, .14), (-.20, .9385, .195), "#1c1f21 r0.35", .001))
    bright += [box((.232, .006, .005), (-.20, .941, .135 + i * .015), CHROME, .001) for i in range(9)]
    # The shaver: a rounded foot, a neck and a drum
    foot = lathe([(0, 0), (.15, 0), (.155, .012), (.15, .03), (.105, .055), (.085, .10), (.085, .14), (.12, .17), (.128, .19), (.128, .25), (.12, .27), (0, .27)], AQUA, (-.20, .942, -.09), sides=28)
    out.append(foot)
    bright += [lathe([(.129, .178), (.134, .183), (.129, .188)], CHROME, (-.20, .942, -.09), sides=28), lathe([(.129, .252), (.135, .258), (.129, .264)], CHROME, (-.20, .942, -.09), sides=28)]
    # Its spout
    spout = cut_out([(-.05, 0), (.05, 0), (.062, .075), (-.062, .075)], .10, CHROME, (-.20, 1.10, .055), (-38, 0, 0), .006)
    bright.append(spout)
    dark.append(box((.085, .004, .075), (-.20, 1.098, .062), "#3a4144 r0.35", 0, (-38, 0, 0)))
    # A flywheel with a crank, at the outside
    hub = (-.355, 1.14, -.09)
    wheel = [(hub[0], hub[1] + .115 * math.cos(a / 24 * math.tau), hub[2] + .115 * math.sin(a / 24 * math.tau)) for a in range(25)]
    out.append(tube(wheel, .011, CORAL, sides=7))
    for a in range(5):
        t = a / 5 * math.tau + .3
        out.append(tube([(hub[0], hub[1] + .02 * math.cos(t), hub[2] + .02 * math.sin(t)), (hub[0], hub[1] + .11 * math.cos(t), hub[2] + .11 * math.sin(t))], .007, CORAL, sides=6))
    bright.append(lathe([(0, -.03), (.022, -.03), (.024, .02), (.016, .05), (.016, .12), (0, .12)], CHROME, hub, (0, 0, -90), 12))
    grip = (hub[0] - .01, hub[1] + .115 * math.cos(.3), hub[2] + .115 * math.sin(.3))
    dark.append(lathe([(0, 0), (.010, 0), (.013, .02), (.014, .05), (.009, .068), (0, .07)], "#5a2a18 r0.35", grip, (0, 0, 90), 10))
    # A glass bowl of ice on top, with a lid
    bowl = lathe([(.10, .27), (.118, .30), (.128, .36), (.128, .44), (.122, .445), (.122, .36), (.112, .30), (.098, .275)], "#bfe0e4 r0.2", (-.20, .942, -.09), sides=24)
    rng = random.Random(8)
    ice = []
    for i in range(26):
        a, r, y = rng.random() * math.tau, .085 * math.sqrt(rng.random()), rng.uniform(.30, .45)
        lump = box((.05, .045, .045), (-.20 + r * math.cos(a), .942 + y, -.09 + r * math.sin(a)), "#e6f3f5 r0.2", .010, (rng.uniform(-60, 60), rng.uniform(0, 90), rng.uniform(-60, 60)), 1)
        shadow = rng.uniform(.62, 1.0)
        tint(lump, lambda at, c, k=shadow: Vector((c.x * k * .9, c.y * k * .97, c.z * k)))
        ice.append(lump)
    bright += [lathe([(.124, .442), (.133, .446), (.133, .456), (.124, .460)], CHROME, (-.20, .942, -.09), sides=24)]
    # Behind the syrups: a board with a rounded head, and three snow cones on it
    head = [(-.04, .0)] + [(-.04 + .235 + .235 * math.cos(math.pi - t / 14 * math.pi), .33 + .20 * math.sin(math.pi - t / 14 * math.pi)) for t in range(15)] + [(.43, .0)]
    out.append(cut_out(head, .05, AQUA, (0, .942, -.17), r=.008))
    edge = [(x, y + .942, -.143) for x, y in head]
    bright.append(tube(edge, .006, CHROME, sides=6))
    out.append(cut_out([(x * .80 + .039, y * .84 + .035) for x, y in head], .010, CREAM, (0, .942, -.146), r=.003))
    for x, y, tone in ((.085, 1.235, "#d0342c r0.5"), (.195, 1.27, "#58b04a r0.5"), (.305, 1.235, "#2f7fe0 r0.5")):
        out += [lathe([(0, -.115), (.040, 0), (.036, .004), (0, .004)], "#d9a566 r0.5", (x, y, -.140), sides=12)]
        scoop = lathe([(0, .052), (.022, .047), (.038, .028), (.044, .004), (.040, -.006), (0, -.008)][::-1], tone, (x, y, -.140), sides=14)
        out.append(rumple(scoop, .006, .02, int(x * 100)))
    # A dish for spoons at the right, and a stack of napkins
    for thing in out:
        tint(thing, lambda at, c: c * (.94 + .06 * noise.noise(at * 6)))
    shade(out + bright + dark + [bowl], .09, .5)
    glass = [bowl]
    return out + bright + dark + ice + glass


def bottle(tone, deep):
    """A syrup bottle with its label, without the pump. 0.22 high."""
    glass = lathe([(0, 0), (.040, 0), (.046, .006), (.046, .12), (.044, .135), (.030, .165), (.022, .178), (.022, .196), (0, .196)], f"#{tone} r0.2", sides=20)
    low, high = linear(deep), linear(tone)
    tint(glass, lambda at, c: low.lerp(high, min(1, at.y / .13)) if at.y < .15 else high * 1.15)
    label = lathe([(.0463, .044), (.0470, .045), (.0470, .099), (.0463, .100)], "#f2ead6 r0.5", sides=20)
    bands = [lathe([(.0463, y), (.0473, y + .001), (.0473, y + .010), (.0463, y + .011)], f"#{deep} r0.5", sides=20) for y in (.034, .099)]
    if tone.startswith("d0"):
        fruit = [lathe([(0, -.009), (.007, -.006), (.0095, 0), (.007, .007), (0, .008)], f"#{tone} r0.5", (x, .064, .046), sides=8) for x in (-.011, .012)] + [tube([(-.011, .070, .050), (0, .090, .050), (.012, .070, .050)], .0014, "#3a6a2a r0.5", sides=4)]
    elif tone.startswith("58"):
        fruit = [lathe([(.019, -.001), (.019, .001), (.016, .002), (0, .002)], f"#{tone} r0.5", (0, .071, .0455), (90, 0, 0), 14)] + [box((.002, .028, .001), (0, .057, .048), "#e9f3c8 r0.5", 0, (0, 0, 0)), box((.028, .002, .001), (0, .070, .048), "#e9f3c8 r0.5")]
    else:
        fruit = [lathe([(0, -.005), (.004, -.003), (.005, 0), (.004, .003), (0, .005)], f"#{tone} r0.5", (x, y, .0475), sides=7) for x, y in ((-.010, .078), (0, .080), (.010, .078), (-.005, .070), (.005, .070), (0, .061))]
    collar = [lathe([(.024, .190), (.027, .192), (.027, .212), (.020, .216), (.008, .219), (0, .219)], CHROME, sides=16)]
    return [glass, label, *bands, *fruit, *collar]


def pump():
    """The plunger that goes on a bottle, its foot at the neck."""
    return [tube([(0, -.05, 0), (0, .058, 0)], .0045, CHROME, sides=7),
            tube([(0, .055, 0), (0, .066, .012), (0, .066, .075), (0, .052, .088)], .0055, CHROME, sides=8, smooth=2),
            lathe([(0, .056), (.010, .058), (.019, .066), (.020, .074), (.012, .080), (0, .081)], CHROME, sides=14)]


def cone():
    """A paper cone, its point at 0 and its mouth 0.1 up, with a printed band."""
    paper = lathe([(.0005, 0), (.0335, .096), (.0365, .102), (.0352, .1025), (.032, .096), (0, .012)], "#f6f0e2 r0.75", sides=22)
    red = linear("d0342c")
    band = lathe([(.0232, .066), (.0262, .0745), (.0268, .0762), (.0300, .0855)], "#d0342c r0.75", sides=22)
    seam = tube([(0, .004, .002), (.004, .05, .0178), (.008, .099, .0345)], .0011, "#d8cfba r0.75", sides=4)
    tint(paper, lambda at, c: c * (.55 + .45 * min(1, math.hypot(at.x, at.z) / max(.001, at.y * .34))))
    return [paper, band, seam]


def shaved(tone):
    """A mound of shaved ice around 0, soaked with syrup from above."""
    data = bpy.data.meshes.new("ice")
    grid = bmesh.new()
    bmesh.ops.create_icosphere(grid, subdivisions=4, radius=.0365)
    grid.to_mesh(data)
    grid.free()
    mound = kit._add("ice", data, "#f4f8f8 r0.5")
    bend(mound, lambda p: Vector((p.x, p.y * (1.08 if p.y > 0 else .55), p.z)))
    rumple(mound, .009, .022, 3)
    rumple(mound, .005, .007, 5)
    deep, white = linear(tone), linear("f2f7f7")
    tint(mound, lambda at, c: white.lerp(deep, max(.0, min(1, .72 + at.y * 22 + .55 * noise.noise(at * 90)))) * (.86 + .25 * noise.noise(at * 230)))
    modify(mound, "DECIMATE", ratio=.42)
    return [mound]


SYRUPS = {"cherry": ("d0342c", "6e0e12"), "lime": ("58b04a", "1f5c1c"), "blue": ("2f7fe0", "123c8c")}

if __name__ == "__main__":
    start()
    nodes = {"service_door": service_door(), "service_frame": service_frame(), "transformer": transformer(), "ice_machine": ice_machine(), "pump": pump(), "cone": cone()}
    for name, (tone, deep) in SYRUPS.items():
        nodes["syrup_" + name] = bottle(tone, deep)
        nodes["ice_" + name] = shaved(tone)
    for name, things in nodes.items():
        print(name, triangles(things))
    if "--look" in sys.argv:
        (ROOT / "out/look").mkdir(parents=True, exist_ok=True)
        (ROOT / "out/.gdignore").touch()
        sheet_of(nodes, ROOT / "out/look/casino_fixtures.jpg", 4, 460)
    pack("art/models/casino_fixtures", nodes, "The old sign's service door and transformer, and the snow cone machine with its syrups and cones", "tools/casino/fixtures.py")
