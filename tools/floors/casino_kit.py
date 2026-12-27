"""What the parts of the Desert Comet share when they are laid out: colors, signs and small shapes.

  from casino_kit import *      (which brings in all of floor_kit too)
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from floor_kit import *

# Materials. Keep to these, so that the casino looks like one place, opened in 1962.
CARPET, CARPET_TEAL, CEILING, PAPER = "casino_carpet", "casino_carpet_teal", "casino_ceiling", "casino_paper"
FELT = {c: f"casino_felt_{c}" for c in ("green", "teal", "red", "night")}
WALNUT, TERRAZZO, CHROME, BRASS = "walnut", "terrazzo", "chrome", "pent_brass"
CORAL, TANGERINE, GOLD = "#c8452f r0.45", "#dd7a2c r0.45", "#d9a441 r0.35 m0.6"
TURQUOISE, TEAL, CREAM = "#2fa39b r0.45", "#12595c r0.55", "#ecdcb6 r0.6"
NIGHT, PLUM, INK = "#0f1830 r0.7", "#3a1730 r0.6", "#17130f r0.6"
VINYL = {"red": "#8e2630 r0.35", "teal": "#1a6a6b r0.35", "cream": "#ddceb0 r0.4"} # Seats
BULB, NEON_RED, NEON_BLUE, NEON_GOLD = "#ffc978 g2.4", "#ff4a38 g2.6", "#4fe3e0 g2.4", "#ffb23a g2.6" # Glow only
WARM, ROSE, SEA, DUSK = "#ffc88a", "#ff8f78", "#8fe0da", "#8f9cff" # Colors of light
STOREY = 4.0


_sizes = {}


def shaped(part, x=0, y=0, z=0, yaw=0, scale=1.0, file="casino_things", turn=None):
    """A part of the model from tools/assets/casino_things.py, or another file of single parts, merged with a prop's
    boxes. Its foot is at y."""
    if file not in _sizes:
        model = json.loads((R / f"art/models/{file}/{file}.gltf").read_text())
        spots = {n["name"]: model["accessors"][model["meshes"][n["mesh"]]["primitives"][0]["attributes"]["POSITION"]] for n in model["nodes"] if "mesh" in n}
        _sizes[file] = {name: [spot["max"][0] - spot["min"][0], spot["max"][1], spot["max"][2] - spot["min"][2]] for name, spot in spots.items()}
    made = {"shape": "model", "scene": f"res://art/models/{file}/{file}.gltf", "only": part, "size": [round(v * scale, 5) for v in _sizes[file][part]], "at": [rn(x), rn(y), rn(z)], "material": "none", "solid": False}
    return {**made, "turn": turn or [0, yaw, 0]} if yaw or turn else made


def starburst(radius, depth, x, y, z, mat, points=8, waist=0.16, turn=None):
    """A flat eight-pointed star, the casino's mark, standing on its lowest point at y and facing +Z."""
    shape = []
    for i in range(points * 2):
        r = radius * ((1 if i % 4 == 0 else 0.58) if i % 2 == 0 else waist)
        a = math.pi * i / points + math.pi / 2
        shape.append([r * math.cos(a), r * math.sin(a) + radius])
    return prism(shape, depth, x, y, z, mat, turn=turn)


def sign(id, x, z, yaw, y, text, width, height, storey=0, **k):
    """A CasinoSign. k can be small, style ("bulbs", "neon", "plain"), board, ink, font, chase, both_sides, letters."""
    return {**P(id, "casino_sign", x, z, yaw, y, text=text, width=width, height=height, **k), **({"storey": storey} if storey else {})}


def splayed_legs(w, d, h, mat=WALNUT, foot=BRASS, splay=7):
    """Four tapered legs of the period, for a table or cabinet w by d."""
    parts = []
    for sx in (-1, 1):
        for sz in (-1, 1):
            x, z = sx * (w / 2 - 0.07), sz * (d / 2 - 0.07)
            parts += [tube([[x, h, z], [x + sx * 0.05, 0.05, z + sz * 0.05]], 0.018, mat, sides=6), cyl(0.028, 0.05, x + sx * 0.053, 0, z + sz * 0.053, foot)]
    return parts
