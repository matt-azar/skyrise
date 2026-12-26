"""More for tint_kit: paints with a gray texture that many models share, for merging.

    from stock_kit import *

    board = box([0.4, 0.02, 0.2])
    grain(board, "#6b4727")                       # wood
    grain(seat, "#7a3f1f", "leather", 0.45)       # also cloth, velvet, rope, tweed, canvas
    steel(rod), brass(horn), tint(cap, "#1a1816", 0.4)

Colors and soft shadow stay in the points, and the gray pictures are art/textures/basement_things, which
tools/assets/freight_finds.py draws. Finishes are rounded, so a model comes out as three or four surfaces.
"""
import json

from PIL import Image

from tint_kit import *
import tint_kit

SHARED = "basement_things"
BRASS, STEEL, IRON, BLACK = "#b08a44", "#b4b6b8", "#3a3a3c", "#1a1816"
_gains: dict = {}
_plain_textures = kit._textures


def _gain(cloth: str) -> float:
    """The pictures are gray. This makes their average as bright as the paint alone."""
    if cloth not in _gains:
        picture = Image.open(ROOT / f"art/textures/{SHARED}/{cloth}.webp").convert("L").resize((16, 16))
        values = [kit._linear(v / 255) for v in picture.getdata()]
        _gains[cloth] = len(values) / sum(values)
    return _gains[cloth]


def grain(things, color, cloth: str = "wood", rough: float = 0.5, tile: float = 0.25, metal: float = 0.0, fit: str = "box"):
    for thing in things if isinstance(things, list) else [things]:
        tint(thing, color, rough, metal)
        by = _gain(cloth)
        for v in thing.data.attributes["tint"].data:
            v.vector = [min(1.0, c * by) for c in v.vector]
        paint(thing, "#fffffe", rough, metal, fit=fit, tile=tile)
        thing.data.materials.clear()
        thing.data.materials.append(_surface(cloth, rough, metal))
    return things


def _surface(cloth: str, rough: float, metal: float):
    name = f"{cloth}_r{round_(rough * 100)}_m{round_(metal * 100)}"
    surface = bpy.data.materials.get(name)
    if surface is None:
        surface = bpy.data.materials.new(name)
        surface["cloth"] = cloth
        surface["key"] = name
        surface.use_nodes = True
        shader = surface.node_tree.nodes["Principled BSDF"]
        shader.inputs["Base Color"].default_value = (1, 1, 1, 1)
        shader.inputs["Roughness"].default_value = rough
        shader.inputs["Metallic"].default_value = metal
        surface.use_backface_culling = True
    return surface


def _textures(path) -> None:
    _plain_textures(path)
    model = json.loads(path.read_text())
    cloths = {m.name: m.get("cloth") for m in bpy.data.materials}
    images = model.setdefault("images", [])
    for surface in model.get("materials", []):
        cloth = cloths.get(surface["name"])
        if cloth:
            uri = f"../../textures/{SHARED}/{cloth}.webp"
            if uri not in [i["uri"] for i in images]:
                images.append({"uri": uri, "mimeType": "image/webp"})
            surface["pbrMetallicRoughness"]["baseColorTexture"] = {"index": [i["uri"] for i in images].index(uri)}
    if images:
        model["textures"] = [{"source": i, "sampler": 0} for i in range(len(images))]
        model["samplers"] = [{"magFilter": 9729, "minFilter": 9987, "wrapS": 10497, "wrapT": 10497}]
    else:
        model.pop("images")
    path.write_text(json.dumps(model, separators=(",", ":")))


kit._textures = _textures


def box(size, at=(0, 0, 0), round: float = 0.004, steps: int = 1, turn=(0, 0, 0)):
    """As in shape_kit, but its edges are cut off once unless told otherwise, which is enough for small things."""
    return kit.box(size, at, round, steps, turn)


def many(things, paint_with, *args, **more) -> list:
    return [paint_with(thing, *args, **more) for thing in things]


def steel(thing, color: str = STEEL, rough: float = 0.35):
    return tint(thing, color, rough, 0.85)


def brass(thing, color: str = BRASS, rough: float = 0.35):
    return tint(thing, color, rough, 0.85)


def iron(thing, color: str = IRON, rough: float = 0.5):
    return tint(thing, color, rough, 0.0)


def screw(at, turn=(0, 0, 0), size: float = 0.005, color: str = STEEL):
    """A slotted screw head, facing up before turning."""
    head = lathe([[0, 0], [size, 0], [size * 0.95, size * 0.35], [size * 0.55, size * 0.55], [0, size * 0.6]], sides=8)
    return steel(place(head, at, turn), color)


def bolt(at, turn=(0, 0, 0), size: float = 0.012, color: str = IRON, rough: float = 0.5):
    head = cylinder(size, size * 0.8, round=size * 0.15, sides=6)
    return tint(place(head, at, turn), color, rough, 0.0)


def ring(radius: float, thick: float, at=(0, 0, 0), turn=(0, 0, 0), sides: int = 20, around: int = 6):
    path = [(radius * math.cos(math.tau * i / sides), 0, radius * math.sin(math.tau * i / sides)) for i in range(sides)]
    return place(tube(path, thick, around, closed=True, steps=1), at, turn)


def worn(color, edge, grain_size: float = 0.06, seed: float = 0.0, low: float = 0.55, high: float = 0.8):
    """Paint with paler or darker patches."""
    return lambda p, n: mix(color, edge, ease(low, high, speck(p, grain_size, seed)))
