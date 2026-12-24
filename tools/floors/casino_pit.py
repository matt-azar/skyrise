"""The pit of the Desert Comet on level 61: craps, roulette, three blackjack tables, a birdcage,
the pit boss's stand, and the table that is kept for Ivy.

The tables stand around the pit with their players outside it. Heights of the cloths are in the
scripts too (TOP), and the pictures on them come from tools/casino/pit_layouts.py.
"""
from casino_kit import *

BLACK, DARK = "#1a171b r0.4", "#2a1a12 r0.5"
SCRIPT = "casino/pit_"


def slab(points, height, x, y, z, material, solid=False):
    """A plan outline of [x, z] points, standing `height` tall from y."""
    shape = prism([[p[0], -p[1]] for p in points], height, x, y, z, material, turn=[-90, 0, 0], solid=solid)
    tall = max(0.001, *(-p[1] for p in points))
    shape["at"] = [rn(x), rn(y + height / 2 - tall / 2), rn(z - tall / 2)]
    shape["size"][1] = rn(tall)
    return shape


def lying(dia, long, x, y, z, material):
    """A cylinder lying along z, with y its lowest point."""
    return cyl(dia, long, x, y + dia / 2 - long / 2, z, material, turn=[90, 0, 0])


def chip_bank(x, y, z, count=8, long=0.15):
    """A dealer's tray with rows of chips."""
    wide = count * 0.046 + 0.03
    colors = ["#1a1a20 r0.4", "#1d6b45 r0.4", "#a8242c r0.4", "#e6dcc0 r0.4"]
    return [b(wide, 0.02, long + 0.03, x, y, z, BRASS), *[lying(0.042, long - 0.03 * (i % 3), x - wide / 2 + 0.038 + i * 0.046, y + 0.004, z + 0.008 * (i % 3), colors[i * 4 // count]) for i in range(count)]]


def grille(x, y, z, turn=None):
    """Lena's brass grille, a rounded plate with slots, facing +Z."""
    return [b(0.17, 0.1, 0.02, x, y, z, BRASS, r=0.009), *[b(0.12, 0.006, 0.004, x, y + 0.022 + i * 0.013, z + 0.0095, BLACK) for i in range(5)]]


def blackjack(vinyl, body, shoe):
    top = 0.92
    edge = [[-0.97, -0.53], [0.97, -0.53]] + [[0.97 * math.cos(math.pi * i / 24), -0.28 + 0.82 * math.sin(math.pi * i / 24)] for i in range(25)]
    apron = [[p[0] * 0.86, -0.53 + (p[1] + 0.53) * 0.8] for p in edge]
    boxes = [
        slab(edge, 0.05, 0, top - 0.05, 0, WALNUT),
        slab(apron, 0.14, 0, top - 0.19, 0, body), slab([[p[0] * 1.004, p[1]] for p in apron], 0.018, 0, top - 0.2, 0.002, BRASS),
        tube([[0.95 * math.cos(math.pi * i / 24), 0, -0.28 + 0.8 * math.sin(math.pi * i / 24)] for i in range(25)], 0.043, vinyl, 0, top, 0, sides=10),
        b(0.09, 0.05, 0.25, -0.95, top - 0.02, -0.4, vinyl, r=0.02), b(0.09, 0.05, 0.25, 0.95, top - 0.02, -0.4, vinyl, r=0.02),
        lathe([[0.3, 0], [0.3, 0.02], [0.1, 0.07], [0.075, 0.14], [0.075, 0.6], [0.16, 0.74]], 0, 0, -0.06, WALNUT, sides=20), lathe([[0.31, 0], [0.31, 0.012], [0.28, 0.02]], 0, 0, -0.06, BRASS, sides=20),
        tube([[0.36 * math.cos(math.tau * i / 20), 0, 0.36 * math.sin(math.tau * i / 20)] for i in range(21)], 0.013, BRASS, 0, 0.24, -0.06, sides=6), # Foot ring
        *[tube([[0.07 * math.cos(a), 0, 0.07 * math.sin(a)], [0.36 * math.cos(a), 0, 0.36 * math.sin(a)]], 0.009, BRASS, 0, 0.24, -0.06, sides=6) for a in (0.8, 2.35, 3.9, 5.5)],
        hit(1.86, 0.98, 0.7, 0, 0, -0.18), hit(1.2, 0.98, 0.32, 0, 0, 0.33),
        *chip_bank(0, top + 0.002, -0.42, 9), *grille(0.0, top + 0.03, -0.525),
        b(0.1, 0.004, 0.13, -0.72, top + 0.002, -0.24, BRASS), *[b(0.004, 0.05, 0.12, -0.72 + q * 0.046, top + 0.002, -0.24, "#7e1f27 r0.2") for q in (-1, 1)],
        starburst(0.09, 0.01, 0, 0.73, 0.555 * 0.8 - 0.4, BRASS),
    ]
    if shoe:
        boxes += [b(0.12, 0.075, 0.24, 0.7, top + 0.002, -0.3, BLACK, r=0.012, turn=[0, -14, 0]), b(0.122, 0.01, 0.2, 0.7, top + 0.06, -0.3, BRASS, turn=[0, -14, 0]), b(0.08, 0.03, 0.02, 0.668, top + 0.004, -0.173, "#efe6d0 r0.6", turn=[0, -14, 0])]
    else:
        boxes += [b(0.1, 0.004, 0.13, 0.66, top + 0.002, -0.24, BRASS), b(0.074, 0.03, 0.103, 0.66, top + 0.006, -0.24, "#efe6d0 r0.6")]
    return boxes


def craps():
    top, rail_, w, d, t = 0.72, 1.01, 1.6, 0.56, 0.15
    ox, oz = w + t / 2, d + t / 2
    boxes = [
        b(2 * w + 0.02, 0.06, 2 * d + 0.02, 0, top - 0.06, 0, "casino_felt_green"),
        *[b(2 * w, rail_ - 0.46, t, 0, 0.46, q * oz, WALNUT) for q in (-1, 1)], *[b(t, rail_ - 0.46, 2 * d, q * ox, 0.46, 0, WALNUT) for q in (-1, 1)],
        *[cyl(t, rail_ - 0.46, p * ox, 0.46, q * oz, WALNUT) for p in (-1, 1) for q in (-1, 1)],
        # The rubber lining, and the brass bands around the outside
        *[b(2 * w, rail_ - top - 0.02, 0.004, 0, top, q * (d - 0.001), "#164e37 r0.85") for q in (-1, 1)], *[b(0.004, rail_ - top - 0.02, 2 * d, q * (w - 0.001), top, 0, "#164e37 r0.85") for q in (-1, 1)],
        *[b(2 * w + 0.1, 0.02, 0.008, 0, y, q * (d + t + 0.002), BRASS) for q in (-1, 1) for y in (0.5, 0.94)], *[b(0.008, 0.02, 2 * d + 0.1, q * (w + t + 0.002), y, 0, BRASS) for q in (-1, 1) for y in (0.5, 0.94)],
        b(2 * w + 0.2, 0.1, 2 * d + 0.2, 0, 0.4, 0, DARK),
        # Padding on the rim, with a groove for chips between
        *[b(2 * w + 0.06, 0.03, 0.05, 0, rail_, q * (d + a), VINYL["red"], r=0.014) for q in (-1, 1) for a in (0.024, 0.128)], *[b(0.05, 0.03, 2 * d + 0.06, q * (w + a), rail_, 0, VINYL["red"], r=0.014) for q in (-1, 1) for a in (0.024, 0.128)],
        *[cyl(0.17, 0.03, p * ox, rail_, q * oz, VINYL["red"]) for p in (-1, 1) for q in (-1, 1)],
        # A shelf for glasses, and the dealers' bank on the far side
        b(2 * w - 0.3, 0.018, 0.12, 0, 0.8, d + t + 0.06, WALNUT, r=0.006), b(2 * w - 0.3, 0.012, 0.006, 0, 0.803, d + t + 0.122, BRASS),
        b(1.5, 0.03, 0.24, 0, 0.9, -d - t - 0.12, WALNUT, r=0.01), *chip_bank(-0.36, 0.93, -d - t - 0.12, 14), *chip_bank(0.36, 0.93, -d - t - 0.12, 14), *grille(0, 0.94, -d - t - 0.05),
        hit(2 * (w + t), 1.04, 2 * (d + t), 0, 0, 0), hit(1.5, 0.95, 0.24, 0, 0, -d - t - 0.12),
        # A cane stick for the dice, which moves by itself when it has to
        tube([[-0.55, 0, 0], [0.4, 0.004, 0.03]], 0.007, "#b98a4d r0.4", 0.9, rail_ + 0.034, -d - 0.076, sides=6),
    ]
    for x in (-1.45, 0, 1.45):
        for z in (-0.5, 0.5):
            boxes += [lathe([[0.05, 0], [0.055, 0.03], [0.045, 0.06], [0.07, 0.2], [0.075, 0.3], [0.05, 0.36], [0.08, 0.41]], x, 0, z, WALNUT, sides=14), lathe([[0.056, 0], [0.06, 0.03], [0.05, 0.05]], x, 0, z, BRASS, sides=14)]
    for q in (-1, 1):
        boxes += [starburst(0.13, 0.012, x, 0.59, d + t + 0.003, BRASS) for x in (q * 1.1, q * 0.0)][: 2 if q > 0 else 1]
    return boxes


def roulette():
    top, w, d = 0.86, 1.38, 0.58
    bowl = [[0.40, 0], [0.445, 0.02], [0.445, 0.086], [0.43, 0.096], [0.402, 0.092], [0.386, 0.07], [0.34, 0.046], [0.332, 0.03]]
    return [
        b(2 * w, 0.05, 2 * d, 0, top - 0.05, 0, WALNUT, r=0.02),
        b(2 * w - 0.16, 0.16, 2 * d - 0.16, 0, top - 0.21, 0, "#7c1e26 r0.4"), b(2 * w - 0.15, 0.018, 2 * d - 0.15, 0, top - 0.215, 0, BRASS),
        tube([[-0.36, 0, d - 0.015], [w - 0.02, 0, d - 0.015], [w - 0.02, 0, -d + 0.015], [-0.36, 0, -d + 0.015]], 0.032, VINYL["teal"], 0, top + 0.004, 0, sides=10),
        *[p for x in (-1.15, 1.15) for z in (-0.4, 0.4) for p in (tube([[x, 0.66, z], [x * 1.07, 0.05, z * 1.15]], 0.032, WALNUT, sides=10), cyl(0.05, 0.05, x * 1.075, 0, z * 1.16, BRASS))],
        lathe(bowl, -0.86, top, 0, "pent_walnut", sides=48), cyl(0.68, 0.018, -0.86, top, 0, DARK), lathe([[0.447, 0], [0.45, 0.012], [0.447, 0.02]], -0.86, top + 0.066, 0, BRASS, sides=48),
        # The board of last results, on its post
        cyl(0.03, 0.35, -1.13, top, -0.45, BRASS), b(0.3, 0.9, 0.05, -1.13, 1.17, -0.45, BRASS, r=0.018), b(0.26, 0.86, 0.02, -1.13, 1.19, -0.425, "#14121c r0.3", r=0.006),
        starburst(0.1, 0.012, -1.13, 2.05, -0.45, "#ffb23a g1.4"),
        *chip_bank(0.3, top + 0.002, -0.46, 14, 0.13), *grille(0.86, top + 0.002, -0.5),
        hit(2 * w, 0.92, 2 * d, 0, 0, 0), hit(0.3, 0.9, 0.06, -1.13, 1.17, -0.45),
    ]


def birdcage():
    top = 0.9
    return [
        b(1.12, 0.04, 0.78, 0, top - 0.04, 0, WALNUT, r=0.015), b(1.0, 0.08, 0.66, 0, top - 0.12, 0, "#7c1e26 r0.4"), *splayed_legs(1.04, 0.7, top - 0.1),
        *[tube([[q * 0.19, 0, 0], [q * 0.19, 0.42, 0], [q * 0.15, 0.42, 0]], 0.012, BRASS, 0, top - 0.02, -0.2, sides=8) for q in (-1, 1)],
        *[tube([[q * 0.02, 0, 0], [q * 0.19, 0, 0]], 0.006, BRASS, 0, top + 0.36, -0.2, sides=6) for q in (-1, 1)],
        *[cyl(0.09, 0.015, q * 0.19, top, -0.2, BRASS) for q in (-1, 1)], tube([[0.19, 0, 0], [0.25, 0, 0], [0.25, -0.06, 0]], 0.007, BRASS, 0, top + 0.36, -0.2, sides=6), sph(0.03, 0.03, 0.03, 0.25, top + 0.28, -0.2, BLACK),
        *grille(0.41, top, -0.26), hit(1.12, 0.95, 0.78, 0, 0, 0),
    ]


def stand():
    return [
        b(1.16, 0.05, 0.62, 0, 0, 0, DARK), b(1.1, 0.8, 0.5, 0, 0.05, -0.02, WALNUT), b(1.1, 0.2, 0.44, 0, 0.85, -0.05, DARK), *[b(0.17, 0.2, 0.06, q * 0.465, 0.85, 0.2, WALNUT) for q in (-1, 1)], b(0.76, 0.045, 0.06, 0, 1.0, 0.2, WALNUT),
        b(1.2, 0.035, 0.62, 0, 1.05, 0, WALNUT, r=0.012), b(1.1, 0.02, 0.012, 0, 0.8, 0.236, BRASS), b(1.1, 0.02, 0.012, 0, 0.1, 0.236, BRASS),
        starburst(0.2, 0.014, 0, 0.28, 0.236, BRASS),
        b(1.0, 0.62, 0.05, 0, 1.085, -0.29, WALNUT, r=0.015), b(0.9, 0.24, 0.012, 0, 1.235, -0.268, CREAM, r=0.004),
        b(0.9, 0.2, 0.012, 0, 1.485, -0.268, "#20302c r0.9"), b(0.92, 0.012, 0.03, 0, 1.475, -0.26, BRASS), b(0.92, 0.012, 0.02, 0, 1.69, -0.265, BRASS),
        *grille(0.36, 1.31, -0.258), *[cyl(0.012, 0.008, x, 1.241, -0.258, BULB if x < 0.2 else NEON_RED, turn=[90, 0, 0]) for x in (-0.38, -0.2, -0.02, 0.16)],
        hit(1.16, 1.08, 0.56, 0, 0, -0.04), hit(1.0, 0.6, 0.06, 0, 1.08, -0.29),
        # A stand lamp with a green shade
        cyl(0.1, 0.012, -0.5, 1.085, -0.14, BRASS), cyl(0.012, 0.3, -0.5, 1.09, -0.14, BRASS), lathe([[0.1, 0], [0.095, 0.03], [0.06, 0.08], [0.02, 0.095]], -0.5, 1.36, -0.12, "#1d6b45 r0.2"), cyl(0.12, 0.004, -0.5, 1.362, -0.12, "#ffe0ae g1.4"),
    ]


def ivy():
    top = 0.78
    ring = [[0.52 * math.cos(math.tau * i / 32), 0.4 * math.sin(math.tau * i / 32)] for i in range(32)]
    return [
        slab(ring, 0.035, 0, top - 0.035, 0, WALNUT), slab([[x * 0.93, z * 0.92] for x, z in ring], 0.003, 0, top - 0.001, 0, "casino_felt_night"),
        tube([[x * 0.965, 0, z * 0.96] for x, z in ring + ring[:1]], 0.012, BRASS, 0, top, 0, sides=6), *splayed_legs(0.72, 0.56, top - 0.03), hit(0.94, 0.8, 0.72, 0, 0, 0),
        *grille(0, top, -0.33),
        # A gimlet that is always fresh
        lathe([[0.03, 0], [0.004, 0.006], [0.004, 0.06], [0.03, 0.09], [0.042, 0.12]], 0.33, top + 0.002, 0.04, "#dfe8e4 r0.1 a0.35", sides=16), lathe([[0.004, 0.0], [0.028, 0.028], [0.034, 0.036], [0.0001, 0.036]], 0.33, top + 0.064, 0.04, "#b9d98a r0.1 a0.8", sides=16),
        # Her chair
        b(0.5, 0.09, 0.48, 0, 0.4, 0.78, VINYL["teal"], r=0.035), b(0.5, 0.42, 0.09, 0, 0.52, 1.0, VINYL["teal"], r=0.035), *[tube([[x, 0.42, 0.78 + z], [x * 1.2, 0, 0.78 + z * 1.2]], 0.014, BRASS, sides=6) for x in (-0.2, 0.2) for z in (-0.19, 0.19)],
        hit(0.5, 0.48, 0.5, 0, 0, 0.8), hit(0.5, 0.9, 0.08, 0, 0, 1.0),
    ]


def stool(vinyl):
    return [
        lathe([[0.17, 0], [0.185, 0.02], [0.185, 0.05], [0.165, 0.075], [0.0001, 0.08]], 0, 0.55, 0, vinyl), lathe([[0.18, 0], [0.188, 0.01], [0.18, 0.02]], 0, 0.54, 0, BRASS),
        lathe([[0.19, 0], [0.19, 0.012], [0.05, 0.035], [0.022, 0.06], [0.022, 0.54]], 0, 0, 0, BRASS), tube([[0.15 * math.cos(math.tau * i / 16), 0, 0.15 * math.sin(math.tau * i / 16)] for i in range(17)], 0.009, BRASS, 0, 0.2, 0, sides=6),
        *[tube([[0, 0, 0], [0.15 * math.cos(a), 0, 0.15 * math.sin(a)]], 0.006, BRASS, 0, 0.2, 0, sides=5) for a in (0, 2.09, 4.19)], hit(0.34, 0.6, 0.34, 0, 0, 0),
    ]


def rope(long):
    """Two brass posts and a sagging velvet rope between, along x."""
    boxes = [hit(long + 0.1, 0.95, 0.08, 0, 0, 0), tube([[-long / 2 + long * i / 12, 0.86 - 0.18 * min(1, long) * (1 - (i / 6 - 1) ** 2), 0] for i in range(13)], 0.017, "#8e2630 r0.8", sides=8)]
    for q in (-1, 1):
        boxes.append(lathe([[0.14, 0], [0.14, 0.012], [0.05, 0.035], [0.019, 0.06], [0.019, 0.86], [0.034, 0.88], [0.034, 0.91], [0.012, 0.93], [0.024, 0.955], [0.0001, 0.98]], q * long / 2, 0, 0, BRASS, sides=16))
    return boxes


def lamp():
    """Hangs from the ceiling over a table. Its light is in place()."""
    return [
        lathe([[0.31, 0], [0.315, 0.012], [0.3, 0.05], [0.2, 0.15], [0.075, 0.22], [0.06, 0.28], [0.02, 0.31]], 0, 2.1, 0, CORAL, sides=32), lathe([[0.312, 0], [0.32, 0.01], [0.312, 0.02]], 0, 2.095, 0, BRASS, sides=32),
        cyl(0.58, 0.004, 0, 2.112, 0, "#ffe0ae g1.5"), cyl(0.014, 1.32, 0, 2.4, 0, BRASS), lathe([[0.02, 0], [0.07, 0.03], [0.07, 0.05]], 0, 3.7, 0, BRASS),
        *[sph(0.035, 0.035, 0.035, 0.3 * math.cos(a), 2.125, 0.3 * math.sin(a), GOLD, sides=8) for a in (0.4, 1.97, 3.54, 5.11)],
        *[tube([[0.03 * math.cos(a), 2.5, 0.03 * math.sin(a)], [0.19 * math.cos(a), 2.62 + 0.05 * (i % 2), 0.19 * math.sin(a)]], 0.005, BRASS, sides=5) for i, a in enumerate(math.tau * k / 8 for k in range(8))],
        *[sph(0.022, 0.022, 0.022, 0.19 * math.cos(a), 2.609 + 0.05 * (i % 2), 0.19 * math.sin(a), GOLD, sides=8) for i, a in enumerate(math.tau * k / 8 for k in range(8))],
    ]


def bench():
    return [
        b(2.7, 0.1, 0.66, 0, 0.1, 0, WALNUT, r=0.02), b(2.7, 0.24, 0.62, 0, 0.2, 0.02, VINYL["red"], r=0.05), *[b(0.88, 0.46, 0.14, x, 0.42, -0.27, VINYL["red"], r=0.05) for x in (-0.9, 0, 0.9)], b(2.7, 0.03, 0.16, 0, 0.89, -0.28, WALNUT, r=0.01),
        *[cyl(0.045, 0.1, x, 0, z, BRASS) for x in (-1.2, 0, 1.2) for z in (-0.25, 0.25)], *[sph(0.02, 0.02, 0.012, x, y, -0.2, BRASS, sides=8) for x in (-1.12, -0.9, -0.68, -0.22, 0, 0.22, 0.68, 0.9, 1.12) for y in (0.6, 0.75)],
        hit(2.7, 0.44, 0.66, 0, 0, 0), hit(2.7, 0.9, 0.14, 0, 0, -0.28),
    ]


PROPS = {
    "casino_pit_craps": prop(craps(), script=SCRIPT + "craps", lods=True),
    "casino_pit_roulette": prop(roulette(), script=SCRIPT + "roulette", lods=True),
    "casino_pit_blackjack_long": prop(blackjack(VINYL["red"], "#7c1e26 r0.4", True), script=SCRIPT + "blackjack", lods=True),
    "casino_pit_blackjack_short": prop(blackjack(VINYL["cream"], TEAL, False), script=SCRIPT + "blackjack", lods=True),
    "casino_pit_birdcage": prop(birdcage(), script=SCRIPT + "birdcage"),
    "casino_pit_boss": prop(stand(), script=SCRIPT + "boss"),
    "casino_pit_ivy": prop(ivy(), script=SCRIPT + "ivy", seats=[{"at": [0, 0.49, 0.78], "yaw": 180, "size": [0.52, 0.95, 0.5]}]),
    "casino_pit_stool": prop(stool(VINYL["red"]), seats=[{"at": [0, 0.63, 0], "yaw": 180, "size": [0.4, 0.72, 0.4]}]),
    "casino_pit_lamp": prop(lamp(), lods=True),
    "casino_pit_bench": prop(bench(), seats=[{"at": [x, 0.44, 0.04], "size": [0.8, 0.9, 0.62]} for x in (-0.9, 0, 0.9)]),
    "casino_pit_wires": prop([tube([[x, 0, 0], [x, 0.56, 0]], 0.004, BRASS, sides=5) for x in (-0.6, 0.6)]),
    "casino_pit_easel": prop([*[tube([[0, 1.3, -0.02], [x, 0, z]], 0.012, WALNUT, sides=6) for x, z in ((-0.25, 0.12), (0.25, 0.12), (0, -0.3))], b(0.36, 0.03, 0.06, 0, 0.74, 0.06, WALNUT), hit(0.5, 1.2, 0.36, 0, 0, -0.06)]),
}
ROPES = { # From, to
    "north_west": ([12.28, 2.75], [12.28, 4.1]), "north": ([14.32, 2.45], [14.68, 2.45]), "north_east": ([16.74, 2.75], [16.88, 3.42]),
    "south_west": ([11.75, 7.15], [12.62, 8.2]), "east": ([16.86, 5.6], [16.8, 6.9]),
    "ivy_west": ([17.0, -4.3], [17.0, -2.6]), "ivy_north": ([17.2, -4.45], [19.4, -4.45]),
}
for _id, (_a, _c) in ROPES.items():
    PROPS[f"casino_pit_rope_{_id}"] = prop(rope(math.dist(_a, _c) - 0.05))

LONG, SHORT, QUIET = (13.3, 2.1, 180), (15.7, 2.1, 180), (17.42, 4.5, 90)
CRAPS, WHEEL, BOSS, CAGE, IVY = (14.5, 9.0, 0), (11.6, 5.6, -90), (14.4, 5.2, 0), (18.3, 14.2, 180), (18.3, -3.35, 0)


def on_table(table, x, z):
    """A place on a table, given from its own middle."""
    a = math.radians(table[2])
    return table[0] + x * math.cos(a) + z * math.sin(a), table[1] - x * math.sin(a) + z * math.cos(a)


def place():
    props = [
        P("pit_craps", "casino_pit_craps", *CRAPS), P("pit_roulette", "casino_pit_roulette", *WHEEL),
        P("pit_blackjack_long", "casino_pit_blackjack_long", *LONG, picture="long", decks=6, least=5, most=100, step=5, hits_soft_17=True),
        P("pit_blackjack_short", "casino_pit_blackjack_short", *SHORT, picture="short", decks=1, least=25, most=500, step=25, double_any_two=False, double_after_split=False),
        P("pit_blackjack_quiet", "casino_pit_blackjack_long", *QUIET, picture="quiet", decks=2, least=1, most=25, step=1),
        P("pit_boss", "casino_pit_boss", *BOSS), P("pit_birdcage", "casino_pit_birdcage", *CAGE), P("pit_ivy", "casino_pit_ivy", *IVY),
        P("pit_bench", "casino_pit_bench", 11.6, 14.4, 180),
        P("pit_easel", "casino_pit_easel", 12.0, 9.9, 0), P("pit_guide_craps", "document", 12.0, 9.99, 0, 0.98, text="casino_pit/craps", standing=True),
        P("pit_ledger", "document", BOSS[0] - 0.26, BOSS[1] + 0.06, 0, 1.092, text="casino_pit/ledger"), P("pit_memo", "document", BOSS[0] + 0.06, BOSS[1] + 0.09, -8, 1.092, text="casino_pit/memo"),
        P("pit_kept", "document", IVY[0] - 0.02, IVY[1] - 0.24, 0, 0.84, text="casino_pit/kept", standing=True),
        P("pit_rules", "document", 14.6, 14.83, 180, 1.55, text="casino_pit/limits", standing=True),
        sign("pit_sign_craps", 14.5, 9.85, 0, 2.72, "CRAPS", 1.7, 0.5, both_sides=True, chase=3.0), P("pit_wires_craps", "casino_pit_wires", 14.5, 9.88, 0, 3.2),
        sign("pit_sign_blackjack", 14.5, 1.2, 180, 2.72, "BLACKJACK", 1.9, 0.5, both_sides=True), P("pit_wires_blackjack", "casino_pit_wires", 14.5, 1.17, 0, 3.2),
        sign("pit_sign_roulette", 10.9, 5.6, -90, 2.72, "ROULETTE", 1.9, 0.5, both_sides=True), P("pit_wires_roulette", "casino_pit_wires", 10.87, 5.6, 90, 3.2),
        sign("pit_sign_hurry", 11.6, 14.84, 180, 1.95, "NO CLOCKS\nNO WINDOWS\nNO HURRY", 2.4, 1.15, style="neon", letters=0.2),
        sign("pit_sign_cage", 18.3, 14.84, 180, 2.3, "CHUCK-A-LUCK", 1.5, 0.4, style="plain"),
    ]
    for name, table in (("long", LONG), ("short", SHORT), ("quiet", QUIET)):
        x, z = on_table(table, 0.66, 0.02)
        props.append(P(f"pit_card_{name}", "document", x, z, table[2] + 12, 0.927, text="casino_pit/strategy"))
        for i, (a, c) in enumerate(((-0.52, 0.85), (0.52, 0.85))):
            x, z = on_table(table, a, c)
            props.append(P(f"pit_stool_{name}_{i}", "casino_pit_stool", x, z, table[2]))
    spots = {"craps_west": (13.6, 9.0), "craps_east": (15.4, 9.0), "long": (LONG[0], LONG[1] - 0.05), "short": (SHORT[0], SHORT[1] - 0.05), "quiet": (QUIET[0] + 0.05, QUIET[1]),
             "wheel": (11.6, 4.8), "roulette": (11.6, 6.3), "cage": (18.3, 13.9), "ivy": (18.3, -3.2), "bench": (11.6, 13.7)}
    props += [P(f"pit_lamp_{id}", "casino_pit_lamp", x, z) for id, (x, z) in spots.items() if id != "bench"]
    for id, (a, c) in ROPES.items():
        props.append(P(f"pit_rope_{id}", f"casino_pit_rope_{id}", (a[0] + c[0]) / 2, (a[1] + c[1]) / 2, round(-math.degrees(math.atan2(c[1] - a[1], c[0] - a[0])), 1)))
    lights = [Lt(f"pit_{id}", x, z, 3.0 if id == "bench" else 2.06, (0.3, 0.3), 1.25, 5.0, WARM, panel=False) for id, (x, z) in spots.items() if id != "wheel"]
    return {"props": props, "lights": lights}


def look(name, x, z, yaw, pitch, y=1.67, **k):
    return {"name": name, "level": 61, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **k}


def play(name, node, x, z, yaw):
    return look(name, x, z, yaw, -20, station=f"Generated/Props/{node}/Station", use=True)


VIEWS = [
    look("whole", 9.2, 12.6, -52, -8), look("craps", 13.2, 11.3, -22, -22), look("wheel", 9.6, 4.4, -80, -20), look("blackjack", 14.5, -0.6, 180, -14),
    look("quiet", 19.3, 6.2, 60, -20), look("boss", 14.6, 6.7, 8, -18), look("inside", 16.0, 7.3, 40, -14), look("ivy", 18.0, -1.0, -4, -22), look("cage", 17.4, 12.6, -150, -16), look("bench", 11.6, 11.6, 180, -4),
    play("play_craps", "PitCraps", 14.0, 10.4, 0), play("play_blackjack", "PitBlackjackLong", 13.3, 0.6, 180), play("play_roulette", "PitRoulette", 10.2, 5.6, -90), play("play_cage", "PitBirdcage", 18.3, 13.0, 180),
    look("board", 10.2, 5.0, -75, -6, y=1.6), look("sign", 11.6, 11.0, 180, 2),
]
