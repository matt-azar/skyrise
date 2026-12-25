"""The painted glass, the light it throws, Ines Sorrel's workshop in the glass loft and the glass museum in the
south gallery. See cathedral.py and docs/cathedral.md.

The windows themselves are placed by the shell and painted by tools/cathedral/glass_windows.py. Things here that
show a picture take it from art/pictures/cathedral_glass, and the smaller ones are from glass_workshop.py.
"""
from cathedral_kit import *

SHOP = "shop/"
CASE, BOARD = "#3d2a1d r0.55", "#7a5b3a r0.75"
CUSHION = "#2f4f96 r0.95" # Lighter than the kit's cobalt, which is black beside a bright window
EAST_FACE, SOUTH_FACE = 19.85, 14.85


def lean_box(w, h, d, x, y, z, mat, tilt, **k): return b(w, h, d, x, y, z, mat, turn=[tilt, 0, 0], **k)
def legs(w, d, h, mat=CASE, t=.06): return [s(t, h, t, sx * (w / 2 - t / 2), 0, sz * (d / 2 - t / 2), mat, r=.008) for sx in (-1, 1) for sz in (-1, 1)]
def framed(w, h, y, z, mat=CASE, t=.05, d=.05): # A frame whose hole is w by h, its middle at y.
    return [b(w + 2 * t, t, d, 0, y + e, z, mat, r=.01) for e in (h / 2, -h / 2 - t)] + [b(t, h, d, sx * (w + t) / 2, y - h / 2, z, mat, r=.01) for sx in (-1, 1)]
def cabinet(w, low, high, d=.2): # A shallow oak case against a wall, open where its picture is.
    return [s(w, high - low, d, 0, low, d / 2 - .1, CASE, r=.012), b(w + .08, .05, d + .06, 0, high, d / 2 - .1, CASE, r=.015), b(w + .06, .04, d + .04, 0, low - .02, d / 2 - .1, CASE, r=.012),
            *[s(.08, low, d - .04, sx * (w / 2 - .08), 0, d / 2 - .1, CASE, r=.01) for sx in (-1, 1)]]
def roll(x, z, h, tilt, r=.035, mat=PAPER): return lathe([[r * .55, .0], [r, 0], [r, h], [r * .55, h]], x, .04, z, mat, 10, turn=tilt)


PROPS = {
    "cathedral_glass_light": prop([], script="cathedral/glass_light"),
    # The workshop
    "cathedral_glass_table": prop([
        *legs(1.62, .92, .74, CASE, .08), b(1.5, .07, .05, 0, .16, -.4, CASE, r=.01), b(1.5, .07, .05, 0, .16, .4, CASE, r=.01), s(1.66, .05, .96, 0, .72, 0, CASE, r=.012),
        s(1.54, 1.06, .1, 0, .633, -.047, "#8d949c r0.5 m0.5", turn=[-38, 0, 0]), hit(1.5, .7, .3, 0, .77, -.1),
        b(1.54, .035, .06, 0, .70, .45, CASE, r=.01), *[b(.05, .8, .05, x, .74, -.36, CASE, r=.008) for x in (-.7, .7)],
        cyl(.03, .2, .72, .77, .42, BRASS), sph(.045, .045, .045, .72, .96, .42, BRASS),
    ], script="cathedral/glass_table"),
    "cathedral_glass_rack": prop([
        s(3.72, .05, .34, 0, .80, 0, CASE, r=.01), s(3.72, .05, .34, 0, .22, 0, CASE, r=.01), b(3.72, .035, .03, 0, .85, .06, CASE, r=.008), b(3.72, .035, .03, 0, .85, -.06, CASE, r=.008),
        *[s(.06, .84, .34, x, 0, 0, CASE, r=.01) for x in (-1.83, 0, 1.83)], b(3.72, .03, .03, 0, 1.4, -.08, CASE, r=.008), *[b(.035, .56, .035, x, .85, -.08, CASE, r=.008) for x in (-1.83, 1.83)],
        # Below: more sheets on edge, seen from the side, between wooden pegs.
        *[b(.012, .42 - .03 * (i % 4), .27, -1.72 + .118 * i, .27, 0, ("#1f3f94", "#7d1d2a", "#2c5c46", "#b07a28", "#8fa8b8", "#5a2c5c", "#d9d3c4")[i % 7] + " r0.12", turn=[0, 0, (i * 37 % 9) - 4]) for i in range(30) if abs(-1.72 + .118 * i) > .06],
    ], script="cathedral/glass_rack"),
    "cathedral_glass_bench": prop([
        *legs(2.2, .7, .82, CASE, .09), s(2.26, .06, .74, 0, .82, 0, BOARD, r=.012), b(.62, .008, .46, -.55, .88, .06, "#2f4a3c r0.95"), b(2.0, .04, .5, 0, .24, 0, CASE, r=.01),
        # Jars of tools, grozed scraps, a tin of whiting, solder.
        lathe([[0, 0], [.05, 0], [.055, .1], [.05, .13], [.045, .13], [.045, .02], [0, .02]], -1.0, .88, -.22, "#6d7a80 r0.3"), *[tube([[0, 0, 0], [.01 * i, .1, .01], [.022 * i, .2, .012]], .005, m, -1.0, .9, -.22) for i, m in ((-1, "#8a6a45 r0.6"), (0, "#33231a r0.6"), (1, "#5a3a22 r0.6"))],
        lathe([[0, 0], [.07, 0], [.075, .06], [.07, .07], [0, .062]], -.82, .88, -.24, "#c9c4b4 r0.9"), *[b(.03 + .01 * (i % 3), .004, .022 + .007 * (i % 2), -.25 + .045 * (i % 4), .8805 + .004 * (i // 4), -.12 - .04 * (i // 4), ("#1f3f94", "#7d1d2a", "#b07a28", "#2c5c46")[i % 4] + " r0.1", turn=[0, 40 * i, 0]) for i in range(12)],
        *[tube([[0, 0, 0], [.3, .004, .01], [.62, 0, .0]], .006, "#767d86 r0.35 m0.8", .1, .885 + .008 * i, -.2 - .016 * i) for i in range(5)],
        *[b(.42, .05, .3, -.6 + .5 * i, .28, 0, q, r=.01) for i, q in enumerate(("#5a4a36 r0.9", "#6e6252 r0.9", "#4a3a2c r0.9"))],
    ], script="cathedral/glass_bench"),
    "cathedral_glass_easel": prop([
        *[s(.07, 3.0, .07, x, 0, -.03, CASE, r=.01) for x in (-.5, .5)], s(1.1, .06, .2, 0, .68, .03, CASE, r=.012), b(1.1, .07, .07, 0, 2.86, -.03, CASE, r=.01), *[b(.07, .06, .7, x, 0, .02, CASE, r=.012) for x in (-.5, .5)],
        b(.94, .012, .1, 0, .74, .06, "#8d949c r0.4 m0.6"), *[b(.05, .004, .035, -.36 + .1 * i, .752, .065, ("#dfe6df", "#141c48", "#dfe6df", "#a9b8c4")[i % 4] + " r0.1", turn=[0, 50 * i, 0]) for i in range(8)], cyl(.05, .03, .4, .752, .07, "#c98f3a r0.4"),
        hit(.92, 2.1, .04, 0, .74, 0),
    ], script="cathedral/glass_easel"),
    "cathedral_glass_kiln": prop([
        s(.94, .78, .8, 0, 0, 0, "#7a4a3a r0.95", r=.02), *[b(.96, .008, .82, 0, .1 * i + .08, 0, "#57342a r1") for i in range(7)],
        # Brick walls round the hole that the door closes.
        s(.94, .46, .42, 0, .78, -.19, "#7a4a3a r0.95"), *[s(.18, .46, .38, sx * .38, .78, .21, "#7a4a3a r0.95") for sx in (-1, 1)], s(.94, .2, .8, 0, 1.2, 0, "#6d4034 r0.95", r=.02),
        s(1.02, .05, .88, 0, 1.4, 0, "#4a4644 r0.9", r=.01), lathe([[.42, 0], [.36, .16], [.16, .3], [.09, .34]], 0, 1.45, 0, "#5c3a30 r0.95", 16), lathe([[.085, 0], [.085, 7.4]], 0, 1.75, 0, "cathedral_iron", 12),
        *[lathe([[.095, 0], [.1, .02], [.095, .04]], 0, y, 0, "cathedral_iron", 12) for y in (3.2, 5.0, 6.8)], *[b(.96, .035, .02, 0, y, .405, "cathedral_iron") for y in (.5, 1.27)],
        *[b(.12, .05, .06, -.3 + .13 * i, 1.45, .35, "#e0d8c6 r1", r=.01) for i in range(3)],
    ], script="cathedral/glass_kiln"),
    "cathedral_glass_board": prop([ # Cartoons pinned up, one on each side of the aisle's end
        *[s(.07, 2.2, .07, x, 0, 0, CASE, r=.01) for x in (-.84, .84)], *[b(.07, .06, .6, x, 0, 0, CASE, r=.012) for x in (-.84, .84)], s(1.62, 1.5, .04, 0, .62, 0, BOARD), b(1.75, .06, .08, 0, 2.12, 0, CASE, r=.012), b(1.62, .05, .06, 0, .58, 0, CASE, r=.01),
        *[cyl(.014, .008, x + e, y, .026, "#a8843f r0.3 m0.9", turn=[90, 0, 0]) for x in (-.4, .4) for e in (-.33, .33) for y in (1.93,)],
    ], script="cathedral/glass_board"),
    "cathedral_glass_tub": prop([
        lathe([[0, 0], [.2, 0], [.23, .42], [.21, .42], [.185, .03], [0, .03]], 0, 0, 0, "#6e5236 r0.8", 18, solid=True), *[lathe([[.215, 0], [.222, .02], [.217, .035]], 0, y, 0, "cathedral_iron", 18) for y in (.08, .33)],
        roll(-.07, .02, .95, [6, 0, 5]), roll(.08, .05, .82, [-5, 0, -8]), roll(.01, -.08, 1.08, [-7, 0, 3], .03), roll(-.02, .1, .74, [8, 0, -3], .028, "#cdbf98 r0.9"), roll(.1, -.06, .9, [-6, 0, -10], .026),
    ]),
    "cathedral_glass_desk": prop([
        *legs(1.12, .56, .72, CASE, .055), s(1.16, .04, .6, 0, .72, 0, OAK_LOOSE, r=.01), b(1.06, .12, .5, 0, .6, 0, CASE, r=.01), *[sph(.028, .028, .02, x, .64, .265, BRASS) for x in (-.27, .27)],
        lathe([[0, 0], [.03, 0], [.034, .025], [.014, .045], [.016, .055], [0, .055]], .42, .76, -.14, "#1a1c22 r0.2"), tube([[0, 0, 0], [.02, .1, 0], [.06, .2, .01]], .003, "#e8e2d2 r0.7", .42, .8, -.14),
        lathe([[0, 0], [.036, 0], [.04, .08], [.036, .09], [.033, .09], [.032, .012], [0, .012]], -.44, .76, -.12, "#1f3f94 r0.2"), b(.2, .03, .14, -.42, .76, .12, "#1f3f94 r0.7", r=.006, turn=[0, 12, 0]), b(.19, .028, .13, -.42, .79, .12, "#7d1d2a r0.7", r=.006, turn=[0, -7, 0]),
        # Squares of sample glass on a string, for the color merchant.
        *[b(.05, .004, .05, .1 + .056 * i, .7605, .2, q + " r0.1") for i, q in enumerate(("#1f3f94", "#16306e", "#3c62b8", "#0f2456"))],
    ]),
    "cathedral_glass_chair": prop([
        *[s(.045, .44, .045, x, 0, z, CASE, r=.008) for x in (-.19, .19) for z in (-.18, .18)], b(.46, .035, .44, 0, .43, 0, CASE, r=.012, solid=True), *[b(.045, .52, .04, x, .46, -.19, CASE, r=.01, turn=[-6, 0, 0]) for x in (-.19, .19)],
        *[b(.36, .07, .02, 0, y, -.2 - .1 * (y - .46), CASE, r=.008, turn=[-6, 0, 0]) for y in (.64, .84)], b(.4, .035, .38, 0, .462, .01, CUSHION, r=.015),
    ], seats=[{"at": [0, .5, .02], "yaw": 0, "size": [.5, .9, .5]}]),
    "cathedral_glass_stool": prop([
        *[tube([[x * 1.25, 0, z * 1.25], [x, .6, z]], .018, CASE) for x in (-.13, .13) for z in (-.13, .13)], lathe([[0, 0], [.17, 0], [.18, .02], [.17, .04], [0, .035]], 0, .59, 0, CASE, 18, solid=True), lathe([[.16, 0], [.17, .012], [.16, .024]], 0, .2, 0, CASE, 14), hit(.3, .6, .3, 0, 0, 0),
    ], seats=[{"at": [0, .63, 0], "yaw": 0, "size": [.4, .8, .4]}]),
    "cathedral_glass_hanging": prop([ # An old light hung up before the clear windows, to be looked at
        b(.86, .03, .03, 0, 0, 0, "cathedral_iron"), b(.86, .03, .03, 0, 2.05, 0, "cathedral_iron"), *[b(.03, 2.05, .03, x, .015, 0, "cathedral_iron") for x in (-.42, .42)],
        *[b(.006, 2.4, .006, x, 2.08, 0, "cathedral_iron") for x in (-.36, .36)],
    ], script="cathedral/glass_panel"),
    "cathedral_glass_round": prop([lathe([[.21, 0], [.225, .008], [.225, .016], [.21, .024]], 0, .22, -.012, "cathedral_iron", 28, turn=[90, 0, 0]), b(.005, 1.6, .005, 0, .44, 0, "cathedral_iron")], script="cathedral/glass_panel"),
    # The museum
    "cathedral_glass_settle": prop([ # A plain bench of oak and stone under a window
        s(1.3, .06, .42, 0, .42, 0, OAK_LOOSE, r=.015), *[s(.12, .42, .36, x, 0, 0, "cathedral_carved_loose", r=.02) for x in (-.48, .48)], b(.9, .06, .05, 0, .22, 0, OAK_LOOSE, r=.01),
        *[b(.5, .035, .36, x, .48, 0, CUSHION, r=.015) for x in (-.31, .31)],
    ], seats=[{"at": [x, .515, 0], "yaw": 0, "size": [.6, 1.0, .5]} for x in (-.31, .31)]),
    "cathedral_glass_daylight": prop([*cabinet(1.24, .62, 2.24, .2), *framed(.98, 1.16, 1.52, .115, "#2a1d14 r0.5")], script="cathedral/glass_daylight"),
    "cathedral_glass_roundel": prop([*cabinet(1.1, .74, 2.14, .2), lathe([[.45, 0], [.5, .012], [.5, .03], [.45, .04]], 0, 1.56, .1, "#8a6a30 r0.4 m0.7", 32, turn=[90, 0, 0])], script="cathedral/glass_roundel"),
    "cathedral_glass_stages": prop([*cabinet(1.72, .86, 1.84, .16), *framed(1.52, .47, 1.42, .075, "#2a1d14 r0.5"), *[b(.012, .47, .03, x, 1.185, .08, "#2a1d14 r0.5") for x in (-.38, 0, .38)]], script="cathedral/glass_panel"),
    "cathedral_glass_case": prop([*cabinet(1.24, .7, 2.1, .16), *framed(1.0, 1.0, 1.46, .075, "#2a1d14 r0.5")], script="cathedral/glass_panel"),
    "cathedral_glass_lens": prop([
        *legs(1.0, .6, .74, CASE, .06), s(1.06, .05, .66, 0, .72, 0, CASE, r=.012), s(1.02, .74, .09, 0, .681, -.047, CASE, turn=[-32, 0, 0]), hit(.96, .5, .25, 0, .77, -.1), *[b(.045, .6, .045, x, .77, -.24, CASE, r=.008) for x in (-.45, .45)],
    ], script="cathedral/glass_lens"),
    "cathedral_glass_stand": prop([lathe([[0, 0], [.16, 0], [.16, .02], [.03, .05], [.02, .1], [.02, 1.0], [0, 1.0]], 0, 0, 0, "cathedral_iron", 14, solid=True), b(.3, .015, .24, 0, .99, 0, CASE, r=.006, turn=[25, 0, 0])]),
}


def label(id, x, z, yaw, y, text): return paper(id, x, z, yaw, y, "cathedral_glass/" + text, GALLERIES, standing=True, fixed=True)


def place():
    nave = on(NAVE, P("glass_light", "cathedral_glass_light", 0, 0, 0))
    loft = on(GALLERIES,
        P("glass_kiln", "cathedral_glass_kiln", 19.35, -13.7, -90), P("glass_rack_a", "cathedral_glass_rack", 19.62, -10.4, -90), P("glass_tub", "cathedral_glass_tub", 19.45, -8.2, 20),
        P("glass_bench", "cathedral_glass_bench", 19.45, -6.6, -90), P("glass_board", "cathedral_glass_board", 18.95, -5.05, 0),
        P("glass_table", "cathedral_glass_table", 18.3, -3.0, -90), P("glass_stool_a", "cathedral_glass_stool", 18.55, -7.1, 90), P("glass_stool_b", "cathedral_glass_stool", 17.45, -4.35, 90),
        P("glass_easel", "cathedral_glass_easel", 19.5, -.98, -90), P("glass_rack_b", "cathedral_glass_rack", 19.62, 1.5, -90, first=9),
        P("glass_desk", "cathedral_glass_desk", 19.2, 4.28, 180), P("glass_chair", "cathedral_glass_chair", 19.15, 3.72, 0),
    )
    # Lights that Ines took down to mend, hung where she can see them.
    lights = lambda x, w: [x, .285, w, .705]
    for i, (z, high, picture, side) in enumerate(((-11.9, 3.3, "chapel_1", 0), (-9.4, 4.2, "aisle_8", 1), (-6.6, 3.0, "aisle_9", 1), (-4.0, 4.3, "chapel_5", 0), (-1.0, 3.7, "aisle_10", 1), (1.6, 3.1, "east_aisle", 0), (3.9, 4.2, "chapel_3", 1))):
        loft.append({**P(f"glass_hanging_{i}", "cathedral_glass_hanging", 19.55, z, -90, high, picture=picture, at=[0, 1.03, 0], width=.81, height=2.0, cell=[(.068, .517)[side], .292, .414, .664], glow=1.1, open=True), "storey": GALLERIES})
    for i, (z, high) in enumerate(((-13.2, 1.9), (-7.3, 1.75), (-5.9, 1.95), (4.45, 1.7))):
        loft.append({**P(f"glass_round_{i}", "cathedral_glass_round", 19.62, z, -90, high, picture=SHOP + "roundel" if i % 2 else ("rose", "rose", "north", "north")[i], at=[0, .22, 0], width=.42, height=.42, cell=[0, 0, 1, 1] if i % 2 else [.395, .395, .21, .21] if i == 0 else [.335, .115, .33, .202], glow=1.1, open=True, round=True), "storey": GALLERIES})
    y = .762
    loft += [paper("glass_letter_a", 19.12, 4.24, 176, y, "cathedral_glass/letter_cobalt", GALLERIES), paper("glass_letter_b", 18.86, 4.3, 190, y, "cathedral_glass/letter_ruby", GALLERIES), paper("glass_letter_c", 19.42, 4.36, 168, y + .001, "cathedral_glass/reply", GALLERIES),
             paper("glass_order", 19.72, -5.62, -90, 1.62, "cathedral_glass/how", GALLERIES, standing=True, fixed=True)]
    wall = SOUTH_FACE - .1
    museum = on(GALLERIES,
        *[P(f"glass_settle_{i}", "cathedral_glass_settle", x, 14.58, 180) for i, x in enumerate((-11.0, -7.6, -3.8, 0, 3.8, 7.6, 17.9))],
        P("glass_daylight", "cathedral_glass_daylight", -9.5, wall, 180), P("glass_lens", "cathedral_glass_lens", -5.7, 14.42, 180),
        P("glass_stages", "cathedral_glass_stages", -1.9, wall, 180, picture=SHOP + "stages", at=[0, 1.42, .085], width=1.52, height=.47),
        P("glass_roundel", "cathedral_glass_roundel", 1.9, wall, 180),
        P("glass_case", "cathedral_glass_case", 5.7, wall, 180, picture="aisle_3", at=[0, 1.46, .085], width=1.0, height=1.0, cell=[.09, .47, .4, .26], glow=.9),
    )
    museum += [label("glass_card_daylight", -9.62, 14.56, 180, .8, "daylight"), label("glass_card_stages", -1.9, wall - .068, 180, 1.02, "stages"), label("glass_card_roundel", 2.62, SOUTH_FACE - .012, 180, 1.4, "roundel"),
               label("glass_card_case", 5.7, wall - .068, 180, .82, "faces"), label("glass_card_lens", -4.98, SOUTH_FACE - .012, 180, 1.5, "fragments"), label("glass_card_yours", 1.02, SOUTH_FACE - .012, 180, 1.3, "yours"), label("glass_card_stair", 9.2, SOUTH_FACE - .012, 180, 1.55, "welcome")]
    lights = [glow("glass_loft_table", 17.6, -3.0, 1.9, .8, 4.5, "#ffe9c4", GALLERIES), glow("glass_loft_desk", 18.8, 3.4, 1.7, .5, 3.5, CANDLE, GALLERIES), glow("glass_loft_kiln", 18.2, -13.4, 1.6, .5, 3.5, "#ff9a5a", GALLERIES),
              *[glow(f"glass_museum_{i}", x, 13.9, 1.6, .45, 3.6, c, GALLERIES) for i, (x, c) in enumerate(((-9.5, "#ffd9a0"), (-5.7, "#fff0d0"), (-1.9, "#ffe9c4"), (1.9, "#ffc878"), (5.7, STAINED), (17.8, CANDLE)))]]
    return {"props": nave + loft + museum, "lights": lights}


def view(name, level, x, z, yaw, pitch, h=1.67, **k): return {"name": name, "level": level, "at": [x, h, z], "yaw": yaw, "pitch": pitch, **k}


VIEWS = [view("east", 76, 13.6, 8.15, 270, 24), view("rose", 77, -13.6, 8.15, 90, 38), {**view("desk_use", 77, 0, 0, 0, 0), "station": "Generated/Props/GlassTable/Table", "use": True, "call": ["show_example"]}, {**view("lens_use", 77, 0, 0, 0, 0), "station": "Generated/Props/GlassLens/Station", "use": True}, view("north", 76, 12.4, -5.0, 0, 34), view("aisle", 76, -9.4, 12.6, 236, 8), view("close", 76, -3.8, 13.9, 180, 18), view("light", 76, -13.0, 12.9, 281, -6),
    view("loft", 77, 16.6, 4.2, 338, 0), view("workshop", 77, 17.0, -9.0, 214, -6), view("table", 77, 17.0, -3.0, 270, -16), view("racks", 77, 17.7, -10.4, 270, -4), view("desk", 77, 17.9, 2.9, 222, -22),
    view("museum", 77, -11.9, 12.4, 262, 0), view("cases", 77, -3.8, 12.3, 222, 0), view("yours", 77, -.9, 12.2, 200, 4)]
