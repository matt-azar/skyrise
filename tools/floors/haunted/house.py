"""Things any room of the Merrow House can have: gas brackets, candles and the spirit lanterns."""
import math

from floor_kit import *

BRASS, IRON, WAX, WOOD = "haunted_brass", "haunted_iron", "haunted_wax", "haunted_wood"


def bracket():
    """A gas bracket. The origin is on the wall, at the plate's middle."""
    parts = [cyl(0.13, 0.02, 0, -0.01, 0.01, BRASS, turn=[90, 0, 0]), cyl(0.07, 0.03, 0, -0.015, 0.025, BRASS, turn=[90, 0, 0])]
    parts.append(tube([[0, 0.12, 0.02], [0, 0.08, 0.09], [0, 0.05, 0.16], [0, 0.09, 0.21], [0, 0.17, 0.21]], 0.008, BRASS, y=-0.12))
    parts.append(tube([[0, 0.05, 0.16], [0, 0.02, 0.12], [0, 0.05, 0.09], [0, 0.08, 0.11]], 0.005, BRASS, y=-0.12))
    parts.append(lathe([[0, 0], [0.04, 0.005], [0.045, 0.012], [0.014, 0.02], [0.012, 0.03], [0, 0.03]], 0, 0.05, 0.21, BRASS))
    return parts


PROPS = {
    "haunted_house_bracket": prop(bracket(), script="haunted/bracket", merge=True),
    "haunted_house_candle": prop([lathe([[0, 0], [0.05, 0], [0.056, 0.012], [0.05, 0.014], [0.02, 0.01], [0.016, 0.03], [0.014, 0.05], [0, 0.05]], 0, 0, 0, BRASS)], script="haunted/candle"),
    "haunted_house_lantern": prop([b(0.2, 0.32, 0.02, 0, -0.16, 0.01, WOOD, r=0.008), tube([[0, 0.02, 0.02], [0, 0.0, 0.1], [0, 0.03, 0.12]], 0.006, IRON, y=0.1)], script="haunted/lantern_hook"),
}
# One lantern by the elevator on each level.
PLACED = [
    *on(0, P("house_lantern_cellar", "haunted_house_lantern", -1.4, 1.38, 0, y=1.5)),
    *on(1, P("house_lantern_yard", "haunted_house_lantern", -1.4, 1.38, 0, y=1.5)),
    *on(2, P("house_lantern_upstairs", "haunted_house_lantern", -1.0, 1.38, 0, y=1.5)),
    *on(3, P("house_lantern_attic", "haunted_house_lantern", -1.4, 1.38, 0, y=1.5)),
]
