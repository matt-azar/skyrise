"""A capsule for one person that stands indoors, its copy in the stores, and a space suit."""
import math

from floor_kit import *

# Solid walls and a roof, hollow inside for the head of whoever sits there.
BLOCK = [b(0.14, 2.3, 0.74, 0.74 * math.cos(math.radians(turn)), 0.1, -0.74 * math.sin(math.radians(turn)), "none", solid=True, turn=[0, turn, 0]) for turn in range(0, 360, 60)]
BLOCK.append(b(1.2, 0.1, 1.2, 0, 2.3, 0, "none", solid=True))
KINDS = {
    "wr_capsule": prop(BLOCK + [hit(2.02, 0.1, 0.2, 0, 0, 0)], script="white_room/capsule", merge=False),
    "wr_capsule_suit": prop([hit(0.5, 1.7, 0.36, 0, 0, -0.02)], script="white_room/capsule_suit", merge=False),
    "wr_capsule_suit_hung": prop([hit(0.5, 1.4, 0.3, 0, 0.6, -0.02)], script="white_room/capsule_suit", merge=False),
}
PROPS = [
    P("capsule", "wr_capsule", 5.4, 12.0, yaw=125, last=1),
    P("capsule_copy", "wr_capsule", 17.0, -8.5, yaw=280, first=2, tagged=True),
    P("capsule_suit", "wr_capsule_suit", 8.0, 11.7, yaw=246, last=0),
    P("capsule_suit_hung", "wr_capsule_suit_hung", 6.98, 1.62, first=1, hanging=True),
]
LIGHTS = []
VIEWS = [
    ("capsule_door", [2.6, 1.67, 9.2], 222, -6, {}),
    ("capsule_window", [7.9, 1.67, 10.2], 126, -8, {}),
    ("capsule_near", [5.6, 1.5, 10.5], 174, -4, {}),
    ("capsule_back", [3.3, 1.6, 13.9], 310, -8, {}),
    ("capsule_feet", [6.9, 0.7, 10.4], 137, -14, {}),
    ("capsule_inside", [5.236, 1.54, 12.115], 305, -14, {}),
    ("capsule_inside_left", [5.236, 1.54, 12.115], 0, -8, {}),
    ("capsule_inside_right", [5.236, 1.54, 12.115], 248, -14, {}),
    ("capsule_store", [18.6, 1.67, -5.6], 28, -6, {}),
    ("capsule_suit", [6.4, 1.5, 11.0], 246, -12, {}),
    ("capsule_helmet", [7.35, 1.62, 11.4], 246, -4, {}),
    ("capsule_boot", [7.0, 1.0, 11.3], 246, -42, {}),
]
