"""What the parts of the moon base share when they are laid out: materials, colors and where things are.

  from moon_kit import *      (which brings in all of floor_kit too)
"""
import json as _json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from floor_kit import *
from made_things import bent, nearest_cover, standing_book

LEVEL = 69
H = 2.9 # Ceilings
GROUND = -0.5 # The ground outside, from the base's floor. Elsewhere, ask ground(x, z)

# The base, 1969: white enamel, sage, bare aluminum, one orange.
ENAMEL, PANEL = "#dfe2dc r0.45", "#e9ebe5 r0.5"         # Walls and equipment cases
SAGE, SAGE_DARK = "#8fa392 r0.5", "#4f6256 r0.55"       # Lower walls, consoles
ORANGE = "#d2571e r0.5"                                  # The accent: handles, hatches, what matters in an emergency
ALUMINUM, STEEL = "#b4b9bb r0.38 m0.75", "#8b9194 r0.4 m0.7"
CHARCOAL, BLACK = "#2a2d2e r0.7", "#101112 r0.5"
LINO, DECK = "moon_lino", "#6d7571 r0.6"                 # Floors: living rooms, and working rooms
CEILING_WHITE = "#e4e6e0 r0.8"
WALNUT, OAK = "#5c3d28 r0.55", "#b08a5c r0.6"            # A little wood, in the galley and bunks only
MUSTARD, AVOCADO, RUST = "#c89a34 r0.85", "#6f7a3a r0.85", "#a84e2a r0.9" # Cloth and plastic, living rooms only
GOLD_FOIL, SILVER_FOIL = "#c98f2e r0.28 m0.9", "#c9cdd0 r0.22 m0.95" # Outdoors
PAPER, DUSTY = "#e8e2d0 r0.9", "#8d8a84 r1"
# Light
TUBE, LAMP, SCREEN = "#f0f5ee", "#ffd9a6", "#a9f0b4"    # Ceiling panels, desk lamps, tubes and scopes

PLACES = _json.loads((R / "data/moon/rocks.json").read_text())["places"] # name: [x, height, z]


_near = None


def ground(x, z):
    """How high the ground outside is, from the base's floor."""
    global _near
    if _near is None:
        import array
        import zlib
        _near = array.array("f", zlib.decompress((R / "data/moon/near.bin").read_bytes()))
    fx, fz = x / 0.6 + 512, z / 0.6 + 512
    i, j = int(fx), int(fz)
    u, v = fx - i, fz - j
    at = lambda a, c: _near[c * 1025 + a]
    return rn((at(i, j) * (1 - u) + at(i + 1, j) * u) * (1 - v) + (at(i, j + 1) * (1 - u) + at(i + 1, j + 1) * u) * v)


def O(id, kind, x, z, yaw=0, y=0, **k):
    """A prop outdoors, standing on the ground there. Its script must call MoonBase.outdoors(self)."""
    return P(id, kind, x, z, yaw, y=rn(ground(x, z) + y), **k)


def hatch(id, at, w=1.1, h=2.1): return {"id": id, "kind": "gap", "at": at, "width": w, "height": h}
def door(id, at, w=0.95, h=2.1, mat=ORANGE): return {"id": id, "kind": "door", "at": at, "width": w, "height": h, "material": mat}
def port(id, at, w=0.9, h=0.7, sill=1.2): return {"id": id, "kind": "window", "at": at, "width": w, "height": h, "sill": sill}
