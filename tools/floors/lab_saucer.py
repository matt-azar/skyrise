"""The craft in the hangar of the secret lab, and flying it over the city.

Everything about it is made in game/props/secret_lab/saucer_*.gd, because it moves.
"""
from lab_kit import *

PROPS = {"lab_saucer_craft": prop([], script="secret_lab/saucer_craft")}


def place():
    return {"props": [P("saucer_craft", "lab_saucer_craft", -9, -8.6)]}


def sit(name, *call, look=(0, 0)):
    return {"name": name, "at": [-9, 3.07, -8], "yaw": 0, "pitch": 0, "station": "Generated/Props/SaucerCraft/Station", "use": True, "call": ["pose", *call], "look": list(look)}


VIEWS = [
    {"name": "front", "at": [-9.6, 1.67, -1.0], "yaw": 5, "pitch": 4},
    {"name": "side", "at": [-17.6, 1.67, -4.2], "yaw": 297, "pitch": 3},
    {"name": "above", "at": [1.6, 4.67, -8.0], "yaw": 87, "pitch": -14},
    {"name": "under", "at": [-14.4, 0.9, -12.4], "yaw": 236, "pitch": 6},
    {"name": "ramp", "at": [-9, 1.8, -3.0], "yaw": 0, "pitch": 8},
    {"name": "cabin", "at": [-9, 3.07, -5.9], "yaw": 0, "pitch": -10},
    {"name": "cabin_west", "at": [-7.0, 3.07, -7.4], "yaw": 72, "pitch": -12},
    {"name": "cabin_east", "at": [-11.0, 3.07, -8.2], "yaw": 262, "pitch": -12},
    {"name": "cabin_back", "at": [-9, 3.07, -9.4], "yaw": 180, "pitch": -14},
    sit("buds", "room", 0.0, look=(182, 1)),
    sit("stars", "room", 1.0, look=(150, 18)),
    sit("seated", "sitting", 0.0),
    sit("clearing", "sitting", 0.55),
    sit("clear", "sitting", 1.0, look=(0, -8)),
    sit("leaving", "dock", 7.0),
    sit("fly_tower", "fly", 0),
    sit("fly_avenue", "fly", 1),
    sit("fly_lawn", "fly", 2),
    sit("fly_outside", "fly", 3),
    sit("fly_low", "fly", 4),
    sit("fly_beam", "fly", 5),
    sit("fly_park", "fly", 6),
    sit("fly_home", "fly", 7),
]
