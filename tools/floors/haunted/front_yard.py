"""The front yard, which is now the bottom of a concrete shaft: fence, dead tree, pet cemetery, the builders' moon."""
import math
import random

from floor_kit import *

IRON, BRASS, STONE, BOARDS, CONCRETE = "haunted_iron", "haunted_brass", "stone_dark", "haunted_boards", "haunted_concrete"
BARK = "museum_bark"
F = "haunted/front/"
FENCE = 3.35
SPEAR = [[0, 0], [0.012, 0], [0.02, 0.015], [0.008, 0.03], [0.026, 0.06], [0.014, 0.1], [0, 0.145]]


def pickets(length, step=0.135, tall=1.12, x0=0.0):
    n = round(length / step)
    parts = [b(length, 0.035, 0.014, x0 + length / 2, y, 0, IRON) for y in (0.16, 0.92)]
    for i in range(n):
        x = x0 + (i + 0.5) * length / n
        h = tall - (0.16 if i % 2 else 0)
        parts += [b(0.016, h, 0.016, x, 0, 0, IRON), lathe(SPEAR, x, h, 0, IRON, sides=5)]
        if i % 2 == 0:
            parts.append(tube([[math.cos(k * math.pi / 4) * 0.032, 0.032 + math.sin(k * math.pi / 4) * 0.032, 0] for k in range(9)], 0.005, IRON, x=x, y=0.955, sides=4))
    return parts


def fence():
    """Both runs of railing beside the gate, about x = 0."""
    parts = []
    for s_ in (-1, 1):
        a, c = 1.13, 11.85
        run = pickets(c - a)
        for q in run:
            q["at"][0] = rn(s_ * (a + q["at"][0]))
        parts += run
        parts.append(hit(c - a, 1.1, 0.08, s_ * (a + c) / 2, 0, 0))
        parts += [b(c - a, 0.09, 0.22, s_ * (a + c) / 2, 0, 0, STONE)]
        parts += [b(0.05, 1.3, 0.05, s_ * x, 0, 0, IRON) for x in (3.8, 6.5, 9.2, 11.83)]
        parts += [sph(0.1, 0.12, 0.1, s_ * x, 1.28, 0, IRON, sides=10) for x in (3.8, 6.5, 9.2)]
        # Gate piers with urns, and the iron arch between them.
        x = s_ * 0.95
        parts += [s(0.36, 1.5, 0.36, x, 0, 0, STONE), b(0.44, 0.12, 0.44, x, 0, 0, STONE), b(0.46, 0.08, 0.46, x, 1.5, 0, STONE), b(0.38, 0.05, 0.38, x, 1.58, 0, STONE)]
        parts.append(lathe([[0, 0], [0.09, 0], [0.1, 0.03], [0.04, 0.06], [0.05, 0.1], [0.13, 0.19], [0.15, 0.27], [0.12, 0.31], [0.13, 0.33], [0, 0.33]], x, 1.63, 0, STONE, sides=16))
    for r, w in ((0.95, 0.016), (0.8, 0.012)):
        parts.append(tube([[-math.cos(k * math.pi / 20) * r, math.sin(k * math.pi / 20) * (r * 0.72), 0] for k in range(21)], w, IRON, y=1.95))
    for k in range(1, 20):
        a = k * math.pi / 20
        if k % 2:
            parts.append(tube([[math.cos(a + j * 0.7) * 0.05, math.sin(a + j * 0.7) * 0.05, 0] for j in range(8)], 0.006, IRON, x=-math.cos(a) * 0.875, y=1.95 + math.sin(a) * 0.63, sides=5))
    for s_ in (-1, 1): # A moth where the arch is highest.
        parts.append(prism([[s_ * a, c] for a, c in ((0.0, 0.08), (0.1, 0.17), (0.24, 0.2), (0.22, 0.1), (0.1, 0.02), (0.14, -0.06), (0.06, -0.07), (0, 0))], 0.012, 0, 2.66, 0, IRON))
    parts.append(sph(0.035, 0.22, 0.03, 0, 2.6, 0, IRON, sides=8))
    return parts


def gate():
    """One leaf, from its hinge along +x. Higher in the middle of the pair."""
    w = 0.74
    parts = [b(0.03, 1.25, 0.03, 0.015, 0.04, 0, IRON), b(0.03, 1.5, 0.03, w - 0.015, 0.04, 0, IRON), hit(w, 1.3, 0.05, w / 2, 0.05, 0)]
    parts += [b(w, 0.03, 0.016, w / 2, y, 0, IRON) for y in (0.08, 0.55, 1.0)]
    for i in range(5):
        x = 0.13 + i * 0.12
        h = 1.12 + 0.3 * (x / w) ** 2
        parts += [b(0.014, h, 0.014, x, 0.08, 0, IRON), lathe(SPEAR, x, h + 0.08, 0, IRON, sides=5)]
    parts.append(tube([[0.02 + (w - 0.04) * k / 10, 1.25 + 0.3 * (k / 10) ** 2, 0] for k in range(11)], 0.011, IRON))
    for cx in (0.24, 0.5):
        parts.append(tube([[cx + math.cos(k * 0.55) * 0.02 * (k + 2) * 0.55, 0.77 + math.sin(k * 0.55) * 0.02 * (k + 2) * 0.55, 0] for k in range(16)], 0.007, IRON, sides=5))
    return parts


def limb(parts, at, way, length, thick, depth, dice, keep):
    """A crooked branch that splits. `keep` pushes it back inside the shaft."""
    points, p, d = [at], at, way
    for _ in range(4):
        d = [d[k] + dice.uniform(-0.26, 0.26) for k in range(3)]
        n = math.sqrt(sum(c * c for c in d))
        d = [c / n for c in d]
        p = keep([p[k] + d[k] * length / 4 for k in range(3)])
        points.append(p)
    half = 2
    for a, c, t in ((points[:half + 1], None, thick), (points[half:], None, thick * 0.74)):
        parts.append(tube(a, t, BARK, sides=8 if thick > 0.05 else 5))
    parts.append(sph(thick * 1.75, thick * 1.75, thick * 1.75, points[half][0], points[half][1] - thick * 0.87, points[half][2], BARK, sides=8 if thick > 0.05 else 5))
    if depth == 0:
        return
    for i in range(3 if depth > 1 else 2):
        start = points[-1] if i < 2 else points[2]
        side = [d[k] + dice.uniform(-0.9, 0.9) * (1 if k != 1 else 0.55) + (0.12 if k == 1 else 0) for k in range(3)]
        limb(parts, start, side, length * dice.uniform(0.55, 0.78), thick * 0.55, depth - 1, dice, keep)


def tree():
    """A dead elm that grew as high as the concrete would let it. The origin is its foot, at (-7.4, 5.3)."""
    dice = random.Random(12)
    parts = []

    def keep(p):
        return [max(-4.0, min(5.6, p[0])), min(7.0 + 0.15 * math.sin(p[0] * 5), p[1]), max(-3.4, min(1.45, p[2]))]
    outline = [[0.0, 0], [0.42, 0], [0.3, 0.12], [0.235, 0.4], [0.21, 1.0], [0.2, 1.8], [0.17, 2.5], [0.15, 2.95], [0, 2.95]]
    parts.append(lathe(outline, 0, 0, 0, BARK, sides=12))
    for k in range(6): # Roots over the cobbles.
        a = k * 1.05 + 0.3
        parts.append(tube([[math.cos(a) * 0.16, 0.3, math.sin(a) * 0.16], [math.cos(a) * 0.4, 0.07, math.sin(a) * 0.4], [math.cos(a + 0.25) * 0.78, 0.0, math.sin(a + 0.25) * 0.78]], 0.065, BARK, sides=6))
    for way, long, thick in (([0.7, 0.75, -0.15], 1.9, 0.115), ([-0.55, 0.8, -0.3], 1.6, 0.105), ([0.05, 1.0, 0.12], 1.8, 0.12), ([-0.1, 0.7, -0.75], 1.4, 0.085)):
        limb(parts, [0, 2.85, 0], way, long, thick, 3, dice, keep)
    # The bough for the swing, along +x.
    parts.append(tube([[0, 2.35, 0], [0.5, 2.62, 0.02], [1.2, 2.82, -0.03], [2.2, 2.95, 0.0], [2.9, 3.12, 0.05]], 0.075, BARK, sides=8))
    parts += [hit(0.45, 2.4, 0.45, 0, 0, 0)]
    parts.append(sph(0.13, 0.19, 0.08, 0.03, 1.5, -0.185, "#0b0807 r1", sides=10)) # A knothole.
    return parts


def leaves(wide, deep, count, seed):
    dice = random.Random(seed)
    parts = []
    for i in range(count):
        x, z = dice.gauss(0, wide / 3.2), dice.gauss(0, deep / 3.2)
        size = dice.uniform(0.045, 0.085)
        parts.append(b(size, 0.002, size * 0.62, x, 0.012 + dice.random() * 0.025, z, dice.choice(("#4a3320 r1", "#5c4126 r1", "#3a2a1e r1", "#6a4a24 r1")), turn=[dice.uniform(-28, 28), dice.uniform(0, 360), dice.uniform(-20, 20)]))
    return parts


def stone(kind):
    """A small headstone. The words go on its front at z = 0.052."""
    parts = [b(0.5, 0.05, 0.2, 0, 0, 0, STONE)]
    if kind == "round":
        top = [[-0.19, 0], [0.19, 0], [0.19, 0.42]] + [[math.cos(k * math.pi / 10) * 0.19, 0.42 + math.sin(k * math.pi / 10) * 0.17] for k in range(1, 10)] + [[-0.19, 0.42]]
    elif kind == "shoulders":
        top = [[-0.2, 0], [0.2, 0], [0.2, 0.42], [0.14, 0.45]] + [[math.cos(k * math.pi / 8) * 0.13, 0.46 + math.sin(k * math.pi / 8) * 0.13] for k in range(0, 9)] + [[-0.14, 0.45], [-0.2, 0.42]]
    else:
        top = [[-0.2, 0], [0.2, 0], [0.2, 0.46], [0, 0.6], [-0.2, 0.46]]
    parts.append(prism(top, 0.1, 0, 0.03, 0, STONE))
    parts.append(b(0.42, 0.02, 0.62, 0, 0, 0.42, "haunted_earth"))
    parts += [sph(0.09, 0.06, 0.08, x, 0, z, "greenhouse_moss", sides=8) for x, z in ((-0.21, 0.07), (0.17, 0.1))]
    return parts


def path():
    dice = random.Random(3)
    parts, z = [], -1.2
    while z < 1.25:
        x = -0.86
        d = dice.uniform(0.34, 0.5)
        while x < 0.8:
            w = min(dice.uniform(0.4, 0.75), 0.86 - x)
            parts.append(b(w - 0.02, 0.018, d - 0.02, x + w / 2, 0, z + d / 2, "haunted_flags"))
            x += w
        z += d
    for s_ in (-1, 1): # Beds for the lilies, edged with bones or possibly tiles.
        parts.append(b(0.5, 0.05, 2.3, s_ * 1.45, 0, 0, "haunted_earth"))
        parts += [lathe([[0, 0], [0.035, 0], [0.035, 0.07], [0.02, 0.09], [0, 0.095]], s_ * x, 0, -1.12 + i * 0.112, "haunted_bone", sides=7) for i in range(21) for x in (1.18, 1.72)]
    return parts


def lamppost():
    parts = [lathe([[0, 0], [0.17, 0], [0.17, 0.08], [0.13, 0.14], [0.12, 0.42], [0.14, 0.46], [0.08, 0.56], [0.055, 0.7], [0.05, 1.6], [0.065, 1.64], [0.045, 1.7], [0.036, 2.36], [0.07, 2.42], [0.05, 2.5], [0.1, 2.56], [0, 2.56]], 0, 0, 0, IRON, sides=16, solid=True)]
    parts += [tube([[-0.24, 2.3, 0], [0.24, 2.3, 0]], 0.012, IRON), sph(0.04, 0.04, 0.04, -0.24, 2.28, 0, IRON), sph(0.04, 0.04, 0.04, 0.24, 2.28, 0, IRON)]
    for k in range(4):
        a = k * math.pi / 2 + math.pi / 4
        c, d = math.cos(a), math.sin(a)
        parts.append(tube([[c * 0.1, 2.56, d * 0.1], [c * 0.19, 2.98, d * 0.19]], 0.009, IRON, sides=5))
    parts += [lathe([[0.1, 0], [0.19, 0.42]], 0, 2.56, 0, "#e8e2cc r0.12 a0.13", sides=4), lathe([[0, 0], [0.22, 0.0], [0.07, 0.115], [0.05, 0.12], [0.02, 0.2], [0, 0.24]], 0, 2.98, 0, IRON, sides=8), sph(0.05, 0.08, 0.05, 0, 3.2, 0, BRASS)]
    return parts


def letterbox():
    tin = "#243a34 r0.55 m0.3"
    parts = [s(0.08, 1.02, 0.08, 0, 0, 0, BOARDS), b(0.3, 0.025, 0.46, 0, 1.01, 0, BOARDS)]
    arch_ = [[-0.1, 0], [0.1, 0], [0.1, 0.12]] + [[math.cos(k * math.pi / 10) * 0.1, 0.12 + math.sin(k * math.pi / 10) * 0.1] for k in range(1, 10)] + [[-0.1, 0.12]]
    # Hollow: a floor, two sides and a bent top, open to the front.
    parts += [b(0.2, 0.008, 0.46, 0, 1.035, 0, tin), b(0.008, 0.12, 0.46, -0.096, 1.035, 0, tin), b(0.008, 0.12, 0.46, 0.096, 1.035, 0, tin)]
    for k in range(9):
        a = (k + 0.5) * math.pi / 9
        parts.append(b(0.037, 0.008, 0.46, math.cos(a) * 0.097, 1.151 + math.sin(a) * 0.097, 0, tin, turn=[0, 0, math.degrees(a) - 90]))
    parts.append(prism(arch_, 0.008, 0, 1.035, -0.226, tin))
    return parts


def panel():
    """The builders' notice board and switch panel on the concrete."""
    parts = [b(1.75, 1.1, 0.03, 0, 1.0, 0.015, BOARDS)]
    parts += [b(1.85, 0.06, 0.05, 0, y, 0.025, "#6a5a40 r0.9") for y in (0.96, 2.08)] + [b(0.06, 1.18, 0.05, x, 0.96, 0.025, "#6a5a40 r0.9") for x in (-0.9, 0.9)]
    parts += [b(2.0, 0.03, 0.2, 0, 2.15, 0.09, "#6a5a40 r0.9", turn=[12, 0, 0])]
    return parts


def switch_panel():
    parts = [b(0.26, 0.4, 0.02, 0, -0.2, 0.0, "#17171a r0.35"), b(0.3, 0.44, 0.012, 0, -0.22, -0.01, BOARDS)]
    parts += [b(0.02, 0.03, 0.04, x, y, 0.02, "#a86a3a r0.35 m1") for x in (-0.03, 0.03) for y in (-0.07, 0.06)]
    parts.append(tube([[0.0, 0.2, 0.01], [0.02, 1.6, 0.01], [0.3, 4.6, 0.01], [1.5, 5.3, 0.02], [2.9, 5.5, 0.05]], 0.012, "#141416 r0.7", sides=6))
    return parts


def moon():
    """The cage and chain the moon hangs in. The origin is the globe's middle."""
    r = 0.47
    parts = [tube([[0, 0.47, 0], [0, 0.95, 0]], 0.014, IRON), tube([[0, 0.5, 0], [0.04, 0.72, -0.2], [0.0, 0.95, -0.5]], 0.009, "#141416 r0.7")]
    for k in range(4):
        a = k * math.pi / 4
        parts.append(tube([[math.cos(t * math.pi / 16) * math.cos(a) * r, math.sin(t * math.pi / 16) * r, math.cos(t * math.pi / 16) * math.sin(a) * r] for t in range(33)], 0.004, IRON, sides=4))
    return parts


def scaffold():
    """Poles, braces and a tarpaulin from the yard to the shaft's ceiling, beside the bridge."""
    parts = []
    pole = "#6d6250 r0.9"
    for x in (-1.5, 1.5):
        for z in (-2.72, 0.0, 2.35):
            if abs(z) < 0.1:
                continue
            parts += [cyl(0.075, 7.55, x, 0, z, pole), b(0.16, 0.03, 0.16, x, 0, z, IRON)]
        parts += [b(0.05, 0.11, 5.4, x, y, -0.15, pole) for y in (3.62, 6.3)]
        parts.append(tube([[x, 4.3, -2.7], [x, 6.25, 2.35]], 0.03, pole, sides=6))
        for z in (-2.72, 2.35):
            parts += [b(0.11, 0.05, 0.11, x, y, z, "#5a4a30 r1") for y in (3.66, 6.34)]
    parts += [b(3.2, 0.1, 0.05, 0, 6.42, z, pole) for z in (-2.72, 2.35)]
    parts += [b(3.0, 0.03, 0.26, 0, 6.52, -2.6 + i * 0.29, BOARDS) for i in range(6)]
    return parts


def bench():
    parts = [b(1.5, 0.08, 0.42, 0, 0.38, 0, STONE, r=0.015), hit(1.5, 0.46, 0.42, 0, 0, 0)]
    for s_ in (-1, 1):
        parts.append(prism([[-0.19, 0], [0.19, 0], [0.14, 0.08], [0.09, 0.2], [0.16, 0.38], [-0.16, 0.38], [-0.09, 0.2], [-0.14, 0.08]], 0.1, s_ * 0.55, 0, 0, STONE, turn=[0, 90, 0]))
    return parts


def plot():
    """The family plot: a curb, a little earth and a hole that stops at once."""
    parts = [b(2.2, 0.1, 0.09, 0, 0, z, STONE) for z in (-0.75, 0.75)] + [b(0.09, 0.1, 1.6, x, 0, 0, STONE) for x in (-1.1, 1.1)]
    parts += [b(2.1, 0.035, 1.45, 0, 0, 0, "haunted_earth"), b(0.62, 0.004, 1.15, 0.55, 0.034, 0, CONCRETE)]
    parts += [sph(0.8, 0.26, 0.45, -0.3, -0.02, 0.38, "haunted_earth", sides=12), sph(0.5, 0.18, 0.4, -0.55, -0.02, 0.1, "haunted_earth", sides=10)]
    return parts


def statue():
    return prop([b(0.86, 0.5, 0.86, 0, 0, 0, STONE, solid=True), b(0.96, 0.08, 0.96, 0, 0, 0, STONE), b(0.94, 0.06, 0.94, 0, 0.5, 0, STONE), hit(0.7, 1.7, 0.7, 0, 0.5, 0)],
                [model("gothic_statue", 0, 0.56, -0.05, scale=0.92)], script=F + "front_turning")


def clutter():
    """What the crew left by the wall: planks, sacks, a barrow's worth of bricks."""
    dice = random.Random(8)
    parts = [b(2.4, 0.045, 0.2, dice.uniform(-0.05, 0.05), i * 0.047, 0.1 + dice.uniform(-0.03, 0.03), BOARDS, turn=[0, dice.uniform(-2, 2), 0]) for i in range(6)]
    parts += [b(0.21, 0.065, 0.1, 1.65 + (i % 4) * 0.22, (i // 8) * 0.068, 0.0 + ((i // 4) % 2) * 0.11, "haunted_brick", turn=[0, dice.uniform(-4, 4), 0]) for i in range(30)]
    parts += [b(0.55, 0.17, 0.36, -1.7, y, 0.06, "#8c8472 r1", r=0.07, turn=[0, t, 0]) for y, t in ((0, 4), (0.15, -7), (0.3, 3))]
    parts += [hit(2.4, 0.3, 0.3, 0, 0, 0.1), hit(0.9, 0.3, 0.25, 1.98, 0, 0.05), hit(0.6, 0.45, 0.4, -1.7, 0, 0.06)]
    return parts


PROPS = {
    "haunted_front_yard_fence": prop(fence(), merge=True),
    "haunted_front_yard_gate": prop(gate(), merge=True, script=F + "front_leaf"),
    "haunted_front_yard_tree": prop(tree(), merge=True),
    "haunted_front_yard_swing": prop([], script=F + "front_tree_swing"),
    "haunted_front_yard_leaves": prop(leaves(3.2, 2.2, 190, 1), merge=True),
    "haunted_front_yard_leaves_few": prop(leaves(2.6, 1.0, 60, 2), merge=True),
    "haunted_front_yard_stone_round": prop(stone("round"), merge=True, script=F + "front_grave"),
    "haunted_front_yard_stone_shoulders": prop(stone("shoulders"), merge=True, script=F + "front_grave"),
    "haunted_front_yard_stone_point": prop(stone("point"), merge=True, script=F + "front_grave"),
    "haunted_front_yard_path": prop(path(), merge=True),
    "haunted_front_yard_lilies": prop([], script=F + "front_lilies"),
    "haunted_front_yard_lamp": prop(lamppost(), merge=True, script=F + "front_lamp"),
    "haunted_front_yard_letterbox": prop(letterbox(), merge=True, script=F + "front_letterbox"),
    "haunted_front_yard_board": prop(panel(), merge=True),
    "haunted_front_yard_switch": prop(switch_panel(), merge=True, script=F + "front_moon_switch"),
    "haunted_front_yard_moon": prop(moon(), merge=True, script=F + "front_moon"),
    "haunted_front_yard_scaffold": prop(scaffold(), merge=True),
    "haunted_front_yard_bench": prop(bench(), merge=True, seats=[{"at": [-0.36, 0.46, 0], "size": [0.72, 0.8, 0.5]}, {"at": [0.36, 0.46, 0], "size": [0.72, 0.8, 0.5]}]),
    "haunted_front_yard_plot": prop(plot(), merge=True),
    "haunted_front_yard_spade": prop([], script=F + "front_spade"),
    "haunted_front_yard_angel": statue(),
    "haunted_front_yard_clutter": prop(clutter(), merge=True),
    "haunted_front_yard_rocker": prop([hit(0.6, 0.45, 0.6, 0, 0, 0)], [model("Rockingchair_01")], script=F + "front_rocker", seats=[{"at": [0, 0.47, 0.04], "size": [0.75, 1.1, 0.75]}]),
    "haunted_front_yard_milk": prop([lathe([[0, 0], [0.042, 0], [0.043, 0.13], [0.02, 0.19], [0.022, 0.23], [0, 0.23]], x, 0, z, "#d8d8d0 r0.15 a0.55", sides=14) for x, z in ((0, 0), (0.1, 0.03), (0.04, 0.1))]
                                   + [lathe([[0, 0], [0.038, 0], [0.039, h], [0, h]], x, 0.006, z, "#e8e0c8 r0.7", sides=12) for x, z, h in ((0, 0, 0.12), (0.1, 0.03, 0.03))], merge=True),
}

GRAVES = (("biscuit", "round", -11.1, 6.5), ("duchess", "shoulders", -10.3, 6.45), ("admiral", "point", -9.5, 6.5), ("canary", "round", -8.7, 6.45),
          ("goldfish", "point", -11.2, 4.75), ("gerald", "round", -10.35, 4.8), ("toad", "shoulders", -9.4, 4.75), ("reserved", "point", -8.6, 4.35))

PLACED = on(1,
    P("front_yard_fence", "haunted_front_yard_fence", 0, FENCE),
    P("front_yard_gate_left", "haunted_front_yard_gate", -0.755, FENCE, -82, swing=82, pair="gate", noise="haunted_front_gate", title="gate", size=[0.74, 1.3, 0.05]),
    P("front_yard_gate_right", "haunted_front_yard_gate", 0.755, FENCE, -98, swing=-82, pair="gate", noise="haunted_front_gate", title="gate", size=[0.74, 1.3, 0.05]),
    P("front_yard_path", "haunted_front_yard_path", 0, 4.62), P("front_yard_lilies", "haunted_front_yard_lilies", 0, 4.62),
    P("front_yard_tree", "haunted_front_yard_tree", -7.4, 5.3), P("front_yard_swing", "haunted_front_yard_swing", -5.35, 5.0),
    P("front_yard_leaves_1", "haunted_front_yard_leaves", -6.6, 5.2), P("front_yard_leaves_2", "haunted_front_yard_leaves_few", -9.8, 5.6), P("front_yard_leaves_3", "haunted_front_yard_leaves_few", -3.0, 4.4, 40),
    P("front_yard_leaves_4", "haunted_front_yard_leaves_few", 5.5, 4.9, 15), P("front_yard_leaves_5", "haunted_front_yard_leaves_few", -6.0, 2.4, 170),
    P("front_yard_lamp", "haunted_front_yard_lamp", 2.35, 4.55, flame_at=[0, 2.68, 0], reach_at=[0, 1.35, 0], energy=1.6, reach=7.5, moths=True),
    P("front_yard_letterbox", "haunted_front_yard_letterbox", -1.62, 2.95, 180),
    P("front_yard_board", "haunted_front_yard_board", 3.6, 1.38), P("front_yard_switch", "haunted_front_yard_switch", 5.0, 1.4, y=1.5),
    P("front_yard_rules", "document", 3.12, 1.44, y=1.55, text="haunted_front/site_notice", standing=True, fixed=True),
    P("front_yard_crew", "document", 3.72, 1.44, 0, y=1.58, text="haunted_front/count_notice", standing=True, fixed=True),
    P("front_yard_moon_note", "document", 4.17, 1.44, 0, y=1.7, text="haunted_front/moon_notice", standing=True, fixed=True),
    P("front_yard_moon", "haunted_front_yard_moon", 7.6, 2.35, y=6.55),
    P("front_yard_scaffold", "haunted_front_yard_scaffold", 0, 4.35),
    P("front_yard_bench", "haunted_front_yard_bench", 8.0, 6.75, 180),
    P("front_yard_plot", "haunted_front_yard_plot", 9.0, 4.9), P("front_yard_spade", "haunted_front_yard_spade", 9.5, 5.15, 200), P("front_yard_plot_sign", "document", 7.75, 4.02, 180, y=0.3, text="haunted_front/plot", standing=True),
    P("front_yard_angel", "haunted_front_yard_angel", 11.0, 6.35, 215, rooms=["yard"], face=[0, 2.0, 0], every=2.0, remark="You both look away. It is better at it."),
    P("front_yard_clutter", "haunted_front_yard_clutter", 8.6, 1.6),
    P("front_yard_rocker", "haunted_front_yard_rocker", 3.0, 6.75, 205), P("front_yard_milk", "haunted_front_yard_milk", -0.95, 7.1), P("front_yard_milk_note", "document", -1.0, 6.9, 172, y=0.02, text="haunted_front/milk"),
    *(P("front_yard_grave_" + who, "haunted_front_yard_stone_" + kind, x, z, 180, vary=5, who=who) for who, kind, x, z in GRAVES),
    # What the dead have written on the builders' wall, by spirit light.
    P("front_yard_veil_wall", "haunted_front_words", -3.9, 1.385, y=2.05, lines=["THEY SAID", "THE HOUSE WOULD GO", "the house went up"], heights=[0.2, 0.2, 0.26], font="hand", veiled=True),
    P("front_yard_veil_east", "haunted_front_words", 8.4, 1.385, y=1.75, lines=["mind the angel", "she minds you"], heights=[0.17], font="hand", veiled=True),
    P("front_yard_stencil", "haunted_front_words", -7.8, 1.385, y=2.75, lines=["LEVEL 66", "LOT 14: NOT SOLD"], heights=[0.34, 0.2], color="b8b0a0", font="sign"),
)
VIEWS = [
    {"name": "haunted_front_graves", "level": 66, "at": [-9.6, 1.67, 3.7], "yaw": 195, "pitch": -18, "fov": 80},
    {"name": "haunted_front_moon", "level": 66, "at": [2.5, 1.67, 6.4], "yaw": -40, "pitch": 28, "fov": 85},
]
