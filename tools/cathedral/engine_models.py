"""Sculpts the organ's engine room in the crypt and the open book on the altars.

    python3 tools/cathedral/engine_models.py [engine] [book]     (needs bpy, see tools/blender/kit.py)

engine.glb has the blower, its wheel, the switchboard and lever, the wind reservoir's trunk, lid and folds, a bellows
board and lever, and a hollow organ pipe. book.glb has a book lying open, with pages from an old Bible.
"""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "blender"))
from kit import *

RED, DARK = "#6d2f24 r0.45 m0.3", "#2f3a34 r0.45 m0.4"
IRON, STEEL, BRASS, COPPER = "#25272a r0.55 m0.7", "#9ea3a8 r0.35 m0.8", "#a8843f r0.35 m0.8", "#b4693a r0.35 m0.8"
SLATE, PORCELAIN, FACE, INK = "#4b5058 r0.55", "#e2ddd0 r0.35", "#e6dcc2 r0.9", "#1d1a17 r0.9"
DEAL, OLD, OAK = "cathedral_pipes_deal", "cathedral_deal_old", "cathedral_oak_loose"
SKIN, SEAM, HOLE = "#c9b08a r0.9", "#e0d0ae r0.9", "#17120e r1"
FRONT = (90, 0, 0) # Turns a lathe so that it faces the player


def ring(big, small, finish, at, turn=FRONT, sides=36):
    around = [(big + small * math.cos(math.tau * i / 8), small * math.sin(math.tau * i / 8)) for i in range(9)]
    return lathe(around, finish, at, turn, sides)


def bolt(x, y, z, size=.012, finish=STEEL, turn=FRONT):
    return lathe([(0, 0), (size, 0), (size, size * .7), (size * .7, size), (0, size)], finish, (x, y, z), turn, 6, 20)


# --- The blower -----------------------------------------------------------------------------------

FAN = (-.62, .95) # Its middle, as in cathedral_pipes.py
MOTOR = (.95, .62)


def volute(grow=0.0):
    """The fan's snail: a spiral that widens until it leaves through a duct at the lower left."""
    out = []
    for i in range(49):
        a = math.radians(-90 + 270 * i / 48) # From the bottom, round by the right and the top, to the left
        r = .52 + .16 * i / 48 + grow
        out.append((r * math.cos(a), r * math.sin(a)))
    return out + [(-.68 - grow, -.52 - grow)]


def blower():
    x, y = FAN
    made = [box((2.95, .12, 1.15), (.05, 0, 0), "#6f716f r0.95", r=.018)]
    for z in (-.36, .36): # Two rolled steel channels bolted to the bed
        made += [box((2.75, .012, .11), (.05, .12, z), IRON), box((2.75, .07, .012), (.05, .132, z), IRON), box((2.75, .012, .11), (.05, .19, z), IRON, r=.004)]
        made += [bolt(px, .202, z + .03, .013, STEEL, (0, 0, 0)) for px in (-1.2, -.4, .45, 1.3)]
    # The casing: a band between two plates with rolled flanges
    made += [cut_out(volute(), .46, RED, (x, y, 0), r=.012, holes=[circle(.30)])]
    for z in (-.235, .235):
        made += [cut_out(volute(.035), .016, RED, (x, y, z), r=.005, holes=[circle(.335)])]
    for i in range(3, 48, 5):
        px, py = volute(.02)[i]
        made += [bolt(x + px, y + py, .243, .011), lathe([(.009, -.235), (.009, .235)], RED, (x + px * 1.0, y + py * 1.0, 0), FRONT, 8)]
    # The bell the air goes in by, the guard before it, and a dark back
    made += [lathe([(.42, 0), (.425, .012), (.40, .03), (.36, .035), (.325, .02), (.30, -.02), (.295, -.09)], RED, (x, y, .24), FRONT, 44, 50)]
    made += [lathe([(0, 0), (.31, 0)], HOLE, (x, y, -.215), FRONT, 32)]
    made += [ring(r, .0045, IRON, (x, y, .292)) for r in (.07, .14, .21, .28)] + [ring(.345, .009, BRASS, (x, y, .287))]
    for i in range(8):
        a = math.tau * i / 8 + .2
        made += [tube([(.055 * math.cos(a), .055 * math.sin(a), 0), (.345 * math.cos(a), .345 * math.sin(a), 0)], .0045, IRON, (x, y, .286), 6)]
    made += [bolt(x + .40 * math.cos(a), y + .40 * math.sin(a), .268, .010) for a in (math.tau * i / 12 for i in range(12))]
    # Out to the ducts at the left, through a canvas sleeve
    made += [box((.10, .62, .50), (-1.33, .19, 0), "#8d8468 r0.95", r=.03), box((.03, .68, .56), (-1.39, .16, 0), IRON, r=.005), box((.03, .68, .56), (-1.285, .16, 0), IRON, r=.005)]
    for side in (-1, 1): # Feet
        made += [cut_out([(-.34, 0), (.34, 0), (.26, .06), (.20, .30), (-.20, .30), (-.26, .06)], .05, RED, (x, .20, side * .20), r=.008)]
        made += [bolt(x + sx * .30, .235, side * .20, .013, STEEL, (0, 0, 0)) for sx in (-1, 1)]
    # The shaft, its bearing on a pedestal, and the pulley's guard side
    made += [lathe([(.022, -.05), (.022, .24), (0, .24)], STEEL, (x, y, .28), FRONT, 14)]
    made += [box((.05, .74, .05), (x, .20, .385), RED, r=.008), box((.16, .03, .09), (x, .20, .385), RED, r=.006), lathe([(.026, -.04), (.055, -.04), (.055, .04), (.026, .04)], RED, (x, y, .385), FRONT, 20), lathe([(0, 0), (.011, 0), (.014, .02), (.014, .035), (0, .035)], BRASS, (x, y + .054, .385), sides=12)]
    made += motor()
    # A flat belt, one side a little slack
    (mx, my), top, low = MOTOR, .075, .115
    made += [band([(x, y + top), ((x + mx) / 2, (y + top + my + low) / 2 - .012), (mx, my + low)], .05, "#3a2a20 r0.8", .45), band([(x, y - top), ((x + mx) / 2, (y - top + my - low) / 2 - .03), (mx, my - low)], .05, "#3a2a20 r0.8", .45)]
    return made


def band(path, wide, finish, z):
    """A strip through three places, `wide` across, thin and seen from both sides."""
    (x0, y0), (x1, y1), (x2, y2) = path
    top = []
    for i in range(13):
        t = i / 12
        # A curve that goes through the middle place
        cx, cy = 2 * x1 - (x0 + x2) / 2, 2 * y1 - (y0 + y2) / 2
        top.append(((1 - t) ** 2 * x0 + 2 * t * (1 - t) * cx + t * t * x2, (1 - t) ** 2 * y0 + 2 * t * (1 - t) * cy + t * t * y2))
    return cut_out(top + [(px, py - .006) for px, py in reversed(top)], wide, finish, (0, 0, z))


def motor():
    x, y = MOTOR
    made = [lathe([(0, -.31), (.05, -.31), (.06, -.285), (.13, -.275), (.215, -.245), (.245, -.215), (.25, -.19), (.27, -.185), (.27, .185), (.25, .19), (.245, .215), (.215, .245), (.13, .275), (.06, .285), (.05, .31), (0, .31)], DARK, (x, y, 0), FRONT, 40, 28)]
    for i in range(22): # Cooling ribs around the shell
        a = math.tau * i / 22
        if not -2.1 < math.atan2(math.sin(a), math.cos(a)) < -1.0:
            made += [box((.012, .026, .33), (x + .264 * math.cos(a), y + .264 * math.sin(a), 0), DARK, turn=(0, 0, math.degrees(a) - 90))]
    for z in (-.262, .262): # Air holes in the end bells
        for i in range(8):
            a = math.tau * (i + .5) / 8
            made += [lathe([(0, 0), (.026, 0)], HOLE, (x + .15 * math.cos(a), y + .15 * math.sin(a), z + .0105 * (1 if z > 0 else -1)), (90 if z > 0 else -90, 0, 0), 12)]
    made += [box((.52, .035, .42), (x, .20, 0), DARK, r=.008)] + [cut_out([(-.05, 0), (.05, 0), (.035, .2), (-.035, .2)], .34, DARK, (x + side * .16, .225, 0), r=.006) for side in (-1, 1)]
    made += [bolt(x + sx * .22, .235, sz * .17, .013, STEEL, (0, 0, 0)) for sx in (-1, 1) for sz in (-1, 1)]
    made += [box((.20, .11, .18), (x, .87, 0), DARK, r=.012), box((.21, .018, .19), (x, .98, 0), DARK, r=.006)] + [bolt(x + sx * .085, .998, sz * .075, .007, BRASS, (0, 0, 0)) for sx in (-1, 1) for sz in (-1, 1)]
    made += [ring(.03, .009, DARK, (x + .17, .90, -.1), (0, 0, 0), 16)]
    made += [lathe([(.021, 0), (.021, .20), (0, .20)], STEEL, (x, y, .305), FRONT, 14)]
    made += [cut_out(rounded(.17, .09, .01), .004, BRASS, (x, .55, .29), r=.001)] + [box((.12 - .03 * (i % 2), .004, .001), (x, .575 - .017 * i, .2925), INK) for i in range(4)]
    return made


def wheel():
    """The drum of blades inside the casing, round its own middle."""
    made = [ring(.275, .009, STEEL, (0, 0, z)) for z in (-.14, .14)] + [lathe([(0, -.13), (.265, -.13), (.265, -.12), (0, -.12)], STEEL, turn=FRONT, sides=32), lathe([(0, -.14), (.05, -.13), (.055, .10), (.035, .13), (0, .13)], IRON, turn=FRONT, sides=18)]
    for i in range(26):
        a = math.tau * i / 26
        made += [box((.042, .003, .27), (.262 * math.cos(a), .262 * math.sin(a), 0), STEEL, turn=(0, 0, math.degrees(a) + 38))]
    for i in range(5):
        a = math.tau * i / 5
        made += [tube([(.04 * math.cos(a), .04 * math.sin(a), 0), (.27 * math.cos(a), .27 * math.sin(a), 0)], .008, IRON, (0, 0, .12), 8)]
    return made


def pulley(radius, wide=.06):
    made = [lathe([(radius - .014, -wide / 2), (radius, -wide / 2), (radius + .002, 0), (radius, wide / 2), (radius - .014, wide / 2), (radius - .014, -wide / 2)], IRON, turn=FRONT, sides=32), lathe([(.018, -wide / 2), (.034, -wide / 2), (.034, wide / 2), (.018, wide / 2)], IRON, turn=FRONT, sides=16)]
    return made + [box((.018, radius - .035, .012), (.028 * math.cos(a), .028 * math.sin(a), 0), IRON, turn=(0, 0, math.degrees(a) - 90)) for a in (math.tau * i / 4 for i in range(4))]


# --- The switchboard ------------------------------------------------------------------------------
# The wall is at z = 0, and the middle of the lever's hinge is at x = 0, y = 0.

def dial(x, y, at, low=-50, high=50):
    made = [lathe([(0, 0), (.088, 0), (.092, .008), (.092, .035), (.086, .045), (.076, .047), (.074, .036)], BRASS, (x, y, .05), FRONT, 36, 40), lathe([(0, 0), (.075, 0)], FACE, (x, y, .081), FRONT, 32)]
    for i in range(11):
        a = math.radians(90 - low - (high - low) * i / 10)
        far, near = .060, .046 if i % 5 == 0 else .053
        made += [tube([(far * math.cos(a), far * math.sin(a) - .012, 0), (near * math.cos(a), near * math.sin(a) - .012, 0)], .0011 if i % 5 else .0017, INK, (x, y, .0825), 4)]
    a = math.radians(90 - at)
    made += [tube([(-.012 * math.cos(a), -.012 * math.sin(a) - .012, 0), (.055 * math.cos(a), .055 * math.sin(a) - .012, 0)], .0014, "#7d1d2a r0.5", (x, y, .086), 4), lathe([(0, 0), (.007, 0), (.006, .005), (0, .006)], BRASS, (x, y - .012, .083), FRONT, 12)]
    made += [cut_out(rounded(.045, .012, .002), .001, BRASS, (x, y - .040, .0825))]
    made += [lathe([(0, 0), (.006, 0), (.005, .004), (0, .005)], BRASS, (x + .083 * math.cos(b), y + .083 * math.sin(b), .096), FRONT, 8) for b in (.8, 2.35, 3.93, 5.5)]
    return made


def fuse(x, y):
    """A cartridge in two clips on a porcelain foot."""
    made = [cut_out(rounded(.055, .17, .008), .022, PORCELAIN, (x, y, .061), r=.004), lathe([(0, 0), (.013, 0), (.013, .028), (.0115, .03), (.0115, .09), (.013, .092), (.013, .12), (0, .12)], "#a35f3a r0.7", (x, y - .06, .092), sides=16)]
    for side in (-1, 1):
        made += [lathe([(.0135, 0), (.0145, 0), (.0145, .026), (.0135, .026)], COPPER, (x, y + side * .046 - .013, .092), sides=16), box((.03, .026, .02), (x, y + side * .046 - .013, .076), COPPER, r=.002), bolt(x, y + side * .073, .072, .007, BRASS)]
    return made


def panel():
    made = [box((.70, .98, .022), (0, -.45, .011), OAK, r=.005)] + [box((.05, .98, .03), (side * .325, -.45, .030), OAK, r=.006) for side in (-1, 1)] + [box((.60, .05, .03), (0, y, .030), OAK, r=.006) for y in (-.45, .48)]
    made += [box((.585, .86, .028), (0, -.39, .036), SLATE, r=.004)]
    made += [lathe([(0, 0), (.013, 0), (.011, .006), (0, .008)], BRASS, (sx * .265, y, .05), FRONT, 12) for sx in (-1, 1) for y in (-.36, .44)]
    made += dial(-.16, .335, 22) + dial(.16, .335, -14)
    # The knife switch: jaws above, hinges below, on copper bars with nuts
    for x in (-.045, .045):
        made += [box((.034, .008, .034), (x, -.004, .067), COPPER), cut_out(rounded(.034, .07, .004), .010, COPPER, (x, 0, .055), r=.002), cut_out(rounded(.034, .07, .004), .010, COPPER, (x, .19, .055), r=.002)]
        for side in (-1, 1):
            made += [box((.004, .042, .042), (x + side * .0105, -.02, .075), COPPER, r=.001), box((.004, .046, .040), (x + side * .0105, .165, .076), COPPER, r=.001, turn=(0, 0, side * -3))]
        made += [lathe([(0, -.022), (.006, -.022), (.006, .022), (0, .022)], STEEL, (x, 0, .098), (0, 0, 90), 10), bolt(x, .235, .055, .010, BRASS), bolt(x, -.045, .055, .010, BRASS)]
        made += [cut_out(rounded(.018, .10, .003), .006, COPPER, (x, .275, .053), r=.001), cut_out(rounded(.018, .20, .003), .006, COPPER, (x, -.14, .053), r=.001)]
    made += fuse(-.19, .10) + fuse(-.115, .10) + fuse(.19, .10)
    # The pilot lamp's socket, and three binding posts at the foot
    made += [lathe([(0, 0), (.032, 0), (.032, .012), (.022, .018), (.020, .040), (.016, .042), (0, .042)], PORCELAIN, (.12, .12, .05), FRONT, 20)]
    for x in (-.20, -.07, .07, .20):
        made += [lathe([(0, 0), (.014, 0), (.014, .006), (.007, .008), (.007, .018), (.012, .02), (.012, .034), (0, .036)], BRASS, (x, -.30, .05), FRONT, 12)]
    made += [cut_out(rounded(.24, .05, .004), .003, BRASS, (0, -.355, .0515), r=.001)]
    # Pipes for the wires, held by saddles, and a box where one leaves for the motor
    made += [tube([(0, .50, .03), (0, 2.25, .03)], .016, IRON, sides=12), box((.12, .12, .07), (0, -.60, .035), IRON, r=.012)] + [bolt(sx * .045, -.54 + sy * .045, .07, .006, BRASS) for sx in (-1, 1) for sy in (-1, 1)]
    made += [lathe([(.016, 0), (.023, .002), (.023, .035), (.016, .037)], IRON, (0, y, .03), sides=14) for y in (.51, 1.35, -.48)]
    made += [box((.09, .022, .006), (0, y, .012), IRON, r=.002) for y in (.95, 1.8)] + [box((.04, .024, .012), (0, y - .001, .044), IRON, r=.004) for y in (.95, 1.8)]
    made += [tube([(0, -.45, .03), (0, -.50, .03)], .016, IRON, sides=12), tube([(0, -.62, .03), (0, -1.12, .03), (0, -1.21, .06), (0, -1.21, .16)], .016, IRON, sides=12, smooth=3), tube([(0, -1.21, .15), (-.34, -1.21, .75), (-.55, -1.15, 1.0), (-.70, -1.0, 1.12)], .014, "#1b1a19 r0.8", sides=10, smooth=4)]
    return made


def lever():
    """Two copper blades and their handle, standing up from the hinge."""
    made = [cut_out([(-.006, -.012), (.006, -.012), (.008, 0), (.008, .20), (.004, .225), (-.008, .225)], .012, COPPER, (x, 0, 0), (0, 90, 0), r=.001) for x in (-.045, .045)]
    made += [box((.135, .024, .024), (0, .118, .016), INK, r=.005)] + [bolt(x, .130, .028, .006, BRASS) for x in (-.045, .045)]
    return made + [lathe([(0, 0), (.007, 0), (.007, .02), (.012, .028), (.017, .055), (.018, .085), (.013, .105), (0, .110)], INK, (0, .130, .026), FRONT, 18)]


# --- The wind reservoir ---------------------------------------------------------------------------

LID, FOOT = (3.0, 1.6), .34 # As in cathedral_pipes.py


def framed(wide, high, finish, panel_finish, at, turn, bars=1, rail=.09):
    """A frame with sunk panels, facing +Z, its foot at y = 0."""
    made = [box((wide, high, .012), (0, 0, -.012), panel_finish)]
    made += [box((wide, rail, .024), (0, y, 0), finish, r=.004) for y in (0, high - rail)]
    made += [box((rail, high - rail * 2, .024), (-wide / 2 + rail / 2 + (wide - rail) * i / (bars + 1), rail, 0), finish, r=.004) for i in range(bars + 2)]
    whole = join(made)
    whole.data.transform(whole.matrix_world)
    whole.matrix_world = Matrix.Translation(game(*at)) @ turned(*turn)
    bpy.context.view_layer.update()
    return whole


def trunk():
    w, d = LID
    made = [box((w + .12, .05, d + .12), (0, 0, 0), OLD, r=.008), box((w + .16, .035, d + .16), (0, FOOT - .035, 0), OLD, r=.01), box((w - .04, .3, d - .04), (0, .03, 0), HOLE)]
    for turn, wide, deep, bars in ((0, w, d, 3), (180, w, d, 3), (90, d, w, 1), (270, d, w, 1)):
        a = math.radians(turn)
        made += [framed(wide, FOOT - .085, DEAL, DEAL, (math.sin(a) * deep / 2, .05, math.cos(a) * deep / 2), (0, turn, 0), bars, .06)]
    for x in (-1.12, 1.12): # Brass buttons that hold the panels in
        made += [lathe([(0, 0), (.012, 0), (.012, .008), (0, .012)], BRASS, (x + s * .24, .20, d / 2 + .024), FRONT, 12) for s in (-1, 1)] + [ring(.026, .004, BRASS, (x, .175, d / 2 + .02), FRONT, 18)]
    for x in (-w / 2 - .12, w / 2 + .12): # Posts, braced, with an iron rod that guides the lid
        made += [box((.09, 1.80, .12), (x, 0, 0), OLD, r=.008), box((.10, .06, .62), (x, 0, 0), OLD, r=.008)]
        made += [box((.05, .52, .05), (x, .04, side * .25), OLD, r=.005, turn=(-side * 27, 0, 0)) for side in (-1, 1)]
        inner = x - .075 * (1 if x > 0 else -1)
        made += [tube([(inner, FOOT, 0), (inner, 1.80, 0)], .009, STEEL, sides=10)] + [bolt(inner, 1.78, .0, .016, BRASS, (0, 0, 0))]
    made += [box((w + .42, .11, .13), (0, 1.80, 0), OLD, r=.01)] + [lathe([(0, 0), (.013, 0), (.010, .012), (0, .014)], "#8a6a45 r0.7", (x * s, 1.855, .065), FRONT, 10) for x in (w / 2 + .10, w / 2 + .14) for s in (-1, 1)]
    return made


def lid():
    """The board that floats on the wind. y = 0 is its underside."""
    w, d = LID
    made = [box((w - .02, .022, d - .02), (0, .006, 0), DEAL)]
    made += [box((w + .03, .055, .11), (0, 0, side * (d / 2 - .045)), DEAL, r=.008) for side in (-1, 1)] + [box((.11, .055, d - .14), (x * (w - .09) / 6, 0, 0), DEAL, r=.006) for x in (-3, -1, 1, 3)]
    made += [box((w - .10, .008, .035), (0, -.004, side * (d / 2 + .0)), SEAM) for side in (-1, 1)]
    for x in (-3, -1, 1, 3): # Screws in the frame
        made += [lathe([(0, 0), (.008, 0), (.006, .003), (0, .004)], BRASS, (x * (w - .09) / 6 + dx, .055, side * (d / 2 - .045)), sides=8) for side in (-1, 1) for dx in (-.03, .03)]
    for x in (-w / 2 - .02, w / 2 + .02): # Iron eyes that run on the rods
        made += [box((.09, .012, .07), (x, .055, 0), IRON, r=.003), ring(.016, .006, IRON, (x + (.025 if x > 0 else -.025), .06, 0), (0, 0, 0), 16)]
    for i in range(8):
        x, z = ((i % 4) - 1.5) * .72, .33 if i < 4 else -.33
        made += weight(x, .028, z, 7 * math.sin(i * 5.1))
    return made


def weight(x, y, z, turn):
    """A cast iron weight with a ring to lift it by."""
    grey = "#3b3d41 r0.7 m0.5"
    block = cut_out([(-.17, 0), (.17, 0), (.17, .03), (.145, .095), (-.145, .095), (-.17, .03)], .20, grey, (0, .0, 0), r=.010)
    made = [block, cut_out(rounded(.20, .10, .02), .006, grey, (0, .096, 0), (-90, 0, 0), r=.002), ring(.032, .0065, IRON, (0, .118, 0), (90, 0, 0), 20), box((.022, .02, .03), (0, .094, 0), IRON, r=.004)]
    whole = join(made)
    whole.data.transform(whole.matrix_world)
    whole.matrix_world = Matrix.Translation(game(x, y, z)) @ turned(0, turn, 0)
    bpy.context.view_layer.update()
    return [whole]


def pleats():
    """The folding sides, a meter high, for the script to squeeze: thin boards with leather at every joint."""
    w, d = LID[0] - .06, LID[1] - .06
    made, folds, deep = [], 4, .13
    for i in range(folds):
        low, high = i / folds, (i + 1) / folds
        out, back = (0, deep) if i % 2 == 0 else (deep, 0)
        for turn, wide, far in ((0, w, d), (180, w, d), (90, d, w), (270, d, w)):
            at = lambda x, y, z: tuple(_spin(x, y, z, turn))
            half = wide / 2
            corners = [(-half + out, low, far / 2 - out), (half - out, low, far / 2 - out), (half - back, high, far / 2 - back), (-half + back, high, far / 2 - back)]
            made += [plate([at(*c) for c in corners], SKIN)]
            # The rib: a board that stops short of the corners, where the leather folds
            rib = [blend(corners, u, v) for u, v in ((.12, .14), (.88, .14), (.88, .86), (.12, .86))]
            lift = .010 # Toward the outside
            made += [plate([at(x, y, z + lift) for x, y, z in rib], "#a37c4f r0.75")]
            made += [plate([at(*a), at(*b), at(b[0], b[1], b[2] + lift), at(a[0], a[1], a[2] + lift)], "#8a6a45 r0.8") for a, b in zip(rib, rib[1:] + rib[:1])]
            if 0 < i: # Pale leather along each joint
                made += [tube([at(-half + out, low, far / 2 - out + .004), at(half - out, low, far / 2 - out + .004)], .012, SEAM, sides=6)]
        if 0 < i: # And at the corners
            made += [tube([(sx * (w / 2 - out), low - .10, sz * (d / 2 - out - (0 if out == 0 else 0))), (sx * (w / 2 - out), low + .10, sz * (d / 2 - out))], .010, SEAM, sides=6) for sx in (-1, 1) for sz in (-1, 1)] if out == 0 else []
    made += [box((w + .04, .02, .03), (0, y, side * d / 2), SEAM, r=.004) for y in (0, .98) for side in (-1, 1)]
    return made


def _spin(x, y, z, turn):
    a = math.radians(turn)
    return x * math.cos(a) + z * math.sin(a), y, -x * math.sin(a) + z * math.cos(a)


def blend(c, u, v):
    low = [a + (b - a) * u for a, b in zip(c[0], c[1])]
    high = [a + (b - a) * u for a, b in zip(c[3], c[2])]
    return tuple(a + (b - a) * v for a, b in zip(low, high))


def plate(corners, finish):
    mesh = bpy.data.meshes.new("plate")
    mesh.from_pydata([game(*c) for c in corners], [], [(0, 1, 2, 3)])
    return _flat(mesh, finish)


def _flat(mesh, finish):
    thing = bpy.data.objects.new("plate", mesh)
    bpy.context.collection.objects.link(thing)
    paint(thing, finish)
    bpy.context.view_layer.update()
    return thing


# --- The bellows, and a pipe ----------------------------------------------------------------------

def bellows_board():
    """The upper board of one bellows. Its hinge is at the origin and it reaches 1.9 m to +Z."""
    w, long = 1.0, 1.9
    made = [box((w - .02, .024, long - .02), (0, .03, long / 2), DEAL)] + [box((.10, .05, long), (side * (w / 2 - .05), .022, long / 2), DEAL, r=.007) for side in (-1, 1)] + [box((w - .20, .05, .11), (0, .022, z), DEAL, r=.006) for z in (.055, .67, 1.28, long - .055)]
    made += [box((.06, .012, .22), (side * .3, .071, .10), IRON, r=.003) for side in (-1, 1)] + [bolt(side * .3, .083, z, .010, STEEL, (0, 0, 0)) for side in (-1, 1) for z in (.05, .15)]
    made += [ring(.03, .007, IRON, (0, .10, 1.28), FRONT, 18), box((.10, .008, .06), (0, .072, 1.28), IRON, r=.002)]
    stone = box((.34, .15, .24), (0, .072, 1.60), "#b9b2a3 r0.95", r=.022, steps=3)
    modify(stone, "SUBSURF", levels=1, render_levels=1, subdivision_type="SIMPLE")
    return made + [rumple(stone, .022, .08, 3)]


def bellows_lever():
    """A long pole on its pivot, with an iron strap for the rope and a turned grip at the front."""
    made = [box((.055, .085, 2.0), (0, -.042, .18), OLD, r=.010), box((.07, .10, .09), (0, -.05, 0), IRON, r=.006), box((.066, .095, .04), (0, -.0475, -.78), IRON, r=.004), ring(.022, .006, IRON, (0, -.06, -.78), (0, 90, 90), 16)]
    made += [lathe([(0, -.21), (.014, -.21), (.021, -.19), (.019, -.10), (.024, -.04), (.024, .04), (.019, .10), (.021, .19), (.014, .21), (0, .21)], "#8a6a45 r0.45", (0, 0, 1.10), (0, 0, 90), 16)]
    return made + [lathe([(0, -.075), (.014, -.075), (.014, .075), (0, .075)], STEEL, (0, 0, 0), (0, 0, 90), 12)]


def pipe():
    """A pedal pipe of deal lying on its back, 2.9 m long, open at +X. y = 0 is its underside."""
    long, w, wall = 2.9, .38, .034
    made = [box((long, wall, w), (0, y, 0), DEAL, r=.004) for y in (0, w - wall)] + [box((long, w - wall * 2, wall), (0, wall, side * (w - wall) / 2), DEAL, r=.003) for side in (-1, 1)]
    made += [box((.05, w - wall * 2, w - wall * 2), (-.55, wall, 0), "#4a3826 r0.95")] # Its stopper, deep inside
    dark = [box((1.9, .004, w - wall * 2 - .004), (.45, y, 0), "#7d6040 r0.95") for y in (wall, w - wall - .004)] + [box((1.9, w - wall * 2 - .008, .004), (.45, wall + .004, side * (w / 2 - wall - .002)), "#7d6040 r0.95") for side in (-1, 1)]
    for one in dark:
        modify(one, "SUBSURF", levels=3, render_levels=3, subdivision_type="SIMPLE")
        tint(one, lambda at, color: color * (max(0.05, min(1.0, (at.x + .45) / 1.8)) ** 1.8))
    made += dark
    made += [box((.05, .02, w + .03), (x, w, 0), OLD, r=.003) for x in (-1.1, .2)] + [box((.40, .24, .02), (.95, .07, w / 2 + .008), OAK, r=.005), box((.30, .012, .012), (.95, .05, w / 2 + .012), HOLE)] # The mouth's cap
    foot = lathe([(0, 0), (.035, 0), (.045, .01), (.05, .10), (.055, .12), (0, .12)], OLD, (-long / 2 - .12, w / 2, 0), (0, 0, -90), 16)
    return made + [foot, cut_out(rounded(.15, .10, .004), .002, FACE, (.45, .20, w / 2 + .0015))]


# --- A book lying open ----------------------------------------------------------------------------

def leaf(side, wide, tall, thick, finish, lift=0.0):
    """The top page of one half, rounding down into the back. The page's picture lies on it once."""
    thing = sheet((wide, tall), finish, parts=(18, 3))
    crown = lambda t: thick * (1 - (1 - min(1, t * 3.2)) ** 2.4) + .006 * math.sin(t * math.pi) - .004 * t
    bend(thing, lambda p: Vector((side * (p.x + wide / 2) if side > 0 else side * (wide / 2 - p.x), .006 + lift + crown(abs((p.x + wide / 2) if side > 0 else (wide / 2 - p.x)) / wide), p.z)))
    layer = thing.data.uv_layers.new(name="UVMap")
    for corner in thing.data.loops:
        at = thing.data.vertices[corner.vertex_index].co
        layer.data[corner.index].uv = (at.x / wide if side > 0 else 1 + at.x / wide, .5 + at.y / tall)
    return thing


def book():
    wide, tall, thick = .168, .240, .021
    made = [cut_out(rounded(wide * 2 + .022, tall + .014, .006), .005, "#5a2a1c r0.75", (0, .0035, 0), (-90, 0, 0), r=.0015)]
    made += [leaf(-1, wide, tall, thick, "cathedral_leaf_left"), leaf(1, wide, tall, thick * .86, "cathedral_leaf_right")]
    edge = "#cdbb93 r0.95"
    for side, high in ((-1, thick), (1, thick * .86)): # The paper's edges, in a few loose steps
        for i in range(4):
            made += [box((wide * .93 - i * .0012, high / 4 * .94, tall - .002 * (i % 2)), (side * (wide * .535 - i * .0012), .006 + high / 4 * i, 0), edge)]
    made += [sheet((.007, tall * .62), "#7d1d2a r0.6", (.004, .0125, tall * .28), parts=(1, 8))]
    ribbon = made[-1]
    bend(ribbon, lambda p: Vector((p.x + .012 * math.sin(p.z * 14), p.y + (.0 if p.z < .045 else -(p.z - .045) * .28), p.z)))
    return made


if __name__ == "__main__":
    wanted = sys.argv[1:] or ["engine", "book"]
    if "engine" in wanted:
        start()
        nodes = {"blower": blower(), "wheel": wheel(), "pulley_fan": pulley(.075), "pulley_motor": pulley(.115), "panel": panel(), "lever": lever(), "trunk": trunk(), "lid": lid(), "pleats": pleats(), "bellows_board": bellows_board(), "bellows_lever": bellows_lever(), "pipe": pipe()}
        for name, things in nodes.items():
            if name not in ("pleats", "pipe"):
                shade(things, .10, .5, 16)
        made = {o.name: o for o in export("art/models/cathedral_engine/engine.glb", nodes)}
        views = {"blower": ((.6, 1.7, 3.6), (.05, .7, 0)), "panel": ((.35, .3, 1.7), (0, 0, 0)), "wheel": ((.3, .3, 1), (0, 0, 0)), "lever": ((.2, .2, .5), (0, .1, 0)), "trunk": ((1.5, 1.9, 4), (0, .8, 0)), "lid": ((1.2, 1.5, 2.8), (0, 0, 0)), "pleats": ((1.5, 1.3, 3.5), (0, .5, 0)), "bellows_board": ((1, 1.2, 3), (0, 0, 1)), "bellows_lever": ((1, .8, 2), (0, 0, .2)), "pipe": ((3, .7, .8), (.8, .15, 0))}
        if "--look" in sys.argv:
            for name, (at, to) in views.items():
                for other in made.values():
                    other.hide_render = other.name != name
                look(f"/tmp/engine/{name}.png", at, to)
    if "book" in wanted:
        start()
        export("art/models/cathedral_engine/book.glb", {"book": book()})
        if "--look" in sys.argv:
            look("/tmp/engine/book.png", (.1, .35, .4), (0, 0, 0))
