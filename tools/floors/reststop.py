#!/usr/bin/env python3
"""Writes the rest stop on levels 72 and 73: its floor data, its props, its stops and views.

Run this, then scripts/generate. Scripts for the props are in game/props/reststop/.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from floor_kit import *

S = "reststop/"
AQUA = "reststop_turquoise"
WHITE = "#d9dfdc r0.45"
CREAM = "#d8d2be r0.6"
DARK = "#15191b r0.5"
STEEL = "#aab4b6 r0.35 m0.8"
TEAL = "#0e5c5a r0.5"
WOOD = "#5a3a22 r0.5"
PALE = "#8a5f3a r0.55"
RUST = "#a8481c r0.22 m0.25"
INSIDE = "#2f6664 r0.75"
STUCCO = "reststop_stucco"
LINEN = "#dde2dc r0.95"
SPREAD = "#1b6a68 r0.95"

props = {}


def sign(id, x, z, yaw, y=None, board=(.6, .4), **k):
    return P(id, "reststop_sign", x, z, yaw, y, wide=board[0], tall=board[1], **k)


# --- The night, and things that are only a script

for name, script in dict(night="night", distance="distance", sign="sign", dish="dish", bell="bell", bucket="bucket", vista="vista", mail_slot="mail_slot", paper="reading", drapes="drapes").items():
    props["reststop_" + name] = prop([], script=S + script)

# --- The forecourt

props["reststop_canopy"] = prop([
    b(11.5, .62, 5.2, 0, 4.36, 0, WHITE, r=.04), b(11.54, .1, 5.24, 0, 4.4, 0, "#129490 r0.4 g0.5"), b(11.54, .06, 5.24, 0, 4.88, 0, "#c8561c r0.4 g0.35"),
    b(11.2, .03, 4.9, 0, 4.335, 0, "#c4ccce r0.5"),
    *[b(3.0, .05, .34, x, 4.3, z, "#eef8ff g3.4") for x in (-3.3, 0, 3.3) for z in (-1.1, 1.1)],
    *[s(.3, 4.34, .3, x, 0, 0, WHITE, r=.03) for x in (-3.5, 3.5)], *[b(.34, .5, .34, x, .15, 0, "#c8561c r0.5") for x in (-3.5, 3.5)],
    s(8.2, .15, 1.1, 0, 0, 0, "reststop_concrete", r=.05), b(8.22, .05, 1.12, 0, .05, 0, "#c9a227 r0.7"),
    # Unseen slopes, since a curb this high stops the player.
    *[b(8.2, .1, .34, 0, -.043, q * .62, "none", solid=True, turn=[q * 38, 0, 0]) for q in (-1, 1)],
], script=S + "canopy")

props["reststop_pump"] = prop([
    s(.62, .1, .5, 0, 0, 0, DARK), s(.56, .96, .42, 0, .1, 0, "#0f7a78 r0.3 m0.2", r=.03), b(.57, .05, .43, 0, .78, 0, "chrome"),
    s(.58, .56, .46, 0, 1.06, 0, WHITE, r=.03), b(.42, .27, .468, 0, 1.15, 0, DARK), b(.44, .02, .472, 0, 1.135, 0, "chrome"), b(.44, .02, .472, 0, 1.415, 0, "chrome"),
    b(.3, .09, .466, 0, 1.47, 0, "#c8561c r0.4 g0.3"),
    b(.34, .3, .44, 0, .36, 0, "#0c6462 r0.35"),
    b(.07, .24, .13, .31, .86, 0, STEEL, r=.01), b(.05, .05, .05, .29, 1.59, 0, DARK),
    cyl(.14, .06, 0, 1.62, 0, "chrome"), sph(.4, .4, .3, 0, 1.65, 0, "#f4f8f0 r0.3 g1.3", sides=28),
], script=S + "pump")

side = lambda x: [
    s(.07, .14, 1.32, x, .2, .14, RUST),
    b(.09, .58, .95, x * .985, .28, -1.0, RUST, r=.03),
]
def lying(dia, long, x, y, z, mat, turn):
    """A cylinder on its side with its middle at x, y, z."""
    return cyl(dia, long, x, y - long / 2, z, mat, turn=turn)


def wheel(x, z):
    return [lying(d, w, x, .32, z, m, [0, 0, 90]) for d, w, m in ((.64, .2, "#121415 r0.8"), (.46, .206, "#d8dcd8 r0.5"), (.40, .212, "#121415 r0.7"), (.29, .226, "chrome"))]


bench = lambda x, z: [b(.72, .2, .52, x, .22, z, INSIDE, r=.05), b(.72, .56, .13, x, .36, z - .32, INSIDE, r=.05, turn=[-10, 0, 0])]
props["reststop_car"] = prop([
    # Nose at +Z.
    b(1.70, .1, 3.2, 0, .2, -.2, "#101314 r0.8"), *side(.865), *side(-.865),
    b(1.82, .50, .62, 0, .34, 1.12, RUST, r=.05), b(1.82, .34, .62, 0, .50, 1.55, RUST, r=.05), b(1.82, .50, .60, 0, .34, 2.10, RUST, r=.06),
    b(1.40, .05, 1.5, 0, .82, 1.62, RUST, r=.02), b(.5, .03, 1.4, 0, .86, 1.62, RUST, r=.012),
    b(1.82, .52, .4, 0, .34, -1.28, RUST, r=.05), b(1.82, .34, .62, 0, .52, -1.75, RUST, r=.05), b(1.82, .52, .42, 0, .34, -2.20, RUST, r=.06),
    b(1.5, .04, .8, 0, .85, -1.98, RUST, r=.015),
    b(1.62, .3, .9, 0, .22, 1.55, "#0c0e0f r0.9"), b(1.62, .3, .8, 0, .22, -1.75, "#0c0e0f r0.9"),
    *wheel(.80, 1.56), *wheel(-.80, 1.56), *wheel(.80, -1.76), *wheel(-.80, -1.76),
    # Bright parts.
    b(1.86, .12, .1, 0, .40, 2.44, "chrome", r=.03), b(1.86, .12, .1, 0, .42, -2.45, "chrome", r=.03),
    b(1.08, .17, .03, 0, .60, 2.395, "#1a1d1e r0.4 m0.6"), *[b(1.06, .012, .04, 0, .615 + i * .035, 2.395, "chrome") for i in range(5)],
    *[lying(.21, .03, x, .62, 2.40, "chrome", [90, 0, 0]) for x in (-.66, .66)],
    *[b(.34, .1, .03, x, .64, -2.405, "#7a1410 r0.25 g0.35", r=.01) for x in (-.64, .64)], b(.36, .11, .012, 0, .60, -2.41, "#dfe6e4 r0.5"),
    *[b(.01, .02, 1.3, x, .60, z, "chrome") for x in (-.912, .912) for z in (1.72, -1.75)],
    # Cabin.
    b(1.40, .055, 1.45, 0, 1.27, -.30, RUST, r=.025), b(1.34, .02, 1.38, 0, 1.248, -.30, "#c8c2ae r0.9"),
    tube([[-.80, .84, .98], [-.68, 1.27, .42], [.68, 1.27, .42], [.80, .84, .98]], .028, RUST),
    b(1.40, .69, .008, 0, .72, .70, "#9cc0c0 r0.03 a0.10", turn=[-53.8, 0, 0]),
    b(1.36, .77, .008, 0, .68, -1.375, "#9cc0c0 r0.03 a0.10", turn=[57.8, 0, 0]),
    *[prism([[-.02, 0], [.72, 0], [.12, .40], [-.02, .40]], .05, x, .86, -.98, RUST, turn=[0, 90, 0]) for x in (-.76, .76)],
    b(1.62, .15, .24, 0, .70, .87, INSIDE, r=.03), b(1.66, .5, .04, 0, .3, .88, "#0c0e0f r0.9"), b(1.4, .03, .3, 0, .84, -1.45, INSIDE),
    b(.02, .05, .1, 0, 1.17, .45, DARK),
    *bench(-.40, -.12), *bench(.40, -.12), b(1.50, .2, .5, 0, .24, -.92, INSIDE, r=.05), b(1.50, .46, .14, 0, .40, -1.24, INSIDE, r=.05, turn=[-12, 0, 0]),
    tube([[.42, .62, .82], [.42, .78, .52]], .022, DARK),
    # What the player bumps into.
    hit(1.82, .84, 1.6, 0, 0, 1.63), hit(1.82, .84, .95, 0, 0, -1.95), hit(1.7, .22, 2.3, 0, 0, -.33), hit(1.4, .055, 1.45, 0, 1.27, -.3),
    hit(.06, .8, .5, .86, 0, -1.25), hit(.06, .8, .5, -.86, 0, -1.25),
], script=S + "car", seats=[{"at": [.42, .39, -.1], "size": [.6, .9, .6]}, {"at": [-.42, .39, -.1], "size": [.6, .9, .6]}, {"at": [.4, .39, -.92], "size": [.6, .9, .5]}, {"at": [-.4, .39, -.92], "size": [.6, .9, .5]}])

props["reststop_neon"] = prop([
    b(3.1, 1.72, .3, 0, 5.52, 0, "#0b3636 r0.5", r=.06), b(3.16, .05, .34, 0, 5.50, 0, STEEL), b(3.16, .05, .34, 0, 7.20, 0, STEEL),
    b(2.2, .62, .3, 0, 4.70, 0, "#141a1c r0.5", r=.05), b(.9, .18, .2, 0, 5.32, 0, "#141a1c r0.5"),
    *[s(.12, 7.3, .12, x, 0, -.0, STEEL) for x in (-1.25, 1.25)], b(2.9, .16, .5, 0, 0, 0, "reststop_concrete", solid=True),
], script=S + "neon")

props["reststop_lamp_post"] = prop([
    cyl(.34, .3, 0, 0, 0, "reststop_concrete", solid=True), cyl(.13, 5.05, 0, 0, 0, STEEL, solid=True),
    tube([[0, 4.95, 0], [0, 5.08, .25], [0, 5.08, .8]], .035, STEEL), b(.3, .1, .56, 0, 5.0, .92, "#4a5052 r0.5 m0.5", r=.04), b(.22, .05, .4, 0, 4.965, .95, "#ffb060 g6"),
], script=S + "lamp_post")

props["reststop_picnic_table"] = prop([
    s(1.9, .05, .78, 0, .72, 0, PALE), *[b(1.9, .055, .01, 0, .719, z, "#3a2616 r0.9") for z in (-.2, 0, .2)],
    *[s(1.9, .05, .28, 0, .43, z, PALE) for z in (-.68, .68)],
    *[b(.09, .05, 1.6, x, .39, 0, "#6a4628 r0.7") for x in (-.7, .7)],
    *[tube([[x, 0, q * .72], [x, .72, q * .2]], .04, "#6a4628 r0.7") for x in (-.7, .7) for q in (-1, 1)],
], seats=[{"at": [x, .48, z], "yaw": y, "size": [.7, .8, .4]} for x in (-.48, .48) for z, y in ((-.68, 0), (.68, 180))])

props["reststop_booth"] = prop([
    s(1.0, .06, 1.0, 0, 0, 0, "reststop_concrete"), *[s(.05, 2.25, .05, x, .06, z, STEEL) for x in (-.475, .475) for z in (-.475, .475)],
    s(1.02, .1, 1.02, 0, 2.25, 0, STEEL, r=.02), b(1.0, .2, 1.0, 0, 2.35, 0, "#0f7a78 r0.4", r=.03), b(.8, .03, .8, 0, 2.225, 0, "#e8f6f4 g2.2"),
    b(1.004, .15, .9, 0, 2.375, 0, "#dff0ee r0.4 g1.1"), b(.9, .15, 1.004, 0, 2.375, 0, "#dff0ee r0.4 g1.1"),
    s(.012, 1.5, .9, -.475, .72, 0, "glass"), s(.012, 1.5, .9, .475, .72, 0, "glass"), s(.9, 1.5, .012, 0, .72, -.475, "glass"),
    s(.03, .6, .9, -.475, .1, 0, "#0f7a78 r0.4"), s(.03, .6, .9, .475, .1, 0, "#0f7a78 r0.4"), s(.9, .6, .03, 0, .1, -.475, "#0f7a78 r0.4"),
    b(.34, .025, .34, .28, .93, -.27, STEEL),
], script=S + "booth_door")
props["reststop_payphone"] = prop([
    b(.44, .6, .16, 0, 1.03, 0, "#1c2224 r0.35 m0.4", r=.02), b(.38, .2, .05, 0, 1.38, .075, STEEL, r=.01), b(.13, .035, .01, .056, 1.402, .128, DARK),
    b(.05, .008, .012, .15, 1.36, .12, DARK), b(.1, .07, .04, -.0, 1.05, .09, STEEL, r=.01), b(.06, .03, .06, -.13, 1.36, .1, "chrome"), b(.06, .03, .05, -.13, 1.2, .1, "chrome"),
], script=S + "payphone")
props["reststop_mailbox"] = prop([
    *[s(.05, .32, .05, x, 0, z, TEAL) for x in (-.18, .18) for z in (-.15, .15)], s(.46, .78, .42, 0, .3, 0, "#0e6e6c r0.35 m0.3", r=.03),
    b(.42, .42, .46, 0, .9, 0, "#0e6e6c r0.35 m0.3", r=.2), b(.3, .02, .01, 0, .95, .215, "chrome"),
], script=S + "mailbox")

rail_end = [s(2.0, .31, .07, 0, .45, .04, "#9aa4a6 r0.45 m0.7", r=.03), b(2.0, .07, .03, 0, .57, .08, "#5c6668 r0.5 m0.6"), s(.12, .72, .14, 0, 0, -.06, "#4e5658 r0.6 m0.4"), b(.09, .07, .01, 0, .58, .098, "#ff8a30 r0.3 g0.8")]
props["reststop_guardrail"] = prop(rail_end)
props["reststop_stripe"] = prop([b(.1, .006, 3.4, 0, 0, 0, "#aeb6b4 r0.5")])
props["reststop_wheel_stop"] = prop([s(1.7, .12, .16, 0, 0, 0, "reststop_concrete", r=.03)])
props["reststop_post"] = prop([s(.1, 3.75, .1, 0, 0, 0, WHITE)])
props["reststop_wall_lamp"] = prop([b(.12, .16, .05, 0, 0, 0, DARK), sph(.16, .18, .16, 0, -.01, .1, "#ffe2b0 r0.4 g2.4", sides=24)])
props["reststop_planter"] = prop([s(1.1, .32, .34, 0, 0, 0, "reststop_concrete", r=.03), b(1.0, .02, .26, 0, .31, 0, "#1c1812 r1"), *[sph(.3, .3, .26, -.36 + .24 * i, .27 + .03 * (i % 2), 0, "#1e3a2a r0.95", sides=9) for i in range(4)]])

# --- The motel

DOOR = [b(.95, 2.1, .03, -.95, 0, 0, AQUA), b(.07, 2.17, .05, -1.46, 0, 0, WHITE), b(.07, 2.17, .05, -.44, 0, 0, WHITE), b(1.09, .07, .05, -.95, 2.1, 0, WHITE), b(.13, .02, .03, -.6, 1.02, .05, STEEL), b(.05, .05, .02, -.6, 1.17, .02, "chrome")]
WINDOW = [b(1.6, .06, .06, .95, .87, .01, WHITE), b(1.6, .06, .05, .95, 2.07, 0, WHITE), *[b(.06, 1.2, .05, x, .9, 0, WHITE) for x in (.18, .95, 1.72)], b(1.44, 1.14, .004, .95, .93, .022, "glass")]
props["reststop_false_front"] = prop(DOOR + WINDOW, script=S + "false_front")
props["reststop_room_door"] = prop([], script=S + "room_door")
props["reststop_glass_door"] = prop([], script=S + "room_door")
props["reststop_doormat"] = prop([b(.75, .015, .45, 0, 0, 0, "#22302e r1")])

props["reststop_bed"] = prop([
    s(1.5, .28, 2.0, 0, 0, 0, WOOD, r=.02), s(1.52, .24, 2.02, 0, .28, 0, LINEN, r=.07), b(1.58, .22, 1.42, 0, .335, .31, SPREAD, r=.07), b(1.56, .06, .2, 0, .50, -.32, LINEN, r=.02),
    *[b(.6, .14, .38, x, .51, -.76, LINEN, r=.06) for x in (-.36, .36)], s(1.7, 1.05, .06, 0, 0, -1.03, WOOD, r=.02), b(1.5, .3, .02, 0, .68, -.99, AQUA),
], script=S + "bed")
props["reststop_bed_slept"] = prop([
    s(1.5, .28, 2.0, 0, 0, 0, WOOD, r=.02), s(1.52, .24, 2.02, 0, .28, 0, LINEN, r=.07),
    b(.95, .08, 1.3, .33, .49, .33, SPREAD, r=.035, turn=[0, 6, 0]), b(.8, .1, 1.05, -.12, .49, .45, SPREAD, r=.04, turn=[0, -24, 3]), sph(.8, .17, .6, -.2, .45, .35, SPREAD),
    b(.6, .13, .38, -.38, .51, -.72, LINEN, r=.06, turn=[0, 14, 0]), b(.6, .14, .38, .36, .51, -.77, LINEN, r=.06), sph(.3, .06, .22, .36, .62, -.76, "#c4cac6 r0.95"),
    s(1.7, 1.05, .06, 0, 0, -1.03, WOOD, r=.02), b(1.5, .3, .02, 0, .68, -.99, AQUA),
], script=S + "bed")
props["reststop_nightstand"] = prop([
    s(.46, .3, .38, 0, 0, 0, WOOD), *[b(.02, .2, .38, x, .3, 0, WOOD) for x in (-.22, .22)], b(.46, .2, .02, 0, .3, -.18, WOOD), hit(.46, .2, .36, 0, .3, -.01), s(.5, .035, .42, 0, .5, 0, WOOD, r=.01),
], script=S + "nightstand")
props["reststop_lamp"] = prop([lathe([[0, 0], [.07, 0], [.075, .02], [.03, .05], [.06, .14], [.05, .24], [.015, .28], [.012, .36]], 0, 0, 0, "#12807e r0.2")], script=S + "lamp")
props["reststop_dresser"] = prop([
    s(1.16, .62, .46, 0, 0, 0, WOOD, r=.015), *[b(.53, .24, .01, x, y, .232, PALE) for x in (-.285, .285) for y in (.06, .33)], *[b(.14, .016, .02, x, y, .245, "chrome") for x in (-.285, .285) for y in (.18, .45)],
])
props["reststop_tv"] = prop([s(.66, .46, .40, 0, .02, -.0, "#3a2818 r0.4", r=.02), b(.52, .4, .02, -.07, .06, .205, "#0c0e0f r0.3"), b(.13, .4, .02, .25, .06, .205, "#8a8f8c r0.4 m0.6"), *[tube([[0, 0, 0], [q * .16, .3, -.06]], .003, "chrome", x=0, y=.48, z=-.05, sides=5) for q in (-1, 1)]], script=S + "tv")
props["reststop_chair"] = prop([
    s(.5, .1, .48, 0, .36, .02, "#c8561c r0.9", r=.04), b(.5, .42, .09, 0, .44, -.22, "#c8561c r0.9", r=.04, turn=[-8, 0, 0]), *[cyl(.035, .37, x, 0, z, WOOD) for x in (-.2, .2) for z in (-.18, .2)],
], seats=[{"at": [0, .46, .02], "size": [.52, .9, .52]}])
props["reststop_side_table"] = prop([s(.5, .03, .5, 0, .5, 0, WOOD, r=.012), cyl(.05, .5, 0, 0, 0, WOOD), cyl(.34, .02, 0, 0, 0, WOOD)])
props["reststop_air"] = prop([s(1.0, .5, .2, 0, .06, 0, "#b8beba r0.45", r=.02), b(.9, .1, .02, 0, .42, .1, DARK), *[b(.86, .012, .02, 0, .12 + i * .045, .1, "#8a9290 r0.5") for i in range(6)], b(.12, .05, .02, .4, .5, .1, DARK)], script=S + "air")
props["reststop_shower"] = prop([
    s(1.62, .06, .74, 0, 0, 0, "white_gloss"), s(1.62, .5, .07, 0, 0, .335, "white_gloss", r=.02), s(1.62, .5, .07, 0, 0, -.335, "white_gloss", r=.02), s(.08, .5, .74, -.77, 0, 0, "white_gloss", r=.02), s(.08, .5, .74, .77, 0, 0, "white_gloss", r=.02),
    b(1.62, 1.6, .012, 0, .5, -.365, "tile_teal"), tube([[-.8, 1.95, .36], [.8, 1.95, .36]], .011, "chrome"), tube([[-.8, 1.98, 0], [-.66, 2.04, 0], [-.58, 2.0, 0]], .01, "chrome"), cyl(.09, .03, -.56, 1.97, 0, "chrome"),
    lying(.05, .05, -.74, .92, 0, "chrome", [0, 0, 90]), b(.02, .02, .13, -.72, .915, 0, "chrome"),
], script=S + "shower")
props["reststop_mirror"] = prop([b(.6, .75, .02, 0, 0, 0, "#dfe8ea r0.03 m1"), b(.64, .04, .04, 0, .76, 0, "#f4f8f4 g1.8")])
props["reststop_picture"] = prop([b(.9, .6, .03, 0, 0, 0, WOOD), b(.82, .52, .032, 0, .04, 0, "#12302f r0.8"), b(.82, .012, .034, 0, .22, 0, "#c8763c r0.8"), lying(.12, .034, .2, .40, .001, "#e8d0a0 r0.8", [90, 0, 0])])

# The office
props["reststop_desk"] = prop([
    s(3.2, 1.0, .6, 0, 0, 0, PALE, r=.01), b(3.24, .05, .7, 0, 1.0, 0, "#12605e r0.35", r=.015), *[b(.62, .7, .01, -1.2 + i * .8, .16, .302, WOOD) for i in range(4)], b(3.2, .1, .62, 0, 0, 0, DARK),
])
props["reststop_register"] = prop([b(.44, .025, .32, 0, 0, 0, "#12302f r0.7", r=.008), b(.4, .02, .29, 0, .008, 0, "#e9e4d2 r0.9")], script=S + "register")
props["reststop_key_board"] = prop([b(.72, .56, .02, 0, -.27, 0, WOOD), b(.66, .5, .022, 0, -.24, 0, "#12302f r0.8")], script=S + "key_board")
props["reststop_switches"] = prop([b(.36, .2, .03, 0, -.1, 0, "#a8b0ae r0.45 m0.5", r=.008)], script=S + "switches")
cells = [b(.012, .54, .2, -.4 + i * .2, 0, .1, WOOD) for i in range(5)] + [b(.812, .012, .2, 0, i * .176, .1, WOOD) for i in range(4)]
props["reststop_pigeonholes"] = prop([b(.82, .54, .01, 0, 0, .005, "#3a2616 r0.8"), *cells, *[b(.13, .004, .15, x, y, .1, c, turn=[0, t, 0]) for x, y, c, t in ((-.3, .19, "#e8e4d6 r0.9", 5), (.3, .37, "#c8d8d4 r0.9", -8), (.1, .02, "#e8d8b0 r0.9", 12), (.3, .02, "#e8e4d6 r0.9", 3))]])
props["reststop_sofa"] = prop([
    s(1.7, .22, .75, 0, .16, 0, "#1b6a68 r0.9", r=.05), b(1.66, .42, .16, 0, .38, -.29, "#1b6a68 r0.9", r=.06, turn=[-8, 0, 0]), *[b(.72, .12, .6, x, .34, .05, "#22817e r0.9", r=.05) for x in (-.37, .37)],
    *[s(.12, .5, .74, x, .1, 0, "#1b6a68 r0.9", r=.05) for x in (-.83, .83)], *[cyl(.04, .16, x, 0, z, WOOD) for x in (-.75, .75) for z in (-.3, .3)],
], seats=[{"at": [x, .46, .05], "size": [.72, .9, .7]} for x in (-.37, .37)])
props["reststop_plant"] = prop([lathe([[.14, 0], [.18, .3], [.16, .3], [.15, .26], [0, .26]], 0, 0, 0, "#c8561c r0.5", solid=True), *[tube([[0, .26, 0], [.12 * math.cos(a), .7 + .1 * (i % 3), .12 * math.sin(a)], [.34 * math.cos(a), .8 + .16 * (i % 3), .34 * math.sin(a)]], .014, "#24503a r0.8", sides=5) for i, a in enumerate([k * .9 for k in range(7)])]])

# --- The laundry

def machine(body):
    return prop([
        s(.68, 1.1, .54, 0, 0, -.05, body, r=.012), b(.68, .27, .12, 0, .83, .27, body), b(.68, .41, .12, 0, 0, .27, body), b(.13, .43, .12, -.275, .41, .27, body), b(.13, .43, .12, .275, .41, .27, body),
        b(.45, .45, .01, 0, .395, .222, "#0c1012 r0.8"), lathe([[.205, 0], [.312, 0], [.312, .004], [.205, .004]], 0, .618, .332, body, turn=[90, 0, 0], sides=36),
        b(.62, .14, .006, 0, .93, .329, STEEL), b(.09, .05, .012, .05, .97, .332, "chrome"), b(.03, .004, .014, .05, .995, .334, DARK), hit(.68, 1.1, .64, 0, 0, 0),
    ], script=S + "washer")
props["reststop_washer"] = machine(WHITE)
props["reststop_dryer"] = machine("#9fc8c4 r0.45")
props["reststop_folding_table"] = prop([s(1.4, .04, .7, 0, .86, 0, WHITE, r=.012), *[s(.05, .86, .05, x, 0, z, STEEL) for x in (-.64, .64) for z in (-.29, .29)], b(1.28, .03, .6, 0, .25, 0, STEEL), b(.3, .24, .36, .3, .28, 0, "#12807e r0.6", r=.03)], script=S + "folding_table")
props["reststop_bench"] = prop([s(1.6, .06, .42, 0, .4, 0, "#c8561c r0.4", r=.02), *[s(.06, .4, .36, x, 0, 0, STEEL) for x in (-.6, .6)]], seats=[{"at": [x, .46, 0], "size": [.7, .8, .5]} for x in (-.4, .4)])

# Ice and cans
props["reststop_ice"] = prop([
    s(.8, .6, .74, 0, 0, 0, "#c4ccce r0.35 m0.6", r=.02), s(.8, .9, .3, 0, .6, -.22, "#c4ccce r0.35 m0.6", r=.02), *[s(.03, .42, .44, x, .6, .15, "#c4ccce r0.35 m0.6") for x in (-.385, .385)], b(.74, .06, .42, 0, .6, .14, "#e8f4f4 r0.6"),
    s(.8, .72, .74, 0, 1.0, 0, "#c4ccce r0.35 m0.6", r=.02), b(.74, .34, .01, 0, 1.24, .372, "#129490 r0.4 g0.7"),
], script=S + "ice")
props["reststop_vending"] = prop([
    s(.94, 1.82, .76, 0, 0, 0, "#c8561c r0.35", r=.025), b(.86, .76, .02, 0, .86, .375, DARK), b(.86, .2, .02, 0, 1.6, .38, "#f0f4ec r0.4 g1.2"), b(.52, .2, .03, -.1, .32, .372, DARK), b(.2, .34, .02, .28, 1.04, .38, STEEL), b(.05, .004, .012, .28, 1.28, .392, DARK), b(.9, .08, .7, 0, 0, .01, DARK),
], script=S + "vending")

# --- The store

props["reststop_counter"] = prop([s(2.8, .92, .62, 0, 0, 0, WHITE, r=.01), b(2.84, .05, .7, 0, .92, 0, "#12605e r0.35", r=.015), b(2.81, .12, .634, 0, .55, 0, "#c8561c r0.4"), b(2.82, .1, .64, 0, 0, 0, DARK)])
props["reststop_coffee_counter"] = prop([s(2.8, .88, .62, 0, 0, 0, "#0f6a68 r0.45", r=.01), b(2.84, .04, .68, 0, .88, 0, CREAM, r=.012), b(2.82, .1, .64, 0, 0, 0, DARK)])
props["reststop_till"] = prop([s(.42, .11, .42, 0, 0, 0, "#8a908c r0.45 m0.3", r=.012), b(.4, .16, .2, 0, .11, -.08, "#a8aea8 r0.45", r=.02), b(.36, .02, .2, 0, .12, .1, "#c8ccc4 r0.5", turn=[18, 0, 0]), *[b(.03, .014, .025, -.13 + (i % 6) * .05, .135 - (i // 6) * .013, .05 + (i // 6) * .045, "#e8e4d6 r0.5" if i % 6 < 4 else "#c8561c r0.5") for i in range(18)], b(.3, .1, .02, 0, .29, 0, DARK)], script=S + "till")
props["reststop_cctv"] = prop([s(.46, .38, .34, 0, .02, 0, "#c4c2b4 r0.5", r=.02), b(.4, .3, .02, 0, .055, .17, DARK), b(.2, .02, .24, 0, 0, 0, DARK)], script=S + "cctv")
props["reststop_shelf"] = prop([
    s(2.2, .16, .8, 0, 0, 0, "#c4ccce r0.5"), s(2.2, 1.3, .03, 0, .1, 0, "#dfe4e0 r0.6"), *[s(2.2, .025, .34, 0, y - .025, z, "#c4ccce r0.5") for y in (.22, .58, .94) for z in (-.2, .2)],
    *[b(2.2, .04, .006, 0, y - .035, z, "#12807e r0.5") for y in (.22, .58, .94) for z in (-.372, .372)], *[b(.03, 1.36, .5, x, .04, 0, "#c4ccce r0.5") for x in (-1.1, 1.1)], hit(2.2, 1.3, .76, 0, .1, 0),
], script=S + "shelf")
props["reststop_cooler"] = prop([
    s(2.46, 2.1, .06, 0, 0, -.32, WHITE), s(.05, 2.1, .66, -1.225, 0, 0, STEEL), s(.05, 2.1, .66, 1.225, 0, 0, STEEL), s(2.5, .16, .66, 0, 0, 0, STEEL), s(2.5, .24, .66, 0, 1.97, 0, "#129490 r0.4 g0.4"),
    *[b(2.4, .015, .4, 0, y - .015, .02, "#c8d0d0 r0.4 m0.4") for y in (.3, .68, 1.06, 1.44)], *[b(.03, 1.8, .03, x, .16, .28, STEEL) for x in (-.4, .4)], b(2.4, .03, .05, 0, 1.92, .22, "#f2fbff g3"), b(2.4, 1.78, .01, 0, .16, -.285, "#e4f0f0 r0.6 g0.35"),
    hit(2.4, 2.1, .4, 0, 0, -.1),
], script=S + "cooler")
props["reststop_coffee"] = prop([b(.6, .06, .36, 0, 0, 0, STEEL, r=.01), *[cyl(.17, .14, x, .06, .06, DARK) for x in (-.13, .13)], b(.6, .56, .12, 0, 0, -.2, STEEL, r=.02), b(.58, .1, .3, 0, .47, -.06, "#8a4a20 r0.5", r=.015), b(.05, .02, .01, -.2, .51, .096, "#ff6a28 g3")], script=S + "coffee")
props["reststop_roller"] = prop([b(.66, .12, .44, 0, 0, 0, STEEL, r=.012), *[b(.02, .5, .44, x, .1, 0, STEEL) for x in (-.32, .32)], b(.66, .03, .46, 0, .6, 0, "#c8561c r0.4"), b(.6, .012, .012, 0, .585, .1, "#ffd090 g3"), b(.62, .34, .006, 0, .26, -.215, "#dfe6e4 r0.3")], script=S + "roller")
props["reststop_postcards"] = prop([cyl(.4, .03, 0, 0, 0, DARK), hit(.4, 1.6, .06, 0, 0, 0), cyl(.03, 1.6, 0, 0, -.02, STEEL), *[tube([[x, .72, .03], [x, 1.5, .03]], .003, STEEL, sides=5) for x in (-.19, 0, .19)], *[tube([[-.19, y, .06], [.19, y, .06]], .003, STEEL, sides=5) for y in (.83, 1.0, 1.19, 1.36)], b(.4, .12, .012, 0, 1.54, .02, "#12807e r0.5")], script=S + "postcards")
props["reststop_writing_ledge"] = prop([s(.62, .03, .32, 0, .93, 0, PALE, r=.01), *[b(.03, .16, .2, x, .77, -.05, STEEL) for x in (-.25, .25)]], script=S + "writing_ledge")
props["reststop_staff_door"] = prop([s(.95, 2.1, .05, 0, 0, 0, "#7c8a88 r0.5"), *[b(.07, 2.17, .07, x, 0, 0, WHITE) for x in (-.5, .5)], b(1.07, .07, .07, 0, 2.1, 0, WHITE), b(.13, .02, .04, .35, 1.0, .05, "chrome")], script=S + "staff_door")
props["reststop_band"] = prop([b(1.0, .22, .012, 0, 0, 0, "#129490 r0.5"), b(1.0, .06, .013, 0, -.08, 0, "#c8561c r0.5")])
props["reststop_bollard"] = prop([s(.12, .7, .12, 0, 0, 0, DARK, r=.02), b(.124, .09, .124, 0, .56, 0, "#ffd8a0 g2")])
props["reststop_string_lights"] = prop([*[s(.05, 2.3, .05, x, 0, 0, STEEL) for x in (-3, 0, 3)], *[tube([[x0 + 3 * t, 2.27 - 1.2 * t * (1 - t), 0] for t in [i / 10 for i in range(11)]], .006, DARK, sides=5) for x0 in (-3, 0)],
    *[sph(.07, .09, .07, x0 + 3 * t, 2.27 - 1.2 * t * (1 - t) - .1, 0, c, sides=10) for x0 in (-3, 0) for t, c in ((.15, "#ffd8a0 g3"), (.32, "#ff9a50 g2.6"), (.5, "#ffd8a0 g3"), (.68, "#5ae0d4 g2.4"), (.85, "#ffd8a0 g3"))]])
props["reststop_parapet"] = prop([s(2.0, .42, .2, 0, 0, 0, STUCCO), b(2.0, .035, .28, 0, .42, 0, "#5c6668 r0.5 m0.6"), b(2.0, .05, .012, 0, .375, .134, "#5c6668 r0.5 m0.6")])
props["reststop_vent"] = prop([s(.9, .7, .9, 0, 0, 0, "#7c8688 r0.5 m0.5", r=.02), *[b(.8, .03, .02, 0, .15 + i * .12, .45, DARK) for i in range(4)], cyl(.6, .05, 0, .7, 0, DARK)])

# --- The roof and the back

LAWN = ["#dfe6e4 r0.8", "#12908c r0.8"]
props["reststop_lawn_chair"] = prop([
    *[b(.055, .012, .5, -.22 + i * .063, .38, .02, LAWN[i % 2]) for i in range(8)], *[b(.055, .52, .012, -.22 + i * .063, .39, -.25, LAWN[i % 2], turn=[-14, 0, 0]) for i in range(8)],
    *[tube([[x, 0, .3], [x, .38, .25], [x, .58, .22], [x, .60, -.28]], .012, "chrome") for x in (-.28, .28)], *[tube([[x, 0, -.38], [x, .38, -.2], [x, .92, -.38]], .012, "chrome") for x in (-.26, .26)], tube([[-.26, .92, -.38], [.26, .92, -.38]], .012, "chrome"), hit(.56, .38, .54, 0, 0, 0),
], seats=[{"at": [0, .4, .02], "size": [.56, .9, .56]}])
props["reststop_antenna"] = prop([s(.05, 2.6, .05, 0, 0, 0, STEEL), *[b(1.3 - i * .16, .015, .015, 0, 2.1, -.4 + i * .16, STEEL) for i in range(6)], b(.015, .015, 1.0, 0, 2.1, 0, STEEL), b(.04, .04, .04, 0, 2.6, 0, "#ff3020 g3")])
props["reststop_telescope"] = prop([cyl(.34, .05, 0, 0, 0, DARK), s(.12, 1.16, .12, 0, 0, 0, "#0f7a78 r0.35 m0.4", r=.05), b(.16, .22, .14, 0, .86, .04, STEEL, r=.02), b(.004, .035, .01, 0, .98, .112, DARK)], script=S + "telescope")
props["reststop_vista_frame"] = prop([b(1.66, .07, .16, 0, 1.03, -.02, WOOD), b(1.66, .07, .16, 0, 1.55, -.02, WOOD), *[b(.08, .59, .16, x, 1.03, -.02, WOOD) for x in (-.79, .79)], b(1.6, .5, .01, 0, 1.08, -.08, "#0a1014 r1"), *[s(.09, 1.03, .09, x, 0, -.02, WOOD) for x in (-.7, .7)]])
props["reststop_fence"] = prop([*[s(2.0, .1, .04, 0, y, 0, "#c4ccca r0.7") for y in (.4, .8)], *[s(.09, 1.0, .09, x, 0, 0, "#c4ccca r0.7") for x in (-.5, .5)]])
props["reststop_pool"] = prop([
    hit(8.0, .06, 4.0, 0, 0, 0), hit(8.0, 1.2, 4.0, 0, -0.0, 0),
    *[s(8.7, .1, .35, 0, 0, z, "#b8c4c2 r0.6", r=.03) for z in (-2.17, 2.17)], *[s(.35, .1, 4.0, x, 0, 0, "#b8c4c2 r0.6", r=.03) for x in (-4.17, 4.17)], *[b(8.0, .06, .012, 0, .012, z, "tile_teal") for z in (-1.994, 1.994)], *[b(.012, .06, 4.0, x, .012, 0, "tile_teal") for x in (-3.994, 3.994)],
    *[tube([[-3.0 + q, .0, 1.7], [-3.0 + q, .82, 2.0], [-3.0 + q, .82, 2.35], [-3.0 + q, 0, 2.5]], .02, "chrome") for q in (-.25, .25)], b(.1, 1.2, .1, 4.9, 0, 3.28, STEEL),
], script=S + "pool")
props["reststop_lounger"] = prop([
    s(.62, .06, 1.25, 0, .28, .3, "#dfe6e4 r0.8", r=.02), b(.62, .06, .75, 0, .29, -.62, "#dfe6e4 r0.8", r=.02, turn=[32, 0, 0]), *[b(.62, .064, .12, 0, .279, z, "#12908c r0.8") for z in (0, .5)], *[s(.04, .28, .04, x, 0, z, "chrome") for x in (-.27, .27) for z in (-.25, .8)],
], seats=[{"at": [0, .34, -.1], "size": [.62, .6, 1.4]}])

# --- Where everything is

CEIL = "#cdd4d0 r0.8"
NIGHT = "reststop_night"
front = lambda *o: list(o)
window = lambda id, at, w, h, sill: {"id": id, "kind": "window", "at": at, "width": w, "height": h, "sill": sill}

rooms = [
    room("lot", [-20, 3.0, 20, 15], "reststop_asphalt", NIGHT),
    room("walkway", [-20, 1.3, 9, 3.0], "reststop_concrete", CEIL),
    room("breezeway", [-20, -6.2, -16.2, 1.3], "reststop_concrete", CEIL),
    room("room101", [-16.2, -3.6, -11.4, 1.3], "reststop_carpet", CEIL, 2.7), room("bath101", [-16.2, -6.2, -11.4, -3.6], "reststop_lino", CEIL, 2.6),
    room("laundry", [-7.4, -5, -2.2, 1.3], "reststop_lino", CEIL, 3.0),
    room("office", [2.2, -5, 9, 1.3], "reststop_carpet", CEIL, 2.8),
    room("store", [9, -6.2, 20, 3.0], "reststop_lino", CEIL, 3.2),
    room("field", [-20, -15, -8, -6.2], "reststop_grass", NIGHT), room("pool_deck", [-8, -15, 8, -6.2], "reststop_concrete", NIGHT),
] + on(1,
    room("balcony", [-20, 1.3, 9, 15], "reststop_concrete", NIGHT), room("roof", [9, -6.2, 20, 15], "reststop_roof", NIGHT),
    room("room201", [-20, -3.6, -15.4, 1.3], "reststop_carpet", CEIL, 2.7), room("bath201", [-20, -6.2, -15.4, -3.6], "reststop_lino", CEIL, 2.6),
    room("room202", [-15.4, -3.6, -10.8, 1.3], "reststop_carpet", CEIL, 2.7), room("bath202", [-15.4, -6.2, -10.8, -3.6], "reststop_lino", CEIL, 2.6))

walls = [
    wall("facade", [-20, 1.3], [9, 1.3], STUCCO, front(gap("breezeway", 1.9, 2.6, 2.5), window("w101", 5.7, 1.5, 1.2, .9), gap("d101", 7.7, .97, 2.12), gap("dlaundry", 13.4, .97, 2.12), window("wlaundry", 15.6, 2.8, 1.75, .75), gap("elevator", 20, 1.2, 2.2), gap("doffice", 23.4, .97, 2.12), window("woffice", 26.2, 2.4, 1.35, .9))),
    wall("breezeway_east", [-16.2, -6.2], [-16.2, 1.3], STUCCO), wall("room101_east", [-11.4, -6.2], [-11.4, 1.3], "#c4beaa r0.85"),
    wall("bath101_wall", [-16.2, -3.6], [-11.4, -3.6], "#c4beaa r0.85", [door("bath101", 4.0, .8, 2.05)]),
    wall("laundry_west", [-7.4, -5], [-7.4, 1.3], WHITE), wall("laundry_north", [-7.4, -5], [-2.2, -5], WHITE), wall("shaft_west", [-2.2, -5], [-2.2, 1.3], WHITE), wall("shaft_north", [-2.2, -2.2], [2.2, -2.2], WHITE),
    wall("shaft_east", [2.2, -5], [2.2, 1.3], "hotel_odd_paneling"), wall("office_north", [2.2, -5], [9, -5], "hotel_odd_paneling"),
    wall("store_west", [9, -6.2], [9, 3.0], WHITE), wall("store_front", [9, 3.0], [20, 3.0], STUCCO, front(window("wstore1", 1.15, 1.6, 2.35, .3), gap("dstore", 2.6, 1.0, 2.12), window("wstore2", 5.0, 3.4, 2.35, .3), window("wstore3", 8.8, 3.6, 2.35, .3))),
    wall("store_east", [20, -6.2], [20, 3.0], WHITE), wall("back", [-20, -6.2], [20, -6.2], STUCCO, front(gap("back_gap", 1.9, 2.6, 2.5))),
    wall("west", [-20, -15], [-20, -6.2], NIGHT), wall("west_mid", [-20, -6.2], [-20, 1.3], STUCCO), wall("west_lot", [-20, 1.3], [-20, 15], NIGHT, height=4.0), wall("south", [-20, 15], [20, 15], NIGHT, height=4.0), wall("east_lot", [20, 3.0], [20, 15], NIGHT, height=4.0),
    wall("field_north", [-20, -15], [8, -15], NIGHT), wall("pool_east", [8, -15], [8, -6.2], NIGHT),
] + on(1,
    wall("facade_up", [-20, 1.3], [9, 1.3], STUCCO, front(window("w201", 1.7, 1.5, 1.2, .9), gap("d201", 3.7, .97, 2.12), gap("d202", 5.5, .97, 2.12), window("w202", 7.5, 1.5, 1.2, .9), gap("elevator_up", 20, 1.2, 2.2))),
    wall("room201_west", [-20, -6.2], [-20, 1.3], "#c4beaa r0.85"), wall("between", [-15.4, -6.2], [-15.4, 1.3], "#c4beaa r0.85", [door("between", 5.85, .85, 2.05)]), wall("room202_east", [-10.8, -6.2], [-10.8, 1.3], "#c4beaa r0.85"), wall("rooms_north", [-20, -6.2], [-10.8, -6.2], "#c4beaa r0.85"),
    wall("bath201_wall", [-20, -3.6], [-15.4, -3.6], "#c4beaa r0.85", [door("bath201", 3.9, .8, 2.05)]), wall("bath202_wall", [-15.4, -3.6], [-10.8, -3.6], "#c4beaa r0.85", [door("bath202", .9, .8, 2.05)]),
    wall("shaft_west_up", [-2.2, -2.2], [-2.2, 1.3], STUCCO), wall("shaft_east_up", [2.2, -2.2], [2.2, 1.3], STUCCO), wall("shaft_north_up", [-2.2, -2.2], [2.2, -2.2], STUCCO),
    wall("roof_west", [9, -6.2], [9, 1.3], STUCCO), wall("roof_north", [9, -6.2], [20, -6.2], NIGHT), wall("east_up", [20, -6.2], [20, 15], NIGHT), wall("west_up", [-20, 1.3], [-20, 15], NIGHT), wall("south_up", [-20, 15], [20, 15], NIGHT))

wells = [well("night", [-20, 3.0, 20, 15], 0, 1, STUCCO)]
flight = [stairs("outside", -12.4, 3.7, 90, 1.3, 4.0, 6.2, "reststop_concrete", rail=AQUA)]
tops = [landing("stair_top", [-20, 3.0, -18.6, 4.4], 4.0, "reststop_concrete")]
rails = on(1, rail("balcony", [-18.6, 3.04], [20, 3.04], AQUA), rail("stair_top_south", [-20, 4.36], [-18.6, 4.36], AQUA))

placed = [
    P("night", "reststop_night", 0, 0), P("distance", "reststop_distance", 0, 0),
    P("canopy", "reststop_canopy", 1, 6.3), P("pump1", "reststop_pump", -1.4, 6.3, y=.15, number=1), P("pump2", "reststop_pump", 1.0, 6.3, y=.15, number=2), P("pump3", "reststop_pump", 3.4, 6.3, y=.15, number=3),
    P("car", "reststop_car", 3.2, 8.6, 90), P("sign_motel", "reststop_neon", -8, 8.9, 120), P("sodium", "reststop_lamp_post", -14.5, 7.35),
    P("picnic", "reststop_picnic_table", -17.0, 7.7, 8), P("booth", "reststop_booth", 17.4, 6.0, -90), P("payphone", "reststop_payphone", 17.80, 6.0, -90, y=.0), P("directory", "reststop_paper", 17.67, 6.28, -90, y=.975, text="reststop/directory"), P("mailbox", "reststop_mailbox", 15.6, 4.1),
    P("rail_far", "reststop_guardrail", -19, 14.68, 180, rep=(20, 1, 2, 0)), P("rail_west", "reststop_guardrail", -19, 9.45, 0, rep=(4, 1, 2, 0)), P("rail_east", "reststop_guardrail", 13, 9.45, 0, rep=(4, 1, 2, 0)),
    P("stripe", "reststop_stripe", -11.0, 6.0, rep=(4, 1, 2.6, 0)), P("wheel_stop", "reststop_wheel_stop", -9.7, 4.5, rep=(3, 1, 2.6, 0)), *[P(f"post{i + 1}", "reststop_post", x, 2.9) for i, x in enumerate((-11.4, -7.8, -2.3, 2.3, 8.8))],
    P("planter", "reststop_planter", 7.8, 2.6), P("planter_laundry", "reststop_planter", -8.2, 1.65),
    sign("road_exit", 8.0, 14.78, 180, text="EXIT 72\nFOOD  GAS  LODGING", board=[3.0, 1.15], letters=.26, posts=1.35, paint="#0a4a38 r0.45 g0.3", bright=1.1),
    sign("road_miles", -5.6, 14.78, 180, text="TERN CITY  22\nSILL  29\nPRUITT  37", board=[2.7, 1.35], letters=.24, posts=1.35, paint="#0a4a38 r0.45 g0.3", bright=1.1),
    sign("road_limit", 1.6, 14.8, 180, text="SPEED\nLIMIT\n55", board=[.62, .8], letters=.15, posts=1.5, paint="#cfd6d4 r0.5", ink="#101414", bright=1.0),
    sign("road_ahead", -10.9, 9.75, 90, text="LAST GAS\nFOR\n20 MILES", board=[1.3, .9], letters=.17, posts=1.0, paint="#0a4a38 r0.45 g0.3", bright=1.1),
    sign("price", 9.6, 8.6, 60, text="REGULAR\n72.9", board=[1.3, .95], letters=.27, posts=2.1, paint="#d8e0dc r0.4 g0.55", ink="#c8421c", bright=1.0, font="round", two_sided=True),
    sign("store_sign", 14.6, 3.13, 0, y=3.0, text="LATE STOP", board=[3.6, .6], letters=.4, paint="#0f7a78 r0.4 g0.35", ink="#f4fff8", bright=1.6, font="round"),
    sign("store_open", 12.45, 2.86, 0, y=2.2, text="OPEN", board=[.62, .24], letters=.15, paint="#120806 r0.4", ink="#ff6a28", bright=2.2, border=False), sign("store_hours", 11.6, 3.115, 0, y=2.25, text="OPEN 24 HOURS", board=[1.5, .16], letters=.085, paint="#0f7a78 r0.4", border=False),
    sign("office_sign", 3.4, 1.42, 0, y=2.35, text="OFFICE", board=[.9, .26], letters=.16, paint="#120806 r0.4", ink="#ff9a50", bright=1.8, border=False), sign("laundry_sign", -5.4, 1.42, 0, y=2.65, text="LAUNDRY", board=[1.5, .3], letters=.19, paint="#0f5a58 r0.4", ink="#d8fff8", bright=1.6, border=False),
    sign("ice_sign", -18.1, 1.42, 0, y=2.65, text="ICE", board=[.8, .3], letters=.2, paint="#0f5a58 r0.4", ink="#d8fff8", bright=1.6, border=False),
    # Doors
    P("door101", "reststop_room_door", -12.3, 1.3, room="101"), P("door_laundry", "reststop_glass_door", -6.6, 1.3, glass=True), P("door_office", "reststop_glass_door", 3.4, 1.3, glass=True), P("door_store", "reststop_glass_door", 11.6, 3.0, glass=True, width=1.0), P("front103", "reststop_false_front", -9.5, 1.415, room="103"),
    P("mat101", "reststop_doormat", -12.3, 1.85), P("walk_lamp", "reststop_wall_lamp", -11.55, 1.43, y=2.0), P("walk_lamp_office", "reststop_wall_lamp", 2.55, 1.43, y=2.0), P("walk_lamp_east", "reststop_wall_lamp", 8.4, 1.43, y=2.0),
    # Breezeway
    P("ice_machine", "reststop_ice", -16.72, -.7, -90), P("vending", "reststop_vending", -16.72, -2.2, -90),
    # Laundry
    *[P(f"washer{i + 1}", "reststop_washer", -6.85 + i * .72, -4.55, number=i + 1, running=i == 1) for i in range(3)], *[P(f"dryer{i + 4}", "reststop_dryer", -4.35 + i * .72, -4.55, number=i + 4, dries=True, full=i == 1) for i in range(3)],
    P("folding", "reststop_folding_table", -4.3, -1.9), P("laundry_bench", "reststop_bench", -7.02, -1.2, 90), P("laundry_magazine", "magazine_idle_hour", -7.02, -.55, 80, y=.46), P("laundry_note", "reststop_paper", -5.95, -4.875, y=1.45, text="reststop/notice", standing=True, fixed=True),
    P("laundry_band", "reststop_band", -6.85, -4.885, y=2.0, rep=(5, 1, 1.02, 0)), P("laundry_band_east", "reststop_band", -2.315, -4.4, -90, y=2.0, rep=(1, 6, 0, 1.0)),
    sign("laundry_rules", -2.33, -1.8, -90, y=1.2, text="NOT RESPONSIBLE\nFOR ITEMS LEFT\nIN MACHINES", board=[1.3, .62], letters=.105, paint="#e4e8e2 r0.6", ink="#0f5a58", bright=1.0),
    # Office
    P("desk", "reststop_desk", 5.6, -1.9), P("register", "reststop_register", 5.3, -1.86, y=1.05), P("desk_lamp", "reststop_lamp", 6.75, -2.0, y=1.05), P("rates", "reststop_paper", 4.5, -1.78, 6, y=1.056, text="reststop/rates"),
    P("keys", "reststop_key_board", 5.6, -4.885, y=1.45), P("sign_switches", "reststop_switches", 6.6, -4.88, y=1.4), P("pigeonholes", "reststop_pigeonholes", 4.5, -4.89, y=1.15), P("mail201", "reststop_mail_slot", 4.4, -4.8, y=1.335), P("office_sofa", "reststop_sofa", 8.4, -.2, -90), P("office_plant", "reststop_plant", 8.5, .85), P("office_picture", "reststop_picture", 8.88, -.2, -90, y=1.3),
    # Store
    P("band_north", "reststop_band", 9.6, -6.085, y=2.65, rep=(11, 1, 1, 0)), P("band_east", "reststop_band", 19.885, -5.6, -90, y=2.65, rep=(1, 9, 0, 1)), P("band_west", "reststop_band", 9.115, -5.6, 90, y=2.65, rep=(1, 9, 0, 1)),
    sign("cold", 16.6, -6.05, 0, y=2.6, text="COLD DRINKS", board=[1.9, .34], letters=.2, paint="#0f7a78 r0.5", ink="#f4fff8", bright=1.0, font="round"), sign("hot", 19.86, -2.5, -90, y=2.0, text="HOT FOOD", board=[1.7, .34], letters=.2, paint="#c8561c r0.5", ink="#fff6e4", bright=1.0, font="round"),
    sign("cards", 19.86, 1.1, -90, y=2.0, text="POSTCARDS", board=[1.7, .26], letters=.12, paint="#0f7a78 r0.5", ink="#f4fff8", bright=1.0, font="round"), sign("restrooms", 13.0, -6.06, 0, y=1.55, text="RESTROOMS\nIN MOTEL", board=[.8, .36], letters=.1, paint="#d8e0dc r0.5", ink="#0f5a58", bright=1.0, border=False),
    P("counter", "reststop_counter", 11.1, -2.4, 90), P("till", "reststop_till", 11.1, -2.3, 90, y=.97), P("counter_bell", "reststop_bell", 11.25, -1.55, 90, y=.97), P("quarters", "reststop_dish", 11.25, -1.25, 90, y=.97), P("cctv", "reststop_cctv", 11.05, -3.25, 70, y=.97), P("counter_note", "reststop_paper", 11.28, -2.75, 90, y=.976, text="reststop/counter"),
    P("staff_door", "reststop_staff_door", 10.3, -6.07), P("cooler", "reststop_cooler", 16.6, -5.72), P("shelf_a", "reststop_shelf", 15.3, -.6, kinds="chips,nuts,pie,gum"), P("shelf_b", "reststop_shelf", 15.3, -2.9, kinds="pie,chips,gum,nuts"),
    P("coffee_counter", "reststop_coffee_counter", 19.55, -2.5, -90), P("coffee", "reststop_coffee", 19.6, -3.1, -90, y=.92), P("roller", "reststop_roller", 19.6, -1.9, -90, y=.92), P("ledge", "reststop_writing_ledge", 19.72, .55, -90), P("postcards", "reststop_postcards", 19.6, 1.7, -90),
    P("road_map", "reststop_paper", 9.115, 1.6, 90, y=1.5, text="reststop/map", standing=True, fixed=True), P("found_note", "reststop_paper", 9.115, .9, 90, y=1.45, text="reststop/lost_dog", standing=True, fixed=True),
    # Room 101
    P("bed101", "reststop_bed", -14.75, -2.42, room="101"), P("stand101", "reststop_nightstand", -13.65, -3.27), P("lamp101", "reststop_lamp", -13.52, -3.3, y=.535), P("dresser101", "reststop_dresser", -11.75, -1.4, -90), P("tv101", "reststop_tv", -11.75, -1.58, -90, y=.62), P("bucket101", "reststop_bucket", -11.72, -.98, y=.63), P("chair101", "reststop_chair", -15.7, .35, 120), P("drapes101", "reststop_drapes", -14.3, 1.13, 180, y=1.52), P("air101", "reststop_air", -14.3, 1.05, 180, on=False), P("picture101", "reststop_picture", -14.75, -3.47, y=1.35),
    P("shower101", "reststop_shower", -15.25, -5.7), P("toilet101", "food_toilet", -13.6, -5.75), P("basin101", "food_basin", -12.3, -5.83), P("mirror101", "reststop_mirror", -12.3, -6.07, y=1.15),
    # The back
    P("pool", "reststop_pool", 0, -11), P("lounger", "reststop_lounger", -2.6, -8.0, 180, rep=(3, 1, 1.6, 0)), P("pool_rules", "reststop_paper", 3.0, -6.32, 180, y=1.5, text="reststop/rules", standing=True, fixed=True), P("pool_chair", "reststop_lawn_chair", 6.2, -12.6, -60),
    P("telescope", "reststop_telescope", -14, -10.6), P("vista", "reststop_vista", -14, -14.55), P("vista_frame", "reststop_vista_frame", -14, -14.55), P("vista_plaque", "reststop_paper", -13.2, -14.5, y=.8, text="reststop/vista", standing=True, fixed=True), P("fence_west", "reststop_fence", -19, -14.6, rep=(2, 1, 2, 0)), P("fence_east", "reststop_fence", -11.4, -14.6, rep=(2, 1, 2, 0)), P("deck_fence", "reststop_fence", -8, -14, 90, rep=(1, 2, 0, 2)), P("bollard", "reststop_bollard", -15.6, -9.6, rep=(2, 1, 3.4, 0)), P("back_lamp", "reststop_wall_lamp", -15.6, -6.33, 180, y=2.1), P("pool_lamp", "reststop_wall_lamp", 0, -6.33, 180, y=2.3),
] + on(1,
    P("door201", "reststop_room_door", -16.3, 1.3, room="201"), P("door202", "reststop_room_door", -14.5, 1.3, room="202"), *[P("front" + n, "reststop_false_front", x, 1.415, room=n) for n, x in (("203", -8.4), ("204", -4.4), ("205", 4.4), ("206", 7.2))],
    P("mat201", "reststop_doormat", -16.3, 1.85), P("mat202", "reststop_doormat", -14.5, 1.85), P("up_lamp", "reststop_wall_lamp", -15.4, 1.43, y=2.0), P("up_lamp_mid", "reststop_wall_lamp", -6.3, 1.43, y=2.0), P("up_lamp_east", "reststop_wall_lamp", 2.6, 1.43, y=2.0),
    P("bed201", "reststop_bed", -18.5, -2.42, room="201"), P("stand201", "reststop_nightstand", -17.35, -3.27), P("lamp201", "reststop_lamp", -17.22, -3.3, y=.535), P("dresser201", "reststop_dresser", -15.75, -1.6, -90), P("tv201", "reststop_tv", -15.75, -1.78, -90, y=.62), P("bucket201", "reststop_bucket", -15.72, -1.15, y=.63), P("chair201", "reststop_chair", -19.4, .3, 60), P("drapes201", "reststop_drapes", -18.3, 1.13, 180, y=1.52), P("air201", "reststop_air", -18.3, 1.05, 180), P("picture201", "reststop_picture", -18.5, -3.47, y=1.35),
    P("shower201", "reststop_shower", -19.0, -5.7), P("toilet201", "food_toilet", -17.4, -5.75), P("basin201", "food_basin", -16.2, -5.83), P("mirror201", "reststop_mirror", -16.2, -6.07, y=1.15),
    P("bed202", "reststop_bed_slept", -12.35, -2.42, room="202", slept_in=True), P("stand202", "reststop_nightstand", -13.5, -3.27), P("lamp202", "reststop_lamp", -13.37, -3.3, y=.535, on=False), P("dresser202", "reststop_dresser", -15.05, -1.6, 90), P("tv202", "reststop_tv", -15.05, -1.78, 90, y=.62, on=True), P("bucket202", "reststop_bucket", -15.08, -1.15, y=.63), P("chair202", "reststop_chair", -11.4, .3, -120), P("drapes202", "reststop_drapes", -12.5, 1.13, 180, y=1.52, drawn=True), P("air202", "reststop_air", -12.5, 1.05, 180), P("picture202", "reststop_picture", -12.35, -3.47, y=1.35),
    P("shower202", "reststop_shower", -11.75, -5.7), P("toilet202", "food_toilet", -13.4, -5.75), P("basin202", "food_basin", -14.6, -5.83), P("mirror202", "reststop_mirror", -14.6, -6.07, y=1.15),
    P("parapet_east", "reststop_parapet", 19.88, 2.0, -90, rep=(1, 5, 0, -2.0)), P("parapet_north", "reststop_parapet", 10.0, -6.08, rep=(5, 1, 2.0, 0)),
    P("lawn_chair1", "reststop_lawn_chair", 12.6, 1.9, 10), P("lawn_chair2", "reststop_lawn_chair", 13.6, 1.9, -8), P("roof_lights", "reststop_string_lights", 14.0, .3), P("roof_vent", "reststop_vent", 17.6, -4.0), P("roof_vent2", "reststop_vent", 11.2, -4.6), P("antenna", "reststop_antenna", 15.4, -5.2, 25), P("roof_picnic", "reststop_side_table", 13.1, 1.5, scale=.7))

COLD, FLUO, WARM, SODIUM = "#e8f4ff", "#dff2ee", "#ffc98a", "#ff9a3c"
lights = [
    Lt("canopy_west", -1.8, 6.3, 4.15, e=2.6, r=11, c=COLD, panel=False, spot=68, pitch=-90), Lt("canopy_east", 3.8, 6.3, 4.15, e=2.6, r=11, c=COLD, panel=False, spot=68, pitch=-90),
    Lt("sodium", -14.5, 8.3, 4.8, e=3.2, r=9, c=SODIUM, panel=False, spot=58, pitch=-90),
    Lt("store", 11.8, -3.6, 3.17, (.3, 2.2), .8, 6.5, FLUO, rep=(3, 2, 3.2, 3.8)),
    Lt("laundry", -4.8, -2.4, 2.97, (2.4, .3), .95, 6, FLUO),
    Lt("office", 5.6, -.6, 2.5, e=.7, r=6, c=WARM, panel=False),
    Lt("walk_west", -11.55, 1.9, 2.1, e=.5, r=4, c=WARM, panel=False), Lt("walk_office", 2.55, 1.9, 2.1, e=.5, r=4, c=WARM, panel=False), Lt("walk_east", 8.4, 1.9, 2.1, e=.4, r=3.5, c=WARM, panel=False),
    Lt("breezeway", -18.1, -1.6, 3.72, (.3, 1.2), .8, 6, FLUO), Lt("bath101", -13.4, -4.9, 2.57, (.9, .3), .8, 4, FLUO),
    Lt("back", -15.6, -6.8, 2.2, e=.6, r=5, c=WARM, panel=False), Lt("pool_wall", 0, -6.9, 2.4, e=.5, r=5, c=WARM, panel=False),
    Lt("field", -13.6, -10.4, 1.7, e=.7, r=6.5, c=WARM, panel=False),
    Lt("booth_ground", 16.3, 6.0, 2.6, e=.8, r=4.5, c=COLD, panel=False),
] + on(1,
    Lt("up_west", -15.4, 1.9, 2.1, e=.6, r=4.5, c=WARM, panel=False), Lt("up_mid", -6.3, 1.9, 2.1, e=.5, r=4.5, c=WARM, panel=False), Lt("up_east", 2.6, 1.9, 2.1, e=.5, r=4.5, c=WARM, panel=False),
    Lt("roof_west", 12.5, .3, 1.8, e=.7, r=5, c=WARM, panel=False), Lt("roof_east", 15.5, .3, 1.8, e=.7, r=5, c=WARM, panel=False),
    Lt("bath201", -17.6, -4.9, 2.57, (.9, .3), .8, 4, FLUO), Lt("bath202", -13.2, -4.9, 2.57, (.9, .3), .8, 4, FLUO))

wprops("reststop", props)
placed.append({"id": "liminal_balloon", "kind": "liminal_balloon", "at": [0, 0], "set": {"spots": [[18.8, -5.2, 0], [-2.8, 0.7, 0], [8.5, -4.4, 0], [-19.4, -5.4, 0], [-19.5, -3.1, 1]]}})
wfloor("reststop", 3.75, rooms, walls, placed, lights, wells=wells, stairs=flight, landings=tops, rails=rails)
stop(72, "Exit 72", "reststop")
stop(73, "Halfway Motel", "reststop", 1)
views([
    {"name": "reststop_arrival", "level": 72, "at": [0, 1.67, 2.6], "yaw": 180, "pitch": 2},
    {"name": "reststop_pumps", "level": 72, "at": [-5.2, 1.67, 10.8], "yaw": -48, "pitch": 2},
    {"name": "reststop_motel", "level": 72, "at": [-2.6, 1.67, 11.6], "yaw": 48, "pitch": 7},
    {"name": "reststop_store", "level": 72, "at": [12.0, 1.67, 1.9], "yaw": -38, "pitch": -7},
    {"name": "reststop_pool", "level": 72, "at": [-6.8, 1.67, -8.2], "yaw": -62, "pitch": -12},
    {"name": "reststop_balcony", "level": 73, "at": [-11.8, 1.67, 2.4], "yaw": 220, "pitch": -14},
], "reststop_")
