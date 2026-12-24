"""The cellar under the club's false name: brick and stone, left as it was in 1931.

West to east along the north side are the wine vault behind its brick door, the still, and the
label shop. The long hall south of them has the chute from the bar, the tub, the barrels and the
furnace. Scripts are in game/props/jazz_club/cellar/, and what gin tastes of is in gin.gd.
"""
import random

from jazz_kit import *

S = "jazz_club/cellar/"
WHITE = "jazz_cellar_white"
OAK, PINE, PINE2, DARK = "#6b4a2e r0.75", "#a5845a r0.85", "#967549 r0.88", "#241a14 r0.9"
STEEL, LEAD, STONE, GLASS = "#8d9296 r0.4 m0.75", "#5c6064 r0.5 m0.6", "#7f7a70 r0.95", "#b9d3cf r0.05 a0.28"
BRICKS = ["#8a4a36 r0.9", "#7c4030 r0.9", "#96553e r0.9"]
dice = random.Random(44)

PROPS = {}
LOW = 3.6
# [wine, x, height] of the bottles that come out of each rack.
RACKS = {"a": [[0, -0.5775, 1.344], [1, 0.2625, 1.196], [2, 0.6825, 1.64]], "b": [[3, -0.4725, 1.196], [4, 0.1575, 1.492], [5, 0.5775, 1.048]], "c": [[6, -0.2625, 1.344], [7, 0.4725, 1.196]]}


# --- The building

def arch(span, rise, top, depth, x, y, z, turn=None, steps=18):
    """Brick over an opening: flat on top, curved below."""
    r = (span * span / 4 + rise * rise) / (2 * rise)
    a0 = math.asin(min(span / 2 / r, 1))
    pts = [[math.sin(-a0 + 2 * a0 * i / steps) * r, math.cos(-a0 + 2 * a0 * i / steps) * r - (r - rise)] for i in range(steps + 1)]
    pts[0][1] = pts[-1][1] = 0
    return prism(pts + [[span / 2, top], [-span / 2, top]], depth, x, y, z, BRICK, turn=turn)


def ring_of_bricks(span, rise, depth, x, y, z):
    """The soldier course round an arch, standing a little proud."""
    r = (span * span / 4 + rise * rise) / (2 * rise)
    a0 = math.asin(min(span / 2 / r, 1))
    n, parts = max(round(2 * a0 * r / 0.085), 8), []
    for i in range(n):
        a = -a0 + 2 * a0 * (i + 0.5) / n
        u, v = math.sin(a) * (r + 0.1), math.cos(a) * (r + 0.1) - (r - rise)
        parts.append(b(0.07, 0.2, depth, x + u, y + v - 0.1, z, BRICKS[i % 3], turn=[0, 0, -math.degrees(a)]))
    return parts


def building():
    parts = []
    for i in range(8): # Shallow vaults between iron beams.
        x = -7 + i * 2
        parts.append(arch(1.9, 0.23, 0.47, 9.96, x, 3.11, 0, steps=10))
        if i:
            parts += [b(0.15, 0.02, 9.98, x - 1, 3.05, 0, IRON), b(0.025, 0.3, 9.98, x - 1, 3.07, 0, IRON), b(0.1, 0.06, 9.97, x - 1, 3.09, 0, "#7c4030 r0.95")]
    PROPS["jazz_cellar_vaults"] = prop(parts, merge=True)
    # Across the front of the still and the label shop. The origin is at x 0, z -10.5.
    front = [arch(3.72, 0.62, 1.16, 0.42, -0.2, 2.2, 0), *ring_of_bricks(3.72, 0.62, 0.47, -0.2, 2.2, 0),
             arch(1.3, 0.4, 1.16, 0.42, 2.79, 2.2, 0), *ring_of_bricks(1.3, 0.4, 0.47, 2.79, 2.2, 0),
             s(0.5, 3.36, 0.5, 1.9, 0, 0, BRICK), b(0.6, 0.16, 0.6, 1.9, 2.06, 0, "deep_ashlar"), s(0.6, 0.22, 0.6, 1.9, 0, 0, "deep_ashlar"),
             b(0.2, 0.16, 0.56, -2.02, 2.06, 0, "deep_ashlar"), b(0.2, 0.16, 0.56, 3.48, 2.06, 0, "deep_ashlar")]
    PROPS["jazz_cellar_arches"] = prop(front, merge=True)
    PROPS["jazz_cellar_arch_shop"] = prop([arch(4.1, 0.6, 1.1, 0.4, 0, 2.26, 0), *ring_of_bricks(4.1, 0.6, 0.45, 0, 2.26, 0), s(0.24, 2.3, 0.44, -1.95, 0, 0, BRICK), s(0.24, 2.3, 0.44, 1.95, 0, 0, BRICK),
                                           b(0.32, 0.14, 0.52, -1.93, 2.14, 0, "deep_ashlar"), b(0.32, 0.14, 0.52, 1.93, 2.14, 0, "deep_ashlar")], merge=True)
    # Across the hall, seen as you walk along it. It stands turned by 90 degrees.
    PROPS["jazz_cellar_arch_hall"] = prop([arch(5.1, 0.62, 1.1, 0.4, 0, 2.26, 0), *ring_of_bricks(5.1, 0.62, 0.45, 0, 2.26, 0), s(0.32, 2.3, 0.44, -2.4, 0, 0, BRICK), b(0.4, 0.14, 0.52, -2.38, 2.14, 0, "deep_ashlar"),
                                           s(0.42, 0.22, 0.54, -2.37, 0, 0, "deep_ashlar"), s(0.14, 2.3, 0.44, 2.5, 0, 0, BRICK), b(0.24, 0.14, 0.52, 2.46, 2.14, 0, "deep_ashlar")], merge=True)
    # Pipes along the south wall and up from the furnace: a big lagged one, and two of copper.
    pipes = [tube([[-7.8, 0.1, 0], [7.7, 0.1, 0]], 0.065, "#cfc7b2 r0.95", 0, 2.72, 0, sides=12), tube([[-7.8, 0, 0], [7.7, 0, 0]], 0.022, COPPER, 0, 2.6, 0.02, sides=8), tube([[-7.8, 0, 0], [7.7, 0, 0]], 0.016, COPPER, 0, 2.52, 0.02, sides=8)]
    for i in range(8):
        x = -7.1 + i * 2.05
        pipes += [b(0.03, 0.34, 0.1, x, 2.5, -0.06, IRON), b(0.09, 0.16, 0.16, x + 0.9, 2.74, 0, "#b8432c r0.7" if i == 3 else "#bdb49c r0.95", r=0.03)]
    for x, y in ((-5.9, 2.6), (1.3, 2.52), (4.35, 2.6)):
        pipes += [tube([[0, 0, 0], [0, -2.5 + 0.4, 0]], 0.016, COPPER, x, y, 0.02, sides=8), sph(0.055, 0.055, 0.055, x, y - 0.028, 0.02, BRASS_PAINT, sides=8)]
    PROPS["jazz_cellar_pipes"] = prop(pipes, merge=True)
    grate = [b(0.44, 0.012, 0.44, 0, 0.001, 0, "#0c0b0c r1")] + [b(0.024, 0.016, 0.4, -0.18 + i * 0.045, 0.004, 0, IRON) for i in range(9)] + [b(0.46, 0.02, 0.05, 0, 0.002, k * 0.215, "#77736a r0.95") for k in (-1, 1)] + [b(0.05, 0.02, 0.46, k * 0.215, 0.002, 0, "#77736a r0.95") for k in (-1, 1)]
    PROPS["jazz_cellar_drain"] = prop(grate, script=S + "drain", merge=True)
    # Damp: thin dark stains with a shine, and a puddle.
    damp = []
    for x, z, w, d in ((0, 0, 1.3, 0.8), (0.7, 0.3, 0.7, 0.5), (-0.5, 0.35, 0.6, 0.42)):
        pts = [[math.cos(2 * math.pi * i / 22) * w / 2 * dice.uniform(0.86, 1.08), 0.5 + math.sin(2 * math.pi * i / 22) * 0.44 * dice.uniform(0.88, 1.06)] for i in range(22)]
        damp.append(b(w * 1.1, 1.0, 0.003, x, -0.5, z, "#16181a r0.06 a0.55", shape="prism", points=[[rn(p[0]), rn(p[1])] for p in pts], turn=[-90, 0, 0]))
    PROPS["jazz_cellar_puddle"] = prop(damp, merge=True)


# --- The still

def still():
    px, py = -0.95, 0.62
    C = COPPER
    parts = [s(1.3, 0.1, 1.24, px, 0, 0, "deep_ashlar")]
    pot = [[0, 0], [0.3, 0], [0.42, 0.035], [0.505, 0.11], [0.535, 0.2], [0.545, 0.32], [0.54, 0.44], [0.5, 0.56], [0.42, 0.66], [0.33, 0.73], [0.26, 0.775], [0.245, 0.8]]
    parts += [lathe(pot, px, py, 0, C, sides=40), lathe([[0.245, 0], [0.3, 0], [0.3, 0.03], [0.245, 0.03]], px, py + 0.795, 0, BRASS_PAINT, sides=32)]
    head = [[0.225, 0], [0.24, 0.02], [0.3, 0.09], [0.338, 0.18], [0.34, 0.26], [0.3, 0.36], [0.22, 0.45], [0.15, 0.52], [0.105, 0.6], [0.088, 0.7]]
    parts += [lathe(head, px, py + 0.825, 0, C, sides=36), lathe([[0.086, 0], [0.125, 0], [0.125, 0.022], [0.086, 0.022]], px, 2.135, 0, BRASS_PAINT, sides=20)]
    for y, r in ((py + 0.31, 0.546), (py + 0.45, 0.539)): # Rivets on the seams.
        parts += [lathe([[r - 0.01, 0], [r + 0.004, 0], [r + 0.004, 0.028], [r - 0.01, 0.028]], px, y - 0.014, 0, C, sides=40)]
        for i in range(26):
            a = 2 * math.pi * i / 26
            parts.append(sph(0.019, 0.019, 0.019, px + math.cos(a) * (r + 0.004), y - 0.0095, math.sin(a) * (r + 0.004), COPPER_PAINT, sides=6))
    for i in range(10):
        a = 2 * math.pi * (i + 0.5) / 10
        parts.append(cyl(0.018, 0.045, px + math.cos(a) * 0.274, py + 0.79, math.sin(a) * 0.274, BRASS_PAINT))
    # The swan neck, over and down into the condenser.
    cx = 0.36
    neck = [[px + (cx - px) * t, y, 0] for t, y in ((0, 2.15), (0, 2.27), (0.02, 2.4), (0.09, 2.52), (0.2, 2.585), (0.32, 2.58), (0.45, 2.52), (0.6, 2.41), (0.75, 2.28), (0.88, 2.15), (0.96, 2.03), (1.0, 1.92), (1.0, 1.8))]
    parts += [tube(neck[:7], 0.078, C, sides=16), tube(neck[6:], 0.056, C, sides=16)]
    x, y = neck[6][0], neck[6][1]
    parts += [b(0.028, 0.2, 0.2, x, y - 0.1, 0, BRASS_PAINT, r=0.012, turn=[0, 0, -28])]
    # The condenser: a coil of copper in a glass jacket.
    parts += [s(0.62, 0.05, 0.56, cx, 0.8, 0, OAK), *[s(0.06, 0.8, 0.06, cx + i * 0.26, 0, j * 0.22, OAK) for i in (-1, 1) for j in (-1, 1)], b(0.5, 0.04, 0.04, cx, 0.25, 0.22, OAK), b(0.5, 0.04, 0.04, cx, 0.25, -0.22, OAK)]
    parts += [lathe([[0, 0], [0.25, 0], [0.262, 0.01], [0.262, 0.07], [0.24, 0.085], [0, 0.085]], cx, 0.85, 0, C, sides=32), lathe([[0, 0], [0.24, 0], [0.262, 0.012], [0.262, 0.07], [0.2, 0.11], [0.09, 0.15], [0.07, 0.17], [0, 0.17]], cx, 1.66, 0, C, sides=32)]
    turns, coil = 7, []
    for i in range(turns * 14 + 1):
        a = 2 * math.pi * i / 14
        coil.append([math.cos(a) * 0.165, 0.72 - 0.66 * i / (turns * 14), math.sin(a) * 0.165])
    parts += [tube(coil, 0.019, COPPER_PAINT, cx, 0.92, 0, sides=7)]
    parts += [lathe([[0.236, 0], [0.236, 0.73]], cx, 0.933, 0, "#a9d0d8 r0.03 a0.2", sides=32), hit(0.52, 0.95, 0.5, cx, 0.85, 0)]
    for i in range(4):
        a = math.pi / 4 + math.pi / 2 * i
        parts.append(cyl(0.012, 0.74, cx + math.cos(a) * 0.252, 0.925, math.sin(a) * 0.252, BRASS_PAINT))
    # Cooling water, in at the bottom and out at the top, and the pipe that fills the pot.
    parts += [tube([[cx - 0.05, 1.02, -0.24], [cx - 0.05, 1.02, -0.62], [cx - 0.05, 2.5, -0.62]], 0.017, COPPER_PAINT, sides=8), tube([[cx + 0.08, 1.6, -0.24], [cx + 0.08, 1.6, -0.56], [cx + 0.08, 0.05, -0.56]], 0.017, COPPER_PAINT, sides=8),
              tube([[px - 0.42, 2.5, -0.62], [px - 0.42, py + 0.98, -0.62], [px - 0.42, py + 0.98, 0.24], [px - 0.42, py + 0.98, 0.28]], 0.02, COPPER_PAINT, sides=8), tube([[px - 0.42, py + 0.98, 0.2], [px - 0.42, py + 0.62, 0.2], [px - 0.36, py + 0.6, 0.16]], 0.02, COPPER_PAINT, sides=8),
              tube([[px - 0.5, 2.5, -0.62], [1.7, 2.5, -0.62]], 0.022, COPPER_PAINT, sides=8)]
    # The safe on its table, and the pipe into it from the coil.
    sx = 1.25
    parts += [tube([[cx + 0.165, 0.94, 0], [cx + 0.3, 0.93, 0], [cx + 0.42, 1.0, -0.06], [cx + 0.6, 1.1, -0.1], [sx, 1.115, -0.1], [sx, 1.0, -0.1]], 0.016, COPPER_PAINT, sides=8)]
    parts += [s(1.04, 0.04, 0.5, sx, 0.62, 0, OAK), *[s(0.055, 0.62, 0.055, sx + i * 0.47, 0, j * 0.2, OAK) for i in (-1, 1) for j in (-1, 1)], s(1.0, 0.03, 0.44, sx, 0.09, 0, OAK), hit(0.94, 0.4, 0.4, sx, 0.66, 0)]
    for i in (-1, 1):
        for j in (-1, 1):
            parts.append(b(0.022, 0.4, 0.022, sx + i * 0.459, 0.66, j * 0.189, BRASS_PAINT))
        for y in (0.66, 1.045):
            parts += [b(0.94, 0.022, 0.022, sx, y, i * 0.189, BRASS_PAINT), b(0.022, 0.022, 0.38, sx + i * 0.459, y, 0, BRASS_PAINT)]
    parts += [b(0.9, 0.36, 0.004, sx, 0.682, k * 0.189, "#c8dcd8 r0.03 a0.14") for k in (-1, 1)] + [b(0.92, 0.006, 0.36, sx, 1.062, 0, "#c8dcd8 r0.03 a0.16"), b(0.9, 0.008, 0.36, sx, 0.682, 0, "#8f9599 r0.3 m0.8")]
    parts += [b(0.3, 0.05, 0.03, sx, 1.07, 0.17, BRASS_PAINT, r=0.008), b(0.06, 0.075, 0.03, sx + 0.36, 0.83, 0.205, BRASS_PAINT, r=0.01)]
    for i, (fx, fz) in enumerate(((-0.207, 0.01), (0, 0.135), (0.207, 0.01))): # Three funnels, each to its vessel.
        x = sx + fx
        parts += [lathe([[0.012, 0], [0.012, 0.05], [0.058, 0.11], [0.062, 0.112], [0.062, 0.106]], x, 0.7, fz, BRASS_PAINT, sides=18), lathe([[0.056, 0.106], [0.01, 0.052], [0, 0.05]], x, 0.7, fz, "#8d6c36 r0.4 m0.8", sides=18)]
        vx = [-0.3, 0, 0.31][i]
        parts.append(tube([[x, 0.7, fz], [x, 0.6, fz], [sx + vx, 0.58, 0.04], [sx + vx, 0.5, 0.04]], 0.01, COPPER_PAINT, sides=7))
    parts += [b(0.2, 0.075, 0.008, sx + k * 0.3, 0.545, 0.258, "#1e2224 r0.9") for k in (-1, 0, 1)]
    parts += [lathe([[0, 0], [0.024, 0], [0.024, 0.008], [0.019, 0.016], [0.019, 0.27], [0.024, 0.275]], sx + 0.36, 0.69, -0.13, GLASS, sides=14)]
    # Under the pot: legs, a ring of gas and its pipe.
    for i in range(4):
        a = math.pi / 4 + math.pi / 2 * i
        parts += [tube([[px + math.cos(a) * 0.5, 0.1, math.sin(a) * 0.5], [px + math.cos(a) * 0.46, 0.35, math.sin(a) * 0.46], [px + math.cos(a) * 0.43, py + 0.04, math.sin(a) * 0.43]], 0.024, IRON, sides=8)]
    parts += [lathe([[0.4, 0], [0.47, 0], [0.47, 0.035], [0.4, 0.035]], px, py + 0.0, 0, IRON, sides=32)]
    for r in (0.24, 0.13):
        parts.append(tube([[px + math.cos(2 * math.pi * i / 24) * r, 0.44, math.sin(2 * math.pi * i / 24) * r] for i in range(25)], 0.017, IRON, sides=7))
    parts += [tube([[px, 0.44, -0.24], [px, 0.44, 0.24]], 0.016, IRON), tube([[px + 0.12, 0.44, 0.2], [px + 0.12, 0.32, 0.34], [px + 0.12, 0.32, 0.66]], 0.014, IRON), tube([[px + 0.12, 0.32, 0.6], [px + 0.55, 0.32, 0.62], [px + 0.62, 0.14, 0.6], [px + 0.66, 0.115, -0.5], [px + 0.66, 0.115, -0.7]], 0.014, "#6d2f26 r0.7")]
    # The sight glass.
    gx, gz = px + 0.33, 0.47
    parts += [cyl(0.026, 0.44, gx, py + 0.1, gz, "#c8dcd8 r0.03 a0.3"), *[b(0.04, 0.03, 0.06, gx, py + y, gz - 0.015, BRASS_PAINT, r=0.008) for y in (0.08, 0.535)], *[b(0.003, 0.5, 0.004, gx + k * 0.022, py + 0.08, gz, BRASS_PAINT) for k in (-1, 1)]]
    parts += [hit(1.0, 2.2, 1.0, px, 0.1, 0), hit(1.04, 0.62, 0.42, sx, 0, -0.02)]
    PROPS["jazz_cellar_still"] = prop(parts, script=S + "still", merge=True)
    cab = [s(1.6, 0.06, 0.46, 0, 0, 0, WOOD), s(0.05, 1.95, 0.44, -0.775, 0, 0, WOOD), s(0.05, 1.95, 0.44, 0.775, 0, 0, WOOD), s(1.5, 1.95, 0.02, 0, 0, -0.21, WOOD), b(1.55, 0.03, 0.42, 0, 0.64, 0, WOOD), s(1.62, 0.04, 0.5, 0, 0.875, 0.02, WOOD),
           s(1.55, 0.035, 0.26, 0, 1.55, 0.0, WOOD), b(1.55, 0.03, 0.4, 0, 1.92, 0, WOOD), b(1.7, 0.07, 0.5, 0, 1.95, 0.0, WOOD, r=0.02), b(1.55, 0.035, 0.42, 0, 0.32, 0, WOOD), hit(1.5, 0.3, 0.4, 0, 0.6, 0)]
    cab += [b(0.02, 0.2, 0.42, -0.725 + i * 0.29, 0.66, 0, WOOD) for i in range(6)]
    for i in range(3): # Sacks of grain, and crocks of nothing in particular.
        cab += [b(0.36, 0.26, 0.32, -0.5 + i * 0.42, 0.06, 0.02, "#b49a6a r0.98", r=0.09), b(0.1, 0.07, 0.1, -0.5 + i * 0.42, 0.29, 0.04, "#a68c5c r0.98", r=0.04)]
    for i in range(5):
        x = -0.58 + i * 0.29
        cab.append(lathe([[0, 0], [0.07, 0], [0.085, 0.03], [0.085, 0.15], [0.06, 0.19], [0.065, 0.2], [0, 0.2]], x, 0.355, 0.02, ["#8a5a38 r0.4", "#c9bfa4 r0.35", "#6f6a5c r0.4"][i % 3], sides=18))
    # The balance's stand. Its beam and pans are in the script.
    cab += [b(0.26, 0.022, 0.15, -0.12, 0.915, 0.02, LACQUER, r=0.006), lathe([[0, 0], [0.03, 0], [0.014, 0.03], [0.01, 0.22], [0.014, 0.4], [0.006, 0.46], [0, 0.47]], -0.12, 0.935, 0.0, BRASS_PAINT, sides=16), b(0.09, 0.05, 0.004, -0.12, 1.21, 0.012, IVORY)]
    cab += [cyl(0.05, 0.07, 0.42 + i * 0.12, 0.915, 0.08 - i * 0.05, BRASS_PAINT) for i in range(2)] + [cyl(0.02, 0.025, 0.42 + i * 0.12, 0.985, 0.08 - i * 0.05, BRASS_PAINT) for i in range(2)]
    PROPS["jazz_cellar_botanicals"] = prop(cab, script=S + "botanicals", merge=True)
    table = [s(1.5, 0.05, 0.62, 0, 0.85, 0, OAK), *[s(0.07, 0.85, 0.07, i * 0.68, 0, j * 0.25, OAK) for i in (-1, 1) for j in (-1, 1)], s(1.4, 0.03, 0.5, 0, 0.2, 0, OAK), b(1.4, 0.09, 0.03, 0, 0.76, 0.27, OAK), hit(1.4, 0.5, 0.45, 0, 0.23, 0)]
    for i in range(5): # Clean bottles waiting: square ones, for gin.
        x, z = 0.44 + (i % 3) * 0.105, -0.12 - (i // 3) * 0.105
        table += [b(0.085, 0.18, 0.085, x, 0.9, z, GLASS, r=0.012), lathe([[0.034, 0], [0.028, 0.012], [0.016, 0.026], [0.014, 0.066], [0.017, 0.068], [0.017, 0.078]], x, 1.075, z, GLASS, sides=12)]
    table += [lathe([[0, 0], [0.028, 0], [0.034, 0.03], [0.036, 0.07], [0.033, 0.07], [0.03, 0.03], [0, 0.008]], 0.1, 0.9, 0.2, COPPER_PAINT, sides=18), b(0.16, 0.002, 0.11, -0.2, 0.9, 0.2, "#e6dabd r0.9", turn=[0, 12, 0]),
              *[lathe([[0, 0], [0.09, 0], [0.095, 0.02], [0.09, 0.22], [0.05, 0.3], [0.035, 0.36], [0.04, 0.37]], -0.45 + i * 0.3, 0.23, 0, ["#6b7a62 r0.15 a0.55", "#8a5a38 r0.35", "#b9d3cf r0.08 a0.35"][i], sides=20) for i in range(3)], b(0.34, 0.2, 0.3, 0.48, 0.23, 0, PINE)]
    PROPS["jazz_cellar_cutting"] = prop(table, script=S + "cutting", merge=True)


# --- The label shop

def shop():
    bench = [s(1.8, 0.06, 0.7, 0, 0.8, 0, OAK), *[s(0.09, 0.8, 0.09, i * 0.82, 0, j * 0.28, OAK) for i in (-1, 1) for j in (-1, 1)], s(1.66, 0.03, 0.56, 0, 0.22, 0, OAK), b(1.7, 0.1, 0.03, 0, 0.7, 0.31, OAK), hit(1.6, 0.5, 0.5, 0, 0.25, 0)]
    for i in range(7): # Paper in reams and rolls under the bench.
        bench.append(b(0.3, 0.05, 0.22, -0.55 + (i // 3) * 0.36, 0.25 + (i % 3) * 0.052, dice.uniform(-0.04, 0.04), ["#ece2c8 r0.95", "#d9cba6 r0.95", "#e6dabd r0.95"][i % 3], turn=[0, dice.uniform(-6, 6), 0]))
    bench += [cyl(0.1, 0.5, 0.62, 0.3, 0.0, "#d9cba6 r0.95", turn=[90, 0, 0]), cyl(0.1, 0.5, 0.52, 0.3, 0.02, "#c8bd9e r0.95", turn=[90, 0, 0])]
    bench += [b(0.26, 0.012, 0.2, 0.62, 0.86, 0.12, "#4a3422 r0.8"), b(0.1, 0.03, 0.06, 0.38, 0.86, 0.26, "#7d8286 r0.4 m0.6", turn=[0, 20, 0])]
    for i in range(6):
        bench.append(b(0.12, 0.0015, 0.09, -0.78 + dice.uniform(-0.04, 0.04), 0.86 + i * 0.0016, 0.14 + dice.uniform(-0.03, 0.03), "#ece2c8 r0.95", turn=[0, dice.uniform(-20, 20), 0]))
    PROPS["jazz_cellar_press"] = prop(bench, script=S + "press", merge=True)
    PROPS["jazz_cellar_typecase"] = prop([s(0.03, 1.1, 0.5, -0.53, 0, 0, WOOD), s(0.03, 1.1, 0.5, 0.53, 0, 0, WOOD), s(1.09, 0.03, 0.54, 0, 1.09, 0.01, WOOD), s(1.03, 1.05, 0.02, 0, 0, -0.24, WOOD), s(1.03, 0.2, 0.46, 0, 0, 0, WOOD), hit(1.0, 0.85, 0.46, 0, 0.2, -0.01),
                                          *[b(1.03, 0.012, 0.48, 0, 0.235 + i * 0.17, 0, WOOD) for i in range(6)], b(0.5, 0.12, 0.3, -0.2, 1.12, 0, PINE, r=0.01), b(0.44, 0.02, 0.24, -0.2, 1.235, 0, "#85878c r0.4 m0.7"), lathe([[0, 0], [0.05, 0], [0.06, 0.08], [0.04, 0.11], [0.03, 0.11]], 0.3, 1.12, 0.05, "#3a3c40 r0.35 m0.5", sides=16)], script=S + "typecase", merge=True)
    age = [s(1.6, 0.05, 0.62, 0, 0.84, 0, OAK), *[s(0.08, 0.84, 0.08, i * 0.72, 0, j * 0.24, OAK) for i in (-1, 1) for j in (-1, 1)], b(1.5, 0.1, 0.03, 0, 0.74, 0.27, OAK), b(1.4, 0.05, 0.04, 0, 0.2, -0.2, OAK)]
    pot = [[0, 0], [0.05, 0], [0.085, 0.04], [0.09, 0.09], [0.065, 0.14], [0.035, 0.155], [0.035, 0.165], [0.012, 0.175], [0.014, 0.19], [0, 0.198]]
    age += [lathe(pot, 0.48, 0.89, -0.08, "#4a2c1a r0.18", sides=24), tube([[0.56, 0.94, -0.08], [0.6, 0.97, -0.08], [0.625, 1.04, -0.08]], 0.013, "#4a2c1a r0.18"), tube([[0.4, 1.02, -0.08], [0.355, 1.0, -0.08], [0.36, 0.95, -0.08], [0.4, 0.93, -0.08]], 0.008, "#4a2c1a r0.18")]
    for i in range(5):
        age += [cyl(0.045, 0.05, -0.68 + i * 0.075, 0.89, -0.2, ["#18203f r0.1", "#5a1420 r0.1", "#23523a r0.1", "#2a1c18 r0.1", "#96802c r0.1"][i]), cyl(0.026, 0.02, -0.68 + i * 0.075, 0.94, -0.2, "#1c1a1a r0.4")]
    age += [cyl(0.07, 0.1, -0.62, 0.89, 0.12, "#8a5a38 r0.5"), *[tube([[0, 0, 0], [dice.uniform(-0.03, 0.03), 0.2, dice.uniform(-0.03, 0.03)]], 0.0035, ["#a87a3c r0.6", "#1c1a1a r0.5", "#8a2f24 r0.5"][i % 3], -0.62 + dice.uniform(-0.015, 0.015), 0.94, 0.12, sides=5) for i in range(5)]]
    age += [tube([[0.7, 0.89, -0.2], [0.7, 1.2, -0.2], [0.62, 1.42, -0.1], [0.36, 1.45, 0.0]], 0.009, BRASS_PAINT), lathe([[0.1, 0], [0.104, 0.004], [0.06, 0.09], [0.03, 0.12], [0.02, 0.14], [0, 0.14]], 0.3, 1.31, 0.02, "#23523a r0.3", sides=22), sph(0.05, 0.06, 0.05, 0.3, 1.335, 0.02, "#ffd9a0 g3", sides=12), lathe([[0, 0], [0.07, 0], [0.066, 0.02], [0.015, 0.03]], 0.7, 0.89, -0.2, "#23523a r0.3", sides=18)]
    age += [b(0.4, 0.3, 0.35, -0.4, 0.0, -0.05, PINE), b(0.36, 0.02, 0.31, -0.4, 0.3, -0.05, "#ece2c8 r0.95")]
    PROPS["jazz_cellar_aging"] = prop(age, script=S + "aging", merge=True)
    PROPS["jazz_cellar_board"] = prop([b(0.98, 0.62, 0.012, 0, -0.31, -0.004, "#a87c4c r0.98"), *[b(1.02, 0.03, 0.024, 0, y, 0, WOOD) for y in (-0.33, 0.3)], *[b(0.03, 0.66, 0.024, x, -0.33, 0, WOOD) for x in (-0.5, 0.5)]], script=S + "board", merge=True)
    PROPS["jazz_cellar_stool"] = prop([lathe([[0, 0], [0.17, 0], [0.175, 0.012], [0.17, 0.035], [0, 0.03]], 0, 0.6, 0, OAK, sides=22), *[tube([[math.cos(a) * 0.1, 0.6, math.sin(a) * 0.1], [math.cos(a) * 0.19, 0, math.sin(a) * 0.19]], 0.016, OAK) for a in (0.78, 2.36, 3.93, 5.5)],
                                       tube([[math.cos(math.pi * i / 8) * 0.155, 0.22, math.sin(math.pi * i / 8) * 0.155] for i in range(17)], 0.009, LEAD, sides=6), hit(0.34, 0.62, 0.34, 0, 0, 0)], seats=[{"at": [0, 0.635, 0], "size": [0.4, 0.75, 0.4]}])


# --- The hall

def hall():
    rails = [s(4.9, 0.1, 0.1, 0, 0.0, k * 0.27, OAK) for k in (-1, 1)] + [b(4.9, 0.03, 0.07, 0, 0.1, k * 0.27, IRON) for k in (-1, 1)] + [b(0.1, 0.09, 0.74, -2.2 + i * 1.1, 0.0, 0, "#4a3422 r0.9") for i in range(5)]
    for k in (-1, 1): # Stops, with old sacking on them.
        rails += [s(0.1, 0.5, 0.1, k * 2.44, 0, j * 0.27, OAK) for j in (-1, 1)] + [s(0.1, 0.12, 0.7, k * 2.44, 0.36, 0, OAK), b(0.06, 0.16, 0.5, k * 2.385, 0.34, 0, "#b49a6a r0.98", r=0.025)]
    PROPS["jazz_cellar_barrels"] = prop(rails, script=S + "barrels", merge=True)
    chute = [s(0.1, 2.3, 0.72, -0.4, 0, 0.0, BRICK), s(0.1, 2.3, 0.72, 0.4, 0, 0.0, BRICK), s(0.9, 0.5, 0.72, 0, 1.68, 0, BRICK), s(0.9, 0.12, 0.8, 0, 2.18, 0, "deep_ashlar"), b(0.72, 1.7, 0.05, 0, 0, -0.33, "#1a1716 r1"),
             b(0.7, 0.02, 1.0, 0, 0.72, -0.02, "#5c5a56 r0.45 m0.7", turn=[52, 0, 0]), b(0.7, 0.6, 0.02, 0, 0.0, 0.2, "#3a3836 r0.7 m0.4"), s(0.7, 0.34, 0.6, 0, 0, -0.04, "deep_ashlar"), hit(0.7, 1.3, 0.3, 0, 0.34, -0.15),
             b(0.8, 0.06, 0.05, 0, 1.64, 0.36, IRON)]
    PROPS["jazz_cellar_chute"] = prop(chute, script=S + "chute", merge=True)
    # The tub: iron, on claw feet, with its taps.
    PROPS["jazz_cellar_tub"] = prop([*tub_shell(), *[lathe([[0, 0], [0.035, 0], [0.045, 0.03], [0.025, 0.08], [0.045, 0.16], [0.06, 0.2], [0, 0.21]], i * 0.48, 0, j * 0.19, IRON, sides=12) for i in (-1, 1) for j in (-1, 1)],
                                     tube([[-0.86, 0, 0.0], [-0.86, 0.78, 0.0], [-0.8, 0.86, 0.0], [-0.7, 0.86, 0.0], [-0.68, 0.8, 0.0]], 0.018, BRASS_PAINT), b(0.05, 0.05, 0.24, -0.86, 0.7, 0, BRASS_PAINT, r=0.015), *[lathe([[0, 0], [0.01, 0], [0.028, 0.03], [0.02, 0.045], [0, 0.045]], -0.86, 0.75, k * 0.1, "#efe9da r0.2", sides=12) for k in (-1, 1)],
                                     hit(1.5, 0.6, 0.66, 0, 0, 0)], script=S + "tub", merge=True)
    PROPS["jazz_cellar_crate"] = prop([], script=S + "crate")
    stack = []
    for i, (x, y, z, t) in enumerate(((-0.4, 0, 0, 2), (0.42, 0, 0.03, -3), (-0.02, 0.43, 0, 4), (-0.38, 0.86, 0.02, -2))):
        stack += [s(0.76, 0.42, 0.5, x, y, z, [PINE, PINE2][i % 2], turn=[0, t, 0])]
        for k in range(3):
            stack.append(b(0.78, 0.012, 0.52, x, y + 0.11 + k * 0.13, z, "#6d5434 r0.95", turn=[0, t, 0]))
        stack += [b(0.06, 0.42, 0.53, x + math.cos(math.radians(t)) * k * 0.33, y, z - math.sin(math.radians(t)) * k * 0.33, PINE, turn=[0, t, 0]) for k in (-1, 1)]
    PROPS["jazz_cellar_stack"] = prop(stack, merge=True)
    PROPS["jazz_cellar_barrel"] = prop([hit(0.62, 0.87, 0.62, 0, 0, 0)], models=[model("wine_barrel_01")])
    # The furnace, with a cast-iron front, its flue and the coal beside it.
    F, F2 = "#2c2b2c r0.55 m0.5", "#38363a r0.5 m0.55"
    fur = [s(1.24, 0.12, 0.96, 0, 0, 0, "deep_ashlar"), lathe([[0, 0], [0.5, 0], [0.52, 0.04], [0.52, 0.14], [0.47, 0.18], [0.47, 0.62], [0.5, 0.64], [0.5, 0.72], [0.46, 0.75], [0.46, 1.1], [0.49, 1.12], [0.49, 1.2], [0.4, 1.32], [0.24, 1.42], [0.16, 1.45], [0.16, 1.5], [0, 1.5]], 0, 0.12, -0.05, F, sides=32),
           tube([[0, 1.6, -0.05], [0, 2.2, -0.05], [0, 2.45, -0.2], [0, 2.8, -0.4]], 0.13, "#55534f r0.6 m0.4", sides=14), *[lathe([[0.13, 0], [0.145, 0], [0.145, 0.03], [0.13, 0.03]], 0, y, -0.05, F2, sides=18) for y in (1.66, 2.1)],
           s(0.7, 0.6, 0.16, 0, 0.5, 0.36, F, r=0.02), b(0.6, 0.06, 0.05, 0, 0.98, 0.45, F2, r=0.012), b(0.6, 0.06, 0.05, 0, 0.53, 0.45, F2, r=0.012), b(0.06, 0.42, 0.05, 0.29, 0.57, 0.45, F2, r=0.012), b(0.06, 0.42, 0.05, -0.29, 0.57, 0.45, F2, r=0.012), b(0.5, 0.36, 0.012, 0, 0.6, 0.436, "#120c0a r1"),
           b(0.44, 0.18, 0.05, 0, 0.24, 0.44, F2, r=0.012), cyl(0.024, 0.2, 0, 0.31, 0.48, STEEL, turn=[0, 0, 90]), tube([[0, 1.55, 0.44], [0, 1.55, 0.3], [0, 1.4, 0.2]], 0.014, BRASS_PAINT), hit(1.0, 1.7, 0.9, 0, 0.1, -0.03)]
    for i in range(8):
        a = 2 * math.pi * i / 8 + 0.2
        fur.append(b(0.03, 0.34, 0.03, math.sin(a) * 0.475, 0.34, -0.05 + math.cos(a) * 0.475, F2, turn=[0, math.degrees(a), 0]))
    fur += [tube([[0.4, 1.35, -0.1], [0.62, 1.5, -0.2], [0.62, 2.7, -0.38]], 0.045, "#cfc7b2 r0.95", sides=10), tube([[-0.4, 1.35, -0.1], [-0.62, 1.5, -0.2], [-0.62, 2.7, -0.38]], 0.045, "#cfc7b2 r0.95", sides=10)]
    bx = -1.42
    fur += [s(0.04, 0.62, 0.86, bx - 0.45, 0, 0, OAK), s(0.04, 0.62, 0.86, bx + 0.45, 0, 0, OAK), s(0.9, 0.62, 0.04, bx, 0, -0.42, OAK), s(0.9, 0.34, 0.04, bx, 0, 0.42, OAK), hit(0.86, 0.4, 0.8, bx, 0, 0)]
    for i in range(130): # Coal, higher at the back.
        x, z = dice.uniform(-0.4, 0.4), dice.uniform(-0.37, 0.37)
        q = dice.uniform(0.06, 0.12)
        fur.append(sph(q, q * 0.8, q, bx + x, 0.36 - z * 0.3 + dice.uniform(-0.03, 0.02) - abs(x) * 0.1, z, ["#17161a r0.35", "#1f1d22 r0.5"][i % 2], sides=6))
    fur.append(b(0.84, 0.3, 0.8, bx, 0.03, 0, "#121114 r0.9"))
    PROPS["jazz_cellar_furnace"] = prop(fur, script=S + "furnace", merge=True)
    PROPS["jazz_cellar_saucer"] = prop([], script=S + "saucer")
    box = [s(0.84, 0.72, 0.06, 0, 1.08, 0.0, "#3a3c3a r0.6 m0.3"), b(0.78, 0.66, 0.02, 0, 1.11, 0.03, "#e6dfca r0.7"), *[b(0.12, 0.045, 0.004, -0.27 + i * 0.18, 1.228, 0.041, "#e6dabd r0.9") for i in range(4)]]
    for i in range(4):
        x = -0.27 + i * 0.18
        box += [b(0.09, 0.3, 0.02, x, 1.31, 0.04, "#1c1a1a r0.35", r=0.006), *[b(0.018, 0.03, 0.03, x + k * 0.022, y, 0.06, COPPER_PAINT) for k in (-1, 1) for y in (1.345, 1.475)], *[cyl(0.04, 0.03, x + k * 0.022, 1.62, 0.05, ["#e8e2d2 r0.2", "#b8432c r0.3"][(i + (k > 0)) % 3 == 0], turn=[90, 0, 0]) for k in (-1, 1)]]
    box += [tube([[x, 1.8, 0], [x, 2.9, 0]], 0.014, STEEL) for x in (-0.25, 0, 0.25)] + [b(0.03, 0.72, 0.4, -0.43, 1.08, 0.2, "#3a3c3a r0.6 m0.3")]
    PROPS["jazz_cellar_fuses"] = prop(box, script=S + "fuses", merge=True)
    PROPS["jazz_cellar_bulb"] = prop([], script=S + "bulb")
    PROPS["jazz_cellar_table"] = prop([s(0.8, 0.04, 0.56, 0, 0.72, 0, OAK), *[s(0.06, 0.72, 0.06, i * 0.35, 0, j * 0.23, OAK) for i in (-1, 1) for j in (-1, 1)], b(0.7, 0.08, 0.03, 0, 0.64, 0.24, OAK), b(0.7, 0.08, 0.03, 0, 0.64, -0.24, OAK), lathe([[0, 0], [0.035, 0], [0.038, 0.09], [0.035, 0.09], [0.033, 0.01], [0, 0.01]], 0.3, 0.76, 0.12, "#5f7f8a r0.3", sides=16), tube([[0.335, 0.83, 0.12], [0.365, 0.82, 0.12], [0.36, 0.78, 0.12], [0.334, 0.775, 0.12]], 0.005, "#5f7f8a r0.3")])
    case = [[-0.15, 0], [0.15, 0], [0.15, 0.2]] + [[math.cos(math.pi * i / 14) * 0.15, 0.2 + math.sin(math.pi * i / 14) * 0.16] for i in range(1, 14)] + [[-0.15, 0.2]]
    small = [[p[0] * 0.86, p[1] * 0.92 + 0.012] for p in case]
    PROPS["jazz_cellar_radio"] = prop([prism(case, 0.18, 0, 0, 0, WOOD, solid=True), prism(small, 0.006, 0, 0, 0.091, "#a88a5c r0.95"), b(0.34, 0.025, 0.21, 0, 0, 0, LACQUER, r=0.006), *[b(0.012, 0.3 - abs(k) * 0.02, 0.012, k * 0.05, 0.03, 0.094, WOOD) for k in (-2, -1, 1, 2)], b(0.17, 0.075, 0.008, 0, 0.196, 0.0925, BRASS_PAINT, r=0.004)], script=S + "radio", merge=True)
    PROPS["jazz_cellar_chair"] = prop([lathe([[0, 0], [0.19, 0], [0.2, 0.012], [0.195, 0.03], [0, 0.022]], 0, 0.43, 0, WOOD, sides=24), *[tube([[i * 0.13, 0.43, j * 0.13], [i * 0.18, 0, j * 0.18]], 0.015, WOOD) for i in (-1, 1) for j in (-1, 1)],
                                       tube([[math.cos(math.pi * 2 * i / 16) * 0.155, 0.24, math.sin(math.pi * 2 * i / 16) * 0.155] for i in range(17)], 0.008, WOOD, sides=6), tube([[-0.17, 0.44, -0.12], [-0.185, 0.72, -0.19], [-0.14, 0.88, -0.225], [0, 0.93, -0.235], [0.14, 0.88, -0.225], [0.185, 0.72, -0.19], [0.17, 0.44, -0.12]], 0.014, WOOD), tube([[-0.09, 0.45, -0.16], [-0.1, 0.68, -0.2], [0, 0.78, -0.22], [0.1, 0.68, -0.2], [0.09, 0.45, -0.16]], 0.01, WOOD),
                                       hit(0.38, 0.46, 0.38, 0, 0, 0), hit(0.36, 0.5, 0.05, 0, 0.45, -0.2)], seats=[{"at": [0, 0.46, 0.02], "size": [0.42, 0.95, 0.42]}])
    PROPS["jazz_cellar_skewer"] = prop([b(1.16, 0.09, 0.03, 0, 1.63, 0.015, OAK), *[b(0.016, 0.016, 0.09, x, 1.655, 0.055, LEAD) for x in (-0.42, -0.15, 0.12)], b(0.012, 0.012, 0.09, 0.42, 1.5, 0.05, LEAD), b(0.06, 0.13, 0.016, 0.42, 1.5, 0.008, OAK)], script=S + "skewer", merge=True)
    PROPS["jazz_cellar_vault_door"] = prop([], script=S + "vault_door")
    PROPS["jazz_cellar_iron_door"] = prop([], script=S + "iron_door")
    PROPS["jazz_cellar_iron_frame"] = prop([s(0.05, 2.14, 0.3, -0.53, 0, 0, IRON), s(0.05, 2.14, 0.3, 0.53, 0, 0, IRON), b(1.11, 0.05, 0.3, 0, 2.1, 0, IRON), b(1.0, 0.012, 0.3, 0, 0, 0, IRON)], merge=True)


def tub_shell():
    """An oval tub, made of rounded bars laid in rings: outside, inside and the rolled rim."""
    def ring(a, c, y, n=30):
        return [[math.cos(2 * math.pi * i / n) * a, y, math.sin(2 * math.pi * i / n) * c] for i in range(n + 1)]
    rows = [(0.52, 0.22, 0.2), (0.6, 0.26, 0.24), (0.655, 0.29, 0.3), (0.69, 0.305, 0.37), (0.712, 0.315, 0.44), (0.732, 0.325, 0.51), (0.75, 0.334, 0.58)]
    parts = [tube(ring(a, c, y), 0.046, IVORY, sides=8) for a, c, y in rows]
    parts += [tube(ring(0.775, 0.35, 0.62), 0.028, "#efe9da r0.25", sides=8), b(1.0, 0.06, 0.4, 0, 0.17, 0, IVORY, r=0.025)]
    return parts


# --- The vault

def vault():
    def rack(seed, spots):
        r = random.Random(seed)
        parts = [s(0.05, 2.1, 0.4, x, 0, 0, OAK) for x in (-0.83, 0, 0.83)] + [b(1.7, 0.05, 0.42, 0, 2.08, 0, OAK), b(1.66, 0.012, 0.012, 0, 0.09, -0.19, OAK)]
        rows, cols = 13, 16
        for j in range(rows + 1):
            y = 0.12 + j * 0.148
            parts += [b(1.66, 0.016, 0.03, 0, y - 0.016, z, OAK) for z in (0.17, -0.12)]
        taken = {(round((y - 0.16) / 0.148), round((x + 0.7875) / 0.105)) for _, x, y in spots}
        for j in range(rows):
            for i in range(cols):
                if r.random() < 0.13 or any(abs(j - a) < 1 and abs(i - c) < 1 for a, c in taken) or i in ():
                    continue
                x, y = -0.7875 + i * 0.105, 0.16 + j * 0.148
                if abs(x) < 0.05:
                    continue
                glass = r.choice(["#1c2a22 r0.35", "#242018 r0.4", "#2a3028 r0.45", "#1a1e20 r0.35"])
                seal = r.choice(["#6a241c r0.6", "#8a7438 r0.6", "#23243a r0.6", "#4a4844 r0.8", "#5e2a22 r0.7"])
                z = r.uniform(-0.01, 0.015)
                parts += [lathe([[0.036, 0], [0.037, 0.12], [0.015, 0.17], [0.0145, 0.2]], x, y - 0.1, z + 0.045, glass, sides=9, turn=[90, 0, 0]), lathe([[0.0155, 0], [0.0165, 0.045], [0, 0.046]], x, y - 0.023, z + 0.16, seal, sides=9, turn=[90, 0, 0])]
        return parts + [hit(1.7, 2.1, 0.34, 0, 0, -0.02)]
    for k, q in RACKS.items():
        PROPS[f"jazz_cellar_rack_{k}"] = prop(rack(ord(k), q), script=S + "rack", merge=True)
    PROPS["jazz_cellar_bins"] = prop([s(2.32, 0.24, 0.42, 0, 0, 0, "deep_ashlar"), *[s(0.03, 1.1, 0.4, -1.12 + i * 0.56, 0.24, 0, WOOD) for i in range(5)], *[b(2.27, 0.03, 0.4, 0, y, 0, WOOD) for y in (0.25, 0.79, 1.32)], s(2.27, 1.1, 0.02, 0, 0.24, -0.19, WOOD), b(2.36, 0.05, 0.44, 0, 1.35, 0, WOOD, r=0.015)], script=S + "bins", merge=True)
    PROPS["jazz_cellar_tasting"] = prop([lathe([[0, 0], [0.46, 0], [0.47, 0.01], [0.47, 0.03], [0.46, 0.035], [0, 0.035]], 0, 0.715, 0, OAK, sides=36), lathe([[0, 0], [0.24, 0], [0.23, 0.04], [0.08, 0.08], [0.055, 0.2], [0.07, 0.45], [0.055, 0.6], [0.12, 0.7], [0, 0.71]], 0, 0, 0, OAK, sides=20), hit(0.8, 0.75, 0.8, 0, 0, 0),
                                         tube([[-0.05, 0.755, 0.24], [0.05, 0.755, 0.26]], 0.007, OAK), tube([[0, 0.757, 0.25]] + [[math.cos(i * 1.2) * 0.005 + 0.004, 0.757 + math.sin(i * 1.2) * 0.005, 0.255 + i * 0.0035] for i in range(16)], 0.0015, STEEL, sides=5), *[cyl(0.02, 0.022, -0.12 + i * 0.05, 0.75, 0.3 - i * 0.02, "#a8855c r0.9") for i in range(2)]], script=S + "tasting", merge=True)
    body = [[0, 0], [0.33, 0], [0.33, 0.02], [0.36, 0.02], [0.385, 0.14], [0.4, 0.3], [0.405, 0.45], [0.4, 0.6], [0.385, 0.76], [0.36, 0.88], [0.33, 0.88], [0.33, 0.86], [0, 0.86]]
    cask = [b(0.81, 0.88, 0.81, 0, 0.45, 0.0, "#6b4a2e r0.7", shape="lathe", points=body, sides=32, turn=[90, 0, 0])]
    cask += [b(d, 0.05, d, 0, 0.865, z, IRON, shape="lathe", points=[[d / 2 - 0.012, 0], [d / 2, 0], [d / 2, 0.05], [d / 2 - 0.012, 0.05]], sides=32, turn=[90, 0, 0]) for d, z in ((0.745, -0.38), (0.795, -0.2), (0.795, 0.2), (0.745, 0.38))]
    cask += [s(0.7, 0.42, 0.09, 0, 0.0, z, OAK) for z in (-0.28, 0.28)] + [b(0.09, 0.2, 0.09, i * 0.3, 0.4, z, OAK, turn=[0, 0, -i * 20]) for i in (-1, 1) for z in (-0.28, 0.28)] + [hit(0.76, 1.25, 0.84, 0, 0, 0)]
    cask += [tube([[0, 0.62, 0.4], [0, 0.62, 0.55], [0, 0.6, 0.57], [0, 0.565, 0.57]], 0.015, BRASS_PAINT), s(0.3, 0.32, 0.22, 0, 0, 0.54, OAK), b(0.32, 0.02, 0.24, 0, 0.32, 0.54, OAK), *[b(0.006, 0.6, 0.004, x, 0.6, 0.4315, "#3e2a1a r0.9") for x in (-0.2, -0.07, 0.07, 0.2)], b(0.3, 0.09, 0.006, 0, 1.02, 0.4335, "#d8c89a r0.9")]
    PROPS["jazz_cellar_cask"] = prop(cask, script=S + "cask", merge=True)
    PROPS["jazz_cellar_niche"] = prop([s(0.62, 0.035, 0.24, 0, 1.1, 0.12, OAK), *[prism([[0, 0], [0.18, 0.18], [0, 0.18]], 0.03, x, 0.92, 0.1, OAK, turn=[0, -90, 0]) for x in (-0.22, 0.22)], *[b(0.03, 0.03, 0.18, x, 1.135, 0.12, OAK) for x in (-0.13, 0.09)],
                                       lathe([[0, 0], [0.034, 0], [0.0375, 0.006], [0.0375, 0.175], [0.03, 0.205], [0.0155, 0.228], [0.0138, 0.285], [0.0165, 0.287], [0.0155, 0.297], [0, 0.298]], -0.03, 1.049, 0.12, "#4a463c r0.95", sides=18, turn=[0, 0, -90]), b(0.09, 0.003, 0.05, -0.05, 1.234, 0.12, "#8a8474 r0.95")], merge=True)


building()
still()
shop()
hall()
vault()


def bulb(id, x, z, circuit, shines=False, energy=0.45, reach=6, **k):
    return P(f"cellar_bulb_{id}", "jazz_cellar_bulb", x, z, 0, circuit=circuit, **({"shines": True} if shines else {}), **k), glow(f"cellar_glow_{id}", x, z, 2.2, energy, reach, BULB)


def place():
    walls = [{**wall("cellar_vault_south", [-8, -10.5], [-2.2, -10.5], WHITE, [gap("cellar_vault_way", 3.4, 1.3, 2.05)], thickness=0.26), "height": LOW}, {**wall("cellar_vault_east", [-2.2, -15], [-2.2, -10.5], BRICK, thickness=0.26), "height": LOW},
             {**wall("cellar_shop_west", [3.6, -15], [3.6, -10.5], BRICK, [gap("cellar_shop_way", 3.1, 1.3, 2.3)], thickness=0.26), "height": LOW}]
    bulbs = [bulb("still", 0.3, -12.1, "still", True), bulb("shop", 5.7, -13.0, "still", energy=0.9), bulb("booth", -5.0, -8.0, "barrels", energy=0.7), bulb("hall", 0.9, -7.9, "barrels", True), bulb("furnace", 6.0, -7.9, "barrels", energy=0.7), bulb("vault", -5.0, -12.2, "wine", True, reach=5)]
    props = [q[0] for q in bulbs]
    lights = [q[1] for q in bulbs] + [glow("cellar_glow_fire", 6.3, -6.6, 0.8, 0.35, 3, "#ff8a45"), glow("cellar_glow_lamp", 7.45, -12.9, 1.3, 0.35, 2.5, BULB), glow("cellar_glow_candle", -5.0, -13.1, 1.1, 0.2, 2.5, LAMP)]
    props += [
        P("cellar_vaults", "jazz_cellar_vaults", 0, -10), P("cellar_arches", "jazz_cellar_arches", 0, -10.5), P("cellar_arch_shop", "jazz_cellar_arch_shop", 5.79, -11.05), P("cellar_arch_west", "jazz_cellar_arch_hall", -2.2, -7.7, 90), P("cellar_arch_east", "jazz_cellar_arch_hall", 3.6, -7.7, 90),
        P("cellar_pipes", "jazz_cellar_pipes", 0, -5.2, 180), P("cellar_drain", "jazz_cellar_drain", 0.6, -9.3), P("cellar_puddle", "jazz_cellar_puddle", 0.9, -9.0), P("cellar_puddle_vault", "jazz_cellar_puddle", -1.0, -6.75, 200, scale=0.7),
        P("cellar_still", "jazz_cellar_still", 0.25, -14.0), P("cellar_botanicals", "jazz_cellar_botanicals", -1.82, -12.2, 90), P("cellar_cutting", "jazz_cellar_cutting", 3.12, -13.75, -90), paper("cellar_method", 2.45, -14.84, 0, 1.62, "jazz_cellar/method", standing=True, fixed=True),
        P("cellar_press", "jazz_cellar_press", 5.2, -14.45), P("cellar_typecase", "jazz_cellar_typecase", 6.95, -14.55), P("cellar_aging", "jazz_cellar_aging", 7.5, -12.75, -90), P("cellar_board", "jazz_cellar_board", 7.835, -12.9, -90, 1.85), P("cellar_stool", "jazz_cellar_stool", 6.85, -12.75, 90),
        paper("cellar_prices", 7.84, -12.0, -90, 1.55, "jazz_cellar/forger", standing=True), P("cellar_shop_stack", "jazz_cellar_stack", 4.25, -11.75, 90, scale=0.85),
        P("cellar_vault_door", "jazz_cellar_vault_door", -4.6, -10.5, width=1.3, height=2.05), P("cellar_skewer", "jazz_cellar_skewer", -6.95, -10.365), paper("cellar_wall_note", -2.62, -10.36, 0, 1.55, "jazz_cellar/wall", standing=True),
        P("cellar_iron_door", "jazz_cellar_iron_door", 8, -10, 90, width=1.0, height=2.1), P("cellar_iron_frame", "jazz_cellar_iron_frame", 8, -10, 90),
        P("cellar_chute", "jazz_cellar_chute", -7.35, -5.48, 180), paper("cellar_raid_note", -6.72, -5.11, 180, 1.6, "jazz_cellar/chute", standing=True), P("cellar_broom", "hotel_barber_broom", -6.45, -5.22, 180),
        P("cellar_tub", "jazz_cellar_tub", -4.75, -5.62, 180), paper("cellar_tub_sign", -4.75, -5.11, 180, 1.45, "jazz_cellar/tub", standing=True, fixed=True), P("cellar_crate", "jazz_cellar_crate", -3.1, -5.55, 180), P("cellar_barrels", "jazz_cellar_barrels", 0.7, -5.68, 180),
        P("cellar_barrel_pier", "jazz_cellar_barrel", 1.9, -9.85, 40), P("cellar_barrel_end", "jazz_cellar_barrel", 3.62, -9.8, 10), P("cellar_barrel_wall", "jazz_cellar_barrel", -2.15, -9.95, 70),
        P("cellar_furnace", "jazz_cellar_furnace", 6.35, -5.72, 180), P("cellar_saucer", "jazz_cellar_saucer", 7.35, -6.5, 180), paper("cellar_furnace_note", 5.55, -5.11, 180, 1.7, "jazz_cellar/furnace", standing=True),
        P("cellar_fuses", "jazz_cellar_fuses", 7.86, -7.35, -90), P("cellar_table", "jazz_cellar_table", 7.52, -8.5, -90), P("cellar_radio", "jazz_cellar_radio", 7.62, -8.68, -90, 0.76), paper("cellar_ledger", 7.42, -8.33, -90, 0.763, "jazz_cellar/ledger"), P("cellar_chair", "jazz_cellar_chair", 6.85, -8.5, 90),
        P("cellar_rack_a", "jazz_cellar_rack_a", -6.95, -14.62, wines=RACKS["a"]), P("cellar_rack_b", "jazz_cellar_rack_b", -5.1, -14.62, wines=RACKS["b"]), P("cellar_rack_c", "jazz_cellar_rack_c", -3.25, -14.62, wines=RACKS["c"]),
        P("cellar_bins", "jazz_cellar_bins", -7.62, -12.75, 90), P("cellar_tasting", "jazz_cellar_tasting", -5.0, -13.1), P("cellar_candle", "hotel_candle", -5.0, -13.1, 0, 0.75, lit=True, tall=True), P("cellar_chair_west", "jazz_cellar_chair", -5.75, -13.1, 90), P("cellar_chair_east", "jazz_cellar_chair", -4.25, -13.1, -90),
        P("cellar_cask", "jazz_cellar_cask", -2.8, -12.75, -90), P("cellar_niche", "jazz_cellar_niche", -2.33, -11.35, -90), paper("cellar_tag", -2.44, -11.52, -90, 1.139, "jazz_cellar/laid_down"),
    ]
    return {"walls": walls, "props": props, "lights": lights}


VIEWS = [
    {"name": "booth", "at": [-7.2, 1.67, -7.2], "yaw": -78, "pitch": -4},
    {"name": "still", "at": [0.3, 1.67, -11.2], "yaw": 0, "pitch": -4},
    {"name": "shop", "at": [5.4, 1.67, -11.6], "yaw": -12, "pitch": -10},
    {"name": "wall", "at": [-4.9, 1.67, -7.9], "yaw": 0, "pitch": -4},
    {"name": "vault", "at": [-3.4, 1.67, -10.95], "yaw": 38, "pitch": -8},
    {"name": "iron", "at": [7.0, 1.67, -9.6], "yaw": 118, "pitch": -5},
    {"name": "furnace", "at": [4.7, 1.67, -8.6], "yaw": -145, "pitch": -12},
    {"name": "south", "at": [-3.2, 1.67, -8.6], "yaw": 160, "pitch": -12},
    {"name": "run", "at": [1.5, 1.67, -12.9], "yaw": 0, "pitch": -10, "station": "Generated/Props/CellarStill/Station", "use": True},
    {"name": "cut", "at": [2.3, 1.67, -13.7], "yaw": -90, "pitch": -10, "station": "Generated/Props/CellarCutting/Station", "use": True},
    {"name": "label", "at": [5.0, 1.67, -13.4], "yaw": 0, "pitch": -10, "station": "Generated/Props/CellarPress/Station", "use": True},
]
