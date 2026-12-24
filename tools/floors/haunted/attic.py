"""The attic itself: eaves, trunks, dust sheets, a maze of furniture, moths and Josiah's bench."""
import math

from floor_kit import *
from haunted._attic_parts import *

ATTIC = 3
WAX = "haunted_wax"


def timber():
    out = slope("north", 1.375, -11.92, -1.8, 3.3, hole=(-5.4, 0.76, 0.98)) + slope("north", 1.375, 1.8, 7.92, 3.3)
    for x in (-10.8, -8.4, -6.0, -3.6, -1.2, 1.2, 3.6, 6.0, 8.4, 10.8):
        out.append(beam(x, 3.55 if abs(x) < 8 or x < 0 else 1.3, x, 8.92, 3.12))
    out.append(beam(-11.92, 6.05, 11.92, 6.05, 2.9, 0.18, 0.22))
    for x in (-10.0, -4.6, 4.6, 10.0):
        out += post(x, 6.05, 2.9)
    for z in (-4.4, -2.6, -0.8, 1.0):
        out.append(beam(8.08, z, 11.92, z, 3.12))
    for x in (-11.89, 11.89): # Studs on the end walls.
        for z in (2.6, 7.0, 8.2):
            out.append(b(0.07, 3.3, 0.1, x, 0, z, WOOD))
    for x in (-10.6, -8.9, -7.2, -5.5, -3.9, 1.9, 3.6, 5.3, 7.0, 8.7, 10.4):
        out.append(b(0.1, 3.3, 0.07, x, 0, 8.89, WOOD))
    for z in (-4.0, -2.4, -0.8, 0.8):
        out.append(b(0.07, 3.3, 0.1, 11.89, 0, z, WOOD))
    return out


def trunk():
    out = [s(0.94, 0.04, 0.54, 0, 0.03, 0, "#4a2f1c r0.7")]
    for z in (-0.255, 0.255):
        out.append(s(0.94, 0.4, 0.03, 0, 0.06, z, "#4a2f1c r0.7"))
    for x in (-0.455, 0.455):
        out.append(s(0.03, 0.4, 0.48, x, 0.06, 0, "#4a2f1c r0.7"))
        out.append(tube([[0, 0, -0.08], [0.03 if x > 0 else -0.03, -0.03, -0.05], [0.03 if x > 0 else -0.03, -0.03, 0.05], [0, 0, 0.08]], 0.01, "#2a1a10 r0.7", x * 1.04, 0.3, 0))
    for x in (-0.46, -0.16, 0.16, 0.46):
        out.append(b(0.045, 0.42, 0.012, x, 0.05, 0.274, WOOD))
        out.append(b(0.045, 0.42, 0.012, x, 0.05, -0.274, WOOD))
    for x in (-0.462, 0.462):
        for z in (-0.262, 0.262):
            for y in (0.04, 0.4):
                out.append(b(0.06, 0.07, 0.06, x, y, z, BRASS, r=0.01))
    out.append(b(0.12, 0.1, 0.014, 0, 0.34, 0.278, BRASS, r=0.004))
    out.append(cyl(0.018, 0.012, 0, 0.375, 0.287, "#0c0a08 r1", turn=[90, 0, 0]))
    out += [cyl(0.05, 0.03, x, 0, z, "#1c1410 r0.6") for x in (-0.4, 0.4) for z in (-0.2, 0.2)]
    return out


def mirror():
    """A cheval glass. The glass itself is the script's, at the origin, so the frame hangs round it."""
    mat, out = WOOD, []
    for x in (-0.47, 0.47):
        out.append(lathe([[0, 0], [0.035, 0], [0.024, 0.1], [0.03, 0.5], [0.02, 0.62], [0.032, 0.72], [0.022, 0.85], [0.026, 1.3], [0.034, 1.36], [0.012, 1.42], [0.022, 1.46], [0, 1.5]], x, -0.98, -0.02, mat, sides=14))
        out.append(b(0.06, 0.06, 0.5, x, -1.05, -0.02, mat, r=0.02))
        out += [sph(0.07, 0.07, 0.07, x, -1.09, z, BRASS, sides=10) for z in (-0.24, 0.2)]
    out.append(b(0.94, 0.05, 0.04, 0, -0.98, -0.02, mat))
    for x in (-0.415, 0.415):
        out.append(b(0.05, 1.44, 0.05, x, -0.72, -0.015, mat, r=0.014))
    for y in (-0.745, 0.695):
        out.append(b(0.88, 0.05, 0.05, 0, y, -0.015, mat, r=0.014))
    out.append(b(0.8, 1.42, 0.012, 0, -0.71, -0.03, mat))
    out.append(prism([[-0.3, 0], [0.3, 0], [0.16, 0.06], [0.08, 0.15], [0, 0.17], [-0.08, 0.15], [-0.16, 0.06]], 0.03, 0, 0.74, -0.015, mat))
    out.append(hit(1.0, 2.0, 0.3, 0, -1.09, -0.02))
    return out


def phono_table():
    out = table(0.95, 0.6, 0.72)
    out += [b(0.4, 0.17, 0.26, 0.02, 0.72, -0.03, WOOD, r=0.01), b(0.44, 0.02, 0.3, 0.02, 0.72, -0.03, WOOD, r=0.006), b(0.42, 0.015, 0.28, 0.02, 0.88, -0.03, WOOD, r=0.005)]
    out += [b(0.03, 0.12, 0.04, -0.1, 0.89, 0.0, IRON), b(0.03, 0.12, 0.04, 0.15, 0.89, 0.0, IRON)]
    out.append(b(0.3, 0.07, 0.004, 0.02, 0.77, 0.102, BRASS))
    out.append(tube([[0.22, 0.8, -0.05], [0.28, 0.8, -0.05], [0.29, 0.72, -0.05]], 0.008, IRON))
    return out


def moth_case():
    a = math.radians(24.1)
    out = []
    for x in (-0.58, 0.58):
        for z in (-0.27, 0.27):
            out += leg(x, z, 0.72, 0.028)
    out += [s(1.24, 0.09, 0.64, 0, 0.7, 0, WOOD, r=0.01)]
    out += [b(1.2, 0.05, 0.62, 0, 0.9, 0, "#d8ccb0 r0.95", turn=[24.1, 0, 0]), b(1.24, 0.03, 0.66, 0, 0.88, 0, WOOD, turn=[24.1, 0, 0])]
    for z in (-0.32, 0.32):
        out.append(b(1.26, 0.1, 0.03, 0, 0.905 - z * math.sin(a), z * math.cos(a), WOOD, turn=[24.1, 0, 0]))
    for x in (-0.615, 0.615):
        out.append(b(0.03, 0.1, 0.66, x, 0.9, 0, WOOD, turn=[24.1, 0, 0]))
        out.append(prism([[-0.3, 0], [0.3, 0], [0.3, 0.02], [-0.3, 0.27]], 0.024, x, 0.78, 0, WOOD, turn=[0, -90, 0]))
    out.append(b(1.2, 0.004, 0.6, 0, 1.0, 0.02, "#cfe0e0 r0.04 a0.1", turn=[24.1, 0, 0]))
    out.append(hit(1.26, 1.1, 0.68, 0, 0, 0))
    return out


def mutoscope():
    out = [s(0.42, 0.06, 0.42, 0, 0, 0, IRON, r=0.02), lathe([[0.17, 0.06], [0.1, 0.12], [0.08, 0.3], [0.075, 0.7], [0.13, 0.82], [0.15, 0.86]], 0, 0, 0, IRON, solid=True)]
    out += [b(0.36, 0.3, 0.26, 0, 0.86, -0.02, IRON, r=0.03), cyl(0.46, 0.3, 0, 1.19, -0.05, IRON, turn=[0, 0, 90]), cyl(0.36, 0.33, 0, 1.24, -0.05, BRASS, turn=[0, 0, 90])]
    out += [b(0.28, 0.2, 0.05, 0, 1.24, 0.175, "#0c0a0a r0.6"), b(0.3, 0.02, 0.16, 0, 1.44, 0.24, IRON, turn=[14, 0, 0])]
    for x in (-0.13, 0.13):
        out.append(b(0.02, 0.2, 0.13, x, 1.24, 0.24, IRON))
    for i in range(8):
        a = math.tau * i / 8
        out.append(sph(0.02, 0.02, 0.02, 0.15 * math.cos(a), 0.99 + 0.09 * math.sin(a), 0.112, BRASS, sides=8))
    out.append(b(0.24, 0.1, 0.008, 0, 0.95, 0.112, BRASS))
    out.append(hit(0.46, 1.5, 0.42, 0, 0, 0))
    return out


def bench():
    """Josiah's: a stout table, tools on a rack, glue, and the hearses that are finished."""
    out = [s(1.7, 0.07, 0.62, 0, 0.83, 0, WOOD, r=0.008), b(1.5, 0.05, 0.5, 0, 0.2, 0, BOARDS)]
    for x in (-0.76, 0.76):
        for z in (-0.24, 0.24):
            out.append(b(0.09, 0.83, 0.09, x, 0, z, WOOD))
    out.append(hit(1.7, 0.85, 0.62, 0, 0, 0))
    out.append(b(1.6, 0.4, 0.02, 0, 0.95, -0.3, BOARDS))
    for i in range(9): # Chisels, files and small brushes.
        x = -0.72 + i * 0.09
        out += [cyl(0.022, 0.09, x, 1.2, -0.275, "#8a5a30 r0.6"), cyl(0.008, 0.11, x, 1.09, -0.275, "haunted_silver")]
    out.append(b(0.86, 0.02, 0.03, -0.36, 1.19, -0.28, WOOD))
    out += [cyl(0.1, 0.09, 0.42, 0.9, -0.16, IRON), cyl(0.085, 0.002, 0.42, 0.988, -0.16, "#6a4418 r0.2"), cyl(0.012, 0.16, 0.44, 0.94, -0.15, "#a08050 r0.8", turn=[0, 0, 20])]
    for i, x in enumerate((-0.52, 0.12, 0.62)): # Finished ones, on the shelf below.
        y = 0.25
        out.append(lathe([[0, 0], [0.06, 0], [0.066, 0.02], [0.066, 0.2], [0.03, 0.25], [0.02, 0.3], [0.024, 0.32], [0, 0.32]], x, y - 0.09, 0.05, "#bcd6cc r0.05 a0.25", turn=[0, 0, -90], sides=18))
        out += [b(0.09, 0.05, 0.04, x - 0.03, y + 0.035, 0.05, "#0e0e12 r0.3"), b(0.05, 0.035, 0.03, x + 0.05, y + 0.035, 0.05, "#14100e r0.5"), b(0.2, 0.008, 0.08, x, y + 0.02, 0.05, "#3a3226 r1")]
    for i in range(16):
        out.append(b(0.02 + 0.01 * (i % 3), 0.002, 0.008, -0.1 + math.sin(i * 7.0) * 0.6, 0.9, 0.12 + math.cos(i * 5.0) * 0.12, "#c8a878 r0.9", turn=[0, i * 47, 0]))
    return out


def bottle_stand():
    out = [b(0.42, 0.018, 0.12, 0, 0, 0, WOOD, r=0.005)]
    for x in (-0.14, 0.1):
        out.append(prism([[-0.06, 0], [0.06, 0], [0.06, 0.06], [0.035, 0.035], [0, 0.026], [-0.035, 0.035], [-0.06, 0.06]], 0.02, x, 0.018, 0, WOOD, turn=[0, 90, 0]))
    return out


def horse():
    out = []
    dapple, mane = "#b8b0a0 r0.7", "#4a3a2c r0.95"
    for x in (-0.15, 0.15):
        out.append(tube([[x, 0.12, -0.55], [x, 0.04, -0.35], [x, 0.015, -0.1], [x, 0.015, 0.12], [x, 0.04, 0.37], [x, 0.12, 0.57]], 0.022, "#7a2a30 r0.5"))
    out += [b(0.34, 0.03, 0.06, 0, 0.05, z, "#7a2a30 r0.5") for z in (-0.33, 0.35)]
    out.append(sph(0.26, 0.28, 0.62, 0, 0.5, 0, dapple))
    for x in (-0.09, 0.09):
        out.append(tube([[x, 0.6, 0.2], [x * 1.4, 0.34, 0.34], [x * 1.6, 0.07, 0.4]], 0.035, dapple))
        out.append(tube([[x, 0.6, -0.2], [x * 1.4, 0.34, -0.3], [x * 1.6, 0.07, -0.38]], 0.038, dapple))
    out += [tube([[0, 0.66, 0.2], [0, 0.84, 0.33], [0, 0.96, 0.38]], 0.075, dapple), tube([[0, 0.98, 0.36], [0, 0.94, 0.5], [0, 0.88, 0.58]], 0.055, dapple)]
    out += [prism([[-0.02, 0], [0.02, 0], [0, 0.08]], 0.02, x, 1.02, 0.34, dapple) for x in (-0.035, 0.035)]
    out += [sph(0.02, 0.02, 0.02, x, 0.97, 0.45, "#0c0a08 r0.1", sides=8) for x in (-0.052, 0.052)]
    out.append(tube([[0, 1.03, 0.33], [0, 0.94, 0.24], [0, 0.78, 0.14]], 0.03, mane))
    out.append(tube([[0, 0.6, -0.3], [0, 0.56, -0.42], [0, 0.36, -0.46]], 0.028, mane))
    out += [b(0.22, 0.04, 0.24, 0, 0.76, -0.01, "#5a2420 r0.6", r=0.018), b(0.2, 0.08, 0.04, 0, 0.77, -0.12, "#5a2420 r0.6", r=0.015)]
    out.append(cyl(0.022, 0.3, 0, 0.86, 0.33, "#7a2a30 r0.5", turn=[0, 0, 90]))
    out.append(hit(0.42, 0.9, 1.1, 0, 0, 0))
    return out


def chimney():
    out = [s(1.3, 3.3, 0.8, 0, 0, 0, "haunted_brick"), b(1.38, 0.1, 0.88, 0, 0, 0, "haunted_brick"), b(1.36, 0.08, 0.86, 0, 2.6, 0, "haunted_brick")]
    out += [cyl(0.2, 0.03, 0.36, 2.1, 0.4, IRON, turn=[90, 0, 0]), cyl(0.05, 0.03, 0.36, 2.175, 0.42, BRASS, turn=[90, 0, 0])]
    return out


def gear(models, boxes, name, x, y, z, w, h, d, yaw=0, scale=None, only=None, solid=True):
    """A stacked piece: the model, and something solid its size."""
    models.append(model(name, x, y, z, yaw, scale, only))
    if solid and y < 1.6:
        turned = abs(yaw) % 180 > 45
        boxes.append(hit(d if turned else w, h, w if turned else d, x, y, z))


def stack_front():
    """The north side of the maze, seen from the lane."""
    m, q = [], []
    gear(m, q, "GothicCommode_01", -1.35, 0, 0, 1.2, 1.21, 0.58, 180)
    gear(m, q, "vintage_wooden_drawer_01", 0.2, 0, 0.02, 1.7, 1.09, 0.88, 4)
    gear(m, q, "ClassicNightstand_01", 1.4, 0, -0.1, 0.56, 0.7, 0.42, 175)
    gear(m, q, "ClassicNightstand_01", 1.42, 0.7, -0.08, 0.56, 0.7, 0.42, 12)
    gear(m, q, "wooden_table_02", 0.15, 1.09, 0, 1.14, 0.8, 0.7, 3)
    q += ladder_back(-1.45, 1.21, 0, 200) + [hit(0.46, 1.0, 0.46, -1.45, 1.21, 0)]
    gear(m, q, "GreenChair_01", 0.0, 1.89, 0, 0.7, 1.0, 0.7, -14, solid=False)
    gear(m, q, "wooden_crate_01", -0.95, 1.21, 0.05, 0.8, 0.34, 0.4, 30, 0.9, solid=False)
    gear(m, q, "wooden_bucket_01", 1.42, 1.4, -0.08, 0.3, 0.5, 0.3, 40, solid=False)
    q.append(hit(3.5, 1.0, 0.7, 0, 1.09, 0))
    q += [b(0.03, 1.9, 0.09, -0.55, 0, 0.5, WOOD, turn=[-11, 0, 6]), b(0.6, 0.9, 0.03, 0.9, 1.0, 0.42, "#6a5a48 r0.9", turn=[-8, 0, 3])]
    return q, m


def stack_back():
    """The south side, up to the ceiling."""
    m, q = [], []
    gear(m, q, "GothicCabinet_01", -0.95, 0, 0.0, 1.72, 2.36, 0.9, 0, 0.98)
    gear(m, q, "vintage_wooden_drawer_01", 0.85, 0, 0.0, 1.7, 1.09, 0.88, 0)
    gear(m, q, "ArmChair_01", 0.45, 1.09, 0.05, 0.84, 1.06, 0.8, 20)
    q += ladder_back(1.3, 1.09, 0.05, -20) + [hit(0.46, 1.0, 0.46, 1.3, 1.09, 0.05)]
    gear(m, q, "Ottoman_01", 0.45, 2.1, 0.02, 0.88, 0.6, 0.6, 10, solid=False)
    gear(m, q, "wooden_crate_01", -1.0, 2.33, 0.0, 0.8, 0.34, 0.4, 5, solid=False)
    return q, m


def side_stack():
    m, q = [], []
    gear(m, q, "wine_barrel_01", 0, 0, 0, 0.74, 0.87, 0.74, 20)
    gear(m, q, "wooden_crate_01", 0.03, 0.87, 0, 0.8, 0.34, 0.4, 35)
    q += [bottle(0.05, 1.21, 0.02, 0.26, 0.05, "#3a5a4a r0.1 a0.6"), bottle(-0.12, 1.21, -0.03, 0.2, 0.04, "#5a3a1a r0.1 a0.75")]
    return q, m


def den():
    """Somebody small's den: a tent of blankets over two chairs, a cushion, and a biscuit tin."""
    out = []
    for i, (x, tilt, c) in enumerate(((-0.42, 28, "#5a3a44 r0.95"), (0.42, -28, "#3e4a5a r0.95"))):
        out.append(b(0.016, 1.25, 1.2, x, 0.02, 0, c, r=0.007, turn=[0, 0, -tilt]))
        for k in range(20): # A patchwork, sewn by somebody patient.
            up, along = 0.13 + 0.25 * (k // 4), -0.45 + 0.3 * (k % 4)
            lean = math.radians(tilt)
            mid = 0.645 + (up - 0.625) * math.cos(lean) - 0.1
            out.append(b(0.022, 0.2, 0.25, x + (up - 0.625) * math.sin(lean), mid, along, ("#6a4a3c r1", "#4a5a4c r1", "#7a6a48 r1", "#4a3850 r1", "#3c4c62 r1", "#6c3a3a r1")[(k * 5 + k // 4 + i) % 6], r=0.008, turn=[0, 0, -tilt]))
    out += [cyl(0.03, 1.4, 0, 1.13, 0, WOOD, turn=[90, 0, 0])]
    for z in (-0.6, 0.6):
        out.append(cyl(0.035, 1.16, 0, 0, z, WOOD))
    out += [b(0.52, 0.09, 0.52, 0, 0.01, -0.1, "haunted_velvet_plum", r=0.04), cyl(0.18, 0.07, 0.18, 0.02, 0.36, "#8a3a2a r0.35 m0.4"), cyl(0.186, 0.02, 0.36, 0.0, 0.46, "#8a3a2a r0.35 m0.4", turn=[0, 0, 12])]
    out += [cyl(0.05, 0.008, 0.18 + 0.03 * math.sin(k * 2), 0.09 + k * 0.004, 0.36 + 0.03 * math.cos(k * 2), "#b8864a r0.9") for k in range(4)]
    out += [hit(0.1, 1.1, 1.2, -0.5, 0, 0), hit(0.1, 1.1, 1.2, 0.5, 0, 0)]
    return out


def crates():
    m, q = [], []
    gear(m, q, "wooden_crate_01", 0, 0, 0, 0.8, 0.34, 0.4)
    gear(m, q, "wooden_crate_01", 0.06, 0.34, 0.02, 0.8, 0.34, 0.4, 8)
    for i in range(6): # Rolled plans.
        q.append(cyl(0.045, 0.7 + 0.05 * (i % 3), 0.55 + 0.05 * (i % 2), 0, -0.12 + i * 0.05, "#c8b890 r0.9", turn=[4 * (i % 3), 0, 8 - i]))
    q.append(hit(0.2, 0.7, 0.36, 0.56, 0, 0))
    return q, m


def carton(w, h, d):
    return [s(w, h, d, 0, 0, 0, "#8a7252 r0.95"), b(w + 0.01, 0.05, d + 0.01, 0, h - 0.05, 0, "#7a6448 r0.95"), tube([[-w / 2 - 0.006, h + 0.002, 0], [w / 2 + 0.006, h + 0.002, 0]], 0.004, "#c8b890 r0.9"), tube([[0, h + 0.003, -d / 2 - 0.006], [0, h + 0.003, d / 2 + 0.006]], 0.004, "#c8b890 r0.9")]


PROPS = {
    "haunted_attic_timber": prop(timber()),
    "haunted_attic_trunk": prop(trunk(), script="haunted/attic/trunk"),
    "haunted_attic_mirror": prop(mirror(), script="haunted/attic/mirror"),
    "haunted_attic_phono_table": prop(phono_table()),
    "haunted_attic_phonograph": prop([], script="haunted/attic/phonograph"),
    "haunted_attic_moths": prop(moth_case(), script="haunted/attic/moths"),
    "haunted_attic_mutoscope": prop(mutoscope(), script="haunted/attic/mutoscope"),
    "haunted_attic_bench": prop(bench()),
    "haunted_attic_bottle": prop(bottle_stand(), script="haunted/attic/bottle"),
    "haunted_attic_cover": prop([], script="haunted/attic/dust_cover"),
    "haunted_attic_cover_horse": prop(horse(), script="haunted/attic/dust_cover"),
    "haunted_attic_cover_chair": prop([hit(0.66, 0.5, 0.62, 0, 0, 0)], [model("GreenChair_01")], script="haunted/attic/dust_cover", seats=[{"at": [0, 0.47, 0.02], "size": [0.66, 1.0, 0.62]}]),
    "haunted_attic_cover_statue": prop([hit(1.0, 1.7, 1.0, 0, 0, 0)], [model("gothic_statue", 0.03, 0, 0.28)], script="haunted/attic/dust_cover"),
    "haunted_attic_gown": prop([lathe([[0, 0], [0.2, 0], [0.2, 0.02], [0.03, 0.05], [0.022, 0.3], [0.022, 0.9], [0, 0.9]], 0, 0, 0, WOOD), hit(0.6, 1.6, 0.6, 0, 0, 0)], script="haunted/attic/gown"),
    "haunted_attic_chimney": prop(chimney(), script="haunted/attic/chimney"),
    "haunted_attic_eaves": prop([b(0.05, 1.0, 0.07, x, 0, 0.0, WOOD) for x in (-0.4, 0.4)] + [b(0.86, 0.05, 0.07, 0, 0.98, 0, WOOD), b(0.86, 0.09, 0.09, 0, 0, 0, WOOD), b(0.8, 0.02, 0.4, 0, 0.09, -0.24, BOARDS), b(0.8, 1.0, 0.02, 0, 0, -0.46, "#0a0807 r1")], script="haunted/attic/eaves"),
    "haunted_attic_rocker": prop([hit(0.6, 0.45, 0.7, 0, 0, 0.05)], script="haunted/attic/rocker", seats=[{"at": [0, 0.42, 0.05], "size": [0.62, 1.05, 0.8]}]),
    "haunted_attic_rope": prop([], script="haunted/attic/rope"),
    "haunted_attic_daybed": prop([hit(1.96, 0.45, 0.84, 0, 0, -0.03), b(0.5, 0.12, 0.34, -0.66, 0.5, 0.0, "#d8d0bc r0.95", r=0.05), b(1.3, 0.03, 0.74, 0.3, 0.47, 0.0, "#6a5a4a r1", r=0.012)], [model("vintage_day_bed")], seats=[{"at": [0.2, 0.5, 0.0], "size": [1.6, 0.9, 0.8]}]),
    "haunted_attic_nightstand": prop([hit(0.56, 0.7, 0.42, 0, 0, 0)], [model("ClassicNightstand_01")]),
    "haunted_attic_chair": prop([hit(0.66, 0.48, 0.62, 0, 0, 0), hit(0.66, 1.0, 0.16, 0, 0, -0.26)], [model("GreenChair_01")], seats=[{"at": [0, 0.47, 0.02], "size": [0.68, 1.05, 0.66]}]),
    "haunted_attic_stool": prop([hit(0.36, 0.44, 0.36, 0, 0, 0)], [model("wooden_stool_01")], seats=[{"at": [0, 0.44, 0], "size": [0.42, 0.6, 0.42]}]),
    "haunted_attic_rug": prop(rug(2.4, 1.8, "haunted_velvet_plum")),
    "haunted_attic_web": prop(web()),
    "haunted_attic_lamp": prop([], script="haunted/attic/lamp"),
    "haunted_attic_dust": prop([], script="haunted/attic/dust"),
    "haunted_attic_den": prop(den()),
    "haunted_attic_box": prop(carton(0.5, 0.36, 0.4)),
    "haunted_attic_box_small": prop(carton(0.34, 0.24, 0.3)),
}
for name, made in (("front", stack_front()), ("back", stack_back()), ("side", side_stack()), ("crates", crates())):
    PROPS["haunted_attic_stack_" + name] = prop(made[0], made[1])


def P3(*a, **k):
    return on(ATTIC, P(*a, **k))[0]


PLACED = [
    P3("attic_timber", "haunted_attic_timber", 0, 0),
    P3("attic_eaves", "haunted_attic_eaves", -5.4, 1.855),
    # A dressing corner.
    P3("attic_trunk_costumes", "haunted_attic_trunk", -3.75, 2.4, holds="costumes"),
    P3("attic_mirror", "haunted_attic_mirror", -2.45, 2.75, -14, y=1.09, wide=0.78, high=1.38, reach=4.0),
    P3("attic_gown", "haunted_attic_gown", -7.0, 2.65, 12),
    # Listening.
    P3("attic_phono_table", "haunted_attic_phono_table", -9.3, 2.35),
    P3("attic_phonograph", "haunted_attic_phonograph", -9.3, 2.35, y=0.72),
    P3("attic_listening_rug", "haunted_attic_rug", -9.6, 3.5),
    P3("attic_listening_chair", "haunted_attic_chair", -10.9, 3.3, 75),
    # Josiah's bench, the peep show and the moths.
    P3("attic_mutoscope", "haunted_attic_mutoscope", 2.25, 2.35),
    P3("attic_bench", "haunted_attic_bench", 3.95, 2.3),
    P3("attic_bottle", "haunted_attic_bottle", 3.95, 2.38, y=0.9),
    P3("attic_bench_stool", "haunted_attic_stool", 4.55, 3.1),
    P3("attic_bench_page", "document", 3.3, 2.45, 12, y=0.905, text="haunted_attic/bottle"),
    P3("attic_moths", "haunted_attic_moths", 6.35, 2.35),
    P3("attic_moths_note", "document", 7.55, 1.93, 0, y=1.25, text="haunted_attic/moths", standing=True, fixed=True),
    # Dust sheets.
    P3("attic_cover_horse", "haunted_attic_cover_horse", 2.2, 7.9, 160, what="horse", covers=[0.56, 1.14, 1.3], falls_to=[0.62, 0, 0.55]),
    P3("attic_cover_statue", "haunted_attic_cover_statue", 4.1, 8.2, 180, what="statue", covers=[1.25, 1.86, 1.15], falls_to=[0.4, 0, 0.95]),
    P3("attic_cover_chair", "haunted_attic_cover_chair", 5.95, 8.2, 190, what="chair", covers=[0.86, 1.16, 0.84], falls_to=[-0.7, 0, 0.3]),
    P3("attic_cover_nothing", "haunted_attic_cover", 3.3, 6.75, 170, what="nothing", covers=[0.52, 1.52, 0.42], falls_to=[0, 0, 0],
        haunts=[[3.3, 6.75], [1.9, 6.6], [7.3, 6.9], [-1.65, 8.4], [10.6, 2.6], [-4.4, 4.0], [7.4, 3.6], [-9.4, 7.3], [11.2, -3.0]]),
    # Mr. Crewe, who walked at night.
    P3("attic_daybed", "haunted_attic_daybed", 10.55, 8.35, 180),
    P3("attic_rope", "haunted_attic_rope", 9.5, 7.95, to=[-1.35, 0.88]),
    P3("attic_nightstand", "haunted_attic_nightstand", 11.62, 7.3, -90),
    P3("attic_rope_book", "document", 11.6, 7.42, -80, y=0.705, text="haunted_attic/rope_book"),
    P3("attic_rope_candle", "haunted_house_candle", 11.65, 7.12, y=0.7, height=0.08),
    P3("attic_rope_label", "document", 9.5, 7.86, 180, y=0.62, text="haunted_attic/rope", standing=True),
    # The passage behind the stairs.
    P3("attic_rocker", "haunted_attic_rocker", 11.1, -4.1, -20),
    P3("attic_trunk_letters", "haunted_attic_trunk", 11.5, -2.35, -90, holds="letters", hide="#3a3a2c r0.7"),
    P3("attic_trunk_nest", "haunted_attic_trunk", 11.5, -0.6, -90, holds="nest", hide="#5a3a22 r0.7"),
    P3("attic_boxes_a", "haunted_attic_box", 11.55, 0.65, -84),
    P3("attic_boxes_b", "haunted_attic_box_small", 11.6, 0.62, -100, y=0.36),
    P3("attic_boxes_c", "haunted_attic_box_small", 11.55, 1.2, -70),
    P3("attic_trunk_keepsakes", "haunted_attic_trunk", 7.55, 8.5, 180, holds="keepsakes", hide="#2c2a34 r0.7"),
    # The maze, with a den in it.
    P3("attic_stack_front", "haunted_attic_stack_front", -7.0, 6.75),
    P3("attic_stack_back", "haunted_attic_stack_back", -7.75, 8.42, 180),
    P3("attic_stack_side", "haunted_attic_stack_side", -11.45, 6.6),
    P3("attic_den", "haunted_attic_den", -11.15, 8.1, 90),
    P3("attic_den_candle", "haunted_house_candle", -10.75, 8.55, height=0.05),
    P3("attic_trunk_moon", "haunted_attic_trunk", -5.35, 8.5, 180, holds="moon", hide="#26303e r0.7"),
    P3("attic_chimney", "haunted_attic_chimney", -2.75, 8.0, 180),
    P3("attic_crates", "haunted_attic_stack_crates", -7.9, 2.35),
    P3("attic_box_low", "haunted_attic_box", 7.45, 2.3, 8),
    # Lamps, dust and webs.
    P3("attic_lamp_west", "haunted_attic_lamp", -6.6, 4.9, y=3.3, drop=1.15, sort="oil", shines=True, energy=0.9),
    P3("attic_lamp_east", "haunted_attic_lamp", 5.2, 5.0, y=3.3, drop=1.15, sort="oil", shines=True, energy=0.9),
    P3("attic_lamp_maze", "haunted_attic_lamp", -8.9, 7.75, y=3.3, drop=1.2, sort="bulb"),
    P3("attic_lamp_stairs", "haunted_attic_lamp", 10.9, -1.6, y=3.3, drop=1.1, sort="bulb"),
    P3("attic_lamp_bench", "haunted_attic_lamp", 4.0, 3.5, y=3.3, drop=1.35, sort="bulb"),
    P3("attic_lamp_sheets", "haunted_attic_lamp", 7.6, 7.3, y=3.3, drop=1.1, sort="bulb", lit=False),
    P3("attic_dust_west", "haunted_attic_dust", -6.6, 4.9, y=1.8, size=[5, 2.2, 3]),
    P3("attic_dust_east", "haunted_attic_dust", 5.2, 5.0, y=1.8, size=[5, 2.2, 3]),
    P3("attic_web_1", "haunted_attic_web", -11.86, 8.86, 0, y=2.25),
    P3("attic_web_2", "haunted_attic_web", 11.86, 8.84, 180, y=2.28),
    P3("attic_web_3", "haunted_attic_web", 11.84, -4.88, 180, y=2.28),
    P3("attic_web_4", "haunted_attic_web", -4.5, 6.05, 0, y=1.88),
    P3("attic_web_5", "haunted_attic_web", 4.5, 6.04, 180, y=1.88),
]
GLOW = "#ffb469"
LIGHTS = on(ATTIC,
    Lt("attic_light_west", -6.6, 4.9, 2.1, e=0.74, r=6.5, c=GLOW, panel=False), Lt("attic_light_east", 5.2, 5.0, 2.1, e=0.74, r=6.5, c=GLOW, panel=False),
    Lt("attic_light_maze", -8.9, 7.75, 2.1, e=0.54, r=4.5, c=GLOW, panel=False), Lt("attic_light_stairs", 10.9, -1.6, 2.2, e=0.61, r=5.5, c=GLOW, panel=False),
    Lt("attic_light_bench", 4.0, 3.5, 1.95, e=0.47, r=4.0, c=GLOW, panel=False), Lt("attic_light_door", 0, 3.0, 2.6, e=0.41, r=5.0, c=GLOW, panel=False),
    Lt("attic_light_bed", 11.5, 7.2, 1.1, e=0.34, r=3.5, c=GLOW, panel=False),
)


def view(name, x, z, yaw, y=1.65, pitch=-4):
    return {"name": "haunted_attic_" + name, "level": 68, "at": [x, y, z], "yaw": yaw, "pitch": pitch}


VIEWS = [view("west", 0.4, 5.2, 82), view("east", -0.4, 5.2, -100), view("sheets", 6.6, 5.6, 140), view("trunks", 10.9, 2.2, 0)]
