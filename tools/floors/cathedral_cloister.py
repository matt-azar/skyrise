"""The cloister and the chapter house, on level 76. Run cathedral.py, not this.

The cloister is a garden under a painted sky, with four walks round it, open to the west. The chapter house
has forty stone seats round one pillar. Its east end, behind an oak screen, is the sacristy.
Stonework comes from tools/cathedral/cloister_stone.py, plants from cloister_garden.py and pictures from
cloister_art.py. What moves is in game/props/cathedral/cloister_*.gd.
"""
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
SEAT, SEAT_DEEP = 0.8, 0.46
STALLS = [(13, False, -2.4, -14.85, 0), (4, False, -7.9, -7.45, 90), (4, False, -7.9, -12.55, 90), (13, False, -2.4, -5.1, 180), (3, True, 3.32, -12.2, -90), (3, True, 3.32, -6.95, -90)]

STEEL, SILVER, TIN = "#8d9196 r0.35 m0.9", "#b9bcc2 r0.22 m0.95", "#8b9094 r0.45 m0.8"
SOIL, CLAYPOT = "#2b211a r1", "#9a5b3c r0.85"
STRAW, STRAW_DARK = "#b8924e r0.95", "#a07c3f r0.95"
ENAMEL = "#1d3a86 r0.35"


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


BEDS = [("rosemary", -1, 0), ("lavender", 1, 0), ("sage", -1, 1), ("chamomile", 1, 1), ("fennel", -1, 2), ("marigold", 1, 2)]
bed_at = lambda side, row: (AXIS + side * 1.13, -1.86 - row * 1.32)


def lawn():
    w, e, n, s_ = [q + o for q, o in zip(GARTH, (0.15 - AXIS, -0.15 - AXIS, 0.15, -0.15))] # Its origin is on the long path.
    grass = "cathedral_cloister_turf"
    path = 0.42
    north, south = CROSS - 0.62, CROSS + 0.62
    q = [b(e - w, 0.03, north - n, (e + w) / 2, 0, (n + north) / 2, grass)]
    q += [b(-path - w, 0.03, s_ - south, (w - path) / 2, 0, (s_ + south) / 2, grass), b(e - path, 0.03, s_ - south, (e + path) / 2, 0, (s_ + south) / 2, grass)]
    # Edging of small stones set on end
    edge = "cathedral_carved"
    q += [b(0.05, 0.045, s_ - south, k * path, 0, (s_ + south) / 2, edge) for k in (-1, 1)] + [b(e - w, 0.045, 0.05, (e + w) / 2, 0, north, edge)] + [b(-path - w, 0.045, 0.05, (w - path) / 2, 0, south, edge), b(e - path, 0.045, 0.05, (e + path) / 2, 0, south, edge)]
    return prop(q, script=SCRIPT + "lawn", merge=True)


def bed():
    return prop([b(1.0, 0.07, 1.0, 0, 0.0, 0, "greenhouse_soil"), hit(1.24, 0.3, 1.24, 0, 0, 0)], script=SCRIPT + "bed")


def skeps():
    """Two straw hives on a stone shelf, with a board for the rule."""
    q = [s(1.35, 0.07, 0.5, 0, 0.48, 0, CARVED), *[s(0.13, 0.48, 0.42, x, 0, 0, CARVED) for x in (-0.55, 0.55)], b(1.39, 0.03, 0.54, 0, 0.455, 0, CARVED)]
    for x, k in ((-0.34, 1.0), (0.32, 0.88)):
        rings = (0.165, 0.18, 0.186, 0.187, 0.184, 0.176, 0.163, 0.144, 0.118, 0.085, 0.045)
        q += [lathe([[0, 0], [r * k, 0], [r * k + 0.013, 0.012], [r * k + 0.013, 0.026], [r * k, 0.038], [0, 0.038]], x, 0.565 + i * 0.036 * k, 0, STRAW if i % 2 else STRAW_DARK, 18) for i, r in enumerate(rings)]
        q += [b(0.075, 0.03, 0.012, x, 0.567, 0.19 * k, "#1b140d r1"), b(0.2, 0.012, 0.14, x, 0.553, 0.2, OAK), cyl(0.025, 0.05, x, 0.565 + 0.4 * k, 0, STRAW_DARK)]
        q += [hit(0.4 * k, 0.44 * k, 0.4 * k, x, 0.55, 0)]
    return prop(q, script=SCRIPT + "bees")


def sundial():
    return prop([lathe([[0.27, 0], [0.27, 0.07], [0.22, 0.09], [0.22, 0.13], [0.16, 0.17]], 0, 0, 0, CARVED_LOOSE, 8), lathe([[0.15, 0.17], [0.17, 0.21], [0.12, 0.26], [0.09, 0.4], [0.105, 0.58], [0.14, 0.7], [0.1, 0.76], [0.13, 0.8], [0.2, 0.86]], 0, 0, 0, CARVED_LOOSE, 20),
                 lathe([[0.0, 0.86], [0.25, 0.86], [0.27, 0.89], [0.27, 0.93], [0.25, 0.95], [0, 0.95]], 0, 0, 0, CARVED_LOOSE, 24), hit(0.4, 0.95, 0.4, 0, 0, 0)], script=SCRIPT + "sundial", merge=True)


def garden_bench():
    q = [s(1.5, 0.05, 0.42, 0, 0.42, 0, OAK_LOOSE, r=0.012), *[s(0.09, 0.42, 0.36, x, 0, 0, CARVED) for x in (-0.58, 0.58)]]
    q += [b(1.5, 0.09, 0.03, 0, y, -0.21 - (y - 0.5) * 0.18, OAK_LOOSE, r=0.008) for y in (0.55, 0.69, 0.83)] + [b(0.06, 0.5, 0.045, x, 0.44, -0.235, OAK_LOOSE, turn=[-9, 0, 0]) for x in (-0.6, 0, 0.6)]
    return prop(q, seats=[{"at": [x, 0.47, 0.02], "size": [0.62, 0.9, 0.5]} for x in (-0.36, 0.36)], merge=True)


def wall_bench(long, seats):
    q = [s(long, 0.09, 0.42, 0, 0.37, 0.21, CARVED), b(long, 0.03, 0.45, 0, 0.45, 0.225, CARVED, r=0.01)] + [s(0.16, 0.38, 0.36, x, 0, 0.18, CARVED) for x in [(-0.5 + i / (seats - 1)) * (long - 0.4) for i in range(seats)]]
    return prop(q, seats=[{"at": [rn((i - (seats - 1) / 2) * 0.78), 0.48, 0.23], "size": [0.66, 0.9, 0.5]} for i in range(seats)], merge=True)


def carrel():
    """A desk under an open arch, boxed in with oak against the wind. The wall is at z = 0; the reader faces -z, out over the city."""
    w = 1.36
    q = [s(0.045, 1.55, 0.5, k * w / 2, 0, 0.25, OAK) for k in (-1, 1)] + [b(0.055, 0.05, 0.56, k * w / 2, 1.55, 0.26, OAK, r=0.01) for k in (-1, 1)]
    q += [b(0.05, 0.12, 0.05, k * w / 2, 1.6, 0.5, OAK) for k in (-1, 1)] + [sph(0.07, 0.07, 0.07, k * w / 2, 1.71, 0.5, OAK, 10) for k in (-1, 1)]
    q += [s(w, 0.035, 0.42, 0, 0.70, 0.23, OAK, r=0.006), b(w, 0.12, 0.02, 0, 0.58, 0.42, OAK), b(w, 0.7, 0.02, 0, 0.0, 0.04, OAK), b(w, 0.05, 0.16, 0, 0.86, 0.08, OAK), hit(w, 0.7, 0.36, 0, 0, 0.2)]
    # An inkwell, quills, a candle under a glass, a rag round one bar where it draughts
    q += [lathe([[0, 0], [0.028, 0], [0.03, 0.02], [0.018, 0.034], [0.02, 0.04], [0, 0.036]], 0.5, 0.735, 0.14, BRONZE, 12), tube([[0.5, 0.76, 0.14], [0.54, 0.88, 0.11], [0.56, 0.95, 0.09]], 0.003, "#d8cfb8 r0.8", sides=5), tube([[0.5, 0.76, 0.14], [0.47, 0.87, 0.10], [0.45, 0.93, 0.09]], 0.003, "#3a3a40 r0.8", sides=5)]
    q += [lathe([[0, 0], [0.05, 0], [0.055, 0.008], [0.02, 0.014], [0.014, 0.03], [0.02, 0.036], [0, 0.034]], -0.52, 0.735, 0.14, BRASS, 14), *candle(-0.52, 0.768, 0.14, 0.09)]
    # A stool on a sledge, with a cobalt cushion
    q += [s(0.42, 0.035, 0.3, 0, 0.425, 0.60, OAK, r=0.008), b(0.38, 0.035, 0.27, 0, 0.46, 0.60, COBALT, r=0.015), *[b(0.035, 0.425, 0.26, x, 0, 0.60, OAK) for x in (-0.17, 0.17)], b(0.34, 0.05, 0.03, 0, 0.14, 0.60, OAK)]
    return prop(q, seats=[{"at": [0, 0.49, 0.62], "yaw": 180, "size": [0.5, 0.75, 0.4]}], merge=True)


def potting_bench():
    q = table(1.5, 0.5, 0.86)
    pot = lambda x, z, k: lathe([[0, 0], [0.045 * k, 0], [0.06 * k, 0.1 * k], [0.067 * k, 0.1 * k], [0.067 * k, 0.125 * k], [0.058 * k, 0.125 * k], [0.05 * k, 0.09 * k], [0, 0.09 * k]], x, 0.86, z, CLAYPOT, 16)
    q += [pot(-0.62, -0.1, 1), pot(-0.62 + 0.004, -0.1, 0.98), pot(-0.47, -0.13, 0.8), pot(-0.57, 0.1, 0.7), b(1.42, 0.03, 0.4, 0, 0.2, 0, OAK), b(0.42, 0.2, 0.3, -0.4, 0.23, 0, "#7a6a4a r1", r=0.06), b(0.36, 0.17, 0.28, 0.05, 0.23, 0.02, "#6f6047 r1", r=0.06)]
    q += [cyl(0.07, 0.09, 0.62, 0.86, -0.12, STRAW), cyl(0.02, 0.1, 0.62, 0.86, -0.12, OAK), b(0.24, 0.004, 0.17, -0.18, 0.86, 0.08, PAPER, turn=[0, 12, 0])]
    # Trowel and dibber
    q += [tube([[0.34, 0.875, 0.12], [0.44, 0.875, 0.14]], 0.011, OAK), prism([[-0.022, 0], [0.022, 0], [0.026, 0.05], [0, 0.11], [-0.026, 0.05]], 0.004, 0.27, 0.823, 0.105, STEEL, turn=[90, 0, 78]), tube([[0.3, 0.872, 0.2], [0.42, 0.872, 0.19]], 0.01, PALEOAK)]
    return prop(q, merge=True)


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
    "herbal": prop([b(0.44, 0.02, 0.3, 0, 0, 0, OAK_LOOSE, r=0.006)], script=SCRIPT + "herbal"),
    "ladder": look([tube([[-0.2, 0, 0.42], [-0.17, 2.9, 0.0]], 0.02, PALEOAK), tube([[0.2, 0, 0.42], [0.17, 2.9, 0.0]], 0.02, PALEOAK), *[tube([[-0.195 + i * 0.003, 0.3 + i * 0.29, 0.377 - i * 0.042], [0.195 - i * 0.003, 0.3 + i * 0.29, 0.377 - i * 0.042]], 0.014, PALEOAK, sides=6) for i in range(9)], cyl(0.15, 0.13, 0.33, 0, 0.3, TIN), cyl(0.135, 0.004, 0.33, 0.115, 0.3, "#24365e r0.4"), tube([[0.33, 0.1, 0.3], [0.38, 0.28, 0.33]], 0.008, PALEOAK), hit(0.4, 1.8, 0.35, 0, 0, 0.25)], "Look at the paint can", (0.33, 0.1, 0.3), (0.24, 0.3, 0.24),
                   ["Dusk, number four. The sky is due another coat.", "Under the lid someone has tried three blues and written “no” by two of them.", "Stars are touched in with the end of the brush."]),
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
    q += [b(0.21, 0.016, 0.15, 0.38, 0.78, -0.2, LEATHER, r=0.004), b(0.2, 0.03, 0.14, 0.38, 0.796, -0.2, PAPER), b(0.21, 0.012, 0.15, 0.38, 0.826, -0.2, LEATHER, r=0.004)]
    return prop(q, merge=True)


def clerk_chair():
    q = [s(0.5, 0.05, 0.46, 0, 0.42, 0, OAK, r=0.01), b(0.44, 0.045, 0.4, 0, 0.465, 0.01, COBALT, r=0.02), s(0.5, 0.8, 0.045, 0, 0.45, -0.21, OAK), *[b(0.05, 1.32, 0.05, x, 0, -0.21, OAK) for x in (-0.24, 0.24)], *[turned(0.42, 0.026, x, 0, 0.19, OAK) for x in (-0.22, 0.22)]]
    q += [b(0.06, 0.035, 0.44, x, 0.68, 0.0, OAK, r=0.01) for x in (-0.25, 0.25)] + [turned(0.22, 0.02, x, 0.46, 0.18, OAK) for x in (-0.25, 0.25)] + [sph(0.06, 0.07, 0.06, x, 1.31, -0.21, OAK, 10) for x in (-0.24, 0.24)]
    q += [prism(pointed_outline(0.15, 0.32, 0.2), 0.02, 0, 0.62, -0.18, DARKOAK), hit(0.5, 0.45, 0.46, 0, 0, 0)]
    return prop(q, seats=[{"at": [0, 0.51, 0.02], "size": [0.55, 1.1, 0.55]}], merge=True)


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
    "candle_stand": candle_stand(), "clerk_table": clerk_table(), "clerk_chair": clerk_chair(), "ballot": ballot_table(), "handbell": prop([], script=SCRIPT + "handbell"),
    "dictaphone": prop([b(0.3, 0.02, 0.2, 0, 0, 0, DARKOAK, r=0.006), b(0.27, 0.07, 0.17, 0, 0.02, 0, DARKOAK, r=0.01), b(0.22, 0.012, 0.13, 0, 0.09, 0, BRASS), *[b(0.012, 0.05, 0.05, x, 0.1, -0.02, BRASS) for x in (-0.09, 0.09)]], script=SCRIPT + "dictaphone", merge=False),
    "flower_stand": prop([lathe([[0.17, 0], [0.17, 0.05], [0.12, 0.08], [0.075, 0.14], [0.06, 0.3], [0.075, 0.6], [0.06, 0.75], [0.1, 0.84], [0.17, 0.88], [0.18, 0.93], [0, 0.93]], 0, 0, 0, CARVED, 8), hit(0.3, 0.93, 0.3, 0, 0, 0)], script=SCRIPT + "flower_stand", merge=True),
}


# --- The sacristy -------------------------------------------------------------------------------------

def press():
    """Wide shallow drawers for flat vestments. The wall is at z = 0; the script makes the drawers."""
    w, d, h = 2.1, 0.86, 1.02
    q = [s(w + 0.06, 0.07, d + 0.03, 0, 0, d / 2, OAK), s(w + 0.1, 0.05, d + 0.06, 0, h - 0.05, d / 2 + 0.01, OAK, r=0.012), b(w, h - 0.12, 0.02, 0, 0.07, 0.01, OAK), *[b(0.06, h - 0.12, d - 0.03, x, 0.07, d / 2, OAK) for x in (-w / 2 + 0.03, w / 2 - 0.03)], hit(w, h, d - 0.05, 0, 0, d / 2)]
    # On top: a mirror for the last look, a clothes brush, a pincushion
    q += [prism(pointed_outline(0.24, 0.42, 0.26), 0.03, 0.55, h + 0.02, 0.05, OAK), prism(pointed_outline(0.2, 0.38, 0.22), 0.01, 0.55, h + 0.06, 0.07, "#a9b0b8 r0.08 m1"), b(0.2, 0.02, 0.06, 0.12, h, 0.5, DARKOAK, r=0.006), b(0.19, 0.02, 0.05, 0.12, h + 0.02, 0.5, "#c2ae86 r1"), sph(0.1, 0.055, 0.1, -0.12, h, 0.42, BLUE), *[cyl(0.0025, 0.035, -0.12 + 0.03 * math.cos(i * 2.1), h + 0.04, 0.42 + 0.03 * math.sin(i * 2.1), STEEL) for i in range(5)]]
    q += [b(0.42, 0.012, 0.3, -0.7, h + i * 0.012, 0.4, LINEN if i % 2 else "#e6e1d4 r0.95", r=0.004) for i in range(5)] # Folded linen
    return prop(q, script=SCRIPT + "press", merge=True)


def robe_stand():
    return prop([*[tube([[0, 0.2, 0], [0.2 * math.cos(a), 0.05, 0.2 * math.sin(a)], [0.26 * math.cos(a), 0, 0.26 * math.sin(a)]], 0.016, OAK_LOOSE, sides=6) for a in (0.5, 2.1, 3.7, 5.3)], tube([[0, 0.12, 0], [0, 1.5, 0]], 0.02, OAK_LOOSE), tube([[-0.21, 1.36, 0], [-0.1, 1.44, 0], [0, 1.47, 0], [0.1, 1.44, 0], [0.21, 1.36, 0]], 0.02, OAK_LOOSE), sph(0.09, 0.11, 0.09, 0, 1.48, 0, OAK_LOOSE, 12), hit(0.45, 1.5, 0.35, 0, 0, 0)], script=SCRIPT + "robe", merge=True)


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
        q.append(b(1.4 - i * 0.12, 0.56, 0.5 - i * 0.055, 0, 1.58 + i * 0.54, (0.5 - i * 0.055) / 2, ASHLAR))
    q += [b(0.6, 0.02, 0.36, 0, 0.17, 0.26, IRON), *[b(0.02, 0.1, 0.34, x, 0.08, 0.26, IRON) for x in (-0.25, 0.25)], *[b(0.02, 0.09, 0.02, x, 0.19, 0.43, IRON) for x in (-0.28, -0.14, 0, 0.14, 0.28)]]
    q += [cyl(d, 0.46, x, y, z, m, turn=[0, t, 90]) for d, x, y, z, m, t in ((0.1, 0, 0.0, 0.22, "#2a1d14 r1", 4), (0.09, 0.02, 0.0, 0.33, "#33241a r1", -7), (0.08, -0.02, 0.08, 0.27, "#241911 r1", 12))]
    q += [sph(0.3, 0.05, 0.18, 0, 0.18, 0.27, "#ff7a2a g1.6", 10), sph(0.16, 0.05, 0.1, 0.12, 0.185, 0.24, "#ffa040 g2", 8)]
    # A tin and the batter jug on the shelf
    q += [lathe([[0, 0], [0.055, 0], [0.07, 0.05], [0.06, 0.12], [0.045, 0.15], [0.055, 0.17], [0.047, 0.17], [0.038, 0.15], [0, 0.14]], -0.6, 1.58, 0.42, "#cfc6ae r0.35", 18), tube([[-0.655, 1.7, 0.42], [-0.71, 1.68, 0.42], [-0.71, 1.62, 0.42], [-0.665, 1.61, 0.42]], 0.008, "#cfc6ae r0.35")]
    return prop(q, script=SCRIPT + "hearth", merge=True)


def bread_shelf():
    w = 1.25
    q = [*[s(0.04, 1.6, 0.36, k * w / 2, 0, 0.19, OAK) for k in (-1, 1)], *[b(w, 0.03, 0.36, 0, y, 0.19, OAK) for y in (0.12, 0.5, 0.88, 1.26)], b(w + 0.1, 0.04, 0.42, 0, 1.6, 0.2, OAK, r=0.01), b(w, 1.5, 0.015, 0, 0.1, 0.015, OAK), hit(w, 1.6, 0.34, 0, 0, 0.18)]
    crust = ("#9a6330 r0.85", "#a86f3a r0.85", "#8a5528 r0.85")
    loaf = lambda x, y, z, k, c: [sph(0.24 * k, 0.13 * k, 0.2 * k, x, y, z, c, 14)] + [b(0.12 * k, 0.012, 0.014, x, y + 0.121 * k, z + o, "#d8b27a r0.9", turn=[0, 20, 0], r=0.004) for o in (-0.04, 0.0, 0.04)]
    q += loaf(-0.42, 0.53, 0.2, 1, crust[0]) + loaf(-0.13, 0.53, 0.19, 0.92, crust[1]) + loaf(0.36, 0.53, 0.2, 1.05, crust[2]) + loaf(-0.4, 0.15, 0.2, 1.1, crust[2])
    q += [b(0.5, 0.2, 0.28, 0.2, 0.15, 0.19, "#c9bb98 r1", r=0.05), lathe([[0, 0], [0.09, 0], [0.11, 0.14], [0.09, 0.2], [0.1, 0.22], [0, 0.22]], -0.45, 1.29, 0.19, "#7a6250 r0.4", 18), lathe([[0, 0], [0.09, 0], [0.11, 0.14], [0.09, 0.2], [0.1, 0.22], [0, 0.22]], -0.2, 1.29, 0.19, "#8a7a66 r0.4", 18), cyl(0.18, 0.09, 0.12, 1.29, 0.19, TIN), cyl(0.186, 0.014, 0.12, 1.375, 0.19, TIN), tube([[0.32, 1.33, 0.2], [0.55, 1.33, 0.2]], 0.024, PALEOAK)]
    return prop(q, script=SCRIPT + "bread", merge=True)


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


SACRISTY = {"press": press(), "robe_stand": robe_stand(), "censer": censer_shelf(), "keys": key_board(), "hearth": hearth(), "bread": bread_shelf(), "flowers": flower_bench(), "safe": safe(), "beam": beam(4.4),
    "stool": prop([lathe([[0, 0], [0.17, 0], [0.18, 0.02], [0.17, 0.04], [0, 0.04]], 0, 0.44, 0, OAK, 20), *[tube([[0.09 * math.cos(a), 0.45, 0.09 * math.sin(a)], [0.17 * math.cos(a), 0, 0.17 * math.sin(a)]], 0.016, OAK, sides=7) for a in (0.4, 2.5, 4.6)], hit(0.3, 0.46, 0.3, 0, 0, 0)], seats=[{"at": [0, 0.48, 0], "size": [0.4, 0.6, 0.4]}], merge=True)}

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
    put("well", "well", AXIS, -6.75, 90)
    for herb, side, row in BEDS:
        put(f"bed_{herb}", "bed", *bed_at(side, row), herb=herb, side=-side)
    put("skeps", "skeps", -15.05, -12.35); put("sundial", "sundial", AXIS, -10.55); put("garden_bench", "garden_bench", -17.45, -11.0, 90)
    put("plants", "plants", 0, 0); put("birds", "birds", AXIS, -6.75); put("moths", "moths", -14.6, 0.35, y=2.75); put("evening", "evening", -19.0, -6.8, y=2.5)
    put("north_bench", "wall_bench", -15.6, FACES[2]); put("east_bench", "wall_bench", FACES[1], -4.4, -90)
    put("carrel_north", "carrel", FACES[0], -12.8, 90); put("carrel_south", "carrel", FACES[0], -0.95, 90)
    put("potting_bench", "potting_bench", -17.75, 0.93, 180); put("can", "can", -17.55, 0.9, 180, 0.86)
    put("lantern_south", "lantern", -14.6, 0.35, y=3.88); put("lantern_north", "lantern", -17.6, -13.95, y=3.88); put("lantern_east", "lantern", -13.3, -9.22, y=3.88)
    put("ladder", "ladder", -12.75, -13.9, -90)
    put("herbal", "herbal", -19.6, -12.8, 90, 0.737)
    read("cold", -19.63, -1.02, 90, 0.737, "cold"); read("rule", -15.05, -12.15, 0, 0.553, "bees"); read("list", -18.05, 0.86, 180, 0.862, "garden"); read("sky_note", -12.44, -12.9, -90, 1.5, "sky", standing=True, fixed=True)
    # The chapter house
    for i, (count, plain, x, z, yaw) in enumerate(STALLS):
        put(f"stalls_{i}", f"stalls_{count}{'_plain' if plain else ''}", x, z, yaw)
    put("names", "names", 0, 0); put("vault", "vault", *PILLAR); put("pillar_lights", "pillar_lights", *PILLAR); put("screen", "screen", SCREEN, 0)
    put("clerk_table", "clerk_table", -2.3, -12.45); put("clerk_chair", "clerk_chair", -2.3, -13.08); put("ballot", "ballot", -2.3, -7.45, 180)
    put("handbell", "handbell", -1.72, -12.42, y=0.78); put("dictaphone", "dictaphone", -2.92, -12.52, 0, 0.78)
    read("agenda", -2.42, -12.25, 0, 0.782, "agenda"); read("minutes", -2.12, -12.25, 0, 0.782, "minutes")
    put("flower_stand", "flower_stand", -0.9, -10.0)
    for i, (x, z) in enumerate(((-6.95, -13.9), (-6.95, -6.05), (2.45, -13.9), (2.45, -6.05))):
        put(f"candle_stand_{i}", "candle_stand", x, z)
    # The sacristy
    put("press", "press", 7.9, -12.05, -90); put("robe_stand", "robe_stand", 7.45, -14.2, -45); put("flowers", "flowers", 5.0, -14.5); put("censer", "censer", 3.68, -12.75, 90)
    put("keys", "keys", 3.42, -11.1, 90, 1.3); put("hearth", "hearth", 5.7, -5.1, 180); put("bread", "bread", 3.42, -6.75, 90); put("safe", "safe", 7.55, -6.6, -90); put("stool", "stool", 4.55, -6.0)
    for i, z in enumerate((-12.6, -10.1, -7.6)):
        put(f"beam_{i}", "beam", 5.62, z, y=4.78)
    read("vestry", 3.42, -11.95, 90, 1.5, "vestry", standing=True, fixed=True); read("silver", 7.62, -6.6, -90, 0.882, "silver"); read("thurifer", 3.66, -13.1, 90, 0.876, "thurifer")
    lights = [glow("cloister_lantern_south", -14.6, 0.35, 2.9, 0.9, 6, storey=AT), glow("cloister_lantern_north", -17.6, -13.95, 2.9, 0.8, 6, storey=AT), glow("cloister_lantern_east", -13.3, -9.22, 2.9, 0.7, 5, storey=AT), glow("cloister_sky_light", AXIS, -4.0, 4.3, 1.1, 8, DUSK, AT, rep=(1, 2, 0, -6)),
              glow("cloister_pillar", *PILLAR, 1.95, 1.0, 7, storey=AT, rep=None), glow("cloister_clerk", -2.3, -12.6, 1.3, 0.5, 4, storey=AT), glow("cloister_chapter_day", -2.4, -14.2, 2.6, 0.8, 7, DUSK, AT), glow("cloister_chapter_west", -6.9, -13.7, 1.9, 0.5, 5, storey=AT, rep=(1, 2, 0, 7.6)), glow("cloister_chapter_east", 2.4, -13.7, 1.9, 0.5, 5, storey=AT, rep=(1, 2, 0, 7.6)),
              glow("cloister_hearth_light", 5.7, -6.2, 0.9, 1.1, 5, "#ff9a4a", AT), glow("cloister_sacristy", 5.6, -10.6, 3.2, 0.9, 7, storey=AT)]
    return {"props": q, "lights": lights}


VIEWS = [{"name": n, "level": 76, "at": [x, y, z], "yaw": yaw, "pitch": pitch} for n, x, y, z, yaw, pitch in (
    ("garden", -16.05, 1.67, 0.5, 0, 0), ("well", -13.3, 1.67, -9.2, 105, -8), ("walk", -18.9, 1.67, -13.9, 188, 2), ("bees", -16.6, 1.67, -9.3, 330, -12), ("beds", -16.0, 1.67, -5.5, 200, -30),
    ("chapter", 2.6, 1.67, -8.6, 78, 8), ("chapter_west", -7.0, 1.67, -9.0, 285, 6), ("table", -2.3, 1.67, -10.9, 0, -28), ("ballot", -2.3, 1.67, -8.6, 180, -28),
    ("sacristy", 6.9, 1.67, -9.0, 35, -6), ("sacristy_south", 6.9, 1.67, -9.6, 150, -6), ("censer", 5.1, 1.67, -11.9, 100, -14), ("hearth", 5.6, 1.67, -8.4, 180, -14), ("carrel", -18.6, 1.67, -12.0, 52, -24), ("press", 5.2, 1.67, -12.2, 270, -14))]
