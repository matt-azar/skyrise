"""The cloister and the chapter house, on level 76. Run cathedral.py, not this.

The cloister is a Mary garden: herbs and flowers with old names from her, in clipped beds round her statue, with
a well, a sundial and the hives whose wax goes into the altar candles. The chapter house has forty stone seats
round one pillar, with Cranach's Christ and the twelve apostles over the south ones and a crucifix over the oak
screen. Its east end, behind the screen, is the sacristy, where vestments, plate and altar bread are kept.
Stonework comes from tools/cathedral/cloister_stone.py, furniture and plate from cloister_things.py, plants from
cloister_garden.py and pictures from cloister_art.py. Scans are fitted by cloister_finds.py. What moves is in
game/props/cathedral/cloister_*.gd.
"""
import random

from cathedral_kit import *

AT = 1 # The storey
SCRIPT = "cathedral/cloister_"

# The cloister. Lines are the middles of the arcades: west, east, north, south.
FACES = (-19.85, -12.4, -14.85, 1.2) # Of the walls: west, east, north, south
GARTH = (-17.95, -14.2, -13.0, -0.9)
BAYS = (8, 3)
WAYS = {"west": [2], "east": [2], "north": [], "south": [1]}
LOW = 0.5 # Height of the wall under the arches
AXIS = -16.075 # The garden's path, north to south
CROSS = GARTH[2] + 2.5 * (GARTH[3] - GARTH[2]) / 8 # z of the path from the stairs, -9.22

# The chapter house and its sacristy
CHAPTER = (-7.9, 3.32, -14.85, -5.1) # west, east, north, south
SCREEN = 3.36
SCREEN_WAY = (-9.95, -8.45)
PILLAR, FAN = (-2.3, -10.0), 4.5
STATUE, WELL = -6.75, -11.4 # z of what stands on the garden's axis
SEAT, SEAT_DEEP = 0.8, 0.46
STALLS = [(13, False, -2.4, -14.844, 0), (4, False, -7.894, -7.45, 90), (4, False, -7.894, -12.55, 90), (13, False, -2.4, -5.106, 180), (3, True, 3.32, -12.2, -90), (3, True, 3.32, -6.95, -90)]

STEEL, SILVER, TIN = "#93908a r0.4 m0.6", "#c9c4b8 r0.3 m0.55", "#9b978e r0.48 m0.5"
SOIL, CLAYPOT = "#2b211a r1", "#9a5b3c r0.85"
STRAW, STRAW_DARK = "#b8924e r0.95", "#a07c3f r0.95"
ENAMEL = "#1d3a86 r0.35"


def scan(name, x=0, y=0, z=0, yaw=0, k=None, **more):
    """A scan that find_model.py fetched for this area, or for another with its whole name."""
    name = name if name.startswith("cathedral_") else f"cathedral_cloister_{name}"
    return {**model(name, x, y, z, yaw, k, **more), "scene": f"res://art/models/{name}/{name}.gltf"}


def places():
    """The middle of every seat in the chapter house, as [x, z, yaw], in the order of their names: sunwise from the west door."""
    result = []
    for count, _, x, z, yaw in (STALLS[2], STALLS[0], STALLS[4], STALLS[5], STALLS[3], STALLS[1]):
        a = math.radians(yaw)
        for i in range(count):
            t = (i - (count - 1) / 2) * SEAT
            result.append((x + math.cos(a) * t + math.sin(a) * SEAT_DEEP / 2, z - math.sin(a) * t + math.cos(a) * SEAT_DEEP / 2, yaw))
    return result


def look(boxes=None, prompt="Look", at=(0, 0.2, 0), size=(0.3, 0.4, 0.3), lines=(), noise="", **k):
    """A thing with a few words to say about itself."""
    made = prop(boxes, script=SCRIPT + "look", **k)
    LOOKS[identity(made)] = {"prompt": prompt, "at": list(at), "area": list(size), "lines": list(lines), **({"noise": noise} if noise else {})}
    return made


LOOKS, identity = {}, id


def flame(x, y, z, tall=0.05):
    r = tall * 0.2
    return lathe([[0, 0], [r, tall * 0.25], [r * 0.8, tall * 0.5], [0, tall]], x, y, z, FLAME, 8)


def candle(x, y, z, tall=0.16, r=0.014):
    return [lathe([[0, 0], [r, 0], [r, tall], [r * 0.6, tall + 0.004], [0, tall]], x, y, z, WAX, 10), cyl(0.003, 0.014, x, y + tall, z, "#1c1916 r1"), flame(x, y + tall + 0.008, z, 0.045)]


def turned(tall, r, x, y, z, mat=OAK, sides=12):
    """A turned leg."""
    return lathe([[r * 0.8, 0], [r, tall * 0.04], [r * 0.6, tall * 0.09], [r, tall * 0.16], [r * 0.72, tall * 0.35], [r * 0.6, tall * 0.62], [r, tall * 0.7], [r * 0.7, tall * 0.76], [r, tall * 0.8], [r, tall]], x, y, z, mat, sides)


def table(w, d, h, mat=OAK, top=0.045):
    q = [s(w, top, d, 0, h - top, 0, mat, r=0.01), b(w - 0.14, 0.09, 0.03, 0, h - top - 0.09, d / 2 - 0.07, mat), b(w - 0.14, 0.09, 0.03, 0, h - top - 0.09, -d / 2 + 0.07, mat), hit(w - 0.1, h - 0.05, d - 0.1, 0, 0, 0)]
    q += [turned(h - top, 0.04, x, 0, z, mat) for x in (-w / 2 + 0.08, w / 2 - 0.08) for z in (-d / 2 + 0.08, d / 2 - 0.08)]
    return q + [b(0.04, 0.05, d - 0.16, x, 0.12, 0, mat) for x in (-w / 2 + 0.08, w / 2 - 0.08)] + [b(w - 0.16, 0.05, 0.04, 0, 0.12, 0, mat)]


# --- The cloister ---------------------------------------------------------------------------------

def walks():
    w, e, n, s_ = GARTH
    long, short = (s_ - n) / BAYS[0], (e - w) / BAYS[1]
    q = []
    def run(a, c, across, line, each, ways): # The low walls stop the player, the columns too.
        start = a
        for i in ways:
            q.extend(piece(start, a + i * each + 0.13, across, line))
            start = a + (i + 1) * each - 0.13
        q.extend(piece(start, c, across, line))
    def piece(a, c, across, line):
        size, at = ((0.3, LOW, c - a), (line, 0, (a + c) / 2)) if across else ((c - a, LOW, 0.3), ((a + c) / 2, 0, line))
        return [hit(*size, *at)]
    run(n, s_, True, w, long, WAYS["west"]); run(n, s_, True, e, long, WAYS["east"]); run(w, e, False, n, short, WAYS["north"]); run(w, e, False, s_, short, WAYS["south"])
    for i in range(BAYS[0] + 1):
        q += [hit(0.24, 2.0, 0.24, x, 0, n + i * long) for x in (w, e)]
    for i in range(1, BAYS[1]):
        q += [hit(0.24, 2.0, 0.24, w + i * short, 0, z) for z in (n, s_)]
    # Places to sit on the low walls, looking into the garden.
    seats = [{"at": [w, LOW, rn(n + (i + 0.5) * long)], "yaw": 90, "size": [0.6, 0.8, 0.6]} for i in (4, 5)] + [{"at": [e, LOW, rn(n + (i + 0.5) * long)], "yaw": -90, "size": [0.6, 0.8, 0.6]} for i in (4, 5)]
    seats += [{"at": [rn(w + 0.5 * short), LOW, n], "yaw": 0, "size": [0.7, 0.8, 0.5]}]
    return prop(q, models=[cut("cloister_walks"), cut("cloister_roof")], seats=seats)


BEDS = [("rosemary", -1, 0), ("mantle", 1, 0), ("lavender", -1, 1), ("bedstraw", 1, 1), ("lily", -1, 2), ("marigold", 1, 2)]
bed_at = lambda side, row: (AXIS + side * 1.13, -1.86 - row * 1.32)


def lawn():
    w, e, n, s_ = [q + o for q, o in zip(GARTH, (0.15 - AXIS, -0.15 - AXIS, 0.15, -0.15))] # Its origin is on the long path.
    grass = "cathedral_cloister_turf"
    path = 0.42
    north, south = CROSS - 0.62, CROSS + 0.62
    end = WELL + 0.72 # Where the path to the well stops
    q = [b(e - w, 0.03, end - n, (e + w) / 2, 0, (n + end) / 2, grass)]
    q += [b(-path - w, 0.03, north - end, (w - path) / 2, 0, (end + north) / 2, grass), b(e - path, 0.03, north - end, (e + path) / 2, 0, (end + north) / 2, grass)]
    q += [b(-path - w, 0.03, s_ - south, (w - path) / 2, 0, (s_ + south) / 2, grass), b(e - path, 0.03, s_ - south, (e + path) / 2, 0, (s_ + south) / 2, grass)]
    # Edging of small stones set on end
    edge = "cathedral_carved"
    q += [b(0.05, 0.045, s_ - south, k * path, 0, (s_ + south) / 2, edge) for k in (-1, 1)] + [b(0.05, 0.045, north - end, k * path, 0, (end + north) / 2, edge) for k in (-1, 1)] + [b(-path - w, 0.045, 0.05, (w - path) / 2, 0, north, edge), b(e - path, 0.045, 0.05, (e + path) / 2, 0, north, edge)] + [b(-path - w, 0.045, 0.05, (w - path) / 2, 0, south, edge), b(e - path, 0.045, 0.05, (e + path) / 2, 0, south, edge)]
    return prop(q, script=SCRIPT + "lawn", merge=True)


def bed():
    return prop([b(1.0, 0.07, 1.0, 0, 0.0, 0, "greenhouse_soil"), hit(1.24, 0.3, 1.24, 0, 0, 0)], script=SCRIPT + "bed")


def mary():
    """Our Lady at prayer, on her pedestal."""
    return look([hit(0.92, 0.14, 0.92, 0, 0, 0), hit(0.72, 0.8, 0.72, 0, 0.14, 0), hit(0.5, 1.45, 0.4, 0, 0.92, 0)], "Look at the statue", (0, 1.65, 0), (0.6, 1.4, 0.6),
                ["The Virgin Mary at prayer.", "“My soul doth magnify the Lord.” Luke 1:46."], models=[cut("cloister_pedestal"), scan("mary", 0, 0.92, 0)])


def skeps():
    """Two straw hives on a stone shelf, with a card about the candles."""
    q = [hit(1.39, 0.07, 0.54, 0, 0.48, 0), *[hit(0.15, 0.48, 0.36, x, 0, 0) for x in (-0.48, 0.48)], hit(0.4, 0.38, 0.4, -0.34, 0.55, -0.02), hit(0.36, 0.34, 0.36, 0.28, 0.55, -0.02)]
    return prop(q, models=[fitting("slab_135", 0, 0.474, 0), *[{**fitting("leg", x), "scale": 1.13} for x in (-0.48, 0.48)], scan("skep", -0.34, 0.55, -0.02), scan("skep", 0.28, 0.55, -0.02, 140, 0.9)], script=SCRIPT + "bees")


def sundial():
    return prop([lathe([[0.27, 0], [0.27, 0.07], [0.22, 0.09], [0.22, 0.13], [0.16, 0.17]], 0, 0, 0, CARVED_LOOSE, 8), lathe([[0.15, 0.17], [0.17, 0.21], [0.12, 0.26], [0.09, 0.4], [0.105, 0.58], [0.14, 0.7], [0.1, 0.76], [0.13, 0.8], [0.2, 0.86]], 0, 0, 0, CARVED_LOOSE, 20),
                 lathe([[0.0, 0.86], [0.25, 0.86], [0.27, 0.89], [0.27, 0.93], [0.25, 0.95], [0, 0.95]], 0, 0, 0, CARVED_LOOSE, 24), hit(0.4, 0.95, 0.4, 0, 0, 0)], script=SCRIPT + "sundial", merge=True)


def garden_bench():
    q = [s(1.5, 0.05, 0.42, 0, 0.42, 0, OAK_LOOSE, r=0.012), *[hit(0.15, 0.42, 0.34, x, 0, 0) for x in (-0.54, 0.54)]]
    q += [b(1.5, 0.09, 0.03, 0, y, -0.21 - (y - 0.5) * 0.18, OAK_LOOSE, r=0.008) for y in (0.55, 0.69, 0.83)] + [b(0.06, 0.5, 0.045, x, 0.44, -0.235, OAK_LOOSE, turn=[-9, 0, 0]) for x in (-0.6, 0, 0.6)]
    return prop(q, seats=[{"at": [x, 0.47, 0.02], "size": [0.62, 0.9, 0.5]} for x in (-0.36, 0.36)], models=[fitting("leg", x) for x in (-0.54, 0.54)], merge=True)


def wall_bench(long, seats):
    """A stone bench 2.5 m long on three scrolled feet, its back at z = 0."""
    q = [hit(long, 0.09, 0.42, 0, 0.40, 0.22), *[hit(0.15, 0.40, 0.33, x, 0, 0.22) for x in (-0.95, 0, 0.95)]]
    return prop(q, models=[fitting("slab_250", 0, 0.402, 0.225), *[{**fitting("leg", x, 0, 0.225), "scale": 0.965} for x in (-0.95, 0, 0.95)]], seats=[{"at": [rn((i - (seats - 1) / 2) * 0.78), 0.48, 0.23], "size": [0.66, 0.9, 0.5]} for i in range(seats)])


def carrel():
    """A desk under an open arch, boxed in with oak against the wind. The wall is at z = 0; the reader faces -z, out over the city."""
    w = 1.36
    q = [s(0.045, 1.55, 0.5, k * w / 2, 0, 0.25, OAK) for k in (-1, 1)] + [b(0.055, 0.05, 0.56, k * w / 2, 1.55, 0.26, OAK, r=0.01) for k in (-1, 1)]
    q += [b(0.05, 0.12, 0.05, k * w / 2, 1.6, 0.5, OAK) for k in (-1, 1)] + [sph(0.07, 0.07, 0.07, k * w / 2, 1.71, 0.5, OAK, 10) for k in (-1, 1)]
    q += [s(w, 0.035, 0.42, 0, 0.70, 0.23, OAK, r=0.006), b(w, 0.12, 0.02, 0, 0.58, 0.42, OAK), b(w, 0.7, 0.02, 0, 0.0, 0.04, OAK), b(w, 0.05, 0.16, 0, 0.86, 0.08, OAK), hit(w, 0.7, 0.36, 0, 0, 0.2)]
    # An inkwell, quills and a candle
    q += [lathe([[0, 0], [0.028, 0], [0.03, 0.02], [0.018, 0.034], [0.02, 0.04], [0, 0.036]], 0.5, 0.735, 0.14, BRONZE, 12), tube([[0.5, 0.76, 0.14], [0.54, 0.88, 0.11], [0.56, 0.95, 0.09]], 0.003, "#d8cfb8 r0.8", sides=5), tube([[0.5, 0.76, 0.14], [0.47, 0.87, 0.10], [0.45, 0.93, 0.09]], 0.003, "#3a3a40 r0.8", sides=5)]
    q += [lathe([[0, 0], [0.05, 0], [0.055, 0.008], [0.02, 0.014], [0.014, 0.03], [0.02, 0.036], [0, 0.034]], -0.52, 0.735, 0.14, BRASS, 14), *candle(-0.52, 0.768, 0.14, 0.09)]
    # A stool with a cushion
    q += [s(0.42, 0.035, 0.3, 0, 0.425, 0.60, OAK, r=0.008), *[b(0.035, 0.425, 0.26, x, 0, 0.60, OAK) for x in (-0.17, 0.17)], b(0.34, 0.05, 0.03, 0, 0.14, 0.60, OAK)]
    return prop(q, models=[made_of("pad_carrel", 0, 0.459, 0.60)], seats=[{"at": [0, 0.49, 0.62], "yaw": 180, "size": [0.5, 0.75, 0.4]}], merge=True)


def potting_bench():
    q = table(1.5, 0.5, 0.86)
    pot = lambda x, z, k: lathe([[0, 0], [0.045 * k, 0], [0.06 * k, 0.1 * k], [0.067 * k, 0.1 * k], [0.067 * k, 0.125 * k], [0.058 * k, 0.125 * k], [0.05 * k, 0.09 * k], [0, 0.09 * k]], x, 0.86, z, CLAYPOT, 16)
    q += [pot(-0.62, -0.1, 1), pot(-0.62 + 0.004, -0.1, 0.98), pot(-0.47, -0.13, 0.8), pot(-0.57, 0.1, 0.7), b(1.42, 0.03, 0.4, 0, 0.2, 0, OAK)]
    q += [cyl(0.07, 0.09, 0.62, 0.86, -0.12, STRAW), cyl(0.02, 0.1, 0.62, 0.86, -0.12, OAK)]
    return prop(q, models=[made_of("sack", -0.38, 0.23, 0.0, 5), made_of("sack", 0.1, 0.23, 0.02, 184, scale=0.85), model("trowel_01", 0.36, 0.888, 0.1, 74), model("seeding_tray_01", 0.02, 0.86, -0.1, 4)], script=SCRIPT + "seed", merge=True)


HANG = 0.95 # How far below the rafters a lantern hangs


def lantern():
    """Hangs from a hook in the rafters, which is the origin."""
    q = [tube([[0, 0, 0], [0, -0.16, 0]], 0.004, IRON, sides=5), lathe([[0, 0], [0.03, 0], [0.11, -0.0 + 0.001], [0.02, 0.07], [0, 0.075]], 0, -0.23, 0, IRON, 12)]
    q += [b(0.012, 0.22, 0.012, x, -0.45, z, IRON) for x in (-0.075, 0.075) for z in (-0.075, 0.075)] + [b(0.17, 0.015, 0.17, 0, -0.465, 0, IRON), b(0.17, 0.012, 0.17, 0, -0.24, 0, IRON), *[b(0.16, 0.006, 0.006, 0, -0.345, z, IRON) for z in (-0.075, 0.075)], *[b(0.006, 0.006, 0.16, x, -0.345, 0, IRON) for x in (-0.075, 0.075)]]
    q = [{**p, "at": [p["at"][0], rn(p["at"][1] - HANG + 0.16), p["at"][2]]} for p in [*q[1:], *candle(0, -0.45, 0, 0.09)]]
    return prop([*q, tube([[0, -HANG, 0], [0, 0, 0]], 0.005, IRON, sides=5)], merge=True)


CLOISTER = {
    "walks": walks(), "lawn": lawn(), "sky": prop([b(7.5, 0.04, 16.1, 0, 0, 0, "cathedral_cloister_sky")]), "bed": bed(), "skeps": skeps(), "sundial": sundial(), "garden_bench": garden_bench(),
    "well": prop([hit(1.2, 0.83, 1.2, 0, 0, 0), hit(0.13, 1.75, 0.13, -0.66, 0, 0), hit(0.13, 1.75, 0.13, 0.66, 0, 0)], models=[cut("cloister_well")], script=SCRIPT + "well"),
    "wall_bench": wall_bench(2.5, 3), "carrel": carrel(), "potting_bench": potting_bench(), "can": prop([], script=SCRIPT + "can"), "lantern": lantern(),
    "plants": prop([], script=SCRIPT + "plants"), "birds": prop([], script=SCRIPT + "birds"), "moths": prop([], script=SCRIPT + "moths"), "evening": prop([], script=SCRIPT + "evening"),
    "hours": prop([b(0.44, 0.02, 0.3, 0, 0, 0, OAK_LOOSE, r=0.006)], script=SCRIPT + "hours"), "mary": mary(),
}


# --- The chapter house ------------------------------------------------------------------------------

def stalls(count, plain):
    long = count * SEAT
    return prop([hit(long, 0.46, SEAT_DEEP, 0, 0, SEAT_DEEP / 2)], models=[cut(f"cloister_stalls_{count}{'_plain' if plain else ''}")], seats=[{"at": [rn((i - (count - 1) / 2) * SEAT), 0.46, 0.27], "size": [0.68, 0.95, 0.5]} for i in range(count)])


def candle_stand(tall=1.35):
    return prop([*[tube([[0, 0.16, 0], [0.13 * math.cos(a), 0.08, 0.13 * math.sin(a)], [0.19 * math.cos(a), 0, 0.19 * math.sin(a)]], 0.011, IRON, sides=6) for a in (0.5, 2.6, 4.7)], tube([[0, 0.1, 0], [0, tall, 0]], 0.013, IRON), sph(0.06, 0.05, 0.06, 0, tall * 0.55, 0, IRON, 10),
                 lathe([[0, 0], [0.03, 0], [0.09, 0.02], [0.095, 0.03], [0.03, 0.018], [0, 0.018]], 0, tall, 0, IRON, 14), *candle(0, tall + 0.015, 0, 0.26, 0.022), hit(0.2, tall, 0.2, 0, 0, 0)], merge=True)


def clerk_table():
    q = table(1.7, 0.72, 0.78)
    q += [lathe([[0, 0], [0.05, 0], [0.055, 0.008], [0.02, 0.014], [0.014, 0.05], [0.026, 0.06], [0, 0.058]], x, 0.78, -0.24, BRASS, 14) for x in (-0.72, 0.72)] + [r for x in (-0.72, 0.72) for r in candle(x, 0.835, -0.24, 0.17)]
    q += [closed("Brown", 0.38, 0.78, -0.2, 95)]
    return prop(q, merge=True)


def chair():
    """The Dean's chair, or whoever presides in their place."""
    return prop([hit(0.6, 0.46, 0.5, 0, 0, 0), hit(0.6, 1.9, 0.12, 0, 0, -0.22)], models=[scan("chair")], seats=[{"at": [0, 0.5, 0.04], "size": [0.6, 1.2, 0.55]}])


def rood():
    """The crucifix over the way through the screen, facing the chapter. The screen's beam is the origin."""
    return look([], "Look at the crucifix", (0, 0.55, 0), (0.9, 1.1, 0.3), ["Carved and painted wood.", "“For God so loved the world, that he gave his only begotten Son.” John 3:16."],
                models=[scan("crucifix", 0, 0.03, 0.02, 0, 0.82), cut("cloister_rood")])


def ballot_table():
    q = table(1.5, 0.62, 0.86)
    bowl = lambda x, mat: lathe([[0, 0], [0.05, 0], [0.1, 0.03], [0.125, 0.07], [0.117, 0.07], [0.09, 0.035], [0, 0.015]], x, 0.86, 0.08, mat, 20)
    q += [bowl(-0.56, OAK_LOOSE), bowl(-0.27, DARKOAK)]
    # The box, whose drawer and lid are made by the script
    q += [b(0.36, 0.02, 0.32, 0.27, 0.86, -0.02, OAK), b(0.02, 0.3, 0.3, 0.1, 0.88, -0.02, OAK), b(0.02, 0.3, 0.3, 0.44, 0.88, -0.02, OAK), b(0.32, 0.3, 0.02, 0.27, 0.88, -0.16, OAK), b(0.32, 0.18, 0.02, 0.27, 1.0, 0.12, OAK), b(0.38, 0.025, 0.34, 0.27, 1.18, -0.02, OAK, r=0.006), b(0.32, 0.012, 0.28, 0.27, 0.985, -0.02, OAK),
          lathe([[0.03, 0], [0.055, 0], [0.05, 0.012], [0.032, 0.018]], 0.27, 1.203, -0.02, BRASS, 18), cyl(0.06, 0.003, 0.27, 1.2035, -0.02, "#0b0908 r1"), hit(0.36, 0.36, 0.32, 0.27, 0.84, -0.02)]
    return prop(q, script=SCRIPT + "ballot", merge=True)


def pillar_lights():
    q = []
    for i in range(4):
        a = math.pi / 4 + i * math.pi / 2
        x, z = math.sin(a), math.cos(a)
        q += [tube([[0.2 * x, 1.62, 0.2 * z], [0.3 * x, 1.56, 0.3 * z], [0.42 * x, 1.6, 0.42 * z], [0.44 * x, 1.68, 0.44 * z]], 0.01, IRON, sides=6), lathe([[0, 0], [0.02, 0], [0.055, 0.016], [0.058, 0.024], [0, 0.014]], 0.44 * x, 1.67, 0.44 * z, IRON, 12), *candle(0.44 * x, 1.685, 0.44 * z, 0.15)]
    return prop(q, merge=True)


CHAPTER_HOUSE = {
    **{f"stalls_{count}{'_plain' if plain else ''}": stalls(count, plain) for count, plain in sorted({q[:2] for q in STALLS})}, "names": prop([], models=[cut("cloister_names")]),
    "vault": prop([hit(0.8, 0.28, 0.8, 0, 0, 0), hit(0.5, 2.3, 0.5, 0, 0, 0)], models=[cut("cloister_vault")]), "pillar_lights": pillar_lights(),
    "screen": prop([hit(0.09, 3.0, SCREEN_WAY[0] - CHAPTER[2], 0, 0, (SCREEN_WAY[0] + CHAPTER[2]) / 2), hit(0.09, 3.0, CHAPTER[3] - SCREEN_WAY[1], 0, 0, (SCREEN_WAY[1] + CHAPTER[3]) / 2)], models=[cut("cloister_screen")]),
    "candle_stand": candle_stand(), "clerk_table": clerk_table(), "chair": chair(), "ballot": ballot_table(), "handbell": prop([], script=SCRIPT + "handbell"), "rood": rood(),
    "apostles": prop([], models=[cut("cloister_apostles")], script=SCRIPT + "apostles"), "lectern": prop([hit(0.6, 1.1, 0.45, 0, 0, 0)], models=[cut("cloister_lectern")], script=SCRIPT + "lectern"),
    "dictaphone": prop([b(0.3, 0.02, 0.2, 0, 0, 0, DARKOAK, r=0.006), b(0.27, 0.07, 0.17, 0, 0.02, 0, DARKOAK, r=0.01), b(0.22, 0.012, 0.13, 0, 0.09, 0, BRASS), *[b(0.012, 0.05, 0.05, x, 0.1, -0.02, BRASS) for x in (-0.09, 0.09)]], script=SCRIPT + "dictaphone", merge=False),
    "flower_stand": prop([lathe([[0.17, 0], [0.175, 0.025], [0.16, 0.05], [0.09, 0.07], [0.04, 0.11], [0.032, 0.15], [0.045, 0.19], [0.032, 0.23], [0.026, 0.4], [0.034, 0.6], [0.05, 0.68], [0.034, 0.74], [0.03, 0.8], [0.07, 0.87], [0.155, 0.9], [0.165, 0.905], [0.165, 0.925], [0.16, 0.93], [0, 0.93]], 0, 0, 0, OAK_LOOSE, 20), hit(0.3, 0.93, 0.3, 0, 0, 0)], script=SCRIPT + "flower_stand", merge=True),
}


# --- The sacristy -------------------------------------------------------------------------------------

def press():
    """Wide shallow drawers for flat vestments. The wall is at z = 0; the script makes the drawers."""
    w, d, h = 2.1, 0.86, 1.02
    q = [s(w + 0.06, 0.07, d + 0.03, 0, 0, d / 2, OAK), s(w + 0.1, 0.05, d + 0.06, 0, h - 0.05, d / 2 + 0.01, OAK, r=0.012), b(w, h - 0.12, 0.02, 0, 0.07, 0.01, OAK), *[b(0.06, h - 0.12, d - 0.03, x, 0.07, d / 2, OAK) for x in (-w / 2 + 0.03, w / 2 - 0.03)], hit(w, h, d - 0.05, 0, 0, d / 2)]
    # On top: a clothes brush, a pincushion, clean linen, and the vessels for the next service
    q += [b(0.2, 0.02, 0.06, 0.12, h, 0.66, DARKOAK, r=0.006), b(0.19, 0.02, 0.05, 0.12, h + 0.02, 0.66, "#c2ae86 r1"), lathe([[0, 0], [0.045, 0], [0.056, 0.018], [0.05, 0.042], [0.03, 0.054], [0, 0.057]], -0.14, h, 0.64, "#6d1b22 r0.95", 18), *[cyl(0.0025, 0.035, -0.14 + 0.03 * math.cos(i * 2.1), h + 0.045, 0.64 + 0.03 * math.sin(i * 2.1), STEEL) for i in range(5)]]
    q += [b(0.42, 0.004, 0.36, 0.37, h, 0.38, LINEN, r=0.001)]
    top = h + 0.005
    return prop(q, models=[made_of("linen", -0.7, h, 0.4, 3), scan("cathedral_treasury_chalice_basket", 0.28, top, 0.34, 20), scan("cathedral_treasury_paten", 0.46, top, 0.43)], script=SCRIPT + "press", merge=True)


def cruets():
    return prop([], models=[cut("cloister_cruets", only=["tray"])], script=SCRIPT + "cruets")


def crucifix():
    """The one over the vesting table. Its foot is the origin."""
    return look([], "Look at the crucifix", (0, 0.4, 0.06), (0.5, 0.8, 0.12), ["The priest faces it while putting on the vestments."], models=[scan("crucifix", 0, 0, 0.075, 0, 0.53)])


def lavabo():
    """Where the priest washes their hands before vesting. The wall is at z = 0."""
    shelf = [s(0.62, 0.05, 0.46, 0, 0.80, 0.23, CARVED, r=0.01), prism([[0, 0], [0.34, 0.3], [0.34, 0.34], [0, 0.34]], 0.07, -0.2, 0.46, 0.0, CARVED, turn=[0, -90, 0]), prism([[0, 0], [0.34, 0.3], [0.34, 0.34], [0, 0.34]], 0.07, 0.2, 0.46, 0.0, CARVED, turn=[0, -90, 0]), hit(0.5, 0.5, 0.44, 0, 0.5, 0.22)]
    return prop(shelf, models=[scan("lavabo", 0, 0.85, 0.235)], script=SCRIPT + "lavabo", merge=True)


def cupboard():
    """A Gothic cupboard for bread, wine and candles. The script opens its doors."""
    k, low, high = 0.8, 0.258, 1.058 # How large, and its two shelves
    box = [b(0.36, 0.012, 0.3, -0.34, low, 0.42, PALEOAK), *[b(0.36, 0.07, 0.01, -0.34, low, z, PALEOAK) for z in (0.275, 0.565)], *[b(0.01, 0.07, 0.3, x, low, 0.42, PALEOAK) for x in (-0.515, -0.165)]] # Candles in a tray
    box += [cyl(0.026, 0.33, -0.34, low + 0.012 + 0.0225 * row, 0.305 + 0.0275 * i + 0.0135 * (row % 2), WAX, turn=[0, 0, 90]) for row in range(4) for i in range(9 - row % 2)]
    return prop([hit(1.36, 1.86, 0.62, 0, 0, 0.33), *box], models=[model("GothicCabinet_01", 0, 0, 0.37, 0, k, ["GothicCabinet_01_cabinet"]), made_of("linen", -0.32, high, 0.4, 3), scan("cathedral_treasury_pyx", 0.22, high, 0.42), scan("cathedral_treasury_paten", 0.42, high, 0.45), model("wine_bottles_01", 0.1, low, 0.42, 0, None, ["wine_bottles_01_alsace", "wine_bottles_01_bordeaux", "wine_bottles_01_burgundy"])], script=SCRIPT + "cupboard", merge=True)


def picture(name, lines):
    return look([], "Look at the engraving", (0, 0, 0.02), (0.6, 0.82, 0.06), lines, models=[cut("cloister_prints", only=[name])])


def robe_stand():
    return prop([*[tube([[0, 0.2, 0], [0.2 * math.cos(a), 0.05, 0.2 * math.sin(a)], [0.26 * math.cos(a), 0, 0.26 * math.sin(a)]], 0.016, OAK_LOOSE, sides=6) for a in (0.5, 2.1, 3.7, 5.3)], turned(1.36, 0.028, 0, 0.12, 0, OAK_LOOSE), tube([[-0.23, 1.37, 0], [-0.1, 1.45, 0], [0, 1.47, 0], [0.1, 1.45, 0], [0.23, 1.37, 0]], 0.02, OAK_LOOSE), lathe([[0.02, 0], [0.036, 0.02], [0.02, 0.045], [0.032, 0.07], [0.022, 0.1], [0, 0.112]], 0, 1.48, 0, OAK_LOOSE, 14), hit(0.45, 1.5, 0.35, 0, 0, 0)], script=SCRIPT + "robe", merge=True)


def censer_shelf():
    """What a thurifer needs, on a narrow table. The thurible hangs from the iron arm."""
    q = table(1.1, 0.42, 0.86)
    q += [b(1.0, 0.012, 0.36, 0, 0.86, 0, SLATE, r=0.003), tube([[0.42, 0.86, -0.12], [0.42, 1.86, -0.12], [0.36, 1.95, -0.07], [0.2, 1.95, 0.03], [0.17, 1.9, 0.05], [0.2, 1.87, 0.05]], 0.011, IRON)]
    q += [cyl(0.15, 0.12, -0.42, 0.872, -0.04, TIN), cyl(0.156, 0.018, -0.42, 0.985, -0.04, TIN)] # Charcoal
    return prop(q, script=SCRIPT + "thurible", merge=True)


def key_board():
    q = [b(0.86, 0.56, 0.022, 0, 0, 0.011, OAK), b(0.92, 0.035, 0.035, 0, 0.555, 0.0175, OAK, r=0.006), b(0.92, 0.035, 0.035, 0, -0.03, 0.0175, OAK, r=0.006)]
    return prop(q, script=SCRIPT + "keys")


def hearth():
    """A small fireplace for baking. The wall is at z = 0."""
    q = [s(1.5, 0.08, 0.95, 0, 0, 0.475, CARVED), *[s(0.24, 1.25, 0.5, x, 0.08, 0.25, ASHLAR) for x in (-0.6, 0.6)], b(0.96, 1.2, 0.03, 0, 0.08, 0.02, "#17130f r1"), *[b(0.012, 1.17, 0.46, k * 0.476, 0.08, 0.24, "#1d1814 r1") for k in (-1, 1)], s(1.56, 0.2, 0.62, 0, 1.33, 0.31, CARVED, r=0.02), b(1.64, 0.05, 0.68, 0, 1.53, 0.34, CARVED, r=0.012)]
    for i in range(6): # The hood
        q.append(b(1.4 - i * 0.12, 0.56, 0.28 - i * 0.03, 0, 1.58 + i * 0.54, 0.14 - i * 0.015, ASHLAR))
    q += [b(0.6, 0.02, 0.36, 0, 0.17, 0.26, IRON), *[b(0.02, 0.1, 0.34, x, 0.08, 0.26, IRON) for x in (-0.25, 0.25)], *[b(0.02, 0.09, 0.02, x, 0.19, 0.43, IRON) for x in (-0.28, -0.14, 0, 0.14, 0.28)]]
    q += [cyl(d, 0.46, x, y, z, m, turn=[0, t, 90]) for d, x, y, z, m, t in ((0.1, 0, 0.0, 0.22, "#2a1d14 r1", 4), (0.09, 0.02, 0.0, 0.33, "#33241a r1", -7), (0.08, -0.02, 0.08, 0.27, "#241911 r1", 12))]
    dice = random.Random(5) # Embers, broken small
    for i in range(34):
        a, k = dice.uniform(0, 6.28), dice.random() ** 0.5
        q.append(b(dice.uniform(0.018, 0.04), dice.uniform(0.012, 0.022), dice.uniform(0.018, 0.035), 0.2 * k * math.cos(a), 0.19, 0.27 + 0.11 * k * math.sin(a), ["#ff6a1c g1.5", "#c93a0c g0.9", "#2a201b r1", "#6b635c r1"][dice.randrange(4)], turn=[dice.uniform(-20, 20), dice.uniform(0, 90), dice.uniform(-20, 20)]))
    # A tin and the batter jug on the shelf
    q += [lathe([[0, 0], [0.055, 0], [0.07, 0.05], [0.06, 0.12], [0.045, 0.15], [0.055, 0.17], [0.047, 0.17], [0.038, 0.15], [0, 0.14]], -0.6, 1.58, 0.47, "#cfc6ae r0.35", 18), tube([[-0.655, 1.7, 0.47], [-0.71, 1.68, 0.47], [-0.71, 1.62, 0.47], [-0.665, 1.61, 0.47]], 0.008, "#cfc6ae r0.35")]
    return prop(q, script=SCRIPT + "hearth", merge=True)


def flower_bench():
    q = table(1.9, 0.58, 0.88)
    q += [b(1.84, 0.03, 0.46, 0, 0.22, 0, OAK), b(0.5, 0.004, 0.34, 0.6, 0.88, 0.04, "#7f8c78 r1"), tube([[0.72, 0.89, 0.16], [0.86, 0.892, 0.12]], 0.006, IRON), tube([[0.72, 0.89, 0.12], [0.86, 0.892, 0.16]], 0.006, IRON), *[lathe([[0, 0], [0.05, 0], [0.08, 0.05], [0.055, 0.14], [0.065, 0.2], [0, 0.2]], x, 0.25, 0, m, 16) for x, m in ((-0.6, "#d8d2c4 r0.3"), (-0.4, "#2c4a8c r0.3"), (0.3, "#a9b0a4 r0.3"))], cyl(0.09, 0.1, 0.8, 0.88, -0.14, STRAW)]
    return prop(q, script=SCRIPT + "flowers", merge=True)


def safe():
    w, h, d, t = 0.8, 1.15, 0.62, 0.05
    green = "#23332c r0.5 m0.3"
    q = [s(w, t, d, 0, 0.09, 0, green), s(w, t, d, 0, 0.09 + h - t, 0, green), *[s(t, h, d, k * (w - t) / 2, 0.09, 0, green) for k in (-1, 1)], s(w, h, t, 0, 0.09, -d / 2 + t / 2, green), *[b(w - 0.1, 0.02, d - 0.12, 0, y, 0, "#8a2430 r0.95") for y in (0.14, 0.5, 0.86)], b(w - 0.1, h - 0.1, 0.01, 0, 0.14, -d / 2 + t + 0.006, "#8a2430 r0.95"),
         *[cyl(0.09, 0.09, x, 0, z, IRON) for x in (-0.32, 0.32) for z in (-0.22, 0.22)], b(w + 0.04, 0.03, d + 0.04, 0, 0.09 + h, 0, green, r=0.008)]
    return prop(q, script=SCRIPT + "safe", merge=True)


def beam(long): return prop([b(long, 0.2, 0.18, 0, -0.2, 0, OAK), *[b(0.16, 0.3, 0.14, k * (long / 2 - 0.08), -0.48, 0, OAK) for k in (-1, 1)]])


SACRISTY = {"press": press(), "robe_stand": robe_stand(), "censer": censer_shelf(), "keys": key_board(), "hearth": hearth(), "cupboard": cupboard(), "flowers": flower_bench(), "safe": safe(), "beam": beam(4.4),
    "cruets": cruets(), "crucifix": crucifix(), "lavabo": lavabo(),
    "annunciation": picture("annunciation", ["The Annunciation. The angel Gabriel tells Mary that she will bear a son.", "Engraved by Martin Schongauer, about 1484."]),
    "nativity": picture("nativity", ["The Nativity.", "Engraved by Martin Schongauer, about 1474."]),
    "censer_print": picture("censer", ["A censer, which is another name for a thurible.", "Engraved by Martin Schongauer, about 1472."]),
    "stool": prop([hit(0.3, 0.46, 0.3, 0, 0, 0)], models=[made_of("stool_plain")], seats=[{"at": [0, 0.48, 0], "size": [0.4, 0.6, 0.4]}])}

PROPS = {f"cathedral_cloister_{id}": made for id, made in {**CLOISTER, **CHAPTER_HOUSE, **SACRISTY}.items()}
FLOORS = {"chapter_house": {"floor": "cathedral_cloister_tiles"}, "cloister": {"echo": 0.35}}


def place():
    q = []
    def put(id, kind, x, z, yaw=0, y=None, **k):
        made = PROPS[f"cathedral_cloister_{kind}"]
        q.append({**P(f"cloister_{id}", f"cathedral_cloister_{kind}", x, z, yaw, y, **{**LOOKS.get(identity(made), {}), **k}), "storey": AT})
    read = lambda id, x, z, yaw, y, text, **k: q.append(paper(f"cloister_{id}", x, z, yaw, y, f"cathedral_cloister/{text}", AT, **k))
    # The garden and its walks
    put("walks", "walks", 0, 0); put("sky", "sky", -16.12, -6.82, y=4.62); put("lawn", "lawn", AXIS, 0)
    put("mary", "mary", AXIS, STATUE)
    q.append(carve("cloister_mary_words", AXIS, STATUE + 0.274, 0, 0.55, "AVE MARIA", 0.052, AT, spacing=0.12)); q.append(carve("cloister_mary_verse", AXIS, STATUE + 0.274, 0, 0.44, "LUKE 1:28", 0.04, AT, spacing=0.12))
    put("well", "well", AXIS, WELL, -90)
    for herb, side, row in BEDS:
        put(f"bed_{herb}", "bed", *bed_at(side, row), herb=herb, side=-side)
    put("skeps", "skeps", -14.98, -12.45); put("sundial", "sundial", -17.15, -10.62)
    put("garden_bench_west", "garden_bench", -17.5, STATUE, 90); put("garden_bench_east", "garden_bench", -14.65, STATUE, -90)
    put("plants", "plants", 0, 0); put("birds", "birds", AXIS, WELL); put("moths", "moths", -14.6, 0.35, y=2.75); put("evening", "evening", -19.0, -6.8, y=2.5)
    put("north_bench", "wall_bench", -15.6, FACES[2]); put("east_bench", "wall_bench", FACES[1], -4.4, -90)
    put("carrel_north", "carrel", FACES[0], -12.8, 90); put("carrel_south", "carrel", FACES[0], -0.95, 90)
    put("potting_bench", "potting_bench", -17.75, 0.93, 180); put("can", "can", -17.62, 0.9, 180, 0.86)
    put("lantern_south", "lantern", -14.6, 0.35, y=3.88); put("lantern_north", "lantern", -17.6, -13.95, y=3.88); put("lantern_east", "lantern", -13.3, -9.22, y=3.88)
    put("hours", "hours", -19.6, -12.8, 90, 0.737)
    read("cold", -19.63, -1.02, 90, 0.737, "cold"); read("bees_card", -15.0, -12.27, 0, 0.553, "bees"); read("list", -18.02, 0.9, 180, 0.862, "garden")
    # The chapter house
    for i, (count, plain, x, z, yaw) in enumerate(STALLS):
        put(f"stalls_{i}", f"stalls_{count}{'_plain' if plain else ''}", x, z, yaw)
    put("names", "names", 0, 0); put("vault", "vault", *PILLAR); put("pillar_lights", "pillar_lights", *PILLAR); put("screen", "screen", SCREEN, 0)
    put("rood", "rood", SCREEN, sum(SCREEN_WAY) / 2, -90, 3.07); put("apostles", "apostles", *STALLS[3][2:4], 180)
    put("clerk_table", "clerk_table", -2.3, -12.45); put("clerk_chair", "chair", -2.3, -13.12); put("ballot", "ballot", -2.3, -7.35, 180)
    put("lectern", "lectern", -4.5, -12.5); put("flower_stand", "flower_stand", -0.1, -12.5)
    put("handbell", "handbell", -1.72, -12.42, y=0.78); put("dictaphone", "dictaphone", -2.92, -12.52, 0, 0.78)
    # Turned to the chair, where they are read from.
    read("agenda", -2.42, -12.62, 180, 0.782, "agenda"); read("minutes", -2.14, -12.62, 180, 0.782, "minutes"); read("ballot_card", -2.02, -7.45, 180, 0.862, "ballot")
    for i, (x, z) in enumerate(((-6.95, -13.9), (-6.95, -6.05), (2.45, -13.9), (2.45, -6.05))):
        put(f"candle_stand_{i}", "candle_stand", x, z)
    # The sacristy. The vesting table stands against the east wall with the hand basin beside it.
    put("press", "press", 7.9, -12.05, -90); put("cruets", "cruets", 7.46, -11.24, -90, 1.02); put("crucifix", "crucifix", 7.9, -12.05, -90, 1.5); put("lavabo", "lavabo", 7.9, -10.42, -90)
    put("robe_stand", "robe_stand", 7.3, -14.15, 150); put("flowers", "flowers", 5.0, -14.5); put("censer", "censer", 3.68, -12.75, 90)
    put("hearth", "hearth", 5.7, -5.1, 180); put("safe", "safe", 3.80, -6.75, 90); put("stool", "stool", 4.4, -5.75)
    put("keys", "keys", 7.9, -7.78, -90, 1.3); put("cupboard", "cupboard", 7.9, -6.35, -90)
    put("annunciation", "annunciation", 4.32, -5.1, 180, 2.0); put("nativity", "nativity", 7.08, -5.1, 180, 2.0); put("censer_print", "censer_print", 6.72, -14.85, 0, 2.0)
    for i, z in enumerate((-12.6, -10.1, -7.6)):
        put(f"beam_{i}", "beam", 5.62, z, y=4.78)
    read("vesting", 7.89, -11.42, -90, 1.72, "vesting", standing=True, fixed=True); read("vestry", 3.42, -11.55, 90, 1.5, "vestry", standing=True, fixed=True); read("silver", 3.86, -6.75, 90, 0.882, "silver"); read("thurifer", 3.66, -13.1, 90, 0.876, "thurifer")
    lights = [glow("cloister_lantern_south", -14.6, 0.35, 2.9, 0.9, 6, storey=AT), glow("cloister_lantern_north", -17.6, -13.95, 2.9, 0.8, 6, storey=AT), glow("cloister_lantern_east", -13.3, -9.22, 2.9, 0.7, 5, storey=AT), glow("cloister_sky_light", AXIS, -4.0, 4.3, 1.1, 8, DUSK, AT, rep=(1, 2, 0, -6)),
              glow("cloister_pillar", *PILLAR, 1.95, 1.0, 7, storey=AT, rep=None), glow("cloister_clerk", -2.3, -12.6, 1.3, 0.5, 4, storey=AT), glow("cloister_chapter_day", -2.4, -14.2, 2.6, 0.8, 7, DUSK, AT), glow("cloister_chapter_west", -6.9, -13.7, 1.9, 0.5, 5, storey=AT, rep=(1, 2, 0, 7.6)), glow("cloister_chapter_east", 2.4, -13.7, 1.9, 0.5, 5, storey=AT, rep=(1, 2, 0, 7.6)),
              glow("cloister_rood_light", 2.4, -9.2, 3.6, 0.5, 4, storey=AT), glow("cloister_hearth_light", 5.7, -6.2, 0.9, 1.1, 5, "#ff9a4a", AT), glow("cloister_sacristy", 5.6, -10.6, 3.2, 0.9, 7, storey=AT)]
    return {"props": q, "lights": lights}


VIEWS = [{"name": n, "level": 76, "at": [x, y, z], "yaw": yaw, "pitch": pitch} for n, x, y, z, yaw, pitch in (
    ("garden", -16.05, 1.67, 0.5, 0, 0), ("mary", -16.05, 1.67, -4.6, 0, 2), ("well", -13.3, 1.67, -9.2, 105, -8), ("north", -16.5, 1.67, -8.8, 0, -12), ("walk", -18.9, 1.67, -13.9, 188, 2), ("bees", -15.2, 1.67, -11.0, 345, -28), ("beds", -16.0, 1.67, -5.5, 200, -30),
    ("lilies", -15.9, 1.67, -3.4, 60, -32), ("bedstraw", -16.2, 1.67, -2.2, 310, -34), ("potting", -17.7, 1.67, 0.0, 180, -28), ("carrel", -18.75, 1.67, -12.6, 85, -40),
    ("chapter", 2.6, 1.67, -8.6, 78, 8), ("chapter_west", -7.0, 1.67, -9.2, 270, 8), ("table", -2.3, 1.67, -10.9, 0, -22), ("lectern", -4.5, 1.67, -13.5, 180, -36), ("ballot", -2.3, 1.67, -8.4, 180, -28), ("apostles", -2.4, 1.67, -7.9, 180, 6), ("rood", 0.4, 1.67, -9.2, 270, 24),
    ("sacristy", 6.9, 1.67, -9.0, 35, -6), ("sacristy_south", 6.2, 1.67, -9.6, 165, -6), ("vesting", 5.4, 1.67, -11.9, 270, -6), ("vessels", 6.75, 1.67, -11.4, 270, -34), ("chasuble", 6.1, 1.67, -13.0, 315, -10), ("censer", 5.0, 1.67, -12.4, 100, -12), ("hearth", 5.6, 1.67, -7.6, 180, -14), ("cupboard", 5.9, 1.67, -6.8, 280, -10), ("safe", 5.3, 1.67, -6.9, 90, -20))]
