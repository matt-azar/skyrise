"""The passage of light, the black slabs, the suite's own light and its bed."""
from floor_kit import *
from made_things import fair, made

LIGHT = "white_room_light"
TABLE = "white_room_table" # From tools/assets/white_room_table.py.
GOLD, WHITE = "#c4a866 r0.38 m0.35", "#e6e8e0 r0.45"
QUILT, LINEN = "#6f8f78 r0.8", "#eef0ec r0.85"


def crest(w, y, z, mat):
    """The curved top of a French headboard."""
    top = [[-w / 2 + w * i / 48, 0.1 + 0.2 * math.sin(math.pi * i / 48) ** 2 + 0.05 * math.cos(math.pi * i / 8)] for i in range(49)]
    return prism([[-w / 2, 0]] + top + [[w / 2, 0]], 0.07, 0, y, z, mat)


KINDS = {
    **{f"wr_light_{side}": prop([b(0.03, 3.75, z1 - z0, 0, 0, (z0 + z1) / 2, LIGHT) for z0, z1 in ((1.45, door - 0.6), (door + 0.6, 14.8))]
                                + [b(0.03, 3.75 - top, 1.2, 0, top, door, LIGHT)], merge=False) for side, door, top in (("west", 6.5, 2.14), ("east", 9.0, 2.34))},
    "wr_light_ceiling": prop([b(1.2, 0.03, 13.6, 0, 0, 0, LIGHT)], merge=False),
    "wr_passage": prop([b(3.3, 3.75, 0.03, 0, 0, 0, "#ffffff r0.9 g1")], script="white_room/passage"),
    "wr_slab": prop([s(1.12, 2.52, 0.28, 0, 0, 0, "#020203 r0.12")], script="white_room/slab", merge=False),
    "wr_bed": prop([
        s(2.0, 0.24, 2.1, 0, 0.12, 0, WHITE, r=0.03), hit(2.0, 0.6, 2.1, 0, 0, 0),
        b(1.9, 0.26, 2.0, 0, 0.34, 0.02, LINEN, r=0.07),
        s(2.16, 1.15, 0.08, 0, 0, -1.09, WHITE, r=0.02), crest(2.16, 1.15, -1.09, WHITE), b(2.16, 0.025, 0.1, 0, 1.13, -1.09, GOLD),
        *made("headboard", 0, 0.5, -1.052, kit=TABLE),
        s(2.16, 0.62, 0.08, 0, 0, 1.09, WHITE, r=0.02), b(2.16, 0.02, 0.1, 0, 0.6, 1.09, GOLD), *made("footboard", 0, 0.22, 1.128, kit=TABLE),
        *[lathe(fair([[0.03, 0], [0.045, 0.02], [0.03, 0.05], [0.05, 0.1], [0.05, 0.12]]) + [[0, 0.12]], x, 0, z, GOLD, sides=28) for x in (-1.0, 1.0) for z in (-1.09, 1.09)],
        *[lathe([[0.05, 0], [0.052, 0.006], [0.05, 0.012]] + fair([[0.04, 0.016], [0.026, 0.032], [0.028, 0.046], [0.044, 0.07], [0.046, 0.092], [0.034, 0.118], [0.014, 0.133], [0.01, 0.142], [0.013, 0.15], [0.008, 0.158], [0, 0.16]]), x, 0.62, 1.09, GOLD, sides=36) for x in (-1.03, 1.03)],
*made("pillow", -0.46, 0.64, -0.76, tip=(12, 0), kit=TABLE), *made("pillow", 0.46, 0.64, -0.76, tip=(12, 0), kit=TABLE),
    ], script="white_room/bed", merge=True),
}

PROPS = [
    P("light_west", "wr_light_west", -1.57, 0), P("light_east", "wr_light_east", 1.57, 0),
    P("light_ceiling", "wr_light_ceiling", 0, 8.2, y=3.7),
    P("passage", "wr_passage", 0, 14.8, yaw=180),
    P("bed", "wr_bed", 12.6, 13.55, yaw=180),
    P("slab", "wr_slab", 12.6, 9.7, first=3),
    P("dark_slab", "wr_slab", -14, -14, waits=True),
]
LIGHTS = [
    # From below, through the floor.
    Lt("suite_floor", 4.3, 6.2, 0.35, e=0.42, r=9, c="#e8f4ff", panel=False, rep=(4, 2, 3.45, 5.8)),
    Lt("suite_ceiling", 5.6, 9.1, 2.6, e=0.26, r=9, c="#eef4ff", panel=False, rep=(3, 1, 3.9, 0)),
    Lt("bath_floor", 10.3, -0.9, 0.35, e=0.5, r=7, c="#e8f4ff", panel=False, rep=(2, 1, 4.6, 0)),
    Lt("wardrobe_floor", 4.9, 2.25, 0.35, e=0.4, r=5, c="#e8f4ff", panel=False),
]
