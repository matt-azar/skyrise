"""What all of the library's areas use: the rolling ladder. Cases are made with `case()` from lib_kit."""
from lib_kit import *

PROPS = {}
RUNGS = [0.24 + 0.27 * i for i in range(9)]
def lean(y): return 0.64 - (y / 2.7) * 0.4 # How far its rungs stand from the case's middle


PROPS["lib_core_ladder_body"] = prop([q for sx in (-1, 1) for q in (
    b(.036, 2.74, .07, sx * .21, .02, .44, "lib_oak_loose", r=.008, turn=[-8.5, 0, 0]), b(.09, .026, .09, sx * .21, .032, .642, "lib_iron_loose", turn=[0, 0, 90], shape="cylinder"),
    tube([[sx * .21, 2.55, .275], [sx * .21, 2.63, .25], [sx * .21, 2.6, .226]], .009, "lib_brass_loose"))] + [b(.4, .026, .09, 0, y, lean(y), "lib_oak_loose", r=.006) for y in RUNGS]
    + [b(.36, .006, .03, 0, y + .026, lean(y) + .03, "lib_brass_loose") for y in RUNGS])
PROPS["lib_core_ladder"] = prop(script="lib/core_ladder")


def place(): return {}
