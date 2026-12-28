"""Colors, materials and small parts that every area of the hospital shares.

  from hospital_kit import *     # also everything in tools/floor_kit.py
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from floor_kit import *
from floor_kit import lathe as _lathe

H = 3.5
LEVEL = 39
WALL, WALL_TALL = "hospital_wall", "hospital_wall_tall"  # Tile to 1.4 m with plaster above; white tile to 2.2 m.
LINO, HEX, TILE, PLASTER = "hospital_lino", "hospital_hex", "hospital_tile", "hospital_plaster"
BIRCH, OAK = "hospital_birch", "hospital_oak"  # Everywhere; only in the old operating theater.
ENAMEL = "#ece9de r0.22"
ENAMEL_WORN = "#dcd6c4 r0.4"
COBALT = "#17307f r0.22"
COBALT_GLASS = "#1b3fb0 r0.08 a0.75"
CREAM = "#e6d9b8 r0.45"
OXBLOOD = "#5a1a14 r0.45"
LEATHER = "#4c1712 r0.5"  # Seats.
STEEL = "#b9bcbc r0.28 m0.85"
BRASS = "#b58a3e r0.32 m0.85"
IRON = "#23211f r0.55 m0.3"
RUBBER = "#1c1a19 r0.8"
LINEN = "#e9e5d8 r0.95"
PAPER = "#ece4cc r0.9"
GLASS = "glass"
OPAL = "#fff0d0 r0.3 g1.4"  # A lit lamp globe. Pair it with a baked light in LIGHTS.
FLAT = [90, 0, 0]  # Turns a cylinder to face the front.
WARM, DAYLIGHT, RED = "#ffd9a0", "#e8f0ff", "#ff3018"


def lathe(pts, *args, **named):
    """floor_kit's lathe, with the outline turned round where it would be inside out."""
    up = sum((a[0] + c[0]) * (c[1] - a[1]) for a, c in zip(pts, pts[1:]))
    return _lathe(pts if up >= 0 else pts[::-1], *args, **named)


def globe(x, y, z, drop=.5, size=.34):
    """An opal globe on a rod from a ceiling at height y."""
    return [cyl(.12, .03, x, y - .03, z, STEEL), cyl(.018, drop, x, y - drop, z, STEEL),
            cyl(size * .4, .05, x, y - drop - .03, z, STEEL), sph(size, size * .92, size, x, y - drop - size * .9, z, OPAL)]


def view(name, x, z, yaw, pitch=-6, y=1.67, **more):
    return {"name": f"hospital_{name}", "level": LEVEL, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **more}


def seat(x, y, z, yaw=None, w=.5, d=.8):
    o = {"at": [x, y, z], "size": [w, 1.0, d]}
    if yaw:
        o["yaw"] = yaw
    return o


# Models ---------------------------------------------------------------------------
from made_things import bent, carton, extent, file_box, made, nearest_cover, standing_book, stored, whole


def cloth(name, *at, **more):
    """Something from tools/hospital/clothes.py. Coats hang from their origin, and folded things stand on it."""
    return made(name, *at, kit="hospital_clothes", **more)


def folds(names, x, y, z, wide, yaw=0, askew=2.5):
    """Folded linen in a pile, the first at the bottom, all `wide` across. The folded edges face +Z."""
    parts = []
    for i, name in enumerate(names):
        size = extent(name, "hospital_clothes")
        scale = wide / size[0]
        parts += cloth(name, x, y, z, yaw + askew * math.sin(i * 2.3 + x * 9), scale)
        y += size[1] * scale * .97
    return parts
