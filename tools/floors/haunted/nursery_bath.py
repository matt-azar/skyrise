"""The children's bathroom, between the nursery and the corridor."""
import math

from floor_kit import *

from haunted.nursery import BRASS, WARM, WOOD, hide, legs

TILES = 0.012
W, E, N, S = -19.85 + TILES, -12.075 - TILES, -4.925 + TILES, 4.925 - TILES # Faces of the walls, tiled.
CEILING = 3.1
CHINA = "#e0dcd0 r0.12"
TUB = (-18.6, 0.0)


def ring():
    """The rail for a bath curtain, over the foot of the tub (+Z), hung from the ceiling."""
    out = [tube([[0.0, 2.2, 1.16], [0.36, 2.2, 1.12], [0.47, 2.2, 0.95], [0.48, 2.2, 0.0], [0.47, 2.2, -0.95], [0.36, 2.2, -1.12], [-0.36, 2.2, -1.12], [-0.47, 2.2, -0.95], [-0.48, 2.2, 0], [-0.47, 2.2, 0.95], [-0.36, 2.2, 1.12], [0, 2.2, 1.16]], 0.011, BRASS)]
    for x, z in ((0.47, 0.9), (0.47, -0.9), (-0.47, 0.9), (-0.47, -0.9)):
        out += [tube([[x, 2.2, z], [x, CEILING, z]], 0.006, BRASS), cyl(0.06, 0.02, x, CEILING - 0.02, z, BRASS)]
    for i in range(11):
        out.append(tube([[0.48, 2.215, -0.08 + i * 0.1], [0.494, 2.2, -0.08 + i * 0.1], [0.48, 2.17, -0.08 + i * 0.1], [0.466, 2.2, -0.08 + i * 0.1], [0.48, 2.215, -0.08 + i * 0.1]], 0.0025, "haunted_bone", sides=5))
    return out


def tiled(long, holes, deep=0.05):
    """A whole wall, tiled to the height of a child and painted above. It is centered on 0 and faces +Z.
    A hole is [from, to, bottom, top], along the wall and up from the floor."""
    out = []
    edges = sorted({-long / 2, long / 2, *[q for hole in holes for q in hole[:2]]})
    for a, c in zip(edges, edges[1:]):
        gaps = [q[2:] for q in holes if q[0] <= a and q[1] >= c]
        for low, high, mat, out_by in ((0, 0.14, "aq_tile_green", 0.008), (0.14, 1.36, "hotel_kitchen_tile", 0), (1.36, 1.42, "aq_tile_green", 0.01), (1.42, CEILING, "#7d8a80 r0.85", -0.004)):
            spans = [(low, high)]
            for bottom, top in gaps:
                spans = [q for x, y in spans for q in ((x, min(y, bottom)), (max(x, top), y)) if q[1] - q[0] > 0.01]
            for x, y in spans:
                out.append(b(c - a, y - x, TILES + out_by, (a + c) / 2, x, (TILES + out_by) / 2, mat))
    for left, right, low, high in holes: # Wood round the doors and windows, and inside them.
        for x in (left - 0.045, right + 0.045):
            out.append(b(0.09, high - low + (0.09 if low else 0.0), 0.034, x, low, 0.017, WOOD, r=0.006))
        out.append(b(right - left + 0.24, 0.11, 0.04, (left + right) / 2, high, 0.02, WOOD, r=0.008))
        if low:
            out += [b(right - left + 0.24, 0.045, 0.07, (left + right) / 2, low - 0.045, 0.035, WOOD, r=0.01), b(0.012, high - low, deep, left + 0.004, low, -deep / 2, WOOD), b(0.012, high - low, deep, right - 0.004, low, -deep / 2, WOOD), b(right - left, 0.012, deep, (left + right) / 2, high - 0.01, -deep / 2, WOOD)]
    return out


def airer():
    """A drying rack hung from the ceiling, with a small person's washing on it. The origin is on the floor below."""
    out = [tube([[side * 0.8, 2.3, z], [side * 0.8, 2.62, 0], [side * 0.8, CEILING, 0]], 0.004, "#b8a888 r1", sides=5) for side in (-1, 1) for z in (-0.27, 0.27)]
    out += [b(0.03, 0.09, 0.62, side * 0.8, 2.25, 0, "haunted_iron", r=0.01) for side in (-1, 1)]
    out += [cyl(0.026, 1.8, 0, 2.3 - 0.9, (i - 1.5) * 0.18, WOOD, turn=[0, 0, 90]) for i in range(4)]
    linen, black = "#d0c8b6 r1", "#17151a r1"
    for x, z, w, long, mat in ((-0.55, -0.27, 0.3, 0.5, linen), (0.45, -0.27, 0.34, 0.62, linen), (-0.1, 0.09, 0.32, 0.56, black), (0.55, 0.27, 0.12, 0.42, black), (0.36, 0.27, 0.12, 0.42, black), (-0.5, 0.27, 0.42, 0.26, linen)):
        out += [b(w, long, 0.012, x, 2.32 - long, z + 0.016, mat, r=0.005), b(w * 0.94, long * 0.86, 0.012, x, 2.32 - long * 0.86, z - 0.016, mat, r=0.005), b(w, 0.014, 0.044, x, 2.31, z, mat, r=0.006)]
        if w > 0.29 and long > 0.4: # Pinafores have a waist and a frill.
            out += [b(w + 0.1, long * 0.55, 0.016, x, 2.32 - long, z + 0.016, mat, r=0.006), b(w + 0.13, 0.05, 0.022, x, 2.31 - long, z + 0.016, mat, r=0.008)]
    return out


def hamper():
    """A wicker hamper, 0.55 m high, open on top for its lid."""
    cane = ["#8a6c44 r1", "#7a5e3a r1"]
    out = [hit(0.56, 0.52, 0.04, 0, 0, -0.18), hit(0.56, 0.52, 0.04, 0, 0, 0.18), hit(0.04, 0.52, 0.4, -0.26, 0, 0), hit(0.04, 0.52, 0.4, 0.26, 0, 0), b(0.54, 0.03, 0.38, 0, 0, 0, cane[1])]
    for row in range(13):
        y = 0.02 + row * 0.038
        swell = 0.012 * math.sin(row / 12 * math.pi)
        for side in (-1, 1):
            out += [b(0.55 + 2 * swell, 0.034, 0.02, 0, y, side * (0.185 + swell), cane[row % 2], r=0.009), b(0.02, 0.034, 0.37 + 2 * swell, side * (0.268 + swell), y, 0, cane[row % 2], r=0.009)]
    for side in (-1, 1):
        for i in range(8):
            out.append(tube([[-0.245 + i * 0.07, 0.01, side * 0.2], [-0.245 + i * 0.07, 0.25, side * 0.211], [-0.245 + i * 0.07, 0.51, side * 0.2]], 0.006, cane[1], sides=5))
    out += [b(0.5, 0.12, 0.33, 0, 0.03, 0, "#cfc8b6 r1", r=0.05), b(0.3, 0.09, 0.24, -0.08, 0.13, 0.02, "#b8b8b4 r1", r=0.04, turn=[0, 20, 5]), b(0.22, 0.05, 0.2, 0.12, 0.14, -0.04, "#8a9aa8 r1", r=0.024, turn=[0, -30, 0])]
    return out


def washstand():
    """A marble-topped washstand with a jug and basin, a sponge, and a shelf of bottles below."""
    marble = "#c8c4bc r0.2"
    out = [*legs(0.84, 0.36, 0.74, 0.06), s(0.98, 0.03, 0.5, 0, 0.74, 0, marble, r=0.01), b(0.92, 0.1, 0.44, 0, 0.64, 0, WOOD, r=0.006), b(0.98, 0.26, 0.025, 0, 0.77, -0.235, marble, r=0.01), b(0.86, 0.02, 0.38, 0, 0.16, 0, WOOD, r=0.006), hit(0.95, 0.74, 0.46, 0, 0, 0),
           lathe([[0, 0], [0.07, 0], [0.075, 0.015], [0.17, 0.08], [0.205, 0.105], [0.198, 0.108], [0.15, 0.075], [0.06, 0.025], [0, 0.022]], -0.12, 0.77, 0.02, CHINA, sides=36),
           lathe([[0, 0.02], [0.055, 0.02], [0.085, 0.08], [0.088, 0.13], [0.05, 0.21], [0.045, 0.25], [0.062, 0.29], [0.055, 0.29], [0.038, 0.25], [0.04, 0.2], [0, 0.16]], -0.12, 0.78, 0.02, CHINA, sides=28),
           tube([[-0.06, 1.05, 0.02], [0.0, 1.05, 0.02], [0.015, 0.98, 0.02], [-0.035, 0.9, 0.02]], 0.009, CHINA), b(0.12, 0.05, 0.08, 0.32, 0.77, 0.06, "#c89a50 r1", r=0.022),
           lathe([[0, 0], [0.05, 0], [0.06, 0.02], [0.055, 0.022], [0, 0.012]], 0.3, 0.77, -0.12, CHINA), b(0.07, 0.022, 0.045, 0.3, 0.782, -0.12, "#a8b890 r0.5", r=0.01)]
    for i, color in enumerate(("#2c4a34 r0.1 a0.8", "#3a2a18 r0.1 a0.85", "#24405a r0.1 a0.8", "#5a2430 r0.1 a0.85", "#2c4a34 r0.1 a0.8")):
        x = -0.3 + i * 0.14
        out += [lathe([[0, 0], [0.035, 0], [0.036, 0.1], [0.014, 0.13], [0.014, 0.16], [0, 0.16]], x, 0.18, 0.02, color, sides=16), cyl(0.024, 0.02, x, 0.337, 0.02, "#a88a5c r1"), b(0.046, 0.05, 0.002, x, 0.21, 0.055, "#e0d4b4 r1")]
    return out


def towel_rail():
    """A turned towel horse with three towels: his, hers and hers."""
    out = [hit(0.8, 0.9, 0.3, 0, 0, 0)]
    for x in (-0.4, 0.4):
        out += [tube([[x, 0.02, -0.15], [x, 0.06, 0], [x, 0.02, 0.15]], 0.016, WOOD), tube([[x, 0.05, 0], [x, 0.9, 0]], 0.014, WOOD), tube([[x, 0.62, -0.12], [x, 0.66, 0], [x, 0.62, 0.12]], 0.011, WOOD), sph(0.045, 0.05, 0.045, x, 0.89, 0, WOOD)]
    for y, z in ((0.87, 0), (0.63, -0.11), (0.63, 0.11)):
        out.append(tube([[-0.4, y, z], [0.4, y, z]], 0.009, WOOD))
    for x, w, z, long, c in ((-0.17, 0.34, 0.11, 0.42, "#d8d2c4 r1"), (0.2, 0.26, 0.11, 0.3, "#d8d2c4 r1"), (0.02, 0.5, -0.11, 0.46, "#c4bcae r1")):
        out += [b(w, long, 0.014, x, 0.645 - long, z + 0.014, c, r=0.006), b(w, long * 0.8, 0.014, x, 0.645 - long * 0.8, z - 0.014, c, r=0.006), b(w, 0.014, 0.042, x, 0.636, z, c, r=0.006), b(w + 0.002, 0.02, 0.016, x, 0.69 - long, z + 0.014, "#3a4a68 r1")]
    return out


def blind():
    """A roller blind half down, with a fringe and an acorn on its cord. The origin is on the wall at its top."""
    out = [cyl(0.045, 1.22, 0, -0.61, 0.04, WOOD, turn=[0, 0, 90]), b(1.14, 0.62, 0.004, 0, -0.64, 0.055, "#a89c80 r1"), cyl(0.022, 1.16, 0, -0.65 - 0.58, 0.055, WOOD, turn=[0, 0, 90])]
    out[0]["at"][1] = 0; out[2]["at"][1] = -0.65
    out += [b(0.008, 0.05, 0.003, -0.55 + i * 0.022, -0.7, 0.055, "#8a7c5c r1") for i in range(51)]
    out += [tube([[0, -0.7, 0.056], [0, -0.86, 0.056]], 0.002, "#8a7c5c r1", sides=4), sph(0.022, 0.034, 0.022, 0, -0.89, 0.056, WOOD, sides=10)]
    return out


PROPS = {
    "haunted_nursery_bath_floor": prop([b(7.74, 0.006, 9.84, 0, 0, 0, "greenhouse_tile")]),
    "haunted_nursery_bath_wall_west": prop(tiled(9.85, [(-0.575, 0.575, 1.2, 2.7)], 0.12)),
    "haunted_nursery_bath_wall_east": prop(tiled(9.85, [(2.625, 3.775, 1.1, 2.6)])),
    "haunted_nursery_bath_wall_north": prop(tiled(7.75, [(1.485, 2.435, 0, 2.15)])),
    "haunted_nursery_bath_wall_south": prop(tiled(7.75, [(-3.035, -2.085, 0, 2.15)])),
    "haunted_nursery_bath_airer": prop(airer()),
    "haunted_nursery_bath_tub": prop(script="haunted/nursery/bath_tub", seats=[{"at": [0, 0.3, 0.42], "size": [0.6, 0.5, 0.9]}]),
    "haunted_nursery_bath_ring": prop(ring()),
    "haunted_nursery_bath_basin": prop(script="haunted/nursery/basin"),
    "haunted_nursery_bath_mirror": prop(script="haunted/nursery/bath_mirror"),
    "haunted_nursery_bath_medicine": prop(script="haunted/nursery/medicine"),
    "haunted_nursery_bath_toilet": prop(script="haunted/nursery/bath_toilet"),
    "haunted_nursery_bath_scale": prop(script="haunted/nursery/weighing"),
    "haunted_nursery_bath_duck": prop(script="haunted/nursery/duck"),
    "haunted_nursery_bath_hamper": prop(hamper()),
    "haunted_nursery_bath_washstand": prop(washstand()),
    "haunted_nursery_bath_towels": prop(towel_rail()),
    "haunted_nursery_bath_blind": prop(blind()),
    "haunted_nursery_bath_stool": prop(models=[model("wooden_stool_01")], boxes=[hit(0.4, 0.44, 0.4, 0, 0, 0)], seats=[{"at": [0, 0.45, 0], "size": [0.4, 0.6, 0.4]}]),
    "haunted_nursery_bath_mat": prop([b(1.0, 0.012, 0.62, 0, 0, 0, "#5a6a78 r1", r=0.005), b(0.86, 0.004, 0.48, 0, 0.011, 0, "#c8c0ac r1"), b(0.8, 0.004, 0.42, 0, 0.013, 0, "#5a6a78 r1"), *[b(0.012, 0.005, 0.06, -0.48 + i * 0.04, 0, side * 0.335, "#c8c0ac r1") for i in range(25) for side in (-1, 1)]]),
}
PLACED = on(2,
    P("nursery_bath_floor", "haunted_nursery_bath_floor", -15.965, 0),
    P("nursery_bath_wall_west", "haunted_nursery_bath_wall_west", W - TILES, 0, 90),
    P("nursery_bath_wall_east", "haunted_nursery_bath_wall_east", E + TILES, 0, -90),
    P("nursery_bath_wall_north", "haunted_nursery_bath_wall_north", -15.96, N - TILES),
    P("nursery_bath_wall_south", "haunted_nursery_bath_wall_south", -15.96, S + TILES, 180),
    P("nursery_bath_airer", "haunted_nursery_bath_airer", -15.2, 1.7, 90),
    P("nursery_bath_tub", "haunted_nursery_bath_tub", *TUB, walk=[[-13.4, 4.7], [-13.9, 2.6], [-15.6, 1.4], [TUB[0] + 0.62, 0.6]]),
    P("nursery_bath_ring", "haunted_nursery_bath_ring", *TUB),
    hide("nursery_bath_curtain", *TUB, 90, "tub", "bathroom", "curtain", "Draw the curtain", [1.06, 1.9, 0.02], [-0.42, 1.24, 0.48], "#b8b4a4 r0.8", [-0.3, 0.12, 0.05], [0.1, 0.0, 0.62], "A tide line, at about the height of a small girl."),
    P("nursery_bath_card", "document", W, 1.55, 90, y=1.45, text="haunted_nursery/tub_card", standing=True, fixed=True),
    P("nursery_bath_basin", "haunted_nursery_bath_basin", E - 0.24, -1.5, -90),
    P("nursery_bath_mirror", "haunted_nursery_bath_mirror", E, -1.5, -90, y=1.62),
    P("nursery_bath_medicine", "haunted_nursery_bath_medicine", E, -2.95, -90, y=1.5),
    P("nursery_bath_toilet", "haunted_nursery_bath_toilet", -18.6, N + 0.17),
    P("nursery_bath_scale", "haunted_nursery_bath_scale", -16.4, N + 0.2),
    P("nursery_bath_hamper", "haunted_nursery_bath_hamper", E - 0.24, 0.35, -90),
    hide("nursery_bath_in_hamper", E - 0.24, 0.35, -90, "hamper", "bathroom", "lid", "Look in the hamper", [0.56, 0.04, 0.4], [0, 0.545, 0], "#8a6c44 r1", [0, 0, 0.55], [0.16, 0.0, 0.24], "Pinafores, all wet, all folded."),
    P("nursery_bath_washstand", "haunted_nursery_bath_washstand", -16.4, S - 0.27, 180),
    P("nursery_bath_towels", "haunted_nursery_bath_towels", -18.7, 3.9, 150),
    P("nursery_bath_stool", "haunted_nursery_bath_stool", -17.45, -1.35, 20),
    P("nursery_bath_mat", "haunted_nursery_bath_mat", -17.55, 0.25, 90),
    P("nursery_bath_blind", "haunted_nursery_bath_blind", W, 0.0, 90, y=2.72),
    P("nursery_bath_duck", "haunted_nursery_bath_duck", TUB[0] + 0.02, 0.62, y=0.44, places=[[TUB[0] + 0.02, 0.62, 0.62, 200], [-16.4, 0.12, -4.5, 0], [-12.32, 0.86, -1.72, -100], [-17.45, 0.45, -1.35, 60], [-16.1, 0.8, S - 0.2, 170], [-13.4, 0.01, 4.45, 180]]),
    P("nursery_bath_bracket_1", "haunted_house_bracket", E, -2.25, -90, y=1.85, lit=True, shines=True, energy=0.6),
    P("nursery_bath_bracket_2", "haunted_house_bracket", -17.5, S, 180, y=1.8, lit=True, shines=True, energy=0.5),
    P("nursery_bath_bracket_3", "haunted_house_bracket", -17.5, N, y=1.8, lit=True),
    P("nursery_bath_web", "haunted_nursery_web", W + 0.01, S - 0.01, 90, y=CEILING - 0.02),
    P("nursery_bath_veiled_words", "haunted_nursery_veiled", W, 2.9, 90, y=1.5, text="not out\nnot out\nnot out", height=0.08),
    P("nursery_bath_veiled_hands", "haunted_nursery_veiled", -15.0, N, y=0.85, hands=7),
)
LIGHTS = on(2,
    Lt("nursery_bath_glow_1", E - 0.35, -2.25, 2.05, e=0.5, r=6, c=WARM, panel=False),
    Lt("nursery_bath_glow_2", -17.5, S - 0.35, 2.0, e=0.5, r=6, c=WARM, panel=False),
    Lt("nursery_bath_glow_3", -17.5, N + 0.35, 2.0, e=0.45, r=6, c=WARM, panel=False),
)
VIEWS = [{"name": "haunted_nursery_bath", "level": 67, "at": [-12.7, 1.67, 4.2], "yaw": 52, "pitch": -8, "fov": 80}]
