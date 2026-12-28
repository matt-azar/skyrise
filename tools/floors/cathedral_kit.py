"""What the parts of the cathedral share when they are laid out: sizes, materials, colors and helpers.

  from cathedral_kit import *      (which brings in all of floor_kit too)

The plan is in docs/cathedral.md. Heights in the data count from the storey's own floor.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from floor_kit import *

FLOOR = "cathedral"
# Storeys: levels 75 to 79
CRYPT, NAVE, GALLERIES, CLERESTORY, ROOF = 0, 1, 2, 3, 4
LIFT = [0.0, 4.0, 9.0, 13.4, 18.4] # How high each storey's floor is above the crypt's
CEILING = [3.7, 4.75, 4.1, 4.7, 5.4]

# The great vessel, in meters. Heights here count from the nave's floor.
MIDDLE = 8.15 # The nave's middle line is z = 8.15
NORTH_LINE, SOUTH_LINE = 4.9, 11.4 # The rows of piers
PIERS = [-13.3, -9.5, -5.7, -1.9, 1.9, 5.7, 9.5] # x of the nave's piers. The last is at the crossing.
CROSS_WEST, CROSS_EAST = 9.5, 15.3 # The transept's rows of piers, and the crossing's corners
TRANSEPT_LINES = [4.9, 0.92, -3.06, -7.04, -11.02, -15.0] # z of the transept's piers
BAY, LOFT_BAY, CROSS_HALF, CHOIR_BAY, TRANSEPT_BAY = 3.8, 3.35, 2.9, 4.7, 3.98
HALF, AISLE, WALL = 3.02, 3.5, 0.5 # Half the nave between its walls, an aisle, and how thick the walls are
PIER, CROSS_PIER = 0.33, 0.46
ARCADE_SPRING, ARCADE_RISE = 2.7, 1.95
GALLERY, PASSAGE = LIFT[2] - LIFT[1], LIFT[3] - LIFT[1] # 5.0 and 9.4
TRI_HALF, TRI_AT, TRI_SPRING, TRI_RISE = 0.62, 0.78, 7.0, 1.0
VAULT_SPRING, VAULT_RISE, WALL_TOP = 9.6, 4.25, 14.25
CLERE_HALF, CLERE_SILL, CLERE_SPRING, CLERE_RISE = 1.36, 9.95, 11.0, 2.15
# Windows: half the width, sill, springing, rise. The first from the nave's floor, the second from the gallery's.
AISLE_WINDOW = (0.95, 1.5, 3.1, 1.35)
TRI_WINDOW = (0.8, 1.0, 2.4, 1.1)
EAST_WINDOW = (2.55, 3.2, 8.6, 4.2)
NORTH_WINDOW = (2.1, 6.3, 9.6, 3.6)
ROSE = (11.0, 2.25) # Its middle's height, and its radius

# Materials fixed to the world. On anything that moves, use the same name with _loose where there is one.
ASHLAR, CARVED, ROUGH = "cathedral_ashlar", "cathedral_carved", "cathedral_crypt" # Walls, moldings and carving, the crypt
CHECKER, FLAGS, BOARDS = "cathedral_checker", "cathedral_flags", "cathedral_boards" # Floors: nave, everywhere else in stone, wood
OAK, PLASTER, COBALT = "cathedral_oak", "cathedral_plaster", "cathedral_cobalt" # Stalls and doors, small rooms, the accent
OAK_LOOSE, CARVED_LOOSE, COBALT_LOOSE = "cathedral_oak_loose", "cathedral_carved_loose", "cathedral_cobalt_loose"
IRON_MAT, LEAD = "cathedral_iron", "cathedral_lead"
# Flat paint for small parts
IRON, BRASS, GILT, BRONZE = "#25272a r0.55 m0.7", "#a8843f r0.32 m0.9", "#c79a45 r0.35 m0.9", "#5e4a2e r0.45 m0.8"
WAX, PAPER, LINEN, SLATE = "#e8dcbd r0.55", "#dccfae r0.9", "#d9d3c4 r0.95", "#4b5058 r0.8"
DARKOAK, PALEOAK, LEATHER = "#33231a r0.6", "#8a6a45 r0.7", "#4a2c1e r0.6"
BLUE, RUBY, GREEN, AMBER = "#1f3f94 r0.5", "#7d1d2a r0.5", "#2c5c46 r0.6", "#b07a28 r0.5" # The glass's colors, for paint
FLAME = "#ffc477 g3"
# Colors of light
CANDLE, DUSK, STAINED = "#ffb56b", "#8fa8d8", "#5f7fe0" # Candles, plain windows and the open sky, the blue glass


_prop = prop


def prop(boxes=None, *more, **k):
    """A prop, made cheap to draw: thin rods get few sides, and merged props get plainer versions for far away."""
    made = _prop([_thin(q) for q in boxes or []], *more, **k)
    if all(q["material"] == "none" and q.get("shape") != "model" for q in boxes or []):
        made.pop("merge", None)
        made.pop("lods", None)
    if made.get("merge"):
        made = {"merge": True, "lods": True, **made}
    return made


def _thin(q):
    if q.get("shape") != "cylinder" or q["size"][0] != q["size"][2] or q["size"][0] > 0.14:
        return q
    r, h = q["size"][0] / 2, q["size"][1]
    return {**{a: c for a, c in q.items()}, "shape": "lathe", "points": [[0, 0], [rn(r), 0], [rn(r), h], [0, h]], "sides": 8 if r < 0.012 else 12 if r < 0.05 else 18}


def cut(name, x=0, y=0, z=0, yaw=0, **k):
    """A model from tools/cathedral, for a prop's `models`."""
    return {**model("cathedral", x, y, z, yaw, **k), "scene": f"res://art/models/cathedral/{name}.glb"}


def made_of(name, x=0, y=0, z=0, yaw=0, only=None, turn=None, scale=None):
    """A model from tools/cathedral/things.py, for a prop's `models`."""
    return {**model(name, x, y, z, yaw, scale, [only] if only else None, turn), "scene": f"res://art/models/cathedral_things/{name}.glb"}


LYING = {"Cob": (.21, .115, .21), "Farmhouse": (.25, .105, .17), "Hung": (.3, .22, .1)}
def lying(file, only, x, y, z, yaw=0, k=1.0, turn=None):
    """One of those among a prop's boxes, so that many cost little to draw. `k` is how large."""
    w, h, d = LYING[only]
    return b(w * k, h * k, d * k, x, y, z, "none", turn=turn or ([0, yaw, 0] if yaw else None), solid=False, shape="model", scene=f"res://art/models/cathedral_things/{file}.glb", only=only)


BOOKS = {"Red": (.15, .032, .2), "Blue": (.14, .028, .19), "Ochre": (.13, .025, .17), "Green": (.13, .034, .2), "Oxblood": (.125, .03, .18), "Brown": (.15, .042, .23), "Sage": (.16, .022, .22), "Plum": (.14, .03, .21)}
def closed(name, x, y, z, yaw=0, turn=None):
    """A closed book from the library's, lying down with its spine to -X."""
    w, h, d = BOOKS[name]
    return b(w, h, d, x, y, z, "none", turn=turn or ([0, yaw, 0] if yaw else None), solid=False, shape="model", scene="res://art/models/lib_things/books.glb", only=name)


def standing(names, x, y, z):
    """Books side by side from x on, spines to +Z."""
    made = []
    for name in names:
        w, h, d = BOOKS[name]
        made.append(b(h, d, w, x + h / 2, y, z, "none", solid=False, shape="model", scene="res://art/models/lib_things/books.glb", only="Stand" + name))
        x += h + .0015
    return made


def open_book(x, y, z, yaw=0, turn=None, scale=None):
    """A book lying open, with old pages, from tools/cathedral/engine_models.py. `y` is what it lies on."""
    return {**model("cathedral_book", x, y, z, yaw, scale, turn=turn), "scene": "res://art/models/cathedral_engine/book.glb"}


# --- Books for the pews and desks, from tools/cathedral/book_models.py. A book lies with its spine to -X and its head to -Z.

PRINTED = {"HymnBlue": (.132, .0272, .192), "HymnRed": (.132, .0272, .192), "HymnGreen": (.132, .0262, .192), "PrayerBlack": (.104, .0222, .152), "PrayerTan": (.108, .0242, .158), "Bible": (.158, .0442, .225), "Anthems": (.176, .0172, .244)}


def printed(name, middle, tilt=0.0, yaw=0.0):
    """One of them round its middle, turned by `yaw` on a surface that is then tilted by `tilt` about X."""
    w, h, d = PRINTED[name]
    a, c = math.radians(tilt), math.radians(yaw)
    # The angles as Godot takes them, around y, then x, then z.
    turn = [math.degrees(math.asin(max(-1, min(1, math.sin(a) * math.cos(c))))), math.degrees(math.atan2(math.sin(c), math.cos(a) * math.cos(c))), math.degrees(math.atan2(math.sin(a) * math.sin(c), math.cos(a)))]
    x, y, z = middle
    return b(w, h, d, x, y - h / 2, z, "none", turn=[rn(t) for t in turn], solid=False, shape="model", scene="res://art/models/cathedral_books/cathedral_books.glb", only=name)


def laid(name, x, y, z, yaw=0.0):
    """Lying flat at height `y`."""
    return printed(name, (x, y + PRINTED[name][1] / 2, z), 0, yaw)


def on_slope(board, tilt, u, v, up=0.0):
    """A place on a sloping board, given as size and `at` in the way of `b`: `u` along X and `v` down the slope from its middle, `up` off its face."""
    (_, h, _), (x, y, z), a = board[0:3], board[3:6], math.radians(tilt)
    up += h / 2
    return x + u, y + h / 2 + up * math.cos(a) - v * math.sin(a), z + up * math.sin(a) + v * math.cos(a)


def rested(name, board, tilt, u, v, yaw=0.0):
    """Lying on a sloping board."""
    return printed(name, on_slope(board, tilt, u, v, PRINTED[name][1] / 2 + .0004), tilt, yaw)


def lip(board, tilt, wide, mat, way=1, high=.022, deep=.016):
    """The strip along a sloping board's low edge that keeps books from sliding off. `way` is where that edge is, +Z or -Z."""
    x, y, z = on_slope(board, tilt, 0, way * (board[2] / 2 - deep / 2 + .002), high / 2 - .004)
    return b(wide, high, deep, x, y - high / 2, z, mat, turn=[tilt, 0, 0])


FITTINGS = "res://art/models/cathedral_books/fittings.glb" # From the same file
FITTED = {"panel": (.23, .56, .024), "twin": (.44, .60, .016)}


def carved(only, half, high, x, y, z, turn=0):
    """A traceried panel against a board whose face is at `z`, `half` as wide as it is and `high`, turned about the upright axis."""
    w, h, d = FITTED[only]
    return b(half * 2, high, d, x, y, z, "none", turn=[0, turn, 0] if turn else None, solid=False, shape="model", scene=FITTINGS, only=only, fit=[rn(half * 2 / w), rn(high / h), 1])


def recess(half, high, x, y, z, turn=0, dark="cathedral_oak_dark"):
    """A traceried arch over darker wood, on a face that looks toward `turn`."""
    a = math.radians(turn)
    return [prism(pointed_outline(half * .9, high * .63, high * .34, 0, 4), .004, x + math.sin(a) * .002, y + high * .01, z + math.cos(a) * .002, dark, turn=[0, turn, 0]), carved("panel", half, high, x + math.sin(a) * .001, y, z + math.cos(a) * .001, turn)]


def fitting(only, x=0, y=0, z=0, yaw=0, turn=None):
    """Another of its parts, for a prop's `models`."""
    return {**model("cathedral_books", x, y, z, yaw, only=[only], turn=turn), "scene": FITTINGS}


def shelved(name, x, y, front):
    """Standing on a shelf from `x` on, with its back out to +Z at `front`."""
    w, h, d = PRINTED[name]
    return b(w, h, d, x + h / 2, y + d / 2 - h / 2, front - w / 2, "none", turn=[90, 90, 0], solid=False, shape="model", scene="res://art/models/cathedral_books/cathedral_books.glb", only=name)


def racked(name, x, y, back, askew=0.0, lean=7.0):
    """Standing on a shelf at `y`, leaning on a board whose face is at z = `back`, its front cover to -Z."""
    w, h, d = PRINTED[name]
    a, t = math.radians(lean), math.radians(abs(askew))
    middle = y + (d / 2 * math.cos(t) + w / 2 * math.sin(t)) * math.cos(a) + h / 2 * math.sin(a)
    return printed(name, (x, middle, back - h / 2 * math.cos(a) - d / 2 * math.sin(a) - .001), lean - 90, 180 + askew)


def glow(id, x, z, y=2.4, e=1.0, r=7.0, c=CANDLE, storey=0, rep=None):
    """Baked light from candles, a lamp or a window. It costs nothing once the floor is baked."""
    return {**Lt(id, x, z, y, (0.2, 0.2), e, r, c, panel=False, rep=rep), **({"storey": storey} if storey else {})}


def paper(id, x, z, yaw, y, text, storey=0, **k):
    """Something to read: `text` is "<file>/<id>" in data/documents."""
    return {**P(id, "document", x, z, yaw, y, text=text, **k), **({"storey": storey} if storey else {})}


def carve(id, x, z, yaw, y, text, height=0.12, storey=0, material="#4a4238 r0.9", spacing=0.08, depth=0.006, font="serif_bold"):
    """Letters cut in stone or, with GILT, laid on it."""
    return {**P(id, "cathedral_letters", x, z, yaw, y, text=text, height=height, material=material, spacing=spacing, depth=depth, font=font), **({"storey": storey} if storey else {})}


def ngon(radius, sides, turn=0.0):
    return [[radius * math.cos(2 * math.pi * i / sides + turn), radius * math.sin(2 * math.pi * i / sides + turn)] for i in range(sides)]


def pointed_outline(half, spring, rise, sill=0.0, steps=8, x=0.0):
    """An arched outline for a prism: a panel, a niche's back, a door."""
    c = (rise * rise - half * half) / (2 * half)
    r, last = half + c, math.atan2(rise, c)
    right = [[r * math.cos(last * i / steps) - c, spring + r * math.sin(last * i / steps)] for i in range(steps + 1)]
    return [[x + half, sill]] + [[x + q[0], q[1]] for q in right] + [[x - q[0], q[1]] for q in right[-2::-1]] + [[x - half, sill]]
