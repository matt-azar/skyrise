"""Brutus' house and orchard on level 32: scenes 2.1 and 2.4. North to south: Portia's room
and the hall, the study, and the orchard behind its portico. The street door gives on a
narrow end of street toward the Capitol. What moves is in game/props/rome/brutus_*.gd.
"""
import random

from rome_kit import *

dice = random.Random(32)
DADO, LINE_, BLACK = "#6b2a20 r0.8", "#c9b88c r0.85", "#231c1a r0.8"
LINEN, STEELY = "#cfc6b0 r0.95", "#8b8f90 r0.35 m0.9"
SHELFWOOD = "#54361f r0.7"
W, N, E, S = -20, -15, -8, 15
HOUSE = 0.4 # The house's south wall. The orchard begins behind it.
INNER = -14.4 # Between the hall and the rooms on its west.
STREET = -10.8 # The front of the house.


def painted(w, h=3.6, panels=3, ground=None):
    """Roman wall painting, on a wall behind the origin and facing +Z: a dado, thin frames and a frieze."""
    d = 0.004
    parts = [b(w, 0.72, d, 0, 0, d / 2, DADO), b(w, 0.03, d + 0.004, 0, 0.72, d / 2, LINE_), b(w, 0.1, d, 0, 0, d, BLACK), b(w, 0.16, d, 0, h - 0.62, d / 2, DADO), b(w, 0.018, d + 0.004, 0, h - 0.64, d / 2, LINE_), b(w, 0.018, d + 0.004, 0, h - 0.46, d / 2, LINE_)]
    each = w / panels
    for i in range(panels):
        x = -w / 2 + each * (i + 0.5)
        pw, low, high = each - 0.16, 0.86, h - 0.76
        if ground:
            parts.append(b(pw, high - low, d * 0.6, x, low, d / 2, ground))
        for mat, inset, t in ((BLACK, 0, 0.022), (LINE_, 0.06, 0.008)):
            q, lo, hi = pw - inset * 2, low + inset, high - inset
            parts += [b(q, t, d + 0.002, x, y, d / 2, mat) for y in (lo, hi - t)] + [b(t, hi - lo, d + 0.002, x + k * (q / 2 - t / 2), lo, d / 2, mat) for k in (-1, 1)]
        mid = (low + high) / 2 # A small lozenge in the middle of each, and a swag over it.
        parts += [b(0.09, 0.09, d + 0.002, x, mid + 0.1, d / 2, LINE_, turn=[0, 0, 45]), b(0.05, 0.05, d + 0.004, x, mid + 0.12, d / 2, DADO, turn=[0, 0, 45])]
        swag = [[x - pw * 0.36 + pw * 0.72 * k / 8, high - 0.1 - math.sin(math.pi * k / 8) * 0.13, 0.006] for k in range(9)]
        parts.append(tube(swag, 0.007, "#4c5a35 r0.9", sides=4))
    return prop(parts, merge=True)


def frame(w, h, deep=0.26):
    """The timber round a doorway, in the middle of its wall."""
    return prop([*[b(0.1, h, deep, k * (w / 2 + 0.01), 0, 0, SHELFWOOD, r=0.01) for k in (-1, 1)], b(w + 0.34, 0.14, deep + 0.04, 0, h - 0.04, 0, SHELFWOOD, r=0.01), b(w + 0.44, 0.04, deep + 0.09, 0, h + 0.1, 0, SHELFWOOD, r=0.01),
                 b(w, 0.018, deep, 0, 0, 0, MARBLE)], merge=True)


def beams(w, long, every, y=3.52):
    n = int(long / every)
    return prop([b(w, 0.2, 0.17, 0, y, -long / 2 + every * (i + 0.5), "rome_timber") for i in range(n)] + [b(0.12, 0.12, long, k * (w / 2 - 0.06), y - 0.1, 0, "rome_timber") for k in (-1, 1)], merge=True)


def bookcase(w, bays):
    """Shelves to the ceiling, with books that have pages, because the play's have."""
    h, d = 2.7, 0.32
    parts = [s(w, 0.1, d + 0.04, 0, 0, 0, SHELFWOOD), b(w, h - 0.1, 0.02, 0, 0.1, -d / 2 + 0.01, "#38230f r0.85"), b(w + 0.12, 0.1, d + 0.1, 0, h, 0.0, SHELFWOOD, r=0.015), hit(w, h, d, 0, 0, 0)]
    parts += [b(0.05, h - 0.1, d, -w / 2 + w * i / bays, 0.1, 0, SHELFWOOD) for i in range(bays + 1)]
    levels = [0.1, 0.52, 0.92, 1.3, 1.66, 2.02, 2.36]
    parts += [b(w, 0.03, d, 0, y, 0, SHELFWOOD) for y in levels[1:]]
    colors = ["#6a2f22 r0.7", "#4b3a22 r0.75", "#7a5c36 r0.8", "#2f3a30 r0.75", "#5a4630 r0.8", "#8a7a5a r0.85", "#3a2a2a r0.7", "#75402a r0.75"]
    for bay in range(bays):
        left, right = -w / 2 + w * bay / bays + 0.05, -w / 2 + w * (bay + 1) / bays - 0.05
        for k, y in enumerate(levels):
            room_ = (levels[k + 1] if k + 1 < len(levels) else h) - y - 0.05
            if dice.random() < 0.24: # Scrolls, in a heap.
                n = int((right - left) / 0.075)
                for row in range(3):
                    for i in range(n - row):
                        parts.append(lathe([[0, 0], [0.031, 0], [0.031, 0.26], [0, 0.26]], left + 0.04 + 0.037 * row + i * 0.075, y + 0.03 + row * 0.055 - 0.1, 0.0, dice.choice(["#d5c7a0 r0.95", "#c9b88c r0.95", "#bba878 r0.95"]), turn=[90, 0, 0], sides=8))
                continue
            x = left
            while x < right - 0.07:
                t, tall = dice.uniform(0.028, 0.062), min(room_, dice.uniform(0.2, 0.31))
                if dice.random() < 0.07:
                    x += dice.uniform(0.05, 0.16)
                    continue
                c = dice.choice(colors)
                parts.append(b(t, tall, 0.2, x + t / 2, y + 0.03, 0.02, c, turn=[0, 0, dice.choice([0, 0, 0, 0, -4])]))
                if dice.random() < 0.5:
                    parts += [b(t + 0.002, 0.012, 0.2, x + t / 2, y + 0.03 + tall * q, 0.0215, "#b8923f r0.5 m0.6") for q in (0.18, 0.8)]
                x += t + 0.003
    return prop(parts, script="rome/brutus_look", merge=True)


def bed(long, wide, cover, pillow=1, posts=0.5):
    parts = [s(wide, 0.1, long, 0, 0.26, 0, WOOD, r=0.015), b(wide - 0.06, 0.14, long - 0.08, 0, 0.36, 0, LINEN, r=0.05), b(wide + 0.02, 0.07, long * 0.66, 0, 0.46, long * 0.15, cover, r=0.03), b(wide + 0.04, 0.2, long * 0.64, 0, 0.3, long * 0.15, cover, r=0.03),
             b(wide + 0.03, 0.05, 0.16, 0, 0.485, -long * 0.17, LINEN, r=0.02)]
    parts += [b(0.07, posts, 0.07, x, 0, z, WOOD, r=0.015) for x in (-wide / 2, wide / 2) for z in (-long / 2, long / 2)] + [b(wide, 0.32, 0.04, 0, 0.36, -long / 2, WOOD, r=0.01)]
    parts += [b(wide / pillow - 0.12, 0.12, 0.32, (i - (pillow - 1) / 2) * wide / pillow, 0.47, -long / 2 + 0.24, LINEN, r=0.05) for i in range(pillow)]
    return parts


def portico():
    """Tiles on a sloping roof along the back of the house, on columns, over a paved walk."""
    long, deep = 9.3, 1.95
    parts = [b(long, 0.03, deep, 0, 0, deep / 2, "rome_paving"), b(long, 0.09, 0.16, 0, -0.03, deep, "rome_blocks", r=0.02), b(long, 0.18, 0.18, 0, 2.72, deep - 0.25, "rome_timber"), b(long, 0.16, 0.1, 0, 3.08, 0.06, "rome_timber")]
    slope = math.degrees(math.atan2(0.42, deep + 0.15))
    run = math.hypot(0.42, deep + 0.15)
    parts.append(b(long, 0.05, run, 0, 3.0, (deep + 0.15) / 2, "rome_timber", turn=[slope, 0, 0]))
    n = int(long / 0.24)
    for i in range(n): # Half-round tiles running down
        x = -long / 2 + 0.12 + i * 0.24
        parts.append(tube([[x, 3.3, 0.02], [x, 3.3 - 0.42, deep + 0.17]], 0.062, "#8f4a30 r0.85" if (i * 7) % 5 else "#7a4433 r0.9", sides=6))
    parts += [b(0.11, 0.13, deep, -long / 2 + 0.3 + i * (long - 0.6) / 6, 2.86, deep / 2, "rome_timber", turn=[slope, 0, 0]) for i in range(7)]
    return prop(parts, merge=True)


def flagstones(points, every=0.52, seed=3):
    """Stepping stones along a line of [x, z], from the prop's origin."""
    luck, parts = random.Random(seed), []
    for (ax, az), (bx, bz) in zip(points, points[1:]):
        far = math.hypot(bx - ax, bz - az)
        for i in range(int(far / every)):
            t = (i + 0.5) * every / far
            side = 0.22 if i % 2 else -0.22
            x, z = ax + (bx - ax) * t - (bz - az) / far * side, az + (bz - az) * t + (bx - ax) / far * side
            r, k = luck.uniform(0.25, 0.33), luck.choice([6, 7, 8])
            shape = [[rn(r * luck.uniform(0.82, 1.08) * math.cos(math.tau * q / k)), rn(r * luck.uniform(0.82, 1.08) * math.sin(math.tau * q / k) + r)] for q in range(k)]
            # Laid flat, a cut-out turns round its middle.
            tall = max(p[1] for p in shape)
            parts.append(prism(shape, 0.05, x, 0.0 - tall / 2, z, "rome_blocks", turn=[90, luck.randrange(360), 0]))
    return prop(parts, merge=True)


PATHS = [[(-8.3, 11.5), (-10.6, 10.9), (-12.6, 10.6), (-14.6, 9.9), (-14.7, 7.6), (-13.2, 5.3), (-12.6, 2.5)], [(-8.3, 3.0), (-10.2, 3.2), (-12.2, 3.1)], [(-13.4, 10.8), (-13.7, 12.4)], [(-14.8, 11.0), (-16.0, 12.0)]]


def hive():
    rings = [lathe([[0, 0], [r, 0], [r + 0.014, 0.022], [r, 0.044], [0, 0.044]], 0, 0.62 + i * 0.043, 0, "#b8924e r0.95" if i % 2 else "#a8833f r0.95", sides=18) for i, r in enumerate((0.2, 0.208, 0.21, 0.206, 0.198, 0.184, 0.163, 0.133, 0.092, 0.045))]
    return prop([s(1.4, 0.06, 0.5, 0.15, 0.55, 0, WOOD, r=0.01), *[b(0.07, 0.55, 0.42, x, 0, 0, WOOD) for x in (-0.42, 0.72)], *rings, b(0.09, 0.03, 0.02, 0, 0.625, 0.205, BLACK), b(0.24, 0.012, 0.18, 0, 0.61, 0.24, WOOD),
                 lathe([[0, 0], [0.1, 0], [0.115, 0.012], [0, 0.01]], 0.5, 0.61, 0.02, CLAY), hit(0.44, 0.44, 0.42, 0, 0.6, 0)], script="rome/brutus_hive")


def stall():
    """A stall of eggs and onions under the gutter. Its front is +Z, with the wall at z = 0."""
    parts = [s(1.7, 0.05, 0.62, 0, 0.82, 0.36, WOOD, r=0.01), *[b(0.06, 0.82, 0.06, x, 0, z, DARKWOOD) for x in (-0.8, 0.8) for z in (0.09, 0.62)], b(1.7, 0.03, 0.5, 0, 0.3, 0.36, WOOD), b(1.62, 0.36, 0.02, 0, 0.45, 0.66, "rome_canvas"), hit(1.7, 0.8, 0.5, 0, 0, 0.36),
             *[tube([[x, 0.8, 0.62], [x, 1.86, 0.66]], 0.018, WOOD) for x in (-0.8, 0.8)], b(1.9, 0.025, 0.72, 0, 1.94, 0.36, "rome_canvas", turn=[13, 0, 0])]
    # The awning has a hole where the drip goes through. Onions, eggs and a wet cloth.
    for x, z in ((-0.62, 0.3), (-0.56, 0.42), (-0.48, 0.32), (-0.54, 0.34), (-0.42, 0.44)):
        parts.append(sph(0.075, 0.07, 0.075, x, 0.87 + (0.05 if (x, z) == (-0.54, 0.34) else 0), z, "#a86f3a r0.5", sides=10))
    parts += [lathe([[0, 0], [0.12, 0], [0.15, 0.06], [0.14, 0.06], [0.11, 0.015], [0, 0.015]], 0.55, 0.87, 0.36, "#a58350 r0.95")] + [sph(0.045, 0.058, 0.045, 0.55 + 0.06 * math.cos(a), 0.885, 0.36 + 0.06 * math.sin(a), "#d9cfba r0.6", sides=9) for a in (0, 1.3, 2.6, 3.9, 5.2)]
    # The gutter along the wall over it
    parts += [b(2.5, 0.03, 0.14, 0, 2.5, 0.09, "#6f6a5c r0.6 m0.5"), b(2.5, 0.1, 0.02, 0, 2.5, 0.165, "#6f6a5c r0.6 m0.5"), *[b(0.03, 0.13, 0.17, x, 2.48, 0.09, IRON) for x in (-1.1, -0.4, 0.4, 1.1)], tube([[1.2, 0, 0.09], [1.2, 2.5, 0.09]], 0.04, "#6f6a5c r0.6 m0.5"),
              b(0.4, 0.004, 0.3, 0.0, 0.873, 0.38, "#7c6a4f r0.3")]
    return prop(parts, script="rome/brutus_gutter")


def screen():
    parts = []
    for i, (x, z, yaw) in enumerate(((-0.62, 0.1, 24), (0, 0, -20), (0.62, 0.1, 22))):
        parts += [b(0.66, 1.75, 0.012, x, 0.08, z, "#b59e74 r0.95", turn=[0, yaw, 0]), *[b(0.7, 0.05, 0.035, x, y, z, DARKWOOD, turn=[0, yaw, 0], r=0.008) for y in (0.05, 0.9, 1.8)]]
        a = math.radians(yaw)
        parts += [b(0.045, 1.9, 0.045, x + k * 0.33 * math.cos(a), 0, z - k * 0.33 * math.sin(a), DARKWOOD, r=0.008) for k in (-1, 1)]
        for y, long in ((1.2, 0.42), (0.35, 0.36)): # A painted branch on each leaf
            twig = lambda t, up: [x + (t - 0.5) * long * math.cos(a) + 0.012 * math.sin(a), y + up, z - (t - 0.5) * long * math.sin(a) + 0.012 * math.cos(a)]
            parts.append(tube([twig(t / 6, 0.12 * math.sin(t * 0.6 + i)) for t in range(7)], 0.005, "#4c5a35 r0.9", sides=4))
            parts += [sph(0.045, 0.028, 0.02, *twig(t / 6, 0.12 * math.sin(t * 0.6 + i) + (0.03 if t % 2 else -0.05)), "#5d6b3c r0.9", sides=6) for t in range(7)]
    return prop([*parts, hit(1.9, 1.8, 0.3, 0, 0, 0.03)], script="rome/brutus_screen", merge=True)


def door_leaf(w, h, grille):
    boards = 5
    parts = [b(w / boards - 0.006, h, 0.04, -w / 2 + w * (i + 0.5) / boards, 0.01, 0, "rome_timber_moving") for i in range(boards)]
    parts += [b(w, 0.13, 0.03, 0, y, 0.03, "#4a3423 r0.8", r=0.006) for y in (0.25, 1.05, 2.05)] + [sph(0.03, 0.03, 0.02, -w / 2 + w * (i + 0.5) / boards, y + 0.05, 0.046, IRON, sides=8) for i in range(boards) for y in (0.25, 1.05, 2.05)]
    if grille:
        parts += [b(0.3, 0.26, 0.05, 0, 1.42, 0.004, "#10172a r0.6 g0.35"), *[b(0.36, 0.035, 0.07, 0, y, 0.005, IRON) for y in (1.39, 1.68)], *[b(0.035, 0.32, 0.07, x, 1.39, 0.005, IRON) for x in (-0.165, 0.165)], *[b(0.016, 0.28, 0.02, x, 1.41, 0.035, IRON) for x in (-0.09, -0.03, 0.03, 0.09)]]
    return parts


def cup(x, y, z, mat=CLAY, tall=0.07):
    return lathe([[0, 0], [0.026, 0], [0.036, tall * 0.5], [0.038, tall], [0.033, tall], [0.03, tall * 0.5], [0, 0.01]], x, y, z, mat, sides=14)


def plate(x, y, z, r=0.12):
    return lathe([[0, 0], [r * 0.6, 0], [r, 0.02], [r * 0.97, 0.024], [r * 0.6, 0.007], [0, 0.007]], x, y, z, CLAY, sides=20)


def ladder():
    lean, long = 0.26, 3.05
    at = lambda up, x: [x * (1 - up / long * 0.32), up * math.cos(lean), 0.18 - up * math.sin(lean)]
    rung = lambda i: at(0.3 + i * 0.3, 0.24)
    parts = [tube([at(0, k * 0.26), at(long, k * 0.26)], 0.024, WOOD) for k in (-1, 1)]
    parts += [tube([[-rung(i)[0], *rung(i)[1:]], rung(i)], 0.016, WOOD) for i in range(9)]
    return prop([*parts, hit(0.5, 1.9, 0.3, 0, 0, 0.0)], script="rome/brutus_ladder", merge=True)


PROPS = {
    # --- The study
    "rome_brutus_desk": prop([
        s(1.7, 0.055, 0.78, 0, 0.725, 0, WOOD, r=0.012), *[s(0.09, 0.725, 0.66, x, 0, 0, WOOD, r=0.02) for x in (-0.7, 0.7)], b(1.35, 0.1, 0.03, 0, 0.62, -0.3, WOOD), b(1.35, 0.06, 0.05, 0, 0.12, 0, WOOD),
        b(1.04, 0.03, 0.68, 0, 0.9, 0.033, DARKWOOD, turn=[22, 0, 0], r=0.01), b(0.96, 0.24, 0.04, 0, 0.77, -0.25, DARKWOOD), b(0.96, 0.05, 0.04, 0, 0.77, 0.3, DARKWOOD), b(1.0, 0.03, 0.02, 0, 0.8, 0.355, DARKWOOD),
        # An inkwell with a pen in it, a heap of letters nobody has opened, a pounce pot
        lathe([[0, 0], [0.04, 0], [0.045, 0.03], [0.025, 0.05], [0.028, 0.055], [0.015, 0.05], [0, 0.04]], -0.68, 0.78, 0.12, BRONZE, sides=16), tube([[-0.68, 0.82, 0.12], [-0.73, 0.98, 0.09], [-0.735, 1.03, 0.085]], 0.004, "#d8cfb8 r0.8", sides=5),
        *[b(0.2, 0.004, 0.14, -0.67 + 0.01 * math.sin(i * 2), 0.78 + i * 0.0045, -0.18 + 0.01 * math.cos(i * 3), "#d6c8a4 r0.95" if i % 2 else "#c8b88e r0.95", turn=[0, 13 * math.sin(i * 1.7), 0]) for i in range(7)], cyl(0.03, 0.006, -0.67, 0.811, -0.18, WAX),
    ], script="rome/brutus_desk", merge=True),
    "rome_brutus_taper": prop([lathe([[0, 0], [0.055, 0], [0.06, 0.008], [0.05, 0.014], [0.014, 0.02], [0.01, 0.05], [0.018, 0.06], [0.02, 0.085], [0.028, 0.09], [0.026, 0.096], [0, 0.092]], 0, 0, 0, BRONZE, sides=18)], script="rome/brutus_taper"),
    "rome_brutus_bookcase": bookcase(4.3, 5),
    "rome_brutus_couch": prop([
        s(2.0, 0.1, 0.78, 0, 0.27, 0, WOOD, r=0.02), b(1.9, 0.14, 0.7, 0, 0.37, 0, "#8c7a56 r1", r=0.05), *[lathe([[0.03, 0], [0.045, 0.03], [0.028, 0.06], [0.05, 0.12], [0.03, 0.2], [0.04, 0.27]], x, 0, z, WOOD, sides=12) for x in (-0.92, 0.92) for z in (-0.32, 0.32)],
        b(0.1, 0.42, 0.78, -0.97, 0.3, 0, WOOD, turn=[0, 0, 12], r=0.03), b(0.24, 0.2, 0.62, -0.76, 0.5, 0, "#a08a5e r1", turn=[0, 0, 20], r=0.07),
        b(0.75, 0.02, 0.8, 0.5, 0.508, 0.01, CRIMSON, r=0.01), b(0.75, 0.24, 0.02, 0.5, 0.28, 0.4, CRIMSON, r=0.01)], merge=True, seats=[{"at": [x, 0.52, 0.05], "size": [0.6, 0.12, 0.7]} for x in (-0.3, 0.4)]),
    "rome_brutus_side_table": prop([cyl(0.62, 0.035, 0, 0.6, 0, WOOD), *[tube([[0.25 * math.cos(a), 0.6, 0.25 * math.sin(a)], [0.14 * math.cos(a), 0.3, 0.14 * math.sin(a)], [0.24 * math.cos(a), 0, 0.24 * math.sin(a)]], 0.016, WOOD) for a in (0.5, 2.6, 4.7)], hit(0.55, 0.63, 0.55, 0, 0, 0)], merge=True),
    "rome_brutus_bowl": prop([lathe([[0, 0], [0.05, 0], [0.06, 0.012], [0.13, 0.05], [0.16, 0.085], [0.152, 0.086], [0.12, 0.058], [0.05, 0.022], [0, 0.02]], 0, 0, 0, CLAY, sides=22)], script="rome/brutus_fruit"),
    # --- The hall
    "rome_brutus_ancestor": statue("standing", 0.95, 1.0, 1.0),
    "rome_brutus_calendar": prop([b(0.6, 0.79, 0.03, 0, -0.395, 0.015, SHELFWOOD, r=0.008), b(0.68, 0.05, 0.06, 0, 0.39, 0.02, SHELFWOOD, r=0.01)], script="rome/brutus_calendar"),
    "rome_brutus_door_shut": prop([*door_leaf(1.02, 2.5, True), hit(1.02, 2.5, 0.08, 0, 0, 0), b(0.5, 0.05, 0.05, 0.2, 1.22, 0.05, IRON)], script="rome/brutus_listen", merge=True),
    "rome_brutus_door_open": prop([*door_leaf(1.2, 2.5, False), hit(1.2, 2.5, 0.08, 0, 0, 0)], merge=True),
    "rome_brutus_sandals": prop([b(0.62, 0.012, 0.42, 0, 0, 0, "#8f7a4c r1", r=0.005)], script="rome/brutus_errand"),
    "rome_brutus_frame_wide": frame(2.3, 2.6),
    "rome_brutus_frame_garden": frame(1.5, 2.5),
    "rome_brutus_frame_room": frame(1.1, 2.3),
    "rome_brutus_beams_hall": beams(3.4, 15.2, 1.52), "rome_brutus_beams_study": beams(5.35, 6.8, 1.36), "rome_brutus_beams_portia": beams(5.35, 8.2, 1.64),
    "rome_brutus_lintel_long": prop([b(0.26, 0.3, 5.7, 0, 3.45, 0, "rome_timber")]), "rome_brutus_lintel_short": prop([b(0.26, 0.3, 3.2, 0, 3.45, 0, "rome_timber")]),
    "rome_brutus_post": prop([s(0.24, 0.12, 0.24, 0, 0, 0, MARBLE), s(0.17, 3.2, 0.17, 0, 0.12, 0, "rome_timber"), b(0.26, 0.12, 0.7, 0, 3.32, 0, "rome_timber")], merge=True),
    "rome_brutus_supper": prop([
        s(1.3, 0.05, 0.75, 0, 0.68, 0, WOOD, r=0.012), *[b(0.07, 0.68, 0.07, x, 0, z, WOOD) for x in (-0.57, 0.57) for z in (-0.3, 0.3)], b(1.2, 0.09, 0.03, 0, 0.58, 0.3, WOOD), b(1.2, 0.09, 0.03, 0, 0.58, -0.3, WOOD), hit(1.2, 0.7, 0.65, 0, 0, 0),
        plate(-0.35, 0.73, 0.12), plate(0.38, 0.73, -0.1), cup(-0.14, 0.73, 0.17), cup(0.16, 0.73, -0.18), sph(0.2, 0.11, 0.17, 0.02, 0.735, 0.02, "#9a6a38 r0.9"), sph(0.05, 0.03, 0.04, -0.37, 0.74, 0.12, "#5b4a2a r0.9"),
        lathe([[0, 0], [0.05, 0], [0.085, 0.08], [0.07, 0.16], [0.03, 0.2], [0.034, 0.24], [0.026, 0.24], [0, 0.19]], -0.5, 0.73, -0.2, CLAY), b(0.02, 0.004, 0.17, -0.2, 0.733, 0.02, STEELY, turn=[0, 30, 0]), b(0.24, 0.006, 0.2, 0.4, 0.73, 0.2, LINEN, turn=[0, 25, 0]),
        # Pushed over in a hurry
        b(0.42, 0.045, 0.3, 0.98, 0.14, 0.32, WOOD, turn=[90, 40, 0], r=0.012), *[b(0.04, 0.4, 0.04, 0.98 + dx, 0.06 + dy, 0.12, WOOD, turn=[84, 40, 0]) for dx in (-0.12, 0.12) for dy in (-0.04, 0.14)]],
        script="rome/brutus_look", merge=True),
    "rome_brutus_larder": prop([*[b(1.9, 0.04, 0.3, 0, y, 0.16, WOOD, r=0.008) for y in (0.95, 1.45)], *[b(0.04, 0.2, 0.26, x, y, 0.14, WOOD) for x in (-0.8, 0.8) for y in (0.75, 1.25)],
                                *[lathe([[0, 0], [0.05 * k, 0], [0.09 * k, 0.1 * k], [0.07 * k, 0.2 * k], [0.035 * k, 0.24 * k], [0.045 * k, 0.27 * k], [0, 0.25 * k]], x, y, 0.16, c) for x, y, k, c in ((-0.75, 0.99, 1, CLAY), (-0.5, 0.99, 0.8, "#8f5a3a r0.8"), (-0.24, 0.99, 1.15, CLAY), (0.65, 1.49, 0.9, CLAY), (0.4, 1.49, 1.05, "#8f5a3a r0.8"))],
                                *[sph(0.16, 0.09, 0.13, 0.3 + i * 0.19, 0.985, 0.16, "#9a6a38 r0.9", sides=12) for i in range(3)], *[cup(-0.7 + i * 0.11, 1.49, 0.15) for i in range(5)],
                                *[tube([[x, 1.24, 0.2], [x, 1.1, 0.2]], 0.004, STRAW) for x in (0.1, 0.2)], *[sph(0.06, 0.06, 0.06, 0.1 + 0.1 * (i % 2), 1.05 + 0.045 * (i // 2), 0.2, "#c9bfa6 r0.6", sides=8) for i in range(6)]], merge=True),
    "rome_brutus_boy_bed": prop(bed(1.8, 0.78, "#7a6a4a r1"), script="rome/brutus_look", merge=True, seats=[{"at": [-0.12, 0.53, 0.35], "yaw": -90, "size": [0.6, 0.12, 0.6]}]),
    # A peg, and the plaster paler where a lute used to hang
    "rome_brutus_lute_mark": prop([prism([[0, 0], [0.1, 0.02], [0.17, 0.1], [0.185, 0.2], [0.14, 0.31], [0.07, 0.38], [0.035, 0.44], [0.035, 0.72], [-0.035, 0.72], [-0.035, 0.44], [-0.07, 0.38], [-0.14, 0.31], [-0.185, 0.2], [-0.17, 0.1], [-0.1, 0.02]], 0.003, 0, -0.35, 0.002, "#c9b592 r0.95"),
                                   cyl(0.02, 0.07, 0, 0.36, 0.035, WOOD, turn=[80, 0, 0])], script="rome/brutus_look"),
    "rome_brutus_tapers": prop([b(0.34, 0.02, 0.2, 0, 0, 0, WOOD), *[b(0.34, 0.09, 0.012, 0, 0.0, z, WOOD) for z in (-0.095, 0.095)], *[b(0.012, 0.09, 0.2, x, 0.0, 0, WOOD) for x in (-0.165, 0.165)], *[tube([[-0.12, 0.035 + 0.022 * (i // 6), -0.07 + (i % 6) * 0.027], [0.12, 0.035 + 0.022 * (i // 6), -0.07 + (i % 6) * 0.027]], 0.01, "#e6dcbc r0.45", sides=6) for i in range(12)]], script="rome/brutus_look", merge=True),
    # --- Portia's room
    "rome_brutus_screen": screen(),
    "rome_brutus_bed": prop(bed(2.05, 1.4, "#4d5a66 r1", 2, 0.62), merge=True, seats=[{"at": [x, 0.53, 0.75], "yaw": 0, "size": [0.6, 0.12, 0.5]} for x in (-0.33, 0.33)]),
    "rome_brutus_dresser": prop([
        s(1.15, 0.045, 0.48, 0, 0.7, 0, WOOD, r=0.01), *[lathe([[0.022, 0], [0.034, 0.05], [0.02, 0.12], [0.03, 0.45], [0.02, 0.6], [0.034, 0.7]], x, 0, z, WOOD, sides=10) for x in (-0.5, 0.5) for z in (-0.18, 0.18)], b(1.0, 0.1, 0.4, 0, 0.6, 0, WOOD), hit(1.1, 0.7, 0.45, 0, 0, 0),
        # A mirror of dull bronze, a comb, jars, and clean linen in strips
        cyl(0.3, 0.012, 0, 0.92, -0.14, "#a58a56 r0.5 m0.7", turn=[90, 0, 0]), tube([[0.15 * math.cos(a / 16 * math.tau), 0.926 + 0.15 * math.sin(a / 16 * math.tau), -0.14] for a in range(17)], 0.01, BRONZE), tube([[0, 0.745, -0.14], [0, 0.78, -0.14]], 0.014, BRONZE), cyl(0.13, 0.014, 0, 0.745, -0.14, BRONZE),
        cup(-0.3, 0.745, -0.1, "#5f7a78 r0.3", 0.1), cup(-0.42, 0.745, -0.03, "#8a5a4a r0.4", 0.06), b(0.13, 0.008, 0.05, -0.27, 0.745, 0.12, "#d8c9a4 r0.5"), *[b(0.22, 0.014, 0.11, 0.36, 0.745 + i * 0.015, 0.02, "#dcd6c8 r1", r=0.005) for i in range(5)], *[cyl(0.05, 0.05, 0.24 + i * 0.07, 0.745, 0.16, "#dcd6c8 r1") for i in range(3)]],
        script="rome/brutus_look", merge=True),
    "rome_brutus_loom": prop([*[s(0.08, 2.1, 0.08, x, 0, 0, WOOD) for x in (-0.6, 0.6)], b(1.4, 0.09, 0.09, 0, 1.87, 0, WOOD, r=0.02), b(1.2, 0.05, 0.05, 0, 0.6, 0.05, WOOD), *[b(0.05, 0.05, 0.5, x, 0, 0.14, WOOD) for x in (-0.6, 0.6)],
                              *[tube([[-0.42 + i * 0.035, 0.36, 0.0], [-0.42 + i * 0.035, 1.87, 0.0]], 0.0018, "#cbb98f r1", sides=3) for i in range(25)], *[lathe([[0.008, 0], [0.032, 0.015], [0.024, 0.07], [0.006, 0.08]], -0.4 + i * 0.1, 0.29, 0.0, CLAY, sides=8) for i in range(9)], hit(1.2, 1.9, 0.1, 0, 0, 0)], script="rome/brutus_loom", merge=True),
    "rome_brutus_chest": prop([s(0.95, 0.42, 0.5, 0, 0.05, 0, WOOD, r=0.015), b(1.0, 0.07, 0.54, 0, 0.47, 0, WOOD, r=0.025), *[b(0.05, 0.5, 0.52, x, 0.05, 0.005, IRON) for x in (-0.34, 0.34)], b(1.0, 0.05, 0.54, 0, 0, 0, DARKWOOD), b(0.09, 0.1, 0.02, 0, 0.36, 0.26, IRON),
                               *[b(0.4, 0.045, 0.34, -0.18 + 0.01 * i, 0.54 + i * 0.045, 0, c, r=0.015) for i, c in enumerate(("#6e7a82 r1", LINEN, "#7d5a44 r1"))]], script="rome/brutus_look", merge=True),
    # --- The street
    "rome_brutus_stall": stall(),
    "rome_brutus_shop": prop([b(1.9, 2.3, 0.06, 0, 0.1, 0.03, DARKWOOD), *[b(0.28, 2.1, 0.05, -0.75 + i * 0.3, 0.14, 0.075, "rome_timber_moving") for i in range(6)], b(1.86, 0.07, 0.05, 0, 0.7, 0.11, IRON), b(1.86, 0.07, 0.05, 0, 1.7, 0.11, IRON), b(2.1, 0.16, 0.2, 0, 2.36, 0.08, "rome_timber"), b(2.1, 0.12, 0.24, 0, 0, 0.1, "rome_blocks", r=0.02),
                              b(2.3, 0.04, 0.6, 0, 2.62, 0.3, "rome_roof", turn=[14, 0, 0]), hit(1.9, 2.3, 0.12, 0, 0, 0.06)], script="rome/brutus_look", merge=True),
    "rome_brutus_step": prop([b(2.5, 0.06, 0.34, 0, 0, 0.1, MARBLE, r=0.015)]),
    # --- The orchard
    "rome_brutus_portico": portico(),
    "rome_brutus_column": prop(column(2.72, 0.17), merge=True),
    "rome_brutus_pear_tree": prop([hit(0.24, 1.7, 0.24, 0, 0, 0)], script="rome/brutus_tree"),
    "rome_brutus_ivy": prop([], script="rome/brutus_tree"),
    "rome_brutus_grass": prop([], script="rome/brutus_grass"),
    **{f"rome_brutus_path_{i}": flagstones([[x + 14, z - 8] for x, z in way], seed=3 + i) for i, way in enumerate(PATHS)},
    "rome_brutus_exhalations": prop([], script="rome/brutus_exhalations"), "rome_brutus_night": prop([], script="rome/brutus_night"),
    "rome_brutus_reading": prop([], script="rome/brutus_reading"),
    "rome_brutus_windfall": prop([], script="rome/brutus_fruit"),
    "rome_brutus_egg": prop([], script="rome/brutus_egg"),
    "rome_brutus_ladder": ladder(),
    "rome_brutus_hive": hive(),
    "rome_brutus_table": prop([lathe([[0, 0], [0.3, 0], [0.32, 0.05], [0.22, 0.12], [0.16, 0.2], [0.13, 0.42], [0.17, 0.6], [0.3, 0.7], [0, 0.7]], 0, 0, 0, MARBLE, sides=24), lathe([[0, 0], [0.63, 0], [0.655, 0.02], [0.655, 0.06], [0.64, 0.08], [0, 0.08]], 0, 0.7, 0, MARBLE, sides=40), hit(1.0, 0.78, 1.0, 0, 0, 0)], script="rome/brutus_east"),
    "rome_brutus_table_top": prop([], script="rome/brutus_table_top"),
    "rome_brutus_balance": prop([
        s(0.62, 0.1, 0.5, 0, 0, 0, MARBLE, r=0.015), s(0.5, 0.72, 0.38, 0, 0.1, 0, MARBLE), s(0.64, 0.09, 0.5, 0, 0.82, 0, MARBLE, r=0.02), *[tube([[x, 0.3, 0.195], [x + 0.03, 0.42, 0.2], [x, 0.54, 0.195]], 0.012, MARBLE) for x in (-0.14, 0, 0.14)],
        lathe([[0, 0], [0.09, 0], [0.095, 0.012], [0.03, 0.03], [0.012, 0.06], [0.01, 0.36], [0.02, 0.38], [0.01, 0.4], [0.008, 0.52], [0, 0.54]], 0, 0.91, -0.03, BRONZE, sides=16),
        *[sph(0.034, 0.022, 0.028, 0.2 + 0.03 * (i % 3), 0.91 + 0.016 * (i // 5), 0.12 + 0.028 * (i % 2), "#e4dfd2 r0.5", sides=8) for i in range(7)], sph(0.034, 0.022, 0.028, -0.2, 0.91, 0.14, "#1c1a1a r0.35", sides=8)], script="rome/brutus_vote", merge=True),
    "rome_brutus_clock": prop([
        b(0.62, 0.62, 0.05, 0, -0.31, 0.025, SHELFWOOD, r=0.01), lathe([[0, 0], [0.275, 0], [0.285, 0.02], [0.26, 0.022], [0.255, 0.01], [0, 0.01]], 0, -0.01, 0.05, BRONZE, sides=36, turn=[90, 0, 0]), cyl(0.51, 0.006, 0, 0, 0.056, "#d8cba8 r0.8", turn=[90, 0, 0]),
        b(0.7, 0.05, 0.2, 0, 0.31, 0.08, SHELFWOOD, r=0.01), lathe([[0.012, 0.19], [0.03, 0.185], [0.05, 0.15], [0.06, 0.06], [0.085, 0.0], [0.078, 0.0], [0.052, 0.06], [0.042, 0.14], [0.012, 0.17]], 0, 0.38, 0.05, "#9a7436 r0.35 m0.9", sides=20), *[b(0.025, 0.28, 0.025, x, 0.36, 0.05, IRON) for x in (-0.12, 0.12)], b(0.27, 0.025, 0.03, 0, 0.63, 0.05, IRON),
        tube([[0.24, -0.3, 0.05], [0.24, -0.86, 0.05]], 0.005, "#b79a5c r1", sides=5), sph(0.035, 0.06, 0.035, 0.24, -0.9, 0.05, CRIMSON, sides=8)], script="rome/brutus_clock", merge=True),
    "rome_brutus_cloaks": prop([b(3.3, 0.16, 0.035, 0, 1.68, 0.018, WOOD, r=0.008), *[tube([[(i - 2.5) * 0.5, 1.76, 0.03], [(i - 2.5) * 0.5, 1.79, 0.13]], 0.014, WOOD) for i in range(6)], b(3.7, 0.04, 0.6, 0, 2.28, 0.28, "rome_roof", turn=[16, 0, 0]), *[tube([[x, 1.95, 0.02], [x, 2.22, 0.45]], 0.02, WOOD) for x in (-1.7, 1.7)],
                               b(3.3, 0.07, 0.3, 0, 0.0, 0.16, "rome_blocks", r=0.01)], script="rome/brutus_cloaks", merge=True),
    "rome_brutus_gate": prop([*[s(0.2, 2.9, 0.1, k * 1.2, 0, 0.12, "rome_timber") for k in (-1, 1)], b(2.7, 0.2, 0.14, 0, 2.8, 0.13, "rome_timber")], script="rome/brutus_gate"),
    "rome_brutus_wall_foot": prop([b(3.9, 0.42, 0.14, 0, 0, 0.07, "rome_blocks", r=0.02), b(4.0, 0.1, 0.26, 0, 3.3, 0.1, "rome_blocks", r=0.02), *[b(0.32, 3.3, 0.2, k * 1.95, 0, 0.1, "rome_blocks") for k in (-1, 1)]], merge=True),
    # --- Painted walls, by width
    "rome_brutus_painted_a": painted(5.3, panels=4), "rome_brutus_painted_b": painted(2.6, panels=2), "rome_brutus_painted_c": painted(3.4, panels=3), "rome_brutus_painted_d": painted(1.3, panels=1), "rome_brutus_painted_e": painted(4.6, panels=4), "rome_brutus_painted_f": painted(1.9, panels=2), "rome_brutus_painted_g": painted(1.9, panels=2, ground="#7c3324 r0.85"),
    # Plaster over the tower's own wall, with a painted dado, for the boy's corner
    "rome_brutus_plaster": prop([b(5.4, 3.75, 0.03, 0, 0, 0.015, LIME), b(5.4, 0.8, 0.036, 0, 0, 0.018, DADO), b(5.4, 0.03, 0.044, 0, 0.8, 0.02, LINE_)], merge=True),
    "rome_brutus_plaster_short": prop([b(2.7, 3.75, 0.03, 0, 0, 0.015, LIME), b(2.7, 0.8, 0.036, 0, 0, 0.018, DADO), b(2.7, 0.03, 0.044, 0, 0.8, 0.02, LINE_)], merge=True),
    # Lucius' things: a tunic on a nail, a wooden sword, a top and a ball
    "rome_brutus_boy_things": prop([b(1.5, 0.07, 0.03, 0, 1.55, 0.02, WOOD), *[tube([[x, 1.6, 0.03], [x, 1.62, 0.1]], 0.011, WOOD) for x in (-0.55, 0, 0.55)],
                                    prism([[-0.2, 0], [0.2, 0], [0.17, 0.5], [0.3, 0.42], [0.35, 0.52], [0.12, 0.72], [0.05, 0.69], [-0.05, 0.69], [-0.12, 0.72], [-0.35, 0.52], [-0.3, 0.42], [-0.17, 0.5]], 0.035, -0.55, 0.92, 0.07, "#a08a63 r1"), b(0.36, 0.035, 0.045, -0.55, 1.22, 0.07, "#5a3a24 r0.8"),
                                    b(0.05, 0.55, 0.014, 0.0, 0.95, 0.06, WOOD, turn=[0, 0, 4]), b(0.16, 0.03, 0.03, 0.02, 1.49, 0.06, WOOD, turn=[0, 0, 4]), b(0.03, 0.12, 0.025, 0.025, 1.51, 0.06, WOOD, turn=[0, 0, 4]),
                                    *[tube([[0.55 + 0.1 * math.cos(a / 10 * math.tau), 1.42 + 0.16 * math.sin(a / 10 * math.tau), 0.07 + 0.01 * i] for a in range(11)], 0.012, STRAW) for i in range(2)], sph(0.11, 0.11, 0.11, 0.4, 0, 0.2, "#7a4a2c r0.8")], merge=True),
    "rome_brutus_rug": prop([b(2.6, 0.012, 1.7, 0, 0, 0, "#4a2a22 r1", r=0.004), b(2.44, 0.014, 1.54, 0, 0, 0, "#a58a5a r1", r=0.004), b(2.36, 0.016, 1.46, 0, 0, 0, "#5a3328 r1", r=0.004), *[b(0.36, 0.018, 0.36, x, 0, 0, c, turn=[0, 45, 0]) for x, c in ((-0.75, "#a58a5a r1"), (0, "#33453f r1"), (0.75, "#a58a5a r1"))], *[b(0.2, 0.02, 0.2, x, 0, 0, c, turn=[0, 45, 0]) for x, c in ((-0.75, "#33453f r1"), (0, "#a58a5a r1"), (0.75, "#33453f r1"))],
                             *[b(0.012, 0.006, 0.06, k * 1.32, 0, -0.8 + i * 0.1, "#a58a5a r1") for k in (-1, 1) for i in range(17)]], merge=True),
    # The praetor's folding chair
    "rome_brutus_praetor": prop([hit(0.5, 0.45, 0.42, 0, 0, 0)], models=[model("folding_wooden_stool")], seats=[{"at": [0, 0.47, 0], "size": [0.5, 0.1, 0.42]}]),
    "rome_brutus_curtain": prop([*[b(0.075, 2.5, 0.05 + 0.03 * (i % 2), -0.24 + i * 0.07, 0.35, 0.05 + 0.02 * (i % 3), CRIMSON, r=0.02) for i in range(8)], tube([[-0.35, 2.88, 0.07], [0.35, 2.88, 0.07]], 0.014, BRONZE), b(0.6, 0.06, 0.12, 0, 1.25, 0.06, "#b8923f r0.6 m0.4", r=0.02)], merge=True),
}


def place():
    n = 1
    k = lambda item: {**item, "storey": n}
    look = lambda id, kind, x, z, yaw, y, prompt, at, size, lines, **more: k(P(id, kind, x, z, yaw, y, prompt=prompt, at=list(at), size=list(size), lines=lines, **more))
    rooms = [room("brutus_orchard", [W, HOUSE, E, S], GRASS, SKY, 3.75), room("brutus_study", [W, -6.6, INNER, HOUSE], TIMBER, TIMBER, 3.75), room("brutus_portia", [W, N, INNER, -6.6], MOSAIC, TIMBER, 3.75),
             room("brutus_hall", [INNER, N, STREET, HOUSE], MOSAIC, TIMBER, 3.75), room("brutus_supper", [STREET, N, E, -11.6], MOSAIC, TIMBER, 3.75), room("brutus_boy", [STREET, -5.2, E, HOUSE], MOSAIC, TIMBER, 3.75),
             room("brutus_street", [STREET, -11.6, E, -5.2], PAVING, SKY, 3.75)]
    walls = [wall("brutus_garden_front", [W, HOUSE], [E, HOUSE], OCHRE, [{"id": "window", "kind": "window", "at": 2.6, "width": 1.5, "height": 1.15, "sill": 1.12}, gap("garden_door", 7.4, 1.5, 2.5)], height=3.75),
             wall("brutus_inner", [INNER, N], [INNER, HOUSE], OCHRE, [gap("portia_door", 4.9, 1.1, 2.3), gap("study_door", 12.0, 1.1, 2.3)], height=3.75), wall("brutus_study_north", [W, -6.6], [INNER, -6.6], OCHRE, height=3.75),
             wall("brutus_street_front", [STREET, -11.6], [STREET, -5.2], RED, [gap("street_door", 3.35, 2.3, 2.6)], height=3.75), wall("brutus_street_north", [STREET, -11.6], [E, -11.6], LIME, height=3.75), wall("brutus_street_south", [STREET, -5.2], [E, -5.2], LIME, height=3.75)]
    # Where the grass gives way: along the paths, round what is used, and before the openings. From the orchard's corner.
    bare = [[x + 20, z - 2.4, r] for x, z, r in ((-13.2, 8.6, 1.25), (-13.6, 13.3, 0.75), (-16.0, 6.3, 0.75), (-15.9, 12.2, 0.7), (-8.6, 11.5, 1.2), (-8.6, 3.0, 1.2), (-9.0, 5.8, 0.75), (-9.0, 7.0, 0.75), (-9.0, 8.2, 0.75), (-12.6, 2.4, 1.0), (-18.5, 9.3, 0.6), (-13.2, 6.9, 0.6), (-15.1, 8.9, 0.5), (-9.4, 2.4, 0.8))]
    for way in PATHS:
        for (ax, az), (bx, bz) in zip(way, way[1:]):
            count = int(math.hypot(bx - ax, bz - az) / 0.4) + 1
            bare += [[rn(ax + (bx - ax) * i / count + 20), rn(az + (bz - az) * i / count - 2.4), 0.36] for i in range(count + 1)]
    wild = [[2.6, 3.9, 1.5], [2.2, 9.8, 1.6], [9.2, 11.6, 1.3], [0.8, 11.9, 1.6], [5.0, 12.0, 1.0]]
    props = [
        # The study
        k(P("brutus_desk", "rome_brutus_desk", -17.4, -0.12, 180)), k(P("brutus_taper", "rome_brutus_taper", -18.08, -0.02, 180, 0.78)),
        look("brutus_bookcase", "rome_brutus_bookcase", -17.3, -6.32, 0, None, "Take down a book", (0, 1.4, 0.12), (4.0, 1.4, 0.2), [
            "Plato. The page about the shadows is turned down.", "A history of the kings. The last chapter is thumbed through, the others are not.", "Cato on farming. “Cato’s daughter” is written inside. It isn’t his book.",
            "His accounts. He lends at forty-eight in the hundred, and calls himself no borrower of favors.", "The Stoics, in nine volumes. He has put a finger in volume four, on doing nothing in anger.", "A book on pears."], noise="page"),
        k(P("brutus_couch", "rome_brutus_couch", -19.3, -3.7, 90)), k(P("brutus_side_table", "rome_brutus_side_table", -19.2, -1.9)), k(P("brutus_pears", "rome_brutus_bowl", -19.2, -1.9, 0, 0.635, spots=[[0.0, 0.03, 0.055], [-0.055, 0.03, -0.03], [0.055, 0.03, -0.03]], upright=True)),
        paper("brutus_day_list", -19.0, -1.72, 20, 0.64, "rome_brutus/day", n), k(P("brutus_study_lamp", "rome_lamp_stand", -14.85, -6.05)), k(P("brutus_study_stool", "rome_stool", -16.1, -1.0, 65)),
        k(P("brutus_beams_study", "rome_brutus_beams_study", -17.15, -3.1)), k(P("brutus_painted_study_0", "rome_brutus_painted_b", -14.5, -5.0, -90)), k(P("brutus_painted_study_1", "rome_brutus_painted_d", -14.5, -0.9, -90)),
        *[k(P(f"brutus_frame_{i}", kind, x, z, yaw)) for i, (kind, x, z, yaw) in enumerate((("rome_brutus_frame_room", INNER, -3.0, 90), ("rome_brutus_frame_room", INNER, -10.1, 90), ("rome_brutus_frame_garden", -12.6, HOUSE, 0), ("rome_brutus_frame_wide", STREET, -8.25, 90)))],
        k(P("brutus_painted_study_2", "rome_brutus_painted_f", -15.5, 0.3, 180)), k(P("brutus_rug", "rome_brutus_rug", -17.2, -3.7, 8)), k(P("brutus_praetor", "rome_brutus_praetor", -15.1, -4.3, -80)), paper("brutus_chair_paper", -15.08, -4.28, -95, 0.475, "rome_brutus/chair", n),
        k(P("brutus_painted_study_3", "rome_brutus_painted_d", -19.15, 0.3, 180)),
        # The hall
        k(P("brutus_painted_hall_3", "rome_brutus_painted_c", -12.6, -14.85)), k(P("brutus_painted_hall_4", "rome_brutus_painted_g", -10.9, -10.55, -90)), k(P("brutus_painted_supper", "rome_brutus_painted_b", -9.45, -11.7, 180)),
        k(P("brutus_plaster", "rome_brutus_plaster", -8.1, -2.4, -90)), k(P("brutus_plaster_short", "rome_brutus_plaster_short", -9.47, -5.1)), k(P("brutus_boy_things", "rome_brutus_boy_things", -10.0, HOUSE - 0.1, 180)),
        k(P("brutus_ancestor", "rome_brutus_ancestor", -12.6, -14.15)), paper("brutus_waxed", -12.62, -13.63, 0, 0.5, "rome_brutus/waxed", n, standing=True, fixed=True),
        carve("brutus_ancestor_name", -12.6, -13.65, 0, 0.77, "L. IVNIVS BRVTVS", 0.075, n), k(P("brutus_calendar", "rome_brutus_calendar", -14.29, -5.1, 90, 1.55)), k(P("brutus_hall_bench", "rome_bench", -13.98, -7.6, 90)),
        k(P("brutus_door_shut", "rome_brutus_door_shut", STREET, -8.89, -90)), k(P("brutus_door_open", "rome_brutus_door_open", -11.0, -6.48, -90)), k(P("brutus_sandals", "rome_brutus_sandals", -11.45, -10.5, -90)),
        k(P("brutus_beams_hall", "rome_brutus_beams_hall", -12.6, -7.3)), k(P("brutus_hall_lamp_0", "rome_lamp_stand", -14.0, -12.4)), k(P("brutus_hall_lamp_1", "rome_lamp_stand", -14.0, -1.6)),
        k(P("brutus_painted_hall_0", "rome_brutus_painted_e", -14.3, -7.0, 90)), k(P("brutus_painted_hall_1", "rome_brutus_painted_c", -14.3, -12.6, 90)), k(P("brutus_painted_hall_2", "rome_brutus_painted_d", -14.3, -1.4, 90)),
        k(P("brutus_lintel_supper", "rome_brutus_lintel_short", STREET, -13.3)), k(P("brutus_lintel_boy", "rome_brutus_lintel_long", STREET, -2.4)), k(P("brutus_post", "rome_brutus_post", STREET, -2.4)),
        look("brutus_supper", "rome_brutus_supper", -9.4, -13.35, 0, None, "Look at the supper", (0, 0.8, 0), (1.1, 0.2, 0.6), ["Two plates. One is finished. “Yesternight at supper, you suddenly arose, and walk’d about.”", "The stool lies where it fell. Nobody has liked to pick it up.", "He has eaten one olive."]),
        k(P("brutus_supper_stool", "rome_stool", -9.75, -12.9, 10)), k(P("brutus_larder", "rome_brutus_larder", -9.4, -14.85)), k(P("brutus_supper_lamp", "rome_oil_lamp", -9.35, -13.62, 200, 0.73)), k(P("brutus_amphora_0", "rome_amphora", -8.35, -11.95)),
        look("brutus_boy_bed", "rome_brutus_boy_bed", -8.58, -0.72, 0, None, "Look at Lucius’ bed", (0, 0.6, -0.55), (0.7, 0.3, 0.6), ["Lucius’ bed, still warm. “Enjoy the honey-heavy dew of slumber.”", "The pillow has a dent in it, and nothing in the dent.", "“Fast asleep? It is no matter.”"], noise="rustle"),
        look("brutus_lute_mark", "rome_brutus_lute_mark", -8.132, -3.0, -90, 1.62, "Look at the pale patch", (0, 0, 0.05), (0.5, 0.8, 0.1), ["A lute hung here for years. It has gone to the wars with him.", "The plaster remembers it better than anyone."]),
        look("brutus_tapers", "rome_brutus_tapers", -8.5, -4.55, 0, 0.45, "Count the tapers", (0, 0.05, 0), (0.36, 0.14, 0.22), ["Twelve tapers, all as tall as the one on the desk.", "Twelve. He must have used some.", "Twelve."]), k(P("brutus_boy_stool", "rome_stool", -8.5, -4.55)), k(P("brutus_boy_lamp", "rome_oil_lamp", -8.62, -1.95, -60, 0.45)), k(P("brutus_boy_stool_2", "rome_stool", -8.62, -1.95, 90)),
        paper("brutus_list", -9.2, -5.06, 0, 1.45, "rome_brutus/list", n, standing=True, fixed=True),
        # Portia's room
        k(P("brutus_screen", "rome_brutus_screen", -18.0, -13.1, 38)), k(P("brutus_screen_stool", "rome_stool", -16.75, -12.0, -140)), k(P("brutus_bed", "rome_brutus_bed", -18.75, -8.7, 90)), k(P("brutus_portia_rug", "rome_brutus_rug", -16.9, -9.6, 90)), *[k(P(f"brutus_curtain_{i}", "rome_brutus_curtain", -19.85, z, 90)) for i, z in enumerate((-12.55, -9.95))], k(P("brutus_loom", "rome_brutus_loom", -15.6, -14.45)),
        look("brutus_dresser", "rome_brutus_dresser", -16.3, -6.98, 180, None, "Look at the linen", (0.36, 0.8, 0.05), (0.3, 0.2, 0.36), ["Clean linen, folded in strips. She had it ready before she told him why.", "“Can I bear that with patience and not my husband’s secrets?”"]),
        look("brutus_chest", "rome_brutus_chest", -15.0, -7.35, -90, None, "Look in the chest", (0, 0.5, 0), (0.95, 0.4, 0.5), ["Winter blankets, and at the bottom her father’s cloak. “Cato’s daughter.”", "A warm mantle. She means him to wear it. “It is not for your health.”"], noise="lid"),
        k(P("brutus_portia_lamp", "rome_lamp_stand", -19.4, -10.6)), k(P("brutus_beams_portia", "rome_brutus_beams_portia", -17.15, -10.75)), k(P("brutus_painted_portia_0", "rome_brutus_painted_a", -17.15, -14.85)), k(P("brutus_painted_portia_1", "rome_brutus_painted_a", -17.15, -6.7, 180)), k(P("brutus_painted_portia_2", "rome_brutus_painted_c", -14.5, -12.6, -90)),
        # The street
        k(P("brutus_stall", "rome_brutus_stall", -9.45, -11.5)), look("brutus_shop", "rome_brutus_shop", -9.4, -5.3, 180, None, "Try the shutters", (0, 1.2, 0.1), (1.7, 1.4, 0.12), ["Shut for the holiday. It was yesterday’s holiday.", "A barber’s. They will know everything by noon."], noise="doors_rattle"),
        k(P("brutus_step", "rome_brutus_step", STREET + 0.1, -8.25, 90)), carve("brutus_name", STREET + 0.1, -8.25, 90, 3.0, "M. IVNIVS BRVTVS", 0.17, n, BRONZE, depth=0.02), torch("brutus_street_torch", STREET + 0.1, -10.25, 90, 1.95, n),
        # The orchard
        k(P("brutus_portico", "rome_brutus_portico", -15.2, HOUSE + 0.1)), *[k(P(f"brutus_column_{i}", "rome_brutus_column", x, 2.2)) for i, x in enumerate((-19.5, -17.0, -14.3, -10.9))], torch("brutus_door_torch", -11.45, HOUSE + 0.1, 0, 1.95, n),
        k(P("brutus_clock", "rome_brutus_clock", -9.35, HOUSE + 0.1, 0, 2.62)), k(P("brutus_grass", "rome_brutus_grass", W, 2.4, bare=bare, wild=wild)), *[k(P(f"brutus_path_{i}", f"rome_brutus_path_{i}", -14, 8)) for i in range(len(PATHS))],
        k(P("brutus_pear_tree", "rome_brutus_pear_tree", -17.5, 6.3)), k(P("brutus_apple_tree", "rome_brutus_pear_tree", -17.7, 12.2, 20, grows="apple")), k(P("brutus_old_tree", "rome_brutus_pear_tree", -10.7, 13.9, 160, grows="old")),
        *[k(P(f"brutus_ivy_{i}", "rome_brutus_ivy", x, z, yaw, grows=kind)) for i, (x, z, yaw, kind) in enumerate(((-18.0, 14.86, 180, "ivy"), (-14.4, 14.86, 180, "ivy"), (-11.0, 14.86, 180, "ivy"), (-8.1, 4.75, -90, "ivy_low")))],
        *[k(P(f"brutus_wall_foot_{i}", "rome_brutus_wall_foot", -17.9 + i * 3.95, 14.86, 180)) for i in range(3)],
        k(P("brutus_exhalations", "rome_brutus_exhalations", -14, 8)), k(P("brutus_night", "rome_brutus_night", -14.5, 9)),
        k(P("brutus_pear_bench", "rome_bench", -16.2, 6.3, 90)), k(P("brutus_reading", "rome_brutus_reading", -16.2, 6.3, 90, 0.455)),
        k(P("brutus_fallen_pears", "rome_brutus_windfall", -17.5, 6.3, fruit="pear", spots=[[0.9, 0, 0.95], [0.55, 0, 1.5], [1.35, 0, -1.0], [-0.4, 0, 1.2]])), k(P("brutus_fallen_apples", "rome_brutus_windfall", -17.7, 12.2, fruit="apple", spots=[[1.2, 0, -0.9], [0.4, 0, -1.2], [2.0, 0, 0.8]])),
        k(P("brutus_ladder", "rome_brutus_ladder", -16.45, 12.2, 90)), k(P("brutus_hive", "rome_brutus_hive", -19.35, 9.35, 90)), k(P("brutus_table", "rome_brutus_table", -13.2, 8.6)), k(P("brutus_table_top", "rome_brutus_table_top", -13.2, 8.6, 0, 0.782)),
        k(P("brutus_bench_0", "rome_bench", -13.2, 6.85)), k(P("brutus_bench_1", "rome_bench", -15.35, 8.75, 90)), k(P("brutus_balance", "rome_brutus_balance", -13.6, 13.85, 180)), k(P("brutus_vote_lamp", "rome_oil_lamp", -13.83, 13.92, 160, 0.91)),
        k(P("brutus_orchard_lamp", "rome_lamp_stand", -11.75, 7.3)), k(P("brutus_cloaks", "rome_brutus_cloaks", -8.1, 6.95, -90)), k(P("brutus_gate", "rome_brutus_gate", -8.1, 11.5, -90)), torch("brutus_gate_torch", -8.1, 9.05, -90, 2.0, n),
        k(P("brutus_egg", "rome_brutus_egg", -14, 0, spots=[[2.15, 0, 6.1], [0.4, 0.46, 6.87], [2.35, 0.04, 1.55], [-2.75, 0.785, -0.36]])),
    ]
    lights = [glow("brutus_study_light", -17.6, -0.9, 1.7, 0.95, 5, storey=n), glow("brutus_study_light_2", -15.3, -5.5, 2.0, 0.75, 5, storey=n), glow("brutus_hall_light_0", -13.6, -12.3, 2.0, 0.95, 6, storey=n), glow("brutus_hall_light_1", -13.5, -1.8, 2.0, 0.9, 6, storey=n), glow("brutus_hall_light_2", -12.4, -7.2, 2.6, 0.55, 5, storey=n),
              glow("brutus_supper_light", -9.4, -13.3, 1.5, 0.7, 4, storey=n), glow("brutus_boy_light", -9.0, -2.2, 1.3, 0.7, 4, storey=n), glow("brutus_portia_light", -18.9, -10.8, 2.0, 0.95, 6, storey=n), glow("brutus_screen_light", -18.9, -14.0, 1.4, 0.8, 4, storey=n), glow("brutus_loom_light", -15.8, -12.6, 2.3, 0.5, 4.5, storey=n),
              glow("brutus_street_light", -9.9, -9.9, 2.4, 1.0, 6, storey=n), glow("brutus_door_light", -11.6, 1.4, 2.4, 1.0, 6, storey=n), glow("brutus_orchard_light", -12.1, 7.6, 1.9, 1.0, 6, storey=n), glow("brutus_gate_light", -8.9, 8.9, 2.4, 1.0, 6, storey=n), glow("brutus_vote_light", -13.7, 13.2, 1.7, 0.7, 4.5, storey=n)]
    return {"rooms": on(n, *rooms), "walls": on(n, *walls), "props": props, "lights": lights}


view = lambda name, x, z, yaw, pitch=0, y=1.67, **more: {"name": name, "level": 32, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **more}
use = lambda name, node, x, z, yaw: view(name, x, z, yaw, station=f"Generated/Props/{node}/Station", use=True)
VIEWS = [view("from_gate", -8.9, 11.4, 65, -2), view("from_gallery", -8.6, 3.0, 125, 0), view("orchard_door", -12.6, 3.4, 180, 0), view("orchard_west", -14.0, 11.6, 60, -4), view("cloaks", -10.6, 6.9, -90, -6), view("house_from_garden", -13.0, 6.0, 0, 2), view("vote_corner", -13.9, 11.6, 200, -8),
         view("study", -14.9, -2.6, 60, -4), view("study_desk", -16.2, -3.6, 200, -10), view("hall_north", -12.6, -0.6, 0, 0), view("hall_south", -12.2, -12.6, 180, 0), view("portia", -14.8, -10.2, 100, -4), view("portia_south", -17.0, -12.4, 190, -8), view("street", -8.7, -6.4, 25, 0), view("street_in", -8.5, -8.4, 90, 2), view("boy", -11.6, -3.9, -140, -12), view("supper", -11.4, -12.4, -60, -14),
         use("at_letters", "BrutusDesk", -17.4, -1.2, 180), use("at_reading", "BrutusReading", -15.5, 6.3, 90), use("at_table", "BrutusTable", -13.2, 9.7, 0), use("at_vote", "BrutusBalance", -13.6, 12.9, 180), use("at_door", "BrutusDoorShut", -11.6, -8.9, -90), use("at_ladder", "BrutusLadder", -15.7, 12.2, 90)]
