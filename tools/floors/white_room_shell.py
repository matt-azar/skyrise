"""The passage of light, the black slabs, the suite's own light and its bed."""
from floor_kit import *

LIGHT = "white_room_light"
GOLD, WHITE = "#c4a866 r0.38 m0.35", "#e6e8e0 r0.45"
QUILT, LINEN = "#6f8f78 r0.8", "#eef0ec r0.85"


def quilted(w, h, x, y, z, columns, rows, mat):
    """Padding with buttons, standing upright and facing +Z."""
    parts = [b(w, h, 0.06, x, y, z, mat, r=0.028)]
    dx, dy = w / columns, h / rows
    for i in range(columns):
        for j in range(rows):
            parts.append(sph(dx * 1.02, dy * 1.02, 0.07, x - w / 2 + dx * (i + 0.5), y + dy * j, z + 0.026, mat, sides=10))
    for i in range(columns - 1):
        for j in range(rows - 1):
            parts.append(sph(0.022, 0.022, 0.014, x - w / 2 + dx * (i + 1), y + dy * (j + 1) - 0.011, z + 0.045, GOLD, sides=8))
    return parts


def crest(w, y, z, mat):
    """The curved top of a French headboard."""
    top = [[-w / 2 + w * i / 24, 0.1 + 0.2 * math.sin(math.pi * i / 24) ** 2 + 0.05 * math.cos(math.pi * i / 4)] for i in range(25)]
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
        *quilted(1.86, 0.66, 0, 0.5, -1.05, 7, 3, QUILT),
        s(2.16, 0.62, 0.08, 0, 0, 1.09, WHITE, r=0.02), b(2.16, 0.02, 0.1, 0, 0.6, 1.09, GOLD), *quilted(1.86, 0.34, 0, 0.22, 1.1, 7, 2, QUILT),
        *[lathe([[0.03, 0], [0.045, 0.02], [0.03, 0.05], [0.05, 0.1], [0.05, 0.12], [0, 0.12]], x, 0, z, GOLD, sides=16) for x in (-1.0, 1.0) for z in (-1.09, 1.09)],
        *[lathe([[0.05, 0], [0.05, 0.02], [0.03, 0.05], [0.045, 0.09], [0.03, 0.13], [0, 0.15]], x, 0.62, 1.09, GOLD, sides=16) for x in (-1.03, 1.03)],
        b(0.72, 0.17, 0.44, -0.46, 0.6, -0.76, LINEN, r=0.08, turn=[-18, 0, 0]), b(0.72, 0.17, 0.44, 0.46, 0.6, -0.76, LINEN, r=0.08, turn=[-18, 0, 0]),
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
    Lt("suite_ceiling", 5.6, 9.1, 3.3, e=0.28, r=9, c="#eef4ff", panel=False, rep=(3, 1, 3.9, 0)),
    Lt("bath_floor", 10.3, -0.9, 0.35, e=0.5, r=7, c="#e8f4ff", panel=False, rep=(2, 1, 4.6, 0)),
    Lt("wardrobe_floor", 4.9, 2.25, 0.35, e=0.4, r=5, c="#e8f4ff", panel=False),
]
