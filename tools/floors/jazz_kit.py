"""What the parts of the jazz club share when they are laid out: materials, lamps and paper.

  from jazz_kit import *      (which brings in all of floor_kit too)
"""
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from floor_kit import *

# In the club. Textures here are fixed to the world: for things that stand still.
WALL, CREAM, CEILING, CARPET = "jazz_wall", "jazz_cream", "jazz_ceiling", "jazz_carpet"
VELVET, LEATHER, WOOD, LACQUER, PARQUET = "jazz_velvet", "jazz_leather", "jazz_wood", "jazz_lacquer", "hotel_parquet"
COPPER, BRASS = "jazz_copper", "brass"
# Behind it.
BRICK, GREEN, NIGHT, BOARDS, CHECKER = "jazz_brick", "jazz_green", "jazz_night_wall", "haunted_boards", "plant_checker"
# The same for anything that moves or is made in a script.
VELVET_LOOSE, WOOD_LOOSE = "jazz_velvet_loose", "jazz_wood_loose"
COPPER_PAINT, BRASS_PAINT, NICKEL, IRON = "#c77a55 r0.3 m0.9", "#b8924e r0.32 m0.9", "#c9c8c4 r0.25 m1", "#2b2a2b r0.55 m0.6"
NAVY, CORAL, IVORY, BLACK, OXHIDE = "#18203f r0.6", "#d9694f r0.55", "#e6dabd r0.6", "#0e0d10 r0.2", "#8a4330 r0.5"
SHADE = "#ff9a78 g1.6" # A coral lampshade, lit.
LAMP, BULB, MOON, STAGE = "#ffb98a", "#ffd9a0", "#8fa3cf", "#ffc9a4" # Colors of light: table lamps, bare bulbs, dusk, the stage.


_prop = prop


def prop(boxes=None, *more, **k):
    """A prop, made cheap to draw: thin rods get few sides, and merged props get plainer versions for far away."""
    made = _prop([_thin(q) for q in boxes or []], *more, **k)
    if made.get("merge"):
        made = {"merge": True, "lods": True, **made}
    return made


def _thin(q):
    if q.get("shape") != "cylinder" or q["size"][0] != q["size"][2] or q["size"][0] > 0.14:
        return q
    r, h = q["size"][0] / 2, q["size"][1]
    return {**{a: c for a, c in q.items()}, "shape": "lathe", "points": [[0, 0], [rn(r), 0], [rn(r), h], [0, h]], "sides": 8 if r < 0.012 else 12 if r < 0.05 else 18}


_sizes = {}


def shaped(part, x=0, y=0, z=0, yaw=0, scale=1.0, turn=None, file="jazz_things", hung=False, lean=False):
    """A part of a model from tools/assets/jazz_things.py, merged with a prop's boxes. Its foot is at y. If it is
    `hung`, its top is. With `lean`, its middle is, for one that `turn` tips over."""
    if file not in _sizes:
        model = json.loads((R / f"art/models/{file}/{file}.gltf").read_text())
        spots = {n["name"]: model["accessors"][model["meshes"][n["mesh"]]["primitives"][0]["attributes"]["POSITION"]] for n in model["nodes"] if "mesh" in n}
        _sizes[file] = {name: [spot["max"][0] - spot["min"][0], spot["max"][1], spot["max"][2] - spot["min"][2]] for name, spot in spots.items()}
    size = [round(v * scale, 5) for v in _sizes[file][part]]
    made = {"shape": "model", "scene": f"res://art/models/{file}/{file}.gltf", "only": part, "size": size, "at": [rn(x), rn(y - size[1] * (1 if hung else 0.5 if lean else 0)), rn(z)], "material": "none", "solid": False}
    if yaw or turn:
        made["turn"] = turn or [0, yaw, 0]
    return made


def worn(part, *at, **k):
    """The same for clothes, hats and shoes."""
    return shaped(part, *at, file="jazz_wear", **k)


def cafe_chair(seat=None):
    """A bentwood chair facing +Z, its seat 0.45 high, with a cushion of the material `seat` or none."""
    pad = [lathe([[0.18, 0], [0.188, 0.012], [0.182, 0.028], [0.15, 0.04], [0, 0.045]], 0, 0.446, 0, seat, sides=26)] if seat else []
    return [shaped("Frame", file="jazz_bentwood"), *pad]


def glow(id, x, z, y=2.3, e=0.8, r=6.0, c=LAMP, rep=None):
    """Baked light from a lamp, a bulb or a sign that a prop shows. It costs nothing to draw."""
    return Lt(id, x, z, y, (0.15, 0.15), e, r, c, panel=False, rep=rep)


def paper(id, x, z, yaw, y, text, **k):
    """Something to read: `text` is "<file>/<id>" in data/documents."""
    return P(id, "document", x, z, yaw, y, text=text, **k)


def letters(id, x, z, yaw, y, text, height=0.2, material=COPPER_PAINT, font="deco", depth=0.02, spacing=0.06):
    """Raised letters on a wall."""
    return P(id, "jazz_letters", x, z, yaw, y, text=text, height=height, material=material, spacing=spacing, depth=depth, font=font)
