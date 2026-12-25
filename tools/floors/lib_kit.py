"""What the parts of the Lanthorn Library share when they are laid out: materials, colors, heights and bookcases.

  from lib_kit import *      (which brings in all of floor_kit too)
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from floor_kit import *

LOW, HIGH = 0, 1 # Storeys: levels 28 and 29. Heights in the data count from the storey's own floor.
LIFT = 4.4

# Materials fixed to the world. On anything that moves, use the same name with _loose.
OAK, OAK_DARK, PARQUET = "lib_oak", "lib_oak_dark", "lib_parquet"
STONE, FLOOR, PLASTER, BRICK = "lib_stone", "lib_floor", "lib_plaster", "lib_brick"
CARPET, LEATHER, IRON, GLASS_FLOOR, BRASS = "lib_carpet", "lib_leather", "lib_iron", "lib_glass", "lib_brass"
# Flat paint for small parts
LAPIS, LAPIS_DARK, VERDIGRIS = "#22355c r0.5", "#141f38 r0.6", "#5c7f73 r0.6 m0.3"
GILT, GILT_FLAT, BLACK = "#c39a4a r0.35 m0.85", "#b08c46 r0.6", "#1b1a19 r0.6"
PAPER, CARD, CREAM = "#e4d9bd r0.95", "#d9c9a0 r0.95", "#cfc4a8 r0.8"
WOOD_FLAT, WOOD_DARK = "#8a6238 r0.65", "#4a3220 r0.65"
LAMP_GLASS, GLOW, FLAME = "#3f66c4 r0.2 g0.9", "#ffd9a0 g2.6", "#ffb45e g3"
# Light
LAMPLIGHT, DUSK, COLD = "#ffcf94", "#8fb0d8", "#c9d8ee" # Lamps, the windows, the stacks' bulbs

BAY = 1.2 # The width of one bay of a LibCase
SHELF_FIRST, SHELF_STEP = 0.16, 0.36


def door(id, at, w=0.95, h=2.1, mat="lib_oak_loose"): return {"id": id, "kind": "door", "at": at, "width": w, "height": h, "material": mat}
def window(id, at, w=1.1, h=1.3, sill=0.9): return {**gap(id, at, w, h), "kind": "window", "sill": sill}


def case(bays, shelves, depth=0.34, wood=OAK, dark=OAK_DARK, cornice=True, rail_at=None, base=0.0, sides=1, **k):
    """A bookcase for LibCase: its back at z = -depth/2, books facing +Z. Give the copy on the floor the same
    `bays` and `shelves` in its `set`. `rail_at` adds a brass rail for a ladder at that height."""
    wide, top = bays * BAY, base + SHELF_FIRST + shelves * SHELF_STEP
    deep = depth * sides
    q = [hit(wide + 0.06, top + 0.1, deep, 0, 0, 0), b(wide, top, 0.02, 0, 0, 0 if sides == 2 else -depth / 2 + 0.01, dark), b(wide + 0.08, base + 0.12, deep + 0.03, 0, 0, 0, dark, r=0.008)]
    for i in range(bays + 1):
        q.append(b(0.05, top, deep, (i - bays / 2) * BAY, 0, 0, wood))
    for i in range(shelves):
        q.append(b(wide, 0.025, deep - 0.02, 0, base + SHELF_FIRST - 0.025 + i * SHELF_STEP, 0, wood))
    q.append(b(wide + 0.05, 0.05, deep, 0, top, 0, wood))
    if cornice:
        q += [b(wide + 0.12, 0.05, deep + 0.07, 0, top + 0.05, 0, wood, r=0.012), b(wide + 0.2, 0.06, deep + 0.14, 0, top + 0.1, 0, dark, r=0.02)]
    if rail_at:
        q += [tube([[-wide / 2, rail_at, depth / 2 + 0.08], [wide / 2, rail_at, depth / 2 + 0.08]], 0.014, BRASS)]
        q += [tube([[(i - bays / 2) * BAY, rail_at, depth / 2 - 0.01], [(i - bays / 2) * BAY, rail_at, depth / 2 + 0.08]], 0.01, BRASS, sides=6) for i in range(bays + 1)]
    return prop(q, script="lib/core_case", **k)


def shelf_height(shelf, base=0.0): return base + SHELF_FIRST + shelf * SHELF_STEP
def glow(id, x, z, y, e=1.0, r=6, c=LAMPLIGHT, rep=None): return Lt(id, x, z, y, (0.2, 0.2), e, r, c, panel=False, rep=rep)
