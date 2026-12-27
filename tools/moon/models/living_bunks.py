#!/usr/bin/env python3
"""The moon base's bunk room: bunks, lockers, the washroom, the doctor's corner, the exercise corner, laundry, desk.

  python3 tools/moon/models/living_bunks.py [folder for pictures | -] [only this group]

The places of taps, dials and levers are those of the scripts in game/props/moon/living_*.gd.
"""
from living_kit import *

HI, W2 = 1.15, 1.025 # A bunk's height and half its width.


@group
def bunk():
    """One bunk as a molded pod. The origin is at the middle of the front edge, on its floor."""
    hole = [(x, y) for x, y in rounded(1.86, .81, .15, 0, .69, 8)][::-1]
    made = [cut_out(rounded(2.05, HI - .004, .03, 0, HI / 2), .044, ENAMEL, (0, 0, -.004), r=.01, holes=[hole])]
    made.append(loft([[(x * k, .69 + (y - .69) * k2, z) for x, y in hole] for z, k, k2 in ((.017, 1.006, 1.012), (.0225, 1.0, 1.0), (.018, .992, .982), (-.02, .988, .975))], PANEL, crease=60))
    # The inside: smooth end panels, a buttoned back in sage vinyl, a molded shelf at the foot and a lining overhead.
    made += [box((.035, HI - .03, .93), (s * (W2 - .018), .015, -.485), ENAMEL) for s in (-1, 1)] + [box((2.03, .03, .93), (0, HI - .032, -.485), ENAMEL), box((2.0, .27, .9), (0, .012, -.48), PANEL)]
    pads = []
    for i in range(6):
        pads += soft_top(.318, .66, .03, (0, 0, 0), "#8fa392", r=.02, piped=False, puff=.35)
        held(pads[-1:], ((i - 2.5) * .321, .74, -.945), (90, 0, 0))
    made += pads
    made += [box((1.93, .02, .014), (0, 1.075, -.93), CHROME, r=.004), box((1.93, .02, .014), (0, .395, -.93), CHROME, r=.004)]
    made += held(grille(.16, .1, (0, 0, 0), 6, frame=ENAMEL), (-W2 + .037, .98, -.35), (0, 90, 0)) # Air, at the head.
    made += held(label(.42, .05, (0, 0, 0)), (-.62, .2255, .0185)) + [box((1.8, .008, .006), (0, .262, .018), ORANGE, r=.002, steps=1)]
    made += bolts([(sx * .985, y, .018) for sx in (-1, 1) for y in (.06, .5, .9, 1.09)], r=.0075)
    # Openings for two drawers, and a rail along the mattress.
    made += [box((.86, .145, .004), (s * .47, .038, .0165), HOLE) for s in (-1, 1)]
    made += [brushed(tube([(.1, .47, .0), (.1, .52, .012), (.8, .52, .012), (.8, .47, .0)], .009, "#ffffff", sides=10, smooth=3))]
    return {"bunk": ({"body": shade(made, .07, .4)}, True)}, (1.0, 1.5, 2.7), (0, .55, -.2)


@group
def bunk_stack():
    """What a pair of bunks stands on, with the ladder and the top. The origin is on the floor under the front edge."""
    made = [box((2.0, .05, .88), (0, 0, -.5), CHAR), box((2.05, .014, .94), (0, 2.35, -.48), ENAMEL, r=.004)]
    made += [brushed(tube([(-.98, 2.36, -.03), (-.98, 2.45, -.03), (.98, 2.45, -.03), (.98, 2.36, -.03)], .009, "#ffffff", sides=10, smooth=3))]
    x, bags, made = 0, made, []
    made += [brushed(tube([(x + s * .15, 0, .16), (x + s * .15, 1.2, .1), (x + s * .15, 1.86, .1), (x + s * .15, 1.9, .06), (x + s * .15, 1.9, .015)], .0145, "#ffffff", sides=12, smooth=3)) for s in (-1, 1)]
    for i in range(5):
        y = .3 + i * .285
        z = .16 - .06 * min(1, y / 1.2)
        made += [box((.29, .024, .05), (x, y, z), ORANGE if i == 4 else PANEL, r=.008), *[box((.24, .0025, .005), (x, y + .0235, z - .015 + k * .01), RUBBER) for k in range(4)]]
    made += [lathe([(0, 0), (.022, 0), (.024, .01), (.018, .03), (.0148, .04)], RUBBER, (x + s * .15, 0, .16), sides=14) for s in (-1, 1)] + [tube([(x + s * .15, y, .115 if y < 1 else .1), (x + s * .15, y, .015)], .009, CHROME, sides=8) for s in (-1, 1) for y in (.9, 1.5)]
    ladder, made = shade(made, .03, .35), bags
    # What there is no room for below: two bags and a rolled mattress.
    made += [cloth(loft([oval(.24 * k, .26 * k, 0, 0, 0, 20) for k in (.75, .96, 1, 1, .96, .75)] and [[(px, y, pz) for px, _, pz in oval(.25 * k, .25 * k, 0, 0, 0, 20)] for k, y in ((.7, -.3), (.95, -.28), (1, -.15), (1.03, .02), (1, .16), (.95, .28), (.7, .3))], "#ffffff", (-.1, 2.49, -.5), (0, 8, 90), low=True, high=True, crease=70), "#4f6256")]
    made += [cloth(tube([(-.18, 2.55, -.375), (-.16, 2.62, -.36), (0, 2.63, -.34), (.02, 2.56, -.36)], .008, "#ffffff", sides=8, smooth=3), "#3b4a3a")]
    roll = lathe([(0, 0), (.12, 0), (.125, .01), (.125, .59), (.12, .6), (0, .6)], "#ffffff", (.35, 2.49, -.5), (0, 0, -90), sides=28)
    made += [cloth(roll, "#e3dbc4")] + [vinyl(lathe([(.127, 0), (.129, .003), (.129, .025), (.127, .028)], "#ffffff", (.45 + k, 2.49, -.5), (0, 0, -90), sides=28), "#5c3d28") for k in (0, .35)]
    return {"bunk_stack": ({"body": shade(made, .07, .4)}, True), "ladder": ({"body": ladder}, True)}, (1.4, 2.2, 3.4), (0, 1.3, 0)


def drawer_front():
    w, h = .85, .135
    d = [cut_out(rounded(w, h, .012), .018, SAGE, (0, 0, .004), r=.005), loft([[(px * k, py * q, z) for px, py in rounded(.16, .034, .016, 0, 0, 4)] for z, k, q in ((.013, 1, 1), (.026, .96, .9), (.034, .84, .6), (.036, .7, .4))], CHROME, high=True)]
    d += [box((w - .06, .01, .5), (0, -.055, -.25), PANEL)] + [box((.01, .1, .5), (s * (w / 2 - .035), -.055, -.25), PANEL) for s in (-1, 1)] + [box((w - .06, .1, .01), (0, -.055, -.5), PANEL)]
    for i, c in enumerate(("#d8cba8", "#8fa392", "#a0482a")):
        d += held(folded(.22, .07, .3, c), (-.25 + i * .25, -.045, -.2), (0, 3 * i - 3, 0))
    return shade(d, .03, .4)


@group
def parts():
    out = {"bunk_drawer": drawer_front()}
    # The reading lamp: a round foot on the end wall, a bent arm and a slotted cone. The bulb is the script's.
    l = [lathe([(.028, 0), (.028, .004), (.02, .01), (.01, .014)], CHROME, (0, 0, 0), (0, 0, -90), sides=20), tube([(.01, 0, 0), (.05, .035, 0), (.09, .03, .01), (.095, .01, .02)], .0052, CHROME, sides=8, smooth=4)]
    l += held([lathe([(.047, 0), (.049, .003), (.044, .012), (.03, .05), (.022, .068), (.014, .076), (0, .078)], ORANGE, sides=26), lathe([(0, .068), (.02, .062), (.028, .046), (.042, .01), (.047, .001)], "#f6ecd2 r0.5", sides=26)] + [box((.003, .014, .006), (.032 * math.cos(a), .042, .032 * math.sin(a)), HOLE, turn=(0, -math.degrees(a), 0)) for a in (math.tau * i / 7 for i in range(7))], (.095, -.06, .02), (0, 0, 14))
    out["bunk_lamp"] = shade(l, .03, .3)
    # A locker's door, .436 wide and 1.8 high, hinge at the origin and its middle at y 0.
    w = .436
    d = [cut_out(rounded(w, 1.8, .012, w / 2, 0), .018, SAGE, r=.004), frame_round(w - .05, 1.72, 0, .009, [(0, .0004), (.002, .0035), (.007, .0035), (.01, .0004)], SAGE, w / 2)]
    for y in (.76, -.76):
        d += grille(.22, .11, (w / 2, y, .0095), 6, SAGE_DARK, SAGE)
    d += held(label(.25, .046, (0, 0, 0)), (w / 2, .56, .009)) + [box((.036, .15, .003), (w - .058, -.075, .0095), CHROME, r=.001, steps=1), box((.022, .1, .022), (w - .058, -.05, .012), ORANGE, r=.007, steps=2), lathe([(.009, 0), (.009, .004), (.007, .005), (0, .005)], CHROME, (w - .058, -.11, .009), (90, 0, 0), sides=14)]
    d += [lathe([(.007, -.04), (.007, .04)], CHROME, (.0, y, .006), sides=10) for y in (-.7, 0, .7)]
    out["locker_door"] = shade(d, .03, .4)
    # Shower: the pipe with its rose and the valve.
    s_ = [tube([(0, 1.3, -.44), (0, 2.08, -.44), (0, 2.13, -.4), (0, 2.13, -.2), (0, 2.08, -.12)], .0115, CHROME, sides=12, smooth=4), lathe([(0, 2.016), (.07, 2.016), (.077, 2.022), (.075, 2.032), (.03, 2.05), (.018, 2.075), (.016, 2.09)], CHROME, (0, 0, -.12), sides=30), *[lathe([(.02, 0), (.02, .006), (.0125, .01)], CHROME, (0, y, -.455), (90, 0, 0), sides=16) for y in (1.5, 1.95)]]
    s_ += [lathe([(.0022, 0), (0, -.001)][::-1], HOLE, (r * math.cos(a), 2.0158, -.12 + r * math.sin(a)), sides=5) for r, n in ((.02, 6), (.042, 11), (.06, 16)) for a in (math.tau * i / n for i in range(n))]
    s_ += [cut_out(rounded(.18, .15, .02), .012, CHROME, (0, 1.24, -.45), r=.004), *bolts([(sx * .078, 1.24 + sy * .062, -.444) for sx in (-1, 1) for sy in (-1, 1)], r=.004)] + held(label(.15, .03, (0, 0, 0)), (0, 1.285, -.444))
    out["shower_pipe"] = shade(s_, .03, .35)
    out["shower_lever"] = shade([lathe([(.024, 0), (.024, .008), (.018, .014), (.014, .03), (0, .032)], CHROME, (0, 0, 0), (90, 0, 0), sides=22), loft([[(px * k, y, .022 + pz * k2) for px, pz in rounded(.024, .012, .005, 0, 0, 3)] for y, k, k2 in ((.012, .8, 1), (0, 1, 1), (-.05, .8, .9), (-.075, 1.0, .8), (-.082, .7, .5))], ORANGE, low=True, high=True)], .02, .3)
    # The washstand's tap, and the rack of seven brushes with their cup.
    t = [lathe([(.026, 0), (.026, .006), (.018, .012), (.015, .03), (.014, .06)], CHROME, (0, .87, -.17), sides=22), tube([(0, .92, -.17), (0, 1.04, -.17), (0, 1.1, -.15), (0, 1.09, -.08), (0, 1.025, -.06)], .0105, CHROME, sides=12, smooth=5)]
    for s in (-1, 1):
        t += [lathe([(.02, 0), (.02, .005), (.012, .012), (.012, .026), (.021, .032), (.021, .046), (.014, .05), (0, .05)], CHROME, (s * .1, .87, -.17), sides=18), lathe([(.011, .05), (.009, .0525), (0, .0525)], ORANGE if s > 0 else PANEL, (s * .1, .87, -.17), sides=12)]
    out["wash_tap"] = shade(t, .03, .35)
    r = [box((.36, .01, .07), (0, 1.205, -.185), CHROME, r=.004), box((.36, .01, .07), (0, 1.13, -.185), CHROME, r=.004)] + [box((.01, .085, .07), (s * .175, 1.13, -.185), CHROME, r=.003) for s in (-1, 1)]
    for i, c in enumerate(("#23303e", "#a84e2a", "#8fa392", "#c89a34", "#6f7a3a", "#d2571e", "#d8d4c6")):
        x = (i - 3) * .045
        r += [tube([(x, 1.142, -.185), (x, 1.24, -.183), (x, 1.292, -.172)], .0034, c + " r0.3", sides=6, smooth=2), box((.009, .028, .011), (x, 1.27, -.169), "#f4f4ee r0.9", r=.0015, steps=1, turn=(10, 0, 0))]
    r += [loft([[(.23 + px, y, -.18 + pz) for px, pz in rounded(.05 * k, .034 * k2, .012, 0, 0, 3)] for y, k, k2 in ((1.13, .5, .5), (1.137, .5, .5), (1.137, .9, .9), (1.2, 1, .8), (1.245, 1.05, .1))], "#e9e6da r0.3", low=True, high=True), box((.052, .02, .003), (.23, 1.17, -.163), "#a0482a r0.3")]
    out["brushes"] = shade(r, .02, .35)
    out["soap_dish"] = shade([lathe([(0, 0), (.04, 0), (.055, .012), (.052, .014), (.038, .006), (0, .005)], CREAM, (.26, .872, .06), sides=22), box((.055, .02, .035), (.26, .878, .06), "#e2a893 r0.5", r=.008, steps=3)], .02, .35)
    # Medicine cabinet's door: hinge at the origin.
    m = [cut_out(rounded(.496, .596, .02, .25, 0), .022, ENAMEL, r=.006), frame_round(.45, .55, 0, .011, [(0, .0004), (.002, .003), (.006, .003), (.008, .0004)], ENAMEL, .25), cut_out([(.25 + a, .08 + c) for a, c in ((-.018, -.065), (.018, -.065), (.018, -.018), (.065, -.018), (.065, .018), (.018, .018), (.018, .065), (-.018, .065), (-.018, .018), (-.065, .018), (-.065, -.018), (-.018, -.018))], .004, ORANGE, (0, 0, .0125), r=.001), *held(bow(.1, (0, 0, 0)), (.46, 0, .011)), *held(label(.33, .04, (0, 0, 0)), (.25, -.06, .011))]
    m += [lathe([(.006, -.03), (.006, .03)], CHROME, (0, y, .008), sides=8) for y in (-.22, .22)]
    out["medicine_door"] = shade(m, .03, .4)
    # A medicine bottle in glass, white for dyeing by color: three kinds.
    out["pills"] = shade([lathe([(0, 0), (.034, 0), (.038, .006), (.038, .09), (.032, .104), (.021, .112), (.02, .126), (0, .126)], "#7a3a1c r0.3", sides=24), lathe([(.024, .12), (.0245, .147), (.022, .15), (0, .15)], "#efece2 r0.5", sides=24), lathe([(.0385, .02), (.0385, .082)], "#f1ead6 r0.9", sides=24)], .02, .3)
    out["jar"] = shade([lathe([(0, 0), (.036, 0), (.04, .006), (.04, .08), (.034, .088)], "#dfe6e0 r0.3", sides=24), lathe([(.037, .086), (.039, .09), (.039, .108), (.036, .112), (0, .112)], "#33506a r0.3", sides=24), lathe([(.0405, .016), (.0405, .07)], "#f1ead6 r0.9", sides=24)], .02, .3)
    out["dropper"] = shade([lathe([(0, 0), (.028, 0), (.031, .005), (.031, .06), (.012, .08), (.012, .09)], "#6f7a3a r0.3", sides=20), lathe([(.015, .088), (.015, .1), (.009, .104), (.012, .115), (.012, .135), (.007, .146), (0, .148)], "#2a2d2e r0.9", sides=16), lathe([(.0315, .012), (.0315, .052)], "#f1ead6 r0.9", sides=20)], .02, .3)
    # Cords: a wooden grip on two straps, its ring at the origin.
    g = [lathe([(0, -.062), (.0135, -.06), (.0145, -.04), (.017, 0), (.0145, .04), (.0135, .06), (0, .062)], "#c89a63 r0.5", (0, -.078, 0), (0, 0, 90), sides=16), lathe([(.012, -.006), (.016, 0), (.012, .006)], CHROME, (0, -.004, 0), (90, 0, 0), sides=14)]
    g += [cloth(tube([(0, -.012, 0), (s * .058, -.055, 0), (s * .058, -.078, 0)], .0048, "#ffffff", sides=6, smooth=2), "#e3dbc4") for s in (-1, 1)]
    out["cord_grip"] = shade(g, .02, .35)
    # Bicycle: crank set (axle along x at the origin), pedal, flywheel, and the head with its dial.
    c = [lathe([(0, -.006), (.078, -.006), (.082, -.003), (.082, .003), (.078, .006), (0, .006)], CHROME, (.05, 0, 0), (0, 0, 90), sides=40), *[lathe([(.014, -.0075), (.014, .0075)], HOLE, (.05, .045 * math.cos(a), .045 * math.sin(a)), (0, 0, 90), sides=14) for a in (math.tau * i / 5 for i in range(5))]]
    for s in (-1, 1):
        c += [loft([[(s * (.05 + .035 * t) + a, s * .17 * t * 1.0 + 0, 0 + b_) for a, b_ in rounded(.014, .026 - .008 * t, .005, 0, 0, 3)] for t in (0, .5, 1)], CHROME, low=True, high=True, turn=(0, 0, 0)), lathe([(.014, 0), (.014, .02), (.008, .024), (0, .024)], CHROME, (s * .078, s * .17, 0), (0, 0, -90 * s), sides=14)]
    out["cranks"] = shade(c, .02, .35)
    out["pedal"] = shade([box((.095, .02, .075), (0, -.01, 0), RUBBER, r=.006), *[box((.095, .004, .008), (0, .0095, -.026 + i * .013), RUBBER, r=.0015, steps=1) for i in range(5)], *[box((.006, .024, .08), (s * .048, -.012, 0), CHROME, r=.002, steps=1) for s in (-1, 1)]], .02, .35)
    f = [lathe([(.19, -.02), (.232, -.022), (.245, -.018), (.248, -.006), (.243, 0), (.248, .006), (.245, .018), (.232, .022), (.19, .02), (.186, 0), (.19, -.02)], "#c9cec8 r0.3", (0, 0, 0), (0, 0, 90), sides=56, crease=30), lathe([(.012, -.045), (.032, -.04), (.036, -.02), (.036, .02), (.032, .04), (.012, .045)], CHROME, (0, 0, 0), (0, 0, 90), sides=24)]
    for i in range(5):
        a = math.tau * i / 5
        f.append(loft([[(p, (.03 + .16 * t) * math.cos(a) - q * math.sin(a), (.03 + .16 * t) * math.sin(a) + q * math.cos(a)) for p, q in rounded(.016, .042 - .016 * t, .006, 0, 0, 3)] for t in (0, .5, 1)], ORANGE))
    out["flywheel"] = shade(f, .04, .4)
    h = [lathe([(0, -.062), (.05, -.06), (.082, -.045), (.092, -.02), (.094, 0), (.09, .008), (.083, .008), (.082, .0)], SAGE, (0, 0, 0), (90, 0, 0), sides=40), lathe([(.0825, .0005), (0, .001)], "#f0ece0 r0.5", (0, 0, 0), (90, 0, 0), sides=32), lathe([(.02, 0), (.02, .03)], CHROME, (0, -.03, -.075), sides=16)]
    h += [box((.0018, .008 if i % 5 else .013, .0006), (.077 * math.sin(a), .077 * math.cos(a) - .0065 * 0 - .004, .0014), CHAR, turn=(0, 0, -math.degrees(a))) for i in range(31) for a in (math.radians(-120.3 + 8.02 * i),)]
    out["bike_dial"] = shade(h, .02, .3)
    out["bike_bell"] = shade([lathe([(0, 0), (.022, 0), (.0235, .003), (.022, .013), (.014, .021), (.004, .024), (0, .027)], CHROME, sides=24), lathe([(.009, -.012), (.009, 0)], CHAR, sides=10), box((.026, .003, .01), (.022, .0, .012), CHROME, r=.001, steps=1)], .02, .3)
    # A desk lamp: foot, two arms with a spring, and a shade with vents. The bulb is the script's.
    k = [lathe([(0, 0), (.08, 0), (.083, .005), (.08, .014), (.03, .024), (.014, .03), (.012, .045)], "#6f7a3a r0.3", sides=32), tube([(0, .04, 0), (-.045, .21, 0)], .0065, CHROME, sides=10), tube([(-.045, .21, 0), (.09, .41, 0)], .0065, CHROME, sides=10), lathe([(.013, -.01), (.013, .01)], CHAR, (-.045, .21, 0), (90, 0, 0), sides=16), lathe([(.011, -.01), (.011, .01)], CHAR, (.09, .41, 0), (90, 0, 0), sides=16)]
    k += [tube([(-.045 + .0036 * math.cos(i * 1.3) + .135 * i / 60 * .5, .225 + .2 * i / 60 * .5 + .0, .0036 * math.sin(i * 1.3) + .012) for i in range(60)], .0011, CHROME, sides=4)]
    k += held([lathe([(.088, 0), (.091, .003), (.086, .012), (.06, .065), (.04, .085), (.03, .09), (.028, .115), (.02, .12), (0, .12)], "#6f7a3a r0.3", sides=36), lathe([(0, .08), (.036, .08), (.056, .062), (.084, .01), (.088, .001)], "#f6ecd2 r0.5", sides=36)], (.135, .33, 0), (0, 0, 8))
    out["desk_lamp"] = shade(k, .03, .35)
    return {"parts_bunks": (out, False)}, (.8, .7, 1.8), (.2, .1, 0)


@group
def keepsakes():
    """What the crew keeps in the bunks. Each stands on y 0 at its middle, its back to -z."""
    out = {}
    # The shelf, .9 wide, its back at z 0 and its top at y 0. Books stand on it from the left.
    out["shelf"] = shade([board((.9, .016, .145), (0, -.016, .075), TEAK, .004, along="x"), brushed(tube([(-.445, .024, .138), (.445, .024, .138)], .0035, "#ffffff", sides=8))] + [tube([(x, -.002, .138), (x, .024, .138)], .0025, CHROME, sides=6) for x in (-.44, -.15, .15, .44)] + [box((.014, .05, .09), (s * .4, -.064, .045), CHROME, r=.003) for s in (-1, 1)], .04, .4)
    for k, (wide, seed) in enumerate(((.17, 0), (.21, 3), (.15, 6))):
        out[f"books_{k}"] = shade(books(0, wide, 0, .07, seed, .11, .145), .04, .4)
    # A travel clock in its leather case, opened up. The hands are the script's.
    c = [vinyl(cut_out(rounded(.11, .1, .016, 0, .052), .03, "#ffffff", (0, 0, 0), (-8, 0, 0), r=.005), "#5a2f22"), vinyl(box((.108, .006, .075), (0, 0, .05), "#ffffff", r=.0025), "#5a2f22"), pile(box((.096, .001, .064), (0, .0058, .05), "#ffffff"), "#a0482a")]
    c += held([lathe([(.043, 0), (.044, .004), (.041, .006), (.039, .004)], "#b08d4a r0.3 m0.9", (0, 0, 0), (90, 0, 0), sides=32), lathe([(.04, .001), (0, .0012)], "#f4efe0 r0.5", (0, 0, 0), (90, 0, 0), sides=28)] + [box((.002, .0075 if i % 3 else .011, .0006), (.034 * math.sin(a), .034 * math.cos(a) - .004, .0014), CHAR, turn=(0, 0, -math.degrees(a))) for i in range(12) for a in (math.tau * i / 12,)], (0, .052, .0152), (-8, 0, 0))
    out["travel_clock"] = shade(c, .02, .35)
    # A transistor radio with a pierced front, a tuning wheel, a leather strap and its rod drawn out.
    r = [box((.17, .11, .042), (0, 0, 0), "#d2571e r0.3", r=.011, steps=3), cut_out(rounded(.156, .096, .008, 0, .055), .003, "#e9e2cc r0.5", (0, 0, .0215), r=.001)]
    r += [lathe([(.0022, 0), (0, .0002)], HOLE, (-.062 + .0085 * i, .022 + .0085 * j, .0231), (90, 0, 0), sides=6) for i in range(9) for j in range(8)]
    r += [lathe([(.026, 0), (.026, .003), (.022, .005), (0, .005)], CHROME, (.048, .066, .0225), (90, 0, 0), sides=28), lathe([(.013, .005), (.012, .012), (0, .012)], "#d2571e r0.3", (.048, .066, .0225), (90, 0, 0), sides=20), box((.0015, .008, .0006), (.048, .08, .0278), CHAR), cut_out(rounded(.044, .012, .002, .048, .022), .001, CHROME, (0, 0, .0233))]
    r += [lathe([(.009, 0), (.009, .006), (0, .006)], CHAR, (x, .108, 0), sides=12) for x in (-.05, -.025)] + [vinyl(tube([(-.086, .08, 0), (-.105, .05, .01), (-.1, .0, .018), (-.086, .03, .004)], .0035, "#ffffff", sides=6, smooth=4), "#5a2f22")]
    r += [tube([(.074, .1, -.008), (.086, .16, -.01)], .0022, CHROME, sides=8), tube([(.086, .16, -.01), (.1, .24, -.014)], .0014, CHROME, sides=6), lathe([(0, 0), (.0028, .002), (0, .005)], CHROME, (.1, .238, -.014), sides=8)]
    out["radio"] = shade(r, .02, .35)
    # A ball cap in orange felt with a stiff bill and stitched panels.
    def dome(a, e): return (.088 * math.cos(e) * math.sin(a), .1 * math.sin(e) ** .85 + .004, .1 * math.cos(e) * math.cos(a))
    crown = loft([[dome(math.tau * i / 32, math.radians(d)) for i in range(32)] for d in (0, 12, 26, 42, 58, 72, 84)], "#ffffff", high=True, crease=80)
    k = [cloth(crown, "#d2571e"), cloth(lathe([(0, -.002), (.009, 0), (.007, .005), (0, .006)], "#ffffff", (0, .103, 0), sides=12), "#d2571e")]
    k += [cloth(tube([dome(a, math.radians(d)) for d in (2, 20, 40, 60, 80, 88)], .0014, "#ffffff", sides=5), "#8a3410") for a in (math.tau * i / 6 for i in range(6))]
    n = 14
    outer = [(.092 * math.sin(a), .006 - .022 * abs(math.sin(a)) ** 2 + .004, .098 * math.cos(a) + .062 * math.cos(a * 1.15) ** .8) for a in (math.radians(-68 + 136 * i / n) for i in range(n + 1))]
    inner = [(.087 * math.sin(a), .008, .099 * math.cos(a)) for a in (math.radians(-68 + 136 * i / n) for i in range(n + 1))]
    k.append(cloth(loft([[(x, y + h, z) for x, y, z in outer] + [(x, y + h, z) for x, y, z in inner[::-1]] for h in (0, .0035)], "#ffffff", low=True, high=True, crease=40), "#d2571e"))
    k += [cloth(cut_out(rounded(.045, .035, .008), .002, "#ffffff", (0, .045, .0945), (-22, 0, 0), r=.0008), "#ece5cf")]
    out["cap"] = shade(k, .02, .4)
    # A stethoscope hung by its spring, hook at the origin.
    s_ = [lathe([(.004, 0), (.006, .012), (.011, .016), (.009, .02), (0, .021)], CHROME, (0, 0, 0), (90, 0, 0), sides=14)]
    s_ += [tube([(s * .012, .01, .012), (s * .032, -.03, .014), (s * .036, -.1, .014), (s * .01, -.17, .013)], .0032, CHROME, sides=8, smooth=5) for s in (-1, 1)] + [lathe([(0, -.006), (.006, -.004), (.007, .002), (.004, .008), (0, .009)], RUBBER, (s * .012, .013, .012), (0, 0, -60 * s), sides=12) for s in (-1, 1)]
    s_ += [tube([(s * .01, -.17, .013), (s * .012, -.21, .013), (0, -.25, .013)], .0045, RUBBER, sides=8, smooth=4) for s in (-1, 1)] + [tube([(0, -.25, .013), (-.008, -.31, .014), (.03, -.35, .014), (.055, -.31, .014), (.045, -.25, .016), (.03, -.27, .019)], .0045, RUBBER, sides=8, smooth=5)]
    s_ += [lathe([(0, 0), (.02, 0), (.023, .003), (.021, .006), (.008, .01), (.006, .016), (0, .016)], CHROME, (.02, -.29, .012), (90, 0, 0), sides=24)]
    out["stethoscope"] = shade(s_, .02, .35)
    # A baseball with its red seam.
    b_ = [vinyl(lathe([(.036 * math.sin(math.pi * i / 18), -.036 * math.cos(math.pi * i / 18)) for i in range(19)], "#ffffff", sides=28), "#ece4cf")]
    def seam(t):
        a, b2 = .44, .56
        x, y, z = math.cos(t) * (1 - b2 * .5) + math.cos(3 * t) * b2 * .38, math.sin(t) * (1 - b2 * .5) - math.sin(3 * t) * b2 * .38, math.sin(2 * t) * .75
        n_ = math.sqrt(x * x + y * y + z * z)
        return [v / n_ * .0362 for v in (x, y, z)]
    b_ += [tube([seam(math.tau * i / 72) for i in range(73)], .0011, "#b03a22 r0.5", sides=5)]
    for i in range(54):
        p, q = Vector(seam(math.tau * i / 54)), Vector(seam(math.tau * (i + .5) / 54))
        across = (q - p).cross(p).normalized() * .0042
        b_.append(tube([tuple(p - across), tuple(p * 1.008), tuple(p + across)], .0005, "#b03a22 r0.5", sides=4))
    out["baseball"] = shade(b_, .01, .4)
    # Folded linen, and a pair of slim pillows in their cases.
    out["sheets_cream"] = shade(sum((held(folded(.3, .055, .34, c, i), (0, .056 * i, 0), (0, 2 * i - 2, 0)) for i, c in enumerate(("#e8dfc6", "#ece6d4", "#e8dfc6"))), []), .03, .4)
    out["sheets_warm"] = shade(sum((held(folded(.3, .06, .34, c, i), (0, .061 * i, 0), (0, 2 - 2 * i, 0)) for i, c in enumerate(("#c4922c", "#a0482a", "#c4922c"))), []), .03, .4)
    out["sheets_sage"] = shade(sum((held(folded(.3, .05, .34, c, i), (0, .051 * i, 0), (0, 3 * i - 2, 0)) for i, c in enumerate(("#8fa392", "#e8dfc6"))), []), .03, .4)
    return {"parts_bunk_things": (out, False)}, (.5, .5, 1.6), (.3, .05, 0)


@group
def lockers():
    """Seven lockers' case, open in front. Doors are apart."""
    w, made = .46, []
    L = 7 * w + .02
    made += [box((L, .1, .36), (0, 0, -.01), CHAR), box((L, .014, .4), (0, .096, 0), SAGE), box((L, .012, 1.86), (0, 1.03, -.197), SAGE_DARK, turn=(90, 0, 0))]
    made[-1] = made[-1]
    bpy.data.objects.remove(made.pop())
    made += [box((L, 1.86, .012), (0, .1, -.197), SAGE_DARK), loft([ring(L + .02 - i, .42 - i, .02, y, 0, 0, 3) for y, i in ((1.945, .008), (1.95, 0), (1.975, 0), (1.982, .012))], SAGE, low=True, high=True)]
    made += [box((.018, 1.85, .395), ((i - 3.5) * w, .1, 0), SAGE, r=.002, steps=1) for i in range(8)]
    made += [box((w - .02, .012, .34), ((i - 3) * w, 1.76, -.01), PANEL) for i in range(7)] + [tube([((i - 3) * w - w / 2 + .01, 1.705, 0), ((i - 3) * w + w / 2 - .01, 1.705, 0)], .008, CHROME, sides=10) for i in range(7)]
    for i in range(7): # What lies on the shelf inside each: hats, boxes, towels.
        x = (i - 3) * w
        made += held(folded(.26, .08, .22, ("#d8cba8", "#8fa392", "#a0482a", "#c4922c")[i % 4]), (x - .04, 1.774, .02))
    # On top: a helmet bag, a case, a ball of cord.
    made += [box((.5, .15, .32), (-1.1, 1.983, 0), "#5c3d28 r0.5", r=.02, steps=3), *[box((.03, .152, .325), (-1.1 + s * .17, 1.982, 0), "#3a271a r0.5", r=.012) for s in (-1, 1)], *grip(.12, (-1.1, 2.06, .165)), box((.42, .13, .3), (-.52, 1.983, 0), "#6f7a3a r0.5", r=.02, steps=3), *grip(.11, (-.52, 2.05, .155))]
    made += held(folded(.36, .16, .3, "#c4922c"), (1.05, 1.983, 0)) + held(folded(.34, .1, .28, "#8fa392"), (1.05, 2.145, 0), (0, 4, 0))
    return {"lockers": ({"body": shade(made, .08, .45)}, True)}, (1.5, 1.8, 3.4), (0, 1.0, 0)


@group
def cabin_end():
    """What stands between the two stacks of a cabin, against the wall: a folding desk, a mirror, a shelf, hooks. 1.2 wide."""
    made = [board((1.16, .024, .34), (0, .73, .18), TEAK, .008, along="x"), board((1.16, .1, .018), (0, .63, .02), TEAK, .003, along="x")]
    for s in (-1, 1):
        made += [brushed(tube([(s * .5, .66, .03), (s * .5, .66, .06), (s * .5, .725, .31)], .008, "#ffffff", sides=8)), box((.02, .1, .02), (s * .5, .63, .02), CHROME, r=.003)]
    # A round-cornered mirror with a lamp over it, and a cloth board beside for cards.
    made += [cut_out(rounded(.42, .6, .06, -.3, 1.45), .012, CHROME, (0, 0, .012), r=.004), cut_out(rounded(.395, .575, .05, -.3, 1.45), .003, "#b9c4c0 r0.3 m0.9", (0, 0, .0185)), box((.3, .035, .05), (-.3, 1.8, .03), ENAMEL, r=.012, steps=3), box((.26, .004, .03), (-.3, 1.797, .03), "#fff0d2 r0.5 g1.3")]
    made += [cloth(cut_out(rounded(.5, .6, .01, .26, 1.45), .012, "#ffffff", (0, 0, .01), r=.002), "#c4a468"), wood(frame_round(.53, .63, 1.45, .002, [(0, 0), (0, .018), (.004, .021), (.012, .021), (.016, .012)], "#ffffff", .26), TEAK)]
    made += [box((.1, .13, .001), (.14, 1.52, .017), "#e9dfc6 r0.9", turn=(0, 0, 4)), box((.12, .08, .001), (.33, 1.6, .017), "#cdd6cc r0.9", turn=(0, 0, -5)), box((.09, .12, .001), (.4, 1.3, .017), "#e6d2a0 r0.9", turn=(0, 0, 3)), box((.13, .09, .001), (.17, 1.27, .017), "#ece8dc r0.9", turn=(0, 0, -3))]
    made += [lathe([(.004, 0), (.005, .003), (0, .006)], ORANGE, (x, y, .018), (90, 0, 0), sides=8) for x, y in ((.14, 1.64), (.33, 1.67), (.4, 1.41), (.17, 1.35))]
    # A shelf along the top with a rail, and books, a clock and a cup.
    made += [board((1.16, .02, .2), (0, 1.98, .11), TEAK, .005, along="x"), brushed(tube([(-.57, 2.05, .2), (.57, 2.05, .2)], .004, "#ffffff", sides=8))] + [box((.016, .06, .15), (s * .5, 1.92, .08), CHROME, r=.004) for s in (-1, 1)]
    made += books(-.55, -.1, 2.0, .11, 4, .13, .16) + tin((.42, 2.0, .11), .05, .12, "#a0482a r0.3") + held(folded(.24, .09, .15, "#8fa392"), (.15, 2.0, .11))
    # On the desk: a brush, a comb, two bottles, a glass, a writing pad.
    made += bottle((-.5, .754, .1), .024, .12, "#7a4a22 r0.3") + bottle((-.43, .754, .09), .02, .09, "#c4922c r0.3", tag=False) + tumbler((-.36, .754, .1), .03, .09)
    made += [box((.2, .012, .26), (.2, .754, .19), "#ece8dc r0.9", turn=(0, -8, 0), r=.002, steps=1), tube([(.33, .762, .12), (.36, .762, .25)], .0035, ORANGE, sides=6), box((.05, .016, .11), (-.2, .754, .2), "#5c3d28 r0.5", r=.007, turn=(0, 30, 0)), *[box((.036, .012, .012), (-.2 + .5 * k, .77, .2 + .87 * k), "#d8cba8 r0.9", turn=(0, 30, 0)) for k in (-.03, -.01, .01, .03)]]
    # Below: two suitcases on their sides and a box.
    for x, c, w, h in ((-.33, "#7a4a2c", .46, .34), (.16, "#6f7a3a", .42, .3)):
        made += [box((w, h, .15), (x, .008, .13), c + " r0.5", r=.022, steps=3), *grip(.11, (x, h + .012, .13), turn=(-90, 0, 0)), box((w + .004, .006, .153), (x, h * .66, .13), CHROME, r=.001, steps=1)] + [box((.03, .04, .004), (x + s * w * .3, h * .64, .206), CHROME, r=.0015, steps=1) for s in (-1, 1)]
    made += [box((.2, .14, .26), (.48, 0, .16), "#c9ab78 r0.9", r=.004), box((.206, .03, .266), (.48, .125, .16), "#b99a66 r0.9", r=.004)]
    return {"cabin_end": ({"body": shade(made, .08, .45)}, True)}, (.7, 1.5, 2.4), (0, 1.0, 0)


@group
def washroom():
    # The shower is a molded pod, 1.06 by 1.0, open to +z.
    pod, o = [], ENAMEL
    pod += [loft([ring(1.06 - i, 1.0 - i, .06, y, 0, 0, 5) for y, i in ((0, .01), (.01, 0), (.075, 0), (.085, .014), (.085, .05), (.05, .1), (.045, .3))], o, high=True)]
    pod += [lathe([(.05, 0), (.05, .003), (.044, .004), (0, .002)], CHROME, (0, .046, 0), sides=26)] + [box((.004, .001, .06), (-.03 + i * .012, .0495, 0), HOLE) for i in range(6)]
    pod += [box((.012, .004, .5), (-.32 + i * .064, .046, 0), PANEL, r=.0015, steps=1) for i in range(11) if abs(i - 5) > 1]
    outline = [(-.53, .5), (-.53, -.44), (-.515, -.485), (-.47, -.5), (.47, -.5), (.515, -.485), (.53, -.44), (.53, .5), (.5, .5), (.5, -.42), (.485, -.455), (.45, -.47), (-.45, -.47), (-.485, -.455), (-.5, -.42), (-.5, .5)]
    pod += [loft([[(x, y, z) for x, z in outline] for y in (.08, 2.18)], o, low=True, high=True, crease=50), loft([ring(1.06 - i, 1.0 - i, .05, y, 0, 0, 5) for y, i in ((2.17, 0), (2.21, 0), (2.225, .02), (2.23, .08))], SAGE, low=True, high=True)]
    pod += [box((.93, .003, .003), (0, y, -.4685), "#a9b5aa r0.5") for y in (.6, 1.1, 1.75)] + [box((.93, .014, .012), (0, y, -.462), PANEL, r=.004) for y in ()]
    # Shelves let into the corner, soap and two bottles, a mat over the edge, a rail and hooks for the curtain.
    pod += [flat([(.5, -.47), (.34, -.47), (.36, -.4), (.42, -.345), (.5, -.33)], .014, y, "#d7dcd3 r0.3", .004) for y in (1.02, 1.36)] + [box((.075, .026, .045), (.42, 1.02, -.42), "#e2a893 r0.5", r=.011, steps=3, turn=(0, 35, 0))]
    pod += bottle((.44, 1.36, -.42), .026, .17, "#c4922c r0.3") + bottle((.39, 1.36, -.44), .02, .13, "#6f8f3c r0.3")
    pod += [brushed(tube([(-.52, 2.02, .47), (.52, 2.02, .47)], .009, "#ffffff", sides=10)), brushed(tube([(-.47, 1.0, -.2), (-.44, 1.0, -.2), (-.44, 1.35, -.2), (-.47, 1.35, -.2)], .011, "#ffffff", sides=10, smooth=2))]
    pod += [box((.018, 2.1, .02), (s * .522, .085, .495), CHROME, r=.004) for s in (-1, 1)]
    mat = box((.7, .016, .42), (0, 0, .74), "#ffffff", r=.007)
    pod.append(pile(mat, "#c4922c"))
    pod += [pile(box((.6, .003, .32), (0, .0155, .74), "#ffffff", r=.001, steps=1), "#e2d4ac")]
    shade(pod, .1, .4)
    # The washstand: a laminate top 1.2 wide with a pressed basin in it, cupboards below, a mirror over it.
    w_, W = [], 1.2
    top = flat([(-W / 2, -.24), (W / 2, -.24), (W / 2, .24), (-W / 2, .24)], .04, .87, "#ffffff", .003, [[(px, .03 + pz) for px, _, pz in oval(.43, .33, 0, 0, 0, 40)][::-1]])
    w_ += [laminate(top), brushed(box((W, .036, .008), (0, .832, .243), "#ffffff", r=.003)), laminate(box((W, .09, .014), (0, .87, -.232), "#ffffff", r=.004))]
    w_ += [loft([oval(.46, .36, .871, 0, .03, 40), oval(.455, .355, .876, 0, .03, 40), oval(.42, .32, .875, 0, .03, 40), oval(.39, .29, .84, 0, .03, 40), oval(.33, .24, .775, 0, .03, 40), oval(.18, .13, .748, 0, .03, 40), oval(.05, .05, .745, 0, .03, 40)], "#f1f1ea r0.3", high=True, crease=70), lathe([(.021, 0), (.021, .003), (.014, .004), (.011, .001), (0, .001)], CHROME, (0, .7455, .03), sides=20)]
    w_ += [box((W - .1, .1, .36), (0, 0, -.03), CHAR), box((W - .02, .03, .43), (0, .1, -.015), SAGE, r=.004), box((W - .02, .73, .012), (0, .1, -.225), SAGE_DARK)] + [box((.02, .73, .43), (s * (W / 2 - .02), .1, -.015), SAGE, r=.004) for s in (-1, 1)] + [box((.02, .6, .4), (s * .2, .12, -.02), SAGE) for s in (-1, 1)]
    w_ += [cut_out(rounded(.38, .68, .014, s * .395, .47), .016, SAGE, (0, 0, .206), r=.005) for s in (-1, 1)] + sum((held(bow(.12, (0, 0, 0)), (s * .24, .62, .214)) for s in (-1, 1)), []) + [box((.38, .16, .014), (0, .66, .2), SAGE, r=.004)]
    w_ += held(folded(.32, .13, .3, "#d8cba8"), (0, .13, .0)) + held(folded(.32, .13, .3, "#c4922c"), (0, .265, .0), (0, 3, 0)) + held(folded(.31, .09, .3, "#a0482a"), (0, .4, .0), (0, -2, 0)) # Towels, in the open bay.
    w_ += [cut_out(rounded(1.02, .72, .05, 0, 1.6), .02, ENAMEL, (0, 0, -.235), r=.006), box((.9, .05, .06), (0, 1.965, -.2), ENAMEL, r=.018, steps=3), box((.84, .004, .04), (0, 1.9625, -.2), "#fff2dc r0.5 g1.5")]
    w_ += [frame_round(.56, .66, 1.58, -.226, [(0, 0), (0, .012), (.004, .016), (.018, .016), (.024, .01)], CHROME)]
    w_ += bottle((-.36, .87, -.14), .028, .16, "#6a3c1c r0.3") + bottle((-.29, .87, -.17), .022, .11, "#dfe6e0 r0.3", "#d2571e r0.5") + bottle((-.43, .87, -.17), .024, .13, "#6f8f3c r0.3") + tumbler((.36, .87, -.14), .032, .1) + tin((.44, .87, -.16), .03, .06, "#c4922c r0.3")
    # Towels over a rail on the right end.
    shade(w_, .08, .45)
    # A long rail with four towels, 1.5 wide, for the wall. The origin is on the wall at the rail.
    r_ = [brushed(tube([(-.76, 0, .07), (.76, 0, .07)], .01, "#ffffff", sides=12))] + sum(([lathe([(.024, 0), (.024, .005), (.012, .01), (.011, .07), (.014, .078), (0, .082)], CHROME, (s * .72, 0, 0), (90, 0, 0), sides=18)] for s in (-1, 1)), [])
    for i, (c, stripe) in enumerate((("#c4922c", "#e8dfc6"), ("#8fa392", "#e8dfc6"), ("#e8dfc6", "#a0482a"), ("#a0482a", "#c4922c"))):
        x, w0, front, back = -.55 + i * .37, .3, .52 + .04 * (i % 3), .4
        t = sheet((1, 1), "#ffffff", parts=(16, 30))
        def fall(p, i=i, x=x, front=front, back=back):
            s = (p.z + .5) * (front + back + .035)
            fold = (.012 * math.sin(p.x * 14 + i) + .006 * math.sin(p.x * 31 + 2 * i))
            if s < back: y, z, k = s - back, .056, (back - s) / back
            elif s < back + .035: a = (s - back) / .035 * math.pi; y, z, k = .013 * math.sin(a), .07 - .014 * math.cos(a), 0
            else: y, z, k = -(s - back - .035), .084, (s - back - .035) / front
            return Vector((x + p.x * w0 * (1 - .07 * k), y, z + fold * k * (1 if z > .07 else -.4)))
        bend(t, fall)
        modify(t, "SOLIDIFY", thickness=.006, offset=0)
        t.data.shade_smooth()
        pile(t, c)
        band = Vector(kit._linear(stripe))
        tint(t, lambda p, k: band if -.44 < p.y < -.38 or -.36 < p.y < -.345 else k)
        r_.append(t)
    return {"shower": ({"body": pod}, True), "washstand": ({"body": w_}, True), "towels": ({"body": shade(r_, .05, .35)}, True)}, (1.6, 1.8, 3.4), (0, 1.0, 0)


@group
def stall_door():
    """The door of the toilet stall. Its hinge is at the origin, its middle at y 0, its outside +z."""
    w, h, m = .985, 1.9, .4925
    d = [cut_out(rounded(w - .008, h - .01, .05, m, 0), .032, SAGE, (0, 0, 0), r=.007)]
    for s in (-1, 1):
        a = 0 if s > 0 else 180
        side = lambda things: held(things, (0, 0, .0165) if s > 0 else (w, 0, -.0165), (0, a, 0))
        d += side([frame_round(w - .16, h - .17, 0, 0, [(0, .0004), (.003, .005), (.01, .005), (.014, .0004)], SAGE, m)])
        d += side(grille(.42, .16, (m, -.68, 0), 7, SAGE_DARK, SAGE))
        x = w - .075 if s > 0 else .075
        d += side([cut_out(rounded(.05, .2, .02, x, .02), .004, CHROME, (0, 0, .002), r=.001), lathe([(.012, 0), (.011, .03), (.014, .036)], CHROME, (x, .05, .003), (90, 0, 0), sides=16), tube([(x, .05, .042), (x - .11 * s, .05, .046)], .0095, CHROME, sides=12), lathe([(.011, 0), (.011, .004), (0, .005)], ORANGE, (x, -.03, .004), (90, 0, 0), sides=14)])
        d += side(label(.2, .05, (m, .6, 0)) if s > 0 else [cut_out(rounded(.05, .07, .01, m, .6), .004, CHROME, (0, 0, .002), r=.001), tube([(m, .6, .004), (m, .585, .03), (m, .6, .045), (m, .62, .046)], .005, CHROME, sides=10, smooth=3)])
    d += [lathe([(.011, -.05), (.011, .05)], CHROME, (.002, y, .012), sides=12) for y in (-.7, 0, .7)]
    return {"stall_door": ({"leaf": shade(d, .05, .35)}, False)}, (1.2, .8, 2.2), (.5, 0, 0)


@group
def doctor():
    # The scale: a deck on a cast base, a post and a head for two dials.
    s_ = [loft([ring(.46 - i, .54 - i, .05, y, 0, .03, 5) for y, i in ((0, .03), (.008, 0), (.05, 0), (.062, .02), (.066, .06))], ENAMEL, low=True, high=True), *[lathe([(0, 0), (.02, 0), (.02, .012)], RUBBER, (sx * .18, -.0, .03 + sz * .2), sides=12) for sx in (-1, 1) for sz in (-1, 1)]]
    s_ += [loft([ring(a, c, .02, y, 0, -.2, 4) for a, c, y in ((.12, .07, .06), (.085, .05, .16), (.06, .04, .4), (.055, .04, 1.2), (.09, .05, 1.26))], ENAMEL, high=True), box((.01, .8, .004), (0, .3, -.1795), ORANGE)]
    head = [(x, y) for x, y in rounded(.5, .27, .13, 0, 1.34, 10)]
    s_ += [cut_out(head, .07, ENAMEL, (0, 0, -.2), r=.014)] + [lathe([(.106, 0), (.109, .004), (.106, .012), (.099, .013), (.097, .006)], CHROME, (sx * .115, 1.34, -.166), (90, 0, 0), sides=44) for sx in (-1, 1)] + [lathe([(.098, .0), (0, .0006)], "#f4f0e2 r0.5", (sx * .115, 1.34, -.1605), (90, 0, 0), sides=36) for sx in (-1, 1)]
    s_ += bolts([(0, 1.44, -.165), (0, 1.24, -.165)], r=.006)
    shade(s_, .05, .4)
    plate_ = shade([box((.36, .022, .36), (0, -.011, 0), RUBBER, r=.008), *[box((.33, .004, .006), (0, .01, -.14 + i * .028), CHAR, r=.0015, steps=1) for i in range(11)], brushed(box((.372, .012, .372), (0, -.013, 0), "#ffffff", r=.004))], .02, .3)
    # The medicine cabinet's case. The origin is on the wall at its middle.
    m = [box((.5, .6, .01), (0, -.3, .006), PANEL), *[box((.5, .012, .14), (0, y, .07), ENAMEL, r=.004) for y in (-.3, .288)], *[box((.012, .6, .14), (x, -.3, .07), ENAMEL, r=.004) for x in (-.244, .244)], *[box((.474, .006, .12), (0, y, .067), "#cfd8d2 r0.3", r=.001, steps=1) for y in (.034, -.206)]]
    m += [box((.46, .02, .004), (0, y, .126), CHROME) for y in (-.196, .044)]
    m += held(folded(.12, .04, .08, "#f0ece0"), (.15, -.289, .065)) + [box((.09, .05, .06), (-.16, -.288, .06), "#d8dcd4 r0.5", r=.003), box((.02, .03, .001), (-.16, -.278, .0905), ORANGE)]
    shade(m, .05, .4)
    # His desk: a steel writing table, 1.0 wide, with a pressure gauge, jars of wool and sticks, a card file and a kidney dish.
    d = [laminate(box((1.0, .03, .46), (0, .72, 0), "#ffffff", r=.006)), brushed(box((1.0, .024, .008), (0, .723, .232), "#ffffff", r=.003)), box((.32, .13, .42), (.3, .588, 0), SAGE, r=.006), *[cut_out(rounded(.3, .11, .01, .3, .652), .012, SAGE, (0, 0, .214), r=.004)], *grip(.1, (.3, .65, .22))]
    d += [brushed(tube([(sx * .47, 0, sz * .2), (sx * .46, .72, sz * .19)], .0125, "#ffffff", sides=12)) for sx in (-1, 1) for sz in (-1, 1)] + [brushed(tube([(sx * .467, .16, -.2), (sx * .467, .16, .2)], .008, "#ffffff", sides=8)) for sx in (-1, 1)] + [brushed(tube([(-.467, .16, -.17), (.467, .16, -.17)], .008, "#ffffff", sides=8))] + [lathe([(0, 0), (.016, 0), (.016, .02), (.0125, .024)], RUBBER, (sx * .47, 0, sz * .2), sides=12) for sx in (-1, 1) for sz in (-1, 1)]
    d += [box((.12, .02, .3), (-.36, .75, .0), CHAR, r=.004), box((.11, .33, .035), (-.36, .765, -.12), "#5c3d28 r0.5", r=.005, turn=(-6, 0, 0)), box((.016, .28, .002), (-.36, .79, -.1), "#f4f0e2 r0.5", turn=(-6, 0, 0)), box((.004, .15, .001), (-.36, .79, -.0975), "#b9bdbf r0.3 m0.9", turn=(-6, 0, 0))]
    d += [tube([(-.36, .78, -.08), (-.32, .77, .0), (-.4, .77, .07), (-.33, .775, .11), (-.28, .765, .08)], .004, RUBBER, sides=6, smooth=5), lathe([(0, -.03), (.014, -.024), (.02, 0), (.014, .024), (0, .03)], RUBBER, (-.26, .775, .07), (0, 40, 80), sides=14)]
    for i, stuff in enumerate(("#f4f2ea r0.9", "#d9bd8c r0.9")):
        x = -.12 + i * .13
        d += [lathe([(0, 0), (.042, 0), (.046, .006), (.046, .11), (.042, .118)], "#cfdad4 r0.3", (x, .75, -.12), sides=26), lathe([(.045, .115), (.047, .12), (.03, .135), (.012, .14), (.012, .15), (.016, .158), (0, .165)], CHROME, (x, .75, -.12), sides=26), lathe([(.0465, .012), (.0465, .08)], stuff, (x, .75, -.12), sides=26)]
    d += [brushed(loft([[(.0 + px * k, y, .1 + pz * k) for px, pz in [(.12 * math.cos(t) , .055 * math.sin(t) + .035 * math.cos(t) ** 2) for t in (math.tau * i / 28 for i in range(28))]] for y, k in ((.751, .85), (.79, 1.0), (.792, 1.04), (.789, .98), (.756, .82))], "#ffffff", low=True, high=True, crease=60))]
    d += [box((.17, .11, .28), (.34, .75, -.04), SAGE_DARK, r=.006), *[box((.13, .08, .002), (.34, .79, -.14 + .02 * i), "#ece5cf r0.9", turn=(-8, 0, 0)) for i in range(10)], *[box((.03, .014, .002), (.3 + .04 * (i % 3), .868, -.13 + .04 * i), (ORANGE, "#c4922c r0.5", "#6f7a3a r0.5")[i % 3], turn=(-8, 0, 0)) for i in range(5)]]
    shade(d, .06, .4)
    return {"scale": ({"body": s_}, True), "scale_plate": ({"plate": plate_}, False), "medicine": ({"body": m}, True), "doctor_desk": ({"body": d}, True)}, (1.4, 1.7, 3.0), (0, .8, 0)


@group
def exercise():
    # The bicycle's frame: two feet with rubber caps, one swept tube, a saddle on a post, bars, a brake and a chain case.
    f = [box((.5, .035, .07), (0, .006, z), SAGE_DARK, r=.014, steps=3) for z in (-.42, .6)] + [box((.05, .042, .078), (s * .235, .002, z), RUBBER, r=.012) for s in (-1, 1) for z in (-.42, .6)]
    f += [tube([(0, .04, -.42), (0, .16, -.3), (0, .33, -.06), (0, .36, .06)], .028, SAGE, sides=18, smooth=5), tube([(0, .04, .6), (0, .2, .62), (0, .34, .6)], .024, SAGE, sides=16, smooth=3), tube([(0, .36, .06), (0, .1, .24), (0, .06, .42), (0, .06, .6)], .024, SAGE, sides=16, smooth=5)]
    f += [tube([(0, .34, .0), (0, .62, -.1), (0, .72, -.135)], .021, SAGE, sides=16, smooth=2), tube([(0, .66, -.115), (0, .92, -.2)], .0135, CHROME, sides=14), lathe([(.024, 0), (.024, .03), (.018, .034)], CHROME, (0, .69, -.125), (-18, 0, 0), sides=18), *grip(.05, (0, .7, -.15), ORANGE, turn=(0, 180, 0))]
    f += [tube([(0, .36, .06), (0, .52, .28), (0, .86, .42), (0, 1.02, .44)], .023, SAGE, sides=16, smooth=4), tube([(0, .94, .435), (0, 1.13, .47)], .014, CHROME, sides=12)]
    f += [tube([(-.05, .36, .5), (-.05, .2, .56), (-.04, .06, .58)], .011, SAGE, sides=10), tube([(.05, .36, .5), (.05, .2, .56), (.04, .06, .58)], .011, SAGE, sides=10)]
    f += [tube([(-.235, 1.06, .16), (-.245, 1.09, .3), (-.2, 1.08, .41), (-.08, 1.05, .44), (.08, 1.05, .44), (.2, 1.08, .41), (.245, 1.09, .3), (.235, 1.06, .16)], .0125, CHROME, sides=14, smooth=4)] + [tube([(s * .2345, 1.0585, .155), (s * .241, 1.075, .255)], .0175, RUBBER, sides=14) for s in (-1, 1)]
    saddle = [[(x * w, y + dy * (1 - abs(x) ** 2.2), z) for x, dy in ((-1, 0), (-.75, .02), (-.4, .034), (0, .036), (.4, .034), (.75, .02), (1, 0), (.7, -.022), (0, -.03), (-.7, -.022))] for z, w, y in ((-.33, .05, .955), (-.32, .085, .957), (-.27, .108, .955), (-.2, .1, .948), (-.1, .055, .944), (0, .03, .946), (.05, .026, .944), (.062, .016, .938))]
    f += [vinyl(loft(saddle, "#ffffff", low=True, high=True, crease=70), "#2f2a26")] + [tube([(s * .03, .935, -.27), (s * .024, .915, -.18), (s * .012, .92, .0)], .004, CHROME, sides=6, smooth=2) for s in (-1, 1)]
    f += [cut_out([(-.0 + .11 * math.cos(math.radians(a)), .36 + .11 * math.sin(math.radians(a))) for a in range(90, 271, 15)] + [(.44 + .05 * math.cos(math.radians(a)), .36 + .05 * math.sin(math.radians(a))) for a in range(-90, 91, 15)], .022, ORANGE, (.082, 0, .06), (0, -90, 0), r=.007), *[bolt((.094, .36, z), (0, 0, -90), .008) for z in (.06, .5)]]
    f += [lathe([(.016, 0), (.016, .02), (.011, .024), (0, .024)], CHAR, (0, .8, .425), (100, 0, 0), sides=16), tube([(0, .8, .44), (.02, .72, .5), (.03, .64, .52), (.02, .62, .5)], .0035, RUBBER, sides=6, smooth=3)]
    shade(f, .06, .4)
    # Mat with a rolled end, wall bars, a ball of stitched leather, dumbbells and a towel.
    m = []
    for i in range(3):
        m += soft_top(1.0, .6, .035, (0, .004, -.62 + i * .605), "#6f7a3a", r=.014, puff=.12)
    m += [vinyl(box((.04, .008, .2), (s * .3, .0, .955), "#ffffff", r=.003), "#4c5528") for s in (-1, 1)]
    shade(m, .04, .35)
    bars = [board((.05, 2.2, .08), (s * .43, .06, .06), TEAK, .008, along="y") for s in (-1, 1)] + [wood(tube([(-.43, .22 + i * .165, .075), (.43, .22 + i * .165, .075)], .0165, "#ffffff", sides=14), (.6, .42, .24), "x") for i in range(12)] + bolts([(s * .43, y, .1005) for s in (-1, 1) for y in (.2, 1.15, 2.1)], r=.009)
    shade(bars, .06, .4)
    ball = [vinyl(lathe([(.16 * math.sin(math.pi * i / 20), .16 - .16 * math.cos(math.pi * i / 20)) for i in range(21)], "#ffffff", sides=36), "#7a4526")] + [vinyl(tube([(.161 * math.cos(t) * math.cos(a), .16 + .161 * math.sin(t), .161 * math.cos(t) * math.sin(a)) for t in (math.tau * i / 36 for i in range(37))], .003, "#ffffff", sides=5), "#4e2a16") for a in (0, math.pi / 4, math.pi / 2, 3 * math.pi / 4)]
    rack = [box((.7, .02, .26), (.62, .1, -.02), CHAR, r=.005)] + [box((.03, .12, .24), (.62 + s * .32, 0, -.02), CHAR, r=.005) for s in (-1, 1)]
    for i in range(4):
        x = .38 + i * .16
        rack += [lathe([(.0125, -.06), (.015, 0), (.0125, .06)], CHROME, (x, .16, -.02), (90, 0, 0), sides=14)] + [lathe([(.012, 0), (.036, .002), (.042, .01), (.042, .04), (.036, .048), (0, .05)], CHAR, (x, .16, -.02 + s * .055), (90 * s, 0, 0), sides=20) for s in (-1, 1)]
    rack += held(folded(.3, .05, .2, "#c4922c"), (.62, .215, -.02))
    shade(ball + rack, .06, .4)
    cords = [board((.66, .14, .026), (0, -.07, .013), TEAK, .008, along="x"), *bolts([(s * .29, 0, .0265) for s in (-1, 1)], r=.008)] + held(label(.4, .05, (0, 0, 0)), (0, .02, .0265))
    for s in (-1, 1):
        cords += [lathe([(.022, 0), (.022, .005), (.014, .009)], CHROME, (s * .22, -.045, .026), (90, 0, 0), sides=18), tube([(s * .22, -.045, .03), (s * .22, -.045, .055), (s * .22, -.07, .062), (s * .22, -.09, .05), (s * .22, -.08, .038)], .005, CHROME, sides=8, smooth=3)]
    return {"bicycle": ({"body": f}, True), "mat": ({"body": m}, True), "wall_bars": ({"body": bars}, True), "weights": ({"body": ball + rack}, True), "cords": ({"body": shade(cords, .03, .35)}, True)}, (1.6, 1.5, 2.6), (0, .7, 0)


@group
def laundry():
    # A rolling canvas cart, full of clothes.
    c = [tube([(x, .72, z) for x, z in rounded(.62, .46, .06, 0, 0, 4) + rounded(.62, .46, .06, 0, 0, 4)[:1]], .011, CHROME, sides=10)]
    c += [cloth(loft([[(x * k + .004 * math.sin(i * 1.7), y, z * k + .005 * math.sin(i * 2.3)) for i, (x, z) in enumerate(rounded(.61, .45, .07, 0, 0, 6))] for y, k in ((.735, 1.03), (.72, 1.03), (.66, 1.0), (.45, .97), (.24, .9), (.22, .84))], "#ffffff", low=False, high=True, crease=70), "#d8cba8")]
    c += [cloth(loft([[(x * k, y, z * k) for x, z in rounded(.58, .42, .07, 0, 0, 6)] for y, k in ((.72, 1.0), (.6, .95))], "#ffffff", high=True, crease=70), "#a89a78")]
    c += [tube([(sx * .27, .72, sz * .19), (sx * .25, .1, sz * .17)], .009, CHROME, sides=8) for sx in (-1, 1) for sz in (-1, 1)] + [tube([(-.25, .12, sz * .17), (.25, .12, sz * .17)], .008, CHROME, sides=8) for sz in (-1, 1)] + [tube([(sx * .25, .12, -.17), (sx * .25, .12, .17)], .008, CHROME, sides=8) for sx in (-1, 1)]
    c += [lathe([(0, -.012), (.032, -.012), (.036, -.006), (.036, .006), (.032, .012), (0, .012)], RUBBER, (sx * .25, .037, sz * .17), (0, 0, 90), sides=20) for sx in (-1, 1) for sz in (-1, 1)] + [box((.03, .05, .04), (sx * .25, .06, sz * .17), CHROME, r=.004) for sx in (-1, 1) for sz in (-1, 1)]
    for i, col in enumerate(("#8fa392", "#a0482a", "#e8dfc6", "#c4922c", "#e8dfc6", "#33485a")):
        lump = seat_cushion(.26, .11, .2, (-.15 + .15 * (i % 3), .68 + .02 * (i % 2), -.09 + .18 * (i // 3)), col, (12 * (i % 3) - 10, 40 * i, 8 * (i % 2)), .7, corded=False)
        rumple(lump[0], .03, .07, i)
        c += lump
    shade(c, .07, .5)
    # An ironing board with its iron and a shirt being pressed.
    b_ = []
    top = flat([(-.62, -.17), (.35, -.17), (.52, -.13), (.62, -.06), (.645, 0), (.62, .06), (.52, .13), (.35, .17), (-.62, .17)], .03, .87, "#ffffff", .012)
    b_ += [cloth(top, "#b8c6b4")] + [brushed(tube([(sx * .45, .012, z), (-sx * .3, .84, z * .5)], .01, "#ffffff", sides=10)) for sx in (-1, 1) for z in ((-.14, .14) if sx > 0 else (-.12, .12))] + [brushed(tube([(sx * .45, .012, -.17), (sx * .45, .012, .17)], .01, "#ffffff", sides=10)) for sx in (-1, 1)]
    iron = [loft([[(x, y, z) for x, z in [(-.1, -.045), (.02, -.05), (.08, -.03), (.125, 0), (.08, .03), (.02, .05), (-.1, .045)]] for y in (0, .012)], CHROME, low=True, high=True), loft([[(x * k - .004, y, z * k) for x, z in [(-.095, -.042), (.02, -.046), (.07, -.027), (.11, 0), (.07, .027), (.02, .046), (-.095, .042)]] for y, k in ((.012, 1), (.03, .97), (.055, .7))], ORANGE, low=True, high=True, crease=60), tube([(-.07, .05, 0), (-.075, .1, 0), (-.03, .115, 0), (.04, .105, 0), (.05, .05, 0)], .012, CHAR, sides=12, smooth=3)]
    b_ += held(iron, (-.5, .985, 0), (0, 0, 82)) + [box((.02, .006, .2), (-.62, .872, 0), CHROME)]
    b_ += [tube([(-.5, 1.03, .0), (-.6, 1.0, .1), (-.68, .7, .15), (-.7, .2, .1), (-.66, .01, .0)], .004, RUBBER, sides=6, smooth=5)]
    b_ += held(folded(.34, .025, .26, "#c4922c"), (.02, .871, 0), (0, 90, 0))
    shade(b_, .05, .4)
    # Shelves for the wall over the machines, 1.5 wide: soap, starch, folded sheets. The origin is on the wall.
    s_ = [board((1.5, .022, .28), (0, y, .15), TEAK, .005, along="x") for y in (0, .36)] + [box((.014, .42, .24), (sx * .68, -.03, .125), CHROME, r=.004) for sx in ()] + [brushed(tube([(sx * .7, -.09, .012), (sx * .7, .45, .012)], .011, "#ffffff", sides=10)) for sx in (-1, 1)] + [brushed(tube([(sx * .7, y - .05, .02), (sx * .7, y - .004, .24)], .008, "#ffffff", sides=8)) for sx in (-1, 1) for y in (0, .36)]
    for i, (col, col2) in enumerate((("#d2571e r0.5", "#f0ead8 r0.5"), ("#6f8f3c r0.5", "#f0ead8 r0.5"), ("#d2571e r0.5", "#f0ead8 r0.5"))):
        s_ += [box((.13, .21, .065), (-.6 + i * .15, .023, .15), col, r=.003, turn=(0, 5 * i - 4, 0)), box((.131, .07, .0665), (-.6 + i * .15, .1, .15), col2, r=.003, turn=(0, 5 * i - 4, 0))]
    s_ += bottle((-.1, .023, .14), .04, .24, "#e8dfc6 r0.3", "#a0482a r0.5") + tin((.02, .023, .14), .05, .15, "#c4922c r0.3") + held(folded(.32, .12, .24, "#e8dfc6"), (.3, .023, .15)) + held(folded(.31, .1, .24, "#8fa392"), (.3, .146, .15), (0, 3, 0)) + [box((.18, .16, .2), (.6, .023, .15), "#c9ab78 r0.9", r=.004)]
    for i, col in enumerate(("#e8dfc6", "#c4922c", "#e8dfc6", "#a0482a")):
        for k in range(1 + i % 2):
            s_ += held(folded(.32, .1, .24, col), (-.55 + i * .36, .383 + k * .104, .15), (0, 3 * k, 0))
    shade(s_, .07, .45)
    # Posts for the line, 3.2 apart, in the floor and at the ceiling.
    p = sum(([brushed(tube([(sx * 1.6, 0, 0), (sx * 1.6, 2.9, 0)], .016, "#ffffff", sides=14)), lathe([(.045, 0), (.045, .006), (.02, .014)], CHROME, (sx * 1.6, 0, 0), sides=22), lathe([(.02, 2.886), (.045, 2.894), (.045, 2.9)], CHROME, (sx * 1.6, 0, 0), sides=22), lathe([(.024, 1.97), (.024, 2.01)], ORANGE, (sx * 1.6, 0, 0), sides=18)] for sx in (-1, 1)), [])
    return {"cart": ({"body": c}, True), "ironing": ({"body": b_}, True), "laundry_shelf": ({"body": s_}, True), "line_posts": ({"body": shade(p, .04, .3)}, True)}, (1.2, 1.3, 2.4), (0, .6, 0)


@group
def desk():
    made = [board((1.3, .026, .58), (0, .724, 0), TEAK, .008, along="x"), board((1.2, .06, .018), (0, .66, -.24), TEAK, .003, along="x"), board((.38, .15, .5), (.42, .572, 0), TEAK, .004, along="x"), board((.35, .115, .016), (.42, .59, .252), TEAK, .004, along="x"), lathe([(.006, 0), (.006, .008), (.012, .014), (.012, .02), (0, .024)], "#b08d4a r0.3 m0.9", (.42, .65, .26), (90, 0, 0), sides=16)]
    for sx in (-1, 1):
        for sz in (-1, 1):
            made += turned_leg((sx * .55, 0, sz * .2), .7, (sx * .05, sz * .035), top=.02)
        made.append(wood(tube([(sx * .565, .3, -.22), (sx * .565, .3, .22)], .0095, "#ffffff", sides=8), TEAK, "z"))
    # Blotter, a mug of pencils, letters in a rack, two books.
    made += [box((.5, .004, .36), (-.12, .75, .06), "#6f7a3a r0.9", r=.001, steps=1)] + [box((.03, .007, .36), (-.12 + s * .24, .75, .06), "#5c3d28 r0.5", r=.002, steps=1) for s in (-1, 1)]
    made += [lathe([(0, 0), (.034, 0), (.036, .004), (.036, .09), (.033, .09), (.033, .01), (0, .008)], "#d2571e r0.3", (.34, .75, -.17), sides=20)] + [tube([(.34 + .01 * math.cos(i * 2), .76, -.17 + .01 * math.sin(i * 2)), (.34 + .028 * math.cos(i * 2), .9 + .01 * (i % 3), -.17 + .028 * math.sin(i * 2))], .0034, ("#d8a834 r0.5", "#a0482a r0.5", "#33485a r0.5")[i % 3], sides=6) for i in range(5)]
    made += [board((.2, .03, .1), (.52, .75, -.16), TEAK, .003)] + [board((.2, h, .006), (.52, .77, -.2 + i * .035), TEAK, .002, along="x") for i, h in enumerate((.12, .09, .06))] + [box((.15, .1, .002), (.52, .782, -.18 + i * .012), "#ece5cf r0.9", turn=(-3, 0, 2 * i)) for i in range(4)]
    return {"desk": ({"body": shade(made, .07, .4)}, True)}, (.9, 1.4, 1.8), (0, .5, 0)


if __name__ == "__main__":
    run()
