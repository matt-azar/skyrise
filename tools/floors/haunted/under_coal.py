"""The Merrow House's coal cellar: a hatch on a summer sky, a painted mine, a clockwork canary and something buried."""
import math

from floor_kit import *
from made_things import stored

IRON, BRASS, WOOD, BOARDS = "haunted_iron", "haunted_brass", "haunted_wood", "haunted_boards"
SCRIPTS = "haunted/under/"
WEST, EAST, NORTH, SOUTH = 12.075, 19.85, -4.925, 1.225
HATCH = (18.05, -3.55)


def shoring(wide):
    """A frame of props across the room, along x."""
    p = [b(wide, 0.2, 0.2, 0, 2.72, 0, BOARDS, r=0.012)]
    for side in (-1, 1):
        x = side * (wide / 2 - 0.12)
        p += [s(0.18, 2.72, 0.18, x, 0, 0, BOARDS, r=0.012), b(0.1, 0.62, 0.1, x - side * 0.24, 2.26, 0, BOARDS, turn=[0, 0, side * 45])]
        p += [b(0.03, 0.1, 0.22, x + side * -0.1, 2.6, 0, IRON), b(0.22, 0.14, 0.24, x, 0, 0, BOARDS, r=0.01)]
    return p


def hatch():
    """In the ceiling at y = 3. The prop's origin is on the floor under it."""
    h = 0.92
    p = [b(h + 0.24, 0.16, 0.12, 0, 2.84, side * (h / 2 + 0.06), BOARDS) for side in (-1, 1)] + [b(0.12, 0.16, h, side * (h / 2 + 0.06), 2.84, 0, BOARDS) for side in (-1, 1)]
    p += [b(0.05, 0.02, h + 0.24, side * (h / 2 + 0.03), 2.83, 0, IRON) for side in (-1, 1)]
    p += [tube([[-1.05, 2.96, 0.95], [-0.7, 2.9, 0.6], [-0.5, 2.9, 0.46]], 0.006, IRON), cyl(0.08, 0.05, -1.05, 2.92, 0.95, IRON)]
    # A slide of worn iron on legs, from the hatch toward the heap.
    p += [b(0.86, 0.02, 1.3, 0, 1.9, -0.62, "#5a5650 r0.35 m0.8", turn=[-38, 0, 0]), b(0.03, 0.14, 1.3, -0.43, 1.88, -0.6, IRON, turn=[-38, 0, 0]), b(0.03, 0.14, 1.3, 0.43, 1.88, -0.6, IRON, turn=[-38, 0, 0])]
    return p


def cage():
    """A brass cage on a stand. The perch is at y = 1.5."""
    p = [lathe([[0, 0], [0.19, 0], [0.19, 0.03], [0.06, 0.05], [0.025, 0.1], [0.02, 1.36], [0, 1.36]], 0, 0, 0, IRON), cyl(0.36, 0.03, 0, 1.36, 0, BRASS), cyl(0.33, 0.01, 0, 1.39, 0, "#c8b898 r0.95"), hit(0.36, 1.9, 0.36, 0, 0, 0)]
    n = 18
    for i in range(n):
        a = i / n * 2 * math.pi
        x, z = math.cos(a), math.sin(a)
        p.append(tube([[x * 0.172, 0, z * 0.172], [x * 0.172, 0.26, z * 0.172], [x * 0.14, 0.36, z * 0.14], [x * 0.07, 0.43, z * 0.07], [0, 0.45, 0]], 0.0024, BRASS, y=1.38, sides=5))
    for y in (1.47, 1.63):
        p.append(tube([[math.cos(a / 12 * math.pi) * 0.173, 0, math.sin(a / 12 * math.pi) * 0.173] for a in range(25)], 0.0035, BRASS, y=y, sides=6))
    p += [tube([[-0.17, 0, 0], [0.17, 0, 0]], 0.006, BOARDS, y=1.492), tube([[0, 0, 0], [0.02, 0.03, 0], [0, 0.06, 0], [-0.02, 0.03, 0], [0, 0, 0]], 0.004, BRASS, y=1.83), cyl(0.05, 0.03, 0.1, 1.4, 0.08, "#e8e0d0 r0.2")]
    return p


def mine():
    """A timber doorway on the wall at z = 0 with rails running up to it."""
    p = [b(0.2, 2.08, 0.16, x, 0, 0.08, BOARDS, r=0.012, solid=False) for x in (-0.94, 0.94)] + [b(2.3, 0.22, 0.2, 0, 2.05, 0.1, BOARDS, r=0.012)]
    p += [b(1.3, 0.24, 0.03, 0, 2.32, 0.06, "#3a342c r0.8"), b(0.03, 0.12, 0.03, -0.5, 2.26, 0.06, IRON), b(0.03, 0.12, 0.03, 0.5, 2.26, 0.06, IRON)]
    p += [b(0.035, 0.045, 1.95, x, 0.02, 1.0, IRON) for x in (-0.24, 0.24)] + [b(0.8, 0.03, 0.14, 0, 0, 0.24 + i * 0.4, BOARDS, turn=[0, (i % 3 - 1) * 3, 0]) for i in range(5)]
    p += [b(0.6, 0.16, 0.1, 0, 0.02, 2.0, BOARDS)]
    return p


def baskets(): return [*stored("basket", 0.5, 0.31, 0.5, 0, 0, 0, kit="hospital_things"), b(0.38, 0.02, 0.38, 0, 0.19, 0, "#17181a r0.9", shape="cylinder"), *stored("basement_coal_heap", 0.37, 0.14, 0.37, 0, 0.2, 0, kit="basement_coal_heap"), hit(0.45, 0.3, 0.45, 0, 0, 0)]


def sieve():
    p = [b(0.05, 1.3, 0.05, x, 0, 0.1, BOARDS, turn=[-16, 0, 0]) for x in (-0.35, 0.35)] + [b(0.75, 0.05, 0.05, 0, y, 0.1 + (0.65 - y) * -0.28, BOARDS) for y in (0.12, 1.2)]
    p += [tube([[-0.34, 0.16 + i * 0.075, 0.24 - i * 0.0215], [0.34, 0.16 + i * 0.075, 0.24 - i * 0.0215]], 0.003, IRON, sides=5) for i in range(14)]
    return p


PROPS = {
    "haunted_under_coal_heap": prop([hit(2.3, 0.55, 1.2, 0, 0, 0.6), hit(1.2, 1.1, 0.7, 0, 0, 0.35)], script=SCRIPTS + "coal_heap", models=[model("haunted_under_heap")]),
    "haunted_under_coal_scrap": prop([hit(1.0, 0.25, 0.4, 0, 0, 0.25)], script=SCRIPTS + "coal_heap", models=[model("haunted_under_scrap")]),
    "haunted_under_coal_shoring": prop(shoring(EAST - WEST - 0.04), merge=True),
    "haunted_under_coal_hatch": prop(hatch(), script=SCRIPTS + "coal_hatch"),
    "haunted_under_coal_cage": prop(cage(), script=SCRIPTS + "canary", merge=True),
    "haunted_under_coal_mine": prop(mine(), script=SCRIPTS + "mine", merge=True),
    "haunted_under_coal_dig": prop([], script=SCRIPTS + "dig"),
    "haunted_under_coal_scuttle": prop([], script=SCRIPTS + "scuttle_spot"),
    "haunted_under_coal_basket": prop(baskets()),
    "haunted_under_coal_sieve": prop(sieve()),
    "haunted_under_coal_crate": prop([hit(0.82, 0.34, 0.42, 0, 0, 0)], models=[model("wooden_crate_01")], seats=[{"at": [0, 0.36, 0], "size": [0.9, 0.7, 0.5]}]),
}
MINE_Z = -2.6
PLACED = [
    P("under_coal_heap", "haunted_under_coal_heap", HATCH[0], NORTH, 0, size=[2.6, 1.0, 1.7]),
    P("under_coal_scrap", "haunted_under_coal_scrap", EAST, -0.6, -90, size=[1.2, 0.4, 0.75]),
    P("under_coal_shoring_1", "haunted_under_coal_shoring", (WEST + EAST) / 2, -1.35), P("under_coal_shoring_2", "haunted_under_coal_shoring", (WEST + EAST) / 2, -4.75),
    P("under_coal_hatch", "haunted_under_coal_hatch", *HATCH),
    P("under_coal_cage", "haunted_under_coal_cage", 14.75, -4.35, 20),
    P("under_coal_mine", "haunted_under_coal_mine", WEST, MINE_Z, 90),
    P("under_coal_mine_sign", "haunted_under_mark", WEST + 0.08, MINE_Z, 90, y=2.44, text="No. 2 SHAFT", letter=0.075, font="serif_bold", color="c8b890"),
    P("under_coal_dig", "haunted_under_coal_dig", 13.15, 0.25, 10),
    P("under_coal_shovel", "haunted_under_spade", 17.5, SOUTH, 180, wide=True),
    P("under_coal_scuttle_1", "haunted_under_coal_scuttle", 18.1, 0.95), P("under_coal_scuttle_2", "haunted_under_coal_scuttle", 18.55, 0.9),
    P("under_coal_basket", "haunted_under_coal_basket", 16.3, -4.5), P("under_coal_sieve", "haunted_under_coal_sieve", 13.3, NORTH + 0.02, 0),
    P("under_coal_crate", "haunted_under_coal_crate", 14.6, 0.95, 180),
    P("under_coal_bill", "document", EAST - 0.003, -2.0, -90, y=1.5, text="haunted_under/coal_bill", standing=True),
    P("under_coal_candle", "haunted_house_candle", 14.85, 1.0, y=0.345, shines=False),
    P("under_coal_bracket", "haunted_house_bracket", 14.9, SOUTH, 180, y=1.8, shines=True, energy=0.6),
    P("under_coal_web", "haunted_under_mark", 19.6, SOUTH - 0.2, -135, y=2.6, picture="cobweb", wide=0.7, high=0.7, color="b8b4aa60"),
    P("under_coal_words", "haunted_under_mark", WEST, -0.35, 90, y=1.5, text="the offer is\nburied here", letter=0.13, color="8affc0", veiled=True),
]
for i, (z, y, tilt) in enumerate(((0.0, 0.62, -20), (0.35, 0.8, 12), (0.75, 1.02, 25), (0.5, 0.5, -8))): # Small hands, at the height of a small person.
    PLACED.append(P(f"under_coal_hand_{i}", "haunted_under_mark", WEST, z, 90, y=y, picture="hand", wide=0.13, high=0.13, tilt=tilt, color="8affc0", veiled=True))
WARM = "#ffb469"
LIGHTS = [
    Lt("under_coal_light_1", 14.9, 0.7, 2.0, e=0.45, r=5.5, c=WARM, panel=False), Lt("under_coal_light_2", 16.0, 0.4, 2.0, e=0.34, r=5, c=WARM, panel=False),
    Lt("under_coal_light_3", HATCH[0], -2.6, 2.4, e=0.3, r=4.5, c="#a8bcd8", panel=False), Lt("under_coal_light_4", 13.4, MINE_Z, 1.9, e=0.32, r=4, c="#e8a060", panel=False),
]
VIEWS = [{"name": "haunted_coal", "level": 65, "at": [16.0, 1.67, 0.9], "yaw": 0, "pitch": -2, "fov": 85}]
