"""Colors and shared numbers for the Lapwing Athletic Club, levels 18 to 20.

Every tools/floors/gym_<area>.py starts with `from gym_kit import *`, writes its props with
`wprops("gym_<area>", {...})` and lists what it puts on the floor. See gym_floor.py.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from floor_kit import *

# Paint. Each part of the club has its own stripe color, which leads the way there.
WHITE, INK = "#f1ece0 r0.7", "#1c2b4a r0.6"
COBALT, SKY = "#1f57b8 r0.5", "#7fb9e0 r0.5" # Pool; gymnastics and climbing
ORANGE, YELLOW, GREEN = "#e4572e r0.5", "#f2b632 r0.5", "#3f8f5f r0.5" # Court; training; baths
CHROME, STEEL, BLACK = "chrome", "#b9bdc2 r0.35 m1", "#1d1f24 r0.7"
OAK = "maple"
VINYL_BLUE, VINYL_ORANGE, VINYL_BLACK = "#1f57b8 r0.38", "#e4572e r0.38", "#20222a r0.4"

# The basin: inside faces of the walls, the deck, the water and how the bottom falls.
POOL = (10.6, -12.5, 18.1, 12.5) # west, north, east, south: 25 m, three lanes of 2.5 m
DECK_Y = 4.0 # Above the floor's lowest storey
WATER_Y = DECK_Y - 0.12
SHALLOW, DEEP = 1.2, 3.6 # Depth of water south of z = 3 and north of z = -3
LANES = (11.85, 14.35, 16.85) # Middle of each lane, lane 1 to the west


def up(storey, *items):
    """Puts items on storey 1 or 2 and starts their ids with s1_ or s2_, so no two storeys share a name."""
    return on(storey, *[{**item, "id": f"s{storey}_" + item["id"]} for item in items])
