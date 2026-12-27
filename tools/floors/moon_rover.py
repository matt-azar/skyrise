"""The rover, Buttercup: herself, her tracks, the flagged course, its scoreboard and where she is charged. See moon_base.py.

Here is only what is solid of her. Her model is made by tools/moon/models/rover.py and put together, with what
moves on her, in game/props/moon/rover_car.gd. She faces +Z, and +X is her left, the driver's side.
"""
from moon_kit import *

body = [hit(1.86, 0.5, 3.1, 0, 0.36, 0), hit(1.3, 0.55, 0.45, 0, 0.86, -0.75), hit(0.75, 0.4, 0.2, 0.1, 0.86, 0.72)]

# What is solid of the board, the box beside it, and the charger. Their models are made by tools/moon/models/course.py.
chalk = [hit(2.02, 1.27, 0.1, 0, 0.87, 0), hit(0.34, 0.46, 0.18, 1.45, 0.91, 0.01), hit(0.1, 1.0, 0.1, 1.45, -0.1, -0.02), *[hit(0.08, 1.0, 0.08, k * 0.93, -0.1, -0.05) for k in (-1, 1)]]
charger = [hit(0.36, 1.35, 0.26, 0, -0.05, 0)]

PROPS = {
    "moon_rover_buggy": prop(body, script="moon/rover_car", moves=True),
    "moon_rover_trail": prop([], script="moon/rover_trail"),
    "moon_rover_course": prop([], script="moon/rover_course"),
    "moon_rover_board": prop(chalk, script="moon/rover_board"),
    "moon_rover_charger": prop(charger, script="moon/rover_charger"),
}


def place():
    return {"props": [
        P("rover_trail", "moon_rover_trail", 0, 0), O("rover_buggy", "moon_rover_buggy", -14, 20, 0), P("rover_course", "moon_rover_course", 0, 0),
        O("rover_charger", "moon_rover_charger", -16.3, 20.7, 90), # Beside where she is parked, for its mats and cable.
        O("rover_board", "moon_rover_board", -7.6, 16.2, -45),
    ]}


def _v(name, x, z, yaw, pitch=0, high=1.67, **k): return {"name": name, "at": [x, rn(ground(x, z) + high), z], "yaw": yaw, "pitch": pitch, **k}


VIEWS = [
    _v("side", -10.4, 21.5, 65, -10), _v("front", -11.2, 23.8, 40, -10), _v("back", -17.2, 16.2, 220, -12), _v("panel", -13.55, 19.75, 158, -34, 1.5),
    _v("board", -8.6, 18.0, -45, -2), _v("start", -14, 31.6, 245, 0), _v("twin", 45, 27.5, 312, -4),
    # From the seat at every second gate, with the next ones ahead.
    *[{"name": f"way_{g}", "at": [-14, 1.2, 24], "yaw": 180, "pitch": 0, "station": "Generated/Props/RoverBuggy/Driver", "call": ["stage", g, 1.6]} for g in range(-1, 15, 2)],
    _v("park", -18.6, 24.2, -38, -14), _v("charger", -14.9, 21.0, 78, -18, 1.5),
    {"name": "seat", "at": [-14, 1.2, 24], "yaw": 180, "pitch": 0, "station": "Generated/Props/RoverBuggy/Driver", "call": ["stage", -1, 1.5]}, {"name": "seat_panel", "at": [-14, 1.2, 24], "yaw": 180, "pitch": 0, "station": "Generated/Props/RoverBuggy/Driver", "call": ["stage", 0, 4.0, False, False, -0.42, -0.45]},
    {"name": "chase", "at": [-14, 1.2, 24], "yaw": 180, "pitch": 0, "station": "Generated/Props/RoverBuggy/Driver", "call": ["stage", 11, 3.0, True, False, 0.7, -0.05]}, {"name": "leap", "at": [-14, 1.2, 24], "yaw": 180, "pitch": 0, "station": "Generated/Props/RoverBuggy/Driver", "call": ["stage", 8, 5.4, True, False, 1.2, 0.05]},
    {"name": "dark", "at": [-14, 1.2, 24], "yaw": 180, "pitch": 0, "station": "Generated/Props/RoverBuggy/Driver", "call": ["stage", [135, 72, 1.6], 1.6, False, True]}, {"name": "tracks", "at": [-14, 1.2, 24], "yaw": 180, "pitch": 0, "station": "Generated/Props/RoverBuggy/Driver", "call": ["stage", [-60, 60, 1.2], 6.0, True, False, 2.6, -0.3]},
    {"name": "prints", "at": [-19, rn(ground(-19, 27) + 1.67), 27], "yaw": 150, "pitch": -35, "station": "Generated/Props/RoverBuggy/Driver", "call": ["show_prints", -18, 29]},
]
