"""What the parts of Cloud Pier share when they are laid out: colors, and the stalls every game and stand is built from.

  from pier_kit import *      (which brings in all of floor_kit too)
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from floor_kit import *

# Materials. Keep to these, so that the pier looks like one place. Everything has been left
# to the weather for sixty years: big surfaces use the peeling and rusted textures, and flat
# paint, for small parts, is chalky and faded.
WALL = {c: f"pier_wall_{c}" for c in ("cream", "teal", "coral", "butter", "navy")} # Peeling boards
RUSTY = {c: f"pier_iron_{c}" for c in ("cream", "teal", "coral", "iron")} # Rusting painted iron
CAR = {c: f"pier_car_{c}" for c in ("cream", "teal", "coral", "iron")} # The same for anything that moves
CANVAS = {c: f"pier_canvas_{c}" for c in ("red", "teal", "navy")} # Stained awnings
CREAM, CORAL, TEAL = "#cfc0a0 r0.8", "#a8503f r0.75", "#4b7f79 r0.75"
BUTTER, NAVY, RUST = "#c9a05a r0.75", "#2a3752 r0.8", "#7a4027 r0.95"
GOLD, IRON, DARK = "#a8874a r0.6 m0.55", "#3a3a3a r0.8 m0.4", "#1a1715 r0.95"
WOOD = "#7d7264 r0.9"
BULB = "#ffc478 g2.4"
WARM, ROSE, SEA = "#ffc58a", "#ff9a7c", "#9fd8d2" # Colors of light.
PIERS = 4.0 # From one storey's floor to the next.


DEAD_BULB = "#3a342c r0.4"


def bulbs(x0, x1, y, z, gap=0.16):
    """A still row of bulbs that is part of a prop. PierBulbs is for ones that chase."""
    n = max(1, round((x1 - x0) / gap))
    return [sph(0.045, 0.045, 0.045, x0 + (x1 - x0) * i / n, y, z, DEAD_BULB if (i * 7 + n) % 11 in (0, 3, 4) else BULB, sides=6) for i in range(n + 1)]


def scallops(width, y, z, colors, drop=0.2, wide=0.25):
    """The hanging edge of an awning: rounded flaps in turn colors."""
    n = max(2, round(width / wide))
    w = width / n
    return [prism([[-w / 2, drop], [w / 2, drop], *[[a, b] for a, b in arc(0, w / 2 if drop > w / 2 else drop, w / 2, 0, -180, 8)]], 0.012,
                  -width / 2 + w * (i + 0.5), y - drop, z, colors[i % len(colors)]) for i in range(n)]


def booth(width, depth, stripe="red", wall=WALL["cream"], counter=0.95, back=True, sides=True, tall=3.0):
    """A midway stall. Its origin is under the middle of the counter's front, and it faces +Z with
    the inside at -Z. The counter is 0.45 m deep. The player stands outside."""
    a, c = (CORAL if stripe == "red" else TEAL if stripe == "teal" else NAVY), "#cdc0a4 r0.95"
    w = width / 2
    parts = [
        s(width, counter - 0.06, 0.08, 0, 0, -0.04, "pier_wall_cream"), # Front
        s(width + 0.06, 0.06, 0.47, 0, counter - 0.06, -0.22, WOOD, r=0.015), # Counter
        b(width, 0.09, 0.02, 0, 0, 0.01, a), b(width, 0.05, 0.02, 0, counter - 0.13, 0.01, a),
        b(width + 0.1, 0.03, 1.0, 0, tall - 0.36, 0.05, f"pier_canvas_{stripe}", turn=[18, 0, 0]), # Awning
        b(width + 0.04, 0.3, 0.05, 0, tall - 0.3, -0.42, wall),
        b(width + 0.12, 0.05, 0.12, 0, tall, -0.42, GOLD),
        *scallops(width + 0.1, tall - 0.48, 0.53, [a, c]),
        *bulbs(-w + 0.1, w - 0.1, tall - 0.54, 0.45, 0.22),
        s(width, 0.05, depth, 0, tall - 0.02, -depth / 2 - 0.4, DARK),
    ]
    for x in (-w + 0.05, w - 0.05):
        parts += [s(0.09, tall - counter, 0.09, x, counter, -0.12, a, r=0.02), sph(0.13, 0.13, 0.13, x, tall + 0.05, -0.42, GOLD, sides=10)]
    if sides:
        parts += [s(0.05, tall, depth, x, 0, -depth / 2 - 0.4 + 0.35, wall) for x in (-w, w)]
    if back:
        parts.append(s(width, tall, 0.05, 0, 0, -depth, wall))
    return parts


def gate(width=1.0, color=RUSTY["teal"]):
    """A low gate in a ride's fence, with bulbs over it, to stand in front of. Faces +Z."""
    w = width / 2
    parts = [s(0.1, 1.1, 0.1, x, 0, 0, CREAM, r=0.02) for x in (-w, w)] + [sph(0.14, 0.14, 0.14, x, 1.1, 0, GOLD, sides=10) for x in (-w, w)]
    parts += [s(width - 0.1, 0.06, 0.05, 0, 0.95, 0, color), b(width - 0.1, 0.06, 0.05, 0, 0.12, 0, color)]
    n = max(3, round(width / 0.14))
    return parts + [b(0.03, 0.8, 0.03, -w + width * (i + 0.5) / n, 0.16, 0, color) for i in range(n)]


def fence(length, color=RUSTY["teal"]):
    """A straight piece of the low fence around a ride, along X."""
    n = max(2, round(length / 0.16))
    parts = [s(length, 0.06, 0.05, 0, 0.95, 0, color), b(length, 0.05, 0.05, 0, 0.12, 0, color), hit(length, 1.05, 0.06, 0, 0, 0)]
    parts += [b(0.025, 0.78, 0.025, -length / 2 + length * (i + 0.5) / n, 0.17, 0, color) for i in range(n)]
    posts = max(1, round(length / 1.6))
    for i in range(posts + 1):
        x = -length / 2 + length * i / posts
        parts += [b(0.08, 1.06, 0.08, x, 0, 0, CREAM, r=0.015), sph(0.11, 0.11, 0.11, x, 1.06, 0, GOLD, sides=8)]
    return parts


def sign(id, x, z, yaw, y, text, width, height, storey=0, **k):
    """A PierSign: k can be small, board, ink, font, bulbs, chase, letters, both_sides."""
    return {**P(id, "pier_sign", x, z, yaw, y, text=text, width=width, height=height, **k), **({"storey": storey} if storey else {})}


def string(id, x, z, y, to, storey=0, **k):
    """Bulbs on a wire from a hook at x, y, z to another `to` = [x, y, z] away. k can be sag, gap, color."""
    return {**P(id, "pier_string", x, z, 0, y, to=to, **k), **({"storey": storey} if storey else {})}
