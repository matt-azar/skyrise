"""The real vintage posters on the casino's walls. tools/casino/posters.py fetches them."""
from casino_kit import *

PROPS = {"casino_poster": prop([], script="casino/casino_poster")}
SOUTH, EAST, NORTH, WEST = 0, 90, 180, 270 # The way a poster faces.
PLACES = [ # Poster, storey, x, z, faces, height
    ("high_rollers_1", 0, -8.09, -3.4, WEST, 1.4), ("high_rollers_2", 0, -8.09, -0.8, WEST, 1.4),
    ("may_howard", 0, -5.9, 1.39, SOUTH, 1.0), ("high_rollers_3", 0, 5.9, 1.39, SOUTH, 1.0),
    ("vaudeville", 0, -13.6, 14.83, NORTH, 1.4), ("sandow", 0, 19.83, 0.6, WEST, 1.4), ("kellar_1", 0, 19.83, 3.0, WEST, 1.4),
    ("kellar_2", 0, 15.0, -4.9, SOUTH, 1.4), ("kellar_3", 0, 17.4, -4.9, SOUTH, 1.4),
    ("sporting_life", 1, -8.09, -2.6, WEST, 1.0), ("grand_canyon", 1, -5.9, 1.39, SOUTH, 1.3), ("zion", 1, 5.9, 1.39, SOUTH, 1.3),
    ("thurston_1", 1, 19.83, -3.4, WEST, 1.4), ("thurston_3", 1, 19.83, 2.5, WEST, 1.5), ("see_america", 1, 15.4, -4.9, SOUTH, 1.3),
    ("high_rollers_4", 1, -3.0, 14.83, NORTH, 1.5), ("hurly_burly", 1, 3.0, 14.83, NORTH, 1.5),
    ("varieties", 2, -3.2, 1.39, SOUTH, 1.4), ("sing_supper", 2, 5.6, 1.39, SOUTH, 1.4), ("wallenda", 2, -8.09, 8.6, WEST, 1.4),
    ("zan_zig", 2, -5.6, -9.5, SOUTH, 1.3), ("swim_health", 2, 8.09, 7.2, EAST, 1.3), ("learn_swim", 2, 8.09, 9.4, EAST, 1.3),
]


def place():
    items = []
    for name, storey, x, z, faces, height in PLACES:
        items += on(storey, P(f"posters_{name}", "casino_poster", x, z, faces, 1.0 if height > 1.1 else 1.25, poster=name, height=height))
    return {"props": items}


VIEWS = [
    {"name": "slots", "level": 61, "at": [-11.5, 1.67, -2.1], "yaw": -90, "pitch": 0}, {"name": "pit", "level": 61, "at": [15.6, 1.67, -0.8], "yaw": -20, "pitch": 0},
    {"name": "races", "level": 62, "at": [-11.4, 1.67, -2.6], "yaw": -90, "pitch": 0}, {"name": "gallery", "level": 62, "at": [-3, 1.67, 12.9], "yaw": 180, "pitch": 0},
    {"name": "foyer", "level": 63, "at": [1.2, 1.67, 5.1], "yaw": 0, "pitch": 0}, {"name": "porthole", "level": 63, "at": [11.0, 1.67, 8.3], "yaw": 90, "pitch": 0},
    {"name": "dressing", "level": 63, "at": [-5.6, 1.67, -6.2], "yaw": 0, "pitch": 0},
]
