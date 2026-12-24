"""The jazz club's stage and the band that isn't on it.

The instruments are made by tools/jazz_club/band_models.py and put in their places by
game/props/jazz_club/band/lull_band_chair.gd. The audience is to the west, so most things
here are turned -90: a prop's +Z is the hall, and its +X is south.
"""
import math

from jazz_kit import *

B = "jazz_club/band/"
STAGE_Y, WEST = 0.6, -90


def chair(seat=OXHIDE, z=0.0):
    """A bentwood chair facing +Z."""
    legs = [tube([[x * 0.15, 0, f * 0.15 + z], [x * 0.155, 0.44, f * 0.13 + z]], 0.012, WOOD_LOOSE) for x in (-1, 1) for f in (1,)]
    back = [tube([[-0.17, 0, -0.19 + z], [-0.165, 0.45, -0.15 + z], [-0.17, 0.72, -0.2 + z], [-0.135, 0.85, -0.225 + z], [0, 0.89, -0.235 + z], [0.135, 0.85, -0.225 + z], [0.17, 0.72, -0.2 + z], [0.165, 0.45, -0.15 + z], [0.17, 0, -0.19 + z]], 0.0125, WOOD_LOOSE),
            tube([[-0.1, 0.45, -0.155 + z], [-0.1, 0.66, -0.19 + z], [0, 0.78, -0.213 + z], [0.1, 0.66, -0.19 + z], [0.1, 0.45, -0.155 + z]], 0.009, WOOD_LOOSE)]
    ring = [tube([[0.15 * math.cos(a), 0, 0.15 * math.sin(a) + z] for a in (i * math.pi / 10 for i in range(21))], 0.007, WOOD_LOOSE, y=0.22)]
    seat_ = [lathe([[0, 0], [0.19, 0], [0.2, 0.01], [0.2, 0.026], [0.19, 0.034], [0, 0.034]], 0, 0.425, z, WOOD_LOOSE, sides=28), lathe([[0, 0], [0.165, 0], [0.17, 0.01], [0.15, 0.02], [0, 0.026]], 0, 0.455, z, seat, sides=28)]
    return legs + back + ring + seat_ + [s(0.36, 0.86, 0.4, 0, 0, -0.03 + z, "none")]


def front():
    """A bandstand: its back holds the part and a lamp. The script puts the crest on it."""
    return [s(0.62, 0.8, 0.02, 0, 0.03, 0.622, LACQUER), b(0.64, 0.03, 0.06, 0, 0, 0.61, COPPER_PAINT, r=0.006), b(0.64, 0.018, 0.05, 0, 0.82, 0.615, COPPER_PAINT, r=0.006)] + [
        b(0.02, 0.8, 0.13, x * 0.3, 0.03, 0.55, LACQUER) for x in (-1, 1)] + [b(0.6, 0.012, 0.012, 0, y, 0.635, COPPER_PAINT) for y in (0.7, 0.73, 0.76)] + [
        b(0.6, 0.29, 0.012, 0, 0.837, 0.513, WOOD_LOOSE, r=0.004, turn=[28, 0, 0]), b(0.6, 0.012, 0.035, 0, 0.848, 0.428, WOOD_LOOSE, r=0.003, turn=[28, 0, 0]),
        tube([[-0.22, 0.83, 0.61], [-0.22, 1.12, 0.63], [-0.2, 1.17, 0.61], [-0.16, 1.185, 0.55]], 0.006, BRASS_PAINT), lathe([[0.062, 0], [0.05, 0.03], [0.022, 0.05], [0.02, 0.05], [0.046, 0.028], [0.058, 0]], -0.16, 1.145, 0.55, SHADE, sides=20), lathe([[0, 0], [0.012, 0.002], [0.008, 0.012], [0, 0.014]], -0.16, 1.19, 0.55, BRASS_PAINT, sides=12)]


def stand(x, y, z, lean, yaw, wide=0.46, high=0.34):
    """A wire music stand. Its desk is behind a sheet at (x, y, z) that leans back `lean` and faces `yaw`."""
    a = math.radians(yaw)
    out = [math.sin(a), math.cos(a)] # The way the sheet faces.
    px, pz = x - out[0] * 0.05, z - out[1] * 0.05
    boxes = [tube([[0, 0, 0], [0, y - 0.02, 0]], 0.009, IRON, px, 0, pz), lathe([[0.012, 0], [0.016, 0.004], [0.016, 0.05], [0.012, 0.054]], px, 0.55, pz, BRASS_PAINT, sides=12)]
    for k in range(3):
        t = a + math.pi / 3 + k * 2 * math.pi / 3
        boxes.append(tube([[0, 0.26, 0], [0.13 * math.sin(t), 0.12, 0.13 * math.cos(t)], [0.24 * math.sin(t), 0.008, 0.24 * math.cos(t)]], 0.007, IRON, px, 0, pz))
    c, si = math.cos(math.radians(lean)), math.sin(math.radians(lean))
    turn = [-lean, yaw, 0]
    cx, cz, cy = x - out[0] * 0.012 * c, z - out[1] * 0.012 * c, y - 0.012 * si
    boxes += [b(wide, high, 0.008, cx, cy - high / 2, cz, IRON, r=0.003, turn=turn), b(wide, 0.008, 0.04, x - out[0] * 0.0 + out[0] * si * high / 2, y - c * high / 2 - 0.006, z + out[1] * si * high / 2, IRON, turn=turn)]
    return boxes


def books_of_cloth(x, y, z):
    return [b(0.1, 0.012, 0.07, x, y, z, "#5a2f2a r0.8", r=0.003), b(0.094, 0.01, 0.066, x, y + 0.012, z, "#e6dcc2 r0.9")]


def glass(x, y, z, level=0.05):
    return [lathe([[0, 0], [0.027, 0], [0.032, 0.1], [0.0305, 0.1], [0.026, 0.008], [0, 0.008]], x, y, z, "#dfe8ec r0.05 a0.32", sides=20), lathe([[0, 0], [0.0262, 0], [0.0285, level], [0, level]], x, y + 0.008, z, "#a9641f r0.05 a0.6", sides=20)] + [
        b(0.02, 0.02, 0.02, x + dx, y + level - 0.008, z + dz, "#eef4f6 r0.05 a0.45", r=0.004, turn=[12, 30 * k, 20]) for k, (dx, dz) in enumerate(((-0.008, 0.006), (0.011, -0.005)))]


def stool(*more):
    """A tall round-topped stool that serves as a table."""
    return [lathe([[0, 0], [0.17, 0], [0.18, 0.008], [0.18, 0.022], [0.17, 0.03], [0, 0.03]], 0, 0.6, 0, WOOD_LOOSE, sides=28), s(0.3, 0.62, 0.3, 0, 0, 0, "none")] + [
        tube([[0.16 * math.sin(a), 0, 0.16 * math.cos(a)], [0.1 * math.sin(a), 0.6, 0.1 * math.cos(a)]], 0.012, WOOD_LOOSE) for a in (math.pi / 4 + k * math.pi / 2 for k in range(4))] + [
        tube([[0.137 * math.cos(a), 0, 0.137 * math.sin(a)] for a in (i * math.pi / 10 for i in range(21))], 0.007, BRASS_PAINT, y=0.23)] + list(more)


def amplifier():
    tweed = "#a98a54 r0.9"
    return [s(0.46, 0.42, 0.22, 0, 0.02, 0, tweed, r=0.02), b(0.38, 0.3, 0.01, 0, 0.055, 0.108, "#4a2f22 r0.95", r=0.004), b(0.4, 0.05, 0.012, 0, 0.365, 0.108, "#6a4a2c r0.8", r=0.004)] + [
        b(0.36, 0.004, 0.012, 0, 0.075 + i * 0.03, 0.11, "#5f4232 r0.9") for i in range(9)] + [b(0.02, 0.29, 0.016, x, 0.06, 0.112, COPPER_PAINT, r=0.004) for x in (-0.06, 0.06)] + [
        b(0.36, 0.006, 0.09, 0, 0.424, 0.06, NICKEL, r=0.002)] + [lathe([[0, 0], [0.012, 0], [0.012, 0.004], [0.009, 0.014], [0, 0.015]], x, 0.43, 0.07, IVORY, sides=16) for x in (-0.08, -0.03, 0.02, 0.07)] + [
        tube([[-0.07, 0.435, -0.05], [-0.06, 0.47, -0.05], [0.06, 0.47, -0.05], [0.07, 0.435, -0.05]], 0.009, OXHIDE)] + [b(0.05, 0.05, 0.05, x * 0.212, y, z * 0.092, "#3a2a1e r0.7", r=0.012) for x in (-1, 1) for y in (0.012, 0.4) for z in (-1, 1)] + [
        tube([[0.02, 0.44, 0.07], [0.0, 0.5, 0.12], [-0.06, 0.3, 0.2], [-0.1, 0.02, 0.24], [-0.24, 0.008, 0.3], [-0.42, 0.008, 0.18], [-0.52, 0.01, 0.3]], 0.0035, "#1c1a1a r0.8")]


def batten():
    """A pipe of stage lamps, hung from the ceiling. The origin is on the pipe."""
    long = 6.2
    boxes = [b(long, 0.035, 0.035, 0, -0.018, 0, IRON, r=0.015)] + [tube([[x, 0, 0], [x, 0.85, 0]], 0.008, IRON) for x in (-2.4, 0, 2.4)]
    for i in range(5):
        x = (i - 2) * 1.35
        warm = "#ffd2ac g2.2" if i % 2 == 0 else "#ff9a78 g1.8"
        boxes += [tube([[x - 0.085, -0.02, 0], [x - 0.085, -0.12, 0.02], [x + 0.085, -0.12, 0.02], [x + 0.085, -0.02, 0]], 0.005, IRON),
                  lathe([[0.0, 0.2], [0.05, 0.19], [0.066, 0.15], [0.07, 0.02], [0.092, 0.0], [0.088, 0.0], [0.064, 0.024], [0.06, 0.14], [0, 0.17]][::-1], x, -0.27, -0.045, BLACK, sides=20, turn=[-32, 0, 0]),
                  lathe([[0, 0], [0.064, 0], [0.064, 0.004], [0, 0.004]], x, -0.232, -0.063, warm, sides=20, turn=[-32, 0, 0])]
    return boxes


def easel():
    """The leader's stand, whose card and sign come from its script. It faces +Z."""
    return [tube([[x * 0.2, 0, 0.1], [x * 0.17, 1.4, -0.06]], 0.013, WOOD_LOOSE) for x in (-1, 1)] + [tube([[0, 0, -0.3], [0, 1.36, -0.075]], 0.012, WOOD_LOOSE), b(0.4, 0.03, 0.02, 0, 1.28, -0.05, WOOD_LOOSE, r=0.004), b(0.46, 0.022, 0.05, 0, 0.715, 0.065, WOOD_LOOSE, r=0.004), b(0.37, 0.025, 0.018, 0, 0.28, 0.066, WOOD_LOOSE, r=0.004),
        s(0.44, 1.3, 0.12, 0, 0, -0.1, "none"), lathe([[0, 0], [0.02, 0], [0.02, 0.012], [0.008, 0.02], [0, 0.022]], 0, 1.36, -0.075, COPPER_PAINT, sides=14)]


PROPS = {
    "jazz_band_music": prop([], script=B + "lull_band"),
    "jazz_band_piano": prop([], script=B + "lull_band_piano"),
    "jazz_band_horn": prop(chair() + front(), script=B + "lull_band_chair"),
    "jazz_band_guitar": prop(chair() + stand(0.13, 0.98, 0.72, 20, 180) + [s(0.35, 0.9, 0.3, -0.5, 0, 0, "none"), s(0.3, 1.1, 0.1, 0.13, 0, 0.78, "none")], script=B + "lull_band_chair"),
    "jazz_band_bass": prop(stand(-0.46, 1.25, 0.4, 18, 186) + [s(0.66, 1.9, 0.34, 0, 0, -0.02, "none"), s(0.24, 1.2, 0.1, -0.46, 0, 0.46, "none")], script=B + "lull_band_chair"),
    "jazz_band_drums": prop(stand(0.72, 1.02, -0.02, 14, 218, 0.52, 0.4) + [s(1.2, 1.0, 0.62, 0, 0, 0.08, "none"), s(1.2, 0.7, 0.4, 0.0, 0, -0.4, "none")], script=B + "lull_band_chair"),
    "jazz_band_microphone": prop(stand(0.38, 1.22, 0.36, 14, 205, 0.58, 0.4) + [s(0.24, 1.4, 0.24, 0, 0, 0, "none")], models=[{"scene": "res://art/models/jazz_band_microphone/microphone.glb", "at": [0, 0, 0]}], script=B + "lull_band_microphone"),
    "jazz_band_leader": prop(easel(), script=B + "lull_band_leader"),
    "jazz_band_drape": prop([], script=B + "lull_band_drape"),
    "jazz_band_amplifier": prop(amplifier(), script=B + "lull_band_amplifier"),
    "jazz_band_circle": prop([], script=B + "lull_band_circle"),
    "jazz_band_batten": prop(batten()),
    # What the players left beside them. The ice hasn't melted.
    "jazz_band_stool_bass": prop(stool(*glass(-0.09, 0.63, 0.07), lathe([[0, 0], [0.028, 0], [0.028, 0.018], [0.024, 0.02], [0, 0.02]], 0.1, 0.63, 0.09, BRASS_PAINT, sides=20), lathe([[0, 0], [0.022, 0], [0.02, 0.012], [0, 0.013]], 0.1, 0.649, 0.09, "#8a3c1c r0.2", sides=16))),
    "jazz_band_stool_horns": prop(stool(*glass(0.1, 0.63, 0.06, 0.03), *glass(0.02, 0.63, 0.12, 0.058),
        lathe([[0, 0], [0.03, 0], [0.058, 0.05], [0.055, 0.075], [0.03, 0.11], [0.018, 0.15], [0.015, 0.15], [0.02, 0.11], [0, 0.1]], 0.12, 0.63, -0.06, COPPER_PAINT, sides=24), # A mute
        lathe([[0, 0], [0.066, 0], [0.07, 0.01], [0.05, 0.035], [0.022, 0.05], [0.02, 0.066], [0, 0.066]], -0.1, 0.63, 0.09, "#1d1a1a r0.9", sides=24))), # A plunger
    "jazz_band_cases": prop([s(0.56, 0.15, 0.24, 0, 0, 0, "#2a1d1a r0.8", r=0.02), b(0.565, 0.006, 0.244, 0, 0.09, 0, BRASS_PAINT, r=0.002), tube([[-0.06, 0.06, 0.125], [-0.05, 0.06, 0.15], [0.05, 0.06, 0.15], [0.06, 0.06, 0.125]], 0.008, OXHIDE), b(0.03, 0.03, 0.01, -0.18, 0.075, 0.122, BRASS_PAINT), b(0.03, 0.03, 0.01, 0.18, 0.075, 0.122, BRASS_PAINT),
                             s(0.72, 0.13, 0.22, 0.03, 0.15, -0.01, "#5a3a26 r0.75", r=0.03, turn=[0, 6, 0]), b(0.03, 0.03, 0.01, -0.12, 0.2, 0.118, NICKEL, turn=[0, 6, 0]), b(0.03, 0.03, 0.01, 0.26, 0.2, 0.078, NICKEL, turn=[0, 6, 0]), b(0.1, 0.05, 0.002, 0.03, 0.2805, 0.0, "#d9694f r0.8", turn=[90, 0, 8])]),
}

HORNS = {"trumpet": 11.75, "tenor": 12.6, "clarinet": 13.45, "trombone": 14.3}


def place():
    props = [P("band_music", "jazz_band_music", 3.2, 11.0, 0, STAGE_Y), P("band_piano", "jazz_band_piano", 4.75, 9.17, 180, STAGE_Y),
             P("band_bass", "jazz_band_bass", 6.85, 9.75, WEST, STAGE_Y, plays="bass"), P("band_drums", "jazz_band_drums", 6.35, 11.6, WEST, STAGE_Y, plays="drums"),
             P("band_guitar", "jazz_band_guitar", 6.6, 13.75, WEST, STAGE_Y, plays="guitar"), P("band_amplifier", "jazz_band_amplifier", 7.4, 13.0, WEST, STAGE_Y),
             P("band_microphone", "jazz_band_microphone", 3.62, 9.75, WEST, STAGE_Y), P("band_leader", "jazz_band_leader", 3.5, 11.75, WEST, STAGE_Y), P("band_circle", "jazz_band_circle", 3.55, 13.0, WEST, STAGE_Y),
             P("band_batten", "jazz_band_batten", 3.95, 11.0, WEST, 4.35), P("band_cases", "jazz_band_cases", 7.35, 7.5, WEST, STAGE_Y),
             P("band_stool_bass", "jazz_band_stool_bass", 7.4, 8.4, WEST, STAGE_Y), P("band_stool_horns", "jazz_band_stool_horns", 5.55, 14.55, WEST, STAGE_Y),
             paper("band_pearl", 7.36, 8.38, -70, STAGE_Y + 0.6325, "jazz_band/pearl"), paper("band_vane", 5.52, 14.5, -100, STAGE_Y + 0.6325, "jazz_band/vane"),
             paper("band_guitar_note", 7.4, 13.13, -84, STAGE_Y + 0.4425, "jazz_band/guitar"),
             # The velvet leaves the booth's window clear.
             P("band_drape_north", "jazz_band_drape", 7.72, 8.87, WEST, STAGE_Y, wide=3.15, high=4.4), P("band_drape_south", "jazz_band_drape", 7.72, 14.37, WEST, STAGE_Y, wide=0.85, high=4.4),
             P("band_drape_pelmet", "jazz_band_drape", 7.72, 12.2, WEST, 2.95, wide=3.6, high=2.05, swag=0.3), P("band_drape_low", "jazz_band_drape", 7.76, 12.2, WEST, STAGE_Y, wide=3.5, high=0.6)]
    props += [P(f"band_{part}", "jazz_band_horn", 4.75, z, WEST, STAGE_Y, plays=part) for part, z in HORNS.items()]
    lights = [glow("band_lamps_north", 4.3, 8.9, 4.0, 1.0, 5.5, STAGE), glow("band_lamps_middle", 4.3, 11.2, 4.0, 1.1, 5.5, STAGE), glow("band_lamps_south", 4.3, 13.5, 4.0, 1.0, 5.5, STAGE)]
    lights += [glow(f"band_lamp_{part}", 4.25, z - 0.16, STAGE_Y + 1.1, 0.12, 1.4, LAMP) for part, z in HORNS.items()]
    steps = [stairs("band_steps_west", 2.45, 10.9, 270, 1.1, STAGE_Y, 0.55, LACQUER, runner=CARPET, rails="none"), stairs("band_steps_north", 5.9, 6.68, 180, 1.1, STAGE_Y, 0.52, LACQUER, runner=CARPET, rails="none")]
    return {"props": props, "lights": lights, "stairs": steps}


VIEWS = [
    {"name": "front", "at": [0.4, 1.67, 11.0], "yaw": -90, "pitch": 4},
    {"name": "horns", "at": [3.0, 2.0, 11.2], "yaw": -140, "pitch": -14},
    {"name": "drums", "at": [4.9, 2.1, 10.7], "yaw": -115, "pitch": -18},
    {"name": "piano", "at": [6.2, 2.27, 7.7], "yaw": 160, "pitch": -16},
    {"name": "trumpet", "at": [4.81, 1.84, 11.75], "yaw": 90, "pitch": -20},
    {"name": "singer", "at": [4.12, 2.16, 9.77], "yaw": 90, "pitch": -12},
]
