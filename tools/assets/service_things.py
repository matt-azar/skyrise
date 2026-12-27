"""Shapes machines and fittings that were a few flat slabs: the breaker box, the dimmer cabinet, clock radios, a hand dryer,
a wall radio and upholstered benches.

    python3 tools/assets/service_things.py          # writes art/models/service_things/
    python3 tools/assets/service_things.py --look   # draws them to out/look/service_things.jpg

`made(name, x, y, z, kit="service_things")` in tools/floors/made_things.py puts one among a prop's boxes.
All face +Z and stand on their origin.
"""
import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from seat_things import *

BLACK, PLASTIC = "#17181a r0.5", "#1b1c1f r0.35"


def screw(x, y, z, r=.006):
    return lathe([(0, 0), (r, 0), (r * .7, r * .55), (0, r * .6)], STEEL, at=(x, y, z), turn=(90, 0, 0), sides=10)


def frame(w, h, y, z, deep, wide, finish, x=0):
    """A raised rim round a face that looks to +Z, its underside at y."""
    return [cut_out(rounded(w, h, .014, steps=3), deep, finish, at=(x, y + h / 2, z), r=min(.004, deep * .3),
                    holes=[rounded(w - 2 * wide, h - 2 * wide, .008, steps=2)[::-1]])]


def louvres(w, x, y, z, count, step, finish):
    return [box((w, step * .45, .012), (x, y + i * step, z), finish, r=.003, turn=(-35, 0, 0), steps=1) for i in range(count)]


def breaker_box():
    """A load center with its door swung off: 0.38 by 0.77, the face at z = 0.055. Its origin is 1.05 up the wall."""
    steel, dark_steel = "#6f7880 r0.45 m0.4", "#4a5158 r0.45 m0.4"
    out = [box((.36, .75, .05), (0, 0, -.025), steel, r=.008), box((.33, .72, .03), (0, .015, .01), dark_steel, r=.004),
           box((.30, .62, .014), (0, .05, .045), "#c4c3bb r0.55", r=.003)]
    out += frame(.36, .75, 0, .038, .034, .03, steel)
    for i in range(6):  # The rows' slots, where the script's levers sit.
        y = .57 - i * .12
        out.append(box((.075, .048, .004), (.07, y - .024, .0525), BLACK, r=.002, steps=1))
        out.append(box((.13, .042, .003), (-.07, y - .021, .0522), "#e9e5d6 r0.7", r=.001, steps=1))
    for x in (-.135, .135):
        for y in (.07, .66):
            out.append(screw(x, y, .052))
    for y in (.1, .375, .65):  # Hinge knuckles the door hung on.
        out.append(lathe([(0, 0), (.011, 0), (.011, .06), (0, .06)], dark_steel, at=(-.188, y - .03, .045), sides=10))
    out.append(box((.012, .05, .016), (.176, .35, .056), STEEL, r=.003))
    for x in (-.09, .02, .11):  # Conduit running up into the wall.
        out.append(tube([(x, .74, -.01), (x, .93, -.01), (x, 1.0, -.045)], .016, "#9da2a4 r0.4 m0.8", smooth=3, sides=10))
        out.append(lathe([(0, 0), (.024, 0), (.024, .018), (.019, .03), (0, .03)], STEEL, at=(x, .745, -.01), sides=8))
    return shade(out, .06, .45, 16)


def dimmer_cabinet():
    """A theater's dimmer board, 1.1 by 1.88 by 0.26, its face at z = 0.135: four slots for the handles."""
    iron, panel = "#39424a r0.5 m0.4", "#20262c r0.45 m0.3"
    out = [box((1.08, 1.8, .24), (0, .06, -.01), iron, r=.018, steps=2), box((1.1, .06, .26), (0, 0, 0), BLACK, r=.008),
           box((1.14, .035, .28), (0, 1.855, 0), BRASS, r=.01), box((1.12, .02, .265), (0, 1.838, 0), dark("#b8893e", .4) + " r0.4 m0.8", r=.004),
           box((.98, 1.08, .016), (0, .71, .117), panel, r=.004), box((.98, .48, .016), (0, .12, .117), "#2a323a r0.5 m0.3", r=.004)]
    out += frame(1.03, 1.13, .685, .122, .03, .028, iron) + frame(1.03, .53, .095, .122, .03, .028, iron)
    for x in (-.36, -.12, .12, .36):  # A brass quadrant for each handle, with its notches.
        out.append(cut_out(rounded(.075, .56, .037, steps=5), .008, BRASS, at=(x, 1.2, .127), r=.002, holes=[rounded(.02, .49, .01, steps=3)[::-1]]))
        out.append(box((.022, .49, .004), (x, .955, .124), "#07080a r0.9"))
        out += [box((.016, .004, .004), (x + .046, .98 + i * .045, .127), "#d8cfa8 r0.6") for i in range(11)]
        out.append(box((.19, .052, .006), (x, .874, .138), BRASS, r=.004, steps=1))
        out.append(box((.176, .04, .004), (x, .88, .1415), "#1a1512 r0.6", r=.001, steps=1))
        out.append(lathe([(.014, 0), (.026, 0), (.026, .006), (.02, .012), (.014, .012)], STEEL, at=(x, 1.5, .126), turn=(90, 0, 0), sides=16))
    out += louvres(.82, 0, .17, .127, 7, .052, iron)
    for x in (-.49, .49):
        for y in (.13, .59, .72, 1.3, 1.77):
            out.append(screw(x, y, .136, .009))
    out.append(box((.36, .09, .006), (0, 1.68, .128), BRASS, r=.006, steps=1))
    out.append(box((.32, .06, .004), (0, 1.695, .132), "#2c241a r0.6", r=.002, steps=1))
    for x in (-.3, .3):
        out.append(tube([(x, 1.87, -.04), (x, 2.3, -.04)], .024, "#8d9294 r0.4 m0.8", sides=10))
        out.append(lathe([(0, 0), (.036, 0), (.036, .026), (.028, .044), (0, .044)], STEEL, at=(x, 1.875, -.04), sides=8))
    return shade(out, .08, .45, 16)


def clock_radio(body):
    """A bedside clock radio, 0.21 by 0.135 by 0.15: the digits' window at z = 0.076, 0.036 to 0.096 up."""
    shell = body + " r0.35"
    edge = mix(body, "#000000", .3) + " r0.45"
    out = [box((.204, .12, .146), (0, .008, -.001), shell, r=.026, steps=3), box((.17, .066, .008), (0, .033, .07), edge, r=.006),
           box((.158, .058, .004), (0, .037, .0735), "#140808 r0.2", r=.002, steps=1),
           box((.096, .013, .044), (0, .124, .012), "#c9ccce r0.25 m0.8", r=.006, steps=2)]
    out += [box((.15, .0035, .007), (0, .1265, -.022 - i * .013), BLACK, r=.001, steps=1) for i in range(4)]
    for x in (-.062, -.04):
        out.append(box((.015, .008, .022), (x, .126, .045), edge, r=.003, steps=1))
    for y in (.045, .083):
        out.append(lathe([(0, 0), (.016, 0), (.016, .009), (.013, .013), (0, .014)], edge, at=(.103, y, .01), turn=(0, 0, -90), sides=18))
    for x in (-.075, .075):
        for z in (-.045, .045):
            out.append(lathe([(0, 0), (.01, 0), (.012, .01), (0, .012)], BLACK, at=(x, 0, z), sides=10))
    out += [box((.004, .004, .003), (-.07 + i * .012, .018, .072), "#8a8d90 r0.4 m0.6") for i in range(5)]
    return shade(out, .03, .45, 16)


def hand_dryer():
    """A hand dryer of pressed steel, 0.3 by 0.27, on the wall at z = 0."""
    white = "#e8e6e0 r0.25"
    out = [box((.3, .05, .02), (0, .1, .01), white, r=.008), box((.29, .25, .11), (0, .008, .06), white, r=.055, steps=4),
           box((.25, .19, .07), (0, .045, .11), white, r=.034, steps=4),
           lathe([(0, 0), (.038, 0), (.042, .006), (.03, .05), (.024, .052), (.022, .03), (0, .028)], "#b9bcbd r0.2 m0.9", at=(0, .03, .09), turn=(180, 0, 0), sides=20),
           lathe([(0, 0), (.03, 0), (.03, .006), (.024, .012), (.02, .01), (.016, .018), (0, .022)], "#b9bcbd r0.2 m0.9", at=(0, .155, .143), turn=(90, 0, 0), sides=22)]
    out += [box((.11, .006, .004), (0, .07 + i * .014, .1455), "#5d6163 r0.4 m0.6", r=.001, steps=1) for i in range(3)]
    for x in (-.11, .11):
        out.append(screw(x, .235, .115, .006))
    return shade(out, .05, .4, 16)


def wall_radio():
    """A shelf radio in walnut, 0.43 by 0.21: the dial window at x = -0.08, 0.12 to 0.17 up, z = 0.101."""
    wood, cream = "#5a3a28 r0.35", "#c9c2ae r0.45"
    out = [box((.42, .19, .19), (0, .012, -.005), wood, r=.035, steps=3), box((.39, .162, .008), (0, .026, .09), cream, r=.012),
           box((.2, .064, .006), (-.08, .113, .093), BRASS, r=.008), box((.182, .05, .004), (-.08, .12, .0975), "#2a2018 r0.5", r=.003, steps=1)]
    out += [box((.19, .0065, .008), (-.08, .038 + i * .013, .0945), wood, r=.002, steps=1) for i in range(5)]
    # The big knob is the script's, at (0.1, 0.09): this is the plate behind it.
    out.append(lathe([(.03, 0), (.043, 0), (.04, .007), (.031, .008)], BRASS, at=(.1, .09, .0935), turn=(90, 0, 0), sides=28))
    out += [box((.004, .011, .002), (.1 + math.sin(a) * .052, .0845 + math.cos(a) * .052, .0945), wood) for a in (-1.6, -.8, 0, .8, 1.6)]
    for x in (.163,):
        for y in (.155, .048):
            out.append(lathe([(0, 0), (.015, 0), (.012, .016), (0, .018)], wood, at=(x, y, .093), turn=(90, 0, 0), sides=16))
    for x in (-.17, .17):
        out.append(box((.04, .014, .15), (x, 0, -.005), BLACK, r=.005))
    return shade(out, .04, .4, 16)


def padded_top(long, deep, high, cloth, piping, y):
    skin = LEATHER + cloth
    out = [pad((long, high, deep), (0, y, 0), skin, .016, .032, cells=4, most=1400),
           welt(long - .012, deep - .012, y + high - .014, LEATHER + piping, .04), welt(long - .012, deep - .012, y + .012, LEATHER + piping, .04)]
    return out


def golf_bench():
    """A bench of 1998 in violet vinyl on two splayed legs, 1.52 by 0.48, seat 0.48 up."""
    frame_ = "#2a2160 r0.35 m0.3"
    out = padded_top(1.5, .46, .085, "#8a4ae0", "#35f0e4", .395)
    out.append(box((1.46, .03, .42), (0, .366, 0), frame_, r=.008))
    for x in (-.55, .55):
        for k in (-1, 1):
            out.append(tube([(x, .37, k * .13), (x * 1.04, .2, k * .17), (x * 1.09, .012, k * .2)], .026, frame_, smooth=2, sides=10))
            out.append(lathe([(0, 0), (.034, 0), (.03, .018), (0, .022)], STEEL, at=(x * 1.09, 0, k * .2), sides=12))
        out.append(tube([(x * 1.05, .14, -.175), (x * 1.05, .14, .175)], .014, STEEL, sides=8))
    out.append(tube([(-.578, .14, 0), (.578, .14, 0)], .016, STEEL, sides=8))
    return shade(out, .08, .45, 16)


def wait_bench():
    """A banquette with two buttoned seats on a paneled base, 2.5 by 0.5, seat 0.48 up."""
    base, pale = "#1d5a58 r0.45", "#eaa888"
    out = [box((2.46, .34, .46), (0, .06, -.01), base, r=.012), box((2.4, .06, .42), (0, 0, -.02), "#131a1a r0.6", r=.006),
           box((2.5, .022, .5), (0, .388, 0), STEEL, r=.006)]
    for i in range(4):
        x = -.915 + i * .61
        out += frame(.55, .26, .1, .222, .016, .022, base, x=x)
        out.append(box((.49, .2, .012), (x, .13, .22), base, r=.01))
    for x in (-.625, .625):
        out.append(pad((1.235, .085, .49), (x, .408, 0), LEATHER + pale, .02, .035, cells=4, most=1400))
        out.append(welt(1.22, .475, .48, LEATHER + dark(pale, .35), .045))
        for k in (-.3, 0, .3):
            out.append(lathe([(0, 0), (.016, 0), (.012, .007), (0, .009)], LEATHER + dark(pale, .25), at=(x + k, .507, 0), sides=10))
    return shade(out, .08, .45, 16)


def griddle():
    """A short-order griddle on its stand, with its plate shelf and hood: 2.4 wide, the plate 0.93 up."""
    steel, shade_, plate = "#c9ccd0 r0.3 m0.8", "#8d9094 r0.4 m0.7", "#3a3a3c r0.35 m0.7"
    out = [box((2.4, .76, .74), (.08, .09, -.01), steel, r=.012), box((2.44, .032, .8), (.08, .853, 0), steel, r=.006)]
    for x in (-1.05, -.35, .5, 1.21):
        for z in (-.3, .28):
            out.append(lathe([(0, 0), (.04, 0), (.034, .02), (.024, .03), (.024, .095), (0, .095)], shade_, at=(x, 0, z), sides=14))
    for x in (-.52, .08, .68):  # Oven doors with bar handles.
        out += frame(.56, .46, .15, .366, .016, .02, steel, x=x)
        out.append(tube([(x - .19, .55, .365), (x - .19, .55, .4), (x + .19, .55, .4), (x + .19, .55, .365)], .011, STEEL, smooth=2, sides=8))
    out.append(box((2.36, .15, .02), (.08, .675, .367), shade_, r=.005))
    for x in (-.52, 0, .52):
        out.append(lathe([(0, 0), (.042, 0), (.042, .006), (.03, .01), (.026, .036), (0, .04)], "#17130f r0.4", at=(x, .75, .377), turn=(90, 0, 0), sides=20))
        out.append(box((.007, .048, .006), (x, .727, .416), "#e9e2cf r0.5"))
    out.append(box((1.66, .02, .68), (0, .885, 0), plate, r=.004))
    out.append(cut_out([(-.36, 0), (.36, 0), (.36, .03), (.3, .11), (-.3, .11), (-.36, .03)], .02, steel, at=(0, .9, -.355), r=.004))
    for x in (-.84, .84):
        out.append(box((.02, .06, .7), (x, .89, 0), steel, r=.006))
    out += [box((1.6, .016, .05), (0, .887, .372), "#22211f r0.6"), box((.6, .032, .68), (.98, .885, 0), "lib_model_oak #c9975f", r=.008),
            box((2.4, .024, .3), (.08, 1.322, -.24), STEEL, r=.006)]
    for x in (-1.08, .08, 1.24):
        out.append(box((.024, .46, .024), (x, .885, -.385), STEEL, r=.006))
    out.append(cut_out([(-.42, 0), (.42, 0), (.42, .1), (.12, .75), (-.42, .75)], 2.4, steel, at=(.08, 2.15, .02), turn=(0, -90, 0), r=.008))
    out.append(box((2.42, .035, .02), (.08, 2.15, .45), STEEL, r=.004))
    out.append(box((1.6, .012, .3), (0, 2.137, .05), "#fff0d0 g1.1"))
    out += [box((.008, .66, .006), (x, 2.21, .29), shade_, turn=(-28, 0, 0)) for x in (-.72, .08, .88)]
    out += [tube([(.62, 1.9, -.3), (.62, 1.58, -.3)], .006, STEEL, sides=6), tube([(.37, 1.63, -.3), (.87, 1.63, -.3)], .012, STEEL, sides=8)]
    return shade(out, .1, .45, 14)


def monitor():
    """A security monitor of 1998, 0.52 by 0.43: its glass at z = 0.21, 0.44 by 0.34 from 0.06 up."""
    case, deep = "#2a2c30 r0.45", "#1d1f22 r0.55"
    out = [box((.52, .42, .2), (0, .012, .1), case, r=.022, steps=3), box((.42, .34, .2), (0, .05, -.09), deep, r=.05, steps=3),
           box((.44, .34, .006), (0, .06, .201), "#0c0c0e r0.25", r=.012)]
    out += frame(.49, .39, .035, .204, .02, .03, case)
    out.append(box((.2, .016, .012), (-.08, .018, .2), deep, r=.004))
    for x in (.13, .165, .2):
        out.append(lathe([(0, 0), (.009, 0), (.009, .008), (0, .01)], "#8a8d90 r0.4 m0.6", at=(x, .028, .199), turn=(90, 0, 0), sides=12))
    out += [box((.3, .006, .008), (0, .428, .0 + .03 * i), deep, r=.001) for i in range(5)]
    for x in (-.2, .2):
        for z in (.03, .17):
            out.append(box((.05, .014, .03), (x, 0, z), BLACK, r=.004))
    return shade(out, .05, .4, 16)


def intercom_base():
    """The foot of a paging microphone, 0.16 square, its middle 0.02 forward."""
    case = "#3a3e44 r0.45"
    out = [box((.16, .038, .16), (0, .008, .02), case, r=.014, steps=3), box((.09, .012, .038), (-.02, .044, .075), "#a3251d r0.35", r=.005),
           lathe([(0, 0), (.022, 0), (.022, .008), (.012, .02), (0, .02)], STEEL, at=(0, .045, 0), sides=18)]
    out += [box((.08, .003, .006), (0, .046, -.052 + i * .012), BLACK, r=.001, steps=1) for i in range(3)]
    for x in (-.06, .06):
        for z in (-.04, .08):
            out.append(lathe([(0, 0), (.012, 0), (.012, .01), (0, .01)], BLACK, at=(x, 0, z), sides=10))
    return shade(out, .03, .4, 16)


def register():
    """A shop till of the 1990s, 0.44 wide: the drawer's slot under it, and the numbers' window at z = -0.06, 0.385 up."""
    body, dark_, key = "#cfc4b0 r0.45", "#3a3438 r0.45", "#f4ead8 r0.5"
    out = [box((.43, .012, .4), (0, 0, 0), dark_, r=.004), box((.43, .022, .4), (0, .098, 0), dark_, r=.008)]
    for x in (-.203, .203):
        out.append(box((.026, .09, .4), (x, .01, 0), dark_, r=.008))
    out.append(box((.39, .09, .02), (0, .01, -.19), dark_, r=.005))
    side = [(-.19, 0), (.18, 0), (.18, .035), (.165, .052), (0, .175), (-.03, .2), (-.19, .2)]
    out.append(cut_out(side, .38, body, at=(0, .12, 0), turn=(0, -90, 0), r=.014))
    rise = math.degrees(math.atan2(.123, .165))
    n = (0, math.cos(math.radians(rise)), math.sin(math.radians(rise)))
    pan = (0, .235, .088)
    out.append(box((.33, .006, .17), (0, pan[1], pan[2]), dark_, r=.002, turn=(rise, 0, 0)))
    for i, (y, z) in enumerate(((.273, .038), (.245, .076), (.217, .113), (.189, .151))):
        for j in range(6):
            tone = "#d86c9c r0.45" if (i + j * 2) % 7 == 0 or j == 5 and i > 1 else key
            out.append(box((.038, .016, .03), (-.13 + j * .052, y + .001, z), tone, r=.006, turn=(rise, 0, 0), steps=2))
    out.append(box((.05, .05, .04), (0, .31, -.1), dark_, r=.008))
    out.append(box((.3, .125, .055), (0, .322, -.092), "#1d1f24 r0.5", r=.016, steps=3))
    out.append(box((.25, .075, .004), (0, .346, -.064), "#06100c r0.2", r=.002, steps=1))
    out.append(box((.11, .05, .09), (.14, .3, -.12), body, r=.012))
    out.append(box((.07, .085, .002), (.14, .34, -.135), "#f2efe6 r0.8", turn=(-12, 0, 0)))
    out.append(tube([(-.17, .108, .2), (.17, .108, .2)], .006, STEEL, sides=8))
    return shade(out, .04, .4, 16)


def stand_table():
    """A round steel stand, 0.56 across and 0.755 high."""
    steel = "#a5a9a8 r0.35 m0.8"
    out = [lathe([(0, .725), (.24, .725), (.272, .73), (.28, .737), (.28, .75), (.272, .755), (0, .755)], steel, sides=40),
           lathe([(0, 0), (.22, 0), (.222, .012), (.18, .028), (.07, .05), (.045, .085), (.036, .2), (.036, .66), (.05, .7), (.13, .722), (.13, .727), (0, .727)], steel, sides=28),
           lathe([(.036, 0), (.052, .008), (.052, .026), (.036, .034)], "#3a3e44 r0.5 m0.5", at=(0, .2, 0), sides=24)]
    return shade(out, .08, .35, 16)


def cake_box():
    """A baker's box with its lid tucked in and string round it, 0.36 by 0.2."""
    card_, string = "#f4f0ea r0.8", "#d05070 r0.6"
    out = [box((.352, .17, .352), (0, 0, 0), card_, r=.004), box((.364, .05, .364), (0, .146, 0), card_, r=.006),
           box((.3, .004, .1), (0, .198, .12), "#e6e0d6 r0.8", r=.001, turn=(2, 0, 0)),
           box((.368, .006, .006), (0, .196, 0), string), box((.006, .006, .368), (0, .196, 0), string)]
    for k in (-1, 1):
        out += [box((.006, .2, .004), (0, 0, k * .1835), string), box((.004, .2, .006), (k * .1835, 0, 0), string)]
        out.append(tube([(0, .204, 0), (k * .055, .232, .015), (k * .075, .21, .03), (k * .04, .202, .012), (0, .204, 0)], .0035, string, smooth=4, sides=6))
        out.append(tube([(0, .204, 0), (k * .03, .203, .06), (k * .065, .201, .1)], .003, string, smooth=3, sides=6))
    out.append(flat(.12, .05, (-.08, .05, .1775), "#e9d8b0 r0.7"))
    return shade(out, .03, .35, 16)


def camera_box():
    """The control box on the back of a studio camera, 0.42 by 0.26, its face at z = 0.074: four knobs' collars."""
    case, edge = "#34373c r0.5", "#23252a r0.55"
    out = [box((.42, .26, .07), (0, 0, .035), case, r=.016, steps=3)]
    out += frame(.4, .24, .01, .07, .008, .012, edge)
    out.append(box((.37, .05, .006), (0, .19, .072), "#d9cfb8 r0.75", r=.004))
    for x in (-.135, -.045, .045, .135):
        out.append(lathe([(.03, 0), (.033, .004), (.03, .007), (.028, .008)], "#c9ccce r0.3 m0.8", at=(x, .095, .071), turn=(90, 0, 0), sides=28))
        out.append(lathe([(0, 0), (.022, 0), (.02, .03), (.016, .034), (0, .034)], "#121316 r0.6", at=(x, .095, .071), turn=(90, 0, 0), sides=20))
        out.append(box((.004, .018, .002), (x, .096, .1055), "#e9e2cf r0.5"))
        out += [box((.003, .008, .002), (x + math.sin(a) * .04, .091 + math.cos(a) * .04, .0712), "#e9e2cf r0.5") for a in (-1.9, -.95, 0, .95, 1.9)]
    for x in (-.19, .19):
        for y in (.018, .242):
            out.append(screw(x, y, .07, .007))
    out.append(box((.052, .42, .05), (.12, .24, .03), case, r=.01))
    out += [box((.06, .014, .058), (.12, y, .03), edge, r=.004) for y in (.34, .48, .62)]
    return shade(out, .03, .45, 16)


def long_bench():
    """A waiting bench, 1.72 by 0.37, seat 0.6 up: a stitched pad on a tube frame."""
    steel = "#98a5a8 r0.4 m0.5"
    out = [box((1.68, .025, .33), (0, .535, 0), "#56656e r0.5", r=.006)]
    out += [pad((.56, .06, .36), (x, .556, 0), LEATHER + "#4b6a72", .012, .022, cells=3, most=700) for x in (-.567, 0, .567)]
    for x in (-.78, -.26, .26, .78):
        for z in (-.13, .13):
            out.append(tube([(x, .53, z), (x, .015, z)], .017, steel, sides=10))
            out.append(lathe([(0, 0), (.024, 0), (.021, .018), (0, .02)], BLACK, at=(x, 0, z), sides=12))
        out.append(tube([(x, .22, -.13), (x, .22, .13)], .01, steel, sides=8))
    out += [tube([(-.78, .22, z), (.78, .22, z)], .01, steel, sides=8) for z in (-.13, .13)]
    return shade(out, .06, .4, 16)


# --- Hand tools hung on a board: each stands on y = 0 and lies against z = 0.

TOOL_STEEL = "#8f959a r0.35 m0.85"


def screwdriver(grip, long):
    out = [lathe([(0, 0), (.003, .001), (.0052, .012), (.0052, long - .006), (.008, long - .004), (.008, long + .008), (0, long + .008)], TOOL_STEEL, sides=10),
           lathe([(0, long + .006), (.0105, long + .008), (.012, long + .018), (.0095, long + .028), (.0135, long + .045), (.0135, long + .07), (.01, long + .08), (.006, long + .083), (0, long + .083)], grip + " r0.3", sides=9, crease=20),
           lathe([(.0139, 0), (.0139, .006)], "#e9e2cf r0.4", at=(0, long + .055, 0), sides=9)]
    return shade(out, .02, .35, 12)


def pliers(grip):
    out = []
    for k in (-1, 1):
        out.append(cut_out([(k * .002, .1), (k * .016, .104), (k * .012, .14), (k * .004, .172), (k * .001, .17)][::k], .008, TOOL_STEEL, r=.0015))
        out.append(tube([(k * .006, .104, 0), (k * .013, .08, 0), (k * .03, .04, 0), (k * .026, .006, 0)], .0062, grip + " r0.35", smooth=4, sides=8))
    out.append(lathe([(0, 0), (.014, 0), (.014, .012), (0, .012)], TOOL_STEEL, at=(0, .106, -.006), turn=(90, 0, 0), sides=18))
    out.append(screw(0, .106, .0062, .005))
    return shade(out, .02, .35, 12)


def spanner(long):
    def jaw(y, up, r):
        points = [(math.sin(a) * r, y + math.cos(a) * r * up) for a in [math.radians(d) for d in range(28, 333, 25)]]
        return points + [(-r * .34, y + r * .1 * up), (r * .34, y + r * .1 * up)]
    out = [cut_out(jaw(long - .022, 1, .022), .007, TOOL_STEEL, r=.0015),
           cut_out(rounded(.014, long - .06, .004, steps=2), .005, TOOL_STEEL, at=(0, long / 2, 0), r=.001),
           cut_out(circle(.018, sides=20), .007, TOOL_STEEL, at=(0, .018, 0), r=.0015, holes=[circle(.009, sides=6)[::-1]])]
    return shade(out, .02, .35, 12)


def hammer():
    wood = "lib_model_oak #c08a50"
    out = [lathe([(0, 0), (.014, .004), (.015, .03), (.01, .09), (.011, .25), (.013, .275), (0, .28)], wood, sides=12),
           lathe([(0, -.05), (.015, -.048), (.016, -.035), (.012, -.028), (.017, -.015), (.017, .022), (.011, .03), (.014, .045), (.008, .056), (0, .058)], "#55585b r0.35 m0.85", at=(0, .262, 0), turn=(0, 0, -90), sides=16)]
    return shade(out, .03, .4, 14)


def saw():
    steel = "#a5a9a8 r0.3 m0.85"
    teeth = []
    for i in range(22):
        teeth += [(.034 - .0004 * i, .012 * i + .004), (.043 - .0006 * i, .012 * i + .012)]
    out = [cut_out([(-.018, 0)] + [(.02 + x * .5, y) for x, y in teeth] + [(.045, .28), (-.04, .28)], .0016, steel)]
    grip = [(-.048, .26), (.05, .262), (.058, .3), (.045, .375), (.018, .398), (-.03, .39), (-.05, .355), (-.028, .32), (-.052, .29)]
    out.append(cut_out(grip, .022, "lib_model_oak #a86c3c", r=.006, holes=[rounded(.052, .045, .018, .002, .34, steps=3)[::-1]]))
    out += [screw(x, y, .0115, .006) for x, y in ((-.025, .282), (.028, .285), (.038, .318))]
    return shade(out, .03, .4, 14)


def wire_coil(tone):
    finish = tone + " r0.55"
    out = []
    push = random.Random(tone)
    for i in range(4):
        r = .05 + .004 * push.random()
        dx, dy = push.uniform(-.004, .004), push.uniform(-.004, .004)
        ring = [(dx + math.cos(math.tau * j / 20) * r, .058 + dy + math.sin(math.tau * j / 20) * r, (i - 1.5) * .006 + .003 * math.sin(j)) for j in range(21)]
        out.append(tube(ring, .0038, finish, sides=6))
    out.append(box((.016, .026, .034), (0, .095, 0), "#e9e2cf r0.6", r=.004))
    out.append(lathe([(0, 0), (.006, 0), (.006, .03), (.009, .032), (0, .036)], TOOL_STEEL, at=(0, .106, -.016), turn=(90, 0, 0), sides=10))
    return shade(out, .02, .35, 12)


TOOLS = {"driver_red": lambda: screwdriver("#8c2f22", .12), "driver_amber": lambda: screwdriver("#c8953a", .09),
         "driver_green": lambda: screwdriver("#2d4a35", .065), "pliers_red": lambda: pliers("#8a2a22"), "pliers_blue": lambda: pliers("#27406a"),
         "spanner_long": lambda: spanner(.24), "spanner_short": lambda: spanner(.17), "hammer_hung": hammer, "saw_hung": saw,
         "coil_red": lambda: wire_coil("#7a2f26"), "coil_black": lambda: wire_coil("#23272f"), "coil_tan": lambda: wire_coil("#b8a06a")}


RADIOS = {"radio_walnut": "#6a4630", "radio_black": "#202227", "radio_cream": "#f2e6d6", "radio_pink": "#d86c9c",
          "radio_teal": "#1f8a86", "radio_blush": "#e2bda4", "radio_plum": "#6a3a62"}


def every():
    made = {"breaker_box": breaker_box, "dimmer_cabinet": dimmer_cabinet, "hand_dryer": hand_dryer, "wall_radio": wall_radio,
            "golf_bench": golf_bench, "wait_bench": wait_bench, "griddle": griddle,
            "monitor": monitor, "intercom_base": intercom_base, "register": register, "stand_table": stand_table, "cake_box": cake_box, "camera_box": camera_box, "long_bench": long_bench}
    made.update(TOOLS)
    made.update({name: (lambda tone=tone: clock_radio(tone)) for name, tone in RADIOS.items()})
    return made


if __name__ == "__main__":
    start()
    made = {name: make() for name, make in every().items()}
    for name, things in made.items():
        print(name, triangles(things))
    if "--look" in sys.argv:
        sheet_of(made, ROOT / "out/look/service_things.jpg")
    else:
        pack("art/models/service_things", made, "A breaker box, a dimmer cabinet, a griddle, a till, a monitor, a stand, a cake box, clock radios, a hand dryer, a shelf radio and padded benches", "tools/assets/service_things.py")
