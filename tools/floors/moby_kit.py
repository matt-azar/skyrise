"""What the parts of the Moby Dick floor share when they are laid out: materials, colors and heights.

  from moby_kit import *      (which brings in all of floor_kit too)
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from floor_kit import *

# Storeys. Heights in the data count from the storey's own floor.
DEEP, BELOW, WHARF, ALOFT = 0, 1, 2, 3 # Levels 53, 54, 55 and 56
LIFT = [0.0, 6.0, 10.4, 14.6] # How high each storey's floor is above the lowest
CEILING = [5.6, 2.75, 3.9, 5.0] # Library, stacks, forge and blubber room are 3.9
SEA = -1.2 # The water around the ship, from the wharf's floor

# Materials fixed to the world. On anything that moves, use the same name with _loose.
DECK, HULL, TIMBER, BEAM = "moby_deck", "moby_hull", "moby_timber", "moby_beam"
BOARD, SIDING, WHITE, WHARF_PLANK = "moby_board", "moby_siding", "moby_white", "moby_wharf"
COBBLE, SNOW, PLASTER, BRICK = "moby_cobble", "moby_snow", "moby_plaster", "moby_brick"
SAND, ROCK, CANVAS = "moby_sand", "moby_rock", "moby_canvas"
SOLE = "moby_sole" # The deck below, worn darker than the one above
# Flat paint for small parts
BONE, IRON, BRASS = "#ddd2b8 r0.5", "#26282a r0.6 m0.6", "#9a7a3e r0.4 m0.85"
ROPE, TAR, PEWTER = "#8f7a55 r0.95", "#15130f r0.55", "#7d7f80 r0.45 m0.8"
OAK, PINE, RED = "#4a3524 r0.75", "#a88d66 r0.8", "#6e2a22 r0.8" # RED is for flags, chests and cloth
PAPER, FLAME = "#d8caa6 r0.9", "#ffb45e g3"
# Light: whale-oil lamps indoors, dusk and snow outside, green-black under the sea
OIL, DUSK, BENEATH = "#ffb870", "#8fb0d8", "#5f9c98"
# Doors, made by tools/assets/moby_doors.py. SHIP_DOOR and CABIN_DOOR belong to storey 1
SHIP_DOOR, CABIN_DOOR, PLANK_DOOR, FRONT_DOOR, CHAPEL_DOOR = "moby_ship", "moby_cabin", "moby_plank", "moby_street", "moby_chapel"


def door(id, at, w=0.95, h=2.1, mat=SHIP_DOOR): return {"id": id, "kind": "door", "at": at, "width": w, "height": h, "style": mat}


def lining(long, high, holes, mat=BOARD):
    """Boards over a street wall, on the side that faces the room. Each hole is x, width, sill and top."""
    out, at = [], -long / 2
    for x, w, sill, top in sorted(holes):
        a, z = x - w / 2, x + w / 2
        out += [b(a - at, high, 0.02, (a + at) / 2, 0, 0.01, mat), b(w, high - top, 0.02, x, top, 0.01, mat)] + ([b(w, sill, 0.02, x, 0, 0.01, mat)] if sill > 0 else [])
        at = z
    return prop([*out, b(long / 2 - at, high, 0.02, (long / 2 + at) / 2, 0, 0.01, mat)])


def trestles(long, high, deep, mat, rail=0.2):
    """A plank bench's legs: two boards with their feet cut apart, and a rail wedged through them."""
    foot = [[-deep / 2, 0], [-deep * 0.24, 0], [-deep * 0.1, rail * 0.6], [deep * 0.1, rail * 0.6], [deep * 0.24, 0], [deep / 2, 0], [deep * 0.38, high], [-deep * 0.38, high]]
    x = long / 2
    return [*[prism(foot, 0.05, side * x, 0, 0, mat, turn=[0, -90, 0]) for side in (-1, 1)], b(long + 0.16, 0.075, 0.032, 0, rail, 0, mat),
            *[b(0.022, 0.12, 0.022, side * (x + 0.05), rail - 0.025, 0, mat, turn=[0, 0, side * 8]) for side in (-1, 1)]]
