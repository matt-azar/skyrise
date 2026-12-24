"""Gus Lull's office at the Lull: a small warm room with too much in it, all of it counted.

The room is x 15 to 20, z -6 to 1.3. The door is in the south wall at x 17.5, and two windows look
east over the city. Gus sits with his back to the north wall, facing the door.
The safe is behind the fish, in the paneling behind his chair: 31 keys, licensed in 1928, 19 pounds of fish.
"""
import math
import random

from jazz_kit import *

S = "jazz_club/office/"
W, N, E, SOUTH = 15.1, -5.9, 19.85, 1.2 # Faces of the walls
PANEL, TRIM = WOOD, "#3a2216 r0.4"
OAK, OAK_DARK = "#7a4a28 r0.45", "#4a2a18 r0.5"
STEEL = "#4a5548 r0.5 m0.3"
PAPER, MANILA = "#e8dfc6 r0.9", "#c9a566 r0.9"
dice = random.Random(44)

PROPS = {}

# --- The desk. Its front is +Z, where Gus sits.

desk = [s(1.8, 0.045, 0.86, 0, 0.735, 0, OAK, 0.012), b(1.74, 0.03, 0.8, 0, 0.706, 0, OAK_DARK, 0.006)]
for side in (-1, 1):
    desk += [s(0.46, 0.66, 0.74, side * 0.62, 0.05, 0, OAK, 0.008), b(0.48, 0.05, 0.76, side * 0.62, 0, 0, OAK_DARK, 0.006)]
desk += [b(0.8, 0.5, 0.03, 0, 0.2, -0.33, OAK_DARK), b(0.76, 0.09, 0.02, 0, 0.61, 0.36, OAK, 0.004), b(0.12, 0.012, 0.014, 0, 0.65, 0.375, BRASS_PAINT, 0.004)]
desk += [b(1.68, 0.02, 0.014, 0, 0.66, -0.375, OAK_DARK), *[b(0.36, 0.5, 0.012, side * 0.62, 0.13, -0.374, OAK_DARK, 0.004) for side in (-1, 1)], *[b(0.3, 0.44, 0.014, side * 0.62, 0.16, -0.375, OAK, 0.006) for side in (-1, 1)]]
desk += [b(0.74, 0.006, 0.5, 0, 0.78, 0.12, "#1f4a36 r0.95", 0.003), *[b(0.05, 0.009, 0.5, side * 0.36, 0.78, 0.12, "#4a2418 r0.45", 0.003) for side in (-1, 1)]] # The blotter
desk += [b(0.36, 0.035, 0.03, 0.02, 0.78, -0.16, OAK_DARK, 0.006), *[lathe([[0, 0], [0.026, 0], [0.026, 0.03], [0.015, 0.036], [0, 0.036]], x, 0.8, -0.2, "#10131c r0.1", 14) for x in (-0.05, 0.05)], tube([[-0.13, 0.83, -0.16], [0.09, 0.822, -0.155]], 0.004, "#7a2a24 r0.3")]
desk += [b(0.2, 0.004, 0.28, 0.24 + 0.004 * k, 0.787 + 0.004 * k, -0.24, PAPER, turn=[0, dice.uniform(-5, 5), 0]) for k in range(7)] # A stack of bills
PROPS["jazz_office_desk"] = prop(desk, script=S + "desk")

# A swivel chair with a leather seat
chair = [lathe([[0, 0], [0.03, 0], [0.03, 0.26], [0, 0.26]], 0, 0.14, 0, IRON, 14), s(0.52, 0.05, 0.5, 0, 0.4, 0, OAK, 0.02), b(0.48, 0.055, 0.46, 0, 0.445, 0.0, "#5c2a1e r0.45", 0.024), hit(0.5, 0.4, 0.5, 0, 0, 0)]
for a in range(4):
    x, z = math.cos(math.radians(45 + 90 * a)), math.sin(math.radians(45 + 90 * a))
    chair += [tube([[0, 0.17, 0], [x * 0.16, 0.14, z * 0.16], [x * 0.3, 0.075, z * 0.3]], 0.02, OAK_DARK), sph(0.05, 0.05, 0.05, x * 0.3, 0.0, z * 0.3, IRON, 10)]
back = [[0.29 * math.cos(math.radians(t)), 0.76 + 0.0 * t, -0.27 * math.sin(math.radians(t))] for t in range(0, 181, 15)]
chair += [tube([[0.29, 0.7, 0.18], *back, [-0.29, 0.7, 0.18]], 0.024, OAK, sides=10), *[tube([[x * 0.8, 0.45, z * 0.8], [x, 0.75, z]], 0.012, OAK) for x, _, z in back[1:-1]], *[tube([[side * 0.25, 0.45, 0.14], [side * 0.29, 0.69, 0.16]], 0.013, OAK) for side in (-1, 1)]]
chair += [b(0.4, 0.15, 0.03, 0, 0.8, -0.29, OAK, 0.014)]
PROPS["jazz_office_chair"] = prop(chair, seats=[{"at": [0, 0.5, 0.02], "size": [0.55, 0.95, 0.55]}])

# --- What stands on the desk

adder = [b(0.24, 0.075, 0.3, 0, 0.012, 0, "#17191c r0.28 m0.3", 0.02), b(0.23, 0.08, 0.13, 0, 0.075, -0.08, "#17191c r0.28 m0.3", 0.025), b(0.2, 0.012, 0.15, 0, 0.082, 0.06, "#2a2d30 r0.5", 0.004, turn=[14, 0, 0])]
adder += [tube([[-0.1, 0.185, -0.1], [0.1, 0.185, -0.1]], 0.02, "#d8d0ba r0.8", sides=14), *[b(0.012, 0.06, 0.05, side * 0.108, 0.14, -0.1, IRON, 0.005) for side in (-1, 1)], *[lathe([[0, 0], [0.013, 0], [0.013, 0.012], [0, 0.012]], x, 0, z, "#0c0c0c r0.9", 10) for x in (-0.09, 0.09) for z in (-0.12, 0.12)], b(0.1, 0.018, 0.002, 0, 0.128, -0.0145, BRASS_PAINT)]
PROPS["jazz_office_adder"] = prop(adder, script=S + "adding_machine")
PROPS["jazz_office_tally"] = prop([lathe([[0, 0], [0.026, 0], [0.028, 0.004], [0.028, 0.018], [0.026, 0.022], [0, 0.022]], 0, 0, 0, NICKEL, 24), b(0.03, 0.002, 0.014, 0, 0.0215, 0.006, "#101010 r0.3")], script=S + "tally")
PROPS["jazz_office_count"] = prop([b(0.46, 0.016, 0.3, 0, 0, 0, "#3a1d1a r0.5", 0.004), *[b(0.205, 0.012, 0.27, side * 0.108, 0.014, 0, PAPER, 0.004) for side in (-1, 1)], b(0.008, 0.002, 0.34, 0.012, 0.0275, 0.03, "#8a2a24 r0.6")], script=S + "count")
phone = [lathe([[0, 0], [0.085, 0], [0.09, 0.008], [0.082, 0.03], [0.055, 0.06], [0.035, 0.095], [0.034, 0.11], [0, 0.112]], 0, 0, 0, BLACK, 26), b(0.022, 0.03, 0.05, -0.045, 0.1, 0, BLACK, 0.008), b(0.022, 0.03, 0.05, 0.045, 0.1, 0, BLACK, 0.008), tube([[0.0, 0.012, -0.08], [0.06, 0.004, -0.16], [0.02, 0.004, -0.24], [0.1, 0.004, -0.3]], 0.004, "#2a1c16 r0.8")]
PROPS["jazz_office_phone"] = prop(phone, script=S + "phone")
box_ = [b(0.27, 0.15, 0.15, 0, 0.008, 0, WOOD_LOOSE, 0.014), b(0.14, 0.09, 0.004, -0.05, 0.045, 0.0755, "#8a6a3a r0.9"), *[b(0.145, 0.006, 0.006, -0.05, 0.055 + 0.017 * k, 0.078, BRASS_PAINT) for k in range(5)], *[sph(0.012, 0.01, 0.012, x, 0, z, "#0c0c0c r0.9", 8) for x in (-0.11, 0.11) for z in (-0.055, 0.055)]]
PROPS["jazz_office_intercom"] = prop(box_, script=S + "intercom")

# --- The safe behind the fish. A paneled breast stands out from the wall, 0.34 deep, and the safe is in it.

SAFE_Y, SAFE_W, SAFE_H, DEEP = 1.36, 0.44, 0.38, 0.34
breast = [s(0.33, 3.6, DEEP, side * 0.385, 0, DEEP / 2, PANEL) for side in (-1, 1)]
breast += [s(SAFE_W, SAFE_Y - SAFE_H / 2, DEEP, 0, 0, DEEP / 2, PANEL), s(SAFE_W, 3.6 - SAFE_Y - SAFE_H / 2, DEEP, 0, SAFE_Y + SAFE_H / 2, DEEP / 2, PANEL)]
breast += [b(1.16, 0.14, DEEP + 0.03, 0, 0, DEEP / 2, TRIM, 0.01), b(1.18, 0.1, DEEP + 0.06, 0, 3.4, DEEP / 2, TRIM, 0.02), b(1.14, 0.05, DEEP + 0.03, 0, 0.92, DEEP / 2, TRIM, 0.012)]
breast += [b(w_, h_, 0.012, x, y, DEEP + 0.006, TRIM, 0.004) for w_, h_, x, y in ((0.9, 0.02, 0, 0.2), (0.9, 0.02, 0, 0.84), (0.02, 0.66, -0.45, 0.2), (0.02, 0.66, 0.45, 0.2), (0.9, 0.02, 0, 2.35), (0.9, 0.02, 0, 3.2), (0.02, 0.87, -0.45, 2.35), (0.02, 0.87, 0.45, 2.35))]
breast += [b(SAFE_W, SAFE_H, 0.02, 0, SAFE_Y - SAFE_H / 2, 0.02, "#1c211f r0.6 m0.4"), *[b(0.012, SAFE_H, DEEP - 0.02, side * (SAFE_W / 2 - 0.006), SAFE_Y - SAFE_H / 2, DEEP / 2, "#262c29 r0.6 m0.4") for side in (-1, 1)], *[b(SAFE_W, 0.012, DEEP - 0.02, 0, y, DEEP / 2, "#262c29 r0.6 m0.4") for y in (SAFE_Y - SAFE_H / 2, SAFE_Y + SAFE_H / 2 - 0.012)], b(SAFE_W - 0.02, 0.008, 0.24, 0, SAFE_Y + 0.02, 0.15, "#262c29 r0.6 m0.4")]
PROPS["jazz_office_breast"] = prop(breast, script=S + "safe")

# --- Round the walls

board = [b(0.98, 0.72, 0.022, 0, 0, 0.011, OAK, 0.004), *[b(1.02, 0.03, 0.035, 0, y, 0.0175, OAK_DARK, 0.006) for y in (-0.015, 0.705)], *[b(0.03, 0.72, 0.035, side * 0.495, 0, 0.0175, OAK_DARK, 0.006) for side in (-1, 1)]]
PROPS["jazz_office_keys"] = prop(board, script=S + "keys")

cabinet = [s(0.46, 1.32, 0.02, 0, 0, -0.29, STEEL), *[s(0.012, 1.32, 0.6, side * 0.224, 0, 0, STEEL) for side in (-1, 1)], s(0.46, 0.016, 0.6, 0, 1.304, 0, STEEL, 0.004), s(0.46, 0.06, 0.58, 0, 0, 0, "#2c332b r0.6"), hit(0.46, 1.32, 0.6, 0, 0, 0), *[b(0.436, 0.012, 0.56, 0, 0.06 + 0.311 * k, 0, "#2c332b r0.6") for k in range(1, 4)]]
PROPS["jazz_office_cabinet"] = prop(cabinet, script=S + "cabinet")

# The couch he sleeps on: buttoned leather, a blanket and a pillow
LEATHER_LOOSE = "#5a2c20 r0.42"
couch = [s(1.98, 0.14, 0.8, 0, 0.13, 0.02, "#4a2219 r0.5", 0.04), s(1.98, 0.56, 0.2, 0, 0.26, -0.32, LEATHER_LOOSE, 0.08), *[s(0.2, 0.36, 0.82, side * 0.9, 0.24, 0.01, LEATHER_LOOSE, 0.09) for side in (-1, 1)], *[b(0.79, 0.17, 0.64, side * 0.4, 0.26, 0.08, "#63322a r0.42", 0.05) for side in (-1, 1)]]
couch += [*[lathe([[0, 0], [0.022, 0], [0.034, 0.08], [0.036, 0.13], [0, 0.13]], x, 0, z, OAK_DARK, 12) for x in (-0.88, 0.88) for z in (-0.3, 0.34)], *[sph(0.024, 0.024, 0.012, -0.72 + 0.24 * k + (0.12 if r else 0), 0.55 + 0.12 * r, -0.221, "#3f1c15 r0.4", 8) for r in range(2) for k in range(7 - r)]]
couch += [b(0.06, 0.02, 0.8, 0.32, 0.43, 0.09, "#7a2f3a r0.95", 0.008), b(0.62, 0.05, 0.66, 0.44, 0.425, 0.09, "#33486a r0.95", 0.024), b(0.5, 0.045, 0.6, 0.46, 0.465, 0.07, "#3b5278 r0.95", 0.022, turn=[0, 5, 1])] # The blanket
PROPS["jazz_office_couch"] = prop(couch, script=S + "couch", seats=[{"at": [-0.28, 0.44, 0.1], "size": [0.6, 0.9, 0.7]}, {"at": [0.36, 0.5, 0.1], "size": [0.6, 0.9, 0.7]}])

side = [s(0.4, 0.025, 0.4, 0, 0.55, 0, OAK, 0.008), b(0.36, 0.02, 0.36, 0, 0.2, 0, OAK, 0.006), *[s(0.03, 0.55, 0.03, x, 0, z, OAK_DARK, 0.006) for x in (-0.17, 0.17) for z in (-0.17, 0.17)], b(0.22, 0.03, 0.15, 0.02, 0.22, 0, "#7a2a24 r0.8", 0.003), b(0.2, 0.025, 0.14, 0.0, 0.25, 0.01, "#2a3f5a r0.8", 0.003, turn=[0, 12, 0])]
memo = [b(0.3, 0.09, 0.22, 0, 0.575, -0.03, "#2b2622 r0.35", 0.02), b(0.28, 0.006, 0.2, 0, 0.664, -0.03, NICKEL, 0.003), b(0.12, 0.03, 0.012, 0.05, 0.6, 0.083, "#8a6a3a r0.9")]
PROPS["jazz_office_recorder"] = prop(side + memo, script=S + "recorder")
PROPS["jazz_office_periscope"] = prop([lathe([[0, 0], [0.16, 0], [0.165, 0.015], [0.1, 0.03], [0.05, 0.05], [0, 0.05]], 0, 0, 0, IRON, 24), s(0.05, 1.3, 0.05, 0, 0.04, 0, "none"), lathe([[0, 0], [0.024, 0], [0.024, 1.3], [0, 1.3]], 0, 0.04, 0, IRON, 14), lathe([[0.056, 0], [0.11, 0], [0.115, 0.012], [0.056, 0.02]], 0, 3.58, 0, BRASS_PAINT, 24)], script=S + "periscope")

typing = [s(0.86, 0.03, 0.46, 0, 0.66, 0, OAK, 0.008), *[s(0.04, 0.66, 0.04, x, 0, z, OAK_DARK, 0.006) for x in (-0.39, 0.39) for z in (-0.18, 0.18)], b(0.78, 0.06, 0.02, 0, 0.6, 0.19, OAK_DARK), *[b(0.105, 0.002, 0.065, 0.32 + dice.uniform(-0.004, 0.004), 0.69 + 0.0021 * k, 0.05, "#efe6cc r0.8", turn=[0, dice.uniform(-6, 6), 0]) for k in range(12)]]
typing += [b(0.36, 0.045, 0.34, -0.05, 0.69, 0.0, "#191c22 r0.3", 0.018), b(0.32, 0.07, 0.14, -0.05, 0.73, -0.09, "#191c22 r0.3", 0.025), b(0.28, 0.02, 0.15, -0.05, 0.732, 0.08, "#23262d r0.5", 0.006, turn=[13, 0, 0]), b(0.13, 0.014, 0.002, -0.05, 0.778, -0.019, BRASS_PAINT)]
PROPS["jazz_office_typewriter"] = prop(typing, script=S + "typewriter")

# A shelf of jars: everything in them has been counted
shelf = [s(1.0, 0.03, 0.27, 0, y, 0.14, OAK, 0.006) for y in (0.5, 0.95, 1.4, 1.85)] + [s(0.03, 1.88, 0.28, side * 0.5, 0, 0.14, OAK_DARK, 0.004) for side in (-1, 1)] + [s(1.0, 0.45, 0.27, 0, 0.03, 0.14, OAK, 0.006), *[b(0.46, 0.39, 0.012, side * 0.245, 0.06, 0.28, OAK_DARK, 0.004) for side in (-1, 1)], *[sph(0.024, 0.024, 0.02, side * 0.05, 0.25, 0.288, BRASS_PAINT, 10) for side in (-1, 1)], b(1.0, 1.88, 0.012, 0, 0, 0.006, OAK_DARK)]
x = -0.44
while x < 0.4: # Books of accounts
    w_ = dice.uniform(0.028, 0.05); h_ = dice.uniform(0.24, 0.31)
    shelf.append(b(w_, h_, 0.19, x + w_ / 2, 0.53, 0.13, dice.choice(["#5a1f1c r0.7", "#22324a r0.7", "#2c3d2c r0.7", "#4a3420 r0.7", "#1d1b1c r0.6"]), 0.004)); x += w_ + 0.002
PROPS["jazz_office_shelf"] = prop(shelf, script=S + "jars")

bar_ = [s(0.94, 0.03, 0.42, 0, 0.82, 0.22, OAK, 0.008), s(0.88, 0.76, 0.38, 0, 0.06, 0.21, WOOD, 0.006), b(0.9, 0.06, 0.4, 0, 0, 0.21, OAK_DARK, 0.004), *[b(0.41, 0.66, 0.014, side_ * 0.215, 0.11, 0.405, WOOD, 0.006) for side_ in (-1, 1)], *[b(0.34, 0.58, 0.006, side_ * 0.215, 0.15, 0.413, TRIM, 0.004) for side_ in (-1, 1)], *[sph(0.022, 0.022, 0.02, side_ * 0.035, 0.47, 0.418, BRASS_PAINT, 10) for side_ in (-1, 1)]]
bar_ += [b(0.44, 0.012, 0.28, -0.2, 0.85, 0.22, NICKEL, 0.02), b(0.42, 0.003, 0.26, -0.2, 0.861, 0.22, "#3a1f24 r0.4")]
PROPS["jazz_office_drinks"] = prop(bar_, script=S + "drinks")

PROPS["jazz_office_humidor"] = prop([b(0.28, 0.08, 0.2, 0, 0, 0, WOOD_LOOSE, 0.008), b(0.25, 0.004, 0.17, 0, 0.079, 0, "#c99a62 r0.8"), b(0.03, 0.02, 0.004, 0, 0.055, 0.101, BRASS_PAINT)], script=S + "humidor")
PROPS["jazz_office_calendar"] = prop([b(0.34, 0.5, 0.008, 0, -0.25, 0.006, "#22324a r0.7", 0.003), b(0.3, 0.018, 0.012, 0, 0.21, 0.014, BRASS_PAINT, 0.004)], script=S + "calendar")
clock = [lathe([[0, 0], [0.17, 0], [0.175, 0.02], [0.16, 0.045], [0.145, 0.05], [0.145, 0.03], [0, 0.03]], 0, 0, 0.0, OAK_DARK, 32, turn=[90, 0, 0]), lathe([[0, 0], [0.146, 0], [0.146, 0.002], [0, 0.002]], 0, 0, 0.031, "#efe6cc r0.5", 32, turn=[90, 0, 0])]
PROPS["jazz_office_clock"] = prop(clock, script=S + "clock")
fan = [lathe([[0, 0], [0.05, 0], [0.05, 0.02], [0.018, 0.03], [0.018, 0.36], [0.06, 0.38], [0.065, 0.41], [0, 0.41]], 0, -0.41, 0, BRASS_PAINT, 20), lathe([[0, 0], [0.09, 0.01], [0.11, 0.04], [0.11, 0.09], [0.07, 0.12], [0, 0.125]], 0, -0.52, 0, "#5a4326 r0.4 m0.6", 26)]
PROPS["jazz_office_fan"] = prop(fan, script=S + "fan")
rug = [b(2.9, 0.006, 2.0, 0, 0, 0, "#3a1420 r0.98"), *[b(w_, 0.0072, d_, 0, 0, 0, c) for w_, d_, c in ((2.76, 1.86, "#b98a52 r0.98"), (2.72, 1.82, "#18203f r0.98"), (2.3, 1.4, "#b98a52 r0.98"), (2.27, 1.37, "#5a1f2a r0.98"))]]
for k, q in enumerate(rug[1:]): q["size"][1] = rn(0.0068 + 0.0008 * k)
PROPS["jazz_office_rug"] = prop(rug)
basket = [lathe([[0.1, 0], [0.145, 0.3], [0.15, 0.31], [0.14, 0.31], [0.095, 0.01], [0, 0.01], [0, 0]], 0, 0, 0, "#8a6a42 r0.95", 20), hit(0.26, 0.3, 0.26, 0, 0, 0), *[sph(0.075, 0.06, 0.07, dice.uniform(-0.05, 0.05), 0.12 + 0.03 * k, dice.uniform(-0.05, 0.05), PAPER, 7) for k in range(5)]]
PROPS["jazz_office_basket"] = prop(basket, script=S + "basket")


# --- Too much of everything

def carton(w_, h_, d_, x_, y_, z_, turn=0):
    c = dice.choice(["#8a6a42 r0.95", "#7d6040 r0.95", "#94734a r0.95"])
    return [b(w_, h_, d_, x_, y_, z_, c, 0.004, turn=[0, turn, 0]), b(w_ + 0.012, 0.05, d_ + 0.012, x_, y_ + h_ - 0.045, z_, "#6e5236 r0.95", 0.004, turn=[0, turn, 0]), b(0.15, 0.075, d_ + 0.004, x_, y_ + h_ * 0.35, z_, PAPER, turn=[0, turn, 0])]


def books(x_, y_, z_, count, turn=0.0):
    made = []
    for k in range(count):
        h_ = dice.uniform(0.028, 0.05)
        made.append(b(dice.uniform(0.25, 0.31), h_, dice.uniform(0.2, 0.24), x_, y_, z_, dice.choice(["#5a1f1c r0.7", "#22324a r0.7", "#2c3d2c r0.7", "#4a3420 r0.7"]), 0.004, turn=[0, turn + dice.uniform(-9, 9), 0])); y_ += h_
    return made


PROPS["jazz_office_cartons"] = prop([*carton(0.42, 0.3, 0.32, -0.02, 0, 0, 3), *carton(0.4, 0.27, 0.31, 0.02, 0.3, 0, -5), *books(0.0, 0.57, 0.0, 3), hit(0.46, 0.65, 0.36, 0, 0, 0)])
PROPS["jazz_office_ledgers"] = prop([*books(-0.16, 0, 0, 11, 4), *books(0.18, 0, 0.02, 7, -8), hit(0.66, 0.42, 0.28, 0, 0, 0), lathe([[0, 0], [0.036, 0], [0.04, 0.085], [0.036, 0.085], [0.033, 0.01], [0, 0.01]], 0.18, 0.29, 0.0, "#efe6cc r0.3", 18)])
PROPS["jazz_office_hatbox"] = prop([lathe([[0, 0], [0.16, 0], [0.16, 0.14], [0.166, 0.14], [0.166, 0.18], [0, 0.182]], 0, 0, 0, "#c9b48a r0.8", 28), lathe([[0.1605, 0.05], [0.1615, 0.055], [0.1615, 0.075], [0.1605, 0.08]], 0, 0, 0, "#7a2a24 r0.7", 28), *books(0.02, 0.182, 0, 2, 20)])
radiator = [*[b(0.045, 0.6, 0.13, -0.42 + 0.07 * k, 0.09, 0.09, "#6b6a5c r0.45 m0.4", 0.02) for k in range(13)], *[tube([[-0.44, y_, 0.09], [0.44, y_, 0.09]], 0.02, "#6b6a5c r0.45 m0.4") for y_ in (0.16, 0.62)], *[b(0.03, 0.1, 0.1, x_, 0, 0.09, "#6b6a5c r0.45 m0.4", 0.006) for x_ in (-0.42, 0.42)], tube([[0.44, 0.16, 0.09], [0.53, 0.16, 0.09], [0.55, 0.12, 0.09], [0.55, 0, 0.09]], 0.015, COPPER_PAINT), lathe([[0, 0], [0.03, 0], [0.034, 0.012], [0, 0.02]], 0.55, 0.2, 0.09, "#2a1a12 r0.4", 14), hit(1.0, 0.7, 0.17, 0, 0, 0.09)]
PROPS["jazz_office_radiator"] = prop(radiator)
# A cork board: stubs, bills and slips, a red thread between two of them
cork = [b(0.84, 0.62, 0.014, 0, -0.31, 0.008, "#9a6c42 r1"), *[b(0.88, 0.03, 0.026, 0, y_, 0.013, OAK_DARK, 0.005) for y_ in (-0.33, 0.3)], *[b(0.03, 0.66, 0.026, side_ * 0.425, -0.33, 0.013, OAK_DARK, 0.005) for side_ in (-1, 1)]]
pins = []
for k in range(15):
    x_, y_ = -0.33 + 0.165 * (k % 5) + dice.uniform(-0.02, 0.02), 0.2 - 0.2 * (k // 5) + dice.uniform(-0.02, 0.02)
    if k == 7: continue # Where the readable one hangs
    w_, h_ = dice.choice([(0.1, 0.13), (0.12, 0.08), (0.075, 0.12), (0.09, 0.05)])
    cork += [b(w_, h_, 0.0015, x_, y_ - h_ / 2, 0.0165 + 0.0004 * (k % 3), dice.choice([PAPER, "#d9c58f r0.9", "#e6d3cf r0.9", "#c8d2cc r0.9"]), turn=[0, 0, dice.uniform(-6, 6)]), sph(0.011, 0.011, 0.011, x_, y_ + h_ / 2 - 0.018, 0.022, dice.choice(["#a03020 r0.3", "#c9b48a r0.3", "#22324a r0.3"]), 8)]
    cork += [b(w_ * dice.uniform(0.5, 0.8), 0.0025, 0.0006, x_, y_ - h_ / 2 + h_ * f, 0.018 + 0.0004 * (k % 3), "#5a5048 r0.9") for f in (0.25, 0.42, 0.59)]
    pins.append([x_, y_ + h_ / 2 - 0.014, 0.027])
cork += [tube([pins[1], pins[4]], 0.0012, "#a03020 r0.9", sides=5), tube([pins[4], pins[11]], 0.0012, "#a03020 r0.9", sides=5), tube([pins[11], pins[1]], 0.0012, "#a03020 r0.9", sides=5)]
PROPS["jazz_office_board"] = prop(cork)
PROPS["jazz_office_riser"] = prop([s(0.26, 3.6, 0.12, 0, 0, 0.06, GREEN), b(0.28, 0.12, 0.135, 0, 0, 0.0675, TRIM, 0.004)])


def place():
    DESK = 0.785
    props = [
        P("office_rug", "jazz_office_rug", 17.3, -2.35, 90), P("office_desk", "jazz_office_desk", 17.4, -3.4, 180), P("office_chair", "jazz_office_chair", 17.38, -4.22, 6),
        P("office_adder", "jazz_office_adder", 17.98, -3.42, 170, DESK), P("office_phone", "jazz_office_phone", 16.72, -3.28, 195, DESK), P("office_intercom", "jazz_office_intercom", 17.02, -3.12, 186, DESK),
        P("office_lamp", "bankers_lamp", 17.62, -3.1, 180, DESK), P("office_count", "jazz_office_count", 17.4, -3.52, 180, 0.788), P("office_tally", "jazz_office_tally", 17.76, -3.68, 200, DESK),
        P("office_breast", "jazz_office_breast", 17.4, N, 0), P("office_keys", "jazz_office_keys", 18.75, N, 0, 1.15),
        P("office_cabinet_1", "jazz_office_cabinet", W + 0.31, -5.62, 90, which="money"), P("office_cabinet_2", "jazz_office_cabinet", W + 0.31, -5.14, 90, which="people"),
        P("office_periscope", "jazz_office_periscope", W + 0.42, -3.55, 90), P("office_recorder", "jazz_office_recorder", W + 0.25, -2.12, 90), P("office_couch", "jazz_office_couch", W + 0.45, -0.82, 90),
        P("office_shelf", "jazz_office_shelf", E, -5.0, -90), P("office_typewriter", "jazz_office_typewriter", E - 0.24, -2.0, -90), P("office_stool", "jazz_office_perch", 18.95, -2.0, -90),
        P("office_drinks", "jazz_office_drinks", 19.25, SOUTH, 180), P("office_humidor", "jazz_office_humidor", 19.02, SOUTH - 0.2, 184, 0.852),
        P("office_visitor", "hotel_armchair", 16.75, -1.85, 172), P("office_coats", "hotel_coat_stand", 15.5, 0.8, 20), P("office_hat", "jazz_office_hat", 15.5, 0.8, 20, 1.72), P("office_basket", "jazz_office_basket", 18.55, -3.75, 0),
        P("office_calendar", "jazz_office_calendar", 16.45, SOUTH, 180, 1.55), P("office_clock", "jazz_office_clock", 17.5, SOUTH, 180, 2.55), P("office_fan", "jazz_office_fan", 17.4, -1.7, 0, 3.6),
        P("office_blinds_1", "office80_blinds", E, -3.3, -90, width=1.7, height=2.9, sill=0.35, tilt=25.0, color="#c9b48a r0.5"), P("office_blinds_2", "office80_blinds", E, -0.7, -90, width=1.7, height=2.9, sill=0.35, raised=0.45, tilt=0.0, color="#c9b48a r0.5"),
        paper("office_licence", 16.38, N + 0.012, 0, 1.6, "jazz_office/licence", standing=True, fixed=True), P("office_licence_frame", "jazz_office_licence_frame", 16.38, N, 0, 1.6),
        paper("office_fish_note", 17.12, -3.62, 176, 0.787, "jazz_office/fish_note"), paper("office_tag", 19.52, SOUTH - 0.17, 186, 0.853, "jazz_office/tray"),
        paper("office_calendar_note", 16.75, SOUTH - 0.012, 180, 1.3, "jazz_office/calendar_note", standing=True, fixed=True),
        # Real photographs, over the couch and round the walls
        P("office_photo_1", "jazz_picture", W, -1.5, 90, 1.72, picture="williams_home"), P("office_photo_2", "jazz_picture", W, -0.75, 90, 1.76, picture="street_deuces"), P("office_photo_3", "jazz_picture", W, 0.0, 90, 1.72, picture="catlett", tilt=2.5),
        P("office_photo_4", "jazz_picture", W, -4.3, 90, 1.7, picture="cole"), P("office_photo_5", "jazz_picture", 18.85, SOUTH, 180, 1.75, picture="record_shop"), P("office_poster", "jazz_picture", 15.62, SOUTH, 180, 1.75, picture="wpa_midnight", long=0.62),
        P("office_photo_6", "jazz_picture", 16.38, N, 0, 2.3, picture="tuesdays"), P("office_photo_7", "jazz_picture", 18.75, N, 0, 2.35, picture="mister"), P("office_photo_8", "jazz_picture", W, -1.1, 90, 2.4, picture="nicks"), P("office_photo_9", "jazz_picture", W, -0.35, 90, 2.38, picture="dancers"),
        P("office_ledgers", "jazz_office_ledgers", W + 0.17, -4.4, 90), P("office_cartons", "jazz_office_cartons", 19.6, -3.0, -88), P("office_cartons_2", "jazz_office_cartons", 19.6, -3.55, -93),
        P("office_hatbox", "jazz_office_hatbox", W + 0.3, -5.6, 90, 1.32), P("office_pile", "jazz_office_hatbox", 19.71, -5.0, 0, 1.88),
        P("office_radiator", "jazz_office_radiator", E, -0.62, -90), P("office_board", "jazz_office_board", E, -2.0, -90, 1.75), P("office_riser", "jazz_office_riser", E, 1.07, -90),
        paper("office_board_note", E - 0.021, -2.0, -90, 1.755, "jazz_office/board", standing=True, fixed=True),
    ]
    lights = [glow("office_light_fan", 17.4, -1.7, 2.85, 0.7, 5.0, BULB), glow("office_light_desk", 17.6, -3.2, 1.2, 0.5, 3.2, LAMP), glow("office_light_couch", 15.6, -0.8, 2.3, 0.45, 3.2, LAMP), glow("office_light_north", 17.4, -5.0, 2.6, 0.5, 3.6, LAMP), glow("office_light_drinks", 19.2, 0.6, 2.2, 0.35, 2.8, LAMP)]
    return {"props": props, "lights": lights}


PROPS["jazz_office_perch"] = prop([lathe([[0, 0], [0.16, 0], [0.17, 0.02], [0.165, 0.04], [0, 0.045]], 0, 0.44, 0, OAK, 24), hit(0.32, 0.46, 0.32, 0, 0, 0), *[tube([[0.19 * a, 0, 0.19 * c], [0.1 * a, 0.45, 0.1 * c]], 0.015, OAK_DARK) for a in (-0.75, 0.75) for c in (-0.75, 0.75)], b(0.21, 0.018, 0.018, 0, 0.18, 0.12, OAK_DARK), b(0.21, 0.018, 0.018, 0, 0.18, -0.12, OAK_DARK)], seats=[{"at": [0, 0.485, 0], "yaw": 180, "size": [0.4, 0.9, 0.4]}])
PROPS["jazz_office_hat"] = prop([lathe([[0.075, 0.0], [0.145, 0.004], [0.158, 0.014], [0.146, 0.012], [0.09, 0.008], [0.086, 0.07], [0.075, 0.105], [0.04, 0.095], [0, 0.09]], 0.1, 0, 0.1, "#4a4640 r0.95", 28), lathe([[0.0915, 0.01], [0.0885, 0.034]], 0.1, 0, 0.1, "#1c1a1c r0.6", 28)], script=S + "hat")
PROPS["jazz_office_licence_frame"] = prop([b(0.38, 0.46, 0.008, 0, -0.23, 0.004, OAK_DARK), *[b(0.38, 0.03, 0.024, 0, y, 0.012, "#2a1a12 r0.35", 0.005) for y in (-0.23, 0.2)], *[b(0.03, 0.46, 0.024, x_, -0.23, 0.012, "#2a1a12 r0.35", 0.005) for x_ in (-0.175, 0.175)]])

VIEWS = [
    {"name": "door", "at": [17.5, 1.67, 0.7], "yaw": 6, "pitch": -8}, {"name": "gus", "at": [17.4, 1.4, -4.6], "yaw": 180, "pitch": -12},
    {"name": "corner", "at": [19.0, 1.67, -0.2], "yaw": 52, "pitch": -8}, {"name": "north", "at": [17.9, 1.67, -1.9], "yaw": 5, "pitch": -6},
    {"name": "east", "at": [16.2, 1.67, -1.4], "yaw": -85, "pitch": -8},
]
