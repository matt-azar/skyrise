"""B11, lust: a grand hotel's bedroom floor, open to the shaft, where the wind never stops.

Doors stand open on lit rooms with unmade beds. Curtains stream out of them and sheets from the
rails, all one way round, and linen, letters and petals go round and round in the shaft (b11_wind.gd).
Seen from above the wind turns against the clock: south on the west side, east on the south side.
"""
import json

from floor_kit import *

WALNUT, GOLD, BRASS, PLASTER, PAPER = "inferno_b11_walnut", "hotel_gold", "hotel_brass", "inferno_b11_plaster", "inferno_b11_paper"
ROOM = "inferno_b11_paper_room"
BLACK, SHADE, LINEN = "marble_black", "hotel_shade", "#e6dccb r0.95"
DUSK = "inferno_b11_dusk"
WARM, VIOLET = "#ffb66e", "#8272d8"
HIGH = 4.7
SIDE, SOUTH = 13.4, 25.6 # The bedrooms' walls, on both sides and in the south.
BAY = 4.8 # On both sides, from z = 1.3.
WIDE = 26.8 / 5 # In the south.
OPEN = 1.7 # A pair of doors.
TALL = 2.75
LOOK = {"floor": "inferno_b11_carpet", "ceiling": PLASTER, "wall": PAPER, "outer": ROOM, "west": "inferno_b11_carpet", "east": "inferno_b11_carpet", "stairs": "marble_black", "rail": "hotel_brass"}

HOTEL = json.loads((R / "data/props/hotel.json").read_text())["props"]
THINGS = "res://art/models/inferno_b11_things/things.glb"
GLASS = "#dcebe4 r0.05 a0.28"


def moved(boxes, x, y, z):
    return [{**q, "at": [rn(q["at"][0] + x), rn(q["at"][1] + y), rn(q["at"][2] + z)]} for q in boxes]


def boxes(name):
    return HOTEL[name]["boxes"]


def fan(x, y, z, r, rays=11):
    """A rising sun of gilded rays over a door."""
    parts = [prism(arc(0, 0, r, 0, 180, 24), .03, x, y, z, WALNUT)]
    parts += [tube([[r * math.cos(math.radians(a)), r * math.sin(math.radians(a)), 0] for a in range(0, 181, 9)], .014, GOLD, x, y, z + .02, sides=6)]
    parts += [prism(arc(0, 0, r * .3, 0, 180, 14), .05, x, y, z + .012, GOLD)]
    for i in range(rays):
        a = math.radians(180 * (i + .5) / rays)
        half = math.radians(180 / rays * .28)
        points = [[r * .36 * math.cos(a - half), r * .36 * math.sin(a - half)], [r * .93 * math.cos(a - half), r * .93 * math.sin(a - half)], [r * .93 * math.cos(a + half), r * .93 * math.sin(a + half)], [r * .36 * math.cos(a + half), r * .36 * math.sin(a + half)]]
        parts.append(prism([[p[0], p[1] - min(q[1] for q in points)] for p in points], .022, x, y + min(q[1] for q in points), z + .014, GOLD))
    return parts


def leaf(x, z, along, inside=False):
    """One leaf of a pair of doors, shut (along x) or folded back against the wall behind (along z)."""
    w, t = OPEN / 2 - .012, .045
    size = lambda a, h, c: (c, h, a) if along == "z" else (a, h, c)
    put = lambda a, h, c, da, y, dc, m, **k: b(*size(a, h, c), x + (dc if along == "z" else da), y, z + (da if along == "z" else dc), m, **k)
    parts = [put(w, TALL - .02, t, 0, .01, 0, WALNUT, solid=True)]
    for face in (-1, 1):
        for low, high in ((.16, .92), (1.06, 2.58)):
            parts += [put(w - .24, high - low, .012, 0, low, face * (t / 2 + .003), WALNUT, r=.004)]
            parts += [put(w - .3, .009, .004, 0, y, face * (t / 2 + .011), GOLD) for y in (low + .05, high - .06)]
            parts += [put(.009, high - low - .11, .004, s_ * (w / 2 - .155), low + .05, face * (t / 2 + .011), GOLD) for s_ in (-1, 1)]
        parts += [put(w - .1, .10, .004, 0, .025, face * (t / 2 + .002), BRASS)]
    return parts


def sconce(x, y, z):
    return moved(boxes("hotel_sconce"), x, y, z)


def pilaster(x, lit=True, w=.44):
    parts = [s(w, 4.02, .12, x, 0, .06, WALNUT), b(w + .08, .30, .17, x, 0, .085, BLACK), b(w + .03, .03, .15, x, .30, .075, GOLD)]
    parts += [b(.022, 3.2, .012, x + d, .42, .124, GOLD) for d in (-.12, 0, .12)]
    parts += [b(w + .10 * i, .07, .15 + .035 * i, x, 3.76 + .075 * i, (.15 + .035 * i) / 2, GOLD if i % 2 else WALNUT) for i in range(4)]
    return parts + (sconce(x, 2.2, .135) if lit else [])


def wainscot(x0, x1, panels):
    w = x1 - x0
    x = (x0 + x1) / 2
    parts = [b(w, 1.12, .03, x, 0, .015, WALNUT), b(w, .13, .05, x, 0, .025, BLACK), b(w, .045, .065, x, 1.12, .0325, WALNUT), b(w, .012, .072, x, 1.105, .036, GOLD)]
    each = w / panels
    for i in range(panels):
        c = x0 + each * (i + .5)
        parts += [b(each - .16, .74, .014, c, .25, .036, WALNUT, r=.005), b(each - .24, .008, .004, c, .29, .045, GOLD), b(each - .24, .008, .004, c, .94, .045, GOLD)]
    return parts


def cornice(length):
    parts = [b(length, .05, .05, 0, 3.98, .025, GOLD), b(length, .12, .10, 0, 4.30, .05, PLASTER), b(length, .13, .22, 0, 4.42, .11, PLASTER), b(length, .15, .36, 0, 4.55, .18, PLASTER), b(length, .018, .24, 0, 4.405, .12, GOLD)]
    n = round(length / .3)
    return parts + [b(.05, .17, .028, -length / 2 + (i + .5) * length / n, 4.07, .014, GOLD) for i in range(n)]


def doorway(x, open_, back=.2):
    parts = []
    for side in (-1, 1):
        parts += [s(.16, TALL + .16, .09, x + side * (OPEN / 2 + .08), 0, .045, WALNUT), b(.05, TALL + .10, .12, x + side * (OPEN / 2 + .025), 0, .06, WALNUT), b(.02, TALL + .1, .10, x + side * (OPEN / 2 + .11), .0, .055, GOLD)]
        parts += [b(.02, TALL, back + .02, x + side * (OPEN / 2 - .008), 0, -back / 2, WALNUT), b(.12, TALL + .12, .05, x + side * (OPEN / 2 + .05), 0, -back - .025, WALNUT)]
    parts += [b(OPEN + .5, .14, .13, x, TALL + .02, .065, WALNUT), b(OPEN + .56, .022, .15, x, TALL + .16, .075, GOLD), b(OPEN, .02, back + .02, x, TALL - .012, -back / 2, WALNUT), b(OPEN + .22, .12, .05, x, TALL, -back - .025, WALNUT)]
    parts += fan(x, TALL + .19, .02, .82)
    if open_:
        parts += [q for side in (-1, 1) for q in leaf(x + side * (OPEN / 2 + .03), -back - OPEN / 4 - .06, "z")]
        parts += [tube([[-OPEN / 2, 0, 0], [OPEN / 2, 0, 0]], .012, GOLD, x, TALL - .07, .03, sides=8)]
    else:
        parts += [q for side in (-1, 1) for q in leaf(x + side * OPEN / 4, .032, "x")]
        parts += [sph(.055, .055, .055, x + side * .07, 1.03, .10, GOLD, sides=14) for side in (-1, 1)] + [b(OPEN - .03, .007, .005, x, .001, .05, "#ffca86 g1.6")]
    return parts


def plate(x):
    return [b(.13, .07, .012, x, 1.62, .006, GOLD, r=.004)]


def front(kinds, width):
    """A row of bedroom doors, seen from the gallery. o is an open one, x a shut one, m a mirror and p bare paneling."""
    length = width * len(kinds)
    parts = cornice(length)
    for i in range(len(kinds) + 1):
        x = -length / 2 + i * width
        parts += pilaster(min(max(x, -length / 2 + .22), length / 2 - .22))
    for i, kind in enumerate(kinds):
        x = -length / 2 + (i + .5) * width
        inner = width / 2 - .22
        if kind in "ox":
            edge = OPEN / 2 + .16
            parts += doorway(x, kind == "o") + wainscot(x - inner, x - edge, 1) + wainscot(x + edge, x + inner, 1) + plate(x + edge + .22)
        else:
            parts += wainscot(x - inner, x + inner, 3)
            if kind == "m":
                parts += mirror(x)
    return prop(parts)


def mirror(x):
    """A tall stepped mirror."""
    steps = [[-.62, 0], [-.62, 1.75], [-.44, 1.75], [-.44, 2.0], [-.22, 2.0], [-.22, 2.2], [.22, 2.2], [.22, 2.0], [.44, 2.0], [.44, 1.75], [.62, 1.75], [.62, 0]]
    outer = [[p[0] * 1.09, p[1] * 1.035] for p in steps]
    return [prism(outer, .03, x, 1.3, .015, GOLD), prism(steps, .012, x, 1.335, .032, "#8f93a4 r0.05 m1")]


# --- What stands in the bedrooms. Their doorways are the origin, and they lie to -Z.

def window(x, z, w=1.9, h=3.1, y=.55):
    """A tall window with the last light of a violet evening in it."""
    parts = [b(w + .24, h + .26, .08, x, y - .13, z + .04, WALNUT), b(w, h, .02, x, y, z + .085, DUSK), b(w + .4, .06, .2, x, y - .17, z + .1, BLACK)]
    parts += [b(.045, h, .035, x + d * w, y, z + .1, WALNUT) for d in (-.5, -.22, .22, .5)] + [b(w, .04, .035, x, y + h * q, z + .1, WALNUT) for q in (0, .25, .5, .75, 1)]
    parts += [tube([[-w / 2 - .3, 0, 0], [w / 2 + .3, 0, 0]], .016, GOLD, x, y + h + .22, z + .2, sides=8)]
    return parts


def lamp(x, y, z):
    """A bedside lamp, burning."""
    return moved(boxes("hotel_table_lamp"), x, y, z) + [lathe([[.155, 0], [.15, .012], [.1, .17], [.075, .2]], x, y + .3, z, "#ffcf96 r0.9 g1.7", sides=24), lathe([[0, 0], [.076, 0], [.076, .008], [0, .012]], x, y + .498, z, GOLD, sides=20), lathe([[.151, 0], [.159, 0], [.159, .01], [.151, .01]], x, y + .3, z, GOLD, sides=24)]


def coupe(x, y, z, full=.6):
    parts = [lathe([[0, 0], [.031, 0], [.032, .0015], [.006, .006], [.0036, .02], [.0036, .085], [.012, .094], [.043, .118], [.047, .136], [.0455, .136], [.0415, .119], [.011, .0965], [0, .096]], x, y, z, GLASS, sides=20)]
    return parts + ([lathe([[0, 0], [.012, .0005], [.037, .0145], [.04, .0185], [0, .0185]], x, y + .098, z, "#c79a4e r0.1", sides=18)] if full else [])


def bottle(x, y, z):
    return [lathe([[0, 0], [.04, 0], [.043, .006], [.043, .17], [.036, .21], [.017, .25], [.0145, .275], [.017, .277], [.017, .288], [.0145, .29], [.0135, .3], [0, .3]], x, y, z, "#0f2416 r0.12", sides=20), lathe([[.0434, .05], [.0434, .13]], x, y, z, "#e8dcbf r0.7", sides=20)]


def nightstand(x, z, top):
    return [s(.46, .52, .40, x, .04, z, WALNUT, r=.012), b(.42, .05, .36, x, 0, z, BLACK), b(.5, .025, .44, x, .56, z, BLACK, r=.008), b(.40, .006, .004, x, .43, z + .202, GOLD), b(.40, .006, .004, x, .28, z + .202, GOLD), b(.12, .014, .02, x, .36, z + .21, GOLD), b(.12, .014, .02, x, .2, z + .21, GOLD)] + [q for part in top for q in part]


def rug(x, z, w, d, field="#6b3a4c r1"):
    return [b(w, .008, d, x, 0, z, "#2b1c2f r1"), b(w - .16, .010, d - .16, x, 0, z, "#a98a4e r1"), b(w - .22, .012, d - .22, x, 0, z, field), b(w - .7, .014, d - .7, x, 0, z, "#a98a4e r1"), b(w - .75, .016, d - .75, x, 0, z, "#2b1c2f r1")]


def lining(w, d):
    """Skirting, a rail for pictures and a cornice round three walls."""
    parts = []
    for y, h, t, m in ((0, .16, .03, "#d8cdb2 r0.6"), (3.3, .035, .03, GOLD), (4.45, .25, .14, PLASTER), (4.42, .02, .16, GOLD)):
        parts += [b(w - .2, h, t, 0, y, -d + t / 2, m)] + [b(t, h, d - .2, side * (w / 2 - .1 - t / 2), y, -d / 2 - .05, m) for side in (-1, 1)]
    return parts


def bedroom(w, d, kind):
    """All that stands still in a room but the bed."""
    parts = lining(w, d)
    left = -w / 2 + .1
    if kind == "a": # The bed stands against the wall on the left, its foot in view from the door.
        parts += window(.75, -d + .001) + rug(.2, -d / 2 - .15, 2.6, 2.0)
        parts += nightstand(left + .28, -d / 2 - 1.42, [lamp(left + .22, .585, -d / 2 - 1.47), coupe(left + .38, .585, -d / 2 - 1.30)]) + nightstand(left + .28, -d / 2 + .98, [bottle(left + .2, .585, -d / 2 + 1.03), coupe(left + .35, .585, -d / 2 + .97, 0)])
    elif kind == "b":
        parts += window(-.7, -d + .001) + rug(-.1, -d / 2 - .1, 2.6, 2.0, "#4b3a58 r1")
        parts += nightstand(-left - .28, -d / 2 - 1.42, [lamp(-left - .22, .585, -d / 2 - 1.47)]) + nightstand(-left - .28, -d / 2 + .98, [coupe(-left - .32, .585, -d / 2 + 1.03), coupe(-left - .2, .585, -d / 2 + .93, 0)])
    else: # Head to the wall across from the door.
        parts += window(-1.65, -d + .001, 1.2) + rug(.55, -d / 2 + .1, 2.8, 1.7)
        parts += nightstand(-.5, -d + .24, [lamp(-.5, .585, -d + .2)]) + nightstand(1.75, -d + .24, [lamp(1.75, .585, -d + .2), coupe(1.62, .585, -d + .36)])
    return prop(parts, lods=True)


def bed(name, which):
    """The hotel's double bed, as somebody left it."""
    return prop(boxes(name)[:-2] + [s(1.5, .56, 1.98, 0, 0, 0, "none"), b(1.5, .24, 1.98, 0, .32, 0, "#e9e0cd r0.95", r=.05)], [{"scene": THINGS, "at": [0, 0, 0], "only": [which]}], merge=True,
                seats=[{"at": [side * .5, .57, .35], "yaw": side * 90, "size": [.5, .9, .9]} for side in (-1, 1)])


def beams():
    """The gallery's ceiling: beams from the bedrooms' walls to the shaft, a frame between each two and a stepped lip round the shaft."""
    parts = []
    def beam(w, d, x, z):
        return [b(w, .16, d, x, HIGH - .16, z, PLASTER), b(w if w > d else w - .16, .12, d if d > w else d - .16, x, HIGH - .28, z, PLASTER), b(w if w > d else .06, .02, d if d > w else .06, x, HIGH - .295, z, GOLD)]
    for side in (-1, 1):
        for z in (6.1, 10.9, 15.7, 20.5):
            parts += beam(5.7, .46, side * 10.3, z)
        parts += beam(.46, 5.0, side * 13.4, 23.1) + frame(side * 13.65, side * 17.85, 20.7, 28.85)
        for z0, z1 in ((1.6, 5.87), (6.33, 10.67), (11.13, 15.47), (15.93, 20.27), (20.73, 25.3)):
            parts += frame(side * 7.65, side * 12.75, z0, z1)
    for i in range(1, 5):
        parts += beam(.46, 3.0, -13.4 + WIDE * i, 23.95)
    for x0, x1 in ((-7.3, -2.9), (-2.4, 2.4), (2.9, 7.3)):
        parts += frame(x0, x1, 22.8, 25.1)
    for x in (-7.35, 7.35, -2.7, 2.7):
        parts += beam(.46, 5.9, x, 4.5)
    for x0, x1 in ((-7.1, -2.95), (-2.45, 2.45), (2.95, 7.1)):
        parts += frame(x0, x1, 1.8, 7.3)
    # Round the shaft.
    for w, d, x, z in ((15.1, .5, 0, 7.72), (15.1, .5, 0, 22.28), (.5, 14.06, -7.28, 15), (.5, 14.06, 7.28, 15)):
        long_x = w > d
        parts += [b(w, .34, d, x, HIGH - .34, z, PLASTER), b(w + (0 if long_x else .1), .10, d + (.1 if long_x else 0), x, HIGH - .40, z, WALNUT), b(w + (0 if long_x else .14), .022, d + (.14 if long_x else 0), x, HIGH - .31, z, GOLD)]
    return prop(parts)


def frame(x0, x1, z0, z1):
    """A sunk panel with a molding round it."""
    x0, x1 = min(x0, x1), max(x0, x1)
    w, d, x, z = x1 - x0, z1 - z0, (x0 + x1) / 2, (z0 + z1) / 2
    parts = []
    for inset, t, h, m in ((0, .22, .10, PLASTER), (.22, .035, .06, GOLD), (.8, .06, .035, PLASTER)):
        parts += [b(w - 2 * inset, h, t, x, HIGH - h, z + side * (d / 2 - inset - t / 2), m) for side in (-1, 1)] + [b(t, h, d - 2 * inset - 2 * t, x + side * (w / 2 - inset - t / 2), HIGH - h, z, m) for side in (-1, 1)]
    return parts + [lathe([[0, 0], [.09, .0], [.3, .03], [.42, .055], [.46, .06]], x, HIGH - .06, z, PLASTER, sides=32)] if min(w, d) > 2.5 else parts


def border():
    """Black marble and brass where the carpet ends."""
    parts = []
    def strip(w, d, x, z):
        return [b(w, .008, d, x, 0, z, BLACK)]
    def line(w, d, x, z):
        return [b(w, .0105, d, x, 0, z, GOLD)]
    for w, d, x, z in ((15.2, .62, 0, 7.68), (15.2, .62, 0, 22.32), (.62, 14.0, -7.3, 15), (.62, 14.0, 7.3, 15)):
        parts += strip(w, d, x, z)
    for w, d, x, z in ((15.3, .03, 0, 7.3), (15.3, .03, 0, 22.7), (.03, 15.4, -7.68, 15), (.03, 15.4, 7.68, 15), (15.3, .02, 0, 7.45), (15.3, .02, 0, 22.55), (.02, 15.1, -7.53, 15), (.02, 15.1, 7.53, 15)):
        parts += line(w, d, x, z)
    for side in (-1, 1):
        parts += strip(.4, 19.2, side * 13.1, 10.9) + line(.025, 19.2, side * 12.86, 10.9)
    return prop(parts + strip(26.2, .4, 0, 25.3) + line(25.7, .025, 0, 25.06))


def alcove_window():
    """The bay at the corner of the gallery: a wide window of dusk, with a seat under it."""
    parts = window(0, 0, 3.1, 3.3, .75) + pilaster(-1.96) + pilaster(1.96) + cornice(4.4) + [s(3.6, .42, .52, 0, .06, .30, WALNUT, r=.02), b(3.5, .06, .46, 0, 0, .28, BLACK), b(3.56, .12, .50, 0, .47, .30, "hotel_velvet_red", r=.045), b(3.62, .012, .54, 0, .465, .30, GOLD)]
    return prop(parts, seats=[{"at": [x, .59, .32], "size": [.9, .9, .5]} for x in (-1.1, 0, 1.1)])


def lovers():
    """Two small ancient lovers of fired clay on a column, which no wind reaches under their glass."""
    parts = [s(.66, .10, .66, 0, 0, 0, BLACK), cyl(.58, .06, 0, .10, 0, GOLD), cyl(.49, .78, 0, .16, 0, "hotel_marble_cream"), s(.5, .5, .5, 0, .2, 0, "none")]
    parts += [cyl(.046, .72, .247 * math.cos(math.tau * i / 20), .19, .247 * math.sin(math.tau * i / 20), "hotel_marble_cream") for i in range(20)]
    parts += [lathe([[0, 0], [.27, 0], [.285, .02], [.27, .04], [.30, .06], [.32, .085], [0, .085]], 0, .92, 0, GOLD, sides=40), s(.68, .07, .68, 0, 1.005, 0, BLACK, r=.012),
              lathe([[0, 0], [.285, 0], [.29, .012], [.275, .03], [0, .03]], 0, 1.075, 0, WALNUT, sides=40),
              lathe([[.262, 0], [.265, .38], [.25, .50], [.2, .60], [.11, .655], [0, .67]], 0, 1.10, 0, "#eef4ff r0.03 a0.05", sides=48), lathe([[.262, 0], [.268, 0], [.268, .012], [.262, .012]], 0, 1.10, 0, GOLD, sides=48)]
    return prop(parts, [{"scene": "res://art/models/inferno_b11_lovers/inferno_b11_lovers.gltf", "at": [0, 1.105, 0], "scale": 1.55}], lods=True)


def suite():
    """The large bedroom beside the elevator. The origin is its doorway, and it lies to -Z, 10 wide and 6.3 deep."""
    parts = lining(10, 6.2) + window(-2.7, -6.199, 2.2, 3.3) + window(2.7, -6.199, 2.2, 3.3) + rug(0, -3.0, 4.4, 2.6)
    parts += nightstand(-1.35, -5.9, [lamp(-1.35, .585, -5.93)]) + nightstand(1.35, -5.9, [lamp(1.35, .585, -5.93), coupe(1.24, .585, -5.76)])
    parts += moved(pilaster(-1.35, False) + pilaster(1.35, False), 0, 0, -6.2)
    parts += moved(fan(0, 2.1, 0, .95, 13), 0, 0, -6.18)
    return prop(parts, lods=True)


def bath():
    """The bathroom of the suite on the other side: tiles, a tub in the middle and a long mirror."""
    parts = lining(10, 6.2) + window(0, -6.199, 2.6, 3.3)
    n = 10
    parts += [b(.98, .012, .98, -4.4 + i * .98, 0, -5.6 + j * .98, "hotel_marble_white" if (i + j) % 2 else BLACK) for i in range(n) for j in range(6)]
    parts += moved(pilaster(-2.0) + pilaster(2.0), 0, 0, -6.2)
    parts += [s(2.0, .06, 1.2, 0, .012, -3.4, "hotel_marble_cream", r=.015), b(2.06, .02, 1.26, 0, .012, -3.4, GOLD)]
    return prop(parts, lods=True)


ROOM_W, ROOM_S = BAY, WIDE
PROPS = {
    "inferno_b11_front_west": front("ooxo", BAY), "inferno_b11_front_east": front("ooxo", BAY), "inferno_b11_front_south": front("oxoxo", WIDE),
    "inferno_b11_front_lift": front("xm", 3.32), "inferno_b11_front_lift_2": front("mx", 3.32), "inferno_b11_front_suite": front("o", 5.3), "inferno_b11_front_end": front("m", 4.4), "inferno_b11_front_short": front("p", 3.2),
    "inferno_b11_over": prop(cornice(2.1)), "inferno_b11_beams": beams(), "inferno_b11_border": border(), "inferno_b11_alcove": alcove_window(), "inferno_b11_lovers": lovers(),
    "inferno_b11_room_a": bedroom(ROOM_W, 4.5, "a"), "inferno_b11_room_b": bedroom(ROOM_W, 4.5, "b"), "inferno_b11_room_c": bedroom(ROOM_S, 3.3, "c"),
    "inferno_b11_suite": suite(), "inferno_b11_bath": bath(),
    "inferno_b11_bed_a": bed("hotel_bed_double", "bed_a"), "inferno_b11_bed_b": bed("hotel_bed_double", "bed_b"),
    "inferno_b11_sheet": prop([], [{"scene": THINGS, "at": [0, 0, 0], "only": ["heap"]}]),
    "inferno_b11_wind": prop([], script="inferno/b11_wind", moves=True), "inferno_b11_doors": prop([], script="inferno/b11_doors", moves=True),
}

WALLS, PLACES, LIGHTS = [], [], []


def gaps(kinds, width):
    return [gap(f"door_{i + 1}", (i + .5) * width, OPEN, TALL) for i, kind in enumerate(kinds) if kind == "o"]


# The bedrooms' walls. Doors that stay shut have wall behind them.
for name, side in (("west", -1), ("east", 1)):
    kinds = "oxoo" if side < 0 else "ooxo" # From north to south.
    WALLS.append(wall(f"b11_front_{name}", [side * SIDE, 1.3], [side * SIDE, 1.3 + 4 * BAY], PAPER, gaps(kinds, BAY)))
    for i in range(1, 5):
        WALLS.append(wall(f"b11_{name}_{i}", [side * 18, 1.3 + BAY * i], [side * SIDE, 1.3 + BAY * i], ROOM if i < 4 else PAPER))
    PLACES.append(P(f"b11_front_{name}", f"inferno_b11_front_{name}", side * (SIDE - .1), 1.3 + 2 * BAY, -side * 90))
    for i, kind in enumerate(kinds):
        if kind == "o":
            z, look = 1.3 + BAY * (i + .5), "ab"[i % 2]
            head = (-1 if look == "a" else 1) * side # Which way the bed's head is.
            PLACES += [P(f"b11_{name}_room_{i + 1}", f"inferno_b11_room_{look}", side * (SIDE + .0), z, -side * 90),
                       P(f"b11_{name}_bed_{i + 1}", f"inferno_b11_bed_{look}", side * (SIDE + 2.47), z + head * 1.21, 0 if head < 0 else 180)]
            LIGHTS.append(Lt(f"b11_{name}_light_{i + 1}", side * 16.1, z + head * .9, 1.75, (.1, .1), .95, 6.0, WARM, panel=False))
    # The corner of the gallery, with a window in each outer wall.
    PLACES += [P(f"b11_alcove_{name}", "inferno_b11_alcove", side * 15.7, 28.89, 180), P(f"b11_alcove_{name}_2", "inferno_b11_alcove", side * 17.89, 23.9, -side * 90),
               P(f"b11_end_{name}", "inferno_b11_front_end", side * 15.7, 20.6), P(f"b11_short_{name}", "inferno_b11_front_short", side * 13.5, 27.3, side * 90)]

WALLS.append(wall("b11_front_south", [-SIDE, SOUTH], [SIDE, SOUTH], PAPER, gaps("oxoxo", WIDE)))
PLACES.append(P("b11_front_south", "inferno_b11_front_south", 0, SOUTH - .1, 180))
for i in range(6):
    WALLS.append(wall(f"b11_south_{i}", [-SIDE + WIDE * i, SOUTH], [-SIDE + WIDE * i, 29], ROOM if 0 < i < 5 else PAPER))
for i in (0, 2, 4):
    x = -SIDE + WIDE * (i + .5)
    PLACES += [P(f"b11_south_room_{i + 1}", "inferno_b11_room_c", x, SOUTH, 180), P(f"b11_south_bed_{i + 1}", "inferno_b11_bed_" + "aba"[i // 2], x - .62, 27.83, 180)]
    LIGHTS.append(Lt(f"b11_south_light_{i + 1}", x - .5, 27.6, 1.8, (.1, .1), .9, 5.5, WARM, panel=False))

# Beside the elevator, and the suites.
PLACES += [P("b11_over", "inferno_b11_over", 0, 1.4), P("b11_front_lift_1", "inferno_b11_front_lift", -4.33, 1.4), P("b11_front_lift_2", "inferno_b11_front_lift_2", 4.33, 1.4)]
for name, side in (("west", -1), ("east", 1)):
    a, c = sorted((side * 8, side * SIDE))
    WALLS += [wall(f"b11_suite_{name}", [a, 1.3], [c, 1.3], PAPER, [gap("door", 2.7, OPEN, TALL)]), wall(f"b11_suite_{name}_end", *sorted(([side * SIDE, 1.3], [side * 18, 1.3])), ROOM)]
    PLACES.append(P(f"b11_front_suite_{name}", "inferno_b11_front_suite", side * 10.7, 1.4))
PLACES += [P("b11_suite", "inferno_b11_suite", -13, 1.3), P("b11_suite_bed", "inferno_b11_bed_a", -13, -3.8), P("b11_note", "document", -11.62, -4.56, 12, y=.586, text="inferno_b11/note"), P("b11_bath", "inferno_b11_bath", 13, 1.3), P("b11_tub", "hotel_bath_grand", 13, -2.1, y=.07, grand=True, level=.55)]
# In the suite and the bathroom.
PLACES += [P("b11_vanity", "bedroom_vanity", -17.62, -2.2, 90, layout="vanity"), P("b11_vanity_stool", "bedroom_stool", -16.8, -2.05, -70), P("b11_chaise", "bedroom_chaise", -15.6, -.35, 170), P("b11_screen", "hotel_folding_screen", -17.0, .5, 40),
           P("b11_wardrobe", "hotel_wardrobe", -8.42, -3.2, -90), P("b11_sofa", "hotel_sofa", -8.6, -.9, -90), P("b11_low_table", "hotel_low_table", -9.9, -.9, 90), P("b11_slippers", "bedroom_slippers", -11.75, -3.2, 90), P("b11_case", "bedroom_suitcase", -10.2, -4.4, 15), P("b11_sheet_4", "inferno_b11_sheet", -12.6, -1.2, 60),
           P("b11_basins", "bathroom_sinks", 17.57, -2.1, -90, layout="washstand"), P("b11_taps", "bathroom_taps", 17.57, -2.1, -90), P("b11_basin_mirror", "bathroom_mirror", 17.88, -2.1, -90, y=1.36), P("b11_bath_screen", "bathroom_screen", 9.3, -4.0, 35), P("b11_bath_stool", "bedroom_bath_stool", 13.4, -1.0, 10), P("b11_rail", "bathroom_rail", 15.9, -4.87), P("b11_towels", "bathroom_towels", 15.9, -4.67, y=.98), P("b11_robes", "bathroom_robes", 9.9, -4.87),
           P("b11_mat", "bathroom_mat", 11.6, -1.5, 20), P("b11_bath_palm", "hotel_palm", 16.9, .3)]
LIGHTS += [Lt("b11_suite_light", -12, -2.2, 2.0, (.1, .1), 1.1, 7.5, WARM, panel=False), Lt("b11_bath_light", 12, -2.2, 2.2, (.1, .1), 1.0, 7.5, WARM, panel=False)]

PLACES += [P("b11_beams", "inferno_b11_beams", 0, 0), P("b11_border", "inferno_b11_border", 0, 0), P("b11_wind", "inferno_b11_wind", 0, 0), P("b11_doors", "inferno_b11_doors", 0, 0),
           P("b11_lovers", "inferno_b11_lovers", 14.9, 25.2, -135)]
# The gallery's furniture, clear of the way round.
PLACES += [P("b11_settee_1", "hotel_bench", -12.7, 6.1, 90), P("b11_palm_1", "hotel_palm", -8.6, 6.6), P("b11_palm_2", "hotel_palm", 8.6, 6.6), P("b11_borne", "hotel_hall_borne", 11.2, 12.6), P("b11_palm_3", "hotel_palm", -8.7, 23.2), P("b11_palm_4", "hotel_palm", 8.9, 23.4),
           P("b11_chair_1", "hotel_armchair_red", -12.55, 10.9, 90), P("b11_chair_2", "hotel_armchair", -12.55, 20.5, 90), P("b11_chair_3", "hotel_armchair_red", 12.55, 15.7, -90),
           P("b11_trunk", "hotel_hall_trunk", 12.7, 20.4, -90), P("b11_cart", "hotel_hall_cart", -5.9, 3.0, 78), P("b11_sheet_1", "inferno_b11_sheet", -11.5, 14.6, 30), P("b11_sheet_2", "inferno_b11_sheet", 10.2, 18.9, 200), P("b11_sheet_3", "inferno_b11_sheet", 3.6, 23.6, 110)]
# The evening's light over the shaft, and a little warmth where the way goes on.
LIGHTS += [*[Lt(f"b11_walk_{i}", x, z, 2.7, (.1, .1), e, 8.5, WARM, panel=False) for i, (x, z, e) in enumerate(((-11.6, 8.5, 1.0), (-11.6, 18.1, 1.0), (11.6, 8.5, .95), (0, 24.6, 1.0)))],
           Lt("b11_lovers_light", 14.3, 24.6, 3.3, (.1, .1), 1.3, 5.0, WARM, panel=False), Lt("b11_dusk", 0, 15, 4.4, (.1, .1), 2.6, 15, VIOLET, panel=False), Lt("b11_lift", 0, 3.6, 3.4, (.1, .1), .9, 7, WARM, panel=False), Lt("b11_way", 9.4, 21.4, 3.2, (.1, .1), 1.9, 7.5, WARM, panel=False)]

LIGHTS += [Lt(f"b11_fill_{i + 1}", x, z, y, (.1, .1), e, r, WARM, panel=False) for i, (x, z, y, e, r) in enumerate(((-15.6, 25.0, 2.8, 0.8, 5.5), (-10.0, 22.6, 3.0, 0.6, 6),))] # Weak ones between the lamps, so that no corner is black.
VIEWS = [("arrive", (-6.0, 10.9), 90, -4), ("north", (-9.6, 10.9), 25, -3), ("walk", (-9.6, 12.5), 172, -5), ("walk_2", (-9.8, 19.0), 195, -4), ("door", (-11.0, 13.2), 90, -4), ("whirl", (-7.6, 22.0), -48, -6),
         ("south", (-9.0, 24.4), 268, -4), ("south_shaft", (2.6, 23.2), 10, -10), ("way", (7.0, 24.4), 285, -4), ("lovers", (13.2, 23.6), 225, -14), ("corner", (9.0, 22.2), 235, -4), ("east", (9.6, 21.0), 6, -3), ("lift", (0, 6.4), 0, -2), ("suite", (-10.4, .4), 32, -8), ("bath", (10.4, .4), -36, -10),
         ("above", (-6.6, 6.6), 218, -32, 6.67), ("below", (4.0, 6.6), 160, 28, -3.3)]
