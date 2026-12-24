"""The Merrow House's crypt, in the cellar: vaults, the family's tombs, and a stone woman with a lily."""
import math

from floor_kit import *

STONE, CARVED, IRON, BRASS, WOOD, BOARDS = "haunted_stone", "haunted_under_carved", "haunted_iron", "haunted_brass", "haunted_wood", "haunted_boards"
SLATE, WAX = "#26262a r0.4", "haunted_wax"
SCRIPTS = "haunted/under/"
SPRING, RISE = 1.95, 1.37
BAY, DEEP = 4.8, 3.6375
NORTH, MIDDLE, SOUTH = 7.575, 11.2125, 14.85


def bend(u): return max(1 - abs(u) ** 1.55, 0) ** 0.72


def rib(wide, deep, n=18):
    """Half a vault's line from corner to corner, just under the stone."""
    out = []
    for i in range(n + 1):
        u = math.sin((i / n * 2 - 1) * math.pi / 2)
        out.append([u * wide / 2, SPRING - 0.035 + RISE * bend(u), u * deep / 2])
    return out


def vault():
    a = rib(BAY, DEEP)
    boss = lathe([[0, -0.11], [0.05, -0.1], [0.075, -0.06], [0.13, -0.05], [0.15, -0.01], [0.15, 0.05], [0, 0.05]], 0, SPRING + RISE - 0.03, 0, CARVED, sides=12)
    boss["points"] = [[p[0], rn(p[1] + 0.11)] for p in boss["points"]]
    boss["size"][1] = 0.16
    boss["at"][1] = rn(boss["at"][1] - 0.11)
    return prop([tube(a, 0.06, CARVED, sides=8), tube([[x, y, -z] for x, y, z in a], 0.06, CARVED, sides=8), boss], merge=True,
                models=[model("haunted_under_vault")])


def column():
    turn = [[0, 0], [0.3, 0], [0.3, 0.1], [0.26, 0.12], [0.275, 0.17], [0.22, 0.24], [0.2, 0.27], [0.19, 1.0], [0.19, 1.6], [0.215, 1.62], [0.215, 1.66],
            [0.2, 1.68], [0.24, 1.76], [0.33, 1.84], [0.34, 1.86], [0.34, 1.96], [0, 1.96]]
    parts = [lathe(turn, 0, 0.12, 0, CARVED, sides=20), s(0.7, 0.12, 0.7, 0, 0, 0, CARVED), hit(0.44, 1.9, 0.44, 0, 0.1, 0)]
    ring = 0.36
    parts.append(tube([[math.sin(a * math.pi / 12) * ring, 0, math.cos(a * math.pi / 12) * ring] for a in range(25)], 0.011, IRON, y=1.5))
    for i in range(6):
        a = i * math.pi / 3
        x, z = math.sin(a) * ring, math.cos(a) * ring
        parts.append(tube([[x * 0.55, -0.1, z * 0.55], [x * 0.8, -0.09, z * 0.8], [x, 0, z]], 0.006, IRON, y=1.5, sides=6))
        parts.append(cyl(0.05, 0.02, x, 1.5, z, IRON))
    return prop(parts, script=SCRIPTS + "corona", merge=True)


def respond():
    """Half a column against a wall."""
    turn = [[0, 0], [0.16, 0], [0.16, 0.12], [0.135, 0.2], [0.105, 0.26], [0.1, 1.62], [0.12, 1.65], [0.115, 1.7], [0.165, 1.84], [0.17, 1.96], [0, 1.96]]
    return prop([lathe(turn, 0, 0, 0, CARVED, sides=16), hit(0.3, 1.9, 0.3, 0, 0, 0)], merge=True)


def arch(deep):
    """The band between two columns."""
    return prop([tube([[0, y, z] for x, y, z in rib(0, deep)], 0.1, CARVED, sides=8), tube([[0, y - 0.07, z] for x, y, z in rib(0, deep * 0.97)], 0.055, CARVED, sides=8)], merge=True)


def tomb():
    """Against a wall at z = 0: a chest, its lid, and a slate in a pointed arch."""
    p = [s(1.84, 0.1, 0.88, 0, 0, 0.44, CARVED), s(1.7, 0.6, 0.78, 0, 0.1, 0.41, STONE), b(1.76, 0.05, 0.82, 0, 0.66, 0.42, CARVED, r=0.012),
         s(1.84, 0.1, 0.88, 0, 0.71, 0.44, CARVED, r=0.02)]
    for x in (-0.78, -0.27, 0.27, 0.78):
        p.append(b(0.09, 0.52, 0.03, x, 0.12, 0.8, CARVED, r=0.008))
    for x in (-0.525, 0.0, 0.525):
        p += [b(0.4, 0.44, 0.012, x, 0.16, 0.798, SLATE), b(0.3, 0.02, 0.02, x, 0.6, 0.806, CARVED)]
    p += [b(1.5, 1.35, 0.05, 0, 0.8, 0.06, CARVED), b(1.34, 0.86, 0.03, 0, 0.9, 0.095, SLATE, r=0.008)]
    outer = arc(0, 0, 0.84, 0, 180, 14)
    inner = arc(0, 0, 0.7, 180, 0, 14)
    p.append(prism([[x, y * 0.62] for x, y in outer] + [[x, y * 0.62] for x, y in inner], 0.16, 0, 1.78, 0.08, CARVED))
    p.append(prism([[x, y * 0.62] for x, y in arc(0, 0, 0.72, 0, 180, 14)], 0.06, 0, 1.78, 0.05, CARVED))
    for x in (-0.77, 0.77):
        p += [b(0.14, 0.98, 0.16, x, 0.81, 0.08, CARVED, r=0.01), b(0.19, 0.05, 0.19, x, 1.75, 0.09, CARVED, r=0.01), b(0.19, 0.05, 0.19, x, 0.81, 0.09, CARVED, r=0.01)]
    return p


def chest():
    """A tomb that stands free, for an effigy."""
    p = [s(2.16, 0.12, 0.98, 0, 0, 0, CARVED), s(1.94, 0.6, 0.76, 0, 0.12, 0, STONE), s(2.12, 0.14, 0.94, 0, 0.72, 0, CARVED, r=0.03), b(2.0, 0.05, 0.84, 0, 0.68, 0, CARVED, r=0.012)]
    for side in (-1, 1):
        for i in range(5):
            p.append(lathe([[0, 0], [0.05, 0], [0.05, 0.04], [0.03, 0.07], [0.033, 0.4], [0.05, 0.44], [0.05, 0.52], [0, 0.52]], -0.86 + i * 0.43, 0.14, side * 0.4, CARVED, sides=10))
    p += [b(1.2, 0.36, 0.02, 0, 0.24, 0.388, SLATE)]
    return p


def sarcophagus():
    """Hollow, with walls 8 cm thick. offer_tomb.gd adds the lid and what is inside."""
    p = [s(2.1, 0.12, 1.06, 0, 0, 0, CARVED), b(1.98, 0.05, 0.94, 0, 0.12, 0, CARVED, r=0.015)]
    p += [s(1.9, 0.63, 0.1, 0, 0.17, z, CARVED) for z in (-0.39, 0.39)] + [s(0.1, 0.63, 0.7, x, 0.17, 0, CARVED) for x in (-0.9, 0.9)]
    for z in (-1, 1):
        for i in range(4):
            p.append(b(0.36, 0.34, 0.02, -0.66 + i * 0.44, 0.3, z * 0.445, SLATE, r=0.006))
        for x in (-0.92, 0.92):
            p.append(lathe([[0, 0], [0.07, 0], [0.07, 0.04], [0.045, 0.08], [0.05, 0.5], [0.07, 0.56], [0.07, 0.62], [0, 0.62]], x, 0.17, z * 0.41, CARVED, sides=12))
    return p


def urn_wall():
    p = [s(4.16, 0.78, 0.32, 0, 0, 0.16, STONE), b(4.24, 0.1, 0.38, 0, 0, 0.18, CARVED, r=0.012), b(4.2, 0.1, 0.36, 0, 0.87, 0.17, CARVED, r=0.012), b(4.16, 0.09, 0.32, 0, 0.78, 0.16, CARVED), s(4.16, 0.06, 0.32, 0, 0.96, 0.16, STONE)]
    p[0]["size"][0] = 1.21
    p[0]["at"] = [-1.475, 0, 0.16]
    p += [s(1.21, 0.78, 0.32, 1.475, 0, 0.16, STONE), s(2.95 - 1.21, 0.78, 0.04, 0, 0, 0.02, STONE), s(0.63, 0.78, 0.32, -0.555 + 0.0, 0, 0.16, STONE)]
    # The drawer's gap is between x = 1.24 and 1.86, so the base is laid in pieces around it.
    p = p[1:5] + [s(3.32, 0.78, 0.32, -0.42, 0, 0.16, STONE), s(0.22, 0.78, 0.32, 1.97, 0, 0.16, STONE), s(0.62, 0.15, 0.32, 1.55, 0, 0.16, STONE), s(0.62, 0.1, 0.32, 1.55, 0.68, 0.16, STONE), s(0.62, 0.55, 0.03, 1.55, 0.14, 0.015, "#0c0b0c r1")]
    p += [b(4.16, 0.7, 0.03, 0, 1.0, 0.015, "#121013 r0.95")]
    for i in range(9):
        p.append(s(0.1, 0.52, 0.3, (i - 4) * 0.5, 1.0, 0.15, STONE))
    for i in range(8): # Round heads over the niches.
        x = (i - 3.5) * 0.5
        top = [[-0.21, 0], *[[q[0], q[1]] for q in reversed(arc(0, 0, 0.2, 0, 180, 10))], [0.21, 0], [0.21, 0.26], [-0.21, 0.26]]
        p.append(prism(top, 0.28, x, 1.42, 0.14, STONE))
    p += [b(4.24, 0.07, 0.36, 0, 1.67, 0.17, CARVED, r=0.012), b(2.3, 0.42, 0.04, 0, 1.76 - 0.02, 0.02, SLATE), b(2.42, 0.05, 0.09, 0, 2.13, 0.04, CARVED, r=0.01)]
    for x in (-1.18, 1.18):
        p.append(b(0.08, 0.42, 0.07, x, 1.73, 0.035, CARVED, r=0.01))
    return p


def font():
    return [lathe([[0, 0], [0.34, 0], [0.34, 0.07], [0.28, 0.1], [0.2, 0.16], [0.12, 0.24], [0.11, 0.6], [0.16, 0.66], [0.3, 0.74], [0.38, 0.86], [0.39, 0.97], [0.345, 0.98], [0.325, 0.9], [0.24, 0.84], [0, 0.82]], 0, 0, 0, CARVED, sides=32),
            hit(0.62, 0.95, 0.62, 0, 0, 0)]


def plinth():
    return [s(1.0, 0.14, 0.9, 0, 0, 0, CARVED), s(0.86, 0.2, 0.76, 0, 0.14, 0, STONE), s(0.94, 0.08, 0.84, 0, 0.34, 0, CARVED, r=0.02)]


def coffin(x, y, z, wide, long, high, mat, turn=0):
    """A six-sided coffin lying along x, narrow at the feet. Prisms stand up, so it is laid on its back."""
    half = wide / 2
    outline = [[-half * 0.62, 0], [half * 0.62, 0], [half, long * 0.7], [half * 0.66, long], [-half * 0.66, long], [-half, long * 0.7]]
    return prism([[p[0], p[1]] for p in outline], high, x, y + high / 2 - long / 2, z, mat, turn=[-90, 0, 90 + turn])


def bell_coffin():
    p = []
    for x in (-0.6, 0.6): # Trestles.
        p += [b(0.07, 0.06, 0.62, x, 0.54, 0.42, BOARDS), b(0.05, 0.55, 0.05, x, 0, 0.16, BOARDS, turn=[8, 0, 0]), b(0.05, 0.55, 0.05, x, 0, 0.68, BOARDS, turn=[-8, 0, 0]), b(0.04, 0.05, 0.44, x, 0.2, 0.42, BOARDS)]
    p += [coffin(0, 0.6, 0.42, 0.6, 1.8, 0.3, WOOD), coffin(0, 0.9, 0.42, 0.64, 1.86, 0.03, WOOD), coffin(0, 0.93, 0.42, 0.5, 1.7, 0.02, WOOD)]
    p += [hit(1.8, 0.95, 0.62, 0, 0, 0.42)]
    for x in (-0.5, 0, 0.5):
        p += [b(0.12, 0.05, 0.012, x, 0.74, 0.735, BRASS, r=0.004), tube([[-0.05, 0.03, 0], [-0.05, 0, 0.03], [0.05, 0, 0.03], [0.05, 0.03, 0]], 0.006, BRASS, x=x, y=0.73, z=0.742)]
    p += [cyl(0.035, 0.78, 0.74, 0.95, 0.42, BRASS), cyl(0.09, 0.03, 0.74, 0.95, 0.42, BRASS), tube([[0, 0, 0], [0, 0.05, 0], [-0.05, 0.08, 0], [-0.12, 0.04, 0]], 0.008, IRON, x=0.74, y=1.6, z=0.42)]
    p += [b(0.34, 0.14, 0.006, -0.35, 0.952, 0.42, BRASS, r=0.002)]
    return p


def bench():
    p = [s(1.7, 0.08, 0.42, 0, 0.42, 0, CARVED, r=0.015)]
    for x in (-0.65, 0.65):
        p += [s(0.18, 0.42, 0.36, x, 0, 0, CARVED), b(0.24, 0.05, 0.4, x, 0.0, 0, CARVED, r=0.01)]
    return p


def work_table():
    """The sexton's: boards on barrels of nothing in particular."""
    p = [s(1.5, 0.05, 0.6, 0, 0.78, 0, BOARDS, r=0.01)]
    for x in (-0.65, 0.65):
        for z in (-0.22, 0.22):
            p.append(b(0.07, 0.78, 0.07, x, 0, z, BOARDS))
        p.append(b(0.05, 0.07, 0.44, x, 0.2, 0, BOARDS))
    p += [b(1.3, 0.03, 0.5, 0, 0.24, 0, BOARDS), hit(1.45, 0.75, 0.55, 0, 0, 0)]
    # An unfinished stone, a mallet, chisels in a roll, and candle ends.
    p += [b(0.42, 0.06, 0.3, 0.42, 0.83, -0.05, CARVED, turn=[0, 12, 0]), cyl(0.11, 0.13, -0.05, 0.83, -0.12, BOARDS), cyl(0.03, 0.2, -0.05, 0.9, -0.12, BOARDS)]
    for i in range(4):
        p += [b(0.012, 0.012, 0.17, -0.02 + i * 0.045, 0.83, 0.16, IRON, turn=[0, 4 - i * 3, 0])]
    for x, h in ((-0.66, 0.06), (-0.6, 0.035), (-0.63, 0.05)):
        p.append(cyl(0.035, h, x, 0.83, -0.2 + abs(x + 0.63), WAX))
    p += [cyl(0.24, 0.26, 0.45, 0.27, 0, IRON), cyl(0.2, 0.2, -0.3, 0.27, 0.05, BOARDS), b(0.3, 0.12, 0.2, 0.05, 0.27, 0.0, "#5a4a34 r0.95", r=0.04)]
    return p


def floor_slab():
    return [b(1.5, 0.014, 0.72, 0, 0, 0, CARVED, r=0.005), b(1.38, 0.004, 0.6, 0, 0.013, 0, SLATE)]


def rope():
    """A coil, for lowering."""
    p = []
    for i in range(4):
        r = 0.17 - 0.012 * (i % 2)
        p.append(tube([[math.cos(a / 8 * math.pi) * r, 0.018 + i * 0.03, math.sin(a / 8 * math.pi) * r] for a in range(17)], 0.016, "#8a7448 r0.95"))
    p.append(tube([[0.16, 0.12, 0], [0.24, 0.07, 0.06], [0.33, 0.016, 0.03], [0.42, 0.016, 0.12]], 0.016, "#8a7448 r0.95"))
    return p


PROPS = {
    "haunted_under_vault": vault(),
    "haunted_under_column": column(),
    "haunted_under_respond": respond(),
    "haunted_under_arch_z": arch(DEEP),
    "haunted_under_arch_x": arch(BAY),
    "haunted_under_tomb": prop(tomb(), script=SCRIPTS + "tomb"),
    "haunted_under_blank": prop(tomb(), script=SCRIPTS + "blank_plate"),
    "haunted_under_chest": prop(chest(), script=SCRIPTS + "effigy"),
    "haunted_under_offer": prop(sarcophagus(), script=SCRIPTS + "offer_tomb", merge=True),
    "haunted_under_urns": prop(urn_wall(), script=SCRIPTS + "urns"),
    "haunted_under_font": prop(font(), script=SCRIPTS + "font_bowl"),
    "haunted_under_mourner": prop(plinth(), script=SCRIPTS + "mourner", merge=True),
    "haunted_under_gate": prop([b(0.09, 2.2, 0.09, x, 0, 0.04, IRON) for x in (-0.89, 0.89)], script=SCRIPTS + "gate"),
    "haunted_under_bell_coffin": prop(bell_coffin(), script=SCRIPTS + "safety_coffin"),
    "haunted_under_bench": prop(bench(), seats=[{"at": [x, 0.5, 0], "size": [0.75, 0.9, 0.5]} for x in (-0.42, 0.42)]),
    "haunted_under_table": prop(work_table()),
    "haunted_under_spade": prop([], script=SCRIPTS + "shovel_rest"),
    "haunted_under_ladder": prop([hit(0.75, 1.3, 0.35, 0, 0, 0)], models=[model("wooden_ladder")]),
    "haunted_under_slab": prop(floor_slab(), merge=True),
    "haunted_under_rope": prop(rope()),
    "haunted_under_mark": prop([], script=SCRIPTS + "mark"),
    "haunted_under_stool": prop([hit(0.36, 0.42, 0.36, 0, 0, 0)], models=[model("wooden_stool_01")], seats=[{"at": [0, 0.45, 0], "size": [0.5, 0.8, 0.5]}]),
}

BAYS = [-9.6, -4.8, 0, 4.8, 9.6]
LINES = [-7.2, -2.4, 2.4, 7.2]
PLACED = []
for i, x in enumerate(BAYS):
    PLACED += [P(f"under_vault_n{i}", "haunted_under_vault", x, NORTH + DEEP / 2), P(f"under_vault_s{i}", "haunted_under_vault", x, MIDDLE + DEEP / 2),
               P(f"under_arch_x{i}", "haunted_under_arch_x", x, MIDDLE, 90)]
for i, x in enumerate(LINES):
    PLACED += [P(f"under_column_{i}", "haunted_under_column", x, MIDDLE),
               P(f"under_arch_n{i}", "haunted_under_arch_z", x, NORTH + DEEP / 2), P(f"under_arch_s{i}", "haunted_under_arch_z", x, MIDDLE + DEEP / 2),
               P(f"under_respond_n{i}", "haunted_under_respond", x, NORTH + 0.1), P(f"under_respond_s{i}", "haunted_under_respond", x, SOUTH - 0.1)]
PLACED += [P("under_respond_w", "haunted_under_respond", -11.825, MIDDLE), P("under_respond_e", "haunted_under_respond", 11.825, MIDDLE)]
for who, x in (("ambrose", -10.25), ("odile", -8.3), ("finch", -5.8), ("tansy", -3.85), ("pip", 3.85), ("visitor", 8.3)):
    PLACED.append(P(f"under_tomb_{who}", "haunted_under_tomb", x, SOUTH, 180, who=who))
TOP = dict(words_at=[0, 0.545, 0.401], letter=0.085, wide=1.16, lid=[0.35, 0.98, 0.32])
PLACED += [
    P("under_tomb_blank", "haunted_under_blank", 5.8, SOUTH, 180, who="blank"),
    P("under_tomb_josiah", "haunted_under_chest", -4.8, MIDDLE, 180, who="josiah", **TOP),
    P("under_tomb_adelaide", "haunted_under_chest", 4.8, MIDDLE, 180, who="adelaide", **TOP),
    P("under_offer", "haunted_under_offer", 0, MIDDLE, 180),
    P("under_urns", "haunted_under_urns", 0, SOUTH, 180),
    P("under_font", "haunted_under_font", 3.5, 8.6),
    P("under_mourner", "haunted_under_mourner", -9.6, 8.25, 0, spots=[[-7.2, 10.15], [-2.4, 10.15], [2.4, 10.15], [7.2, 10.15], [-7.2, 12.35], [-2.4, 12.35], [2.4, 12.35], [7.2, 12.35]]),
    P("under_gate", "haunted_under_gate", 0, 7.62),
    P("under_bell_coffin", "haunted_under_bell_coffin", 10.35, SOUTH, 180),
    P("under_bench", "haunted_under_bench", -4.8, 7.98),
    P("under_table", "haunted_under_table", 9.7, 8.0),
    P("under_ledger", "document", 9.45, 8.1, 8, y=0.835, text="haunted_under/sexton"),
    P("under_spade", "haunted_under_spade", 8.45, 7.6),
    P("under_ladder", "haunted_under_ladder", 11.45, 9.4, 90),
    P("under_stool", "haunted_under_stool", 9.3, 8.75),
    P("under_rope", "haunted_under_rope", 11.3, 8.3),
    P("under_candle_table", "haunted_house_candle", 10.3, 8.05, y=0.83),
    P("under_moth_gate", "haunted_under_mark", 0, 7.59, y=2.78, picture="moth", wide=0.62, high=0.62, color="b8a888"),
    P("under_note_mourner", "haunted_under_mark", -11.9, 9.4, 90, y=1.5, text="she only wants\nto give it to you.\nlook away", letter=0.12, color="8affc0", veiled=True),
    P("under_note_visitor", "haunted_under_mark", 11.9, 11.95, -90, y=1.55, text="there is always\nroom", letter=0.15, color="8affc0", veiled=True),
]
for i, (x, z, yaw, text) in enumerate(((-1.7, 9.1, 0, "BISCUIT\nA good dog. 1888"), (1.5, 9.3, 0, "THE PIANO TUNER\nHe knew where to stop."), (-7.2, 8.6, 0, "A SALESMAN\nHe was told."), (6.4, 8.5, 0, "SEVERAL MICE\nWith apologies."))):
    PLACED += [P(f"under_slab_{i}", "haunted_under_slab", x, z, yaw)]
    PLACED += [P(f"under_slab_words_{i}", "haunted_under_words", x, z, yaw, y=0.018, text=text, letter=0.088, font="serif_bold", color="a89468")]
PROPS["haunted_under_words"] = prop([], script=SCRIPTS + "floor_words")
for i, (x, z, yaw) in enumerate(((-11.88, 7.62, 45), (11.88, 7.62, -45), (11.88, 14.8, -135), (-2.55, 7.6, 20), (7.35, 7.6, -20))):
    PLACED.append(P(f"under_web_{i}", "haunted_under_mark", x + 0.25 * math.sin(math.radians(yaw)), z + 0.25 * math.cos(math.radians(yaw)), yaw, y=2.25, picture="cobweb", wide=0.8, high=0.8, color="b8b4aa60"))

WARM = "#ffb469"
LIGHTS = [
    Lt("under_light_0", -10.4, 11.6, 1.7, e=0.32, r=5.5, c=WARM, panel=False), Lt("under_light_1", -5, 9.6, 1.9, e=0.3, r=5, c=WARM, panel=False),
    Lt("under_light_2", -5, 13.2, 1.9, e=0.38, r=5, c=WARM, panel=False), Lt("under_light_3", 0, 9.4, 2.1, e=0.42, r=5.5, c=WARM, panel=False),
    Lt("under_light_4", 0, 13.2, 2.1, e=0.42, r=5, c=WARM, panel=False), Lt("under_light_5", 5, 13.2, 1.9, e=0.38, r=5, c=WARM, panel=False),
    Lt("under_light_6", 5, 9.6, 1.9, e=0.3, r=5, c=WARM, panel=False), Lt("under_light_7", 10.2, 8.6, 1.5, e=0.42, r=5, c=WARM, panel=False),
    Lt("under_light_8", 10, 12.6, 1.9, e=0.28, r=4.5, c="#9ab4d8", panel=False), Lt("under_light_9", -9.6, 9.8, 2.6, e=0.3, r=4.5, c="#9ab4d8", panel=False),
]
VIEWS = [
    {"name": "haunted_crypt", "level": 65, "at": [0, 1.67, 8.3], "yaw": 180, "pitch": -4, "fov": 80},
    {"name": "haunted_crypt_tombs", "level": 65, "at": [-1.6, 1.67, 12.6], "yaw": 100, "pitch": -6, "fov": 78},
]
