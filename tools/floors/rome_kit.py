"""What the parts of the Julius Caesar floor share when they are laid out: colors and stonework.

  from rome_kit import *      (which brings in all of floor_kit too)
"""
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from floor_kit import *
from made_things import made, stored, bent


def soft(name, x=0, y=0, z=0, yaw=0):
    """A mattress, cover or cushion of tools/assets/soft_things.py. It lies along x with its head at +x."""
    return made(name, x, y, z, yaw, kit="soft_things")

# Materials. Keep to these, so that every level looks like one place.
RED, OCHRE, LIME = "rome_red", "rome_ochre", "rome_cream" # Plaster walls. Red below, lime or ochre above.
PAVING, EARTH, GRASS, MOSAIC, SLABS = "rome_paving", "rome_earth", "rome_grass", "rome_mosaic", "rome_marble_floor" # Floors
MARBLE, BLOCKS, ROOF, TIMBER = "rome_marble", "rome_blocks", "rome_roof", "rome_timber" # Fixed to the world: for still things.
CARVED, PLANK, LOG = "rome_marble_carved", "rome_timber_moving", "rome_bark" # The same for anything small or moving.
CANVAS, CRIMSON = "rome_canvas", "rome_crimson" # Cloth. Crimson is the accent: use a little of it, where it matters.
SKY, HORIZON = "rome_sky", "rome_horizon"
BRONZE, GOLD, IRON = "#7a5a30 r0.42 m0.85", "#b8923f r0.35 m0.9", "#34322f r0.6 m0.6"
CLAY, WAX, INK = "#a5613c r0.85", "#8a2a20 r0.4", "#1b1613 r0.9"
WOOD, DARKWOOD, STRAW = PLANK, "rome_oak", "#b79a5c r0.95"
FIRE, MOON, DUSK = "#ffae62", "#a9bfe6", "#8fa3cf" # Colors of light: flames, windows, the open sky.
STOREY = 4.0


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


FINDS = {}
for _kit in ("rome_pots", "rome_food"): # See tools/rome/finds.py. Each find's kit, and how large it is.
    _file = json.loads((Path(__file__).resolve().parents[2] / "art" / "models" / _kit / f"{_kit}.gltf").read_text())
    for _node in _file["nodes"]:
        _spots = _file["accessors"][_file["meshes"][_node["mesh"]]["primitives"][0]["attributes"]["POSITION"]]
        FINDS[_node["name"]] = (_kit, [_h - _l for _l, _h in zip(_spots["min"], _spots["max"])])


def find(name, x, y, z, yaw=0, scale=1.0, tip=None, solid=False):
    """A scanned pot, loaf or fruit, to use among a prop's boxes. It stands on y. `tip` (degrees about x and z)
    leans it about its middle. All finds of a kit in one prop are drawn as one thing."""
    kit, size = FINDS[name]
    w, h, d = (q * scale for q in size)
    turn = [tip[0], yaw, tip[1]] if tip else [0, yaw, 0] if yaw else None
    return b(max(w, d), h, max(w, d), x, y, z, "none", turn=turn, solid=solid, shape="model", scene=f"res://art/models/{kit}/{kit}.gltf", only=name)


def thing(name, x, y, z, yaw=0, scale=1.0, tip=None):
    """A thing from tools/rome/things.py, such as a saddle or an awning, with its origin at x, y, z."""
    return made(name, x, y, z, yaw, scale, tip, "rome_things")


def linen(name, x, y, z, yaw=0, scale=1.0):
    """Folded cloth, 0.36 by 0.26: fold_linen, fold_cream, fold_red, fold_blanket and others of tools/hospital/clothes.py."""
    return made(name, x, y, z, yaw, scale, None, "hospital_clothes")


def heap(names, count, x, y, z, w, d, seed=1, scale=1.0, layers=2):
    """Fruit, onions or loaves piled on y, inside w by d. Each layer lies in the hollows of the one below."""
    dice = random.Random(seed)
    wide = max(max(FINDS[n][1][0], FINDS[n][1][2]) for n in names) * scale * 0.94
    high = max(FINDS[n][1][1] for n in names) * scale
    parts = []
    for layer in range(layers):
        nx, nz = max(1, int(w / wide) - layer), max(1, int(d / wide) - layer)
        spots = [((i - (nx - 1) / 2) * w / max(nx, w / wide), (j - (nz - 1) / 2) * d / max(nz, d / wide)) for i in range(nx) for j in range(nz)]
        dice.shuffle(spots)
        for i, (px, pz) in enumerate(spots[:count - len(parts)]):
            parts.append(find(names[(i * 5 + layer) % len(names)], x + px + dice.uniform(-0.06, 0.06) * wide, y + layer * high * 0.68, z + pz + dice.uniform(-0.06, 0.06) * wide, dice.uniform(0, 360), scale * dice.uniform(0.9, 1.0), (dice.uniform(-28, 28), dice.uniform(-28, 28))))
    return parts


def ngon(radius, sides, flute=0.0):
    """An outline for a prism: a circle, or a fluted column's section."""
    n = sides * (2 if flute else 1)
    return [[(radius - (flute if i % 2 else 0)) * math.cos(2 * math.pi * i / n), (radius - (flute if i % 2 else 0)) * math.sin(2 * math.pi * i / n)] for i in range(n)]


def column(height, r=0.22, mat=MARBLE, low=0.0, x=0, z=0):
    """A plain Roman column with a base and a round capital. `low` paints the bottom red to that height."""
    parts = [s(r * 2.9, 0.1, r * 2.9, x, 0, z, mat),
             lathe([[0, 0], [r * 1.35, 0], [r * 1.4, 0.04], [r * 1.3, 0.08], [r * 1.12, 0.1], [r * 1.2, 0.14], [r * 1.02, 0.18], [r, 0.2], [r * 0.99, height * 0.4], [r * 0.86, height - 0.3],
                    [r * 0.95, height - 0.28], [r * 0.95, height - 0.25], [r * 0.87, height - 0.24], [r * 0.9, height - 0.19], [r * 1.3, height - 0.1], [0, height - 0.1]], x, 0.0, z, mat, sides=20, solid=True),
             b(r * 2.8, 0.1, r * 2.8, x, height - 0.1, z, mat)]
    if low:
        parts.append(lathe([[r * 1.012, 0], [r * 1.012, low]], x, 0.2, z, "#7c2f25 r0.7", sides=20))
    return parts


def plinth(w, h, d, mat=MARBLE):
    """A stone block to stand a statue on. Its top is at h."""
    return [s(w, h, d, 0, 0, 0, mat), b(w + 0.12, 0.12, d + 0.12, 0, 0, 0, mat, r=0.02), b(w + 0.1, 0.07, d + 0.1, 0, h - 0.07, 0, mat, r=0.015)]


def statue(figure, plinth_height=0.5, scale=1.0, wide=1.3):
    """A veiled marble figure on a plinth, as a prop. Figures: standing, orator, grieving, seated.
    Their faces are always covered: Caesar's bust (marble_bust_01) is the only face on the floor."""
    tall = {"seated": 1.42}.get(figure, 1.8) * scale
    boxes = plinth(wide * scale, plinth_height, wide * scale) + [hit(0.7 * scale, tall, 0.7 * scale, 0, plinth_height, 0)]
    if figure == "seated":
        boxes += [s(0.8 * scale, 0.44 * scale, 0.62 * scale, 0, plinth_height, -0.06 * scale, CARVED)]
    return prop(boxes, models=[{"scene": f"res://art/models/rome_{figure}/rome_{figure}.glb", "at": [0, rn(plinth_height), 0], **({"scale": scale} if scale != 1 else {})}])


def torch(id, x, z, yaw, y=1.95, storey=0):
    """A torch on a wall bracket, out of reach. Its light belongs in the floor's lights, where it gets baked."""
    return {**P(id, "rome_torch", x, z, yaw, y), **({"storey": storey} if storey else {})}


def glow(id, x, z, y=2.3, e=1.0, r=6.5, c=FIRE, storey=0, rep=None):
    """The baked light of a torch or a lamp."""
    return {**Lt(id, x, z, y, (0.15, 0.15), e, r, c, panel=False, rep=rep), **({"storey": storey} if storey else {})}


def carve(id, x, z, yaw, y, text, height=0.12, storey=0, material="#5b2119 r0.6", spacing=0.08, depth=0.006):
    """Letters cut in stone and painted red, or bronze ones. Capitals, V for U on public buildings."""
    return {**P(id, "rome_letters", x, z, yaw, y, text=text, height=height, material=material, spacing=spacing, depth=depth, font="serif_bold"), **({"storey": storey} if storey else {})}


def paper(id, x, z, yaw, y, text, storey=0, **k):
    """Something to read: `text` is "<file>/<id>" in data/documents."""
    return {**P(id, "document", x, z, yaw, y, text=text, **k), **({"storey": storey} if storey else {})}
