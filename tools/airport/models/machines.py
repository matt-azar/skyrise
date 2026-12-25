"""Telephones, the drinking fountain, the vending machine, bins, ashtrays and the telescope.

  python tools/airport/models/machines.py [picture [angle]]
"""
from shared import *

BLACK = "#1c1d1f r0.35"
IVORY = "#efece2 r0.35"


# --- Telephones. The wall is at z = 0. See HANG in airport_phone.gd for where a handset hangs.

def handset(tone):
    """Its middle at the origin, the ear above, both cups toward the wall."""
    rows = []
    line = ((-.106, .010, .020, .013), (-.100, .008, .024, .017), (-.080, .010, .0255, .018), (-.060, .016, .020, .0135), (-.030, .024, .0165, .0110), (0, .026, .0160, .0105), (.030, .024, .0165, .0110), (.060, .016, .020, .0135), (.080, .010, .0255, .018), (.100, .008, .024, .017), (.106, .010, .020, .013))
    for y, z, w, d in line:
        rows.append([(math.copysign(abs(math.cos(a)) ** .75, math.cos(a)) * w, y, z + math.copysign(abs(math.sin(a)) ** .75, math.sin(a)) * d) for a in [math.tau * (k + .5) / 14 for k in range(14)]])
    out = [paint(grid(rows, "#ffffff", closed=True, crease=60), tone)]
    for row, way in ((rows[0], -1), (rows[-1], 1)):
        cap = kit.bpy.data.meshes.new("cap")
        cap.from_pydata([game(*p) for p in row], [], [tuple(range(14))])
        out.append(kit._add("cap", cap, tone))
        facing(out[-1], (0, way, 0))
    for y in (-.082, .082):
        out.append(lathe([(.0240, 0), (.0260, .003), (.0260, .010), (.0225, .0135), (.0150, .0115), (0, .0110)], tone, at=(0, y, .001), turn=(-90, 0, 0), sides=18))
        for i in range(7):
            a = math.tau * i / 6
            r = .0075 if i else 0
            out.append(lathe([(0, .0004), (.0016, 0)], "#0a0a0a r0.9", at=(math.cos(a) * r if i else 0, y + (math.sin(a) * r if i else 0), -.0105), turn=(-90, 0, 0), sides=6))
    out.append(lathe([(.006, 0), (.0055, .012), (.0035, .018), (0, .018)], tone, at=(0, -.104, .010), turn=(180, 0, 0), sides=10))
    return out


def courtesy():
    """A white wall telephone without a dial."""
    side = [(0, -.135), (.040, -.135), (.056, -.120), (.062, -.060), (.050, .010), (.050, .110), (.042, .132), (.030, .138), (0, .138)]
    out = [cut_out(side, .210, IVORY, turn=(0, -90, 0), r=.008)]
    # The bed the handset lies in, and its two rests.
    out.append(box((.064, .262, .008), (-.055, -.130, .046), "#e2ded2 r0.35", r=.003, steps=1))
    for end in (-1, 1):
        for x in (-.036, .036):
            out.append(box((.010, .026, .026), (-.055 + x, end * .066 - .013, .050), IVORY, r=.004, steps=2))
    out.append(box((.022, .012, .014), (-.055, .040, .050), "#cfcabb r0.35", r=.003, steps=1))
    out.append(box((.092, .054, .004), (.050, -.090, .0560), "#d2cdbd r0.5", r=.0015, steps=1, turn=(6, 0, 0)))
    for i in range(3):
        out.append(box((.060, .003, .001), (.050, -.050 - i * .012, .0608), "#8f8b7e r0.6", turn=(6, 0, 0)))
    out.append(box((.232, .300, .006), (0, -.150, .003), "#cfcabb r0.5", r=.002, steps=1))
    return out


def payphone():
    """Steel housing, handset on the left, keys, slot and return on the right."""
    steel = "airport_brushed"
    side = [(0, -.23), (.085, -.23), (.100, -.215), (.100, .245), (.088, .270), (0, .270)]
    out = [on(cut_out(side, .240, "#ffffff", turn=(0, -90, 0), r=.007), steel, "#a3a39f")]
    out.append(frame_of(.196, .170, .004, .004, (0, .205, .1015), "#77797a r0.4 m0.55", r=.001))
    out.append(box((.196, .170, .003), (0, .120, .1000), "#15171a r0.35"))
    # The bed of the handset.
    out.append(box((.066, .230, .006), (HANGX, -.115, .0995), "#15171a r0.35", r=.002, steps=1))
    for end in (-1, 1):
        for x in (-.034, .034):
            out.append(box((.010, .024, .034), (HANGX + x, end * .066 - .012, .100), ALUMINUM, r=.003, steps=1))
    out.append(box((.034, .012, .030), (HANGX, .046, .100), ALUMINUM, r=.003, steps=1))
    # Keys, in a plate of their own.
    out.append(box((.082, .106, .005), (.046, -.036, .0995), "#8d8e8c r0.4 m0.55", r=.0015, steps=1))
    for i in range(12):
        x, y = .022 + i % 3 * .024, .055 - i // 3 * .024
        cap = []
        for h, s in ((0, 1), (.005, .92), (.0072, .72)):
            cap.append([(x + a * .0088 * s, y + b_ * .0088 * s, .1045 + h) for a, b_ in ((1, 1), (-1, 1), (-1, -1), (1, -1))])
        key = grid(cap, "#c9ccca r0.25 m0.8", closed=True, crease=30)
        out.append(key)
        lid = kit.bpy.data.meshes.new("key")
        lid.from_pydata([game(*p) for p in cap[-1]], [], [(0, 1, 2, 3)])
        out.append(kit._add("key", lid, "#c9ccca r0.25 m0.8"))
        facing(out[-1], (0, 0, 1))
        out.append(box((.0045, .0016, .0004), (x, y - .0008, .1117), "#1c1c1c r0.5"))
    # The slot in its boss, the lever, the return and the lock.
    out.append(lathe([(.020, 0), (.020, .006), (.016, .010), (0, .010)], ALUMINUM, at=(.052, .215, .101), turn=(90, 0, 0), sides=18))
    out.append(box((.024, .0030, .002), (.052, .2135, .1105), "#060606 r0.9"))
    out.append(tube([(-.030, .215, .101), (-.030, .215, .114), (-.030, .198, .120)], .0045, "#b8b9b6 r0.25 m0.8", sides=8))
    out.append(frame_of(.066, .046, .008, .012, (.050, -.145, .104), ALUMINUM, r=.003))
    out.append(box((.066, .046, .004), (.050, -.168, .1000), "#0a0b0c r0.6"))
    out.append(box((.060, .036, .003), (.050, -.158, .1050), "#5d5e5c r0.4 m0.55", r=.001, steps=1, turn=(-14, 0, 0)))
    out.append(lathe([(.012, 0), (.012, .004), (.009, .006), (0, .006)], "#b8b9b6 r0.25 m0.8", at=(-.055, -.175, .1005), turn=(90, 0, 0), sides=14))
    out.append(box((.0025, .008, .001), (-.055, -.179, .1070), "#060606 r0.9"))
    out.append(lathe([(.012, 0), (.012, .004), (.007, .010), (.005, .020)], ALUMINUM, at=(-.050, -.120, .098), turn=(90, 0, 0), sides=12))
    for x in (-.108, .108):
        for y in (-.215, .255):
            out.append(bolt((x, y, .1000 if y < 0 else .0935), (90, 0, 0), .004))
    return out


HANGX = -.055


def hood():
    """The shell around a payphone: two padded wings, a roof with a lamp and a shelf."""
    steel = "airport_brushed"
    out = []
    wing = [(0, 0), (.30, 0), (.40, .10), (.42, .20), (.42, .68), (.39, .75), (.33, .77), (0, .77)]
    for side in (-1, 1):
        out.append(on(cut_out(wing, .030, "#ffffff", at=(side * .32, 0, 0), turn=(0, -90, 0), r=.006), steel, "#a3a39f"))
        pad = [(.030, .05), (.285, .05), (.370, .13), (.385, .21), (.385, .66), (.36, .70), (.030, .70)]
        out.append(cut_out(pad, .008, "#2c3a3e r0.8", at=(side * .3025, 0, 0), turn=(0, -90, 0), r=.002))
        for i in range(8): # Rows of holes in the lining.
            for k in range(4):
                out.append(box((.0006, .010, .010), (side * .2982, .16 + i * .064, .080 + k * .080), "#0d1112 r0.9", turn=(45, 0, 0)))
    out.append(on(box((.66, .030, .42), (0, .755, .21), "#ffffff", r=.010, steps=2), steel, "#a3a39f"))
    out.append(on(box((.61, .60, .006), (0, .14, .004), "#ffffff"), "airport_laminate", "#8d9a97"))
    shelf = cut_out([(-.305, 0), (.305, 0), (.305, .24), (.27, .275), (-.27, .275), (-.305, .24)], .032, TOPTONE, at=(0, 0, .29), turn=(-90, 0, 0), r=.008)
    out.append(shelf)
    out.append(box((.40, .040, .22), (0, .716, .20), "#e4e0d2 r0.5", r=.008, steps=1))
    out.append(on(box((.36, .004, .18), (0, .713, .20), "#ffffff"), "airport_tube", "#ffffff"))
    return out


TOPTONE = "#3b3f42 r0.35"


# --- The fountain

def basin(x, y, deep=.42):
    """A steel box with a dished top, a spout, a grille and a push bar. Its rim is at y."""
    steel = "airport_brushed"
    z = .22
    rows = []
    for w, d, r, h in ((.30, .26, .05, -.215), (.40, .36, .05, -.195), (.452, .410, .05, -.140), (.462, .420, .05, -.050), (.462, .420, .05, -.012), (.452, .410, .05, 0), (.430, .388, .05, .001), (.404, .345, .06, -.010), (.360, .300, .08, -.026), (.24, .19, .08, -.036), (.06, .05, .024, -.040)):
        rows.append([(x + px, y + h, z + pz + (.010 if h > -.05 and w < .42 else 0)) for px, pz in rounded(w, d, r, steps=4)])
    out = [on(grid(rows, "#ffffff", closed=True, crease=50), steel, "#a9aaa6")]
    out.append(lathe([(.026, 0), (.024, .003), (0, .003)], "#5d5e5c r0.4 m0.55", at=(x, y - .040, z + .010), sides=16))
    for i in range(6):
        a = math.tau * i / 6
        out.append(lathe([(0, .0036), (.003, .0034)], "#0a0a0a r0.9", at=(x + math.cos(a) * .013, y - .040, z + .010 + math.sin(a) * .013), sides=6))
    chrome = "#b8b9b6 r0.25 m0.8"
    out.append(lathe([(.024, -.012), (.022, .004), (.014, .012), (.012, .026), (.016, .032), (.014, .040), (.006, .042)], chrome, at=(x + .115, y - .010, .24), sides=16))
    out.append(tube([(x + .115, y + .022, .24), (x + .098, y + .036, .24)], .006, chrome, sides=8))
    out.append(tube([(x + .098, y + .036, .262), (x + .118, y + .048, .240), (x + .098, y + .036, .218)], .004, chrome, sides=6, smooth=3))
    out.append(box((.150, .034, .016), (x, y - .100, .424), "#3a3d3f r0.5", r=.005, steps=2))
    out.append(box((.120, .004, .004), (x, y - .085, .4325), "#8d8e8c r0.4 m0.55"))
    return out


def fountain():
    out = []
    steel = "airport_brushed"
    for x, y in ((-.27, .98), (.27, .82)):
        out += basin(x, y)
        shroud = cut_out(rounded(.34, .20, .03, steps=3), y - .20 - .03, "#ffffff", at=(x, .03 + (y - .23) / 2, .105), turn=(-90, 0, 0), r=.003)
        out.append(on(shroud, steel, "#979894"))
        out.append(box((.30, .03, .16), (x, 0, .10), "#1c1d1f r0.5"))
        for i in range(8):
            out.append(box((.18, .005, .004), (x, .12 + i * .016, .2050), "#1c1d1f r0.8"))
    out.append(on(box((1.12, 1.02, .018), (0, .48, .009), "#ffffff", r=.004, steps=1), steel, "#a3a39f"))
    for sx in (-.53, .53):
        for y in (.53, .99, 1.45):
            out.append(bolt((sx, y, .018), (90, 0, 0), .006))
    return out


# --- The vending machine, 1.0 wide, 2.01 tall and 0.64 deep, hollow behind its glass.

def vending():
    teal, dark = "#24434a r0.35", "#1b2f34 r0.35"
    out = []
    shell = "#24434a r0.35"
    out.append(cut_out(rounded(1.0, .62, .030, steps=3), .89, shell, at=(0, .06 + .445, 0), turn=(-90, 0, 0), r=.004))
    out.append(cut_out(rounded(1.0, .62, .030, steps=3), .33, shell, at=(0, 1.68 + .165, 0), turn=(-90, 0, 0), r=.010))
    for w, x in ((.052, -.474), (.222, .389)):
        out.append(box((w, .742, .62), (x, .945, 0), shell, r=.004, steps=1))
    out.append(box((.76, .742, .04), (-.09, .945, -.290), shell))
    out.append(box((.92, .06, .54), (0, 0, 0), "#101112 r0.5"))
    for x in (-.40, .40):
        for z in (-.22, .22):
            out.append(lathe([(.030, 0), (.030, .010), (.014, .016), (.014, .06)], "#5d5e5c r0.4 m0.55", at=(x, 0, z), sides=12))
    # Inside: a pale liner with rounded corners and rails for the shelves.
    out.append(box((.726, .726, .008), (-.09, .952, -.262), "#dfe3dc r0.6"))
    for x in (-.446, .266):
        out.append(box((.006, .726, .55), (x, .952, .015), "#dfe3dc r0.6"))
        for k in range(8):
            out.append(box((.004, .020, .010), (x + (.004 if x < 0 else -.004), .99 + k * .084, .24), "#8d8e8c r0.4 m0.55"))
    out.append(box((.71, .006, .54), (-.09, .950, .010), "#c9cdc6 r0.6"))
    out.append(box((.71, .006, .54), (-.09, 1.674, .010), "#dfe3dc r0.6"))
    # The window's frame, and a lamp behind its top.
    out.append(cut_out(rounded(.80, .80, .030, steps=3), .030, ALUMINUM, at=(-.09, 1.315, .318), r=.006, holes=[rounded(.715, .715, .014, steps=2)]))
    out.append(box((.68, .030, .035), (-.09, 1.642, .268), "#b9bdb6 r0.5", r=.003, steps=1))
    out.append(on(tube([(-.41, 1.634, .268), (.23, 1.634, .268)], .011, "#ffffff", sides=8), "airport_tube", "#ffffff"))
    # The head: a dark panel in a steel bead.
    out.append(box((.965, .235, .014), (0, 1.735, .311), dark, r=.005, steps=1))
    out.append(cut_out(rounded(.985, .255, .012, steps=2), .010, ALUMINUM, at=(0, 1.8525, .3135), r=.002, holes=[rounded(.955, .225, .006, steps=2)]))
    # The keys' panel, with a slot and a cup for change under it.
    out.append(cut_out(rounded(.150, .700, .014, steps=2), .012, dark, at=(.405, 1.315, .316), r=.003))
    out.append(box((.070, .052, .010), (.405, 1.035, .321), ALUMINUM, r=.003, steps=1))
    out.append(box((.030, .0036, .002), (.405, 1.062, .3315), "#060606 r0.9"))
    out.append(lathe([(.010, 0), (.010, .004), (.006, .006), (0, .006)], "#b8b9b6 r0.25 m0.8", at=(.382, 1.012, .322), turn=(90, 0, 0), sides=12))
    out.append(frame_of(.075, .055, .010, .014, (.405, .84, .316), ALUMINUM, r=.003))
    out.append(box((.075, .055, .004), (.405, .8125, .3110), "#080909 r0.8"))
    # The tray: a deep mouth, a flap that leans out and a lip to hold it by.
    out.append(cut_out(rounded(.600, .270, .022, steps=3), .030, ALUMINUM, at=(-.10, .52, .318), r=.006, holes=[rounded(.520, .190, .012, steps=2)]))
    out.append(box((.52, .19, .006), (-.10, .425, .3105), "#070808 r0.8"))
    out.append(box((.510, .165, .008), (-.10, .440, .316), "#26282b r0.35", r=.003, steps=1, turn=(7, 0, 0)))
    out.append(box((.300, .016, .014), (-.10, .452, .324), "#77797a r0.4 m0.55", r=.004, steps=1))
    for i in range(9): # Louvers low down.
        out.append(box((.62, .006, .006), (-.10, .130 + i * .022, .3095), "#14272b r0.6", turn=(20, 0, 0)))
    out.append(lathe([(.014, 0), (.014, .005), (.010, .008), (0, .008)], "#b8b9b6 r0.25 m0.8", at=(.42, .72, .310), turn=(90, 0, 0), sides=12))
    return out


# --- Bins, ashtrays and the telescope

def bin_():
    """A steel bin under a hood. The flap hangs in the hood's mouth, whose middle is 1 m up."""
    steel = "airport_brushed"
    out = [on(cut_out(rounded(.42, .42, .060, steps=4), .74, "#ffffff", at=(0, .06 + .37, 0), turn=(-90, 0, 0), r=.004), steel, "#a3a39f")]
    out.append(cut_out(rounded(.38, .38, .050, steps=4), .06, "#1c1d1f r0.5", at=(0, .03, 0), turn=(-90, 0, 0)))
    out.append(cut_out(rounded(.405, .405, .055, steps=4), .016, "#101112 r0.5", at=(0, .806, 0), turn=(-90, 0, 0)))
    # The hood: upright sides that lean in to a rounded top, open in front.
    rows = []
    for w, y, r in ((.42, .815, .06), (.42, 1.090, .06), (.410, 1.125, .06), (.375, 1.155, .06), (.31, 1.172, .06), (.18, 1.180, .05)):
        rows.append([(px, y, pz) for px, pz in rounded(w, w, r, steps=4)])
    out.append(on(grid(rows, "#ffffff", closed=True, crease=50), steel, "#a3a39f"))
    lid = kit.bpy.data.meshes.new("lid")
    lid.from_pydata([game(*p) for p in rows[-1]], [], [tuple(range(len(rows[-1])))])
    out.append(on(kit._add("lid", lid, "#ffffff"), steel, "#a3a39f"))
    facing(out[-1], (0, 1, 0))
    out.append(frame_of(.370, .190, .014, .012, (0, 1.0, .211), "#77797a r0.4 m0.55", r=.003))
    out.append(box((.370, .190, .003), (0, .905, .2085), "#070707 r0.9"))
    out.append(box((.05, .03, .006), (0, .71, .211), "#77797a r0.4 m0.55", r=.002, steps=1))
    return out


def ashtray():
    out = [lathe([(.150, 0), (.152, .006), (.146, .016), (.080, .030), (.036, .046), (.026, .070), (.0245, .30), (.026, .530), (.040, .552), (.090, .570), (.118, .590), (.130, .618), (.137, .626), (.136, .634), (.126, .634), (.118, .612), (.105, .600)], ALUMINUM, sides=28)]
    sand = lathe([(0, .610), (.05, .609), (.09, .606), (.110, .603)], "#a39d8d r1", sides=20)
    rumple(sand, .004, size=.02, seed=2)
    out.append(sand)
    for a in (30, 150, 270): # Rests cut in the rim.
        r = math.radians(a)
        out.append(box((.014, .007, .020), (math.sin(r) * .130, .629, math.cos(r) * .130), "#77797a r0.4 m0.55", r=.002, turn=(0, a, 0), steps=1))
    return out


def scope_post():
    grey = "#5f676b r0.4 m0.55"
    out = [lathe([(.200, 0), (.202, .010), (.196, .026), (.120, .044), (.078, .062), (.064, .090), (.060, .20), (.056, .60), (.052, 1.10), (.056, 1.14), (.074, 1.160), (.076, 1.20), (.060, 1.222), (.030, 1.230), (.030, 1.27)], grey, sides=28)]
    for i in range(6):
        a = math.tau * i / 6
        out.append(bolt((math.sin(a) * .165, .034, math.cos(a) * .165), (0, 0, 0), .010, "#3d4346 r0.4 m0.55"))
    out.append(box((.09, .05, .012), (0, .82, .052), "#3d4346 r0.4 m0.55", r=.003, steps=1))
    return out


def scope_head():
    """Two barrels in one casting, with rubber cups toward +Z and a coin box. Its origin is the swivel."""
    grey = "#5f676b r0.4 m0.55"
    out = []
    for side in (-1, 1):
        out.append(lathe([(.034, 0), (.040, .010), (.046, .060), (.050, .150), (.064, .260), (.076, .330), (.080, .370), (.080, .392), (.074, .398), (.070, .392), (.068, .360)], grey, at=(side * .078, .05, .115), turn=(-90, 0, 0), sides=24))
        out.append(lathe([(0, .372), (.069, .372)], "#1a2a38 r0.25", at=(side * .078, .05, .115), turn=(-90, 0, 0), sides=24))
        facing(out[-1], (0, 0, -1))
        out.append(lathe([(.024, -.02), (.026, .010), (.032, .018), (.033, .042), (.027, .046), (.021, .036), (.018, .020), (0, .020)], "#141414 r0.8", at=(side * .040, .05, .118), turn=(90, 0, 0), sides=18))
    out.append(box((.250, .150, .200), (0, -.050, .015), grey, r=.045, steps=3))
    out.append(box((.130, .060, .10), (0, .085, -.02), grey, r=.022, steps=2))
    out.append(box((.150, .070, .012), (0, -.040, .1100), "#3d4346 r0.4 m0.55", r=.004, steps=1))
    out.append(box((.100, .050, .006), (0, -.055, .1000 + .0165), "#f4b80c r0.5", r=.002, steps=1))
    out.append(box((.022, .0028, .002), (.050, .012, .1222), "#060606 r0.9"))
    for side in (-1, 1): # Grips.
        out.append(tube([(side * .120, 0, .02), (side * .165, -.005, .03), (side * .190, -.01, .075), (side * .190, -.01, .150)], .011, grey, sides=10, smooth=4))
        out.append(lathe([(0, 0), (.0155, .002), (.0165, .012), (.0145, .070), (.0115, .074)], "#141414 r0.8", at=(side * .190, -.01, .160), turn=(-90, 0, 0), sides=12))
    out.append(lathe([(.062, -.10), (.066, -.085), (.066, -.055), (.050, -.045)], "#3d4346 r0.4 m0.55", sides=24))
    return out


start()
finish({"courtesy": courtesy(), "courtesy_handset": handset(IVORY), "pay": payphone(), "pay_handset": handset(BLACK), "hood": hood()}, "art/models/airport_phones/phones.glb", reach=.03)
name = sys.argv[1] if sys.argv[1:] else ""
start()
sys.argv[1:] = [a.replace(".png", "_b.png") for a in sys.argv[1:]]
finish({"vending": vending(), "fountain": fountain(), "bin": bin_(), "ashtray": ashtray(), "scope_post": scope_post(), "scope_head": scope_head()}, "art/models/airport_machines/machines.glb", reach=.08)
