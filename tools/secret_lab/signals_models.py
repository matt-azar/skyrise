#!/usr/bin/env python3
"""Models the consoles, the computer and the furniture of the secret lab's signals room into art/models/lab_signals/.

  ~/.cache/skyrise-tools/blender/bin/python tools/secret_lab/signals_models.py [NAME ...] [--look DIR]

A NAME may end with *. Printed panels, knobs, lamps, reels and paper are put on by the scripts in
game/props/secret_lab/signals_*.gd, so the faces here stand a few millimeters behind theirs.
"""
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from machine_parts import *

signals = model("lab_signals")
DARK_CASE = "lab_model_enamel #57584f"
CARD = "#d8caa2 r0.9"
SLOPE = (0, .973, -.057), (-36.37, 0, 0)  # The sloping panel of a console, as in signals_kit.gd


# --- The consoles

def console(w, top=1.607):
    """One length of the console: knee room, a desk, a slope for knobs and a wall for tubes."""
    q = block(w - .06, .09, .44, 0, 0, -.19, BLACK) + block(w - .046, .65, .5, 0, .088, -.18, SAND, .006)
    head = [(.082, .772), (-.196, 1.153), (-.2, 1.166)]
    head += [(-.222, 1.17), (-.222, top - .02), (-.14, top - .012), (-.128, top - .004), (-.13, top + .006), (-.25, top + .022), (-.41, top + .022), (-.43, top + .002), (-.43, .772)] if top else [(-.215, 1.172), (-.415, 1.172), (-.43, 1.155), (-.43, .772)]
    q.append(ease(profile(head, w - .046, SAND, closed=True, smooth=25), .003))
    q += [ease(profile([(-.42, .735), (.418, .735), (.434, .742), (.439, .757), (.434, .773), (.42, .779), (-.42, .779)], w - .002, IVORY, closed=True, smooth=50), .002)] + block(w - .004, .012, .006, 0, .751, .4375, ALUMINUM, .001)
    roof = [(-.198, 1.196), (-.2, top + .02), (-.13, top + .012), (-.118, top + .02), (-.25, top + .036), (-.415, top + .036), (-.438, top + .01)] if top else [(-.198, 1.196), (-.43, 1.196), (-.438, 1.186)]
    for side in (-1, 1):  # The ends, each with a foot that reaches forward
        x = side * (w / 2 - .0115)
        q.append(ease(profile([(-.438, .0), (.40, 0), (.416, .012), (.416, .034), (.4, .046), (.16, .072), (.118, .11), (.108, .16), (.108, .6), (.118, .65), (.16, .69), (.4, .724), (.4, .736), (-.438, .736)], .022, DUN, (x, 0, 0), closed=True), .004))
        q.append(ease(profile([(.108, .778), (.112, .79), (.1, .806)] + roof + [(-.438, .778)], .022, ALUMINUM, (x, 0, 0), closed=True), .003))
    doors = max(1, round(w / .55))
    each = (w - .06) / doors
    for i in range(doors):
        x, side = -w / 2 + .03 + each * (i + .5), 1 if i % 2 else -1
        q += door(each - .024, .6, x, .108, .07, IVORY) + louvers(each - .2, 5, x, .15, .085, IVORY) + latch(x - side * (each / 2 - .055), .46, .085) + hinges(x + side * (each / 2 - .012), (.2, .62), .078)
    return q


@signals
@baked
def antenna():
    q = console(1.5, 0)
    for x in (-.52, .52):  # Two instruments in cases of their own
        q += [ease(profile([(-.222, 1.185), (-.222, 1.395), (-.185, 1.4), (-.18, 1.41), (-.25, 1.425), (-.37, 1.405), (-.385, 1.39), (-.385, 1.185)], .3, SAND, (x, 0, 0), closed=True), .006)] + block(.22, .02, .13, x, 1.17, -.3, BLACK, .003)
        q += bezel(.24, .17, x, 1.29, -.223, BLACK, .016, .014, .008)
    q += spun([(.1, 1.17), (.1, 1.182), (.09, 1.19), (.05, 1.196), (.03, 1.222), (.025, 1.3), (.032, 1.306), (.032, 1.316), (0, 1.318)], ALUMINUM, 0, 0, -.3, "y", 26) + [t for i in range(4) for a in (math.tau * (i + .5) / 4,) for t in spun([(.006, 0), (.004, .004), (0, .004)], STEEL, .08 * math.cos(a), 1.191, -.3 + .08 * math.sin(a), "y", 6)]
    return q


@signals
@baked
def receiver():
    q = console(1.6)
    for x, w in ((-.42, .58), (.17, .38)):
        q += bezel(w, .28, x, 1.39, -.22, BLACK, .02, .024, .02)
    return q + bezel(.24, .17, .565, 1.46, -.22, BLACK, .016, .016, .01)


@signals
@baked
def recorder():
    q = console(.8)
    for x in (-.19, .19):
        q += spun([(.152, 0), (.152, .008), (.149, .01), (.1475, .006)], ALUMINUM, x, 1.415, -.219, "z", 36)
    return q


@signals
@baked
def answer(): return console(1.2)


@signals
@baked
def desk():
    q = console(2.2, 1.69)
    q += bezel(.92, .34, -.5, 1.415, -.22, BLACK, .022, .024, .02) + bezel(.45, .45, .52, 1.425, -.22, BLACK, .034, .034, .05)
    back = []  # The tube is longer than the console is deep, and the back can be walked round
    back += loft([[(x, y, z) for x, y in rounded(w, h, r, 0, .0, 5)] for w, h, r, z in ((.56, .5, .05, 0), (.56, .5, .05, .05), (.52, .46, .07, .07), (.38, .36, .1, .16), (.36, .34, .1, .2), (.34, .32, .1, .21), (.3, .28, .1, .213))], SAND, 40, True)
    back = place(back, (-.52, 1.43, 0)) + slots(.2, 7, -.52, 1.37, .2132, .02, .007)
    for i in range(4):
        x = -.795 + .53 * i
        back += door(.5, .92, x, .12, 0, IVORY) + louvers(.34, 8, x, .2, .015, IVORY) + latch(x + (.2 if i % 2 == 0 else -.2), .72, .015) + hinges(x - (.249 if i % 2 == 0 else -.249), (.25, .9), .008)
    back += louvers(.7, 6, .5, 1.3, 0, SAND) + [t for x in (.1, .3) for t in spun([(.016, 0), (.016, .014), (.01, .02), (0, .02)], CHROME, x, 1.16, 0, "z", 10)]
    return q + place(back, (0, 0, -.431), (0, 180, 0))


# --- The computer

def cabinet_top(w, d=.7):
    return block(w - .012, .02, d, 0, 1.862, -.0, ALUMINUM, .004)


@signals
@baked
def drive():
    """The reels run in a hollow behind glass, and the tape hangs in two deep columns below."""
    q = block(.72, .09, .62, 0, 0, -.02, BLACK) + block(.752, 1.775, .545, 0, .085, -.0665, SAND, .006) + cabinet_top(.77, .71)
    holes = [rounded(.7, .56, .03, 0, 1.42, 4), rounded(.7, .32, .03, 0, .965, 4)]
    q += [cut_out(rounded(.758, 1.77, .016, 0, .972, 3), .15, SAND, (0, 0, .273), r=.004, holes=holes)]
    q += plate(.72, .58, .003, 0, 1.13, .206, "#34373a r0.45", 0) + plate(.72, .34, .003, 0, .795, .206, "#26251f r0.5", 0)
    q += bezel(.7, .56, 0, 1.42, .347, ALUMINUM, .012, .014, .03) + bezel(.7, .32, 0, .965, .347, ALUMINUM, .012, .014, .03)
    q += block(.3, .1, .06, 0, 1.15, .24, GRAY, .01, steps=2) + block(.05, .06, .025, 0, 1.17, .28, ALUMINUM, .005)
    for x, y, r in ((-.09, 1.19, .016), (.09, 1.19, .016), (-.3, 1.17, .012), (.3, 1.17, .012), (-.2, 1.165, .01), (.2, 1.165, .01)):
        q += spun([(0, 0), (r * 1.25, 0), (r * 1.25, .004), (r, .006), (r, .03), (r * 1.25, .032), (r * 1.25, .036), (0, .037)], CHROME, x, y, .27 if abs(x) < .1 else .275, "z", 14)
    for x in (-.29, -.15, .15, .29):
        q += block(.01, .3, .11, x, .812, .265, ALUMINUM, .002)
    for s in (-1, 1):
        q += plate(.13, .3, .003, s * .22, .812, .21, "#6d6b60 r0.4", 0) + [t for i in range(4) for t in spun([(.007, 0), (.007, .002), (0, .002)], SHADOW, s * .22, .85 + .06 * i, .213, "z", 8)]
    q += door(.69, .62, 0, .125, .346, IVORY) + louvers(.5, 9, 0, .19, .361, IVORY) + latch(.3, .5, .361) + plate(.72, .003, .001, 0, 1.703, .348, SHADOW, 0)
    q += [t for x in (-.36, .36) for y in (.1, .775, 1.12, 1.85) for t in screws([(x, y)], .348)]
    return q


def lamps(w=.91):
    return plate(.84, .42, .003, 0, 1.35, .346, "#2b2c2b r0.5", 0) + bezel(.8, .38, 0, 1.56, .344, BLACK, .02, .026, .02)


@signals
@baked
def frame():
    q = block(.86, .09, .62, 0, 0, -.01, BLACK) + block(.898, 1.775, .69, 0, .085, 0, SAND, .008, steps=2) + cabinet_top(.905, .71) + lamps()
    q += door(.84, 1.2, 0, .1, .345, SAND, .016) + louvers(.6, 8, 0, .2, .362, SAND) + louvers(.6, 7, 0, 1.0, .362, SAND)
    q += block(.03, .16, .008, .365, .72, .365, ALUMINUM, .002) + pull(.365, .8, .368, .11, True) + hinges(-.418, (.3, .72, 1.12), .354) + plate(.14, .05, .003, -.28, .84, .361, ALUMINUM, .001) + corner_screws(.14, .05, -.28, .84, .364, .008, r=.003)
    for side in (-1, 1):  # The sides are seen at the ends of the row
        q += place(plate(.6, 1.6, .004, 0, .17, 0, SAND, .002) + louvers(.4, 8, 0, .3, .004, SAND) + louvers(.4, 8, 0, 1.4, .004, SAND) + corner_screws(.6, 1.6, 0, .17, .004), (side * .449, 0, 0), (0, 90 * side, 0))
    return q


@signals
@baked
def frame_open():
    """A shell with five chassis of valves in it. Its door is another model."""
    q = block(.86, .09, .62, 0, 0, -.01, BLACK) + cabinet_top(.905, .71) + block(.898, .565, .69, 0, 1.302, 0, SAND, .006) + lamps()
    q += block(.89, 1.24, .02, 0, .085, -.335, SAND, .003) + block(.89, .015, .68, 0, .085, 0, SAND, .003) + [t for x in (-.435, .435) for t in block(.027, 1.24, .69, x, .085, 0, SAND, .004)]
    dice = random.Random(3)
    for i in range(5):
        y = .18 + .2 * i
        q += block(.836, .013, .48, 0, y, .05, STEEL, .002) + plate(.836, .05, .003, 0, y - .037, .288, STEEL, .001) + corner_screws(.836, .05, 0, y - .037, .291, .012)
        for j in range(6):  # Cans and coils behind the valves
            x = -.34 + .135 * j + dice.uniform(-.015, .015)
            if (i + j) % 3: q += spun([(.024, 0), (.024, .09), (.019, .096), (0, .096)], ALUMINUM, x, y + .013, .02, "y", 12)
            else: q += block(.07, .08, .06, x, y + .013, .02, BLACK, .004) + block(.05, .012, .064, x, y + .06, .02, COPPER, .002)
        q += plate(.8, .06, .003, 0, y + .06, -.1, "#8a7a4a r0.6", 0) + [t for j in range(9) for t in block(.034, .012, .012, -.34 + .085 * j, y + .084, -.09, ("#a83a2a r0.6", "#c9b04a r0.6", "#5b6b56 r0.6")[(i + j) % 3], .002)]
    for x, sway in ((-.395, .0), (.395, .0)):  # The looms, tied at every shelf
        for k in range(4):
            q += cable([(x + .008 * (k % 2), .12, .24 + .012 * k)] + [(x + .008 * (k % 2) + (.006 if j % 2 else -.004), .2 + .12 * j, .24 + .011 * k) for j in range(9)] + [(x, 1.29, .24 + .012 * k)], .0052, ("#a83a2a r0.6", "#c9b04a r0.6", "#e6dfc9 r0.6", "#26282a r0.6")[k], 1, 5)
    return q


@signals
def frame_door():
    """Hinged at its lower left corner."""
    q = [cut_out(rounded(.836, 1.196, .008, .42, .6, 2), .018, SAND, (0, 0, 0), r=.003)] + block(.78, 1.12, .016, .42, .04, -.014, DUN, .004)
    q += louvers(.6, 9, .42, .11, .009, SAND) + block(.03, .16, .006, .785, .62, .011, ALUMINUM, .002) + pull(.785, .7, .013, .11, True) + hinges(.003, (.2, .62, 1.02), .006) + block(.014, .05, .03, .81, .67, -.02, STEEL, .003)
    return q


@signals
@baked
def reader():
    q = block(.7, .09, .5, 0, 0, -.01, BLACK) + block(.76, .855, .596, 0, .085, 0, SAND, .014, steps=2) + block(.772, .016, .61, 0, .94, 0, ALUMINUM, .005)
    q += door(.7, .66, 0, .12, .298, IVORY) + louvers(.5, 7, 0, .17, .313, IVORY) + latch(.3, .5, .313) + hinges(-.348, (.25, .66), .306)
    q += plate(.56, .1, .003, 0, .81, .2965, BLACK, .001)
    # The hopper, the rollers' house and the stacker
    q += block(.68, .018, .26, 0, .955, .05, GRAY, .006) + [ease(profile([(-.03, .965), (.15, .965), (.15, .985), (-.012, 1.15), (-.03, 1.15)], .006, ALUMINUM, (-.322, 0, 0), closed=True), .001)] + block(.21, .16, .006, -.215, .97, -.018, ALUMINUM, .001, (-6, 0, 0))
    q += block(.187, .07, .083, -.215, .974, .05, CARD, .001) + block(.19, .014, .088, -.215, 1.046, .05, STEEL, .003) + block(.03, .02, .03, -.215, 1.06, .05, BAKELITE, .004)
    q += [ease(profile([(-.09, .97), (.16, .97), (.17, .98), (.165, 1.02), (.12, 1.055), (-.06, 1.075), (-.09, 1.06)], .14, SAND, (.0, 0, 0), closed=True), .006)] + [t for x in (-.074, .074) for t in spun([(0, -.09), (.014, -.09), (.014, .09), (0, .09)], RUBBER, x, .995, .06, "z", 12)]
    q += [ease(profile([(-.03, .965), (.15, .965), (.15, .98), (-.01, 1.07), (-.03, 1.07)], .006, ALUMINUM, (.322, 0, 0), closed=True), .001)] + block(.2, .1, .006, .215, .97, -.018, ALUMINUM, .001, (-6, 0, 0)) + block(.187, .026, .083, .21, .974, .05, CARD, .001, (0, 2, 0))
    q += [ease(profile([(-.25, .956), (-.08, .956), (-.08, 1.05), (-.1, 1.075), (-.23, 1.075), (-.25, 1.055)], .34, SAND, closed=True), .008)] + place(slots(.22, 4, 0, .0, 0, .016, .006), (0, 1.0755, -.15), (-90, 0, 0))
    return q + cable([(.17, .99, -.18), (.24, .97, -.2), (.28, .957, -.26), (.28, .9, -.31), (.27, .5, -.305)], .009)


@signals
@baked
def printer():
    q = block(1.1, .08, .6, 0, 0, -.01, BLACK) + block(1.16, .985, .685, 0, .078, 0, SAND, .02, steps=2)
    q += [t for x in (-.275, .275) for t in door(.525, .8, x, .12, .3425, IVORY) + louvers(.4, 11, x, .18, .3575, IVORY)] + latch(-.06, .72, .3575) + latch(.06, .72, .3575) + hinges(-.536, (.3, .8), .35) + hinges(.536, (.3, .8), .35)
    q += plate(.76, .11, .0025, 0, .945, .3425, BLACK, .001)
    side = [(-.33, 1.055), (.31, 1.055), (.33, 1.07), (.32, 1.1), (.12, 1.2), (.06, 1.215), (-.29, 1.215), (-.33, 1.18)]
    for x in (-.465, .465):  # The cover, higher at both sides of the paper
        q += [ease(profile(side, .21, SAND, (x, 0, 0), closed=True), .012, 2)]
    q += [ease(profile([(-.33, 1.055), (-.07, 1.055), (-.055, 1.07), (-.06, 1.17), (-.09, 1.2), (-.29, 1.215), (-.33, 1.18)], .722, SAND, closed=True), .008)] + place(slots(.5, 6, 0, 0, 0, .022, .008), (0, 1.2125, -.13), (-88, 0, 0))
    q += block(.72, .012, .4, 0, 1.055, .13, BLACK, .002) + spun([(0, -.345), (.03, -.345), (.03, .345), (0, .345)], RUBBER, 0, 1.095, .03, "x", 18)
    q += [ease(profile([(.1, 1.066), (.31, 1.066), (.32, 1.075), (.3, 1.088), (.13, 1.1), (.105, 1.092)], .7, DARK_CASE, closed=True), .003)] + rod((-.35, 1.135, .075), (.35, 1.135, .075), .005, CHROME)
    for x in (-.19, .19):  # Tractors that pull the paper by its holes
        q += block(.024, .05, .09, x * 1.03, 1.085, .09, BLACK, .008) + [t for i in range(4) for t in spun([(.0025, 0), (.0025, .006), (0, .008)], CHROME, x * 1.03, 1.135, .06 + .02 * i, "y", 6)]
    q += spun([(.032, 0), (.034, .004), (.034, .03), (.028, .034), (0, .034)], BAKELITE, .57, 1.12, .03, "x", 20) + spun([(.012, .034), (.012, .037), (0, .037)], ALUMINUM, .57, 1.12, .03, "x", 12)
    # Fan-fold paper in a basket behind
    dice = random.Random(2)
    q += [t for i in range(11) for t in block(.375, .017, .28, dice.uniform(-.003, .003), .09 + .0178 * i, -.51 + dice.uniform(-.004, .004), "#ece6d2 r0.9", .001)] + block(.375, .72, .0025, 0, .29, -.4, "#ece6d2 r0.9", 0)
    for y, d in ((.07, .17), (.27, .17)):
        q += [tube([(-.22, y, -.35), (-.22, y, -.66), (-.2, y, -.68), (.2, y, -.68), (.22, y, -.66), (.22, y, -.35)], .005, STEEL, sides=6)]
    return q + [t for x, z in ((-.22, -.66), (.22, -.66), (-.22, -.5), (.22, -.5)) for t in rod((x, .005, z), (x, .27, z), .005, STEEL, 6)] + [t for z in (-.44, -.56) for t in rod((-.22, .07, z), (.22, .07, z), .004, STEEL, 6)]


@signals
def punch():
    q = [ease(profile([(-.3, .722), (.29, .722), (.306, .729), (.311, .741), (.304, .753), (-.3, .755)], 1.0, IVORY, closed=True, smooth=50), .003)]
    q += block(.92, .4, .3, 0, .325, -.14, SAND, .012, steps=2) + louvers(.5, 6, 0, .4, .011, SAND) + [t for x in (-.33, .33) for t in latch(x, .64, .011)]
    for x in (-.455, .455):  # A sled under each end
        q += [tube([(x, .71, .2), (x, .06, .25), (x, .03, .22), (x, .03, -.25), (x, .06, -.28), (x, .71, -.23)], .017, STEEL, sides=8, smooth=2)] + [t for z in (.2, -.23) for t in spun([(0, 0), (.02, 0), (.018, .014), (0, .014)], RUBBER, x, 0, z, "y", 10)]
    q += rod((-.455, .12, -.262), (.455, .12, -.262), .012, STEEL)
    # The body, stepped back over the bed the card runs on
    q += [ease(profile([(-.285, .756), (-.045, .756), (-.045, 1.105), (-.043, 1.19), (-.06, 1.206), (-.27, 1.21), (-.285, 1.195)], .86, SAND, closed=True), .007, 2)]
    q += [ease(profile([(-.045, .84), (.03, .84), (.048, .86), (.03, .905), (-.02, .945), (-.045, .945)], .84, DARK_CASE, closed=True), .004)]
    for x, h in ((-.335, .1), (.335, .03)):  # Cards waiting, and cards done
        q += block(.21, .006, .11, x, .945, -.0, ALUMINUM, .001) + [t for s in (-1, 1) for t in block(.006, .12, .1, x + s * .101, .945, .0, ALUMINUM, .002)] + block(.187, h, .083, x, .951, -.003, CARD, .001) + block(.19, .01, .02, x, .952 + h, -.003, STEEL, .002)
    q += block(.34, .006, .1, 0, .945, .0, ALUMINUM, .001) + [t for x in (-.12, .12) for t in spun([(0, -.012), (.011, -.012), (.011, .012), (0, .012)], RUBBER, x, .966, .038, "x", 12)]
    q += block(.1, .058, .003, -.35, 1.086, -.0438, SHADOW, .0) + bezel(.09, .05, -.35, 1.115, -.045, BLACK, .008, .006, .004) + knob(.33, 1.115, -.044, .016) + [t for x in (.37, .395) for t in spun([(.009, 0), (.009, .006), (0, .009)], (RED, WHITE)[x < .38], x, 1.115, -.044, "z", 10)]
    # The keyboard, on a cord
    q += [ease(profile([(.2, .755), (.385, .755), (.39, .759), (.385, .764), (.24, .794), (.215, .799), (.2, .79)], .4, DARK_CASE, closed=True), .005)] + cable([(.1, .77, .205), (.13, .76, .16), (.17, .757, .1), (.12, .76, .05), (.08, .8, .03)], .005)
    q += [ease(profile([(.243, .789), (.344, .768), (.344, .7731), (.243, .794)], .25, SHADOW, closed=True), .0)]
    dice = random.Random(6)
    q += [t for i in range(5) for t in block(.187, .006, .083, .36 + dice.uniform(-.002, .002), .755 + .006 * i, .2 + dice.uniform(-.002, .002), CARD, .0, (0, 5 + dice.uniform(-2, 2), 0))] + block(.187, .001, .083, .35, .7855, .2, CARD, 0, (0, 18, 0)) + block(.187, .001, .083, .33, .755, .08, CARD, 0, (0, -24, 0))
    q += spun([(0, 0), (.032, 0), (.034, .09), (.031, .092), (.029, .008), (0, .008)], "#5b6a5a r0.4", -.37, .755, .12, "y", 18)
    return q + [t for x, z, dx, dz, tone in ((.01, 0, .03, .01, "#c9a227 r0.5"), (-.012, .008, -.028, .02, "#a81f6b r0.5"), (0, -.012, .006, -.032, "#c9a227 r0.5")) for t in rod((-.37 + x - dx * .5, .765, .12 + z - dz * .5), (-.37 + dx, .91, .12 + dz), .0036, tone, 6)]


@signals
@baked
def tray_stand():
    q = block(.27, .05, .4, 0, 0, -.01, BLACK) + block(.3, .675, .43, 0, .045, 0, SAND, .008, steps=2) + block(.316, .02, .45, 0, .72, 0, IVORY, .006)
    for i in range(3):
        y = .065 + .218 * i
        q += door(.27, .2, 0, y, .215, IVORY, .016) + pull(0, y + .135, .232, .1) + plate(.07, .03, .003, 0, y + .075, .232, ALUMINUM, .001) + plate(.06, .02, .001, 0, y + .08, .235, PAPER, 0)
    return q


@signals
def tray():
    """For cards. Low at the front, so they can be looked through."""
    q = block(.236, .005, .39, 0, 0, 0, STEEL, .001)
    for s in (-1, 1):
        q += [ease(profile([(-.195, .003), (.195, .003), (.195, .06), (.12, .075), (-.12, .1), (-.18, .17), (-.195, .17)], .004, STEEL, (s * .118, 0, 0), closed=True), .001)] + [tube([(s * .118, .06, .195), (s * .118, .075, .12), (s * .118, .1, -.12), (s * .118, .17, -.18), (s * .118, .17, -.195)], .004, STEEL, sides=6)]
    return q + block(.236, .058, .004, 0, .003, .195, STEEL, .001) + block(.236, .17, .004, 0, .003, -.195, STEEL, .001) + pull(0, .032, .197, .07, out=.02) + [t for z in (-.05, .08) for t in block(.23, .012, .004, 0, .005, z, STEEL, .001)]


@signals
def teleprinter():
    case = DARK_CASE
    q = [cut_out(rounded(.46, .44, .05, steps=4), .022, BLACK, (0, .017, -.0), (-90, 0, 0), .006)] + [t for x in (-.19, .19) for z in (-.18, .18) for t in spun([(0, 0), (.018, 0), (.015, .009), (0, .009)], RUBBER, x, 0, z, "y", 10)]
    q += [ease(profile([(-.17, .02), (.13, .02), (.1, .1), (.07, .4), (.09, .72), (-.17, .72)], .3, case, closed=True), .012, 2)] + louvers(.18, 6, 0, .32, .078, case) + plate(.1, .04, .003, 0, .54, .0815, BRASS, .001)
    q += [cut_out(rounded(.5, .48, .06, steps=5), .15, case, (0, .775, 0), (-90, 0, 0), .014)]  # The base of the machine
    front = [(-.225, .84), (.243, .84), (.243, .954), (.238, .958), (.21, .957), (.204, .95), (.1, .982), (.09, .989), (.05, 1.032), (.04, 1.03), (.0, .985), (-.07, .985), (-.085, 1.02), (-.2, 1.035), (-.225, 1.02)]
    q += [ease(profile(front, .4, case, closed=True), .004)]
    for s in (-1, 1):
        q += [ease(profile([(-.23, .84), (.243, .84), (.243, .955), (.23, .968), (.1, 1.005), (.045, 1.065), (.0, 1.09), (-.08, 1.09), (-.2, 1.045), (-.23, 1.02)], .034, case, (s * .217, 0, 0), closed=True), .009, 2)]
        q += spun([(.03, 0), (.033, .003), (.033, .022), (.028, .026), (0, .026)], BAKELITE, s * .236, 1.05, -.03, "x" if s > 0 else "-x", 18)
    q += spun([(0, -.2), (.022, -.2), (.022, .2), (0, .2)], RUBBER, 0, 1.035, -.052, "x", 18) + rod((-.2, 1.06, -.005), (.2, 1.06, -.005), .004, CHROME)
    q += place(plate(.25, .1, .001, 0, -.05, 0, SHADOW, 0), (0, .9665, .1525), (-72.8, 0, 0))
    # A roll of paper on brackets, feeding forward over the top
    q += spun([(.018, -.12), (.06, -.12), (.06, .12), (.018, .12)], "#ece6d2 r0.9", 0, 1.09, -.15, "x", 26) + spun([(0, -.14), (.012, -.14), (.012, .14), (0, .14)], STEEL, 0, 1.09, -.15, "x", 10)
    q += [ease(profile([(-.18, 1.01), (-.1, 1.01), (-.135, 1.1), (-.165, 1.1)], .008, STEEL, (s * .14, 0, 0), closed=True), .001) for s in (-1, 1)]
    q += [profile([(-.13, 1.147), (-.08, 1.13), (-.05, 1.09), (-.052, 1.04)], .24, "#ece6d2 r0.9", smooth=60)]
    return q + cable([(.12, .85, -.22), (.16, .7, -.25), (.14, .3, -.23), (.16, .02, -.24), (.1, .01, -.3)], .007)


@signals
def clock():
    """A round face with a print of its own, so only the rim and the back are here."""
    return spun([(0, .0), (.165, 0), (.18, .008), (.188, .024), (.188, .036), (.182, .042), (.174, .042), (.1715, .037), (.1715, .0285), (0, .0285)], ALUMINUM, 0, 0, 0, "z", 44)


# --- Furniture

@signals
@baked
def library():
    q = block(1.1, .09, .34, 0, 0, -.01, BLACK) + block(1.12, 2.0, .02, 0, .06, -.03, SAND, .003) + block(1.12, .085, .19, 0, 1.93, .07, SAND, .008) + block(1.14, .022, .4, 0, .868, 0, IVORY, .006) + block(1.12, .02, .36, 0, .088, 0, SAND, .003)
    q += [t for x in (-.55, 0, .55) for t in block(.02, .78, .38, x, .09, 0, SAND, .003)] + [t for x in (-.55, .55) for t in block(.02, 1.05, .19, x, .885, .07, SAND, .003)] + block(1.09, .012, .34, 0, .457, 0, STEEL, .002)
    q += [t for i in range(3) for t in block(1.08, .012, .15, 0, 1.56 - .31 * i, .06, STEEL, .002) + plate(1.08, .034, .004, 0, 1.557 - .31 * i, .135, STEEL, .001)] + [t for r in range(3) for c in range(4) for t in plate(.17, .024, .001, -.39 + .26 * c, 1.562 - .31 * r, .1395, PAPER, 0)]
    dice = random.Random(8)
    tones = ("#e8e3d1 r0.6", "#8c8a80 r0.6", "#a8936a r0.6", "#6d6a5c r0.6")
    for bay in (-.275, .275):  # Reels in round tins, standing on edge
        for row in range(2):
            x = bay - .235
            while x < bay + .215:
                if dice.random() < .06: x += .034; continue
                y, r = (.108, .469)[row] + .149, .148
                z = .02 + dice.uniform(-.006, .01)
                tone = dice.choice(tones)
                q += spun([(0, 0), (r - .002, 0), (r, .0145), (r - .002, .029), (0, .029)], tone, x, y, z, "x", 16) + [profile([(z + r * math.cos(a) + .0008, y + r * math.sin(a)) for a in (-.17, 0, .17)], .019, PAPER, (x + .0145, 0, 0))]
                x += .0335
    for i in range(12):  # Pegs with their round backs
        x, y = -.39 + (i % 4) * .26, 1.73 - (i // 4) * .31
        q += spun([(.112, 0), (.112, .002), (0, .002)], "#a8936a r0.7", x, y, -.0195, "z", 24) + spun([(.018, 0), (.016, .012), (.012, .016), (.012, .086), (.009, .092), (0, .092)], ALUMINUM, x, y, -.018, "z", 12)
    return q


@signals
def table():
    q = [cut_out(rounded(.9, .42, .03, steps=3), .024, IVORY, (0, .738, 0), (-90, 0, 0), .003), cut_out(rounded(.904, .424, .032, steps=3), .012, ALUMINUM, (0, .738, 0), (-90, 0, 0), .002)] + block(.8, .05, .34, 0, .676, 0, STONE, .003)
    for x in (-.4, .4):
        q += [tube([(x, .72, .165), (x * 1.03, .012, .175)], .014, STONE), tube([(x, .72, -.165), (x * 1.03, .012, -.175)], .014, STONE), tube([(x * 1.02, .19, -.17), (x * 1.02, .19, .17)], .009, STONE)] + [t for z in (-.175, .175) for t in spun([(0, 0), (.018, 0), (.018, .02), (0, .022)], RUBBER, x * 1.03, 0, z, "y", 10)]
    q += block(.8, .014, .34, 0, .195, 0, STONE, .003)
    dice, x = random.Random(4), -.34
    for i in range(9):  # Binders
        w, h, tone = dice.uniform(.045, .07), dice.uniform(.26, .29), ("#5b6a5a r0.8", "#7a4526 r0.8", "#3f4b58 r0.8", "#8a7a55 r0.8")[i % 4]
        z = dice.uniform(-.01, .02)
        q += block(w, h, .21, x + w / 2, .209, z, tone, .004) + plate(w * .6, .06, .001, x + w / 2, .209 + h * .6, z + .105, PAPER, 0) + spun([(.008, 0), (.008, .001), (0, .001)], SHADOW, x + w / 2, .24, z + .1055, "z", 8)
        x += w + .002
    return q


@signals
def dictation():
    q = [ease(profile([(-.12, .008), (.12, .008), (.1245, .02), (.1245, .1), (.115, .108), (.07, .112), (-.1, .112), (-.12, .1)], .236, SAND, closed=True), .007, 2)] + block(.22, .01, .22, 0, 0, 0, BLACK, .003) + block(.2, .003, .13, 0, .1115, 0, SHADOW, .0)
    q += [ease(profile([(-.03, .108), (.03, .108), (.018, .15), (-.018, .15)], .012, ALUMINUM, (s * .1, 0, 0), closed=True), .003) for s in (-1, 1)] + rod((-.09, .152, .045), (.09, .152, .045), .003, CHROME) + block(.026, .02, .02, .03, .144, .043, BLACK, .003)
    q += cable([(.115, .05, -.05), (.17, .02, -.03), (.2, .006, .03), (.24, .006, .07), (.24, .02, .11)], .0036) + spun([(0, .0), (.012, .001), (.014, .01), (.013, .07), (.022, .084), (.026, .1), (.024, .106), (0, .1)], BAKELITE, .24, .027, .1, "z", 18)
    return q


@signals
@baked
def low():
    """A low cupboard with sliding doors of split cane, on splayed legs."""
    q = [cut_out(rounded(1.04, .44, .012, steps=2), .024, OAK, (0, .69, 0), (-90, 0, 0), .005)] + block(1.0, .022, .41, 0, .2, 0, OAK, .004) + [t for x in (-.489, .489) for t in block(.022, .46, .41, x, .22, 0, OAK, .004)] + block(.96, .46, .012, 0, .22, -.19, DARK_OAK, .002) + block(.96, .02, .3, 0, .222, -.02, SHADOW, 0)
    for x, z in ((-.243, .19), (.243, .172)):
        q += [cut_out(rounded(.485, .45, .006, steps=1), .016, OAK, (x, .45, z), r=.002, holes=[rounded(.41, .375, .004, steps=1)])] + plate(.415, .38, .004, x, .26, z - .004, "#9a7c50 r0.8", 0)
        q += [profile([(z + .004, .2625 + .0125 * k), (z + .0065, .266 + .0125 * k), (z + .004, .2695 + .0125 * k)], .41, "#c8a873 r0.75", (x, 0, 0), smooth=80) for k in range(30)]
        q += spun([(.017, -.002), (.017, .001), (.013, .0015), (.012, -.004), (0, -.004)], BRASS, x + (.22 if x < 0 else -.22), .45, z + .008, "z", 14)
    for sx in (-1, 1):
        for sz in (-1, 1):
            q += [lathe([(0, 0), (.011, 0), (.0125, .012), (.021, .2), (0, .2)], DARK_OAK, (sx * .455, 0, sz * .155), (sz * -7, 0, sx * 7), 12)] + spun([(.0125, 0), (.0135, .025), (0, .025)], BRASS, sx * .455, 0, sz * .155, "y", 12)
    return q + block(.9, .03, .02, 0, .17, .0, DARK_OAK, .003)


@signals
def radio():
    case = "lib_model_oak #7a4a2c"
    q = [cut_out(rounded(.5, .285, .055, 0, .155, 6), .2, case, (0, 0, 0), r=.012), cut_out(rounded(.46, .245, .04, 0, .155, 5), .012, "lib_model_cloth #c9b98a", (0, 0, .095), r=.002)]
    q += [t for x in (-.2, .2) for t in block(.05, .014, .16, x, 0, 0, DARK_OAK, .004)] + [cut_out(rounded(.255, .24, .03, .117, .155, 4), .01, case, (0, 0, .1), r=.003)] + bezel(.24, .1, .115, .185, .1045, BRASS, .007, .006, .008)
    return q + [t for i in range(5) for t in rod((-.225 + .042 * i, .06, .1035), (-.225 + .042 * i, .25, .1035), .0028, BRASS, 6)] + rod((-.236, .155, .1035), (-.02, .155, .1035), .0028, BRASS, 6)


@signals
def work():
    """A table to work at, with a light box, rolled charts and tins of tape below."""
    q = [cut_out(rounded(1.6, .86, .025, steps=3), .032, OAK, (0, .768, 0), (-90, 0, 0), .005)] + block(1.46, .09, .02, 0, .662, .36, STONE, .003) + block(1.46, .09, .02, 0, .662, -.36, STONE, .003) + [t for x in (-.72, .72) for t in block(.02, .09, .72, x, .662, 0, STONE, .003)]
    for x in (-.74, .74):
        for z in (-.37, .37):
            q += [cut_out(rounded(.044, .044, .01, steps=2), .74, STONE, (x, .382, z), (-90, 0, 0))] + spun([(0, 0), (.022, 0), (.022, .008), (.009, .012), (.009, .02)], RUBBER, x, 0, z, "y", 12)
    q += block(1.44, .02, .7, 0, .18, 0, STONE, .004) + block(1.44, .03, .01, 0, .19, -.345, STONE, .002) + [t for x in (-.4, .4) for t in door(.6, .072, x, .672, .37, STONE, .014) + pull(x, .708, .385, .11) + plate(.06, .022, .002, x + .2, .697, .385, PAPER, 0)]
    # The light box: glass 0.56 by 0.42 on its slope
    q += [ease(profile([(-.255, .786), (.29, .786), (.3, .796), (.3, .826), (.288, .834), (-.205, .9955), (-.225, .998), (-.25, .99), (-.262, .97), (-.262, .8)], .66, DARK_CASE, (-.36, 0, 0), closed=True), .005)]
    q += [t for s in (-1, 1) for t in place(slots(.2, 4, 0, 0, 0, .018, .007), (-.36 + s * .3306, .82, -.12), (0, 90 * s, 0))] + spun([(.014, 0), (.014, .01), (.01, .016), (0, .016)], BAKELITE, -.1, .81, .3, "z", 12) + block(.36, .012, .014, -.36, .831, .292, ALUMINUM, .003) + cable([(-.1, .8, -.262), (-.06, .79, -.32), (.0, .786, -.4), (.0, .7, -.44), (.02, .3, -.42)], .005)
    def roll(x, y, z, long, r, tone, a=0):
        return place([lathe([(r * .55, -long / 2 + .012), (r * .8, -long / 2 + .003), (r, -long / 2), (r, long / 2), (r * .8, long / 2 - .003), (r * .55, long / 2 - .012)], tone, (0, 0, 0), (0, 0, 90), 14)] + [lathe([(r * 1.03, s - .004), (r * 1.03, s + .004)], RED, (0, 0, 0), (0, 0, 90), 14) for s in (0,)], (x, y, z), (0, a, 0))
    q += roll(.37, .809, -.34, .8, .025, "#ece6d2 r0.9", 2) + roll(.36, .809, -.284, .7, .025, "#dcd4ba r0.9", -1) + roll(.38, .852, -.313, .74, .024, "#e6dfc6 r0.9", 3)
    q += block(.42, .003, .32, .42, .785, .1, "#e9e5d3 r0.95", 0, (0, 7, 0)) + block(.3, .003, .22, .54, .789, .13, "#f0ead8 r0.95", 0, (0, -12, 0)) + block(.42, .004, .035, .4, .793, .245, "#c9a227 r0.5", .0, (0, 4, 0)) + [tube([(.52, .797, .05), (.62, .797, .15)], .0036, "#a81f6b r0.5", sides=6)]
    q += [tube([(.23 + .036 * math.cos(a), .792, .33 + .036 * math.sin(a)) for a in [math.tau * k / 18 for k in range(19)]], .0045, CHROME, sides=6)] + [tube([(.267, .792, .33), (.355, .792, .34)], .006, DARK_OAK, sides=8)]
    dice = random.Random(12)
    for x, n in ((-.5, 4), (-.13, 7)):
        for i in range(n):
            dx, dz = dice.uniform(-.008, .008), dice.uniform(-.008, .008)
            q += spun([(.1455, 0), (.1455, .021), (.1485, .022), (.1485, .032), (.146, .034), (0, .034)], ALUMINUM, x + dx, .2 + .0345 * i, .02 + dz, "y", 20) + plate(.07, .012, .001, x + dx, .206 + .0345 * i, .1655 + dz, PAPER, 0)
    q += [cut_out(rounded(.32, .26, .008, .42, .33, 2), .4, "#8a7a5c r0.85", (0, 0, 0), r=.004)] + block(.326, .06, .406, .42, .405, 0, "#7d6e52 r0.85", .003) + plate(.12, .06, .001, .42, .29, .2, PAPER, 0)
    return q


@signals
def cart():
    q = [t for y in (.16, .5, .84) for t in [cut_out(rounded(.66, .4, .03, steps=3), .008, STEEL, (0, y + .008, 0), (-90, 0, 0), .001), cut_out(rounded(.664, .404, .032, steps=3), .034, STEEL, (0, y + .019, 0), (-90, 0, 0), .001, [rounded(.656, .396, .028, steps=3)])]]
    for x in (-.315, .315):
        q += [tube([(x, .09, .18), (x, .93, .18), (x * 1.02, .975, .165), (x * 1.06, .99, .12), (x * 1.06, .99, -.12), (x * 1.02, .975, -.165), (x, .93, -.18), (x, .09, -.18)], .011, ALUMINUM, sides=8, smooth=3)]
        for z in (-.18, .18):
            q += spun([(0, -.011), (.032, -.011), (.036, -.006), (.036, .006), (.032, .011), (0, .011)], RUBBER, x, .037, z - .012, "x", 18) + [t for s in (-1, 1) for t in block(.003, .055, .026, x + s * .0145, .035, z - .006, STEEL, .001)] + block(.032, .008, .034, x, .086, z - .003, STEEL, .002)
    dice = random.Random(5)
    for x, y, n in ((-.15, .848, 3), (.16, .848, 1), (-.15, .508, 7), (.16, .508, 5)):
        for i in range(n):
            q += spun([(.1455, 0), (.1455, .021), (.1485, .022), (.1485, .032), (.146, .034), (0, .034)], ALUMINUM, x + dice.uniform(-.004, .004), y + .0345 * i, dice.uniform(-.015, .015), "y", 20)
    q += block(.27, .2, .3, -.16, .168, 0, "#a58a5e r0.9", .003) + block(.05, .001, .3, -.16, .368, 0, "#c9b383 r0.5", 0) + [t for s in (-1, 1) for t in block(.05, .05, .001, -.16, .318, s * .1505, "#c9b383 r0.5", 0)]
    return q + block(.26, .2, .3, .165, .168, 0, "#5b6a5a r0.8", .004) + block(.266, .05, .306, .165, .33, 0, "#4b584b r0.8", .003) + plate(.1, .05, .001, .165, .23, .15, PAPER, 0)


@signals
def bin():
    """A waste basket of steel mesh beside the computer, full of paper."""
    q = spun([(.0, .004), (.1, .004), (.105, 0), (.112, .006), (.135, .3), (.14, .303), (.14, .312), (.132, .312), (.128, .29), (.105, .02)], GRAY, 0, 0, 0, "y", 26)
    dice = random.Random(1)
    for i in range(7):
        a, r = i * 2.4, .06 if i else 0
        ball_ = [lathe([(0, -.036), (.028, -.024), (.038, 0), (.026, .026), (0, .035)], "#ece6d2 r0.9", (r * math.cos(a), .275 + dice.uniform(0, .04), r * math.sin(a)), (dice.uniform(0, 90), dice.uniform(0, 90), 0), 6)]
        q += ball_
    return q


if __name__ == "__main__":
    run(sys.argv[1:])
