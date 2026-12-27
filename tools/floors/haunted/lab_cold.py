"""The cold room: fifteen drawers, a block of ice, a scale that weighs a little extra, and tags to write."""
import math

from floor_kit import *
from haunted.lab import BRASS, IRON, LAB, PAPER, SLATE, WOOD, dado, legs

ENAMEL, STEEL, ZINC = "#d4d6cc r0.3", "#8c918e r0.35 m0.8", "#9aa09e r0.45 m0.7"
WIDE, HIGH, LOW, FRONT = .82, .58, .22, .52 # As in drawers.gd.


def drawers():
    w, h = 5 * WIDE, 3 * HIGH
    p = [b(w + .14, .12, .96, 0, 0, 0, SLATE), b(w + .1, h, .02, 0, LOW, -.46, "#1a1c1c r0.9"), b(w + .16, .1, 1.04, 0, LOW + h, 0, ENAMEL, .012), b(w + .24, .04, 1.1, 0, LOW + h + .1, .01, ENAMEL, .012), b(w + .1, .1, .98, 0, .12, 0, ENAMEL)]
    p += [b(.05, h, .97, x, LOW, 0, ENAMEL, .006) for x in (-w / 2 - .025, w / 2 + .025)]
    p += [b(.045, h, .94, -w / 2 + i * WIDE, LOW, .0, "#a8aca2 r0.4") for i in range(1, 5)] + [b(w, .045, .94, 0, LOW + i * HIGH - .022, 0, "#a8aca2 r0.4") for i in range(4)]
    p += [b(w, h, .02, 0, LOW, .3, "#0c0e0e r1")] # Dark behind the open ones.
    p += [prism([[-.6, 0], [.6, 0], [.45, .14], [0, .2], [-.45, .14]], .04, 0, LOW + h + .14, .46, ENAMEL), b(.5, .06, .006, 0, LOW + h + .17, .482, BRASS, .002)]
    return p + [hit(w + .14, LOW + h + .14, 1.0, 0, 0, 0)]


def ice_table():
    """A zinc table with a rim and a drain."""
    p = legs(1.3, .7, .82, mat=IRON, r=.028) + [b(1.3, .03, .7, 0, .81, 0, ZINC, .008), hit(1.3, .86, .7, 0, 0, 0)]
    p += [b(1.3, .035, .02, 0, .835, z, ZINC, .006) for z in (-.34, .34)] + [b(.02, .035, .7, x, .835, 0, ZINC, .006) for x in (-.64, .64)]
    p += [b(1.1, .02, .5, 0, .25, 0, ZINC, .006), lathe([[0, 0], [.13, 0], [.16, .24], [.165, .25], [.15, .24], [.12, .02], [0, .02]], -.3, .27, 0, ZINC), tube([[-.3, .8, 0], [-.3, .66, 0]], .02, ZINC)]
    p += [tube([[.12 * math.cos(a) - .0, .1 + .1 * math.sin(a), 0] for a in [math.radians(t) for t in range(-60, 241, 30)]], .008, IRON, .42, .27, .1)]
    p += [b(.4, .012, .3, 0, .841, 0, "#b89a68 r1", .004)]
    return p


def ice_stack():
    ice, dust = "#b8dcec r0.05 a0.55", "#b89a68 r1"
    p = [b(1.1, .06, .62, 0, 0, 0, "haunted_boards"), b(1.0, .03, .54, 0, .06, 0, dust, .01)]
    for x, y, z, t in ((-.25, .09, 0, 2), (.25, .09, .01, -3), (0, .43, 0, 5)):
        p += [b(.46, .32, .5, x, y, z, ice, .055, turn=[0, t, 0])]
        # Sawdust in a thin uneven scatter, and the white flaws frozen inside.
        p += [sph(.05 + .02 * (i % 3), .008, .04, x - .14 + .07 * (i % 5) + .01 * i % .03, y + .317, z - .15 + .1 * (i // 5) + .013 * (i % 4), dust, sides=6) for i in range(20)]
        p += [tube([[x - .1 + .09 * i, y + .05, z + .23], [x - .06 + .08 * i, y + .15 + .03 * i, z + .254], [x - .09 + .09 * i, y + .26, z + .235]], .0025, "#e8f4f8 r0.2", sides=4) for i in range(3)]
    p += [sph(.05, .012, .06, -.5 + .2 * i, .09, .24 if i % 2 else -.23, ice, sides=8) for i in range(6)]
    return p + [hit(1.1, .75, .6, 0, 0, 0)]


def tag_desk():
    p = legs(.95, .54, .74, r=.03) + [b(.95, .03, .54, 0, .74, 0, WOOD, .008), b(.83, .11, .42, 0, .63, 0, WOOD, .006), hit(.95, .77, .54, 0, 0, 0)]
    p += [b(.95, .3, .02, 0, .77, -.255, WOOD, .006), b(.95, .02, .2, 0, 1.05, -.17, WOOD, .006), b(.95, .5, .015, 0, 1.07, -.262, WOOD, .006), b(.8, .035, .02, 0, 1.4, -.25, BRASS, .004)]
    p += [tube([[x, .0, 0], [x, -.01, .03], [x, .012, .04]], .004, BRASS, 0, 1.39, -.24, sides=6) for x in (-.3, -.15, 0, .15, .3)]
    p += [b(.18, .002, .09, 0, .775, .0, "#d8bc88 r0.9"), cyl(.012, .003, -.075, .775, 0, "#8a5a30 r0.8"), tube([[-.075, .778, 0], [-.12, .776, .03], [-.14, .776, -.02], [-.18, .776, .01]], .0012, "#c8b890 r0.9", sides=4)]
    p += [b(.16, .02 + .003 * i, .075, .33, .77, -.12, "#d8bc88 r0.9", turn=[0, 7 * i, 0]) for i in range(2)]
    p += [lathe([[0, 0], [.03, 0], [.034, .01], [.026, .04], [.012, .044], [.015, .055], [0, .05]], .24, .77, .1, "#1c2430 r0.1", sides=14), tube([[-.02, .78, .12], [.06, .787, .1], [.15, .795, .08]], .0035, "#3a2414 r0.5", sides=6)]
    p += [b(.3, .004, .2, -.3, .77, .06, PAPER, turn=[0, 8, 0])]
    return p


def scale():
    """A platform scale. The dial's post is behind the step."""
    p = [b(.52, .05, .62, 0, 0, .0, IRON, .012), s(.46, .035, .44, 0, .05, .08, "#4a4c4a r0.5 m0.6", .008), b(.4, .003, .38, 0, .085, .08, "#2a2220 r0.95")]
    p += [lathe([[0, 0], [.09, 0], [.1, .03], [.05, .07], [.042, .2], [.05, .6], [.035, 1.0], [.06, 1.06], [.06, 1.1], [0, 1.1]], 0, .05, -.22, IRON), hit(.16, 1.5, .12, 0, 0, -.24)]
    p += [cyl(.42, .08, 0, 1.32, -.21, BRASS, turn=[90, 0, 0]), cyl(.37, .084, 0, 1.318, -.208, "#eadfc0 r0.6", turn=[90, 0, 0])]
    p += [lathe([[0, 0], [.03, 0], [.05, .03], [.02, .05], [.026, .07], [0, .09]], 0, 1.57, -.21, BRASS, sides=14), b(.3, .06, .02, 0, 1.06, -.16, BRASS, .004)]
    return p


def drain():
    p = [cyl(.36, .006, 0, 0, 0, "#3a3e3c r0.5 m0.6"), cyl(.3, .003, 0, .005, 0, "#0a0c0c r1")]
    p += [b(.3 * math.cos(math.asin(min(1, abs(k) / 7.6))), .006, .014, 0, .006, k * .02, "#5a5e5a r0.45 m0.8") for k in range(-6, 7)]
    return p + [cyl(.012, .012, x, .006, z, BRASS) for x, z in ((.165, 0), (-.165, 0), (0, .165), (0, -.165))]


def sink():
    p = [b(.62, .2, .46, 0, .66, 0, ENAMEL, .03), b(.5, .012, .34, 0, .855, .01, "#a8b0ac r0.2", .006), b(.62, .34, .03, 0, .86, -.215, ENAMEL, .012), b(.54, .02, .38, 0, .852, .01, ENAMEL, .008), cyl(.05, .004, 0, .866, .02, STEEL), hit(.62, .9, .46, 0, 0, 0)]
    p += [tube([[0, .66, 0], [0, .4, 0], [0, .34, -.05], [0, .36, -.2]], .025, STEEL)] + [lathe([[0, 0], [.028, 0], [.02, .06], [.026, .4], [.02, .6], [.034, .66], [0, .66]], x, 0, .15, ENAMEL, sides=14) for x in (-.25, .25)]
    p += [b(.09, .03, .06, .22, .88, -.16, "#c8b8a0 r0.7", .012)]
    return p


def lamp():
    """An enamel shade on a chain. The origin is on the ceiling."""
    return [tube([[0, -.75, 0], [0, 0, 0]], .006, IRON, sides=6), lathe([[.0, .16], [.04, .15], [.05, .1], [.2, .02], [.21, 0], [.2, .006], [.05, .09], [0, .1]], 0, -.92, 0, "#3a5a4c r0.3", sides=24), sph(.08, .1, .08, 0, -.93, 0, "#fff0c8 g2.2", sides=14)]


def tongs():
    return [b(.5, .06, .02, 0, 0, .01, WOOD, .006), tube([[-.1, .02, .03], [-.13, -.12, .03], [.02, -.26, .035], [.12, -.4, .035], [.04, -.5, .035]], .008, IRON), tube([[.1, .02, .04], [.13, -.12, .04], [-.02, -.26, .045], [-.12, -.4, .045], [-.04, -.5, .045]], .008, IRON), cyl(.03, .02, 0, -.27, .04, IRON, turn=[90, 0, 0])]


X, Z = -16, -1.85
WALLS = [("x", -4.925 - Z, -19.85 - X, -12.075 - X, 1), ("x", 1.225 - Z, -19.85 - X, -16.73 - X, -1), ("x", 1.225 - Z, -15.27 - X, -12.075 - X, -1), ("z", -19.85 - X, -4.925 - Z, 1.225 - Z, 1), ("z", -12.075 - X, -4.925 - Z, 1.225 - Z, -1)]

PROPS = {
    "haunted_lab_cold_dado": prop(dado(WALLS, 2.1, "hotel_kitchen_tile", "#24443c r0.25"), merge=True),
    "haunted_lab_cold_drawers": prop(drawers(), script=LAB + "drawers", merge=True),
    "haunted_lab_cold_ice_table": prop(ice_table(), merge=True),
    "haunted_lab_cold_ice": prop([], script=LAB + "ice"),
    "haunted_lab_cold_ice_stack": prop(ice_stack(), merge=True),
    "haunted_lab_cold_tag_desk": prop(tag_desk(), merge=True),
    "haunted_lab_cold_tag": prop([], script=LAB + "engraving"),
    "haunted_lab_cold_scale": prop(scale(), script=LAB + "scale", merge=True),
    "haunted_lab_cold_drain": prop(drain(), script=LAB + "drain", merge=True),
    "haunted_lab_cold_sink": prop(sink(), script="tap", merge=True),
    "haunted_lab_cold_air": prop([], script=LAB + "breath"),
    "haunted_lab_cold_lamp": prop(lamp(), merge=True),
    "haunted_lab_cold_tongs": prop(tongs(), merge=True),
}
PLACED = [
    P("lab_cold_dado", "haunted_lab_cold_dado", X, Z),
    P("lab_cold_drawers", "haunted_lab_cold_drawers", -16, -4.38),
    P("lab_cold_ice_table", "haunted_lab_cold_ice_table", -12.55, -1.35, -90),
    P("lab_cold_ice", "haunted_lab_cold_ice", -12.55, -1.35, -90, y=.853),
    P("lab_cold_ice_stack", "haunted_lab_cold_ice_stack", -12.75, -4.45, 0),
    P("lab_cold_tongs", "haunted_lab_cold_tongs", -12.09, -2.6, -90, y=1.75),
    P("lab_cold_tag_desk", "haunted_lab_cold_tag_desk", -19.52, -1.7, 90),
    P("lab_cold_tag", "haunted_lab_cold_tag", -19.52, -1.7, 90, y=.77, tag=True),
    P("lab_cold_stool", "haunted_lab_stool", -18.7, -2.35),
    P("lab_cold_scale", "haunted_lab_cold_scale", -12.7, .45, -90),
    P("lab_cold_drain", "haunted_lab_cold_drain", -16, -.9),
    P("lab_cold_sink", "haunted_lab_cold_sink", -19.58, .35, 90, spout=[0, 1.12, -.02]),
    P("lab_cold_air", "haunted_lab_cold_air", -16, -1.85),
    P("lab_cold_lamp_1", "haunted_lab_cold_lamp", -17.4, -1.8, 0, y=2.99),
    P("lab_cold_lamp_2", "haunted_lab_cold_lamp", -14.6, -1.8, 0, y=2.99),
    P("lab_cold_rules", "document", -14.6, 1.208, 180, y=1.6, text="haunted_lab/cold_rules", standing=True, fixed=True),
    P("lab_cold_hidden", "haunted_lab_words", -17.6, 1.205, 180, y=1.7, text="Hoboken|June 4, 1901", height=.17, color="8affc8", face="hand", hidden=True),
    P("lab_cold_web", "haunted_lab_web", -19.84, .98, 90, y=2.98, size=.6, seed_number=9.0),
]
LIGHTS = [
    Lt("lab_cold_light_1", -17.4, -1.8, 1.95, e=.55, r=6, c="#d8e8d8", panel=False),
    Lt("lab_cold_light_2", -14.6, -1.8, 1.95, e=.55, r=6, c="#d8e8d8", panel=False),
]
VIEWS = [{"name": "haunted_lab_cold", "level": 65, "at": [-16.3, 1.67, .8], "yaw": -8, "pitch": -8}]
