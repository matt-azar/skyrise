"""The alley behind the club: a street of clubs at night, built indoors on the 44th floor.

The lane runs east from the stage door to the neon sign, and a court opens to the north. Two of the
walls are only fronts. The ceiling is painted black, with bulbs for stars, and nobody hid the pipes.
Scripts are in game/props/jazz_club/alley/*.gd, sounds in tools/audio/jazz_alley.py and pictures in
tools/jazz_club/alley_art.py. The sign's tubes are in data/jazz_club/alley_sign.json.
"""
import random

from jazz_kit import *

S = "jazz_club/alley/"
FRONT, SKY, COBBLES = "jazz_alley_brick", "jazz_alley_sky", "jazz_alley_cobbles"
STONE, GROUT, SOOT = "#6d675f r0.9", "#4a4540 r0.95", "#17161a r0.9"
RUST, ZINC, TIN = "#4c3a30 r0.8 m0.3", "#6f7376 r0.5 m0.7", "#80868a r0.42 m0.8"
CRATE, SLAT, ROPE = "#7a5c3c r0.85", "#6a4e33 r0.9", "#a08a63 r0.95"
WARM, PAPER = "#ffc987 g1.5", "#d9ccaa r0.95"
MILK = "#f3eee0 r0.35"
dice = random.Random(44)


def rivets(points, z, r=0.012, mat=RUST):
    return [b(r, r, r * 0.7, x, y, z, mat, r * 0.3) for x, y in points]


def pipe(points, r, mat=ZINC, sides=10):
    return tube(points, r, mat, sides=sides)


def crate(w, h, d, x=0, y=0, z=0, yaw=0, slats=3, mat=CRATE, lid=False):
    """A slatted crate with corner posts. Its turn is about its own middle."""
    c, n = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
    put = lambda px, pz: (x + px * c + pz * n, z - px * n + pz * c)
    parts = [s(w - 0.03, h - 0.02, d - 0.03, x, y + 0.01, z, "#241a12 r1", turn=[0, yaw, 0])]
    tall = h / slats
    for k in range(slats):
        for side in (-1, 1):
            tone = dice.choice([mat, SLAT, "#84664a r0.85"])
            px, pz = put(0, side * (d / 2 - 0.008))
            parts.append(b(w, tall - 0.014, 0.016, px, y + k * tall + 0.007, pz, tone, turn=[0, yaw, 0]))
            px, pz = put(side * (w / 2 - 0.008), 0)
            parts.append(b(0.016, tall - 0.014, d - 0.034, px, y + k * tall + 0.007, pz, tone, turn=[0, yaw, 0]))
    for sx in (-1, 1):
        for sz in (-1, 1):
            px, pz = put(sx * (w / 2 - 0.02), sz * (d / 2 + 0.004))
            parts.append(b(0.045, h, 0.014, px, y, pz, SLAT, turn=[0, yaw, 0]))
    if lid:
        n_b = max(round(d / 0.11), 2)
        for k in range(n_b):
            px, pz = put(0, -d / 2 + d * (k + 0.5) / n_b)
            parts.append(b(w + 0.01, 0.014, d / n_b - 0.008, px, y + h - 0.004, pz, dice.choice([mat, "#84664a r0.85", SLAT]), turn=[0, yaw, 0]))
    return parts


def bricked(w, h, y=0, z=0.0):
    """A doorway or window filled with bricks, set back a little, under a stone lintel."""
    parts = [b(w, h, 0.03, 0, y, z, GROUT)]
    rows = round(h / 0.075)
    for k in range(rows):
        cx, shift = -w / 2, (k % 2) * 0.1
        while cx < w / 2 - 0.02:
            long = min((0.2 if cx > -w / 2 or not shift else 0.1), w / 2 - cx)
            parts.append(b(long - 0.011, h / rows - 0.011, 0.022, cx + long / 2, y + k * h / rows + 0.005, z + 0.013, dice.choice(["#5d3d34 r0.92", "#4f352e r0.92", "#6a463a r0.92", "#583a38 r0.92"])))
            cx += long
    return parts + [b(w + 0.24, 0.2, 0.12, 0, y + h, z + 0.02, STONE, 0.012)]


# --- Doors of other clubs

def club_door(paint, awning=None, number="", blind=False):
    parts = [s(1.0, 2.14, 0.05, 0, 0, 0.03, SOOT)]
    for side in (-1, 1):
        parts.append(s(0.11, 2.2, 0.13, side * 0.545, 0, 0.065, paint, 0.012))
    parts += [s(1.2, 0.13, 0.15, 0, 2.18, 0.075, paint, 0.012), b(1.34, 0.05, 0.2, 0, 2.31, 0.1, STONE, 0.01), s(1.2, 0.05, 0.3, 0, 0, 0.15, STONE, 0.012)]
    leaf, z = paint, 0.075
    parts.append(s(0.96, 2.1, 0.05, 0, 0.05, z - 0.01, leaf, 0.006))
    parts.append(b(0.94, 0.26, 0.012, 0, 0.09, z + 0.02, COPPER_PAINT if blind else RUST, 0.003)) # Kick plate
    for y, h in ((0.44, 0.62), (1.72, 0.32)):
        for side in (-1, 1):
            parts += [b(0.37, h, 0.012, side * 0.225, y, z + 0.016, SOOT, 0.003), b(0.33, h - 0.04, 0.018, side * 0.225, y + 0.02, z + 0.018, leaf, 0.008)]
    parts += [cyl(0.055, 0.045, 0.4, 1.02, z + 0.045, BRASS_PAINT, turn=[90, 0, 0]), b(0.05, 0.13, 0.008, 0.4, 0.97, z + 0.018, BRASS_PAINT, 0.003)]
    for y in (0.25, 1.05, 1.86):
        parts.append(cyl(0.022, 0.1, -0.475, y, z + 0.022, IRON))
    # The shade and its bracket, over the door.
    parts += [tube([[0, 2.42, 0.02], [0, 2.62, 0.05], [0, 2.7, 0.18], [0, 2.66, 0.3]], 0.011, IRON), lathe([[0.02, 0.1], [0.035, 0.09], [0.13, 0.0], [0.124, 0.0], [0.03, 0.08]], 0, 2.56, 0.3, IRON, 18), sph(0.055, 0.07, 0.055, 0, 2.545, 0.3, WARM, 10)]
    if awning:
        for k in range(10): # A scalloped canvas hood.
            c = awning if k % 2 else IVORY
            x = -0.675 + k * 0.15
            parts += [b(0.15, 0.012, 0.74, x, 2.62, 0.38, c, turn=[24, 0, 0]), prism([[-0.075, 0.16], [0.075, 0.16], [0.075, 0.05], [0.04, 0.005], [-0.04, 0.005], [-0.075, 0.05]], 0.01, x, 2.33, 0.71, c)]
    return parts


PROPS = {
    "jazz_alley_door": prop(club_door("#28443c r0.55"), script=S + "club_door"),
    "jazz_alley_door_plum": prop(club_door("#4a2436 r0.55"), script=S + "club_door"),
    "jazz_alley_door_blue": prop(club_door("#1d2c44 r0.5", blind=True), script=S + "club_door"),
}


# --- The stage door and its doorman

front = [b(0.12, 2.3, 0.1, side * 0.57, 0, 0.05, "#26312c r0.6", 0.01) for side in (-1, 1)] + [b(1.26, 0.14, 0.12, 0, 2.18, 0.06, "#26312c r0.6", 0.01), b(1.4, 0.05, 0.2, 0, 2.32, 0.1, STONE, 0.01)]
front += [b(0.86, 0.24, 0.05, 0, 2.5, 0.05, "#ece2c6 g0.5", 0.012), b(0.94, 0.03, 0.08, 0, 2.47, 0.05, IRON), b(0.94, 0.03, 0.08, 0, 2.74, 0.05, IRON), b(0.03, 0.27, 0.08, -0.455, 2.48, 0.05, IRON), b(0.03, 0.27, 0.08, 0.455, 2.48, 0.05, IRON)]
front += [tube([[0, 2.9, 0.0], [0, 3.12, 0.04], [0, 3.2, 0.22], [0, 3.14, 0.42]], 0.014, IRON), lathe([[0.03, 0.15], [0.05, 0.13], [0.2, 0.0], [0.192, 0.0], [0.04, 0.115]], 0, 3.0, 0.42, "#1f3a33 r0.35", 22), lathe([[0.19, 0.002], [0.04, 0.112]], 0, 2.999, 0.42, "#efe6d0 g0.6", 22), sph(0.075, 0.1, 0.075, 0, 2.985, 0.42, "#ffd9a0 g3", 12)]
PROPS["jazz_alley_stage_front"] = prop(front, script=S + "stage_bell")

shelf = [s(0.86, 0.035, 0.36, 0, 0.92, 0.18, "#5a4430 r0.7", 0.006), s(0.86, 0.02, 0.32, 0, 0.45, 0.17, "#5a4430 r0.75", 0.004)] + [s(0.045, 0.92, 0.045, x, 0, z, "#4a3828 r0.75") for x in (-0.4, 0.4) for z in (0.03, 0.32)]
shelf += [lathe([[0, 0], [0.04, 0], [0.045, 0.09], [0.04, 0.09], [0.036, 0.008], [0, 0.008]], x, y, z, c, 16) for x, y, z, c in ((0.18, 0.955, 0.12, "#e6dabd r0.3"), (0.27, 0.955, 0.2, "#7f9a92 r0.3"), (0.33, 0.955, 0.1, "#c98a5a r0.3"))] # Cups that don't match
shelf += [b(0.17, 0.24, 0.13, -0.3, 0.47, 0.17, "#a03a28 r0.4", 0.01), b(0.13, 0.1, 0.002, -0.3, 0.54, 0.236, "#ead9b0 r0.6"), lathe([[0, 0], [0.05, 0], [0.05, 0.1], [0.045, 0.1], [0.045, 0.01], [0, 0.01]], -0.12, 0.47, 0.16, TIN, 16), b(0.22, 0.05, 0.16, 0.16, 0.47, 0.17, "#2a3f5a r0.7", 0.004), b(0.2, 0.045, 0.15, 0.17, 0.52, 0.17, "#7a3428 r0.7", 0.004, turn=[0, 9, 0])]
shelf += [b(0.32, 0.4, 0.012, -0.02, 1.4, 0.02, "#8a7350 r0.8", 0.004)] # The mirror's board
PROPS["jazz_alley_doorman"] = prop(shelf, script=S + "hot_plate")

stool = [lathe([[0, 0], [0.17, 0], [0.18, 0.015], [0.18, 0.03], [0, 0.036]], 0, 0.6, 0, "#7a4a30 r0.5", 26, solid=True)]
for a in range(4):
    x, z = math.cos(math.radians(45 + 90 * a)), math.sin(math.radians(45 + 90 * a))
    stool.append(tube([[x * 0.2, 0, z * 0.2], [x * 0.125, 0.6, z * 0.125]], 0.016, "#5a3826 r0.6", sides=8))
for y, r in ((0.2, 0.178), (0.4, 0.155)):
    stool.append(tube([[r * math.cos(math.radians(30 * k)), y, r * math.sin(math.radians(30 * k))] for k in range(13)], 0.009, "#5a3826 r0.6", sides=6))
stool.append(hit(0.34, 0.6, 0.34, 0, 0, 0))
stool += [b(0.3, 0.03, 0.28, 0.0, 0.632, 0.0, "#4a5a48 r0.95", 0.014)] # A folded coat for a cushion
PROPS["jazz_alley_stool"] = prop(stool, seats=[{"at": [0, 0.66, 0], "size": [0.4, 0.75, 0.4]}])
PROPS["jazz_alley_sheet"] = prop([b(0.34, 0.46, 0.014, 0, 0, 0.01, "#6e4f34 r0.7", 0.003), b(0.12, 0.035, 0.02, 0, 0.425, 0.02, NICKEL, 0.005), b(0.02, 0.02, 0.03, 0, 0.47, 0.012, IRON)], script=S + "sign_sheet")


# --- Band cases

HIDE, TWEED = "#231c1a r0.6", "#6b5638 r0.9"
cases = [s(1.02, 0.2, 0.42, 0, 0, 0.24, TWEED, 0.05), b(1.03, 0.012, 0.43, 0, 0.1, 0.24, HIDE), s(0.82, 0.17, 0.36, -0.06, 0.2, 0.24, HIDE, 0.05)]
cases += [b(0.03, 0.05, 0.012, x, 0.08, 0.456, BRASS_PAINT, 0.003) for x in (-0.35, 0.35)] + [tube([[-0.07, 0.12, 0.455], [-0.05, 0.15, 0.49], [0.05, 0.15, 0.49], [0.07, 0.12, 0.455]], 0.009, HIDE)]
cases += [lathe([[0, 0], [0.3, 0], [0.31, 0.02], [0.31, 0.26], [0.3, 0.28], [0, 0.28]], 0.83, 0.02, 0.26, "#2c2523 r0.7", 34, turn=[90, 0, 0])] # A drum case, on its edge
cases += [hit(0.62, 0.62, 0.3, 0.83, 0.0, 0.26), lathe([[0.3105, 0], [0.316, 0.004], [0.316, 0.02], [0.3105, 0.024]], 0.83, 0.15, 0.26, "#574030 r0.6", 34, turn=[90, 0, 0])]
# A bass fiddle in its cloth, against the wall
bass = [(0, 0.03), (0.1, 0.0), (0.2, 0.01), (0.28, 0.06), (0.325, 0.14), (0.335, 0.24), (0.32, 0.36), (0.28, 0.47), (0.24, 0.56), (0.222, 0.65), (0.228, 0.74), (0.248, 0.83), (0.248, 0.92), (0.22, 1.0), (0.165, 1.07), (0.11, 1.13), (0.08, 1.2), (0.066, 1.3), (0.06, 1.72), (0.05, 1.81), (0.028, 1.85), (0.0, 1.86)]
outline = [[x, y] for x, y in bass] + [[-x, y] for x, y in reversed(bass[1:-1])]
lean = [-4, 0, 0]
cases += [prism(outline, 0.15, -0.98, 0.0, 0.17, "#2b2622 r0.75", turn=lean), prism([[x * 0.95, 0.025 + y * 0.973] for x, y in outline], 0.2, -0.98, 0.0, 0.17, "#332c26 r0.7", turn=lean), hit(0.6, 1.75, 0.24, -0.98, 0, 0.17)]
cases += [b(0.024, 0.06, 0.02, -0.98 + side * x, y, 0.172 - y * 0.07 + 0.09, BRASS_PAINT, 0.004) for side in (-1, 1) for x, y in ((0.305, 0.3), (0.205, 0.68), (0.225, 0.93))] + [tube([[-1.06, 0.72, 0.225], [-1.06, 0.735, 0.262], [-0.9, 0.735, 0.262], [-0.9, 0.72, 0.225]], 0.011, "#5a3a24 r0.6")]
PROPS["jazz_alley_cases"] = prop(cases, script=S + "band_cases")


# --- The fire escape. Its origin is on the ground at the wall, under the middle of the landing.

TOP = 2.6
IRONWORK = "#1f2426 r0.55 m0.5"
escape = [hit(3.0, 0.04, 1.15, 0, TOP - 0.04, 0.575)]
escape += [b(3.0, 0.05, 0.03, 0, TOP - 0.05, z, IRONWORK) for z in (0.03, 0.58, 1.135)] + [b(0.03, 0.05, 1.15, x, TOP - 0.05, 0.575, IRONWORK) for x in (-1.485, 1.485)]
escape += [b(0.022, 0.028, 1.1, -1.44 + 0.0686 * k, TOP - 0.029, 0.575, IRONWORK) for k in range(43)]
for z, a, c in ((1.13, -1.49, -1.3), (1.13, -0.7, 1.49)):
    for y in (0.5, 0.95):
        escape.append(b(c - a, 0.03, 0.02, (a + c) / 2, TOP + y, z, IRONWORK))
for x in (-1.485, 1.485):
    for y in (0.5, 0.95):
        escape.append(b(0.02, 0.03, 1.12, x, TOP + y, 0.57, IRONWORK))
    escape += [b(0.012, 0.95, 0.012, x, TOP, 0.1 + 0.16 * k, IRONWORK) for k in range(7)]
escape += [b(0.012, 0.95, 0.012, -0.6 + 0.149 * k, TOP, 1.13, IRONWORK) for k in range(14)]
escape += [b(0.035, 1.0, 0.035, x, TOP, 1.13, IRONWORK) for x in (-1.485, -1.3, -0.7, 1.485)]
escape += [hit(3.0, 1.0, 0.03, 0, TOP, 1.135), hit(0.03, 1.0, 1.15, -1.485, TOP, 0.575), hit(0.03, 1.0, 1.15, 1.485, TOP, 0.575)]
for x in (-1.3, 0, 1.3): # Brackets
    escape += [tube([[x, TOP - 0.06, 1.05], [x, TOP - 0.85, 0.02]], 0.018, IRONWORK, sides=6), b(0.07, 0.24, 0.02, x, TOP - 0.97, 0.01, IRONWORK)]
escape += [b(0.03, TOP - 0.02, 0.02, x, TOP, 0.13, IRONWORK) for x in (1.02, 1.38)] + [tube([[1.02, TOP + 0.28 * k + 0.2, 0.13], [1.38, TOP + 0.28 * k + 0.2, 0.13]], 0.009, IRONWORK, sides=6) for k in range(9)] # On up, to where the ceiling is
escape += [b(0.62, 0.012, 0.42, 1.2, 5.185, 0.24, "#22262b r0.8"), b(0.5, 0.01, 0.32, 1.2, 5.178, 0.24, "#14161a r0.9")]
# A window onto it, painted black from inside, and what somebody keeps out here
escape += [b(1.1, 1.5, 0.05, -0.15, TOP + 0.35, 0.0, STONE, 0.01), b(0.94, 1.32, 0.03, -0.15, TOP + 0.44, 0.02, "#0d0e12 r0.15"), b(0.04, 1.32, 0.045, -0.15, TOP + 0.44, 0.025, "#2c3b34 r0.6"), b(0.94, 0.05, 0.05, -0.15, TOP + 1.08, 0.025, "#2c3b34 r0.6"), b(1.2, 0.07, 0.2, -0.15, TOP + 0.28, 0.08, STONE, 0.012), b(0.012, 1.3, 0.008, 0.305, TOP + 0.45, 0.034, WARM)]
escape += crate(0.44, 0.38, 0.38, 0.5, TOP, 0.34, 0) + [b(0.42, 0.04, 0.36, 0.5, TOP + 0.38, 0.34, "#7a3a34 r0.95", 0.018)]
escape += [lathe([[0, 0], [0.07, 0], [0.09, 0.15], [0.1, 0.155], [0.1, 0.18], [0.08, 0.18], [0.078, 0.15], [0, 0.15]], x, TOP, z, "#96543a r0.85", 16) for x, z in ((-0.42, 0.16), (-0.18, 0.15))]
for px, pz, seed in ((-0.42, 0.16, 1), (-0.18, 0.15, 2)):
    r = random.Random(seed)
    for k in range(20): # Mint and a geranium
        a, o, h = r.uniform(0, 6.28), r.uniform(0.01, 0.1), r.uniform(0.0, 0.2)
        escape.append(b(0.05, 0.05, 0.003, px + math.cos(a) * o, TOP + 0.16 + h, pz + math.sin(a) * o, r.choice(["#3c5a38 r0.7", "#4c6e44 r0.7", "#2f4a30 r0.7"]) if seed == 1 or r.random() < 0.7 else CORAL, turn=[r.uniform(-60, 60), r.uniform(0, 360), 45]))
escape += [b(0.04, 0.09, 0.04, -1.3, 4.1, 0.03, IRON), tube([[-1.3, 4.15, 0.0], [-1.3, 4.17, 0.34]], 0.012, IRON)] # The clothesline's bracket
PROPS["jazz_alley_fire_escape"] = prop(escape, script=S + "fire_escape", seats=[{"at": [0.5, TOP + 0.42, 0.34], "size": [0.5, TOP + 0.6, 0.45]}])


# --- Things that stand about

can = [lathe([[0, 0], [0.2, 0], [0.205, 0.02], [0.225, 0.3], [0.232, 0.31], [0.232, 0.33], [0.227, 0.34], [0.245, 0.6], [0.255, 0.61], [0.25, 0.625], [0.238, 0.62], [0.215, 0.06], [0, 0.06]], 0, 0, 0, ZINC, 26)]
for k in range(18): # Ribs
    a = math.radians(20 * k)
    can.append(b(0.014, 0.52, 0.01, math.sin(a) * 0.233, 0.05, math.cos(a) * 0.233, "#5c6063 r0.55 m0.7", 0.004, turn=[2.4 * math.cos(a), 20 * k, -2.4 * math.sin(a)] if k % 9 == 0 else [0, 20 * k, 0]))
can += [tube([[side * 0.24, 0.5, -0.06], [side * 0.29, 0.47, -0.04], [side * 0.29, 0.47, 0.04], [side * 0.24, 0.5, 0.06]], 0.007, IRON, sides=6) for side in (-1, 1)] + [hit(0.48, 0.62, 0.48, 0, 0, 0)]
PROPS["jazz_alley_can"] = prop(can, script=S + "ash_can")

milk = [b(0.4, 0.02, 0.3, 0, 0, 0, SLAT)] + [b(0.4, 0.05, 0.014, 0, y, z, CRATE) for y in (0.06, 0.16) for z in (-0.145, 0.145)] + [b(0.014, 0.05, 0.29, x, y, 0, CRATE) for y in (0.06, 0.16) for x in (-0.195, 0.195)]
milk += [b(0.03, 0.22, 0.03, x, 0, z, SLAT) for x in (-0.18, 0.18) for z in (-0.13, 0.13)] + [hit(0.4, 0.22, 0.3, 0, 0, 0)]
PROPS["jazz_alley_milk"] = prop(milk, script=S + "milk_crate")
PROPS["jazz_alley_fish_crate"] = prop(crate(0.52, 0.34, 0.38, slats=3) + crate(0.46, 0.3, 0.36, 0.05, 0.34, 0.01, 8, 3), script=S + "sardine_crate")
PROPS["jazz_alley_crates"] = prop(crate(0.62, 0.46, 0.46, 0, 0, 0, 4, 4, lid=True) + crate(0.5, 0.4, 0.4, 0.66, 0, 0.03, -11, 3, lid=True) + crate(0.44, 0.34, 0.4, 0.1, 0.46, -0.01, -9, 3, lid=True),
                                  seats=[{"at": [0.66, 0.42, 0.05], "size": [0.5, 0.75, 0.44]}])
PROPS["jazz_alley_seat_crate"] = prop(crate(0.46, 0.42, 0.42, 0, 0, 0, 6, 3, lid=True) + [b(0.4, 0.035, 0.36, 0, 0.42, 0, "#38506a r0.95", 0.016)], seats=[{"at": [0, 0.455, 0], "size": [0.5, 0.75, 0.46]}])

post = [lathe([[0, 0], [0.19, 0], [0.2, 0.05], [0.17, 0.09], [0.15, 0.2], [0.13, 0.24], [0.125, 0.55], [0.14, 0.58], [0.14, 0.62], [0.075, 0.7], [0.06, 1.2], [0.052, 2.55], [0.075, 2.58], [0.075, 2.62], [0.05, 2.66], [0.045, 2.95], [0.09, 3.0], [0.1, 3.05], [0, 3.05]], 0, 0, 0, IRONWORK, 20)]
for k in range(8): # Flutes in the base
    a = math.radians(45 * k)
    post.append(b(0.03, 0.27, 0.012, math.sin(a) * 0.128, 0.26, math.cos(a) * 0.128, "#2a3134 r0.55 m0.5", 0.005, turn=[0, 45 * k, 0]))
post += [tube([[-0.24, 2.6, 0], [0.24, 2.6, 0]], 0.014, IRONWORK), sph(0.04, 0.04, 0.04, -0.25, 2.58, 0, IRONWORK, 8), sph(0.04, 0.04, 0.04, 0.25, 2.58, 0, IRONWORK, 8)]
post += [lathe([[0.085, 0], [0.16, 0.36], [0.155, 0.36], [0.08, 0.0]], 0, 3.05, 0, "#ffdca8 g1.5", 6), lathe([[0.18, 0.0], [0.17, 0.03], [0.06, 0.14], [0.03, 0.16], [0.03, 0.2], [0, 0.23]], 0, 3.41, 0, IRONWORK, 18)]
for k in range(6):
    a = math.radians(60 * k)
    post.append(tube([[math.cos(a) * 0.088, 3.05, math.sin(a) * 0.088], [math.cos(a) * 0.164, 3.41, math.sin(a) * 0.164]], 0.007, IRONWORK, sides=5))
post.append(hit(0.3, 2.6, 0.3, 0, 0, 0))
PROPS["jazz_alley_lamp_post"] = prop(post)

PROPS["jazz_alley_puddle"] = prop([], script=S + "puddle")
PROPS["jazz_alley_flat"] = prop([], script=S + "flat_picture")

gutter = [b(8.4, 0.012, 0.34, 0, 0.0, 0, "#24262a r0.4"), b(8.4, 0.03, 0.05, 0, 0, -0.195, STONE), b(8.4, 0.03, 0.05, 0, 0, 0.195, STONE)]
gutter += [b(0.5, 0.016, 0.4, 4.35, 0.004, 0, "#0c0d0f r0.9")] + [b(0.026, 0.03, 0.4, 4.13 + 0.063 * k, 0.004, 0, IRONWORK) for k in range(8)] + [b(0.52, 0.032, 0.03, 4.35, 0.004, z, IRONWORK) for z in (-0.2, 0.2)]
PROPS["jazz_alley_gutter"] = prop(gutter, script=S + "gutter")


# --- The step at the end, its awning, the rain and the sign. Origins at the wall, facing into the lane.

DEEP, HIGH_STEP = 0.95, 0.38
stoop = [s(1.7, HIGH_STEP, DEEP, 0, 0, DEEP / 2, STONE, 0.015), s(1.7, 0.19, 0.32, 0, 0, DEEP + 0.16, STONE, 0.015)]
stoop += bricked(1.1, 2.1, HIGH_STEP, 0.0) + [b(0.14, 2.1, 0.09, side * 0.62, HIGH_STEP, 0.03, "#30403a r0.7", 0.008) for side in (-1, 1)]
stoop += [b(0.5, 0.24, 0.02, 0, 1.78, 0.03, "#23334a r0.4", 0.004), b(0.03, 0.12, 0.03, 0.0, 1.3, 0.035, BRASS_PAINT, 0.01)] # The number, and a bell pull with nothing behind it
stoop += [tube([[0.8, HIGH_STEP, 0.1], [0.8, HIGH_STEP + 0.75, 0.1], [0.8, HIGH_STEP + 0.75, 0.85], [0.8, HIGH_STEP, 0.9]], 0.016, IRONWORK), b(0.36, 0.02, 0.24, 0.42, HIGH_STEP, 0.26, "#584a3a r1", 0.006)]
PROPS["jazz_alley_stoop"] = prop(stoop, script=S + "cat")

awning = []
for k in range(26): # Corrugated tin, one rib at a time
    x = -1.3 + 0.104 * k
    awning.append(tube([[x, 2.78, 0.02], [x, 2.5, 1.72]], 0.03, TIN, sides=6))
awning += [b(2.68, 0.012, 1.72, 0, 2.6, 0.87, "#5d6266 r0.5 m0.7", turn=[9.4, 0, 0]), b(2.7, 0.05, 0.04, 0, 2.43, 1.66, RUST), b(2.7, 0.06, 0.05, 0, 2.7, 0.03, RUST)]
for x in (-1.28, 1.28):
    awning += [b(0.03, 0.03, 1.66, x, 2.55, 0.85, RUST, turn=[9.4, 0, 0]), tube([[x, 1.95, 0.02], [x, 2.44, 1.5]], 0.014, RUST, sides=6)]
PROPS["jazz_alley_awning"] = prop(awning)

rain = [pipe([[-1.55, 1.2, 0.05], [-1.55, 4.86, 0.05], [-1.5, 4.95, 0.08], [-1.4, 4.96, 0.3], [-1.38, 4.96, 1.5]], 0.021, COPPER_PAINT)]
rain += [pipe([[-1.4, 4.96, z], [1.35, 4.96, z]], 0.017, COPPER_PAINT) for z in (0.45, 0.95, 1.45)] + [pipe([[-1.55, 0.02, 0.05], [-1.55, 1.2, 0.05]], 0.021, COPPER_PAINT), lathe([[0, 0], [0.034, 0], [0.036, 0.02], [0.036, 0.07], [0.03, 0.085], [0.03, 0.1], [0, 0.1]], -1.55, 1.16, 0.05, BRASS_PAINT, 14)]
rain += [b(0.05, 0.02, 0.03, -1.55, y, 0.02, IRON) for y in (0.4, 2.2, 3.4, 4.5)] + [b(0.02, 0.24, 0.02, x, 4.96, z, IRON) for x in (-0.7, 0.7) for z in (0.45, 1.45)]
rain += [lathe([[0, 0], [0.045, 0], [0.05, 0.012], [0.05, 0.03], [0, 0.03]], -1.55, 1.52, 0.075, BRASS_PAINT, 18, turn=[90, 0, 0])] # A gauge
PROPS["jazz_alley_rain"] = prop(rain, script=S + "rain")

frame = [b(3.7, 0.035, 0.035, 0, y, 0.12, IRONWORK) for y in (0.02, 0.9, 1.7)] + [b(0.035, 1.72, 0.035, x, 0.02, 0.12, IRONWORK) for x in (-1.82, -0.68, 0.66, 1.82)]
frame += [tube([[x, y, 0.12], [x, y, 0.0]], 0.012, IRONWORK, sides=6) for x in (-1.82, -0.68, 0.66, 1.82) for y in (0.04, 1.7)]
PROPS["jazz_alley_sign"] = prop(frame, script=S + "neon_sign")

panel = [s(0.6, 0.78, 0.16, 0, 1.0, 0.08, "#3a4442 r0.55 m0.4", 0.008), b(0.52, 0.7, 0.004, 0, 1.04, 0.163, "#14171a r0.8"), b(0.5, 0.44, 0.012, 0, 1.26, 0.168, "#c9bfa4 r0.6"), b(0.5, 0.012, 0.012, 0, 1.24, 0.172, "#b8924e r0.4 m0.8")]
panel += [pipe([[0.2, 1.78, 0.06], [0.2, 3.0, 0.06], [0.1, 3.1, 0.06]], 0.016), pipe([[-0.2, 1.0, 0.06], [-0.2, 0.02, 0.06]], 0.02), b(0.34, 0.26, 0.2, 0, 0.62, 0.1, "#2b2f33 r0.5 m0.5", 0.02)] + [b(0.02, 0.24, 0.012, -0.13 + 0.044 * k, 0.63, 0.204, IRON) for k in range(7)]
PROPS["jazz_alley_transformer"] = prop(panel, script=S + "transformer")

spare = crate(0.86, 0.26, 0.34, slats=2)[:-4] + [b(0.8, 0.03, 0.29, 0, 0.225, 0, "#b59a62 r1", 0.01)]
r = random.Random(9)
spare += [tube([[r.uniform(-0.38, 0.38), 0.25, r.uniform(-0.12, 0.12)], [r.uniform(-0.38, 0.38), 0.262, r.uniform(-0.12, 0.12)]], 0.0035, "#c9ae72 r1", sides=4) for _ in range(40)] # Straw
spare += [tube([[-0.34, 0.0, 0.36], [-0.42, 2.35, -0.16]], 0.013, "#a88854 r0.6", sides=8), b(0.05, 0.08, 0.03, -0.42, 2.34, -0.16, BRASS_PAINT, 0.008)] # The pole
PROPS["jazz_alley_spare"] = prop(spare, script=S + "spare_tube")


# --- Pipes, lines and pictures

steam = [pipe([[-0.9, 0.0, 0.08], [-0.9, 0.5, 0.08], [-0.86, 0.56, 0.08], [0.3, 0.6, 0.08], [0.42, 0.62, 0.1], [0.5, 0.7, 0.16], [0.53, 0.78, 0.2]], 0.045, "#8c8676 r0.8")]
steam += [lathe([[0.045, 0], [0.062, 0], [0.062, 0.03], [0.045, 0.03]], x, y, 0.08, RUST, 14, turn=[0, 0, 90]) for x, y in ((-0.5, 0.56), (0.12, 0.578))] + [b(0.02, 0.6, 0.02, x, 0, 0.04, RUST) for x in (-0.65, 0.2)]
steam += [pipe([[-0.2, 0.6, 0.08], [-0.2, 0.72, 0.08]], 0.014, BRASS_PAINT), hit(1.5, 0.75, 0.14, -0.2, 0, 0.08)]
PROPS["jazz_alley_steam"] = prop(steam, script=S + "steam")
PROPS["jazz_alley_stars"] = prop([], script=S + "stars")
PROPS["jazz_alley_line"] = prop([], script=S + "clothesline")
PROPS["jazz_alley_pennies"] = prop([], script=S + "pennies")
PROPS["jazz_alley_cornet"] = prop(crate(0.6, 0.56, 0.44, slats=4, lid=True) + [b(0.5, 0.012, 0.34, 0.0, 0.572, 0.0, "#5a2030 r0.95", 0.005)], script=S + "cornet")

window = [b(1.24, 1.5, 0.05, 0, 0, 0.0, STONE, 0.01), b(1.02, 1.3, 0.02, 0, 0.1, 0.02, "#f2b870 g0.75"), b(1.4, 0.08, 0.24, 0, -0.06, 0.1, STONE, 0.012), b(1.4, 0.12, 0.1, 0, 1.46, 0.04, STONE, 0.012)]
window += [b(0.045, 1.3, 0.05, x, 0.1, 0.035, "#3a3a34 r0.7") for x in (-0.51, 0, 0.51)] + [b(1.02, 0.05, 0.055, 0, y, 0.035, "#3a3a34 r0.7") for y in (0.08, 0.72, 1.38)]
window += [lathe([[0, 0], [0.05, 0], [0.065, 0.1], [0.055, 0.1], [0, 0.09]], 0.42, 0.02, 0.14, "#96543a r0.85", 14)]
PROPS["jazz_alley_window"] = prop(window, script=S + "window")

hoarding = [b(3.3, 0.06, 0.05, 0, y, 0.03, SLAT) for y in (0.12, 1.2, 2.3)] + [s(0.2, 2.42, 0.025, -1.57 + 0.209 * k, 0.03, 0.065, dice.choice(["#4a3a2a r0.95", "#53412f r0.95", "#443526 r0.95"])) for k in range(16)]
PROPS["jazz_alley_hoarding"] = prop(hoarding, script=S + "bills")


# --- A delivery bicycle on its stand, along X, its front to +X

def wheel_still(x, y, r, z=0.0):
    ring = [[x + r * math.cos(math.radians(15 * k)), y + r * math.sin(math.radians(15 * k)), z] for k in range(25)]
    return ring


PAINT = "#23413a r0.4 m0.2"
bike = [tube([[0.42, 0.78, 0], [0.5, 0.52, 0], [0.6, 0.33, 0]], 0.014, PAINT), tube([[0.40, 0.72, 0], [-0.12, 0.72, 0]], 0.015, PAINT), tube([[0.43, 0.66, 0], [-0.04, 0.3, 0]], 0.016, PAINT), tube([[-0.04, 0.3, 0], [-0.14, 0.84, 0]], 0.015, PAINT)]
bike += [tube([[-0.04, 0.3, z * 0.6], [-0.52, 0.33, z]], 0.009, PAINT) for z in (-0.05, 0.05)] + [tube([[-0.12, 0.7, z * 0.4], [-0.52, 0.33, z]], 0.008, PAINT) for z in (-0.05, 0.05)] + [tube([[0.46, 0.66, z], [0.6, 0.33, z]], 0.01, PAINT) for z in (-0.045, 0.045)]
bike += [tube([[0.40, 0.76, 0], [0.38, 0.98, 0]], 0.012, NICKEL), tube([[0.2, 0.96, -0.29], [0.3, 1.0, -0.24], [0.4, 0.99, -0.1], [0.4, 0.99, 0.1], [0.3, 1.0, 0.24], [0.2, 0.96, 0.29]], 0.011, NICKEL), *[tube([[0.12, 0.945, z], [0.24, 0.975, z * 0.94]], 0.017, "#1a1512 r0.7") for z in (-0.3, 0.3)]]
bike += [b(0.28, 0.05, 0.17, -0.17, 0.85, 0, "#4a2e20 r0.45", 0.024), b(0.12, 0.04, 0.06, 0.0, 0.855, 0, "#4a2e20 r0.45", 0.018)] + [tube([[-0.24, 0.8, z], [-0.24, 0.845, z]], 0.02, NICKEL) for z in (-0.05, 0.05)]
# A name plate in the frame, a carrier and its basket
bike += [prism([[-0.2, 0.28], [0.17, 0.28], [0.17, 0.2], [-0.12, 0.0]], 0.012, 0.18, 0.42, 0, "#1b2a45 r0.45"), b(0.46, 0.02, 0.38, 0.68, 0.72, 0, IRON), *[tube([[0.62, 0.33, z * 0.4], [0.86, 0.72, z]], 0.008, IRON) for z in (-0.15, 0.15)]]
wicker = "#8f6b3e r0.95"
for k in range(9): # The basket, in hoops
    y, w, d = 0.75 + 0.032 * k, 0.21 + 0.004 * k, 0.17 + 0.004 * k
    bike.append(tube([[0.68 - w, y, -d], [0.68 + w, y, -d], [0.68 + w, y, d], [0.68 - w, y, d], [0.68 - w, y, -d]], 0.0165, wicker if k % 2 else "#7c5b34 r0.95", sides=5))
bike += [b(0.4, 0.015, 0.32, 0.68, 0.735, 0, "#6d5230 r1"), b(0.2, 0.2, 0.2, 0.6, 0.75, 0.03, "#b08c5a r0.95", 0.006, turn=[0, 14, 0]), b(0.21, 0.008, 0.02, 0.6, 0.952, 0.03, ROPE, turn=[0, 14, 0]), lathe([[0, 0], [0.032, 0], [0.034, 0.02], [0.034, 0.17], [0.014, 0.23], [0.014, 0.29], [0, 0.29]], 0.78, 0.75, -0.06, "#2d4a36 r0.2", 14)]
bike += [tube([[-0.52, 0.33, z], [-0.62, 0.0, z * 1.8]], 0.009, IRON) for z in (-0.07, 0.07)] + [b(0.03, 0.02, 0.3, -0.62, 0, 0, IRON)] # The stand
for x in (0.6,): # The front wheel stands still
    bike += [tube(wheel_still(x, 0.33, 0.315), 0.017, "#16161a r0.8", sides=7), tube(wheel_still(x, 0.33, 0.294), 0.009, NICKEL, sides=5), cyl(0.045, 0.09, x, 0.285, 0, NICKEL, turn=[90, 0, 0])]
    bike += [tube([[x, 0.33, 0.03 * (-1) ** k], [x + 0.292 * math.cos(math.radians(20 * k)), 0.33 + 0.292 * math.sin(math.radians(20 * k)), 0]], 0.0016, NICKEL, sides=3) for k in range(18)]
    bike += [tube([[x + 0.355 * math.cos(math.radians(a)), 0.33 + 0.355 * math.sin(math.radians(a)), 0] for a in range(25, 171, 12)], 0.02, PAINT, sides=5)]
bike += [tube([[-0.52 + 0.355 * math.cos(math.radians(a)), 0.33 + 0.355 * math.sin(math.radians(a)), 0] for a in range(15, 181, 12)], 0.02, PAINT, sides=5), hit(1.4, 0.8, 0.2, 0.05, 0, 0), hit(0.44, 0.3, 0.36, 0.68, 0.74, 0)]
PROPS["jazz_alley_bike"] = prop(bike, script=S + "bicycle", seats=[{"at": [-0.14, 0.9, 0], "yaw": 90, "size": [0.36, 1.1, 0.36]}])


# --- Dressing for the walls, each with its origin on the ground at the wall

def downpipe(high=5.1):
    parts = [pipe([[0, 0.16, 0.07], [0, high, 0.07]], 0.042, "#3b4245 r0.6 m0.3", 12), pipe([[0, 0.18, 0.07], [0.0, 0.08, 0.1], [0.0, 0.05, 0.2]], 0.042, "#3b4245 r0.6 m0.3", 12)]
    return parts + [q for y in (0.7, 2.3, 3.9) for q in (cyl(0.105, 0.05, 0, y, 0.07, RUST), b(0.17, 0.035, 0.02, 0, y + 0.008, 0.012, RUST))]


PROPS["jazz_alley_downpipe"] = prop(downpipe())
PROPS["jazz_alley_blind_window"] = prop(bricked(0.95, 1.25, 0) + [b(1.15, 0.08, 0.17, 0, -0.08, 0.06, STONE, 0.012)])
meters = [b(0.5, 0.66, 0.02, 0, 1.0, 0.01, "#4a3a2a r0.85")] + [q for x in (-0.12, 0.12) for q in (b(0.18, 0.24, 0.1, x, 1.3, 0.07, "#23282b r0.5 m0.4", 0.03), lathe([[0, 0], [0.066, 0], [0.066, 0.03], [0.05, 0.05], [0, 0.055]], x, 1.39, 0.145, "#b9c3c0 r0.1 a0.5", 18, turn=[90, 0, 0]), cyl(0.1, 0.006, x, 1.415, 0.125, "#e8e0c8 r0.6", turn=[90, 0, 0]), pipe([[x, 1.3, 0.06], [x, 1.08, 0.06]], 0.013))]
meters += [pipe([[-0.12, 1.08, 0.06], [0.12, 1.08, 0.06], [0.2, 1.02, 0.06], [0.2, 0.0, 0.06]], 0.015), pipe([[0, 1.54, 0.06], [0, 5.15, 0.06]], 0.015), pipe([[0.2, 1.54, 0.05], [0.32, 1.9, 0.05], [0.32, 5.15, 0.05]], 0.011)]
PROPS["jazz_alley_meters"] = prop(meters, script=S + "meters")
siamese = [pipe([[0, 0.35, 0], [0, 0.4, 0.14]], 0.06, "#8e2f24 r0.45")] + [pipe([[0, 0.4, 0.12], [x, 0.44, 0.3]], 0.05, "#8e2f24 r0.45") for x in (-0.12, 0.12)] + [lathe([[0, 0], [0.066, 0], [0.066, 0.04], [0.03, 0.05], [0.03, 0.07], [0, 0.07]], x * 1.06, 0.40, 0.31, BRASS_PAINT, 16, turn=[72, 0, 0]) for x in (-0.12, 0.12)] + [lathe([[0.06, 0], [0.13, 0], [0.13, 0.012], [0.06, 0.02]], 0, 0.2, 0.012, BRASS_PAINT, 22, turn=[90, 0, 0])]
PROPS["jazz_alley_siamese"] = prop(siamese + [hit(0.36, 0.55, 0.36, 0, 0, 0.18)])
hatch = [b(0.86, 0.5, 0.05, 0, 0.02, 0.0, STONE, 0.01), b(0.62, 0.36, 0.012, 0, 0.03, 0.025, "#040405 r1"), b(0.03, 0.36, 0.02, -0.22, 0.03, 0.03, IRON), b(0.03, 0.36, 0.02, 0.22, 0.03, 0.03, IRON), b(0.03, 0.14, 0.02, 0.07, 0.25, 0.03, IRON, turn=[0, 0, 38]), b(0.62, 0.025, 0.02, 0, 0.375, 0.03, IRON)]
PROPS["jazz_alley_hatch"] = prop(hatch, script=S + "eyes")
cornice = [b(5.3, 0.1, 0.2, 0, 0, 0.1, STONE, 0.01), b(5.3, 0.06, 0.12, 0, -0.06, 0.06, "#5a554e r0.9")] + [b(0.1, 0.12, 0.13, -2.55 + 0.3 * k, -0.12, 0.065, "#5a554e r0.9", 0.01) for k in range(18)]
PROPS["jazz_alley_cornice"] = prop(cornice)
props_ = [b(0.06, 2.0, 0.04, x, 0, 0.0, "#6b5136 r0.9", turn=[-14, 0, 0]) for x in (-1.3, 0, 1.3)] + [b(3.0, 0.07, 0.04, 0, y, z, "#6b5136 r0.9") for y, z in ((0.1, 0.24), (1.75, -0.2))]
PROPS["jazz_alley_braces"] = prop(props_) # What holds a painted flat up


cage = [b(0.13, 0.13, 0.03, 0, -0.065, 0.015, IRON, 0.01), sph(0.085, 0.12, 0.085, 0, -0.06, 0.075, "#ffd9a0 g2.6", 14), tube([[0, 0.06, 0.0], [0, 1.5, 0.0]], 0.011, IRON)]
cage += [tube([[0.0, 0.075, 0.03], [0.058 * math.cos(a), 0.04, 0.075 + 0.058 * math.sin(a)], [0.058 * math.cos(a), -0.05, 0.075 + 0.058 * math.sin(a)], [0.0, -0.085, 0.075]], 0.004, IRON, sides=5) for a in (0, math.pi / 2, math.pi)]
PROPS["jazz_alley_bulkhead"] = prop(cage)


def place():
    rooms = [room("alley", [8, -15, 20, -6], COBBLES, SKY, 5.2)]
    walls = [{**wall("alley_perdita", [8, -11.6], [13.2, -11.6], FRONT), "height": 5.2}, {**wall("alley_canary", [13.2, -11.6], [13.2, -15], FRONT), "height": 5.2}]
    N, E, W = -14.85, 19.85, 8.1 # Faces of the walls
    SOUTH, BLOCK, SIDE = -6.1, -11.5, 13.3
    props = [
        P("alley_stage_front", "jazz_alley_stage_front", 9, SOUTH, 180),
        P("alley_doorman", "jazz_alley_doorman", 11.05, SOUTH, 180),
        P("alley_stool", "jazz_alley_stool", 10.85, -6.95, 165),
        P("alley_sheet", "jazz_alley_sheet", 10.2, SOUTH, 180, 1.2),
        P("alley_cases", "jazz_alley_cases", 16.0, SOUTH, 180),
        P("alley_fire_escape", "jazz_alley_fire_escape", 13.4, SOUTH, 180),
        P("alley_can_1", "jazz_alley_can", 12.35, -6.45, 20, inside="fish"), P("alley_can_2", "jazz_alley_can", 12.95, -6.42, 200, inside="paper"), P("alley_can_3", "jazz_alley_can", 13.55, -6.46, 90, inside="ash"),
        P("alley_pennies", "jazz_alley_pennies", 18.0, SOUTH, 180),
        P("alley_siamese", "jazz_alley_siamese", 17.83, N, 0),
        P("alley_bike", "jazz_alley_bike", 8.42, -8.25, 90),
        P("alley_seat_crate", "jazz_alley_seat_crate", 11.45, -10.95, 0),
        P("alley_cornet", "jazz_alley_cornet", 12.35, -11.1, 0),
        P("alley_window", "jazz_alley_window", 12.3, BLOCK, 0, 2.95),
        P("alley_door_perdita", "jazz_alley_door_plum", 10.45, BLOCK, 0, title="CLUB PERDITA", tune="perdita", tint="#ff9f8c", knock="perdita"),
        P("alley_door_canary", "jazz_alley_door", SIDE, -13.55, 90, title="THE TIN CANARY", tune="canary", tint="#ffe08a", knock="canary"),
        P("alley_door_stair", "jazz_alley_door_blue", 18.7, N, 0, title="SEVENTH STAIR", tune="stair", tint="#9fc4ff", knock="stair"),
        P("alley_steam", "jazz_alley_steam", 9.3, BLOCK, 0),
        P("alley_milk", "jazz_alley_milk", SIDE + 0.3, -12.62, 90),
        P("alley_hatch", "jazz_alley_hatch", SIDE, -11.95, 90),
        P("alley_hoarding", "jazz_alley_hoarding", 15.9, N, 0),
        P("alley_crates", "jazz_alley_crates", 19.25, -12.6, -90),
        P("alley_lamp_post", "jazz_alley_lamp_post", 14.5, -10.95),
        P("alley_gutter", "jazz_alley_gutter", 13.9, -10.25),
        P("alley_stoop", "jazz_alley_stoop", E, -9.0, -90),
        P("alley_awning", "jazz_alley_awning", E, -9.0, -90),
        P("alley_rain", "jazz_alley_rain", E, -9.0, -90),
        P("alley_sign", "jazz_alley_sign", E, -9.0, -90, 3.05),
        P("alley_transformer", "jazz_alley_transformer", E, -7.15, -90),
        P("alley_spare", "jazz_alley_spare", 19.38, -6.32, 180),
        P("alley_fish_crate", "jazz_alley_fish_crate", 17.0, -14.35, 6),
        P("alley_line", "jazz_alley_line", 14.7, SOUTH, 180),
        P("alley_stars", "jazz_alley_stars", 9.95, SOUTH, 180),
        P("alley_puddle_sign", "jazz_alley_puddle", 15.6, -8.35, 0, across=2.2), P("alley_puddle_edge", "jazz_alley_puddle", 18.08, -9.0, 90, across=2.9, deep=0.24, rained_on=True), P("alley_puddle_lamp", "jazz_alley_puddle", 13.2, -9.05, 0, across=2.3), P("alley_puddle_door", "jazz_alley_puddle", 10.6, -8.5, 0, across=2.0),
        P("alley_puddle_court", "jazz_alley_puddle", 16.2, -12.6, 0, across=1.7),
        P("alley_bulkhead", "jazz_alley_bulkhead", 17.05, SOUTH, 180, 2.45),
        # Walls
        P("alley_skyline_west", "jazz_alley_flat", W, -8.9, 90, 3.35, picture="skyline", width=5.0, height=1.667), P("alley_skyline_north", "jazz_alley_flat", 16.6, N, 0, 3.0, picture="skyline", width=6.0, height=2.0),
        P("alley_braces", "jazz_alley_braces", 16.6, N + 0.06, 0, 2.75),
        P("alley_on_bricks", "jazz_alley_flat", 9.98, BLOCK, 0, 3.05, picture="on_bricks", width=3.0, height=1.5, painted=True),
        P("alley_cornice", "jazz_alley_cornice", 10.75, BLOCK, 0, 4.85), P("alley_downpipe_block", "jazz_alley_downpipe", 13.0, BLOCK, 0), P("alley_downpipe_south", "jazz_alley_downpipe", 11.65, SOUTH, 180), P("alley_downpipe_north", "jazz_alley_downpipe", 19.6, N, 0),
        P("alley_blind_1", "jazz_alley_blind_window", 16.9, SOUTH, 180, 2.7), P("alley_blind_2", "jazz_alley_blind_window", 18.6, SOUTH, 180, 2.7), P("alley_blind_3", "jazz_alley_blind_window", 10.9, SOUTH, 180, 3.0), P("alley_blind_4", "jazz_alley_blind_window", SIDE, -13.2, 90, 3.1), P("alley_blind_5", "jazz_alley_blind_window", E, -12.8, -90, 2.6),
        P("alley_meters", "jazz_alley_meters", E, -14.1, -90),
        # Words
        paper("alley_rules", 15.05, -6.115, 180, 1.55, "jazz_alley/no_musicians", standing=True, fixed=True), paper("alley_note", 13.75, -6.6, 190, 2.6, "jazz_alley/across_the_way"),
        paper("alley_sign_note", 19.835, -6.62, -90, 1.5, "jazz_alley/sign_note", standing=True, fixed=True), paper("alley_chalk", 11.02, -6.29, 176, 0.956, "jazz_alley/doorman"),
        paper("alley_perdita_note", 11.2, -11.485, 0, 1.5, "jazz_alley/perdita", standing=True, fixed=True),
    ]
    lights = [glow("alley_light_pennies", 17.05, -6.35, 2.4, 1.0, 4.2, BULB), glow("alley_light_stage", 9, -6.6, 2.85, 1.6, 5.5, BULB), glow("alley_light_post", 14.5, -10.95, 3.0, 2.0, 7.0, "#ffcf96"), glow("alley_light_window", 12.3, -11.1, 3.7, 0.7, 4.0, "#ffc27a"),
              glow("alley_light_perdita", 10.45, -11.1, 2.4, 0.5, 2.8, "#ffa890"), glow("alley_light_canary", 13.7, -13.55, 2.4, 0.5, 2.8, "#ffd98a"), glow("alley_light_stair", 18.7, -14.45, 2.4, 0.6, 3.0, "#a9c8ff"),
              glow("alley_light_sign", 19.0, -9.0, 3.9, 0.5, 5.0, "#ff8a70"), glow("alley_light_moon_1", 11, -9, 4.7, 0.35, 8.0, MOON), glow("alley_light_moon_2", 17, -12, 4.7, 0.35, 8.0, MOON)]
    return {"rooms": rooms, "walls": walls, "props": props, "lights": lights}


VIEWS = [
    {"name": "lane", "at": [9.1, 1.67, -8.6], "yaw": -88, "pitch": 6}, {"name": "back", "at": [17.4, 1.67, -7.6], "yaw": 62, "pitch": 4},
    {"name": "court", "at": [17.6, 1.67, -9.6], "yaw": 32, "pitch": 2}, {"name": "end", "at": [16.6, 1.67, -9.6], "yaw": -92, "pitch": 14},
    {"name": "stage_door", "at": [10.0, 1.67, -9.4], "yaw": 172, "pitch": 0}, {"name": "landing", "at": [12.9, 4.1, -6.45], "yaw": -8, "pitch": -14},
]
