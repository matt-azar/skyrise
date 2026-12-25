#!/usr/bin/env python3
"""The billiard hall's furniture: data/props/bowling_tables.json and the numbers on the pool balls.

Run it, then scripts/generate. Needs Pillow for the numbers.
"""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from floor_kit import *

TEAL, TANGERINE, CREAM, OXBLOOD = "#1d6b6e r0.4", "#d4622a r0.4", "#efe2c6 r0.5", "#5c1a1c r0.35"
BRASS, CHARCOAL, CLOTH, LEATHER = "#b08a3c r0.28 m1", "#23211f r0.6", "#104a5e r0.95", "#4a2a1a r0.55"

WALNUT = "#3d1f10 r0.36"  # For legs, where the grain of the texture would run across.

MIDDLE_Z = 0.105  # The face of the dartboard, from the wall.

# Sizes below follow game/props/bowling/table_sim.gd.
BED = 0.8
HALF_X, HALF_Z = 1.27, 0.635
HOLE = 0.062
CORNER, SIDE = 0.128, 0.138
CUT = CORNER / math.sqrt(2)
JAW = 0.075
OUT = 0.15  # From the nose of the cushion to the outside of the table.
DEEP = 0.05  # From the nose to the wood.
CORNER_HOLE = (HALF_X - CUT / 2 + (0.034 + HOLE) / math.sqrt(2), HALF_Z - CUT / 2 + (0.034 + HOLE) / math.sqrt(2))
SIDE_HOLE = (0, HALF_Z + 0.008 + HOLE)


def flat(outline, height, y, mat, **k):
    """A shape cut out of a sheet lying down. The outline is on the plan, as [x, z]."""
    # A prism stands up, so tip it over: its y becomes -z.
    pts = [[p[0], -p[1]] for p in outline]
    w = 2 * max(abs(p[0]) for p in pts)
    h = max(max(p[1] for p in pts), 0.01)
    # The generator turns a shape about the middle of its size.
    return dict(b(w, h, height, 0, y + height / 2 - h / 2, -h / 2, mat, turn=[-90, 0, 0], shape="prism"),
                points=[[rn(c) for c in p] for p in pts], **k)


def bite(cx, cz, r, a0, a1, n=12):
    return [[cx + r * math.cos(math.radians(a0 + (a1 - a0) * i / n)), cz + r * math.sin(math.radians(a0 + (a1 - a0) * i / n))]
            for i in range(n + 1)]


def mirrored(outline, x=1, z=1):
    return [[p[0] * x, p[1] * z] for p in outline]


def pool_table():
    parts = []
    # The bed, in two halves so that each pocket is a bite out of an edge.
    ex, ez = HALF_X + DEEP + 0.01, HALF_Z + DEEP + 0.01
    cx, cz = CORNER_HOLE
    sx, sz = SIDE_HOLE
    r = HOLE
    out = math.degrees(math.asin((ez - sz) / r)) if abs(ez - sz) < r else 0
    side_edge = r * math.cos(math.radians(out))
    # A corner hole crosses both edges of the bed.
    ax = cx - math.sqrt(r * r - (ez - cz) ** 2)
    az = cz - math.sqrt(r * r - (ex - cx) ** 2)
    a_start = math.degrees(math.atan2(ez - cz, ax - cx))
    a_end = math.degrees(math.atan2(az - cz, ex - cx))
    corner = bite(cx, cz, r, a_start if a_start > 0 else a_start + 360, a_end if a_end > 0 else a_end + 360)
    s_first = math.degrees(math.atan2(-(sz - r) + sz, 0))
    quarter = [[0, sz - r]] + bite(0, sz, r, 270, 360 + out, 10)[1:] + [[side_edge, ez]] + corner
    half = quarter + mirrored(quarter, z=-1)[::-1]
    for x in (1, -1):
        parts.append(flat(mirrored(half, x), 0.03, BED - 0.03, CLOTH))
    # Cushions: three layers make the nose stand out over the bed.
    a38, a76 = math.radians(38), math.radians(76)
    for low, high, back in ((0, 0.026, 0.009), (0.026, 0.040, 0), (0.040, 0.047, 0.007)):
        def rail(p0, p1, d0, d1):
            """A cushion from p0 to p1, whose jaws run off along d0 and d1. Each is on the long +z side."""
            k = (DEEP - 0) / d0[1]
            k1 = (DEEP - 0) / d1[1]
            q = back
            return [[p0[0] + d0[0] * q / d0[1], p0[1] + q], [p1[0] + d1[0] * q / d1[1], p1[1] + q],
                    [p1[0] + d1[0] * k1, p1[1] + DEEP], [p0[0] + d0[0] * k, p0[1] + DEEP]]
        long_side = rail([SIDE / 2, HALF_Z], [HALF_X - CUT, HALF_Z], [-math.cos(a76), math.sin(a76)], [math.cos(a38), math.sin(a38)])
        for x in (1, -1):
            for z in (1, -1):
                parts.append(flat(mirrored(long_side, x, z), high - low, BED + low, CLOTH))
        w = HALF_Z - CUT
        end = rail([-w, HALF_X], [w, HALF_X], [-math.cos(a38), math.sin(a38)], [math.cos(a38), math.sin(a38)])
        for x in (1, -1):
            parts.append(flat([[p[1] * x, p[0]] for p in end], high - low, BED + low, CLOTH))
    # Wooden rails, in two halves that meet at the side pockets.
    ox, oz, ix, iz, bend = HALF_X + OUT, HALF_Z + OUT, HALF_X + DEEP, HALF_Z + DEEP, 0.07
    r = HOLE + 0.004
    reach = r * math.cos(math.asin((iz - sz) / r))
    a_side = math.degrees(math.atan2(iz - sz, reach))
    ax = cx - math.sqrt(r * r - (iz - cz) ** 2)
    az = cz - math.sqrt(r * r - (ix - cx) ** 2)
    a1 = math.degrees(math.atan2(iz - cz, ax - cx)) % 360
    a2 = math.degrees(math.atan2(az - cz, ix - cx))
    outer = [[0, oz]] + [[ox - bend + bend * math.sin(math.radians(t)), oz - bend + bend * math.cos(math.radians(t))] for t in range(0, 91, 15)]
    inner = [[0, sz + r]] + bite(0, sz, r, 90, a_side, 8)[1:] + bite(cx, cz, r, a1, a2, 14)
    ring = inner + [[p[0], -p[1]] for p in inner[::-1]]
    rim = [[p[0], -p[1]] for p in outer] + [[p[0], p[1]] for p in outer[::-1]]
    whole = ring + rim
    for x in (1, -1):
        parts.append(flat(mirrored(whole, x), 0.058, BED - 0.008, "bowling_walnut"))
    # The skirt below, a brass line and a panel that leans in.
    for side in (1, -1):
        parts.append(b(2 * (ox - bend), 0.012, 0.012, 0, BED - 0.02, side * (oz - 0.018), BRASS))
        parts.append(b(0.012, 0.012, 2 * (oz - bend), side * (ox - 0.018), BED - 0.02, 0, BRASS))
        for end in (1, -1):
            turn = [(side * (ox - bend + (bend - 0.018) * math.sin(math.radians(a))), 0.006, end * (oz - bend + (bend - 0.018) * math.cos(math.radians(a)))) for a in range(0, 91, 15)]
            parts.append(tube(turn, 0.006, BRASS, 0, BED - 0.02, 0, 6))
    # A long panel on each side, cut open in front for the balls to come back to.
    y = BED - 0.21
    for z in (1, -1):
        for wide, x in (([0.32, -1.16], [0.32, 1.16]) if z == 1 else ([2.64, 0],)):
            parts.append(b(wide, 0.19, 0.024, x, y, z * (oz - 0.05), "bowling_walnut", turn=[z * 19, 0, 0]))
    parts.append(b(2.02, 0.035, 0.024, 0, y + 0.157, oz - 0.022, "bowling_walnut"))
    parts.append(b(2.02, 0.05, 0.024, 0, y - 0.004, oz - 0.062, "bowling_walnut", turn=[19, 0, 0]))
    for x in (1, -1):
        parts.append(b(0.024, 0.19, 2 * oz - 0.2, x * (ox - 0.05), y, 0, "bowling_walnut", turn=[0, 0, -x * 19]))
        # A cone rounds each corner and leans in as the panels do.
        for z in (1, -1):
            parts.append(lathe([[0.03, 0], [0.092, 0.185]], x * (ox - 0.1), y + 0.004, z * (oz - 0.1), "bowling_walnut", 28))
    parts.append(b(2 * ox - 0.2, 0.02, 2 * oz - 0.2, 0, y - 0.004, 0, CHARCOAL))
    # The tray where potted balls end up.
    parts.append(b(2.0, 0.012, 0.075, 0, 0.615, oz - 0.085, OXBLOOD))
    parts.append(b(2.0, 0.17, 0.01, 0, 0.6, oz - 0.128, CHARCOAL))
    parts.append(b(2.0, 0.03, 0.012, 0, 0.612, oz - 0.048, BRASS, r=0.004))
    # Pockets: a leather cup, a rolled rim and a brass plate.
    for px, pz, turn in [(x * cx, z * cz, math.degrees(math.atan2(x, z))) for x in (1, -1) for z in (1, -1)] + [(0, z * sz, 0 if z > 0 else 180) for z in (1, -1)]:
        parts.append(lathe([[HOLE + 0.002, 0.105], [HOLE + 0.001, 0.07], [HOLE - 0.006, 0.02], [0.03, 0], [0, 0]], px, BED - 0.106, pz, "#1a1210 r0.9", 24))
        half = 118 if px else 82
        arc_pts = [[(HOLE + 0.006) * math.sin(math.radians(turn + t)), 0, (HOLE + 0.006) * math.cos(math.radians(turn + t))]
                   for t in range(-half, half + 1, 12)]
        for lift, thick in ((0.046, 0.010), (0.034, 0.009)):
            parts.append(tube([[p[0], thick, p[2]] for p in arc_pts], thick, LEATHER, px, BED + lift - thick, pz, 10))
        # A plate between the rim and the edge of the table.
        far = (0.105, 0.132) if px else (0.074, 0.098)
        wide = 0.05 if px else 0.075
        cs, sn = math.cos(math.radians(turn)), math.sin(math.radians(turn))
        shape = [[-wide * 0.6, HOLE + 0.012], [wide * 0.6, HOLE + 0.012], [wide * 0.75, far[0] - 0.006], [0, far[0]], [-wide * 0.75, far[0] - 0.006]]
        if not px:
            shape = [[-0.05, HOLE + 0.012], [0.05, HOLE + 0.012], [0.02, OUT - 0.074], [-0.02, OUT - 0.074]]
        parts.append(flat([[px + q[0] * cs + q[1] * sn, pz - q[0] * sn + q[1] * cs] for q in shape], 0.0035, BED + 0.0495, BRASS))
    # Sights, a quarter of the way along each rail from the last.
    step = HALF_X / 4
    spots = [(x * step * i, z * (HALF_Z + DEEP + 0.045), 0) for x in (1, -1) for z in (1, -1) for i in (1, 2, 3)]
    spots += [(x * (HALF_X + DEEP + 0.045), step * i, 90) for x in (1, -1) for i in (-1, 0, 1)]
    for x, z, turn in spots:
        long, wide = (0.016, 0.008) if not turn else (0.008, 0.016)
        parts.append(flat([[x - long, z], [x, z - wide], [x + long, z], [x, z + wide]], 0.0025, BED + 0.0485, BRASS))
    # Head and foot spots on the cloth.
    for x in (-HALF_X / 2, HALF_X / 2):
        parts.append(cyl(0.012, 0.0006, x, BED, 0, "#0f3f40 r1"))
    # Splayed legs with brass feet.
    for x in (-1.12, 0, 1.12):
        for z in (1, -1):
            lean = 5 if x else 0
            parts.append(lathe([[0.026, 0], [0.028, 0.05], [0.029, 0.055], [0.058, 0.55], [0.062, 0.6]], x + math.copysign(0.03, x) * bool(x), 0.012, z * 0.53, WALNUT, 20,
                               turn=[-z * 6, 0, lean * (1 if x > 0 else -1)]))
            fx, fz = x + math.copysign(0.03, x) * bool(x) + (math.sin(math.radians(lean)) * 0.3 * (1 if x > 0 else -1)), z * (0.53 + 0.3 * math.sin(math.radians(6)))
            parts.append(lathe([[0.034, 0], [0.034, 0.012], [0.029, 0.05], [0.029, 0.075]], fx, 0, fz, BRASS, 20))
    parts.append(hit(2 * ox, 0.26, 2 * oz, 0, BED - 0.21, 0))
    parts.append(hit(2.5, 0.6, 1.2, 0, 0, 0))
    return prop(parts, script="bowling/pool_table")


def cue_rack():
    parts = [b(1.86, 1.72, 0.022, 0, 0.27, 0.011, "bowling_walnut"), b(1.74, 1.36, 0.006, 0, 0.42, 0.024, "#164a4d r0.5"),
             b(1.9, 0.03, 0.05, 0, 1.975, 0.025, "bowling_walnut", r=0.008), b(1.9, 0.024, 0.03, 0, 0.25, 0.015, "bowling_walnut", r=0.006)]
    # The shelf the cues stand on, with a cup of felt for each.
    parts += [b(1.8, 0.055, 0.12, 0, 0.3, 0.082, "bowling_walnut", r=0.008)]
    for i in range(8):
        x = -0.8 + i * 0.135
        parts += [cyl(0.05, 0.004, x, 0.355, 0.085, CHARCOAL), b(0.1, 0.022, 0.003, x, 0.316, 0.1435, "#c9a24e r0.45 m0.3")]
        # A worn place and a clip shaped like a U.
        parts += [tube([[-0.016, 0, 0.04], [-0.017, 0, 0.012], [0, 0, 0], [0.017, 0, 0.012], [0.016, 0, 0.04]], 0.0035, BRASS, x, 1.5, 0.045, 6),
                  b(0.012, 0.012, 0.02, x, 1.494, 0.036, BRASS)]
    parts.append(cyl(0.044, 0.0012, -0.8 + 4 * 0.135, 0.3585, 0.085, "#8a8270 r1"))
    # A ledge for chalk and a peg for the triangle.
    parts += [b(0.3, 0.014, 0.11, 0.62, 1.026, 0.07, "bowling_walnut", r=0.004), b(0.3, 0.018, 0.006, 0.62, 1.036, 0.122, BRASS)]
    for dx in (-0.07, 0.07):
        parts.append(dict(cyl(0.012, 0.075, 0.62 + dx, 1.41, 0.045, BRASS), turn=[90, 0, 0]))
    parts += [starburst(0, 1.86, 0.026, 0.055), hit(1.86, 1.72, 0.03, 0, 0.27, 0.015), hit(1.8, 0.055, 0.12, 0, 0.3, 0.082)]
    return prop(parts, script="bowling/pool_cue_rack")


def starburst(x, y, z, r, mat=BRASS, points=8, thick=0.004):
    pts = []
    for i in range(points * 2):
        a = math.pi * i / points
        long = r if i % 4 == 0 else r * 0.62 if i % 2 == 0 else r * 0.16
        pts.append([long * math.sin(a), r + long * math.cos(a)])
    return prism(pts, thick, x, y - r, z, mat)


def shuffleboard():
    top, x, z = 0.79, 2.15, 0.325
    parts = [b(2 * x, 0.07, 2 * z, 0, top - 0.07, 0, "maple")]
    # The cradle: a carpeted gutter and walnut sides.
    parts += [b(2 * x + 0.3, 0.018, 2 * z + 0.34, 0, 0.7, 0, "#4a1518 r0.95"), b(2 * x + 0.34, 0.03, 2 * z + 0.38, 0, 0.67, 0, "bowling_walnut")]
    for s in (1, -1):
        parts += [b(2 * x + 0.36, 0.15, 0.03, 0, 0.67, s * (z + 0.175), "bowling_walnut", r=0.01), b(2 * x + 0.3, 0.006, 0.008, 0, 0.735, s * (z + 0.191), BRASS)]
        parts += [b(0.03, 0.15, 2 * z + 0.34, s * (x + 0.165), 0.67, 0, "bowling_walnut", r=0.01)]
    ink = "#3a1d10 r0.5"
    for at, wide in ((2.0, 0.004), (1.8, 0.004), (0.0, 0.006)):
        parts.append(b(wide, 0.0008, 2 * z, at, top, 0, ink))
    parts.append(b(0.0025, 0.0008, 2 * z, -1.7, top, 0, "#b3261e r0.5"))
    # Inlaid diamonds down the middle, longer toward the far end.
    for i in range(7):
        c, long = -1.35 + i * 0.27, 0.05
        if abs(c - 0.75) > 0.3:
            parts.append(flat([[c - long, 0], [c, -0.012], [c + long, 0], [c, 0.012]], 0.0008, top, ink))
    # Slanted plank legs on brass shoes, tied by a rail.
    for lx in (-1.55, 1.55):
        for s in (1, -1):
            parts.append(prism([[-0.055, 0], [0.055, 0], [0.13, 0.64], [-0.13, 0.64]], 0.05, lx, 0.035, s * 0.29, WALNUT))
            parts.append(b(0.14, 0.035, 0.07, lx, 0, s * 0.29, BRASS, r=0.006))
        parts.append(b(0.1, 0.06, 0.56, lx, 0.2, 0, WALNUT, r=0.01))
    parts.append(b(3.1, 0.05, 0.05, 0, 0.205, 0, WALNUT, r=0.01))
    # The score block at the far end faces the player.
    parts += [b(0.05, 0.36, 0.58, 2.33, 0.84, 0, "bowling_walnut", r=0.015), b(0.06, 0.05, 0.5, 2.325, 0.8, 0, "bowling_walnut")]
    for s in (1, -1):
        parts.append(b(0.006, 0.24, 0.22, 2.302, 0.915, s * 0.13, CREAM, r=0.0025))
        parts.append(b(0.004, 0.002, 0.22, 2.2985, 1.014, s * 0.13, "#8a7a5c r0.6"))
    # A shaker of wax beads, and a brush.
    parts += [lathe([[0.024, 0], [0.026, 0.006], [0.022, 0.09], [0.024, 0.094], [0.016, 0.112], [0, 0.115]], -2.1, 0.718, 0.41, TANGERINE, 16)]
    parts += [hit(2 * x + 0.36, 0.13, 2 * z + 0.38, 0, 0.67, 0), hit(3.4, 0.67, 0.64, 0, 0, 0), hit(0.06, 0.36, 0.58, 2.33, 0.84, 0)]
    return prop(parts, script="bowling/puck_shuffleboard")


def dart_cabinet():
    y = 1.73
    parts = [b(1.86, 1.0, 0.03, 0, 1.23, 0.015, "bowling_walnut"), b(0.8, 0.84, 0.022, 0, 1.31, 0.041, "#8a5c34 r1")]
    # Grain for the cork: flecks, always in the same places.
    import random
    dice = random.Random(9)
    for _ in range(90):
        px, py = dice.uniform(-0.38, 0.38), dice.uniform(1.33, 2.13)
        if math.hypot(px, py - y) > 0.24:
            parts.append(b(dice.uniform(0.004, 0.013), dice.uniform(0.003, 0.009), 0.0012, px, py, 0.0522, dice.choice(["#6d4526 r1", "#a57445 r1"])))
    for s in (1, -1):
        parts += [b(0.46, 0.84, 0.012, s * 0.66, 1.31, 0.036, "#22302c r0.9"), b(0.035, 0.92, 0.055, s * 0.415, 1.27, 0.045, "bowling_walnut", r=0.006),
                  b(0.035, 1.02, 0.06, s * 0.925, 1.22, 0.045, "bowling_walnut", r=0.008)]
        parts += [b(0.44, 0.012, 0.045, s * 0.66, 1.29, 0.055, "bowling_walnut", r=0.003), b(0.05, 0.011, 0.011, s * 0.62, 1.302, 0.066, "#efece2 r1", r=0.003)]
    parts += [b(0.085, 0.024, 0.032, 0.76, 1.302, 0.06, "#3d1f10 r0.6", r=0.004), b(0.085, 0.01, 0.034, 0.76, 1.302, 0.06, "#cfc8b4 r1")]
    for at in (1.215, 2.2):
        parts.append(b(1.9, 0.045, 0.075, 0, at, 0.045, "bowling_walnut", r=0.01))
    parts.append(starburst(0, 2.2225, 0.0845, 0.03))
    # The board: a disc of sisal in a steel band.
    def disc(r, depth, z, mat):
        return dict(cyl(2 * r, depth, 0, y - depth / 2, z - depth / 2, mat), turn=[90, 0, 0])
    parts.append(disc(0.2255, 0.053, MIDDLE_Z, "#17130f r0.95"))
    # Wires stand out over the paint.
    def hoop(r):
        n = 40
        return tube([[r * math.sin(2 * math.pi * i / n), 0.2 + r * math.cos(2 * math.pi * i / n), 0] for i in range(n + 1)], 0.001, "#b9bcbd r0.35 m1", 0, y - 0.2, MIDDLE_Z + 0.0002, 4)
    parts += [hoop(r) for r in (0.00635, 0.0159, 0.099, 0.107, 0.162, 0.170)]
    for i in range(20):
        a = math.radians(9 + 18 * i)
        r = (0.0159 + 0.170) / 2
        parts.append(b(0.0011, 0.170 - 0.0159, 0.0014, r * math.sin(a), y + r * math.cos(a) - 0.07705, MIDDLE_Z + 0.0008, "#b9bcbd r0.35 m1", turn=[0, 0, -math.degrees(a)]))
    # A brass cup rail that the darts stand in.
    parts += [b(0.2, 0.016, 0.05, 0, 1.262, 0.1, BRASS, r=0.004)]
    # The line to stand behind, on the floor.
    parts.append(b(0.61, 0.004, 0.04, 0, 0, 2.37 + 0.02, BRASS))
    parts.append(hit(1.86, 1.0, 0.09, 0, 1.23, 0.045))
    return prop(parts, script="bowling/dart_board")


def dart_face():
    from PIL import Image, ImageDraw, ImageFont
    order = [20, 1, 18, 4, 13, 6, 10, 15, 2, 17, 3, 19, 7, 16, 8, 11, 14, 9, 12, 5]
    big, width = 2048, 0.452
    scale = big / width
    face = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    pen = ImageDraw.Draw(face)
    c = big / 2

    def ring(r, color):
        pen.ellipse((c - r * scale, c - r * scale, c + r * scale, c + r * scale), color)

    def beds(r, colors):
        box = (c - r * scale, c - r * scale, c + r * scale, c + r * scale)
        for i in range(20):
            pen.pieslice(box, -99 + 18 * i, -81 + 18 * i, colors[i % 2])
    black, cream, teal, red = "#1a1816", "#d9c79c", "#17595c", "#b0431c"
    ring(0.2255, "#14110f")
    beds(0.170, (red, teal))
    beds(0.162, (black, cream))
    beds(0.107, (red, teal))
    beds(0.099, (black, cream))
    ring(0.0159, teal)
    ring(0.00635, red)
    type_face = ImageFont.truetype(str(R / "art/fonts/sign.ttf"), 150)
    for i, number in enumerate(order):
        tile = Image.new("L", (300, 300), 0)
        ImageDraw.Draw(tile).text((150, 150), str(number), 255, type_face, anchor="mm")
        turn = -18 * i if not 5 < i < 15 else 180 - 18 * i
        tile = tile.rotate(turn, Image.BICUBIC)
        a = math.radians(18 * i)
        at = (int(c + 0.197 * scale * math.sin(a) - 150), int(c - 0.197 * scale * math.cos(a) - 150))
        face.paste(Image.new("RGBA", (300, 300), "#cfd2d2"), at, tile)
    # The sisal is pitted where most darts have gone.
    import random
    dice = random.Random(4)
    for _ in range(2600):
        near = dice.random() < 0.45
        r, a = (abs(dice.gauss(0, 0.02)), dice.uniform(0, 7)) if near else (dice.uniform(0, 0.17), dice.uniform(0, 7))
        px, py = c + r * scale * math.cos(a), c + r * scale * math.sin(a)
        if dice.random() < 0.2:
            px, py = c + dice.gauss(0, 60), c - 0.103 * scale + dice.gauss(0, 24)
        pen.ellipse((px - 2, py - 2, px + 2, py + 2), (0, 0, 0, 255) if dice.random() < 0.7 else (120, 100, 80, 255))
    face.resize((1024, 1024), Image.LANCZOS).save(R / "game/props/bowling/dart_face.png", optimize=True)


def spectator_chairs():
    parts = []
    # A low platform, two seats and a ledge between them.
    parts += [b(1.62, 0.17, 0.98, 0, 0, 0.04, WALNUT, r=0.012), b(1.56, 0.006, 0.92, 0, 0.17, 0.04, "#1a5255 r0.95"), b(1.63, 0.012, 0.012, 0, 0.12, 0.532, BRASS)]
    seat = 0.70
    for x in (-0.42, 0.42):
        parts += [b(0.56, 0.1, 0.52, x, seat - 0.1, 0.02, OXBLOOD, r=0.04), b(0.58, 0.05, 0.54, x, seat - 0.145, 0.02, "bowling_walnut", r=0.012)]
        parts += [b(0.56, 0.5, 0.09, x, seat + 0.05, -0.27, OXBLOOD, r=0.04, turn=[-9, 0, 0]), b(0.58, 0.56, 0.025, x, seat - 0.02, -0.325, "bowling_walnut", r=0.01, turn=[-9, 0, 0])]
        for i in (-1, 0, 1):  # Buttons.
            parts.append(sph(0.022, 0.022, 0.012, x + i * 0.16, seat + 0.33, -0.236, "#46100f r0.4", 10))
        for lx in (-0.23, 0.23):
            parts.append(lathe([[0.013, 0], [0.024, 0.39]], x + lx, 0.176, 0.22, WALNUT, 14, turn=[-5, 0, 3 if lx > 0 else -3]))
            parts.append(lathe([[0.013, 0], [0.024, 0.39]], x + lx, 0.176, -0.2, WALNUT, 14, turn=[7, 0, 3 if lx > 0 else -3]))
    for x in (-0.75, 0.75):
        parts += [b(0.045, 0.035, 0.52, x, 0.92, 0.0, "bowling_walnut", r=0.012), tube([[0, 0, 0.2], [0, 0.23, 0.22]], 0.012, BRASS, x, 0.69, 0), tube([[0, 0, -0.2], [0, 0.23, -0.2]], 0.012, BRASS, x, 0.69, 0)]
        parts.append(b(0.06, 0.03, 0.5, x * 0.985, 0.67, 0, "bowling_walnut", r=0.008))
    # The ledge, with a rim so that nothing slides off.
    parts += [b(0.22, 0.02, 0.4, 0, 0.93, 0.02, "bowling_walnut", r=0.006), b(0.05, 0.24, 0.3, 0, 0.69, 0.0, "bowling_walnut", r=0.01)]
    rim = [[-0.1, 0, -0.17], [0.1, 0, -0.17], [0.1, 0, 0.21], [-0.1, 0, 0.21], [-0.1, 0, -0.17]]
    parts.append(tube(rim, 0.004, BRASS, 0, 0.962, 0, 6))
    parts += [cyl(0.085, 0.003, 0, 0.95, 0.12, CREAM), cyl(0.085, 0.003, 0, 0.95, -0.07, CREAM)]
    # Somewhere to put your feet.
    parts.append(tube([[-0.72, 0, 0], [0.72, 0, 0]], 0.014, BRASS, 0, 0.36, 0.42, 10))
    for x in (-0.72, 0, 0.72):
        parts.append(tube([[0, 0, 0], [0, 0.19, 0]], 0.011, BRASS, x, 0.17, 0.42, 8))
    parts += [hit(1.62, 0.17, 0.98, 0, 0, 0.04), hit(1.5, 0.53, 0.54, 0, 0.17, 0.0), hit(1.5, 0.6, 0.12, 0, 0.7, -0.3), hit(0.22, 0.26, 0.4, 0, 0.69, 0.02)]
    return prop(parts, seats=[{"at": [x, seat, 0.02], "size": [0.6, 1.25, 0.6]} for x in (-0.42, 0.42)])


def house_rules():
    parts = [b(0.74, 0.92, 0.024, 0, 1.24 - 0.01, 0.012, "bowling_walnut", r=0.008), b(0.64, 0.8, 0.004, 0, 1.29, 0.027, "#f0e4c8 r0.85"),
             b(0.66, 0.82, 0.003, 0, 1.28, 0.0255, BRASS)]
    return prop([dict(q, at=[q["at"][0], rn(q["at"][1]), q["at"][2]]) for q in parts], script="bowling/table_house_rules")


def numbers():
    from PIL import Image, ImageDraw, ImageFont
    size = 256
    sheet = Image.new("L", (size * 4, size * 4), 0)
    pen = ImageDraw.Draw(sheet)
    face = ImageFont.truetype(str(R / "art/fonts/bold.ttf"), 210)
    for i in range(15):
        x, y = (i % 4 + 0.5) * size, (i // 4 + 0.5) * size
        pen.text((x, y), str(i + 1), 255, face, anchor="mm")
        if i + 1 in (6, 9):
            pen.rectangle((x - 40, y + 84, x + 40, y + 96), 255)
    sheet.save(R / "game/props/bowling/pool_numbers.png", optimize=True)


if __name__ == "__main__":
    numbers()
    dart_face()
    wprops("bowling_tables", {
        "bowling_pool_table": pool_table(),
        "bowling_pool_lamp": prop(script="bowling/pool_lamp"),
        "bowling_cue_rack": cue_rack(),
        "bowling_shuffleboard": shuffleboard(),
        "bowling_darts": dart_cabinet(),
        "bowling_spectator_chairs": spectator_chairs(),
        "bowling_score_beads": prop(script="bowling/table_score_beads"),
        "bowling_house_rules": house_rules(),
    }, apart=True)
