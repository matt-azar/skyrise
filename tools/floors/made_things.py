"""Places things from the files that tools/blender/clay.py packs among a prop's boxes.

  from made_things import made, extent
  q += made("coat_white", 0, 1.7, .1, kit="hospital_clothes")
"""
import json
import math
from pathlib import Path

from floor_kit import b

MODELS = {}  # Each kit's named things: the nodes of one thing, and the lowest and highest point of each.


def _nodes(kit):
    """A file with a node for each finish of a thing: `coat` and `coat__2`. See tools/blender/clay.py."""
    if kit not in MODELS:
        folder = Path(__file__).resolve().parents[2] / "art/models" / kit
        path = next(folder.glob(kit + ".gl*[bf]"))
        data = path.read_bytes()
        file = json.loads(data[20:20 + int.from_bytes(data[12:16], "little")] if path.suffix == ".glb" else data)
        found = {}
        for node in file["nodes"]:
            if "mesh" in node:
                spots = file["accessors"][file["meshes"][node["mesh"]]["primitives"][0]["attributes"]["POSITION"]]
                found.setdefault(node["name"].split("__")[0], []).append((node["name"], spots["min"], spots["max"]))
        MODELS[kit] = (f"res://art/models/{kit}/{path.name}", found)
    return MODELS[kit]


def extent(name, kit="hospital_things"):
    """The width, height and depth of a thing."""
    parts = _nodes(kit)[1][name]
    return [max(p[2][i] for p in parts) - min(p[1][i] for p in parts) for i in range(3)]


def made(name, x, y, z, yaw=0, scale=1.0, tip=None, kit="hospital_things"):
    """A made thing among a prop's boxes, with its origin at x, y, z. `tip` leans it, in degrees about x and z.
    The prop shape `model` takes its size from the highest point, and turns about the middle of that."""
    scene, found = _nodes(kit)
    parts = []
    for node, low, high in found[name]:
        tall = high[1] * scale
        wide = max(high[0] - low[0], high[2] - low[2]) * scale
        turn, dx, dy, dz = None, 0, 0, 0
        if tip:
            turn = [tip[0], yaw, tip[1]]
            a, b_, c = (math.radians(q) for q in turn)
            # Where the middle goes when the foot stays: about z, then x, then y.
            ux, uy, uz = -math.sin(c) * tall / 2, math.cos(c) * tall / 2, 0
            uy, uz = uy * math.cos(a), uy * math.sin(a)
            dx, dy, dz = ux * math.cos(b_) + uz * math.sin(b_), uy - tall / 2, uz * math.cos(b_) - ux * math.sin(b_)
        elif yaw:
            turn = [0, yaw, 0]
        parts.append({**b(wide, tall, wide, x + dx, y + dy, z + dz, "none", turn=turn, shape="model", scene=scene, only=node), "size": [round(wide, 5), round(tall, 6), round(wide, 5)]})
    return parts


# --- Stock from tools/assets/store_things.py, stretched to the room it fills

KRAFT = ("carton_label", "carton_print", "carton_plain", "carton_folded")
COVERS = ("brown", "green", "red", "blue", "buff", "gray")


def stored(name, w, h, d, x, y, z, yaw=0, kit="store_things"):
    """A thing stretched to w by h by d, its foot at x, y, z. Good for a third more or less than its own size."""
    scene, found = _nodes(kit)
    parts = found[name]
    low = [min(p[1][i] for p in parts) for i in range(3)]
    high = [max(p[2][i] for p in parts) for i in range(3)]
    # What hangs below its own origin, such as a towel over a rail, is h from top to bottom.
    by = [w / (high[0] - low[0]), h / (high[1] - low[1] if low[1] < -.02 else high[1]), d / (high[2] - low[2])]
    made_ = []
    for node, a, c in parts:
        size = [round((c[i] - a[i]) * by[i], 5) for i in range(3)]
        # The middle of what is turned is the thing's own origin, so nothing moves sideways.
        made_.append({**b(1, 1, 1, x, y, z, "none", turn=[0, yaw, 0] if yaw else None, shape="model", scene=scene, only=node, fit=[round(k, 5) for k in by]), "size": size})
    return made_


def carton(w, h, d, x, y, z, yaw=0, tone=None, seed=None):
    """A packed carton of any size: brown card, or `white`, `gray` or `rust`. Boxes that are long from front to back are turned."""
    pick = int(abs(x * 71 + y * 37 + z * 13 + w * 97)) if seed is None else seed
    name = f"carton_{tone}" if tone else KRAFT[pick % (4 if h > .15 else 3)]
    if d > w * 1.15:
        return stored(name, d, h, w, x, y, z, yaw + (90 if pick % 2 else -90))
    return stored(name, w, h, d, x, y, z, yaw)


def file_box(w, h, d, x, y, z, yaw=0, tone="tan"):
    """A box for papers with a lid: tan, green, brown, gray or rust. Its card faces +Z."""
    return stored("file_" + tone, w, h, d, x, y, z, yaw)


def standing_book(w, h, d, x, y, z, cover="brown", look="bands", yaw=0):
    """A closed book with its spine to +Z. `look` is bands, plain or lying, and a lying book is w long."""
    return stored(f"book_{cover}_{look}", w, h, d, x, y, z, yaw)


_CLOTHS = {"brown": "4a3022", "green": "1f3f33", "red": "6a231b", "blue": "26374c", "buff": "8f7c54", "gray": "5c6061"}


def nearest_cover(paint):
    """The binding most like a paint such as "#8a2a20 r0.6"."""
    parts = lambda hexed: [int(hexed[i:i + 2], 16) for i in (0, 2, 4)]
    aim = parts(paint.lstrip("#"))
    far = lambda name: sum(((a - c) - sum(aim) / 6 + sum(parts(_CLOTHS[name])) / 6) ** 2 + (a - c) ** 2 / 4 for a, c in zip(aim, parts(_CLOTHS[name])))
    return min(_CLOTHS, key=far)


def parcel(w, h, d, x, y, z, yaw=0, tone=None):
    """A parcel in paper tied with string: brown, tan or gray."""
    tone = tone or ("brown", "tan", "gray")[int(abs(x * 71 + y * 37 + z * 13 + w * 97)) % 3]
    if d > w * 1.15:
        return stored("parcel_" + tone, d, h, w, x, y, z, yaw + 90)
    return stored("parcel_" + tone, w, h, d, x, y, z, yaw)


def seat(name, x=0, y=0, z=0, yaw=0, size=None):
    """A chair, a bench or a couch from tools/assets/seat_things.py. It is only seen: give it a `hit` as well."""
    return stored(name, *(size or extent(name, "seat_things")), x, y, z, yaw, kit="seat_things")


def bent(points, steps=4):
    """A path for `tube` with its corners eased, as Shapes.bent does: a lamp's neck, a hose."""
    path = []
    for i in range(len(points) - 1):
        before, a, c, after = points[max(i - 1, 0)], points[i], points[i + 1], points[min(i + 2, len(points) - 1)]
        for k in range(steps):
            t = k / steps
            path.append([round(.5 * (2 * q + (r - p) * t + (2 * p - 5 * q + 4 * r - u) * t * t + (3 * q - p - 3 * r + u) * t ** 3), 5) for p, q, r, u in zip(before, a, c, after)])
    return path + [list(points[-1])]


def fair(outline, steps=4):
    """An outline for `lathe` with its curves eased, where a round thing is seen from close by."""
    return [[max(0, p[0]), p[1]] for p in bent([[r, y, 0] for r, y in outline], steps)]
