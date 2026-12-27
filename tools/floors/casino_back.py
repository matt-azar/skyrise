"""The back of the house: the cage, count room and vault on level 61, and above them the Eye in the Sky.

Run casino.py, which reads this. Scripts are game/props/casino/back_*.gd. The combination of the vault is
in back_vault.gd, and its three clues are the ledger (what Ivy bought in with), the red bag on the scale
and the drawer with the ivy leaf.
"""
import random

from casino_kit import *
from made_things import made, whole

NORTH = -10.2            # The line of the cage and the count room's walls
CAGE = -0.9              # Middle of the cage's counter
BAYS = (-3.0, 0.0, 3.0)  # Its three windows, from its middle
REHEARSAL = (-5.3, -12.7) # The table the Eye practices on
VAULT = (3.6, -12.6)
DECK = 0.45              # Height of the catwalk
DARK, STEEL, PLANKS, CONCRETE = "#2a1a12 r0.28", "vault_steel", "freight_planks", "basement_concrete"
# The mirrors: where each stands on the catwalk's north side, and in level 61's metres where its eye is,
# which way it looks at first (yaw and pitch) and how far it may turn from there.
GLASSES = [
    ("rehearsal", "1", "The rehearsal table", -4.9, (-5.3, 3.62, -12.05), 0, -76, (26, 22), True),
    ("cage", "2", "The cage", -2.45, (-0.9, 3.6, -7.0), 0, -40, (70, 34), False),
    ("slots", "3", "The slots", 0.0, (-13.6, 3.6, 3.0), 30, -48, (178, 38), False),
    ("pit_south", "4", "The pit, south end", 2.45, (14.0, 3.6, 9.6), 180, -52, (178, 36), False),
    ("pit_north", "5", "The pit, north end", 4.9, (14.0, 3.6, 1.2), 0, -52, (178, 36), False),
]


def arc_points(r, a0, a1, n, cx=0.0, cy=0.0):
    return [[cx + r * math.cos(math.radians(a0 + (a1 - a0) * i / n)), cy + r * math.sin(math.radians(a0 + (a1 - a0) * i / n))] for i in range(n + 1)]


# --- The cage

def cage():
    p = [s(9.0, 1.02, 0.5, 0, 0, 0, WALNUT), s(9.0, 0.06, 0.74, 0, 1.02, 0, DARK, r=0.02), b(9.0, 0.02, 0.76, 0, 1.005, 0, BRASS),
         b(9.0, 0.09, 0.56, 0, 0, 0, INK), tube([[-4.45, 0.16, 0.42], [4.45, 0.16, 0.42]], 0.022, BRASS, sides=8)]
    for x in (-4.3, -1.5, 1.5, 4.3):
        p.append(tube([[x, 0.16, 0.25], [x, 0.16, 0.42]], 0.012, BRASS, sides=6))
    for x in (-4.4, -1.5, 1.5, 4.4):
        p += [s(0.2, 1.66, 0.22, x, 1.08, 0, WALNUT), b(0.24, 0.05, 0.26, x, 1.08, 0, BRASS), b(0.24, 0.05, 0.26, x, 2.62, 0, BRASS)]
    p += [s(9.0, 1.05, 0.3, 0, 2.69, 0, WALNUT), b(9.02, 0.035, 0.34, 0, 2.687, 0, BRASS), b(9.02, 0.035, 0.34, 0, 3.6, 0, BRASS)]
    for w in BAYS: # Panels of the front, and brass bars that leave room for a hand
        for side in (-1, 1):
            p += [b(1.24, 0.66, 0.02, w + side * 0.68, 0.2, 0.25, "#5a1c22 r0.5"), b(1.28, 0.012, 0.03, w + side * 0.68, 0.19, 0.25, BRASS), b(1.28, 0.012, 0.03, w + side * 0.68, 0.86, 0.25, BRASS)]
        p.append(starburst(0.26, 0.015, w, 0.27, 0.268, BRASS))
        wide = 1.3 if w == 0 else 1.28
        n = 19
        for i in range(n):
            x = w - wide + 2 * wide * i / (n - 1)
            low = 1.4 if abs(x - w) < 0.32 else 1.08
            p.append(tube([[x, low, 0], [x, 2.69, 0]], 0.009, BRASS, sides=6))
        p += [b(2 * wide, 0.022, 0.03, w, 2.3, 0, BRASS), b(0.66, 0.022, 0.03, w, 1.39, 0, BRASS)]
        for side in (-1, 1):
            p.append(b(0.022, 0.32, 0.03, w + side * 0.33, 1.08, 0, BRASS))
    return prop(p)


def window():
    """What stands at one of the cage's windows. Its own origin is on the floor under the bars."""
    p = [b(0.56, 0.006, 0.34, 0, 1.08, 0.12, BRASS), b(0.56, 0.02, 0.012, 0, 1.08, 0.29, BRASS), b(0.012, 0.02, 0.34, -0.275, 1.08, 0.12, BRASS), b(0.012, 0.02, 0.34, 0.275, 1.08, 0.12, BRASS)]
    return prop(p, script="casino/back_window", merge=True)


def bench():
    p = [s(1.9, 0.1, 0.5, 0, 0.34, 0, VINYL["red"], r=0.04), b(1.9, 0.42, 0.09, 0, 0.46, -0.24, VINYL["red"], r=0.04, turn=[-8, 0, 0], solid=True), b(1.86, 0.03, 0.46, 0, 0.31, 0, WALNUT)]
    p += [b(0.014, 0.012, 0.44, x, 0.434, 0.02, GOLD) for x in (-0.32, 0.32)]
    p += splayed_legs(1.8, 0.46, 0.32)
    return prop(p, seats=[{"at": [x, 0.44, 0.03], "size": [0.6, 0.95, 0.5]} for x in (-0.62, 0, 0.62)])


def cactus():
    p = [lathe([[0.15, 0], [0.21, 0.06], [0.24, 0.42], [0.22, 0.44], [0.2, 0.4], [0.001, 0.4]], 0, 0, 0, TURQUOISE, sides=24), hit(0.44, 1.5, 0.44, 0, 0, 0)]
    return prop(p, models=[model("saguaro", 0, 0.39, 0, 25, 1.06)])


def pendant():
    """A cream globe with brass rays, 0.62 m tall, hung by its top."""
    p = [cyl(0.02, 0.22, 0, 0.4, 0, BRASS), cyl(0.12, 0.02, 0, 0.6, 0, BRASS), sph(0.3, 0.3, 0.3, 0, 0.1, 0, "#ffdca4 g1.5", sides=16)]
    for i in range(10):
        a, up = math.tau * i / 10, (0.05 if i % 2 else 0.36)
        x, z = math.cos(a), math.sin(a)
        p += [tube([[x * 0.13, 0.25 + (up - 0.2) * 0.5, z * 0.13], [x * 0.33, up, z * 0.33]], 0.006, BRASS, sides=5), sph(0.035, 0.035, 0.035, x * 0.33, up - 0.017, z * 0.33, BRASS, sides=7)]
    return prop(p)


# --- The count room

def sack(x, y, z, mat, size=1.0, lean=0.0):
    """A canvas coin bag, tied at the neck. `mat` picks the pale canvas or the darker."""
    name = "basement_money_bag_" + ("dark" if mat.startswith("#9c") else "pale")
    return made(name, x, y, z, round(lean * 57), 0.8 * size, kit=name)


def long_bench():
    p = [s(4.0, 0.06, 0.65, 0, 0.86, 0, WALNUT), b(4.0, 0.02, 0.67, 0, 0.845, 0, BRASS), s(3.9, 0.04, 0.55, 0, 0.28, 0, WALNUT)]
    for x in (-1.95, -0.65, 0.65, 1.95):
        p += [s(0.06, 0.86, 0.06, x, 0, 0.27, WALNUT), s(0.06, 0.86, 0.06, x, 0, -0.27, WALNUT)]
    for i, x in enumerate((-1.6, -1.2, -0.85, -0.3, 0.1, 0.95, 1.3, 1.62)): # Bags and boxes underneath
        if i % 3 == 2:
            paint = ["#3c5f55 r0.6", "#7c5a34 r0.7"][i % 2] # A strongbox: a lid, straps, a clasp and end handles
            p += [b(0.3, 0.15, 0.4, x, 0.32, 0, paint, r=0.012), b(0.315, 0.055, 0.415, x, 0.467, 0, paint, r=0.018)]
            p += [b(0.028, 0.012, 0.425, x + dx, 0.515, 0, STEEL) for dx in (-0.09, 0.09)] + [b(0.05, 0.05, 0.012, x, 0.44, 0.208, BRASS, r=0.004)]
            p += [tube([[dx, 0.43, -0.06], [dx * 1.18, 0.415, 0], [dx, 0.43, 0.06]], 0.008, STEEL, x, 0, 0) for dx in (-0.155, 0.155)]
        else:
            p += sack(x, 0.32, 0.02, ["#b7a178 r0.95", "#9c8560 r0.95"][i % 2], 1.05, i * 1.3)
    return whole(prop(p), "basement_money_bag_pale", "basement_money_bag_dark")


def count_table():
    p = [s(1.7, 0.05, 0.85, 0, 0.72, 0, WALNUT), b(1.5, 0.006, 0.66, 0, 0.769, 0, FELT["night"]), hit(1.6, 0.72, 0.7, 0, 0, 0)] + splayed_legs(1.6, 0.8, 0.72)
    for i in range(9): # Straps of notes and stacks of coin, waiting to be counted
        p.append(b(0.155, 0.018, 0.066, -0.55 + (i % 3) * 0.004, 0.775 + (i // 3) * 0.019, -0.22 + (i % 3) * 0.08, ["#c9d2b4 r0.8", "#d8cfae r0.8"][i % 2]))
    for i, n in enumerate((9, 6, 11, 4, 8)):
        p.append(cyl(0.038, 0.0028 * n, -0.28 + i * 0.05, 0.775, -0.25 + (i % 2) * 0.03, "#c9ccd0 r0.3 m0.9"))
    return prop(p)


def drawers():
    p = [s(1.96, 0.5, 0.42, 0, 0, 0, WALNUT), b(2.0, 0.04, 0.46, 0, 0.5, 0, BRASS), s(1.96, 0.06, 0.42, 0, 1.6, 0, WALNUT), b(1.9, 1.06, 0.03, 0, 0.54, -0.19, INK)]
    p += [s(0.05, 1.06, 0.42, x, 0.54, 0, WALNUT) for x in (-0.955, 0.955)] + [starburst(0.13, 0.012, 0, 0.12, 0.212, BRASS)]
    p.append(hit(1.86, 1.06, 0.3, 0, 0.54, -0.04))
    return prop(p, script="casino/back_drawers")


def rehearsal():
    """A small table for three players, with a tray for the house. Everything on it is made by its script."""
    edge = [[-1.12, -0.6], [1.12, -0.6], [1.12, 0.28], [0.86, 0.62], [-0.86, 0.62], [-1.12, 0.28]]
    flat = lambda grow, depth, y, mat: prism([[x * grow, -z * grow + 0.62 * grow] for x, z in edge], depth, 0, y - (1.22 * grow - depth) / 2, 0.01, mat, turn=[-90, 0, 0])
    p = [flat(1.0, 0.07, 0.725, VINYL["red"]), flat(0.93, 0.012, 0.79, FELT["green"]), b(1.7, 0.1, 0.8, 0, 0.62, -0.02, WALNUT), hit(2.2, 0.79, 0.86, 0, 0, -0.17), hit(1.7, 0.79, 0.34, 0, 0, 0.42)]
    p += splayed_legs(1.7, 0.8, 0.64)
    return prop(p, script="casino/back_table")


# --- The vault

def vault_front():
    outline = [[-1.45, 0]] + arc_points(1.2, 253.5, -73.5, 40, 0, 1.15) + [[1.45, 0], [1.45, 2.85], [-1.45, 2.85]]
    outline[1][1] = outline[-4][1] = 0.0
    p = [prism(outline, 0.32, 0, 0, 0, STEEL)]
    for z in (0.165, -0.165):
        p.append(tube([[x, y, z] for x, y in arc_points(1.24, 250, -70, 40, 0, 1.15)], 0.03, BRASS, sides=6))
    for i in range(18):
        a = math.radians(-60 + i * 300 / 17)
        x, y = math.cos(a) * 1.34, 1.15 + math.sin(a) * 1.34
        p.append(b(0.05, 0.05, 0.03, x, y - 0.025, 0.17, BRASS, turn=[0, 0, math.degrees(a)]))
    p += [hit(0.62, 2.85, 0.32, side * 1.12, 0, 0) for side in (-1, 1)] + [hit(1.7, 0.6, 0.32, 0, 2.25, 0)]
    return prop(p, script="casino/back_vault")


def lining():
    p = [b(4.18, 0.02, 4.55, 0, 0, 0, "#6a6f70 r0.6"), b(4.18, 0.03, 4.55, 0, 3.0, 0, STEEL), b(0.03, 3.0, 4.55, 2.07, 0, 0, STEEL), b(4.18, 3.0, 0.03, 0, 0, -2.26, STEEL), b(4.18, 3.0, 0.03, 0, 0, 2.26, STEEL),
         b(0.03, 3.0, 0.92, -2.08, 0, -1.83, STEEL), b(0.03, 3.0, 0.92, -2.08, 0, 1.83, STEEL), b(0.03, 0.3, 2.8, -2.08, 2.7, 0, STEEL)]
    for i in range(5):
        for z in (-2.23, 2.23):
            p.append(b(0.05, 3.0, 0.03, -1.6 + i * 0.85, 0, z, "#5c6468 r0.4 m0.7"))
    return prop(p)


def hoard():
    """Shelves down both sides and a cabinet at the end, whose drawer is in the script. Faces the vault's door."""
    dice = random.Random(17)
    p, bar, coin = [], "#e0b04a r0.28 m0.9", "#c9ccd0 r0.3 m0.9"
    for side in (-1, 1):
        x = side * 1.98
        for y in (0.12, 0.7, 1.28, 1.86):
            p.append(s(0.46, 0.03, 3.3, x, y, -0.1, "#4b5358 r0.45 m0.6"))
        for z in (-1.73, -0.65, 0.45, 1.53):
            p.append(s(0.03, 2.1, 0.03, x - side * 0.2, 0, z, "#4b5358 r0.45 m0.6"))
        for n, y in enumerate((0.15, 0.73, 1.31, 1.89)):
            z = -1.6
            while z < 1.35:
                kind = dice.choice(("bars", "bags", "rolls", "notes")) if n else dice.choice(("bags", "bars"))
                if kind == "bars":
                    for row in range(dice.randint(1, 3)):
                        for i in range(4 - row):
                            p.append(prism([[-0.045, 0], [0.045, 0], [0.034, 0.05], [-0.034, 0.05]], 0.24, x, y + row * 0.052, z + (i + row / 2) * 0.1, bar, turn=[0, 90, 0]))
                    z += 0.5
                elif kind == "bags":
                    for i in range(2):
                        p += sack(x + dice.uniform(-0.03, 0.03), y, z + 0.05 + i * 0.28, dice.choice(("#b7a178 r0.95", "#9c8560 r0.95", "#c4b08a r0.95")), 1.0, dice.uniform(-1.6, 1.6))
                    z += 0.62
                elif kind == "rolls":
                    for i in range(8):
                        p.append(cyl(0.05, 0.12, x - side * (0.03 + 0.1 * (i // 4) - 0.08), y, z + (i % 4) * 0.075, ("#b9402f r0.7", "#d9a441 r0.7", "#2f7f86 r0.7")[n % 3] if i % 3 else coin))
                    z += 0.42
                else:
                    for i in range(6):
                        p.append(b(0.17, 0.05, 0.075, x, y + (i // 3) * 0.052, z + (i % 3) * 0.085, dice.choice(("#c9d2b4 r0.8", "#d8cfae r0.8", "#c5d3d6 r0.8"))))
                    z += 0.38
    p += [s(0.9, 0.86, 0.46, 0, 0, -1.75, WALNUT), b(0.96, 0.02, 0.52, 0, 0.872, -1.75, BRASS, .006), b(0.93, 0.012, 0.49, 0, 0.86, -1.75, WALNUT)]
    # The cabinet's moldings: a plinth, two posts, rails about the drawer and two paneled doors.
    front = -1.52
    p += [b(0.94, 0.06, 0.03, 0, 0, front + 0.004, WALNUT, .006), *[b(0.06, 0.8, 0.014, x, 0.06, front + 0.007, WALNUT, .005) for x in (-0.415, 0.415)],
          *[b(0.77, 0.022, 0.012, 0, y, front + 0.006, BRASS if y > 0.7 else WALNUT, .004) for y in (0.795, 0.525)]]
    for x in (-0.19, 0.19):
        p += [b(0.34, 0.4, 0.008, x, 0.09, front + 0.004, WALNUT, .003), b(0.24, 0.3, 0.01, x, 0.14, front + 0.012, "#4a2c1a r0.5", .006),
              sph(0.026, 0.026, 0.026, x - x / abs(x) * 0.135, 0.33, front + 0.02, "#d9a441 r0.35 m0.6")]
    # A tub of loose coin by the way in
    p += [lathe([[0.18, 0], [0.24, 0.03], [0.27, 0.5], [0.25, 0.5], [0.23, 0.4], [0.001, 0.44]], 1.42, 0, 1.55, "#5b3a24 r0.6", sides=16), sph(0.47, 0.16, 0.47, 1.42, 0.38, 1.55, coin, sides=14), hit(0.5, 0.5, 0.5, 1.42, 0, 1.55)]
    return whole(prop(p, script="casino/back_hoard"), "basement_money_bag_pale", "basement_money_bag_dark")


# --- The Eye

def loft():
    """Concrete and timber over the glitter's own paper and stars. Its origin is the middle of the room."""
    p = [b(15.76, 3.68, 0.04, 0, 0, -4.8, CONCRETE), b(15.76, 3.68, 0.04, 0, 0, 4.86, CONCRETE), b(15.8, 0.04, 9.7, 0, 3.66, 0.02, PLANKS)]
    for x in (-7.86, 7.86): # Round the ways in
        p += [b(0.04, 3.66, 5.35, x, 0, -2.1, CONCRETE), b(0.04, 3.66, 2.2, x, 0, 3.76, CONCRETE), b(0.04, 1.14, 2.1, x, 2.52, 1.6, CONCRETE)]
    for x in (-7.72, -3.7, 0, 3.7, 7.72):
        p += [b(0.18, 3.66, 0.16, x, 0, z, PLANKS) for z in (-4.7, 4.76)] + [b(0.16, 0.24, 9.5, x, 3.42, 0.02, PLANKS)]
    p += [tube([[-7.7, 3.36, -3.4], [7.7, 3.36, -3.4]], 0.03, "#4a4f50 r0.5 m0.6", sides=7), tube([[-7.7, 3.38, 3.6], [7.7, 3.38, 3.6]], 0.02, "#7a3a2a r0.6", sides=6)]
    return prop(p)


def catwalk():
    top, half = DECK, 0.7
    p = [s(12.4, 0.05, 1.4, 0, top - 0.05, 0, PLANKS), b(12.4, 0.16, 0.05, 0, top - 0.21, 0.66, PLANKS), b(12.4, 0.16, 0.05, 0, top - 0.21, -0.66, PLANKS), b(12.3, top - 0.05, 0.02, 0, 0, 0.6, INK), b(12.3, top - 0.05, 0.02, 0, 0, -0.6, INK)]
    p += [b(0.012, 0.004, 1.4, -6.1 + i * 0.31, top - 0.0015, 0, "#2c2219 r0.9") for i in range(40)] # Gaps between the boards
    tilt = math.degrees(math.atan2(top, 1.5))
    for x in (-5.55, 5.55):
        length = math.hypot(top, 1.5)
        cy, cz = top / 2 - 0.025 * math.cos(math.radians(tilt)), half + 0.75 - 0.025 * math.sin(math.radians(tilt))
        p.append(s(1.3, 0.05, length, x, cy - 0.025, cz, PLANKS, turn=[tilt, 0, 0]))
        for side in (-0.62, 0.62):
            p.append(b(0.05, 0.012, length, x + side, cy + 0.02, cz, "#2c2219 r0.9", turn=[tilt, 0, 0]))
    rail = lambda x0, z0, x1, z1: [q for y in (0.44, 0.9) for q in [s(max(abs(x1 - x0), 0.06), 0.06, max(abs(z1 - z0), 0.06), (x0 + x1) / 2, top + y, (z0 + z1) / 2, PLANKS, r=0.012)]]
    p += rail(-6.17, -0.67, 6.17, -0.67) + rail(-4.87, 0.67, 4.87, 0.67) + rail(-6.17, -0.67, -6.17, 0.67) + rail(6.17, -0.67, 6.17, 0.67)
    for x in (-6.17, -3.68, -1.22, 1.22, 3.68, 6.17):
        p.append(s(0.08, 0.98, 0.08, x, top, -0.67, PLANKS))
    for x in (-6.17, -4.87, -2.45, 0, 2.45, 4.87, 6.17):
        p.append(s(0.08, 0.98, 0.08, x, top, 0.67, PLANKS))
    return prop(p)


def glass():
    """One mirror: a boarded well with the back of a one-way glass in it, tilted toward the catwalk."""
    p = [hit(1.5, 0.42, 1.0, 0, 0, 0)]
    for x in (-0.76, 0.76):
        p.append(b(0.06, 0.46, 1.06, x, 0, 0, PLANKS))
    p += [b(1.58, 0.5, 0.06, 0, 0, -0.5, PLANKS), b(1.58, 0.36, 0.06, 0, 0, 0.5, PLANKS), b(1.46, 0.03, 0.03, 0, 0.36, 0.45, BRASS), b(1.46, 0.03, 0.03, 0, 0.5, -0.45, BRASS)]
    p += [b(0.03, 0.03, 0.94, x, 0.43, 0, BRASS, turn=[8.8, 0, 0]) for x in (-0.72, 0.72)]
    return prop(p, script="casino/back_glass")


def desk():
    p = [s(1.9, 0.05, 0.75, 0, 0.72, 0, WALNUT), b(1.3, 0.004, 0.5, 0.1, 0.77, 0.06, VINYL["teal"]), s(0.42, 0.7, 0.66, 0.7, 0.02, -0.02, WALNUT), hit(0.1, 0.7, 0.66, -0.86, 0, -0.02)] + splayed_legs(1.86, 0.7, 0.72)
    p += [b(0.38, 0.012, 0.012, 0.7, 0.24 + i * 0.22, 0.315, BRASS) for i in range(3)]
    p += [b(0.22, 0.03, 0.3, 0.72, 0.77, 0.0, "#7c5a34 r0.7"), b(0.21, 0.006, 0.29, 0.72, 0.8, 0.0, CREAM)] # A tray of slips
    return prop(p)


def stand():
    p = [s(2.1, 0.92, 0.5, 0, 0, 0, WALNUT), b(2.16, 0.04, 0.56, 0, 0.92, 0, DARK, r=0.015)]
    p += [b(0.98, 0.7, 0.012, x, 0.12, 0.25, "#5a1c22 r0.5") for x in (-0.52, 0.52)] + [sph(0.03, 0.03, 0.03, x, 0.5, 0.265, BRASS, sides=8) for x in (-0.09, 0.09)]
    return prop(p)


def side_table():
    return prop([s(0.8, 0.04, 0.5, 0, 0.72, 0, WALNUT), hit(0.7, 0.7, 0.4, 0, 0, 0)] + splayed_legs(0.76, 0.46, 0.72))


def stool():
    p = [s(0.36, 0.07, 0.36, 0, 0.6, 0, VINYL["teal"], shape="cylinder"), cyl(0.38, 0.015, 0, 0.6, 0, BRASS)] + splayed_legs(0.34, 0.34, 0.6)
    ring = [[0.15 * math.cos(math.tau * i / 12), 0.25, 0.15 * math.sin(math.tau * i / 12)] for i in range(13)]
    return prop(p + [tube(ring, 0.008, BRASS, sides=5)], seats=[{"at": [0, 0.67, 0], "size": [0.42, 0.95, 0.42]}])


def chair():
    p = [s(0.46, 0.07, 0.44, 0, 0.42, 0, VINYL["red"], r=0.03), b(0.44, 0.34, 0.05, 0, 0.6, -0.22, VINYL["red"], r=0.025, turn=[-8, 0, 0], solid=True)] + splayed_legs(0.44, 0.42, 0.42)
    p += [tube([[x, 0.4, -0.18], [x, 0.66, -0.235]], 0.012, BRASS, sides=6) for x in (-0.16, 0.16)]
    return prop(p, seats=[{"at": [0, 0.49, 0.02], "size": [0.5, 1.0, 0.5]}])


def index_wall():
    p = [b(3.5, 1.7, 0.03, 0, 0.75, 0.015, "#8a6238 r0.95"), b(3.6, 0.05, 0.05, 0, 0.7, 0.025, WALNUT), b(3.6, 0.05, 0.05, 0, 2.45, 0.025, WALNUT), b(0.05, 1.8, 0.05, -1.78, 0.7, 0.025, WALNUT), b(0.05, 1.8, 0.05, 1.78, 0.7, 0.025, WALNUT)]
    return prop(p, script="casino/back_index")


PROPS = {f"casino_back_{name}": made for name, made in {
    "cage": cage(), "window": window(), "bench": bench(), "cactus": cactus(), "pendant": pendant(),
    "board": prop([b(3.1, 2.3, 0.04, 0, 0, 0.02, BRASS), b(3.04, 2.24, 0.03, 0, 0.03, 0.035, NIGHT)], script="casino/back_board"),
    "long_bench": long_bench(), "count_table": count_table(), "drawers": drawers(), "rehearsal": rehearsal(),
    "scale": prop([b(0.44, 0.1, 0.4, 0, 0, 0, CORAL, r=0.03), b(0.12, 0.42, 0.1, 0, 0.08, -0.14, CORAL, r=0.03), b(0.02, 0.44, 0.012, 0, 0.09, -0.085, CHROME)], script="casino/back_scale"),
    "wrapper": prop([b(0.42, 0.05, 0.34, 0, 0, 0, TEAL, r=0.015), b(0.2, 0.34, 0.2, -0.06, 0.05, -0.04, TEAL, r=0.03), b(0.16, 0.02, 0.012, -0.06, 0.32, 0.064, CHROME), b(0.3, 0.012, 0.12, 0.36, 0, 0.06, CHROME), b(0.3, 0.03, 0.01, 0.36, 0, 0.12, CHROME)], script="casino/back_wrapper"),
    "sorter": prop([b(0.74, 0.07, 0.4, 0, 0, 0, CREAM, r=0.02), b(0.74, 0.02, 0.41, 0, 0.03, 0, GOLD), b(0.1, 0.4, 0.08, -0.26, 0.05, -0.12, CREAM, r=0.02)], script="casino/back_sorter"),
    "vault": vault_front(), "lining": lining(), "hoard": hoard(), "loft": loft(), "catwalk": catwalk(), "glass": glass(), "desk": desk(), "stand": stand(),
    "side_table": side_table(), "stool": stool(), "chair": chair(), "index": index_wall(), "ledgers": prop([s(1.75, 0.03, 0.25, 0, 0, 0.13, WALNUT), b(0.03, 0.14, 0.2, -0.7, -0.14, 0.11, BRASS), b(0.03, 0.14, 0.2, 0.7, -0.14, 0.11, BRASS)], script="casino/back_ledgers"),
    "reels": prop([s(1.6, 0.03, 0.36, 0, y, 0, "#4b5358 r0.45 m0.6") for y in (0.15, 0.57, 0.99, 1.41, 1.86)] + [s(0.04, 1.9, 0.36, x, 0, 0, "#4b5358 r0.45 m0.6") for x in (-0.79, 0.79)], script="casino/back_ledgers"),
    "flip": prop([], script="casino/back_flip"), "phone": prop([], script="casino/back_phone"), "coffee": prop([], script="casino/back_coffee"), "binoculars": prop([], script="casino/back_binoculars"),
    "lamp": prop([cyl(0.17, 0.02, 0, 0, 0, BRASS), tube([[0, 0.02, 0], [0, 0.34, 0], [0.02, 0.38, 0]], 0.008, BRASS, sides=6)], script="casino/back_lamp"),
    "mirror": prop([b(1.4, 0.03, 1.0, 0, 0, 0, BRASS), b(1.32, 0.012, 0.92, 0, -0.006, 0, "#1a1c24 r0.08 m0.7")]),
    "runner": prop([b(14.4, 0.012, 1.7, 0, 0, 0, CARPET), b(14.4, 0.013, 0.04, 0, 0, 0.87, GOLD), b(14.4, 0.013, 0.04, 0, 0, -0.87, GOLD)]),
    "bulb": prop([cyl(0.01, 0.5, 0, 0.12, 0, INK), cyl(0.045, 0.05, 0, 0.09, 0, INK), lathe([[0.02, 0.09], [0.13, 0.05], [0.14, 0.04], [0.02, 0.08]], 0, 0, 0, "#3c5f55 r0.4"), sph(0.07, 0.08, 0.07, 0, 0.0, 0, "#ffd08a g2.2", sides=10)]),
}.items()}


def place():
    walls = [
        wall("back_staff_wall", [-8, NORTH], [CAGE - 4.5, NORTH], WALNUT, [{**door("staff", 1.25), "material": WALNUT}]),
        wall("back_vault_hall", [CAGE + 4.5, NORTH], [8, NORTH], WALNUT),
        wall("back_vault_side", [3.6, -15], [3.6, NORTH], WALNUT, [gap("vault", 2.4, 2.7, 2.75)]),
    ]
    bench_y, bench_z = 0.92, -14.5
    x, z = REHEARSAL
    hall = [
        P("back_cage", "casino_back_cage", CAGE, NORTH), sign("back_cage_sign", CAGE, NORTH + 0.16, 0, 2.82, "THE CAGE", 3.4, 0.72, small="CHIPS AND MARKERS", chase=2.0),
        *[P(f"back_window_{job}", "casino_back_window", CAGE + w, NORTH, job=job) for w, job in zip(BAYS, ("cash", "marker", "bell"))],
        P("back_ledger", "document", CAGE + 3.62, NORTH + 0.17, 0, 1.085, text="casino_back/ledger"),
        P("back_board", "casino_back_board", 5.85, NORTH + 0.1, 0, 0.75),
        P("back_runner", "casino_back_runner", 0, -7.7), P("back_bench_a", "casino_back_bench", -4.6, -5.42, 180), P("back_bench_b", "casino_back_bench", 4.6, -5.42, 180),
        P("back_cactus_a", "casino_back_cactus", -7.45, -5.6), P("back_cactus_b", "casino_back_cactus", 7.45, -5.6, 200),
        P("back_pendant", "casino_back_pendant", -5, -7.6, 0, 3.13, rep=(3, 1, 5, 0)),
        sign("back_staff_sign", -6.75, NORTH + 0.1, 0, 2.2, "CASHIERS", 0.9, 0.2, style="plain", small=""),
    ]
    count = [
        P("back_rehearsal", "casino_back_rehearsal", x, z), P("back_drawers", "casino_back_drawers", -7.66, -13.2, 90),
        P("back_long_bench", "casino_back_long_bench", -1.6, bench_z), P("back_scale", "casino_back_scale", -3.2, bench_z, 0, bench_y),
        P("back_wrapper", "casino_back_wrapper", -1.45, bench_z, 0, bench_y), P("back_sorter", "casino_back_sorter", -0.25, bench_z, 0, bench_y),
        P("back_count_table", "casino_back_count_table", -1.6, -12.5), P("back_memo", "document", -1.38, -12.4, 6, 0.776, text="casino_back/memo"),
        *[P(f"back_player_chair_{i}", "casino_back_chair", x + (i - 1) * 0.56, z + 0.92, 180) for i in range(3)],
        P("back_lamp", "casino_back_lamp", -1.12, -12.68, 0, 0.77), P("back_count_chair", "casino_back_chair", -1.7, -11.75, 180),
        P("back_clerk_stool", "casino_back_stool", CAGE - 2.4, -10.95), P("back_clerk_stool_b", "casino_back_stool", CAGE + 2.2, -10.95),
        P("back_ledgers", "casino_back_ledgers", -5.3, -14.83, 0, 1.45), sign("back_twice", -1.6, -14.84, 0, 1.95, "COUNT IT TWICE", 2.2, 0.5, style="plain", board="#12595c r0.5", small=""),
        P("back_count_bulb", "casino_back_bulb", -1.6, -12.5, 0, 3.1), P("back_bench_bulb", "casino_back_bulb", -3.0, -14.2, 0, 3.1, rep=(2, 1, 2.6, 0)),
        P("back_vault", "casino_back_vault", *VAULT, -90), P("back_vault_plate", "document", 3.48, -10.72, -90, 1.55, text="casino_back/plate", standing=True),
        P("back_lining", "casino_back_lining", 5.8, -12.6), P("back_hoard", "casino_back_hoard", 5.8, -12.6, -90),
        *[P(f"back_mirror_{g[0]}", "casino_back_mirror", g[4][0], g[4][2], 0, 3.7) for g in GLASSES],
    ]
    eye = on(1,
        P("back_loft", "casino_back_loft", 0, -10), P("back_catwalk", "casino_back_catwalk", 0, -11.3),
        *[P(f"back_glass_{id}", "casino_back_glass", gx, -12.62, number=n, title=t, eye=list(at), look=yaw, tilt=pitch, swing=list(turn), rehearsal=table) for id, n, t, gx, at, yaw, pitch, turn, table in GLASSES],
        P("back_stool_a", "casino_back_stool", -1.25, -10.88, 0, DECK), P("back_stool_b", "casino_back_stool", 3.7, -10.88, 0, DECK),
        P("back_binoculars", "casino_back_binoculars", -3.65, -10.63, 180, DECK),
        P("back_desk", "casino_back_desk", -1.0, -5.52, 180), P("back_desk_chair", "casino_back_chair", -1.1, -6.35),
        P("back_phone", "casino_back_phone", -0.38, -5.45, 180, 0.77), P("back_log", "document", -1.12, -5.68, 184, 0.776, text="casino_back/log"),
        P("back_desk_lamp", "casino_back_lamp", -1.32, -5.32, 180, 0.77),
        P("back_index", "casino_back_index", -5.4, -5.15, 180), P("back_stand", "casino_back_stand", 2.4, -5.42, 180),
        P("back_file", "casino_back_flip", 2.95, -5.42, 180, 0.96, sheet="file", pages=6, title="Known faces"), P("back_tricks", "casino_back_flip", 1.85, -5.42, 180, 0.96, sheet="tricks", pages=6, title="The book of tricks"),
        P("back_side_table", "casino_back_side_table", 5.3, -5.42, 180), P("back_coffee", "casino_back_coffee", 5.3, -5.42, 180, 0.76),
        P("back_rules", "document", 4.1, -5.15, 180, 1.62, text="casino_back/rules", standing=True),
        P("back_bulb", "casino_back_bulb", -5.55, -9.3, 0, 2.98, rep=(2, 1, 11.1, 0)), P("back_bulb_desk", "casino_back_bulb", -1.0, -6.0, 0, 2.98), P("back_bulb_stand", "casino_back_bulb", 2.6, -6.0, 0, 2.98), P("back_bulb_walk", "casino_back_bulb", 0, -11.3, 0, 2.98),
        P("back_reels", "casino_back_reels", 7.6, -6.3, -90, cans=True),
        sign("back_hush", 1.85, -14.78, 0, 2.2, "WALK SOFTLY", 2.4, 0.62, style="plain", board="#3a1730 r0.6", small=""),
    )
    lights = [
        Lt("back_hall", -5, -7.4, 2.95, (0.3, 0.3), 1.1, 6.5, WARM, panel=False, rep=(3, 1, 5, 0)),
        Lt("back_cage_light", CAGE - 2.4, -11.1, 2.9, (0.3, 0.3), 0.9, 5, WARM, panel=False, rep=(2, 1, 4.4, 0)),
        Lt("back_table_light", x, z + 0.2, 3.3, (0.4, 0.3), 1.3, 4.5, "#ffe2b8", panel=False),
        Lt("back_count_light", -1.2, -13.4, 3.1, (0.3, 0.3), 1.0, 5, WARM, panel=False),
        Lt("back_vault_light", 5.9, -12.6, 2.7, (0.3, 0.3), 1.1, 4.5, "#ffe2b8", panel=False),
    ] + on(1,
        Lt("back_eye_ways", -5.55, -9.0, 2.85, (0.2, 0.2), 0.7, 5, "#ffb870", panel=False, rep=(2, 1, 11.1, 0)),
        Lt("back_eye_desk", -1.0, -6.1, 2.85, (0.2, 0.2), 0.8, 4.5, "#ffb870", panel=False),
        Lt("back_eye_stand", 2.8, -6.2, 2.85, (0.2, 0.2), 0.8, 4.5, "#ffb870", panel=False),
        Lt("back_eye_walk", 0, -11.4, 2.85, (0.2, 0.2), 0.7, 5.5, "#ffb870", panel=False),
        Lt("back_eye_glow", -3.7, -12.6, 0.9, (0.6, 0.4), 0.35, 3.5, "#ffcf96", panel=False, rep=(2, 1, 7.4, 0)),
    )
    return {"walls": walls, "props": hall + count + eye, "lights": lights}


VIEWS = [
    {"name": "hall", "level": 61, "at": [-7.0, 1.67, -6.4], "yaw": -62, "pitch": -2},
    {"name": "cage", "level": 61, "at": [-0.4, 1.67, -6.2], "yaw": 6, "pitch": 0},
    {"name": "window", "level": 61, "at": [2.4, 1.67, -8.9], "yaw": 8, "pitch": -22},
    {"name": "board", "level": 61, "at": [5.6, 1.67, -7.4], "yaw": 0, "pitch": 2},
    {"name": "count", "level": 61, "at": [-7.2, 1.67, -10.8], "yaw": -62, "pitch": -12},
    {"name": "machines", "level": 61, "at": [-1.6, 1.67, -13.35], "yaw": 5, "pitch": -28},
    {"name": "drawers", "level": 61, "at": [-5.0, 1.67, -11.2], "yaw": 55, "pitch": -16},
    {"name": "vault", "level": 61, "at": [0.3, 1.67, -11.9], "yaw": -78, "pitch": -4},
    {"name": "vault_inside", "level": 61, "at": [4.1, 1.67, -12.6], "yaw": -90, "pitch": -12},
    {"name": "vault_ivy", "level": 61, "at": [6.6, 1.67, -12.6], "yaw": -90, "pitch": -22},
    {"name": "wall", "level": 61, "at": [-3.6, 1.67, -11.4], "yaw": 12, "pitch": -2},
    {"name": "eye", "level": 62, "at": [-7.2, 1.67, -8.0], "yaw": -62, "pitch": -4},
    {"name": "eye_desk", "level": 62, "at": [1.6, 1.67, -9.0], "yaw": 168, "pitch": -8},
    {"name": "eye_corner", "level": 62, "at": [4.4, 1.67, -8.6], "yaw": -130, "pitch": -12},
    {"name": "lamp", "level": 61, "at": [-1.3, 1.67, -11.5], "yaw": 0, "pitch": -45},
    {"name": "eye_walk", "level": 62, "at": [-3.6, 2.12, -11.6], "yaw": -40, "pitch": -30},
    {"name": "eye_coffee", "level": 62, "at": [5.3, 1.67, -6.4], "yaw": 180, "pitch": -45},
    {"name": "eye_log", "level": 62, "at": [-0.8, 1.67, -6.4], "yaw": 180, "pitch": -42},
    {"name": "eye_binoculars", "level": 62, "at": [-3.0, 2.12, -11.5], "yaw": 140, "pitch": -25},
    {"name": "use_dial", "fov": 48, "level": 61, "at": [2.2, 1.67, -12.6], "yaw": -90, "pitch": 0, "station": "Generated/Props/BackVault/Station", "use": True},
    {"name": "use_file", "fov": 50, "level": 62, "at": [2.95, 1.67, -6.4], "yaw": 180, "pitch": -20, "station": "Generated/Props/BackFile/Station", "use": True},
    {"name": "use_cash", "fov": 62, "level": 61, "at": [-3.9, 1.67, -9.1], "yaw": 0, "pitch": -20, "station": "Generated/Props/BackWindowCash/Station", "use": True},
    {"name": "use_rehearsal", "fov": 44, "level": 62, "at": [-4.9, 2.12, -11.5], "yaw": 0, "pitch": -30, "station": "Generated/Props/BackGlassRehearsal/Station", "use": True},
    {"name": "use_rehearsal_cards", "fov": 26, "level": 62, "at": [-4.9, 2.12, -11.5], "yaw": 0, "pitch": -30, "station": "Generated/Props/BackGlassRehearsal/Station", "use": True, "call": ["show_moment", "daub", 1, "cards", 7.6], "look": [0, -5]},
    {"name": "use_rehearsal_late", "fov": 26, "level": 62, "at": [-4.9, 2.12, -11.5], "yaw": 0, "pitch": -30, "station": "Generated/Props/BackGlassRehearsal/Station", "use": True, "call": ["show_moment", "late", 2, "cards", 11.8], "look": [0, -5]},
    {"name": "use_rehearsal_dice", "fov": 18, "level": 62, "at": [-4.9, 2.12, -11.5], "yaw": 0, "pitch": -30, "station": "Generated/Props/BackGlassRehearsal/Station", "use": True, "call": ["show_moment", "load", 0, "dice", 13.9], "look": [0, -4]},
]
