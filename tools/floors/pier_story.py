"""Cloud Pier's past and its decay: the booth and turnstiles, the back rooms, the penny
machines, posters and litter. The still parts are here; what moves is in game/props/pier/story_*.gd.
"""
import random

from pier_kit import *

BRASS, STEEL, PAPER = GOLD, "#6d6f6c r0.5 m0.7", "#cdbd96 r0.95"
OAK = "#5f4429 r0.8"
SLATE = "#26505a r0.8"


def turned(k, r, y, w, h, d, mat, **more):
    """A box on side k of the booth, r from its middle."""
    a = math.radians(45 * k)
    return b(w, h, d, math.sin(a) * r, y, math.cos(a) * r, mat, turn=[0, 45 * k, 0], **more)


# --- The ticket booth

def booth_parts():
    eight = lambda y, pts, mat: lathe(pts, 0, y, 0, mat, sides=8, turn=[0, 22.5, 0])
    parts = [
        eight(0, [(1.0, 0), (1.0, 0.09), (0.94, 0.11), (0.94, 0.12)], CORAL),
        eight(0.11, [(0.92, 0), (0.92, 0.83)], WALL["coral"]),
        eight(0.94, [(0.9, 0), (1.05, 0.01), (1.06, 0.045), (0.7, 0.05)], WOOD),
        eight(2.2, [(0.86, 0), (0.95, 0.02), (0.95, 0.1), (1.16, 0.13), (1.16, 0.17), (0.9, 0.18)], CREAM),
        eight(2.37, [(1.2, 0), (0.82, 0.24), (0.5, 0.52), (0.25, 0.84), (0.09, 0.96)], CANVAS["red"]),
        lathe([[0.1, 0], [0.12, 0.03], [0.04, 0.07], [0.085, 0.14], [0.03, 0.22], [0.0, 0.3]], 0, 3.32, 0, GOLD, sides=12),
        lathe([[0.88, 0], [0.88, 0.02], [0, 0.02]], 0, 2.18, 0, DARK, sides=8, turn=[0, 22.5, 0]),
    ]
    for k in range(8):
        a = math.radians(45 * k + 22.5)
        x, z = math.sin(a) * 0.9, math.cos(a) * 0.9
        parts.append(cyl(0.075, 1.22, x, 0.98, z, CREAM))
        parts.append(sph(0.1, 0.1, 0.1, x, 0.96, z, GOLD, sides=8))
        for i in range(3): # Scallops along the eave
            u = (i - 1) * 0.29
            c, s_ = math.cos(math.radians(45 * k)), math.sin(math.radians(45 * k))
            parts.append(prism([[-0.145, 0.16], [0.145, 0.16], *arc(0, 0.12, 0.12, 0, -180, 6)], 0.012, s_ * 1.085 + c * u, 2.19, c * 1.085 - s_ * u, CORAL if (i + k) % 2 else CREAM, turn=[0, 45 * k, 0]))
        if k in (0, 1, 7): # Dusty glass, with a gap to pass a ticket through
            parts += [turned(k, 0.83, 1.16, 0.62, 1.03, 0.008, "#a89a78 r0.5 a0.2"), turned(k, 0.83, 1.13, 0.64, 0.035, 0.03, BRASS)]
        else:
            parts += [turned(k, 0.84, 0.98, 0.64, 1.24, 0.03, WALL["cream"])]
    # Inside: her stool, the till and a lamp still on
    parts += [cyl(0.34, 0.05, 0.12, 0.6, -0.2, WOOD), cyl(0.05, 0.6, 0.12, 0, -0.2, STEEL), b(0.3, 0.2, 0.26, -0.36, 0.99, 0.42, OAK, r=0.02), b(0.31, 0.02, 0.1, -0.36, 1.19, 0.38, BRASS),
              tube([[0, 2.18, -0.1], [0, 1.94, -0.1]], 0.006, DARK), lathe([[0.02, 0.12], [0.13, 0], [0.125, 0], [0.015, 0.11]], 0, 1.82, -0.1, "#2c5f5a r0.5", sides=16), sph(0.07, 0.09, 0.07, 0, 1.82, -0.1, BULB, sides=8)]
    # The ticket machine on the sill
    parts += [b(0.17, 0.16, 0.13, 0.2, 0.99, 0.79, BRASS, r=0.02), b(0.09, 0.006, 0.012, 0.2, 1.07, 0.857, DARK), b(0.12, 0.012, 0.07, 0.2, 0.99, 0.885, BRASS),
              cyl(0.15, 0.05, 0.2, 1.13, 0.76, CORAL, turn=[0, 0, 90]), cyl(0.05, 0.07, 0.2, 1.18, 0.76, DARK, turn=[0, 0, 90])]
    for t in (0, 45, 90, 135):
        parts += [b(0.76, 1.0, 1.9, 0, 0, 0, "none", solid=True, turn=[0, t, 0]), b(0.7, 1.4, 1.62, 0, 1.0, 0, "none", solid=True, turn=[0, t, 0])]
    return parts


PROPS = {"pier_story_booth": prop(booth_parts(), script="pier/story_booth")}

PROPS["pier_story_turnstile"] = prop([
    # The way through is between this and the next one, 0.94 m to its right.
    s(0.2, 0.96, 0.8, -0.47, 0.04, 0, RUSTY["coral"], r=0.03), b(0.24, 0.05, 0.86, -0.47, 0, 0, DARK), b(0.24, 0.04, 0.86, -0.47, 0.99, 0, BRASS, r=0.015),
    b(0.015, 0.1, 0.6, -0.363, 0.55, 0, CREAM), b(0.15, 0.09, 0.26, -0.47, 1.03, 0.22, BRASS, r=0.02), cyl(0.15, 0.05, -0.36, 0.765, 0, STEEL, turn=[0, 0, 55]),
    *[sph(0.05, 0.05, 0.05, -0.47, 1.01, z, BRASS, sides=8) for z in (-0.38, 0.4)],
], script="pier/story_turnstile")
PROPS["pier_story_turnstile_end"] = prop([s(0.12, 1.0, 0.8, 0, 0.02, 0, RUSTY["coral"], r=0.03), b(0.16, 0.04, 0.86, 0, 0, 0, DARK), b(0.16, 0.04, 0.86, 0, 1.02, 0, BRASS, r=0.015)])
PROPS["pier_story_easel"] = prop([
    b(0.04, 1.75, 0.04, -0.28, 0, 0, OAK, turn=[-5, 0, 3]), b(0.04, 1.75, 0.04, 0.28, 0, 0, OAK, turn=[-5, 0, -3]), b(0.04, 1.6, 0.04, 0, 0, -0.32, OAK, turn=[14, 0, 0]),
    b(0.62, 0.05, 0.07, 0, 0.92, 0.06, OAK), b(0.52, 0.56, 0.02, 0, 0.98, 0.03, SLATE), hit(0.62, 1.5, 0.4, 0, 0, -0.14)])


# --- Sitting down

def bench(long=1.7):
    parts = [b(long, 0.032, 0.085, 0, 0.415, -0.13 + i * 0.105, (WOOD, WOOD, "#8d8373 r0.95", WOOD)[i], r=0.008) for i in range(4)]
    parts += [b(long, 0.09, 0.026, 0, 0.56 + i * 0.135, -0.205 - i * 0.02, (WOOD, "#6f9490 r0.95")[i], turn=[-9, 0, 0], r=0.008) for i in range(2)]
    for x in (-long / 2 + 0.16, long / 2 - 0.16):
        parts += [tube([[x, 0.0, 0.2], [x, 0.14, 0.17], [x, 0.3, 0.2], [x, 0.41, 0.17]], 0.018, RUSTY["teal"], sides=6), tube([[x, 0.0, -0.21], [x, 0.2, -0.16], [x, 0.41, -0.18], [x, 0.84, -0.25]], 0.018, RUSTY["teal"], sides=6),
                  b(0.035, 0.025, 0.4, x, 0.39, -0.01, RUSTY["teal"]), tube([[x, 0.63, -0.2], [x, 0.66, 0.02], [x, 0.6, 0.17], [x, 0.42, 0.18]], 0.014, RUSTY["teal"], sides=6)]
    parts += [hit(long, 0.43, 0.42, 0, 0, 0), hit(long, 0.85, 0.05, 0, 0, -0.22)]
    n = 3 if long > 1.5 else 2
    return prop(parts, seats=[{"at": [rn((i - (n - 1) / 2) * long / n), 0.45, 0.02], "size": [rn(long / n), 0.9, 0.5]} for i in range(n)])


PROPS["pier_story_bench"] = bench()
PROPS["pier_story_small_chair"] = prop([
    s(0.3, 0.025, 0.29, 0, 0.3, 0, CORAL, r=0.01), *[b(0.028, 0.3, 0.028, x, 0, z, WOOD) for x in (-0.125, 0.125) for z in (-0.115, 0.115)],
    *[b(0.026, 0.3, 0.024, x, 0.31, -0.13, WOOD, turn=[-6, 0, 0]) for x in (-0.12, 0.12)], b(0.28, 0.06, 0.018, 0, 0.53, -0.15, CORAL, turn=[-6, 0, 0]), b(0.25, 0.04, 0.015, 0, 0.42, -0.14, WOOD, turn=[-6, 0, 0])],
    seats=[{"at": [0, 0.33, 0], "size": [0.34, 0.65, 0.34]}])
PROPS["pier_story_desk_chair"] = prop([
    s(0.42, 0.045, 0.4, 0, 0.43, 0, OAK, r=0.015), *[b(0.04, 0.43, 0.04, x, 0, z, OAK) for x in (-0.17, 0.17) for z in (-0.16, 0.16)],
    *[b(0.036, 0.46, 0.03, x, 0.46, -0.19, OAK, turn=[-7, 0, 0]) for x in (-0.17, 0.17)], b(0.4, 0.1, 0.025, 0, 0.83, -0.225, OAK, turn=[-7, 0, 0], r=0.01),
    *[b(0.02, 0.36, 0.014, x, 0.47, -0.19, OAK, turn=[-7, 0, 0]) for x in (-0.09, 0, 0.09)], b(0.36, 0.03, 0.34, 0, 0.475, 0.01, "#3f5f5c r1", r=0.014)],
    seats=[{"at": [0, 0.5, 0], "size": [0.5, 0.95, 0.5]}])


# --- The lost children's room

PROPS["pier_story_lost_desk"] = prop([
    s(1.15, 0.04, 0.55, 0, 0.72, 0, OAK, r=0.012), s(0.34, 0.6, 0.48, 0.36, 0.12, -0.01, OAK, r=0.01), *[b(0.05, 0.72, 0.05, x, 0, z, OAK) for x, z in ((-0.53, -0.22), (-0.53, 0.22), (0.21, 0.21), (0.53, 0.21), (0.21, -0.22), (0.53, -0.22))],
    *[b(0.29, 0.17, 0.015, 0.36, 0.15 + i * 0.19, 0.235, "#6d5031 r0.7", r=0.006) for i in range(3)], *[sph(0.028, 0.028, 0.028, 0.36, 0.22 + i * 0.19, 0.25, BRASS, sides=8) for i in range(3)],
    b(1.1, 0.12, 0.02, 0, 0.6, -0.24, OAK), hit(0.8, 0.7, 0.1, -0.16, 0.0, -0.22),
    # Her cocoa tin, a cup and the blue box of mittens
    cyl(0.1, 0.13, 0.46, 0.76, -0.17, CORAL), cyl(0.102, 0.02, 0.46, 0.88, -0.17, BRASS), lathe([[0.022, 0], [0.036, 0.03], [0.04, 0.075], [0.036, 0.075], [0.03, 0.03], [0, 0.02]], 0.36, 0.76, 0.02, "#cfc6b0 r0.4", sides=14),
    b(0.24, 0.11, 0.17, -0.42, 0.76, -0.14, "#3b5a78 r0.85", r=0.008)], script="pier/story_lost_desk")
PROPS["pier_story_toy_table"] = prop([cyl(0.92, 0.035, 0, 0.45, 0, WALL["teal"]), hit(0.62, 0.48, 0.62, 0, 0, 0), cyl(0.09, 0.44, 0, 0, 0, WOOD), *[b(0.36, 0.03, 0.06, math.sin(a) * 0.17, 0, math.cos(a) * 0.17, WOOD, turn=[0, math.degrees(a) + 90, 0]) for a in (0.4, 2.5, 4.6)]])
PROPS["pier_story_cot"] = prop([
    s(0.68, 0.12, 1.3, 0, 0.32, 0, "#b9b09a r1", r=0.05), b(0.7, 0.05, 1.32, 0, 0.27, 0, RUSTY["cream"]), b(0.7, 0.06, 0.84, 0, 0.42, 0.2, "#5b7f86 r1", r=0.03), b(0.7, 0.05, 0.12, 0, 0.44, -0.2, "#cdbf9f r1", r=0.025),
    b(0.46, 0.1, 0.27, 0, 0.42, -0.45, "#cbc2ad r1", r=0.045), *[b(0.035, h, 0.035, x, 0, z, RUSTY["cream"]) for x in (-0.33, 0.33) for z, h in ((-0.64, 0.8), (0.64, 0.66))],
    *[tube([[-0.33, h, z], [0, h + 0.13, z], [0.33, h, z]], 0.016, RUSTY["cream"], sides=6) for z, h in ((-0.64, 0.78), (0.64, 0.64))], *[b(0.012, h, 0.012, x, 0.3, z, RUSTY["cream"]) for z, h in ((-0.64, 0.55), (0.64, 0.41)) for x in (-0.2, -0.1, 0, 0.1, 0.2)],
    hit(0.7, 0.8, 0.05, 0, 0, -0.64)], seats=[{"at": [0.1, 0.46, 0.2], "yaw": -90, "size": [0.68, 0.75, 0.9]}])
PROPS["pier_story_height_chart"] = prop([b(0.34, 1.95, 0.02, 0, 0, 0.01, CREAM, r=0.006), b(0.4, 0.05, 0.03, 0, 1.94, 0.015, OAK)], script="pier/story_height_chart")
PROPS["pier_story_shelf"] = prop([
    s(1.6, 0.03, 0.32, 0, 0.06, 0.17, OAK), *[s(1.6, 0.026, 0.32, 0, y, 0.17, OAK) for y in (0.46, 0.88, 1.3)], *[s(0.03, 1.55, 0.33, x, 0, 0.165, OAK) for x in (-0.8, 0, 0.8)], b(1.6, 1.5, 0.015, 0, 0.05, 0.01, WALL["teal"]),
    # What nobody asked for
    b(0.34, 0.16, 0.22, -0.55, 0.09, 0.17, "#7b5a35 r0.95"), b(0.36, 0.03, 0.24, -0.55, 0.24, 0.17, "#8b6a43 r0.95"), cyl(0.28, 0.012, 0.32, 0.906, 0.17, DARK), cyl(0.18, 0.12, 0.32, 0.91, 0.17, DARK), cyl(0.184, 0.03, 0.32, 0.918, 0.17, CORAL),
    tube([[-0.68, 0.51, 0.17], [-0.2, 0.52, 0.2]], 0.012, OAK), tube([[-0.62, 0.52, 0.17], [-0.5, 0.52, 0.18], [-0.26, 0.52, 0.2]], 0.032, "#26343f r1"), tube([[-0.68, 0.51, 0.17], [-0.73, 0.52, 0.17], [-0.74, 0.55, 0.17], [-0.71, 0.57, 0.17]], 0.011, OAK),
    *[b(0.055, 0.1, 0.15, 0.2 + i * 0.075, 0.485, 0.16, c, turn=[0, 0, (i % 3 - 1) * 5], r=0.015) for i, c in enumerate((CORAL, TEAL, "#b9a878 r1", CORAL, NAVY, TEAL, "#b9a878 r1"))]], script="pier/story_shelf")
PROPS["pier_story_blue_lamp"] = prop([b(0.1, 0.24, 0.02, 0, 0, 0.01, IRON), tube([[0, 0.16, 0.02], [0, 0.22, 0.1], [0, 0.2, 0.18]], 0.012, IRON), cyl(0.15, 0.02, 0, 0.0, 0.18, IRON), cyl(0.11, 0.15, 0, 0.02, 0.18, "#78b4e8 g1.6"), lathe([[0.09, 0], [0.06, 0.04], [0.015, 0.07]], 0, 0.17, 0.18, IRON, sides=12)])
PROPS["pier_story_jack"] = prop([], script="pier/story_jack")
PROPS["pier_story_top"] = prop([], script="pier/story_top")
PROPS["pier_story_blocks"] = prop([], script="pier/story_blocks")
PROPS["pier_story_rug"] = prop([cyl(2.0, 0.008, 0, 0, 0, "#7d4a40 r1"), cyl(1.7, 0.009, 0, 0, 0, "#a08c66 r1"), cyl(1.55, 0.01, 0, 0, 0, "#3f625f r1"), cyl(0.7, 0.011, 0, 0, 0, "#a08c66 r1"), cyl(0.6, 0.012, 0, 0, 0, "#7d4a40 r1")])


# --- Wendell's workshop

def workbench():
    parts = [s(3.2, 0.06, 0.66, 0, 0.84, 0, OAK, r=0.01), b(3.1, 0.12, 0.03, 0, 0.72, 0.29, OAK), s(3.0, 0.03, 0.5, 0, 0.2, -0.04, WOOD), hit(3.1, 0.84, 0.1, 0, 0, -0.27)]
    parts += [s(0.08, 0.84, 0.08, x, 0, z, OAK) for x in (-1.5, 0, 1.5) for z in (-0.26, 0.26)]
    parts += [b(3.2, 0.7, 0.02, 0, 1.12, -0.325, WALL["cream"])]
    # Tools on nails, each over its painted shape
    for x, kind in ((-0.62, 0), (-0.44, 1), (-0.24, 2), (-0.04, 0), (0.12, 3), (0.28, 3), (0.44, 3)):
        if kind == 0:
            parts += [b(0.022, 0.26, 0.012, x, 1.2, -0.3, STEEL), cyl(0.07, 0.014, x, 1.45, -0.3, STEEL, turn=[90, 0, 0])]
        elif kind == 1:
            parts += [b(0.026, 0.3, 0.024, x, 1.18, -0.3, WOOD), b(0.11, 0.035, 0.035, x, 1.46, -0.295, IRON)]
        elif kind == 2:
            parts += [prism([[-0.06, 0], [0.05, 0], [0.02, 0.36], [-0.03, 0.36]], 0.005, x, 1.13, -0.3, STEEL), b(0.1, 0.09, 0.025, x, 1.46, -0.3, WOOD, r=0.01)]
        else:
            parts += [cyl(0.026, 0.1, x, 1.4, -0.295, CORAL), cyl(0.008, 0.17, x, 1.23, -0.295, STEEL)]
    # Below: paint drums, a spare motor and rope
    parts += [cyl(0.26, 0.32, -1.1, 0.23, -0.04, IRON), cyl(0.26, 0.32, -0.8, 0.23, -0.06, TEAL), cyl(0.3, 0.42, 0.55, 0.24, -0.04, RUSTY["iron"], turn=[0, 0, 90]), cyl(0.06, 0.56, 0.55, 0.42, -0.04, STEEL, turn=[0, 0, 90]),
              *[tube([[math.cos(a / 8 * math.tau) * 0.15, 0.25 + i * 0.03, math.sin(a / 8 * math.tau) * 0.15] for a in range(9)], 0.016, "#8c7650 r1", x=1.12, z=-0.04, sides=5) for i in range(4)]]
    return prop(parts, models=[model("bench_vice_01", 0.62, 0.9, 0.2, 0)])


PROPS["pier_story_workbench"] = workbench()
PROPS["pier_story_horse"] = prop([b(0.9, 0.08, 0.5, 0, 0, 0, OAK, r=0.01), b(0.12, 0.12, 0.5, -0.4, 0.05, 0, OAK), b(0.12, 0.12, 0.5, 0.4, 0.05, 0, OAK), cyl(0.045, 1.95, 0, 0.05, 0, BRASS), cyl(0.14, 0.05, 0, 0.1, 0, IRON),
                                 hit(1.3, 1.6, 0.26, 0, 0, 0), *[b(0.1, 0.012, 0.06, x, 0.082, z, c, turn=[0, t, 0]) for x, z, c, t in ((0.2, 0.17, CORAL, 20), (-0.2, 0.19, TEAL, 60), (0.05, -0.18, CREAM, 10))]], script="pier/story_horse")
PROPS["pier_story_paint"] = prop([lathe([[0.05, 0], [0.052, 0.09], [0.048, 0.09], [0.047, 0.07], [0, 0.07]], x, 0, z, STEEL, sides=14) for x, z in ((-0.26, 0), (-0.13, 0.04), (0, 0), (0.13, 0.04), (0.26, 0))], script="pier/story_paint")
PROPS["pier_story_bulbs"] = prop([
    # A crate of bulbs, a box to try them in, and a row of sockets above the bench
    b(0.36, 0.015, 0.26, -0.42, 0, 0, WOOD), *[b(0.36, 0.11, 0.012, -0.42, 0, z, WOOD) for z in (-0.125, 0.125)], *[b(0.012, 0.11, 0.25, x, 0, 0, WOOD) for x in (-0.6, -0.24)],
    b(0.2, 0.12, 0.15, 0.02, 0, 0, OAK, r=0.01), b(0.21, 0.012, 0.16, 0.02, 0.12, 0, BRASS), cyl(0.045, 0.03, 0.02, 0.13, 0, BRASS), cyl(0.05, 0.012, 0.09, 0.06, 0.075, DARK, turn=[90, 0, 0]),
    b(1.5, 0.05, 0.05, 0, 1.02, -0.22, IRON), *[cyl(0.045, 0.035, x, 0.985, -0.22, BRASS) for x in (-0.6, -0.3, 0, 0.3, 0.6)]], script="pier/story_bulbs")
PROPS["pier_story_oil"] = prop([], script="pier/story_oil")
PROPS["pier_story_board"] = prop([b(1.6, 1.0, 0.05, 0, 0, 0.025, OAK, r=0.01), b(1.5, 0.9, 0.02, 0, 0.05, 0.05, "#22201d r0.7"), *[tube([[x, 1.0, 0.03], [x, 1.5, 0.03], [x * 0.7, 2.6, 0.03]], 0.012, IRON, sides=6) for x in (-0.5, -0.2, 0.2, 0.5)],
                                 *[tube([[-0.5 + 0.25 * i, y + 0.1, 0.062], [-0.5 + 0.25 * i, y + 0.2, 0.062]], 0.004, BRASS, sides=4) for i in range(5) for y in (0.1, 0.5)]], script="pier/story_board")
PROPS["pier_story_stool"] = prop([cyl(0.34, 0.04, 0, 0.6, 0, WOOD), *[tube([[math.sin(a) * 0.1, 0.6, math.cos(a) * 0.1], [math.sin(a) * 0.2, 0, math.cos(a) * 0.2]], 0.016, STEEL, sides=6) for a in (0.4, 1.97, 3.54, 5.11)],
                                 tube([[math.sin(a * math.tau / 12) * 0.158, 0.25, math.cos(a * math.tau / 12) * 0.158] for a in range(13)], 0.009, STEEL, sides=5), hit(0.28, 0.62, 0.28, 0, 0, 0)], seats=[{"at": [0, 0.64, 0], "size": [0.4, 0.95, 0.4]}])


# --- Mr. Marchbanks's office

PROPS["pier_story_office_desk"] = prop([
    s(1.5, 0.05, 0.78, 0, 0.73, 0, OAK, r=0.015), b(1.36, 0.012, 0.64, 0, 0.775, 0, "#2f4a45 r1"), b(1.42, 0.56, 0.03, 0, 0.14, 0.33, "#4d3621 r0.8"), *[b(0.4, 0.4, 0.02, x, 0.22, 0.345, OAK, r=0.01) for x in (-0.45, 0, 0.45)],
    s(0.03, 0.72, 0.7, -0.7, 0, 0, OAK), s(0.03, 0.72, 0.7, 0.7, 0, 0, OAK), b(0.03, 0.62, 0.66, 0.27, 0.1, 0, OAK), b(0.4, 0.02, 0.66, 0.49, 0.1, 0, OAK), hit(1.4, 0.7, 0.3, 0, 0, 0.18), hit(0.42, 0.7, 0.66, 0.49, 0, 0),
    # A lamp, an inkstand and a brass gull
    cyl(0.17, 0.02, 0.55, 0.78, 0.16, BRASS), cyl(0.02, 0.26, 0.55, 0.8, 0.16, BRASS), b(0.28, 0.09, 0.13, 0.55, 1.05, 0.13, "#2c5f4a r0.35 g0.35", r=0.04), b(0.22, 0.02, 0.09, 0.55, 1.04, 0.13, BULB),
    b(0.22, 0.02, 0.1, 0.05, 0.785, 0.24, BRASS), cyl(0.045, 0.045, 0.0, 0.8, 0.24, "#1a2230 r0.2"), cyl(0.045, 0.045, 0.1, 0.8, 0.24, "#5e1f1a r0.2")], script="pier/story_office_desk")
PROPS["pier_story_phone"] = prop([], script="pier/story_phone")
PROPS["pier_story_model"] = prop([
    *[b(0.06, 0.78, 0.06, x, 0, z, OAK) for x in (-0.76, 0.76) for z in (-0.33, 0.33)], hit(1.66, 0.86, 0.76, 0, 0, 0), b(1.66, 0.1, 0.76, 0, 0.74, 0, OAK, r=0.012), b(1.56, 0.012, 0.66, 0, 0.836, 0, "#1f4650 r0.15"),
    b(0.24, 0.055, 0.012, 0, 0.76, 0.385, BRASS)], script="pier/story_model")
PROPS["pier_story_safe"] = prop([
    s(0.62, 0.12, 0.56, 0, 0, 0, OAK), b(0.56, 0.03, 0.5, 0, 0.12, 0, NAVY), b(0.56, 0.03, 0.5, 0, 0.73, 0, NAVY), b(0.03, 0.6, 0.5, -0.265, 0.14, 0, NAVY), b(0.03, 0.6, 0.5, 0.265, 0.14, 0, NAVY), b(0.54, 0.6, 0.03, 0, 0.14, -0.235, NAVY),
    b(0.5, 0.015, 0.44, 0, 0.42, 0, OAK), hit(0.56, 0.42, 0.5, 0, 0, 0), hit(0.56, 0.05, 0.5, 0, 0.72, 0), hit(0.56, 0.76, 0.04, 0, 0, -0.23), *[hit(0.04, 0.76, 0.5, x, 0, 0) for x in (-0.26, 0.26)], b(0.58, 0.02, 0.52, 0, 0.76, 0, BRASS)], script="pier/story_safe")
PROPS["pier_story_office_rug"] = prop([b(2.5, 0.01, 1.9, 0, 0, 0, "#5e2f2c r1"), b(2.3, 0.011, 1.7, 0, 0, 0, "#8d7850 r1"), b(2.2, 0.012, 1.6, 0, 0, 0, "#2c4442 r1")])


# --- The overlook

PROPS["pier_story_telescope"] = prop([cyl(0.4, 0.05, 0, 0, 0, IRON), lathe([[0.17, 0], [0.12, 0.05], [0.07, 0.16], [0.055, 0.3], [0.055, 0.9], [0.09, 0.96], [0.09, 1.0], [0.04, 1.02]], 0, 0.04, 0, RUSTY["teal"], sides=16), b(0.17, 0.2, 0.13, 0, 1.08, 0, RUSTY["teal"], r=0.03),
                                      cyl(0.05, 0.12, 0, 1.24, 0, IRON), hit(0.32, 1.3, 0.32, 0, 0, 0)], script="pier/story_telescope")
PROPS["pier_story_view_stand"] = prop([*[b(0.05, 0.92, 0.05, x, 0, -0.05, RUSTY["teal"]) for x in (-0.3, 0.3)], b(0.78, 0.03, 0.5, 0, 0.93, 0, OAK, turn=[24, 0, 0], r=0.008), hit(0.76, 1.0, 0.36, 0, 0, 0)])


# --- The penny machines

def cabinet(w, d, base, top, color, foot=CORAL):
    """A glass-topped machine: a wooden base, four posts and a crown."""
    x, z = w / 2, d / 2
    return [b(w + 0.06, 0.1, d + 0.06, 0, 0, 0, DARK), b(w, base - 0.1, d, 0, 0.1, 0, color), b(w - 0.14, base - 0.42, 0.02, 0, 0.24, z, foot, r=0.008), b(w + 0.05, 0.05, d + 0.05, 0, base - 0.02, 0, BRASS, r=0.012),
            *[b(0.045, top - base, 0.045, sx * (x - 0.022), base, sz * (z - 0.022), color) for sx in (-1, 1) for sz in (-1, 1)], b(w + 0.04, 0.09, d + 0.04, 0, top, 0, color), b(w + 0.1, 0.035, d + 0.1, 0, top + 0.09, 0, BRASS, r=0.012),
            b(w - 0.06, top - base, 0.03, 0, base, -z + 0.016, color), hit(w, top + 0.1, d, 0, 0, 0)]


PROPS["pier_story_teller"] = prop([
    *cabinet(0.86, 0.72, 0.92, 1.86, WALL["navy"]), b(0.84, 0.16, 0.03, 0, 1.98, 0.3, WALL["coral"]), lathe([[0.09, 0], [0.05, 0.03], [0.07, 0.08], [0, 0.15]], 0.4, 1.98, 0.3, GOLD, sides=10), lathe([[0.09, 0], [0.05, 0.03], [0.07, 0.08], [0, 0.15]], -0.4, 1.98, 0.3, GOLD, sides=10),
    *[b(0.012, 0.9, 0.62, sx * 0.405, 0.94, 0, "#9fb2ac r0.1 a0.09") for sx in (-1, 1)], b(0.8, 0.9, 0.008, 0, 0.94, 0.338, "#9fb2ac r0.06 a0.07"),
    # Drapes in folds behind her, and a table with a cloth
    *[cyl(0.06, 0.9, -0.36 + i * 0.048, 0.94, -0.3 + 0.012 * (i % 2), "#5e2320 r1") for i in range(16)], *[cyl(0.05, 0.9, sx * (0.38 - 0.02 * i), 0.94, 0.26 - 0.045 * i, "#5e2320 r1") for sx in (-1, 1) for i in range(3)],
    b(0.78, 0.03, 0.32, 0, 0.965, 0.15, "#3b2338 r1", r=0.01), *[b(0.05, 0.05, 0.006, -0.35 + i * 0.1, 0.925, 0.312, GOLD, turn=[0, 0, 45]) for i in range(8)],
    cyl(0.12, 0.03, 0, 0.99, 0.2, BRASS), *[b(0.05, 0.002, 0.075, x, 0.996, z, PAPER, turn=[0, t, 0]) for x, z, t in ((-0.27, 0.23, 14), (-0.2, 0.24, -6), (0.26, 0.24, -20), (0.2, 0.22, 8))],
    b(0.16, 0.12, 0.03, 0.24, 0.62, 0.37, BRASS, r=0.01), b(0.1, 0.045, 0.035, 0.24, 0.63, 0.375, DARK), b(0.1, 0.13, 0.02, -0.24, 0.62, 0.365, BRASS, r=0.01)], script="pier/story_teller")
PROPS["pier_story_grip"] = prop([
    b(0.6, 0.1, 0.5, 0, 0, 0, DARK), b(0.54, 0.86, 0.44, 0, 0.1, 0, WALL["coral"]), b(0.6, 0.05, 0.5, 0, 0.94, 0, BRASS, r=0.012), b(0.54, 0.96, 0.16, 0, 0.98, -0.14, WALL["cream"]), lathe([[0.32, 0], [0.32, 0.14], [0.28, 0.14], [0.28, 0]], 0, 1.92, -0.14, CORAL, sides=24, turn=[90, 0, 0]),
    hit(0.6, 0.99, 0.5, 0, 0, 0), hit(0.6, 1.24, 0.24, 0, 0.99, -0.14), b(0.3, 0.05, 0.12, 0, 0.98, 0.14, IRON, r=0.015), cyl(0.04, 0.1, -0.13, 1.0, 0.14, IRON), cyl(0.04, 0.1, 0.13, 1.0, 0.14, IRON), cyl(0.03, 0.26, 0, 0.97, 0.14, STEEL, turn=[0, 0, 90])], script="pier/story_grip")
_scope = json.loads((R / "data/props/theater_lounge.json").read_text())["props"]["mutoscope"]["boxes"]
PROPS["pier_story_mutoscope"] = {**prop([{**q, "material": {"#33090c r0.4 m0.4": RUSTY["teal"], "brass": BRASS, "plastic_black": DARK}[q["material"]]} for q in _scope]), "script": "res://game/theater/mutoscope.gd"}
PROPS["pier_story_mutoscope"]["boxes"].append(b(0.3, 1.0, 0.02, 0, 1.34, -0.2, CREAM, r=0.01))
PROPS["pier_story_press"] = prop([
    b(0.7, 0.1, 0.5, 0, 0, 0, DARK), b(0.64, 0.8, 0.44, 0, 0.1, 0, WALL["teal"]), b(0.7, 0.05, 0.5, 0, 0.88, 0, OAK, r=0.012), b(0.1, 0.42, 0.12, -0.17, 0.93, -0.04, RUSTY["iron"], r=0.02), b(0.1, 0.42, 0.12, 0.17, 0.93, -0.04, RUSTY["iron"], r=0.02), b(0.5, 0.09, 0.14, 0, 1.33, -0.04, RUSTY["iron"], r=0.03),
    b(0.64, 0.42, 0.04, 0, 1.44, -0.14, WALL["coral"], r=0.01), b(0.5, 0.52, 0.02, 0, 0.93, -0.16, CREAM), hit(0.7, 0.93, 0.5, 0, 0, 0), hit(0.7, 0.93, 0.26, 0, 0.93, -0.12), b(0.2, 0.06, 0.12, 0, 0.66, 0.26, BRASS, r=0.01), b(0.16, 0.02, 0.09, 0, 0.705, 0.265, DARK)], script="pier/story_press")
PROPS["pier_story_scale"] = prop([
    b(0.44, 0.1, 0.66, 0, 0, 0, RUSTY["coral"], r=0.03), b(0.36, 0.025, 0.34, 0, 0.1, 0.12, DARK), hit(0.42, 1.8, 0.3, 0, 0, -0.18), b(0.24, 1.1, 0.16, 0, 0.1, -0.2, RUSTY["coral"], r=0.03), lathe([[0.25, 0], [0.265, 0.02], [0.265, 0.14], [0.25, 0.16], [0, 0.16]], 0, 1.37, -0.18, RUSTY["coral"], sides=32, turn=[90, 0, 0]),
    b(0.3, 0.16, 0.13, 0, 1.03, -0.16, BRASS, r=0.02), b(0.26, 0.1, 0.01, 0, 1.06, -0.092, DARK), lathe([[0.1, 0], [0.05, 0.03], [0.06, 0.08], [0, 0.14]], 0, 1.7, -0.19, GOLD, sides=10)], script="pier/story_scale")


# --- Paper on the walls, and what is wrong with the place

PROPS["pier_story_prints"] = prop([], script="pier/story_prints")
PROPS["pier_story_litter"] = prop([], script="pier/story_litter")
PROPS["pier_story_web"] = prop([], script="pier/story_web")
PROPS["pier_story_puddle"] = prop([], script="pier/story_puddle")
PROPS["pier_story_string"] = prop([], script="pier/story_string")
PROPS["pier_story_air"] = prop([], script="pier/story_air")
PROPS["pier_story_tarp"] = {**prop([]), "script": "res://game/props/hotel/room_dust_sheet.gd"}
PROPS["pier_story_drip"] = prop([lathe([[0.1, 0], [0.105, 0.01], [0.145, 0.27], [0.152, 0.275], [0.152, 0.285], [0.138, 0.28], [0.1, 0.02], [0, 0.02]], 0, 0, 0, "#7f8482 r0.55 m0.6", sides=20), tube([[-0.148, 0.24, 0], [-0.1, 0.13, 0.13], [0.0, 0.07, 0.17], [0.1, 0.13, 0.13], [0.148, 0.24, 0]], 0.004, IRON, sides=5),
                                cyl(0.25, 0.004, 0, 0.17, 0, "#2b3a3c r0.03")], script="pier/story_drip")
PROPS["pier_story_boarded"] = prop([
    b(2.75, 0.2, 0.025, 0, 0.75, 0.02, WOOD, turn=[0, 0, 7]), b(2.7, 0.2, 0.025, 0, 1.5, 0.045, "#8d8373 r0.95", turn=[0, 0, -11]), b(2.75, 0.17, 0.025, 0, 2.3, 0.02, WOOD, turn=[0, 0, 3]), b(1.2, 0.2, 0.025, 0.5, 2.78, 0.045, WALL["coral"], turn=[0, 0, -4]),
    *[cyl(0.014, 0.012, x, y, 0.045, IRON, turn=[90, 0, 0]) for x, y in ((-1.28, 0.7), (1.28, 1.0), (-1.28, 1.86), (1.28, 1.36), (-1.28, 2.32), (1.28, 2.46))], b(0.9, 0.035, 0.003, -0.5, 1.2, 0.006, "#b8a67c r0.7", turn=[0, 0, 38]), b(0.8, 0.035, 0.003, -0.5, 1.22, 0.008, "#b8a67c r0.7", turn=[0, 0, -46])], script="pier/story_draft")
PROPS["pier_story_taped"] = prop([b(l, 0.045, 0.003, x, y, 0.004 + 0.002 * i, "#b8a67c r0.7", turn=[0, 0, t]) for i, (l, x, y, t) in enumerate(((1.9, 0, 1.4, 38), (1.9, 0, 1.45, -38), (0.9, 0.4, 1.9, 12), (0.6, -0.5, 1.0, -70)))] + [b(0.62, 0.5, 0.004, 0.3, 1.45, 0.006, "#9a7f55 r0.95", turn=[0, 0, -4])], script="pier/story_draft")
def folded_chair(i):
    y, z = 0, -i * 0.052
    lean = [-11 - i * 0.3, 0, 0]
    k = [WOOD, "#8d8373 r0.95", RUSTY["teal"]][i % 3]
    return [b(0.03, 0.88, 0.026, x, y, z, k, turn=lean) for x in (-0.2, 0.2)] + [b(0.4, 0.05, 0.016, 0, h, z - (h - 0.44) * 0.19, k, turn=lean) for h in (0.8, 0.68, 0.45, 0.36, 0.27, 0.12)]
PROPS["pier_story_chairs"] = prop([p for i in range(7) for p in folded_chair(i)] + [hit(0.46, 0.9, 0.42, 0, 0, -0.17)])
PROPS["pier_story_fallen_sign"] = prop([b(1.9, 0.5, 0.035, 0, 0.0, 0, WALL["teal"], turn=[-14, 0, 5]), b(1.94, 0.05, 0.05, 0.02, 0.44, -0.1, RUSTY["cream"], turn=[-14, 0, 5]), b(1.94, 0.05, 0.05, -0.02, 0.0, 0.05, RUSTY["cream"], turn=[-14, 0, 5]), tube([[0.9, 0.5, -0.1], [1.05, 0.3, 0.05], [1.2, 0.02, 0.2], [1.5, 0.02, 0.16]], 0.007, IRON, sides=5)], script="pier/story_fallen_sign")
def sapling():
    parts = [tube([[0, 0, 0], [0.03, 0.3, 0.02], [-0.02, 0.62, 0.05], [0.04, 0.98, 0.02]], 0.011, "#5b4a36 r1", sides=6)]
    twigs = [(0.3, 0.6, 0.3), (0.45, 2.4, 0.34), (0.58, 4.2, 0.3), (0.72, 5.6, 0.27), (0.84, 1.4, 0.22), (0.95, 3.4, 0.16)]
    for y, a, long in twigs:
        x, z = math.sin(a) * long, math.cos(a) * long
        parts.append(tube([[0, y, 0.03], [x * 0.5, y + 0.1, z * 0.5], [x, y + 0.14, z]], 0.005, "#5b4a36 r1", sides=4))
        for t in (0.45, 0.7, 0.95, 1.05):
            for side in (-1, 1):
                lx, lz = x * t + math.cos(a) * 0.045 * side, z * t - math.sin(a) * 0.045 * side
                parts.append(prism([[0, -0.045], [0.022, -0.01], [0.016, 0.03], [0, 0.055], [-0.016, 0.03], [-0.022, -0.01]], 0.002, lx, y + 0.13 * t, lz, "#5f7a45 r0.9" if (side + int(t * 20)) % 3 else "#8b7a3c r0.9", turn=[70, math.degrees(a) + 60 * side, 0]))
    parts += [b(0.34, 0.004, 0.012, 0, 0.001, 0, DARK, turn=[0, 25, 0]), b(0.22, 0.004, 0.01, 0.1, 0.001, 0.09, DARK, turn=[0, -30, 0]), *[sph(0.09, 0.02, 0.07, x, 0, z, "#6b5a40 r1", sides=8) for x, z in ((0.04, 0.03), (-0.05, -0.02), (0.02, -0.06))]]
    return prop(parts)
PROPS["pier_story_sapling"] = sapling()


def doc(id, text, x, z, yaw, y, standing=False, **k):
    return P(id, "document", x, z, yaw, y, text=f"pier_story/{text}", **({"standing": True} if standing else {}), **k)


def prints(id, x, z, yaw, *hung):
    """Posters and signs on one wall, each [name, across, height of its foot, width, lean]."""
    return P(id, "pier_story_prints", x, z, yaw, 0, prints=[list(h) for h in hung])


def litter(id, x, z, wide, deep, count, seed):
    return P(id, "pier_story_litter", x, z, 0, 0, wide=wide, deep=deep, count=count, scatter=seed)


def web(id, x, y, z, yaw, size=0.7, flip=False):
    return P(id, "pier_story_web", x, z, yaw, y, across=size, flip=flip)


def lamps(id, x, z, y, to, circuit, sag=0.32):
    return P(id, "pier_story_string", x, z, 0, y, to=to, sag=sag, circuit=circuit)


for _kind in ("turnstile_end", "easel", "bench", "small_chair", "desk_chair", "toy_table", "cot", "blue_lamp", "rug", "workbench", "stool", "office_rug", "view_stand", "chairs", "sapling"):
    PROPS["pier_story_" + _kind]["script"] = "res://game/props/pier/story_still.gd"


def place():
    p, l = [], []
    # --- 35
    p += [
        P("story_booth", "pier_story_booth", -6.85, 5.55, 180), doc("story_notice", "notice", -6.66, 4.697, 180, 1.62, True, fixed=True),
        P("story_turnstile_in", "pier_story_turnstile", -7.27, 8.3, 0, count=2214, label="IN"), P("story_turnstile_out", "pier_story_turnstile", -6.33, 8.3, 0, count=2213, label="OUT"), P("story_turnstile_end", "pier_story_turnstile_end", -5.86, 8.3, 0),
        P("story_easel", "pier_story_easel", -6.5, 12.55, 200), doc("story_rules", "rider_rules", -6.545, 12.43, 200, 1.26, True, fixed=True), P("story_bench_gate", "pier_story_bench", -6.1, 10.4, -90),
        P("story_blue_lamp", "pier_story_blue_lamp", 16.08, -7.2, -90, 1.85),
        P("story_lost_desk", "pier_story_lost_desk", 19.42, -7.7, -90), P("story_lost_chair", "pier_story_desk_chair", 18.72, -7.62, 90), doc("story_lost_book", "lost_book", 19.37, -7.62, -84, 0.765), doc("story_abernathy", "abernathy", 19.5, -7.98, -100, 0.763),
        P("story_height_chart", "pier_story_height_chart", 16.32, -8.0, 90), P("story_shelf", "pier_story_shelf", 16.32, -10.3, 90), doc("story_unclaimed", "unclaimed", 16.33, -9.2, 90, 1.5, True, fixed=True),
        P("story_rug", "pier_story_rug", 18.55, -11.0), P("story_toy_table", "pier_story_toy_table", 18.6, -11.0), P("story_small_chair_1", "pier_story_small_chair", 17.98, -10.95, 90), P("story_small_chair_2", "pier_story_small_chair", 18.75, -10.38, 190), P("story_small_chair_3", "pier_story_small_chair", 18.5, -11.68, 8),
        P("story_small_chair_4", "pier_story_small_chair", 17.5, -14.3, 172), P("story_jack", "pier_story_jack", 18.42, -10.86, -70, 0.485), P("story_top", "pier_story_top", 18.86, -10.92, 0, 0.485), P("story_blocks", "pier_story_blocks", 18.62, -11.24, -40, 0.485),
        P("story_cot", "pier_story_cot", 19.42, -13.9, 0),
        prints("story_wall_lost", 16.32, -12.7, 90, ["lost", 0, 1.0, 0.72, -1]), prints("story_door_lost", 16.08, -6.4, -90, ["door_lost", 0, 2.3, 1.5, 0]),
        P("story_bench_1", "pier_story_bench", -4.6, 14.6, 180), P("story_bench_2", "pier_story_bench", 0, 14.6, 180), P("story_bench_3", "pier_story_bench", 4.6, 14.6, 180),
    ]
    l += [Lt("story_booth_light", -6.85, 5.65, 1.85, (0.1, 0.1), 0.7, 2.6, WARM, panel=False), Lt("story_lost_light", 18.4, -11.4, 2.9, (0.2, 0.2), 0.7, 4.5, WARM, panel=False), Lt("story_blue_light", 15.75, -7.2, 1.95, (0.1, 0.1), 0.5, 2.4, "#6fb2ee", panel=False)]
    # --- 36
    p += on(1,
        P("story_workbench", "pier_story_workbench", 16.64, -12.2, 90), P("story_bulbs", "pier_story_bulbs", 16.6, -13.0, 90, 0.9), P("story_paint", "pier_story_paint", 16.72, -11.1, 90, 0.9), P("story_oil", "pier_story_oil", 16.55, -11.95, 90, 0.9),
        doc("story_wendell", "wendell", 16.36, -11.0, 90, 1.5, True, fixed=True), doc("story_bulb_note", "bulbs", 16.9, -12.55, 78, 0.905),
        P("story_horse", "pier_story_horse", 18.75, -12.1, -90), P("story_board", "pier_story_board", 18.3, -5.13, 180, 0.95), doc("story_switches", "switches", 17.25, -5.12, 180, 1.55, True, fixed=True), P("story_stool", "pier_story_stool", 17.45, -13.55),
        prints("story_door_workshop", 16.08, -6.4, -90, ["door_workshop", 0, 2.3, 1.5, 0]), prints("story_wall_workshop", 16.32, -8.6, 90, ["striker", 0, 0.95, 0.72, 2]),
        P("story_bench_4", "pier_story_bench", -4.6, 14.6, 180), P("story_bench_5", "pier_story_bench", 0, 14.6, 180), P("story_bench_6", "pier_story_bench", 4.6, 14.6, 180))
    l += on(1, Lt("story_workshop_light", 17.4, -12.2, 2.9, (0.2, 0.2), 0.9, 4.5, WARM, panel=False), Lt("story_board_light", 18.3, -6.2, 2.7, (0.2, 0.2), 0.5, 3, WARM, panel=False))
    # --- 37
    p += on(2,
        P("story_office_rug", "pier_story_office_rug", 18.2, -11.6), P("story_office_desk", "pier_story_office_desk", 18.3, -12.3), P("story_office_chair", "pier_story_desk_chair", 18.0, -13.15), P("story_visitor_chair", "pier_story_desk_chair", 17.6, -10.9, 165),
        P("story_phone", "pier_story_phone", 17.82, -12.2, 0, 0.787), doc("story_turnstile_report", "turnstile", 18.15, -12.12, 6, 0.79), doc("story_ledger", "ledger", 18.46, -12.3, -5, 0.79), doc("story_phones", "phones", 17.68, -12.47, 12, 0.79),
        P("story_model", "pier_story_model", 19.4, -8.7, -90), P("story_safe", "pier_story_safe", 16.62, -9.0, 90), doc("story_plan60", "plan60", 16.325, -12.4, 90, 1.6, True, fixed=True),
        prints("story_door_office", 16.08, -6.4, -90, ["door_office", 0, 2.3, 1.5, 0]), prints("story_wall_office", 16.32, -10.7, 90, ["opening", 0, 0.95, 0.72, 0]))
    l += on(2, Lt("story_office_light", 18.2, -12.0, 2.9, (0.2, 0.2), 0.8, 4.5, WARM, panel=False), Lt("story_office_light_2", 18.4, -8, 2.9, (0.2, 0.2), 0.5, 3.5, WARM, panel=False))
    # --- 38
    p += on(3,
        P("story_telescope_north", "pier_story_telescope", 17.7, -14.1, 0), P("story_telescope_east", "pier_story_telescope", 19.1, -11.4, -90), P("story_view_stand", "pier_story_view_stand", 19.15, -14.1, -45), P("story_view", "document", 19.105, -14.055, -45, 0.985, text="pier_story/view"),
        P("story_bench_view", "pier_story_bench", 17.0, -10.9, 90),
        P("story_teller", "pier_story_teller", -6.22, 4.7, -90), P("story_grip", "pier_story_grip", -6.15, 6.6, -90), P("story_mutoscope", "pier_story_mutoscope", -6.15, 8.3, -90, reel="pier", title="A Day at Cloud Pier"), P("story_press", "pier_story_press", -6.15, 10.0, -90), P("story_scale", "pier_story_scale", -6.2, 11.8, -90),
        P("story_bench_7", "pier_story_bench", -7.6, 14.6, 180), P("story_bench_8", "pier_story_bench", -3.6, 14.6, 180))
    l += on(3, Lt("story_overlook_light", 18.0, -11.6, 3.8, (0.2, 0.2), 0.45, 5, WARM, panel=False), Lt("story_arcade_light", -7.4, 5.4, 3.6, (0.2, 0.2), 0.9, 4.5, ROSE, panel=False, rep=(1, 3, 0, 3.2)))
    # --- Posters, maps and signs
    walls = [
        # South wall left and right of the elevator, west wall, east wall over the stairs, and the four ways into the north room
        ([("carousel", -3.65), ("moon", -4.75), ("opening", -5.95), ("babies", -7.1)], [("wheel", 3.65), ("mermaids", 4.8), ("last_day", 5.95), ("coaster", 7.1)], ["coaster", "dancing"], ["bumpers"], ("slide", "lost"), ("striker", "wheel")),
        ([("bumpers", -3.65), ("striker", -4.8), ("dancing", -5.95), ("lost", -7.1)], [("coaster", 3.65), ("teacups", 4.75), ("carousel", 5.95), ("fun_house", 7.1)], ["opening", "moon"], ["airships"], ("mermaids", "wheel"), ("slide", "babies")),
        ([("fun_house", -3.65), ("airships", -4.75), ("last_day", -5.95), ("wheel", -7.1)], [("babies", 3.65), ("striker", 4.8), ("opening", 5.95), ("slide", 7.1)], ["mermaids", "carousel"], ["teacups"], ("coaster", "bumpers"), ("dancing", "moon")),
        ([("teacups", -3.65), ("slide", -4.75), ("mermaids", -5.95), ("coaster", -7.1)], [("moon", 3.65), ("dancing", 4.8), ("airships", 5.95), ("last_day", 7.1)], ["babies", "fun_house"], [], ("carousel", "opening"), ("lost", "striker")),
    ]
    ways = [
        ([("to_coaster", -5.2, 2.42), ("to_moon", -5.0, 2.74)], [("to_wheel", 5.2, 2.42), ("to_lost", 5.1, 2.74), ("to_food", 5.3, 3.06)]),
        ([("to_bumpers", -5.2, 2.42)], [("to_games", 5.2, 2.42), ("to_stairs", 5.05, 2.74)]),
        ([("to_house", -5.2, 2.42)], [("to_airships", 5.2, 2.42), ("to_stairs", 5.05, 2.74)]),
        ([("to_arcade", -5.2, 2.42), ("to_tea", -5.05, 2.74)], [("to_overlook", 5.2, 2.42), ("to_slide", 5.1, 2.74)]),
    ]
    dice = random.Random(35)
    lean = lambda: rn(dice.uniform(-1.6, 1.6))
    for n, (a, c, w, e, nw, ne) in enumerate(walls):
        south = [["map_%d" % (35 + n), -1.86, 1.12, 1.06, 0]]
        south += [[name, x, rn(0.92 + dice.uniform(-0.05, 0.12)), rn(dice.choice([0.74, 0.78, 0.82])), lean()] for name, x in a + c]
        south += [[name, x, y, 1.75, rn(dice.uniform(-1, 1))] for side in ways[n] for name, x, y in side]
        p += on(n, prints(f"story_prints_south_{n}", 0, 1.42, 0, *south),
                prints(f"story_prints_west_{n}", -8.12, -1.85, -90, *[[name, 1.1 - 2.3 * i, 0.95, 0.8, lean()] for i, name in enumerate(w)], [("no_diving", "gulls", "no_fishing", "thanks")[n], -0.05, 2.35, 1.6, lean()]),
                prints(f"story_prints_northwest_{n}", -8.12, -10, -90, [nw[0], -1.5 - 0.6, 0.95, 0.8, lean()], [nw[1], -3.6, 1.0, 0.76, lean()]),
                prints(f"story_prints_northeast_{n}", 8.12, -10, 90, [ne[0], 1.5 + 0.6, 0.95, 0.8, lean()], [ne[1], 3.6, 1.0, 0.76, lean()]))
        if e:
            p += on(n, prints(f"story_prints_stairs_{n}", 8.12, 0.35, 90, [e[0], 0, 1.75, 0.74, lean()]))
    # --- Strings of lamps over the arrival walk and the south side
    circuits = [("carousel", "wheel", "moon"), ("bumpers", "striker", "coaster"), ("airships", "fun_house", ""), ("teacups", "slide", "teacups")]
    for n, (cw, ce, cs) in enumerate(circuits):
        y = 4.3 if n == 3 else 3.42
        for side, circuit in ((-1, cw), (1, ce)):
            name = "west" if side < 0 else "east"
            p += on(n, lamps(f"story_lamps_{name}_{n}_a", side * 7.7, 1.5, y, [side * -2.6, 0, 2.2], circuit), lamps(f"story_lamps_{name}_{n}_b", side * 5.1, 3.7, y, [side * -2.7, 0, -2.2], circuit))
        if cs:
            p += on(n, lamps(f"story_lamps_south_{n}_a", -7.6, 14.7, y, [5.0, 0, -1.2], cs, 0.36), lamps(f"story_lamps_south_{n}_b", -2.6, 13.5, y, [5.2, 0, 1.2], cs, 0.36), lamps(f"story_lamps_south_{n}_c", 2.6, 14.7, y, [5.0, 0, -1.2], cs, 0.36))
    # --- Weather
    for n in range(4):
        p += on(n, P(f"story_air_{n}", "pier_story_air", 0, 6, 0, 2.5),
                litter(f"story_litter_south_{n}", -8.6, 14.3, 2.2, 0.8, 34, n * 7 + 1), litter(f"story_litter_core_{n}", -6.4, 1.75, 2.6, 0.5, 26, n * 7 + 2), litter(f"story_litter_north_{n}", 9.0, -14.35, 1.2, 0.7, 30, n * 7 + 3), litter(f"story_litter_west_{n}", -8.45, -13.0, 0.6, 2.6, 28, n * 7 + 4), litter(f"story_litter_east_{n}", 7.2, 1.75, 1.2, 0.5, 18, n * 7 + 5),
                web(f"story_web_core_{n}", -7.97, 5.15 if n == 3 else 3.72, 1.43, 0, 0.9), web(f"story_web_way_{n}", 8.13, 5.15 if n == 3 else 3.72, -14.82, 90, 0.8, True), web(f"story_web_west_{n}", -8.13, 5.15 if n == 3 else 3.72, -14.82, -90, 0.8))
    p += [P("story_drip_0", "pier_story_drip", -7.45, 1.95, 20), P("story_puddle_0", "pier_story_puddle", -7.1, 2.3, 30, 0, across=1.3), P("story_puddle_1", "pier_story_puddle", 6.9, 14.0, 80, 0, across=1.5), P("story_chairs_0", "pier_story_chairs", 7.35, 1.98, 0),
          P("story_boarded_0", "pier_story_boarded", -9.0, 14.84, 180), P("story_taped_0", "pier_story_taped", 9.0, 14.84, 180), P("story_sapling_0", "pier_story_sapling", -8.45, -10.4, 0),
          litter("story_litter_booth", -7.5, 6.75, 0.7, 0.5, 22, 60), litter("story_litter_lost", 19.4, -5.6, 0.5, 0.6, 10, 61), web("story_web_lost", 19.8, 3.72, -14.82, 180, 0.7, False)]
    p += on(1, P("story_drip_1", "pier_story_drip", 7.45, 1.95, -30), P("story_puddle_2", "pier_story_puddle", 7.0, 2.35, 10, 0, across=1.2), P("story_fallen_sign", "pier_story_fallen_sign", -8.36, -2.0, -90), P("story_boarded_1", "pier_story_boarded", 9.0, 14.84, 180), P("story_chairs_1", "pier_story_chairs", -7.4, 14.55, 180),
            P("story_tarp_1", "pier_story_tarp", 17.0, -7.9, 0, 0, size=[0.7, 0.85, 0.7], cloth="#5f6350 r1", lands=[0.2, 0, 0.2], finding="Nothing under it but the shape of something."), litter("story_litter_workshop", 19.3, -14.3, 0.8, 0.7, 14, 62))
    p += on(2, P("story_drip_2", "pier_story_drip", -7.45, 1.95, 10), P("story_puddle_3", "pier_story_puddle", -7.2, 2.4, 60, 0, across=1.1), P("story_drip_3", "pier_story_drip", 16.75, -14.45, 40), P("story_boarded_2", "pier_story_boarded", -9.0, 14.84, 180), P("story_taped_1", "pier_story_taped", 17.0, -14.84, 0), P("story_sapling_1", "pier_story_sapling", 8.45, -10.3, 70))
    p += on(3, P("story_drip_4", "pier_story_drip", 7.45, 1.95, 0, height=5.0), P("story_puddle_4", "pier_story_puddle", 7.1, 2.5, 0, 0, across=1.4), P("story_puddle_5", "pier_story_puddle", -8.5, 12.8, 0, 0, across=1.4), P("story_taped_2", "pier_story_taped", -9.0, 14.84, 180), P("story_sapling_2", "pier_story_sapling", -8.4, 2.1, 140), P("story_chairs_2", "pier_story_chairs", -7.45, 1.98, 0))
    return {"props": p, "lights": l}


def view(name, level, x, z, yaw, pitch=0, h=1.67, **k):
    return {"name": name, "level": level, "at": [x, h, z], "yaw": yaw, "pitch": pitch, **k}


VIEWS = [
    view("booth", 35, -7.6, 3.0, 195, -2), view("turnstiles", 35, -7.7, 11.6, -20, -14), view("lost", 35, 17.0, -6.4, -28, -10), view("toys", 35, 17.4, -10.0, -48, -36, 1.4), view("shelf", 35, 18.6, -9.8, 90, -10), view("arrival_west", 35, -0.5, 3.2, 65, 0), view("lost_door", 35, 13.6, -6.6, -85, 0),
    view("workshop", 36, 18.8, -8.4, 25, -10), view("horse", 36, 17.5, -10.6, -45, -10), view("bench", 36, 18.0, -13.2, 80, -16), view("board", 36, 18.2, -7.0, 180, -2), view("fallen", 36, -9.8, -0.2, -50, -10),
    view("office", 37, 16.9, -6.6, -14, -10), view("desk", 37, 18.6, -13.4, 175, -40), view("model", 37, 18.2, -8.5, -88, -28), view("safe", 37, 18.0, -9.1, 90, -30), view("poster_wall", 37, 5.6, 3.7, 0, 2),
    view("overlook", 38, 16.6, -8.6, -28, -8), view("arcade", 38, -9.6, 3.0, 215, -4), view("teller", 38, -7.55, 4.7, -90, -8), view("press", 38, -7.4, 10.0, -90, -14), view("scale", 38, -7.5, 11.8, -90, -4), view("south", 38, -9.0, 13.6, 250, -4),
    *[view(n, l, x, z, 0, station=f"Generated/Props/{s}", use=True, fov=f) for n, l, x, z, s, f in (("use_scope", 38, 17.7, -13, "StoryTelescopeNorth/Station", 14), ("use_safe", 37, 18, -9, "StorySafe/Wheels", 48),
        ("use_press", 38, -7.2, 10, "StoryPress/Station", 58), ("use_scale", 38, -7.2, 11.8, "StoryScale/Station", 60), ("use_phone", 37, 17.9, -11.3, "StoryPhone/Station", 48), ("use_mutoscope", 38, -7.2, 8.3, "StoryMutoscope/Viewer", 52))],
    view("drip", 35, -5.6, 3.9, 50, -22), view("puddle", 38, 5.0, 3.6, -70, -24), view("boarded", 35, -8.8, 12.0, 180, -8), view("tail", 36, 17.4, -13.3, -125, -8), view("litter", 36, -8.9, -10.4, 10, -28), view("zora_close", 38, -7.0, 4.7, -90, 0, 1.62), view("grip", 38, -7.3, 6.6, -90, -4), view("chart", 35, 17.1, -8.0, 90, -8, 1.35), view("shelf_close", 35, 17.4, -10.1, 90, -14), view("board_close", 36, 18.3, -6.1, 180, -8), view("phone_close", 37, 17.9, -11.3, 0, -40),
]
