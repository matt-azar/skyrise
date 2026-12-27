"""The Forum: the square on level 31, with the rostra, the bier and Caesar's mantle, and the
gallery round it on level 32. Scenes 3.2 and 2.3. What moves is in game/props/rome/forum_*.gd.

The rostra stands against the south windows and faces north, toward the elevator. Its crowd is
only shadows on the paving, voices, and in the end torches (forum_crowd.gd).
"""
import random

from rome_kit import *

S = "rome/forum_"
ROSTRA = (0, 13.2) # Its front is at z = 11.6 and its top 1.2 m up.
HIGH = 1.2
IVY = ("#2f4a27 r0.9", "#3d5c2e r0.9", "#263d24 r0.9")
LAUREL = "#3f5233 r0.85"
BLACK = "#1d1a19 r0.8"
BAND = "#e0d2b0 r0.85"
BRIGHT = "#a37c46 r0.38 m0.45" # Bronze that is handled, or meant to be seen from afar.
PANEL_RED, PANEL_OCHRE = "#6e2419 r0.85", "#a9782f r0.85"


def along(parts, dx=0, dy=0, dz=0):
    """The same parts, moved."""
    return [{**p, "at": [rn(p["at"][0] + dx), rn(p["at"][1] + dy), rn(p["at"][2] + dz)]} for p in parts]


def ram(z=0.0, size=1.0):
    """The bronze beak of a galley, sticking out of a wall toward +Z: three blades on a tapering sheath."""
    k = size
    blade = lambda out: [[-0.2 * k, 0], [0.2 * k, 0], [0.15 * k, 0.2 * k], [0.05 * k, 0.3 * k], [0.0, out * k], [-0.05 * k, 0.3 * k], [-0.15 * k, 0.2 * k]]
    parts = [b(0.34 * k, 0.5 * k, 0.1 * k, 0, -0.04 * k, z + 0.05, BRIGHT, r=0.03 * k), b(0.26 * k, 0.42 * k, 0.22 * k, 0, 0, z + 0.2 * k, BRIGHT, r=0.05 * k), b(0.13 * k, 0.32 * k, 0.24 * k, 0, 0.05 * k, z + 0.4 * k, BRIGHT, r=0.04 * k)]
    for y, out in ((0.06, 0.5), (0.2, 0.62), (0.34, 0.5)): # A prism lying down points its top toward -Z, or toward +Z with 90.
        parts.append(prism(blade(out), 0.035 * k, 0, y * k + 0.0175 * k - out * k / 2, z + (0.24 + out / 2) * k, BRIGHT, turn=[90, 0, 0]))
    parts += [b(0.1 * k, 0.1 * k, 0.36 * k, 0, 0.46 * k, z + 0.18 * k, DARKWOOD), tube([[0, 0.5 * k, z + 0.1], [0, 0.6 * k, z + 0.26 * k], [0, 0.74 * k, z + 0.28 * k], [0, 0.8 * k, z + 0.18 * k], [0, 0.74 * k, z + 0.12 * k]], 0.026 * k, BRIGHT, sides=8)]
    return parts


def leaves(where, spread, count, seed, mats=IVY, size=0.075):
    """Loose leaves about a line of points, flat against z = 0 and hanging a little off it."""
    dice = random.Random(seed)
    leaf = [[0, 0], [0.5, 0.34], [0.36, 0.62], [0, 1.0], [-0.36, 0.62], [-0.5, 0.34]]
    made = []
    for _ in range(count):
        i = dice.randrange(len(where) - 1)
        t = dice.random()
        x, y = (where[i][k] + (where[i + 1][k] - where[i][k]) * t for k in (0, 1))
        s_ = size * dice.uniform(0.6, 1.3)
        made.append(prism([[p[0] * s_, p[1] * s_] for p in leaf], 0.003, x + dice.gauss(0, spread), y + dice.gauss(0, spread), 0.02 + abs(dice.gauss(0, 0.035)), dice.choice(mats),
                          turn=[dice.uniform(-35, 25), dice.uniform(-40, 40), dice.uniform(110, 250)]))
    return made


def ivy(strands, count, seed):
    """Ivy on a wall. Each strand is a list of [x, y]."""
    parts = []
    for i, line in enumerate(strands):
        parts.append(tube([[x, y, 0.012] for x, y in line], 0.007, "#4a3a28 r0.9", sides=5))
        parts += leaves(line, 0.07, round(count * len(line) / sum(map(len, strands))), seed + i)
    return prop(parts, merge=True)


def rostra():
    front, back, w = 1.6, -1.65, 6.4
    deep = front - back
    mid = (front + back) / 2
    parts = [s(w, HIGH - 0.12, deep, 0, 0, mid, BLOCKS), s(w + 0.02, 0.12, deep + 0.02, 0, HIGH - 0.12, mid, MARBLE), b(w + 0.1, 0.16, 0.1, 0, 0, front + 0.02, MARBLE, r=0.02), b(w + 0.08, 0.05, 0.06, 0, HIGH - 0.19, front + 0.01, MARBLE, r=0.015),
             b(w - 0.1, 0.12, 0.05, 0, 0.3, front + 0.01, DARKWOOD), b(w - 0.1, 0.09, 0.05, 0, 0.74, front + 0.01, DARKWOOD)]
    for x in (-2.55, -1.28, 0, 1.28, 2.55):
        parts += along(ram(0.0, 0.82), x, 0.3, front)
    for x in (-1.92, -0.64, 0.64, 1.92): # Laurel between the beaks
        parts += [tube([[x - 0.5, 0.86, 0], [x - 0.25, 0.7, 0.02], [x, 0.64, 0.03], [x + 0.25, 0.7, 0.02], [x + 0.5, 0.86, 0]], 0.022, LAUREL, z=front + 0.035, sides=6)]
    for side in (-1, 1): # Low screens, with room between them for whoever speaks
        x = side * 1.98
        parts += [s(2.42, 0.1, 0.13, x, HIGH + 0.62, front - 0.09, MARBLE, r=0.015), b(2.42, 0.08, 0.11, x, HIGH, front - 0.09, MARBLE), hit(2.42, 0.62, 0.09, x, HIGH, front - 0.09)]
        parts += [b(0.13, 0.62, 0.12, x + o, HIGH, front - 0.09, MARBLE) for o in (-1.14, -0.38, 0.38, 1.14)]
        for o in (-0.76, 0, 0.76):
            parts += [b(0.045, 0.78, 0.035, x + o, HIGH - 0.04, front - 0.09, BRONZE, turn=[0, 0, t]) for t in (46, -46)] + [cyl(0.13, 0.05, x + o, HIGH + 0.325, front - 0.09, BRONZE, turn=[90, 0, 0])]
    # The end away from the steps
    parts += [s(0.13, 0.1, 2.9, -w / 2 + 0.09, HIGH + 0.62, -0.1, MARBLE, r=0.015), hit(0.09, 0.62, 2.9, -w / 2 + 0.09, HIGH, -0.1), b(0.11, 0.08, 2.9, -w / 2 + 0.09, HIGH, -0.1, MARBLE)] + [b(0.12, 0.62, 0.13, -w / 2 + 0.09, HIGH, z, MARBLE) for z in (-1.4, -0.7, 0, 0.7)]
    # The pulpit, with crimson over it
    parts += [s(0.46, 0.86, 0.3, 0, HIGH, front - 0.3, CARVED, r=0.02), b(0.56, 0.08, 0.4, 0, HIGH, front - 0.3, CARVED, r=0.02), b(0.6, 0.045, 0.44, 0, HIGH + 0.87, front - 0.31, BRONZE, r=0.012, turn=[-14, 0, 0]),
              b(0.36, 0.55, 0.015, 0, HIGH + 0.36, front - 0.143, CRIMSON), b(0.37, 0.03, 0.02, 0, HIGH + 0.345, front - 0.142, GOLD), b(0.36, 0.014, 0.36, 0, HIGH + 0.915, front - 0.31, CRIMSON, turn=[-14, 0, 0])]
    return prop(parts, script=S + "rostra", merge=True)


def naval_column():
    """A column with the beaks of taken ships, and a bronze ball on top."""
    parts = [s(1.3, 0.35, 1.3, 0, 0, 0, BLOCKS), s(1.05, 0.95, 1.05, 0, 0.35, 0, MARBLE), b(1.17, 0.1, 1.17, 0, 0.35, 0, MARBLE, r=0.03), b(1.17, 0.1, 1.17, 0, 1.2, 0, MARBLE, r=0.03)]
    parts += along(column(5.4, r=0.3), 0, 1.3, 0)
    for y in (3.0, 4.35):
        for i, turn in enumerate((0, 90, 180, 270)):
            a = math.radians(turn)
            for p in ram(0.0, 0.62):
                x, z = p["at"][0], p["at"][2] + 0.26
                q = {**p, "at": [rn(x * math.cos(a) + z * math.sin(a)), rn(p["at"][1] + y), rn(-x * math.sin(a) + z * math.cos(a))]}
                if p["shape"] == "tube" if "shape" in p else False:
                    q["points"] = [[rn(u[0] * math.cos(a) + (u[2] + 0.26) * math.sin(a)), u[1], rn(-u[0] * math.sin(a) + (u[2] + 0.26) * math.cos(a))] for u in p["points"]]
                    q["at"] = [0, rn(p["at"][1] + y), 0]
                    q["size"] = [0.9, q["size"][1], 0.9]
                elif "turn" in p: # Lying prisms: turn about y after x.
                    q["turn"] = [90, turn, 0]
                else:
                    q["turn"] = [0, turn, 0]
                parts.append(q)
    parts += [cyl(0.5, 0.14, 0, 6.7, 0, BRONZE), sph(0.44, 0.44, 0.44, 0, 6.82, 0, BRONZE, sides=20)]
    return prop(parts, merge=True)


def bier():
    """The stand under Caesar's bier, heaped with brushwood. forum_bier.gd lays the bier on it, and lights it."""
    dice = random.Random(3)
    parts = [s(3.0, 0.14, 1.9, 0, 0, 0, BLOCKS), s(2.5, 0.5, 1.3, 0, 0.14, 0, BLOCKS), b(2.62, 0.07, 1.42, 0, 0.62, 0, MARBLE, r=0.02), hit(2.6, 1.0, 1.36, 0, 0, 0)]
    for side in (-1, 1): # Dark cloth down the long sides, with a hem
        parts += [b(2.3, 0.46, 0.02, 0, 0.23, side * 0.665, "#3a2f2c r1"), b(2.3, 0.03, 0.024, 0, 0.23, side * 0.667, GOLD), b(2.3, 0.02, 1.3, 0, 0.685, 0, "#3a2f2c r1")]
        parts += [tube([[x - 0.36, 0.6, 0], [x - 0.18, 0.47, side * 0.02], [x, 0.43, side * 0.03], [x + 0.18, 0.47, side * 0.02], [x + 0.36, 0.6, 0]], 0.03, LAUREL, z=side * 0.69, sides=6) for x in (-0.76, 0, 0.76)]
    for _ in range(46): # Brushwood along the step
        side = dice.choice((-1, 1))
        parts.append(cyl(dice.uniform(0.025, 0.055), dice.uniform(0.35, 0.8), dice.uniform(-1.2, 1.2), 0.0 + dice.uniform(0.0, 0.05), side * dice.uniform(0.76, 0.86), dice.choice((WOOD, DARKWOOD, "#574432 r0.95")), turn=[dice.uniform(-10, 10), dice.uniform(-14, 14), 90 + dice.uniform(-14, 14)]))
    return prop(parts, script=S + "bier", merge=True)


def mantle():
    """The pole that Caesar's mantle hangs from. The cloth is made by forum_mantle.gd."""
    return prop([s(0.62, 0.16, 0.5, 0, 0, 0, BLOCKS), b(0.68, 0.05, 0.56, 0, 0.13, 0, MARBLE, r=0.012), cyl(0.055, 2.15, 0, 0.16, -0.085, DARKWOOD), cyl(0.045, 1.62, 0, 1.26, -0.045, DARKWOOD, turn=[0, 0, 90]),
                 lathe([[0.028, 0], [0.035, 0.03], [0.02, 0.06], [0.05, 0.12], [0.0, 0.34]], 0, 2.29, -0.07, BRONZE, sides=10), *[sph(0.07, 0.07, 0.07, x, 2.035, -0.045, BRONZE, sides=10) for x in (-0.82, 0.82)],
                 tube([[-0.04, 2.03, -0.07], [0.0, 2.07, -0.02], [0.04, 2.1, -0.07]], 0.012, "#a58d5e r1"), hit(1.3, 1.5, 0.12, 0, 0.6, -0.04)], script=S + "mantle", merge=True)


def bequest():
    """A camp table by the bier: the will, the money and the count."""
    return prop([s(1.5, 0.05, 0.62, 0, 0.77, 0, WOOD, r=0.01), *[b(0.05, 0.98, 0.05, x, -0.1, z, DARKWOOD, turn=[t, 0, 0]) for x in (-0.62, 0.62) for z, t in ((0, 32), (0, -32))], b(1.24, 0.04, 0.04, 0, 0.36, 0, DARKWOOD), hit(1.4, 0.77, 0.4, 0, 0, 0),
                 b(0.6, 0.006, 0.66, -0.42, 0.821, 0.01, CANVAS), b(0.6, 0.16, 0.006, -0.42, 0.665, 0.338, CANVAS),
                 # The money: a bronze cup and a counting board
                 b(0.44, 0.018, 0.3, 0.3, 0.82, 0.06, DARKWOOD, r=0.006), *[b(0.42, 0.004, 0.004, 0.3, 0.838, 0.06 + z, "#c9b27c r0.8") for z in (-0.1, 0, 0.1)],
                 b(0.09, 0.012, 0.09, 0.05, 0.82, -0.2, "#cfc4a4 r0.8")], script=S + "bequest", merge=True)


def stall():
    """A market stall left in a hurry on a holiday. It faces +Z."""
    dice = random.Random(11)
    w, d = 1.9, 0.75
    parts = [s(w, 0.05, d, 0, 0.82, 0, PLANK), *[s(0.07, 0.82, 0.07, x, 0, z, WOOD) for x in (-0.88, 0.88) for z in (-0.3, 0.3)], b(w - 0.1, 0.03, d - 0.1, 0, 0.24, 0, WOOD), hit(w, 0.8, 0.1, 0, 0, 0.25), b(w, 0.42, 0.012, 0, 0.4, 0.365, CANVAS),
             *[cyl(0.05, 2.45, x, 0, z, WOOD, solid=True) for x in (-0.98, 0.98) for z in (0.42, -0.5)]]
    for i in range(8): # A striped awning, sagging, with a corner loose
        x = -0.875 + i * 0.25
        mat = ("#8a6a34 r1", "#c9b68c r1")[i % 2]
        parts += [b(0.25, 0.012, 0.62, x, 2.4, -0.18, mat, turn=[10, 0, 0]), b(0.25, 0.012, 0.66, x, 2.27, 0.42, mat, turn=[16, 0, 0]), prism([[-0.125, 0.18], [0.125, 0.18], *arc(0, 0.09, 0.125, 0, -180, 6)], 0.01, x, 2.02 - (0.12 if i == 7 else 0), 0.745, mat, turn=[0, 0, 14 if i == 7 else 0])]
    parts += [find("basket", -0.62, 0.87, 0.02, 4), *heap(["apple_red", "apple_gold", "apple_red"], 17, -0.62, 0.9, 0.02, 0.36, 0.27, 3), find("basket", -0.1, 0.87, -0.02, -3), *heap(["onion"], 19, -0.1, 0.9, -0.02, 0.36, 0.27, 5)]
    parts += [*heap(["pear_ripe", "pear_green"], 9, 0.32, 0.875, 0.14, 0.26, 0.24, 8), *heap(["pomegranate"], 6, 0.36, 0.87, -0.17, 0.3, 0.2, 9, layers=2)]
    parts += [find("jug_clay", 0.68, 0.87, -0.16, 200), find("jug_round", 0.84, 0.87, 0.05, 100), find("bowl_red", 0.62, 0.87, 0.16), *[find("fig", 0.62 + 0.035 * math.cos(q), 0.9, 0.16 + 0.035 * math.sin(q), q * 80, tip=(70, 20 * q)) for q in (0, 1.6, 3.1, 4.7)], find("mug", 0.83, 0.87, 0.26, 40)]
    # Underneath, and what has rolled off
    parts += [find("jar_eared", -0.62, 0.27, 0.0, 30), find("pot_cooking", -0.22, 0.27, 0.02, 80), find("jug_clay", 0.12, 0.27, -0.03, 140), find("amphora", 0.62, 0.36, 0.0, 0, 0.95, tip=(0, 84))]
    parts += [find("apple_gold", 0.2, 0.0, 0.85, 40, tip=(30, 0)), find("onion", -0.1, 0.0, 1.1, 10, tip=(80, 0)), find("apple_red", 0.75, 0.0, 0.95, 190, tip=(0, 60))]
    return prop(parts, models=[model("wooden_crate_01", 1.55, 0, -0.05, 14, scale=0.8)], merge=True)


def notice_wall(long, seed):
    """A painted wall: red below, a black line, and ochre panels above. The wall is z = 0."""
    parts = [b(long, 1.02, 0.03, 0, 0, 0.015, RED), b(long, 0.09, 0.045, 0, 0, 0.022, BLACK), b(long, 0.055, 0.04, 0, 1.02, 0.02, BLACK), b(long, 0.012, 0.043, 0, 1.075, 0.02, BAND), b(long, 2.2, 0.012, 0, 1.08, 0.006, OCHRE), b(long, 0.12, 0.06, 0, 3.26, 0.03, LIME, r=0.02), b(long, 0.03, 0.05, 0, 3.22, 0.025, "#6e2419 r0.8")]
    n = max(1, round(long / 1.6))
    step = long / n
    for i in range(n):
        x = -long / 2 + step * (i + 0.5)
        w, h, y = step - 0.34, 1.62, 1.34
        for inset, thick, mat in ((0, 0.022, PANEL_RED), (0.06, 0.008, BAND)):
            a, c = w - 2 * inset, h - 2 * inset
            parts += [b(a, thick, 0.017, x, y + inset + k * (c - thick), 0.0085, mat) for k in (0, 1)] + [b(thick, c, 0.017, x + e * (a - thick) / 2, y + inset, 0.0085, mat) for e in (-1, 1)]
        parts.append(b(0.02, 1.0, 0.05, x - step / 2, 0.04, 0.022, BLACK) if i else b(0.02, 1.0, 0.05, -long / 2 + 0.012, 0.04, 0.022, BLACK))
    return prop(parts, merge=True)


def beams(long, across, n):
    """Timber under a gallery, `long` along x and `across` along z. Put it at y = 3.45."""
    return prop([b(0.16, 0.22, across, -long / 2 + long * (i + 0.5) / n, 0.07, 0, TIMBER) for i in range(n)] + [b(long, 0.07, 0.1, 0, 0.005, z, TIMBER) for z in (-across / 2 + 0.08,)], merge=True)


def beam_course(long):
    """The stone course that columns carry, along x, with a row of dentils on both faces."""
    parts = [b(long, 0.2, 0.42, 0, 0, 0, MARBLE), b(long, 0.09, 0.5, 0, 0.2, 0, MARBLE, r=0.012)]
    return prop(parts + [b(0.07, 0.06, 0.48, -long / 2 + 0.1 + i * 0.16, 0.15, 0, MARBLE) for i in range(int((long - 0.1) / 0.16))], merge=True)


def door_frame():
    """Round one of the openings in the side walls, 2.2 wide and 2.9 high. The wall is z = 0."""
    return prop([*[b(0.27, 2.9, 0.09, side * 1.23, 0, 0.045, MARBLE) for side in (-1, 1)], *[b(0.32, 0.2, 0.13, side * 1.23, 0, 0.06, MARBLE, r=0.015) for side in (-1, 1)], b(2.74, 0.24, 0.1, 0, 2.895, 0.05, MARBLE), b(2.92, 0.08, 0.18, 0, 3.14, 0.09, MARBLE, r=0.02),
                 *[b(0.12, 0.18, 0.13, side * 1.23, 2.93, 0.09, CARVED, r=0.02) for side in (-1, 1)]], merge=True)


def pilaster(high):
    return prop([b(0.62, 0.3, 0.2, 0, 0, 0.1, MARBLE), b(0.58, 0.08, 0.18, 0, 0.3, 0.09, MARBLE, r=0.02), b(0.46, high - 0.8, 0.12, 0, 0.38, 0.06, MARBLE), *[b(0.05, high - 1.1, 0.02, x, 0.55, 0.12, MARBLE) for x in (-0.15, 0, 0.15)],
                 b(0.52, 0.05, 0.15, 0, high - 0.44, 0.075, MARBLE), b(0.56, 0.16, 0.18, 0, high - 0.38, 0.09, MARBLE, r=0.04), b(0.66, 0.1, 0.22, 0, high - 0.2, 0.11, MARBLE), *[cyl(0.13, 0.05, x, high - 0.36, 0.18, MARBLE, turn=[90, 0, 0]) for x in (-0.24, 0.24)], hit(0.6, 2.2, 0.18, 0, 0, 0.09)], merge=True)


def cornice(long, high=0.34):
    parts = [b(long, high * 0.5, 0.14, 0, 0, 0.07, MARBLE), b(long, high * 0.2, 0.24, 0, high * 0.5, 0.12, MARBLE, r=0.015), b(long, high * 0.3, 0.32, 0, high * 0.7, 0.16, MARBLE, r=0.03)]
    return prop(parts + [b(0.09, high * 0.18, 0.2, -long / 2 + 0.15 + i * 0.2, high * 0.34, 0.1, MARBLE) for i in range(int((long - 0.2) / 0.2))], merge=True)


def temple_front():
    """The gable over the gallery's elevator, on the wall. Its foot is y = 0."""
    w, h = 3.6, 0.62
    parts = [b(2 * w, 0.14, 0.2, 0, 0, 0.1, MARBLE), b(2 * w + 0.16, 0.07, 0.3, 0, 0.14, 0.15, MARBLE, r=0.015), prism([[-w, 0], [w, 0], [0, h]], 0.06, 0, 0.21, 0.03, BLOCKS)]
    lean = math.degrees(math.atan2(h, w))
    long = math.hypot(w, h)
    for side in (-1, 1):
        parts += [b(long + 0.05, 0.08, 0.28, side * w / 2, 0.21 + h / 2 - 0.02, 0.14, MARBLE, turn=[0, 0, -side * lean]), lathe([[0, 0], [0.09, 0.02], [0.05, 0.1], [0.1, 0.17], [0, 0.3]], side * (w - 0.05), 0.21, 0.14, BRONZE, sides=10)]
    # A wreath with nothing in it
    parts += [tube([[0.17 * math.cos(math.tau * i / 16), 0.24 + 0.17 + 0.17 * math.sin(math.tau * i / 16), 0.08] for i in range(17)], 0.028, BRONZE, sides=6), tube([[-0.05, 0.21, 0.1], [0, 0.26, 0.11], [0.05, 0.2, 0.1]], 0.012, BRONZE)]
    return prop(parts, merge=True)


def fountain():
    """A lion's spout over a trough. The wall is z = 0."""
    return prop([s(1.0, 0.1, 0.5, 0, 0, 0.26, BLOCKS), s(0.96, 0.4, 0.05, 0, 0.1, 0.46, CARVED), b(1.0, 0.06, 0.09, 0, 0.5, 0.46, CARVED, r=0.02), *[s(0.05, 0.4, 0.44, x, 0.1, 0.25, CARVED) for x in (-0.455, 0.455)], *[b(0.09, 0.06, 0.5, x, 0.5, 0.25, CARVED, r=0.02) for x in (-0.455, 0.455)],
                 b(0.9, 0.05, 0.42, 0, 0.1, 0.25, BLOCKS), b(0.86, 1.8, 0.06, 0, 0, 0.03, CARVED), b(0.98, 0.09, 0.12, 0, 1.8, 0.06, CARVED, r=0.02), prism([[-0.46, 0], [0.46, 0], [0, 0.24]], 0.08, 0, 1.89, 0.04, CARVED), cyl(0.36, 0.05, 0, 1.13, 0.085, CARVED, turn=[90, 0, 0]),
                 tube([[0, 1.2, 0.2], [0, 1.2, 0.3], [0, 1.185, 0.315]], 0.018, BRONZE), hit(1.0, 0.56, 0.5, 0, 0, 0.25)], models=[model("lion_head", 0, 1.06, 0.12, scale=0.75)], script=S + "fountain", merge=True)


def waiting_stone():
    """Where Artemidorus stood: a mounting block, worn hollow by him."""
    return prop([s(1.0, 0.09, 0.9, 0, 0, 0, BLOCKS), *[sph(0.115, 0.008, 0.29, x, 0.087, 0.06, "#6f6a5e r0.5", sides=16) for x in (-0.23, -0.05)], s(0.3, 1.16, 0.26, 0.62, 0, 0.18, CARVED, r=0.02), b(0.38, 0.1, 0.34, 0.62, 0, 0.18, CARVED, r=0.02), b(0.38, 0.06, 0.34, 0.62, 1.13, 0.18, CARVED, r=0.02)], script=S + "artemidorus", merge=True)


def water_clock():
    """A tall bronze water clock. A float in the glass carries the pointer up the hours. The wall is behind it."""
    parts = [s(0.96, 0.5, 0.52, 0, 0, 0, MARBLE), b(1.04, 0.08, 0.6, 0, 0, 0, MARBLE, r=0.02), b(1.04, 0.07, 0.6, 0, 0.45, 0, MARBLE, r=0.02), hit(0.9, 2.3, 0.4, 0, 0, -0.03),
             # The cistern on two posts, and the pipe down from it
             *[lathe([[0.04, 0], [0.028, 0.04], [0.022, 1.3], [0.04, 1.36]], x, 0.52, -0.16, BRIGHT, sides=12) for x in (-0.38, 0.38)], b(0.92, 0.05, 0.32, 0, 1.88, -0.1, DARKWOOD, r=0.01),
             lathe([[0, 0], [0.13, 0], [0.17, 0.05], [0.18, 0.28], [0.2, 0.3], [0.17, 0.31], [0.15, 0.28], [0.15, 0.06], [0, 0.05]], 0.0, 1.93, -0.1, BRIGHT, sides=22), tube([[0, 1.93, 0], [0, 1.8, 0.02], [0, 1.72, 0.06]], 0.014, BRIGHT, z=-0.1),
             # The hours, painted on a board beside the jar
             b(0.2, 1.16, 0.02, 0.24, 0.56, -0.08, LIME, r=0.004), b(0.22, 1.18, 0.012, 0.24, 0.55, -0.09, DARKWOOD), lathe([[0.15, 0], [0.155, 0.02], [0.13, 0.05], [0.13, 0.03], [0, 0.03]], -0.12, 0.52, 0, BRIGHT, sides=22), lathe([[0.132, 0], [0.138, 0.012], [0.132, 0.024]], -0.12, 1.66, 0, BRIGHT, sides=22),
             # The bell
             tube([[-0.38, 1.88, -0.16], [-0.38, 2.4, -0.16], [-0.3, 2.5, -0.1], [-0.2, 2.5, -0.06]], 0.012, BRIGHT), tube([[-0.2, 2.5, -0.06], [-0.2, 2.42, -0.06]], 0.004, BRIGHT), lathe([[0.0, 0.1], [0.078, 0.055], [0.094, 0], [0.1, 0], [0.085, 0.06], [0.05, 0.11], [0.0, 0.12]], -0.2, 2.31, -0.06, BRIGHT, sides=20)]
    return prop(parts, script=S + "clock", merge=True)


def sundial():
    return prop([lathe([[0.2, 0], [0.2, 0.06], [0.1, 0.12], [0.09, 0.7], [0.13, 0.78], [0.13, 0.82]], 0, 0, 0, CARVED, sides=20, solid=True), s(0.42, 0.06, 0.42, 0, 0.82, 0, CARVED, r=0.01), cyl(0.36, 0.008, 0, 0.88, 0, BRIGHT),
                 prism([[-0.12, 0], [0.1, 0], [-0.12, 0.13]], 0.008, 0, 0.888, 0, BRIGHT, turn=[0, 90, 0])], script=S + "sundial", merge=True)


def cap_basket():
    return prop([lathe([[0, 0], [0.18, 0], [0.24, 0.3], [0.25, 0.34], [0.23, 0.34], [0.17, 0.03], [0, 0.03]], 0, 0, 0, "#8d6f42 r0.95", sides=22), *[lathe([[0.19 + i * 0.012, 0], [0.198 + i * 0.012, 0.012], [0.19 + i * 0.012, 0.024]], 0, 0.06 + i * 0.07, 0, "#a5854f r0.95", sides=22) for i in range(4)], hit(0.42, 0.34, 0.42, 0, 0, 0),
                 *[lathe([[0.1, 0], [0.105, 0.015], [0.09, 0.05], [0.055, 0.1], [0, 0.125]], x, 0.2, z, m, sides=14, turn=t) for x, z, m, t in ((0.06, 0.04, "#8c8068 r1", [20, 0, 15]), (-0.08, 0.03, "#6d5a44 r1", [-14, 0, -22]), (0, -0.09, "#a39471 r1", [-20, 0, 8]), (0.02, 0.0, "#75323a r1", [8, 0, -12]))]], script=S + "caps", merge=True)


def rubble(seed):
    """Broken marble: a drum, a scroll and chips."""
    dice = random.Random(seed)
    return prop([s(0.62, 0.42, 0.5, 0, 0, 0, MARBLE, r=0.03, turn=[0, 14, 0]), cyl(0.5, 0.55, 0.62, 0.0, 0.12, MARBLE, solid=True, turn=[0, 0, 90]), cyl(0.52, 0.05, 0.62, 0.225, 0.12, MARBLE, turn=[0, 0, 90]),
                 *[b(dice.uniform(0.06, 0.2), dice.uniform(0.04, 0.12), dice.uniform(0.06, 0.18), dice.uniform(-0.6, 1.1), 0, dice.uniform(-0.45, 0.5), MARBLE, turn=[0, dice.uniform(0, 90), 0], r=0.012) for _ in range(9)]], merge=True)


def litter(seed, w, d, n):
    """Trodden petals, straw and leaves."""
    dice = random.Random(seed)
    return prop([b(dice.uniform(0.03, 0.07), 0.003, dice.uniform(0.02, 0.05), dice.uniform(-w / 2, w / 2), 0.004 + dice.random() * 0.004, dice.uniform(-d / 2, d / 2), dice.choice(("#7a1b1f r0.9", "#8f2a26 r0.9", "#4c5a34 r0.9", "#a88f58 r1", "#5c4a30 r1")), turn=[0, dice.uniform(0, 180), dice.uniform(-8, 8)]) for _ in range(n)], merge=True)


PROPS = {
    "rome_forum_rostra": rostra(), "rome_forum_naval_column": naval_column(), "rome_forum_bier": bier(), "rome_forum_mantle": mantle(), "rome_forum_bequest": bequest(), "rome_forum_stall": stall(),
    "rome_forum_crowd": prop([], script=S + "crowd"), "rome_forum_playbill": prop([b(0.72, 1.02, 0.03, 0, 0, 0.015, DARKWOOD, r=0.006)], script=S + "board"), "rome_forum_record": prop([s(0.5, 0.12, 0.4, 0, 0, 0, BLOCKS), cyl(0.06, 1.2, 0, 0.1, -0.03, DARKWOOD), b(0.62, 0.66, 0.03, 0, 0.98, 0.015, DARKWOOD, r=0.006), hit(0.5, 1.6, 0.12, 0, 0, 0)], script=S + "board"),
    "rome_forum_wall_long": notice_wall(6.18, 1), "rome_forum_wall_core": notice_wall(6.0, 2), "rome_forum_wall_end": notice_wall(2.2, 3), "rome_forum_wall_corner": notice_wall(3.2, 4),
    "rome_forum_beams_side": beams(10.4, 1.76, 8), "rome_forum_beams_north": beams(15.7, 3.05, 11), "rome_forum_course_north": beam_course(13.4), "rome_forum_course_side": beam_course(10.6),
    "rome_forum_door_frame": door_frame(), "rome_forum_pilaster_tall": pilaster(7.7), "rome_forum_pilaster": pilaster(2.75), "rome_forum_cornice_low": cornice(12.4, 0.28), "rome_forum_temple_front": temple_front(),
    "rome_forum_fountain": fountain(), "rome_forum_waiting_stone": waiting_stone(), "rome_forum_clock": water_clock(), "rome_forum_sundial": sundial(), "rome_forum_caps": cap_basket(),
    "rome_forum_honor": prop([*plinth(0.42, 1.05, 0.42), b(0.36, 0.12, 0.01, 0, 0.62, 0.212, "#b8945c r0.4 m0.3"), hit(0.4, 0.5, 0.34, 0, 1.05, 0)], script=S + "honor"),
    "rome_forum_form": prop([s(1.7, 0.05, 0.32, 0, 0.4, 0, PLANK, r=0.01), *[b(0.05, 0.42, 0.28, x, 0, 0, WOOD, turn=[0, 0, t]) for x, t in ((-0.68, 6), (0.68, -6))], b(1.36, 0.06, 0.03, 0, 0.2, 0, WOOD), hit(1.6, 0.4, 0.26, 0, 0, 0)], merge=True, seats=[{"at": [x, 0.45, 0], "size": [0.55, 0.1, 0.36]} for x in (-0.55, 0, 0.55)]),
    "rome_forum_rubble": rubble(5), "rome_forum_petals": litter(8, 4.6, 2.2, 150), "rome_forum_leavings": litter(9, 2.2, 2.6, 80),
    "rome_forum_ivy_tall": ivy([[[0, 7.4], [0.08, 6.3], [-0.06, 5.2], [0.05, 4.0], [-0.04, 3.1]], [[-0.1, 7.4], [-0.24, 6.6], [-0.16, 5.7]], [[0.12, 7.4], [0.3, 6.8], [0.24, 6.0], [0.33, 5.3]]], 260, 20),
    "rome_forum_ivy_hanging": ivy([[[x, 1.6], [x + 0.05, 1.25 - 0.2 * (i % 3)], [x - 0.03, 0.9 - 0.32 * (i % 3)]] for i, x in enumerate((-1.0, -0.72, -0.45, -0.1, 0.2, 0.55, 0.8, 1.05))], 230, 40),
}


def place():
    props, lights, landings, flights = [], [], [], []
    put = lambda id, kind, x, z, yaw=0, y=None, storey=0, **k: props.append({**P(f"forum_{id}", kind, x, z, yaw, y, **k), **({"storey": storey} if storey else {})})
    mine = lambda id: f"rome_forum_{id}"

    up = lambda id, kind, x, z, yaw=0, y=None, **k: put("gallery_" + id, kind, x, z, yaw, y, 1, **k)

    # --- The square
    put("rostra", mine("rostra"), *ROSTRA, 180)
    flights.append(stairs("forum_steps", -5.1, 13.7, -90, 1.8, HIGH, 1.9, BLOCKS, rail=BRONZE))
    props.append(carve("forum_rostra_words", 0, 11.55, 180, 1.02, "VENI · DIC · ABI", 0.13))
    put("crowd", mine("crowd"), 0, 0)
    put("bier", mine("bier"), 0, 8.4)
    put("mantle", mine("mantle"), 2.75, 8.5, 180)
    put("bequest", mine("bequest"), -2.85, 8.6, 180)
    props += [paper("forum_will", -2.43, 8.6, 180, 0.829, "rome_forum/will"), paper("forum_tally", -3.485, 8.56, 177, 0.8215, "rome_forum/tally")]
    put("naval_column", mine("naval_column"), 4.9, 13.5)
    put("stall", mine("stall"), 5.15, 6.6, -90)
    props += [paper("forum_handbill", 4.98, 6.78, -100, 0.872, "rome_forum/plebeians"), paper("forum_handbill_lost", 5.12, 7.02, -75, 0.873, "rome_forum/slippers"), paper("forum_handbill_house", 5.2, 7.85, -80, 0.622, "rome_forum/to_let")]
    put("amphora_0", "rome_amphora", 5.75, 8.35); put("amphora_1", "rome_amphora", 5.45, 8.75, 40)
    put("leavings", mine("leavings"), 4.3, 6.8)
    put("petals", mine("petals"), 0, 10.0)
    put("form_0", mine("form"), -2.3, 6.15, 4); put("form_1", mine("form"), 2.2, 6.2, -5); put("form_2", mine("form"), -2.5, 5.3, -3)
    put("mourner", "rome_grieving", -5.05, 8.9, 90); put("friend", "rome_standing", 5.1, 9.6, -90)
    put("statue", "rome_orator", -5.25, 6.9, 110)
    for i, (x, z) in enumerate(((-1.95, 7.2), (1.95, 7.2), (-1.95, 9.75), (1.95, 9.75))):
        put(f"stand_{i}", "rome_lamp_stand", x, z)
    for i, x in enumerate((-3.75, 3.75)):
        put(f"brazier_{i}", "rome_brazier", x, 11.0)
        lights.append(glow(f"forum_brazier_fire_{i}", x, 11.0, 1.5, 0.95, 6.5))
    lights += [glow("forum_bier_fire", 0, 8.4, 2.6, 0.5, 5.0), glow("forum_stall_fire", 4.6, 6.4, 2.2, 0.45, 4.0)]
    put("rubble", mine("rubble"), 6.9, 14.2, 200)
    put("waiting_stone", mine("waiting_stone"), -4.35, 5.55, 180)
    props.append(paper("forum_schedule", -4.97, 5.37, 180, 1.192, "rome_forum/schedule"))
    put("record", mine("record"), -2.75, 11.2, 190, which="speeches")

    # --- The colonnade under the gallery
    for i, x in enumerate((-6.5, -2.4, 2.4, 6.5)):
        put(f"column_north_{i}", mine("column"), x, 4.15)
    for side, x in (("west", -6.5), ("east", 6.5)):
        for i, z in enumerate((6.75, 9.6, 13.4)):
            put(f"column_{side}_{i}", mine("column"), x, z)
        put(f"beams_{side}", mine("beams_side"), x * 7.1 / 6.5, 9.6, 90, 3.45)
        put(f"course_{side}", mine("course_side"), x, 9.7, 90, 3.45)
        yaw = 90 if x < 0 else -90
        put(f"wall_{side}", mine("wall_long"), x * 7.89 / 6.5, 7.25, yaw); up(f"wall_{side}", mine("wall_long"), x * 7.89 / 6.5, 7.25, yaw)
        for i, z in enumerate((3.0, 11.5)):
            put(f"frame_{side}_{i}", mine("door_frame"), x * 7.93 / 6.5, z, yaw)
    put("beams_north", mine("beams_north"), 0, 2.85, 0, 3.45)
    put("course_north", mine("course_north"), 0, 4.15, 0, 3.45)
    put("wall_core_west", mine("wall_core"), -4.85, 1.405); put("wall_core_east", mine("wall_core"), 4.85, 1.405)
    for i, x in enumerate((-6.5, -2.4, 2.4, 6.5)):
        props.append(torch(f"forum_column_torch_{i}", x, 4.34, 0, 1.9))
    for i, x in enumerate((-4.45, 4.45)):
        lights.append(glow(f"forum_colonnade_fire_{i}", x, 4.7, 2.3, 0.6, 5.5))
    props += [torch("forum_west_torch", -7.9, 9.2, 90), torch("forum_east_torch", 7.9, 9.2, -90)]
    lights += [glow("forum_west_fire", -7.4, 8.6, 2.2, 0.55, 4.5), glow("forum_east_fire", 7.4, 8.6, 2.2, 0.55, 4.5)]
    put("fountain", mine("fountain"), -7.9, 7.2, 90)
    props += [paper("forum_notice_vote", 7.86, 6.3, -90, 1.95, "rome_forum/vote", standing=True, fixed=True), paper("forum_notice_senate", 7.86, 7.4, -90, 1.9, "rome_forum/senate", standing=True, fixed=True), paper("forum_notice_rain", -5.4, 1.45, 0, 1.85, "rome_forum/sky", standing=True, fixed=True)]

    # --- The south wall, two storeys of it
    for i, x in enumerate((-6.5, -3.9, -1.3, 1.3, 3.9, 6.5)):
        put(f"pilaster_{i}", mine("pilaster_tall"), x, 14.86, 180)
    put("cornice_middle", mine("cornice_low"), 0, 14.86, 180, 3.55); put("cornice_top", mine("cornice_low"), 0, 14.86, 180, 7.42)
    put("ivy_0", mine("ivy_tall"), -3.95, 14.72, 180); put("ivy_1", mine("ivy_tall"), 6.4, 14.72, 180)

    # --- The gallery on level 32
    up("front", mine("temple_front"), 0, 1.38, 0, 2.92)
    for i, x in enumerate((-4.75, -2.2, 2.2, 4.4)):
        up(f"pilaster_{i}", mine("pilaster"), x, 1.38)
    up("clock", mine("clock"), -5.7, 1.78)
    for i, x in enumerate((-3.05, -3.9)):
        up(f"bust_{i}", "rome_bust", x, 1.75, (6, -4)[i])
    up("honor", mine("honor"), 5.15, 1.75)
    up("bust_2", "rome_bust", 6.05, 1.75, -8)
    up("caps", mine("caps"), 1.7, 4.0)
    up("bench_0", "rome_bench", -2.4, 3.95, 0); up("bench_1", "rome_bench", 4.1, 3.95, 0)
    up("bench_2", "rome_bench", -7.6, 7.0, 90); up("bench_3", "rome_bench", 7.6, 8.6, -90)
    up("sundial", mine("sundial"), -7.55, 9.4, 90)
    up("stand_0", "rome_lamp_stand", -7.65, 5.4); up("stand_1", "rome_lamp_stand", 7.65, 5.4); up("stand_2", "rome_lamp_stand", 7.65, 13.5); up("stand_3", "rome_lamp_stand", -7.65, 13.5)
    for i, (x, z, yaw) in enumerate(((-4.0, 4.36, 0), (3.2, 4.36, 0), (-6.24, 8.6, 90), (6.24, 7.6, -90), (6.24, 11.9, -90))):
        up(f"ivy_{i}", mine("ivy_hanging"), x, z, yaw, -1.62)
    for i, (x, z, yaw) in enumerate(((-7.93, 3.0, 90), (-7.93, 11.5, 90), (7.93, 3.0, -90), (7.93, 11.5, -90))):
        up(f"frame_{i}", mine("door_frame"), x, z, yaw)
    props += [torch("forum_gallery_torch_0", -3.48, 1.39, 0, 1.95, 1), torch("forum_gallery_torch_1", 5.6, 1.39, 0, 1.95, 1), torch("forum_gallery_torch_2", -7.9, 8.2, 90, 1.95, 1), torch("forum_gallery_torch_3", 7.9, 7.2, -90, 1.95, 1)]
    lights += [glow("forum_gallery_fire_0", -4.4, 2.3, 2.3, 0.55, 5.0, storey=1), glow("forum_gallery_fire_1", 5.2, 2.3, 2.3, 0.55, 5.0, storey=1), glow("forum_gallery_fire_2", -7.2, 8.0, 2.2, 0.55, 5.0, storey=1), glow("forum_gallery_fire_3", 7.2, 7.4, 2.2, 0.55, 5.0, storey=1), glow("forum_gallery_fire_4", 0, 13.6, 2.0, 0.5, 8.0, c=DUSK, storey=1)]

    # --- The playbill, by the elevator on every level
    for n in range(4):
        put(f"playbill_{31 + n}", mine("playbill"), 3.65 if n == 2 else 3.25, (1.425, 1.39, 1.39, 1.39)[n], 0, 1.12, n, which="playbill")

    rooms = [room("forum_square", [-6.2, 4.4, 6.2, 15], PAVING, SKY, 3.75), room("forum_north_walk", [-8, 1.3, 8, 4.4], PAVING, LIME, 3.75), room("forum_west_walk", [-8, 4.4, -6.2, 15], PAVING, LIME, 3.75), room("forum_east_walk", [6.2, 4.4, 8, 15], PAVING, LIME, 3.75),
             {**room("forum_gallery", [-8, 1.3, 8, 15], SLABS, SKY, 3.75), "storey": 1}]
    return {"rooms": rooms, "props": props, "lights": lights, "stairs": flights}


PROPS["rome_forum_column"] = prop(column(3.45), merge=True)

at31 = lambda name, x, z, yaw, pitch, y=1.67, level=31, **k: {"name": name, "level": level, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **k}
VIEWS = [
    at31("arrival", 0, 2.0, 180, 2), at31("square", -5.6, 4.9, 215, 0), at31("from_rostra", 0, 12.6, 0, -8, 2.87), at31("bier", 0, 6.2, 180, -18), at31("mantle", 2.75, 6.9, 180, -4), at31("bequest", -2.85, 7.7, 180, -48),
    at31("stall", 3.2, 6.4, 265, -8), at31("walk_west", -7.3, 4.4, 165, 0), at31("fountain", -6.6, 7.2, 90, -14), at31("artemidorus", -4.3, 7.0, 0, -10), at31("rostra_front", 1.6, 9.9, 200, -8), at31("playbill", 3.25, 2.35, 0, 0),
    at31("east", 5.6, 11.6, 60, 0), at31("steps", -5.9, 11.3, 215, -6), at31("notices", 6.9, 6.8, 270, 4),
    at31("gallery", 0, 2.4, 180, -14, level=32), at31("gallery_wall", -1.6, 4.0, 30, 2, level=32), at31("gallery_east", 2.2, 3.8, 310, 0, level=32), at31("gallery_corner", 7.1, 13.6, 45, -14, level=32), at31("clock", -5.7, 3.3, 0, -4, level=32), at31("sundial", -6.9, 9.4, 90, -40, level=32),
    {"name": "speaking", "level": 31, "at": [0, 2.87, 13.5], "yaw": 0, "pitch": 0, "station": "Generated/Props/ForumRostra/Station", "use": True}, {"name": "reading_bill", "level": 31, "at": [3.25, 1.67, 2.6], "yaw": 0, "pitch": 0, "station": "Generated/Props/ForumPlaybill31/Station", "use": True},
]
