"""The shell of the new Inferno: nine stories round one square shaft under the building.

Storey 0 is B18 and storey 8 is B10. Everything here is [x, z] in meters, with the elevator at
[0, 0] and the shaft in front of it. The player steps out of the elevator on B10, walks half
way round a gallery and takes the next flight down, eight times. The flights stand in the
shaft by turns on its west and east side, so that every gallery is walked half round.
"""
from floor_kit import *

WEST, EAST, NORTH, SOUTH = -18, 18, -5, 29 # The outer walls.
SHAFT = [-7, 8, 7, 22] # West, north, east, south.
UP = {18: -89, 17: -79, 16: -74, 15: -69, 14: -64, 13: -59, 12: -54, 11: -49, 10: -44} # As in data/building.json.
HIGH = {number: 4.7 for number in UP} | {18: 9.7, 10: 6.6} # Ceilings.
WIDE = 2.3 # A flight.
RUN = 8.4 # For five meters.
HEAD, FOOT = 20.4, 12.0 # Where a flight starts and ends, in z. All go down to the north.
PIER = 0.9


def storey(number):
    return 18 - number


def side(number):
    """Which side of the shaft the flight down from a level is on: -1 west, 1 east."""
    return -1 if number % 2 == 0 else 1


def _rails(number, metal):
    """Round the shaft, but for the ends of the flight that comes down and the one that goes on."""
    west, north, east, south = SHAFT
    lines = [("north", (west, north), (east, north))]
    arrives, leaves = -side(number) if number > 10 else 0, side(number)
    for name, sign, x in (("west", -1, west), ("east", 1, east)):
        start, end = north, south
        if arrives == sign:
            start = FOOT # The foot of a flight takes the corner.
        if leaves == sign:
            end = HEAD
        if arrives == sign:
            lines.append((name + "_corner", (x, north), (x, 9.9)))
        lines.append((name, (x, start), (x, end)))
    a, b = west, east
    if leaves == -1:
        a = west + WIDE
    else:
        b = east - WIDE
    lines.append(("south", (a, south), (b, south)))
    return [rail(f"b{number}_shaft_{name}", from_, to, metal) for name, from_, to in lines]


def _flight(number, stone, metal):
    """From a level down to the next: a landing at the head, five meters of steps, a landing at the foot."""
    sign, below = side(number), storey(number) - 1
    x = sign * (7 - WIDE / 2)
    inner = sign * (7 - WIDE)
    a, b = sorted((sign * 7, inner))
    y = 5.0 if number == 17 else 0.0 # The last goes on for five meters more.
    top = f"b{number}"
    pieces = {"landings": on(below + 1, landing(f"{top}_head", [a, HEAD, b, SHAFT[3]], 0, stone)),
              "stairs": on(below, stairs(f"{top}_flight", x, FOOT, 180, WIDE, 5.0, RUN, stone, y, rail=metal)),
              "rails": on(below + 1, rail(f"{top}_head_rail", (inner, HEAD), (inner, SHAFT[3]), metal))}
    if number < 17:
        pieces["landings"] += on(below, landing(f"{top}_foot", [a, 9.9, b, FOOT], 0, stone))
        pieces["rails"] += on(below, rail(f"{top}_foot_side", (inner, 9.9), (inner, FOOT), metal), rail(f"{top}_foot_end", (a, 9.9), (b, 9.9), metal))
    else: # Then it turns, and goes on down beside itself, outside the shaft.
        far = sign * (7 + WIDE)
        low, high = sorted((far, inner))
        pieces["landings"] += on(below, landing(f"{top}_turn", [low, 9.7, high, FOOT], y, stone))
        pieces["stairs"] += on(below, stairs(f"{top}_last", sign * (7 + WIDE / 2), FOOT + RUN, 0, WIDE, 5.0, RUN, stone, 0, rail=metal))
        pieces["rails"] += on(below, rail(f"{top}_turn_end", (low, 9.7), (high, 9.7), metal, y=y), rail(f"{top}_turn_inner", (inner, 9.7), (inner, FOOT), metal, y=y), rail(f"{top}_turn_outer", (far, 9.7), (far, FOOT), metal, y=y))
    return pieces


def _story(number, look):
    """Rooms and walls of a level. The areas may put more walls in, but the way round stays open."""
    top, high = f"b{number}", HIGH[number]
    inside, outside = look["wall"], look.get("outer", look["wall"])
    rooms = [room(f"{top}_hall", [WEST, 1.3, EAST, SOUTH], look["floor"], look["ceiling"], high),
             room(f"{top}_west", [WEST, NORTH, -8, 1.3], look.get("west", look["floor"]), look["ceiling"], high),
             room(f"{top}_east", [8, NORTH, EAST, 1.3], look.get("east", look["floor"]), look["ceiling"], high)]
    walls = [wall(f"{top}_core_south", [-8, 1.3], [8, 1.3], inside, [gap("elevator", 8, 1.2, 2.2)], height=high)]
    for name, a, c, what in (("core_west", [-8, NORTH], [-8, 1.3], inside), ("core_east", [8, NORTH], [8, 1.3], inside), ("core_north", [-8, NORTH], [8, NORTH], inside),
                             ("north_west", [WEST, NORTH], [-8, NORTH], outside), ("north_east", [8, NORTH], [EAST, NORTH], outside), ("outer_west", [WEST, NORTH], [WEST, SOUTH], outside),
                             ("outer_east", [EAST, NORTH], [EAST, SOUTH], outside), ("outer_south", [WEST, SOUTH], [EAST, SOUTH], outside)):
        walls.append(wall(f"{top}_{name}", a, c, what, height=high))
    return on(storey(number), *rooms), on(storey(number), *walls)


def _piers(number):
    """The building's steel, cased in stone, stands at the shaft's corners and goes through every level."""
    # At the corners of the gallery, clear of the flights, and halfway along the outer aisles.
    return [P(f"b{number}_pier_{i + 1}", "inferno_pier_tall" if number == 18 else "inferno_pier_lobby" if number == 10 else "inferno_pier", x, z)
            for i, (x, z) in enumerate(((-7.75, 7.25), (7.75, 7.25), (-7.75, 22.75), (7.75, 22.75), (0, 22.75))[:4 if number == 18 else 5])] # From the middle of B18's south wall the giant is seen whole.


def _pier(high):
    half = PIER / 2
    return prop([s(PIER, high, PIER, 0, 0, 0, "deep_stone"), b(PIER + .16, .32, PIER + .16, 0, 0, 0, "marble_black"), b(PIER + .1, .07, PIER + .1, 0, .32, 0, "hotel_brass"),
                 b(PIER + .22, .26, PIER + .22, 0, high - .26, 0, "deep_stone"), b(PIER + .1, .06, PIER + .1, 0, high - .32, 0, "hotel_brass"),
                 *[b(.12, high - .8, .05, x, .42, z, "deep_stone") for x in (-.25, 0, .25) for z in (-half, half)],
                 *[b(.05, high - .8, .12, x, .42, z, "deep_stone") for z in (-.25, 0, .25) for x in (-half, half)]])


PROPS = {"inferno_pier": _pier(HIGH[12]), "inferno_pier_tall": _pier(HIGH[18]), "inferno_pier_lobby": _pier(HIGH[10])}
LOOK = {"floor": "deep_flags", "ceiling": "basement_concrete", "wall": "deep_ashlar", "stairs": "marble_black", "rail": "hotel_brass"}


def build(looks):
    """All of the shell, with the surfaces that each level's own file asks for."""
    rooms, walls, props = [], [], []
    more = {"wells": [well("shaft", SHAFT, 0, 8, "deep_stone")], "stairs": [], "landings": [], "rails": []}
    for number in UP:
        look = LOOK | looks.get(number, {})
        a, c = _story(number, look)
        rooms += a
        walls += c
        props += on(storey(number), *_piers(number))
        if number < 18:
            more["rails"] += on(storey(number), *_rails(number, look["rail"]))
            for kind, pieces in _flight(number, look["stairs"], look["rail"]).items():
                more[kind] += pieces
    return rooms, walls, props, more


def plain_lights(number):
    """For a level that has no file yet."""
    return [Lt(f"b{number}_plain", -12, 6, HIGH[number] - .1, (.6, .6), 2.0, 12, "#ffcf94", rep=(2, 2, 24, 16))]
