"""The rover, Buttercup: herself, her tracks, the flagged course and its scoreboard. See moon_base.py.

The body here is what never moves on her. Wheels, fenders, springs, the panel's needles, the dish and
the dog are made in game/props/moon/rover_car.gd. She faces +Z, and +X is her left, the driver's side.
"""
from moon_kit import *

FOIL = "#d09a34 r0.33 m0.35" # rover_car.gd gives this one its creases
FRAME = "#c4c9ca r0.38 m0.45"
DARK = "#3c4140 r0.6"
WEB_A, WEB_B = "#8fa392 r0.85", "#e6e4d8 r0.85"
WHITE = "#e3e4de r0.5"


def seat(x):
    """A lawn chair, more or less: a bent tube frame with webbing across it."""
    out = []
    y, front, back = 0.80, 0.18, -0.34
    for k in (-1, 1):
        out.append(tube([[k * 0.25, 0.52, front], [k * 0.25, y - 0.03, front + 0.02], [k * 0.25, y, front - 0.04], [k * 0.25, y - 0.04, back + 0.05], [k * 0.25, y + 0.03, back - 0.02], [k * 0.25, y + 0.60, back - 0.19]], 0.016, FRAME, x=x, sides=8))
        out.append(tube([[k * 0.25, 0.52, back - 0.02], [k * 0.25, y - 0.04, back + 0.05]], 0.014, FRAME, x=x, sides=6))
    out.append(tube([[-0.25, y + 0.60, back - 0.19], [0.25, y + 0.60, back - 0.19]], 0.016, FRAME, x=x, sides=8))
    out.append(tube([[-0.25, y - 0.03, front + 0.02], [0.25, y - 0.03, front + 0.02]], 0.016, FRAME, x=x, sides=8))
    for i in range(5):
        z = front - 0.06 - i * 0.092
        out.append(b(0.52, 0.007, 0.07, x, y - 0.004 - i * 0.006, z, WEB_A if i % 2 else WEB_B))
        out.append(b(0.52, 0.07, 0.007, x, y + 0.11 + i * 0.097, back - 0.045 - i * 0.0305, WEB_A if i % 2 else WEB_B, turn=[-17, 0, 0]))
    for i in range(4):
        dx = x - 0.165 + i * 0.11
        out.append(b(0.06, 0.007, 0.46, dx, y - 0.016 + (0.008 if i % 2 else 0), front - 0.24, WEB_B if i % 2 else WEB_A, turn=[-3, 0, 0]))
        out.append(b(0.06, 0.52, 0.007, dx, y + 0.07, back - 0.107 + (0.006 if i % 2 else 0), WEB_B if i % 2 else WEB_A, turn=[-17, 0, 0]))
    return out


body = [hit(1.86, 0.5, 3.1, 0, 0.36, 0), hit(1.3, 0.55, 0.45, 0, 0.86, -0.75), hit(0.75, 0.4, 0.2, 0.1, 0.86, 0.72)]
# The frame: two long tubes, bent up at the ends, with others across.
for k in (-1, 1):
    body.append(tube([[k * 0.52, 0.60, -1.56], [k * 0.52, 0.50, -1.40], [k * 0.52, 0.47, -1.0], [k * 0.52, 0.47, 1.0], [k * 0.52, 0.50, 1.40], [k * 0.52, 0.60, 1.56]], 0.034, FRAME, sides=10))
    body.append(tube([[k * 0.52, 0.47, 0.74], [k * 0.80, 0.50, 0.60], [k * 0.80, 0.50, -0.50], [k * 0.52, 0.47, -0.66]], 0.022, FRAME, sides=8)) # Side rail, to step over
    # Footrest: ribbed plate
    body.append(b(0.5, 0.012, 0.66, k * 0.30, 0.49, 0.42, "#a9adab r0.5 m0.35"))
    for i in range(7):
        body.append(b(0.48, 0.008, 0.02, k * 0.30, 0.502, 0.14 + i * 0.094, DARK))
    body.append(b(0.44, 0.012, 0.26, k * 0.30, 0.54, 0.82, "#a9adab r0.5 m0.35", turn=[-32, 0, 0]))
for z in (-1.56, -1.0, -0.42, 0.10, 0.74, 1.0, 1.56):
    y = 0.60 if abs(z) > 1.5 else 0.47
    body.append(tube([[-0.52, y, z], [0.52, y, z]], 0.026 if abs(z) > 1.5 else 0.02, FRAME, sides=8))
# In front: batteries and the radio under foil, lamps on a bar.
body += [
    b(0.94, 0.23, 0.50, 0, 0.50, 1.26, FOIL, r=0.035), b(0.34, 0.14, 0.30, -0.24, 0.73, 1.30, FOIL, r=0.03),
    b(0.34, 0.012, 0.30, 0.22, 0.732, 1.28, "#eceee8 r0.35"), b(0.30, 0.012, 0.012, 0.22, 0.742, 1.18, DARK), b(0.30, 0.012, 0.012, 0.22, 0.742, 1.38, DARK), # Mirrors that keep the batteries cool
    tube([[-0.58, 0.62, 1.60], [-0.58, 0.78, 1.62], [0.58, 0.78, 1.62], [0.58, 0.62, 1.60]], 0.017, FRAME, sides=8),
    b(0.52, 0.12, 0.012, 0, 0.60, 1.60, WHITE, r=0.004), # Name plate
    # The television camera, for nobody at the moment.
    tube([[0.40, 0.72, 1.42], [0.40, 1.02, 1.42]], 0.014, FRAME, sides=8), b(0.13, 0.12, 0.26, 0.40, 1.02, 1.42, WHITE, r=0.02), cyl(0.075, 0.09, 0.40, 1.035, 1.585, DARK, turn=[90, 0, 0]), b(0.135, 0.02, 0.265, 0.40, 1.125, 1.42, FOIL, r=0.008),
    # The dish's mast stands on the passenger's side.
    tube([[-0.46, 0.55, 1.42], [-0.46, 2.28, 1.42]], 0.017, FRAME, sides=8), b(0.09, 0.07, 0.09, -0.46, 0.86, 1.42, ORANGE, r=0.012),
    # And a plain whip, for talking to the station.
    tube([[0.50, 0.60, -1.52], [0.505, 1.5, -1.54], [0.53, 2.35, -1.66]], 0.0045, DARK, sides=5), b(0.05, 0.08, 0.05, 0.50, 0.58, -1.52, ORANGE, r=0.01),
]
# Between the seats: the armrest with the stick, and the post the panel stands on.
body += [
    b(0.17, 0.26, 0.44, 0, 0.62, -0.10, WHITE, r=0.03), b(0.15, 0.035, 0.30, 0, 0.88, -0.17, DARK, r=0.015), tube([[0, 0.48, -0.10], [0, 0.64, -0.10]], 0.03, FRAME, sides=8),
    tube([[-0.20, 0.49, 0.72], [-0.14, 0.92, 0.74]], 0.018, FRAME, sides=8), tube([[0.40, 0.49, 0.72], [0.34, 0.92, 0.74]], 0.018, FRAME, sides=8),
]
for k in (-1, 1): # Handholds
    body.append(tube([[k * 0.72, 0.50, 0.62], [k * 0.72, 0.98, 0.66], [k * 0.70, 1.02, 0.66], [k * 0.44, 1.02, 0.68]], 0.014, ORANGE, sides=8))
body += seat(0.42) + seat(-0.42)
# Behind the seats: a rack of tools and Iris's boxes.
body += [
    b(1.02, 0.03, 0.66, 0, 0.60, -1.22, "#a9adab r0.5 m0.35"), b(0.46, 0.26, 0.30, 0.24, 0.63, -1.28, SAGE, r=0.025), b(0.47, 0.03, 0.31, 0.24, 0.80, -1.28, SAGE_DARK), b(0.10, 0.03, 0.02, 0.24, 0.86, -1.445, ALUMINUM, r=0.006),
    b(0.36, 0.20, 0.30, -0.26, 0.63, -1.28, FOIL, r=0.03), b(0.20, 0.13, 0.16, -0.28, 0.83, -1.26, "#e8e2d0 r0.9", r=0.05), b(0.21, 0.03, 0.17, -0.28, 0.88, -1.26, ORANGE, r=0.01),
    tube([[-0.52, 0.60, -0.98], [-0.52, 1.10, -0.98], [0.52, 1.10, -0.98], [0.52, 0.60, -0.98]], 0.018, FRAME, sides=8),
    # A scoop, tongs, a rake and a rolled chart, clipped to the rack
    tube([[0.40, 0.66, -1.03], [0.43, 1.50, -1.05]], 0.010, FRAME, sides=6), b(0.10, 0.15, 0.04, 0.433, 1.48, -1.05, ALUMINUM, r=0.012),
    tube([[0.22, 0.66, -1.03], [0.215, 1.42, -1.04]], 0.008, ORANGE, sides=6), tube([[0.215, 1.42, -1.04], [0.18, 1.52, -1.04], [0.20, 1.60, -1.04]], 0.005, FRAME, sides=5), tube([[0.215, 1.42, -1.04], [0.25, 1.52, -1.04], [0.23, 1.60, -1.04]], 0.005, FRAME, sides=5),
    tube([[-0.38, 0.66, -1.03], [-0.40, 1.36, -1.05]], 0.010, FRAME, sides=6), b(0.24, 0.03, 0.03, -0.402, 1.35, -1.05, ALUMINUM), *[b(0.008, 0.09, 0.008, -0.50 + i * 0.049, 1.27, -1.05, ALUMINUM) for i in range(5)],
    cyl(0.07, 0.62, 0, 0.99, -1.035, PAPER, turn=[0, 0, 90]),
]

chalk = [
    s(1.9, 1.16, 0.05, 0, 0.92, 0, "#2f3a34 r0.95"), b(2.0, 0.07, 0.08, 0, 2.06, 0, "#c4c9ca r0.38 m0.45"), b(2.0, 0.05, 0.13, 0, 0.88, 0.02, "#c4c9ca r0.38 m0.45"),
    b(0.05, 1.2, 0.08, -0.975, 0.9, 0, "#c4c9ca r0.38 m0.45"), b(0.05, 1.2, 0.08, 0.975, 0.9, 0, "#c4c9ca r0.38 m0.45"),
    *[s(0.07, 2.2, 0.07, k * 0.93, -0.1, -0.075, "#c4c9ca r0.38 m0.45") for k in (-1, 1)], *[tube([[k * 0.93, 1.5, -0.1], [k * 0.93, -0.05, -0.85]], 0.02, FRAME, sides=6) for k in (-1, 1)],
    b(0.09, 0.015, 0.016, 0.5, 0.93, 0.06, "#f1efe4 r1"), b(0.06, 0.015, 0.016, 0.62, 0.93, 0.055, "#e79a5a r1", turn=[0, 25, 0]), b(0.15, 0.045, 0.06, -0.6, 0.93, 0.055, WALNUT, r=0.012),
    # The caller: a box on a post
    s(0.08, 1.05, 0.08, 1.45, -0.1, 0, "#c4c9ca r0.38 m0.45"), s(0.34, 0.40, 0.16, 1.45, 0.92, 0, ENAMEL, r=0.03), b(0.26, 0.10, 0.01, 1.45, 1.17, 0.08, "#2a2d2e r0.7", r=0.004),
    cyl(0.012, 0.75, 1.55, 1.3, -0.03, "#3c4140 r0.6"),
    # And where she is charged
    tube([[1.45, 0.94, -0.06], [1.45, 0.5, -0.22], [1.55, 0.04, -0.35], [1.9, 0.03, -0.2], [2.2, 0.03, 0.15], [2.05, 0.04, 0.5]], 0.016, ORANGE, sides=7), b(0.09, 0.07, 0.15, 2.04, 0.0, 0.56, DARK, r=0.015),
]

PROPS = {
    "moon_rover_buggy": prop(body, script="moon/rover_car", lods=True, moves=True),
    "moon_rover_trail": prop([], script="moon/rover_trail"),
    "moon_rover_course": prop([], script="moon/rover_course"),
    "moon_rover_board": prop(chalk, script="moon/rover_board"),
}


def place():
    return {"props": [
        P("rover_trail", "moon_rover_trail", 0, 0), O("rover_buggy", "moon_rover_buggy", -14, 20, 0), P("rover_course", "moon_rover_course", 0, 0),
        O("rover_board", "moon_rover_board", -7.6, 16.2, -45),
    ]}


def _v(name, x, z, yaw, pitch=0, high=1.67, **k): return {"name": name, "at": [x, rn(ground(x, z) + high), z], "yaw": yaw, "pitch": pitch, **k}


VIEWS = [
    _v("side", -10.4, 21.5, 65, -10), _v("front", -11.2, 23.8, 40, -10), _v("back", -17.2, 16.2, 220, -12), _v("panel", -13.55, 19.75, 158, -34, 1.5),
    _v("board", -8.6, 18.0, -45, -2), _v("start", -14, 31.6, 245, 0), _v("twin", 45, 27.5, 312, -4),
    {"name": "seat", "at": [-14, 1.2, 24], "yaw": 180, "pitch": 0, "station": "Generated/Props/RoverBuggy/Driver", "call": ["stage", -1, 1.5]}, {"name": "seat_panel", "at": [-14, 1.2, 24], "yaw": 180, "pitch": 0, "station": "Generated/Props/RoverBuggy/Driver", "call": ["stage", 0, 4.0, False, False, -0.42, -0.45]},
    {"name": "chase", "at": [-14, 1.2, 24], "yaw": 180, "pitch": 0, "station": "Generated/Props/RoverBuggy/Driver", "call": ["stage", 11, 3.0, True, False, 0.7, -0.05]}, {"name": "leap", "at": [-14, 1.2, 24], "yaw": 180, "pitch": 0, "station": "Generated/Props/RoverBuggy/Driver", "call": ["stage", 8, 5.4, True, False, 1.2, 0.05]},
    {"name": "dark", "at": [-14, 1.2, 24], "yaw": 180, "pitch": 0, "station": "Generated/Props/RoverBuggy/Driver", "call": ["stage", [135, 72, 1.6], 1.6, False, True]}, {"name": "tracks", "at": [-14, 1.2, 24], "yaw": 180, "pitch": 0, "station": "Generated/Props/RoverBuggy/Driver", "call": ["stage", [-60, 60, 1.2], 6.0, True, False, 2.6, -0.3]},
    {"name": "prints", "at": [-19, rn(ground(-19, 27) + 1.67), 27], "yaw": 150, "pitch": -35, "station": "Generated/Props/RoverBuggy/Driver", "call": ["show_prints", -18, 29]},
]
