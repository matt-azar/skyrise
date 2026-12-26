"""The furniture and machines of the abandoned subway, where they stand, and the fixed views."""
from basement_subway_kit import *
import basement_subway_car as car
import basement_subway_shapes as shapes

PATH = "basement/subway/"
WOOD, DEEP_RED, BLACK, PALE, NICKEL = OAK, "#7a2018 r0.5", "#1a1614 r0.5", "#d9ceb2 r0.8", "#b9b4a8 r0.28 m0.9"
LEATHER, GREEN, CANVAS = "#4a2318 r0.45", "#26382f r0.45", "#8a7a58 r0.95"
MOVING = "subway_varnish"


def seats(n, wide, y, z, yaw=0, deep_=0.55, tall=1.3):
    step = wide / n
    return [{"at": [rn(-wide / 2 + step * (i + 0.5)), y, z], "yaw": yaw, "size": [rn(step - 0.04), tall, deep_]} for i in range(n)]


def bench(long, double=False):
    parts, places = [], []
    for way in ((1, -1) if double else (1,)):
        z = 0.32 * way if double else 0.05
        parts += [s(long, 0.05, 0.46, 0, 0.42, z, WOOD), b(long, 0.5, 0.04, 0, 0.5, z - way * 0.25, WOOD, turn=[-way * 8, 0, 0]), b(long, 0.06, 0.07, 0, 0.98, z - way * 0.3, WOOD), b(long, 0.09, 0.03, 0, 0.33, z + way * 0.2, WOOD)]
        n = max(2, round(long / 1.2))
        for i in range(n + 1):
            x = -long / 2 + 0.04 + i * (long - 0.08) / n
            parts += [b(0.07, 0.42, 0.42, x, 0, z, WOOD), b(0.05, 0.05, 0.42, x, 0.68, z, WOOD, r=0.02), b(0.045, 0.24, 0.05, x, 0.46, z + way * 0.17, WOOD)]
        places += seats(round(long / 0.6), long - 0.1, 0.47, rn(z + way * 0.02), 0 if way > 0 else 180)
    parts.append(hit(long, 1.0, 0.1, 0, 0, 0 if double else -0.24))
    return prop(parts, merge=True, seats=places)


def turned(x, z, high, y=0, r=0.035, mat=WOOD):
    return lathe([[0, 0], [r * 0.6, 0], [r * 0.8, 0.05], [r * 0.5, 0.09], [r, 0.2], [r * 0.9, high * 0.6], [r * 0.55, high * 0.7], [r, high * 0.78], [r, high], [0, high]], x, y, z, mat, sides=10)


def table(w, d, h=0.76, top=WOOD, drawers=0):
    parts = [s(w, 0.045, d, 0, h - 0.045, 0, top), b(w - 0.1, 0.1, d - 0.1, 0, h - 0.145, 0, WOOD)]
    parts += [turned(x * (w / 2 - 0.08), z * (d / 2 - 0.08), h - 0.14) for x in (-1, 1) for z in (-1, 1)]
    parts += [b(0.4, 0.08, 0.02, -w / 2 + 0.35 + 0.5 * i, h - 0.135, d / 2 - 0.045, "#6b4226 r0.4") for i in range(drawers)] + [sph(0.025, 0.025, 0.025, -w / 2 + 0.35 + 0.5 * i, h - 0.11, d / 2 - 0.025, BRASS, sides=8) for i in range(drawers)]
    return parts


def chair():
    parts = [s(0.42, 0.04, 0.42, 0, 0.43, 0, WOOD), *[b(0.035, 0.43, 0.035, x * 0.17, 0, z * 0.17, WOOD) for x in (-1, 1) for z in (-1, 1)], b(0.36, 0.02, 0.02, 0, 0.18, 0.17, WOOD), b(0.36, 0.02, 0.02, 0, 0.22, -0.17, WOOD),
             *[cyl(0.018, 0.42, -0.15 + 0.075 * i, 0.47, -0.19, WOOD, turn=[-6, 0, 0]) for i in range(5)], b(0.42, 0.11, 0.03, 0, 0.86, -0.215, WOOD, r=0.012)]
    return prop(parts, merge=True, seats=[{"at": [0, 0.47, 0], "size": [0.5, 1.2, 0.5]}])


def shelf(wide, high, rows, goods, seed):
    """An open shelf with parcels, cans or books on it."""
    import random
    dice = random.Random(seed)
    models = []
    parts = [s(0.04, high, 0.42, x * (wide / 2 - 0.02), 0, 0, WOOD) for x in (-1, 1)] + [b(wide, high, 0.02, 0, 0, -0.2, "#3a2418 r0.7"), hit(wide, high, 0.42, 0, 0, 0)]
    for r in range(rows):
        y = 0.08 + r * (high - 0.1) / rows
        parts.append(b(wide - 0.06, 0.03, 0.42, 0, y, 0, WOOD))
        x = -wide / 2 + 0.08
        while x < wide / 2 - 0.2:
            room_ = (high - 0.1) / rows - 0.08
            if goods == "parcels":
                w, h, d = dice.uniform(0.14, 0.36), dice.uniform(0.08, room_), dice.uniform(0.18, 0.34)
                m = dice.choice(["#9a7a50 r0.9", "#7d6240 r0.9", "#8f8468 r0.9", "#6b3a2a r0.8"])
                if dice.random() < 0.72 and x + w < wide / 2 - 0.05:
                    parts += [b(w, h, d, x + w / 2, y + 0.03, 0, m), b(0.012, h + 0.004, d + 0.004, x + w / 2, y + 0.03, 0, PALE), b(w + 0.004, 0.012, d + 0.004, x + w / 2, y + 0.03 + h / 2, 0, PALE)]
                x += w + dice.uniform(0.03, 0.14)
            elif goods == "cans":
                h = dice.uniform(0.14, min(0.3, room_))
                models.append(thing("can_" + dice.choice(["red", "green", "iron", "ochre"]), x + 0.08, y + 0.03, 0, yaw=len(models) * 37 % 70 - 35, scale=0.72 + h))
                x += dice.uniform(0.18, 0.3)
            elif goods == "jars": # Battery cells: glass, water and zinc.
                parts += [b(0.17, 0.24, 0.2, x + 0.09, y + 0.03, 0, "#5f8474 r0.1 a0.35"), b(0.15, 0.17, 0.18, x + 0.09, y + 0.035, 0, "#2e5a56 r0.2 a0.6"), b(0.02, 0.24, 0.12, x + 0.05, y + 0.06, 0, "#8d8a80 r0.5 m0.6"), b(0.02, 0.24, 0.12, x + 0.13, y + 0.06, 0, "#7a4a2c r0.5 m0.6"), b(0.1, 0.015, 0.02, x + 0.17, y + 0.295, 0, BLACK)]
                x += 0.2
            else:
                w, h = dice.uniform(0.03, 0.07), dice.uniform(0.2, min(0.3, room_))
                parts.append(b(w, h, 0.2, x + w / 2, y + 0.03, -0.02, dice.choice(["#4a2318 r0.7", "#26382f r0.7", "#2b344a r0.7", "#5d4a2c r0.7"])))
                x += w + (0.002 if dice.random() < 0.9 else 0.12)
    return prop(parts, models, merge=True)


def booth():
    parts = [s(2.3, 1.0, 0.1, 0, 0, 0.65, WOOD), s(2.3, 1.0, 0.1, 0, 0, -0.65, WOOD), s(0.1, 1.0, 1.4, -1.1, 0, 0, WOOD), s(0.1, 1.0, 1.4, 1.1, 0, 0, WOOD), b(2.5, 0.05, 1.62, 0, 1.0, 0, WOOD), hit(2.3, 2.6, 1.4, 0, 0, 0),
             b(2.4, 0.42, 1.5, 0, 2.2, 0, WOOD), b(2.62, 0.07, 1.72, 0, 2.62, 0, "#6b4226 r0.4"), b(2.3, 0.12, 1.4, 0, 2.69, 0, "#3a2418 r0.5"), b(2.44, 0.1, 1.54, 0, 0, 0, "#2b2320 r0.4")]
    for x in (-1.1, -0.42, 0.42, 1.1):
        for z in (-0.65, 0.65):
            parts.append(b(0.07, 1.2, 0.07, x, 1.03, z, WOOD))
    parts += [b(0.05, 1.2, 0.05, x, 1.03, 0, WOOD) for x in (-1.1, 1.1)]
    for x in (-0.75, 0.75): # Raised panels.
        parts += [b(0.6, 0.62, 0.03, x, 0.22, 0.71, "#5d3820 r0.35"), b(0.5, 0.52, 0.04, x, 0.27, 0.71, "#6b4226 r0.35")]
        parts += [b(0.62, 0.5, 0.01, x, 1.6, 0.65, "#7d9184 r0.1 a0.25")]
    parts += [b(0.72, 0.62, 0.03, 0, 0.22, 0.71, "#5d3820 r0.35")]
    parts += [b(0.015, 0.72, 0.015, -0.36 + 0.09 * i, 1.42, 0.66, BRASS) for i in range(9)] + [b(0.8, 0.03, 0.03, 0, y, 0.66, BRASS) for y in (1.4, 1.74, 2.14)] # The grille.
    parts += [b(0.34, 0.02, 0.24, 0, 1.05, 0.68, BRASS), b(1.9, 0.9, 0.02, 0, 1.2, -0.6, "#2a1a12 r0.8"), b(0.5, 0.06, 0.3, -0.5, 1.05, 0.2, LEATHER), cyl(0.09, 0.14, 0.5, 1.05, 0.25, BRASS), b(0.3, 0.36, 0.25, 0.65, 1.05, -0.2, BLACK)]
    return prop(parts, merge=True, script=PATH + "booth")


def frame_board(w, h, d, mat=WOOD):
    return [s(w, h, d, 0, 0, d / 2, mat), b(w + 0.1, 0.09, d + 0.05, 0, h, d / 2, "#6b4226 r0.4"), b(w + 0.1, 0.07, d + 0.03, 0, -0.07, d / 2, "#6b4226 r0.4"), *[b(0.1, h, d + 0.03, x * (w / 2), 0, d / 2, "#6b4226 r0.4") for x in (-1, 1)]]


def brougham():
    """A closed carriage for two, with its shafts toward +X."""
    body, trim_ = "#14181f r0.14", "#7a2018 r0.25"
    parts = [b(1.25, 0.75, 1.1, -0.35, 0.72, 0, body, r=0.05), b(0.14, 0.95, 1.1, -0.94, 1.42, 0, body), b(1.35, 0.1, 1.2, -0.35, 2.36, 0, body, r=0.04), b(0.05, 0.95, 1.1, 0.26, 1.42, 0, body), b(0.7, 0.06, 1.0, -0.6, 1.1, 0, LEATHER, r=0.03), b(0.1, 0.7, 1.0, -0.82, 1.2, 0, LEATHER, r=0.04),
             b(1.2, 0.03, 1.13, -0.35, 1.38, 0, trim_), b(1.2, 0.03, 1.13, -0.35, 0.76, 0, trim_), hit(1.35, 2.4, 1.2, -0.35, 0.3, 0)]
    parts += [b(0.06, 0.95, 0.05, x, 1.42, z * 0.53, body) for x in (-0.68, 0.0) for z in (-1, 1)]
    # The coachman's box, the lamps and the shafts.
    parts += [b(0.5, 0.45, 0.9, 0.72, 1.0, 0, body, r=0.05), s(0.5, 0.1, 0.92, 0.66, 1.45, 0, LEATHER, r=0.04), b(0.5, 0.04, 0.9, 1.1, 0.95, 0, body, turn=[0, 0, 24]), b(0.06, 0.4, 0.9, 0.42, 1.5, 0, LEATHER, r=0.02)]
    for z in (-0.66, 0.66):
        parts += [b(0.13, 0.22, 0.13, 0.42, 1.5, z, BLACK), b(0.1, 0.14, 0.135, 0.42, 1.54, z, "#ffcf8a r0.3 g1.8"), cyl(0.05, 0.1, 0.42, 1.72, z, BRASS)]
        parts.append(tube([[1.1, 0.78, z * 0.7], [1.9, 0.82, z * 0.72], [3.3, 1.0, z * 0.72], [3.5, 1.08, z * 0.66]], 0.028, trim_))
    parts.append(b(0.06, 0.06, 1.0, 1.95, 0.8, 0, trim_))
    for x, r in ((-0.75, 0.55), (0.95, 0.42)):
        parts.append(cyl(0.06, 1.44, x, r - 0.72, 0, BLACK, turn=[90, 0, 0]))
        for z in (-0.72, 0.72):
            parts.append(tube([[r * math.sin(math.tau * i / 20), r + r * math.cos(math.tau * i / 20), 0] for i in range(21)], 0.024, trim_, x=x, z=z, sides=6))
            parts.append(cyl(0.13, 0.1, x, r - 0.05, z, trim_, turn=[90, 0, 0]))
            parts += [b(0.022, 2 * r - 0.03, 0.022, x, 0.015, z, trim_, turn=[0, 0, 180 * i / 6]) for i in range(6)]
    parts += [b(0.3, 0.03, 0.24, -0.34, 0.45, z, BLACK) for z in (-0.68, 0.68)]
    return prop(parts, merge=True, script=PATH + "carriage", seats=[{"at": [-0.6, 1.15, z], "yaw": 90, "size": [1.1, 2.2, 0.5]} for z in (-0.25, 0.25)] + [{"at": [0.68, 1.55, 0], "yaw": 90, "size": [0.55, 2.4, 0.9]}])


def handcar():
    parts = [s(2.3, 0.07, 1.5, 0, 0.72, 0, MOVING), *[b(2.4, 0.14, 0.12, 0, 0.58, z, MOVING) for z in (-0.6, 0.6)], *[cyl(0.06, 1.5, x, 0.5 - 0.75, 0, STEEL, turn=[90, 0, 0]) for x in (-0.6, 0.6)],
             *[b(0.1, 0.72, 0.08, x, 0.79, z, MOVING, turn=[0, 0, -x * 60]) for x in (-0.18, 0.18) for z in (-0.12, 0.12)], b(0.14, 0.12, 0.36, 0, 1.38, 0, IRON), cyl(0.05, 0.7, 0.35, 0.6, 0, STEEL),
             b(0.16, 0.24, 0.16, 1.0, 0.79, 0.55, DEEP_RED), cyl(0.1, 0.02, 1.09, 0.88, 0.55, "#ffd9a0 r0.2 g2", turn=[0, 0, 90])]
    return prop(parts, merge=True, script=PATH + "handcar")


def toilet():
    parts = [lathe([[0, 0], [0.16, 0], [0.12, 0.12], [0.11, 0.2], [0.2, 0.34], [0.21, 0.4], [0.17, 0.4], [0.12, 0.28], [0, 0.26]], 0, 0, 0.36, "#e4ddcc r0.15"), b(0.4, 0.03, 0.44, 0, 0.4, 0.36, WOOD, r=0.012), s(0.4, 0.4, 0.5, 0, 0, 0.36, "none"),
             b(0.5, 0.3, 0.2, 0, 1.75, 0.14, WOOD), cyl(0.045, 1.4, 0, 0.36, 0.08, "#a8763a r0.3 m0.8"), *[s(0.05, 2.0, 1.25, x, 0.1, 0.62, "#e0d8c4 r0.3") for x in (-0.55, 0.55)], b(0.012, 0.6, 0.012, 0.2, 1.2, 0.2, NICKEL), b(0.03, 0.09, 0.03, 0.2, 1.14, 0.2, "#e4ddcc r0.2")]
    return prop(parts, merge=True, script=PATH + "flush")


def stove():
    parts = [s(0.8, 0.06, 0.8, 0, 0, 0, "#57514b r0.6"), lathe([[0, 0], [0.2, 0], [0.24, 0.06], [0.24, 0.16], [0.3, 0.3], [0.31, 0.52], [0.26, 0.72], [0.18, 0.84], [0.2, 0.88], [0.2, 0.92], [0, 0.94]], 0, 0.16, 0, BLACK, solid=True), *[b(0.05, 0.14, 0.05, x * 0.17, 0.05, z * 0.17, BLACK) for x in (-1, 1) for z in (-1, 1)],
             cyl(0.14, 3.6, 0, 1.08, 0, BLACK), tube([[0.36 * math.sin(math.tau * i / 16), 0.62, 0.36 * math.cos(math.tau * i / 16)] for i in range(17)], 0.014, NICKEL), b(0.2, 0.18, 0.02, 0, 0.42, 0.31, "#26211d r0.5"), *[b(0.14, 0.014, 0.024, 0, 0.45 + 0.035 * i, 0.312, "#ff7a30 r0.6 g2.2") for i in range(4)]]
    return prop(parts, merge=True)


def rowboat():
    return prop([cyl(0.085, 0.112, -0.45, 0.388, 0, "#ffc070 r0.3 g3")], [thing("rowboat"), thing("lantern_red", -0.45, 0.296, 0)], merge=True)


def round_bench():
    parts, places = [], []
    for i in range(8):
        a = math.tau * (i + 0.5) / 8
        x, z = math.sin(a), math.cos(a)
        yaw = math.degrees(a)
        parts += [b(0.98, 0.06, 0.5, x * 1.05, 0.42, z * 1.05, WOOD, turn=[0, yaw, 0]), b(0.7, 0.5, 0.05, x * 0.82, 0.48, z * 0.82, WOOD, turn=[0, yaw, 0]), b(0.08, 0.42, 0.4, 1.02 * math.sin(math.tau * i / 8), 0, 1.02 * math.cos(math.tau * i / 8), WOOD, turn=[0, math.degrees(math.tau * i / 8), 0])]
        places.append({"at": [rn(x * 1.1), 0.48, rn(z * 1.1)], "yaw": rn(yaw), "size": [0.75, 1.2, 0.6]})
    parts += [cyl(1.5, 0.1, 0, 0.95, 0, WOOD), hit(1.7, 0.95, 1.7, 0, 0, 0), lathe([[0, 0], [0.3, 0], [0.26, 0.1], [0.5, 0.4], [0.54, 0.44], [0.46, 0.44], [0, 0.38]], 0, 1.05, 0, "#8a6a34 r0.4 m0.6")]
    import random
    dice = random.Random(4)
    for i in range(26): # Larkspur, cut this morning.
        a, r, h = dice.uniform(0, math.tau), dice.uniform(0, 0.34), dice.uniform(0.35, 0.8)
        x, z = r * math.cos(a), r * math.sin(a)
        parts.append(tube([[x * 0.4, 0, z * 0.4], [x * 1.5, h, z * 1.5]], 0.007, "#3a6a3c r0.8", y=1.42, sides=4))
        for k in range(5):
            t = 0.45 + 0.13 * k
            w = 0.085 - 0.012 * k
            parts.append(sph(w, w * 0.8, w, x * (0.4 + 1.1 * t), 1.42 + h * t, z * (0.4 + 1.1 * t), "#4b4aa0 r0.8" if (i + k) % 3 else "#7a5fae r0.8", sides=6))
    return prop(parts, merge=True, seats=places)


def wheel_shop():
    """Track for loose wheelsets, with a turntable at the origin. The main track runs along X and the scrap siding along +Z."""
    rail, tie, timber = "#837c70 r0.32 m0.8", "#3a2c21 r0.9", "subway_planks"
    parts = []

    def track(start, end, south=False):
        def lay(long, h, wide, along, y, across, m, **k):
            return b(wide, h, long, across, y, along, m, **k) if south else b(long, h, wide, along, y, across, m, **k)
        mid, long = (start + end) / 2, abs(end - start)
        for side in (-0.72, 0.72):
            parts.extend([lay(long, 0.03, 0.062, mid, 0.03, side, rail), lay(long, 0.018, 0.022, mid, 0.014, side, IRON), lay(long, 0.014, 0.12, mid, 0.004, side, IRON)])
        n = round(long / 0.62)
        for i in range(n):
            parts.append(lay(0.2, 0.012, 2.0, min(start, end) + (i + 0.5) * long / n, 0, 0, tie))

    track(-7.02, -1.02)
    track(1.02, 6.42)
    track(1.02, 5.37, True)
    parts.append(lathe([[1.24, 0], [1.24, 0.05], [1.36, 0.05], [1.4, 0]], 0, 0, 0, IRON, sides=48))
    # Baulks across the ends, bolted down, and one beyond the table.
    for x, z, across, wide in ((-7.17, 0, False, 1.9), (6.57, 0, False, 1.9), (0, 5.52, True, 1.9), (0, -1.5, True, 1.7)):
        size = lambda w, h, d, y, m, o=0.0, solid=False: b(*((w, h, d, x + o, y, z) if across else (d, h, w, x, y, z + o)), m, solid=solid, r=0.012 if h > 0.2 else None)
        parts.append(size(wide, 0.52, 0.28, 0, timber, solid=True))
        parts += [size(0.08, 0.54, 0.3, 0, IRON, o) for o in (-0.72, 0.72)]
    # What each siding is for.
    for x, z, yaw in ((6.86, 0, -90), (0, 5.81, 180)):
        parts += [b(0.07, 1.45, 0.07, x + (0.06 if x else 0), 0, z + (0 if x else 0.06), IRON, solid=True), b(1.1, 0.3, 0.035, x, 1.15, z, GREEN, turn=[0, yaw, 0]), b(1.14, 0.34, 0.02, x, 1.13, z, BRASS, turn=[0, yaw, 0])]
    # The lever's stand and the slate.
    parts += [b(0.34, 0.03, 0.26, 1.62, 0, -1.3, IRON), s(0.16, 0.5, 0.12, 1.62, 0.03, -1.3, IRON, r=0.02), cyl(0.07, 0.17, 1.62, 0.41, -1.3, STEEL, turn=[90, 0, 0])]
    parts += [b(0.05, 1.5, 0.05, 2.62 + k * 0.36, 0, -1.36, timber, solid=True) for k in (-1, 1)] + [b(0.05, 0.05, 0.5, 2.62 + k * 0.36, 0, -1.36, timber) for k in (-1, 1)]
    parts += [b(0.92, 0.66, 0.03, 2.62, 0.79, -1.26, timber, turn=[-7, 0, 0]), b(0.84, 0.58, 0.034, 2.62, 0.83, -1.257, "#23272a r0.8", turn=[-7, 0, 0]), hit(0.9, 1.5, 0.12, 2.62, 0, -1.3)]
    return prop(parts, merge=True, script=PATH + "wheel_shop", moves=True)


def horseshoe_pit():
    """A stake in a box of sand, with the line and the pegs 5.8 m away at +Z."""
    timber, post = "subway_planks", "#3f2e21 r0.85"
    import random
    dice = random.Random(1904)
    parts = [b(1.9, 0.05, 2.2, 0, 0, 0, "greenhouse_sand")]
    parts += [sph(dice.uniform(0.3, 0.7), dice.uniform(0.04, 0.08), dice.uniform(0.3, 0.7), dice.uniform(-0.6, 0.6), 0.034, dice.uniform(-0.75, 0.75), "greenhouse_sand", sides=14) for _ in range(9)]
    parts += [b(0.09, 0.09, 2.38, x * 1.0, 0, 0, timber, r=0.012) for x in (-1, 1)] + [b(1.92, 0.09, 0.09, 0, 0, z * 1.15, timber, r=0.012) for z in (-1, 1)]
    parts += [b(0.02, 0.012, 0.02, x, 0.086, z, STEEL) for x in (-1, 1) for z in (-1.05, 0, 1.05)]
    # Boards behind it stop a long throw.
    parts += [s(0.1, 0.95, 0.1, x, 0, -1.72, post) for x in (-1.25, 0, 1.25)] + [b(2.7, 0.19, 0.035, 0, 0.08 + 0.21 * i, -1.65, timber, turn=[0, 0, 0.3 * (-1) ** i]) for i in range(4)] + [hit(2.7, 0.92, 0.08, 0, 0, -1.67)]
    parts += [b(1.9, 0.014, 0.12, 0, 0, 5.8, "#c9bfa4 r0.8")]
    # The pegs and the slate.
    x, y, z = 1.32, 1.02, 6.0
    parts += [s(0.08, 1.3, 0.08, x + k * 0.52, 0, z - 0.02, post) for k in (-1, 1)] + [lathe([[0, 0], [0.05, 0], [0.055, 0.02], [0.03, 0.05], [0, 0.07]], x + k * 0.52, 1.3, z - 0.02, IRON, sides=10) for k in (-1, 1)]
    parts += [b(1.04, 0.11, 0.035, x, y - 0.055, z - 0.015, timber), b(0.98, 0.34, 0.03, x, y - 0.53, z - 0.012, post), b(0.9, 0.27, 0.034, x, y - 0.495, z - 0.008, "#23272a r0.8")]
    parts += [cyl(0.014, 0.06, x + (i - 1.5) * 0.19, y - 0.03, z + 0.025, IRON, turn=[90, 0, 0]) for i in range(4)]
    return prop(parts, merge=True, script=PATH + "horseshoe_pit", moves=True)


KINDS = {
    **car.KINDS,
    "subway_train": prop([], script=PATH + "train"),
    "subway_dead_car": prop([], script=PATH + "wheel_tap"),
    "subway_keeper": prop([], script=PATH + "keeper"),
    "subway_water": prop([], script=PATH + "water"),
    "subway_steam": prop([], script=PATH + "steam"),
    "subway_wheel_shop": wheel_shop(), "subway_horseshoe_pit": horseshoe_pit(),
    "subway_print": prop([], script=PATH + "print"),
    "subway_rungs": prop([], script=PATH + "rungs"),
    "subway_glove": prop([], script=PATH + "glove"),
    "subway_mosaic": prop([], script=PATH + "mosaic"),
    "subway_mosaic_tile": prop([], script=PATH + "mosaic_tile"),
    "subway_lantern": prop([], script=PATH + "lantern"),
    "subway_points": prop([b(12.5, 0.12, 0.06, 0, 0.14, z, STEEL, turn=[0, 16.26, 0]) for z in (-0.77, 0.77)] + [b(0.5, 0.3, 0.4, -6.4, 0, 0.35, IRON)], merge=True, script=PATH + "points"),
    "subway_bench": bench(2.4), "subway_bench_double": bench(3.6, True), "subway_chair": chair(),
    "subway_booth": booth(),
    "subway_chopper": prop([s(0.4, 0.55, 0.34, 0, 0, 0, WOOD), b(0.46, 0.05, 0.4, 0, 0.55, 0, WOOD), b(0.36, 0.36, 0.3, 0, 0.6, 0, "#8a9c8c r0.08 a0.25"), *[b(0.03, 0.4, 0.03, x * 0.185, 0.58, z * 0.155, BRASS) for x in (-1, 1) for z in (-1, 1)],
                            b(0.44, 0.08, 0.38, 0, 0.96, 0, WOOD), b(0.14, 0.03, 0.05, -0.05, 1.04, 0, BRASS), b(0.46, 0.08, 0.4, 0, 0, 0, "#2b2320 r0.4"), hit(0.42, 1.05, 0.36, 0, 0, 0)], merge=True, script=PATH + "chopper"),
    "subway_scale": prop([s(0.46, 0.14, 0.62, 0, 0, 0.16, IRON), b(0.4, 0.02, 0.4, 0, 0.14, 0.24, "#8a8272 r0.4 m0.6"), s(0.24, 0.95, 0.16, 0, 0.12, -0.04, DEEP_RED), b(0.36, 0.2, 0.22, 0, 0.92, -0.0, DEEP_RED, r=0.03), cyl(0.5, 0.12, 0, 1.36, 0.0, DEEP_RED, turn=[90, 0, 0]), tube([[0.235 * math.sin(math.tau * i / 24), 0.235 + 0.235 * math.cos(math.tau * i / 24), 0] for i in range(25)], 0.02, BRASS, y=1.185, z=0.06),
                          b(0.6, 0.12, 0.08, 0, 1.66, 0.04, DEEP_RED, r=0.03), b(0.1, 0.02, 0.05, 0.1, 1.08, 0.11, BRASS)], merge=True, script=PATH + "scale"),
    "subway_vending": prop([s(0.56, 0.7, 0.24, 0, 0, 0, IRON), s(0.6, 0.86, 0.26, 0, 0.7, 0, DEEP_RED, r=0.03), b(0.5, 0.24, 0.01, 0, 1.14, 0.127, "#8a9c8c r0.08 a0.2"), b(0.5, 0.03, 0.03, 0, 1.38, 0.13, BRASS), b(0.5, 0.03, 0.03, 0, 1.1, 0.13, BRASS), b(0.44, 0.1, 0.05, 0, 0.76, 0.13, BRASS), b(0.4, 0.07, 0.052, 0, 0.775, 0.132, BLACK), lathe([[0, 0], [0.3, 0], [0.22, 0.06], [0.08, 0.1], [0.06, 0.18], [0, 0.2]], 0, 1.56, 0, DEEP_RED)], merge=True, script=PATH + "vending"),
    "subway_newsstand": prop([s(2.6, 0.95, 0.7, 0, 0, 0.2, GREEN), b(2.7, 0.05, 0.85, 0, 0.95, 0.2, WOOD), s(2.6, 2.5, 0.1, 0, 0, -0.45, GREEN), *[s(0.08, 2.5, 0.6, x * 1.28, 0, -0.1, GREEN) for x in (-1, 1)], b(2.9, 0.1, 1.5, 0, 2.5, 0.2, GREEN), b(2.9, 0.22, 0.04, 0, 2.3, 0.93, "#d9ceb2 r0.8"),
                              *[b(0.18, 0.22, 0.045, -1.35 + 0.36 * i, 2.3, 0.931, DEEP_RED) for i in range(8)], *[b(0.55, 0.05 + 0.02 * (i % 3), 0.36, -0.95 + 0.62 * i, 1.0, 0.25, PALE) for i in range(3)], *[b(2.4, 0.03, 0.14, 0, 1.4 + 0.36 * i, -0.33, WOOD) for i in range(3)],
                              *[b(0.17, 0.25, 0.012, -1.1 + 0.2 * i, 1.43 + 0.36 * r, -0.3, ["#7a2018 r0.7", "#26382f r0.7", "#d9ceb2 r0.8", "#2b344a r0.7", "#c79a45 r0.7"][(i * 3 + r) % 5], turn=[-10, 0, 0]) for i in range(12) for r in range(3) if (i + 2 * r) % 7]], merge=True),
    "subway_departures": prop([s(2.9, 1.95, 0.06, 0, -0.75, 0.03, WOOD), b(3.0, 0.1, 0.1, 0, 1.18, 0.05, "#6b4226 r0.4"), b(3.0, 0.08, 0.1, 0, -0.8, 0.05, "#6b4226 r0.4"), *[b(0.08, 1.95, 0.1, x * 1.44, -0.75, 0.05, "#6b4226 r0.4") for x in (-1, 1)], b(2.75, 0.3, 0.02, 0, 0.84, 0.062, "#26382f r0.4")], merge=True, script=PATH + "departures"),
    "subway_megaphone": prop([cyl(0.3, 0.04, 0, 0, 0, IRON), cyl(0.04, 1.2, 0, 0.04, 0, BRASS, solid=True), lathe([[0.03, 0], [0.05, 0.1], [0.1, 0.42], [0.21, 0.66], [0.2, 0.66], [0.09, 0.42], [0.04, 0.1], [0.03, 0]], 0, 1.02, 0.22, BRASS, turn=[90, 0, 0])], merge=True, script=PATH + "megaphone"),
    "subway_shoeshine": prop([s(0.9, 0.3, 0.9, 0, 0, 0, WOOD), s(0.8, 0.5, 0.7, 0, 0.3, -0.08, WOOD), b(0.6, 0.1, 0.56, 0, 0.8, -0.05, LEATHER, r=0.04), b(0.6, 0.8, 0.1, 0, 0.88, -0.36, LEATHER, r=0.04), b(0.76, 0.1, 0.12, 0, 1.68, -0.38, WOOD), *[b(0.07, 0.06, 0.6, x * 0.36, 1.08, -0.06, WOOD, r=0.02) for x in (-1, 1)], *[b(0.05, 0.28, 0.05, x * 0.36, 0.8, 0.2, WOOD) for x in (-1, 1)],
                              *[b(0.05, 2.1, 0.05, x * 0.4, 0.3, -0.42, WOOD) for x in (-1, 1)], b(0.9, 0.3, 0.05, 0, 2.05, -0.38, GREEN), s(0.4, 0.36, 0.26, 0, 0, 0.62, IRON), b(0.1, 0.06, 0.28, 0, 0.36, 0.62, BRASS, r=0.01), *[cyl(0.08, 0.03, 0.24 + 0.09 * i, 0.3, 0.36, [BLACK, DEEP_RED][i]) for i in range(2)]],
                             merge=True, script=PATH + "shoeshine", seats=[{"at": [0, 0.9, -0.05], "size": [0.6, 2.0, 0.6]}]),
    "subway_glove_rack": prop([b(1.5, 0.5, 0.03, 0, -0.12, 0.015, WOOD), b(0.6, 0.22, 0.28, 0, -0.43, 0.14, WOOD)], merge=False, script=PATH + "glove_rack"),
    "subway_regulator": prop([s(0.52, 1.5, 0.2, 0, 0.62, 0.0, WOOD), b(0.6, 0.12, 0.26, 0, 2.1, 0.02, WOOD), b(0.6, 0.1, 0.26, 0, 0.54, 0.02, WOOD), prism([[-0.28, 0], [0.28, 0], [0, 0.2]], 0.2, 0, 2.22, 0, WOOD), b(0.34, 0.74, 0.01, 0, 0.7, 0.101, "#0f0c0a r0.6"), cyl(0.46, 0.03, 0, 1.49 - 0.0, 0.115, BRASS, turn=[90, 0, 0])], merge=True, script=PATH + "clock"),
    "subway_wall_clock": prop([cyl(0.62, 0.07, 0, -0.035, 0.035, "#6b4226 r0.35", turn=[90, 0, 0])], script=PATH + "clock"),
    "subway_hall_clock": prop([cyl(0.7, 0.16, 0, -0.08, 0, IRON, turn=[90, 0, 0]), cyl(0.05, 1.6, 0, 0.33, 0, IRON), lathe([[0, 0], [0.05, 0], [0.08, 0.05], [0.03, 0.12], [0, 0.14]], 0, 0.33, 0, BRASS)], merge=True, script=PATH + "clock"),
    "subway_telephone": prop([b(0.24, 0.42, 0.13, 0, -0.2, 0.065, WOOD), b(0.28, 0.03, 0.18, 0, 0.22, 0.08, WOOD), b(0.28, 0.03, 0.2, 0, -0.23, 0.09, WOOD), *[sph(0.08, 0.08, 0.05, x * 0.055, 0.1, 0.14, BRASS, sides=12) for x in (-1, 1)], lathe([[0, 0], [0.015, 0], [0.015, 0.08], [0.04, 0.13], [0.03, 0.13], [0, 0.1]], 0, -0.06, 0.2, BLACK, turn=[90, 0, 0]), b(0.2, 0.012, 0.012, -0.12, 0.03, 0.06, BRASS)], merge=True, script=PATH + "telephone"),
    "subway_call_button": prop([b(0.24, 0.34, 0.03, 0, -0.17, 0.015, BRASS, r=0.012), b(0.2, 0.3, 0.008, 0, -0.15, 0.036, "#d8c48a r0.4 m0.4")], script=PATH + "call_button"),
    "subway_telegraph": prop([*table(1.3, 0.72, 0.78, WOOD, 2), b(0.2, 0.015, 0.24, 0.16, 0.78, 0.1, "#3a2418 r0.4"), b(0.02, 0.05, 0.02, 0.16, 0.79, 0.08, BRASS), b(0.22, 0.02, 0.14, -0.2, 0.78, -0.08, "#3a2418 r0.4"), *[cyl(0.045, 0.06, -0.2 + x, 0.8, -0.1, "#4b6a3a r0.6") for x in (-0.04, 0.04)], b(0.015, 0.08, 0.015, -0.14, 0.8, -0.08, BRASS), cyl(0.18, 0.03, -0.42, 0.8, 0.17, BRASS), cyl(0.16, 0.034, -0.42, 0.797, 0.17, PALE), b(0.36, 0.01, 0.05, -0.06, 0.78, 0.17, BRASS), b(0.05, 0.3, 0.02, -0.55, 0.78, -0.3, WOOD), b(0.4, 0.3, 0.02, 0.3, 0.8, -0.3, "#d9ceb2 r0.9")], merge=True, script=PATH + "telegraph"),
    "subway_track_board": prop([], script=PATH + "track_board"),
    "subway_signals": prop([s(2.7, 0.42, 0.6, 0, 0, 0.0, IRON), b(2.8, 0.05, 0.72, 0, 0.4, 0, "#57514b r0.45 m0.6"), *[b(0.05, 0.03, 0.6, (i - 4.5) * 0.27, 0.45, 0, IRON) for i in range(10)], b(2.6, 0.06, 0.06, 0, 0.86, -0.34, BRASS), *[cyl(0.03, 0.42, x, 0.45, -0.34, BRASS) for x in (-1.28, 0, 1.28)]], merge=True, script=PATH + "signals"),
    "subway_signal": prop([b(0.3, 0.62, 0.16, 0, -0.31, 0.02, BLACK, r=0.03), *[lathe([[0.1, 0], [0.12, 0.1], [0.11, 0.1], [0.095, 0]], 0, y - 0.05, 0.15, BLACK, turn=[90, 0, 0]) for y in (0.12, -0.12)], s(0.1, 2.5, 0.1, 0, -2.8, 0, IRON)], merge=True, script=PATH + "signal_lamp"),
    "subway_barber_chair": prop([cyl(0.62, 0.06, 0, 0, 0, NICKEL), cyl(0.2, 0.4, 0, 0.06, 0, NICKEL), hit(0.6, 0.5, 0.6, 0, 0, 0)], script=PATH + "barber_chair"),
    "subway_barber_shelf": prop([s(2.0, 0.05, 0.42, 0, 0.9, 0.1, "#cfc8b8 r0.2"), b(2.0, 0.24, 0.36, 0, 0.66, 0.08, WOOD), s(0.08, 0.9, 0.34, -0.9, 0, 0.08, WOOD), s(0.08, 0.9, 0.34, 0.9, 0, 0.08, WOOD), b(1.4, 1.1, 0.02, 0, 1.12, -0.08, "#a9b4b0 r0.04 m1"), b(1.52, 0.06, 0.05, 0, 2.22, -0.07, WOOD), b(1.52, 0.06, 0.05, 0, 1.06, -0.07, WOOD), *[b(0.06, 1.1, 0.05, x * 0.73, 1.12, -0.07, WOOD) for x in (-1, 1)],
                                 *[cyl(0.06, 0.16 + 0.03 * (i % 3), -0.5 + 0.11 * i, 0.95, 0.0, ["#7a3a1c r0.15", "#2b4a4a r0.15", "#c79a45 r0.15", "#e4ddcc r0.2"][i % 4]) for i in range(5)], cyl(0.1, 0.07, -0.3, 0.95, 0.2, "#e4ddcc r0.2"), b(0.02, 0.02, 0.16, 0.34, 0.95, 0.14, NICKEL), b(0.03, 0.03, 0.08, -0.72, 1.28, 0.16, BRASS)], merge=True, script=PATH + "barber_things"),
    "subway_barber_pole": prop([lathe([[0, 0], [0.04, 0], [0.09, 0.06], [0.09, 0.1], [0, 0.1]], 0, 0.02, 0.16, BRASS), lathe([[0, 0], [0.09, 0], [0.09, 0.04], [0.05, 0.1], [0.07, 0.15], [0.05, 0.2], [0, 0.21]], 0, 0.78, 0.16, BRASS), b(0.05, 0.05, 0.16, 0, 0.06, 0.08, BRASS), b(0.05, 0.05, 0.16, 0, 0.82, 0.08, BRASS), b(0.12, 0.95, 0.02, 0, 0.0, 0.01, WOOD)], merge=True, script=PATH + "barber_pole"),
    "subway_brougham": brougham(), "subway_handcar": handcar(), "subway_toilet": toilet(), "subway_stove": stove(), "subway_rowboat": rowboat(), "subway_round_bench": round_bench(),
    "subway_basin": prop([b(0.62, 0.14, 0.46, 0, 0.72, 0.0, "#e4ddcc r0.15", r=0.05), b(0.46, 0.02, 0.32, 0, 0.845, 0.02, "#b8b2a2 r0.15"), b(0.62, 0.22, 0.04, 0, 0.84, -0.21, "#e4ddcc r0.15"), cyl(0.12, 0.72, 0, 0, -0.04, "#e4ddcc r0.15"), hit(0.6, 0.86, 0.46, 0, 0, 0), b(0.5, 0.7, 0.015, 0, 1.3, -0.215, "#a9b4b0 r0.05 m1"), b(0.56, 0.04, 0.03, 0, 2.0, -0.21, WOOD), b(0.56, 0.04, 0.03, 0, 1.26, -0.21, WOOD)], merge=True, script="tap", ),
    "subway_mutoscope": prop([lathe([[0, 0], [0.24, 0], [0.18, 0.08], [0.08, 0.16], [0.07, 0.6], [0.16, 0.72], [0, 0.74]], 0, 0, 0, IRON, solid=True), cyl(0.62, 0.3, 0, 0.92, 0, DEEP_RED, turn=[0, 0, 90]), b(0.3, 0.3, 0.02, 0, 0.9, 0.31, BRASS), b(0.3, 0.24, 0.26, 0, 1.34, 0.12, DEEP_RED, turn=[-20, 0, 0]), b(0.24, 0.1, 0.03, 0, 1.44, 0.27, BLACK, turn=[-20, 0, 0]), b(0.5, 0.16, 0.06, 0, 1.66, 0.03, DEEP_RED, r=0.02), b(0.04, 0.2, 0.04, 0, 1.5, 0.0, IRON), hit(0.5, 1.6, 0.5, 0, 0, 0)], merge=True, script=PATH + "mutoscope"),
    "subway_urn": prop([*table(1.8, 0.7, 0.84, "#cfc8b8 r0.2"), lathe([[0, 0], [0.13, 0], [0.13, 0.04], [0.06, 0.08], [0.17, 0.18], [0.18, 0.42], [0.13, 0.5], [0.05, 0.54], [0.03, 0.6], [0, 0.61]], 0, 0.84, 0, NICKEL), tube([[0, 0.07, 0.14], [0, 0.07, 0.22], [0, 0.03, 0.22]], 0.012, BRASS, y=0.88), *[cyl(0.085, 0.07, 0.42 + 0.12 * (i % 3), 0.84, -0.1 + 0.14 * (i // 3), "#ece6d6 r0.2") for i in range(6)], cyl(0.3, 0.02, -0.5, 0.84, 0, "#ece6d6 r0.2"), *[b(0.1, 0.03, 0.07, -0.56 + 0.09 * i, 0.86, 0.03 * (i % 2), "#b07a3a r0.8", r=0.01) for i in range(3)]], merge=True, script=PATH + "urn"),
    "subway_hoist": prop([b(0.3, 0.24, 0.4, 0, 5.2, 0, IRON), b(2.4, 0.18, 0.14, 0.4, 5.44, 0.3, IRON)], script=PATH + "hoist"),
    "subway_table": prop(table(1.5, 0.85), merge=True), "subway_desk": prop(table(1.9, 0.9, 0.78, LEATHER, 3) + [s(0.42, 0.62, 0.8, x * 0.7, 0.02, 0, WOOD) for x in (-1, 1)] + [b(0.36, 0.14, 0.02, x * 0.7, 0.1 + 0.19 * i, 0.4, "#6b4226 r0.4") for x in (-1, 1) for i in range(3)] + [cyl(0.05, 0.05, 0.6, 0.78, -0.2, BLACK), b(0.3, 0.04, 0.22, -0.55, 0.78, -0.2, DEEP_RED), b(0.26, 0.03, 0.2, -0.54, 0.82, -0.2, GREEN)], merge=True),
    "subway_parcel_shelf": shelf(2.0, 2.2, 5, "parcels", 3), "subway_can_shelf": shelf(1.8, 1.9, 4, "cans", 5), "subway_battery_shelf": shelf(2.4, 1.7, 4, "jars", 6), "subway_book_shelf": shelf(1.4, 2.1, 6, "books", 8),
    "subway_cabinet": prop([s(0.9, 2.0, 0.5, 0, 0, 0, WOOD)] + [b(0.4, 0.44, 0.02, x * 0.215, 0.06 + 0.48 * i, 0.25, "#6b4226 r0.35") for x in (-1, 1) for i in range(4)] + [b(0.12, 0.02, 0.03, x * 0.215, 0.36 + 0.48 * i, 0.27, BRASS) for x in (-1, 1) for i in range(4)] + [b(0.96, 0.06, 0.56, 0, 2.0, 0, "#6b4226 r0.35")], merge=True),
    "subway_trunks": prop([hit(0.95, 0.5, 0.55, 0, 0, 0), hit(0.8, 0.4, 0.5, 0.06, 0.5, 0)], [thing("trunk_brown", scale=1.1), thing("trunk_green", 0.06, 0.5, 0, yaw=4, scale=0.96), thing("suitcase_tan", -0.1, 1.03, 0.16, turn=[-90, -8, 0])], merge=True),
    "subway_crates": prop([s(0.9, 0.7, 0.9, 0, 0, 0, "subway_planks"), s(0.7, 0.55, 0.7, 0.05, 0.7, -0.05, "subway_planks", turn=[0, 14, 0]), s(0.6, 0.5, 0.6, 0.85, 0, 0.1, "subway_planks", turn=[0, -9, 0]), *[b(0.92, 0.06, 0.92, 0, y, 0, "#5d4a34 r0.9") for y in (0.08, 0.55)]], merge=True),
    "subway_barrel": prop([hit(0.6, 0.84, 0.6, 0, 0, 0)], [thing("barrel_oak")], merge=True),
    "subway_bench_work": prop([s(2.6, 0.08, 0.75, 0, 0.82, 0, "subway_planks"), *[s(0.1, 0.82, 0.1, x * 1.2, 0, z * 0.3, "#3a2a1e r0.9") for x in (-1, 1) for z in (-1, 1)], b(2.4, 0.04, 0.6, 0, 0.25, 0, "subway_planks"), b(0.2, 0.18, 0.26, -0.9, 0.9, 0.2, IRON), b(0.26, 0.06, 0.06, -0.9, 1.0, 0.38, STEEL), b(2.4, 1.0, 0.03, 0, 1.15, -0.36, "subway_planks"),
                               b(0.4, 0.14, 0.26, 0.55, 0.29, 0, DEEP_RED)],
                              [*[thing("wrench", -1.0 + 0.16 * i, 1.72 - 0.2 * size, -0.342, scale=size) for i, size in enumerate((1.25, 1.1, 0.95, 0.8, 0.7))], *[model("cross_pein_hammer", x, 1.45, -0.32, scale=size) for x, size in ((0.0, 1.5), (0.2, 1.3), (0.38, 1.1))],
                               model("handsaw_wood", 0.78, 1.5, -0.32, turn=[0, 90, 0]), thing("rope_coil", 1.02, 1.8, -0.343), thing("wrench", 0.3, 0.9, 0.1, scale=0.7, turn=[-90, 30, 0]), thing("can_red", 0.8, 0.9, 0.05, scale=0.7)], merge=True),
    "subway_wheelset": prop([cyl(0.12, 1.66, 0, 0.41 - 0.83, 0, STEEL, turn=[90, 0, 0]), *[cyl(0.82, 0.1, 0, 0.41 - 0.05, z, STEEL, turn=[90, 0, 0]) for z in (-0.72, 0.72)], *[cyl(0.54, 0.112, 0, 0.41 - 0.056, z, "#2a211c r0.8", turn=[90, 0, 0]) for z in (-0.72, 0.72)], hit(0.8, 0.8, 1.6, 0, 0, 0)], merge=True),
    "subway_lockers": prop([s(2.4, 1.9, 0.45, 0, 0, 0, GREEN), *[b(0.36, 1.7, 0.02, -1.0 + 0.4 * i, 0.1, 0.225, "#2e4438 r0.4") for i in range(6)], *[b(0.03, 0.1, 0.03, -0.87 + 0.4 * i, 0.95, 0.24, BRASS) for i in range(6)], *[b(0.2, 0.012, 0.022, -1.0 + 0.4 * i, 1.55 + 0.05 * k, 0.227, BLACK) for i in range(6) for k in range(3)]], merge=True),
    "subway_cot": prop([s(1.95, 0.06, 0.8, 0, 0.36, 0, IRON), *[cyl(0.035, h, x * 0.96, 0, z * 0.38, IRON) for x, h in ((-1, 0.95), (1, 0.7)) for z in (-1, 1)], *[b(0.02, 0.02, 0.76, x * 0.96, y, 0, IRON) for x, y in ((-1, 0.9), (-1, 0.72), (1, 0.66))]], [thing("bedding_rust", 0, 0.415)], merge=True, seats=seats(2, 1.6, 0.56, 0.1, deep_=0.7)),
    "subway_coats": prop([lathe([[0, 0], [0.24, 0], [0.22, 0.03], [0.04, 0.08], [0.025, 0.2], [0.025, 1.75], [0.04, 1.78], [0, 1.84]], 0, 0, 0, WOOD), *[tube([[0, 0, 0], [0.12 * x, 0.02, 0.12 * z], [0.16 * x, 0.1, 0.16 * z]], 0.01, BRASS, y=1.6) for x, z in ((1, 0), (-1, 0), (0, 1), (0, -1))], hit(0.3, 1.7, 0.3, 0, 0, 0)], [thing("coat_black", 0.17, 1.68, 0, yaw=90), thing("top_hat_black", -0.15, 1.7, 0, turn=[0, 0, 8], scale=0.85)], merge=True),
    "subway_settee": prop([s(1.7, 0.3, 0.7, 0, 0.12, 0, DEEP_RED, r=0.06), b(1.62, 0.12, 0.6, 0, 0.4, 0.04, "#6a1c1a r0.9", r=0.05), b(1.7, 0.6, 0.14, 0, 0.42, -0.32, "#6a1c1a r0.9", r=0.06, turn=[-8, 0, 0]), *[b(0.16, 0.34, 0.68, x * 0.82, 0.38, 0, "#6a1c1a r0.9", r=0.06) for x in (-1, 1)], *[turned(x * 0.75, z * 0.28, 0.14, r=0.03) for x in (-1, 1) for z in (-1, 1)], b(1.76, 0.05, 0.08, 0, 1.0, -0.38, WOOD)], merge=True, seats=seats(2, 1.4, 0.52, 0.05)),
    "subway_rug": prop([b(5.0, 0.012, 3.4, 0, 0, 0, "#5a1c1c r0.98"), b(4.7, 0.014, 3.1, 0, 0, 0, "#22283a r0.98"), b(4.5, 0.016, 2.9, 0, 0, 0, "#5a1c1c r0.98"), b(1.6, 0.018, 1.6, 0, 0, 0, "#a88a50 r0.98", turn=[0, 45, 0]), b(1.3, 0.02, 1.3, 0, 0, 0, "#22283a r0.98", turn=[0, 45, 0])], merge=True),
    "subway_fireplace": prop([s(1.9, 1.15, 0.3, 0, 0, 0, "hotel_marble"), b(2.1, 0.08, 0.42, 0, 1.15, 0.03, "hotel_marble"), b(0.95, 0.78, 0.06, 0, 0.0, 0.14, "#14110f r0.9"), b(1.6, 0.03, 0.5, 0, 0, 0.38, "hotel_marble"), *[cyl(0.09, 0.6, -0.22 + 0.15 * i, -0.18, 0.2, "#2a1c14 r0.9", turn=[0, 0, 84]) for i in range(1)], b(0.5, 0.05, 0.14, 0, 0.1, 0.2, "#ff6a28 r0.8 g1.6"), b(1.3, 0.9, 0.02, 0, 1.5, -0.05, "#a9b4b0 r0.05 m1"), b(1.42, 1.02, 0.02, 0, 1.44, -0.065, "#a88a50 r0.4 m0.6"), *[cyl(0.1, 0.26, x * 0.8, 1.23, 0.03, "#2b344a r0.2") for x in (-1, 1)]], merge=True),
    "subway_street_steps": prop([*[b(1.7, 0.18 * (i + 1), 0.3, 0, 0, 1.9 - 0.3 * i, STONE) for i in range(16)], hit(1.7, 3.5, 5.0, 0, 0, -0.4), *[b(0.03, 1.9, 0.03, -0.8 + 0.16 * i, 0, 2.12, IRON) for i in range(11)], *[b(1.7, 0.05, 0.05, 0, y, 2.12, IRON) for y in (0.1, 1.0, 1.85)], b(0.12, 0.16, 0.06, 0.1, 0.95, 2.15, BRASS), b(0.1, 3.5, 5.0, -0.86, 0, -0.4, CREAM), b(1.8, 0.8, 0.2, 0, 2.7, -2.75, "subway_brick"), b(1.3, 0.012, 0.03, 0, 2.95, -2.64, "#bfe0ff r0.5 g4")], merge=True),
    "subway_shutter": prop([b(2.2, 2.5, 0.04, 0, 0, 0.02, "#3c4a40 r0.5 m0.4"), *[b(2.2, 0.03, 0.02, 0, 0.08 + 0.11 * i, 0.05, "#2a352d r0.5 m0.4") for i in range(22)], b(2.5, 0.4, 0.1, 0, 2.5, 0.05, WOOD), *[b(0.14, 2.5, 0.08, x * 1.17, 0, 0.04, WOOD) for x in (-1, 1)]], merge=True),
    "subway_trough": prop([s(1.8, 0.6, 0.7, 0, 0, 0.1, "#6a6458 r0.8"), b(1.6, 0.02, 0.5, 0, 0.59, 0.1, "#1c2a2a r0.05"), s(0.4, 1.3, 0.24, 0, 0, -0.3, "#6a6458 r0.8")], merge=True, script="tap"),
    "subway_hay": prop([hit(1.0, 0.4, 0.5, 0, 0, 0), hit(1.0, 0.4, 0.5, 0.15, 0, 0.55), hit(1.0, 0.4, 0.5, 0.05, 0.4, 0.25)], [thing("straw_bale", x, y, z, yaw, 1.05) for x, y, z, yaw in ((0, 0, 0, 0), (0.15, 0, 0.55, 180), (0.05, 0.4, 0.25, 3))], merge=True),
    "subway_lamppost": prop([lathe([[0, 0], [0.18, 0], [0.18, 0.1], [0.1, 0.3], [0.06, 0.5], [0.045, 2.6], [0.08, 2.65], [0.05, 2.75], [0, 2.75]], 0, 0, 0, GREEN, solid=False), hit(0.25, 2.6, 0.25, 0, 0, 0), b(0.24, 0.03, 0.24, 0, 2.75, 0, GREEN), b(0.28, 0.05, 0.28, 0, 3.1, 0, GREEN), cyl(0.1, 0.12, 0, 3.15, 0, GREEN)], merge=True),
    "subway_bricked_arch": prop([prism([[2.6 * math.cos(math.pi * i / 16), 2.2 + 2.0 * math.sin(math.pi * i / 16)] for i in range(17)] + [[-2.6, 0], [2.6, 0]], 0.1, 0, 0, 0.05, "subway_brick"), prism([[2.95 * math.cos(math.pi * i / 16), 2.0 + 2.35 * math.sin(math.pi * i / 16)] for i in range(17)] + [[2.55 * -math.cos(math.pi * i / 16), 2.0 + 2.0 * math.sin(math.pi * i / 16)] for i in range(17)], 0.24, 0, 0.2, 0.1, STONE), *[b(0.4, 2.2, 0.24, x * 2.75, 0, 0.1, STONE) for x in (-1, 1)]], merge=True),
    "subway_track_mouth": prop([prism([[2.6 * math.cos(math.pi * i / 16), 2.6 + 2.6 * math.sin(math.pi * i / 16)] for i in range(17)] + [[-2.6, 0], [2.6, 0]], 0.1, 0, 0, 0.05, "subway_brick"), *[b(4.9, 0.014, 0.012, 0, 0.3 * i + 0.2, 0.1, PALE) for i in range(8)], b(0.24, 0.09, 0.02, 0.5, 1.5, 0.1, "#0a0807 r1"), b(0.2, 0.05, 0.012, 0.5, 1.52, 0.101, "#ffb060 r0.5 g3")], merge=True),
    "subway_hat": prop(models=[thing("top_hat_black")]),
    "subway_hanger": prop([b(2.8, 0.44, 0.05, 0, -0.22, -0.026, IRON), *[b(0.03, 0.9, 0.03, x * 1.2, 0.2, -0.026, IRON) for x in (-1, 1)]], merge=True),
    "subway_piano": {"scene": "res://game/music/upright_piano.tscn", "boxes": []},
}


def view(name, x, y, z, yaw, pitch=0, **k):
    return {"name": "basement_subway_" + name, "level": -7, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **k}


VIEWS = [
    view("hall", 0, 1.67, 2.6, 180, 0), view("hall_back", 6, 1.67, 12.4, 38, 0), view("gallery", -12.5, 1.67, 15.2, 222, -12), view("platform", -20, -1.33, 19.5, 255, 1), view("platform_east", 38, -1.33, 20.5, 80, 1), view("train", 1.5, -1.33, 20.6, 232, -2),
    view("platform_south", 24, -1.33, 32.5, 75, 2), view("bridge", 0, 1.67, 27, 300, -16), view("car_inside", 4.2, -1.25, 24.4, 92, -4), view("court", 16, 1.67, 9, 300, 2), view("carriage", 38.6, 1.67, 3.6, 48, -7),
    view("waiting", -15.5, 1.67, 11.5, 50, 0), view("parcels", -9.2, 1.67, 0.6, 40, -6), view("dispatcher", 8.6, 1.67, -14.6, 128, -4), view("passage", 12, 1.67, -18.2, 90, 0), view("washroom", -21, 1.67, -7, 320, -6), view("parlor", 18, 1.67, -16.5, 300, -4),
    view("street_foot", -33, 1.67, -20.8, 325, 0), view("map_lobby", 41, 1.67, -15.5, 40, 2), view("tower", 47.5, 1.67, 14, 165, -10), view("relay", 40.5, 1.67, 15, 90, 0), view("porters", -27, 1.67, 14, 105, -4), view("barber", -10.5, -1.33, 36.2, 235, -4),
    view("lanterns", 14, -1.33, 35.8, 195, -3), view("workshop", -43.5, 1.67, 16, 105, -22), view("pit", -57.6, -3.7, 27.95, 90, 8), view("junction", 44, -1.33, 22.2, 262, 0), view("bend", 84, -1.33, 23.4, 255, 0), view("ghost", 172, -1.33, 39.5, 258, 0),
    view("crossing", 201.5, -1.33, 43, 218, -6), view("terminus", 246, -1.33, 37, 262, 3), view("rotunda", 267, -1.33, 33, 0, 6), view("track_end", 280, -1.33, 42, 240, -4), view("bed", -30, -2.4, 26.2, 270, 5),
]


def fill(put, lit, lights):
    """What stands about in the larger rooms, and the light that comes back from pale tiles."""
    things = {
        "crates": [(-4.3, 13.75, 0), (12.6, 36.2, 20), (9.3, 36.1, 0), (-76.5, 31, 0), (-50, 36, 40), (-46, 13.9, 0), (-60, 24.6, 10), (15.4, 5.6, 80), (38.4, 11.6, 0), (177, 38.0, 5), (62, 29.5, 0)],
        "trunks": [(-16.4, 12.2, 180), (-27.5, -5.3, 0), (31.4, -4.6, 30), (22, 17.7, 0), (247, 34.8, 0), (-21.6, 17.75, 0), (15.2, -24.8, 90)],
        "barrel": [(8.9, 41.4, 0), (-77, 33, 0), (-54, 13.6, 0), (-63.6, 36.4, 0), (17, -13.3, 0), (183.6, 37.6, 0), (-39.8, 34.3, 0)],
        "table": [(-3.2, -11.8, 0), (-10.7, 40.8, 90), (19, -19.4, 0), (15, 38.4, 0), (36, 15, 0), (-18, -11, 0)],
        "chair": [(-3.2, -12.7, 0), (-3.2, -10.9, 180), (18.6, -18.5, 180), (19.4, -20.3, 0), (14.7, 39.3, 180), (15.3, 37.5, 0), (-1.6, 41.3, 180), (6.2, -15.8, 0), (44, 13.6, 0)],
        "cabinet": [(-3.4, -16.1, 0), (-2.4, -16.1, 0), (29.5, -24.6, -90), (-38.6, 16.6, 180), (13.6, -2.25, -90)],
        "book_shelf": [(25, -25.66, 0), (28.5, -14.33, 180), (-9.6, -8.6, 90)],
        "can_shelf": [(15.6, 41.6, 180), (-74, 13.4, 0), (-57.6, 36.55, 180)],
        "coats": [(7.2, -6.2, 0), (42.6, 13.6, 0), (21.5, 35.5, 0)],
        "bench": [(-11.6, 37.2, 90), (35.4, -14.45, 180), (41.0, -29.55, 0), (-18, -8.6, 0), (-18, -13.2, 180), (-12.4, 13.45, 0), (-31.6, 12.55, 180), (260.4, 24, 90), (34.6, -13.5, 0)],
        "bench_double": [(38, -20, 90), (38, -25, 90), (0, 9.4, 0)],
        "settee": [(20.4, -14.6, 180), (17.4, -19.4, 90)],
        "lockers": [(-69.3, 36.6, 180), (-33.4, 16.6, 180)],
        "stove": [(8.8, -13.9, 0), (-46.6, 25.6, 0)],
        "wheelset": [(-69, 31.4, 0), (-54, 24, 40)],
        "rug": [(-3.4, -11.4, 0)],
        "parcel_shelf": [(12.6, 13.33, 0), (-36.4, 13.33, 0)],
    }
    for kind, places in things.items():
        for i, (x, z, yaw) in enumerate(places):
            put(f"more_{kind}_{i}", kind, x, z, yaw)
    for i, x in enumerate((-34, -14, 14, 34)):
        lights.append(Lt(f"over_tracks_{i}", x, 26.2, 0.9, e=0.85, r=11, c="#ffd9a6", panel=False))
    for i, x in enumerate((252, 267, 282)):
        lights.append(Lt(f"over_end_{i}", x, 45.6, 0.7, e=0.6, r=9, c="#ffcf98", panel=False))
    for i, (x, z, y) in enumerate(((-49, 16.4, 1.2), (-60, 27.2, 0.4), (-72, 28, 0.4), (-46.5, 27, 0.2), (-57, 34, -0.6), (-74, 34, -0.6))):
        lit(f"shop_shade_{i}", "shade", x, z, y, e=1.5, r=9, drop=0.15)
    for i, (x, way) in enumerate(((-61, 1), (-66.5, -1), (-72, 1))):
        z = 27.95 + 0.62 * way
        lit(f"pit_lamp_{i}", "bracket", x, z, -4.45, 180 if way > 0 else 0, e=0.9, r=4.5, out=0.4)
    for i, x in enumerate((50, 61)):
        lit(f"junction_south_{i}", "bracket", x, 30.28, -1.2, 180, e=1.1, r=8.5, out=0.4)
    lights.append(Lt("ghost_dusk", 185, 41.5, 0.2, e=0.5, r=13, c="#c9d6c4", panel=False))
    for i, (x, z, r) in enumerate(((205, 52, 11), (220, 55, 13))):
        lights.append(Lt(f"cavern_{i}", x, z, -1.0, e=2.2, r=r + 3, c="#9cc4ba", panel=False))
    for i, (x, z) in enumerate(((20, 0), (28, -7), (35, 6))):
        lights.append(Lt(f"court_vault_{i}", x, z, 3.6, e=0.7, r=10, c="#ffd9a6", panel=False))
    for i, z in enumerate((0.95, -2.6)): # The carriage's own lamps.
        lights.append(Lt(f"carriage_{i}", 34.2, z, 1.6, e=0.7, r=4.5, c="#ffc98a", panel=False))
    lights.append(Lt("booth_back", 5.4, 11.4, 2.9, e=0.7, r=5.5, c="#ffd9a6", panel=False))
    for i, z in enumerate((21.5, 31.0)):
        lights.append(Lt(f"bridge_{i}", 0, z, 2.3, e=0.8, r=6.5, c="#ffd9a6", panel=False))
    lights.append(Lt("map_lobby", 38, -22, 3.0, e=0.8, r=9, c="#ffd9a6", panel=False))
    lights.append(Lt("parlor", 19, -20, 2.8, e=0.7, r=8, c="#ffcf98", panel=False))


def build(props, lights):
    def put(id, kind, x, z, yaw=0, y=None, floor=None, **more):
        """`floor` is a true height for things that hang; `y` counts from the ground there."""
        scale = more.pop("scale", None)
        if floor is not None:
            y = floor - ground(x, z)
        props.append(P(id, "subway_" + kind if kind not in ("document", "basement_torch", "basement_emergency") else kind, x, z, yaw, y=y, scale=scale, **more))

    def pic(id, picture, x, z, yaw, height, **more):
        put("print_" + id, "print", x, z, yaw, floor=height, picture=picture, **more)

    def paper(id, text, x, z, yaw=0, height=0.0, wall=False):
        put("paper_" + id, "document", x, z, yaw, floor=height, text="basement_subway/" + text, **({"standing": True, "fixed": True} if wall else {}))

    lit = lambda *a, **k: shapes.lamp(props, lights, *a, **k)
    put("keeper", "keeper", 0, 7)
    # The train, the track and the signals.
    put("train", "train", 10, TRACK1)
    put("handcar", "handcar", -20, TRACK2)
    put("dead_car", "dead_car", -67, TRACK2, floor=BED)
    put("points", "points", 56, (TRACK1 + TRACK2) / 2, floor=BED)
    for lever, s_at, side, yaw in ((1, 80, 1.75, -90), (4, 97, 1.75, -90), (5, 214, 1.78, -90), (6, 301, 1.78, -90), (7, 124, 1.78, 90)):
        x, z, way = track_point(s_at)
        put(f"signal_{lever}", "signal", x - side * math.sin(way), z + side * math.cos(way), yaw - math.degrees(way), floor=BED + 2.8, lever=lever)
    for i, x in enumerate((-34, -22, -4, 24, 36, 46, 62)):
        put(f"rungs_n{i}", "rungs", x, EDGE_N + 0.05, floor=BED)
    for i, x in enumerate((-30, -12, 8, 30)):
        put(f"rungs_s{i}", "rungs", x, EDGE_S - 0.05, 180, floor=BED)
    first, last = track_length(72), track_length(284)
    n = 0
    while first < last:
        x, z, way = track_point(first - (5 if 222 < track_point(first)[0] < 230 else 0)) # Not in the wall there.
        off = LIP - 0.04 + (shapes.SWING if x < STRAIGHT + 8 else 0)
        put(f"rungs_far{n}", "rungs", x + off * math.sin(way), z - off * math.cos(way), -math.degrees(way), floor=BED)
        first += 17
        n += 1
    # The ticket hall.
    put("booth", "booth", 5.0, 8.6, 180)
    put("chopper_a", "chopper", -1.35, 13, 180)
    put("chopper_b", "chopper", 1.35, 13, 180)
    put("scale", "scale", -13.6, 10.9, 90)
    put("sweets", "vending", -13.72, 3.4, 90)
    put("departures", "departures", -4.25, 12.86, 180, y=1.75)
    pic("line_map", "line_map", 4.25, 12.87, 180, 2.05)
    put("newsstand", "newsstand", 13.3, 10.9, -90)
    put("hall_clock", "hall_clock", 0, 7.2, y=3.3, style="double")
    put("hall_bench_a", "bench_double", -8.6, 6.6, 90)
    put("hall_bench_b", "bench_double", 9.6, 5.0, 90)
    pic("s_trains", "to_trains", 0, 12.86, 180, 3.08, frame="none", across=1.7)
    pic("s_waiting", "waiting", -13.84, 7, 90, 3.36, frame="none")
    pic("s_carriages", "carriages", 13.84, 7, -90, 3.36, frame="none")
    pic("s_parcels", "parcels", -11, 1.44, 0, 2.7, frame="none")
    pic("s_dispatcher", "dispatcher", 11.9, 1.44, 0, 2.55, frame="none")
    pic("p_hats", "hats", -7.0, 1.42, 0, 2.05)
    pic("p_seaside", "seaside", 2.3, 1.42, 0, 2.05)
    pic("p_gloves", "gloves", -13.2, 1.42, 0, 2.05)
    pic("p_tonic", "tonic", 7.0, 1.42, 0, 2.05)
    pic("p_rink", "rink", 13.87, 3.2, -90, 2.05)
    pic("p_comet", "vaudeville", -13.87, 12.0, 90, 2.05)
    put("torch_hall", "basement_torch", -1.6, 1.45, 0, 1.4)
    paper("news_a", "last_edition", 13.05, 10.57, -90, 1.07)
    paper("news_b", "morning", 13.05, 11.19, -90, 1.09)
    paper("rules", "rules", 11.3, 12.86, 180, 1.7, True)
    paper("timetable", "timetable", 5.92, 12.86, 180, 1.7, True)
    # The gallery.
    put("megaphone", "megaphone", -5.5, 16.2)
    put("gallery_bench", "bench", 4.2, 13.45)
    pic("s_west", "to_trains", -13.85, 15, 90, 2.95, frame="none")
    pic("s_east", "to_trains", 13.85, 15, -90, 2.95, frame="none")
    put("bridge_hanger", "hanger", 0, 17.15, 180, floor=2.65)
    pic("s_bridge", "bridge", 0, 17.12, 180, 2.65, frame="none")
    # The waiting room.
    for i, (x, z) in enumerate(((-29, 0.4), (-19, 0.4), (-29, 5.6), (-19, 6.6))):
        put(f"waiting_bench_{i}", "bench_double", x, z)
    put("stove", "stove", -24, 3.2)
    lights.append(Lt("stove_glow", -24, 4.1, 0.6, e=0.8, r=4, c="#ff8a40", panel=False))
    put("waiting_table", "table", -24, 9.8)
    paper("news_c", "last_edition", -24.4, 9.85, 0, 0.765)
    paper("lost_letter", "waiting_letter", -23.6, 9.8, 0, 0.765)
    put("waiting_chair_a", "chair", -24.3, 10.7, 180)
    put("waiting_chair_b", "chair", -23.7, 8.9)
    put("waiting_clock", "wall_clock", -33.88, 3.5, 90, y=2.6)
    put("shoeshine", "shoeshine", -33.2, 9.6, 90)
    put("waiting_phone", "telephone", -17.5, 12.86, 180, y=1.75, place="larkspur")
    put("trunks", "trunks", -14.6, -4.6, -90)
    put("coats", "coats", -33.3, 12.2)
    for i, (p, x, z, yaw) in enumerate((("wicks", -33.87, -3.5, 90), ("biscuits", -33.87, 7.4, 90), ("rink", -28, 12.87, 180), ("seaside", -21, 12.87, 180), ("tonic", -30, -5.87, 0), ("vaudeville", -18, -5.87, 0))):
        pic(f"waiting_{i}", p, x, z, yaw, 2.4)
    put("glove_brown", "glove", -29.8, 0.72, 20, y=0.475, which=0)
    # Parcels.
    put("parcels_a", "parcel_shelf", -8.325, -3.9, -90)
    put("parcels_b", "parcel_shelf", -8.325, -1.7, -90)
    put("parcels_c", "parcel_shelf", -12.8, -5.17, 0)
    put("glove_rack", "glove_rack", -10.6, -5.38, 0, y=1.5)
    put("parcel_counter", "table", -11, 0.62, 180)
    paper("parcel_book", "parcel_book", -11.2, 0.62, 180, 0.765)
    # The ticket office.
    put("ticket_desk", "desk", 9.4, -2.2, 90)
    put("ticket_chair", "chair", 10.4, -2.2, -90)
    put("ticket_books", "book_shelf", 13.0, -5.17)
    put("ticket_cabinet", "cabinet", 13.6, -3.2, -90)
    paper("ticket_ledger", "ticket_ledger", 9.4, -2.0, 90, 0.79)
    # The dispatcher.
    put("board", "track_board", 0, -5.64, 180, y=2.15)
    put("dispatch_desk", "desk", 0, -8.4)
    put("dispatch_chair", "chair", 0, -9.3)
    put("regulator", "regulator", -4.2, -5.72, 180, style="regulator")
    put("telegraph", "telegraph", -5.5, -15.95)
    put("telegraph_chair", "chair", -5.5, -14.95, 180)
    put("dispatch_phone", "telephone", 3.2, -5.64, 180, y=1.65, place="dispatcher")
    paper("log", "log", 0.25, -8.35, 180, 0.79)
    paper("train_sheet", "timetable", -2.4, -5.64, 180, 1.75, True)
    paper("code", "code", -6.6, -16.36, 0, 1.6, True)
    put("dispatch_books", "book_shelf", 7.4, -16.17)
    put("dispatch_books_b", "book_shelf", 8.9, -16.17)
    put("dispatch_cabinet", "cabinet", 9.6, -12.5, -90)
    put("dispatch_cabinet_b", "cabinet", 9.6, -11.55, -90)
    put("dispatch_table", "table", -6.2, -10.2, 90)
    put("dispatch_chair_b", "chair", -7.1, -10.2, 90)
    put("dispatch_chair_c", "chair", -5.3, -10.2, -90)
    put("dispatch_coats", "coats", -9.4, -6.2)
    put("dispatch_lockers", "lockers", -9.62, -13.6, 90)
    pic("s_dispatch", "dispatcher", 4, -16.64, 180, 2.6, frame="none")
    # Passages, the washroom and the way to the street.
    for i, (p, x, z, yaw) in enumerate((("seaside", -27.5, -19.87, 0), ("hats", -14.5, -19.87, 0), ("biscuits", -4, -19.87, 0), ("wicks", 4, -19.87, 0), ("rink", 10, -19.87, 0), ("vaudeville", -17, -16.63, 180), ("tonic", -6, -16.63, 180), ("hats", -22.13, -14.2, -90), ("seaside", -25.87, -8.0, 90))):
        pic(f"passage_{i}", p, x, z, yaw, 1.72, across=0.7)
    put("hatter", "shutter", -9.3, -19.88)
    pic("s_washroom", "washroom", -22.14, -11, -90, 2.4, frame="none", across=1.3)
    pic("s_street", "street", -28.2, -19.86, 0, 2.62, frame="none", across=1.3)
    pic("s_map", "map_room", 12.6, -16.64, 180, 2.0, frame="none", across=1.6)
    put("passage_bench", "bench", -0.2, -19.55)
    put("glove_child", "glove", 0.5, -19.45, 200, y=0.475, which=3)
    put("street_steps", "street_steps", -27.0, -25.2)
    lights.append(Lt("daylight", -27.0, -27.0, 3.0, e=0.6, r=4, c="#bcd8ff", panel=False))
    put("street_bench", "bench", -33.6, -24.5, 90)
    pic("street_poster", "wicks", -33.87, -22.0, 90, 2.0)
    for i in range(3):
        put(f"toilet_{i}", "toilet", -20.6 + 1.12 * i, -16.38)
        put(f"basin_{i}", "basin", -14.36, -9.9 + 1.2 * i, -90)
    put("washroom_bench", "bench", -18.5, -6.45, 180)
    # The owners' parlor.
    put("parlor_rug", "rug", 23, -19.8)
    put("fireplace", "fireplace", 29.72, -20, -90)
    lights.append(Lt("hearth", 28.9, -20, 0.6, e=0.9, r=4.5, c="#ff8a40", panel=False))
    put("settee_a", "settee", 24.5, -22.2)
    put("settee_b", "settee", 24.5, -17.6, 180)
    put("parlor_table", "table", 24.5, -19.9)
    put("parlor_piano", "piano", 18.2, -25.5)
    put("parlor_books", "book_shelf", 22, -25.66)
    put("parlor_books_b", "book_shelf", 23.5, -25.66)
    put("parlor_coats", "coats", 14.8, -14.9)
    put("parlor_desk", "desk", 15.0, -22.4, 90)
    put("parlor_chair", "chair", 16.0, -22.4, -90)
    paper("owners_letter", "owners_letter", 15.0, -22.2, 90, 0.79)
    paper("menu", "parlor_card", 24.3, -19.85, 0, 0.765)
    lit("parlor_sconce_a", "globe", 27, -25.87, 2.1, 0, e=0.8, r=5.5, out=0.4, drop=-0.15)
    lit("parlor_sconce_b", "globe", 26, -14.13, 2.1, 180, e=0.8, r=5.5, out=0.4, drop=-0.15)
    # The carriage court.
    put("brougham", "brougham", 33.5, -1)
    put("street_arch", "bricked_arch", 41.86, -1, -90)
    put("trough", "trough", 24, -13.3)
    put("hay_a", "hay", 17.2, -12.6)
    put("hay_b", "hay", 40.6, 10.8, 100)
    put("court_crates", "crates", 40.6, -12.2)
    put("court_barrel_a", "barrel", 19.2, -13.2)
    put("court_barrel_b", "barrel", 29.2, -13.2)
    for i, (x, z) in enumerate(((24, -6), (24, 5))):
        put(f"court_post_{i}", "lamppost", x, z)
        lit(f"court_globe_{i}", "globe", x, z - 0.26, 2.72, 0, e=1.3, r=9, out=0.26, drop=-0.3)
    put("court_bench_a", "bench", 20, 12.55, 180)
    put("court_bench_b", "bench", 41.6, 7.5, -90)
    put("court_trunks", "trunks", 31.6, 2.0)
    pic("court_seaside", "seaside", 27.5, 12.87, 180, 2.6, across=1.3)
    pic("court_comet", "vaudeville", 18, -13.87, 0, 2.6, across=1.3)
    pic("s_signals", "signals", 32, 12.85, 180, 2.55, frame="none")
    put("horseshoes", "horseshoe_pit", 19, -8.6)
    paper("coach_rules", "coach_rules", 34.2, 12.86, 180, 1.95, True)
    # The lobby with the unfinished mosaic.
    put("mosaic", "mosaic", 33.13, -21, 90, y=2.1)
    pic("lobby_map", "line_map", 42.87, -22, -90, 2.3, across=3.2)
    put("lobby_bench_a", "bench", 42.55, -18.4, -90)
    put("lobby_bench_b", "bench", 33.5, -17.2, 90)
    # Relays and the tower.
    for i, x in enumerate((30.0, 33.6, 37.0)):
        put(f"batteries_{i}", "battery_shelf", x, 16.65, 180)
    put("relay_table", "bench_work", 38.6, 13.55)
    paper("relay_note", "relay_note", 38.4, 13.65, 0, 0.905)
    put("signals", "signals", 46, 19.85, 180)
    put("tower_board", "track_board", 46, 20.85, 180, y=2.82, scale=0.62)
    put("tower_phone", "telephone", 49.87, 15.4, -90, y=1.6, place="tower")
    put("tower_chair", "chair", 49.2, 17.2, -90)
    put("tower_desk", "table", 48.6, 13.65)
    paper("lever_chart", "lever_chart", 45.2, 13.14, 0, 1.6, True)
    paper("tower_note", "tower_note", 48.5, 13.7, 0, 0.765)
    pic("s_tower", "signals", 41.86, 15, -90, 2.5, frame="none", across=1.6)
    # The porters.
    put("porter_lockers", "lockers", -40, 13.35)
    put("porter_cot", "cot", -36.5, 16.4, 180)
    put("porter_table", "table", -33, 14.0)
    put("porter_chair_a", "chair", -33, 14.95, 180)
    put("porter_chair_b", "chair", -34.3, 14.0, 90)
    put("porter_coats", "coats", -26.7, 16.4)
    put("glove_wool", "glove", -36.2, 16.35, 70, y=0.56, which=1)
    paper("porter_note", "porter_note", -32.8, 14.0, 0, 0.765)
    # The platforms.
    for i, x in enumerate((-36, -12, 12, 36)):
        pic(f"name_n{i}", "name_home", x, 17.12, 0, -0.98, frame="stone")
        pic(f"name_s{i}", "name_home", x if x != -12 else -18, 34.88, 180, -0.98, frame="stone")
    ads = ["biscuits", "seaside", "wicks", "vaudeville", "rink", "tonic", "hats"]
    for i, (x, z) in enumerate(((-31, 17.13), (-29, 17.13), (-17.6, 17.13), (-7, 17.13), (-5, 17.13), (5, 17.13), (7, 17.13), (29, 17.13), (31, 17.13), (-30.9, 34.87), (-29.1, 34.87), (-24.9, 34.87), (6.9, 34.87), (19, 34.87), (23.2, 34.87), (24.9, 34.87), (31, 34.87))):
        pic(f"ad_{i}", ads[i * 3 % 7], x, z, 0 if z < 20 else 180, -1.1)
    for i, (x, z, yaw) in enumerate(((-35.9, 17.45, 0), (-30, 17.45, 0), (-12, 17.45, 0), (-6, 17.45, 0), (6, 17.45, 0), (12, 17.45, 0), (36, 17.45, 0), (-36, 34.55, 180), (-24, 34.55, 180), (-18, 34.55, 180), (24, 34.55, 180), (30, 34.55, 180))):
        put(f"platform_bench_{i}", "bench", x, z, yaw)
    put("call_home", "call_button", 17.2, 17.13, 0, floor=-1.55, stop="larkspur")
    put("platform_phone", "telephone", 18.6, 17.13, 0, floor=-1.35, place="larkspur")
    put("platform_sweets", "vending", 26.8, 17.35)
    put("platform_clock", "hall_clock", 6, 20.4, floor=0.35, style="double")
    put("platform_clock_w", "hall_clock", -24, 20.4, floor=0.35, style="double")
    put("platform_trunks", "trunks", -38.6, 17.7)
    put("platform_crates", "crates", 39.4, 33.8, 180)
    put("platform_barrel", "barrel", -40.6, 34.2)
    pic("s_workshop", "workshop", -41.86, 20, 90, -0.3, frame="none", across=1.7)
    pic("s_tunnel", "tunnel", 41.86, 19, -90, -0.7, frame="none", across=3.0)
    pic("s_barber", "barber", -9, 34.85, 180, -0.16, frame="none")
    pic("s_lanterns", "lanterns", 15, 34.85, 180, -0.36, frame="none")
    pic("s_way_out", "way_out", 22.5, 17.14, 0, -0.08, frame="none")
    pic("s_way_out_w", "way_out", -22.5, 17.14, 0, -0.08, frame="none")
    # The barber and the lantern room.
    put("barber_chair_a", "barber_chair", -7.6, 39.6)
    put("barber_chair_b", "barber_chair", -4.4, 39.6)
    put("barber_shelf_a", "barber_shelf", -7.6, 41.72, 180)
    put("barber_shelf_b", "barber_shelf", -4.4, 41.72, 180)
    put("barber_pole", "barber_pole", -6.9, 34.87, 180, floor=-1.75)
    put("barber_wait_a", "chair", -0.5, 37.0, -90)
    put("barber_wait_b", "chair", -0.5, 37.8, -90)
    put("barber_wait_c", "chair", -0.5, 38.6, -90)
    put("barber_coats", "coats", -0.6, 41.3)
    pic("barber_ad", "tonic", -11.87, 38.5, 90, -0.9)
    paper("prices", "prices", -11.87, 40.3, 90, -1.2, True)
    for i in range(6):
        put(f"lantern_{i}", "lantern", 10.2 + 0.7 * i, 41.88, 180, floor=-1.45)
    put("lantern_oil_a", "can_shelf", 21.6, 38.6, -90)
    put("lantern_oil_b", "can_shelf", 8.4, 38.6, 90)
    put("lantern_table", "bench_work", 18.4, 41.4, 180)
    put("lantern_barrel", "barrel", 21.4, 36.0)
    paper("lamp_list", "lamp_list", 18.2, 41.3, 180, PLATFORM + 0.905)
    # The workshop.
    for i, (x, z, yaw) in enumerate(((-56, 13.7, 0), (-61, 13.7, 0), (-66, 13.7, 0), (-55, 36.4, 180), (-60, 36.4, 180))):
        put(f"workbench_{i}", "bench_work", x, z, yaw)
    put("hoist", "hoist", -49.5, 33.4)
    for i, (x, z, yaw) in enumerate(((-72, 34.6, 0), (-73.2, 34.6, 0), (-74.4, 34.6, 0), (-71, 17, 90))):
        put(f"wheelset_{i}", "wheelset", x, z, yaw)
    put("shop_crates_a", "crates", -76.4, 15.0)
    put("shop_crates_b", "crates", -66.2, 35.8, 30)
    put("shop_shelf", "can_shelf", -71.5, 13.4)
    for i, (x, z) in enumerate(((-47, 36.2), (-46.2, 36.3), (-76.8, 20.6), (-69, 14))):
        put(f"shop_barrel_{i}", "barrel", x, z)
    put("glove_driver", "glove", -60.4, 13.75, 130, y=0.905, which=2)
    paper("inspection", "inspection", -56.3, 13.75, 0, BED + 0.905)
    put("shop_lockers", "lockers", -77.6, 24, 90)
    put("wheel_shop", "wheel_shop", -66, 19.5)
    # Under the river, and what is there.
    put("ghost_phone", "telephone", 173.4, 37.13, 0, floor=-1.35, place="tallow")
    put("ghost_call", "call_button", 174.6, 37.13, 0, floor=-1.55, stop="tallow")
    put("ghost_bench_a", "bench", 181, 37.45)
    put("ghost_bench_b", "bench", 189, 37.45)
    put("ghost_hat", "hat", 188.3, 37.55, y=0.475)
    put("glove_white", "glove", 188.8, 37.55, 190, y=0.475, which=4)
    pic("ghost_name", "name_ghost", 185, 37.12, 0, -1.0, frame="stone")
    pic("ghost_ad_a", "gloves", 191.5, 37.13, 0, -1.1)
    pic("ghost_ad_b", "wicks", 178.4, 37.13, 0, -1.1)
    put("ghost_crates", "crates", 197.4, 38.4)
    put("tile", "mosaic_tile", 195.7, 38.9, 25)
    paper("ghost_note", "ghost_note", 181.6, 37.5, 10, PLATFORM + 0.475)
    put("rowboat", "rowboat", 209, 50.2, 12, floor=-4.86)
    lights.append(Lt("boat_lamp", 208.3, 50.2, -3.6, e=2.2, r=8, c="#ffb45e", panel=False))
    # Harbor End.
    for i, x in enumerate((252.6, 281.3)):
        pic(f"name_end{i}", "name_far", x, 34.12, 0, -0.98, frame="stone")
        put(f"end_bench_{i}", "bench", x, 34.45)
    for i, (p, x) in enumerate((("seaside", 247.5), ("vaudeville", 256.6), ("rink", 277.4), ("seaside", 286.5))):
        pic(f"end_ad_{i}", p, x, 34.13, 0, -1.1)
    pic("name_end_s0", "name_far", 258, 47.38, 180, -0.98, frame="stone")
    pic("name_end_s1", "name_far", 276, 47.38, 180, -0.98, frame="stone")
    put("call_end", "call_button", 271.2, 34.13, 0, floor=-1.55, stop="harbor")
    put("end_mouth", "track_mouth", 289.88, FAR, -90, floor=BED)
    put("end_stop", "buffer", 287.0, FAR, floor=BED)
    put("end_phone", "telephone", 259.13, 30.5, 90, floor=-1.35, place="harbor")
    put("flowers", "round_bench", 267, 26.5)
    pic("stars", "stars", 267, 26.5, 0, 5.3, frame="none", down=True, glow=0.5)
    put("urn", "urn", 271, 19.5)
    put("urn_steam", "steam", 271, 19.5, y=1.5)
    put("mutoscope", "mutoscope", 262.4, 19.6)
    put("mutoscope_b", "scale", 260.2, 19.45)
    put("end_table", "table", 273.9, 27, -90)
    put("end_chair", "chair", 273.0, 27, 90)
    paper("visitors", "visitors", 273.9, 26.8, -90, PLATFORM + 0.765)
    paper("news_end", "tomorrow", 273.9, 27.45, -90, PLATFORM + 0.765)
    put("end_clock", "wall_clock", 267, 19.13, 0, floor=0.1)
    pic("end_map", "line_map", 274.87, 30.8, -90, -0.7)
    paper("end_timetable", "timetable", 270.2, 34.14, 0, -1.4, True)
    fill(put, lit, lights)
    # For when the power is off.
    for i, (x, z, yaw, y) in enumerate(((0.95, 1.42, 0, 2.55), (-13.87, 9.6, 90, 2.4), (13.87, 4.4, -90, 2.4), (-33.87, 11.4, 90, 2.4), (-14.13, 4.4, -90, 2.4), (-21.3, -16.62, 180, 2.4), (6, -16.62, 180, 2.4), (-26.13, -29, -90, 2.4), (14.13, 5, 90, 2.4), (41.87, -10, -90, 2.4), (42.87, -28.5, -90, 2.4), (20, 13.13, 0, 0.9), (-20, 13.13, 0, 0.9),
                                            (-8, 17.13, 0, -0.35), (15.4, 17.13, 0, -0.35), (-38, 17.13, 0, -0.35), (33, 17.134, 0, -0.35), (-14, 34.87, 180, -0.35), (12, 34.87, 180, -0.35), (-42.13, 21.6, -90, -1.6), (-77.87, 27, 90, -1.6), (58, 21.13, 0, -0.9), (171.5, 37.13, 0, -0.6), (208, 42.13, 0, -0.6), (246, 34.13, 0, -0.6), (284, 34.13, 0, -0.6), (274.87, 24, -90, -0.4), (9.88, -8, -90, 2.4), (49.87, 18.5, -90, 2.4))):
        put(f"emergency_{i}", "basement_emergency", x, z, yaw, floor=y)
    s_at, n = track_length(90), 0
    while s_at < track_length(STRAIGHT):
        x, z, way = track_point(s_at)
        put(f"emergency_t{n}", "basement_emergency", x + 3.4 * math.sin(way), z - 3.4 * math.cos(way), -math.degrees(way), floor=-0.9)
        s_at += 24
        n += 1
    for i, (x, z, yaw, y) in enumerate(((16.2, 17.13, 0, -1.6), (41.0, 13.13, 0, 1.4), (257.5, 34.13, 0, -1.6), (-26.13, -20.8, -90, 1.4))):
        put(f"torch_{i}", "basement_torch", x, z, yaw, floor=y)
