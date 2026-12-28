"""B12, gluttony: a grand dining room laid for a feast, where it rains from the ceiling.

Long tables stand in the aisles on both sides of the shaft and in the south, with candles that burn on in the
wet. Before the kitchen's doors, at the end of the south side, sits a stone dog with three heads. The rain, the
water at the shaft's edge and the flames are in b12_rain.gd, which reads data/inferno/b12.json, written here.
"""
import json
import sys

from floor_kit import *

sys.path.insert(0, str(R / "tools/inferno"))
import b12_ceiling as above

WALNUT, GOLD, PLASTER, PAPER, BLACK = "inferno_b12_walnut", "#b08a45 r0.34 m0.7", "inferno_b12_plaster", "inferno_b12_paper", "marble_black"
SILVER, CHINA, GLASS, WAX = "#cfccc2 r0.26 m0.6", "#efeadd r0.22", "#dcebe4 r0.05 a0.28", "#efe2c2 r0.5 g0.1"
BRONZE, STUCCO, LINEN = "#b0936a r0.1 m0.95 g0.02", "#4a3b2c r0.6", "#e9e2d0 r0.85"
HIGH = 4.7
SIDE = 17.9 # The outer walls' face.
BAY = 5.52
CANDLE = "#ffae5e"
LOOK = {"floor": "inferno_b12_floor", "ceiling": PLASTER, "wall": PAPER, "outer": PAPER, "west": "inferno_b12_floor", "east": "hotel_parquet", "stairs": BLACK, "rail": "hotel_brass"}
FOOD = {name: f"res://art/models/{name}/{name}.gltf" for name in ("food_ham_cut", "food_fish", "food_pie", "food_loaf", "food_rib", "food_pumpkin", "food_grapes", "food_joint", "food_chicken", "food_fruit", "food_pie_berry")}

FLAMES, TABLES = [], [] # For b12_rain.gd: x, y, z of each, and x, z, width, depth and height.


def kept(file, name):
    return json.loads((R / f"data/props/{file}.json").read_text())["props"][name]


def moved(parts, x, y, z):
    return [{**q, "at": [rn(q["at"][0] + x), rn(q["at"][1] + y), rn(q["at"][2] + z)]} for q in parts]


# --- Turning a prop's parts, for chairs that stand askew or lie on the floor.

def spun(point, axis, degrees):
    x, y, z = point
    c, s_ = math.cos(math.radians(degrees)), math.sin(math.radians(degrees))
    return (x, y * c - z * s_, y * s_ + z * c) if axis == "x" else (x * c + z * s_, y, -x * s_ + z * c) if axis == "y" else (x * c - y * s_, x * s_ + y * c, z)


def set_down(parts, x, z, yaw=0, fall=None):
    """Parts turned about the middle, and first laid over: `fall` is an axis and degrees. They end up on the floor."""
    out, low = [], 0.0
    for q in parts:
        q = json.loads(json.dumps(q))
        if q.get("shape") == "tube":
            points = [[p[i] + q["at"][i] for i in range(3)] for p in q["points"]]
            if fall:
                points = [spun(p, *fall) for p in points]
                low = min(low, min(p[1] for p in points) - q["radius"])
            q["points"] = [spun(p, "y", yaw) for p in points]
            q["at"] = [0, 0, 0]
        else:
            h = q["size"][1]
            middle = (q["at"][0], q["at"][1] + h / 2, q["at"][2])
            turn = [0, 0, 0]
            if fall:
                middle = spun(middle, *fall)
                turn["xyz".index(fall[0])] = fall[1]
            middle = spun(middle, "y", yaw)
            turn[1] = yaw
            q["at"] = [middle[0], middle[1] - h / 2, middle[2]]
            if any(turn):
                q["turn"] = turn
        out.append(q)
    for q in out:
        if q.get("shape") == "tube":
            q["points"] = [[rn(p[0] + x), rn(p[1] - low), rn(p[2] + z)] for p in q["points"]]
            q["size"] = [rn(max(.01, 2 * max(abs(p[i]) for p in q["points"]))) if i != 1 else rn(max(p[1] for p in q["points"])) for i in range(3)]
        else:
            q["at"] = [rn(q["at"][0] + x), rn(q["at"][1] - low), rn(q["at"][2] + z)]
    return out


VELVET = "#4c1c14 r0.9"


def plainer(q):
    """A part with half the points and sides, in this room's colors."""
    q = dict(q)
    if q.get("shape") == "tube":
        q["points"], q["sides"] = q["points"][:-1:2] + q["points"][-1:], 5
    elif q.get("shape") == "lathe":
        q["sides"] = min(q.get("sides", 24), 9 if q["size"][0] < .2 else 16)
    q["material"] = {"rest_velvet_loose": VELVET, "#1f6468 r0.35": "#6b2a1a r0.3", "#c9c8c2 r0.22 m0.95": SILVER, "#b08a45 r0.34 m0.85": "#b8914c r0.32 m0.6"}.get(q["material"], q["material"])
    return q


CHAIR = [plainer(q) for q in kept("restaurant", "rest_chair")["boxes"]]


def chairs(places):
    """Several of the restaurant's chairs as one thing: x, z, yaw and perhaps how it fell."""
    parts, seats = [], []
    for x, z, yaw, *fall in places:
        parts += set_down(CHAIR, x, z, yaw, fall[0] if fall else None)
        if not fall:
            seats.append({"at": [rn(x), .49, rn(z)], "yaw": yaw, "size": [.48, 1.0, .5]})
    return prop(parts, lods=True, seats=seats)


# --- What stands on the tables.

TABLE = [plainer(q) for q in kept("restaurant_salon", "rest_salon_table")["boxes"]]
CANDELABRUM = [plainer(q) for q in kept("restaurant_salon", "rest_salon_candelabrum")["boxes"]]
WICKS = [(0, .6, 0), (-.2, .52, 0), (.2, .52, 0), (0, .52, -.2), (0, .52, .2)]
TOP = .766


def platter(x, z, r, y=TOP):
    return [lathe([[0, .004], [r * .72, .004], [r * .8, .014], [r * .98, .022], [r, .027], [r * .97, .027], [r * .78, .019], [r * .7, .009], [0, .009]], x, y, z, SILVER, sides=36)]


def stand(x, z, tiers=3):
    """Silver dishes one over the other."""
    parts = [lathe([[0, 0], [.10, 0], [.105, .01], [.05, .03], [.018, .06], [.018, .10], [.03, .13], [.012, .16], [.011, .30], [.022, .33], [.010, .36], [.009, .52], [.02, .55], [.028, .575], [.012, .60], [0, .62]], x, TOP, z, SILVER, sides=20)]
    for i, r in enumerate((.25, .19, .13)[:tiers]):
        parts += [lathe([[.01, 0], [r * .75, .006], [r, .03], [r * 1.02, .034], [r * .97, .035], [r * .73, .012], [.01, .008]], x, TOP + (.12, .32, .50)[i], z, SILVER, sides=32)]
    return parts


def food(name, x, y, z, yaw=0, scale=1.0, turn=None):
    return {"scene": FOOD[name], "at": [rn(x), rn(y), rn(z)], "turn": turn or [0, yaw, 0], "scale": scale}


def feast(kind):
    """The middle of a table: candles at a third from each end, and between them more than anyone could eat."""
    parts = stand(0, 0)
    for x in (-1.32, 1.32):
        parts += moved(CANDELABRUM, x, TOP, 0)
    for x, r in ((-.62, .30), (.61, .33), (1.86, .24), (-1.86, .22)) if kind == "a" else ((-.66, .33), (.66, .33), (1.86, .22), (-1.86, .24)):
        parts += platter(x, 0, r)
    return prop(parts, [{"scene": f"res://art/models/inferno_b12_feast/{kind}.glb", "at": [0, 0, 0]}], lods=True, merge=True)


def table():
    """The restaurant's long table as it was laid, without the cards."""
    return prop(TABLE, lods=True, merge=True)


# --- The walls.

def dado(x0, x1, panels):
    w, x, each = x1 - x0, (x0 + x1) / 2, (x1 - x0) / panels
    parts = [b(w, 1.2, .035, x, 0, .0175, WALNUT), b(w, .15, .06, x, 0, .03, BLACK), b(w, .05, .08, x, 1.2, .04, WALNUT), b(w, .013, .088, x, 1.182, .044, GOLD)]
    for i in range(panels):
        c = x0 + each * (i + .5)
        parts += [b(each - .16, .80, .016, c, .27, .042, WALNUT, r=.006), b(each - .26, .009, .004, c, .32, .052, GOLD), b(each - .26, .009, .004, c, 1.01, .052, GOLD)]
        parts += [b(.009, .70, .004, c + side * (each / 2 - .13), .32, .052, GOLD) for side in (-1, 1)]
    return parts


def cornice(length):
    parts = [b(length, .30, .05, 0, 4.02, .025, WALNUT), b(length, .02, .07, 0, 4.0, .035, GOLD), b(length, .02, .07, 0, 4.31, .035, GOLD), b(length, .13, .20, 0, 4.34, .10, STUCCO), b(length, .12, .32, 0, 4.47, .16, STUCCO), b(length, .12, .42, 0, 4.58, .21, STUCCO)]
    n = round(length / .34)
    for i in range(n): # Husks along the frieze.
        x = -length / 2 + (i + .5) * length / n
        parts += [prism([[-.10, .22], [-.085, .22], [0, .03], [.085, .22], [.10, .22], [.012, 0], [-.012, 0]], .02, x, 4.05, .055, GOLD), b(.016, .15, .02, x, 4.13, .055, GOLD)]
    return parts


def column(x):
    """Half a column of dark marble, with a gilt head."""
    parts = [cyl(.46, 3.36, x, .42, .04, "inferno_b12_marble"), b(.62, .30, .34, x, 0, .17, BLACK, solid=True), b(.56, .06, .31, x, .30, .155, GOLD), lathe([[0, 0], [.27, 0], [.28, .02], [.25, .06], [0, .06]], x, .36, .04, GOLD, sides=28),
             lathe([[0, 0], [.235, 0], [.245, .015], [.24, .03], [.25, .05], [.31, .20], [.33, .25], [0, .25]], x, 3.76, .04, GOLD, sides=28), b(.66, .07, .36, x, 3.99, .18, GOLD), s(.44, 3.4, .24, x, .4, .12, "none")]
    return parts


def arch(x, r, spring, bottom=1.25, inside=BRONZE):
    """A tall round-headed panel in a gilt molding: an old mirror, brown with age."""
    outline = [[-r, 0]] + [[-r * math.cos(math.radians(a)), spring - bottom + r * math.sin(math.radians(a))] for a in range(0, 181, 9)] + [[r, 0]]
    line = [[p[0], p[1], 0] for p in outline]
    parts = [prism(outline, .03, x, bottom, .035, inside), tube(line, .032, GOLD, x, bottom, .055, sides=6), tube([[p[0] * 1.05, p[1] * 1.02, 0] for p in line], .014, GOLD, x, bottom, .045, sides=5)]
    for i in range(1, 4): # Lead lines, so that the glass is in pieces no larger than were made.
        y = i * .62
        half = r if y < spring - bottom else math.sqrt(max(r * r - (y - spring + bottom) ** 2, .01))
        parts.append(b(2 * half - .03, .012, .008, x, bottom + y, .052, GOLD))
    parts += [b(.012, spring - bottom + .9 * r, .008, x + d * r, bottom, .052, GOLD) for d in (-.36, .36)]
    for i in range(7): # A shell over it.
        a = math.radians(30 + i * 20)
        parts.append(tube([[math.cos(a) * r * q, spring - bottom + math.sin(a) * r * q, 0] for q in (1.05, 1.2)], .016, GOLD, x, bottom, .05, sides=6))
    return parts


def sconce(x, y=2.35):
    boxes = [b(.09, .42, .03, x, y - .24, .05, GOLD, r=.01), lathe([[0, 0], [.03, 0], [.05, .03], [.012, .06], [0, .06]], x, y - .30, .06, GOLD, sides=16)]
    for side in (-1, 1):
        boxes += [tube([[0, -.10, 0], [side * .06, -.13, .06], [side * .13, -.08, .09], [side * .14, .0, .09]], .009, GOLD, x, y, .05, sides=6),
                  lathe([[0, 0], [.012, 0], [.032, .018], [.028, .022], [0, .02]], x + side * .14, y, .14, GOLD, sides=14), cyl(.022, .12, x + side * .14, y + .02, .14, WAX)]
    return boxes


def front(bays):
    """A length of wall: (width, kind) of each bay. m is a mirror, w a wide one, k the kitchen's doors, d a doorway and p plain."""
    length = sum(w for w, _ in bays)
    parts, x = cornice(length), -length / 2
    for i, (w, kind) in enumerate(bays):
        c = x + w / 2
        parts += column(min(max(x, -length / 2 + .33), length / 2 - .33))
        inner = w / 2 - .3
        if kind in "mw":
            r = min(1.32, w / 2 - .72)
            parts += dado(c - inner, c + inner, 3 if w > 4 else 2) + arch(c, r, 3.86 - r)
            if w > 4:
                parts += sconce(c - r - .5) + sconce(c + r + .5)
        elif kind == "p":
            parts += dado(c - inner, c + inner, 1)
        elif kind == "k":
            half = 1.02
            parts += dado(c - inner, c - half - .18, 1) + dado(c + half + .18, c + inner, 1)
            for side in (-1, 1):
                parts += [s(.17, 2.62, .12, c + side * (half + .09), 0, .06, WALNUT), b(.03, 2.6, .14, c + side * (half + .02), 0, .07, GOLD)]
            parts += [b(2 * half + .5, .16, .16, c, 2.52, .08, WALNUT), b(2 * half + .56, .025, .18, c, 2.68, .09, GOLD), b(2 * half, 2.52, .006, c, 0, .003, "#0c0806 r0.9")]
            parts += [prism(arc(0, 0, .98, 0, 180, 24), .03, c, 2.72, .04, WALNUT), tube([[.98 * math.cos(math.radians(a)), .98 * math.sin(math.radians(a)), 0] for a in range(0, 181, 9)], .024, GOLD, c, 2.72, .06)]
            for k in range(9): # Knives and forks, spread like rays.
                a = math.radians(18 + k * 18)
                parts.append(tube([[math.cos(a) * q, math.sin(a) * q, 0] for q in (.24, .55, .86)], .017 if k % 2 else .011, GOLD, c, 2.72, .06, sides=6))
            parts.append(lathe([[0, 0], [.19, 0], [.19, .02], [0, .03]], c, 2.80, .06, GOLD, sides=24, turn=[90, 0, 0]))
        elif kind == "d":
            parts += dado(c - inner, c - 1.02, 1) + dado(c + 1.02, c + inner, 1)
            for side in (-1, 1):
                parts += [s(.2, 2.9, .12, c + side * 1.0, 0, .06, WALNUT), b(.03, 2.9, .312, c + side * .905, 0, -.056, GOLD)]
            parts += [b(2.3, .16, .16, c, 2.82, .08, WALNUT), b(2.36, .025, .18, c, 2.98, .09, GOLD)] + moved(arch(0, .8, .0, 0, STUCCO)[:3], c, 3.02, 0)
        x += w
    return prop(parts + column(length / 2 - .33), lods=True)


def lining(length, panels, door=0.0):
    """The panels and cornice of a side room's wall, perhaps on both sides of a doorway."""
    if not door:
        return prop(cornice(length) + dado(-length / 2, length / 2, panels), lods=True)
    return prop(cornice(length) + dado(-length / 2, -door / 2, panels) + dado(door / 2, length / 2, panels), lods=True)


# --- The ceiling.

def ceiling():
    """Beams, the sheets of plaster that hang between them, and a dark medallion in each."""
    parts = [{"size": [35.4, .47, 27.1], "at": [0, 4.2, 15.2], "material": PLASTER, "solid": False, "shape": "model", "scene": "res://art/models/inferno_b12_ceiling/inferno_b12_ceiling.glb", "only": "Plaster"}]
    w = above.BEAM
    def beam(x0, z0, x1, z1):
        a, c, x, z = abs(x1 - x0), abs(z1 - z0), (x0 + x1) / 2, (z0 + z1) / 2
        across = a > c
        a, c = (a, w) if across else (w, c)
        thin = lambda k: (a if across else a * k, c * k if across else c)
        return [b(*(thin(1)[0], .13, thin(1)[1]), x, HIGH - .13, z, STUCCO), b(thin(.72)[0], .16, thin(.72)[1], x, HIGH - .29, z, WALNUT), b(thin(.80)[0], .018, thin(.80)[1], x, HIGH - .149, z, GOLD), b(thin(.16)[0], .012, thin(.16)[1], x, HIGH - .302, z, GOLD)]
    for side in (-1, 1):
        for i in range(1, 5):
            parts += beam(side * 7.2, 1.4 + BAY * i, side * 17.95, 1.4 + BAY * i)
        parts += beam(side * 12.7, 1.4, side * 12.7, 29) + beam(side * 7.45, 1.4, side * 7.45, 7.8) + beam(side * 7.45, 22.2, side * 7.45, 29)
    for i in (1, 2):
        parts += beam(-7.45 + 4.967 * i, 1.4, -7.45 + 4.967 * i, 7.7) + beam(-7.45 + 4.967 * i, 22.3, -7.45 + 4.967 * i, 29)
    # The lip round the shaft, a little of it stained green where the water leaves it.
    for a, c, x, z in ((15.1, .5, 0, 7.72), (15.1, .5, 0, 22.28), (.5, 14.06, -7.28, 15), (.5, 14.06, 7.28, 15)):
        parts += [b(a, .40, c, x, HIGH - .40, z, STUCCO), b(a - (0 if a > c else .06), .05, c - (0 if c > a else .06), x, HIGH - .45, z, WALNUT), b(a + (0 if a > c else .06), .03, c + (0 if c > a else .06), x, HIGH - .2, z, GOLD)]
    return prop(parts)


def medallion(big=1.0):
    """A rose of dark plaster with a wreath round it."""
    k = big
    parts = [lathe([[0, 0], [.10 * k, .0], [.16 * k, .035], [.20 * k, .06], [.52 * k, .075], [.56 * k, .05], [.61 * k, .045], [.66 * k, .06], [.70 * k, .10], [0, .11]], 0, 0, 0, STUCCO, sides=28)]
    for i in range(12):
        a = math.tau * i / 12
        parts.append({**sph(.30 * k, .06, .12 * k, .35 * k * math.cos(a), .03, .35 * k * math.sin(a), STUCCO, sides=8), "turn": [0, rn(-math.degrees(a)), 0]})
    for i in range(18):
        a = math.tau * i / 18
        parts.append({**sph(.13 * k, .05, .05 * k, .61 * k * math.cos(a), .02, .61 * k * math.sin(a), GOLD if i % 3 == 0 else STUCCO, sides=6), "turn": [0, rn(-math.degrees(a) + 60), 0]})
    return parts


# --- Single things.

def coupes():
    """A tower of glasses on a small table. They run over, but it is no longer with champagne."""
    r, y0 = .66, .74
    glass = lambda x, y, z: [lathe([[0, 0], [.034, 0], [.035, .002], [.006, .007], [.004, .02], [.004, .075], [.013, .084], [.048, .106], [.053, .124], [.051, .124], [.046, .107], [.012, .088], [0, .087]], x, y, z, GLASS, sides=10), lathe([[0, 0], [.048, .0], [.05, .004], [0, .004]], x, y + .114, z, "#b98d4a r0.04", sides=10)]
    parts = [lathe([[.03, 0], [.30, 0], [.31, .03], [.09, .10], [.055, .2], [.055, .62], [.12, .70], [0, .70]], 0, 0, 0, WALNUT, sides=24), lathe([[0, 0], [r, 0], [r + .01, .012], [r, .03], [0, .03]], 0, .70, 0, "hotel_marble_cream", sides=48), s(.9, .74, .9, 0, 0, 0, "none")]
    parts += [lathe([[0, 0], [.42, 0], [.44, .012], [.425, .014], [.41, .005], [0, .005]], 0, y0 - .008, 0, SILVER, sides=44)]
    for level, n in enumerate((5, 4, 3, 2, 1)):
        for i in range(n):
            for j in range(n):
                parts += glass((i - (n - 1) / 2) * .108, y0 + level * .126, (j - (n - 1) / 2) * .108)
    return prop(parts, lods=True)


def cake():
    """A cake of six stories on a round table. The rain has begun to take it down."""
    parts = [lathe([[0, 0], [.62, 0], [.66, .06], [.70, .40], [.71, .70], [.69, .745], [0, .75]], 0, 0, 0, LINEN, sides=36), s(1.05, .75, 1.05, 0, 0, 0, "none"), lathe([[0, 0], [.5, 0], [.52, .015], [.5, .018], [.48, .006], [0, .006]], 0, .75, 0, SILVER, sides=44)]
    y, icing, shade = .757, "#ded2b8 r0.35", "#b99c74 r0.3"
    for i, (r, h, dx, dz) in enumerate(((.42, .17, 0, 0), (.34, .16, .004, 0), (.265, .16, .012, .006), (.195, .15, .024, .012), (.13, .14, .042, .02), (.075, .11, .066, .034))):
        wave = [[0, 0], [r * 1.05, 0], [r * 1.06, .012], [r, .03], [r * .985, h * .5], [r * .99, h - .02], [r * .95, h], [0, h + .003]]
        parts.append(lathe(wave, dx, y, dz, icing, sides=40))
        n = max(8, round(r * 44))
        for k in range(n): # Piping along the foot, and what has run from the edge.
            a = math.tau * k / n
            parts.append(sph(.036, .032, .036, dx + r * 1.03 * math.cos(a), y, dz + r * 1.03 * math.sin(a), icing, sides=8))
            long = h * (.25 + .6 * ((k * 37 + i * 11) % 10) / 10)
            parts.append(tube([[0, 0, 0], [0, -long * .5, 0], [.002, -long, 0]], .007 + .004 * ((k * 7) % 3), shade if (k + i) % 4 == 0 else icing, dx + r * .995 * math.cos(a + .1), y + h - .004, dz + r * .995 * math.sin(a + .1), sides=5))
        y += h - .004
    return prop(parts, [food("food_grapes", .07, y + .15, .04, 20, .7), food("food_grapes", .30, .93, .16, 80, .9), food("food_grapes", -.27, .93, -.2, 200, .9)], lods=True)


def dresser():
    """A waiters' dresser: silver covers in rows, plates in piles."""
    parts = [s(2.6, .86, .5, 0, .08, .25, WALNUT), b(2.5, .08, .44, 0, 0, .22, BLACK), s(2.68, .04, .56, 0, .94, .28, "hotel_marble_cream", r=.01), b(2.6, 1.5, .03, 0, .98, .015, WALNUT)]
    for i in range(4):
        x = -.975 + i * .65
        parts += [b(.58, .56, .02, x, .14, .505, WALNUT, r=.006), b(.58, .13, .02, x, .74, .505, WALNUT, r=.006), b(.12, .014, .02, x, .80, .525, GOLD), sph(.03, .03, .03, x + .22, .42, .52, GOLD, sides=12)]
    parts += [b(2.6, .03, .32, 0, y, .16, WALNUT) for y in (1.42, 1.90)] + [b(.04, 1.5, .32, side * 1.28, .98, .16, WALNUT) for side in (-1, 1)] + [b(2.72, .07, .38, 0, 2.48, .19, WALNUT), b(2.76, .02, .40, 0, 2.55, .2, GOLD)]
    cover = lambda x, y, z, r: [lathe([[r, 0], [r * 1.04, .004], [r * .97, .02], [r * .93, r * .5], [r * .66, r * .9], [r * .2, r * 1.06], [r * .1, r * 1.07], [r * .06, r * 1.15], [r * .13, r * 1.25], [0, r * 1.34]], x, y, z, SILVER, sides=28)]
    pile = lambda x, y, z, r, n: [lathe([[0, 0], [r * .6, 0]] + [p for i in range((n + 1) // 2) for p in ([r, .012 + i * .022], [r * .95, .021 + i * .022])] + [[r * .6, .008 + n * .011], [0, .008 + n * .011]], x, y, z, CHINA, sides=18)]
    for i in range(5):
        parts += cover(-1.0 + i * .5, 1.45, .17, .13) + pile(-1.02 + i * .51, 1.93, .16, .12, 6 + i * 5 % 9)
    return prop(parts + cover(-.8, .98, .3, .19) + cover(-.25, .98, .28, .16) + pile(.35, .98, .28, .14, 14) + pile(.72, .98, .3, .13, 9) + pile(1.06, .98, .26, .11, 20))


def small_table():
    """A table for two that has stayed dry. One candle, one dish under its cover."""
    parts = [lathe([[0, 0], [.46, 0], [.49, .05], [.525, .36], [.53, .69], [.515, .725], [0, .73]], 0, 0, 0, LINEN, sides=36), s(.8, .73, .8, 0, 0, 0, "none")]
    y = .73
    for side in (-1, 1):
        parts += [lathe([[0, .003], [.085, .003], [.125, .015], [.122, .017], [.082, .006], [0, .006]], 0, y, side * .3, CHINA, sides=32), lathe([[.095, .0125], [.1, .0128], [.1, .0135], [.095, .0132]], 0, y, side * .3, GOLD, sides=32)]
        parts += [b(.018, .003, .19, side * -.165, y, side * .3, SILVER), b(.018, .003, .19, side * .165, y, side * .3, SILVER)]
        parts += [lathe([[0, 0], [.032, 0], [.033, .002], [.005, .007], [.004, .02], [.004, .08], [.02, .092], [.034, .125], [.032, .165], [.030, .165], [.032, .125], [.018, .095], [0, .09]], side * .2, y, side * .1, GLASS, sides=20)]
    parts += [lathe([[0, 0], [.055, 0], [.058, .006], [.03, .015], [.011, .03], [.010, .10], [.02, .12], [.024, .14], [0, .14]], .24, y, -.12, SILVER, sides=20), cyl(.02, .15, .24, y + .14, -.12, WAX)]
    return prop(parts, lods=True)


def palm():
    """The restaurant's palm in a pot of this room's colors."""
    p = json.loads(json.dumps(kept("restaurant_foyer", "rest_foyer_palm")))
    for q in p["boxes"]:
        q["material"] = q["material"].replace("#1b6a6e r0.18", "#5a2416 r0.18")
    return p


HOUND = [s(1.9, .35, 2.5, -.24, 0, 0, "none"), s(1.5, 1.2, 1.9, -.24, .35, -.1, "none"), s(1.3, .95, 1.3, -.2, 1.55, .1, "none")]
WESTERN, EASTERN = [(BAY, "k")] + [(BAY, "m")] * 4, [(BAY, "m")] * 5
SOUTHERN = [(5.25, "m"), (5.25, "m"), (4.93, "m"), (4.94, "w"), (4.93, "m"), (5.25, "m"), (5.25, "m")]
TWO = [(2.4, "p"), (5.0, "m"), (2.4, "p")] # Behind the table for two.
PROPS = {
    "inferno_b12_table": table(), "inferno_b12_feast_a": feast("a"), "inferno_b12_feast_b": feast("b"),
    "inferno_b12_chairs_a": chairs([(-1.62, -1.02, 8), (-.95, -.92, -5), (-.30, -1.22, 24), (.40, -.90, 3), (1.05, -1.0, -12), (1.70, -.93, 6)]),
    "inferno_b12_chairs_b": chairs([(-1.66, -.95, -6), (-.92, -1.45, 40, ("x", -90)), (-.22, -.95, 4), (.42, -1.12, -18), (1.62, -1.0, 9)]),
    "inferno_b12_chairs_c": chairs([(-1.60, -.93, 5), (-.95, -1.12, 20), (.36, -.92, -4), (1.02, -1.35, 70, ("z", 90)), (1.72, -1.05, -14)]),
    "inferno_b12_chair_down": chairs([(0, 0, 0, ("x", -90))]), "inferno_b12_chair_head": chairs([(0, 0, 0)]),
    "inferno_b12_front_side": front(EASTERN), "inferno_b12_front_kitchen": front(WESTERN),
    "inferno_b12_front_south": front(SOUTHERN),
    "inferno_b12_front_lift": front([(3.4, "m"), (3.4, "m")]), "inferno_b12_front_door": front([(2.6, "p"), (4.6, "d"), (2.6, "p")]), "inferno_b12_over": prop(cornice(2.24)),
    "inferno_b12_lining_back": lining(9.8, 6), "inferno_b12_lining_side": lining(6.1, 4), "inferno_b12_front_two": front(TWO), "inferno_b12_lining_door": lining(9.8, 3, 2.1),
    "inferno_b12_palm": palm(), "inferno_b12_ceiling": ceiling(), "inferno_b12_medallion": prop(medallion(), lods=True), "inferno_b12_medallion_small": prop(medallion(.72), lods=True),
    "inferno_b12_coupes": coupes(), "inferno_b12_cake": cake(), "inferno_b12_dresser": dresser(), "inferno_b12_small_table": small_table(),
    "inferno_b12_hound": prop(HOUND + [{"size": [1.9, 2.5, 2.57], "at": [-.24, 0, 0], "material": "inferno_b12_hound", "solid": False, "shape": "model", "scene": "res://art/models/inferno_b12_hound/hound.glb", "only": "Hound"}], lods=True, merge=True),
    "inferno_b12_station": prop([s(.46, .92, .40, 0, 0, 0, WALNUT, r=.01), b(.52, .03, .46, 0, .92, 0, BLACK, r=.008), b(.38, .7, .01, 0, .12, .202, WALNUT, r=.004), b(.30, .009, .004, 0, .2, .208, GOLD), b(.30, .009, .004, 0, .72, .208, GOLD),
                                 lathe([[0, 0], [.055, 0], [.057, .008], [.045, .012], [.043, .02], [.03, .042], [.008, .05], [0, .05]], 0, .95, 0, "#c9a552 r0.18 m0.9", sides=28), lathe([[0, 0], [.006, 0], [.006, .012], [.009, .014], [0, .02]], 0, 1.0, 0, SILVER, sides=14)]),
    "inferno_b12_kitchen": prop([], script="inferno/b12_kitchen", moves=True), "inferno_b12_rain": prop([], script="inferno/b12_rain", moves=True),
}

PLACES, LIGHTS = [], []


def light_sconces(bays, x, z, yaw):
    """The flames of a front's sconces."""
    at = -sum(w for w, _ in bays) / 2
    for w, kind in bays:
        if kind in "mw" and w > 4:
            r = min(1.32, w / 2 - .72)
            for c in (at + w / 2 - r - .5, at + w / 2 + r + .5):
                for side in (-1, 1):
                    px, _, pz = spun((c + side * .14, 0, .14), "y", yaw)
                    FLAMES.append([rn(x + px), 2.485, rn(z + pz)])
        at += w


def lay(name, x, z, yaw, kind, near, far, heads=()):
    """A table with its feast and the chairs on both sides."""
    PLACES.extend([P(f"b12_table_{name}", "inferno_b12_table", x, z, yaw), P(f"b12_feast_{name}", f"inferno_b12_feast_{kind}", x, z, yaw),
                   P(f"b12_chairs_{name}_1", f"inferno_b12_chairs_{near}", x, z, yaw), P(f"b12_chairs_{name}_2", f"inferno_b12_chairs_{far}", x, z, yaw + 180)])
    TABLES.append([x, z, *((4.2, 1.24) if yaw % 180 == 0 else (1.24, 4.2)), TOP])
    for cx in (-1.32, 1.32):
        for wx, wy, wz in WICKS:
            px, _, pz = spun((cx + wx, 0, wz), "y", yaw)
            FLAMES.append([rn(x + px), rn(TOP + wy - .004), rn(z + pz)])


STAND = 13.7 # The long tables' middle.
for i, z in enumerate((6.4, 10.62, 14.84)):
    lay(f"west_{i + 1}", -STAND, z, 90, "aba"[i], "acb"[i], "bac"[i])
    lay(f"east_{i + 1}", STAND, z, -90, "bab"[i], "cab"[i], "abc"[i])
for i, x in enumerate((-2.11, 2.11)):
    lay(f"south_{i + 1}", x, 26.9, 0, "ab"[i], "bc"[i], "ca"[i])
PLACES += [P(f"b12_head_{i}", "inferno_b12_chair_" + kind, x, z, yaw) for i, (kind, x, z, yaw) in enumerate((("head", -STAND, 3.75, 6), ("down", -13.2, 17.9, 160), ("head", STAND + .1, 3.6, -14), ("head", 13.6, 17.55, 186), ("down", 5.3, 26.4, -70), ("head", -4.75, 27.0, 97)))]

# The walls.
PLACES += [P("b12_front_west", "inferno_b12_front_kitchen", -SIDE, 15.2, 90), P("b12_front_east", "inferno_b12_front_side", SIDE, 15.2, -90), P("b12_front_south", "inferno_b12_front_south", 0, 28.9, 180, y=.003),
           P("b12_front_lift_1", "inferno_b12_front_lift", -4.52, 1.4, y=.003), P("b12_front_lift_2", "inferno_b12_front_lift", 4.52, 1.4, y=.003), P("b12_over", "inferno_b12_over", 0, 1.4, y=.003)]
light_sconces(WESTERN, -SIDE, 15.2, 90)
light_sconces(EASTERN, SIDE, 15.2, -90)
light_sconces(SOUTHERN, 0, 28.9, 180)
WALLS = []
for name, side in (("west", -1), ("east", 1)):
    a, c = sorted((side * 8, side * 18))
    WALLS.append(wall(f"b12_room_{name}", [a, 1.3], [c, 1.3], PAPER, [gap("door", 5.1 if side > 0 else 4.9, 1.8, 2.85)]))
    PLACES.append(P(f"b12_front_door_{name}", "inferno_b12_front_door", side * 13.1, 1.4, y=.003))

# The ceiling, with what still hangs from it.
PLACES.append(P("b12_ceiling", "inferno_b12_ceiling", 0, 0))
LOW = []
for i, (x0, z0, x1, z1) in enumerate(above.COFFERS):
    x, z = (x0 + x1) / 2, (z0 + z1) / 2
    if i % 7 != 3: # A few have come down.
        PLACES.append(P(f"b12_medallion_{i + 1}", "inferno_b12_medallion", x, z, y=HIGH - .05 - float(above.sag(i, .5, .5)) - .09))
    for u, v, deep, wide in above._SAGS[i][:1]:
        LOW.append([rn(x0 + u * (x1 - x0)), rn(z0 + v * (z1 - z0))])
PLACES += [P("b12_lustre_1", "rest_salon_lustre", -2.48, 4.6, y=2.95), P("b12_lustre_2", "rest_salon_lustre", 2.48, 4.6, y=2.95)]

# By the kitchen.
KITCHEN = 1.4 + BAY * 4.5
PLACES += [P("b12_rain", "inferno_b12_rain", 0, 0), P("b12_kitchen", "inferno_b12_kitchen", -SIDE + .01, KITCHEN, 90), P("b12_station", "inferno_b12_station", -SIDE + .63, KITCHEN - 1.95, 90), P("b12_hound", "inferno_b12_hound", -14.1, 25.3, 90)]
TABLES.append([-14.1, 25.1, 2.9, 2.2, -1]) # No drop falls on the hound: its water runs.

# The side rooms.
for name, x in (("west", -13), ("east", 13)):
    PLACES += [P(f"b12_lining_{name}_back", "inferno_b12_lining_back" if x < 0 else "inferno_b12_front_two", x, -4.89, y=.003), P(f"b12_lining_{name}_1", "inferno_b12_lining_side", x - 4.89, -1.85, 90), P(f"b12_lining_{name}_2", "inferno_b12_lining_side", x + 4.89, -1.85, -90), P(f"b12_lining_{name}_door", "inferno_b12_lining_door", x, 1.2, 180, y=.003)]
light_sconces(TWO, 13, -4.89, 0)

# Elsewhere.
PLACES += [P("b12_coupes", "inferno_b12_coupes", -5.0, 3.2, 20), P("b12_cake", "inferno_b12_cake", 5.0, 3.2), P("b12_fern_1", "inferno_b12_palm", 16.6, 26.9), P("b12_fern_2", "inferno_b12_palm", -16.9, 2.6), P("b12_fern_3", "inferno_b12_palm", 16.9, 2.7),
           P("b12_dresser_1", "inferno_b12_dresser", 17.8, 22.6, -90), P("b12_down_1", "inferno_b12_chair_down", 11.6, 26.9, 35)]
TABLES += [[-5.0, 3.2, 1.3, 1.3, .73], [5.0, 3.2, 1.3, 1.3, .75], [17.55, 22.6, .56, 2.68, .98]]
# The west room is where the plates wait. In the east one a table for two has stayed dry.
PLACES += [P("b12_dresser_2", "inferno_b12_dresser", -16.2, -4.80), P("b12_dresser_3", "inferno_b12_dresser", -13.0, -4.80), P("b12_dresser_4", "inferno_b12_dresser", -9.8, -4.80), P("b12_table_store", "inferno_b12_table", -13.0, -1.6),
           P("b12_small_table", "inferno_b12_small_table", 13, -2.3), P("b12_small_chair_1", "inferno_b12_chair_head", 13, -3.0), P("b12_small_chair_2", "inferno_b12_chair_head", 13.05, -1.55, 184)]
FLAMES.append([13.24, .73 + .288, -2.42])

# Light. The candles light the tables, and the hound has the lamp over the kitchen's doors.
for name, x, z in (("west_1", -13.2, 7.0), ("west_2", -13.2, 13.8), ("east_1", 13.2, 7.0), ("east_2", 13.2, 13.8), ("south_1", -2.9, 26.4), ("south_2", 3.4, 26.4)):
    LIGHTS.append(Lt(f"b12_{name}", x, z, 1.9, (.1, .1), 1.6 if "south" not in name else 1.1, 8.5, CANDLE, panel=False))
LIGHTS += [Lt("b12_arrive", 9.2, 17.2, 2.9, (.1, .1), 1.3, 8.0, CANDLE, panel=False), Lt("b12_hound_light", -11.3, 24.5, 2.7, (.1, .1), 4.6, 6.5, CANDLE, panel=False), Lt("b12_hound_back", -16.6, 26.6, 2.6, (.1, .1), .8, 4.5, CANDLE, panel=False), Lt("b12_dresser_light", 14.6, 21.8, 2.3, (.1, .1), 1.6, 6.5, CANDLE, panel=False),
           Lt("b12_way", -8.2, 21.4, 2.9, (.1, .1), 1.9, 8.0, CANDLE, panel=False), Lt("b12_lift", 0, 4.4, 2.7, (.1, .1), 1.6, 9.0, CANDLE, panel=False), Lt("b12_store", -13, -2.0, 2.6, (.1, .1), 1.0, 7.0, CANDLE, panel=False), Lt("b12_two", 13.2, -2.3, 1.5, (.1, .1), 1.0, 6.0, CANDLE, panel=False)]

(R / "data/inferno").mkdir(exist_ok=True)
(R / "data/inferno/b12.json").write_text(json.dumps({"tables": TABLES, "low": LOW, "flames": FLAMES}, separators=(", ", ": ")).replace("], \"", "],\n\"") + "\n")

# The floor mirrors one light for each pair of candles.
_lamps = [(x, 1.33, z, 1.0) for x in (-STAND, STAND) for z in (5.08, 9.3, 13.52, 16.16)] + [(x, 1.33, 26.9, 1.0) for x in (-3.43, .79, 3.43)] + [(-17.5, 1.7, KITCHEN - .5, .7), (-17.5, 1.7, KITCHEN + .5, .7)]
_lamps += [(0, 0, 0, 0)] * (16 - len(_lamps))
(R / "art/materials/inferno_b12_floor.tres").write_text(f"""[gd_resource type="ShaderMaterial" format=3]

[ext_resource type="Shader" path="res://game/props/inferno/b12_floor.gdshader" id="1"]
[ext_resource type="Texture2D" path="res://art/textures/hotel_parquet/color.jpg" id="2"]
[ext_resource type="Texture2D" path="res://art/textures/hotel_parquet/normal.jpg" id="3"]
[ext_resource type="Texture2D" path="res://art/textures/hotel_parquet/arm.jpg" id="4"]

[resource]
resource_name = "inferno_b12_floor"
shader = ExtResource("1")
shader_parameter/wood = ExtResource("2")
shader_parameter/wood_normal = ExtResource("3")
shader_parameter/wood_rough = ExtResource("4")
shader_parameter/lamps = PackedVector4Array({", ".join(str(rn(v)) for lamp in _lamps for v in lamp)})
""")

LIGHTS += [Lt(f"b12_fill_{i + 1}", x, z, y, (.1, .1), e, r, CANDLE, panel=False) for i, (x, z, y, e, r) in enumerate(((-15.8, 20.0, 2.4, 1.5, 6.5), (14.4, 26.6, 2.4, 1.1, 6.5), (8.8, 21.6, 3.0, 0.8, 6), (0, 24.6, 3.2, 0.5, 6),))] # Weak ones between the lamps, so that no corner is black.
VIEWS = [("arrive", (6.4, 10.9), -100, -5), ("table", (10.6, 4.2), 218, -10), ("walk", (9.6, 10.6), 184, -4), ("feast", (11.9, 9.6), -112, -17), ("wet", (9.4, 17.6), 28, -20), ("south", (9.4, 24.6), 88, -4), ("south_table", (3.6, 24.9), 140, -13), ("hound", (-8.6, 24.9), 92, 2), ("hound_near", (-11.7, 23.6), 125, 10), ("kitchen", (-15.4, 24.0), 130, -4),
         ("way", (-8.6, 24.8), 20, -8), ("west", (-9.6, 21.0), 12, -4), ("curtain", (2.0, 6.4), 184, -6), ("curtain_south", (-2.5, 23.6), -12, -8), ("lift", (0, 6.8), 0, 0), ("ceiling", (-10.4, 13.0), 150, 34), ("store", (-13, .3), 0, -8), ("two", (13.6, .4), 10, -14),
         ("above", (-6.6, 6.6), 218, -32, 6.67), ("below", (4.0, 6.6), 160, 28, -3.3)]
