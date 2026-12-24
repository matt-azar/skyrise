"""What the parts of the Comet Diner and Drive-In, level 57, share when they are laid out.

  from diner_kit import *      (which brings in all of floor_kit too)

See docs/diner.md for the look, the plan and the rules.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from floor_kit import *

LEVEL = 57
# Paint. Turquoise and cream are everywhere, cherry is the accent, butter is the light.
TURQUOISE, CREAM, CHERRY, BUTTER = "#3fb5ac r0.35", "#f1e7d0 r0.45", "#c4202b r0.3", "#f3cf6b r0.4"
STEEL, INK, WHITE = "#c3c8cb r0.28 m0.9", "#17191d r0.6", "#f4f1e8 r0.4"
VINYL, VINYL_CREAM = "#b81f2b r0.32", "#efe4cb r0.36" # Seats
FORMICA = "#e9e4d4 r0.25"
# Tubes that glow. They light nothing: put one soft light from the floor's data beside a group of them.
NEON_PINK, NEON_BLUE, NEON_RED, NEON_WHITE = "#ff5fa2 r0.3 g3", "#4fe0ff r0.3 g3", "#ff3a30 r0.3 g3", "#fff0d8 r0.3 g2.6"
# Colors of light
WARM, COOL, PINK, AQUA = "#ffdca8", "#bcd4ff", "#ff8fc0", "#7fe6e6"
# Materials in art/materials
STAINLESS, CHECKER, TILE, GRAVEL, ASPHALT, SKY = "diner_stainless", "diner_checker", "diner_tile", "diner_gravel", "diner_asphalt", "diner_sky"
CEILING, WALL = "diner_ceiling", "diner_wall"
OPEN, INSIDE = 7.6, 3.2 # Ceilings out of doors and indoors


def glow(id, x, z, y=2.4, e=1.0, r=6.0, c=WARM, rep=None):
    """A soft light with nothing to see, for beside a lamp or a neon sign. It gets baked."""
    return Lt(id, x, z, y, (0.15, 0.15), e, r, c, panel=False, rep=rep)


def paper(id, x, z, yaw, y, text, **k):
    """Something to read: `text` is "<file>/<id>" in data/documents."""
    return P(id, "document", x, z, yaw, y, text=text, **k)


def view(name, x, z, yaw, pitch=-5, y=1.67, **k):
    return {"name": "diner_" + name, "level": LEVEL, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **k}
