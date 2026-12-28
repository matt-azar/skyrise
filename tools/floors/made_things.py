"""Places things from the files that tools/blender/clay.py packs among a prop's boxes.

  from made_things import made, extent
  q += made("coat_white", 0, 1.7, .1, kit="hospital_clothes")
"""
import json
import math
from pathlib import Path

from floor_kit import b, tube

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


def fixed(name, x, y, z, turn=None, scale=1.0, kit="works_things"):
    """A thing at its own size times `scale`, with its origin at x, y, z, turned any way about that origin.
    For things that hang below or before their origin, which `made` can't size."""
    scene, found = _nodes(kit)
    s = list(scale) if isinstance(scale, (list, tuple)) else [scale] * 3
    a, b_, c = (math.radians(q) for q in (turn or (0, 0, 0)))
    parts = []
    for node, low, high in found[name]:
        size = [round((high[i] - low[i]) * s[i], 5) for i in range(3)]
        # A part turns about the middle of its box, half its height above where its origin goes.
        half = size[1] / 2
        px, py, pz = 0.0, -half, 0.0
        px, py = px * math.cos(c) - py * math.sin(c), px * math.sin(c) + py * math.cos(c)
        py, pz = py * math.cos(a) - pz * math.sin(a), py * math.sin(a) + pz * math.cos(a)
        px, pz = px * math.cos(b_) + pz * math.sin(b_), pz * math.cos(b_) - px * math.sin(b_)
        parts.append({**b(1, 1, 1, x - px, y - py - half, z - pz, "none", turn=list(turn) if turn else None, shape="model", scene=scene, only=node, fit=s), "size": size})
    return parts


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
    """A closed book with its spine to +Z. `look` is bands, plain or lying, and a lying book is w long.
    x and z are its middle."""
    if look == "lying": # The lying ones begin at their own origin.
        x, z = x - w / 2 * math.cos(math.radians(yaw)), z + w / 2 * math.sin(math.radians(yaw))
    return stored(f"book_{cover}_{look}", w, h, d, x, y, z, yaw)


_CLOTHS = {"brown": "4a3022", "green": "1f3f33", "red": "6a231b", "blue": "26374c", "buff": "8f7c54", "gray": "5c6061"}


_BINDINGS = {"book_red": "red", "book_green": "green", "book_tan": "buff"} # Materials in art/materials


def nearest_cover(paint):
    """The binding most like a paint such as "#8a2a20 r0.6"."""
    if paint in _BINDINGS:
        return _BINDINGS[paint]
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


def bound(parts, yaw=0, only=None):
    """Puts bound books where a list of boxes has plain blocks for them, and leaves the rest. Spines face +Z, or as
    `yaw` turns them. Strips that marked a block's title are dropped. `only(part)` can leave blocks out."""
    kept, books, rooms = [], [], []
    for part in parts:
        w, h, d = part["size"]
        turn = part.get("turn") or [0, 0, 0]
        plain = part.get("shape", "box") == "box" and not part.get("solid", True) and (part["material"].startswith("#") or part["material"] in _BINDINGS) and " g" not in part["material"] and (only is None or only(part))
        standing = plain and .1 <= h <= .42 and min(w, d) <= .085 and .07 <= max(w, d) <= .3 and min(w, d) >= .008
        lying = plain and .008 <= h <= .085 and .1 <= w <= .42 and .1 <= d <= .42
        if not (standing or lying):
            kept.append(part)
            continue
        x, y, z = part["at"]
        cover = nearest_cover(part["material"].split()[0])
        look = "lying" if lying else ("bands", "bands", "plain")[len(books) % 3]
        if lying:
            made_ = standing_book(max(w, d), h, min(w, d), x, y, z, cover, look, turn[1] + (90 if d > w else 0))
        else:
            sides = w > d # Thin from front to back: it stands with its spine to the side.
            made_ = standing_book(min(w, d), h, max(w, d), x, y, z, cover, look, turn[1] + (90 if sides and not yaw else yaw))
            if turn[0] or turn[2]:
                for one in made_: # Boxes lean about their middles, as models do.
                    one["turn"] = [turn[0], (one.get("turn") or [0, 0, 0])[1], turn[2]]
        rooms.append((x - w / 2 - .008, x + w / 2 + .008, y - .004, y + h + .004, z - d / 2 - .008, z + d / 2 + .008))
        books += made_
    inside = lambda q: any(r[0] <= q["at"][0] - q["size"][0] / 2 and q["at"][0] + q["size"][0] / 2 <= r[1] and r[2] <= q["at"][1] and q["at"][1] + q["size"][1] <= r[3] and r[4] <= q["at"][2] - q["size"][2] / 2 and q["at"][2] + q["size"][2] / 2 <= r[5] for r in rooms)
    return [q for q in kept if q.get("solid") or q["material"] == "none" or not inside(q)] + books


# --- Things from tools/assets/evening_things.py

EVENING = "evening_things"


def turned_thing(name, w, h, d, x, y, z, turn, kit=EVENING):
    """A thing stretched to w by h by d and turned about its middle, as a box is. Its foot was at x, y, z before the turn."""
    parts = stored(name, w, h, d, x, y, z, kit=kit)
    for part in parts:
        part["size"][1] = round(h, 5) # All parts turn about one place.
        part["turn"] = list(turn)
    return parts


def oak_barrel(r, high, x=0, y=0, z=0, yaw=0, open_top=False):
    """A barrel on its foot, r at its widest."""
    return stored("barrel_open" if open_top else "barrel", 2 * r, high, 2 * r, x, y, z, yaw, kit=EVENING)


def lying_barrel(r, long, x, y, z, along="z", roll=0):
    """A barrel on its side with its middle at x, y, z, along x or z."""
    return turned_thing("barrel", 2 * r, long, 2 * r, x, y - long / 2, z, [90, 0, roll] if along == "z" else [roll, 0, 90])


def evening(name, x=0, y=0, z=0, yaw=0, scale=1.0, tip=None):
    return made(name, x, y, z, yaw, scale, tip, kit=EVENING)


def umbrella(color, x, y, z, yaw=0, lean=0, scale=1.0):
    """A furled umbrella (black, green or red) standing on its tip at x, y, z, 0.91 high. Its handle hooks toward `yaw`."""
    scene = f"res://art/models/basement_umbrella_{color}/basement_umbrella_{color}.gltf"
    tall, half = .1 * scale, .44 * scale
    a, c = math.radians(yaw), math.radians(lean)
    at = [x - math.sin(c) * half * math.cos(a), y + math.cos(c) * half - tall / 2, z + math.sin(c) * half * math.sin(a)]
    cloth = [{**b(tall, tall, tall, *at, "none", turn=[0, yaw, 90 + lean], shape="model", scene=scene, only=f"basement_umbrella_{color}"), "size": [round(tall, 5)] * 3}]

    def way(t, side=0.0):
        """A point `t` along the shaft of the model, `side` toward the open end of its hook."""
        t, side = (t + .44) * scale, side * scale
        return [x - math.sin(c) * t * math.cos(a) + side * math.sin(a), y + math.cos(c) * t, z + math.sin(c) * t * math.sin(a) + side * math.cos(a)]

    hook = [way(*p) for p in ((.28,), (.4,), (.432, .006), (.452, .024), (.458, .045), (.45, .068), (.428, .08), (.4, .082))]
    return cloth + [tube([way(-.44), way(-.34)], .007 * scale, "#8b8d90 r0.35 m0.9", sides=6), tube([way(.22), way(.3)], .007 * scale, "#8b8d90 r0.35 m0.9", sides=6),
                    tube(hook, .011 * scale, "#4a2c18 r0.4", sides=8)]


def pillow(w, h, d, x, y, z, yaw=0):
    """A slept-on pillow with its underside at y."""
    return stored("Pillow", w, h, d, x, y + h / 2, z, yaw, kit="haunted_cushions")


def whole(spec, *names):
    """The generator keeps only the first surface of a model shape. This moves these parts of a prop
    to its models, which keep every surface."""
    keep = []
    for part in spec["boxes"]:
        if part.get("shape") != "model" or part["only"] not in names:
            keep.append(part)
            continue
        kit = part["scene"].split("/")[-2]
        _, found = _nodes(kit)
        high = next(q[2] for q in found[part["only"].split("__")[0]] if q[0] == part["only"])
        scale = part["size"][1] / high[1]
        turn = part.get("turn", [0, 0, 0])
        a, b_, c = (math.radians(q) for q in turn)
        # A shape turns about its middle, and a model about its origin. Turns go about z, then x, then y.
        def turned(x, y, z):
            x, y = x * math.cos(c) - y * math.sin(c), x * math.sin(c) + y * math.cos(c)
            y, z = y * math.cos(a) - z * math.sin(a), y * math.sin(a) + z * math.cos(a)
            return x * math.cos(b_) + z * math.sin(b_), y, z * math.cos(b_) - x * math.sin(b_)
        half = part["size"][1] / 2
        moved = turned(0, -half, 0)
        own = turned(*[q * scale for q in _offset(kit, part["only"])])
        at = [round(part["at"][0] + moved[0] - own[0], 5), round(part["at"][1] + half + moved[1] - own[1], 5),
              round(part["at"][2] + moved[2] - own[2], 5)]
        spec.setdefault("models", []).append({"scene": part["scene"], "at": at, "turn": turn,
                                              "scale": round(scale, 5), "only": [part["only"]]})
    spec["boxes"] = keep
    return spec


def _offset(kit, name):
    """Where a node stands in its file."""
    path = next((Path(__file__).resolve().parents[2] / "art/models" / kit).glob(kit + ".gl*[bf]"))
    data = path.read_bytes()
    if path.suffix == ".glb":
        data = data[20:20 + int.from_bytes(data[12:16], "little")]
    return next(n for n in json.loads(data)["nodes"] if n.get("name") == name).get("translation", [0, 0, 0])
