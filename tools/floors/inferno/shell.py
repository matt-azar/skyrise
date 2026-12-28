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
STRING = 0.05 # The boards that close the sides of a flight.
STEPS = WIDE - 2 * STRING - 0.04 # The outer side keeps clear of the edge of the floors.
THICK = 0.3 # From the steps to the underside, as the generator makes them.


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
            lines.append((name + "_corner", (x, north), (x, 9.8)))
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
              "stairs": on(below, stairs(f"{top}_flight", x - sign * .02, FOOT, 180, STEPS, 5.0, RUN, stone, y, rail=metal)),
              "rails": on(below + 1, rail(f"{top}_head_rail", (inner, HEAD), (inner, SHAFT[3]), metal))}
    if number < 17:
        pieces["landings"] += on(below, landing(f"{top}_foot", [a, 9.9, b, FOOT], 0, stone))
        pieces["rails"] += on(below, rail(f"{top}_foot_side", (inner, 9.9), (inner, FOOT), metal), rail(f"{top}_foot_end", (a, 9.9), (b, 9.9), metal))
    else: # Then it turns, and goes on down beside itself, outside the shaft.
        far = sign * (7 + WIDE)
        low, high = sorted((far, inner))
        pieces["landings"] += on(below, landing(f"{top}_turn", [low, 9.7, high, FOOT], y, stone))
        pieces["stairs"] += on(below, stairs(f"{top}_last", sign * (7 + WIDE / 2), FOOT + RUN, 0, STEPS, 5.0, RUN, stone, 0, rail=metal))
        pieces["rails"] += on(below, rail(f"{top}_turn_end", (low, 9.7), (high, 9.7), metal, y=y), rail(f"{top}_turn_inner", (inner, 9.7), (inner, FOOT), metal, y=y), rail(f"{top}_turn_outer", (far, 9.7), (far, FOOT), metal, y=y))
    return pieces


def _linings(number):
    """What closes the sides and the underside of the flight that goes down from a level."""
    sign, below = side(number), storey(number) - 1
    name = "inferno_flight_" + ("west" if sign < 0 else "east")
    if number < 17:
        return on(below, P(f"b{number}_lining", name, sign * (7 - WIDE / 2 - .02), FOOT, -90))
    return on(below, P(f"b{number}_lining", "inferno_flight_turn", sign * (7 - WIDE / 2 - .02), FOOT, -90, y=5.0),
              P(f"b{number}_lining_last", "inferno_flight_last", sign * (7 + WIDE / 2), FOOT + RUN, 90))


BRONZE, BRIGHT, PLASTER = "#7a5c3a r0.42 m0.5", "#c99c58 r0.38 m0.45", "#a89d88 r0.85"


def _lining(inner=0, head=True, foot=0.0):
    """Along x from the foot to the head of a flight. `inner` is the side, in z, that hangs in the open.
    `foot` is how wide the landing at its foot is."""
    slope = 5.0 / 28 / (RUN / 27)
    under = lambda x, drop: slope * (x - RUN) + 5.0 - THICK - drop
    at = lambda y, drop: RUN + (y - 5.0 + THICK + drop) / slope # Where the underside is so high.
    parts = []
    outline = [[at(0, .05), 0], [0, 0], [0, 5.0 / 28 + .03], [RUN - RUN / 27 - .05, 4.998], [RUN - .002, 4.998], [RUN - .002, under(RUN - .002, .05)]]
    line = [[at(0, -.02), 0], [at(0, -.02) - .06, 0], [RUN - .004, under(RUN - .004, -.055)], [RUN - .004, under(RUN - .004, -.02)]]
    for z in (-1, 1):
        parts.append(prism(outline, STRING, 0, 0, z * (STEPS + STRING) / 2, BRONZE))
        parts.append(prism(line, .012, 0, 0, z * (STEPS / 2 + STRING + .004), BRIGHT))
    parts.append(prism([[at(0, .025), 0], [at(0, .002), 0], [RUN - .006, under(RUN - .006, .002)], [RUN - .006, under(RUN - .006, .025)]], STEPS, 0, 0, 0, PLASTER))
    for i in range(28): # The edge of each step.
        x, y = i * RUN / 27 - (.003 if i == 27 else 0), (i + 1) * 5.0 / 28
        parts.append(b(.045, .012, STEPS - .01, x + .0185, y - .009, 0, BRIGHT))
    angle = math.degrees(math.atan(slope))
    for i in range(1, 6): # Ribs across, and one along the middle.
        x = at(0, .025) + (RUN - at(0, .025)) * i / 6
        parts.append(b(.05, .02, STEPS - .02, x, under(x, .042), 0, BRIGHT, turn=[0, 0, angle]))
    def platform(x0, x1, y, z0, z1, sides):
        """The underside of a landing, and its edges that can be seen."""
        parts.append(b(x1 - x0 - .02, .022, z1 - z0 - .02, (x0 + x1) / 2, y - THICK - .024, (z0 + z1) / 2, PLASTER))
        parts.append(b(x1 - x0 - .5, .014, z1 - z0 - .5, (x0 + x1) / 2, y - THICK - .036, (z0 + z1) / 2, BRONZE))
        for way in sides:
            across = way in ("low", "high")
            size = (.03, z1 - z0) if across else (x1 - x0, .03)
            x = {"low": x0 - .016, "high": x1 + .016}.get(way, (x0 + x1) / 2)
            z = {"left": z0 - .016, "right": z1 + .016}.get(way, (z0 + z1) / 2)
            parts.append(b(size[0], THICK + .05, size[1], x, y - THICK - .052, z, BRONZE))
            parts.append(b(size[0] + (.012 if across else 0), .03, size[1] + (0 if across else .012), x, y - THICK + .03, z, BRIGHT))
    a, c = -WIDE / 2, WIDE / 2
    a, c = (a - .02, c - .02) if inner < 0 else (a + .02, c + .02)
    if head:
        platform(RUN, RUN + 1.6, 5.0, a, c, ["left" if inner < 0 else "right"])
    if foot:
        alone = ["left" if inner < 0 else "right"] if foot == WIDE else ["left", "right"]
        platform((9.9 if foot == WIDE else 9.7) - FOOT, 0, 0, a if inner < 0 else c - foot, a + foot if inner < 0 else c, ["low", *alone])
    return prop(parts, merge=True)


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
    """Polished black marble with bronze let into it, on a stepped foot and under a stepped head."""
    parts = [s(PIER - .1, high, PIER - .1, 0, 0, 0, "marble_black"), s(PIER + .16, .34, PIER + .16, 0, 0, 0, "marble_black"), b(PIER + .04, .16, PIER + .04, 0, .34, 0, "marble_black"), b(PIER + .1, .03, PIER + .1, 0, .34, 0, BRIGHT)]
    for i, (wide, y, tall) in enumerate(((PIER, .84, .1), (PIER + .1, .74, .2), (PIER + .22, .54, .54))):
        parts += [b(wide, tall, wide, 0, high - y, 0, "marble_black"), b(wide + .03, .025, wide + .03, 0, high - y, 0, BRIGHT)]
    shaft = high - .5 - .84
    for way in range(4):
        turn = lambda across, out: ((across, out), (out, across), (across, -out), (-out, across))[way]
        size = lambda w, d: (w, d) if way % 2 == 0 else (d, w)
        for across, w, d, mat in ((-.31, .2, .05, "marble_black"), (.31, .2, .05, "marble_black"), (-.115, .03, .022, BRIGHT), (0, .03, .022, BRIGHT), (.115, .03, .022, BRIGHT)):
            x, z = turn(across, PIER / 2 - .05 + d / 2 - .002)
            wx, wz = size(w, d)
            parts.append(b(wx, shaft, wz, x, .5, z, mat))
        x, z = turn(0, PIER / 2 + .115)
        wx, wz = size(.34, .03)
        parts.append(b(wx, .3, wz, x, high - .42, z, BRIGHT))
    return prop(parts, merge=True)


PROPS = {"inferno_sight": {**prop([hit(.02, .02, .02, 0, 0, 0)]), "script": "res://game/finale/shaft_sight.gd"},
         "inferno_flight_west": _lining(-1, foot=WIDE), "inferno_flight_east": _lining(1, foot=WIDE),
         "inferno_flight_turn": _lining(1, foot=2 * WIDE), "inferno_flight_last": _lining(head=False),
         "inferno_pier": _pier(HIGH[12]), "inferno_pier_tall": _pier(HIGH[18]), "inferno_pier_lobby": _pier(HIGH[10])}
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
            props += _linings(number)
            more["rails"] += on(storey(number), *_rails(number, look["rail"]))
            for kind, pieces in _flight(number, look["stairs"], look["rail"]).items():
                more[kind] += pieces
    return rooms, walls, [P("shaft_sight", "inferno_sight", 0, -4.6), *props], more


def plain_lights(number):
    """For a level that has no file yet."""
    return [Lt(f"b{number}_plain", -12, 6, HIGH[number] - .1, (.6, .6), 2.0, 12, "#ffcf94", rep=(2, 2, 24, 16))]
