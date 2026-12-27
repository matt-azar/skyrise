"""The plains of Philippi, level 33, at the end of the day: the field table, the parley, Antony's
tent, Pindarus's hill, the dark under the aqueduct and the rock. Acts 4.1 and 5.

The lie of the land is in field_ground.py. Everything here stands on it through `on_land`.
"""
import random

from field_ground import ground
from rome_kit import *

N = 2 # The storey
CRIMSON_PAINT, PALE_PAINT = "#6b1113 r0.6", "#9c9074 r0.7"
STONE, DARKSTONE, ASH = "#6d675b r0.95", "#3e3a34 r0.95", "#2a2725 r1"
STEEL, LEATHER, ROPE, CHAR = "#75736c r0.42 m0.75", "#4a2f1d r0.75", "#8c7650 r1", "#15110e r1"
MOVING = {"rome_marble": "rome_marble_carved", "rome_timber": "rome_timber_moving"}


# Turning whole groups of parts, which the data has no word for

def matrix(turn):
    x, y, z = (math.radians(a) for a in turn)
    cx, sx, cy, sy, cz, sz = math.cos(x), math.sin(x), math.cos(y), math.sin(y), math.cos(z), math.sin(z)
    ry, rx, rz = [[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]], [[1, 0, 0], [0, cx, -sx], [0, sx, cx]], [[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]]
    return times(times(ry, rx), rz)


def times(a, c):
    return [[sum(a[i][k] * c[k][j] for k in range(3)) for j in range(3)] for i in range(3)]


def group(parts, turn, at):
    """The same parts, turned about their origin and then moved."""
    m, made = matrix(turn), []
    for part in parts:
        half = part["size"][1] / 2
        x, y, z = part["at"][0], part["at"][1] + half, part["at"][2]
        middle = [m[i][0] * x + m[i][1] * y + m[i][2] * z + at[i] for i in range(3)]
        q = times(m, matrix(part.get("turn", [0, 0, 0])))
        tilt = math.asin(max(-1.0, min(1.0, -q[1][2])))
        turned = [tilt, math.atan2(q[0][2], q[2][2]), math.atan2(q[1][0], q[1][1])]
        made.append({**part, "at": [rn(middle[0]), rn(middle[1] - half), rn(middle[2])], "turn": [rn(math.degrees(a)) for a in turned]})
    return made


def rock(n, x, y, z, scale=1.0, yaw=0):
    """One of the six mossy rocks, with its own middle at x, z."""
    off = {1: (-2.8, -2.1228), 2: (0, -2.1228), 3: (3, -2.1228), 4: (-2.7, 1.5772), 5: (0.15, 1.4772), 6: (2.8, 1.5772)}[n]
    a = math.radians(yaw)
    dx, dz = off[0] * math.cos(a) + off[1] * math.sin(a), -off[0] * math.sin(a) + off[1] * math.cos(a)
    return model("rock_moss_set_01", x - dx * scale, y, z - dz * scale, yaw=yaw, scale=scale, only=[f"rock_moss_set_01_rock0{n}"])


# What the armies left

def shield(paint):
    """A legion's curved shield, standing on its lower edge and facing +Z."""
    parts = []
    for i in range(-3, 4):
        a = i * 11
        r = 0.42
        x, z = math.sin(math.radians(a)) * r, math.cos(math.radians(a)) * r - r
        parts.append(b(0.086, 1.0, 0.014, x, 0, z, paint, turn=[0, a, 0]))
        parts += [b(0.088, 0.025, 0.022, x, y, z, BRONZE, turn=[0, a, 0]) for y in (0, 0.975)]
    edge = math.sin(math.radians(38)) * 0.42, math.cos(math.radians(38)) * 0.42 - 0.42
    parts += [b(0.02, 1.0, 0.024, s_ * edge[0], 0, edge[1], BRONZE, turn=[0, s_ * 36, 0]) for s_ in (-1, 1)]
    parts += [sph(0.19, 0.19, 0.12, 0, 0.405, 0.0, BRONZE, sides=14), b(0.05, 0.86, 0.012, 0, 0.07, 0.007, "#b8923f r0.5 m0.6")]
    for s_ in (-1, 1): # Wings and a bolt, painted
        parts += [b(0.16, 0.03, 0.008, s_ * 0.13, 0.62 + 0.05, -0.012, "#b8923f r0.5 m0.6", turn=[0, s_ * 18, s_ * 28]), b(0.16, 0.03, 0.008, s_ * 0.13, 0.33 - 0.05, -0.012, "#b8923f r0.5 m0.6", turn=[0, s_ * 18, -s_ * 28])]
    return parts


def helmet(crest=None):
    """A bronze helmet, empty, standing on its cheek pieces and facing +Z."""
    parts = [lathe([[0.112, 0.09], [0.12, 0.13], [0.116, 0.19], [0.085, 0.245], [0.03, 0.272], [0, 0.276]], 0, 0, 0, BRONZE, sides=18),
             lathe([[0.108, 0.09], [0.114, 0.13], [0.108, 0.19], [0.08, 0.235], [0, 0.26]], 0, 0, 0, "#1d1510 r0.9", sides=18),
             b(0.2, 0.012, 0.05, 0, 0.125, 0.112, BRONZE, turn=[14, 0, 0], r=0.005), b(0.2, 0.012, 0.075, 0, 0.07, -0.13, BRONZE, turn=[-22, 0, 0], r=0.005),
             *[b(0.012, 0.12, 0.075, s_ * 0.106, 0.0, 0.035, BRONZE, turn=[0, 0, s_ * 5], r=0.005) for s_ in (-1, 1)], sph(0.03, 0.03, 0.03, 0, 0.262, 0, BRONZE, sides=8)]
    if crest:
        parts.append(prism([[-0.12, 0.0], [-0.13, 0.07], [-0.06, 0.12], [0.03, 0.125], [0.1, 0.085], [0.115, 0.02], [0.05, 0.045], [-0.04, 0.04]], 0.028, 0, 0.255, 0, crest, turn=[0, -90, 0]))
    return parts


def spear(long=2.1):
    return [tube([[0, 0, 0], [0, long * 0.7, 0]], 0.012, WOOD, sides=6), tube([[0, long * 0.7, 0], [0, long - 0.08, 0]], 0.006, STEEL, sides=6), lathe([[0, 0], [0.018, 0.03], [0, 0.13]], 0, long - 0.1, 0, STEEL, sides=4)]


def cloak(color, w=0.46, d=0.32):
    """A cloak folded by somebody careful."""
    return [b(w - k * 0.015, 0.03, d - k * 0.012, 0.004 * (k % 2), k * 0.028, 0, color, r=0.013) for k in range(3)]


PROPS = {
    "rome_field_ground": prop([], models=[{"scene": "res://art/models/rome_field_ground/rome_field_ground.glb", "at": [0, 0, 0]}], script="rome/field_land"),
    "rome_field_banner": prop([], script="rome/field_banner"),
    "rome_field_shield_pale": prop(group(shield(PALE_PAINT), (-97, 0, 0), (0, 0.075, 0.5))),
    "rome_field_shield_crimson": prop(group(shield(CRIMSON_PAINT), (-84, 0, 8), (0, 0.055, 0.5))),
    "rome_field_shields": prop([ # A heap of them, against a stump of a spear or two
        *group(shield(CRIMSON_PAINT), (-22, 12, 4), (-0.25, 0.02, 0.32)), *group(shield(PALE_PAINT), (-30, -20, -6), (0.4, 0.02, 0.42)), *group(shield(PALE_PAINT), (-80, 40, 0), (0.1, 0.09, 0.95)),
        *group(spear(2.3), (4, 0, 9), (0.05, -0.1, 0)), *group(spear(1.9), (-9, 0, -13), (0.2, -0.1, 0.05)), *group(spear(2.2), (12, 0, -4), (-0.2, -0.1, -0.05)),
        *group(helmet("#7a1416 r1"), (0, 40, 0), (0.85, 0.0, 0.5)), hit(0.9, 0.9, 0.5, 0.05, 0, 0.1)]),
    "rome_field_spears": prop([*group(spear(2.2), (7, 0, 5), (0, -0.12, 0)), *group(spear(2.0), (-6, 0, -12), (0.35, -0.1, 0.2)), *group(spear(1.2), (3, 0, 14), (-0.4, -0.1, 0.25)),
                              *group(helmet(), (0, 25, 66), (0.12, 0.09, 0.42)), hit(0.2, 1.4, 0.2, 0, 0, 0)]),
    # A wheel off its cart, leaning on what is left of the axle
    "rome_field_wheel": prop([*group([tube([[math.sin(a * math.tau / 24) * 0.55, 0.55 + math.cos(a * math.tau / 24) * 0.55, 0] for a in range(25)], 0.04, DARKWOOD, sides=6),
                                      *[tube([[0, 0.55, 0], [math.sin(k * math.tau / 8) * 0.53, 0.55 + math.cos(k * math.tau / 8) * 0.53, 0]], 0.02, WOOD, sides=6) for k in range(8) if k != 3],
                                      cyl(0.17, 0.2, 0, 0.45, 0, DARKWOOD, turn=[90, 0, 0])], (-34, 0, 0), (0, 0, 0.42)),
                              *group([s(0.1, 1.5, 0.1, 0, 0, 0, WOOD)], (0, 25, 78), (0.75, 0.1, -0.1)), b(0.9, 0.03, 0.2, -0.3, 0.012, 0.9, WOOD, turn=[2, 33, 0]), b(0.6, 0.03, 0.16, 0.5, 0.012, 0.95, WOOD, turn=[0, -50, 3]), hit(1.0, 0.8, 0.5, 0, 0, 0.1)]),
    "rome_field_tree_leaning": prop([hit(0.26, 2.0, 0.26, 0, 0, 0)], models=[{"scene": "res://art/models/rome_field_tree/rome_field_tree.glb", "at": [0, 0, 0], "only": ["leaning"]}]),
    "rome_field_tree_broken": prop([hit(0.26, 2.0, 0.26, 0, 0, 0)], models=[{"scene": "res://art/models/rome_field_tree/rome_field_tree.glb", "at": [0, 0, 0], "only": ["broken"]}]),
    "rome_field_tree_tall": prop([hit(0.26, 2.0, 0.26, 0, 0, 0)], models=[{"scene": "res://art/models/rome_field_tree/rome_field_tree.glb", "at": [0, 0, 0], "only": ["tall"]}]),
    "rome_field_boulder": prop([hit(1.1, 0.7, 1.1, 0, 0, 0)], models=[rock(4, 0, -0.1, 0, 0.75)]),
    "rome_field_boulders": prop([hit(1.2, 0.5, 1.3, 0, 0, 0)], models=[rock(6, 0, -0.12, 0, 0.7, 40)]),
}


# Walls out of doors

def stakes(long, seed):
    """A palisade along X: sharpened logs, two rails and a bank of thrown earth."""
    dice, parts, n = random.Random(seed), [], int(long / 0.125)
    for i in range(n):
        x = -long / 2 + (i + 0.5) * long / n
        h, r = dice.uniform(1.85, 2.2), dice.uniform(0.052, 0.062)
        parts.append(lathe([[r, 0], [r * 0.94, h - 0.2], [0.004, h]], x, -0.05, dice.uniform(-0.015, 0.015), TIMBER, sides=7, turn=[dice.uniform(-1.5, 1.5), dice.uniform(0, 50), dice.uniform(-1.4, 1.4)]))
    parts += [b(long - 0.05, 0.07, 0.05, 0, y, 0.075, TIMBER) for y in (0.75, 1.5)]
    return prop([*parts, hit(long, 2.0, 0.2, 0, 0, 0)])


WEST_WALL = {"a": (1.78, 0.66), "b": (7.25, 6.2), "c": (13.75, 2.15)} # The middle and length of each piece between the ways to the camp
for id, (_, long) in WEST_WALL.items():
    PROPS[f"rome_field_stakes_{id}"] = stakes(long, ord(id))
PROPS["rome_field_stakes_tent"] = stakes(5.4, 9)

# Boards painted as far hills, over the stone of other storeys' walls
PROPS["rome_field_far_capitol"] = prop([b(0.02, 3.75, 9.9, 0, 0, 0, HORIZON)])
PROPS["rome_field_far_core"] = prop([b(4.3, 3.75, 0.02, 0, 0, 0, HORIZON)])
PROPS["rome_field_far_camp"] = prop([*[b(0.02, 3.75, long + 0.08, 0, 0, mid - 8.15, HORIZON) for mid, long in WEST_WALL.values()], *[b(0.02, 0.88, 2.24, 0, 2.89, z - 8.15, HORIZON) for z in (3.0, 11.5)]])

PROPS["rome_field_gate"] = prop([*[lathe([[0.13, 0], [0.115, 3.0], [0.02, 3.18]], 0, -0.02, z, TIMBER, sides=9, solid=True) for z in (-1.2, 1.2)], *group([cyl(0.17, 3.0, 0, 0, 0, TIMBER)], (90, 0, 0), (0, 2.75, -1.5)),
                                 *[tube([[0, 2.68, z - 0.13], [0.1, 2.75, z], [0, 2.84, z + 0.13], [-0.1, 2.75, z], [0, 2.68, z - 0.13]], 0.016, ROPE, sides=5) for z in (-1.2, 1.2)]])


def arch(width, spring, top, pier=0.36):
    r = width / 2 - pier
    return [[-width / 2, 0], [-r, 0], [-r, spring], *[[r * math.cos(math.radians(180 - a)), spring + r * math.sin(math.radians(180 - a))] for a in range(15, 180, 15)], [r, spring], [r, 0], [width / 2, 0], *top]


def aqueduct():
    """Three bays of a broken aqueduct along Z, with the hills showing through it."""
    parts, w = [], 2.6
    tops = [[[1.3, 3.2], [-1.3, 3.2]], [[1.3, 3.2], [0.3, 3.2], [0.15, 3.0], [-0.35, 2.95], [-0.5, 2.72], [-1.3, 2.7]], [[1.3, 2.7], [1.0, 2.6], [0.95, 2.35], [0.62, 2.3], [0.6, 2.12], [-0.98, 2.05], [-1.05, 2.35], [-1.3, 2.4]]]
    for k, top in enumerate(tops):
        z = -2.6 + k * w
        if k < 2:
            parts.append(prism(arch(w, 1.45, top), 0.72, 0, 0, z, BLOCKS, turn=[0, -90, 0]))
        else: # The last arch has fallen: two stumps and what lies between
            parts += [prism([[-1.3, 0], [-0.94, 0], [-0.94, 1.5], [-1.02, 1.62], [-1.0, 2.0], [-1.12, 2.3], [-1.3, 2.7]], 0.72, 0, 0, z, BLOCKS, turn=[0, -90, 0]), prism([[0.94, 0], [1.3, 0], [1.3, 1.05], [1.18, 1.1], [1.1, 0.8], [0.94, 0.72]], 0.72, 0, 0, z, BLOCKS, turn=[0, -90, 0])]
    parts += [b(0.86, 0.12, 5.2 if y > 2 else 0.5, 0, y, z, BLOCKS, r=0.02) for y, z in ((1.36, -3.7), (1.36, -1.3), (1.36, 1.3))]
    parts += [b(0.9, 0.14, 3.0, 0, 3.2, -2.4, BLOCKS, r=0.03), b(0.3, 0.3, 2.6, 0.28, 3.3, -2.6, BLOCKS), b(0.3, 0.26, 2.2, -0.28, 3.3, -2.8, BLOCKS)]
    parts += [s(w_, h, d, x, y, z, BLOCKS, r=0.04, turn=t) for w_, h, d, x, y, z, t in ((0.62, 0.42, 0.7, 0.1, -0.03, 2.5, [4, 20, 6]), (0.5, 0.4, 0.55, 0.62, -0.04, 3.05, [0, 50, -8]), (0.42, 0.36, 0.5, 0.2, 0.34, 2.75, [12, 70, 5]), (0.36, 0.3, 0.42, 0.75, -0.02, 2.2, [0, 15, 14]))]
    parts += [hit(0.72, 3.2, 0.72, 0, 0, z) for z in (-3.72, -1.3, 1.3, 3.72)]
    return prop(parts)


PROPS["rome_field_aqueduct"] = aqueduct()
# The fallen, and what they dropped. tools/rome/field_fallen_places.py lays them out: run it again when anything here moves.
PROPS["rome_field_fallen"] = prop([], script="rome/field_fallen", moves=True)
PROPS["rome_field_tower"] = prop([ # The corner the elevator comes up in, made to look like a ruined watchtower
    *[s(0.5, h, 0.12, x, 0, 0.06, BLOCKS, r=0.02) for x, h in ((-3.45, 3.3), (3.0, 3.75), (5.9, 3.75))], *[b(0.34, 0.3, 0.16, x, y, 0.06, BLOCKS, r=0.02) for x, y in ((-3.78, 0.3), (-3.85, 0.95), (-3.74, 1.6), (-3.82, 2.25))],
    *[b(w_, 0.14, 0.16, x, 2.92, 0.08, BLOCKS, r=0.02) for x, w_ in ((-2.0, 2.6), (4.4, 4.2))], *[b(0.9, 0.1, 0.2, x, 1.0, 0.1, BLOCKS, r=0.02) for x in (4.5,)], b(0.62, 1.1, 0.02, 4.5, 1.1, 0.012, "#14120f r1"), *[b(0.12, 1.2, 0.09, x, 1.1, 0.045, BLOCKS, r=0.015) for x in (4.13, 4.87)], b(0.9, 0.16, 0.1, 4.5, 2.24, 0.05, BLOCKS, r=0.015),
    *[tube([[4.5 + x, 1.12, 0.03], [4.5 + x, 2.22, 0.03]], 0.012, IRON, sides=6) for x in (-0.15, 0, 0.15)]])
PROPS["rome_field_pier"] = prop([s(0.36, 2.55, 1.15, 0, 0, 0, BLOCKS, r=0.02), s(0.36, 0.45, 0.62, 0, 2.55, -0.24, BLOCKS, r=0.03), b(0.36, 0.22, 0.3, 0, 2.54, 0.28, BLOCKS, r=0.04, turn=[0, 6, 4]), b(0.44, 0.16, 1.23, 0, 0, 0, BLOCKS, r=0.03), s(0.42, 0.34, 0.5, -0.3, -0.03, 0.9, BLOCKS, r=0.05, turn=[8, 34, 10])])


# --- 5.2: the field table

def field_table():
    legs = []
    for x in (-0.62, 0.62):
        for z in (-0.55, 0.55):
            legs += [b(0.075, 0.76, 0.075, x, 0, z, WOOD, r=0.012), b(0.11, 0.05, 0.11, x, 0, z, DARKWOOD, r=0.01)]
        legs += [b(0.05, 0.1, 1.1, x, 0.62, 0, WOOD), b(0.05, 0.05, 1.1, x, 0.16, 0, WOOD)]
    rim = [b(1.62, 0.075, 0.045, 0, 0.765, z, DARKWOOD, r=0.01) for z in (-0.605, 0.605)] + [b(0.055, 0.075, 1.25, x, 0.765, 0, DARKWOOD, r=0.01) for x in (-0.785, 0.785)]
    return [*legs, *rim, b(1.6, 0.05, 1.24, 0, 0.755, 0, WOOD), b(1.3, 0.05, 0.05, 0, 0.16, 0, WOOD), b(1.52, 0.012, 1.18, 0, 0.8, 0, "#4b4429 r1"),
            *[b(1.46, 0.02, 0.28, 0, 0.822, z * 0.715, WOOD, turn=[z * 28, 0, 0], r=0.006) for z in (-1, 1)],
            *[sph(0.05, 0.05, 0.05, x, 0.83, z, BRONZE, sides=10) for x in (-0.785, 0.785) for z in (-0.605, 0.605)], hit(1.62, 0.82, 1.25, 0, 0, 0)]


PROPS["rome_field_table"] = prop(field_table(), script="rome/field_battle")
PROPS["rome_field_crate"] = prop([s(0.62, 0.52, 0.44, 0, 0, 0, WOOD, r=0.008), *[b(0.64, 0.07, 0.46, 0, y, 0, DARKWOOD, r=0.008) for y in (0.03, 0.43)], *group(helmet(), (0, 35, 0), (0.2, 0.52, -0.09))])
PROPS["rome_field_horn_rest"] = prop([
    *[tube([[s_ * 0.34, 0, 0.12], [s_ * 0.3, 1.3, 0]], 0.02, WOOD, sides=6) for s_ in (-1, 1)], *[tube([[s_ * 0.34, 0, -0.16], [s_ * 0.3, 1.3, 0]], 0.02, WOOD, sides=6) for s_ in (-1, 1)], tube([[-0.36, 1.28, 0], [0.36, 1.28, 0]], 0.018, WOOD, sides=6),
    # A cornu: a bronze horn bent most of the way round, with a bar across it
    tube([[math.cos(math.radians(a)) * 0.4, 1.32 + math.sin(math.radians(a)) * 0.4, 0.03] for a in range(200, -76, -12)], 0.013, BRONZE), *group([lathe([[0.013, 0], [0.02, 0.1], [0.036, 0.2], [0.075, 0.27], [0.07, 0.27], [0.03, 0.2]], 0, 0, 0, BRONZE, sides=16)], (0, 0, 118), (0.12, 0.94, 0.03)),
    tube([[-0.36, 1.2, 0.03], [0.4, 1.34, 0.03]], 0.012, WOOD),
    lathe([[0.2, 0], [0.24, 0.03], [0.25, 0.2], [0.24, 0.37], [0.2, 0.4]], 0, 0.25, 0.1, CRIMSON_PAINT, sides=20), cyl(0.41, 0.015, 0, 0.645, 0.1, "#c9b48c r0.8"), *[tube([[math.sin(a) * 0.245, 0.62, 0.1 + math.cos(a) * 0.245], [math.sin(a + 0.26) * 0.245, 0.28, 0.1 + math.cos(a + 0.26) * 0.245]], 0.005, ROPE, sides=4) for a in [i * math.tau / 12 for i in range(12)]],
    b(0.5, 0.04, 0.06, 0, 0.21, 0.1, WOOD), b(0.06, 0.04, 0.5, 0, 0.21, 0.1, WOOD), hit(0.75, 1.2, 0.4, 0, 0, 0.02)], script="rome/field_horn")

# --- 5.1
PROPS["rome_field_parley"] = prop([s(0.62, 0.62, 0.32, 0, 0, 2.05, BLOCKS, r=0.05), b(0.7, 0.1, 0.4, 0, -0.02, 2.05, BLOCKS, r=0.03), *group(helmet("#7a1416 r1"), (0, 60, 0), (-0.14, 0.62, 2.05)), *group(helmet("#cfc4a4 r1"), (0, -60, 0), (0.15, 0.62, 2.05))], script="rome/field_parley")

# --- 4.1: Antony's tent. It is open to +Z.
def awning():
    parts = []
    for x in (-1.75, 1.75):
        parts += [s(0.07, 2.2, 0.07, x, 0, 1.0, WOOD, r=0.015), s(0.07, 1.95, 0.07, x, 0, -1.0, WOOD, r=0.015), sph(0.09, 0.09, 0.09, x, 2.52, 0.05, BRONZE, sides=10), s(0.06, 2.5, 0.06, x, 0, 0.05, WOOD, r=0.012),
                  tube([[x, 2.2, 1.0], [x * 1.12, 0.02, 1.75]], 0.006, ROPE, sides=4), b(0.05, 0.22, 0.05, x * 1.12, -0.04, 1.75, WOOD, turn=[-20, 0, 0])]
    for i in range(7): # The roof, in strips
        x = -1.62 + i * 0.54
        cloth = CRIMSON if i % 2 else CANVAS
        parts += [b(0.54, 0.014, 1.02, x, 2.355, 0.55, cloth, turn=[17, 0, 0]), b(0.54, 0.014, 1.18, x, 2.23, -0.49, cloth, turn=[-27.5, 0, 0])]
        parts += [b(0.535, 0.2 + 0.02 * (i % 3), 0.012, x, 2.0, 1.035, cloth, turn=[-3, 0, 0]), prism([[-0.267, 0.12], [0.267, 0.12], [0, 0]], 0.012, x, 1.885, 1.042, cloth)]
        parts += [b(0.56, 1.95, 0.012, x, 0.02, -1.03 + 0.012 * (i % 2), CANVAS, turn=[0, (i % 2 * 2 - 1) * 4, 0])]
    for s_ in (-1, 1):
        parts += [b(0.012, 1.98, 0.42, s_ * 1.76, 0.02, z, CANVAS, turn=[0, s_ * t, 0]) for z, t in ((-0.82, 6), (-0.42, -6))]
        parts += [tube([[s_ * 1.74, 1.85, -0.2], [s_ * 1.7, 1.2, -0.12], [s_ * 1.76, 0.1, -0.16]], 0.06, CANVAS, sides=8)]
    return parts


PROPS["rome_field_tent"] = prop([
    *awning(), s(1.7, 0.05, 0.72, 0, 0.71, 0, WOOD, r=0.012), *[s(0.08, 0.71, 0.58, x, 0, 0, WOOD, r=0.015) for x in (-0.7, 0.7)], b(1.4, 0.08, 0.04, 0, 0.3, 0, WOOD), b(1.0, 0.006, 0.66, -0.12, 0.756, 0.0, CANVAS, turn=[0, 2, 0]),
    # Wine, coins and a plan of the marshes, held down with a dagger's sheath
    lathe([[0.03, 0], [0.035, 0.004], [0.008, 0.02], [0.008, 0.07], [0.036, 0.1], [0.042, 0.15], [0.037, 0.15], [0.03, 0.105], [0, 0.085]], -0.36, 0.762, -0.2, BRONZE, sides=14), lathe([[0.03, 0], [0.035, 0.004], [0.008, 0.02], [0.008, 0.07], [0.036, 0.1], [0.042, 0.15], [0.037, 0.15], [0.03, 0.105], [0, 0.085]], 0.3, 0.762, -0.24, BRONZE, sides=14),
    b(0.36, 0.003, 0.26, -0.54, 0.762, 0.12, "#cdbb8e r0.95", turn=[0, 14, 0]), tube([[-0.68, 0.767, 0.08], [-0.58, 0.767, 0.14], [-0.5, 0.767, 0.09], [-0.4, 0.767, 0.16]], 0.002, "#3a4f5e r1", sides=4), *[cyl(0.022, 0.004 * h, x, 0.76, z, GOLD) for x, z, h in ((0.66, -0.2, 5), (0.69, -0.17, 2), (0.63, -0.16, 1), (0.71, -0.23, 3))],
    # A lamp that hangs, and rugs on the grass
    tube([[0, 2.42, 0.05], [0, 1.98, 0.05]], 0.004, IRON, sides=4), b(2.4, 0.012, 1.5, 0, 0.0, 0.1, "#5b2420 r1"), b(2.2, 0.014, 1.3, 0, 0.0, 0.1, "#8c7449 r1"), b(2.05, 0.016, 1.15, 0, 0.0, 0.1, "#4a1c1a r1"),
], models=[model("folding_wooden_stool", -0.45, 0.016, -0.62, 10), model("folding_wooden_stool", 0.35, 0.016, -0.6, -14), model("brass_vase_02", -1.3, 0.0, -0.6, 0)], script="rome/field_tent")
PROPS["rome_field_lepidus_stool"] = prop([s(0.3, 0.035, 0.26, 0, 0.27, 0, WOOD, r=0.01), *[b(0.035, 0.28, 0.035, x, 0, z, WOOD) for x in (-0.11, 0.11) for z in (-0.09, 0.09)],
                                          # What an ass wears, hung on it by somebody unkind
                                          tube([[0.13, 0.31, 0.1], [0.18, 0.2, 0.14], [0.15, 0.07, 0.13], [0.06, 0.05, 0.16], [0.02, 0.16, 0.15], [0.08, 0.3, 0.12]], 0.007, LEATHER, sides=5), *[lathe([[0.018, 0], [0.012, 0.028], [0, 0.032]], x, 0.03, 0.15, BRONZE, sides=8) for x in (0.05, 0.12)]],
                                         seats=[{"at": [0, 0.305, 0], "size": [0.36, 0.5, 0.3]}])


# --- The baggage, with Caesar's papers

def cart():
    parts = [s(1.7, 0.06, 0.9, 0, 0.6, 0, WOOD), *[b(1.7, 0.16, 0.03, 0, 0.66, z, WOOD) for z in (-0.44,)], *[b(0.03, 0.22, 0.88, x, 0.66, 0, WOOD) for x in (-0.84, 0.84)], tube([[-0.0, 0.52, -0.62], [0, 0.52, 0.62]], 0.03, DARKWOOD),
             tube([[0.8, 0.6, -0.25], [1.5, 0.4, -0.12], [2.0, 0.06, -0.1]], 0.03, WOOD, sides=6), tube([[0.8, 0.6, 0.25], [1.5, 0.4, 0.12], [2.0, 0.06, 0.1]], 0.03, WOOD, sides=6)]
    for z in (-0.56, 0.56):
        parts += [tube([[math.sin(a * math.tau / 20) * 0.5, 0.52 + math.cos(a * math.tau / 20) * 0.5, z] for a in range(21)], 0.035, DARKWOOD, sides=6), cyl(0.15, 0.13, 0, 0.455, z, DARKWOOD, turn=[90, 0, 0]),
                  *[tube([[0, 0.52, z], [math.sin(k * math.tau / 8 + 0.2) * 0.49, 0.52 + math.cos(k * math.tau / 8 + 0.2) * 0.49, z]], 0.016, WOOD, sides=5) for k in range(8)]]
    # Tents rolled up, sacks and a jar
    parts += [*[tube([[-0.78, 0.76 + 0.17 * (k == 2), -0.3 + 0.2 * k * (k < 2) + 0.1 * (k == 2)], [-0.1, 0.76 + 0.17 * (k == 2), -0.3 + 0.2 * k * (k < 2) + 0.1 * (k == 2)]], 0.1, CANVAS, sides=10) for k in range(3)], sph(0.36, 0.3, 0.3, -0.55, 0.64, 0.24, "#8e7a56 r1", sides=12), sph(0.3, 0.26, 0.28, -0.24, 0.64, 0.28, "#7b694a r1", sides=12)]
    return prop([*parts, hit(1.7, 0.66, 1.2, 0, 0, 0), hit(0.8, 0.5, 0.8, -0.4, 0.6, 0)])


PROPS["rome_field_cart"] = cart()
PROPS["rome_field_box"] = prop([b(0.5, 0.015, 0.32, 0, 0, 0, WOOD), *[b(0.5, 0.2, 0.018, 0, 0, z, WOOD) for z in (-0.151, 0.151)], *[b(0.018, 0.2, 0.3, x, 0, 0, WOOD) for x in (-0.241, 0.241)], *[b(0.03, 0.2, 0.006, x, 0, 0.163, IRON) for x in (-0.17, 0.17)], b(0.06, 0.07, 0.01, 0, 0.12, 0.164, BRONZE),
                               *group([cyl(0.03, 0.4, 0, 0, 0, "#d8c9a0 r0.95")], (0, 0, 90), (0.2, 0.03, -0.07)), *group([cyl(0.03, 0.4, 0, 0, 0, "#cbb98d r0.95")], (0, 0, 90), (0.2, 0.03, -0.03)), *group([cyl(0.03, 0.38, 0, 0, 0, "#d8c9a0 r0.95")], (0, 4, 90), (0.2, 0.055, -0.05))], script="rome/field_box")

# --- 5.3
PROPS["rome_field_lookout"] = prop([hit(0.7, 0.2, 0.7, 0.2, 0, 0)], models=[rock(3, 0.2, -0.1, 0, 0.5, 20)], script="rome/field_lookout")
PROPS["rome_field_cassius"] = prop([hit(0.85, 0.4, 0.6, 0, 0, 0), *group(cloak(CANVAS), (0, 8, 0), (0.0, 0.4, 0.02)), *group(helmet("#cfc4a4 r1"), (0, -30, 0), (-0.3, 0.38, -0.06)), *group(spear(2.0), (0, 0, 0), (0.62, -0.1, -0.12)), tube([[0.6, 1.26, -0.12], [0.62, 1.3, -0.07], [0.62, 1.38, -0.06]], 0.006, IRON, sides=5)],
                                   models=[rock(3, 0, 0, 0, 0.62, 75)], script="rome/field_cassius")

# --- 5.4: a stake dressed as Brutus
PROPS["rome_field_night"] = prop([cyl(0.05, 0.95, 0, 0, -0.35, WOOD), b(0.44, 0.045, 0.045, 0, 0.72, -0.35, WOOD), *group(helmet("#cfc4a4 r1"), (0, 180, 0), (0, 0.86, -0.35)),
                                  *[b(0.12, 0.62 + 0.03 * (i % 2), 0.02, -0.2 + i * 0.1, 0.12, -0.31 + 0.018 * (i % 2), CANVAS, turn=[4, (i - 2) * 8, 0]) for i in range(5)], b(0.46, 0.06, 0.12, 0, 0.72, -0.34, CANVAS, r=0.025), sph(0.06, 0.06, 0.03, 0.16, 0.71, -0.27, BRONZE, sides=10),
                                  *group(shield(PALE_PAINT), (-18, 24, 0), (0.62, 0.0, -0.2)), hit(0.3, 1.0, 0.2, 0, 0, -0.38), hit(0.5, 0.9, 0.3, 0.62, 0, -0.35)], script="rome/field_night")

# --- 5.5
def rock_place():
    friends = [(-1.62, 0.75, 15), (-1.05, 2.35, 130), (1.05, 2.35, 60), (1.62, 0.75, 200)]
    parts = [
        # The slab, on two blocks
        s(1.95, 0.16, 0.72, 0, 0.34, -2.75, "rome_marble_carved", r=0.025), *[s(0.3, 0.36, 0.6, x, -0.02, -2.75, BLOCKS, r=0.03) for x in (-0.65, 0.65)], b(2.0, 0.05, 0.77, 0, 0.32, -2.75, "rome_marble_carved", r=0.02),
        s(0.86, 0.44, 0.44, 1.75, 0, -1.5, BLOCKS, r=0.05),
        # The fire: a ring of stones and burnt ends
        cyl(0.72, 0.03, 0, -0.005, 1.25, ASH), *[sph(0.19, 0.14, 0.15, math.sin(a) * 0.36, -0.02, 1.25 + math.cos(a) * 0.36, DARKSTONE, sides=8) for a in [i * math.tau / 9 for i in range(9)]],
        *[tube([[math.sin(a) * 0.28, 0.03, 1.25 + math.cos(a) * 0.28], [math.sin(a + 2.8) * 0.06, 0.13, 1.25 + math.cos(a + 2.8) * 0.06]], 0.028, CHAR, sides=6) for a in (0.3, 1.6, 2.8, 4.1, 5.3)], sph(0.3, 0.06, 0.3, 0, 0.015, 1.25, "#ff5a1c g1.4", sides=10),
        # Clitus's torch, out
        *group([tube([[0, 0, 0], [0, 0.75, 0]], 0.02, WOOD, sides=6), lathe([[0.03, 0], [0.05, 0.05], [0.05, 0.15], [0.02, 0.2], [0, 0.2]], 0, 0.7, 0, CHAR, sides=9)], (0, 40, 12), (-1.62, 0.26, 0.75)),
        # Dardanius's shield, leaning on his stone
        *group(shield(PALE_PAINT), (-24, 154, 0), (-1.25, 0.0, 2.84)),
        # Volumnius's tablets, tied like a book, and a stylus
        *group([b(0.2, 0.014, 0.27, 0, 0, 0, WOOD, r=0.004), b(0.17, 0.002, 0.24, 0, 0.0141, 0, "#38140f r0.4"), *[tube([[x, 0.0175, -0.06 + 0.04 * k], [x + 0.035, 0.0175, -0.04 + 0.04 * k]], 0.0012, "#caa893 r1", sides=4) for k, x in enumerate((-0.06, 0.0, 0.03, -0.05))]], (0, 24, 0), (1.12, 0.31, 2.35)),
        *group([b(0.2, 0.014, 0.27, 0, 0, 0, WOOD, r=0.004), b(0.17, 0.002, 0.24, 0, 0.0141, 0, "#38140f r0.4"), tube([[math.sin(a) * 0.04, 0.0175, math.cos(a) * 0.04] for a in [k * math.tau / 10 for k in range(11)]], 0.0012, "#caa893 r1", sides=4)], (0, 18, 0), (0.9, 0.31, 2.28)), tube([[1.0, 0.33, 2.52], [1.14, 0.33, 2.56]], 0.004, BRONZE, sides=5),
        # Strato's cloak, rolled round nothing, and his cup on its side
        tube([[1.35, 0.36, 0.62], [1.62, 0.375, 0.72], [1.9, 0.36, 0.86]], 0.075, "#5d5038 r1", sides=10), tube([[1.48, 0.44, 0.75], [1.5, 0.45, 0.66], [1.52, 0.38, 0.59]], 0.012, LEATHER, sides=5), tube([[1.74, 0.44, 0.88], [1.78, 0.45, 0.78], [1.8, 0.38, 0.7]], 0.012, LEATHER, sides=5),
        *group([lathe([[0.03, 0], [0.04, 0.05], [0.042, 0.09], [0.037, 0.09], [0.033, 0.05], [0, 0.01]], 0, 0, 0, CLAY, sides=12)], (0, 0, 84), (1.45, 0.05, 1.32)),
        # What the rock is made of, underneath
        hit(2.0, 0.42, 0.95, 0.0, 0, -0.5), *[hit(0.62, 0.3, 0.62, x, 0, z) for x, z, _ in friends]]
    seats = [{"at": [x, 0.45, -0.2], "size": [0.6, 0.75, 0.5]} for x in (-0.55, 0.62)]
    return prop(parts, models=[rock(5, 0.0, -0.02, -0.55, 0.8, 90), *[rock(3, x, 0, z, 0.45, yaw) for x, z, yaw in friends]], script="rome/field_rock", seats=seats)


PROPS["rome_field_rock"] = rock_place()
PROPS["rome_field_ghost"] = prop([], script="rome/field_ghost")
PROPS["rome_field_perch"] = prop([
    cyl(0.07, 2.35, 0, -0.05, 0, WOOD, solid=True), tube([[-0.55, 1.71, 0], [0.55, 1.71, 0]], 0.02, WOOD), *[tube([[x, 1.71, 0.02], [x * 1.05, 1.52, 0.03], [x * 0.9, 1.36, 0.02]], 0.007, LEATHER, sides=5) for x in (-0.36, 0.34)], *[b(0.09, 0.02, 0.05, x, 1.725, 0, LEATHER, r=0.008) for x in (-0.36, 0.34)],
    lathe([[0, 0], [0.12, 0.01], [0.17, 0.035], [0.165, 0.04], [0.11, 0.02], [0, 0.015]], 0, 1.0, 0.2, BRONZE, sides=18), b(0.06, 0.03, 0.24, 0, 0.98, 0.1, WOOD), lathe([[0.03, 0], [0.05, 0.03], [0.02, 0.08], [0, 0.12]], 0, 2.3, 0, GOLD, sides=10),
    # Two feathers, longer than any raven's
    *group([prism([[-0.02, 0.06], [0, 0], [0.024, 0.1], [0.02, 0.34], [0, 0.42], [-0.014, 0.3]], 0.003, 0, 0, 0, "#3b2c1d r0.9"), tube([[0, -0.08, 0.002], [0, 0.4, 0.002]], 0.0025, "#c9b896 r0.8", sides=4)], (-82, 30, 0), (0.3, 0.03, 0.42)),
    *group([prism([[-0.02, 0.06], [0, 0], [0.024, 0.1], [0.02, 0.3], [0, 0.36], [-0.014, 0.28]], 0.003, 0, 0, 0, "#4b3926 r0.9"), tube([[0, -0.08, 0.002], [0, 0.34, 0.002]], 0.0025, "#c9b896 r0.8", sides=4)], (-84, -50, 0), (-0.24, 0.03, 0.5)),
    lathe([[0.1, 0], [0.13, 0.02], [0.15, 0.22], [0.14, 0.22], [0.12, 0.03], [0, 0.02]], -0.32, 0, 0.12, WOOD, sides=14), sph(0.2, 0.08, 0.2, -0.32, 0.13, 0.12, "#5a1f1b r0.6", sides=10)], script="rome/field_perch")
# A stone for the fallen, with a lamp to be lit. The name is cut over it.
PROPS["rome_field_stone"] = prop([b(0.4, 0.52, 0.15, 0, -0.03, -0.1, BLOCKS, r=0.012), b(0.46, 0.05, 0.2, 0, 0.47, -0.1, BLOCKS, r=0.01), prism([[-0.22, 0], [0.22, 0], [0, 0.12]], 0.17, 0, 0.52, -0.1, BLOCKS), s(0.52, 0.12, 0.42, 0, -0.03, 0.02, BLOCKS, r=0.02), hit(0.42, 0.6, 0.2, 0, 0, -0.1),
                                  lathe([[0, 0], [0.032, 0], [0.036, 0.008], [0.052, 0.022], [0.05, 0.036], [0.02, 0.044], [0, 0.04]], 0, 0.09, 0.1, CLAY, sides=16), tube([[0, 0.114, 0.14], [0, 0.116, 0.18], [0, 0.124, 0.194]], 0.012, CLAY)], script="rome/rome_flame")

FALLEN = ("CASSIVS", "TITINIVS", "CATO", "PORTIA", "THE REST")


def on_land(item):
    """Lifts something to the ground it stands on."""
    return {**item, "y": rn(item.get("y", 0) + ground(*item["at"]))}


def stand(id, kind, x, z, yaw=0, y=0, **k):
    return on_land(P(id, kind, x, z, yaw, y, **k))


def place():
    props = [
        P("field_ground", "rome_field_ground", 0, 0), P("field_fallen", "rome_field_fallen", 0, 0),
        P("field_far_capitol", "rome_field_far_capitol", 8.13, -10), P("field_far_core", "rome_field_far_core", -5.75, 1.43), P("field_far_camp", "rome_field_far_camp", -7.88, 8.15),
        P("field_tower", "rome_field_tower", 0, 1.4), P("field_pier", "rome_field_pier", 7.87, 1.98), P("field_aqueduct", "rome_field_aqueduct", 8.72, -10.9),
        *[P(f"field_gate_{i}", "rome_field_gate", -7.72, z) for i, z in enumerate((3.0, 11.5))],
        *[P(f"field_stakes_{id}", f"rome_field_stakes_{id}", -7.7, mid, 90) for id, (mid, _) in WEST_WALL.items()],
        # 5.2
        P("field_table", "rome_field_table", 1.0, 8.4), stand("field_crate", "rome_field_crate", 2.75, 8.4, 80), on_land(paper("field_orders", 2.72, 8.52, 80, 0.523, "rome_field/orders")),
        stand("field_table_lamp_a", "rome_lamp_stand", -0.45, 7.0), stand("field_table_lamp_b", "rome_lamp_stand", 2.5, 9.7), stand("field_brazier", "rome_brazier", -1.0, 9.6), stand("field_stool_a", "rome_stool", -0.75, 8.3, 100), stand("field_horn", "rome_field_horn_rest", -2.6, 6.7, 25),
        # 4.1
        stand("field_tent", "rome_field_tent", -4.1, 13.45, 180), stand("field_tent_stool", "rome_field_lepidus_stool", -5.55, 13.1, 195), P("field_stakes_tent", "rome_field_stakes_tent", -4.3, 14.72, 180),
        on_land(paper("field_muster", 5.82, 2.88, 12, 0.663, "rome_field/muster")), stand("field_cart", "rome_field_cart", 5.6, 2.55, 0), stand("field_box", "rome_field_box", 6.14, 2.6, 0, 0.66),
        # 5.1
        stand("field_parley", "rome_field_parley", 14.0, 10.3),
        # 5.3
        stand("field_lookout", "rome_field_lookout", 16.9, -11.3), stand("field_cassius", "rome_field_cassius", 15.0, -11.7, 60),
        # 5.4
        stand("field_night", "rome_field_night", 11.0, -9.6),
        # 5.5
        stand("field_rock", "rome_field_rock", 16.6, 0.4), stand("field_ghost", "rome_field_ghost", 18.85, -1.0, -50), stand("field_rock_tree", "rome_field_tree_leaning", 19.2, -1.25, 170),
        *[stand(f"field_stone_{i}", "rome_field_stone", 15.35 + i * 0.95, 4.55 + 0.12 * (i % 2), 0, 0, at=[0, 0.12, 0.196], height=0.07, lit=False, energy=0.0, hold=[0.3, 0.3, 0.3]) for i in range(5)],
        *[on_land({**carve(f"field_name_{i}", 15.35 + i * 0.95, 4.53 + 0.12 * (i % 2), 0, 0.33, name, 0.058, spacing=0.02, material="#4a1c16 r0.8")}) for i, name in enumerate(FALLEN)],
        # The eagles' perch, and what an augur wrote
        stand("field_perch", "rome_field_perch", -5.4, 7.0, 60), stand("field_augur_stone", "rome_field_boulders", -6.5, 8.6, 30, 0.2), on_land(paper("field_augury", -6.45, 8.5, 70, 0.56, "rome_field/augury")),
        # Standards, still up
        stand("field_banner_a", "rome_field_banner", -1.75, 13.0, 200, side=1, lean=3), stand("field_banner_b", "rome_field_banner", -6.5, 13.2, 160, side=1, lean=-2), stand("field_banner_c", "rome_field_banner", 6.7, 8.3, 250, side=0, lean=-14, torn=0.3), stand("field_banner_d", "rome_field_banner", 12.9, 2.6, 215, side=0, lean=6),
        stand("field_banner_e", "rome_field_banner", 17.7, -12.7, 230, side=0, lean=-5, torn=0.25), stand("field_banner_f", "rome_field_banner", 19.1, 13.3, 215, side=1, lean=4), stand("field_banner_g", "rome_field_banner", 9.4, 7.7, 200, side=1, lean=11, torn=0.35), stand("field_banner_h", "rome_field_banner", 9.95, -6.75, 160, side=1, lean=-9, torn=0.4),
        # Trees and rocks
        stand("field_tree_a", "rome_field_tree_tall", 7.0, 12.9, 40), stand("field_tree_b", "rome_field_tree_broken", 12.6, -8.9, 200), stand("field_tree_c", "rome_field_tree_tall", 19.0, 7.3, 260), stand("field_tree_d", "rome_field_tree_leaning", 9.3, 14.0, 80), stand("field_tree_e", "rome_field_tree_broken", -6.9, 5.5, 200),
        stand("field_boulder_a", "rome_field_boulder", 13.3, -13.7, 20, 0.32), stand("field_boulder_b", "rome_field_boulders", 19.0, -6.3, 70, 0.22), stand("field_boulder_c", "rome_field_boulder", 4.2, 14.2, 130, 0.32),
        # What was dropped
        stand("field_shields", "rome_field_shields", 6.9, 6.0, -60), stand("field_wheel", "rome_field_wheel", 3.4, 12.8, 25), stand("field_spears_a", "rome_field_spears", 12.5, 7.0, 40), stand("field_spears_b", "rome_field_spears", 13.6, -4.0, 200), stand("field_spears_c", "rome_field_spears", 18.6, 9.7, 100),
        stand("field_shield_a", "rome_field_shield_pale", 12.9, 5.0, 35), stand("field_shield_b", "rome_field_shield_crimson", 10.3, 9.4, 120), stand("field_shield_c", "rome_field_shield_crimson", 5.0, 9.6, 250), stand("field_shield_d", "rome_field_shield_pale", 14.2, -5.4, 310), stand("field_shield_e", "rome_field_shield_pale", 17.6, 13.7, 20), stand("field_shield_f", "rome_field_shield_crimson", 12.2, -12.6, 75),
        # Fire
        stand("field_parley_brazier", "rome_brazier", 11.3, 13.3), stand("field_hill_brazier", "rome_brazier", 13.5, -7.6), stand("field_stones_lamp", "rome_lamp_stand", 14.6, 5.3), stand("field_tent_lamp", "rome_lamp_stand", -2.75, 13.75), stand("field_road_brazier", "rome_brazier", 13.4, -0.6), stand("field_perch_brazier", "rome_brazier", -4.0, 4.9), stand("field_east_brazier", "rome_brazier", 18.7, 11.6),
    ]
    lights = [
        glow("field_glow_table", 1.0, 8.2, 2.5, 0.8, 5), glow("field_glow_brazier", -1.0, 9.6, 1.1, 1.0, 5), glow("field_glow_tent", -4.1, 12.9, 1.75, 1.0, 4), glow("field_glow_cart", 5.4, 3.5, 2.3, 0.7, 4.5), glow("field_glow_perch", -4.0, 4.9, 1.1, 0.9, 5),
        glow("field_glow_parley", 11.3, 13.3, 1.2, 1.2, 6), glow("field_glow_east", 18.7, 11.6, 1.2, 1.1, 6), glow("field_glow_stones", 16.6, 5.4, 1.5, 0.8, 5), glow("field_glow_rock", 16.6, 1.6, 0.8, 0.7, 5), glow("field_glow_road", 13.4, -0.6, 1.2, 0.9, 5),
        glow("field_glow_hill", 13.5, -7.6, 1.2, 1.0, 5.5), {**Lt("field_moon", 17, -11, 3.5, (0.2, 0.2), 0.7, 7, MOON, panel=False)}, {**Lt("field_dusk", 14, 7, 3.5, (0.2, 0.2), 0.8, 9, DUSK, panel=False)}, {**Lt("field_afterglow", 6.5, 13, 2.6, (0.2, 0.2), 0.6, 7, "#d08a6a", panel=False)}]
    return {"rooms": on(N, room("field_west", [-8, 1.3, 8, 15], GRASS, SKY), room("field_east", [8, -15, 20, 15], GRASS, SKY)), "props": on(N, *props), "lights": on(N, *lights)}


def view(name, x, z, yaw, pitch=0, y=1.67, **k):
    return {"name": name, "level": 33, "at": [x, rn(y + ground(x, z)), z], "yaw": yaw, "pitch": pitch, **k}


def used(name, node, **k):
    return {"name": name, "level": 33, "at": [0, 1.67, 3], "yaw": 0, "pitch": 0, "station": f"Generated/Props/{node}", "use": True, **k}


VIEWS = [
    view("arrival", 0, 2.3, 180, -8), view("east", 7.4, 10.5, 290, -4), view("back", 6.5, 11.5, 40, -4), view("tent", -3.6, 10.4, 172, -6), view("parley", 14, 14.3, 0, -3), view("rock", 14.4, 4.0, 318, -14), view("hill", 12.2, -4.4, 325, 2),
    view("top", 15.2, -8.8, 325, -18), view("under", 11.6, -5.6, 25, -4), view("perch", -3.2, 9.2, 48, -6), view("cart", 4.6, 5.0, 340, -14), view("stones", 17.2, 6.6, 2, -22), view("sword", 16.2, 1.6, 340, -38), view("wax", -4.1, 12.6, 180, -35), view("summit", 15.9, -10.4, 130, -30), view("table", 2.7, 10.3, 35, -26), view("slab", 14.7, -3.6, 215, -20),
    view("fallen_edge", 6.9, 11.3, 292, -7), view("fallen_road", 11.5, 1.0, 172, -9), view("fallen_near", 8.0, 9.2, 285, -30), view("fallen_close", 9.9, 6.5, 205, -50, 1.3), view("fallen_north", 12.4, -2.6, 250, -14), view("fallen_heap", 11.0, 10.6, 25, -26),
    used("use_south", "FieldTable/South", fov=54), used("use_north", "FieldTable/North", fov=54), used("use_parley", "FieldParley/Station", fov=55), used("use_tent", "FieldTent/Station", fov=48), used("use_lookout", "FieldLookout/Station", fov=21), used("use_night", "FieldNight/Station", fov=58),
]
