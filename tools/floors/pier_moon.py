"""A Trip to the Moon, the mill boat ride in the north room of level 35.

The boats float in a wooden trough. They pass along the front of the room, go in at the moon's
mouth, wind between black partitions through eight painted scenes, and come out through the sun.
Everything here is in floor coordinates, so the ride's props all have their origin at [0, 0].

It also writes data/pier_moon/ride.json: the boats' path, the water, and what stands in each scene.
The flats themselves are painted by tools/assets/pier_moon.py.
"""
from pier_kit import *

BLACK = "#0f1017 r1"
HALF = 0.48 # Of the water's width.
RIM, WATER = 0.42, 0.30
BANK, BEND = 0.07, 0.65 # The trough's sides, and how tightly boats turn.
FRONT = -9.75 # The wall between the room and the ride.
MOON_X, SUN_X, DOCK_X = -4.3, 5.75, 0.4

# Middles of the trough, in the order boats go.
ROUTE = [(DOCK_X, -8.8), (MOON_X, -8.8), (MOON_X, -14.25), (-3.1, -14.25), (-3.1, -10.4), (-0.8, -10.4), (-0.8, -14.25), (1.0, -14.25), (1.0, -10.4), (3.4, -10.4), (3.4, -14.25), (SUN_X, -14.25), (SUN_X, -8.8), (DOCK_X, -8.8)]


# --- The water

def cells():
    """The water's outline as rectangles that don't overlap: [west, north, east, south]."""
    legs = [(min(a[0], c[0]) - HALF, min(a[1], c[1]) - HALF, max(a[0], c[0]) + HALF, max(a[1], c[1]) + HALF) for a, c in zip(ROUTE, ROUTE[1:])]
    xs, zs = sorted({v for l in legs for v in (l[0], l[2])}), sorted({v for l in legs for v in (l[1], l[3])} | {FRONT})
    wet = lambda x, z: any(l[0] < x < l[2] and l[1] < z < l[3] for l in legs)
    return [(x0, z0, x1, z1) for x0, x1 in zip(xs, xs[1:]) for z0, z1 in zip(zs, zs[1:]) if wet((x0 + x1) / 2, (z0 + z1) / 2)], wet


def banks(outside):
    """Boards along every edge of the water, on one side of the front wall."""
    found, wet = cells()
    parts = []
    for x0, z0, x1, z1 in found:
        if (z0 >= FRONT - 0.001) != outside:
            continue
        for x, z, along in (((x0 + x1) / 2, z0, 1), ((x0 + x1) / 2, z1, 1), (x0, (z0 + z1) / 2, 0), (x1, (z0 + z1) / 2, 0)):
            dx, dz = (0, 0.01 * (1 if z == z1 else -1)) if along else (0.01 * (1 if x == x1 else -1), 0)
            if wet(x + dx, z + dz):
                continue
            long = (x1 - x0 if along else z1 - z0) + BANK * 1.9
            thin, low = (BANK, 0) if outside else (BANK - 0.004, 0.002) # The two meet under the wall, where equal boards would flicker.
            w, d = (long, thin) if along else (thin, long)
            cx, cz = x + dx * BANK * 50, z + dz * BANK * 50
            parts += [b(w, RIM - 0.03, d, cx, 0, cz, WALL["teal"] if outside else "#2b3436 r0.9"),
                      b(w + 0.03, 0.035, d + 0.03, cx, RIM - 0.03 - low, cz, WOOD if outside else "#4a4238 r0.9"),
                      b(w + 0.006, 0.05, d + 0.006, cx, WATER - 0.025, cz, "#20291c r0.35")] # Where the water stands
    return parts


def path():
    """Points every 0.1 m along the middle of the trough, with its corners rounded."""
    fine = []
    for i, p in enumerate(ROUTE):
        if i in (0, len(ROUTE) - 1):
            fine.append(p)
            continue
        a, c = ROUTE[i - 1], ROUTE[i + 1]
        way = lambda q: ((q[0] > p[0]) - (q[0] < p[0]), (q[1] > p[1]) - (q[1] < p[1]))
        u, v = way(a), way(c)
        middle = (p[0] + (u[0] + v[0]) * BEND, p[1] + (u[1] + v[1]) * BEND)
        for k in range(13):
            t = math.radians(7.5 * k)
            fine.append((middle[0] - v[0] * BEND * math.cos(t) - u[0] * BEND * math.sin(t), middle[1] - v[1] * BEND * math.cos(t) - u[1] * BEND * math.sin(t)))
    out, left = [], 0.0
    for a, c in zip(fine, fine[1:]):
        long = math.dist(a, c)
        while left < long:
            out.append([rn(a[0] + (c[0] - a[0]) * left / long), rn(a[1] + (c[1] - a[1]) * left / long)])
            left += 0.1
        left -= long
    return out


# --- The scenes

PATH = path()


def when(x, z):
    """How far along the path a boat passes nearest to a point, in meters."""
    return rn(min(range(len(PATH)), key=lambda i: math.dist(PATH[i], (x, z))) * 0.1)


def f(name, x, y, z, yaw=0, do=None, scale=1, on=None, string=False, rod=False, flip=False, id=None):
    """A flat at a place. `do` is [movement, how far, times a second, phase], and `on` hangs it on another by its id."""
    o = {"flat": name, "at": [rn(x), rn(y), rn(z)]}
    for key, value in (("yaw", yaw), ("do", do), ("on", on), ("string", string), ("rod", rod), ("flip", flip), ("id", id)):
        if value:
            o[key] = value
    if scale != 1:
        o["scale"] = scale
    return o


# Each scene: when it is lit, what the horn says, where the horn is, its two lamps, the row of footlights, gears and flats.
# "her" is where the girl in the yellow coat is, on the one trip in seven that she is there.
SCENES = [
    {"id": "pier", "from": when(MOON_X, -9.5), "to": when(-3.4, -14.25), "horn": [-3.86, 2.3, -12.4],
     "lamps": [[-4.95, 0.55, -11.4, "ffc27a", 1.5], [-5.0, 3.1, -13.6, "7fa4e8", 0.7]],
     "lights": [-4.97, -13.5, -4.97, -10.2],
     "gears": [[-5.38, 0.34, -10.2, 90, 0.13, 0.5], [-5.38, 0.23, -10.42, 90, 0.09, -0.75], [-5.12, 0.3, -12.7, 90, 0.12, 0.3]],
     "her": f("girl", 0.13, 0.03, -0.03, on="crowd"),
     "flats": [
         f("pier_sky", -6.03, 0, -12.33, 90), f("pier_end", -4.9, 0, -14.83),
         f("pier_deck", -5.82, 0.25, -12.9, 90), f("lighthouse", -5.55, 0.12, -14.3, 40),
         f("wave_b", -5.62, 0.14, -12.7, 90, ["sway", 0.09, 0.16, 0]), f("wave_a", -5.3, 0.06, -13.1, 90, ["sway", 0.12, 0.16, 0.5]),
         f("wave_b", -5.12, 0.02, -12.4, 90, ["sway", 0.08, 0.16, 0.2], 0.9),
         f("crowd", -5.5, 0.18, -11.1, 74, id="crowd"),
         f("arm_hanky", -0.82, 0.76, -0.012, 0, ["wave", 26, 0.55, 0], on="crowd", rod=True), f("arm_hat", -0.44, 0.88, -0.012, 0, ["wave", 20, 0.42, 0.3], on="crowd", rod=True),
         f("arm_hanky", 0.67, 0.84, -0.012, 0, ["wave", 24, 0.5, 0.6], on="crowd", rod=True),
         f("gull", -5.0, 2.25, -12.6, 60, ["bob", 0.05, 0.3, 0], string=True), f("gull", -4.75, 2.6, -13.5, 20, ["bob", 0.06, 0.24, 0.4], 0.85, string=True),
     ]},
    {"id": "roofs", "from": when(-3.9, -14.25), "to": when(-3.1, -11.2), "horn": [-3.56, 2.3, -12.5],
     "lamps": [[-2.5, 0.55, -13.8, "ffb870", 1.4], [-2.4, 3.2, -12.6, "86a6ea", 0.75]],
     "lights": [-2.47, -14.5, -2.47, -12.6],
     "gears": [[-2.42, 0.32, -12.95, -90, 0.12, 0.4], [-2.42, 0.2, -12.76, -90, 0.08, -0.6]],
     "her": f("girl", -1.72, 0.84, -13.28, -90, scale=0.55),
     "flats": [
         f("roof_sky", -1.46, 0, -12.87, -90), f("roofs_a", -1.72, 0.05, -13.7, -90), f("roofs_b", -2.2, 0.02, -13.95, -78, id="roofs"),
         f("chimney", -2.0, 0.05, -12.6, -90), f("smoke", -1.97, 1.45, -12.72, -90, ["puff", 0.10, 0.3, 0]), f("smoke", -1.95, 1.85, -12.5, -90, ["puff", 0.12, 0.3, 0.4], 1.3), f("smoke", -1.9, 2.35, -12.75, -90, ["puff", 0.12, 0.3, 0.7], 1.6),
         f("cat", 0.40, 0.80, 0.015, on="roofs", scale=0.8, id="cat"), f("cat_tail", 0.09, 0.03, -0.012, 0, ["wave", 16, 0.4, 0], on="cat"),
         f("wash", -2.05, 1.62, -13.1, -90, ["swing", 9, 0.28, 0], 0.95),
         f("goose", -2.3, 2.35, -14.2, -90, ["bob", 0.05, 0.5, 0], id="goose1", string=True), f("goose_wing", 0, 0.03, 0.02, 0, ["flap", 50, 0.7, 0], on="goose1"),
         f("goose", -2.2, 2.62, -13.5, -90, ["bob", 0.05, 0.5, 0.3], 0.9, id="goose2", string=True), f("goose_wing", 0, 0.03, 0.02, 0, ["flap", 50, 0.7, 0.35], on="goose2"),
         f("goose", -2.35, 2.75, -12.7, -90, ["bob", 0.05, 0.5, 0.6], 0.8, id="goose3", string=True), f("goose_wing", 0, 0.03, 0.02, 0, ["flap", 50, 0.7, 0.7], on="goose3"),
     ]},
    {"id": "clouds", "from": when(-3.1, -12.5), "to": when(-2.0, -10.4), "horn": None,
     "lamps": [[-2.55, 0.55, -11.3, "ffe2b8", 1.35], [-3.2, 3.2, -11.0, "9ab8f0", 0.95]],
     "lights": [-2.47, -12.2, -2.47, -11.1], "gears": [[-2.3, 0.28, -11.2, -90, 0.14, 0.35]],
     "her": f("girl", 0.02, -0.30, -0.03, on="high", scale=0.62),
     "flats": [
         f("roof_end", -2.6, 0, -9.82, 180), f("wind", -2.72, 0.92, -9.99, 180, ["breathe", 0.035, 0.22, 0]),
         f("cloud_a", -2.1, 0.75, -11.5, -90, ["bob", 0.05, 0.14, 0.2], 1.05), f("cloud_a", -2.25, 1.62, -11.75, -80, ["bob", 0.07, 0.17, 0], string=True, id="high"),
         f("cloud_b", -1.85, 2.45, -11.4, -90, ["bob", 0.06, 0.12, 0.5], string=True), f("cloud_b", -3.2, 2.72, -11.9, 180, ["bob", 0.05, 0.15, 0.7], string=True), f("cloud_b", -3.45, 2.2, -10.9, 150, ["bob", 0.04, 0.13, 0.1], 0.8, string=True),
         f("balloon", -1.95, 2.95, -12.15, -90, ["bob", 0.10, 0.1, 0.2], string=True),
     ]},
    {"id": "stars", "from": when(-2.7, -10.4), "to": when(-0.4, -14.25), "horn": [-1.24, 2.3, -12.3],
     "lamps": [[-0.4, 0.6, -11.6, "ffdf9a", 0.8], [-0.8, 3.1, -13.6, "88a8f0", 0.7]],
     "lights": None, "gears": [[0.02, 0.72, -12.45, -90, 0.12, 0.25], [0.02, 0.9, -12.3, -90, 0.08, -0.4]],
     "her": f("girl", -0.02, 0.22, -11.62, -90, scale=0.8),
     "starry": [[0.33, -11.77, -90, 3.8], [-1.33, -12.9, 90, 3.85], [-0.5, -14.83, 0, 1.7], [-0.45, -9.83, 180, 1.6]],
     "flats": [
         f("star_lady", 0.08, 1.55, -13.05, -90, ["rock", 9, 0.16, 0], 0.9, string=True), f("star_boy", 0.0, 2.35, -12.2, -80, ["rock", 12, 0.2, 0.3], 0.8, string=True),
         f("bear", 0.14, 0.62, -10.55, -90, ["bob", 0.03, 0.15, 0]), f("saturn", 0.05, 2.0, -11.0, -90, ["rock", 7, 0.12, 0.5], string=True),
         f("fisher", 0.03, 0.42, -11.95, -90, ["bob", 0.03, 0.2, 0.2], 0.95, rod=True), f("comet", -0.75, 2.45, -13.4, 0, ["fly", 0.35, 0.07, 0], string=True),
         f("star_lady", -0.95, 1.55, -14.7, 0, ["rock", 8, 0.14, 0.4], 1.15), f("star_boy", -1.2, 2.55, -12.7, 40, ["rock", 10, 0.18, 0.7], 0.65, string=True),
     ]},
    {"id": "ground", "from": when(-0.8, -13.6), "to": when(1.0, -10.9), "horn": [0.54, 2.3, -12.5],
     "lamps": [[1.62, 0.55, -13.0, "f6edc0", 1.35], [1.9, 3.2, -11.6, "7fc0c8", 0.85]],
     "lights": [1.63, -14.4, 1.63, -11.1],
     "gears": [[1.86, 0.3, -13.35, -90, 0.14, 0.4], [1.86, 0.17, -13.56, -90, 0.09, -0.6]],
     "her": f("girl", 2.12, 0.14, -12.82, -90, scale=0.92),
     "flats": [
         f("moon_sky", 2.74, 0, -12.87, -90), f("moon_end", 1.6, 0, -9.82, 180), f("crags_a", 2.5, 0.12, -13.5, -90), f("crags_b", 2.38, 0.06, -11.75, -90),
         f("mushroom_a", 2.12, 0.02, -14.15, -72, ["sprout", 0.16, 0.13, 0]), f("mushroom_b", 1.95, 0.02, -12.45, -90, ["sprout", 0.12, 0.17, 0.4]), f("mushroom_a", 2.2, 0.02, -11.25, -100, ["sprout", 0.10, 0.15, 0.7], 0.62),
         f("moon_man", 2.0, 0.12, -13.35, -80, ["nod", 0.05, 0.4, 0], id="man", rod=True), f("arm_moon", 0.13, 0.50, -0.012, -20, ["wave", 24, 0.6, 0], on="man"),
         f("moon_woman", 2.02, 0.10, -11.8, -95, ["nod", 0.05, 0.34, 0.5], id="woman", rod=True), f("arm_parasol", 0.12, 0.48, 0.014, 0, ["wave", 9, 0.34, 0.2], on="woman"),
         f("moon_man", 2.3, 0.52, -12.25, -90, ["nod", 0.06, 0.45, 0.3], 0.7, id="far"), f("arm_moon", 0.13, 0.50, -0.012, 0, ["wave", 26, 0.7, 0.4], on="far"),
     ]},
    {"id": "queen", "from": when(1.5, -10.4), "to": when(3.4, -13.9), "horn": [2.94, 2.3, -12.2],
     "lamps": [[4.02, 0.6, -11.6, "ffbe78", 1.6], [4.3, 3.2, -12.6, "e08cb0", 0.8]],
     "lights": [4.02, -13.4, 4.02, -10.2],
     "gears": [[4.2, 0.3, -12.75, -90, 0.13, 0.35], [4.2, 0.44, -12.93, -90, 0.08, -0.55]],
     "her": f("girl", 4.24, 0.05, -11.02, -84, scale=0.98),
     "flats": [
         f("hall", 5.08, 0, -11.78, -90),
         f("queen", 4.78, 0.12, -12.45, -66, id="queen"), f("queen_arm", 0.17, 0.90, 0.014, 0, ["sip", 24, 0.12, 0], on="queen", rod=True),
         f("tea_table", 4.5, 0.05, -11.55, -80), f("guest_owl", 4.82, 0.18, -11.6, -88, ["turn", 28, 0.14, 0], rod=True), f("guest_man", 4.85, 0.12, -10.75, -100, ["nod", 0.05, 0.4, 0]),
         f("small_chair", 4.16, 0.05, -11.0, -84),
         f("teapot", 4.42, 1.75, -11.75, -80, ["pour", 24, 0.12, 0.5], string=True),
         f("star_lamp", 4.6, 2.95, -12.9, -90, ["swing", 5, 0.2, 0], string=True), f("star_lamp", 4.5, 3.15, -11.2, -90, ["swing", 6, 0.22, 0.3], string=True), f("star_lamp", 3.4, 3.35, -13.0, 0, ["swing", 5, 0.18, 0.6], 0.8, string=True),
     ], "starry": [[4.0, -14.83, 0, 2.25], [4.0, -9.83, 180, 2.25]]},
    {"id": "earth", "from": when(3.4, -13.3), "to": when(SUN_X, -12.0), "horn": [5.29, 2.3, -12.6],
     "lamps": [[6.42, 0.6, -13.6, "dfe8d8", 1.25], [6.0, 3.2, -13.8, "7fa4e8", 0.8]],
     "lights": [6.37, -14.5, 6.37, -12.9], "gears": [[6.75, 0.34, -14.45, -90, 0.15, 0.3], [6.75, 0.2, -14.22, -90, 0.09, -0.5]],
     "her": f("girl", 6.95, 0.36, -13.42, -82, scale=0.78),
     "flats": [
         f("earth_sky", 7.83, 0, -13.55, -90), f("earth_sky", 6.53, 0, -14.83), f("earth", 7.45, 1.72, -13.95, -90, ["rise", 1.15, 0, 0]),
         f("ridge", 7.2, 0.05, -13.95, -90, scale=1.12), f("ridge", 6.98, 0.0, -13.35, -90, flip=True, scale=0.8),
         f("moon_man", 6.72, 0.10, -13.0, -70, ["nod", 0.05, 0.36, 0], 0.95, id="last", rod=True), f("arm_moon", 0.13, 0.50, -0.012, -10, ["wave", 24, 0.45, 0], on="last"),
     ]},
    {"id": "dawn", "from": when(SUN_X, -12.9), "to": when(SUN_X, -8.9), "horn": [5.29, 2.3, -10.7],
     "lamps": [[6.4, 0.6, -11.2, "ffcf86", 1.7], [6.1, 3.2, -10.6, "f0a890", 1.0]],
     "lights": [6.37, -12.4, 6.37, -10.1], "gears": [[6.62, 0.28, -12.3, -90, 0.12, 0.3]],
     "her": None,
     "flats": [
         f("dawn_sky", 7.8, 0, -11.33, -90), f("dawn_end", 7.1, 0, -9.83, 180), f("wave_a", 7.55, 0.12, -11.2, -90, ["sway", 0.08, 0.14, 0], 0.8), f("crowd_gone", 7.25, 0.14, -11.15, -90),
         f("wave_b", 6.85, 0.02, -11.25, -90, ["sway", 0.09, 0.14, 0.4], 0.78), f("wave_a", 6.55, -0.08, -11.3, -90, ["sway", 0.08, 0.14, 0.7], 0.75),
         f("gull", 6.7, 2.2, -11.9, -90, ["bob", 0.06, 0.3, 0], string=True), f("gull", 6.9, 2.5, -10.9, -90, ["bob", 0.05, 0.26, 0.5], 0.8, string=True), f("gull", 6.3, 2.75, -11.4, -110, ["bob", 0.05, 0.22, 0.2], 0.7, string=True),
         f("banner", 5.95, 2.62, -9.95, 180, ["swing", 4, 0.15, 0], string=True),
     ]},
]


def write_ride():
    ride = {"path": PATH, "water": [[rn(v) for v in c] for c in cells()[0]], "level": WATER,
            "bumps": [when(*p) for p in ((-4.1, -14.1), (-2.95, -10.6), (-0.95, -13.9), (1.15, -10.6), (3.2, -14.0), (5.6, -14.05), (SUN_X, -11.0))], "scenes": SCENES}
    text = json.dumps(ride).replace('{"id"', '\n{"id"').replace('{"flat"', '\n  {"flat"')
    (R / "data/pier_moon").mkdir(exist_ok=True)
    (R / "data/pier_moon/ride.json").write_text(text + "\n")


# --- Still parts

def horn(x, y, z, yaw):
    """A brass horn on a bracket, which the narrator speaks from."""
    t = math.radians(yaw)
    place = lambda d: (x + math.sin(t) * d, z + math.cos(t) * d)
    a, c = place(0.05), place(0.19)
    return [b(0.12, 0.16, 0.12, a[0], y - 0.08, a[1], "#241f1c r0.8"),
            lathe([[0.022, 0], [0.03, 0.09], [0.055, 0.17], [0.12, 0.225], [0.135, 0.235], [0.128, 0.235], [0.05, 0.17]], c[0], y - 0.117, c[1], "#8d7038 r0.45 m0.6", sides=14, turn=[62, yaw, 0])]


def tins(row):
    """Tin hoods that hide the footlights from the boats."""
    x0, z0, _, z1 = row
    n = round((z1 - z0) / 0.34)
    out = 1 if x0 > -4.5 else -1
    return [part for i in range(n + 1) for part in (
        b(0.014, 0.11, 0.13, x0 - out * 0.035, RIM - 0.06, z0 + (z1 - z0) * i / n, "#3c4a40 r0.6 m0.3"), b(0.07, 0.012, 0.13, x0, RIM - 0.06, z0 + (z1 - z0) * i / n, "#3c4a40 r0.6 m0.3"))]


def plaster_star(x, y, z, r, turn=0, mat="#d8c48c r0.85"):
    """A five-pointed star with a ridge down each arm, as cast in plaster."""
    points = [[r * (1 if i % 2 == 0 else 0.42) * math.sin(math.pi * i / 5), r * (1 if i % 2 == 0 else 0.42) * math.cos(math.pi * i / 5) + r] for i in range(10)]
    small = [[a * 0.62, (c - r) * 0.62 + r] for a, c in points]
    return [prism(points, 0.03, x, y - r, z, mat, turn=[0, 0, turn]), prism(small, 0.03, x, y - r, z + 0.02, mat, turn=[0, 0, turn])]


ALL_HORNS = [h for s_ in SCENES for h in [s_["horn"]] if h]
PROPS = {
    "pier_moon_trough": prop(banks(True) + [
        # The race beside it, where the mill wheel turns
        b(2.5, RIM - 0.03, 0.05, 2.4, 0, -9.66, WALL["teal"]), *[b(0.05, RIM - 0.03, 0.34, x, 0, -9.5, WALL["teal"]) for x in (1.17, 3.63)],
        # Dock boards and mooring posts
        b(2.6, 0.05, 0.09, DOCK_X, RIM, -8.24, WOOD), *[part for x in (-0.95, 1.75) for part in (cyl(0.1, 0.72, x, 0, -8.2, WOOD), cyl(0.115, 0.05, x, 0.5, -8.2, "#b9ab8c r1"), cyl(0.12, 0.03, x, 0.72, -8.2, GOLD))],
    ], merge=True),
    # Black cloth over the ride and behind its painted skies
    "pier_moon_cloth": prop([b(14.0, 0.02, 5.05, 0.9, 3.70, -12.325, BLACK), b(14.0, 3.7, 0.01, 0.9, 0, -14.843, BLACK), b(0.01, 3.7, 5.05, 7.89, 0, -12.325, BLACK),
                             *[b(x1 - x0, 3.7 - y, 0.01, (x0 + x1) / 2, y, -9.806, BLACK) for x0, x1, y in ((-6.05, -4.86, 0), (-4.86, -3.74, 1.72), (-3.74, 5.19, 0), (5.19, 6.31, 1.62), (6.31, 7.9, 0))]], merge=True),
    "pier_moon_inside": prop(banks(False) + [q for h, yaw in ((h, 90 if h[0] in (-3.56, -1.24, 0.54, 2.94, 5.29) else 270) for h in ALL_HORNS) for q in horn(*h, yaw)]
                             + [q for s_ in SCENES if s_["lights"] for q in tins(s_["lights"])], merge=True),
    # Nobody can climb into the boats or walk into the ride.
    "pier_moon_shut": prop([hit(11.3, 2.7, 1.5, 0.72, 0, -8.96)]),
    "pier_moon_fence_a": prop(fence(4.3), merge=True), "pier_moon_fence_b": prop(fence(5.3), merge=True), "pier_moon_fence_c": prop(fence(1.5), merge=True),
    "pier_moon_gate": prop(gate(1.1, RUSTY["coral"]), merge=True),
    "pier_moon_stars": prop([q for x, y, r, t in ((-7.45, 2.95, 0.20, 12), (-6.45, 3.3, 0.13, -8), (-6.75, 2.55, 0.09, 20), (-2.35, 3.38, 0.14, 10), (-1.75, 3.05, 0.09, -14), (3.75, 3.3, 0.16, -10), (4.35, 2.9, 0.09, 8), (7.45, 3.2, 0.17, 14), (7.55, 2.5, 0.10, -12), (7.2, 1.7, 0.07, 5))
                             for q in plaster_star(x, y, -9.66, r, t)], merge=True),
    "pier_moon_ride": prop([], script="pier/moon_ride"),
    "pier_moon_front": prop([], script="pier/moon_front"),
    "pier_moon_lever": prop([cyl(0.3, 0.04, 0, 0, 0, IRON), cyl(0.09, 0.86, 0, 0.04, 0, RUSTY["iron"]), s(0.24, 0.3, 0.2, 0, 0.86, 0, RUSTY["coral"], r=0.02), hit(0.26, 1.2, 0.26, 0, 0, 0),
                             b(0.2, 0.012, 0.16, 0, 1.16, 0, GOLD), *[b(0.012, 0.03, 0.03, x, 1.17, 0, GOLD) for x in (-0.05, 0.05)]], script="pier/moon_lever", merge=True),
    "pier_moon_measure": prop([b(0.36, 0.05, 0.22, 0, 0, 0, WOOD), b(0.3, 1.62, 0.025, 0, 0.05, 0, "#cbb98f r0.9"), b(0.02, 1.62, 0.035, -0.15, 0.05, 0, TEAL), b(0.02, 1.62, 0.035, 0.15, 0.05, 0, TEAL), hit(0.34, 1.7, 0.1, 0, 0, 0),
                               *plaster_star(0, 1.78, 0.0, 0.12)], script="pier/moon_measure", merge=True),
    # A bench whose ends are crescents.
    "pier_moon_bench": prop([*[b(1.5, 0.03, 0.1, 0, 0.42, z, WOOD, r=0.01) for z in (-0.13, 0, 0.13)], *[b(1.5, 0.09, 0.025, 0, y, -0.225 - (y - 0.55) * 0.18, WOOD, r=0.008, turn=[-8, 0, 0]) for y in (0.58, 0.72)],
                             *[prism([[0.27 * math.sin(math.radians(a)), 0.40 - 0.38 * math.cos(math.radians(a))] for a in range(-70, 101, 10)] + [[0.22 * math.sin(math.radians(a)) - 0.02, 0.50 - 0.34 * math.cos(math.radians(a))] for a in range(90, -61, -10)], 0.04, x, 0.0, 0, GOLD, turn=[0, 90, 0]) for x in (-0.68, 0.68)],
                             *[b(0.05, 0.42, 0.05, x, 0, z, IRON) for x in (-0.68, 0.68) for z in (-0.14, 0.14)], *[b(0.05, 0.5, 0.03, x, 0.42, -0.23, IRON, turn=[-8, 0, 0]) for x in (-0.68, 0.68)], hit(1.5, 0.45, 0.45, 0, 0, 0)],
                            merge=True, seats=[{"at": [x, 0.45, 0.02], "size": [0.62, 0.95, 0.6]} for x in (-0.36, 0.36)]),
    # The paper moon that people had their picture taken in.
    "pier_moon_photo": prop([b(1.62, 0.1, 0.62, 0, 0, 0.02, WALL["coral"]), b(1.66, 0.03, 0.66, 0, 0.1, 0.02, CREAM), b(1.56, 0.06, 0.05, 0, 0.13, -0.26, CREAM), hit(1.62, 0.75, 0.6, 0, 0, 0.0), b(0.5, 0.05, 0.26, 0.24, 0.56, 0.1, WOOD, r=0.02), b(0.05, 0.45, 0.05, 0.24, 0.12, 0.05, WOOD)],
                            script="pier/moon_photo", seats=[{"at": [0.24, 0.62, 0.12], "size": [0.7, 1.1, 0.5]}], merge=True),
    # Behind the scenes
    "pier_moon_works": prop([
        s(0.08, 0.1, 4.4, -6.22, 2.62, -12.4, "#5a4a38 r0.95"), *[b(0.05, 2.9, 0.09, -6.2, 0, z, "#5a4a38 r0.95") for z in (-14.4, -13.2, -12.0, -10.8)], hit(0.24, 2.4, 3.2, -6.26, 0, -12.7),
        cyl(0.045, 4.3, -6.3, 0.2, -12.4, IRON, turn=[90, 0, 0]), # The shaft
        s(1.2, 0.05, 0.42, -7.2, 0.82, -14.6, WOOD), *[b(0.06, 0.82, 0.06, x, 0, -14.45, WOOD) for x in (-7.72, -6.68)], hit(1.2, 0.85, 0.42, -7.2, 0, -14.6),
        *[cyl(d, h, x, 0.87, z, m) for d, h, x, z, m in ((0.09, 0.12, -7.66, -14.64, CORAL), (0.09, 0.12, -7.55, -14.68, TEAL), (0.09, 0.09, -7.62, -14.53, BUTTER))], cyl(0.012, 0.2, -7.55, 0.93, -14.68, WOOD, turn=[14, 0, 8]),
        tube([[0.03, 0, 0], [0, 0.5, 0]], 0.006, DARK, -7.1, 3.24, -12.6), sph(0.08, 0.1, 0.08, -7.07, 3.13, -12.6, BULB, sides=10), lathe([[0.15, 0], [0.14, 0.02], [0.04, 0.09]], -7.07, 3.18, -12.6, "#3f4a40 r0.6 m0.3", sides=16),
        cyl(0.32, 0.03, -7.6, 0.45, -13.75, "#7a4438 r0.8"), cyl(0.035, 0.45, -7.6, 0, -13.75, IRON), cyl(0.26, 0.02, -7.6, 0, -13.75, IRON),
    ], script="pier/moon_works", merge=True, seats=[{"at": [-7.6, 0.48, -13.75], "yaw": 60, "size": [0.45, 0.9, 0.45]}]),
}

VIEWS = [
    {"name": "front", "level": 35, "at": [0.6, 1.67, -5.5], "yaw": 8, "pitch": 3}, {"name": "mouth", "level": 35, "at": [-3.0, 1.67, -6.9], "yaw": 35, "pitch": 4},
    {"name": "sun", "level": 35, "at": [3.6, 1.67, -6.2], "yaw": -35, "pitch": 2}, {"name": "south", "level": 35, "at": [0.4, 1.67, -7.7], "yaw": 215, "pitch": -8}, {"name": "way_in", "level": 35, "at": [-7.4, 1.67, -7.8], "yaw": 285, "pitch": 0},
    {"name": "works", "level": 35, "at": [-7.2, 1.67, -10.3], "yaw": -12, "pitch": -12},
    {"name": "s1_pier", "level": 35, "at": [-4.3, 1.27, -10.2], "yaw": 32, "pitch": 5}, {"name": "s1_end", "level": 35, "at": [-4.3, 1.27, -12.2], "yaw": 25, "pitch": 8}, {"name": "s2_roofs", "level": 35, "at": [-3.7, 1.27, -14.1], "yaw": 285, "pitch": 5}, {"name": "s3_clouds", "level": 35, "at": [-3.1, 1.27, -12.6], "yaw": 205, "pitch": 12},
    {"name": "s4_stars", "level": 35, "at": [-1.9, 1.27, -10.4], "yaw": 285, "pitch": 6}, {"name": "s4_end", "level": 35, "at": [-0.8, 1.27, -11.6], "yaw": -14, "pitch": 10}, {"name": "s5_ground", "level": 35, "at": [0.7, 1.27, -14.1], "yaw": 235, "pitch": 3}, {"name": "s5_end", "level": 35, "at": [1.0, 1.27, -12.6], "yaw": 205, "pitch": 4},
    {"name": "s6_queen", "level": 35, "at": [3.3, 1.27, -10.8], "yaw": -48, "pitch": 3}, {"name": "s6_side", "level": 35, "at": [3.4, 1.27, -12.1], "yaw": -100, "pitch": 0}, {"name": "s7_earth", "level": 35, "at": [5.2, 1.27, -14.1], "yaw": -92, "pitch": 6}, {"name": "s8_dawn", "level": 35, "at": [5.75, 1.27, -12.3], "yaw": -140, "pitch": 4},
    {"name": "boat", "level": 35, "station": "Generated/Props/MoonRide/Seat", "use": True, "at": [0, 1, 0], "yaw": 0, "pitch": 0},
]


def place():
    write_ride()
    black = lambda id, x, at: wall(f"moon_cloth_{id}", [x, -14.85], [x, -9.8], BLACK, [gap("way", at, 1.14, 2.0)] if at else None, thickness=0.1)
    fixed = lambda id, kind, x=0, z=0, yaw=0, y=None, **k: P(f"moon_{id}", f"pier_moon_{kind}", x, z, yaw, y, **k)
    return {
        "walls": [
            wall("moon_wall", [-8, FRONT], [8, FRONT], WALL["navy"], [door("works", 0.95, 0.85, 2.05), gap("mouth", MOON_X + 8, 1.12, 1.72), gap("sun", SUN_X + 8, 1.12, 1.62)], thickness=0.106),
            black("0", -6.1, None), black("1", -3.7, 0.6), black("2", -1.4, 4.45), black("3", 0.4, 0.6), black("4", 2.8, 4.45), black("5", 5.15, 0.6),
            wall("moon_cloth_6", [6.45, -12.62], [7.85, -12.62], BLACK, thickness=0.05),
        ],
        "props": [
            fixed("trough", "trough"), fixed("inside", "inside"), fixed("cloth", "cloth"), fixed("shut", "shut"), fixed("stars", "stars"), fixed("ride", "ride"), fixed("front", "front"), fixed("works", "works"),
            fixed("fence_west", "fence_a", -2.86, -8.14), fixed("fence_east", "fence_b", 3.66, -8.14), fixed("fence_west_end", "fence_c", -5.02, -8.9, 90), fixed("fence_east_end", "fence_c", 6.34, -8.9, 90),
            fixed("gate", "gate", DOCK_X, -8.14), fixed("lever", "lever", 1.3, -7.95), fixed("measure", "measure", -0.62, -7.98),
            fixed("bench", "bench", -3.2, -5.4, 180), fixed("photo", "photo", 4.6, -5.44, 180),
            sign("moon_sign", 0.95, -9.5, 0, 2.62, "A TRIP TO THE MOON", 4.3, 0.92, small="BY BOAT  ·  EVERY EVENING  ·  HOME BY DAWN", board="pier_wall_navy", ink="f0d890", chase=2.0),
            sign("moon_sign_works", -7.05, -9.69, 0, 2.2, "NO TRAVELERS", 0.8, 0.2, bulbs=False, board="pier_wall_cream", ink="8a3b2e"),
            P("moon_rules", "document", -1.2, -5.09, 180, 1.5, text="pier_moon/rules", standing=True, fixed=True), P("moon_wendell", "document", -7.88, -12.4, 90, 1.5, text="pier_moon/wendell_gears", standing=True),
            string("moon_string", -7.6, -6.3, 3.6, [15.2, 0, 0.3], sag=0.3), P("moon_lanterns", "pier_lantern", 2.6, -5.1, 180, 1.8, rep=(2, 1, -3.0, 0)),
        ],
        "lights": [
            Lt("moon_dock", 0.4, -6.9, 3.4, (0.2, 0.2), 1.1, 6, WARM, panel=False), Lt("moon_face", -4.6, -7.3, 3.2, (0.2, 0.2), 1.1, 5, "#ffe0a8", panel=False), Lt("moon_sun", 5.6, -7.3, 3.2, (0.2, 0.2), 0.9, 5, "#ffc080", panel=False),
            Lt("moon_works", -7.07, -12.6, 2.95, (0.1, 0.1), 0.7, 4.5, WARM, panel=False),
        ],
    }
