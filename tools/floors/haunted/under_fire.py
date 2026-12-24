"""The Merrow House's furnace room, in the cellar: a boiler with a face, and the night watchman's corner."""
import math

from floor_kit import *

CAST, IRON, BRASS, WOOD, BOARDS, STONE = "haunted_under_castiron", "haunted_iron", "haunted_brass", "haunted_wood", "haunted_boards", "haunted_stone"
SCRIPTS = "haunted/under/"
WEST, EAST, NORTH, SOUTH = 12.075, 19.85, 1.375, 14.85
LAG = "#8c8474 r0.95" # Plaster wound around the pipes.


def rivets(points): return [sph(0.045, 0.045, 0.045, x, y, z, CAST, sides=8) for x, y, z in points]


def pipe(path, r=0.1, mat=LAG):
    """A run of pipe with collars at its corners."""
    p = [tube(path, r, mat, sides=12)]
    for x, y, z in path[1:-1]:
        p.append(sph(r * 2.35, r * 2.35, r * 2.35, x, y - r * 1.17, z, mat, sides=12))
    return p


def boiler():
    """Faces +z. The wall is at z = -1.4 behind it."""
    p = [s(2.5, 0.12, 2.5, 0, 0, -0.1, STONE), hit(2.2, 2.6, 2.1, 0, 0, -0.15)]
    p += [b(2.16, 2.36, 0.62, 0, 0.12, 0.1, CAST), lathe([[0, 0], [1.1, 0], [1.1, 2.0], [1.04, 2.2], [0.85, 2.42], [0.55, 2.56], [0.3, 2.6], [0, 2.6]], 0, 0.1, -0.25, CAST, sides=36)]
    p += [tube([[math.sin(a * math.pi / 18) * 1.105, 0, math.cos(a * math.pi / 18) * 1.105] for a in range(37)], 0.03, CAST, x=0, y=y, z=-0.25) for y in (0.5, 1.3, 2.1)]
    p += [b(2.24, 0.1, 0.7, 0, 0.1, 0.1, CAST, r=0.02), b(2.24, 0.09, 0.66, 0, 2.44, 0.1, CAST, r=0.03)]
    # The frame of the mouth, a lip for coal, and the maker's plate on the brow.
    for x in (-0.44, 0.44):
        p.append(b(0.13, 0.76, 0.16, x, 0.54, 0.98, CAST, r=0.025))
    p += [b(1.02, 0.13, 0.18, 0, 1.22, 0.98, CAST, r=0.03), b(1.06, 0.1, 0.26, 0, 0.52, 1.02, CAST, r=0.03), b(0.74, 0.6, 0.02, 0, 0.62, 0.94, "#0a0808 r1")]
    p += [b(1.0, 0.2, 0.03, 0, 2.2, 0.87, BRASS, r=0.01), b(1.06, 0.26, 0.16, 0, 2.17, 0.79, IRON, r=0.01)]
    p += rivets([(x, y, 0.42) for x in (-1.02, 1.02) for y in (0.3, 0.6, 0.9, 1.2, 1.5, 1.8, 2.1, 2.35)] + [(x, 0.68 + i * 0.13, 1.05) for x in (-0.46, 0.46) for i in range(5)] + [((i - 3) * 0.14, 1.26, 1.06) for i in range(7)])
    # Arms of pipe from the crown of its head, out along the ceiling (3.2 m).
    top = 2.62
    p += pipe([[0, top, -0.25], [0, 3.0, -0.25], [0, 3.0, -1.35]], 0.14)
    p += pipe([[-0.35, top - 0.1, -0.1], [-0.35, 2.98, 0.0], [-1.4, 2.98, 0.9], [-3.4, 2.98, 0.9], [-6.75, 2.98, 0.9]], 0.12)
    p += pipe([[0.35, top - 0.1, -0.1], [0.35, 2.98, 0.0], [1.4, 2.98, 0.9], [3.2, 2.98, 0.9], [6.4, 2.98, 0.9]], 0.12)
    p += pipe([[0.0, top, 0.1], [0.0, 2.94, 0.3], [0.2, 2.94, 2.0], [0.2, 2.94, 6.2]], 0.12)
    p += pipe([[-0.55, top - 0.25, -0.35], [-0.9, 2.86, -0.6], [-2.6, 2.86, -1.2], [-6.75, 2.86, -1.2]], 0.09)
    p += pipe([[0.55, top - 0.25, -0.35], [0.9, 2.86, -0.6], [2.6, 2.86, -1.2], [6.4, 2.86, -1.2]], 0.09)
    # The riser with its three wheels, and the draft lever's post.
    p += pipe([[-1.05, 0.35, 0.3], [-1.62, 0.35, 0.55], [-1.62, 2.98, 0.55]], 0.07, CAST) + [hit(0.2, 2.9, 0.2, -1.62, 0, 0.55)]
    p += [b(0.09, 0.09, 0.14, -1.62, 1.61 - i * 0.42, 0.62, BRASS, r=0.01) for i in range(3)] + [b(0.05, 0.05, 0.1, -1.62, 1.47 - i * 0.42, 0.58, IRON) for i in range(3)]
    p += [s(0.1, 1.35, 0.08, 1.42, 0, 0.45, IRON), b(0.66, 0.34, 0.02, 1.42, 0.93, 0.5, IRON, r=0.008), tube([[1.42, 0.9, 0.42], [1.2, 0.6, 0.35], [1.0, 0.45, 0.3]], 0.018, IRON)]
    # A shelf for what did not burn.
    p += [b(1.1, 0.03, 0.22, 2.6, 1.31, -1.25, BOARDS, r=0.006), b(1.1, 0.1, 0.012, 2.6, 1.2, -1.135, "#1a1512 r0.7")]
    p += [b(0.03, 0.2, 0.18, x, 1.11, -1.26, BOARDS) for x in (2.15, 3.05)]
    p += [b(1.0, 0.02, 0.7, 0, 0.1, 1.35, IRON), hit(0.9, 0.12, 0.5, 0, 0, 1.2)]
    return p


def ash_can(): return [lathe([[0, 0], [0.2, 0], [0.23, 0.5], [0.24, 0.51], [0.24, 0.53], [0.215, 0.52], [0.19, 0.42], [0, 0.45]], 0, 0, 0, IRON, sides=20), sph(0.38, 0.12, 0.38, 0, 0.39, 0, "#77726a r1", sides=12), tube([[-0.24, 0.42, 0], [-0.29, 0.36, 0], [-0.24, 0.3, 0]], 0.012, IRON), tube([[0.24, 0.42, 0], [0.29, 0.36, 0], [0.24, 0.3, 0]], 0.012, IRON), hit(0.42, 0.5, 0.42, 0, 0, 0)]


def bench():
    p = [s(1.8, 0.07, 0.62, 0, 0.82, 0.31, BOARDS, r=0.01), b(1.7, 0.16, 0.04, 0, 0.66, 0.58, BOARDS), b(1.6, 0.03, 0.5, 0, 0.2, 0.3, BOARDS), hit(1.7, 0.8, 0.56, 0, 0, 0.3)]
    p += [b(0.09, 0.82, 0.09, x, 0, z, BOARDS) for x in (-0.8, 0.8) for z in (0.07, 0.54)]
    p += [cyl(0.16, 0.24, -0.5, 0.23, 0.3, "#5a4a30 r0.6"), cyl(0.13, 0.18, -0.28, 0.23, 0.32, "#6a2a20 r0.6"), b(0.5, 0.2, 0.32, 0.35, 0.23, 0.3, BOARDS, r=0.01)]
    p += [tube([[math.cos(a / 6 * math.pi) * 0.11, 0.012 + 0.02 * k, math.sin(a / 6 * math.pi) * 0.11] for a in range(13)], 0.01, "#8a4a26 r0.3 m1", x=0.1, y=0.89, z=0.32) for k in range(3)]
    p += [b(0.02, 0.008, 0.26, -0.15 + i * 0.05, 0.892, 0.3, IRON, turn=[0, 6 - i * 4, 0]) for i in range(3)]
    return p


def tool_wall():
    p = [b(1.7, 0.09, 0.025, 0, 1.0, 0.012, BOARDS), b(1.7, 0.09, 0.025, 0, 0.1, 0.012, BOARDS)]
    for i, (x, h) in enumerate(((-0.7, 1.5), (-0.35, 1.35), (0.0, 1.6), (0.35, 1.45))):
        p += [cyl(0.026, h, x, 1.08 - h * 0.62 + 0.0, 0.06, IRON), b(0.06, 0.02, 0.06, x, 1.0, 0.045, BRASS)]
        foot = 1.08 - h * 0.62
        p.append([b(0.2, 0.05, 0.02, x, foot, 0.06, IRON), b(0.05, 0.12, 0.02, x, foot - 0.02, 0.06, IRON), b(0.26, 0.09, 0.015, x, foot, 0.06, IRON), lathe([[0, 0], [0.02, 0.0], [0.03, 0.03], [0, 0.08]], x, foot - 0.02, 0.06, IRON, sides=8)][i])
        p.append(tube([[-0.03, 0.05, 0], [0, 0.08, 0], [0.03, 0.05, 0], [0, 0.0, 0]], 0.008, IRON, x=x, y=foot + h, z=0.06))
    return p


def line_posts():
    """Two iron hooks in the ceiling hold the drying line."""
    return [tube([[0, 0.8, 0], [0, 0.12, 0], [0.03, 0.06, 0], [0, 0.03, 0]], 0.008, IRON, x=x, y=2.35) for x in (-2.7, 2.7)] + [
        lathe([[0, 0], [0.16, 0], [0.19, 0.02], [0.25, 0.24], [0.27, 0.25], [0.27, 0.27], [0.24, 0.265], [0.18, 0.1], [0, 0.1]], 2.2, 0, 0.1, "#8a7a5a r0.9", sides=20), sph(0.36, 0.2, 0.3, 2.2, 0.12, 0.1, "#cfc4ac r0.95", sides=12), hit(0.45, 0.25, 0.45, 2.2, 0, 0.1)]


def trunks():
    """Left by guests of the firm, and never asked for."""
    p = []
    for x, y, w, h, d, turn, mat in ((0, 0, 1.0, 0.48, 0.55, 0, "#3a2c22 r0.7"), (0.05, 0.48, 0.8, 0.34, 0.46, 7, "#2c3a34 r0.7"), (-0.04, 0.82, 0.56, 0.2, 0.38, -9, "#5a3422 r0.6")):
        p += [s(w, h, d, x, y, 0.3, mat, r=0.02, turn=[0, turn, 0])]
        p += [b(0.045, h + 0.012, d + 0.014, x + k * w * 0.3, y - 0.002, 0.3 - k * w * 0.3 * math.sin(math.radians(turn)), BOARDS, turn=[0, turn, 0]) for k in (-1, 1)]
        p.append(b(0.08, 0.07, 0.02, x + math.sin(math.radians(turn)) * d / 2, y + h * 0.62, 0.3 + d / 2 * math.cos(math.radians(turn)), BRASS, turn=[0, turn, 0]))
    return p


def meter():
    """On the wall at z = 0, its middle at the origin."""
    p = [b(0.42, 0.62, 0.02, 0, -0.26, 0.01, BOARDS, r=0.006), b(0.34, 0.4, 0.11, 0, -0.1, 0.07, "#4a2a22 r0.45", r=0.02), b(0.31, 0.12, 0.012, 0, 0.145, 0.122, BRASS, r=0.004), b(0.02, 0.05, 0.012, 0.12, 0.07, 0.126, "#0a0808 r1"), b(0.05, 0.07, 0.01, 0.12, 0.06, 0.122, BRASS)]
    p += pipe([[-0.1, 0.3, 0.07], [-0.1, 1.5, 0.07]], 0.02, BRASS) + pipe([[0.1, 0.3, 0.07], [0.1, 0.6, 0.07], [0.8, 0.6, 0.07]], 0.02, BRASS)
    p += [b(0.22, 0.015, 0.14, -0.02, -0.21, 0.08, BOARDS), b(0.22, 0.03, 0.01, -0.02, -0.21, 0.15, BOARDS), b(0.3, 0.075, 0.008, 0, -0.035, 0.122, "#1a1512 r0.6")]
    return p


def mug(): return [lathe([[0, 0], [0.036, 0], [0.04, 0.01], [0.042, 0.085], [0.038, 0.085], [0.036, 0.012], [0, 0.01]], 0.16, 0, 0.03, "#d8d4c4 r0.3"), tube([[0.2, 0.07, 0.03], [0.225, 0.062, 0.03], [0.225, 0.03, 0.03], [0.2, 0.022, 0.03]], 0.005, "#26406a r0.3"), b(0.3, 0.115, 0.17, -0.12, 0, 0, "#5a6468 r0.45 m0.6", r=0.015), b(0.27, 0.004, 0.14, -0.12, 0.112, 0, "#e8e0cc r0.9")]


def cot():
    p = [s(1.85, 0.08, 0.72, 0, 0.34, 0.38, BOARDS, r=0.01), b(1.75, 0.13, 0.66, 0, 0.42, 0.38, "#6a6250 r0.95", r=0.05), b(1.2, 0.05, 0.7, 0.24, 0.53, 0.38, "#4a2a30 r0.98", r=0.02), b(1.22, 0.3, 0.015, 0.24, 0.26, 0.742, "#4a2a30 r0.98"), b(0.4, 0.11, 0.5, -0.66, 0.54, 0.38, "#cfc6b0 r0.95", r=0.05)]
    p += [s(0.08, 0.9, 0.08, -0.9, 0, z, BOARDS) for z in (0.06, 0.7)] + [s(0.08, 0.6, 0.08, 0.9, 0, z, BOARDS) for z in (0.06, 0.7)] + [b(0.04, 0.12, 0.66, -0.9, 0.7, 0.38, BOARDS), b(0.04, 0.12, 0.66, 0.9, 0.44, 0.38, BOARDS)]
    return prop(p, seats=[{"at": [x, 0.6, 0.6], "size": [0.8, 0.9, 0.75]} for x in (-0.3, 0.45)])


PROPS = {
    "haunted_under_fire_boiler": prop(boiler(), script=SCRIPTS + "boiler", merge=True, models=[model("haunted_under_face", 0, 0, 0.4)]),
    "haunted_under_fire_scrap": prop([hit(1.1, 0.25, 0.5, 0, 0, 0.3), s(0.05, 0.4, 0.8, -0.68, 0, 0.4, BOARDS), s(0.05, 0.4, 0.8, 0.68, 0, 0.4, BOARDS)], script=SCRIPTS + "coal_heap", models=[model("haunted_under_scrap")]),
    "haunted_under_fire_ash_can": prop(ash_can()),
    "haunted_under_fire_bench": prop(bench(), models=[model("bench_vice_01", 0.62, 0.98, 0.42)]),
    "haunted_under_fire_tools": prop(tool_wall()),
    "haunted_under_fire_washing": prop(line_posts(), script=SCRIPTS + "washing", merge=True),
    "haunted_under_fire_trunks": prop(trunks()),
    "haunted_under_fire_meter": prop(meter(), script=SCRIPTS + "gas_meter"),
    "haunted_under_fire_lunch": prop(mug(), script=SCRIPTS + "lunch"),
    "haunted_under_fire_table": prop([hit(1.1, 0.78, 0.66, 0, 0, 0)], models=[model("wooden_table_02")]),
    "haunted_under_fire_chair": prop([hit(0.42, 0.46, 0.42, 0, 0, 0)], models=[model("dining_chair_02")], seats=[{"at": [0, 0.5, 0], "size": [0.5, 1.0, 0.5]}]),
    "haunted_under_fire_cot": cot(),
    "haunted_under_fire_butt": prop([hit(0.6, 0.85, 0.6, 0, 0, 0)], models=[model("wine_barrel_01")]),
    "haunted_under_fire_rug": prop([b(1.9, 0.012, 1.2, 0, 0, 0, "#4a2a26 r0.98", r=0.005), b(1.7, 0.003, 1.0, 0, 0.012, 0, "#7a5a3a r0.98"), b(1.5, 0.003, 0.8, 0, 0.014, 0, "#3a2a2a r0.98")]),
}
BX, BZ = 18.45, 8.1
PLACED = [
    P("under_fire_boiler", "haunted_under_fire_boiler", BX, BZ, -90),
    P("under_fire_scrap", "haunted_under_fire_scrap", EAST, 5.0, -90, size=[1.2, 0.5, 0.75]),
    P("under_fire_shovel", "haunted_under_spade", EAST, 3.95, -90, wide=True),
    P("under_fire_ash_1", "haunted_under_fire_ash_can", 19.45, 11.75), P("under_fire_ash_2", "haunted_under_fire_ash_can", 19.5, 12.35),
    P("under_fire_bench", "haunted_under_fire_bench", 18.6, NORTH, 0),
    P("under_fire_tools", "haunted_under_fire_tools", 13.7, NORTH, 0, y=0.55),
    P("under_fire_butt", "haunted_under_fire_butt", 12.5, 1.85, 20),
    P("under_fire_washing", "haunted_under_fire_washing", 13.0, 8.9, 90),
    P("under_fire_meter", "haunted_under_fire_meter", WEST, 5.85, 90, y=1.45),
    P("under_fire_trunks", "haunted_under_fire_trunks", 14.6, SOUTH, 180),
    P("under_fire_rug", "haunted_under_fire_rug", 17.6, 13.0),
    P("under_fire_table", "haunted_under_fire_table", 18.75, 13.25, 90),
    P("under_fire_chair", "haunted_under_fire_chair", 17.9, 13.2, 20),
    P("under_fire_lunch", "haunted_under_fire_lunch", 18.7, 12.95, -80, y=0.805),
    P("under_fire_log", "document", 18.72, 13.55, -78, y=0.808, text="haunted_under/logbook"),
    P("under_fire_paper", "document", 17.15, SOUTH - 0.25, 168, y=0.607, text="haunted_under/newspaper"),
    P("under_fire_cot", "haunted_under_fire_cot", 17.0, SOUTH, 180),
    P("under_fire_bracket_1", "haunted_house_bracket", 19.85, 13.9, -90, y=1.75, shines=True, energy=0.7),
    P("under_fire_bracket_2", "haunted_house_bracket", WEST, 3.2, 90, y=1.8, shines=True, energy=0.7),
    P("under_fire_bracket_3", "haunted_house_bracket", WEST, 12.4, 90, y=1.8),
    P("under_fire_bracket_4", "haunted_house_bracket", 17.2, NORTH, 0, y=1.8),
    P("under_fire_maker", "haunted_under_mark", BX - 0.89, BZ, -90, y=2.3, text="BRIMLEY & SONS  No. 3", letter=0.068, font="serif_bold", color="1c140c"),
    P("under_fire_words", "haunted_under_mark", EAST, 6.4, -90, y=1.75, text="three shovels,\nand the draft open", letter=0.13, color="8affc0", veiled=True),
    P("under_fire_web", "haunted_under_mark", 12.33, 14.6, 135, y=2.75, picture="cobweb", wide=0.8, high=0.8, color="b8b4aa60"),
]
WARM = "#ffb469"
LIGHTS = [
    Lt("under_fire_light_1", 16.6, BZ, 1.2, e=0.6, r=6.5, c="#ff8a3c", panel=False), Lt("under_fire_light_2", 19.3, 13.8, 2.0, e=0.42, r=5, c=WARM, panel=False),
    Lt("under_fire_light_3", 12.6, 3.2, 2.0, e=0.42, r=5, c=WARM, panel=False), Lt("under_fire_light_4", 12.6, 12.4, 2.0, e=0.36, r=4.5, c=WARM, panel=False),
    Lt("under_fire_light_5", 17.2, 1.9, 2.0, e=0.4, r=5, c=WARM, panel=False),
]
VIEWS = [{"name": "haunted_furnace", "level": 65, "at": [13.6, 1.67, 8.1], "yaw": -90, "pitch": 0, "fov": 82}]
