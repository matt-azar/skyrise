"""The chase of the white whale: the station at the south whaleboat, and the ship-keeper's slate.

Everything else is made by scripts in game/props/moby/chase_*.gd while the player is away. Its models
come from tools/moby/chase_*.py and its sounds from tools/audio/moby_chase.py.
"""
from moby_kit import *

SLATE_STONE = "#23282a r0.7"
PROPS = {
    "moby_chase_boat": prop([], script="moby/chase_boat"),
    # A schoolroom slate in a pine frame, lashed to the davit. Its face is toward +Z.
    "moby_chase_slate": prop([
        b(0.42, 0.55, 0.018, 0, 0.025, 0, SLATE_STONE),
        b(0.46, 0.035, 0.034, 0, 0.0, 0, PINE), b(0.46, 0.035, 0.034, 0, 0.565, 0, PINE),
        b(0.035, 0.60, 0.034, -0.2125, 0, 0, PINE), b(0.035, 0.60, 0.034, 0.2125, 0, 0, PINE),
        b(0.05, 0.014, 0.03, 0.14, 0.036, 0.022, PINE), b(0.036, 0.009, 0.009, 0.14, 0.050, 0.024, "#e8e6de r0.95"), # Chalk on a ledge
        b(0.012, 0.10, 0.012, -0.10, 0.58, -0.01, ROPE), b(0.012, 0.10, 0.012, 0.10, 0.58, -0.01, ROPE),
        b(0.215, 0.012, 0.012, 0, 0.672, -0.01, ROPE),
    ], script="moby/chase_slate"),
}


def place():
    return {"props": on(WHARF,
        P("chase_boat", "moby_chase_boat", -2, 13.1),
        P("chase_slate", "moby_chase_slate", -4.45, 13.10, 180, 1.10))}


def moment(name, day, beat, after, look=0, tip=0):
    """A picture out on the open sea, taken `after` seconds into a beat. +look is to the right."""
    return {"name": name, "level": 55, "at": [-2, 1.67, 12.4], "yaw": 180, "pitch": 0, "station": "Generated/Props/ChaseBoat/Station",
            "use": True, "call": ["jump", day, beat, after, True], "look": [look, tip]}


VIEWS = [
    {"name": "deck", "level": 55, "at": [-2.6, 1.67, 11.0], "yaw": 190, "pitch": -12},
    {"name": "slate", "level": 55, "at": [-4.3, 1.62, 12.1], "yaw": 188, "pitch": -8},
    moment("lowering", 1, "lowering", 2.4), moment("first_row", 1, "row", 12), moment("first_beside", 1, "beside", 28, 60), moment("first_flukes", 1, "sounds", 7, 30),
    moment("first_jaw", 1, "jaw", 6, 0, 15), moment("first_night", 1, "night", 24, -40),
    moment("second_breach", 2, "breaches", 8.5), moment("second_ride", 2, "ride", 9), moment("second_swim", 2, "swim", 6),
    moment("third_row", 3, "row", 20, -30), moment("third_rises", 3, "rises", 3), moment("third_vortex", 3, "vortex", 14),
    moment("third_rachel", 3, "rachel", 17),
]
