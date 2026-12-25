"""Katydid the lander, and the three pads. Flying is in game/props/moon/lander_*.gd, and the
models and instrument faces come from tools/assets/moon_lander.py."""
from moon_kit import *

PROPS = {
    "moon_lander_katydid": prop([], script="moon/lander_ship"),
    "moon_lander_pad": prop([], script="moon/lander_pad"),
}


def place():
    props = [O(f"lander_{id}", "moon_lander_pad", PLACES[id][0], PLACES[id][2], pad=id) for id in ("home_pad", "far_pad", "rim_pad")]
    # After the pads, whose switch looks for her.
    x, _, z = PLACES["home_pad"]
    return {"props": [*props, O("lander_katydid", "moon_lander_katydid", x, z, 180)]}


SEAT = "Generated/Props/LanderKatydid/Station"


def moment(name, call, look=(0, 0), **k):
    return {"name": name, "at": [0, 0, 0], "yaw": 0, "pitch": 0, "station": SEAT, "use": True, "call": call, "look": list(look), **k}


def eye(x, z, up=1.67): return [x, rn(ground(x, z) + up), z]


VIEWS = [
    {"name": "ship", "at": eye(-36, 22), "yaw": 146, "pitch": 6}, {"name": "ladder", "at": eye(-44.4, 28.6), "yaw": 176, "pitch": 24},
    {"name": "side", "at": eye(-56, 26), "yaw": 236, "pitch": 6}, {"name": "back", "at": eye(-52, 46), "yaw": -34, "pitch": 6},
    {"name": "post", "at": eye(-35.0, 25.9), "yaw": 130, "pitch": -12}, {"name": "far", "at": eye(150, -138, 6), "yaw": 180, "pitch": -14},
    moment("cabin", ["take_place"]), moment("panel", ["take_place"], (32, -12), fov=50), moment("behind", ["take_place"], (150, 0)),
    moment("high", ["hold_moment", -18, 600, -480, 0, 0, -10, 20, True]), moment("approach", ["hold_moment", -30, 120, -150, -5, 1, -5, 12]),
    moment("low", ["hold_moment", -47, 13, 12, 0, 1, -0.8, 2]), moment("shadow", ["hold_moment", -44, 7, 30, 75, 0.5, -0.8, 1], (0, -6)),
    moment("dust", ["hold_moment", -44, 3, 24, 0, 0.2, -0.5, 0.5], (-30, -12)),
    moment("coming_home", ["hold_outside", 6, -30, 22]),
]
