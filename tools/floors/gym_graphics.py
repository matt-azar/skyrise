"""The club's graphics on levels 18 to 20: painted stripes, numerals and athletes, the
badge, signs, posters and photographs.

Paint is cut out of the drawings in tools/gym/figures.py as flat shapes a few millimeters
off the wall. A Wall collects what is painted on one wall and becomes one prop, so it is
drawn in one go. Signs and pictures come from the sheets of tools/gym/graphics_sheets.py.
"""
import sys
from gym_kit import *

sys.path.insert(0, str(R / "tools/gym"))
import figures as fig

KINDS, PROPS, LIGHTS = {}, [], []
PAINT = {fig.WHITE: WHITE, fig.INK: INK, fig.COBALT: COBALT, fig.SKY: SKY, fig.ORANGE: ORANGE, fig.YELLOW: YELLOW, fig.GREEN: GREEN}
c_white, c_ink, c_cobalt, c_sky, c_orange, c_yellow, c_green = PAINT
OFF = 0.012 # How far prints stand off the wall.
STEP, WIDE = 0.23, 0.21 # From one stripe to the next, and a stripe's width.
LOW, MID, HIGH = 2.68, 3.14, 3.60 # The band above the doorways.


def lane(i):
    """The height of one of the band's four stripes, 0 the lowest. 0.5 is between the first two."""
    return MID + (i - 1.5) * STEP


def cut(shape, color, depth, front, flat=False):
    """A flat shape whose front stands `front` off the wall. A flat one lies on the floor, with up as north."""
    ys = max(p[1] for p in shape)
    xs = 2 * max(abs(p[0]) for p in shape)
    made = {"size": [rn(xs), rn(ys), rn(depth)], "at": [0, 0, round(front - depth / 2, 5)], "material": PAINT[color], "solid": False, "shape": "prism",
            "points": [[round(x, 3), round(y, 3)] for x, y in clean(shape)]}
    if flat:
        made["at"] = [0, round(front - depth / 2 - ys / 2, 5), rn(-ys / 2)]
        made["turn"] = [-90, 0, 0]
    return made


def clean(shape):
    out = []
    for p in shape:
        if not out or math.dist(p, out[-1]) > 0.002:
            out.append(p)
    if math.dist(out[0], out[-1]) < 0.002:
        out.pop()
    return out


class Wall:
    """Paint on one wall. `along` counts x or z in the world, up counts from the storey's floor."""
    def __init__(self, name, storey, axis, at, faces, high=3.75, start=0.0, end=0.0):
        self.name, self.storey, self.axis, self.at, self.faces, self.high = name, storey, axis, at, faces, high
        self.yaw = {("z", 1): 0, ("z", -1): 180, ("x", 1): 90, ("x", -1): 270}[(axis, faces)]
        self.sign = 1 if self.yaw in (0, 270) else -1 # Whether along grows to the right.
        self.middle = (start + end) / 2
        self.area = sorted((self.u(start), self.u(end))) if start != end else None
        self.boxes, self.count = [], 0

    def u(self, along):
        return (along - self.middle) * self.sign

    def add(self, color, shape, layer=0):
        """A shape already in wall coordinates."""
        if self.area:
            shape = fig.clip(shape, self.area[0], 0.0, self.area[1], self.high)
        if len(shape) < 3:
            return
        self.count += 1
        self.boxes.append(cut(shape, color, 0.004, 0.004 + layer * 0.002 + self.count % 8 * 0.00015))

    def stripe(self, color, path, wide=WIDE, radius=0.8, aside=0.0, layer=0):
        self.add(color, fig.stripe([(self.u(a), y) for a, y in path], wide, radius, aside * self.sign), layer)

    def band(self, colors, path, radius=0.8, wide=WIDE, step=STEP, layer=0):
        """Stripes side by side. The first is on the left for someone who faces the wall and follows the path."""
        for i, color in enumerate(colors):
            self.add(color, fig.stripe([(self.u(a), y) for a, y in path], wide, radius, ((len(colors) - 1) / 2 - i) * step), layer)

    def draw(self, drawing, along, y, scale, layer=1, **more):
        for color, shape in fig.moved(drawing, self.u(along), y, scale, **more):
            self.add(color, shape, layer)

    def figure(self, name, along, y, scale, body=c_ink, accent=c_orange, layer=2, **more):
        self.draw(fig.figure(name, body, accent), along, y, scale, layer, **more)

    def rings(self, along, y, colors, wide, first=0.0, layer=0, start=0, end=360):
        for i, color in enumerate(colors):
            inner = first + i * wide
            if inner <= 0 and end - start == 360:
                self.add(color, fig.disc(self.u(along), y, wide, 72), layer)
            else:
                half = (start + end) / 2
                for a, b_ in ((start, half), (half, end)) if end - start > 180 else ((start, end),):
                    self.add(color, fig.band(self.u(along), y, inner, inner + wide - 0.02, a, b_), layer)

    def done(self):
        kind = "gym_graphics_wall_" + self.name
        KINDS[kind] = prop(self.boxes, merge=True)
        x, z = (self.middle, self.at) if self.axis == "z" else (self.at, self.middle)
        PROPS.extend(at_storey(self.storey, P("graphics_wall_" + self.name, kind, x, z, self.yaw)))


class Floor:
    """Paint on the floor. Points are [x, z]."""
    def __init__(self, name, storey, south):
        self.name, self.storey, self.south, self.boxes = name, storey, south, []

    def band(self, colors, path, radius=0.8, wide=0.15, step=0.17):
        """The first color is on the left for someone walking along the path."""
        for i, color in enumerate(colors):
            shape = fig.stripe([(x, self.south - z) for x, z in path], wide, radius, ((len(colors) - 1) / 2 - i) * step)
            self.boxes.append(cut(shape, color, 0.003, 0.004 + len(self.boxes) % 8 * 0.0002, True))

    def done(self):
        kind = "gym_graphics_floor_" + self.name
        KINDS[kind] = prop(self.boxes, merge=True)
        PROPS.extend(at_storey(self.storey, P("graphics_floor_" + self.name, kind, 0, self.south)))


def at_storey(storey, *items):
    return up(storey, *items) if storey else list(items)


def print_(storey, id, art, x, z, yaw, y, mount="frame", **more):
    """x and z are on the wall's face. The print stands clear of the paint."""
    if "hangs" not in more:
        x, z = x + OFF * {90: 1, 270: -1}.get(yaw, 0), z + OFF * {0: 1, 180: -1}.get(yaw, 0)
    PROPS.extend(at_storey(storey, P("graphics_" + id, "gym_graphics_print", x, z, yaw, y, art=art, mount=mount, **more)))


def look(storey, id, art, x, z, yaw, y, mount="frame", prompt="Look at the poster", **more):
    print_(storey, id, art, x, z, yaw, y, mount, look=True, prompt=prompt, **more)


def photo(storey, id, art, x, z, yaw, y=1.5, **more):
    look(storey, id, art, x, z, yaw, y, "dark", "Look at the photograph", **more)


def sign(storey, id, art, x, z, yaw, y=MID, **more):
    print_(storey, id, art, x, z, yaw, y, "plate", **more)


def hang(storey, id, art, x, z, yaw, drop=0.35, y=3.75, **more):
    print_(storey, id, art, x, z, yaw, y, "plate", hangs=drop, **more)



# --- Painted walls. Faces stand 0.1 off a wall's line, 0.15 at the outside. ---
S, N, E, W = 1, -1, 1, -1 # Which way a wall faces.


def numerals(wall, text, color, along):
    """Taller than the wall, so floor and ceiling crop them."""
    wall.draw([[color, shape] for shape in fig.digits(text)], along, -0.3, 4.3, 1)


# Level 18: green to the lockers, orange, yellow and sky to the stairs, blue and ink to the gallery.
w = Wall("lobby_north", 0, "z", 1.4, S, start=-7.9, end=7.9)
w.band([c_green, c_orange, c_yellow, c_sky], [(-1.22, 0), (-1.22, MID), (-7.9, MID)])
w.band([c_ink, c_cobalt], [(1.22, 0), (1.22, MID), (7.9, MID)], wide=0.44, step=0.46)
numerals(w, "18", c_orange, 2.55)
w.done()
w = Wall("lobby_east", 0, "x", 7.9, W, start=1.4, end=14.85)
w.band([c_ink, c_cobalt], [(1.4, MID), (4.25, MID), (4.25, 0)], wide=0.44, step=0.46)
w.done()
w = Wall("lobby_west", 0, "x", -7.9, E, start=1.4, end=14.85)
w.band([c_green], [(1.4, lane(0)), (4.55, lane(0)), (4.55, 0)], radius=0.6)
slope = 4.0 / 6.2 # As steep as the stairs beside it.
w.band([c_orange, c_yellow, c_sky], [(1.4, 3.255), (10.36, 3.255), (13.85, 3.255 - 3.49 * slope), (14.85, 3.255 - 3.49 * slope)], radius=1.2)
w.done()

# Level 19: orange and sky over the doorway to the court, blue to the pool, yellow down onto the training floor.
w = Wall("training_north", 1, "z", 1.4, S, start=-7.9, end=7.9)
w.band([c_green, c_ink, c_orange, c_sky], [(-1.22, 0), (-1.22, MID), (-7.9, MID)])
w.band([c_cobalt, c_yellow], [(1.22, 0), (1.22, MID), (7.9, MID)], wide=0.44, step=0.46)
numerals(w, "19", c_ink, 2.55)
w.done()
w = Wall("training_west", 1, "x", -7.9, E, start=1.4, end=14.85)
w.band([c_green, c_ink], [(1.4, lane(0.5)), (2.28, lane(0.5)), (2.28, 0)], radius=0.45)
w.band([c_orange, c_sky], [(1.4, lane(2.5)), (5.30, lane(2.5)), (5.30, 0)])
w.done()
w = Wall("training_east", 1, "x", 7.9, W, start=1.4, end=14.85)
w.band([c_yellow], [(1.4, lane(0.5)), (2.3, lane(0.5)), (2.3, 0)], radius=0.45, wide=0.44)
w.band([c_cobalt], [(1.4, lane(2.5)), (5.32, lane(2.5)), (5.32, 0)], wide=0.42)
w.done()

# Level 20: every color runs out of the doors and all the way round the open wells.
crown = [c_yellow, c_orange, c_sky, c_cobalt]
w = Wall("cardio_north", 2, "z", 1.4, S, start=-8.1, end=8.1)
w.band(crown, [(-1.22, 0), (-1.22, MID), (-8.1, MID)])
w.band(crown[::-1], [(1.22, 0), (1.22, MID), (8.1, MID)])
numerals(w, "20", c_cobalt, 2.35)
w.done()

# The core seen from the court. The scoreboard and banners hang in front of it.
w = Wall("court_core", 1, "x", -8.1, W, 7.75, start=-15.0, end=5.6)
w.band([c_sky, c_orange], [(5.31, 0), (5.31, 2.96), (-8.85, 2.96), (-8.85, 0)], radius=0.6)
w.band(crown, [(1.4, 4 + MID), (-13.1, 4 + MID)])
w.done()
# And from the pool: a diver on the way down to a swimmer who is not looking.
w = Wall("pool_core", 1, "x", 8.1, E, 7.75, start=-15.0, end=5.6)
w.band([c_cobalt, c_sky], [(5.31, 0), (5.31, 2.96), (-8.85, 2.96), (-8.85, 0)], radius=0.6)
w.band(crown[::-1], [(1.4, 4 + MID), (-13.1, 4 + MID)])
w.done()
w = Wall("pool_diver", 1, "x", 8.1, E, 7.75, start=-4.9, end=1.3)
for i, color in enumerate((c_cobalt, c_sky, c_cobalt)):
    w.add(color, fig.wave(-3.1, 3.1, 3.62 - i * 0.18 + 0.12, 0.09, 1.24, 0.17), 1)
w.figure("diver", -1.6, 4.1, 2.35, c_ink, c_cobalt)
w.done()

# The stripes above the windows upstairs, all the way round the track and the pool.
for name, axis, at, faces, a, b_ in (("track_north", "z", -14.85, S, -19.85, 19.85), ("track_south", "z", 14.85, N, -19.85, 19.85), ("track_west", "x", -19.85, E, -14.85, 14.85), ("track_east", "x", 19.85, W, -14.85, 14.85)):
    w = Wall(name, 2, axis, at, faces, start=a, end=b_)
    for i, color in enumerate((c_orange, c_yellow)):
        w.stripe(color, [(a, 3.44 + i * 0.17), (b_, 3.44 + i * 0.17)], 0.15)
    w.done()
for name, axis, at, faces, a, b_ in (("pool_north", "z", -14.85, S, 8.1, 19.85), ("pool_south", "z", 14.85, N, 8.1, 19.85), ("pool_east", "x", 19.85, W, -14.85, 14.85)):
    w = Wall(name, 1, axis, at, faces, start=a, end=b_)
    half = (b_ - a) / 2
    w.add(c_cobalt, fig.wave(-half, half, 3.53, 0.05, 1.2, 0.13, 0.0, 10))
    w.done()
for name, axis, at, faces, a, b_ in (("court_north", "z", -14.85, S, -19.85, -8.1), ("court_south", "z", 14.85, N, -19.85, -8.1), ("court_west", "x", -19.85, E, -14.85, 14.85)):
    w = Wall(name, 1, axis, at, faces, start=a, end=b_)
    for i, color in enumerate((c_orange, c_ink, c_orange, c_sky)):
        w.stripe(color, [(a, lane(i)), (b_, lane(i))])
    if name != "court_west": # A player as tall as the wall, on the run-up side of each basket.
        w.rings(-17.75, 0.0, [c_orange, c_white, c_orange], 0.55, 0.0, 1, 0, 180)
        w.figure("shooter", -17.75, 0.12, 2.68, c_ink, c_yellow, 3, flip=name == "court_south")
    w.done()

# Above the doorways of the hall, a tumbler and someone on the rings, at twice the height of a person.
w = Wall("hall_west", 1, "x", -7.9, E, 7.75, start=-13.2, end=-5.1)
w.rings(-9.15, 3.35, [c_sky, c_white, c_sky, c_white, c_sky, c_white, c_sky], 0.52, 0.0, 0, 0, 180)
w.figure("tumbler", -9.15, 3.35, 3.7, c_ink)
w.done()
w = Wall("hall_east", 1, "x", 7.9, W, 7.75, start=-13.2, end=-5.1)
w.rings(-9.15, 3.35, [c_sky, c_white, c_sky, c_white, c_sky, c_white, c_sky], 0.52, 0.0, 0, 0, 180)
w.figure("gymnast", -9.15, 3.35, 3.3, c_ink, c_orange)
w.done()

# Level 18: people the size of people, where a wall between other things is free.
w = Wall("boxing", 0, "x", -7.9, E, start=-10.0, end=-8.0)
w.rings(-9.02, 1.2, [c_orange, c_white, c_orange], 0.32)
w.figure("boxer", -8.95, 0.13, 1.95, c_ink, c_orange)
w.done()
w = Wall("lockers", 0, "z", 14.85, N, start=-19.0, end=-8.6)
w.figure("bather", -10.05, 0.13, 1.85, c_ink, c_green)
w.figure("shower", -14.0, 0.13, 1.8, c_ink, c_green)
w.done()

# --- The badge. ---
KINDS["gym_graphics_court_badge"] = prop([{**cut([(x, y) for x, y in shape], color, 0.003, 0.004 + i * 0.0004, True)} for i, (color, shape) in enumerate(fig.moved(fig.badge(), 0, 2, 1.6))], merge=True)
for piece in KINDS["gym_graphics_court_badge"]["boxes"]: # Drawn 2 m up so every height is above 0, then moved back.
    piece["at"][2] = rn(piece["at"][2] + 2)
PROPS += up(1, P("graphics_court_badge", "gym_graphics_court_badge", -13.3, 0, 90))
KINDS["gym_graphics_badge"] = prop([cut(shape, color, 0.03, 0.03 + i * 0.0015) for i, (color, shape) in enumerate(fig.moved(fig.badge(), 0, 1.1, 1.1))], merge=True)
PROPS.append(P("graphics_badge", "gym_graphics_badge", 0, 9.6, 180, 1.47)) # On the screen wall behind the front desk.
KINDS["gym_graphics_pool_badge"] = prop(script="gym/graphics_mosaic")
PROPS.append(P("graphics_pool_badge", "gym_graphics_pool_badge", 14.35, 7, 270, 4 - 0.12 - 1.2 + 0.004))

# --- Stripes on the floor, out of the elevator. ---
f = Floor("lobby", 0, 15)
f.band([c_green], [(-0.425, 1.42), (-0.425, 3.5), (-8.1, 3.5)], 0.9)
f.band([c_sky, c_yellow, c_orange], [(-0.085, 1.42), (-0.085, 4.75), (-5.4, 4.75), (-5.4, 14.05), (-7.12, 14.05), (-7.12, 13.15)])
f.band([c_cobalt, c_ink], [(0.34, 1.42), (0.34, 2.9), (8.1, 2.9)], 0.7)
f.done()
f = Floor("gallery", 0, 4)
f.band([c_white, c_orange], [(8.1, 2.9), (9.25, 2.9), (9.25, -7.4), (8.1, -7.4)], 0.5)
f.done()
f = Floor("training", 1, 15)
f.band([c_sky, c_orange], [(-0.34, 1.42), (-0.34, 3.9), (-8.1, 3.9)])
f.band([c_green, c_ink], [(0.0, 1.42), (0.0, 5.2), (-7.0, 5.2), (-7.0, 6.75)])
f.band([c_yellow], [(0.255, 1.42), (0.255, 7.0)])
f.band([c_cobalt], [(0.425, 1.42), (0.425, 3.9), (8.1, 3.9)])
f.done()
f = Floor("cardio", 2, 15)
f.band([c_sky, c_cobalt], [(0.255, 1.42), (0.255, 5.7), (7.05, 5.7), (7.05, 6.75)])
f.band([c_yellow, c_orange], [(-0.085, 1.42), (-0.085, 13.1)])
f.done()

# --- Runners upstairs, in a row under the stripes. Five are always there. The others come one at a time. ---
RUNNERS = [c_orange, c_cobalt, c_yellow, c_ink, c_green, c_sky, c_orange, c_cobalt, c_yellow, c_ink, c_green]
for color in dict.fromkeys(RUNNERS):
    KINDS["gym_graphics_runner_" + {c_orange: "orange", c_cobalt: "cobalt", c_yellow: "yellow", c_ink: "ink", c_green: "green", c_sky: "sky"}[color]] = prop(
        [cut(shape, color, 0.004, 0.004 + i * 0.00015) for i, (_, shape) in enumerate(fig.figure("runner", color, scale=0.57))], merge=True, script="gym/graphics_late_runner")
NAMES = {c_orange: "orange", c_cobalt: "cobalt", c_yellow: "yellow", c_ink: "ink", c_green: "green", c_sky: "sky"}
for i, color in enumerate(RUNNERS): # The first in line is nearest the elevator.
    PROPS += up(2, P(f"graphics_runner_{i + 1}", "gym_graphics_runner_" + NAMES[color], -3.05 - i * 0.44, 1.4, 0, 2.1, comes=max(1, i - 3)))

# --- Signs, level 18. A plate on a painted wall stands clear of the paint. ---
KINDS["gym_graphics_print"] = prop(script="gym/graphics_print")
sign(0, "to_lockers", "lintel_lockers", -7.9, 3.5, 90)
sign(0, "to_gallery", "lintel_gallery", 7.9, 2.9, 270)
hang(0, "to_studio", "lintel_studio_boxing", 6.3, 2.9, 270)
hang(0, "to_stairs", "lintel_stairs_up", -6.1, 14.05, 90)
sign(0, "lockers_out", "lintel_lobby", -8.1, 3.5, 270, 2.95)
sign(0, "lockers_baths", "lintel_baths", -10.4, 3.1, 0, 2.95)
sign(0, "baths_lockers", "lintel_lockers", -10.4, 2.9, 180, 2.95)
sign(0, "baths_boxing", "lintel_boxing", -8.1, -7.4, 270, 2.5)
sign(0, "boxing_baths", "lintel_baths", -7.9, -7.4, 90, 2.5)
sign(0, "boxing_studio", "lintel_studio", 0.4, -7.4, 270, 2.95)
sign(0, "studio_boxing", "lintel_boxing", 0.6, -7.4, 90, 2.95)
sign(0, "studio_gallery", "lintel_gallery", 7.9, -7.4, 270, 2.75)
sign(0, "gallery_studio", "lintel_studio_boxing", 8.1, -7.4, 90, 2.5)
sign(0, "gallery_lobby", "lintel_lobby", 8.1, 2.9, 90, 2.95)
sign(0, "gallery_pump", "plate_pump", 9.95, 4.1, 180, 1.6)
sign(0, "passage_pump", "plate_pump", 19.15, 4.1, 180, 2.35)
sign(0, "gallery_service", "plate_service", 19.15, -12.8, 180, 2.35)
look(0, "directory", "directory_18", -1.63, 1.4, 0, 1.55, "plate", "Read the directory")
look(0, "rules_studio", "rules_studio", 0.6, -5.5, 90, 1.6, "dark", "Read the rules")
look(0, "rules_gallery", "rules_gallery", 8.1, 1.75, 90, 1.6, "dark", "Read the rules")
# Level 19.
sign(1, "to_court", "lintel_court", -7.9, 3.9, 90)
sign(1, "to_pool", "lintel_pool", 7.9, 3.9, 270)
sign(1, "court_weights", "lintel_weights", -8.1, 3.9, 270, 2.96)
sign(1, "pool_weights", "lintel_weights", 8.1, 3.9, 90, 2.96)
sign(1, "court_hall", "lintel_hall", -8.1, -7.6, 270, 2.96)
sign(1, "pool_hall", "lintel_climbing", 8.1, -7.6, 90, 2.96)
sign(1, "hall_court", "lintel_court", -7.9, -7.6, 90, 2.95)
sign(1, "hall_pool", "lintel_pool", 7.9, -7.6, 270, 2.95)
hang(1, "stairs_down", "lintel_stairs_down", -7.05, 6.2, 180)
hang(1, "stairs_up", "lintel_stairs_track", 6.1, 14.05, 270)
look(1, "directory", "directory_19", -1.63, 1.4, 0, 1.55, "plate", "Read the directory")
look(1, "rules_pool", "rules_pool", 8.1, 2.1, 90, 1.6, "dark", "Read the rules")
look(1, "rules_weights", "rules_weights", -7.9, 1.73, 90, 1.6, "dark", "Read the rules")
look(1, "rules_hall", "rules_hall", -7.9, -6.1, 90, 1.6, "dark", "Read the rules")
# Level 20.
hang(2, "stairs_down", "lintel_stairs_back", 7.05, 6.2, 180)
hang(2, "to_track", "lintel_track", 0, 12.9, 180)
look(2, "directory", "directory_20", -1.63, 1.4, 0, 1.55, "plate", "Read the directory")

# --- Posters and photographs. ---
photo(0, "staff", "staff", -7.0, 1.4, 0, 1.6)
look(0, "relay", "relay", -7.9, 12.45, 90, 3.05)
for i, (art, frame) in enumerate((("night", "frame"), ("team_swim", "dark"), ("mile", "dark"), ("regatta", "dark"), ("swim", "frame"))):
    look(0, "gallery_" + art, art, 8.1, 0.45 - i * 1.18, 90, 1.6, frame, "Look at the photograph" if art in ("team_swim", "regatta") else "Look at the poster", lit=True, enlarge=1.15)
look(0, "quiet", "quiet", 0.4, -9.0, 270, 1.65)
look(1, "league", "league", -8.1, 0.9, 270, 1.65)
photo(1, "team_court", "team_court", -8.1, -0.05, 270, 1.65)
photo(1, "high_jump", "high_jump", -8.1, -1.0, 270, 1.65)
look(1, "diving", "diving", 8.1, 0.9, 90, 1.65)
photo(1, "high_dive", "high_dive", 8.1, -0.05, 90, 1.65)
look(1, "lift", "lift", -7.9, 14.5, 90, 1.65)
look(1, "row", "row", 7.9, 14.4, 270, 1.65)
look(2, "around", "around", -3.7, 1.4, 0, 1.6, "dark")

look(0, "club", "club", -6.05, 1.4, 0, 1.6)
look(0, "steam", "steam", -8.8, 2.9, 180, 1.65)
look(0, "stand", "stand", 7.9, -5.95, 270, 1.65, "dark")
photo(1, "hurdles", "hurdles", -8.1, -1.95, 270, 1.65)
photo(1, "team_relay", "team_relay", -8.1, -2.9, 270, 1.65)
photo(1, "fencers", "fencers", -8.1, -3.85, 270, 1.65)
look(1, "shower", "shower", 8.1, -1.0, 90, 1.65)
photo(1, "vault", "vault", 8.1, -1.95, 90, 1.65)
photo(1, "rowers", "rowers", 7.9, 1.73, 270, 1.65)
look(1, "climb", "climb", -9.4, -14.85, 0, 1.65)
look(1, "gala", "gala", -9.4, 14.85, 180, 1.65)
look(1, "falling", "falling", -7.9, -13.3, 90, 1.65)
photo(1, "falling_class", "falling_class", -7.9, -14.2, 90, 1.65)
look(1, "rings", "rings", 7.9, -12.4, 270, 1.75)

wprops("gym_graphics", KINDS)


def seen(name, level, x, z, yaw, pitch=0, y=1.67):
    return {"name": "gym_graphics_" + name, "level": level, "at": [x, y, z], "yaw": yaw, "pitch": pitch}


VIEWS = [
    seen("lobby_out", 18, 0, 1.9, 180, -14), seen("lobby_back", 18, 0.6, 9.0, 0, 2), seen("lobby_west", 18, -1.6, 9.2, 62, 2), seen("lobby_east", 18, 1.5, 8.0, -52, 0), seen("badge", 18, 0, 4.5, 180, 2),
    seen("training_back", 19, 0.5, 9.0, 0, 2), seen("training_west", 19, -2.0, 6.5, 60), seen("training_east", 19, 1.5, 6.5, -60), seen("cardio", 20, 0.3, 9.0, 0, 2), seen("runners", 20, -3.6, 4.6, 12, 6),
    seen("court", 19, -18.4, 0.5, -95, 16), seen("court_badge", 19, -8.9, 0, 90, -24), seen("court_track", 20, -19.0, -4.0, -100, -4), seen("pool", 19, 19.2, -2.0, 86, 12), seen("pool_floor", 19, 10.0, 9.0, -60, -25),
    seen("boxing", 18, -3.6, -8.3, 90, -4), seen("studio", 18, 3.0, -8.5, -120, 0), seen("figures", 18, -12.0, 8.4, 180, -4), seen("gallery", 18, 9.5, 2.0, 18), seen("gallery_prints", 18, 9.9, -2.0, 90, 0), seen("hall", 19, 5.6, -11.5, 100, 28), seen("hall_east", 19, -5.6, -11.5, -100, 28), seen("court_south", 19, -14.5, 6.0, 165, 0), seen("team", 19, -9.05, -2.9, -90, -3, 1.65), seen("lockers", 18, -11.0, 6.0, -40),
    seen("poster", 19, -9.2, 0.4, -90, 0), seen("signs", 19, -4.5, 3.9, 90, 5),
]
