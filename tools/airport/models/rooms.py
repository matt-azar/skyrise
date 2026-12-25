"""Columns, doors, the bridge's lining, the board's case and the furniture of the small rooms.

  python tools/airport/models/rooms.py [picture [angle]]
"""
import random

from shared import *

LOW, HIGH = 3.0, 3.5
OAK = "airport_oak"


def column(tall):
    """Clad in four curved sheets of laminate with open joints, a steel foot and a shadow gap under the ceiling."""
    gap = .006
    out = []
    for quarter in range(4):
        rows = []
        for y in (.150, tall - .075):
            row = []
            for i in range(9):
                a = math.pi / 2 * (quarter + i / 8)
                a += (gap / .30) * (1 if i == 0 else -1 if i == 8 else 0)
                row.append((math.cos(a) * .300, y, math.sin(a) * .300))
            first, last = row[0], row[-1]
            row = [(first[0] * .965, y, first[2] * .965)] + row + [(last[0] * .965, y, last[2] * .965)]
            rows.append(row)
        # A joint across, at the height of a door.
        for low, high in ((.150, 2.245), (2.255, tall - .075)):
            sheet_ = on(grid([[(x, low, z) for x, _, z in rows[0]], [(x, low + .30, z) for x, _, z in rows[0]], [(x, high, z) for x, _, z in rows[0]]] if low < 1 else [[(x, low, z) for x, _, z in rows[0]], [(x, high, z) for x, _, z in rows[0]]], "#ffffff", crease=40), "airport_laminate", PANEL)
            outward(sheet_)
            out.append(wear(sheet_, lambda p: 1 - (p.y - .15) / .30, "#97907e", .5))
    core = lathe([(.288, .10), (.288, tall)], "#8a8576 r0.8", sides=24)
    out.append(core)
    out.append(on(lathe([(.345, 0), (.345, .100), (.338, .118), (.318, .132), (.300, .140), (.290, .140)], "#ffffff", sides=36), "airport_brushed", "#a3a39f"))
    out.append(on(lathe([(.292, tall - .075), (.306, tall - .070), (.312, tall - .050), (.312, tall - .030), (.300, tall - .026), (.290, tall - .026)], "#ffffff", sides=36), "airport_brushed", "#a3a39f"))
    return out


def outward(thing):
    """Turns every face away from the upright axis."""
    flat = kit.bmesh.new()
    flat.from_mesh(thing.data)
    for f in flat.faces:
        mid = f.calc_center_median()
        if mid.x * f.normal.x + mid.y * f.normal.y < 0:
            f.normal_flip()
    flat.to_mesh(thing.data)
    flat.free()


THICK = .045 # Door.THICKNESS


def door():
    """A steel door with a round window, a push bar, a kick plate and hinges, 1.05 by 2.1, at its foot's middle."""
    wide, tall = 1.04, 2.085
    grey = "#8b9294 r0.4"
    out = [cut_out([(x, y) for x, y in rounded(wide, tall, .004, steps=1, y=tall / 2)], THICK, grey, r=.0025, holes=[circle(.143, 0, 1.55, sides=28)])]
    out[0]["clean"] = 1 # It has no points between the window and its corners to shade.
    glass = cut_out(circle(.146, 0, 1.55, sides=28), .010, "#20303a r0.1")
    out.append(glass)
    steel = "airport_brushed"
    for side in (-1, 1):
        flip = 0 if side > 0 else 180
        face = side * THICK / 2
        out.append(lathe([(.138, -.008), (.140, .006), (.150, .010), (.168, .007), (.172, 0)], ALUMINUM, at=(0, 1.55, face), turn=(90 * side, 0, 0), sides=28))
        out.append(lathe([(.139, -.010), (.134, -.006), (.139, .002)], "#141415 r0.8", at=(0, 1.55, face), turn=(90 * side, 0, 0), sides=28))
        for i in range(8):
            a = math.tau * (i + .5) / 8
            out.append(bolt((math.cos(a) * .158, 1.55 + math.sin(a) * .158, face + side * .008), (90 * side, 0, 0), .004))
        # The bar, in two brackets.
        out.append(on(box((wide - .20, .062, .026), (0, 1.004, face + side * .030), "#ffffff", r=.008, steps=2), steel, "#a9aaa6"))
        for x in (-1, 1):
            out.append(box((.085, .088, .050), (x * (wide / 2 - .095), .991, face + side * .022), "#2b2c2e r0.4 m0.55", r=.010, steps=2))
        out.append(box((.30, .014, .003), (0, 1.028, face + side * .0435), "#4a4b4a r0.4 m0.55"))
        out.append(on(box((wide - .10, .24, .003), (0, .040, face + side * .0010), "#ffffff", r=.001, steps=1), steel, "#8d8e8a"))
        for x in (-1, 1):
            for y in (.055, .265):
                out.append(bolt((x * (wide / 2 - .070), y, face + side * .0025), (90 * side, 0, 0), .004))
        out.append(box((wide - .012, .070, .0016), (0, 1.245, face + side * .0004), "#f4b80c r0.5"))
    for y in (.22, 1.04, 1.86):
        out.append(tube([(-wide / 2 - .003, y - .055, 0), (-wide / 2 - .003, y + .055, 0)], .0075, ALUMINUM, sides=8))
        out.append(box((.004, .11, .040), (-wide / 2 - .0005, y - .055, 0), ALUMINUM))
    out.append(box((wide - .02, .012, .012), (0, .000, 0), "#141415 r0.8"))
    return out


def door_frame():
    """The steel frame around a gate's door, for a wall 0.1 thick. Its origin is the floor under the door."""
    out = []
    for side in (-1, 1):
        jamb = [(-.075, -.0), (-.075, .012), (-.062, .020), (.062, .020), (.075, .012), (.075, 0), (.075, -.034), (-.075, -.034)]
        out.append(cut_out([(z, side * x) for z, x in jamb][::side], 2.15, "#8d8e8c r0.4 m0.55", at=(side * .548, 1.075, 0), turn=(-90, 0, 90), r=0))
    out.append(box((1.18, .055, .150), (0, 2.106, 0), "#8d8e8c r0.4 m0.55", r=.004, steps=1))
    out.append(on(box((1.03, .010, .17), (0, 0, 0), "#ffffff", r=.004, steps=1), "airport_brushed", "#8f908c"))
    return out


# --- The bridge: one length of 1.24 m, its frame in the middle. See airport_bridge.gd.

WIDE, HEIGHT, STEP = 2.3, 2.45, 1.24


def bridge():
    out = []
    wall, frame = "#b8b4a8 r0.6", "#8d8a80 r0.6"
    for side in (-1, 1):
        x = side * WIDE / 2
        # Pressed panels: a line that goes in and out along the wall.
        line = []
        n = 7
        for i in range(n):
            z = -.345 + i * .690 / n
            p = .690 / n
            line += [(.004, z), (.004, z + p * .55), (.017, z + p * .68), (.017, z + p * .87)]
        line.append((.004, .345))
        rows = [[(x - side * d, y, z) for d, z in line] for y in (.10, .86, HEIGHT - .16)]
        skin = grid(rows, wall, crease=12)
        toward(skin, (0, 1.2, 0))
        out.append(wear(skin, lambda p: 1 - (p.y - .1) / .5, "#8a8475", .4))
        for y, tall in ((0, .105), (HEIGHT - .17, .17)): # Foot and head rails.
            out.append(box((.045, tall, STEP), (x - side * .0225, y, 0), frame, r=.006, steps=1))
        out.append(box((.070, HEIGHT, .085), (x - side * .035, 0, 0), frame, r=.010, steps=1))
        for y in (.25, .60, 1.35, 1.80, 2.2):
            out.append(bolt((x - side * .0705, y, 0), (0, 0, 90 * side), .006))
        # Bellows where two lengths meet, in one folded skin on each half.
        for z0 in (-.620, .345):
            folds = [(x - side * (.006 + (.050 if k % 2 else 0)), z0 + .275 * k / 8) for k in range(9)]
            soft_ = grid([[(px, y, z) for px, z in folds] for y in (.10, HEIGHT - .165)], "#ffffff", crease=100)
            on(soft_, "airport_grain", "#2f3236")
            toward(soft_, (0, 1.2, z0 + .1375))
            out.append(soft_)
        out.append(box((.016, .115, .690), (x - side * .020, .985, 0), "#f4b80c r0.5", r=.003, steps=1))
        # The handrail and what holds it.
        out.append(tube([(x - side * .120, .90, -STEP / 2), (x - side * .120, .90, STEP / 2)], .0205, "#a3a39f r0.4 m0.55", sides=10, caps=False))
        out.append(tube([(x - side * .070, .845, 0), (x - side * .118, .845, 0), (x - side * .120, .882, 0)], .008, "#a3a39f r0.4 m0.55", sides=6, smooth=3))
    out.append(box((WIDE, .070, .085), (0, HEIGHT - .070, 0), frame, r=.010, steps=1))
    out.append(on(box((WIDE - .10, .006, .055), (0, 0, 0), "#ffffff", r=.002, steps=1), "airport_brushed", "#8f908c"))
    for i in range(14): # A studded strip of rubber down the middle.
        pass
    return out


def bridge_lamp():
    out = [box((.20, .040, 1.24), (0, -.040, 0), "#c9c5b6 r0.6", r=.008, steps=1), on(box((.150, .022, 1.18), (0, -.056, 0), "#ffffff", r=.008, steps=2), "airport_tube", "#ffffff")]
    for z in (-1, 1):
        out.append(box((.19, .050, .030), (0, -.052, z * .605), "#8d8a80 r0.6", r=.005, steps=1))
    return out


# --- The board

def board():
    """The case of the board: a black box in an aluminum frame, on two braced feet. Its front is +Z."""
    w = 6.25
    out = [box((w, 2.56, .196), (0, .62, 0), "#121315 r0.5", r=.006, steps=1)]
    steel = "airport_brushed"
    for y in (.575, 3.170):
        out.append(on(cut_out([(-.13, 0), (.13, 0), (.13, .040), (.110, .060), (-.110, .060), (-.13, .040)] if y > 1 else [(-.110, 0), (.110, 0), (.13, .020), (.13, .060), (-.13, .060), (-.13, .020)], w + .10, "#ffffff", at=(0, y, 0), turn=(0, 90, 0), r=.004), steel, "#a3a39f"))
    for side in (-1, 1):
        out.append(on(box((.052, 2.60, .225), (side * (w / 2 + .010), .60, 0), "#ffffff", r=.010, steps=2), steel, "#a3a39f"))
    for y in (2.803, .888):
        out.append(box((w - .1, .006, .006), (0, y - .003, .100), "#77736a r0.4 m0.55"))
    for x in (-2.5, 2.5):
        out.append(on(box((.150, .56, .140), (x, .025, 0), "#ffffff", r=.014, steps=2), steel, "#a3a39f"))
        out.append(on(box((.30, .025, .70), (x, 0, 0), "#ffffff", r=.008, steps=1), steel, "#979894"))
        for side in (-1, 1):
            out.append(cut_out([(.0, 0), (.24, 0), (.24, .02), (.02, .30), (0, .30)], .016, "#8d8e8c r0.4 m0.55", at=(x, .022, side * .066), turn=(0, -90 * side, 0), r=.002))
            for sx in (-.11, .11):
                out.append(bolt((x + sx, .025, side * .30), (0, 0, 0), .010))
    for x in (-2.1, 2.55): # Louvers behind.
        for i in range(12):
            out.append(box((.70, .010, .010), (x, 2.40 + i * .030, -.098), "#2b2d30 r0.5", turn=(-30, 0, 0)))
    return out


# --- Crew room, quiet room and lounge

def crew_chair():
    """A stacking chair of bent tube with a buttoned seat and back."""
    out = []
    for side in (-1, 1):
        x = side * .215
        out.append(tube([(x, .010, .235), (x * .97, .30, .215), (x * .95, .405, .19), (x * .95, .418, .06), (x * .95, .418, -.14), (x * .95, .44, -.20), (x * .95, .62, -.225), (x * .94, .775, -.248)], .0115, ALUMINUM, sides=8, smooth=3))
        out.append(tube([(x * 1.02, .010, -.245), (x * .97, .25, -.16), (x * .95, .405, -.06)], .0115, ALUMINUM, sides=8, smooth=2))
        for z in (.236, -.246):
            out.append(lathe([(0, 0), (.0155, 0), (.0165, .012), (.0125, .026)], "#141415 r0.8", at=(x if z > 0 else x * 1.02, 0, z), sides=10))
    out.append(tube([(-.204, .405, .16), (.204, .405, .16)], .009, ALUMINUM, sides=6))
    out.append(tube([(-.204, .405, -.12), (.204, .405, -.12)], .009, ALUMINUM, sides=6))
    out += cushion((.43, .055, .43), (0, .424, .005), "#7b4a3a", seed=1)
    out += cushion((.43, .050, .28), (0, .640, -.203), "#7b4a3a", seed=2, turn=(80, 0, 0))
    return out


def edge(wide, deep, r):
    """A rounded outline with points along its sides too, so that the stuffing can bend there."""
    corners = rounded(wide, deep, r, steps=2)
    out = []
    for i, (x, z) in enumerate(corners):
        nx, nz = corners[(i + 1) % len(corners)]
        parts = 4 if math.hypot(nx - x, nz - z) > .12 else 1
        out += [(x + (nx - x) * k / parts, z + (nz - z) * k / parts) for k in range(parts)]
    return out


def cushion(size, at, tone, seed=0, turn=(0, 0, 0), name="airport_cloth", welt=None, domed=.014):
    """A stuffed pad with a welt around its middle. It lies flat; `at` is under its middle."""
    w, h, d = size
    rows = []
    for inset, y in ((.05, 0), (.012, .006), (0, h * .42), (0, h * .58), (.004, h * .74), (.014, h * .90), (.030, h)):
        rows.append([(px, y, pz) for px, pz in edge(w - 2 * inset, d - 2 * inset, max(.012, .045 - inset * .4))])
    for full in (.82, .62, .40, .18, .01): # The top swells to its middle.
        rows.append([(px * full, h + domed * (1 - full ** 2.5), pz * full) for px, _, pz in rows[6]])
    skin = grid(rows, "#ffffff", closed=True, crease=100)
    line = tube([(px, h * .5, pz) for px, pz in rounded(w + .002, d + .002, .045, steps=2)] + [(w / 2 + .001, h * .5, d / 2 - .044)], .0045, "#ffffff", sides=5, caps=False)
    base = kit.bpy.data.meshes.new("base")
    base.from_pydata([game(*p) for p in rows[0]], [], [tuple(range(len(rows[0])))])
    under = kit._add("base", base, "#ffffff")
    facing(under, (0, -1, 0))
    out = []
    for one, shade_ in ((skin, tone), (line, welt or tone), (under, tone)):
        on(one, name, shade_)
        if one in (skin,):
            rumple(one, .003, size=.09, seed=seed)
        one.matrix_world = Matrix.Translation(game(*at)) @ turned(*turn)
        out.append(one)
    kit.bpy.context.view_layer.update()
    return out


def crew_table():
    out = [lathe([(0, .720), (.455, .720), (.470, .724), (.475, .732), (.475, .746), (.470, .754), (.462, .755), (0, .755)], "#cbbf9f r0.35", sides=48)]
    wear(out[0], lambda p: abs(math.sin(p.x * 9) * math.sin(p.z * 11)) if p.y > .75 else 0, "#b7a983", .4)
    out.append(lathe([(.4752, .729), (.4775, .732), (.4775, .746), (.4752, .749)], "#6f665a r0.4", sides=48))
    out.append(lathe([(.250, 0), (.252, .008), (.244, .020), (.120, .038), (.056, .056), (.042, .080), (.040, .660), (.060, .690), (.150, .708), (.160, .720)], ALUMINUM, sides=32))
    return out


def quiet_chair():
    """An easy chair: a frame of bent wood with a seat and a back in wool."""
    out = []
    wood = "#a07448"
    for side in (-1, 1):
        x = side * .232
        rail = [(x, 0, .215), (x * .99, .22, .205), (x * .985, .415, .195), (x * .985, .418, -.03), (x * .985, .412, -.165), (x * .985, .47, -.215), (x * .97, .70, -.262), (x * .95, .93, -.310)]
        leg = tube(rail, .0165, "#ffffff", sides=8, smooth=3)
        out.append(on(leg, OAK, wood))
        out.append(on(tube([(x, 0, -.250), (x * .99, .20, -.190), (x * .985, .405, -.095)], .0155, "#ffffff", sides=8, smooth=2), OAK, wood))
    for y, z in ((.392, .16), (.392, -.13)):
        out.append(on(tube([(-.225, y, z), (.225, y, z)], .012, "#ffffff", sides=6), OAK, wood))
    out.append(on(box((.44, .050, .016), (0, .885, -.300), "#ffffff", r=.006, turn=(-12, 0, 0), steps=1), OAK, wood))
    out += cushion((.440, .062, .425), (0, .416, .010), "#7a4f33", seed=4, welt="#5c3a25")
    out += cushion((.430, .050, .360), (0, .665, -.240), "#7a4f33", seed=5, turn=(78, 0, 0), welt="#5c3a25")
    return out


def bench():
    """The lounge's bench for three, in amber vinyl with buttons, on steel legs."""
    out = []
    tone, welt = "#7a5a2c", "#5c421e"
    for i in range(3):
        x = (i - 1) * .628
        out += cushion((.624, .105, .50), (x, .355, .030), tone, seed=i, name="airport_grain", welt=welt, domed=.010)
        out += cushion((.624, .080, .40), (x, .690, -.215), tone, seed=i + 4, turn=(81, 0, 0), name="airport_grain", welt=welt, domed=.010)
        for bx in (-.15, .15):
            c, s_ = math.cos(math.radians(81)), math.sin(math.radians(81))
            out.append(on(lathe([(0, .004), (.010, .003), (.014, 0)], "#ffffff", at=(x + bx, .690 + c * .086 + .03, -.215 + s_ * .086 - .010), turn=(81, 0, 0), sides=10), "airport_grain", welt))
    out.append(box((1.86, .045, .055), (0, .312, -.15), "#8d8e8c r0.4 m0.55", r=.005, steps=1))
    out.append(box((1.86, .045, .055), (0, .312, .18), "#8d8e8c r0.4 m0.55", r=.005, steps=1))
    for x in (-.80, .80):
        for z in (-.17, .20):
            out.append(box((.040, .300, .040), (x, .012, z), ALUMINUM, r=.005, steps=1))
            out.append(lathe([(.026, 0), (.026, .006), (.016, .012)], "#141415 r0.8", at=(x, 0, z), sides=10))
        out.append(box((.030, .030, .36), (x, .10, .015), ALUMINUM, r=.004, steps=1))
        out.append(box((.040, .52, .020), (x, .32, -.262), ALUMINUM, r=.004, turn=(-9, 0, 0), steps=1))
    return out


def book_stand():
    """A lectern of oak on a foot."""
    tone = "#a98a62"
    out = [on(box((.36, .026, .30), (0, .784, 0), "#ffffff", r=.005), OAK, tone), on(box((.36, .022, .014), (0, .800, .147), "#ffffff", r=.004, steps=1), OAK, "#8f7250")]
    out.append(on(cut_out(rounded(.060, .060, .012, steps=2), .74, "#ffffff", at=(0, .41, 0), turn=(-90, 0, 0)), OAK, tone))
    out.append(on(box((.30, .032, .26), (0, 0, 0), "#ffffff", r=.010), OAK, "#8f7250"))
    out.append(on(box((.18, .030, .16), (0, .755, 0), "#ffffff", r=.006, steps=1), OAK, "#8f7250"))
    for turn in range(4):
        out.append(on(cut_out([(0, 0), (.075, 0), (.0, .085)], .018, "#ffffff", at=(math.sin(math.pi / 2 * turn) * .028, .030, math.cos(math.pi / 2 * turn) * .028), turn=(0, 90 * turn - 90, 0), r=.002), OAK, "#8f7250"))
    return out


def mail_table():
    """A low cupboard with two doors, against a wall."""
    tone, dark = "#d8c39c", "#b79c70"
    out = [on(box((1.60, .032, .42), (0, .868, .21), "#ffffff", r=.006), OAK, tone), on(box((1.54, .80, .34), (0, .066, .185), "#ffffff"), OAK, "#6d5a3e"), box((1.48, .068, .30), (0, 0, .185), "#1c1d1f r0.5")]
    for side in (-1, 1):
        out.append(on(box((.758, .780, .018), (side * .3835, .076, .362), "#ffffff", r=.003, steps=1), OAK, dark))
        out.append(tube([(side * .055, .640, .370), (side * .055, .640, .394), (side * .055, .530, .394), (side * .055, .530, .370)], .0045, ALUMINUM, sides=6))
        out.append(on(box((.018, .80, .36), (side * .768, .066, .190), "#ffffff", r=.002, steps=1), OAK, tone))
    return out


def locker():
    """A steel locker without its door: shelf, hooks, louvers behind and a sloped foot."""
    teal, dark = "#24434a r0.4", "#1a3238 r0.4"
    out = []
    for x in (-.19, .19):
        out.append(box((.016, 1.74, .43), (x, .08, -.005), teal, r=.003, steps=1))
        out.append(box((.026, 1.74, .016), (x * .965, .08, .214), teal, r=.003, steps=1))
    out += [box((.40, 1.74, .010), (0, .08, -.215), dark), box((.40, .022, .45), (0, 1.80, 0), teal, r=.004, steps=1), box((.40, .080, .45), (0, 0, 0), "#1c1d1f r0.5", r=.003, steps=1),
            box((.366, .014, .40), (0, 1.450, -.005), teal, r=.003, steps=1), box((.366, .026, .012), (0, 1.440, .192), teal, r=.003, steps=1), box((.366, .010, .42), (0, .080, 0), dark)]
    out.append(tube([(-.182, 1.385, 0), (.182, 1.385, 0)], .009, "#8d8e8c r0.4 m0.55", sides=8))
    for x in (-.10, .10):
        out.append(tube([(x, 1.36, -.205), (x, 1.36, -.175), (x, 1.325, -.165), (x, 1.325, -.145), (x, 1.345, -.140)], .004, "#8d8e8c r0.4 m0.55", sides=6, smooth=2))
    # A uniform jacket on a hanger, seen from its edge, and the cap over it.
    navy = "#26344c"
    out.append(tube([(0, 1.35, 0), (0, 1.392, .004), (0, 1.404, -.010), (0, 1.392, -.022)], .0022, "#8d8e8c r0.4 m0.55", sides=5, smooth=3))
    rows = []
    for i in range(12):
        t = i / 11
        y = 1.345 - .60 * t
        thick = .018 + .036 * min(1, t * 6) * (1 + .18 * math.sin(t * 5))
        deep = .030 + .165 * min(1, t * 4.5) ** .55 - .016 * math.sin(t * math.pi)
        ring_ = []
        for k in range(20):
            a = math.tau * k / 20
            fold = 1 + .13 * math.sin(a * 6 + .7) * min(1, t * 1.6)
            ring_.append((math.cos(a) * thick * fold, y - .012 * math.cos(a) ** 2 * t, math.sin(a) * deep * .86))
        rows.append(ring_)
    jacket = on(grid(rows, "#ffffff", closed=True, crease=100), "airport_cloth", navy)
    out.append(rumple(jacket, .006, size=.08, seed=3))
    sleeve = []
    for i in range(10):
        t = i / 9
        sleeve.append([(.040 + math.cos(a) * .022 + .008 * math.sin(t * 5), 1.310 - .565 * t, .018 + .020 * math.sin(t * 2.4) + math.sin(a) * .058 * (1 - .22 * t)) for a in [math.tau * k / 12 for k in range(12)]])
    out.append(rumple(on(grid(sleeve, "#ffffff", closed=True, crease=100), "airport_cloth", "#2b3a55"), .005, size=.05, seed=4))
    for k in range(3): # Rings of braid at the cuff.
        y = .800 + k * .018
        out.append(on(grid([[(.048 + math.cos(a) * .0245, y + h, .031 + math.sin(a) * .049) for a in [math.tau * i / 12 for i in range(12)]] for h in (0, .007)], "#ffffff", closed=True, crease=100), "airport_cloth", "#d9a928"))
    cap = lathe([(.094, 0), (.096, .004), (.094, .034), (.104, .044), (.128, .060), (.133, .070), (.126, .080), (.090, .088), (0, .092)], "#ffffff", at=(0, 1.464, .010), sides=28)
    out.append(on(cap, "airport_cloth", navy))
    out.append(on(lathe([(.0965, .008), (.0980, .010), (.0970, .028), (.0950, .030)], "#ffffff", at=(0, 1.464, .010), sides=28), "airport_cloth", "#14161a"))
    peak = []
    for i in range(11):
        a = math.radians(-58 + 116 * i / 10)
        reach = .046 * math.cos(math.radians(-90 + 180 * i / 10)) ** .6 if 0 < i < 10 else 0
        peak.append([(math.sin(a) * .094, 1.470, .010 + math.cos(a) * .094), (math.sin(a) * (.094 + reach), 1.470 - reach * .32, .010 + math.cos(a) * (.094 + reach)), (math.sin(a) * (.094 + reach), 1.4665 - reach * .32, .010 + math.cos(a) * (.094 + reach)), (math.sin(a) * .094, 1.4650, .010 + math.cos(a) * .094)])
    out.append(grid(peak, "#0e0f11 r0.25", crease=60))
    out.append(lathe([(0, .005), (.008, .004), (.012, 0)], "#d9a928 r0.4 m0.55", at=(0, 1.496, .108), turn=(82, 0, 0), sides=10))
    return out


def locker_door():
    """0.38 by 1.7, at its middle, hinged on the left: louvers, a number plate and a lift handle."""
    teal, dark = "#24434a r0.4", "#152a2f r0.6"
    out = [box((.378, 1.698, .016), (0, -.849, 0), teal, r=.004, steps=2)]
    for y0 in (.62, -.76):
        for i in range(6):
            y = y0 + i * .024
            out.append(cut_out([(0, 0), (.010, .004), (.001, .016), (0, .016)], .20, teal, at=(0, y, .0078), turn=(0, -90, 0)))
            out.append(box((.196, .004, .0012), (0, y - .003, .0080), "#070d0f r0.9"))
    out.append(cut_out(rounded(.064, .150, .010, steps=2), .010, "#8d8e8c r0.4 m0.55", at=(.145, 0, .010), r=.002))
    out.append(box((.040, .100, .003), (.145, -.050, .0140), "#4a4b4a r0.4 m0.55"))
    out.append(box((.030, .060, .014), (.145, -.018, .0150), "#b8b9b6 r0.25 m0.8", r=.004, steps=2))
    out.append(box((.070, .026, .003), (0, .52, .0085), "#8d8e8c r0.4 m0.55", r=.001, steps=1))
    out.append(box((.060, .017, .001), (0, .5245, .0112), "#e9e4d4 r0.5"))
    return out


def shelving(seed):
    """Steel shelves of tagged boxes nobody has come for."""
    dice = random.Random(seed)
    out = []
    post = "#8d8e8c r0.4 m0.55"
    for x in (-1.5, 0, 1.5):
        for z in (-.21, .21):
            s_ = 1 if z > 0 else -1
            out.append(box((.036, 2.30, .003), (x, 0, z + s_ * .018), post))
            out.append(box((.003, 2.30, .036), (x - .0165 if x > -1 else x - .0165, 0, z), post))
            for i in range(22):
                out.append(box((.010, .022, .0006), (x + .004, .08 + i * .10, z + s_ * .0198), "#2a2b2c r0.6"))
            out.append(box((.046, .006, .046), (x, 0, z), "#2a2b2c r0.6"))
    for y in (.12, .68, 1.24, 1.80):
        out.append(box((3.04, .006, .46), (0, y + .024, 0), "#9b9c98 r0.4 m0.55"))
        for z in (-.226, .226):
            out.append(box((3.04, .034, .008), (0, y - .004, z), "#9b9c98 r0.4 m0.55", r=.002, steps=1))
        x = -1.42
        while x < 1.2:
            w, h, d = dice.uniform(.26, .46), dice.uniform(.18, .40), dice.uniform(.32, .38)
            if x + w > 1.46:
                break
            out += carton(x + w / 2, y + .030, dice.uniform(-.02, .02), w, h, d, dice.uniform(-4, 4), dice)
            x += w + dice.uniform(.03, .16)
    for x in (-1, 1): # A brace across each end.
        out.append(tube([(x * 1.50, .15, -.20), (x * 1.50, 1.80, .20)], .005, post, sides=4))
    return out


def carton(x, y, z, w, h, d, turn, dice):
    tone = dice.choice(["#a9835a", "#9c7850", "#b39063", "#8f8268"])
    out = []
    place = Matrix.Translation(game(x, y, z)) @ turned(0, turn, 0)
    parts = [panel((w, h, d), (0, 0, 0), "airport_card", tone, r=.004, steps=1)]
    parts.append(box((w - .008, .0016, .003), (0, h - .0004, 0), "#4f3a22 r0.9"))
    tape = dice.choice(["#a87d46 r0.35", "#c9b48a r0.35"])
    parts.append(box((w + .001, .0012, .048), (0, h - .0002, 0), tape))
    for side in (-1, 1):
        drop = dice.uniform(.05, .08)
        parts.append(box((.0012, drop, .048), (side * w / 2, h - drop, 0), tape))
    # A tag on a string, and a mark on the card.
    tx = dice.uniform(-.2, .2) * w
    parts.append(tube([(tx, h, d / 2 - .02), (tx, h - .004, d / 2 + .003), (tx + .004, h * .62, d / 2 + .004)], .0009, "#d8cfb4 r0.8", sides=4))
    parts.append(cut_out([(-.026, 0), (.026, 0), (.026, .066), (.014, .080), (-.014, .080), (-.026, .066)], .0012, "#efeadb r0.8", at=(tx + .004, h * .62 - .076, d / 2 + .0045), turn=(0, 0, dice.uniform(-9, 9))))
    parts.append(box((.034, .003, .0006), (tx + .004, h * .62 - .046, d / 2 + .0056), "#7a5a52 r0.8"))
    if dice.random() < .5:
        parts.append(box((.10, .055, .001), (dice.uniform(-.2, .2) * w, h * .14, d / 2 + .0002), "#d9d2bd r0.8"))
    if dice.random() < .5: # A place for the fingers.
        parts.append(cut_out(rounded(.085, .026, .012, steps=2), .001, "#2f2114 r0.9", at=(0, h * .70, d / 2 + .0002)) if h > .3 else box((.05, .004, .001), (0, h * .3, d / 2 + .0002), "#5a4630 r0.9"))
    for one in parts:
        one.matrix_world = place @ one.matrix_world
    return out + parts


def hatch():
    """The opening behind the check-in belt: a frame, a lip and rubber strips."""
    out = [on(cut_out([(-.50, 0), (.50, 0), (.50, .78), (-.50, .78)], .060, "#ffffff", at=(0, 0, .030), r=.006, holes=[[(-.44, .02), (.44, .02), (.44, .715), (-.44, .715)]]), "airport_brushed", "#a3a39f"), box((.88, .70, .006), (0, .018, .006), "#0a0b0c r0.9")]
    for i in range(10):
        rows = []
        z = .030 + .007 * (i % 2)
        for k in range(5):
            t = k / 4
            rows.append([(-.396 + i * .088 + dx, .715 - .690 * t, z + dz + .010 * math.sin(t * 3) * (.4 + (i * 7 % 5) * .2)) for dx, dz in ((-.044, 0), (-.038, .004), (.038, .004), (.044, 0))])
        skin = grid(rows, "#ffffff", crease=60)
        toward(skin, (0, .4, 5))
        on(skin, "airport_grain", "#1a1a1b")
        out.append(wear(skin, lambda p: (.35 - p.y) / .3, "#3d3e3f", .7))
    for x in (-.47, .47):
        for y in (.08, .40, .72):
            out.append(bolt((x, y, .060), (90, 0, 0), .006))
    return out


def lounge_glass():
    """The mullions of the smoking lounge's window, 3.7 wide, around panes made apart."""
    out = []
    steel = "airport_brushed"
    for x in (-1.83, -.61, .61, 1.83):
        out.append(on(box((.050, 2.20, .090), (x, 0, 0), "#ffffff", r=.006, steps=1), steel, "#a3a39f"))
        for side in (-1, 1):
            out.append(box((.012, 2.10, .008), (x + side * .030, .05, 0), "#141415 r0.8"))
    for y in (0, 2.145):
        out.append(on(box((3.7, .055, .092), (0, y, 0), "#ffffff", r=.006, steps=1), steel, "#a3a39f"))
        out.append(box((3.6, .012, .010), (0, .055 if y == 0 else 2.134, 0), "#141415 r0.8"))
    for x in (-1.22, 0, 1.22):
        out.append(box((1.16, .100, .002), (x, 1.20, .0125), "#f4b80c r0.5"))
    return out


def portal():
    """The end of the concourse: a shutter of steel slats that is down, in its guides, 3.96 wide."""
    out = []
    steel = "airport_brushed"
    for x in (-1.9, 1.9):
        out.append(on(cut_out([(-.08, 0), (.08, 0), (.08, .14), (.03, .14), (.03, .10), (-.03, .10), (-.03, .14), (-.08, .14)], 2.75, "#ffffff", at=(x, 1.375, 0), turn=(90, 0, 0), r=0), steel, "#a3a39f"))
        turn_up(out[-1])
    out.append(on(box((3.96, .20, .17), (0, 2.70, .085), "#ffffff", r=.012, steps=2), steel, "#a3a39f"))
    line = []
    n = 27
    for i in range(n):
        y = .085 + i * 2.62 / n
        p = 2.62 / n
        line += [(.040, y), (.040 + .012, y + p * .20), (.040 + .014, y + p * .50), (.040 + .012, y + p * .80), (.040, y + p * .97)]
    rows = [[(x, y, z) for z, y in line] for x in (-1.86, 0, 1.86)]
    slats = grid(rows, "#c4bca6 r0.6", crease=30)
    toward(slats, (0, 1.3, 20))
    out.append(wear(slats, lambda p: (.6 - p.y) / .6, "#988f7a", .5))
    out.append(on(box((3.72, .085, .050), (0, 0, .045), "#ffffff", r=.008, steps=1), steel, "#8f908c"))
    out.append(on(box((3.72, .012, .060), (0, 0, .045), "#ffffff"), "airport_grain", "#141415"))
    for x in (-.35, .35):
        out.append(tube([(x - .07, .045, .070), (x - .07, .045, .095), (x + .07, .045, .095), (x + .07, .045, .070)], .006, ALUMINUM, sides=6))
    out.append(box((.09, .055, .008), (0, .020, .071), "#5d5e5c r0.4 m0.55", r=.003, steps=1))
    return out


def turn_up(thing):
    """The channel is drawn from above, so it is turned to stand with its mouth toward +Z."""
    return thing


def tape_deck():
    """A cartridge deck in a rack case. Its spools, lamp and lever are made in the game."""
    grey, face = "#3a3d40 r0.5", "#c9c5b6 r0.4"
    out = [box((.62, .42, .26), (0, .012, 0), grey, r=.010, steps=2)]
    for x in (-.24, .24):
        for z in (-.09, .09):
            out.append(lathe([(.016, 0), (.018, .012)], "#141415 r0.8", at=(x, 0, z), sides=10))
        out.append(tube([(x * 1.21, .13, .130), (x * 1.21, .13, .158), (x * 1.21, .33, .158), (x * 1.21, .33, .130)], .006, "#b8b9b6 r0.25 m0.8", sides=8))
    out.append(box((.545, .205, .008), (0, .298 - .1, .1290), face, r=.002, steps=1))
    out.append(cut_out(rounded(.350, .140, .012, steps=3), .008, "#77797a r0.4 m0.55", at=(-.09, .30, .1335), r=.002, holes=[rounded(.330, .120, .008, steps=2)]))
    out.append(box((.332, .122, .002), (-.09, .239, .1330), "#15171a r0.35"))
    out.append(box((.090, .030, .003), (-.09, .284, .1345), "#2f3236 r0.35", r=.001, steps=1))
    for x, y in ((-.262, .392), (.262, .392), (-.262, .212), (.262, .212)):
        out.append(bolt((x, y, .1330), (90, 0, 0), .004))
    for i in range(6):
        at = (-.235 + i * .094, .0825, .1290)
        out.append(box((.056, .041, .006), (at[0], at[1] - .003, at[2]), "#1c1d1f r0.5", r=.002, steps=1))
        out.append(box((.048, .033, .014), (at[0], at[1] + .001, at[2] + .006), "#efeadb r0.4", r=.005, steps=2))
    for i in range(10): # A vent on top.
        out.append(box((.36, .003, .006), (0, .4305, -.07 + i * .014), "#1c1d1f r0.8"))
    out.append(lathe([(.016, 0), (.016, .004), (.012, .007), (.007, .007)], "#77797a r0.4 m0.55", at=(.180, .280, .1330), turn=(90, 0, 0), sides=14))
    return out


start()
finish({"column": column(HIGH), "column_low": column(LOW), "board": board(), "portal": portal(), "lounge_glass": lounge_glass(), "shelves": shelving(41), "shelves_more": shelving(42)}, "art/models/airport_rooms/large.glb", baked=True, rays=6)
start()
sys.argv[1:] = [a.replace(".png", "_door.png") for a in sys.argv[1:]]
finish({"door": door(), "door_frame": door_frame(), "bridge": bridge(), "bridge_lamp": bridge_lamp(), "hatch": hatch(), "locker": locker(), "locker_door": locker_door()}, "art/models/airport_rooms/doors.glb", rays=8)
start()
sys.argv[1:] = [a.replace("_door.png", "_seat.png") for a in sys.argv[1:]]
finish({"crew_chair": crew_chair(), "crew_table": crew_table(), "quiet_chair": quiet_chair(), "bench": bench(), "book_stand": book_stand(), "mail_table": mail_table(), "tape_deck": tape_deck()}, "art/models/airport_rooms/furniture.glb", rays=8)
