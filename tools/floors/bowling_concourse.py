#!/usr/bin/env python3
"""Level 8's concourse, workshop and office: writes data/props/bowling_concourse.json.

  tools/floors/bowling_concourse.py && scripts/generate

Fronts face +Z. The shoe wall's cubbies must agree with shoe_wall.gd.
"""
import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from floor_kit import *

TEAL, TANGERINE, CREAM, MUSTARD = "#1d6b6e r0.4", "#d4622a r0.4", "#efe2c6 r0.5", "#d9a030 r0.45"
OXBLOOD, CHARCOAL, BRASS, BLACK = "#5c1a1c r0.35", "#23211f r0.6", "#b08a3c r0.28 m1", "#141416 r0.5"
STEEL, PAPER, CARD, IRON = "#8d9296 r0.35 m0.9", "#efe8d6 r0.9", "#a8855a r0.95", "#3a3d40 r0.45 m0.7"
WARM = "#ffd9a0 r0.4 g1.6"
kinds = {}


def star(x, y, z, r, material, points=8, depth=0.01):
    out = []
    for i in range(points * 2):
        a = math.pi * i / points
        reach = r * 0.1 if i % 2 else r if i % 4 == 0 else r * 0.58
        out.append([math.sin(a) * reach, r + math.cos(a) * reach])
    return prism(out, depth, x, y - r, z, material)


def slab(w, h, r, depth, x, y, z, material, turn=None):
    """An upright panel with round corners."""
    out = []
    for cx, cy, start in ((w / 2 - r, h - r, 0), (-w / 2 + r, h - r, 90), (-w / 2 + r, r, 180), (w / 2 - r, r, 270)):
        out += arc(cx, cy, r, start, start + 90, 6)
    return prism(out, depth, x, y, z, material, turn)


def leg(x, z, high, lean_x=0, lean_z=0, top=0.022, y=0.0):
    """A tapered walnut leg with a brass foot. Leans are in degrees."""
    turn = [lean_z, 0, lean_x] if lean_x or lean_z else None
    return [lathe([[0.011, 0], [0.012, 0.05], [top, high], [0, high]], x, y, z, "bowling_walnut", sides=12, turn=turn),
            lathe([[0.0125, 0], [0.0135, 0.05], [0.0125, 0.0505]], x + math.sin(math.radians(lean_x)) * (high / 2 - 0.025), y - 0.0, z - math.sin(math.radians(lean_z)) * (high / 2 - 0.025), BRASS, sides=12, turn=turn)]


def clean(boxes):
    # Merging loses a turned or cut-out shape that comes before a box of the same material.
    boxes = sorted(boxes, key=lambda q: q.get("shape", "box") not in ("box", "cylinder"))
    return [{k: v for k, v in q.items() if v is not None} for q in boxes]


def add(kind, boxes, **more):
    kinds["bowling_" + kind] = prop(clean(boxes), **more)


# Shoe counter

def shoe_counter():
    q = [hit(4.5, 1.05, 0.7, 0, 0, 0), b(4.24, 0.1, 0.52, 0, 0, -0.02, CHARCOAL)]
    q += [b(3.86, 0.88, 0.05, 0, 0.1, 0.265, "#17575a r0.45")]
    q += [lathe([[0.0265, 0], [0.0265, 0.73], [0, 0.73]], (i - 26) * 0.0705, 0.165, 0.292, TEAL, sides=10) for i in range(53)]
    for side in (-1, 1):
        q += [b(0.32, 0.88, 0.68, side * 2.07, 0.1, 0, TANGERINE, r=0.1), star(side * 1.4, 0.55, 0.332, 0.19, BRASS), sph(0.05, 0.05, 0.02, side * 1.4, 0.53, 0.338, BRASS)]
    q += [b(3.86, 0.022, 0.03, 0, y, 0.316, BRASS) for y in (0.137, 0.9)]
    q += [slab(1.72, 0.46, 0.23, 0.02, 0, 0.32, 0.33, CREAM), slab(1.78, 0.52, 0.26, 0.012, 0, 0.29, 0.324, BRASS)]
    q += [b(4.5, 0.05, 0.77, 0, 1.0, 0, "bowling_walnut", r=0.02), b(4.42, 0.012, 0.7, 0, 0.989, 0, BRASS)]
    q += [b(1.3, 0.004, 0.34, 0.0, 1.049, 0.12, CREAM, r=0.0019), b(1.33, 0.002, 0.37, 0.0, 1.0495, 0.12, BRASS)]
    # Behind: shelves only the clerk sees.
    q += [b(3.86, 0.03, 0.56, 0, y, -0.03, "bowling_walnut") for y in (0.1, 0.53)] + [b(0.03, 0.88, 0.56, x, 0.1, -0.03, "bowling_walnut") for x in (-1.92, -0.65, 0.65, 1.92)]
    dice = random.Random(3)
    for shelf, y in ((-1.28, 0.56), (-1.28, 0.13), (0, 0.13)):
        x = shelf - 0.52
        while x < shelf + 0.44:
            tint = dice.choice((TEAL, TANGERINE, CREAM, MUSTARD))
            for level in range(dice.choice((1, 2, 2))):
                q += [b(0.19, 0.095, 0.32, x + 0.09, y + level * 0.123, -0.08, tint), b(0.196, 0.026, 0.326, x + 0.09, y + 0.095 + level * 0.123, -0.08, CREAM if tint != CREAM else TEAL)]
            x += 0.215
    # Lost and found
    q += [b(0.92, 0.02, 0.4, 1.28, 0.13, -0.06, CARD), b(0.92, 0.22, 0.012, 1.28, 0.13, -0.26, CARD), b(0.92, 0.22, 0.012, 1.28, 0.13, 0.14, CARD)]
    q += [b(0.012, 0.22, 0.4, 1.28 + s_ * 0.46, 0.13, -0.06, CARD) for s_ in (-1, 1)]
    q += [tube([[-0.36, 0.0, 0.02], [0.2, 0.2, -0.05], [0.32, 0.245, -0.07], [0.36, 0.22, -0.075], [0.355, 0.19, -0.075]], 0.012, "#2a1d14 r0.4", 1.28, 0.16, -0.06)]
    q += [tube([[-0.38, 0.0, -0.05], [0.12, 0.17, 0.05]], 0.032, "#16161a r0.9", 1.28, 0.17, -0.06, sides=7), tube([[-0.3, 0.02, 0.1], [0.34, 0.1, 0.08]], 0.03, "#1a1a20 r0.9", 1.28, 0.17, -0.1, sides=7)]
    q += [b(0.1, 0.03, 0.15, 1.5, 0.21, -0.12, OXBLOOD, r=0.014, turn=[0, 30, 8]), b(0.12, 0.02, 0.2, 1.08, 0.19, 0.0, "#4a5a78 r0.95", r=0.009, turn=[6, -20, 0])]
    # On the counter
    q += [lathe([[0.0, 0], [0.036, 0], [0.039, 0.095], [0.034, 0.095], [0.032, 0.01], [0, 0.01]], -1.04, 1.05, 0.05, TANGERINE, sides=18)]
    q += [tube([[0, 0, 0], [dx, 0.17, dz]], 0.0034, MUSTARD, -1.04 + dx * 0.4, 1.06, 0.05 + dz * 0.4, sides=6) for dx, dz in ((0.03, 0.01), (-0.028, 0.016), (0.006, -0.03), (-0.01, 0.03))]
    q += [b(0.2, 0.03, 0.3, -1.25, 1.05, 0.04, "bowling_walnut", r=0.008), b(0.165, 0.045, 0.265, -1.25, 1.066, 0.04, PAPER), b(0.166, 0.004, 0.05, -1.25, 1.108, -0.06, TEAL)]
    q += [lathe([[0.0, 0], [0.047, 0], [0.047, 0.008], [0.036, 0.014], [0.036, 0.018], [0, 0.018]], -0.78, 1.05, 0.14, BLACK)]
    q += [b(0.24, 0.012, 0.34, 0.86, 1.05, 0.1, STEEL, r=0.005), b(0.02, 0.05, 0.03, 0.75, 1.06, 0.22, STEEL)]
    add("shoe_counter", q, script="bowling/shoe_counter", models=[model("CashRegister_01", -1.66, 1.05, 0.02, yaw=180, only=["CashRegister_01_body"])])


COLUMNS, ROWS, CUBBY_WIDE, CUBBY_HIGH, CUBBY_LOW = 12, 8, 0.361, 0.2225, 0.44


def shoe_wall():
    q = [hit(4.5, 0.42, 0.4, 0, 0, 0), hit(4.5, 1.88, 0.34, 0, 0.42, -0.03), b(4.46, 0.07, 0.34, 0, 0, -0.02, CHARCOAL), b(4.5, 0.035, 0.42, 0, 0.405, 0, "bowling_walnut", r=0.008)]
    q += [b(4.44, 1.8, 0.014, 0, 0.44, -0.193, "#17575a r0.6"), b(4.46, 0.34, 0.36, 0, 0.07, -0.01, "bowling_walnut")]
    for i in range(6):
        x = (i - 2.5) * 0.735
        q += [b(0.72, 0.31, 0.02, x, 0.083, 0.178, TANGERINE if i % 2 else TEAL, r=0.006), b(0.2, 0.014, 0.018, x, 0.33, 0.196, BRASS, r=0.006)]
    for i in range(COLUMNS + 1):
        x = (i - COLUMNS / 2) * CUBBY_WIDE
        wide = 0.084 if i in (0, COLUMNS) else 0.016
        q += [b(wide, 1.79, 0.38, x + (0.034 if i == COLUMNS else -0.034 if i == 0 else 0), 0.44, 0, "bowling_walnut", r=0.004)]
    for j in range(ROWS + 1):
        q += [b(4.34, 0.018, 0.376, 0, CUBBY_LOW + j * CUBBY_HIGH - 0.009, -0.002, "maple")]
    q += [b(4.5, 0.075, 0.44, 0, 2.225, 0.01, "bowling_walnut", r=0.012), b(4.4, 0.012, 0.012, 0, 2.238, 0.232, BRASS), b(4.3, 0.012, 0.03, 0, 2.216, 0.205, WARM)]
    add("shoe_wall", q, script="bowling/shoe_wall")


def rate_board():
    q = [slab(1.66, 1.1, 0.06, 0.05, 0, 0, 0, "bowling_walnut"), b(1.54, 0.99, 0.01, 0, 0.055, 0.022, BRASS)]
    for side in (-1, 1):
        q += [tube([[side * 0.6, 1.08, -0.0], [side * 0.6, 1.2, 0.05], [side * 0.6, 1.24, 0.16]], 0.009, BRASS), lathe([[0, 0.06], [0.014, 0.06], [0.055, 0], [0.05, 0], [0.01, 0.05], [0, 0.05]], side * 0.6, 1.19, 0.17, TANGERINE)]
    add("rate_board", q, node={"scene": "res://game/props/bowling/office_rates.tscn", "at": [0, 0.55, 0.03]})


# Switches and loudspeakers

def light_panel():
    q = [hit(0.66, 0.2, 0.3, 0, 0, 0), prism([[-0.14, 0], [0.14, 0], [0.14, 0.05], [-0.1, 0.17], [-0.14, 0.17]], 0.62, 0, 0, 0, TEAL, turn=[0, -90, 0])]
    q += [prism([[-0.143, -0.002], [0.143, -0.002], [0.143, 0.054], [-0.1, 0.176], [-0.143, 0.176]], 0.02, x, 0, 0, "bowling_walnut", turn=[0, -90, 0]) for x in (-0.32, 0.32)]
    add("light_panel", q, script="bowling/pa_panel")


def pa_speaker():
    q = [b(0.34, 0.3, 0.13, 0, 0, 0.065, "bowling_walnut", r=0.02), b(0.29, 0.25, 0.01, 0, 0.025, 0.129, "#6b5a40 r0.95")]
    q += [b(0.29, 0.006, 0.008, 0, 0.045 + i * 0.034, 0.137, BRASS) for i in range(7)] + [star(0, 0.147, 0.144, 0.06, BRASS, depth=0.006)]
    add("pa_speaker", q, script="bowling/pa_speaker")


# Settee

SHELLS = "res://art/models/bowling/seats.glb"
SETTEE = [-74, -49, -24, 24, 49, 74]


def settee():
    q, seats, shells = [], [], []
    cx, cz, r = 0, -0.42, 1.27
    ring = [[cx + r * math.sin(math.radians(a)), 0.27, cz + r * math.cos(math.radians(a))] for a in range(-86, 87, 6)]
    q += [tube(ring, 0.028, "chrome", sides=10)]
    for i, a in enumerate(SETTEE):
        s_, c = math.sin(math.radians(a)), math.cos(math.radians(a))
        x, z = cx + r * s_, cz + r * c
        q += [cyl(0.05, 0.37, x, 0.02, z, "chrome"), lathe([[0, 0], [0.13, 0], [0.13, 0.008], [0.05, 0.026], [0.026, 0.03], [0, 0.03]], x, 0, z, "chrome")]
        q += [b(0.26, 0.016, 0.2, x, 0.385, z, CHARCOAL, r=0.006, turn=[0, a + 180, 0]), hit(0.36, 0.42, 0.36, x, 0, z), hit(0.4, 0.42, 0.12, x + s_ * 0.24, 0.42, z + c * 0.24)]
        shells.append({"scene": SHELLS, "only": ["tangerine" if i % 2 else "teal"], "at": [rn(x), 0, rn(z)], "turn": [0, a + 180, 0]})
        seats.append({"at": [rn(x), 0.43, rn(z)], "yaw": a + 180, "size": [0.5, 0.85, 0.52]})
    # A little table where a seventh seat would be.
    z = cz + r
    q += [cyl(0.05, 0.5, 0, 0.02, z, "chrome"), lathe([[0, 0], [0.13, 0], [0.13, 0.008], [0.05, 0.026], [0.026, 0.03], [0, 0.03]], 0, 0, z, "chrome")]
    q += [lathe([[0, 0], [0.18, 0], [0.19, 0.006], [0.19, 0.022], [0.182, 0.028], [0, 0.028]], 0, 0.52, z, CREAM, sides=32), lathe([[0.186, 0], [0.1935, 0.003], [0.1935, 0.019], [0.186, 0.022]], 0, 0.523, z, BRASS, sides=32), hit(0.34, 0.55, 0.34, 0, 0, z)]
    # The scorer's desk
    q += [hit(0.86, 0.8, 0.42, 0, 0, -0.92)]
    for side in (-1, 1):
        q += [dict(lathe([[0.012, 0], [0.024, 0.68], [0, 0.68]], side * 0.36, 0, -0.92 + dz, "bowling_walnut", sides=12), turn=[dz * 40, 0, side * 7]) for dz in (-0.12, 0.12)]
        q += [prism([[-0.21, 0], [0.21, 0], [0.21, 0.1], [-0.12, 0.17], [-0.21, 0.17]], 0.025, side * 0.43, 0.66, -0.92, "bowling_walnut", turn=[0, -90, 0])]
    q += [prism([[-0.2, 0], [0.2, 0], [0.2, 0.09], [-0.12, 0.155], [-0.2, 0.155]], 0.84, 0, 0.665, -0.92, TANGERINE, turn=[0, -90, 0])]
    q += [b(0.84, 0.012, 0.012, 0, 0.7, -0.716, BRASS)]
    q += [b(0.1, 0.004, 0.06, 0.34, 0.815, -1.06, BRASS)]
    # The scorer's seat
    q += [cyl(0.05, 0.4, 0, 0.02, -0.3, "chrome"), lathe([[0, 0], [0.15, 0], [0.15, 0.008], [0.05, 0.026], [0.026, 0.03], [0, 0.03]], 0, 0, -0.3, "chrome"), b(0.26, 0.016, 0.2, 0, 0.385, -0.3, CHARCOAL, r=0.006), hit(0.3, 0.42, 0.3, 0, 0, -0.3)]
    shells.append({"scene": SHELLS, "only": ["cream"], "at": [0, 0, -0.3], "turn": [0, 180, 0]})
    seats.append({"at": [0, 0.43, -0.3], "yaw": 180, "size": [0.48, 0.85, 0.5]})
    add("settee", q, script="bowling/seat_settee", models=shells, seats=seats)


# League room

def lockers():
    q = [hit(2.4, 1.9, 0.42, 0, 0, -0.01), b(2.34, 0.08, 0.38, 0, 0, -0.02, CHARCOAL), b(2.4, 0.035, 0.45, 0, 1.865, 0, "bowling_walnut", r=0.01)]
    inside = "#3f5a5a r0.6"
    q += [b(2.38, 1.79, 0.012, 0, 0.08, -0.212, inside)] + [b(2.38, 0.02, 0.41, 0, y, -0.01, inside) for y in (0.08, 0.96, 1.845)]
    q += [b(0.02, 1.785, 0.412, (i - 3) * 0.394, 0.08, -0.009, "#c9c2b2 r0.45") for i in range(7)]
    q += [b(2.384, 0.025, 0.012, 0, y, 0.193, "#c9c2b2 r0.45") for y in (0.08, 0.958, 1.842)]
    for row in range(2):
        for i in range(6): # A shelf and a hook in each
            x, y = (i - 2.5) * 0.394, 0.1 + row * 0.88
            q += [b(0.372, 0.008, 0.3, x, y + 0.7, -0.05, inside), tube([[0, 0.02, -0.02], [0, 0, 0], [0, 0.012, 0.02]], 0.004, "chrome", x, y + 0.665, -0.05, sides=6)]
    add("lockers", q, script="bowling/locker_bank")


def column(x, y, z, high, tint, wide=0.05):
    """A trophy's post: marble foot, walnut block, bright column, gold cap. Returns the height of its top."""
    return [b(wide * 2.6, 0.02, wide * 2.2, x, y, z, "marble_black", r=0.003), b(wide * 2.1, 0.045, wide * 1.8, x, y + 0.02, z, "bowling_walnut", r=0.004),
            lathe([[wide * 0.72, 0], [wide * 0.6, 0.008], [wide * 0.5, 0.012], [wide * 0.5, high - 0.014], [wide * 0.66, high - 0.008], [wide * 0.7, high], [0, high]], x, y + 0.065, z, tint, sides=16),
            lathe([[wide * 0.78, 0], [wide * 0.8, 0.007], [0, 0.007]], x, y + 0.065, z, GILT, sides=16), lathe([[wide * 0.76, 0], [wide * 0.8, 0.006], [0, 0.006]], x, y + 0.065 + high, z, GILT, sides=16)]


def cup(x, y, z, k=1.0):
    body = [[0.0, 0], [0.04, 0], [0.038, 0.01], [0.012, 0.03], [0.01, 0.05], [0.02, 0.06], [0.05, 0.085], [0.062, 0.12], [0.066, 0.165], [0.0635, 0.165], [0.058, 0.12], [0.04, 0.085], [0, 0.072]]
    q = [b(0.12 * k, 0.05 * k, 0.12 * k, x, y, z, "bowling_walnut", r=0.004), lathe([[r * k, h * k] for r, h in body], x, y + 0.05 * k, z, "#c9a24a r0.25 m0.9")]
    return q + [tube([[side * a * k, h * k, 0] for a, h in ((0.052, 0.09), (0.085, 0.1), (0.098, 0.13), (0.085, 0.155), (0.064, 0.152))], 0.0045 * k, "#c9a24a r0.25 m0.9", x, y + 0.05 * k, z, sides=7) for side in (-1, 1)]


GILT = "#c9a24a r0.25 m0.9"
FIGURES = "res://art/models/bowling/figures.glb"


def figure(who, x, y, z, yaw=0, scale=1.0):
    return {"scene": FIGURES, "only": [who], "at": [rn(x), rn(y), rn(z)], "turn": [0, yaw, 0], "scale": scale}


def trophy_case():
    q = [hit(2.4, 0.5, 0.44, 0, 0, 0), hit(2.4, 0.08, 0.44, 0, 2.02, 0), hit(0.05, 1.55, 0.44, -1.175, 0.5, 0), hit(0.05, 1.55, 0.44, 1.175, 0.5, 0), hit(2.4, 1.55, 0.03, 0, 0.5, -0.205)]
    for x in (-1.08, 1.08):
        for z in (-0.15, 0.15):
            q += leg(x, z, 0.16)
    q += [b(2.4, 0.36, 0.45, 0, 0.15, 0, "bowling_walnut", r=0.012), b(2.4, 0.075, 0.45, 0, 2.025, 0, "bowling_walnut", r=0.012), b(2.34, 1.54, 0.02, 0, 0.5, -0.205, "#17575a r0.95")]
    q += [b(0.035, 1.54, 0.43, side * 1.182, 0.5, 0, "bowling_walnut") for side in (-1, 1)]
    for i in range(3):
        q += [b(0.76, 0.27, 0.014, (i - 1) * 0.785, 0.19, 0.224, TANGERINE if i == 1 else CREAM, r=0.004), b(0.14, 0.014, 0.016, (i - 1) * 0.785, 0.39, 0.234, BRASS, r=0.005)]
    q += [b(2.33, 0.01, 0.34, 0, y, -0.02, "glass") for y in (1.03, 1.52)] + [b(2.33, 0.01, 0.004, 0, y, 0.151, "#9fd0c4 r0.1 g0.3") for y in (1.03, 1.52)]
    q += [b(2.33, 0.014, 0.02, 0, y, -0.185, BRASS) for y in (1.018, 1.508)]
    q += [b(2.33, 0.012, 0.06, 0, 0.508, 0.18, BRASS), b(2.33, 0.012, 0.06, 0, 2.013, 0.18, BRASS), b(2.2, 0.012, 0.05, 0, 2.012, 0.08, WARM)]
    m = []
    low, mid, top = 0.511, 1.041, 1.531
    q += column(-0.86, low, -0.03, 0.2, TANGERINE, 0.06) + column(-0.52, low, -0.05, 0.13, TEAL) + column(0.0, low, -0.05, 0.25, "#a8231e r0.3", 0.07) + column(0.82, low, -0.03, 0.17, TEAL, 0.055)
    m += [figure("man", -0.86, low + 0.272, -0.03, 25, 1.35), figure("silver_woman", -0.52, low + 0.202, -0.05, -20, 1.1), figure("woman", 0.0, low + 0.322, -0.05, 15, 1.5), figure("silver_man", 0.82, low + 0.242, -0.03, -30, 1.3)]
    q += [b(0.024, 0.17, 0.024, side * 0.075, low + 0.065, -0.05, GILT, r=0.004) for side in (-1, 1)] + [sph(0.032, 0.032, 0.032, side * 0.075, low + 0.23, -0.05, GILT) for side in (-1, 1)]
    q += cup(0.42, low, -0.04, 1.35) + cup(-0.95, top, -0.04, 0.8) + cup(0.93, mid, -0.05, 1.0)
    q += column(-0.98, mid, -0.05, 0.09, "#d9a030 r0.35", 0.045)
    m += [figure("silver_man", -0.98, mid + 0.161, -0.05, 20, 0.95)]
    for x, tint in ((-0.62, OXBLOOD), (-0.25, "bowling_walnut"), (0.12, TEAL)): # Plaques leaning on the back
        q += [slab(0.2, 0.26, 0.03, 0.016, x, top + 0.002, -0.13, tint, turn=[-9, 0, 0]), slab(0.15, 0.09, 0.01, 0.004, x, top + 0.03, -0.108, GILT, turn=[-9, 0, 0])]
        q += [star(x, top + 0.19, -0.131, 0.045, GILT, depth=0.006)]
    q += [lathe([[0, 0], [0.05, 0], [0.05, 0.01], [0.035, 0.022], [0, 0.022]], 0.52, top, -0.02, "marble_black"), sph(0.15, 0.15, 0.15, 0.52, top + 0.018, -0.02, "#1c1c22 r0.12", sides=28)]
    add("trophy_case", q, script="bowling/trophy_case", models=m)


def standings():
    q = [slab(1.7, 1.3, 0.05, 0.05, 0, 0, 0.025, "bowling_walnut"), b(1.58, 1.18, 0.006, 0, 0.06, 0.052, "#1f3f3f r0.98"), b(1.6, 0.01, 0.014, 0, 0.055, 0.054, BRASS), b(1.6, 0.01, 0.014, 0, 1.235, 0.054, BRASS)]
    q += [b(0.01, 1.18, 0.014, side * 0.795, 0.06, 0.054, BRASS) for side in (-1, 1)]
    q += [b(1.46, 0.012, 0.016, 0, 0.782 - i * 0.135, 0.06, BRASS) for i in range(4)] + [star(side * 0.7, 1.15, 0.058, 0.07, MUSTARD, depth=0.006) for side in (-1, 1)]
    add("standings", q, script="bowling/standings_board")


# Penny scale and popcorn

def penny_scale():
    q = [hit(0.36, 1.75, 0.2, 0, 0, -0.2), hit(0.42, 0.09, 0.64, 0, 0, 0)]
    q += [b(0.44, 0.07, 0.66, 0, 0.0, 0, TEAL, r=0.025), b(0.35, 0.014, 0.36, 0, 0.066, 0.1, BLACK, r=0.005)] + [b(0.012, 0.006, 0.33, (i - 4) * 0.038, 0.078, 0.1, "#2c2c2e r0.8") for i in range(9)]
    q += [b(0.36, 0.008, 0.37, 0, 0.066, 0.1, "chrome", r=0.003)]
    q += [slab(0.3, 1.02, 0.03, 0.15, 0, 0.06, -0.2, TEAL), slab(0.2, 0.86, 0.02, 0.156, 0, 0.14, -0.2, CREAM)]
    q += [b(0.012, 0.86, 0.012, side * 0.105, 0.14, -0.123, "chrome", r=0.004) for side in (-1, 1)]
    q += [star(0, 0.7, -0.12, 0.075, TANGERINE), star(0, 0.52, -0.12, 0.045, MUSTARD)]
    # The slot unit
    q += [b(0.26, 0.14, 0.1, 0, 1.04, -0.13, "chrome", r=0.02), b(0.006, 0.03, 0.004, -0.07, 1.115, -0.079, BLACK), b(0.1, 0.012, 0.006, 0.05, 1.09, -0.08, BLACK), b(0.115, 0.01, 0.045, 0.05, 1.076, -0.065, "chrome", r=0.004)]
    # The head
    q += [slab(0.5, 0.56, 0.24, 0.17, 0, 1.17, -0.2, TANGERINE), slab(0.46, 0.52, 0.225, 0.178, 0, 1.19, -0.2, "chrome")]
    q += [lathe([[0.2, 0], [0.205, 0.01], [0.205, 0.02], [0.192, 0.024], [0.19, 0.012], [0.19, 0]], 0, 1.436, -0.118, "chrome", sides=36, turn=[90, 0, 0])]
    q += [slab(0.36, 0.1, 0.05, 0.1, 0, 1.71, -0.2, CREAM), slab(0.38, 0.12, 0.06, 0.09, 0, 1.7, -0.2, BRASS)]
    add("penny_scale", q, script="bowling/scale_penny")


def popcorn():
    q = [hit(0.68, 0.86, 0.5, 0, 0, 0), hit(0.62, 0.8, 0.46, 0, 0.86, 0)]
    q += [b(0.66, 0.56, 0.48, 0, 0.28, 0, TANGERINE, r=0.02), b(0.7, 0.04, 0.52, 0, 0.83, 0, "chrome", r=0.01), b(0.56, 0.4, 0.01, 0, 0.36, 0.242, CREAM, r=0.004), star(0, 0.57, 0.25, 0.12, TEAL)]
    for side in (-1, 1): # Cart wheels
        x = side * 0.365
        q += [lathe([[0.2, -0.014], [0.215, -0.014], [0.215, 0.014], [0.2, 0.014], [0.2, -0.014]], x, 0.2, -0.06, BLACK, sides=28, turn=[0, 0, 90]), dict(cyl(0.06, 0.04, x, 0.195, -0.06, BRASS), turn=[0, 0, 90])]
        q += [b(0.008, 0.4, 0.014, x, 0.015, -0.06, BRASS, turn=[i * 45, 0, 0]) for i in range(4)]
        q += [cyl(0.03, 0.28, side * 0.27, 0, 0.18, "chrome")]
    q += [tube([[-0.36, 0, 0], [-0.43, 0.02, 0], [-0.43, 0.02, 0.3], [-0.43, 0.02, -0.3]][1:], 0.012, "chrome", 0, 0.76, 0)] + [tube([[-0.33, 0, z], [-0.43, 0.02, z]], 0.008, "chrome", 0, 0.76, 0) for z in (-0.2, 0.2)]
    # The glass case
    for sx in (-1, 1):
        for sz in (-1, 1):
            q += [b(0.022, 0.62, 0.022, sx * 0.31, 0.87, sz * 0.23, "chrome", r=0.005)]
    q += [b(0.006, 0.6, 0.44, side * 0.31, 0.88, 0, "glass") for side in (-1, 1)] + [b(0.6, 0.6, 0.006, 0, 0.88, 0.23, "glass"), b(0.6, 0.2, 0.004, 0, 0.88, -0.23, "glass")]
    q += [b(0.6, 0.02, 0.44, 0, 0.866, 0, STEEL)]
    q += [b(0.68, 0.05, 0.52, 0, 1.48, 0, TEAL, r=0.012), slab(0.66, 0.17, 0.05, 0.05, 0, 1.52, 0.2, TEAL), slab(0.7, 0.2, 0.06, 0.03, 0, 1.515, 0.19, CREAM), b(0.6, 0.1, 0.36, 0, 1.52, -0.02, TEAL, r=0.03)]
    q += [b(0.4, 0.01, 0.05, 0, 1.473, 0.1, WARM), cyl(0.014, 0.2, 0, 1.28, -0.02, "chrome")]
    # Bags waiting on the shelf at the side
    q += [b(0.2, 0.014, 0.34, 0.45, 0.83, 0, "chrome", r=0.005), hit(0.2, 0.2, 0.3, 0.45, 0.83, 0)]
    add("popcorn", q, script="bowling/snack_popcorn")


# Workshop

BLANKS = [("#c98a1c", 8), ("#c04a18", 10), ("#0f5054", 12), ("#4c0f14", 14), ("#0b0d1c", 16)] # As on the lanes


def drill_press():
    q = [hit(1.1, 0.86, 0.66, 0, 0, 0), hit(0.3, 1.0, 0.3, 0, 0.86, -0.18)]
    q += [b(1.1, 0.05, 0.68, 0, 0.8, 0, "maple", r=0.008), b(1.04, 0.09, 0.6, 0, 0.71, 0, "bowling_walnut")]
    q += [b(0.07, 0.72, 0.07, sx * 0.48, 0, sz * 0.27, "bowling_walnut", r=0.006) for sx in (-1, 1) for sz in (-1, 1)]
    q += [b(1.0, 0.03, 0.56, 0, 0.18, 0, "bowling_walnut")] + [b(1.0, 0.03, 0.02, 0, 0.23, z, "bowling_walnut") for z in (-0.12, 0.14)]
    for i, (tint, _) in enumerate(BLANKS): # Blanks on the rail below, undrilled
        q += [sph(0.216, 0.216, 0.216, (i - 2) * 0.222 * 0.9, 0.215, 0.01, tint + " r0.12", sides=26)]
    q += [b(0.42, 0.05, 0.46, 0, 0.85, 0, IRON, r=0.012), cyl(0.09, 0.95, 0, 0.88, -0.2, STEEL), lathe([[0.085, 0], [0.08, 0.04], [0.05, 0.06], [0, 0.06]], 0, 0.9, -0.2, IRON)]
    q += [b(0.2, 0.26, 0.42, 0, 1.52, -0.08, TEAL, r=0.05), b(0.21, 0.05, 0.43, 0, 1.63, -0.08, CREAM, r=0.02), cyl(0.15, 0.2, 0, 1.76, -0.18, IRON), cyl(0.16, 0.02, 0, 1.95, -0.18, STEEL)]
    q += [cyl(0.075, 0.12, 0, 1.44, 0.05, STEEL)]
    # Drill bits, a dust brush, a tin of plugs
    q += [b(0.2, 0.035, 0.07, -0.4, 0.85, -0.2, "bowling_walnut", r=0.005)] + [cyl(0.006 + i * 0.003, 0.05 + i * 0.008, -0.475 + i * 0.03, 0.885, -0.2, STEEL) for i in range(6)]
    q += [lathe([[0, 0], [0.045, 0], [0.045, 0.09], [0.047, 0.092], [0.047, 0.098], [0, 0.1]], 0.42, 0.85, -0.18, TANGERINE), b(0.14, 0.03, 0.035, 0.38, 0.852, 0.2, "maple", r=0.01, turn=[0, 25, 0]), b(0.09, 0.028, 0.03, 0.375, 0.85, 0.197, "#2a2622 r0.95", turn=[0, 25, 0])]
    add("drill_press", q, script="bowling/drill_press")


STOCK = "res://art/models/bowling/pinstock.glb"


def stock(which, x, y, z, yaw=0):
    return {"scene": STOCK, "only": [which], "at": [rn(x), rn(y), rn(z)], "turn": [0, yaw, 0]}


def pin_bench():
    q = [hit(1.7, 0.88, 0.62, 0, 0, 0)]
    q += [b(1.7, 0.055, 0.66, 0, 0.82, 0, "maple", r=0.008), b(1.62, 0.1, 0.56, 0, 0.72, 0, "bowling_walnut"), b(1.6, 0.03, 0.54, 0, 0.16, 0, "bowling_walnut")]
    q += [b(0.075, 0.74, 0.075, sx * 0.76, 0, sz * 0.26, "bowling_walnut", r=0.006) for sx in (-1, 1) for sz in (-1, 1)]
    q += [b(0.34, 0.1, 0.012, sx * 0.5, 0.715, 0.286, TEAL, r=0.004) for sx in (-1, 1)] + [b(0.1, 0.012, 0.016, sx * 0.5, 0.76, 0.298, BRASS, r=0.004) for sx in (-1, 1)]
    # The lathe that turns a pin on its side
    q += [b(0.78, 0.035, 0.2, 0, 0.875, 0.06, IRON, r=0.008), b(0.15, 0.24, 0.2, -0.36, 0.88, 0.06, TEAL, r=0.03), b(0.09, 0.2, 0.14, 0.33, 0.88, 0.06, TEAL, r=0.025), b(0.06, 0.02, 0.21, -0.36, 1.0, 0.06, CREAM, r=0.006)]
    q += [b(0.62, 0.02, 0.03, 0, 0.94, 0.19, STEEL, r=0.004)] + [cyl(0.018, 0.06, x, 0.89, 0.19, STEEL) for x in (-0.2, 0.2)]
    q += [dict(cyl(0.05, 0.1, -0.235, 0.96, 0.06, STEEL), turn=[0, 0, 90]), dict(cyl(0.034, 0.08, 0.24, 0.97, 0.06, STEEL), turn=[0, 0, 90]), dict(cyl(0.11, 0.014, 0.39, 1.023, 0.06, "chrome"), turn=[0, 0, 90])]
    # Paint, brushes and sandpaper
    for x, tint in ((0.52, "#f4f0e6 r0.25"), (0.64, "#b02a22 r0.25")):
        q += [lathe([[0, 0], [0.048, 0], [0.05, 0.004], [0.05, 0.1], [0.047, 0.104], [0.044, 0.1], [0.044, 0.086], [0, 0.086]], x, 0.875, 0.16, STEEL), cyl(0.086, 0.004, x, 0.961, 0.16, tint), b(0.03, 0.05, 0.002, x, 0.9, 0.211, PAPER)]
    q += [b(0.09, 0.012, 0.11, -0.62, 0.875 + i * 0.004, 0.18, tint, turn=[0, i * 11, 0]) for i, tint in enumerate(("#8a6a44 r1", "#a58050 r1", "#6e5236 r1"))]
    # A rack for finished ones, and a cardboard box of rejects under the bench
    q += [b(1.62, 0.02, 0.17, 0, 1.38, -0.2, "bowling_walnut", r=0.005), b(1.62, 0.12, 0.012, 0, 1.36, -0.285, "bowling_walnut")] + [b(0.03, 0.52, 0.03, sx * 0.79, 0.87, -0.27, "bowling_walnut") for sx in (-1, 1)] + [b(0.02, 0.1, 0.13, sx * 0.79, 1.28, -0.21, "bowling_walnut") for sx in (-1, 1)]
    m = [stock("finished", -0.44, 1.4, -0.2), stock("primed", 0.16, 1.4, -0.2), stock("sanded", 0.52, 1.4, -0.2), stock("bare", -0.4, 0.19, 0.05), stock("bare", 0.2, 0.19, -0.05, 180)]
    add("pin_bench", q, script="bowling/work_pin_bench", models=m)


def crate(x, y, z):
    q = [b(0.64, 0.014, 0.4, x, y, z, "maple")]
    for side in (-1, 1):
        q += [b(0.014, 0.085, 0.4, x + side * 0.315, y + h, z, "maple", r=0.003) for h in (0.014, 0.125, 0.235)]
        q += [b(0.03, 0.32, 0.03, x + side * 0.29, y, z + dz, "maple", r=0.003) for dz in (-0.18, 0.18)]
    q += [b(0.6, 0.07, 0.012, x, y + 0.014, z + 0.2, "maple", r=0.003), b(0.6, 0.085, 0.012, x, y + 0.235, z - 0.2, "maple", r=0.003), b(0.6, 0.085, 0.012, x, y + 0.02, z - 0.2, "maple", r=0.003)]
    return q


def frame(w, h, d, shelves, material=IRON):
    q = [hit(w, h, d, 0, 0, 0)] + [b(0.035, h, 0.035, sx * (w / 2 - 0.018), 0, sz * (d / 2 - 0.018), material) for sx in (-1, 1) for sz in (-1, 1)]
    return q + [b(w, 0.03, d, 0, y - 0.03, 0, "maple") for y in shelves] + [b(w - 0.06, 0.03, 0.012, 0, y - 0.065, d / 2 - 0.012, material) for y in shelves]


def pin_shelves():
    shelves = (0.16, 0.66, 1.16, 1.66)
    q = frame(2.0, 1.75, 0.48, shelves)
    m = []
    for i, (x, y) in enumerate(((-0.65, 0.16), (0.02, 0.16), (0.68, 0.16), (-0.65, 0.66), (0.02, 0.66))):
        q += crate(x, y, 0)
        m += [stock("crate", x, y + 0.012, 0.0)]
    m += [stock("finished", -0.62, 1.16, 0.04), stock("finished", 0.1, 1.16, -0.05), stock("finished", 0.66, 0.66, 0.05), stock("primed", 0.72, 1.16, 0.06)]
    for x, tint in ((-0.7, TEAL), (-0.3, CREAM), (0.12, TANGERINE), (0.62, CREAM)): # Boxes nobody has opened
        q += [b(0.34, 0.2, 0.34, x, 1.66, 0, CARD), b(0.342, 0.06, 0.342, x, 1.74, 0, tint), b(0.12, 0.07, 0.002, x, 1.67, 0.171, PAPER)]
    add("pin_shelves", q, models=m, merge=True)


def gear(x, y, z, r, teeth, material, depth=0.03):
    out = []
    for i in range(teeth):
        for part, k in ((0, 0.86), (0.25, 0.86), (0.36, 1), (0.64, 1), (0.75, 0.86)):
            a = math.tau * (i + part) / teeth
            out.append([math.cos(a) * r * k, r + math.sin(a) * r * k])
    return [prism(out, depth, x, y, z, material), dict(cyl(r * 0.5, depth + 0.02, x, y + r - depth / 2 - 0.01, z, STEEL), turn=[90, 0, 0])]


def parts_shelves():
    q = frame(1.5, 1.95, 0.42, (0.12, 0.62, 1.12, 1.55, 1.95))
    dice = random.Random(12)
    for i in range(24): # A cabinet of little drawers
        x, y = -0.51 + (i % 6) * 0.115, 1.13 + (i // 6) * 0.088
        q += [b(0.107, 0.08, 0.016, x + 0.06, y + 0.012, 0.16, "#d9cfb8 r0.5", r=0.003), b(0.05, 0.02, 0.002, x + 0.06, y + 0.05, 0.169, PAPER), sph(0.013, 0.013, 0.013, x + 0.06, y + 0.026, 0.172, BRASS, sides=8)]
    q += [b(0.72, 0.38, 0.32, -0.16, 1.12, -0.01, TEAL, r=0.006)]
    q += gear(0.42, 1.12, 0.02, 0.13, 18, STEEL) + gear(0.6, 1.12, -0.09, 0.09, 12, IRON)
    for i in range(3): # Belts, hung in loops
        cx, cz = -0.5 + i * 0.26, 0.09 - i * 0.02
        loop = [[math.cos(a) * 0.1, 0.17 + math.sin(a) * 0.16, math.sin(a * 2) * 0.02] for a in [math.tau * k / 22 for k in range(23)]]
        q += [tube(loop, 0.011, BLACK, cx, 0.62, cz, sides=6)]
    q += [lathe([[0, 0], [0.09, 0], [0.09, 0.02], [0.07, 0.03], [0.07, 0.05], [0.09, 0.06], [0.09, 0.08], [0, 0.08]], 0.3 + (i % 2) * 0.2, 0.62 + (i // 2) * 0.082, 0.02, (IRON, STEEL)[i % 2]) for i in range(4)]
    for x, y, tint in ((0.1, 0.62, MUSTARD), (0.62, 0.62, TEAL), (-0.62, 1.55, TANGERINE), (-0.48, 1.55, MUSTARD)): # Oil and wax
        q += [lathe([[0, 0], [0.055, 0], [0.057, 0.004], [0.057, 0.15], [0.05, 0.158], [0.02, 0.17], [0.016, 0.2], [0, 0.2]], x, y, 0.04, tint), dict(cyl(0.1155, 0.05, x, y + 0.06, 0.04, CREAM))]
    q += [b(0.3, 0.2, 0.3, -0.2, 1.55, 0, CARD), b(0.42, 0.14, 0.32, 0.36, 1.55, 0, CARD), b(0.24, 0.12, 0.26, 0.3, 1.69, 0, CARD, turn=[0, 12, 0]), b(0.14, 0.07, 0.002, -0.2, 1.6, 0.151, PAPER)]
    q += [b(0.5, 0.3, 0.34, -0.42, 0.12, 0, CARD), b(0.62, 0.07, 0.3, 0.3, 0.12, 0, IRON, r=0.01), sph(0.216, 0.216, 0.216, 0.12, 0.17, 0, "#23402e r0.15", sides=26), sph(0.216, 0.216, 0.216, 0.42, 0.17, 0.02, "#5a5550 r0.4", sides=26)]
    q += [b(0.2, 0.012, 0.3, 0.12, 0.13, 0.0, "#efe8d6 r0.95")]
    add("parts_shelves", q, script="bowling/work_parts")


def time_clock():
    q = [b(1.0, 0.86, 0.025, 0, 1.0, 0.012, "bowling_walnut", r=0.008)]
    q += [b(0.34, 0.5, 0.17, -0.27, 1.2, 0.11, TEAL, r=0.03), b(0.35, 0.03, 0.175, -0.27, 1.315, 0.11, "chrome", r=0.008), b(0.35, 0.03, 0.175, -0.27, 1.19, 0.11, "chrome", r=0.008)]
    q += [lathe([[0.135, 0], [0.138, 0.012], [0.128, 0.018], [0.124, 0.008], [0.124, 0]], -0.27, 1.525, 0.196, "chrome", sides=32, turn=[90, 0, 0]), b(0.12, 0.07, 0.05, -0.27, 1.225, 0.2, IRON, r=0.01), b(0.1, 0.008, 0.02, -0.27, 1.292, 0.205, BLACK)]
    for y in (1.12, 1.42): # Slotted racks: in and out
        q += [b(0.42, 0.24, 0.02, 0.22, y, 0.034, IRON)] + [b(0.086, 0.075, 0.012, 0.07 + i * 0.1, y, 0.058, IRON) for i in range(4)] + [b(0.008, 0.24, 0.032, 0.02 + i * 0.1, y, 0.04, STEEL) for i in range(5)]
    add("time_clock", q, script="bowling/clock_time")


def tool_board():
    q = [b(1.5, 1.05, 0.02, 0, 0, 0.01, "#b98a58 r0.9"), b(1.56, 0.035, 0.035, 0, -0.02, 0.016, "bowling_walnut", r=0.005), b(1.56, 0.035, 0.035, 0, 1.035, 0.016, "bowling_walnut", r=0.005)]
    q += [b(0.035, 1.09, 0.035, side * 0.765, -0.02, 0.016, "bowling_walnut", r=0.005) for side in (-1, 1)]
    add("tool_board", q, script="bowling/work_tools")


def wrench():
    kinds["bowling_wrench"] = prop([], script="bowling/work_wrench")


# Office

def office_desk():
    q = [hit(1.5, 0.76, 0.72, 0, 0, 0)]
    for x, lean in ((-0.66, -6), (0.66, 6)):
        for z, dip in ((-0.27, -6), (0.27, 6)):
            q += leg(x, z, 0.46, lean_x=lean, lean_z=-dip, top=0.026)
    q += [b(1.5, 0.035, 0.74, 0, 0.725, 0, "bowling_walnut", r=0.012), b(1.44, 0.012, 0.68, 0, 0.714, 0, BRASS)]
    q += [b(0.44, 0.28, 0.62, 0.48, 0.435, 0, "bowling_walnut", r=0.008), b(0.95, 0.1, 0.6, -0.22, 0.615, 0, "bowling_walnut", r=0.006), b(0.9, 0.24, 0.02, -0.2, 0.47, 0.29, "bowling_walnut")]
    q += [b(0.4, 0.115, 0.016, 0.48, 0.45, -0.312, TEAL, r=0.004), b(0.12, 0.012, 0.016, 0.48, 0.505, -0.324, BRASS, r=0.004)]
    q += [b(0.72, 0.006, 0.46, -0.12, 0.76, -0.08, "#2f4a3a r0.9")] + [b(0.05, 0.009, 0.46, -0.12 + side * 0.335, 0.76, -0.08, OXBLOOD, r=0.003) for side in (-1, 1)]
    q += [b(0.27, 0.022, 0.33, -0.12, 0.766, -0.08, "#2f6b4a r0.6", r=0.004), b(0.25, 0.018, 0.31, -0.12, 0.774, -0.078, PAPER)]
    q += [lathe([[0, 0], [0.036, 0], [0.038, 0.1], [0.034, 0.1], [0.032, 0.008], [0, 0.008]], -0.6, 0.76, 0.18, TEAL)] + [tube([[0, 0, 0], [dx, 0.16, dz]], 0.0035, tint, -0.6, 0.77, 0.18, sides=6) for dx, dz, tint in ((0.028, 0.01, MUSTARD), (-0.024, 0.018, OXBLOOD), (0.0, -0.028, MUSTARD))]
    q += [lathe([[0, 0], [0.09, 0], [0.095, 0.012], [0.085, 0.012], [0.08, 0.005], [0, 0.005]], -0.62, 0.76, 0.03, "#d9a030 r0.2")]
    add("office_desk", q, script="bowling/office_desk")


def office_safe():
    green = "#24382f r0.35"
    q = [hit(0.62, 0.86, 0.1, 0, 0, -0.26), hit(0.62, 0.1, 0.6, 0, 0, 0), hit(0.62, 0.1, 0.6, 0, 0.78, 0), hit(0.09, 0.86, 0.6, -0.27, 0, 0), hit(0.09, 0.86, 0.6, 0.27, 0, 0)]
    q += [b(0.62, 0.1, 0.6, 0, 0.06, 0, green, r=0.02), b(0.62, 0.1, 0.6, 0, 0.78, 0, green, r=0.02), b(0.62, 0.8, 0.09, 0, 0.07, -0.255, green, r=0.02)]
    q += [b(0.09, 0.8, 0.6, side * 0.265, 0.07, 0, green, r=0.02) for side in (-1, 1)]
    q += [b(0.45, 0.016, 0.42, 0, 0.44, -0.03, "#c9b48a r0.9"), b(0.45, 0.012, 0.42, 0, 0.158, -0.03, "#c9b48a r0.9"), b(0.45, 0.62, 0.01, 0, 0.16, -0.205, "#c9b48a r0.9")]
    q += [b(0.01, 0.62, 0.42, side * 0.217, 0.16, -0.03, "#c9b48a r0.9") for side in (-1, 1)]
    q += [lathe([[0, 0], [0.034, 0], [0.034, 0.05], [0.02, 0.06], [0, 0.06]], sx * 0.24, 0, sz * 0.22, IRON) for sx in (-1, 1) for sz in (-1, 1)]
    q += [b(0.5, 0.004, 0.003, 0, 0.84, 0.301, BRASS), b(0.5, 0.004, 0.003, 0, 0.1, 0.301, BRASS)]
    # What he kept
    q += [b(0.2, 0.24, 0.03, -0.08, 0.17, -0.12, "#a8855a r0.95", turn=[-8, 0, 0]), b(0.204, 0.012, 0.034, -0.08, 0.28, -0.12, "#e8dcc0 r0.9", turn=[-8, 0, 0])]
    q += [lathe([[0, 0], [0.05, 0], [0.052, 0.01], [0.052, 0.11], [0.044, 0.125], [0.04, 0.125], [0.047, 0.11], [0.047, 0.01], [0, 0.006]], 0.1, 0.17, 0.0, "glass"), lathe([[0, 0], [0.045, 0], [0.045, 0.075], [0, 0.082]], 0.1, 0.178, 0.0, "#9a9da0 r0.35 m0.9"), lathe([[0.046, 0], [0.047, 0.016], [0, 0.016]], 0.1, 0.293, 0.0, BRASS)]
    dice = random.Random(9)
    q += [dict(cyl(0.022, 0.0018, 0.1 + dice.uniform(-0.034, 0.034), 0.252 + dice.uniform(0, 0.012), dice.uniform(-0.034, 0.034), "#b9bcc0 r0.3 m1"), turn=[dice.uniform(-40, 40), 0, dice.uniform(-40, 40)]) for _ in range(16)]
    add("office_safe", q, script="bowling/safe_dial")


def framed(kind, w, h, scene):
    q = [b(w + 0.05, 0.03, 0.03, 0, y, 0.016, "bowling_walnut", r=0.006) for y in (0, h + 0.03)] + [b(0.03, h + 0.06, 0.03, side * (w / 2 + 0.015), 0, 0.016, "bowling_walnut", r=0.006) for side in (-1, 1)]
    q += [b(w, h, 0.006, 0, 0.03, 0.005, CREAM)] + [b(w + 0.004, 0.004, 0.006, 0, y, 0.022, BRASS) for y in (0.03, h + 0.026)] + [b(0.004, h, 0.006, side * w / 2, 0.03, 0.022, BRASS) for side in (-1, 1)]
    add(kind, q, node={"scene": f"res://game/props/bowling/{scene}.tscn", "at": [0, 0.03, 0.012]})


def framed_sheets():
    for name in ("league", "cosmic", "lounge", "while"):
        framed(f"poster_{name}", 0.6, 0.9, f"office_poster_{name}")
    framed("office_rules", 0.5, 0.64, "office_rules")
    kinds["bowling_office_rules"]["node"]["at"][1] = 0.35


for build in (penny_scale, popcorn, drill_press, pin_bench, pin_shelves, parts_shelves, time_clock, tool_board, wrench, office_desk, office_safe, framed_sheets, lockers, trophy_case, standings, shoe_counter, shoe_wall, rate_board, light_panel, pa_speaker, settee):
    build()
if __name__ == "__main__":
    wprops("bowling_concourse", kinds)
    print(len(kinds), "kinds")
