"""The back hall, where the hearse stood and the coffins were made."""
import math
import random

from floor_kit import *
from made_things import oak_barrel
from haunted.trade import BLACK, BRASS, GILT, IRON, PLUM, SILVER, WARM, WOOD, folds, note, pic, side, slab

B = "haunted_trade_back_"
SCRIPT = "haunted/trade/"
LACQUER, PINE, LEATHER = "#0b0a0b r0.14", "#a8845a r0.75", "#241610 r0.45"
TRIM = "#1a1717 r0.2"


def plume(x, y, z, h=.5, lean=0.0):
    """Black ostrich feathers that spring up and droop over."""
    parts = [lathe([[0, 0], [.035, 0], [.04, .03], [.015, .05], [.012, .12], [0, .12]], x, y, z, SILVER, sides=10)]
    for ring, (count, out, up) in enumerate(((7, .2, .8), (5, .1, 1.0))):
        for i in range(count):
            a = math.tau * (i + ring * .5) / count + lean
            sx, cz = math.sin(a), math.cos(a)
            path = [[sx * out * r, h * up * t, cz * out * r] for r, t in ((.05, .15), (.12, .5), (.35, .85), (.7, 1.0), (1.0, .88), (1.12, .66))]
            parts.append(tube(path, .034 + .008 * ring, BLACK, x, y, z, sides=6))
            parts.append(sph(.075, .1, .075, x + path[-1][0], y + path[-1][1] - .06, z + path[-1][2], BLACK, sides=7))
    return parts


def hearse():
    """A four-wheeled hearse with glass sides. It faces +Z, 5.5 m with its shafts.
    The wheels, lamps, doors and harness are the script's."""
    q = []
    # Undercarriage.
    q += [b(.1, .1, 2.6, way * .36, .62, -.5, TRIM) for way in (-1, 1)] + [cyl(.07, 1.7, 0, .58 - .85, -1.25, IRON, turn=[0, 0, 90]), cyl(.06, 1.62, 0, .42 - .81, .85, IRON, turn=[0, 0, 90])]
    for way in (-1, 1):
        for z, y in ((-1.25, .58), (.85, .42)):
            q.append(tube([[way * .52, y + .16, z - .42], [way * .54, y + .06, z - .2], [way * .55, y + .03, z], [way * .54, y + .06, z + .2], [way * .52, y + .16, z + .42]], .018, IRON))
            q.append(tube([[way * .52, y + .16, z - .42], [way * .53, y + .23, z - .2], [way * .53, y + .25, z], [way * .53, y + .23, z + .2], [way * .52, y + .16, z + .42]], .016, IRON))
    # The body.
    q += [s(1.22, .1, 2.75, 0, .74, -.5, LACQUER, r=.02), b(1.3, .035, 2.83, 0, .84, -.5, TRIM, r=.014), b(1.16, .015, 2.6, 0, .875, -.5, PLUM), hit(1.16, 1.15, .05, 0, .87, .83)]
    for way in (-1, 1):
        q += [b(.05, .2, 2.66, way * .58, .87, -.5, LACQUER, r=.012), b(.02, .1, .72, way * .612, .92, -1.17, TRIM, r=.006), b(.02, .1, .72, way * .612, .92, .17, TRIM, r=.006), b(.03, .02, 2.68, way * .6, 1.06, -.5, SILVER)]
        q += [hit(.05, 1.1, 2.7, way * .58, .87, -.5), b(.008, .84, 1.24, way * .575, 1.07, -1.15, "#a9c0cc r0.02 a0.13"), b(.008, .84, 1.24, way * .575, 1.07, .16, "#a9c0cc r0.02 a0.13")]
        for z in (-1.8, -.5, .8):
            q.append(lathe([[0, 0], [.055, 0], [.055, .05], [.035, .07], [.045, .14], [.03, .2], [.026, .45], [.03, .7], [.045, .74], [.03, .78], [.055, .82], [.055, .86], [0, .86]], way * .58, 1.06, z, LACQUER, sides=14))
            q.append(cyl(.075, .015, way * .58, 1.2, z, SILVER))
        for z in (-1.15, .16): # Swags of plum velvet with tassels.
            swag = [[-.6, .26]] + [[-.6 + 1.2 * i / 24, .1 - .1 * abs(math.sin(math.pi * 2 * i / 24)) + (.1 if i in (0, 12, 24) else .04)] for i in range(25)] + [[.6, .26]]
            q.append(prism([[a, c] for a, c in swag], .025, way * .545, 1.68, z, PLUM, turn=[0, 90, 0]))
            for end in (-.57, .57):
                q += [folds(.12, .72, way * .53, 1.14, z + end, PLUM, 3, .02, 3) | {}, sph(.04, .09, .04, way * .53, 1.44, z + end, GILT, sides=8)]
        q.append(b(.01, .02, 2.6, way * .56, 1.68, -.5, GILT))
        q.append(lathe([[0, 0], [.03, 0], [.05, .05], [.012, .12], [0, .16]], way * .58, 2.02, -.5, SILVER, sides=12))
    q += [b(.94, .7, .02, 0, 1.07, .84, "#a9c0cc r0.02 a0.13"), b(1.1, .2, .05, 0, .87, .83, LACQUER, r=.012)]
    # The roof.
    q += [s(1.34, .07, 2.85, 0, 1.92, -.5, LACQUER, r=.02), b(1.4, .03, 2.91, 0, 1.96, -.5, TRIM, r=.012), b(1.36, .012, 2.87, 0, 1.915, -.5, SILVER)]
    q.append(prism([[-.6, 0]] + [[-.6 * math.cos(math.pi * i / 14), .2 * math.sin(math.pi * i / 14)] for i in range(1, 14)] + [[.6, 0]], 2.6, 0, 1.99, -.5, LACQUER))
    q += [b(.62, .05, 1.3, 0, 2.17, -.5, TRIM, r=.02), lathe([[0, 0], [.13, 0], [.14, .03], [.05, .06], [.06, .1], [.13, .2], [.12, .28], [.05, .32], [.04, .36], [0, .36]], 0, 2.2, -.5, SILVER)]
    q += [part for way in (-1, 1) for z in (-1.8, .8) for part in plume(way * .58, 1.99, z, .52, z + way)] + plume(0, 2.55, -.5, .42)
    for way in (-1, 1): # A moth over a lily on each side.
        q.append(side([[-.01, .1], [-.07, .16], [-.16, .18], [-.13, .1], [-.09, .04], [-.02, .05]], .008, way * .628, SILVER, -.5) | {"at": [rn(way * .628), .87, -.5]})
        q.append(side([[.01, .1], [.07, .16], [.16, .18], [.13, .1], [.09, .04], [.02, .05]], .008, way * .628, SILVER, -.5) | {"at": [rn(way * .628), .87, -.5]})
    # The driver's box.
    q += [s(1.06, .5, .5, 0, .86, 1.1, LACQUER, r=.02), b(1.1, .1, .5, 0, 1.36, 1.1, LEATHER, r=.045), b(1.1, .36, .07, 0, 1.44, .9, LEATHER, r=.03), tube([[-.55, 1.42, .92], [-.57, 1.62, .96], [-.57, 1.6, 1.24], [-.55, 1.4, 1.32]], .014, SILVER), tube([[.55, 1.42, .92], [.57, 1.62, .96], [.57, 1.6, 1.24], [.55, 1.4, 1.32]], .014, SILVER)]
    q += [s(1.0, .04, .62, 0, .84, 1.6, LACQUER, r=.012), b(1.0, .34, .04, 0, .88, 1.92, LACQUER, r=.016, turn=[14, 0, 0]), b(.96, .02, .44, 0, .885, 1.58, "#1c1a1a r0.95")]
    q += [tube([[way * .4, .86, 1.75], [way * .42, .6, 1.6], [way * .42, .42, .95]], .02, IRON) for way in (-1, 1)]
    q += [b(.24, .03, .16, way * .72, .44, 1.35, IRON, r=.008) for way in (-1, 1)] + [tube([[way * .5, .8, 1.35], [way * .7, .7, 1.35], [way * .72, .46, 1.35]], .012, IRON) for way in (-1, 1)]
    # Shafts, propped on their stand.
    for way in (-1, 1):
        q.append(tube([[way * .3, .5, 1.0], [way * .4, .6, 1.5], [way * .46, .9, 1.95], [way * .42, 1.02, 2.6], [way * .36, 1.0, 3.4], [way * .33, .92, 3.62]], .026, LACQUER))
        q += [cyl(.065, .05, way * .36, .97, 3.4, SILVER, turn=[90, 0, 0]), hit(.12, .5, 1.7, way * .4, .6, 2.75)]
        q.append(tube([[way * .43, 1.0, 2.35], [way * .3, .5, 2.4], [way * .4, .0, 2.4]], .014, IRON))
    q.append(b(.9, .03, .04, 0, .58, 1.35, LACQUER))
    # Rollers for the coffin.
    q += [cyl(.045, .8, 0, .92 - .4, z, SILVER, turn=[0, 0, 90]) for z in (-1.6, -1.0, -.4, .2, .7)]
    q += [hit(1.6, .55, .5, 0, .1, -1.25), hit(1.56, .5, .4, 0, .1, .85)]
    return prop(q, script=SCRIPT + "hearse", merge=True)


def bench():
    """The coffin maker's bench. The worker stands at +Z. 2.3 m long."""
    q = [s(2.3, .09, .72, 0, .8, 0, PINE, r=.012), b(2.2, .16, .04, 0, .64, .3, PINE), b(2.1, .04, .56, 0, .22, 0, PINE)] + [s(.1, .8, .1, x, 0, z, PINE, r=.01) for x in (-1.0, 1.0) for z in (-.27, .27)]
    q += [b(2.3, .12, .03, 0, .89, -.345, PINE)]
    dice = random.Random(3)
    q += [b(dice.uniform(.5, 1.1), .025, .14, dice.uniform(-.4, .4), .26 + i * .026, dice.uniform(-.12, .12), dice.choice([PINE, "#8d6a44 r0.8", "#6d4a30 r0.7"]), turn=[0, dice.uniform(-4, 4), 0]) for i in range(7)]
    q += [lathe([[0, 0], [.05, 0], [.055, .07], [.05, .1], [.045, .1], [.04, .02], [0, .02]], .95, .89, -.2, IRON), b(.3, .06, .16, .55, .26, .1, "#3a3230 r0.8")]
    q += [tube([[.95 + .01 * i, .9, -.2], [.93 + .02 * i, 1.0, -.21 + .01 * i]], .003, SILVER, sides=4) for i in range(5)] # Nails in the pot.
    return prop(q, models=[model("bench_vice_01", -1.02, .98, .2, yaw=90)], script=SCRIPT + "workbench", merge=True)


def tool_wall():
    """Tools on a board. The script hangs those that can be taken down."""
    q = [b(1.9, .9, .025, 0, -.45, .013, PINE)] + [b(1.9, .03, .012, 0, y, .03, "#8d6a44 r0.8") for y in (-.2, .15)]
    return prop(q, script=SCRIPT + "tool_wall")


def boards():
    dice, q = random.Random(8), []
    for i in range(8):
        h = dice.uniform(1.7, 2.5)
        q.append(b(dice.uniform(.16, .26), h, .028, -.3 + i * .085, .0, .1 + .045 * (i % 3), dice.choice([PINE, "#8d6a44 r0.8", "#6d4a30 r0.7", WOOD]), turn=[-6, dice.uniform(-6, 6), dice.uniform(-3, 3)]))
    return prop(q + [hit(.8, 2.0, .3, 0, 0, .12)], merge=True)


def clock():
    """A time clock with a rack of cards. The origin is on the wall, 1.45 m up."""
    q = [b(.42, .62, .2, 0, -.3, .1, WOOD, r=.014), b(.48, .06, .25, 0, .3, .11, WOOD, r=.014), b(.46, .05, .24, 0, -.34, .11, WOOD, r=.014), prism([[-.2, 0], [.2, 0], [.12, .07], [0, .13], [-.12, .07]], .04, 0, .36, .16, WOOD)]
    q += [cyl(.32, .02, 0, .1, .2, BRASS, turn=[90, 0, 0]), cyl(.28, .022, 0, .1, .202, "#e6dfcc r0.6", turn=[90, 0, 0]), b(.18, .05, .06, 0, -.17, .22, IRON, r=.01), b(.12, .012, .062, 0, -.15, .222, "#050505 r1")]
    q += [b(.46, .7, .03, .56, -.38, .02, WOOD, r=.008)] + [b(.42, .095, .02, .56, -.34 + i * .19, .058, WOOD, r=.006) for i in range(3)]
    return prop(q, script=SCRIPT + "time_clock", merge=True)


def harness():
    """Bishop's things on hooks: collar, bridle, reins and bells."""
    q = [b(2.2, .16, .03, 0, .0, .015, PINE)]
    for x in (-.85, -.3, .25, .8):
        q.append(tube([[x, .08, .03], [x, .06, .12], [x, .1, .15]], .012, IRON))
    collar = [[.19 * math.cos(a) * (1 - .5 * max(0, math.sin(a))), .32 * math.sin(a), 0] for a in [math.tau * i / 24 for i in range(25)]]
    q += [tube([[c[0], c[1] + .3, 0] for c in collar], .05, LEATHER, -.85, -.5, .12), tube([[c[0] * 1.13, c[1] * 1.08 + .32, .05] for c in collar], .014, SILVER, -.85, -.52, .12)]
    for i in range(6): # Reins in loops.
        q.append(tube([[-.05, .5, 0], [-.09 - .008 * i, .25, .01 * i], [-.02 + .01 * i, .0 + .02 * i, .008 * i], [.07 + .008 * i, .25, .01 * i], [.03, .5, 0]], .007, LEATHER, -.3, -.4, .13))
    bridle = [[-.1, .42, 0], [-.13, .2, .02], [-.1, .02, .05], [.1, .02, .05], [.13, .2, .02], [.1, .42, 0], [0, .47, -.01], [-.1, .42, 0]]
    q += [tube(bridle, .011, LEATHER, .25, -.38, .13), tube([[-.12, .28, .02], [0, .3, .06], [.12, .28, .02]], .011, LEATHER, .25, -.38, .13), cyl(.05, .012, .13, -.12, .15, SILVER, turn=[0, 90, 90]), cyl(.05, .012, .37, -.12, .15, SILVER, turn=[0, 90, 90])]
    q += [b(.07, .1, .02, .14, -.17, .17, LEATHER, turn=[0, 25, 0], r=.005), b(.07, .1, .02, .36, -.17, .17, LEATHER, turn=[0, -25, 0], r=.005)]
    return prop(q, script=SCRIPT + "sleigh_bells", merge=True)


def boot_bench():
    q = [s(1.3, .05, .32, 0, .36, 0, PINE, r=.012), b(1.2, .03, .28, 0, .1, 0, PINE)] + [s(.04, .36, .3, x, 0, 0, PINE) for x in (-.6, .6)]
    q += [b(1.4, .1, .03, 0, 1.62, -.13, PINE, r=.008)]
    for i, x in enumerate((-.5, -.17, .17, .5)):
        q.append(tube([[x, 1.66, -.12], [x, 1.63, -.04], [x, 1.69, -.02]], .01, IRON))
    q += [lathe([[0, 0], [.15, 0], [.155, .008], [.085, .02], [.085, .15], [.09, .17], [0, .175]], .17, 1.6, .06, "#0d0c0e r0.4", turn=[70, 0, 0])]
    return prop(q, script=SCRIPT + "boots", merge=True, models=[model("haunted_coats", -.5, 1.68, -.04, only=["Black"]), model("haunted_coats", .5, 1.68, -.04, only=["Brown"])], seats=[{"at": [0, .41, .0], "size": [1.2, .8, .4]}])


def broom_corner():
    return prop([b(.3, .05, .02, 0, 1.3, .01, PINE), hit(.02, .02, .02, 0, 1.3, .02)], script=SCRIPT + "broom")


def bucket():
    return prop([*oak_barrel(.168, .3, open_top=True), hit(.28, .3, .28, 0, 0, 0)], script=SCRIPT + "apples")


def trade_sign():
    """The board that used to hang over the stable door."""
    q = [b(3.3, .62, .04, 0, -.31, .02, "#14100f r0.45", r=.01), b(3.2, .52, .01, 0, -.26, .038, GILT), b(3.16, .48, .012, 0, -.24, .038, "#1b1226 r0.6")]
    for x in (-1.38, 1.38):
        for way in (-1, 1):
            q += [prism([[way * .012, .16], [way * .08, .26], [way * .2, .28], [way * .17, .18], [way * .08, .13]], .012, x, -.2, .055, GILT), prism([[way * .012, .14], [way * .09, .12], [way * .12, .04], [way * .06, .0], [way * .012, .06]], .012, x, -.2, .055, GILT)]
        q.append(sph(.03, .22, .03, x, -.16, .06, GILT, sides=10))
    return prop(q, script=SCRIPT + "words", merge=True)


def coat_lantern():
    return prop([cyl(.012, .7, 0, 2.7, 0, IRON), tube([[-.09, 0, 0], [0, .1, 0], [.09, 0, 0]], .006, IRON, 0, 2.6, 0), sph(.05, .1, .05, 0, 2.27, 0, "#ffb060 g3.0")], models=[model("wooden_lantern_01", 0, 2.1, 0)])


PROPS = {
    B + "hearse": hearse(), B + "bishop": prop([], script=SCRIPT + "bishop"), B + "bench": bench(), B + "tools": tool_wall(), B + "boards": boards(), B + "clock": clock(), B + "harness": harness(), B + "boots": boot_bench(),
    B + "sign": trade_sign(), B + "broom": broom_corner(), B + "apples": bucket(), B + "lantern": coat_lantern(), B + "crate": prop([hit(.82, .34, .42, 0, 0, 0)], script=SCRIPT + "crate"),
    B + "crates": prop([hit(.82, .68, .42, 0, 0, 0)], models=[model("wooden_crate_01", 0, .01, 0, yaw=4), model("wooden_crate_01", .04, .35, 0, yaw=-7)]),
    B + "shavings": prop([], script=SCRIPT + "shavings"),
    B + "sawhorse_lid": prop([q for z in (-.55, .55) for q in (s(.6, .07, .09, 0, .5, z, PINE), tube([[-.22, .5, z], [-.27, 0, z - .16]], .022, PINE), tube([[-.22, .5, z], [-.27, 0, z + .16]], .022, PINE), tube([[.22, .5, z], [.27, 0, z - .16]], .022, PINE), tube([[.22, .5, z], [.27, 0, z + .16]], .022, PINE))]
        + [slab([[-.17, -.98], [.17, -.98], [.33, -.45], [.19, .98], [-.19, .98], [-.33, -.45]], .57, .03, PINE), slab([[-.12, -.88], [.12, -.88], [.25, -.45], [.13, .88], [-.13, .88], [-.25, -.45]], .6, .016, PINE), *[tube([[a[0], .618, a[1]], [c[0], .618, c[1]]], .006, "#b89060 r0.6", sides=6) for a, c in (((-.12, -.88), (.12, -.88)), ((.12, -.88), (.25, -.45)), ((.25, -.45), (.13, .88)), ((.13, .88), (-.13, .88)), ((-.13, .88), (-.25, -.45)), ((-.25, -.45), (-.12, -.88)))], *[cyl(.022, .006, x, .616, z, "#8a7a50 r0.35 m1") for x, z in ((0, -.78), (.17, -.42), (-.17, -.42), (.09, .25), (-.09, .25), (0, .78))], hit(.6, .6, 1.8, 0, 0, 0)], merge=True),
    B + "straw": prop([tube([[random.Random(i).uniform(-.9, .9), .004 + .01 * random.Random(i + 99).random(), random.Random(i + 500).uniform(-1.1, 1.1)], [random.Random(i).uniform(-.9, .9) + random.Random(i + 7).uniform(-.12, .12), .008, random.Random(i + 500).uniform(-1.1, 1.1) + random.Random(i + 31).uniform(-.12, .12)]], .003, "#a08c56 r1", sides=3) for i in range(150)], merge=True),
}

R = "trade_back_"
PLACED = on(1,
    P(R + "hearse", B + "hearse", 15.6, -10.9), P(R + "bishop", B + "bishop", 15.6, -8.25), P(R + "straw", B + "straw", 15.6, -8.2),
    P(R + "bench", B + "bench", 8.5, -11.5, 90), P(R + "tools", B + "tools", 8.09, -11.5, 90, y=1.65), P(R + "boards", B + "boards", 8.6, -14.75), P(R + "shavings", B + "shavings", 9.35, -11.6),
    P(R + "lid", B + "sawhorse_lid", 15.0, -13.9, 90),
    P(R + "clock", B + "clock", 8.09, -8.3, 90, y=1.5), P(R + "broom", B + "broom", 8.1, -9.55, 90),
    P(R + "boots", B + "boots", 10.6, -5.28, 180), P(R + "harness", B + "harness", 15.9, -5.09, 180, y=1.85), P(R + "apples", B + "apples", 14.5, -5.4), P(R + "crate", B + "crate", 17.4, -5.45, 180), P(R + "crates", B + "crates", 17.1, -14.5, 4),
    note(R + "crate_note", 17.02, -14.38, .705, "crate_note", 20),
    P(R + "lantern", B + "lantern", 13.4, -8.0), note(R + "rules", 8.085, -13.2, 1.7, "workshop", 90, standing=True, fixed=True),
    P(R + "sign", B + "sign", 19.84, -9.4, -90, y=2.35, text="MERROW & DAUGHTER", height=.185, font="deco", color="d2ab5c"),
    P(R + "curtains", "haunted_trade_curtains_black", 14.6, -14.85),
    pic(R + "horse", 12.2, -14.8, 0, 1.75, "trade_horse", .96, .67, "BISHOP, WHO KNEW THE WAY"), pic(R + "funeral", 17.4, -14.8, 0, 1.8, "trade_funeral", .5, .68, crooked=1.4),
    P(R + "bracket_1", "haunted_house_bracket", 8.09, -9.05, 90, y=1.95, shines=True, energy=.7), P(R + "bracket_2", "haunted_house_bracket", 12.4, -5.09, 180, y=1.85, shines=True, energy=.7),
    P(R + "hidden", "haunted_trade_words", 12.65, -14.83, y=2.45, text="stable", height=.11, font="hand", color="9fe8c8", veiled=True),
    P(R + "web", "haunted_trade_cobweb", 8.1, -14.82, y=3.25, scale=1.4),
)
LIGHTS = on(1, Lt(R + "l_1", 13.4, -8.0, 2.2, e=.45, r=6, c=WARM, panel=False), Lt(R + "l_2", 8.6, -9.4, 2.1, e=.35, r=5, c=WARM, panel=False), Lt(R + "l_3", 12.4, -5.6, 2.05, e=.35, r=5, c=WARM, panel=False), Lt(R + "l_4", 15.6, -13.8, 2.4, e=.25, r=5, c="#8fa2d8", panel=False), Lt(R + "l_5", 17.6, -8.6, 2.2, e=.25, r=4.5, c=WARM, panel=False))
VIEWS = [{"name": "haunted_hearse", "level": 66, "at": [12.8, 1.67, -6.4], "yaw": -38, "pitch": -4, "fov": 80}]
